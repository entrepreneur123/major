import { describe, expect, it } from "vitest";
import { forget } from "../src/rank";
import { doubt, rankKey, versionIn, weekOf } from "../src/rules";
import { count, db, newRid, Phone, phone, player } from "./kit";

const list = async (land: number, span = "all", p: Phone = new Phone()) => (await p.ask("GET", `/v1/rank?land=${land}&span=${span}&around=me`)).d;

describe("the rules", () => {
	it("the week begins on Monday at 00:00 in Korea", () => {
		const monday = Date.parse("2026-12-28T00:00:00+09:00") / 1000;
		expect(weekOf(monday)).toBe(weekOf(monday - 1) + 1);
		expect(weekOf(monday + 7 * 86400 - 1)).toBe(weekOf(monday));
		expect(weekOf(monday + 7 * 86400)).toBe(weekOf(monday) + 1);
		// (the same number the app counts: Cal.week_of(20815))
		expect(weekOf(monday)).toBe(Math.floor((20815 + 3) / 7));
	});
	it("the higher stage first, then who fought all of it, then the shorter time; the last stage won is more than reached", () => {
		const order = [rankKey(50, true, 1, 5000), rankKey(50, true, 13, 900), rankKey(50, false, 1, 100), rankKey(49, false, 1, 10), rankKey(49, false, 1, 10.1), rankKey(49, false, 13, 1), rankKey(2, false, 1, 1), rankKey(1, false, 1, 9e9)];
		expect([...order].sort((a, b) => a - b)).toEqual(order);
		expect(new Set(order).size).toBe(order.length);
	});
	it("what is not believed", () => {
		const c = { land: 1, start: 1, stage: 20, secs: 600, job: "knight", won: false, ver: "0.14.0" };
		const t = { land: 1, start: 1, job: "knight", at: 1000 };
		const say = (x: object, tk: typeof t | null = t, at = 100000) => doubt({ ...c, ...x }, tk, at, { VERSION_MIN: "0.13.0", VERSION_MAX: "0.99.99", LANDS: "2" });
		expect(say({})).toBe("");
		expect(say({}, null)).toBe("");
		expect(say({ secs: 10 })).toBe("fast");
		expect(say({ secs: 19 * 12 - 1 })).toBe("fast"); //         (a bot nobody can hurt needs twice that)
		expect(say({ secs: 19 * 12 })).toBe("");
		expect(say({ land: 2 }, null)).toBe("");
		expect(say({ land: 3 }, null)).toBe("land"); //             (a land that is not made yet)
		expect(say({ job: "zzz" }, null)).toBe("job");
		expect(say({ job: "novice" }, null)).toBe("job"); //        (nobody is that when a run ends)
		expect(say({ secs: 90000 })).toBe("slow");
		expect(say({ won: true })).toBe("won");
		expect(say({ stage: 50, won: true, secs: 3000 })).toBe("");
		expect(say({ start: 13, stage: 5 })).toBe("stage");
		expect(say({ job: "axe" })).toBe("other");
		expect(say({ land: 2 })).toBe("other");
		expect(say({}, t, 1000 + 500)).toBe("early");
		expect(say({}, t, 1000 + 590)).toBe("");
		expect(say({ ver: "0.12.9" })).toBe("version");
		expect(say({ ver: "1.0.0" })).toBe("version");
		expect(versionIn("0.14", "0.1.0", "9.0.0")).toBe(false);
	});
});

describe("scores", () => {
	it("one best run an account, in the right order, with the neighbours", async () => {
		const ps = await Promise.all(Array.from({ length: 12 }, (_, i) => player(`선수${i + 1}`)));
		for (const [i, p] of ps.entries()) {
			expect((await p.play({ land: 3, stage: 30 - i, secs: 900 })).d).toMatchObject({ ok: true, shown: true, timed: true });
		}
		await ps[5]!.play({ land: 3, stage: 10, secs: 300 }); //     a worse one: nothing changes
		await ps[11]!.play({ land: 3, stage: 30, secs: 899 }); //    a better one: he leads now
		const d = await list(3, "all", ps[5]);
		expect(d.rows.map((r: any) => r.name)).toEqual(["선수12", ...Array.from({ length: 11 }, (_, i) => `선수${i + 1}`)]);
		expect(d.rows.map((r: any) => r.place)).toEqual(Array.from({ length: 12 }, (_, i) => i + 1));
		expect(d.me).toMatchObject({ place: 7, stage: 25, me: true, far: false });
		expect(d.around.map((r: any) => r.place)).toEqual([4, 5, 6, 7, 8, 9, 10]);
		expect(d.around.map((r: any) => r.name)).toEqual(["선수3", "선수4", "선수5", "선수6", "선수7", "선수8", "선수9"]);
		expect(JSON.stringify(d)).not.toContain(ps[0]!.id); //      (nobody's id is given away)
		expect((await list(3)).me).toBeNull();
		expect((await list(3, "week")).rows.length).toBe(12);
		expect((await list(4)).rows).toEqual([]);
	});
	it("the same place in time: who was first", async () => {
		const [a, b] = [await player(), await player()];
		await a.play({ land: 5, stage: 9, secs: 200 });
		await db.prepare("UPDATE best SET at = at - 50 WHERE acct = ?").bind(a.id).run();
		await b.play({ land: 5, stage: 9, secs: 200 });
		const d = await list(5, "all", b);
		expect(d.rows.map((r: any) => r.me)).toEqual([false, true]);
		expect(d.me.place).toBe(2);
	});
	it("last week's runs are not in this week's list, but in the one for good", async () => {
		const p = await player();
		await p.play({ land: 6, stage: 12, secs: 400 });
		await db.prepare("UPDATE best SET span = span - 1 WHERE acct = ? AND span > 0").bind(p.id).run();
		expect((await list(6, "week")).rows.length).toBe(0);
		expect((await list(6, "all")).rows.length).toBe(1);
	});
	it("a score counts once, and says the same when it is sent again", async () => {
		const p = await player();
		const rid = newRid();
		const x = await p.play({ land: 7, rid });
		const y = await p.play({ land: 7, rid, stage: 40, secs: 2000 }, -1);
		expect(y.d.shown).toBe(x.d.shown);
		expect(await count("SELECT COUNT(*) AS n FROM scores WHERE acct = ?", p.id)).toBe(1);
		expect((await list(7, "all", p)).me.stage).toBe(20);
		const twice = newRid();
		const both = await Promise.all([1, 2, 3].map(() => p.play({ land: 7, rid: twice, stage: 21 }, -1)));
		expect(both.every((r) => r.status === 200)).toBe(true);
		expect(await count("SELECT COUNT(*) AS n FROM scores WHERE acct = ?", p.id)).toBe(2);
	});
	it("impossible ones are kept, with the reason, and not shown", async () => {
		const p = await phone();
		const cases: [object, number, string][] = [
			[{ secs: 20 }, 100000, "fast"],
			[{ secs: 600 }, 100, "early"],
			[{ stage: 30, won: true, secs: 900 }, 100000, "won"],
			[{ secs: 99999 }, 200000, "slow"],
			[{ ver: "0.1.0" }, 100000, "version"],
			[{ ver: "7.0.0" }, 100000, "version"],
			[{ job: "nosuchjob" }, 100000, "job"],
		];
		for (const [o, ago, flag] of cases) {
			const rid = newRid();
			expect((await p.play({ land: 8, rid, ...o }, ago)).d, flag).toMatchObject({ ok: true, shown: false });
			expect(await db.prepare("SELECT flag FROM scores WHERE rid = ?").bind(rid).first("flag")).toBe(flag);
		}
		const rid = newRid();
		await p.ask("POST", "/v1/run", { rid, land: 8, from: 1, job: "axe" });
		expect((await p.play({ land: 8, rid, job: "knight" }, -1)).d.shown).toBe(false);
		expect((await list(8, "all", p)).rows).toEqual([]);
	});
	it("somebody else's ticket is no ticket", async () => {
		const [a, b] = [await phone(), await phone()];
		const rid = newRid();
		await a.ask("POST", "/v1/run", { rid, land: 1, from: 1, job: "knight" });
		await db.batch([db.prepare("UPDATE runs SET at = at - 100000 WHERE rid = ?").bind(rid), db.prepare("UPDATE accounts SET clock = clock - 100000 WHERE id = ?").bind(a.id)]);
		expect((await b.play({ rid }, -1)).d).toMatchObject({ timed: false, shown: false });
		expect((await a.play({ rid }, -1)).d).toMatchObject({ timed: true, shown: true });
	});
	it("whoever has no nickname stands nowhere, and with one he stands there with what he has done", async () => {
		const [a, b, c] = [await player("둘째사람"), await phone(), await player("셋째사람")];
		await a.play({ land: 6, stage: 20 });
		await b.play({ land: 6, stage: 30, secs: 900 });
		await c.play({ land: 6, stage: 10 });
		let d = await list(6, "all", b);
		expect(d.rows.map((r: any) => r.name)).not.toContain("");
		expect(d.me).toMatchObject({ stage: 30, name: "", listed: false });
		expect(d.around).toEqual([]);
		const before = (await list(6, "all", c)).me.place;
		await b.name("첫째사람");
		d = await list(6, "all", b);
		expect(d.rows[0]).toMatchObject({ name: "첫째사람", stage: 30, me: true });
		expect(d.me).toMatchObject({ place: 1, listed: true });
		expect((await list(6, "week", b)).rows[0].name).toBe("첫째사람");
		expect((await list(6, "all", c)).me.place).toBe(before + 1);
		// ... and whoever was taken out is out, also with a better run and another name (the two lines of the README)
		await db.batch([db.prepare("UPDATE accounts SET barred = 1 WHERE name = '첫째사람'"), db.prepare("UPDATE best SET listed = 0 WHERE acct IN (SELECT id FROM accounts WHERE barred = 1)")]);
		await b.play({ land: 6, stage: 40, secs: 2000 });
		await db.prepare("UPDATE accounts SET name_at = 0 WHERE id = ?").bind(b.id).run();
		await b.name("다시온사람");
		forget();
		d = await list(6, "all", b);
		expect(d.rows.map((r: any) => r.name)).not.toContain("다시온사람");
		expect(d.me).toMatchObject({ stage: 40, listed: false });
	});
	it("a run from stage 13 stands behind one from 1 that got as far, and says so", async () => {
		const [a, b] = [await player(), await player()];
		await a.play({ land: 7, from: 13, stage: 45, secs: 700 });
		await b.play({ land: 7, from: 1, stage: 45, secs: 1500 });
		const rows = (await list(7)).rows.slice(0, 2);
		expect(rows.map((r: any) => [r.from, r.secs])).toEqual([[1, 1500], [13, 700]]);
		await a.play({ land: 7, from: 13, stage: 46, secs: 900 });
		expect((await list(7)).rows[0]).toMatchObject({ from: 13, stage: 46 });
	});
	it("tickets taken at once are worth the same hour once", async () => {
		const p = await phone();
		const rids = Array.from({ length: 5 }, newRid);
		for (const rid of rids) await p.ask("POST", "/v1/run", { rid, land: 1, from: 1, job: "knight" });
		// (650 s later: enough for one run of 600)
		await db.batch([db.prepare("UPDATE runs SET at = at - 650 WHERE acct = ?").bind(p.id), db.prepare("UPDATE accounts SET clock = clock - 650 WHERE id = ?").bind(p.id)]);
		const got = [];
		for (const rid of rids) got.push((await p.play({ rid, secs: 600 }, -1)).d.shown);
		expect(got).toEqual([true, false, false, false, false]);
		// (one after the other, as people play: all of them)
		for (let i = 0; i < 4; i++) {
			const rid = newRid();
			await p.ask("POST", "/v1/run", { rid, land: 1, from: 1, job: "knight" });
			await db.batch([db.prepare("UPDATE runs SET at = at - 600 WHERE acct = ?").bind(p.id), db.prepare("UPDATE accounts SET clock = clock - 600 WHERE id = ?").bind(p.id)]);
			expect((await p.play({ rid, secs: 600 }, -1)).d.shown).toBe(true);
		}
	});
	it("offline runs: as much as there was time for, and marked", async () => {
		const p = await player();
		expect((await p.play({ land: 2, secs: 600 }, -1)).d).toEqual(expect.objectContaining({ timed: false, shown: false })); //   the account is seconds old
		await db.prepare("UPDATE accounts SET clock = clock - 1500 WHERE id = ?").bind(p.id).run();
		expect((await p.play({ land: 2, secs: 600, stage: 20 }, -1)).d).toMatchObject({ timed: false, shown: true });
		expect((await p.play({ land: 2, secs: 700, stage: 21 }, -1)).d).toMatchObject({ timed: false, shown: true });
		expect((await p.play({ land: 2, secs: 600, stage: 22 }, -1)).d).toMatchObject({ timed: false, shown: false }); //         1300 of 1500 are taken
		const me = (await list(2, "all", p)).me;
		expect(me).toMatchObject({ stage: 21, timed: false });
		// ... and many at once cannot share the same time
		await db.prepare("UPDATE accounts SET clock = clock - 1000 WHERE id = ?").bind(p.id).run();
		const got = await Promise.all(Array.from({ length: 6 }, () => p.play({ land: 2, secs: 600, stage: 25 }, -1)));
		expect(got.filter((r) => r.d.shown).length).toBeLessThanOrEqual(2);
	});
	it("only the right kinds of values", async () => {
		const p = await phone();
		const good = { rid: newRid(), land: 1, from: 1, stage: 20, secs: 600, job: "knight", won: false, revived: false, ver: "0.14.0" };
		const bad: object[] = [{ rid: "xyz" }, { rid: 5 }, { land: 0 }, { land: 9 }, { land: 1.5 }, { land: "1" }, { from: 2 }, { stage: 51 }, { stage: 0 }, { stage: null }, { secs: -1 }, { secs: "600" }, { secs: 1e12 }, { job: "Knight" }, { job: "" }, { job: "a".repeat(40) }, { won: 1 }, { revived: "no" }, { ver: "1" }, { ver: 14 }];
		for (const o of bad) expect((await p.ask("POST", "/v1/score", { ...good, ...o })).d.error, JSON.stringify(o)).toBe("bad_field");
		for (const o of [{ rid: "" }, { land: 0 }, { from: 14 }, { job: "x y" }]) expect((await p.ask("POST", "/v1/run", { ...good, ...o })).d.error).toBe("bad_field");
		expect(await count("SELECT COUNT(*) AS n FROM scores WHERE acct = ?", p.id)).toBe(0);
		for (const q of ["", "?land=0", "?land=9", "?land=1.5", "?land=x", "?land=1&span=month"]) expect((await p.ask("GET", `/v1/rank${q}`)).status, q).toBe(400);
	});
	it("a list of 3,000 is read by the index: a hundred rows, not all of them", async () => {
		await db.batch([
			db.prepare("WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 3000) INSERT INTO accounts (id, clock, made, seen) SELECT printf('fill%05d', i), 0, 0, 0 FROM n"),
			// (the first 700 have a nickname, the others are in nobody's way)
			db.prepare("INSERT INTO best (span, land, acct, k, at, stage, secs, job, won, revived, timed, listed) SELECT 0, 4, id, 100 + CAST(substr(id, 5) AS INTEGER), 0, 20, 600, 'knight', 0, 0, 1, id <= 'fill00700' FROM accounts WHERE id LIKE 'fill%'"),
		]);
		const plan = async (sql: string, ...v: unknown[]) => JSON.stringify((await db.prepare(`EXPLAIN QUERY PLAN ${sql}`).bind(...v).all()).results);
		const top = await plan("SELECT b.acct, a.name, b.k, b.stage FROM best b JOIN accounts a ON a.id = b.acct WHERE b.span = ?1 AND b.land = ?2 AND b.listed = 1 ORDER BY b.k, b.at, b.acct LIMIT 100", 0, 4);
		expect(top).toContain("best_order");
		expect(top).not.toContain("TEMP B-TREE");
		const n = await plan("SELECT COUNT(*) FROM (SELECT 1 FROM best WHERE listed = 1 AND span = ?1 AND land = ?2 AND (k, at, acct) < (?3, ?4, ?5) LIMIT 1000)", 0, 4, 200, 0, "x");
		expect(n).toContain("COVERING INDEX best_order");
		const r = await db.prepare("SELECT b.acct, a.name FROM best b JOIN accounts a ON a.id = b.acct WHERE b.span = 0 AND b.land = 4 AND b.listed = 1 ORDER BY b.k, b.at, b.acct LIMIT 100").all();
		expect(r.meta.rows_read).toBeLessThan(500);
		const p = await player();
		await p.play({ land: 4, stage: 5, secs: 100 });
		const d = await list(4, "all", p);
		expect(d.rows.length).toBe(100);
		expect(d.me).toMatchObject({ place: 701, far: false });
		expect(d.around.length).toBe(4);
		// ... and his own place is counted to the thousandth and no further, and not again for a minute
		await db.prepare("UPDATE best SET listed = 1 WHERE acct LIKE 'fill%'").run();
		expect((await list(4, "all", p)).me.place).toBe(701);
		forget();
		const far = await list(4, "all", p);
		expect(far.me).toMatchObject({ place: 1001, far: true, listed: true });
		expect(far.around).toEqual([]);
	});
});
