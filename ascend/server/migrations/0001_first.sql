-- The whole database of ASCEND. Times are unix seconds of the server's clock.
-- Everything that belongs to an account hangs on its row and goes with it (ON DELETE CASCADE): deleting the row deletes all of it.

CREATE TABLE accounts (
	id      TEXT PRIMARY KEY,              -- 16 random bytes, hex. Never shown to anybody
	login   TEXT,                          -- the ID in small letters. NULL: a guest
	shown   TEXT,                          -- ... as he typed it
	salt    TEXT,                          -- of his password (PBKDF2-SHA256, base64)
	pass    TEXT,
	iter    INTEGER,
	recover TEXT,                          -- SHA-256 of his recovery code (the code has 100 random bits: no salt needed)
	name    TEXT,                          -- the nickname in the ranking. NULL: none chosen
	name_key TEXT,                         -- ... in small letters: unique
	name_at INTEGER NOT NULL DEFAULT 0,    -- when it was changed last
	clock   INTEGER NOT NULL,              -- up to here his time is taken up by the runs he has claimed (score: offline runs)
	made    INTEGER NOT NULL,
	seen    INTEGER NOT NULL               -- to the day
);
CREATE UNIQUE INDEX accounts_login ON accounts (login) WHERE login IS NOT NULL;
CREATE UNIQUE INDEX accounts_name ON accounts (name_key) WHERE name_key IS NOT NULL;
CREATE INDEX accounts_guests ON accounts (seen) WHERE login IS NULL;      -- (the nightly cleaning)

CREATE TABLE tokens (
	hash TEXT PRIMARY KEY,                 -- SHA-256 of the token: the token itself is only on the phone
	acct TEXT NOT NULL REFERENCES accounts (id) ON DELETE CASCADE,
	made INTEGER NOT NULL,
	seen INTEGER NOT NULL
) WITHOUT ROWID;
CREATE INDEX tokens_acct ON tokens (acct, seen);
CREATE INDEX tokens_seen ON tokens (seen);

CREATE TABLE saves (
	acct TEXT PRIMARY KEY REFERENCES accounts (id) ON DELETE CASCADE,
	rev  INTEGER NOT NULL,                 -- counts up with every write: who writes says which one he has read
	doc  TEXT NOT NULL,                    -- JSON the server does not look into
	at   INTEGER NOT NULL
);

-- A run was started: its ticket. It goes when its score comes in.
CREATE TABLE runs (
	acct  TEXT NOT NULL REFERENCES accounts (id) ON DELETE CASCADE,
	rid   TEXT NOT NULL,
	land  INTEGER NOT NULL,
	start INTEGER NOT NULL,                -- the stage it began at
	job   TEXT NOT NULL,
	at    INTEGER NOT NULL,
	PRIMARY KEY (acct, rid)
) WITHOUT ROWID;
CREATE INDEX runs_at ON runs (at);

-- Every score that came in, the doubtful ones with a word why (flag): those are never in `best`.
CREATE TABLE scores (
	acct    TEXT NOT NULL REFERENCES accounts (id) ON DELETE CASCADE,
	rid     TEXT NOT NULL,
	land    INTEGER NOT NULL,
	stage   INTEGER NOT NULL,
	secs    REAL NOT NULL,
	job     TEXT NOT NULL,
	won     INTEGER NOT NULL,
	revived INTEGER NOT NULL,
	timed   INTEGER NOT NULL,              -- 1: it had a ticket, the server saw the time pass
	ver     TEXT NOT NULL,
	flag    TEXT NOT NULL,                 -- '' = fine
	at      INTEGER NOT NULL,
	PRIMARY KEY (acct, rid)
) WITHOUT ROWID;
CREATE INDEX scores_at ON scores (at);

-- The ranking: the best run of every account, for good (span 0) and for each week (span = the week's number).
CREATE TABLE best (
	span    INTEGER NOT NULL,
	land    INTEGER NOT NULL,
	acct    TEXT NOT NULL REFERENCES accounts (id) ON DELETE CASCADE,
	k       INTEGER NOT NULL,              -- the order in one number, the smallest first (src/rules.ts: rankKey)
	at      INTEGER NOT NULL,              -- (the same k: who was first)
	stage   INTEGER NOT NULL,
	secs    REAL NOT NULL,
	job     TEXT NOT NULL,
	won     INTEGER NOT NULL,
	revived INTEGER NOT NULL,
	timed   INTEGER NOT NULL,
	PRIMARY KEY (span, land, acct)
) WITHOUT ROWID;
CREATE INDEX best_order ON best (span, land, k, at, acct);
CREATE INDEX best_acct ON best (acct);

-- How often somebody has tried something (src/limits.ts). `key` is a hash with the day's salt: neither an address nor an ID can be read from it.
CREATE TABLE hits (
	key   TEXT PRIMARY KEY,
	n     INTEGER NOT NULL,
	until INTEGER NOT NULL
) WITHOUT ROWID;
CREATE INDEX hits_until ON hits (until);

CREATE TABLE salts (
	day INTEGER PRIMARY KEY,
	v   TEXT NOT NULL
);
