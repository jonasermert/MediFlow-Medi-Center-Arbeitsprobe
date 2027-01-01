import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/features/patients/screen.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('scroll a populated MediFlow directory', (tester) async {
    final c = ProviderContainer(
      overrides: [
        patientsProvider.overrideWith(
          (_) async => List<Patient>.generate(
            1000,
            (i) =>
                (id: i + 1, name: 'Demo ${(i + 1).toString().padLeft(4, '0')}'),
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.read(sessionProvider.notifier).login(Site.center, Role.reception);
    const controlled = bool.fromEnvironment('BENCH_PHONE');
    const phone = Size(390, 640);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(
          home: controlled
              ? Center(
                  child: SizedBox(
                    width: 390,
                    height: 640,
                    child: PatientsScreen(),
                  ),
                )
              : PatientsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (controlled) {
      expect(tester.getSize(find.byType(PatientsScreen)), phone);
    }
    expect(find.text('Demo 0001'), findsOneWidget);
    final list = find.byType(ListView);
    Future<void> swipe(double dy) async {
      await tester.fling(list, Offset(0, dy), 1350);
      await tester.pumpAndSettle();
    }

    await swipe(-180);
    await swipe(180);
    await binding.watchPerformance(() async {
      for (var i = 0; i < 5; i++) {
        await swipe(-260);
      }
    }, reportKey: 'profiles');
    expect(find.text('Demo 0001'), findsNothing);
  });
}
