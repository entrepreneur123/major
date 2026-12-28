// The ranking. A run takes a ticket when it starts (run) and brings its result when it is over (score); what is not possible is kept
// with a word why and not shown (rules.ts: doubt). `best` holds the best run of every account, for good and for each week.
//
// WHAT THIS CAN AND CANNOT DO: the fight is computed on the phone, so nobody here sees whether it was really fought. What is checked is
// that the claim is possible: stage and time fit each other, and that much time has really passed, by this server's clock.
//
// A RUN PLAYED OFFLINE has no ticket. It is accepted when the account has that much time left over: accounts.clock is how far the
// account's life is already taken up by the runs it has claimed, and nobody can have played longer than that. So an offline claim
// costs as much real time as one with a ticket. It is marked (timed = 0) and the app says so in the list. Runs from before the
// account existed do not fit and are not shown. The week it counts for is the week it ARRIVES in: the phone's clock proves nothing.
// Runs with a ticket go by the same clock, or ten tickets taken at once would all be worth the same hour.
//
// WHO STANDS IN THE LIST: accounts with a nickname (best.listed). It is what he chose to be seen by, and a thousand guests made by a
// script are not in anybody's way. `barred` takes an account out for good (README: 못 막는 것).

import { answer, type Body, body, type Env, flag, now, number, Refused, whole, word } from "./http";
import type { Who } from "./account";
import { doubt, LANDS, rankKey, STAGES, STARTS, type Ticket, weekOf } from "./rules";

const RID = /^[0-9a-f]{16}$/;
const JOB = /^[a-z][a-z0-9_]{1,15}$/;
const VER = /^\d{1,4}\.\d{1,4}\.\d{1,4}$/;
const TOP = 100;
const NEAR = 3; //          neighbours above and below
const FAR = 1000; //        his own place is counted so far, and no further (every place counted is a row read: README, 하루에 얼마나)
const FRESH = 20; //        s the first hundred may be old,
const KEPT = 60; //         and s his own place
const OPEN = 300; //        tickets an account may have open at once
const LATE = 60; //         s a claim may reach beyond the time there was

function start(b: Body): number {
	const n = whole(b, "from", 1, STAGES);
	if (!STARTS.includes(n)) throw new Refused(400, "bad_field", { field: "from" });
	return n;
}

export async function run(req: Request, env: Env, w: Who): Promise<Response> {
	const b = await body(req);
	const v = [w.id, word(b, "rid", RID), whole(b, "land", 1, LANDS), start(b), word(b, "job", JOB), now()];
	const open = await env.DB.prepare("SELECT COUNT(*) AS n FROM (SELECT 1 FROM runs WHERE acct = ? LIMIT ?)").bind(w.id, OPEN).first<number>("n");
	if ((open ?? 0) >= OPEN) throw new Refused(429, "slow_down", { wait: 3600 });
	// (sent twice: the first one stands, and its time)
	await env.DB.prepare("INSERT INTO runs (acct, rid, land, start, job, at) VALUES (?, ?, ?, ?, ?, ?) ON CONFLICT DO NOTHING")
		.bind(...v)
		.run();
	return answer({ ok: true });
}

export async function score(req: Request, env: Env, w: Who): Promise<Response> {
	const b = await body(req);
	const rid = word(b, "rid", RID);
	const c = {
		land: whole(b, "land", 1, LANDS),
		start: start(b),
		stage: whole(b, "stage", 1, STAGES),
		secs: Math.round(number(b, "secs", 0, 1_000_000) * 10) / 10,
		job: word(b, "job", JOB),
		won: flag(b, "won"),
		ver: word(b, "ver", VER),
	};
	const revived = flag(b, "revived");
	const [had, ticket] = await env.DB.batch<{ timed: number; flag: string } & Ticket>([
		env.DB.prepare("SELECT timed, flag FROM scores WHERE acct = ? AND rid = ?").bind(w.id, rid),
		env.DB.prepare("SELECT land, start, job, at FROM runs WHERE acct = ? AND rid = ?").bind(w.id, rid),
	]);
	const old = had?.results[0];
	if (old) return told(old); //                              (his answer was lost on the way: he sends it again)
	const t = now();
	const slip = ticket?.results[0] ?? null;
	const timed = slip ? 1 : 0;
	const word_ = doubt(c, slip, t, env);
	const k = rankKey(c.stage, c.won, c.start, c.secs);
	const need = Math.ceil(c.secs);
	const put = (span: number): D1PreparedStatement =>
		env.DB.prepare(
			`INSERT INTO best (span, land, acct, k, at, start, stage, secs, job, won, revived, timed, listed)
			 SELECT ?, s.land, s.acct, ?, s.at, s.start, s.stage, s.secs, s.job, s.won, s.revived, s.timed, a.name IS NOT NULL AND a.barred = 0
				FROM scores s JOIN accounts a ON a.id = s.acct WHERE s.acct = ? AND s.rid = ? AND s.flag = ''
			 ON CONFLICT (span, land, acct) DO UPDATE SET k = excluded.k, at = excluded.at, start = excluded.start, stage = excluded.stage, secs = excluded.secs,
				job = excluded.job, won = excluded.won, revived = excluded.revived, timed = excluded.timed WHERE excluded.k < best.k`,
		).bind(span, k, w.id, rid);
	try {
		await env.DB.batch([
			// (is there that much time left over? Decided in the same stroke that takes it, so two at once cannot both have it)
			env.DB.prepare(
				`INSERT INTO scores (acct, rid, land, stage, secs, job, won, revived, timed, ver, flag, at, start)
				 SELECT id, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, CASE WHEN ?11 = '' AND clock + ?12 > ?13 + ${LATE} THEN 'clock' ELSE ?11 END, ?13, ?14 FROM accounts WHERE id = ?1`,
			).bind(w.id, rid, c.land, c.stage, c.secs, c.job, c.won ? 1 : 0, revived ? 1 : 0, timed, c.ver, word_, need, t, c.start),
			env.DB.prepare(
				`UPDATE accounts SET played = 1, clock = CASE WHEN EXISTS (SELECT 1 FROM scores WHERE acct = ?1 AND rid = ?2 AND flag = '') THEN MIN(?3, clock + ?4) ELSE clock END WHERE id = ?1`,
			).bind(w.id, rid, t, need),
			put(0),
			put(weekOf(t)),
			env.DB.prepare("DELETE FROM runs WHERE acct = ? AND rid = ?").bind(w.id, rid),
		]);
	} catch (e) {
		if (!(e instanceof Error && e.message.includes("UNIQUE constraint failed"))) throw e; // (the same one twice at once)
	}
	const got = await env.DB.prepare("SELECT timed, flag FROM scores WHERE acct = ? AND rid = ?").bind(w.id, rid).first<{ timed: number; flag: string }>();
	if (!got) throw new Refused(401, "no_account"); //         (deleted in this very moment)
	if (got.flag === "" && w.name) for (const span of [0, weekOf(t)]) tops.delete(`${span} ${c.land}`);
	return told(got);
}

const told = (r: { timed: number; flag: string }): Response => answer({ ok: true, shown: r.flag === "", timed: r.timed === 1 });

// --- the list -------------------------------------------------------------------------------------------------------------------

interface Row {
	acct: string;
	name: string | null;
	k: number;
	at: number;
	start: number;
	stage: number;
	secs: number;
	job: string;
	won: number;
	revived: number;
	timed: number;
	listed: number;
}

// (a nickname enough others have reported is not shown: report.ts)
const FIELDS = "b.acct, CASE WHEN a.hid = 1 THEN NULL ELSE a.name END AS name, b.k, b.at, b.start, b.stage, b.secs, b.job, b.won, b.revived, b.timed, b.listed";
const FROM = "FROM best b JOIN accounts a ON a.id = b.acct WHERE b.span = ?1 AND b.land = ?2";

/** The first hundred of a list, as this isolate has read them last. */
const tops = new Map<string, { at: number; rows: Row[] }>();
/** ... and how many stand before a run (span, land, k, at, acct). */
const places = new Map<string, { at: number; n: number }>();

/** For the tests, and for whoever is deleted: nobody shall stand in the list after that. */
export const forget = (): void => {
	tops.clear();
	places.clear();
};

const shown = (r: Row, place: number, mine: string): Body => ({
	place,
	name: r.name ?? "",
	job: r.job,
	from: r.start,
	stage: r.stage,
	secs: r.secs,
	won: r.won === 1,
	revived: r.revived === 1,
	timed: r.timed === 1,
	me: r.acct === mine,
});

export async function rank(req: Request, env: Env, w: Who | null): Promise<Response> {
	const q = new URL(req.url).searchParams;
	const land = Number(q.get("land"));
	const which = q.get("span") ?? "all";
	if (!Number.isInteger(land) || land < 1 || land > LANDS) throw new Refused(400, "bad_field", { field: "land" });
	if (which !== "all" && which !== "week") throw new Refused(400, "bad_field", { field: "span" });
	const span = which === "week" ? weekOf(now()) : 0;
	const mine = w?.id ?? "";
	const key = `${span} ${land}`;
	let top = tops.get(key);
	if (!top || now() - top.at > FRESH) {
		const r = await env.DB.prepare(`SELECT ${FIELDS} ${FROM} AND b.listed = 1 ORDER BY b.k, b.at, b.acct LIMIT ${TOP}`).bind(span, land).all<Row>();
		top = { at: now(), rows: r.results };
		if (tops.size > 64) tops.clear();
		tops.set(key, top);
	}
	const out: Body = { land, span: which, rows: top.rows.map((r, i) => shown(r, i + 1, mine)), me: null, around: [] };
	if (w && q.get("around") === "me") {
		const own = await env.DB.prepare(`SELECT ${FIELDS} ${FROM} AND b.acct = ?3`).bind(span, land, w.id).first<Row>();
		if (own) {
			const at = [span, land, own.k, own.at, own.acct];
			const before = await above(env, at, top.rows);
			const far = before >= FAR; //                      (then the app says "beyond 1,000" and shows no neighbours)
			// (without a nickname he stands nowhere: the app says how he gets there)
			out.me = { ...shown(own, before + 1, mine), far, listed: own.listed === 1 };
			if (!far && own.listed === 1) {
				const [up, down] = await env.DB.batch<Row>([
					env.DB.prepare(`SELECT ${FIELDS} ${FROM} AND b.listed = 1 AND (b.k, b.at, b.acct) < (?3, ?4, ?5) ORDER BY b.k DESC, b.at DESC, b.acct DESC LIMIT ${NEAR}`).bind(...at),
					env.DB.prepare(`SELECT ${FIELDS} ${FROM} AND b.listed = 1 AND (b.k, b.at, b.acct) > (?3, ?4, ?5) ORDER BY b.k, b.at, b.acct LIMIT ${NEAR}`).bind(...at),
				]);
				const over = (up?.results ?? []).reverse();
				out.around = [...over, own, ...(down?.results ?? [])].map((r, i) => shown(r, before + 1 - over.length + i, mine));
			}
		}
	}
	return answer(out);
}

/** How many stand before that run: out of the first hundred, out of what was counted a moment ago, or counted, up to FAR. */
async function above(env: Env, run: (string | number)[], top: Row[]): Promise<number> {
	const i = top.findIndex((r) => r.acct === run[4] && r.k === run[2]);
	if (i >= 0) return i;
	const key = run.join(" ");
	const had = places.get(key);
	if (had && now() - had.at < KEPT) return had.n;
	const n = await env.DB.prepare(`SELECT COUNT(*) AS n FROM (SELECT 1 FROM best WHERE listed = 1 AND span = ?1 AND land = ?2 AND (k, at, acct) < (?3, ?4, ?5) LIMIT ${FAR})`)
		.bind(...run)
		.first<number>("n");
	if (places.size > 5000) places.clear();
	places.set(key, { at: now(), n: n ?? 0 });
	return n ?? 0;
}
