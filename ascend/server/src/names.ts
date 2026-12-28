// Nicknames: 2 to 10 letters (Korean syllables, Latin letters, digits), nobody else's, and none that is an insult to the others
// in the ranking or passes itself off as the makers of the game.
//
// A word is looked for in the name as it stands and in the ways people get round such a list: digits put in between (시1발), digits
// for letters (sh1t), other letters between Korean ones (시a발). Short words that are part of harmless ones (ass: class) only count
// as the whole name.

const FORM = /^[가-힣A-Za-z0-9]{2,10}$/;

const IN: string[] = [
	// Korean
	"시발", "씨발", "씨팔", "시팔", "쉬발", "씌발", "슈발", "쓰발", "씨바", "시바새", "씹", "좆", "좃", "존나", "졸라게", "개새", "개색", "개세끼", "개쉐", "새끼", "색끼", "쌔끼", "쉐끼",
	"병신", "븅신", "빙신", "벼엉신", "지랄", "쥐랄", "염병", "엠창", "느금", "니애미", "니에미", "애미", "에미뒤", "애비", "창녀", "창년", "걸레년", "미친년", "미친놈", "썅", "쌍년", "쌍놈",
	"보지", "자지", "섹스", "쎅스", "쌕스", "야동", "포르노", "자위", "딸딸이", "강간", "윤간", "성폭행", "성추행", "몰카", "사까시", "후장", "오르가즘", "콘돔", "매춘", "조건만남",
	"한남충", "김치녀", "된장녀", "맘충", "틀딱", "홍어", "짱깨", "짱께", "쪽바리", "똥남아", "흑형", "장애인새", "일베", "노무노", "운지", "나치", "히틀러", "자살", "살인마",
	"대마초", "필로폰", "히로뽕", "마약", "토토사이트", "바카라", "카지노",
	// English
	"fuck", "fuk", "fvck", "phuck", "shit", "bitch", "biatch", "asshole", "arsehole", "bastard", "cunt", "dick", "cock", "pussy", "penis", "vagina", "whore", "slut", "wank", "jerkoff",
	"blowjob", "handjob", "dildo", "porn", "hentai", "rape", "rapist", "molest", "pedo", "nigger", "nigga", "negro", "chink", "gook", "faggot", "retard", "tranny", "kike", "nazi", "hitler",
	"heil", "kkk", "isis", "suicide", "killyou", "cocaine", "heroin", "sibal", "ssibal", "ssipal", "gaesaek", "byungsin", "jiral",
	// who we are
	"운영자", "운영진", "운영팀", "관리자", "관리팀", "개발자", "개발팀", "공식계정", "고객센터", "admin", "administrator", "operator", "moderator", "official", "support", "developer", "ascend",
];
const WHOLE: string[] = ["ass", "sex", "sexy", "cum", "tit", "tits", "fag", "gay", "spic", "coon", "anal", "anus", "gm", "mod", "dev", "system", "root", "null", "undefined", "느금마", "애자", "운영", "관리", "공지", "없음"];
// words that hold one of the above and mean no harm
const FINE: string[] = ["peacock", "hancock", "cocktail", "cockpit", "dickens", "grape", "drape", "보지마", "보지말", "자지마", "자지말", "자위대", "애미야", "수박씨발라"];

const LEET: Record<string, string> = { "0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "8": "b", "9": "g" };

/** What makes a name the same as another: the size of its letters does not. */
export const keyOf = (name: string): string => name.normalize("NFC").toLowerCase();

/** "" = he may have it, else why not: "name_form" or "name_word". */
export function nameFault(name: string): string {
	if (!FORM.test(name)) return "name_form";
	let low = keyOf(name);
	for (const w of FINE) low = low.replaceAll(w, "");
	const ways = new Set([
		low,
		low.replace(/[0-9]/g, ""),
		low.replace(/[0-9]/g, (d) => LEET[d] ?? ""),
		low.replaceAll("1", "l"),
		low.replace(/[^가-힣]/g, ""),
		low.replace(/[^a-z]/g, ""),
	]);
	for (const s of ways) {
		if (IN.some((w) => s.includes(w)) || WHOLE.includes(s)) return "name_word";
	}
	return "";
}
