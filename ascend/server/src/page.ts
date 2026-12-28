// GET /delete: the page Google Play asks for: an account can be deleted without the game being installed. Plain HTML, no script.

const esc = (s: string): string => s.replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

const HEAD = {
	"Content-Type": "text/html; charset=utf-8",
	"Cache-Control": "no-store",
	"Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'",
	"X-Content-Type-Options": "nosniff",
	"Referrer-Policy": "no-referrer",
};

export type State = "ask" | "gone" | "wrong" | "unsure" | "slow";

const SAY: Record<Exclude<State, "ask" | "gone">, string> = {
	wrong: "ID나 비밀번호가 맞지 않습니다.",
	unsure: "삭제한다는 칸에 표시해 주세요.",
	slow: "너무 여러 번 시도했습니다. 잠시 뒤에 다시 해 주세요.",
};

export function page(state: State, login = ""): Response {
	const form = `
<p>이 페이지에서 ASCEND 계정을 바로 삭제할 수 있습니다. 앱을 지웠어도 됩니다.</p>
<h2>지워지는 것</h2>
<ul><li>ID, 비밀번호, 닉네임</li><li>저장된 진행: 코인, 보석, 직업, 스킨, 기록, 이어하던 판</li><li>랭킹에 올라간 기록</li></ul>
<p>모두 바로 지워지고 되돌릴 수 없습니다. 장애에 대비한 서버의 복구용 사본에는 최대 30일 동안 남았다가 저절로 사라지며, 다른 데에는 쓰지 않습니다.</p>
${state === "ask" || state === "gone" ? "" : `<p class="say" role="alert">${SAY[state]}</p>`}
<form method="post" action="/delete">
<label>ID<input name="login" autocomplete="username" autocapitalize="none" spellcheck="false" maxlength="16" required value="${esc(login)}"></label>
<label>비밀번호<input name="password" type="password" autocomplete="current-password" maxlength="200" required></label>
<label class="sure"><input type="checkbox" name="sure" value="yes" required> 계정과 모든 기록을 삭제합니다</label>
<button>계정 삭제</button>
</form>
<h2>ID를 만들지 않았다면</h2>
<p>게임 안의 <b>계정</b> 화면에서 <b>계정 삭제</b>를 누르면 같은 내용이 지워집니다. ID가 없는 계정은 400일 동안 쓰지 않으면 저절로 지워집니다. 끝낸 판이 하나도 없으면 30일입니다.</p>
<h2>In English</h2>
<p>Enter your ID and password and tick the box to delete your ASCEND account. Your ID, nickname, saved progress and ranking records are erased at once and cannot be restored for you. Recovery copies of the database expire by themselves within 30 days and are used for nothing else. If you never made an ID, use Account &rarr; Delete inside the game.</p>`;
	const gone = `<p class="say" role="status">계정이 삭제되었습니다. 저장된 진행과 랭킹 기록도 모두 지웠습니다.</p><p>Your account and all of its data have been deleted.</p>`;
	return new Response(
		`<!doctype html><html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex"><title>ASCEND 계정 삭제</title><style>
:root{color-scheme:light}*{box-sizing:border-box}body{margin:0;background:#fff;color:#111114;font:17px/1.65 Pretendard,"Apple SD Gothic Neo","Noto Sans KR",sans-serif;word-break:keep-all}
main{max-width:560px;margin:0 auto;padding:40px 24px 64px}h1{font-size:30px;line-height:1.3;margin:0 0 20px}h2{font-size:19px;margin:32px 0 6px}ul{margin:0;padding-left:22px}
form{margin-top:24px;border:2px solid #111114;border-radius:16px;padding:24px;display:grid;gap:18px}label{display:grid;gap:6px;font-weight:600}
input:not([type=checkbox]){font:inherit;padding:12px 14px;border:2px solid #111114;border-radius:12px;width:100%;background:#fff;color:inherit}
.sure{grid-template-columns:auto 1fr;align-items:center;gap:12px;font-weight:400}.sure input{width:24px;height:24px;margin:0;accent-color:#111114}
button{font:inherit;font-weight:700;min-height:56px;border:0;border-radius:12px;background:#111114;color:#fff;cursor:pointer}:focus-visible{outline:3px solid #1ea7ff;outline-offset:2px}
.say{border-left:5px solid #111114;padding:6px 0 6px 14px;font-weight:600}</style></head><body><main><h1>ASCEND 계정 삭제</h1>${state === "gone" ? gone : form}</main></body></html>`,
		{ status: state === "ask" || state === "gone" ? 200 : state === "slow" ? 429 : state === "wrong" ? 403 : 400, headers: HEAD },
	);
}
