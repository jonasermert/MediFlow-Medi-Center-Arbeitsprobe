# First delivery

Reception staff need a quick overview of waiting and called tickets. This is a hypothetical workflow, not a description of Medic-Center operations.

The domain model permits waiting → called → completed. The screen only offers the next valid action. Undo restores one previous snapshot. A single Riverpod notifier owns all transitions. The only screen needs no routing layer yet.

## Review on a phone

1. Start with two waiting tickets and one called ticket.
2. Call A12. Check that the waiting count drops to one.
3. Complete A12. Verify that no further action is offered for it.
4. Undo. A12 should be called again.
5. Check large text and dark mode. Restart to reset the demo.

## Before extending the prototype

Define staff permissions and conflict handling before sharing queues between devices. Use synthetic data throughout. A future server must validate transitions independently.
