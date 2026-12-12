# Mobile practice workspace

The dashboard and both lists read the same Riverpod providers. GoRouter owns the active route. The shell switches between bottom navigation and a rail at 720 logical pixels. The selected route survives a width change.

## Storage

The production entry point opens a local SQLite file through Drift in the application support directory. Tests use an in-memory database or a disposable file. Schema v1 seeds fictional aliases and anonymous tickets once. The two tables are deliberately independent. No patient name appears in the queue.

Profile changes use bound SQL parameters and invalidate the list provider. Ticket updates commit before the controller publishes a new immutable snapshot. The controller serializes interaction by ignoring further taps while writing. Undo restores one previous stage in the current session.

## Review checklist

- Check waiting → called → completed. A completed ticket has no action. Undo once and restart to verify persistence.
- Try a whitespace-only alias, duplicate names, search with mixed case, cancel deletion, then confirm it. IDs distinguish duplicates.
- Verify navigation on a narrow phone and a wide foldable in light and dark mode. Check large text and keyboard overlap on hardware.
- Before any future schema change, add an upgrade path and test against an existing database. Never import real patient data.

## Version 2 · site workspaces

Mitte retains the original database filename. Nord opens a separate database. A migration adds tasks and appointments to existing files. The session selects one database. Logout clears the role. Roles are local UI demonstrations, not identity verification.

All appointments are fixed half-hour slots in device-local time. A unique start timestamp per database prevents concurrent duplicates. The demo has a single bookable resource per site. It does not handle different device time zones or recurring reservations.

Review the demo in both roles. Create a booking and a task, switch sites, then return to verify isolation. Reopen the app to verify that the role must be selected again.

## Version 3 · team and booking links

Each local database now owns a staff directory. Optional foreign keys link tasks to staff and bookings to profiles. Deleting a linked person clears the reference without removing a task or booking. The history contains bookings whose 30-minute slots ended. Cancelled bookings are removed.

A local reminder is opt-in. The platform channel receives a site and appointment identifier plus a timestamp. Notifications omit titles and aliases. The device may delay delivery. Android inexact alarms are not restored after reboot. Logging out does not clear scheduled reminders. Test permission denial, cancellation and delivery on a physical device.

The separate Docker stack originally served read-only totals. Version 4 adds the optional queue protocol described below.

## Adaptive directory and booking

The [directory workspace](../app/lib/features/patients/screen.dart) keeps the query and selected profile ID above the layout switch. At 640 logical pixels of content width, the directory and profile share a row. A narrower view shows the selected profile until the user goes back. Changing sites replaces the workspace so an ID from one database cannot select an unrelated profile in the other.

A name search ignores case. A leading `#` requests an exact numeric ID. Rows have a fixed extent at standard text sizes and use their intrinsic content height for large text. The [directory tests](../app/test/directory_test.dart) cover duplicate names, resizing, booking, deletion, guest access and site changes.

The calendar and profile share a [booking dialog](../app/lib/features/booking.dart). The profile entry point fixes the patient ID. The calendar keeps assignment optional. The dialog excludes occupied slots, and the database uniqueness constraint handles conflicting writes. No schema change is required.

## Version 4 · offline queue synchronization

The debug build opts in via `MEDIFLOW_SYNC=true`. The client talks to a loopback-only [Serverpod route](../backend/bin/queue_route.dart). The API transfers site, ticket code, stage and version. The site in the URL or body selects one of two synthetic queues. Site and role selection on the device are demo controls. The service has no user identity, authorization or clinical data model.

### Local writes and recovery

[Practice](../app/lib/data/practice.dart) migrates existing files transactionally. A change to a seeded ticket sets its pending flag in the same SQL statement as the local stage. The row represents the latest desired state, so several offline edits coalesce. Each ticket also stores its last accepted version and, when needed, the conflicting server stage and version. A restart can reconstruct the work from SQLite. This is a state synchronizer and provides no audit history of intermediate actions.

Each site has its own file. Both sites start with the same mobile seed at version zero. The server fixture for A13 in Nord is already complete at version one. A clean client pulls this difference. A device with a competing local edit presents it for review.

### A sync cycle

1. [QueueSync](../app/lib/features/waiting_room/sync.dart) starts one cycle per active reception session. A local change schedules a cycle after 250 ms. Successful cycles poll again after 20 seconds. An edit during an upload schedules a follow-up cycle.
2. The [HTTP client](../app/lib/data/ticket_api.dart) checks the site, ticket set, valid stages and response size. Each request has a five-second timeout. The [store](../app/lib/data/ticket_store.dart) re-reads local rows inside a transaction when applying a response. Clean rows adopt remote state. Matching stages clear pending work, including a write whose acknowledgement was lost.
3. Divergent pending edits with an outdated version preserve both stages. For other pending rows, PostgreSQL compares the version during the update. A simultaneous competing write returns the current row with HTTP 409. An undo during an upload remains pending against the acknowledged version.
4. The user can accept the remote version or keep the local stage. Both actions verify the conflict shown on screen. Keeping the local stage rebases it on the displayed revision. A newer server edit can require another decision.
5. The worker retries failures after 2, 4, 8, 16, 32 and then 60 seconds. A manual retry is available. The schedule runs while the app can execute Dart code. Closing the app leaves pending rows on disk. A site change or logout cancels the timer and invalidates outstanding callbacks. A request already delivered to the server may still commit. The next pull reconciles its result.

### Review

The [widget and storage tests](../app/test/queue_sync_test.dart) cover an upgrade, reopening, stale replies, undo, retries, guest access and conflict decisions. The [two-client check](../app/tool/server_sync_test.dart) reopens a second device database and uses the same debug flag as the mobile app against a disposable Serverpod stack. See the [local demonstration](../backend/README.md#conflict-demo) for manual verification. The notification and booking flows are still device-local.
