# ascend-api — ASCEND의 서버

계정, 클라우드 저장, 랭킹. Cloudflare Worker 하나와 D1 데이터베이스 하나로 되어 있습니다.
게임은 이 서버 없이도 끝까지 할 수 있습니다. 서버가 없으면 랭킹이 비고, 계정이 그 휴대폰에만 남습니다.

| 어디 | 무엇 |
| --- | --- |
| `src/index.ts` | 주소마다 갈 곳, 매일 밤 청소 |
| `src/account.ts` | 손님 계정, ID, 로그인, 복구 코드, 닉네임, 삭제 |
| `src/save.ts` | 저장 문서 주고받기 |
| `src/rank.ts`, `src/rules.ts` | 판 표, 점수, 랭킹, 믿을 만한 점수인지 |
| `src/names.ts` | 닉네임 규칙과 금칙어 |
| `src/limits.ts` | 너무 잦은 요청 막기 |
| `src/secret.ts` | 토큰, 비밀번호, 복구 코드 |
| `src/page.ts` | 계정 삭제 웹 페이지(`/delete`) |
| `migrations/` | 데이터베이스 표 |
| `test/` | 시험 (Cloudflare의 실행 환경 workerd 안에서 돕니다) |

게임 쪽은 `src/meta/net.gd`(언제 무엇을 묻는지)와 `src/meta/cloud.gd`(저장 문서에 무엇이 들어가는지)입니다.

## 이 컴퓨터에서 돌리기

```bash
cd ascend/server
npm install
npm test            # 형 검사와 시험
npm run dev         # http://127.0.0.1:8787, 데이터는 .wrangler/ 안에만
```

게임을 여기에 붙여 보기 (게임 폴더에서):

```bash
tools/run.sh 200 --headless -- --play --savetest --fixed --tool=net_check --server=http://127.0.0.1:8787
```

`--server` 없이 돌리는 검사와 봇은 어떤 서버와도 말하지 않습니다.
`npm run dev`는 한 주소에서 1분에 240번까지만 받으므로, 위 검사를 곧바로 두 번 돌리면 1분쯤 쉬었다가 돌려야 합니다.

## 올리기

2026-12-28에 처음 올렸습니다: `https://ascend-api.gridclash.workers.dev` (Worker `ascend-api`, D1 `ascend`). 고친 뒤에는:

```bash
npx wrangler d1 migrations apply ascend --remote    # migrations/에 새 파일이 있을 때만
npx wrangler deploy
curl https://ascend-api.gridclash.workers.dev/health
```

비밀 값은 없습니다. 설정할 것은 `wrangler.jsonc`에 다 있습니다. 다른 계정에 새로 올릴 때는 `npx wrangler d1 create ascend --location apac`가
알려 주는 database_id를 거기에 적습니다.

알아 둘 것:

- **비밀번호와 요금제.** 비밀번호 하나를 푸는 데 CPU 약 17 ms가 듭니다(PBKDF2-SHA256 100,000번, Node로 잰 값). 무료 요금제의 한도는 요청 하나에 10 ms입니다. 올린 날 실제 서버에서 ID 만들기 1번, 로그인 6번, 비밀번호 찾기 1번을 이어서 해 보니 모두 됐습니다. 사람이 많아져서 로그인이 실패하기 시작하면(오류 1102) 유료 요금제로 바꾸거나 `src/secret.ts`의 `ITER`를 줄입니다. 횟수는 비밀번호마다 함께 저장되므로 나중에 바꿔도 먼저 만든 계정은 그대로 됩니다. 손님 계정, 저장, 랭킹은 비밀번호를 쓰지 않아서 상관없습니다.
- **100,000번인 까닭.** 실제 Workers가 한 번에 100,000번까지만 받아 준다고 알려져 있습니다. 공식 문서에서는 확인하지 못했고, 이 컴퓨터의 workerd는 600,000번도 받았습니다.
- **`VERSION_MIN`.** 이보다 낮은 버전의 점수는 랭킹에 나오지 않습니다. 밸런스를 크게 바꿔서 옛 기록이 불공평해지면 올립니다.

## 주소

모든 답은 JSON이고 `now`(서버 시각, 초)가 들어 있습니다. 토큰은 `Authorization: Bearer …`로 보냅니다.
안 되면 `{"error": "낱말"}`이 옵니다.

| 주소 | 받는 것 | 주는 것 |
| --- | --- | --- |
| `POST /v1/guest` | | 201 `id, token, login, name, name_next` |
| `POST /v1/link` · 토큰 | `login, password` | `login, recovery` (복구 코드는 이때 한 번만). 이미 가진 ID와 그 비밀번호로 다시 보내면 새 복구 코드 |
| `POST /v1/login` | `login, password` | `id, token, login, name, name_next` |
| `POST /v1/recover` | `login, code, password` | 로그인과 같고 새 `recovery`. 다른 휴대폰은 모두 로그아웃된다 |
| `POST /v1/logout` · 토큰 | | `ok` |
| `GET /v1/account` · 토큰 | | `id, login, name, name_next` |
| `DELETE /v1/account` · 토큰 | | `ok`. 계정에 딸린 것이 한꺼번에 지워진다 |
| `PUT /v1/name` · 토큰 | `name` | 계정과 같다 |
| `GET /v1/save?have=번호` · 토큰 | | `rev, at, doc`, 그 번호 그대로면 `rev, same` |
| `PUT /v1/save` · 토큰 | `rev, doc` | `rev`. 그 사이 다른 휴대폰이 썼으면 409와 지금 문서 |
| `POST /v1/run` · 토큰 | `rid, land, from, job` | `ok`. 판이 시작됐다고 적어 둔다 |
| `POST /v1/score` · 토큰 | `rid, land, from, stage, secs, job, won, revived, ver` | `ok, shown, timed` |
| `GET /v1/rank?land=&span=all\|week&around=me` | | `rows`(100등까지), `me`, `around`(내 앞뒤) |
| `GET /delete`, `POST /delete` | 양식 | 계정을 지우는 웹 페이지 |
| `GET /health` | | `ok` |

낱말: `bad_json` `bad_field` `name_form` `name_word` `short_password` `weak_password`(400), `no_account`(401), `wrong`(403), `no_such_place`(404),
`linked` `taken` `stale` `name_soon` `name_taken`(409), `too_large`(413), `slow_down`과 `wait`초(429), `server`(500).

규칙:

- ID는 영문과 숫자 4~16자, 크고 작은 글자를 가리지 않습니다. 비밀번호는 8자부터.
- 닉네임은 한글·영문·숫자 2~10자, 남과 겹치지 않게, 한 주에 한 번 바꿉니다.
- 저장 문서는 256 KB까지. 서버는 안을 들여다보지 않습니다.
- 랭킹은 높은 단계가 먼저, 같으면 짧은 시간이 먼저, 계정마다 가장 좋은 판 하나. 주는 월요일 0시(한국)에 바뀝니다.
- 한 계정에 휴대폰 10대까지. 더 로그인하면 가장 오래 안 쓴 것이 로그아웃됩니다.

## 점수를 믿는 법

판이 시작되면 게임이 표를 받아 둡니다(`/v1/run`). 서버가 그 시각을 적으므로, 나중에 온 점수의 시간이 실제로 흐른 시간보다 길면 걸립니다.
아래에 걸리면 저장은 하되 랭킹에 내지 않습니다(`scores.flag`): 버전이 다름, 50단계가 아닌데 깸, 시작보다 낮은 단계, 한 단계에 5초보다 빠름,
한 단계에 160초보다 느림, 표와 내용이 다름, 흐른 시간보다 긴 판. 표 하나로 점수는 한 번만 낼 수 있습니다.

5초의 근거: 죽지 않는 봇이 강한 직업 둘로 1단계부터 25단계까지 가는 데 621초와 771초, 가장 빠른 단계가 11.1초였습니다.

**오프라인으로 한 판.** 표가 없는 점수도 받습니다. 지하철에서 한 판도 기록이기 때문입니다. 대신 서버가 시간을 재지 못했으므로
`timed: false`로 표시하고, 게임의 랭킹에 "오프라인"이라고 적습니다. 그리고 계정이 생긴 뒤로 흐른 시간보다 오프라인 판의 시간을 다 더한 것이 길면 받지 않습니다.
방금 만든 계정이 긴 판을 한꺼번에 낼 수는 없다는 뜻입니다.

**못 막는 것.** 게임을 뜯어고친 사람이 실제로 그만큼 기다린 뒤 그럴듯한 숫자를 보내면 통과합니다. 서버는 판을 보지 않습니다.
이상한 기록은 `scores`와 `best`에서 찾아 지울 수 있습니다:

```bash
npx wrangler d1 execute ascend --remote --command "SELECT acct, land, stage, secs, job, flag FROM scores ORDER BY at DESC LIMIT 50"
```

## 무엇을 가지고 있나

- 계정: 무작위 번호, ID(만들었다면), 닉네임, 비밀번호와 복구 코드의 해시, 만든 때와 마지막으로 온 때
- 저장 문서와 점수
- 토큰은 해시만

메일, 이름, 전화번호, 기기 번호는 묻지도 저장하지도 않습니다. 접속 주소(IP)는 너무 잦은 요청을 막는 데만 쓰고, 날마다 버리는 값을 섞은 해시로만 잠깐 셉니다.
로그에는 오류의 종류와 자리만 남고 토큰과 비밀번호는 남지 않습니다.

밤마다 지우는 것: 60일 지난 판 표, 90일 지난 점수, 8주 지난 주간 순위, 400일 안 쓴 토큰과 손님 계정, 저장이 하나도 없이 30일 지난 손님 계정.
ID를 만든 계정은 본인이 지울 때까지 둡니다.
