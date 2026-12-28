// The cloud save: one JSON document an account, which the server keeps and does not look into.
//
// An account without an ID costs nothing to make, so what it may lay down here is little: GUEST_MOST each, and GROWTH a day for all of
// them at one address, or a script would have the whole database full in a week.
//
// Two phones may write at the same time. Who writes says which revision he has read; is that not the newest, nothing is written and he
// gets the newest (409): the app puts both together (Acct.merged) and tries again.

import { type Env, isDict, now, raw, Refused, text } from "./http";
import type { Who } from "./account";
import { address, take } from "./limits";

const DAY = 86400;
export const MOST = 256 * 1024; //      bytes of the document
export const GUEST_MOST = 96 * 1024; // ... of a guest's (cloud.gd sends no more than 90 KB; one with three runs in it has 16)
const ROOM = 16 * 1024; //              what every guest has free,
const GROWTH = 4 * 1024 * 1024; //      and what all guests of an address may grow by beyond that in a day

interface Row {
	rev: number;
	doc: string | null;
	at: number;
}

const told = (r: Row, more: string): string => `{"now":${Date.now() / 1000},"rev":${r.rev},"at":${r.at}${more}}`;

/** ?have=REV: the revision he has. The document is only sent when there is a newer one. rev 0 = nothing is kept yet. */
export async function read(req: Request, env: Env, w: Who): Promise<Response> {
	const asked = new URL(req.url).searchParams.get("have") ?? "-1";
	const have = /^\d{1,12}$/.test(asked) ? Number(asked) : -1;
	const r = await env.DB.prepare("SELECT rev, at, CASE WHEN rev = ? THEN NULL ELSE doc END AS doc FROM saves WHERE acct = ?").bind(have, w.id).first<Row>();
	if (!r) return raw(told({ rev: 0, doc: null, at: 0 }, ""));
	return raw(told(r, r.doc === null ? `,"same":true` : `,"doc":${r.doc}`));
}

/** {"rev": the revision he has read (0: there was none), "doc": {…}} */
export async function write(req: Request, env: Env, w: Who): Promise<Response> {
	let v: unknown;
	try {
		v = JSON.parse(await text(req, MOST + 1024));
	} catch (e) {
		throw e instanceof Refused ? e : new Refused(400, "bad_json");
	}
	if (!isDict(v) || !isDict(v.doc) || typeof v.rev !== "number" || !Number.isInteger(v.rev) || v.rev < 0) throw new Refused(400, "bad_field", { field: "doc" });
	const doc = JSON.stringify(v.doc);
	const size = new TextEncoder().encode(doc).byteLength;
	if (size > (w.login ? MOST : GUEST_MOST)) throw new Refused(413, "too_large");
	if (!w.login && size > ROOM) {
		const had = await env.DB.prepare("SELECT LENGTH(CAST(doc AS BLOB)) AS n FROM saves WHERE acct = ?").bind(w.id).first<number>("n");
		const more = size - Math.max(ROOM, had ?? 0);
		if (more > 0) await take(env, `growth ${address(req)}`, GROWTH, DAY, more);
	}
	const t = now();
	const r =
		v.rev === 0
			? await env.DB.prepare("INSERT INTO saves (acct, rev, doc, at) VALUES (?, 1, ?, ?) ON CONFLICT DO NOTHING").bind(w.id, doc, t).run()
			: await env.DB.prepare("UPDATE saves SET rev = rev + 1, doc = ?, at = ? WHERE acct = ? AND rev = ?").bind(doc, t, w.id, v.rev).run();
	if (r.meta.changes === 1) return raw(told({ rev: v.rev + 1, doc: null, at: t }, ""));
	const there = await env.DB.prepare("SELECT rev, doc, at FROM saves WHERE acct = ?").bind(w.id).first<Row>();
	return raw(there ? told(there, `,"error":"stale","doc":${there.doc}`) : told({ rev: 0, doc: null, at: 0 }, `,"error":"stale"`), 409);
}
