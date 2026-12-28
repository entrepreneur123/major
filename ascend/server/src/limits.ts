// How often. Two kinds of brakes:
//   Cloudflare's own counters (wrangler.jsonc: ratelimits) for floods: per address (IP) and per account, a minute long, in memory,
//   nothing kept. They count per place of theirs, so they are generous and not exact.
//   `take` for what must be exact and longer than a minute (guessing a password, making accounts): counted in the database under a
//   hash with a salt that is thrown away with the day, so no address and no ID is ever written down.

import { type Env, now, Refused } from "./http";
import { hex, random, sha256 } from "./secret";

/** Whose request it is: his address; of an IPv6 the /64 (the rest is his own to choose). */
export function address(req: Request): string {
	const ip = req.headers.get("CF-Connecting-IP") ?? "none";
	return ip.includes(":") ? ip.split(":").slice(0, 4).join(":") : ip;
}

export async function flood(limiter: RateLimit | undefined, key: string): Promise<void> {
	if (limiter && !(await limiter.limit({ key })).success) throw new Refused(429, "slow_down", { wait: 60 });
}

let salt: { day: number; v: string } | null = null;

async function saltOf(env: Env): Promise<string> {
	const day = Math.floor(now() / 86400);
	if (salt?.day !== day) {
		await env.DB.prepare("INSERT INTO salts (day, v) VALUES (?, ?) ON CONFLICT DO NOTHING").bind(day, hex(random(32))).run();
		const v = await env.DB.prepare("SELECT v FROM salts WHERE day = ?").bind(day).first<string>("v");
		salt = { day, v: v ?? "" };
	}
	return salt.v;
}

/** One more try at `what`, of `most` in `span` seconds. Too many = 429. Returns a function that forgets them (it was no guess after all). */
export async function take(env: Env, what: string, most: number, span: number): Promise<() => Promise<void>> {
	const key = await sha256(`${await saltOf(env)} ${what}`);
	const t = now();
	const row = await env.DB.prepare(
		`INSERT INTO hits (key, n, until) VALUES (?1, 1, ?2)
		 ON CONFLICT (key) DO UPDATE SET n = CASE WHEN until <= ?3 THEN 1 ELSE n + 1 END, until = CASE WHEN until <= ?3 THEN ?2 ELSE until END
		 RETURNING n, until`,
	)
		.bind(key, t + span, t)
		.first<{ n: number; until: number }>();
	if (row && row.n > most) throw new Refused(429, "slow_down", { wait: Math.max(1, row.until - t) });
	return async () => {
		await env.DB.prepare("DELETE FROM hits WHERE key = ?").bind(key).run();
	};
}
