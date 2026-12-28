import { createExecutionContext, createScheduledController, waitOnExecutionContext } from "cloudflare:test";
import { exports } from "cloudflare:workers";
import { describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { count, db, env, newRid, Phone, phone } from "./kit";

/** Cloudflare's own counters begin anew with every minute: what is counted must not lie across one. */
async function inOneMinute(): Promise<void> {
	const left = 60_000 - (Date.now() % 60_000);
	if (left < 8_000) await new Promise((r) => setTimeout(r, left + 50));
}

describe("the server itself", () => {
	it("health, unknown places, and CORS for the web build", async () => {
		const p = new Phone();
		const h = await p.ask("GET", "/health");
		expect(h.d.ok).toBe(true);
		expect(Math.abs(h.d.now - Date.now() / 1000)).toBeLessThan(5);
		for (const [m, path] of [["GET", "/"], ["GET", "/v1"], ["GET", "/v1/guest"], ["POST", "/v1/save"], ["PATCH", "/v1/save"], ["GET", "/v2/save"]]) expect((await p.ask(m!, path!)).status).toBe(404);
		const o: Response = await (exports as any).default.fetch("https://api.test/v1/save", { method: "OPTIONS", headers: { Origin: "https://elsewhere.test", "Access-Control-Request-Method": "PUT" } });
		expect(o.status).toBe(204);
		expect(o.headers.get("Access-Control-Allow-Origin")).toBe("*");
		expect(o.headers.get("Access-Control-Allow-Methods")).toContain("PUT");
		expect(o.headers.get("Access-Control-Allow-Headers")).toContain("Authorization");
	});
	it("garbage is a 400, never a 500", async () => {
		const p = await phone();
		for (const body of ["", "{", "[]", "null", '"x"', "\u0000", "{\"a\":".repeat(500)]) {
			for (const path of ["/v1/link", "/v1/login", "/v1/recover", "/v1/run", "/v1/score"]) expect((await p.ask("POST", path, body)).status, path + body.slice(0, 9)).toBe(400);
			p.ip = `10.77.${Math.floor(Math.random() * 250)}.${Math.floor(Math.random() * 250)}`;
		}
		const r: Response = await (exports as any).default.fetch("https://api.test/v1/login", { method: "POST", headers: { "CF-Connecting-IP": "10.8.8.8" }, body: new Uint8Array([0xff, 0xfe, 0x7b]) });
		expect(r.status).toBe(400);
		expect((await p.ask("POST", "/v1/login", { login: "x".repeat(9000), password: "y" })).status).toBe(413);
	});
	it("guessing a password is slowed down, for that ID and that address", async () => {
		await inOneMinute();
		await (await phone()).link("guessme");
		const p = new Phone();
		const got: number[] = [];
		for (let i = 0; i < 12; i++) got.push((await p.ask("POST", "/v1/login", { login: "guessme", password: `guess number ${i}` })).status);
		expect(got.slice(0, 10)).toEqual(Array(10).fill(403));
		expect(got.slice(10)).toEqual([429, 429]);
		// (also with the right one, or he would know that he has it)
		const r = await p.ask("POST", "/v1/login", { login: "guessme", password: "correct horse" });
		expect([r.status, r.d.error]).toEqual([429, "slow_down"]);
		expect(r.d.wait).toBeGreaterThan(0);
		expect((await new Phone().ask("POST", "/v1/login", { login: "guessme", password: "correct horse" })).status).toBe(200);
		const kept = JSON.stringify((await db.prepare("SELECT * FROM hits").all()).results);
		expect(kept).not.toContain("guessme");
		expect(kept).not.toContain(p.ip);
	});
	it("whoever guesses from everywhere slows himself down, and never keeps the owner out", async () => {
		const owner = await phone();
		await owner.link("targeted");
		const wrong = (p: Phone) => p.ask("POST", "/v1/login", { login: "targeted", password: "one more guess" }).then((r) => r.status);
		// (200 tries from as many places as it takes)
		await Promise.all(Array.from({ length: 20 }, async () => {
			const p = new Phone();
			for (let i = 0; i < 10; i++) expect(await wrong(p)).toBe(403);
		}));
		const more = new Phone();
		expect([await wrong(more), await wrong(more), await wrong(more), await wrong(more)]).toEqual([403, 403, 403, 429]);
		const { exports } = await import("cloudflare:workers");
		const page: Response = await (exports as any).default.fetch("https://api.test/delete", { method: "POST", headers: { "CF-Connecting-IP": "10.9.8.7", "Content-Type": "application/x-www-form-urlencoded" }, body: new URLSearchParams({ login: "targeted", password: "one more guess", sure: "yes" }) });
		expect(page.status).toBe(403); //                               (not 429: the page works for him too)
		expect((await new Phone().ask("POST", "/v1/login", { login: "targeted", password: "correct horse" })).status).toBe(200);
	}, 60_000);
	it("a flood of new accounts from one address is stopped", async () => {
		await inOneMinute();
		const p = new Phone();
		const got = await Promise.all(Array.from({ length: 30 }, () => p.ask("POST", "/v1/guest")));
		expect(got.filter((r) => r.status === 201).length).toBeLessThanOrEqual(20);
		expect(got.filter((r) => r.status === 429).length).toBeGreaterThanOrEqual(10);
	});
	it("a script does not get a hundred nicknames in a day from one address", async () => {
		const many = await Promise.all(Array.from({ length: 52 }, () => phone()));
		for (const p of many) p.ip = "10.200.0.1";
		const got: number[] = [];
		for (const [i, p] of many.entries()) got.push((await p.name(`bot${1000 + i}`)).status);
		expect(got).toEqual([...Array(50).fill(200), 429, 429]);
	});
	it("a database that is nearly full takes no new accounts, and goes on for everybody else", async () => {
		const p = await phone();
		const ask = async (m: string, path: string, DB_MOST: string) => {
			const ctx = createExecutionContext();
			const r = await worker.fetch(new Request(`https://api.test${path}`, { method: m, headers: { Authorization: `Bearer ${p.token}`, "CF-Connecting-IP": "10.201.0.1" } }) as never, { ...env, DB_MOST }, ctx);
			await waitOnExecutionContext(ctx);
			return [r.status, ((await r.json()) as { error?: string }).error];
		};
		await ask("POST", "/v1/guest", "1");
		expect(await ask("POST", "/v1/guest", "1")).toEqual([503, "full"]);
		expect((await ask("GET", "/v1/save", "1"))[0]).toBe(200);
		expect((await ask("POST", "/v1/guest", env.DB_MOST))[0]).toBe(201);
	});
	it("a flood of anything from one account is stopped", async () => {
		await inOneMinute();
		const p = await phone();
		const got: number[] = [];
		for (let i = 0; i < 10; i++) got.push(...(await Promise.all(Array.from({ length: 12 }, () => p.ask("GET", "/v1/save?have=0")))).map((r) => r.status));
		expect(got.filter((s) => s === 200).length).toBeLessThanOrEqual(90);
		expect(got).toContain(429);
	});
	it("an error inside says nothing outside, and its log holds no secret", async () => {
		const p = await phone();
		const lines: string[] = [];
		const spy = vi.spyOn(console, "error").mockImplementation((...a) => void lines.push(a.join(" ")));
		const broken = { ...env, DB: { prepare: () => { throw new Error("the disk is gone"); } } } as unknown as typeof env;
		const ctx = createExecutionContext();
		const r = await worker.fetch(new Request("https://api.test/v1/login?x=secret1", { method: "POST", headers: { Authorization: `Bearer ${p.token}` }, body: JSON.stringify({ login: "someone", password: "secret2 secret2" }) }) as never, broken, ctx);
		await waitOnExecutionContext(ctx);
		spy.mockRestore();
		expect(r.status).toBe(500);
		expect(await r.json()).toMatchObject({ error: "server" });
		expect(lines.length).toBe(1);
		for (const s of [p.token, "secret1", "secret2", "someone"]) expect(lines[0]).not.toContain(s);
	});
	it("the nightly cleaning takes what is old and nothing else", async () => {
		const DAY = 86400;
		const [young, old, played, named] = [await phone(), await phone(), await phone(), await phone()];
		await old.ask("PUT", "/v1/save", { rev: 0, doc: { junk: 1 } }); //     (a save alone is not a sign that anybody plays)
		await played.play({ secs: 1 }); //                                     (a result is, whatever it is worth)
		await named.link("keepme");
		for (const p of [old, played]) await db.prepare("UPDATE accounts SET seen = seen - ? WHERE id = ?").bind(31 * DAY, p.id).run();
		await db.prepare("UPDATE accounts SET seen = seen - ? WHERE id = ?").bind(1000 * DAY, named.id).run();
		for (const [rid, ago] of [[newRid(), 61], [newRid(), 59]] as const) {
			await young.ask("POST", "/v1/run", { rid, land: 1, from: 1, job: "knight" });
			await db.prepare("UPDATE runs SET at = at - ? WHERE rid = ?").bind(ago * DAY, rid).run();
		}
		const ctx = createExecutionContext();
		await worker.scheduled(createScheduledController(), env, ctx);
		await waitOnExecutionContext(ctx);
		const there = (id: string) => count("SELECT COUNT(*) AS n FROM accounts WHERE id = ?", id);
		expect([await there(young.id), await there(old.id), await there(played.id), await there(named.id)]).toEqual([1, 0, 1, 1]);
		expect(await count("SELECT COUNT(*) AS n FROM runs WHERE acct = ?", young.id)).toBe(1);
	});
});
