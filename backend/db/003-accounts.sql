-- The setup script imports four per-installation passwords into a temporary
-- table in this transaction. Plaintext is never put in the application tables.
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE TABLE IF NOT EXISTS demo_accounts (
  username text PRIMARY KEY,
  password_hash text NOT NULL,
  role text NOT NULL CHECK (role IN ('manager','reception','guest')),
  site text CHECK (site IN ('center','north')),
  CHECK ((role = 'manager') = (site IS NULL))
);
CREATE TABLE IF NOT EXISTS demo_sessions (
  token_hash bytea PRIMARY KEY,
  username text NOT NULL REFERENCES demo_accounts(username) ON DELETE CASCADE,
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 minutes')
);
ALTER TABLE demo_sessions ADD COLUMN IF NOT EXISTS session_id uuid
  NOT NULL UNIQUE DEFAULT gen_random_uuid();
CREATE INDEX IF NOT EXISTS session_expiry ON demo_sessions(expires_at);
GRANT SELECT ON demo_accounts TO queue_sync;
GRANT SELECT, INSERT, DELETE ON demo_sessions TO queue_sync;

-- Re-running setup preserves unchanged accounts and their active sessions.
WITH accounts(username, role, site) AS (VALUES
  ('leitung', 'manager', NULL),
  ('mitte', 'reception', 'center'),
  ('nord', 'reception', 'north'),
  ('gast', 'guest', 'center')
), changed AS (
  INSERT INTO demo_accounts AS existing(username,password_hash,role,site)
    SELECT username, crypt(secret,gen_salt('bf',11)),role,site
    FROM accounts JOIN seed_passwords USING(username) WHERE true
  ON CONFLICT(username) DO UPDATE
    SET password_hash=EXCLUDED.password_hash, role=EXCLUDED.role, site=EXCLUDED.site
    WHERE existing.role <> EXCLUDED.role OR existing.site IS DISTINCT FROM EXCLUDED.site
       OR existing.password_hash <> crypt(
         (SELECT secret FROM seed_passwords WHERE username=existing.username),
         existing.password_hash)
  RETURNING username
)
DELETE FROM demo_sessions WHERE username IN (SELECT username FROM changed)
  OR expires_at <= now();
COMMIT;
