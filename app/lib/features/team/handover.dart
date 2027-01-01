import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../data/visits/handover.dart';
import '../../data/visits/handover_controller.dart';
import '../../data/auth/session.dart';
import '../../domain/booking_schedule.dart';

class HandoverScreen extends ConsumerWidget {
  const HandoverScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Schichtübergabe'),
        actions: [
          if (session.canEdit)
            IconButton(
              tooltip: 'Vorschau aktualisieren',
              onPressed: ref.read(handoverProvider).refresh,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: session.canEdit
          ? SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: _ShiftView(key: ObjectKey(session), session: session),
                ),
              ),
            )
          : const Center(child: Text('Keine Berechtigung')),
    );
  }
}

class _ShiftView extends ConsumerStatefulWidget {
  const _ShiftView({super.key, required this.session});
  final Session session;
  @override
  ConsumerState<_ShiftView> createState() => _ShiftViewState();
}

class _ShiftViewState extends ConsumerState<_ShiftView> {
  final note = TextEditingController();
  bool busy = false;
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> run(
    Future<void> Function() command, {
    bool creating = false,
  }) async {
    if (busy || !identical(ref.read(sessionProvider), widget.session)) return;
    setState(() => busy = true);
    String message;
    try {
      await command();
      if (!mounted) return;
      if (creating) note.clear();
      message = creating ? 'Übergabe gespeichert.' : 'Übernahme bestätigt.';
    } catch (e) {
      message = e is FormatException ? e.message : 'Speichern fehlgeschlagen.';
    }
    if (!mounted) return;
    setState(() => busy = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String stamp(DateTime date) => slotKey(date).replaceFirst('T', ' ');
  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(handoverProvider);
    final preview = ref.watch(shiftPreviewProvider);
    final history = ref.watch(historyProvider);
    Widget retry() => TextButton(
      onPressed: controller.refresh,
      child: const Text('Erneut laden'),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          widget.session.site.label,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const Text('Stand auf diesem Gerät. Nur erfundene Angaben eintragen.'),
        const SizedBox(height: 12),
        preview.when(
          skipLoadingOnRefresh: false,
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => retry(),
          data: (items) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Items(items),
              TextField(
                controller: note,
                enabled: !busy,
                maxLength: 500,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Notiz für die nächste Schicht',
                  border: OutlineInputBorder(),
                ),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.save_outlined),
                label: const Text('Übergabe speichern'),
                onPressed: busy
                    ? null
                    : () => run(
                        () => controller.save(note.text, items),
                        creating: true,
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text('Verlauf', style: Theme.of(context).textTheme.titleLarge),
        history.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => retry(),
          data: (rows) => Column(
            children: [
              if (rows.isEmpty) const Text('Noch keine Übergaben vorhanden.'),
              for (final h in rows)
                Card(
                  child: ExpansionTile(
                    key: PageStorageKey('${widget.session.site.name}-${h.id}'),
                    title: Text('#${h.id} · ${stamp(h.created)} · ${h.author}'),
                    subtitle: Text(
                      h.confirmedAt == null
                          ? 'Übernahme offen'
                          : 'Bestätigt von ${h.confirmedBy} · ${stamp(PracticeTime.fromEpoch(h.confirmedAt!))}',
                    ),
                    childrenPadding: const EdgeInsets.all(12),
                    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (h.note.isNotEmpty) Text(h.note),
                      _Items(h.items),
                      if (h.confirmedAt == null)
                        FilledButton.tonal(
                          onPressed: busy
                              ? null
                              : () => run(() => controller.confirm(h.id)),
                          child: const Text('Übernahme bestätigen'),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Items extends StatelessWidget {
  const _Items(this.items);
  final ShiftItems items;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final group in items.entries) ...[
        Text(
          '${group.key} · ${group.value.length}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        for (final entry in group.value)
          Padding(padding: const EdgeInsets.only(top: 4), child: Text(entry)),
        const SizedBox(height: 14),
      ],
    ],
  );
}
