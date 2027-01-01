import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/data/sync/system_status.dart';
import 'package:mediflow/features/auth/login.dart';

void main() {
  test("Local mode checks assets and SQLite without a server", () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final results = await container.read(probeProvider)();
    expect(results, {Component.assets: true, Component.local: true});
  });
  test('Unreachable API leaves database unknown', () async {
    for (final get in <Future<Map<String, dynamic>> Function()>[
      () async => throw const FormatException(),
      () async => {'database': true},
    ]) {
      expect(await serverChecks(get), {
        Component.api: false,
        Component.database: null,
      });
    }
    expect(
      await serverChecks(
        () async => {'service': 'mediflow', 'database': false},
      ),
      {Component.api: true, Component.database: false},
    );
  });

  test('Repeated failures and missing samples do not signal recovery', () {
    final log = events([
      for (final value in [true, null, false, false])
        (
          time: DateTime(2026),
          checks: <Component, bool?>{Component.database: value},
        ),
    ]).toList();
    expect(log, hasLength(2));
    expect(log.last, contains('wieder verfügbar'));
  });

  test('Only the latest 90 measurements are retained', () async {
    final container = ProviderContainer(
      overrides: [
        probeProvider.overrideWithValue(() async => {Component.api: true}),
      ],
    );
    addTearDown(container.dispose);
    for (var i = 0; i < 95; i++) {
      await container.read(historyProvider.notifier).check();
    }
    expect(container.read(historyProvider), hasLength(90));
  });

  for (final server in [false, true]) {
    testWidgets('Footer, refresh and back (server = $server)', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(server ? 1000 : 320, 850);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var calls = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            serverModeProvider.overrideWithValue(server),
            probeProvider.overrideWithValue(
              () async => {
                server ? Component.api : Component.local: ++calls > 1,
              },
            ),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      final link = find.text('Systemstatus');
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.text('Betrieb eingeschränkt'), findsOneWidget);
      await tester.tap(find.byTooltip('Jetzt prüfen'));
      await tester.pumpAndSettle();
      expect(find.text('Alle Prüfungen erfolgreich'), findsOneWidget);
      expect(find.textContaining('wieder verfügbar'), findsOneWidget);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(calls, 3);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(minutes: 1));
      expect(calls, 3);
      expect(link, findsOneWidget);
    });
  }
}
