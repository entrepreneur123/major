-- Nicknames that others have reported (src/report.ts). Apply it before the Worker that knows it (README: 올리기).

-- 1: enough others have reported his nickname, so the list shows none in its place until he chooses another.
-- 2: somebody of the game has looked at it and it may stay: reports do nothing to it any more. A new nickname begins at 0.
ALTER TABLE accounts ADD COLUMN hid INTEGER NOT NULL DEFAULT 0;

CREATE TABLE reports (
	acct TEXT NOT NULL REFERENCES accounts (id) ON DELETE CASCADE,      -- whose nickname
	by   TEXT NOT NULL REFERENCES accounts (id) ON DELETE CASCADE,      -- who has reported it: once, however often he presses
	name TEXT NOT NULL,                                                 -- what it was then
	at   INTEGER NOT NULL,
	PRIMARY KEY (acct, by)
) WITHOUT ROWID;
CREATE INDEX reports_by ON reports (by);
CREATE INDEX reports_at ON reports (at);
