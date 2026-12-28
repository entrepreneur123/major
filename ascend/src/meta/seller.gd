class_name Seller
## WHO RUNS THE GAME AND SELLS IN IT, and the small print of everything that is sold for money.
##
## ONLY THE FOUNDER KNOWS THESE, so they stand empty here until he fills them in: the game invents no name and no number.
##   MAIL, POLICY   앱 정보 (AppInfo) names both: Google Play wants the privacy policy (store/privacy_ko.md) reached from the app, too
##   WHO            the law's list of what a shop on the net says about itself. AS LONG AS SOMETHING IS MISSING a build for the store
##                  sells nothing (Iap.there); a test build shows what is missing in brackets
##
## PRINT is written plainly after the Korean rules for shops on the net and Google Play's own. A LAWYER HAS TO READ IT BEFORE THE FIRST
## SALE (above all what can no longer be given back, and how a part of it is).

const MAIL := ""                       # where a player writes to
const POLICY := ""                     # the web address the privacy policy stands at
## [what it is, what is missing as long as it is empty, the founder's own]
const WHO: Array[Array] = [
	["판매자", "상호", ""], ["대표", "이름", ""], ["주소", "주소", ""], ["전화", "전화번호", ""], ["사업자등록번호", "번호", ""], ["통신판매업 신고번호", "번호", ""],
]

const PRINT: Array[String] = [
	"결제는 Google Play로 합니다. 적힌 값에는 부가가치세가 들어 있습니다.",
	"보석은 결제하면 바로 들어옵니다. 이 게임 안에서만 쓰며 돈으로 바꿀 수 없고, 쓰는 기한은 없습니다.",
	"결제한 날부터 7일 안에는 청약을 철회하고 돈을 돌려받을 수 있습니다. 다만 보석을 쓴 뒤, 시즌 패스의 보상을 받은 뒤, 광고 제거로 보상을 받은 뒤에는 그만큼 철회할 수 없습니다.",
	"미성년자가 법정대리인의 동의 없이 결제했다면 본인이나 법정대리인이 취소할 수 있습니다.",
	"취소와 환불은 Google Play의 주문 내역이나 아래 연락처로 신청합니다. 확률로 뽑는 상품은 없습니다.",
]


## Is everything there that has to be said before something may be sold?
static func known() -> bool:
	return MAIL != "" and POLICY != "" and WHO.all(func(r: Array) -> bool: return r[2] != "")


static func mail() -> String:
	return MAIL if MAIL != "" else "[이메일]"


static func policy() -> String:
	return POLICY if POLICY != "" else "[공개된 웹 주소]"


## All of the small print, a paragraph each.
static func print_lines() -> Array[String]:
	var out: Array[String] = PRINT.duplicate()
	var who := PackedStringArray()
	for r in WHO:
		who.append("%s %s" % [r[0], r[2] if r[2] != "" else "[%s]" % r[1]])
	who.append("이메일 " + mail())
	out.append(" · ".join(who))
	out.append("개인정보처리방침: " + policy())
	return out
