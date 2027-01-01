import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/domain/booking_schedule.dart';
import 'package:mediflow/features/appointments/booking.dart';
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
                staffId: null,
                durationMinutes: 30,
                status: BookingStatus.local,
                progress: AppointmentProgress.scheduled,
                seriesId: null,
                seriesIndex: null,
                seriesCount: null,
              ),
              (
                id: 2,
                title: 'Später',
                start: now.add(const Duration(days: 1)),
                patientId: 2,
                staffId: null,
                durationMinutes: 30,
                status: BookingStatus.local,
                progress: AppointmentProgress.scheduled,
                seriesId: null,
                seriesIndex: null,
                seriesCount: null,
              ),
              (
                id: 3,
                title: 'Anderes Profil',
                start: now,
                patientId: 3,
                staffId: null,
                durationMinutes: 30,
                status: BookingStatus.local,
                progress: AppointmentProgress.scheduled,
                seriesId: null,
                seriesIndex: null,
                seriesCount: null,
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
                staffId: null,
                durationMinutes: 30,
                status: BookingStatus.local,
                progress: AppointmentProgress.scheduled,
                seriesId: null,
                seriesIndex: null,
                seriesCount: null,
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

  testWidgets(
    'Buchung bleibt bei schmalem Fenster, großer Schrift und Tastatur erreichbar',
    (tester) async {
      final tomorrow = PracticeTime.midnight(PracticeTime.now(), offset: 1);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => FilledButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => BookingDialog(day: tomorrow, occupied: []),
                ),
                child: const Text('Termin anlegen'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Termin anlegen'));
      await tester.pumpAndSettle();

      final slot = find.text('08:30');
      await tester.ensureVisible(slot);
      await tester.tap(slot);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Fiktiver Termin');
      await tester.pumpAndSettle();

      final save = find.widgetWithText(FilledButton, 'Speichern');
      expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(find.byType(BookingDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
