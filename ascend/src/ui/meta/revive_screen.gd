extends UiScreen
## 부활: over the fallen hero, whether he shall be stood up again. (Director, REVIVE.)
##
##     ╭──────────────────────────────────────╮
##     │ 부활                                    │
##     │ 랜드 1 · 스테이지 12 · 남은 적 5              │
##     │ 체력 50%로 다시 일어섭니다                    │    all it gives, in numbers from the Director
##     │ 3초 동안 아무도 다치게 하지 못합니다                │
##     │ 한 판에 한 번만 쓸 수 있습니다                   │
##     ╰──────────────────────────────────────╯
##              the fight stands still, he lies there        (the panel never covers him: it changes places when he fell up there)
##
##     (     끝내기     ) ( [ad] 광고 보고 부활 )            two buttons of the same size and the same look
##
## CALM: nothing counts down, nothing blinks, the page waits as long as he likes. 끝내기 is one tap and Android's back key is the same.
## Who bought 광고 제거 reads "부활" and gets it at once.
##
## THE ORDER (the app may be killed while an ad plays): Director.revive_paid(true) is called just before the ad, so the run is on the
## disk as already revived; revive_paid(false) when it was broken off or none came, and he may try again.

const PAD := 32.0
const LINE_H := 40.0
const BTN := 100.0
const HUD_H := 64.0                    # the round's line at the top stays free
const HERO_H := 90.0                   # he is as tall as this above his feet
const IN := 0.16

var _done := Callable()
var _where := ""
var _lines := PackedStringArray()
var _note := ""                        # what became of an ad that brought nothing
var _panel := Rect2()
var _ad := false                       # an ad is up
var _b_end: UiKit.Btn
var _b_up: UiKit.Btn


func setup(info: Dictionary, on_done: Callable) -> void:
	_done = on_done
	_where = "%s · %s %d" % [Land.label(int(info.land)), UiKit.ROUND_WORD, int(info.stage)]
	if int(info.get("left", 0)) > 0:
		_where += " · 남은 적 %d" % int(info.left)
	_lines = [
		"체력 %d%%로 다시 일어섭니다" % roundi(float(info.hp) * 100.0),
		"%s초 동안 아무도 다치게 하지 못합니다" % String.num(float(info.safe), 1).trim_suffix(".0"),
		"한 판에 한 번만 쓸 수 있습니다",
	]
	_b_end = add_button(&"end", "끝내기")
	_b_up = add_button(&"up", "부활" if Ads.none_needed() else "")


func opened() -> void:
	lock_until = 0.5                   # (a thumb still fighting must not answer)
	anim_until = 0.4
	Sfx.play(&"ui_flip", 0.5)


func layout() -> void:
	var cv := canvas()
	var c := UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var bw := (c.y - UiKit.GAP) * 0.5
	var by := cv.y - ui.inset_bottom - UiKit.MARGIN - BTN
	_b_end.rect = Rect2(c.x, by, bw, BTN)
	_b_up.rect = Rect2(c.x + bw + UiKit.GAP, by, bw, BTN)
	_b_up.enabled = Ads.ready(Ads.REVIVE) and not _ad
	var h := PAD + UiKit.T_TITLE + 12.0 + UiKit.T_BODY + 26.0 + LINE_H * _lines.size() + (LINE_H + 6.0 if _note != "" else 0.0) + PAD - 12.0
	_panel = Rect2(c.x, ui.my + HUD_H, c.y, h)
	if _hero_at().y < _panel.end.y + HERO_H:
		_panel.position.y = by - 22.0 - h


## Where he lies, on this page.
func _hero_at() -> Vector2:
	if G.player == null:
		return Vector2(0.0, canvas().y)
	return ui.get_final_transform().affine_inverse() * G.player.get_global_transform_with_canvas().origin


func pressed_button(id: StringName) -> void:
	if _ad or not _done.is_valid():        # (two thumbs: the first answer counts)
		return
	if id == &"end":
		_answer(false)
	elif id == &"up":
		_ad = true
		G.dir.revive_paid(true)
		Ads.show(Ads.REVIVE, _seen)


func back() -> bool:
	if not _ad and t >= lock_until:
		_answer(false)
	return true


func _seen(ok: bool) -> void:
	_ad = false
	if ok:
		_answer(true)
		return
	G.dir.revive_paid(false)
	_note = "광고를 끝까지 보지 않아 부활하지 못했습니다. 다시 해도 됩니다" if Ads.ready(Ads.REVIVE) else "지금은 볼 수 있는 광고가 없습니다. 잠시 뒤에 다시 해 보세요"
	layout()
	touch_anim(0.3)


func _answer(yes: bool) -> void:
	if not _done.is_valid():
		return
	var done := _done
	_done = Callable()
	ui.close_screen()
	done.call(yes)


func tick(dt: float) -> void:
	super.tick(dt)
	if not _ad and not _b_up.enabled and Ads.ready(Ads.REVIVE):
		_b_up.enabled = true           # (the next ad has come)
		_note = ""
		layout()
		queue_redraw()


func _draw() -> void:
	var u := UiKit.out(UiKit.prog(t, 0.0, IN))
	UiKit.fill(self, Rect2(Vector2.ZERO, canvas()), UiKit.a(UiKit.PAPER, 0.5 * u))
	if u < 0.6:
		return
	UiKit.panel(self, _panel)
	var x := _panel.position.x + PAD
	var y := _panel.position.y + PAD
	UiKit.sign(self, x, y, "부활", UiKit.T_TITLE, UiKit.INK)
	y += UiKit.T_TITLE + 12.0
	UiKit.text(self, x, y, _where, UiKit.T_BODY, UiKit.GREY, false)
	y += UiKit.T_BODY + 26.0
	for l in _lines:
		UiKit.text(self, x, y, l, UiKit.T_BODY, UiKit.INK, false)
		y += LINE_H
	if _note != "":
		UiKit.text(self, x, y + 6.0, _note, UiKit.fit(_note, UiKit.T_BODY, _panel.size.x - PAD * 2.0, true, 18), UiKit.INK)
	draw_buttons()
	if _b_up.label == "":
		SheetPage.ad_word(self, _b_up, "광고 보고 부활")
