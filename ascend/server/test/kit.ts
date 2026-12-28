// What all tests use: a phone that asks the real Worker over its fetch(), each from an address of its own.
import { env as raw, exports } from "cloudflare:workers";
import { expect } from "vitest";
import type { Env } from "../src/http";

export const env = raw as unknown as Env;
export const db = env.DB;
type Json = Record<string, any>;
export interface Got {
	status: number;
	d: Json;
}

let made = 0;

export class Phone {
	token = "";
	id = "";
	ip = `10.${(made >> 8) & 255}.${made & 255}.${1 + (made++ % 250)}`;

	async ask(method: string, path: string, body?: unknown, head: Record<string, string> = {}): Promise<Got> {
		const headers: Record<string, string> = { "CF-Connecting-IP": this.ip, ...head };
		if (this.token && !("Authorization" in head)) headers.Authorization = `Bearer ${this.token}`;
		const r = await (exports as any).default.fetch(`https://api.test${path}`, { method, headers, body: body === undefined ? undefined : typeof body === "string" ? body : JSON.stringify(body) });
		const text = await r.text();
		const d = JSON.parse(text) as Json;
		expect(typeof d.now, `${method} ${path} says the time`).toBe("number");
		return { status: r.status, d };
	}

	async guest(): Promise<this> {
		const r = await this.ask("POST", "/v1/guest");
		expect(r.status).toBe(201);
		this.token = r.d.token;
		this.id = r.d.id;
		return this;
	}

	async link(login: string, password = "correct horse"): Promise<string> {
		const r = await this.ask("POST", "/v1/link", { login, password, of14: true });
		expect(r.status, JSON.stringify(r.d)).toBe(200);
		return r.d.recovery;
	}

	/** A nickname: from then on he stands in the ranking. */
	name(name: string): Promise<Got> {
		return this.ask("PUT", "/v1/name", { name, of14: true });
	}

	/** A run that started `ago` seconds before now and is over now (his account is at least that old). */
	async play(o: Json, ago = 100_000): Promise<Got> {
		const rid = o.rid ?? newRid();
		const c = { land: 1, from: 1, stage: 20, secs: 600, job: "knight", won: false, revived: false, ver: "0.14.0", ...o, rid };
		if (ago >= 0) {
			expect((await this.ask("POST", "/v1/run", { rid, land: c.land, from: c.from, job: c.job })).status).toBe(200);
			await db.batch([
				db.prepare("UPDATE runs SET at = at - ? WHERE acct = ? AND rid = ?").bind(ago, this.id, rid),
				db.prepare("UPDATE accounts SET clock = MIN(clock, unixepoch() - ?) WHERE id = ?").bind(ago, this.id),
			]);
		}
		return this.ask("POST", "/v1/score", c);
	}
}

export const newRid = (): string => [...crypto.getRandomValues(new Uint8Array(8))].map((x) => x.toString(16).padStart(2, "0")).join("");
export const phone = (): Promise<Phone> => new Phone().guest();
/** ... whose account has a nickname. */
export async function player(name = `선수${made + 100}`): Promise<Phone> {
	const p = await phone();
	expect((await p.name(name)).status).toBe(200);
	return p;
}
export const count = async (sql: string, ...v: unknown[]): Promise<number> => (await db.prepare(sql).bind(...v).first<number>("n")) ?? -1;
