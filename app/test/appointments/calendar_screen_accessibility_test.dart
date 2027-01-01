import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/appointments/booking_clock.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/domain/booking_schedule.dart';
import 'package:mediflow/features/appointments/screen.dart';
import 'package:mediflow/features/appointments/booking.dart';

void main() {
  testWidgets('Team calendar returns to the booking button with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final desk = ProviderContainer(
      overrides: [
        appointmentsProvider.overrideWith(
          (_) async => <Appointment>[
            (
              id: 1,
              title: 'Rücksprache',
              start: PracticeTime.at(2026, 3, 29, 10),
              patientId: null,
              staffId: null,
              durationMinutes: 60,
              seriesId: null,
              seriesIndex: null,
              seriesCount: null,
              status: BookingStatus.local,
              progress: AppointmentProgress.inProgress,
            ),
          ],
        ),
        bookingNowProvider.overrideWith((_) => PracticeTime.at(2026, 3, 29, 7)),
      ],
    );
    addTearDown(desk.dispose);
    desk.read(sessionProvider.notifier).login(Site.center, Role.manager);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: desk,
        child: MaterialApp(
          builder: (context, body) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(2)),
            child: body!,
          ),
          home: const AppointmentsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final north = find.byKey(const ValueKey('calendar-north'));
    await tester.ensureVisible(north);
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        RegExp('Nürnberg Nord, Sonntag, 29. März 2026, Teamkalender'),
      ),
      findsOneWidget,
    );
    await tester.tap(north);
    await tester.pumpAndSettle();
    expect(desk.read(sessionProvider).site, Site.north);
    final create = find.text('Termin anlegen');
    await tester.ensureVisible(create);
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(find.byType(BookingDialog), findsOneWidget);
    await tester.ensureVisible(find.text('08:00'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        RegExp(
          'Frei, Nürnberg Nord, Sonntag, 29. März 2026, 08:00 bis 08:30 Uhr',
        ),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(find.byType(BookingDialog), findsNothing);
    expect(Focus.of(tester.element(create)).hasFocus, isTrue);
    await tester.ensureVisible(find.text('In Bearbeitung'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('10:00 bis 11:00 Uhr, 60 Minuten')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
