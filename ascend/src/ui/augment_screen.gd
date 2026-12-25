extends UiScreen
## Augment round. The fight pauses, the court washes out to white, and the hand is laid out as a
## plain vertical list anchored to the bottom of the screen (where the thumb is):
##
##     직업 선택
##     ┌────────┬──────────────────────────────┐
##     │ figure │ 근접 / 암살 / 기동             │   a card = an outlined rectangle: a drawing, a
##     │        │ 닌자                          │   small caption, the name in heavy type and one
##     │        │ 빠르게 베고, 낙인을 터뜨린다.    │   or two short lines of what it does
##     └────────┴──────────────────────────────┘
##     … up to six cards, five without any squeeze at 720 × 1280 …
##     [ 새로고침 1 ]  [          선택          ]
##
## Tap a card = select: it inverts (black fill, white text). A job card keeps its figure on white and
## the figure starts swinging its combo. A second tap on the card, or 선택, confirms — there is no
## way to pick by accident. 새로고침 shows what is left and is dead after its one use per run; it
## sweeps the old hand off to the left and the new one pops in.
## Cards pop in staggered (< 0.3 s). The pick is a hit, 0.27 s in all: the chosen card kicks, speed
## lines shoot from its edges and the other cards are blown off the screen (PICK_HIT); then it pulls
## back a little and shoots into the hero as a streak while the wash clears (PICK_DIVE). The
## Director's own beat takes over from there.
##
## What a card dictionary needs (see Deck): "kind" ("job" | "legacy" | "stat" | "prism"), "name",
## "head" (the small caption), its copy — "lines" (at most two short lines, each drawn on its own
## line; a real job's card shows its one-line "detail" pitch instead), "glyph" (one syllable, the
## drawing of a card without a figure), "tier" (stat cards: 0 / 1 / 2), "job_id" (job and legacy
## cards: whose figure to draw). "locked" cards are not shown.

const CARD_GAP := 12.0
const CARD_H_FIG := 300.0          # tallest a figure card gets (a hand of three jobs)
const CARD_H_TXT := 200.0          # tallest a glyph card gets
const CARD_H_MIN := 124.0
const CELL_TXT := 140.0            # width of the drawing cell of a glyph card
const TEXT_PAD := 24.0             # around the words in their half of the card
const RR_W := 232.0                # 새로고침 button
const T_FIRST := 0.03              # first card's entrance; the rest follow within 0.12 s
const SWAP_OUT := 0.12             # 새로고침: the old hand is swept away in this long
const PICK_HIT := 0.1              # the chosen card lands its hit …
const PICK_DIVE := 0.17            # … winds up and shoots into the hero
const BLOWN := 0.12                # the other cards are off the screen this soon after the hit
## Speed lines of a pick. x = where on the card's long edge the line starts (-1 … 1 across the
## width; it leans outwards by as much), y = its length. Uneven on purpose.
const BURST_UP: Array[Vector2] = [
	Vector2(-0.93, 64), Vector2(-0.64, 118), Vector2(-0.37, 52), Vector2(-0.09, 150), Vector2(0.2, 82),
	Vector2(0.51, 128), Vector2(0.85, 58),
]
const BURST_DOWN: Array[Vector2] = [
	Vector2(-0.82, 96), Vector2(-0.56, 56), Vector2(-0.22, 134), Vector2(0.09, 62), Vector2(0.39, 110),
	Vector2(0.69, 48), Vector2(0.95, 86),
]

enum { IDLE, SWAP, PICK }


class Card:
	var data: Dictionary
	var fig: bool = false                 # draws a job's figure (else one big syllable)
	var job: Job = null
	var pose := Rig.new_pose()
	var from := Rig.new_pose()
	var j := Rig.Joints.new()
	var clips: Array = []                 # [{"clip": Array, "dur": float}] the job's basic combo
	var combo_read: bool = false
	var clip_i: int = 0
	var clip_t: float = 0.0
	var blend: float = 0.0
	var rect := Rect2()
	var cell_w: float = 140.0
	var born: float = 0.0
	var sel_t: float = -9.0               # screen time of its selection (pop)
	var tier: int = 0
	var cap: String = ""
	var title: String = ""
	var title_fs: int = UiKit.T_NAME
	var body := PackedStringArray()
	var body_fs: int = UiKit.T_BODY
	var glyph: String = ""
	var glyph_fs: int = 88
	var glyph_w: float = 0.0
	var text_h: float = 0.0


var _info: Dictionary = {}
var _on_pick: Callable = Callable()
var _cards: Array[Card] = []
var _sel: int = -1
var _state: int = IDLE
var _state_t: float = 0.0
var _left: int = 0                   # rerolls left
var _title: String = ""
var _title_at := Vector2.ZERO
var _btn_ok: UiKit.Btn
var _btn_rr: UiKit.Btn
var _dive_to := Vector2(360.0, 900.0)
var _hand_t0: float = 0.0            # screen time at which the current hand started to enter
var _done: bool = false


func setup(info: Dictionary, on_pick: Callable) -> void:
	_info = info
	_on_pick = on_pick
	_title = String(info.get("title", ""))
	_left = int(info.get("rerolls_left", 0))
	_btn_rr = add_button(&"reroll", "새로고침 %d" % _left)
	_btn_ok = add_button(&"ok", "선택", UiKit.Btn.SOLID)
	_btn_rr.born = 0.12
	_btn_ok.born = 0.14
	_btn_ok.enabled = false
	# 새로고침 exists when it can be used here, or when it has been spent (then it is plainly dead).
	var can: bool = info.get("can_reroll", false)
	_btn_rr.shown = can or _left <= 0
	_btn_rr.enabled = can and _left > 0
	_take_hand(info.get("cards", []))


func _take_hand(hand: Array) -> void:
	_cards.clear()
	_sel = -1
	live = false
	for raw: Variant in hand:
		if not (raw is Dictionary):
			continue
		var d: Dictionary = raw
		if d.get("locked", false):
			continue
		var c := Card.new()
		c.data = d
		var kind := String(d.get("kind", ""))
		c.title = String(d.get("name", ""))
		c.cap = String(d.get("head", ""))
		c.tier = int(d.get("tier", 0)) if kind == "stat" else 0
		c.glyph = String(d.get("glyph", ""))
		if c.glyph == "":
			c.glyph = c.title.substr(0, 1)
		var job_id: StringName = d.get("job_id", &"")
		if (kind == "job" or kind == "legacy") and job_id != &"" and JobDB.exists(job_id):
			c.job = JobDB.create(job_id)
			c.fig = c.job != null
		if c.fig:
			Rig.copy(c.pose, c.job.stance)
			live = true                  # figures breathe: redraw every frame
		_cards.append(c)


## The job's basic combo as plain clips, for the selected job card's figure (read the first time the
## card is selected). Job.basic() only describes an action, so it is asked of a job nobody has
## equipped; steps that are posed by a function of the live player are skipped.
func _load_combo(c: Card) -> void:
	c.combo_read = true
	if G.player == null or String(c.data.get("kind", "")) != "job":
		return
	for hit_i in clampi(c.job.combo_len, 0, 6):
		var act: Dictionary = c.job.basic(G.player, hit_i)
		var clip: Variant = act.get("clip")
		if clip is Array and not (clip as Array).is_empty():
			c.clips.append({"clip": clip, "dur": clampf(float(act.get("dur", 0.4)), 0.15, 1.2)})


## The card's copy, one phrase per line ("\n" between them). The deck's "lines" are short phrases that
## each stand alone, so each gets its own line — joined into one they read as a run-on. A real job's
## card shows its one-line pitch ("detail") instead of its move list. Older cards: "line", "detail".
static func _copy_of(d: Dictionary) -> String:
	var s := String(d.get("line", ""))
	if s != "":
		return s
	if String(d.get("kind", "")) == "job" and String(d.get("job_id", "")) != "":
		s = String(d.get("detail", ""))
		if s != "":
			return s
	var parts := PackedStringArray()
	var src: Array = d.get("lines", [])
	for ln: Variant in src:
		var one := String(ln).strip_edges()
		if one != "":
			parts.append(one)
	s = "\n".join(parts)
	return s if s != "" else String(d.get("detail", ""))


func layout() -> void:
	var cv := canvas()
	var col := UiKit.column(cv.x, maxf(UiKit.MARGIN, ui.inset_side + 12.0))
	var x0 := col.x
	var w := col.y
	var btn_y := cv.y - ui.inset_bottom - UiKit.MARGIN - UiKit.BTN_H
	if _btn_rr.shown:
		_btn_rr.rect = Rect2(x0, btn_y, RR_W, UiKit.BTN_H)
		_btn_ok.rect = Rect2(x0 + RR_W + CARD_GAP, btn_y, w - RR_W - CARD_GAP, UiKit.BTN_H)
	else:
		_btn_ok.rect = Rect2(x0, btn_y, w, UiKit.BTN_H)
	var n := maxi(1, _cards.size())
	var cards_bottom := btn_y - 24.0
	var head_h := float(UiKit.T_HEAD) + 24.0
	var avail := cards_bottom - (ui.my + 16.0 + head_h)
	var any_fig := false
	for c in _cards:
		any_fig = any_fig or c.fig
	var h := clampf(floorf((avail - CARD_GAP * (n - 1)) / n), CARD_H_MIN, CARD_H_FIG if any_fig else CARD_H_TXT)
	var top := cards_bottom - (h * n + CARD_GAP * (n - 1))
	_title_at = Vector2(x0, top - head_h)
	var gap_t := minf(UiKit.STAGGER, 0.12 / maxf(1.0, n - 1.0))
	for i in _cards.size():
		var c := _cards[i]
		c.rect = Rect2(x0, top + (h + CARD_GAP) * i, w, h)
		c.born = _hand_t0 + T_FIRST + gap_t * i
		# one drawing column for the whole hand, so every card's words start on the same line
		c.cell_w = clampf(h * 0.8, CELL_TXT, 232.0) if any_fig else CELL_TXT
		var tw_max := w - c.cell_w - TEXT_PAD * 2.0
		c.title_fs = UiKit.fit(c.title, UiKit.T_NAME, tw_max, true, UiKit.T_BODY)
		var line := _copy_of(c.data)
		c.body_fs = UiKit.T_BODY
		c.body = UiKit.lines_of(line, UiKit.T_BODY, tw_max, false, 3)
		var room := h - 28.0 - (UiKit.T_CAP + 8.0 if c.cap != "" else 0.0) - c.title_fs - 10.0
		if c.body.size() > 2 or c.body.size() * 34.0 - 8.0 > room:
			# too long for two lines at body size: one step down the scale instead of cutting copy
			c.body_fs = UiKit.T_CAP
			c.body = UiKit.lines_of(line, UiKit.T_CAP, tw_max, false, 3 if room >= 3.0 * 29.0 - 7.0 else 2)
		var pitch := float(c.body_fs) * 1.3
		c.text_h = (UiKit.T_CAP + 8.0 if c.cap != "" else 0.0) + c.title_fs
		if not c.body.is_empty():
			c.text_h += 10.0 + pitch * c.body.size() - (pitch - c.body_fs)
		c.glyph_fs = int(minf(96.0, h * 0.5))
		c.glyph_w = UiKit.tw(c.glyph, c.glyph_fs, true)
	_aim_dive()


func opened() -> void:
	lock_until = 0.22
	anim_until = 0.45
	Sfx.play(&"card_in", 0.8)
	if _cards.is_empty():
		_finish({})


# --- input ------------------------------------------------------------------------------------------------

func tapped(pos: Vector2) -> void:
	if _state != IDLE:
		return
	for i in _cards.size():
		if _cards[i].rect.grow_individual(0.0, CARD_GAP * 0.5, 0.0, CARD_GAP * 0.5).has_point(pos):
			if i == _sel:
				_confirm()
			else:
				_select(i)
			return


func pressed_button(id: StringName) -> void:
	if _state != IDLE:
		return
	if id == &"ok":
		_confirm()
	elif id == &"reroll":
		_reroll()


func key(code: int) -> void:
	if _state != IDLE or t < lock_until:
		return
	if code >= KEY_1 and code <= KEY_9:
		var i := code - KEY_1
		if i < _cards.size():
			_select(i)
	elif code == KEY_ENTER or code == KEY_SPACE:
		_confirm()
	elif code == KEY_R and _btn_rr.shown and _btn_rr.enabled:
		_reroll()


func back() -> bool:
	return true                           # a pick cannot be skipped


func _select(i: int) -> void:
	if i == _sel:
		return
	_sel = i
	var c := _cards[i]
	if c.fig and not c.combo_read:
		_load_combo(c)
	c.sel_t = t
	c.clip_i = 0
	c.clip_t = -0.12                      # a beat before the first swing
	_btn_ok.enabled = true
	Sfx.play(&"ui_select", 0.8)
	G.haptic(1)
	touch_anim(0.3)


func _confirm() -> void:
	if _sel < 0 or _state != IDLE:
		return
	_state = PICK
	_state_t = 0.0
	lock_until = INF
	release_all()
	_aim_dive()
	Sfx.play(&"ui_confirm")
	G.haptic(2)
	touch_anim(PICK_HIT + PICK_DIVE + 0.1)


## Where the chosen card dives: the hero on the court.
func _aim_dive() -> void:
	if G.player != null and G.world != null:
		var zoom: float = G.world.cam.zoom.x
		_dive_to = G.player.get_global_transform_with_canvas().origin + Vector2(0.0, -56.0 * zoom)


func _reroll() -> void:
	var fn: Callable = _info.get("on_reroll", Callable())
	if _left <= 0 or not fn.is_valid():
		_btn_rr.deny()
		return
	_state = SWAP
	_state_t = 0.0
	Sfx.play(&"reroll", 0.9)
	touch_anim(0.5)


func _swap_hand() -> void:
	var fn: Callable = _info.get("on_reroll", Callable())
	var fresh: Array = fn.call()
	_state = IDLE
	if fresh.is_empty():
		_btn_rr.deny()
		return
	_left = maxi(0, _left - 1)
	_btn_rr.set_label("새로고침 %d" % _left)
	_btn_rr.enabled = false               # one per run: spent
	_btn_ok.enabled = false
	_take_hand(fresh)
	_hand_t0 = t
	layout()
	Sfx.play(&"card_in", 0.8)
	touch_anim(0.45)


func _finish(card: Dictionary) -> void:
	if _done:
		return
	_done = true
	var cb := _on_pick
	var root := ui
	root.close_screen()
	if cb.is_valid():
		cb.call(card)
	root.ease_in_world()


# --- frame --------------------------------------------------------------------------------------------------

func tick(dt: float) -> void:
	super.tick(dt)
	if _done:
		return
	for i in _cards.size():
		var c := _cards[i]
		if c.fig:
			_pose_card(c, i == _sel, dt)
	match _state:
		SWAP:
			_state_t += dt
			if _state_t >= SWAP_OUT:
				_swap_hand()
		PICK:
			_state_t += dt
			# the wash is gone before the card shoots, so it visibly lands in the hero
			veil = 1.0 - UiKit.prog(_state_t, PICK_HIT, PICK_DIVE * 0.6)
			if _state_t >= PICK_HIT + PICK_DIVE:
				_finish(_cards[_sel].data)


## Idle breathing; the selected job card runs through its basic combo instead.
func _pose_card(c: Card, selected: bool, dt: float) -> void:
	if selected and not c.clips.is_empty() and _state != PICK:
		c.clip_t += dt
		var cur: Dictionary = c.clips[c.clip_i]
		var dur: float = cur.dur
		if c.clip_t >= dur + 0.1:
			c.clip_t = 0.0
			c.clip_i = (c.clip_i + 1) % c.clips.size()
			Rig.copy(c.from, c.pose)
			c.blend = 0.06
			cur = c.clips[c.clip_i]
			dur = cur.dur
		if c.clip_t >= 0.0:
			Rig.sample(cur.clip, clampf(c.clip_t / dur, 0.0, 1.0), c.pose)
			if c.blend > 0.0:
				c.blend = maxf(0.0, c.blend - dt)
				Rig.blend(c.pose, c.from, c.pose, 1.0 - c.blend / 0.06)
		else:
			Rig.idle(c.pose, c.job.stance, t)
	else:
		Rig.idle(c.pose, c.job.stance, t)
	Rig.solve(c.pose, c.j)


func _draw() -> void:
	wash()
	var picking := _state == PICK
	if not picking:
		var te := UiKit.out(UiKit.prog(t, 0.0, 0.12))
		UiKit.text(self, _title_at.x - 18.0 * (1.0 - te), _title_at.y, _title, UiKit.T_HEAD, UiKit.a(UiKit.INK, te))
		draw_buttons()
	for i in _cards.size():
		var c := _cards[i]
		if t < c.born or (picking and i == _sel):
			continue
		var enter := UiKit.pop(UiKit.prog(t, c.born, UiKit.DUR_IN))
		var sc := 0.94 + 0.06 * enter
		var mid := c.rect.get_center() + Vector2(0.0, 26.0 * (1.0 - enter))
		var rot := 0.0
		if _state == SWAP:
			# the old hand is swept off to the left, top card first
			var gone := UiKit.prog(_state_t, 0.012 * i, SWAP_OUT - 0.012 * (_cards.size() - 1))
			mid.x -= gone * gone * (c.rect.end.x + 24.0)
		elif picking:
			# Blown off the screen, away from the chosen card: a shove on the first frame, then faster
			# and faster, tilting as it goes. The further cards go further, so none overlap.
			var u := UiKit.prog(_state_t, 0.0, BLOWN)
			if u >= 1.0:
				continue
			var side := -1.0 if i < _sel else 1.0
			var far := 0.7 + 0.2 * absf(float(i - _sel))
			mid.y += side * (0.22 * u + 0.78 * u * u) * canvas().y * far
			rot = side * (0.05 if (i & 1) == 0 else -0.07) * u
		elif i == _sel:
			sc *= 1.0 + 0.025 * sin(UiKit.prog(t, c.sel_t, 0.16) * PI)
		_draw_card(c, mid, sc, i == _sel, rot)
	if picking and _sel >= 0:
		_draw_pick(_cards[_sel])


## The chosen card of a pick. PICK_HIT: it kicks (up fast, a little past, back under, settled) and
## speed lines shoot off its edges. PICK_DIVE: it gathers — pulls back from the hero and tightens —
## then shoots into him in three frames: the card collapses into a dart with a tail.
func _draw_pick(c: Card) -> void:
	var home := c.rect.get_center()
	if _state_t < PICK_HIT:
		var hit := _state_t / PICK_HIT
		_draw_card(c, home, 1.0 + 0.1 * sin(hit * PI * 1.5) * (1.0 - hit), true)
		_draw_burst(c, home, hit)
		return
	var u := UiKit.prog(_state_t, PICK_HIT, PICK_DIVE)
	var e := _shot(u)
	var at := _dive_at(home, e)
	if e <= 0.1:
		_draw_card(c, at, 1.0 + 0.66 * minf(e, 0.0), true)      # gathering: down to 0.92
		return
	var half := _dart(c, e)
	if half.x < half.y * 1.6:
		# narrow enough to be a dart: a wedge of a tail back to where it was a frame and a half ago
		var e0 := maxf(0.0, _shot(maxf(0.0, u - 0.026 / PICK_DIVE)))
		Ink.taper(self, _dive_at(home, e0), at, minf(half.x, half.y) * 0.5, minf(half.x, half.y) * 2.0, UiKit.INK)
	UiKit.fill(self, Rect2(at - half, half * 2.0), UiKit.INK)


## Progress of the shot for 0 … 1 of PICK_DIVE: below zero while the card pulls back (to about
## -0.12 at 44 %), then 0 → 1 in the last third.
static func _shot(u: float) -> float:
	return u * u * (2.9 * u - 1.9)


## Half size of the card on its way in: the width collapses first, so it flies as a dart, not a plank.
static func _dart(c: Card, e: float) -> Vector2:
	var k := 1.0 - e
	return Vector2(c.rect.size.x * 0.46 * k * k * k + 12.0, c.rect.size.y * 0.46 * k * sqrt(k) + 10.0)


## A point of the card's way into the hero: a shallow arc; e < 0 is the pull-back, straight away
## from him (70 px at its deepest).
func _dive_at(home: Vector2, e: float) -> Vector2:
	var to := _dive_to - home
	var dist := to.length()
	if dist < 1.0:
		return home
	if e <= 0.0:
		return home + to / dist * (e * minf(dist, 580.0))
	var bow := Vector2(-to.y, to.x) / dist * minf(70.0, dist * 0.16) * (1.0 if to.x >= 0.0 else -1.0)
	return home + to * e + bow * sin(e * PI)


func _draw_card(c: Card, mid: Vector2, sc: float, selected: bool, rot: float = 0.0) -> void:
	var half := c.rect.size * 0.5
	draw_set_transform(mid, rot, Vector2(sc, sc))
	var r := Rect2(-half, c.rect.size)
	UiKit.fill(self, r, UiKit.PAPER)
	var tx := -half.x + c.cell_w            # where the text half starts
	if c.fig:
		# A job's figure stands in its own white cell. Selected, the text half inverts and is laid
		# over the drawing, so a swing that leaves the cell is cut at its edge like a comic frame.
		var fs := clampf((c.rect.size.y - 52.0) / 140.0, 0.7, 1.75)
		var feet := mid + (Vector2(-half.x + c.cell_w * 0.5 - 6.0 * fs, half.y - 20.0) * sc).rotated(rot)
		UiKit.figure(self, c.job, c.j, feet, fs * sc)
		draw_set_transform(mid, rot, Vector2(sc, sc))
		if selected:
			UiKit.fill(self, Rect2(tx, -half.y, c.rect.size.x - c.cell_w, c.rect.size.y), UiKit.INK)
	else:
		# One big syllable. Selected, the whole card inverts and the syllable lands with a kick.
		if selected:
			UiKit.fill(self, r, UiKit.INK)
		var gk := sc * (1.0 + 0.3 * (1.0 - UiKit.pop(UiKit.prog(t, c.sel_t, 0.16)))) if selected else sc
		draw_set_transform(mid + (Vector2(-half.x + c.cell_w * 0.5, 0.0) * sc).rotated(rot), rot, Vector2(gk, gk))
		UiKit.text(self, 0.0, -float(c.glyph_fs) * 0.5, c.glyph, c.glyph_fs, UiKit.PAPER if selected else UiKit.INK, true, UiKit.C, c.glyph_w)
		draw_set_transform(mid, rot, Vector2(sc, sc))
	UiKit.frame(self, r, UiKit.INK)
	if c.tier >= 2:
		UiKit.fill(self, Rect2(-half.x, -half.y, 9.0, c.rect.size.y), Pal.GOLD)
	elif c.tier == 1 and not selected:
		UiKit.fill(self, Rect2(-half.x, -half.y, 9.0, c.rect.size.y), UiKit.INK)
	# the words
	var ink := UiKit.PAPER if selected else UiKit.INK
	var soft := UiKit.FAINT if selected else UiKit.GREY
	var x := tx + TEXT_PAD
	var y := -c.text_h * 0.5
	if c.cap != "":
		UiKit.text(self, x, y, c.cap, UiKit.T_CAP, ink if c.tier > 0 else soft, c.tier > 0)
		y += UiKit.T_CAP + 8.0
	UiKit.text(self, x, y, c.title, c.title_fs, ink)
	y += c.title_fs + 10.0
	var pitch := float(c.body_fs) * 1.3
	for ln in c.body:
		UiKit.text(self, x, y, ln, c.body_fs, ink, false)
		y += pitch
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A pick lands: tapered speed lines shoot off the card's two long edges — the tip runs out, the root
## runs after it — and are gone within PICK_HIT. `u` = 0 … 1 of the hit.
func _draw_burst(c: Card, mid: Vector2, u: float) -> void:
	var head := UiKit.out(minf(1.0, u / 0.5))
	var tail := UiKit.out(clampf((u - 0.25) / 0.75, 0.0, 1.0))
	var hx := c.rect.size.x * 0.5
	var hy := c.rect.size.y * 0.5 + 14.0
	_burst_row(BURST_UP, mid, hx, -hy, -1.0, head, tail)
	_burst_row(BURST_DOWN, mid, hx, hy, 1.0, head, tail)


func _burst_row(row: Array[Vector2], mid: Vector2, hx: float, y: float, dir_y: float, head: float, tail: float) -> void:
	for b in row:
		var lean := b.x * 0.66                                    # up to about 38° outwards
		var d := Vector2(sin(lean), dir_y * cos(lean))
		var root := mid + Vector2(b.x * hx, y)
		var p0 := root + d * (b.y * tail)
		var p1 := root + d * (b.y * head)
		var span := p0.distance_to(p1)
		if span < 14.0:
			continue                                              # no stub left hanging in the air
		Ink.taper(self, p0, p1, minf(10.0, span * 0.14), 1.0, UiKit.INK)
