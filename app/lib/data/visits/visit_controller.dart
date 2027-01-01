import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../practice.dart';
import 'visits.dart';
import '../workspace.dart';

final visitsProvider = FutureProvider.autoDispose<List<Visit>>((ref) {
  if (!ref.watch(sessionProvider).canEdit) return const [];
  return ref.watch(databaseProvider).activeVisits();
});

final visitControllerProvider = Provider(
  (ref) => VisitController(ref, ref.watch(sessionProvider)),
);

class VisitController {
  VisitController(this.ref, this.session);
  final Ref ref;
  final Session session;
  String get actor => session.grant?.username ?? session.role!.label;
  Future<void> _run(Future<void> Function(Practice) command) async {
    if (!ref.mounted ||
        !session.canEdit ||
        !session.sites.contains(session.site) ||
        !identical(session, ref.read(sessionProvider))) {
      throw const FormatException('Sitzung abgelaufen.');
    }
    await command(ref.read(databaseProvider));
    if (!ref.mounted) return;
    ref.invalidate(visitsProvider);
    ref.invalidate(appointmentsProvider);
    ref.invalidate(appointmentStatusHistoryProvider);
  }

  Future<void> arrive(int patient, int? booking, VisitArea area) =>
      _run((db) => db.checkIn(patient, booking, area, actor));
  Future<void> organize(Visit visit, {VisitArea? area, bool? priority}) =>
      _run((db) => db.organize(visit, area: area, priority: priority));
  Future<void> advance(Visit v, VisitStage stage) =>
      _run((db) => db.advanceVisit(v, stage, actor));
}
