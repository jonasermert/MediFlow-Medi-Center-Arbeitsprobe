import 'package:material_ui/material_ui.dart';

import '../../data/practice.dart';

List<Patient> matchingProfiles(List<Patient> profiles, String input) {
  final query = input.trim().toLowerCase();
  if (query.isEmpty) return profiles;
  if (query.startsWith('#')) {
    final id = int.tryParse(query.substring(1).trim());
    return profiles.where((p) => p.id == id).toList(growable: false);
  }
  return profiles
      .where((p) => p.name.toLowerCase().contains(query))
      .toList(growable: false);
}

class PatientDirectory extends StatelessWidget {
  const PatientDirectory({
    super.key,
    required this.profiles,
    required this.search,
    required this.selectedId,
    required this.onSelect,
    required this.onFilter,
    required this.onAdd,
    required this.scroll,
  });

  final List<Patient> profiles;
  final TextEditingController search;
  final ScrollController scroll;
  final int? selectedId;
  final ValueChanged<Patient> onSelect;
  final VoidCallback onFilter;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = matchingProfiles(profiles, search.text);
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Patientenkartei'),
        actions: [
          if (onAdd != null)
            IconButton.filledTonal(
              tooltip: 'Demoprofil anlegen',
              onPressed: onAdd,
              icon: const Icon(Icons.person_add_alt_1_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: TextField(
                controller: search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  labelText: 'Name oder #ID',
                  suffixIcon: search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Suche löschen',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            search.clear();
                            onFilter();
                          },
                        ),
                ),
                onChanged: (_) => onFilter(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 16, 8),
              child: Text(
                '${rows.length} von ${profiles.length} · Nur Demodaten',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: rows.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          profiles.isEmpty
                              ? 'Noch keine Demoprofile'
                              : 'Keine passenden Profile',
                        ),
                      ),
                    )
                  : ListView.builder(
                      key: const PageStorageKey('directory'),
                      controller: scroll,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemExtent: largeText ? null : 76,
                      itemCount: rows.length,
                      itemBuilder: (context, index) {
                        final p = rows[index];
                        final active = p.id == selectedId;
                        return _ProfileRow(
                          key: ValueKey('profile-${p.id}'),
                          patient: p,
                          active: active,
                          largeText: largeText,
                          onTap: () => onSelect(p),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    super.key,
    required this.patient,
    required this.active,
    required this.largeText,
    required this.onTap,
  });
  final Patient patient;
  final bool active;
  final bool largeText;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      selected: active,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: active ? colors.secondaryContainer : null,
            border: Border(
              bottom: BorderSide(color: colors.outlineVariant, width: 0),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Row(
              children: [
                Icon(
                  active ? Icons.person : Icons.person_outline,
                  color: colors.primary,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient.name,
                        style: theme.textTheme.titleMedium,
                        maxLines: largeText ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text('#${patient.id}', style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
