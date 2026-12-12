import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/domain/booking_schedule.dart';
import 'package:mediflow/features/booking.dart';
import 'package:mediflow/features/patients/profile.dart';

void main() {
  testWidgets(
    'a guest sees only linked appointments in the relevant sections',
    (tester) async {
      final now = PracticeTime.now();
      final container = ProviderContainer(
        overrides: [
          appointmentsProvider.overrideWith(
            (_) async => <Appointment>[
              (
                id: 1,
                title: 'Früher',
                start: now.subtract(const Duration(days: 1)),
                patientId: 2,
                status: BookingStatus.local,
              ),
              (
                id: 2,
                title: 'Später',
                start: now.add(const Duration(days: 1)),
                patientId: 2,
                status: BookingStatus.local,
              ),
              (
                id: 3,
                title: 'Anderes Profil',
                start: now,
                patientId: 3,
                status: BookingStatus.local,
              ),
            ],
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(sessionProvider.notifier).login(Site.center, Role.guest);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: PatientProfile(patient: (id: 2, name: 'Demo')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final divider = tester.getCenter(find.text('Terminhistorie')).dy;
      expect(tester.getCenter(find.text('Später')).dy, lessThan(divider));
      expect(tester.getCenter(find.text('Früher')).dy, greaterThan(divider));
      expect(find.text('Anderes Profil'), findsNothing);
      expect(find.byTooltip('Profil bearbeiten'), findsNothing);
    },
  );

  testWidgets('a booking requires a title and an unoccupied half-hour', (
    tester,
  ) async {
    final tomorrow = PracticeTime.midnight(PracticeTime.now(), offset: 1);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookingDialog(
            day: tomorrow,
            occupied: [
              (
                id: 1,
                title: 'Demo',
                start: PracticeTime.at(
                  tomorrow.year,
                  tomorrow.month,
                  tomorrow.day,
                  8,
                ),
                patientId: null,
                status: BookingStatus.local,
              ),
            ],
          ),
        ),
      ),
    );
    final save = find.widgetWithText(FilledButton, 'Speichern');
    expect(find.text('08:00'), findsNothing);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.tap(find.text('08:30'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'Demo');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
  });
}
