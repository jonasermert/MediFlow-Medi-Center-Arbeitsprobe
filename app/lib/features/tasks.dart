import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/workspace.dart';

enum _Filter {
  all('Alle'),
  open('Offen'),
  done('Erledigt');

  const _Filter(this.label);
  final String label;

  bool includes(PracticeTask task) => switch (this) {
    _Filter.all => true,
    _Filter.open => !task.done,
    _Filter.done => task.done,
  };
}

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksState();
}

class _TasksState extends ConsumerState<TasksScreen> {
  _Filter filter = _Filter.all;
  bool saving = false;

  Future<void> _save(
    Future<void> Function() action, {
    bool creating = false,
  }) async {
    if (saving || !ref.read(sessionProvider).canEdit) return;
    setState(() => saving = true);
    try {
      await action();
      if (mounted && creating && filter == _Filter.done) {
        setState(() => filter = _Filter.open);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Die Änderung konnte nicht gespeichert werden.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _add() async {
    var draft = '';
    final title = await showDialog<String>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (_, refresh) => AlertDialog(
          scrollable: true,
          title: const Text('Neue Aufgabe'),
          content: TextField(
            autofocus: true,
            maxLength: 80,
            decoration: const InputDecoration(
              labelText: 'Aufgabe',
              helperText: 'Keine Patientendaten eingeben',
              helperMaxLines: 2,
            ),
            onChanged: (value) => refresh(() => draft = value.trim()),
            onSubmitted: (_) {
              if (draft.isNotEmpty) Navigator.pop(dialog, draft);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: draft.isEmpty
                  ? null
                  : () => Navigator.pop(dialog, draft),
              child: const Text('Anlegen'),
            ),
          ],
        ),
      ),
    );
    if (title != null && mounted) {
      await _save(
        () => ref.read(workspaceProvider).addTask(title),
        creating: true,
      );
    }
  }

  Future<void> _delete(PracticeTask task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: const Text('Aufgabe löschen?'),
        content: Text(task.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) {
      await _save(() => ref.read(workspaceProvider).deleteTask(task.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = ref.watch(sessionProvider).canEdit;
    final tasks = ref.watch(tasksProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Aufgaben')),
      floatingActionButton: canEdit && tasks.hasValue
          ? FloatingActionButton.extended(
              onPressed: saving ? null : _add,
              icon: const Icon(Icons.add),
              label: const Text('Neue Aufgabe'),
            )
          : null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: tasks.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: FilledButton(
                onPressed: () => ref.invalidate(tasksProvider),
                child: const Text('Aufgaben erneut laden'),
              ),
            ),
            data: (items) {
              final visible = items.where(filter.includes).toList();
              final done = items.where((task) => task.done).length;
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
                itemCount: visible.isEmpty ? 2 : visible.length + 1,
                itemBuilder: (_, index) {
                  if (index == 0) {
                    return _Summary(
                      done: done,
                      total: items.length,
                      filter: filter,
                      select: (next) => setState(() => filter = next),
                    );
                  }
                  if (visible.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(switch (filter) {
                        _Filter.all => 'Noch keine Aufgaben angelegt.',
                        _Filter.open => 'Keine offenen Aufgaben.',
                        _Filter.done => 'Noch keine Aufgaben erledigt.',
                      }, textAlign: TextAlign.center),
                    );
                  }
                  final task = visible[index - 1];
                  return Card.filled(
                    key: ValueKey(task.id),
                    child: Row(
                      children: [
                        Expanded(
                          child: CheckboxListTile(
                            controlAffinity: ListTileControlAffinity.leading,
                            value: task.done,
                            title: Text(
                              task.title,
                              style: TextStyle(
                                decoration: task.done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            onChanged: !canEdit || saving
                                ? null
                                : (value) {
                                    if (value != null) {
                                      _save(
                                        () => ref
                                            .read(workspaceProvider)
                                            .toggle(task.id, value),
                                      );
                                    }
                                  },
                          ),
                        ),
                        if (canEdit)
                          IconButton(
                            tooltip: 'Aufgabe löschen',
                            onPressed: saving ? null : () => _delete(task),
                            icon: const Icon(Icons.delete_outline),
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.done,
    required this.total,
    required this.filter,
    required this.select,
  });

  final int done;
  final int total;
  final _Filter filter;
  final ValueChanged<_Filter> select;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$done von $total erledigt',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  semanticsLabel: 'Fortschritt',
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                  value: total == 0 ? 0 : done / total,
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Wrap(
            spacing: 8,
            children: [
              for (final item in _Filter.values)
                ChoiceChip(
                  label: Text(item.label),
                  selected: item == filter,
                  onSelected: (_) => select(item),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
