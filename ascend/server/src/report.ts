// A nickname somebody finds he should not have to see. It is the only thing players see of each other, so it is the only thing there
// is to report. The list of words (names.ts) keeps out what can be known before; this is for the rest.
//
// WHAT A REPORT DOES. It is kept, for whoever looks after the game to look at (README: 신고된 닉네임). And when ENOUGH different
// players have reported a nickname, the ranking shows none in its place at once, without waiting for anybody. The record stays where it
// is: only the word is taken away, and he may choose another right then. So the worst a gang can do to somebody is to make him choose
// a new nickname, and it costs them five accounts that are a day old and have each brought a run that was believed: hours of play.

import type { Who } from "./account";
import { answer, body, type Env, now, Refused } from "./http";
import { take } from "./limits";
import { keyOf } from "./names";
import { forget } from "./rank";

const DAY = 86400;
export const ENOUGH = 5; //  different players
const OLD = DAY; //          s an account must be old for its report to count among them
const A_DAY = 20; //         reports an account may send in a day

export async function report(req: Request, env: Env, w: Who): Promise<Response> {
	const b = await body(req);
	if (typeof b.name !== "string" || b.name.length < 1 || b.name.length > 64) throw new Refused(400, "bad_field", { field: "name" });
	await take(env, `report ${w.id}`, A_DAY, DAY);
	const his = await env.DB.prepare("SELECT id, name, hid FROM accounts WHERE name_key = ?").bind(keyOf(b.name)).first<{ id: string; name: string; hid: number }>();
	// (nobody is called that any more, or it is his own: there is nothing to do, and nothing he has to be told)
	if (his && his.id !== w.id) {
		const t = now();
		const r = await env.DB.batch([
			env.DB.prepare("INSERT INTO reports (acct, by, name, at) VALUES (?, ?, ?, ?) ON CONFLICT DO NOTHING").bind(his.id, w.id, his.name, t),
			env.DB.prepare(
				`UPDATE accounts SET hid = 1 WHERE id = ?1 AND hid = 0 AND name = ?2 AND ?3 <= (SELECT COUNT(*) FROM reports r JOIN accounts a ON a.id = r.by
				 WHERE r.acct = ?1 AND r.name = ?2 AND a.made <= ?4 AND EXISTS (SELECT 1 FROM best WHERE best.acct = a.id))`,
			).bind(his.id, his.name, ENOUGH, t - OLD),
		]);
		if (r[1]?.meta.changes === 1) forget(); //              (the list shows it at once)
	}
	return answer({ ok: true });
}
