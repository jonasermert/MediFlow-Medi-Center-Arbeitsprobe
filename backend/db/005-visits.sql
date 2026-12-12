CREATE TABLE IF NOT EXISTS demo_visits (
 site text NOT NULL CHECK (site IN ('center','north')),
 id text NOT NULL CHECK (id ~ '^[0-9a-f]{32}$'),
 arrived bigint NOT NULL CHECK (arrived > 0),
 stage text NOT NULL CHECK(stage IN ('waiting','called','treating','done','absent','voided')),
 area text NOT NULL CHECK(area IN ('main','side')),
 priority boolean NOT NULL,
 calls integer NOT NULL CHECK(calls >= 0),
 revision bigint NOT NULL CHECK(revision > 0),
 PRIMARY KEY(site,id)
);
GRANT SELECT, INSERT, UPDATE(area,stage,priority,calls,revision) ON demo_visits TO queue_sync;
