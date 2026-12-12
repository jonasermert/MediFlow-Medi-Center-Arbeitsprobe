import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/practice.dart';
import '../../data/workspace.dart';
import 'directory.dart';
import 'profile.dart';

class PatientsScreen extends ConsumerWidget {
  const PatientsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final site = ref.watch(sessionProvider.select((s) => s.site));
    return _DirectoryWorkspace(key: ValueKey(site));
  }
}

class _DirectoryWorkspace extends ConsumerStatefulWidget {
  const _DirectoryWorkspace({super.key});
  @override
  ConsumerState<_DirectoryWorkspace> createState() => _PatientsState();
}

class _PatientsState extends ConsumerState<_DirectoryWorkspace> {
  final search = TextEditingController();
  final scroll = ScrollController();
  int? selectedId;

  @override
  void dispose() {
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  void closeProfile() => setState(() => selectedId = null);
  void filter() {
    if (scroll.hasClients) scroll.jumpTo(0);
    closeProfile();
  }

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
      final saved = await change((db) => db.save(result, id: patient?.id));
      if (saved &&
          mounted &&
          (patient == null ||
              matchingProfiles([
                (id: patient.id, name: result),
              ], search.text).isEmpty)) {
        search.clear();
        if (scroll.hasClients) scroll.jumpTo(0);
      }
    }
  }

  Future<bool> change(Future<void> Function(Practice) action) async {
    if (!ref.read(sessionProvider).canEdit) return false;
    try {
      await action(ref.read(databaseProvider));
      if (mounted) ref.invalidate(patientsProvider);
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Änderung konnte nicht gespeichert werden.'),
          ),
        );
      }
    }
    return false;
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
      final removed = await change((db) async {
        await ref
            .read(workspaceProvider)
            .removePatientFromAppointmentWaitlist(patient.id);
        await db.remove(patient.id);
      });
      if (mounted && removed) {
        ref.invalidate(appointmentsProvider);
        ref.invalidate(appointmentWaitlistProvider);
        closeProfile();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = ref.watch(sessionProvider).canEdit;
    return ref
        .watch(patientsProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: FilledButton(
              onPressed: () => ref.invalidate(patientsProvider),
              child: const Text('Erneut laden'),
            ),
          ),
          data: (profiles) {
            final id = selectedId;
            final selected = id == null
                ? null
                : profiles.where((p) => p.id == id).firstOrNull;
            return PopScope<Object?>(
              canPop: selected == null,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop && selected != null) closeProfile();
              },
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final split = constraints.maxWidth >= 640;
                  final list = PatientDirectory(
                    profiles: profiles,
                    search: search,
                    scroll: scroll,
                    selectedId: selected?.id,
                    onSelect: (p) {
                      FocusScope.of(context).unfocus();
                      setState(() => selectedId = p.id);
                    },
                    onFilter: filter,
                    onAdd: canEdit ? () => edit() : null,
                  );
                  final details = selected == null
                      ? null
                      : PatientProfile(
                          key: ValueKey(selected.id),
                          patient: selected,
                          onClose: closeProfile,
                          onEdit: canEdit ? () => edit(selected) : null,
                          onRemove: canEdit ? () => remove(selected) : null,
                        );
                  if (!split) return details ?? list;
                  return Row(
                    children: [
                      SizedBox(
                        width: (constraints.maxWidth * 0.42)
                            .clamp(308.0, 430.0)
                            .toDouble(),
                        child: list,
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(
                        child:
                            details ??
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.contact_page_outlined, size: 40),
                                    SizedBox(height: 12),
                                    Text(
                                      'Profil auswählen, um Termine und Verlauf zu sehen.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        );
  }
}
