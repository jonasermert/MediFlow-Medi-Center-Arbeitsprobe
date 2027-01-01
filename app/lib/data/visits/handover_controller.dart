import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'handover.dart';
import '../practice.dart';
import '../auth/session.dart';

final shiftPreviewProvider = FutureProvider.autoDispose<ShiftItems>((ref) {
  if (!ref.watch(sessionProvider).canEdit) return const {};
  return ref.watch(databaseProvider).shiftItems();
});
final historyProvider = FutureProvider.autoDispose<List<Handover>>((ref) {
  if (!ref.watch(sessionProvider).canEdit) return const [];
  return ref.watch(databaseProvider).shiftHistory();
});
final handoverProvider = Provider(
  (ref) => ShiftController(ref, ref.watch(sessionProvider)),
);

class ShiftController {
  ShiftController(this.ref, this.session);
  final Ref ref;
  final Session session;
  String get actor => session.grant?.username ?? session.role!.label;
  Practice get _db {
    if (!ref.mounted ||
        !session.canEdit ||
        !session.sites.contains(session.site) ||
        !identical(ref.read(sessionProvider), session)) {
      throw const FormatException('Sitzung oder Standort gewechselt.');
    }
    return ref.read(databaseProvider);
  }

  Future<void> save(String note, ShiftItems preview) async {
    try {
      await _db.createHandover(actor, note, preview);
    } finally {
      refresh();
    }
  }

  Future<void> confirm(int id) async {
    try {
      await _db.confirmHandover(id, actor);
    } finally {
      refresh();
    }
  }

  void refresh() {
    if (!ref.mounted) return;
    ref.invalidate(historyProvider);
    ref.invalidate(shiftPreviewProvider);
  }
}
