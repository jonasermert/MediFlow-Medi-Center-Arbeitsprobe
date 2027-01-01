import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/auth/accounts.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/features/auth/accounts.dart';

const _manager = (
  username: 'leitung',
  role: Role.manager,
  site: null,
  active: true,
  revision: 1,
);
const _desk = (
  username: 'testplatz',
  role: Role.reception,
  site: Site.north,
  active: true,
  revision: 3,
);

class _Directory implements AccountDirectory {
  var reads = 0;
  bool conflict = false;
  ManagedAccount? saved;

  @override
  Future<List<ManagedAccount>> list() async {
    reads++;
    return [_manager, saved ?? _desk];
  }

  @override
  Future<void> save(ManagedAccount account, {String? password}) async {
    if (conflict) throw const AccountConflict(false);
    expect(password != null, account.revision == 0);
    saved = account;
  }
}

Future<_Directory> _open(
  WidgetTester tester, {
  Role role = Role.manager,
  bool local = false,
}) async {
  final api = _Directory();
  final desk = ProviderContainer(
    overrides: [
      serverModeProvider.overrideWithValue(!local),
      directoryProvider.overrideWithValue(api),
      signInRequestProvider.overrideWithValue(
        (name, _) async => {
          'username': name,
          'role': role.name,
          'sites': ['center', if (role == Role.manager) 'north'],
          'token': 'a' * 64,
          'expiresAt': DateTime.now()
              .add(const Duration(minutes: 5))
              .millisecondsSinceEpoch,
        },
      ),
    ],
  );
  addTearDown(desk.dispose);
  final session = desk.read(sessionProvider.notifier);
  if (local) {
    session.login(Site.center, role);
  } else {
    await session.authenticate('leitung', 'demo');
  }
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: desk,
      child: const MaterialApp(home: AccountsScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

Future<void> closeDesk(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(minutes: 6));
}

void main() {
  for (final config in [
    (Role.guest, false),
    (Role.reception, false),
    (Role.manager, true),
  ]) {
    testWidgets('No account access for $config', (tester) async {
      final api = await _open(tester, role: config.$1, local: config.$2);
      expect(find.text('Konto anlegen'), findsNothing);
      expect(api.reads, 0);
      await closeDesk(tester);
    });
  }

  testWidgets('Own account is locked, deactivation retains site and revision', (
    tester,
  ) async {
    final api = await _open(tester);
    await tester.tap(find.text('leitung'));
    await tester.pumpAndSettle();
    expect(find.text('Konto aktiv'), findsNothing);
    await tester.tap(find.text('testplatz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konto aktiv'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konto deaktivieren'));
    await tester.pumpAndSettle();
    expect(api.saved?.active, isFalse);
    expect(api.saved?.site, Site.north);
    expect(api.saved?.revision, 3);
    expect(find.textContaining('Deaktiviert'), findsOneWidget);
    await closeDesk(tester);
  });

  testWidgets('Create validates input and manager scope', (tester) async {
    final api = await _open(tester);
    await tester.tap(find.text('Konto anlegen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(api.saved, isNull);
    await tester.enterText(find.byType(TextFormField).first, 'demo-neu');
    await tester.enterText(find.byType(TextFormField).last, 'x' * 16);
    await tester.tap(find.text('Gast'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Praxisleitung').last);
    await tester.pumpAndSettle();
    expect(find.text('Standort'), findsNothing);
    await tester.ensureVisible(find.text('Speichern'));
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(api.saved?.role, Role.manager);
    expect(api.saved?.site, isNull);
    expect(api.saved?.username, 'demo-neu');
    await closeDesk(tester);
  });

  testWidgets('Stale changes require reopening', (tester) async {
    final api = await _open(tester);
    api.conflict = true;
    await tester.tap(find.text('testplatz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(find.textContaining('neu öffnen'), findsOneWidget);
    expect(api.saved, isNull);
    await closeDesk(tester);
  });
}
