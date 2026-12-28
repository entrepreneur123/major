import { describe, expect, it } from "vitest";
import { nameFault } from "../src/names";
import { checkPass, hashPass, ITER, newCode, readCode } from "../src/secret";
import { count, db, Phone, phone } from "./kit";

describe("guest", () => {
	it("gives an id and a token, and keeps only the token's hash", async () => {
		const p = await phone();
		expect(p.id).toMatch(/^[0-9a-f]{32}$/);
		expect(p.token).toMatch(/^[A-Za-z0-9_-]{43}$/);
		const all = JSON.stringify((await db.prepare("SELECT * FROM tokens").all()).results) + JSON.stringify((await db.prepare("SELECT * FROM accounts").all()).results);
		expect(all).not.toContain(p.token);
		expect(all).toContain(p.id);
		expect((await p.ask("GET", "/v1/account")).d).toMatchObject({ id: p.id, login: "", name: "", name_next: 0 });
	});
	it("says no to a token that is missing, wrong, cut off, or of another kind", async () => {
		const p = await phone();
		const heads = ["", "Bearer", "Bearer ", `Bearer ${p.token.slice(0, 42)}`, `Bearer ${p.token}x`, `Basic ${p.token}`, `Bearer ${"A".repeat(43)}`, `Bearer ' OR 1=1 --`, p.token];
		for (const Authorization of heads) {
			for (const [m, path] of [["GET", "/v1/account"], ["GET", "/v1/save"], ["PUT", "/v1/save"], ["PUT", "/v1/name"], ["POST", "/v1/run"], ["POST", "/v1/score"], ["POST", "/v1/link"], ["POST", "/v1/logout"], ["DELETE", "/v1/account"]] as const) {
				const r = await new Phone().ask(m, path, m === "GET" ? undefined : {}, { Authorization });
				expect(r.status, `${m} ${path} ${Authorization}`).toBe(401);
				expect(r.d.error).toBe("no_account");
			}
		}
	});
});

describe("ID and password", () => {
	it("link, login on another phone, both work", async () => {
		const a = await phone();
		const code = await a.link("Minsu77");
		expect(code).toMatch(/^([0-9A-HJKMNP-TV-Z]{4}-){4}[0-9A-HJKMNP-TV-Z]{4}$/);
		const b = new Phone();
		const r = await b.ask("POST", "/v1/login", { login: "mINSU77", password: "correct horse" });
		expect(r.status).toBe(200);
		expect(r.d).toMatchObject({ id: a.id, login: "Minsu77", name: "" });
		expect(r.d.token).not.toBe(a.token);
		b.token = r.d.token;
		expect((await b.ask("GET", "/v1/account")).d.id).toBe(a.id);
		expect((await a.ask("GET", "/v1/account")).d.id).toBe(a.id);
		const row = JSON.stringify(await db.prepare("SELECT * FROM accounts WHERE id = ?").bind(a.id).first());
		expect(row).not.toContain("correct horse");
		expect(row).not.toContain(code);
		expect(row).not.toContain(code.replaceAll("-", ""));
	});
	it("wrong password and unknown ID get the same answer", async () => {
		await (await phone()).link("twinsame");
		const p = new Phone();
		const x = await p.ask("POST", "/v1/login", { login: "twinsame", password: "not that one" });
		const y = await p.ask("POST", "/v1/login", { login: "nobodyhere", password: "not that one" });
		const z = await p.ask("POST", "/v1/login", { login: "' OR '1'='1", password: "' OR '1'='1" });
		for (const r of [x, y, z]) expect([r.status, r.d.error]).toEqual([403, "wrong"]);
	});
	it("an ID is taken once, whatever the size of its letters, also by two at the same moment", async () => {
		await (await phone()).link("OnlyOne");
		const p = await phone();
		expect((await p.ask("POST", "/v1/link", { login: "onlyone", password: "correct horse", of14: true })).d.error).toBe("taken");
		const many = await Promise.all(Array.from({ length: 6 }, () => phone()));
		const got = await Promise.all(many.map((q) => q.ask("POST", "/v1/link", { login: "racing", password: "correct horse", of14: true })));
		expect(got.filter((r) => r.status === 200).length).toBe(1);
		expect(got.filter((r) => r.d.error === "taken").length).toBe(5);
	});
	it("an account has one ID", async () => {
		const p = await phone();
		await p.link("firstid");
		expect((await p.ask("POST", "/v1/link", { login: "secondid", password: "correct horse" })).d.error).toBe("linked");
	});
	it("with his own ID and password again he gets a new recovery code, and the old one is worth nothing", async () => {
		const p = await phone();
		const code = await p.link("lostanswer");
		expect((await p.ask("POST", "/v1/link", { login: "lostanswer", password: "not that one" })).d.error).toBe("wrong");
		const r = await p.ask("POST", "/v1/link", { login: "LostAnswer", password: "correct horse" });
		expect([r.status, r.d.login]).toEqual([200, "lostanswer"]);
		const q = new Phone();
		expect((await q.ask("POST", "/v1/recover", { login: "lostanswer", code, password: "a new password" })).d.error).toBe("wrong");
		expect((await q.ask("POST", "/v1/recover", { login: "lostanswer", code: r.d.recovery, password: "a new password" })).status).toBe(200);
	});
	it("an ID and a first nickname only for whoever says that he is 14", async () => {
		const p = await phone();
		for (const of14 of [undefined, false, "yes", 1, null]) {
			expect((await p.ask("POST", "/v1/link", { login: "tooyoung", password: "correct horse", of14 })).d.error, String(of14)).toBe("age");
			expect((await p.ask("PUT", "/v1/name", { name: "꼬마", of14 })).d.error, String(of14)).toBe("age");
		}
		expect((await p.ask("GET", "/v1/account")).d).toMatchObject({ login: "", name: "" });
		await p.link("oldenough");
		expect((await p.ask("PUT", "/v1/name", { name: "어른" })).status).toBe(200); //   (he was asked for the ID)
	});
	it("asks for a proper ID and password", async () => {
		const p = await phone();
		const fault = async (login: unknown, password: unknown) => (await p.ask("POST", "/v1/link", { login, password, of14: true })).d.error;
		for (const id of ["abc", "a".repeat(17), "홍길동홍길동", "has space", "a;drop", "", 1234, null, ["abcd"]]) expect(await fault(id, "correct horse"), String(id)).toBe("bad_field");
		expect(await fault("goodid1", "1234567")).toBe("short_password");
		expect(await fault("goodid1", "")).toBe("short_password");
		expect(await fault("goodid12", "GoodID12")).toBe("weak_password");
		expect(await fault("goodid1", "x".repeat(201))).toBe("bad_field");
		expect(await fault("goodid1", 12345678)).toBe("bad_field");
		expect(await fault("goodid1", "비밀번호입니다요")).toBeUndefined();
	});
	it("logout ends this phone's token and no other", async () => {
		const a = await phone();
		await a.link("twophones");
		const b = new Phone();
		b.token = (await b.ask("POST", "/v1/login", { login: "twophones", password: "correct horse" })).d.token;
		expect((await b.ask("POST", "/v1/logout")).status).toBe(200);
		expect((await b.ask("GET", "/v1/account")).status).toBe(401);
		expect((await a.ask("GET", "/v1/account")).status).toBe(200);
	});
	it("ten phones at most: the eleventh logs one out, never itself", async () => {
		const a = await phone();
		await a.link("manyphones");
		let last = new Phone();
		for (let i = 0; i < 10; i++) {
			last = new Phone();
			last.token = (await last.ask("POST", "/v1/login", { login: "manyphones", password: "correct horse" })).d.token;
		}
		expect(await count("SELECT COUNT(*) AS n FROM tokens WHERE acct = ?", a.id)).toBe(10);
		expect((await last.ask("GET", "/v1/account")).status).toBe(200);
	});
	it("PBKDF2 with a salt of its own each time", async () => {
		const [x, y] = [await hashPass("the same"), await hashPass("the same")];
		expect(x.iter).toBe(ITER);
		expect(x.pass).not.toBe(y.pass);
		expect(await checkPass("the same", x)).toBe(true);
		expect(await checkPass("the samf", x)).toBe(false);
		expect(await checkPass("the same", null)).toBe(false);
		// (a syllable typed as letters put together is the same syllable)
		expect(await checkPass("한글비밀번호".normalize("NFD"), await hashPass("한글비밀번호"))).toBe(true);
	});
});

describe("recovery code", () => {
	it("sets a new password, logs every phone out, is used up, and gives a new code", async () => {
		const a = await phone();
		const code = await a.link("forgetful");
		const b = new Phone();
		// (as people type: small letters, no lines, an o for the zero)
		const r = await b.ask("POST", "/v1/recover", { login: "Forgetful", code: code.toLowerCase().replaceAll("-", " ").replaceAll("0", "o"), password: "a new password" });
		expect(r.status, JSON.stringify(r.d)).toBe(200);
		expect(r.d.id).toBe(a.id);
		expect(r.d.recovery).not.toBe(code);
		expect((await a.ask("GET", "/v1/account")).status).toBe(401);
		b.token = r.d.token;
		expect((await b.ask("GET", "/v1/account")).status).toBe(200);
		const c = new Phone();
		expect((await c.ask("POST", "/v1/login", { login: "forgetful", password: "correct horse" })).status).toBe(403);
		expect((await c.ask("POST", "/v1/login", { login: "forgetful", password: "a new password" })).status).toBe(200);
		expect((await c.ask("POST", "/v1/recover", { login: "forgetful", code, password: "another one" })).status).toBe(403);
		expect((await c.ask("POST", "/v1/recover", { login: "forgetful", code: r.d.recovery, password: "another one" })).status).toBe(200);
	});
	it("the same code twice at once works once", async () => {
		const code = await (await phone()).link("doublecode");
		const got = await Promise.all([1, 2, 3, 4].map((i) => new Phone().ask("POST", "/v1/recover", { login: "doublecode", code, password: `password ${i}` })));
		expect(got.filter((r) => r.status === 200).length).toBe(1);
		const won = got.findIndex((r) => r.status === 200) + 1;
		expect((await new Phone().ask("POST", "/v1/login", { login: "doublecode", password: `password ${won}` })).status).toBe(200);
		const w = new Phone();
		w.token = got[won - 1]!.d.token;
		expect((await w.ask("GET", "/v1/account")).status).toBe(200);
	});
	it("a wrong, empty or missing code is refused, an account without an ID has none", async () => {
		await (await phone()).link("lockedout");
		const p = new Phone();
		for (const code of ["", "0000-0000-0000-0000-0000", null, 5, "x".repeat(500)]) expect((await p.ask("POST", "/v1/recover", { login: "lockedout", code, password: "a new password" })).status).toBe(403);
		expect((await p.ask("POST", "/v1/recover", { login: "nosuchid", code: newCode(), password: "a new password" })).status).toBe(403);
	});
	it("codes are read as they are written", () => {
		for (let i = 0; i < 200; i++) {
			const c = newCode();
			expect(readCode(c)).toBe(c.replaceAll("-", ""));
		}
		expect(readCode("ooooiiiillll1111ABCD")).toBe("0000111111111111ABCD");
		expect(readCode("ABCD")).toBe("");
	});
});

describe("nickname", () => {
	it("the rules", () => {
		for (const ok of ["민수", "졸라맨", "Hero", "불꽃검사123", "가나다라마바사아자차", "a1", "Peacock", "클래스A", "보라색", "Class1", "자두맛사탕"]) expect(nameFault(ok), ok).toBe("");
		for (const no of ["", "가", "가나다라마바사아자차카", "a b", "김민수!", "ㅋㅋㅋ", "ㅅㅂ", "😀😀", "a\u200bb", "가\n나", "<b>", "ａｂｃ", "'; DROP"]) expect(nameFault(no), no).toBe("name_form");
		for (const no of ["시발", "시1발", "시a발", "개새끼야", "병신123", "fuck", "FuCk", "sh1t", "5hit", "Bitch1", "운영자", "운1영자", "ADMIN", "adm1n", "GM", "ass", "a55", "나치", "섹스왕", "sibal"]) expect(nameFault(no), no).toBe("name_word");
	});
	it("can be had once, is nobody else's, and stays for a week", async () => {
		const [a, b] = [await phone(), await phone()];
		const r = await a.name(" 불꽃검사 ");
		expect(r.d.name).toBe("불꽃검사");
		expect(r.d.name_next - r.d.now).toBeGreaterThan(6.9 * 86400);
		expect((await b.name("불꽃검사")).d.error).toBe("name_taken");
		expect((await b.name("불꽃검사".normalize("NFD"))).d.error).toBe("name_taken");
		expect((await a.name("불꽃검사")).status).toBe(200);
		const soon = await a.name("얼음검사");
		expect([soon.status, soon.d.error]).toEqual([409, "name_soon"]);
		await db.prepare("UPDATE accounts SET name_at = name_at - 604800 WHERE id = ?").bind(a.id).run();
		expect((await a.name("얼음검사")).d.name).toBe("얼음검사");
		expect((await b.name("불꽃검사")).status).toBe(200);
		expect((await (await phone()).name("HERO1")).status).toBe(200);
		expect((await (await phone()).name("hero1")).d.error).toBe("name_taken");
	});
	it("two at the same moment: one has it", async () => {
		const many = await Promise.all(Array.from({ length: 5 }, () => phone()));
		const got = await Promise.all(many.map((p) => p.name("동시에")));
		expect(got.filter((r) => r.status === 200).length).toBe(1);
	});
});

describe("deletion", () => {
	const left = async (id: string): Promise<number> => {
		let n = await count("SELECT COUNT(*) AS n FROM accounts WHERE id = ?", id);
		for (const t of ["tokens", "saves", "runs", "scores", "best"]) n += await count(`SELECT COUNT(*) AS n FROM ${t} WHERE acct = ?`, id);
		return n;
	};
	const whole = async (login: string): Promise<Phone> => {
		const p = await phone();
		await p.link(login);
		await p.ask("PUT", "/v1/save", { rev: 0, doc: { a: 1 } });
		await p.play({});
		await p.ask("POST", "/v1/run", { rid: "00112233aabbccdd", land: 1, from: 1, job: "knight" });
		expect(await left(p.id)).toBe(7); //   account, token, save, open run, score, best twice
		return p;
	};
	it("in the app: everything is gone at once", async () => {
		const p = await whole("deleteme");
		expect((await p.ask("DELETE", "/v1/account")).status).toBe(200);
		expect(await left(p.id)).toBe(0);
		expect((await p.ask("GET", "/v1/save")).status).toBe(401);
		expect((await new Phone().ask("POST", "/v1/login", { login: "deleteme", password: "correct horse" })).status).toBe(403);
		await (await phone()).link("deleteme"); // (the ID is free again)
	});
	it("on the web page: with ID, password and the box ticked", async () => {
		const p = await whole("webdelete");
		const { exports } = await import("cloudflare:workers");
		const ask = async (o: Record<string, string>) => {
			const r: Response = await (exports as any).default.fetch("https://api.test/delete", { method: "POST", headers: { "CF-Connecting-IP": "10.9.9.9", "Content-Type": "application/x-www-form-urlencoded" }, body: new URLSearchParams(o) });
			return [r.status, await r.text()] as const;
		};
		const get: Response = await (exports as any).default.fetch("https://api.test/delete");
		expect(get.status).toBe(200);
		expect(get.headers.get("Content-Security-Policy")).toContain("default-src 'none'");
		expect(await get.text()).toContain("ASCEND 계정 삭제");
		expect((await ask({ login: "webdelete", password: "correct horse" }))[0]).toBe(400);
		expect((await ask({ login: "webdelete", password: "wrong horse", sure: "yes" }))[0]).toBe(403);
		const evil = await ask({ login: `"><script>alert(1)</script>`, password: "wrong horse", sure: "yes" });
		expect(evil[1]).not.toContain("<script");
		expect(await left(p.id)).toBe(7);
		const done = await ask({ login: "WebDelete", password: "correct horse", sure: "yes" });
		expect(done[0]).toBe(200);
		expect(done[1]).toContain("삭제되었습니다");
		expect(await left(p.id)).toBe(0);
	});
});
