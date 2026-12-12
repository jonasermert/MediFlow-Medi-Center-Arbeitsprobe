import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/practice.dart';
import '../../data/workspace.dart';
import 'profile.dart';

class PatientsScreen extends ConsumerStatefulWidget {
  const PatientsScreen({super.key});

  @override
  ConsumerState<PatientsScreen> createState() => _PatientsState();
}

class _PatientsState extends ConsumerState<PatientsScreen> {
  String query = '';

  Future<void> edit([Patient? patient]) async {
    var name = patient?.name ?? '';
    final result = await showDialog<String>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text(
            patient == null ? 'Demoprofil anlegen' : 'Profil bearbeiten',
          ),
          content: TextFormField(
            initialValue: name,
            maxLength: 80,
            decoration: const InputDecoration(labelText: 'Fiktiver Name'),
            onChanged: (value) => refresh(() => name = value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: name.trim().isEmpty
                  ? null
                  : () => Navigator.pop(dialog, name),
              child: const Text('Speichern'),
            ),
          ],
        ),
      ),
    );
    if (result != null && mounted) {
      await change((db) => db.save(result, id: patient?.id));
    }
  }

  Future<void> change(Future<void> Function(Practice) action) async {
    if (!ref.read(sessionProvider).canEdit) return;
    try {
      await action(ref.read(databaseProvider));
      if (mounted) ref.invalidate(patientsProvider);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Änderung konnte nicht gespeichert werden.'),
          ),
        );
      }
    }
  }

  Future<void> remove(Patient patient) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Demoprofil löschen?'),
        content: Text(
          '${patient.name}\nTermine bleiben ohne Profilzuordnung erhalten.',
        ),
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
    if (yes == true && mounted) {
      await change((db) => db.remove(patient.id));
      if (mounted) ref.invalidate(appointmentsProvider);
    }
  }

  Future<void> openProfile(Patient patient) async {
    final requestedEdit = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PatientProfile(patient: patient)),
    );
    if (mounted && requestedEdit == true && ref.read(sessionProvider).canEdit) {
      await edit(patient);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Patientenkartei')),
    floatingActionButton: !ref.watch(sessionProvider).canEdit
        ? null
        : FloatingActionButton.extended(
            onPressed: () => edit(),
            label: const Text('Anlegen'),
            icon: const Icon(Icons.add),
          ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  labelText: 'Profile suchen',
                  helperText: 'Nur fiktive Namen verwenden',
                ),
                onChanged: (value) =>
                    setState(() => query = value.trim().toLowerCase()),
              ),
            ),
            Expanded(
              child: ref
                  .watch(patientsProvider)
                  .when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => Center(
                      child: FilledButton(
                        onPressed: () => ref.invalidate(patientsProvider),
                        child: const Text('Erneut laden'),
                      ),
                    ),
                    data: (all) {
                      final rows = all
                          .where((p) => p.name.toLowerCase().contains(query))
                          .toList();
                      if (rows.isEmpty) {
                        return const Center(
                          child: Text('Keine passenden Profile'),
                        );
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                        itemCount: rows.length,
                        itemBuilder: (_, i) {
                          final patient = rows[i];
                          return Card.filled(
                            child: ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.person_outline),
                              ),
                              title: Text(patient.name),
                              subtitle: Text('Demo · ${patient.id}'),
                              onTap: () => openProfile(patient),
                              trailing: !ref.watch(sessionProvider).canEdit
                                  ? null
                                  : IconButton(
                                      tooltip: 'Profil löschen',
                                      onPressed: () => remove(patient),
                                      icon: const Icon(Icons.delete_outline),
                                    ),
                            ),
                          );
                        },
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    ),
  );
}
