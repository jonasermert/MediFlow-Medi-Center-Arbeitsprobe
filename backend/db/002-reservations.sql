-- Apply on both a fresh stack and the persistent volume from PR 10.
BEGIN;
CREATE TABLE IF NOT EXISTS demo_reservations (
  request_id text PRIMARY KEY CHECK (request_id ~ '^[0-9a-f]{32}$'),
  site text NOT NULL CHECK (site IN ('center', 'north')),
  slot text NOT NULL CHECK (slot ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}T(0[89]|1[0-7]):(00|30)$'),
  state text NOT NULL CHECK (state IN ('confirmed','cancelled','conflict','expired'))
);
CREATE UNIQUE INDEX IF NOT EXISTS one_active_reservation
  ON demo_reservations (site, slot) WHERE state = 'confirmed';
GRANT SELECT, INSERT, UPDATE (state) ON demo_reservations TO queue_sync;
COMMIT;
