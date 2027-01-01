import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../sync/demo_http.dart';

const serverDemo = kDebugMode && bool.fromEnvironment('MEDIFLOW_SYNC');
final serverModeProvider = Provider<bool>((ref) => serverDemo);

enum Site {
  center('Nürnberg Mitte'),
  north('Nürnberg Nord');

  const Site(this.label);
  final String label;
}

enum Role {
  reception('Empfang'),
  manager('Praxisleitung'),
  guest('Gast');

  const Role(this.label);
  final String label;
}

class AccessGrant {
  AccessGrant._(
    this.username,
    this.role,
    this.sites,
    this.expiresAt,
    this.connection,
  );

  final String username;
  final Role role;
  final Set<Site> sites;
  final DateTime expiresAt;
  final SessionConnection connection;

  factory AccessGrant.fromJson(
    Map<String, dynamic> data,
    void Function() onDenied,
  ) {
    final token = data['token'];
    final name = data['username'];
    final expires = data['expiresAt'];
    final sites = data['sites'];
    final role = data['role'];
    if (token is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(token) ||
        name is! String ||
        name.isEmpty ||
        expires is! int ||
        role is! String ||
        sites is! List ||
        sites.isEmpty) {
      throw const FormatException('Ungültige Sitzung');
    }
    final allowed = sites.cast<String>().map(Site.values.byName).toSet();
    final parsed = Role.values.byName(role);
    if (allowed.length != sites.length ||
        (parsed == Role.manager
            ? allowed.length != Site.values.length
            : allowed.length != 1)) {
      throw const FormatException('Ungültige Standortfreigabe');
    }
    return AccessGrant._(
      name,
      parsed,
      Set.unmodifiable(allowed),
      DateTime.fromMillisecondsSinceEpoch(expires),
      SessionConnection(token, onDenied),
    );
  }
}

class Session {
  const Session(this.site, this.role, {this.grant, this.notice});
  final Site site;
  final Role? role;
  final AccessGrant? grant;
  final String? notice;

  bool get expired =>
      grant != null && !DateTime.now().isBefore(grant!.expiresAt);
  bool get canEdit =>
      !expired && (role == Role.reception || role == Role.manager);
  bool get canManageAccounts =>
      grant != null &&
      !expired &&
      grant!.role == Role.manager &&
      role == Role.manager;
  bool get canAsk => grant != null && canEdit && sites.contains(site);
  bool get summaryOnly => grant != null && role == Role.guest;
  Set<Site> get sites =>
      grant?.sites ??
      (role == null ? const <Site>{} : const {Site.center, Site.north});
}

typedef SignInRequest =
    Future<Map<String, dynamic>> Function(String name, String password);

final signInRequestProvider = Provider<SignInRequest>(
  (ref) => (name, password) async {
    final (_, body) = await demoRequest(
      port: 8082,
      path: '/api/login',
      payload: {'username': name, 'password': password},
    );
    return body;
  },
);

class SessionController extends Notifier<Session> {
  Timer? _timer;
  int _epoch = 0;
  SessionConnection? _connection;

  @override
  Session build() {
    ref.onDispose(() {
      _epoch++;
      _timer?.cancel();
      _connection?.clear();
    });
    return const Session(Site.center, null);
  }

  /// This role picker is only available in the separate local sandbox.
  void login(Site site, Role role) {
    if (ref.read(serverModeProvider)) {
      throw StateError('Anmeldung erforderlich');
    }
    state = Session(site, role);
  }

  void switchSite(Site site) {
    if (state.expired || !state.sites.contains(site)) {
      throw StateError('Keine Standortfreigabe');
    }
    state = Session(site, state.role, grant: state.grant);
  }

  Future<void> authenticate(String name, String password) async {
    if (!ref.read(serverModeProvider) || state.role != null) {
      throw StateError('Keine Anmeldung möglich');
    }
    final epoch = ++_epoch;
    final data = await ref.read(signInRequestProvider)(name.trim(), password);
    final grant = AccessGrant.fromJson(data, () => _expire(epoch));
    if (!ref.mounted || epoch != _epoch) {
      await grant.connection.revoke();
      return;
    }
    final lifetime = grant.expiresAt.difference(DateTime.now());
    if (lifetime <= Duration.zero) {
      await grant.connection.revoke();
      throw const AccessDenied(401);
    }
    _connection = grant.connection;
    _timer = Timer(lifetime, () => _expire(epoch));
    state = Session(grant.sites.first, grant.role, grant: grant);
  }

  void _expire(int epoch) {
    if (!ref.mounted || epoch != _epoch) return;
    _epoch++;
    _timer?.cancel();
    _connection?.clear();
    _connection = null;
    state = const Session(
      Site.center,
      null,
      notice: 'Sitzung beendet. Bitte erneut anmelden.',
    );
  }

  Future<void> checkOnResume() async {
    final grant = state.grant;
    if (grant == null) return;
    final epoch = _epoch;
    if (state.expired) {
      _expire(epoch);
      return;
    }
    try {
      final (_, data) = await grant.connection.request(path: '/api/session');
      final sites = data['sites'];
      if (data['username'] != grant.username ||
          data['role'] != grant.role.name ||
          sites is! List ||
          sites.length != grant.sites.length ||
          !grant.sites.every((s) => sites.contains(s.name))) {
        _expire(epoch);
      }
    } on AccessDenied {
      _expire(epoch);
    } catch (_) {
      // The local deadline still applies while the server is unreachable.
      if (ref.mounted && epoch == _epoch && state.expired) _expire(epoch);
    }
  }

  Future<void> logout() async {
    final epoch = ++_epoch;
    final previous = _connection;
    _timer?.cancel();
    _connection = null;
    state = const Session(Site.center, null);
    if (previous != null &&
        !await previous.revoke() &&
        ref.mounted &&
        epoch == _epoch) {
      state = const Session(
        Site.center,
        null,
        notice:
            'Lokal abgemeldet. Die Serversitzung endet spätestens nach 30 Minuten.',
      );
    }
  }
}

final sessionProvider = NotifierProvider<SessionController, Session>(
  SessionController.new,
);

final connectionProvider = Provider<SessionConnection?>(
  (ref) => ref.watch(sessionProvider.select((s) => s.grant?.connection)),
);
