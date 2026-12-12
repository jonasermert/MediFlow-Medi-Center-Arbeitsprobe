\getenv reader_password DEMO_READER_PASSWORD
CREATE ROLE summary_reader LOGIN PASSWORD :'reader_password';
CREATE TABLE demo_tickets (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  site text NOT NULL CHECK (site IN ('center', 'north')),
  stage text NOT NULL CHECK (stage IN ('waiting','called','done'))
);
INSERT INTO demo_tickets (site, stage) VALUES
  ('center', 'waiting'), ('center', 'waiting'), ('center', 'called'),
  ('north', 'waiting'), ('north', 'done');

CREATE VIEW queue_summary AS
SELECT site,
       count(*) FILTER (WHERE stage = 'waiting') AS waiting,
       count(*) FILTER (WHERE stage = 'called') AS called,
       count(*) FILTER (WHERE stage = 'done') AS completed
FROM demo_tickets GROUP BY site;

GRANT SELECT ON queue_summary TO summary_reader;
