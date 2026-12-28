import { createExecutionContext, createScheduledController, waitOnExecutionContext } from "cloudflare:test";
import { exports } from "cloudflare:workers";
import { describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { count, db, env, newRid, Phone, phone } from "./kit";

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
	it("a flood of new accounts from one address is stopped", async () => {
		const p = new Phone();
		const got = await Promise.all(Array.from({ length: 30 }, () => p.ask("POST", "/v1/guest")));
		expect(got.filter((r) => r.status === 201).length).toBeLessThanOrEqual(20);
		expect(got.filter((r) => r.status === 429).length).toBeGreaterThanOrEqual(10);
	});
	it("a flood of anything from one account is stopped", async () => {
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
		await played.ask("PUT", "/v1/save", { rev: 0, doc: {} });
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
