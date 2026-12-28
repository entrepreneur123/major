// What goes in and out: every answer is JSON with the server's time in it, everything that comes in is checked for its kind here.

export interface Env {
	DB: D1Database;
	RL_IP?: RateLimit;
	RL_HARD?: RateLimit;
	RL_ACCT?: RateLimit;
	VERSION_MIN: string;
	VERSION_MAX: string;
	LANDS: string;
	DB_MOST: string;
}

/** Thrown anywhere below the router: the answer it stands for. `error` is a word the app knows, never a sentence. */
export class Refused extends Error {
	constructor(
		readonly status: number,
		readonly error: string,
		readonly more: Record<string, unknown> = {},
	) {
		super(error);
	}
}

export const now = (): number => Math.floor(Date.now() / 1000);

// The web build runs on another address. Nothing here goes by cookies (the token stands in a header), so every address may ask.
const HEAD: Record<string, string> = {
	"Access-Control-Allow-Origin": "*",
	"Cache-Control": "no-store",
	"X-Content-Type-Options": "nosniff",
};

export function answer(body: Record<string, unknown>, status = 200): Response {
	return raw(JSON.stringify({ now: Date.now() / 1000, ...body }), status);
}

/** A body that is JSON already. */
export function raw(json: string, status = 200): Response {
	return new Response(json, { status, headers: { ...HEAD, "Content-Type": "application/json; charset=utf-8" } });
}

export function preflight(): Response {
	return new Response(null, {
		status: 204,
		headers: {
			...HEAD,
			"Access-Control-Allow-Methods": "GET, POST, PUT, DELETE, OPTIONS",
			"Access-Control-Allow-Headers": "Authorization, Content-Type",
			"Access-Control-Max-Age": "86400",
		},
	});
}

/** The body as text, never more than `max` bytes of it (whatever the sender says its length is). */
export async function text(req: Request, max: number): Promise<string> {
	if (Number(req.headers.get("Content-Length") ?? 0) > max) throw new Refused(413, "too_large");
	if (!req.body) return "";
	const parts: Uint8Array[] = [];
	let size = 0;
	for await (const part of req.body as unknown as AsyncIterable<Uint8Array>) {
		size += part.byteLength;
		if (size > max) throw new Refused(413, "too_large");
		parts.push(part);
	}
	const all = new Uint8Array(size);
	let at = 0;
	for (const part of parts) {
		all.set(part, at);
		at += part.byteLength;
	}
	try {
		return new TextDecoder("utf-8", { fatal: true }).decode(all);
	} catch {
		throw new Refused(400, "bad_json");
	}
}

export type Body = Record<string, unknown>;

export function isDict(v: unknown): v is Body {
	return typeof v === "object" && v !== null && !Array.isArray(v);
}

export async function body(req: Request, max = 4096): Promise<Body> {
	let v: unknown;
	try {
		v = JSON.parse(await text(req, max));
	} catch (e) {
		throw e instanceof Refused ? e : new Refused(400, "bad_json");
	}
	if (!isDict(v)) throw new Refused(400, "bad_json");
	return v;
}

// --- single fields: the right kind and the right form, or 400 with the field's name ---------------------------------------

const bad = (field: string): Refused => new Refused(400, "bad_field", { field });

export function word(b: Body, field: string, form: RegExp): string {
	const v = b[field];
	if (typeof v !== "string" || !form.test(v)) throw bad(field);
	return v;
}

export function whole(b: Body, field: string, lo: number, hi: number): number {
	const v = b[field];
	if (typeof v !== "number" || !Number.isInteger(v) || v < lo || v > hi) throw bad(field);
	return v;
}

export function number(b: Body, field: string, lo: number, hi: number): number {
	const v = b[field];
	if (typeof v !== "number" || !Number.isFinite(v) || v < lo || v > hi) throw bad(field);
	return v;
}

export function flag(b: Body, field: string): boolean {
	const v = b[field];
	if (typeof v !== "boolean") throw bad(field);
	return v;
}
