BEGIN;
ALTER TABLE demo_accounts ADD COLUMN IF NOT EXISTS active boolean NOT NULL DEFAULT true;
ALTER TABLE demo_accounts ADD COLUMN IF NOT EXISTS revision integer NOT NULL DEFAULT 1
  CHECK (revision > 0);

-- Login takes a shared row lock. Changes to access and session revocation
-- run in one transaction on the same row.
GRANT INSERT(username, password_hash, role, site),
      UPDATE(role, site, active, revision) ON demo_accounts TO queue_sync;
COMMIT;
