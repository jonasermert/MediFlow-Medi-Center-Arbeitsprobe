import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/features/patients/directory.dart';
import 'package:mediflow/features/patients/screen.dart';

Future<ProviderContainer> openDirectory(
  WidgetTester tester, {
  Role role = Role.reception,
  double width = 400,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 860);
  addTearDown(tester.view.reset);
  final c = ProviderContainer();
  addTearDown(c.dispose);
  c.read(sessionProvider.notifier).login(Site.center, role);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(home: PatientsScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  test('search reuses the full list and resolves duplicate aliases by ID', () {
    const profiles = <Patient>[
      (id: 1, name: 'Mira Demo'),
      (id: 10, name: 'Mira Demo'),
    ];
    expect(matchingProfiles(profiles, '  '), same(profiles));
    expect(matchingProfiles(profiles, 'mIrA '), hasLength(2));
    expect(matchingProfiles(profiles, ' #1 ').single.id, 1);
    expect(matchingProfiles(profiles, '#x'), isEmpty);
  });

  testWidgets(
    'selection and filter survive unfolding, then back restores the list',
    (tester) async {
      await openDirectory(tester);
      await tester.enterText(find.byType(TextField), '#1');
      await tester.pumpAndSettle();
      expect(find.text('Timo Muster'), findsNothing);
      await tester.tap(find.text('Mira Demo'));
      await tester.pumpAndSettle();
      expect(find.text('Terminhistorie'), findsOneWidget);
      expect(find.text('Patientenkartei'), findsNothing);
      tester.view.physicalSize = const Size(920, 860);
      await tester.pumpAndSettle();
      expect(find.text('Patientenkartei'), findsOneWidget);
      expect(find.text('Mira Demo'), findsNWidgets(2));
      tester.view.physicalSize = const Size(390, 860);
      await tester.pumpAndSettle();
      expect(find.text('Terminhistorie'), findsOneWidget);
      await tester.tap(find.byTooltip('Zur Kartei'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '#1',
      );
      await tester.tap(find.byTooltip('Suche löschen'));
      await tester.pumpAndSettle();
      expect(find.text('Timo Muster'), findsOneWidget);
    },
  );

  testWidgets(
    'a profile booking is linked, appears in history view and survives unlinking',
    (tester) async {
      final c = await openDirectory(tester);
      await tester.tap(find.text('Mira Demo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Termin planen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weiter'));
      await tester.pumpAndSettle();
      expect(find.text('#1 · Mira Demo'), findsOneWidget);
      expect(find.text('Ohne Zuordnung'), findsNothing);
      await tester.enterText(find.byType(TextField), 'Demo A');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('08:00'));
      await tester.tap(find.text('08:00'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();
      expect(find.text('Demo A'), findsOneWidget);
      expect(c.read(appointmentsProvider).requireValue.single.patientId, 1);
      await tester.tap(find.byTooltip('Profil löschen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Löschen'));
      await tester.pumpAndSettle();
      expect(find.text('Mira Demo'), findsNothing);
      // Keep an active subscriber while the reloaded data is resolved.
      final sub = c.listen(appointmentsProvider, (_, _) {});
      await tester.pumpAndSettle();
      expect(sub.read().requireValue.single.patientId, isNull);
      sub.close();
    },
  );

  testWidgets(
    'guest details have no writes and a site change clears the selection',
    (tester) async {
      final c = await openDirectory(tester, role: Role.guest, width: 900);
      expect(find.byTooltip('Demoprofil anlegen'), findsNothing);
      await tester.tap(find.text('Mira Demo'));
      await tester.pumpAndSettle();
      expect(find.text('Terminhistorie'), findsOneWidget);
      expect(find.byTooltip('Profil löschen'), findsNothing);
      expect(find.byTooltip('Profil bearbeiten'), findsNothing);
      expect(find.text('Termin planen'), findsNothing);
      c.read(sessionProvider.notifier).login(Site.north, Role.guest);
      await tester.pumpAndSettle();
      expect(find.text('Terminhistorie'), findsNothing);
      expect(find.text('Mira Demo'), findsOneWidget);
    },
  );
}
