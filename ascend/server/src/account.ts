// Who somebody is. An account is made in silence for every phone (guest); with an ID and a password it can be reached from another
// one (link, login). There is no e-mail address to send a forgotten password to: the recovery code, shown once, is the way back.

import { answer, type Body, body, type Env, now, Refused, word } from "./http";
import { address, count, flood, take } from "./limits";
import { keyOf, nameFault } from "./names";
import { checkPass, hashCode, hashPass, hex, newCode, newToken, type Pass, random, readCode, same, sha256, TOKEN } from "./secret";

const DAY = 86400;
const PHONES = 10; //        an account is logged in on so many at once; one more logs the one out that was silent longest
const NAME_REST = 7 * DAY; // a nickname stays at least that long
const NAMERS = 50; //        first nicknames an address may take in a day: with one an account stands in the ranking (rank.ts)
const LOGIN = /^[A-Za-z0-9]{4,16}$/;

export interface Who {
	id: string;
	login: string | null;
	shown: string | null;
	name: string | null;
	name_at: number;
	hid: number; //           1: others have reported his nickname, the ranking shows none (report.ts)
	seen: number;
	made: number;
	hash: string; //          of the token he came with
}

/** The account the request's token belongs to, or 401. */
export async function who(req: Request, env: Env, ctx: ExecutionContext): Promise<Who> {
	const w = await maybe(req, env, ctx);
	if (!w) throw new Refused(401, "no_account");
	return w;
}

/** ... or null for a request without a (good) token. */
export async function maybe(req: Request, env: Env, ctx: ExecutionContext): Promise<Who | null> {
	const head = req.headers.get("Authorization") ?? "";
	const token = head.startsWith("Bearer ") ? head.slice(7) : "";
	if (!TOKEN.test(token)) return null;
	const hash = await sha256(token);
	const row = await env.DB.prepare(
		"SELECT a.id, a.login, a.shown, a.name, a.name_at, a.hid, a.made, t.seen FROM tokens t JOIN accounts a ON a.id = t.acct WHERE t.hash = ?",
	)
		.bind(hash)
		.first<Omit<Who, "hash">>();
	if (!row) return null;
	await flood(env.RL_ACCT, row.id);
	const t = now();
	if (t - row.seen > DAY) {
		// (once a day is enough to know which accounts nobody uses any more)
		ctx.waitUntil(
			env.DB.batch([
				env.DB.prepare("UPDATE tokens SET seen = ? WHERE hash = ?").bind(t, hash),
				env.DB.prepare("UPDATE accounts SET seen = ? WHERE id = ?").bind(t, row.id),
			]),
		);
	}
	return { ...row, hash };
}

/** A new token for an account, and the oldest ones over PHONES gone. */
function tokenFor(env: Env, id: string, hash: string): D1PreparedStatement[] {
	const t = now();
	return [
		env.DB.prepare("INSERT INTO tokens (hash, acct, made, seen) VALUES (?, ?, ?, ?)").bind(hash, id, t, t),
		env.DB.prepare("DELETE FROM tokens WHERE hash IN (SELECT hash FROM tokens WHERE acct = ? ORDER BY seen DESC, made DESC, hash = ? DESC LIMIT -1 OFFSET ?)").bind(id, hash, PHONES),
	];
}

const card = (w: { shown: string | null; name: string | null; name_at: number; hid: number }): Body => ({
	login: w.shown ?? "",
	name: w.name ?? "",
	name_next: w.name && w.hid !== 1 ? w.name_at + NAME_REST : 0,
	name_hid: w.hid === 1,
});

/** An ID and a nickname are for whoever says that he is 14 or older: before that the law wants a parent's yes. The game is whole without. */
function grown(b: Body): void {
	if (b.of14 !== true) throw new Refused(400, "age");
}

function password(b: Body): string {
	const v = b.password;
	if (typeof v !== "string" || v.length > 200) throw new Refused(400, "bad_field", { field: "password" });
	const n = [...v].length;
	if (n < 8) throw new Refused(400, "short_password");
	return v;
}

// --- the ways in ------------------------------------------------------------------------------------------------------------

let size = 0; // bytes of the whole database, as the last new account has left it

export async function guest(req: Request, env: Env): Promise<Response> {
	await flood(env.RL_HARD, `guest ${address(req)}`);
	// (when it is nearly full there are no new accounts: better than no save for anybody. The game goes on without one)
	if (size > Number(env.DB_MOST)) throw new Refused(503, "full");
	await take(env, `guest ${address(req)}`, 300, DAY); //     (a whole mobile network may stand behind one address)
	const id = hex(random(16));
	const token = newToken();
	const t = now();
	const r = await env.DB.batch([
		env.DB.prepare("INSERT INTO accounts (id, clock, made, seen) VALUES (?, ?, ?, ?)").bind(id, t, t, t),
		...tokenFor(env, id, await sha256(token)),
	]);
	size = r[0]?.meta.size_after ?? 0;
	return answer({ id, token, login: "", name: "", name_next: 0 }, 201);
}

export async function link(req: Request, env: Env, w: Who): Promise<Response> {
	await flood(env.RL_HARD, `link ${address(req)}`);
	const b = await body(req);
	const shown = word(b, "login", LOGIN);
	const pw = password(b);
	const login = shown.toLowerCase();
	if (w.login) {
		// He has that ID already and knows its password: a new recovery code (the answer with the first one was lost on its way, or
		// he has lost it himself).
		if (login !== w.login) throw new Refused(409, "linked");
		await verify(req, env, login, pw);
		const code = newCode();
		await env.DB.prepare("UPDATE accounts SET recover = ? WHERE id = ?").bind(await hashCode(code), w.id).run();
		return answer({ login: w.shown, recovery: code });
	}
	grown(b);
	if (pw.toLowerCase() === login) throw new Refused(400, "weak_password");
	// (looked up first, so that a taken ID costs no hashing; the index has the last word)
	if (await env.DB.prepare("SELECT 1 FROM accounts WHERE login = ?").bind(login).first()) throw new Refused(409, "taken");
	const p = await hashPass(pw);
	const code = newCode();
	try {
		const r = await env.DB.prepare("UPDATE accounts SET login = ?, shown = ?, salt = ?, pass = ?, iter = ?, recover = ? WHERE id = ? AND login IS NULL")
			.bind(login, shown, p.salt, p.pass, p.iter, await hashCode(code), w.id)
			.run();
		if (r.meta.changes !== 1) throw new Refused(409, "linked");
	} catch (e) {
		throw taken(e) ? new Refused(409, "taken") : e;
	}
	return answer({ login: shown, recovery: code });
}

/** Did a write fail because somebody else has that ID or name already? */
const taken = (e: unknown): boolean => e instanceof Error && e.message.includes("UNIQUE constraint failed");

interface Row extends Pass {
	id: string;
	shown: string;
	name: string | null;
	name_at: number;
	hid: number;
	recover: string;
}

const TRIES = 10; //        at one ID from one address, in 15 minutes ...
const TRIES_LATE = 3; //    ... once the ID has been tried so often in a day:
const TRIES_ALL = 200;

/**
 * The account with that ID and password, or 403: which of the two was wrong is not said.
 *
 * Who guesses from many addresses is slowed down at each of them, but an ID is never shut: whoever knows it could otherwise keep its
 * owner out of it (and from deleting it) for as long as he likes.
 */
export async function verify(req: Request, env: Env, login: string, pw: string): Promise<Row> {
	await flood(env.RL_HARD, `login ${address(req)}`);
	const known = LOGIN.test(login) && pw.length <= 200;
	const key = known ? login.toLowerCase() : "";
	const here = await take(env, `login ${key} ${address(req)}`, TRIES, 900);
	const all = await count(env, `login ${key}`, DAY);
	if (all.n > TRIES_ALL && here.n > TRIES_LATE) throw new Refused(429, "slow_down", { wait: here.wait });
	const row = known ? await env.DB.prepare("SELECT id, shown, name, name_at, hid, salt, pass, iter, recover FROM accounts WHERE login = ?").bind(key).first<Row>() : null;
	if (!(await checkPass(pw.slice(0, 200), row)) || !row) throw new Refused(403, "wrong");
	await here.forget();
	await all.forget();
	return row;
}

export async function login(req: Request, env: Env): Promise<Response> {
	const b = await body(req);
	if (typeof b.login !== "string" || typeof b.password !== "string") throw new Refused(400, "bad_field", { field: "login" });
	const row = await verify(req, env, b.login, b.password);
	const token = newToken();
	await env.DB.batch([...tokenFor(env, row.id, await sha256(token)), env.DB.prepare("UPDATE accounts SET seen = ? WHERE id = ?").bind(now(), row.id)]);
	return answer({ id: row.id, token, ...card(row) });
}

/** The password is lost: ID + recovery code + a new password. Every phone is logged out, the code is used up and a new one is given. */
export async function recover(req: Request, env: Env): Promise<Response> {
	await flood(env.RL_HARD, `recover ${address(req)}`);
	const b = await body(req);
	const key = word(b, "login", LOGIN).toLowerCase();
	const pw = password(b);
	if (pw.toLowerCase() === key) throw new Refused(400, "weak_password");
	const typed = typeof b.code === "string" ? readCode(b.code.slice(0, 64)) : "";
	await take(env, `recover ${key} ${address(req)}`, 10, 900);
	const row = await env.DB.prepare("SELECT id, shown, name, name_at, hid, recover FROM accounts WHERE login = ?").bind(key).first<Row>();
	const right = same(await sha256(typed), row?.recover ?? "0".repeat(64));
	if (!right || !row || typed === "") throw new Refused(403, "wrong");
	const p = await hashPass(pw);
	const code = newCode();
	const token = newToken();
	const r = await env.DB.batch([
		env.DB.prepare("UPDATE accounts SET salt = ?, pass = ?, iter = ?, recover = ?, seen = ? WHERE id = ? AND recover = ?").bind(p.salt, p.pass, p.iter, await hashCode(code), now(), row.id, row.recover),
		env.DB.prepare("DELETE FROM tokens WHERE acct = ? AND EXISTS (SELECT 1 FROM accounts WHERE id = ? AND salt = ?)").bind(row.id, row.id, p.salt),
	]);
	if (r[0]?.meta.changes !== 1) throw new Refused(403, "wrong"); //     (the same code twice at once: the first one has it)
	await env.DB.batch(tokenFor(env, row.id, await sha256(token)));
	return answer({ id: row.id, token, recovery: code, ...card(row) });
}

export async function logout(env: Env, w: Who): Promise<Response> {
	await env.DB.prepare("DELETE FROM tokens WHERE hash = ?").bind(w.hash).run();
	return answer({ ok: true });
}

export function me(w: Who): Response {
	return answer({ id: w.id, ...card(w) });
}

// --- the nickname --------------------------------------------------------------------------------------------------------------

export async function name(req: Request, env: Env, w: Who): Promise<Response> {
	const b = await body(req);
	if (typeof b.name !== "string" || b.name.length > 64) throw new Refused(400, "bad_field", { field: "name" });
	const want = b.name.normalize("NFC").trim();
	const fault = nameFault(want);
	if (fault) throw new Refused(400, fault);
	if (w.hid === 1 && keyOf(want) === keyOf(w.name ?? "")) throw new Refused(400, "name_word"); // (that is the one others have reported)
	if (want === w.name) return answer(card(w));
	if (!w.name) {
		if (!w.login) grown(b); //                              (who has an ID was asked then)
		await take(env, `name ${address(req)}`, NAMERS, DAY);
	}
	const t = now();
	try {
		const r = await env.DB.batch([
			env.DB.prepare("UPDATE accounts SET name = ?, name_key = ?, name_at = ?, hid = 0 WHERE id = ? AND (name IS NULL OR hid = 1 OR name_at <= ?)").bind(want, keyOf(want), t, w.id, t - NAME_REST),
			// (from now on he stands in the ranking, with what he has done so far)
			env.DB.prepare("UPDATE best SET listed = 1 WHERE acct = ?1 AND listed = 0 AND EXISTS (SELECT 1 FROM accounts WHERE id = ?1 AND name IS NOT NULL AND barred = 0)").bind(w.id),
			// (what was said about the old one says nothing about this one)
			env.DB.prepare("DELETE FROM reports WHERE acct = ?1 AND EXISTS (SELECT 1 FROM accounts WHERE id = ?1 AND name = ?2)").bind(w.id, want),
		]);
		if (r[0]?.meta.changes !== 1) throw new Refused(409, "name_soon", { name_next: w.name_at + NAME_REST });
	} catch (e) {
		throw taken(e) ? new Refused(409, "name_taken") : e;
	}
	return answer(card({ ...w, name: want, name_at: t, hid: 0 }));
}

// --- the end --------------------------------------------------------------------------------------------------------------------

/** All of it, in one stroke: everything else hangs on this row (migrations: ON DELETE CASCADE). */
export async function erase(env: Env, id: string): Promise<void> {
	await env.DB.prepare("DELETE FROM accounts WHERE id = ?").bind(id).run();
}
