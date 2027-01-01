import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/features/team/reminders.dart';

void main() {
  const channel = MethodChannel('dev.ermert.mediflow/reminders');

  testWidgets('shows blocked permission and refreshes after app resume', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var status = <String, Object?>{
      'available': true,
      'permissionGranted': false,
      'scheduled': false,
      'problem': 'permission',
    };
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'status');
      return status;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(sessionProvider.notifier).login(Site.center, Role.reception);
    final appointment = (
      id: 1,
      title: 'Fiktiver Termin',
      start: DateTime.now().add(const Duration(hours: 2)),
      patientId: null,
      staffId: null,
      durationMinutes: 30,
      status: BookingStatus.local,
      progress: AppointmentProgress.scheduled,
      seriesId: null,
      seriesIndex: null,
      seriesCount: null,
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(body: ReminderButton(appointment: appointment)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    const blocked =
        'Benachrichtigungen sind in den Geräteeinstellungen blockiert.';
    expect(find.byIcon(Icons.notifications_off_outlined), findsOneWidget);
    expect(find.bySemanticsLabel(blocked), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<bool>));
    await tester.pumpAndSettle();
    expect(find.text(blocked), findsOneWidget);

    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    status = {
      'available': true,
      'permissionGranted': true,
      'scheduled': true,
      'problem': null,
    };
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.notifications_active_outlined), findsOneWidget);
  });
}
