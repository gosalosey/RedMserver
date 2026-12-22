# Database additions for updates
Each .sql file here runs ONCE on each server (UPDATE_SERVER.bat remembers which ran in table cc_updates).
Rules: only ADD (CREATE TABLE IF NOT EXISTS, INSERT IGNORE, ADD COLUMN IF NOT EXISTS). Never DROP, DELETE or TRUNCATE player data.
Name them 001_what.sql, 002_what.sql ... in order.
