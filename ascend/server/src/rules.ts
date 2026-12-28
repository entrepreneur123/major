// The numbers of the game the server has to know, and what it takes for possible. (ascend/src/game/land.gd, director.gd)

export const LANDS = 8; //        Land.COUNT
export const STAGES = 50; //      Land.STAGES
export const STARTS = [1, 13]; // a run begins at stage 1, or at Land.SKIP in a finished land
const STAGE_MOST = 120 + 40; //   s: the round's limit (Director.ROUND_LIMIT), and room for its beginning, its end and a revival
export const STAGE_LEAST = 5; //  s a stage takes at least, over the whole run (README: an unhurt bot with the strongest jobs needs 11 for its quickest)
const LATE = 20; //               s the ticket may have been under way (net.gd: TICKET), and what the clocks may differ

/** The order of the ranking in one number, the smallest first: the higher stage, then the shorter time. The last stage WON is one more. */
export function rankKey(stage: number, won: boolean, secs: number): number {
	return (STAGES + 1 - (won ? STAGES + 1 : stage)) * 10_000_000 + Math.min(Math.round(secs * 10), 9_999_999);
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

/** Why a score is not believed ("" = nothing speaks against it). `t`: now, by the server's clock. */
export function doubt(c: Claim, ticket: Ticket | null, t: number, min: string, max: string): string {
	if (!versionIn(c.ver, min, max)) return "version";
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
