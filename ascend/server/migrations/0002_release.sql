-- For the release: who stands in the list, where a run began, which guests have played.
-- Apply it right before the Worker that knows it (README: 올리기). The older Worker goes on working on it, only its list is read slower.

ALTER TABLE accounts ADD COLUMN barred INTEGER NOT NULL DEFAULT 0;      -- 1: never in the list (README: a record nobody can have fought)
ALTER TABLE accounts ADD COLUMN played INTEGER NOT NULL DEFAULT 0;      -- 1: a result of his has come in (index.ts: clean)
UPDATE accounts SET played = 1 WHERE EXISTS (SELECT 1 FROM scores s WHERE s.acct = accounts.id) OR EXISTS (SELECT 1 FROM best b WHERE b.acct = accounts.id);

ALTER TABLE scores ADD COLUMN start INTEGER NOT NULL DEFAULT 1;         -- the stage it began at
ALTER TABLE best ADD COLUMN start INTEGER NOT NULL DEFAULT 1;
ALTER TABLE best ADD COLUMN listed INTEGER NOT NULL DEFAULT 0;          -- 1: his account has a nickname and is not barred

-- (rankKey has room now for where a run began: 20,000,000 a stage instead of 10,000,000)
UPDATE best SET k = k + k / 10000000 * 10000000,
	listed = EXISTS (SELECT 1 FROM accounts a WHERE a.id = best.acct AND a.name IS NOT NULL);

DROP INDEX best_order;
CREATE INDEX best_order ON best (span, land, k, at, acct) WHERE listed = 1;
