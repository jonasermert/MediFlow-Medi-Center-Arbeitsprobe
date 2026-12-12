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

The separate Docker stack serves synthetic totals and cannot read the device databases. Its fixtures are reset when PostgreSQL stops.

## Adaptive directory and booking

The [directory workspace](../app/lib/features/patients/screen.dart) keeps the query and selected profile ID above the layout switch. At 640 logical pixels of content width, the directory and profile share a row. A narrower view shows the selected profile until the user goes back. Changing sites replaces the workspace so an ID from one database cannot select an unrelated profile in the other.

A name search ignores case. A leading `#` requests an exact numeric ID. Rows have a fixed extent at standard text sizes and use their intrinsic content height for large text. The [directory tests](../app/test/directory_test.dart) cover duplicate names, resizing, booking, deletion, guest access and site changes.

The calendar and profile share a [booking dialog](../app/lib/features/booking.dart). The profile entry point fixes the patient ID. The calendar keeps assignment optional. The dialog excludes occupied slots, and the database uniqueness constraint handles conflicting writes. No schema change is required.
