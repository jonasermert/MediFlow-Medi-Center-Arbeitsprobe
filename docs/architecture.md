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
