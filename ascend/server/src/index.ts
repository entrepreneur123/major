// ascend-api: accounts, cloud saves and the ranking of the game ASCEND. (README.md: what each address takes and gives.)
//
// The game is whole without this server; it may answer late or not at all. Nothing personal is asked for or kept: no e-mail, no name,
// no phone number, no address of a phone. Tokens and passwords are never written into a log: an error says its kind and its place only.

import { erase, guest, link, login, logout, maybe, me, name, recover, verify, who } from "./account";
import { answer, type Env, now, preflight, Refused, text } from "./http";
import { address, flood } from "./limits";
import { page } from "./page";
import { forget, rank, run, score } from "./rank";
import { report } from "./report";
import { weekOf } from "./rules";
import { read, write } from "./save";

const DAY = 86400;

async function route(req: Request, env: Env, ctx: ExecutionContext): Promise<Response> {
	const path = new URL(req.url).pathname;
	if (req.method === "OPTIONS") return preflight();
	await flood(env.RL_IP, address(req));
	const his = () => who(req, env, ctx);
	switch (`${req.method} ${path}`) {
		case "POST /v1/guest":
			return guest(req, env);
		case "POST /v1/link":
			return link(req, env, await his());
		case "POST /v1/login":
			return login(req, env);
		case "POST /v1/recover":
			return recover(req, env);
		case "POST /v1/logout":
			return logout(env, await his());
		case "GET /v1/account":
			return me(await his());
		case "DELETE /v1/account": {
			await erase(env, (await his()).id);
			forget();
			return answer({ ok: true });
		}
		case "PUT /v1/name": {
			const done = await name(req, env, await his());
			forget(); //                                          (the list shows the new one at once)
			return done;
		}
		case "GET /v1/save":
			return read(req, env, await his());
		case "PUT /v1/save":
			return write(req, env, await his());
		case "POST /v1/run":
			return run(req, env, await his());
		case "POST /v1/score":
			return score(req, env, await his());
		case "GET /v1/rank":
			return rank(req, env, await maybe(req, env, ctx));
		case "POST /v1/report":
			return report(req, env, await his());
		case "GET /health":
			await env.DB.prepare("SELECT 1").first();
			return answer({ ok: true });
		case "GET /delete":
			return page("ask");
		case "POST /delete":
			return deletePage(req, env);
	}
	throw new Refused(404, "no_such_place");
}

async function deletePage(req: Request, env: Env): Promise<Response> {
	const f = new URLSearchParams(await text(req, 4096));
	const id = (f.get("login") ?? "").trim();
	if (f.get("sure") !== "yes") return page("unsure", id.slice(0, 16));
	try {
		await erase(env, (await verify(req, env, id, f.get("password") ?? "")).id);
	} catch (e) {
		if (e instanceof Refused && e.status === 403) return page("wrong", id.slice(0, 16));
		if (e instanceof Refused && e.status === 429) return page("slow", id.slice(0, 16));
		throw e;
	}
	forget();
	return page("gone");
}

/**
 * Every night: what nobody needs any more. (A run may be laid aside and gone on with for weeks, so its ticket is kept for 60 days. A
 * guest's save can be opened on his own phone only, which has it too: he loses nothing but his place in the ranking.)
 */
export async function clean(env: Env, t: number): Promise<void> {
	const gone = (sql: string, ...v: number[]) => env.DB.prepare(sql).bind(...v);
	const r = await env.DB.batch([
		gone("DELETE FROM runs WHERE at < ?", t - 60 * DAY),
		gone("DELETE FROM scores WHERE at < ?", t - 90 * DAY),
		gone("DELETE FROM best WHERE span > 0 AND span < ?", weekOf(t) - 8),
		gone("DELETE FROM hits WHERE until < ?", t),
		gone("DELETE FROM reports WHERE at < ?", t - 180 * DAY),
		gone("DELETE FROM salts WHERE day < ?", Math.floor(t / DAY) - 1),
		gone("DELETE FROM tokens WHERE seen < ?", t - 400 * DAY),
		// guests nobody can reach any more, and those that looked in once and never got anywhere
		gone("DELETE FROM accounts WHERE id IN (SELECT id FROM accounts WHERE login IS NULL AND seen < ? LIMIT 2000)", t - 400 * DAY),
		gone("DELETE FROM accounts WHERE id IN (SELECT id FROM accounts WHERE login IS NULL AND seen < ? AND played = 0 LIMIT 2000)", t - 30 * DAY),
	]);
	const last = r[r.length - 1];
	// (the one line a night that says how full it is: README, 하루에 얼마나)
	console.log(JSON.stringify({ at: "clean", mb: Math.round((last?.meta.size_after ?? 0) / 1e5) / 10, of: Number(env.DB_MOST) / 1e6, guests: (r[r.length - 2]?.meta.changes ?? 0) + (last?.meta.changes ?? 0) }));
}

export default {
	async fetch(req, env, ctx): Promise<Response> {
		try {
			return await route(req, env, ctx);
		} catch (e) {
			if (e instanceof Refused) return answer({ error: e.error, ...e.more }, e.status);
			console.error(JSON.stringify({ at: `${req.method} ${new URL(req.url).pathname}`, what: e instanceof Error ? `${e.name}: ${e.message}`.slice(0, 300) : "?" }));
			return answer({ error: "server" }, 500);
		}
	},
	async scheduled(_controller, env, ctx): Promise<void> {
		ctx.waitUntil(clean(env, now()));
	},
} satisfies ExportedHandler<Env>;
