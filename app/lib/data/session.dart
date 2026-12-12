import 'package:flutter_riverpod/flutter_riverpod.dart';

enum Site {
  center('Nürnberg Mitte'),
  north('Nürnberg Nord');

  const Site(this.label);
  final String label;
}

enum Role {
  reception('Empfang'),
  guest('Gast');

  const Role(this.label);
  final String label;
}

class Session {
  const Session(this.site, this.role);
  final Site site;
  final Role? role;
  bool get canEdit => role == Role.reception;
}

class SessionController extends Notifier<Session> {
  @override
  Session build() => const Session(Site.center, null);
  void login(Site site, Role role) => state = Session(site, role);
  void logout() => state = const Session(Site.center, null);
}

final sessionProvider = NotifierProvider<SessionController, Session>(
  SessionController.new,
);
