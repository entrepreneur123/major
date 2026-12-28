import { describe, expect, it } from "vitest";
import { clean } from "../src/index";
import { forget } from "../src/rank";
import { ENOUGH } from "../src/report";
import { count, db, env, Phone, phone, player } from "./kit";

const LAND = 2;
const names = async (p: Phone = new Phone()) => (await p.ask("GET", `/v1/rank?land=${LAND}&around=me`)).d.rows.map((r: any) => r.name) as string[];
const report = (p: Phone, name: unknown) => p.ask("POST", "/v1/report", { name });

/** Somebody whose report counts: his account is two days old and a run of his was believed. */
async function known(): Promise<Phone> {
	const p = await phone();
	expect((await p.play({ land: LAND, stage: 5, secs: 200 })).d.shown).toBe(true);
	await db.prepare("UPDATE accounts SET made = made - 172800 WHERE id = ?").bind(p.id).run();
	return p;
}

describe("a reported nickname", () => {
	it("is hidden once enough different players have reported it, its record stays, and he may choose another at once", async () => {
		const bad = await player("나쁜이름");
		const good = await player("착한이름");
		await bad.play({ land: LAND, stage: 30, secs: 900 });
		await good.play({ land: LAND, stage: 20, secs: 900 });
		const them = await Promise.all(Array.from({ length: ENOUGH }, known));
		for (const p of them.slice(1)) {
			expect((await report(p, "나쁜이름")).d.ok).toBe(true);
			expect((await report(p, "나쁜이름")).status).toBe(200); //      twice is once
		}
		expect(await names()).toEqual(["나쁜이름", "착한이름"]);
		expect((await bad.ask("GET", "/v1/account")).d).toMatchObject({ name: "나쁜이름", name_hid: false });
		await report(them[0]!, "나쁜이름");
		expect(await names()).toEqual(["", "착한이름"]);
		const card = (await bad.ask("GET", "/v1/account")).d;
		expect(card).toMatchObject({ name: "나쁜이름", name_hid: true, name_next: 0 });
		const me = (await bad.ask("GET", `/v1/rank?land=${LAND}&around=me`)).d.me;
		expect(me).toMatchObject({ place: 1, name: "", listed: true });
		// not the same again, in no size of letters; another one is shown, and nothing is left of what was said about the old one
		expect((await bad.name("나쁜이름")).d.error).toBe("name_word");
		expect((await bad.name("새이름")).d).toMatchObject({ name: "새이름", name_hid: false });
		expect(await names()).toEqual(["새이름", "착한이름"]);
		expect(await count("SELECT COUNT(*) AS n FROM reports WHERE acct = ?", bad.id)).toBe(0);
		expect((await bad.name("또다른이름")).d.error).toBe("name_soon");
	});

	it("new accounts and accounts without a run do not count, and one that was looked at stays", async () => {
		const p = await player("멀쩡한이름");
		await p.play({ land: LAND, stage: 40, secs: 3000 });
		for (let i = 0; i < ENOUGH + 2; i++) await report(await phone(), "멀쩡한이름");
		for (let i = 0; i < ENOUGH; i++) {
			const q = await phone();
			await q.play({ land: LAND, stage: 5, secs: 200 }); //             (played, but made just now)
			await report(q, "멀쩡한이름");
		}
		expect((await names())[0]).toBe("멀쩡한이름");
		expect(await count("SELECT COUNT(*) AS n FROM reports WHERE acct = ?", p.id)).toBe(ENOUGH * 2 + 2);
		await db.prepare("UPDATE accounts SET hid = 2 WHERE id = ?").bind(p.id).run();
		for (let i = 0; i < ENOUGH; i++) await report(await known(), "멀쩡한이름");
		forget();
		expect((await names())[0]).toBe("멀쩡한이름");
		expect((await p.ask("GET", "/v1/account")).d.name_hid).toBe(false);
	});

	it("who may, what about, and how often", async () => {
		expect((await report(new Phone(), "아무개")).status).toBe(401);
		const p = await player("내이름이다");
		expect((await report(p, 7)).status).toBe(400);
		expect((await report(p, "")).status).toBe(400);
		expect((await report(p, "가".repeat(65))).status).toBe(400);
		expect((await report(p, "없는사람")).d.ok).toBe(true);
		expect((await report(p, "내이름이다")).d.ok).toBe(true);
		expect(await count("SELECT COUNT(*) AS n FROM reports WHERE by = ?", p.id)).toBe(0);
		let last = 0;
		for (let i = 0; i < 25; i++) last = (await report(p, `없는사람${i}`)).status;
		expect(last).toBe(429);
	});

	it("goes with either account, and after half a year", async () => {
		const [a, b, c] = [await player("지울사람"), await known(), await known()];
		await a.play({ land: LAND, stage: 5, secs: 200 }); //                 (who has never played goes after a month anyway)
		await report(b, "지울사람");
		await report(c, "지울사람");
		await b.ask("DELETE", "/v1/account");
		expect(await count("SELECT COUNT(*) AS n FROM reports WHERE acct = ?", a.id)).toBe(1);
		await clean(env, Math.floor(Date.now() / 1000) + 179 * 86400);
		expect(await count("SELECT COUNT(*) AS n FROM reports WHERE acct = ?", a.id)).toBe(1);
		await clean(env, Math.floor(Date.now() / 1000) + 181 * 86400);
		expect(await count("SELECT COUNT(*) AS n FROM reports WHERE acct = ?", a.id)).toBe(0);
	});
});
