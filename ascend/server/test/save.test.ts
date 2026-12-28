import { describe, expect, it } from "vitest";
import { GUEST_MOST, MOST } from "../src/save";
import { count, db, phone } from "./kit";

describe("cloud save", () => {
	it("nothing, then what was written, and a short answer to who has it already", async () => {
		const p = await phone();
		expect((await p.ask("GET", "/v1/save")).d).toMatchObject({ rev: 0 });
		const doc = { acct: { w: { coin: { ab: [5, 1] } } }, 한글: "글\u2028자\"'\\", n: [1, 2.5, null, true] };
		expect((await p.ask("PUT", "/v1/save", { rev: 0, doc })).d.rev).toBe(1);
		expect((await p.ask("GET", "/v1/save")).d).toMatchObject({ rev: 1, doc });
		const same = (await p.ask("GET", "/v1/save?have=1")).d;
		expect(same.same).toBe(true);
		expect(same.doc).toBeUndefined();
		expect((await p.ask("GET", "/v1/save?have=0")).d.doc).toEqual(doc);
		expect((await p.ask("GET", "/v1/save?have=1%20OR%201=1")).d.doc).toEqual(doc);
	});
	it("a stale write changes nothing and gets the newest", async () => {
		const p = await phone();
		await p.ask("PUT", "/v1/save", { rev: 0, doc: { x: 1 } });
		await p.ask("PUT", "/v1/save", { rev: 1, doc: { x: 2 } });
		for (const rev of [0, 1, 3, 99]) {
			const r = await p.ask("PUT", "/v1/save", { rev, doc: { x: "lost" } });
			expect(r.status).toBe(409);
			expect(r.d).toMatchObject({ error: "stale", rev: 2, doc: { x: 2 } });
		}
		expect((await p.ask("PUT", "/v1/save", { rev: 2, doc: { x: 3 } })).d.rev).toBe(3);
	});
	it("a revision that never was, on an empty account", async () => {
		const p = await phone();
		const r = await p.ask("PUT", "/v1/save", { rev: 7, doc: { x: 1 } });
		expect([r.status, r.d.rev, r.d.doc]).toEqual([409, 0, undefined]);
	});
	it("twenty writers at once: one wins every round, no write is lost unseen", async () => {
		const p = await phone();
		for (let round = 0; round < 3; round++) {
			const got = await Promise.all(Array.from({ length: 20 }, (_, i) => p.ask("PUT", "/v1/save", { rev: round, doc: { who: i } })));
			const won = got.filter((r) => r.status === 200);
			expect(won.length).toBe(1);
			expect(won[0]!.d.rev).toBe(round + 1);
			expect(got.filter((r) => r.status === 409).length).toBe(19);
			const i = got.findIndex((r) => r.status === 200);
			expect((await p.ask("GET", "/v1/save")).d.doc).toEqual({ who: i });
		}
	});
	it("writers that merge and try again: everybody's part arrives", async () => {
		const p = await phone();
		const add = async (i: number) => {
			let rev = 0;
			let doc: Record<string, number> = {};
			for (let k = 0; k < 40; k++) {
				const r = await p.ask("PUT", "/v1/save", { rev, doc: { ...doc, [`p${i}`]: 1 } });
				if (r.status === 200) return;
				rev = r.d.rev;
				doc = r.d.doc ?? {};
			}
			throw new Error("never got through");
		};
		await Promise.all(Array.from({ length: 8 }, (_, i) => add(i)));
		expect(Object.keys((await p.ask("GET", "/v1/save")).d.doc).length).toBe(8);
	});
	const fill = (n: number) => ({ s: "x".repeat(n - 8) }); //    {"s":""} is 8 bytes
	it("256 KB and no more, and only a JSON object", async () => {
		const p = await phone();
		await p.link("bigsave");
		expect((await p.ask("PUT", "/v1/save", { rev: 0, doc: fill(MOST + 1) })).status).toBe(413);
		expect((await p.ask("PUT", "/v1/save", { rev: 0, doc: fill(MOST * 4) })).status).toBe(413);
		expect((await p.ask("PUT", "/v1/save", { rev: 0, doc: { s: "가".repeat(MOST / 3) } })).status).toBe(413);
		expect((await p.ask("PUT", "/v1/save", { rev: 0, doc: fill(MOST) })).status).toBe(200);
		for (const bad of ["", "{", "[]", "null", "5", '{"rev":1}', '{"rev":1,"doc":[]}', '{"rev":1,"doc":"x"}', '{"rev":"1","doc":{}}', '{"rev":-1,"doc":{}}', '{"rev":1.5,"doc":{}}', '{"doc":{}}', '{"rev":1,"doc":null}']) {
			expect((await p.ask("PUT", "/v1/save", bad)).status, bad).toBe(400);
		}
		expect((await p.ask("GET", "/v1/save")).d.rev).toBe(1);
	});
	it("a guest has less room, and all guests of an address have 4 MB a day together", async () => {
		const p = await phone();
		expect((await p.ask("PUT", "/v1/save", { rev: 0, doc: fill(GUEST_MOST + 1) })).status).toBe(413);
		const put = async (n: number) => {
			const q = await phone();
			q.ip = p.ip;
			return q.ask("PUT", "/v1/save", { rev: 0, doc: fill(n) });
		};
		// (51 of the largest have grown by 80 KB each beyond what everybody has free: 4 MB)
		const got: number[] = [];
		for (let i = 0; i < 53; i++) got.push((await put(GUEST_MOST)).status);
		expect(got).toEqual([...Array(51).fill(200), 429, 429]);
		// a real one is not in anybody's way, nor is one that only changes, nor who has an ID
		expect((await put(16 * 1024)).status).toBe(200);
		await p.ask("PUT", "/v1/save", { rev: 0, doc: fill(16 * 1024) });
		expect((await p.ask("PUT", "/v1/save", { rev: 1, doc: { ...fill(16 * 1024 - 9), a: 1 } })).status).toBe(200);
		expect((await p.ask("PUT", "/v1/save", { rev: 2, doc: fill(20 * 1024) })).status).toBe(429);
		await p.link("saferoom");
		expect((await p.ask("PUT", "/v1/save", { rev: 2, doc: fill(20 * 1024) })).status).toBe(200);
	});
	it("nobody reads or writes another account's", async () => {
		const [a, b] = [await phone(), await phone()];
		await a.ask("PUT", "/v1/save", { rev: 0, doc: { mine: "a" } });
		expect((await b.ask("GET", "/v1/save")).d.doc).toBeUndefined();
		await b.ask("PUT", "/v1/save", { rev: 0, doc: { mine: "b" } });
		expect((await a.ask("GET", "/v1/save")).d.doc).toEqual({ mine: "a" });
	});
	it("SQL in every place is only text", async () => {
		const p = await phone();
		const evil = "'; DROP TABLE accounts; --";
		await p.ask("PUT", "/v1/save", { rev: 0, doc: { [evil]: evil } });
		expect((await p.ask("GET", "/v1/save")).d.doc).toEqual({ [evil]: evil });
		for (const [m, path, body] of [
			["POST", "/v1/login", { login: evil, password: evil }],
			["POST", "/v1/recover", { login: evil, code: evil, password: evil }],
			["PUT", "/v1/name", { name: evil }],
			["POST", "/v1/run", { rid: evil, land: 1, from: 1, job: "knight" }],
			["POST", "/v1/run", { rid: "0011223344556677", land: "1 OR 1=1", from: 1, job: "knight" }],
			["POST", "/v1/run", { rid: "0011223344556677", land: 1, from: 1, job: evil }],
			["GET", `/v1/rank?land=${encodeURIComponent("1 OR 1=1")}&span=all`, undefined],
			["GET", `/v1/rank?land=1&span=${encodeURIComponent(evil)}`, undefined],
		] as const) {
			const r = await p.ask(m, path, body);
			expect(r.status, path).toBeGreaterThanOrEqual(400);
			expect(r.status, path).toBeLessThan(500);
		}
		expect(await count("SELECT COUNT(*) AS n FROM accounts")).toBeGreaterThan(5);
		expect(await db.prepare("SELECT COUNT(*) AS n FROM runs").first("n")).toBe(0);
	});
});
