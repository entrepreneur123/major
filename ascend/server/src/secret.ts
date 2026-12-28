// Tokens, passwords, recovery codes. None of them is ever stored or logged as it is.

export const random = (n: number): Uint8Array => crypto.getRandomValues(new Uint8Array(n));

export function hex(b: Uint8Array): string {
	let s = "";
	for (const x of b) s += x.toString(16).padStart(2, "0");
	return s;
}

const b64 = (b: Uint8Array): string => btoa(String.fromCharCode(...b));
const unb64 = (s: string): Uint8Array => Uint8Array.from(atob(s), (c) => c.charCodeAt(0));

export async function sha256(s: string): Promise<string> {
	return hex(new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s))));
}

/** Equal? In a time that does not say how much of it was right. */
export function same(a: string, b: string): boolean {
	const x = new TextEncoder().encode(a);
	const y = new TextEncoder().encode(b);
	return x.byteLength === y.byteLength && crypto.subtle.timingSafeEqual(x, y);
}

// --- the token: 32 random bytes, so its plain hash is enough to look it up by ------------------------------------------------

export const TOKEN = /^[A-Za-z0-9_-]{43}$/;

export function newToken(): string {
	return b64(random(32)).replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
}

// --- the password ------------------------------------------------------------------------------------------------------------

/** The most rounds Workers are known to do in one call; the runtime on this machine does more (README: 비밀번호). About 17 ms of CPU, more
 *  than the Free plan's 10 ms a request. Stored with each password, so it can be changed at any time: the old ones go on working. */
export const ITER = 100_000;

export interface Pass {
	salt: string;
	pass: string;
	iter: number;
}

async function derive(password: string, salt: Uint8Array, iter: number): Promise<string> {
	const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(password.normalize("NFC")), "PBKDF2", false, ["deriveBits"]);
	return b64(new Uint8Array(await crypto.subtle.deriveBits({ name: "PBKDF2", hash: "SHA-256", salt, iterations: iter }, key, 256)));
}

export async function hashPass(password: string): Promise<Pass> {
	const salt = random(16);
	return { salt: b64(salt), pass: await derive(password, salt, ITER), iter: ITER };
}

/** Is it his password? `p` = null (nobody has that ID): the same work is done, so that the time does not tell which IDs there are. */
export async function checkPass(password: string, p: Pass | null): Promise<boolean> {
	const got = await derive(password, p ? unb64(p.salt) : new Uint8Array(16), p?.iter ?? ITER);
	return same(got, p?.pass ?? b64(new Uint8Array(32))) && p !== null;
}

// --- the recovery code: ABCD-EFGH-JKMN-PQRS-TVWX, 100 random bits in letters nobody mixes up ---------------------------------------

const ALPHA = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"; // (Crockford: no I, L, O, U)

export function newCode(): string {
	let s = "";
	for (const x of random(20)) s += ALPHA[x & 31];
	return s.replace(/(.{4})(?=.)/g, "$1-");
}

/** As he typed it: small letters, spaces, an O for a zero. "" = it cannot be one. */
export function readCode(s: string): string {
	const c = s.toUpperCase().replace(/[\s-]/g, "").replaceAll("O", "0").replace(/[IL]/g, "1");
	return /^[0-9A-HJKMNP-TV-Z]{20}$/.test(c) ? c : "";
}

export const hashCode = (code: string): Promise<string> => sha256(readCode(code));
