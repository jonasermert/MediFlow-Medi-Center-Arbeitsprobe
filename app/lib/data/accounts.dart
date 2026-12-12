import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session.dart';

typedef ManagedAccount = ({
  String username,
  Role role,
  Site? site,
  bool active,
  int revision,
});

ManagedAccount parseAccount(Object? raw) {
  if (raw case {
    'username': String username,
    'role': String role,
    'scope': String scope,
    'active': bool active,
    'revision': int revision,
  } when username.isNotEmpty && revision > 0) {
    final parsed = Role.values.byName(role);
    if ((parsed == Role.manager) == (scope == 'both')) {
      return (
        username: username,
        role: parsed,
        site: scope == 'both' ? null : Site.values.byName(scope),
        active: active,
        revision: revision,
      );
    }
  }
  throw const FormatException('Ungültiges Konto');
}

class AccountConflict implements Exception {
  const AccountConflict(this.duplicate);
  final bool duplicate;
}

abstract interface class AccountDirectory {
  Future<List<ManagedAccount>> list();
  Future<void> save(ManagedAccount account, {String? password});
}

class _ServerDirectory implements AccountDirectory {
  const _ServerDirectory(this.grant);
  final AccessGrant grant;

  @override
  Future<List<ManagedAccount>> list() async {
    final items = <String, ManagedAccount>{};
    while (true) {
      final (_, body) = await grant.connection.request(
        path: '/api/accounts',
        query: items.isEmpty ? null : {'after': items.keys.last},
      );
      final page = body['accounts'];
      if (page is! List ||
          body['more'] is! bool ||
          (body['more'] == true && page.isEmpty)) {
        throw const FormatException();
      }
      for (final row in page) {
        final account = parseAccount(row);
        if (items.containsKey(account.username)) throw const FormatException();
        items[account.username] = account;
      }
      if (body['more'] == false) return List.unmodifiable(items.values);
    }
  }

  @override
  Future<void> save(ManagedAccount account, {String? password}) async {
    final (code, body) = await grant.connection.request(
      path: '/api/accounts',
      payload: {
        'username': account.username,
        'role': account.role.name,
        'scope': account.site?.name ?? 'both',
        if (password != null)
          'password': password
        else ...{
          'active': account.active,
          'revision': account.revision,
        },
      },
    );
    if (code == 409) throw AccountConflict(body['error'] == 'duplicate');
    if (body['saved'] != true) throw const FormatException();
  }
}

final directoryProvider = Provider.autoDispose<AccountDirectory>((ref) {
  final session = ref.watch(sessionProvider);
  if (!session.canManageAccounts) throw StateError('Keine Berechtigung');
  return _ServerDirectory(session.grant!);
});

final accountsProvider = FutureProvider.autoDispose<List<ManagedAccount>>(
  (ref) => ref.watch(directoryProvider).list(),
);
