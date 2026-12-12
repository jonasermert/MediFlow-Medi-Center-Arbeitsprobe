\getenv reader_password DEMO_READER_PASSWORD
CREATE ROLE queue_sync LOGIN PASSWORD :'reader_password';
CREATE TABLE demo_tickets (
  site text NOT NULL CHECK (site IN ('center', 'north')),
  code text NOT NULL CHECK (code IN ('A12','A13','B04')),
  stage text NOT NULL CHECK (stage IN ('waiting','called','done')),
  version bigint NOT NULL DEFAULT 0 CHECK (version >= 0),
  PRIMARY KEY (site, code)
);
INSERT INTO demo_tickets (site, code, stage) VALUES
  ('center', 'A12', 'waiting'), ('center', 'A13', 'waiting'), ('center', 'B04', 'called'),
  ('north', 'A12', 'waiting'), ('north', 'A13', 'done'), ('north', 'B04', 'called');

CREATE VIEW queue_summary AS
SELECT site,
       count(*) FILTER (WHERE stage = 'waiting') AS waiting,
       count(*) FILTER (WHERE stage = 'called') AS called,
       count(*) FILTER (WHERE stage = 'done') AS completed
FROM demo_tickets GROUP BY site;

GRANT SELECT ON queue_summary TO queue_sync;
GRANT SELECT, UPDATE (stage, version) ON demo_tickets TO queue_sync;
