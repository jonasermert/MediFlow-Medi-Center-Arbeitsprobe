import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/domain/booking_schedule.dart';

void main() {
  test('removing owners leaves tasks and bookings intact', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final session = c.read(sessionProvider.notifier);
    session.login(Site.center, Role.reception);
    final service = c.read(workspaceProvider);
    await service.addStaff('Demo');
    final owner = (await c.read(
      staffProvider.future,
    )).singleWhere((s) => s.name == 'Demo');
    final task = (await c.read(tasksProvider.future)).first;
    await service.assign(task.id, owner.id);
    expect((await c.read(tasksProvider.future)).first.staffId, owner.id);
    await service.renameStaff(owner.id, 'Test');
    await service.removeStaff(owner.id);
    expect((await c.read(tasksProvider.future)).first.staffId, isNull);
    final patient = (await c.read(patientsProvider.future)).first;
    final tomorrow = PracticeTime.midnight(PracticeTime.now(), offset: 1);
    await service.book(
      'Demo',
      appointmentSchedule.slots(tomorrow).first,
      patientId: patient.id,
    );
    expect(
      (await c.read(appointmentsProvider.future)).single.patientId,
      patient.id,
    );
    await c.read(databaseProvider).remove(patient.id);
    c.invalidate(appointmentsProvider);
    expect(
      (await c.read(appointmentsProvider.future)).single.patientId,
      isNull,
    );
    session.login(Site.center, Role.guest);
    await expectLater(service.addStaff('Test'), throwsStateError);
  });
}
