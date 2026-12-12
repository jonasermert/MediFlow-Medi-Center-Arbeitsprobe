\getenv reader_password DEMO_READER_PASSWORD
CREATE ROLE queue_sync LOGIN PASSWORD :'reader_password';
CREATE TABLE demo_tickets (
  site text NOT NULL CHECK (site IN ('center', 'north')),
  code text NOT NULL CHECK (code IN ('A12','A13','B04')),
  stage text NOT NULL CHECK (stage IN ('waiting','called','done')),
  version bigint NOT NULL DEFAULT 0 CHECK (version >= 0),
  PRIMARY KEY (site, code)
);
-- The mobile seed starts A13 at waiting. Nord already completed this ticket.
INSERT INTO demo_tickets (site, code, stage, version) VALUES
  ('center', 'A12', 'waiting', 0), ('center', 'A13', 'waiting', 0), ('center', 'B04', 'called', 0),
  ('north', 'A12', 'waiting', 0), ('north', 'A13', 'done', 1), ('north', 'B04', 'called', 0);

CREATE VIEW queue_summary AS
SELECT site,
       count(*) FILTER (WHERE stage = 'waiting') AS waiting,
       count(*) FILTER (WHERE stage = 'called') AS called,
       count(*) FILTER (WHERE stage = 'done') AS completed
FROM demo_tickets GROUP BY site;

GRANT SELECT ON queue_summary TO queue_sync;
GRANT SELECT, UPDATE (stage, version) ON demo_tickets TO queue_sync;
