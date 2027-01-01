import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/workspace.dart';

class StaffScreen extends ConsumerStatefulWidget {
  const StaffScreen({super.key});

  @override
  ConsumerState<StaffScreen> createState() => _StaffState();
}

class _StaffState extends ConsumerState<StaffScreen> {
  bool saving = false;

  Future<void> _save(Future<void> Function() action) async {
    if (saving || !ref.read(sessionProvider).canEdit) return;
    setState(() => saving = true);
    try {
      await action();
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

  Future<void> _edit([StaffMember? member]) async {
    var name = member?.name ?? '';
    final result = await showDialog<String>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (_, refresh) => AlertDialog(
          scrollable: true,
          title: Text(
            member == null ? 'Teammitglied hinzufügen' : 'Name ändern',
          ),
          content: TextFormField(
            initialValue: name,
            autofocus: true,
            maxLength: 60,
            decoration: const InputDecoration(labelText: 'Fiktiver Name'),
            onChanged: (value) => refresh(() => name = value.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: name.isEmpty || name == member?.name
                  ? null
                  : () => Navigator.pop(dialog, name),
              child: const Text('Speichern'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    await _save(() {
      final service = ref.read(workspaceProvider);
      return member == null
          ? service.addStaff(result)
          : service.renameStaff(member.id, result);
    });
  }

  Future<void> _remove(StaffMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: const Text('Teammitglied entfernen?'),
        content: Text(
          '${member.name} verlässt das Team. Zugewiesene Aufgaben bleiben erhalten und können neu verteilt werden.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Entfernen'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) {
      await _save(() => ref.read(workspaceProvider).removeStaff(member.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final staff = ref.watch(staffProvider);
    final tasks = ref.watch(tasksProvider).asData?.value;
    final counts = <int, int>{};
    for (final task in tasks ?? const <PracticeTask>[]) {
      final id = task.staffId;
      if (id != null && !task.done) counts[id] = (counts[id] ?? 0) + 1;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Team')),
      floatingActionButton: session.canEdit && staff.hasValue
          ? FloatingActionButton.extended(
              label: const Text('Mitglied hinzufügen'),
              icon: const Icon(Icons.person_add_outlined),
              onPressed: saving ? null : () => _edit(),
            )
          : null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: staff.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: FilledButton(
                onPressed: () => ref.invalidate(staffProvider),
                child: const Text('Team erneut laden'),
              ),
            ),
            data: (members) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
              children: [
                ListTile(
                  title: Text(
                    session.site.label,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  subtitle: Text(
                    session.canEdit
                        ? 'Nur fiktive Namen verwenden.'
                        : 'Gastzugang · Nur ansehen',
                  ),
                ),
                if (members.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'An diesem Standort ist noch kein Team hinterlegt.',
                    ),
                  ),
                for (final member in members)
                  Card.filled(
                    child: ListTile(
                      key: ValueKey(member.id),
                      leading: const CircleAvatar(
                        child: Icon(Icons.person_outline),
                      ),
                      title: Text(member.name),
                      subtitle: Text(
                        'Team · ${member.id}   ·   ${tasks == null ? 'Aufgaben unbekannt' : '${counts[member.id] ?? 0} offen'}',
                      ),
                      trailing: session.canEdit
                          ? PopupMenuButton<String>(
                              enabled: !saving,
                              tooltip: 'Mitglied bearbeiten',
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'rename',
                                  child: Text('Name ändern'),
                                ),
                                PopupMenuItem(
                                  value: 'remove',
                                  child: Text('Entfernen'),
                                ),
                              ],
                              onSelected: (action) {
                                if (action == 'rename') {
                                  _edit(member);
                                } else {
                                  _remove(member);
                                }
                              },
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
