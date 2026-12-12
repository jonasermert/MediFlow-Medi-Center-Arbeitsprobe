import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/booking_clock.dart';
import '../data/reservation_sync.dart';
import '../data/session.dart';
import '../domain/booking_schedule.dart';

class SiteAvailability extends ConsumerWidget {
  const SiteAvailability(this.day, {super.key});
  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.canEdit) return const SizedBox.shrink();
    final provider = dayAvailabilityProvider(day);
    final state = ref.watch(provider);
    final data = state.asData?.value;
    final sync = ref.watch(reservationSyncProvider);
    final localDemo = ref.watch(reservationApiProvider) == null;
    final now = ref.watch(bookingNowProvider);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final description = localDemo
        ? 'Lokaler Teamkalender · je Mitarbeitende'
        : switch (data?.source) {
            AvailabilitySource.server => 'Server und Gerät',
            AvailabilitySource.offline => 'Offline · nur Gerätestand',
            AvailabilitySource.local => 'Nur Gerätestand',
            null =>
              state.hasError
                  ? 'Abruf fehlgeschlagen'
                  : 'Zeiten werden geladen …',
          };

    Widget siteButton(Site site) {
      final selected = session.site == site;
      final blocked = data?.occupied[site];
      final free = blocked == null
          ? null
          : appointmentSchedule.available(day, now, blocked).length;
      final foreground = selected
          ? colors.onPrimaryContainer
          : colors.onSurface;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: Material(
            color: selected
                ? colors.primaryContainer
                : colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              key: ValueKey('calendar-${site.name}'),
              borderRadius: BorderRadius.circular(16),
              onTap: selected
                  ? null
                  : () {
                      final current = ref.read(sessionProvider);
                      if (current.canEdit && current.sites.contains(site)) {
                        ref.read(sessionProvider.notifier).switchSite(site);
                      }
                    },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      site.label,
                      style: text.labelLarge?.copyWith(color: foreground),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      localDemo
                          ? 'Teamkalender'
                          : free == null
                          ? '…'
                          : '$free frei',
                      style: text.titleLarge?.copyWith(color: foreground),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  session.sites.length > 1
                      ? 'Standort wechseln · $description'
                      : description,
                  style: text.labelMedium,
                ),
              ),
              IconButton(
                tooltip: 'Freie Zeiten aktualisieren',
                onPressed: sync.busy || state.isLoading
                    ? null
                    : () {
                        ref.invalidate(provider);
                        ref.read(reservationSyncProvider.notifier).run();
                      },
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          Text('Praxiszeit · Europe/Berlin', style: text.labelMedium),
          const SizedBox(height: 6),
          Row(
            children: [
              if (session.sites.contains(Site.center)) siteButton(Site.center),
              if (session.sites.length > 1) const SizedBox(width: 10),
              if (session.sites.contains(Site.north)) siteButton(Site.north),
            ],
          ),
          if (sync.retrySeconds case final int seconds)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Abgleich ausstehend · Neuer Versuch nach $seconds s',
              ),
            ),
        ],
      ),
    );
  }
}
