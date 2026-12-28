// The numbers of the game the server has to know, and what it takes for possible. (ascend/src/game/land.gd, director.gd)

export const LANDS = 8; //        Land.COUNT. How many of them can be played yet: wrangler.jsonc, LANDS
export const STAGES = 50; //      Land.STAGES
export const STARTS = [1, 13]; // a run begins at stage 1, or at Land.SKIP in a finished land
// JobDB.PLAYABLE (the game's check own_net looks whether both are the same)
export const JOBS = new Set(["chain", "ninja", "pirate", "mage", "knight", "archer", "axe", "medic", "hacker", "driver", "batter", "cook", "boxer", "fireman", "fisher", "carp", "magic", "tamer"]);
const STAGE_MOST = 120 + 40; //   s: the round's limit (Director.ROUND_LIMIT), and room for its beginning, its end and a revival
export const STAGE_LEAST = 12; // s a stage takes at least, over the whole run (README: an unhurt bot with the strongest jobs needs 25, and 11 for its quickest)
const LATE = 20; //               s the ticket may have been under way (net.gd: TICKET), and what the clocks may differ

/**
 * The order of the ranking in one number, the smallest first: the higher stage, then who fought all of it (a run from stage 13 has
 * twelve stages less behind it), then the shorter time. The last stage WON is one more.
 */
export function rankKey(stage: number, won: boolean, start: number, secs: number): number {
	return ((STAGES + 1 - (won ? STAGES + 1 : stage)) * 2 + (start > 1 ? 1 : 0)) * 10_000_000 + Math.min(Math.round(secs * 10), 9_999_999);
}

/** The week's number; it begins on Monday at 00:00 in Korea (+9, no summer time). (1970-01-01 was a Thursday.) */
export function weekOf(t: number): number {
	return Math.floor((Math.floor((t + 9 * 3600) / 86400) + 3) / 7);
}

export interface Claim {
	land: number;
	start: number;
	stage: number;
	secs: number;
	job: string;
	won: boolean;
	ver: string;
}

export interface Ticket {
	land: number;
	start: number;
	job: string;
	at: number;
}

/** What there is to be played by now (wrangler.jsonc: vars). */
export interface Game {
	VERSION_MIN: string;
	VERSION_MAX: string;
	LANDS: string;
}

/** Why a score is not believed ("" = nothing speaks against it). `t`: now, by the server's clock. */
export function doubt(c: Claim, ticket: Ticket | null, t: number, game: Game): string {
	if (!versionIn(c.ver, game.VERSION_MIN, game.VERSION_MAX)) return "version";
	if (c.land > Number(game.LANDS)) return "land";
	if (!JOBS.has(c.job)) return "job";
	if (c.won && c.stage !== STAGES) return "won";
	if (c.stage < c.start) return "stage";
	const done = c.stage - c.start + (c.won ? 1 : 0); //          stages he has WON
	if (c.secs < done * STAGE_LEAST) return "fast";
	if (c.secs > (c.stage - c.start + 1) * STAGE_MOST) return "slow";
	if (ticket) {
		if (ticket.land !== c.land || ticket.start !== c.start || ticket.job !== c.job) return "other";
		if (t - ticket.at + LATE < c.secs) return "early"; //    more play than time has passed
	}
	return "";
}

function parts(v: string): number[] | null {
	const m = /^(\d{1,4})\.(\d{1,4})\.(\d{1,4})$/.exec(v);
	return m ? [Number(m[1]), Number(m[2]), Number(m[3])] : null;
}

function before(a: number[], b: number[]): boolean {
	for (let i = 0; i < 3; i++) {
		if (a[i] !== b[i]) return (a[i] ?? 0) < (b[i] ?? 0);
	}
	return false;
}

export function versionIn(v: string, min: string, max: string): boolean {
	const x = parts(v);
	const lo = parts(min);
	const hi = parts(max);
	return !!x && !!lo && !!hi && !before(x, lo) && !before(hi, x);
}
