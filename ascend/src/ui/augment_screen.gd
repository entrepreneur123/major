extends UiScreen
## Augment round — the heart of the game: the fight pauses, the field washes out to white and the
## hand is laid out as a quiet list anchored to the bottom of the screen (where the thumb is):
##
##     ╭ 사슬꾼 [프리즘] ───────── 라운드 7 ╮      THE HERO ON PAPER (StatSheet): every number of his
##     │ 체력 83/105  공격력 11.6  …        │      and what he has picked so far. A number the chosen
##     │ [pic][pic][pic×2] …               │      card would change is shown as it WILL be.
##     ╰────────────────────────────────────╯
##     직업 선택      ( 딜량 [pic] 38% [pic] 28% )   the round that is over: a tap opens the report (TallyPage)
##     ╭──────────────────────────────────────╮
##     │ ╭──────╮                 meta [희귀] │   a card = one rounded panel, OUTLINED IN ITS GRADE'S
##     │ │ pic  │  이름                        │   COLOUR (Rarity: 일반 ink, 희귀 blue, 영웅 violet,
##     │ ╰──────╯  효과 한 줄                   │   프리즘 three bands): a small PICTURE on a tile tinted
##     ╰──────────────────────────────────────╯   the same, the name large, one or two short lines,
##     … five cards; the job round shows only the real jobs, as larger cards …    the grade as a chip
##     ( 새로고침 1번 ) ( 자세히 ) (    선택    )
##
## The picture (CardArt): a job card shows the hero in that job's hat and weapon — the game's own
## figure, breathing, and swinging its combo once it is selected; an inherited trait, a stat and a
## prism each have a drawing of their own.
## Tap a card = select: it lifts, its outline goes thick, its tile takes the accent and a tick appears;
## the others step back. A second tap on it, or 선택, confirms — there is no way to pick by accident.
## 자세히 opens the selected card in full (PickDetail: the exact rule, every limit it has); ‹ › turn to the other cards
## of the hand, and the one he read last is the one that is selected.
## 새로고침 shows what is left and is dead after its one use per run.
## The pick is a hit, 0.27 s in all: the chosen card kicks, speed lines shoot from its edges and the
## other cards are blown off the screen (PICK_HIT); then it shoots into the hero as a streak while the
## wash clears (PICK_DIVE). The Director's own beat takes over from there.
##
## What a card dictionary needs (see Deck): "kind" ("job" | "legacy" | "trait" | "stat" | "prism"), "name",
## "head" (meta), its copy — "lines" (at most two short lines; a real job's card shows its one-line
## "detail" pitch instead), "tier" (stat cards: 0 / 1 / 2), "job_id" (job and legacy cards), and the
## ids CardArt reads ("stat_id", "prism_id", "id"). "locked" cards are not shown; neither, in the job
## round (info.round == Cfg.Round.JOB), is a job card without a job ("방랑") while real jobs are dealt.

const CARD_GAP := 14.0
const CARD_H_JOB := 320.0          # tallest a job card gets (a hand of three jobs)
const CARD_H := 196.0              # tallest any other card gets
const CARD_H_MIN := 124.0
const CARD_H_TIGHT := 112.0        # a short screen with the hero's sheet above the hand
const SHEET_GAP := 14.0            # the hero's sheet → the round's title
const CHIP_FS := 20                # the grade chip on a card
const PAD := 14.0                  # card edge → picture tile
const NAME_GAP := 16.0            # the name of a card → its first line (the brush hangs lower than a printed letter)
const TEXT_GAP := 26.0             # tile → words
const TEXT_R := 24.0               # words → card edge
const NAME_JOB := 48               # a job's name (a larger card)
const RR_W := 206.0                # 새로고침 button
const INFO_W := 150.0              # 자세히 button
const TALLY_WORD := 98.0           # 딜량 button: its word ...
const TALLY_CELL := 116.0          # ... and a picture with its share
const TALLY_MOST := 3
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
	var kind: String = ""
	var fig: bool = false                 # its picture is a job's figure (else a CardArt drawing)
	var art: StringName = &""             # CardArt picture id
	var accent: Color = UiKit.INK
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
	var side: float = 140.0               # the picture tile
	var born: float = 0.0
	var sel_t: float = -9.0               # screen time of its selection (pop)
	var tier: int = 0
	var rarity: int = 0                   # Rarity grade: the card's outline, tile and chip
	var chip_w: float = 0.0
	var meta: String = ""
	var meta_w: float = 0.0
	var cap: String = ""                  # a job's tags, under its pitch
	var title: String = ""
	var title_fs: int = UiKit.T_NAME
	var body := PackedStringArray()
	var body_fs: int = UiKit.T_BODY
	var text_h: float = 0.0
	# where it is this frame (worked out in tick, used by _draw and by the figure's clip cell)
	var mid := Vector2.ZERO
	var sc: float = 1.0
	var rot: float = 0.0
	var on: bool = false
	var dim: float = 0.0
	var cell: Control = null              # the clipped stage its figure is drawn on


## The stage of a card's figure: a clipping box with one painter in it, so a swing that leaves the
## tile is cut at its edge.
class FigCell extends Control:
	var paint := FigPaint.new()

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paint.material = Ink.mat()
		add_child(paint)


class FigPaint extends Control:
	var card: Card = null
	var fs: float = 1.0

	func _draw() -> void:
		if card == null or card.job == null:
			return
		var s := card.side
		UiKit.figure(self, card.job, card.j, Vector2(s * 0.5 - 5.0 * fs, s * 0.87), fs, 1.0, null, null, G.rt)
		# another card is chosen: this one steps back (a sheet over it — fading the figure itself would
		# show every joint through its limbs)
		if card.dim > 0.01:
			UiKit.tile(self, Rect2(0.0, 0.0, s, s), UiKit.a(UiKit.PAPER, 0.62 * card.dim), UiKit.RADIUS_S)


var _info: Dictionary = {}
var _on_pick: Callable = Callable()
var _cards: Array[Card] = []
var _sel: int = -1
var _state: int = IDLE
var _state_t: float = 0.0
var _left: int = 0                   # rerolls left
var _title: String = ""
var _sub: String = ""                    # one line under it, the first time a kind of round is met that does not explain itself
var _title_at := Vector2.ZERO
var _btn_ok: UiKit.Btn
var _btn_rr: UiKit.Btn
var _btn_info: UiKit.Btn
var _dive_to := Vector2(360.0, 900.0)
var _hand_t0: float = 0.0            # screen time at which the current hand started to enter
var _done: bool = false
var _hero_accent: Color = UiKit.INK
var _sheet: StatSheet.Block = null       # the hero's numbers and picks, above the hand
var _sheet_on: bool = false
var _books: Dictionary = {}              # the books of drawings the hand needs (keys)
var _btn_tally: UiKit.Btn
var _told: Array[TallyRows.Row] = []     # what did most of the last round's damage ...
var _told_n: int = 0                     # ... and how many of them stand on the button


func setup(info: Dictionary, on_pick: Callable) -> void:
	_info = info
	_on_pick = on_pick
	_title = String(info.get("title", ""))
	_left = int(info.get("rerolls_left", 0))
	if int(info.get("round", 0)) in [Cfg.Round.SUBJOB, Cfg.Round.TRAIT] and not Save.hint_seen(_sub_id()):
		_sub = String(info.get("sub", ""))
	_btn_rr = add_button(&"reroll", _again())
	_btn_info = add_button(&"info", "자세히")
	_btn_ok = add_button(&"ok", "선택", UiKit.Btn.SOLID)
	_btn_rr.born = 0.12
	_btn_info.born = 0.13
	_btn_ok.born = 0.14
	_btn_ok.enabled = false
	# 새로고침 exists when it can be used here, or when it has been spent (then it is plainly dead).
	var can: bool = info.get("can_reroll", false)
	_btn_rr.shown = can or _left <= 0
	_btn_rr.enabled = can and _left > 0
	if G.player != null and G.player.job != null:
		_hero_accent = CardArt.accent_of(G.player.job.id)
	if G.player != null and G.dir != null:
		_sheet = StatSheet.Block.new()
		_sheet.note = "%s · %s %d" % [Land.label(Land.cur), UiKit.ROUND_WORD, G.dir.shown_stage()]
		var step: Array = info.get("step", [])
		if step.size() == 2:                  # the cards before a run that starts later: how many are still to come
			_sheet.note += " · 준비 %d / %d" % step
		_sheet.read(G.player, G.dir.picks)
	_btn_tally = add_button(&"tally", "")
	_btn_tally.shown = TallyPage.has_any()
	_told = TallyRows.most(TallyRows.of(Tally.of_round()), TALLY_MOST)
	_take_hand(info.get("cards", []))


func _take_hand(hand: Array) -> void:
	_books = books_of(hand)
	if int(_info.get("round", Cfg.Round.NONE)) != Cfg.Round.JOB:       # (of five jobs only the one he taps is wanted: _select)
		Brush.fetch(_books.keys())
	for old in _cards:
		if old.cell != null:
			old.cell.queue_free()
	_cards.clear()
	_sel = -1
	stirs = false
	# the job round shows the real jobs only: a job card without a job (방랑) is filler there
	var real_jobs := false
	if int(_info.get("round", Cfg.Round.NONE)) == Cfg.Round.JOB:
		for raw: Variant in hand:
			if raw is Dictionary and String((raw as Dictionary).get("kind", "")) == "job" and (raw as Dictionary).get("job_id", &"") != &"":
				real_jobs = true
	for raw: Variant in hand:
		if not (raw is Dictionary):
			continue
		var d: Dictionary = raw
		if d.get("locked", false):
			continue
		var c := Card.new()
		c.data = d
		c.kind = String(d.get("kind", ""))
		var job_id: StringName = d.get("job_id", &"")
		if real_jobs and c.kind == "job" and job_id == &"":
			continue
		c.title = String(d.get("name", ""))
		c.tier = int(d.get("tier", 0)) if c.kind == "stat" else 0
		c.rarity = Rarity.of_card(d)
		c.chip_w = Rarity.chip_w(c.rarity, CHIP_FS)
		# the picture's one colour: the card's grade (a job's or an inherited trait's: that job's own)
		c.accent = Rarity.col(c.rarity) if c.rarity > Rarity.COMMON else Pal.MID
		c.art = CardArt.id_of(d)
		var head := String(d.get("head", ""))
		match c.kind:
			"job":
				if job_id != &"":
					c.cap = head          # a job's tags, under its pitch
				else:
					c.meta = head
			"stat":
				c.meta = ""               # its grade is the chip
			"prism":
				c.meta = head.get_slice(" · ", 1) if head.contains(" · ") else ""
			_:
				c.meta = head
		if (c.kind == "job" or c.kind == "legacy" or c.kind == "trait") and job_id != &"" and JobDB.exists(job_id):
			c.accent = CardArt.accent_of(job_id)
			if c.kind == "job" or c.art == &"generic":
				c.job = JobDB.create(job_id)
				c.fig = c.job != null
		elif c.kind == "awaken" and job_id != &"" and JobDB.exists(job_id):
			# an awakening FORM (Job.awaken_forms): the hero as that form, in the form's own colour
			c.accent = d.get("accent", CardArt.accent_of(job_id))
			c.cap = head
			c.meta = ""
			c.job = JobDB.create(job_id)
			if c.job != null:
				c.job.set_awaken_form(StringName(String(d.get("form", ""))))
				CardArt.wake(c.job)
				c.fig = true
		if c.fig:
			Rig.copy(c.pose, c.job.stance)
			Rig.solve(c.pose, c.j)
			c.cell = FigCell.new()
			(c.cell as FigCell).paint.card = c
			c.cell.visible = false
			add_child(c.cell)
			stirs = true
		_cards.append(c)


## The books of drawings the pictures of a hand lie in, as the keys of a dictionary.
static func books_of(hand: Array) -> Dictionary:
	var out := {}
	for raw: Variant in hand:
		if not (raw is Dictionary):
			continue
		var d: Dictionary = raw
		var job_id: StringName = d.get("job_id", &"")
		match String(d.get("kind", "")):
			"job":
				if job_id != &"":
					out[job_id] = true
			"awaken":
				out[job_id] = true
				var form := String(d.get("form", ""))
				if form != "" and Brush.book(StringName("%s_%s" % [job_id, form])) != null:
					out[StringName("%s_%s" % [job_id, form])] = true
			_:
				CardArt.books(CardArt.id_of(d), out)
	return out


## Whether the pictures of what he owns can stand on the same page as the hand: all of them together must have a place
## among the held ones. (The mage's three forms bring three books of their own.)
static func tiles_fit(hand_books: Dictionary, items: Array[StatSheet.Item]) -> bool:
	var all := hand_books.duplicate()
	for it in items:
		it.books(all)
	return all.size() < Brush.SLOTS


## The job's basic combo as plain clips, for the selected job card's figure (read the first time the
## card is selected). Job.basic() only describes an action, so it is asked of a job nobody has
## equipped; steps that are posed by a function of the live player are skipped.
func _load_combo(c: Card) -> void:
	c.combo_read = true
	if G.player == null or c.kind != "job":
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
	var bx := x0
	if _btn_rr.shown:
		_btn_rr.rect = Rect2(bx, btn_y, RR_W, UiKit.BTN_H)
		bx += RR_W + CARD_GAP
	_btn_info.rect = Rect2(bx, btn_y, INFO_W, UiKit.BTN_H)
	bx += INFO_W + CARD_GAP
	_btn_ok.rect = Rect2(bx, btn_y, x0 + w - bx, UiKit.BTN_H)
	var n := maxi(1, _cards.size())
	var cards_bottom := btn_y - 24.0
	var head_h := float(UiKit.T_TITLE) + 26.0 + (UiKit.T_CAP + 12.0 if _sub != "" else 0.0)
	var top_y := ui.my + 16.0
	var avail := cards_bottom - (top_y + head_h)
	var jobs := n <= 3
	for c in _cards:
		jobs = jobs and c.kind == "job"
	var h_max := CARD_H_JOB if jobs else CARD_H
	# The hero's sheet takes what the hand can spare: the whole sheet when the cards keep a comfortable
	# height, else its short form (six numbers), else — a very short screen — the hand alone.
	_sheet_on = false
	var sheet_h := 0.0
	if _sheet != null:
		var want_h := 150.0 if not jobs else 220.0
		var rows_of: Array[int] = [1, 0]
		if not tiles_fit(_books, _sheet.items):
			rows_of = [0]
		for form: int in [StatSheet.FULL, StatSheet.COMPACT]:
			for rows in rows_of:
				var need := _sheet.height(form, rows) + SHEET_GAP
				var floor_h := want_h if form == StatSheet.FULL else CARD_H_TIGHT
				if not _sheet_on and (avail - need - CARD_GAP * (n - 1)) / n >= floor_h:
					sheet_h = _sheet.place(x0, top_y, w, form, rows) + SHEET_GAP
					_sheet_on = true
	avail -= sheet_h
	var h := clampf(floorf((avail - CARD_GAP * (n - 1)) / n), CARD_H_TIGHT if _sheet_on else CARD_H_MIN, h_max)
	var top := cards_bottom - (h * n + CARD_GAP * (n - 1))
	_title_at = Vector2(x0, top - head_h)
	if _sheet_on:
		# the sheet sits right above the title when the hand does not need the whole height
		var free := _title_at.y - (top_y + sheet_h)
		if free > 0.0:
			_sheet.place(x0, top_y + free, w, _sheet._form, _sheet._rows_owned)
	_place_tally(x0 + w, w)
	var gap_t := minf(UiKit.STAGGER, 0.12 / maxf(1.0, n - 1.0))
	var pad := PAD if h < 240.0 else 18.0
	for i in _cards.size():
		var c := _cards[i]
		c.rect = Rect2(x0, top + (h + CARD_GAP) * i, w, h)
		c.born = _hand_t0 + T_FIRST + gap_t * i
		c.side = h - pad * 2.0
		var tw_max := w - pad - c.side - TEXT_GAP - TEXT_R
		c.meta_w = UiKit.tw(c.meta, UiKit.T_CAP, false)
		c.title_fs = UiKit.fit(c.title, NAME_JOB if jobs else UiKit.T_NAME, tw_max - c.chip_w - 14.0, false, UiKit.T_BODY)
		var line := _copy_of(c.data)
		c.body_fs = UiKit.T_BODY
		c.body = UiKit.lines_of(line, UiKit.T_BODY, tw_max, false, 3)
		var cap_h := (UiKit.T_CAP + 12.0) if c.cap != "" else 0.0
		var room := h - 28.0 - cap_h - c.title_fs - 10.0
		if c.body.size() > 2 or c.body.size() * 34.0 - 8.0 > room:
			# too long for two lines at body size: one step down the scale instead of cutting copy
			c.body_fs = UiKit.T_CAP
			c.body = UiKit.lines_of(line, UiKit.T_CAP, tw_max, false, 3 if room >= 3.0 * 29.0 - 7.0 else 2)
		var pitch := float(c.body_fs) * 1.3
		c.text_h = float(c.title_fs) + cap_h
		if not c.body.is_empty():
			c.text_h += NAME_GAP + pitch * c.body.size() - (pitch - c.body_fs)
		if c.cell != null:
			c.cell.size = Vector2(c.side, c.side)
			var fp := (c.cell as FigCell).paint
			fp.size = c.cell.size
			fp.fs = c.side / (172.0 if c.kind == "awaken" else 150.0)      # (an awakened hat is taller, and it may burn)
	_aim_dive()
	_place_cards()


## The button of the damage report, at the right end of the title's row: as many of its pictures as fit beside the
## title, and as the held books of drawings have room for.
func _place_tally(right: float, w: float) -> void:
	if not _btn_tally.shown:
		return
	var room := w - UiKit.tw(_title, UiKit.T_TITLE, false) - 24.0 - TALLY_WORD
	_told_n = clampi(int(room / TALLY_CELL), 0, _told.size())
	while _told_n > 0:
		var items: Array[StatSheet.Item] = []
		if _sheet_on and _sheet._rows_owned > 0:
			items.append_array(_sheet.items)
		for i in _told_n:
			items.append(_told[i].it)
		if tiles_fit(_books, items):
			break
		_told_n -= 1
	var bw := TALLY_WORD + TALLY_CELL * float(_told_n)
	_btn_tally.rect = Rect2(right - bw, _title_at.y - 8.0, bw, 62.0)


func _draw_tally() -> void:
	if not _btn_tally.shown:
		return
	var r := _btn_tally.rect
	UiKit.text(self, r.position.x + 24.0, r.position.y + 18.0, "딜량", UiKit.T_BODY, UiKit.INK, false)
	for i in _told_n:
		var x := r.position.x + TALLY_WORD - 4.0 + TALLY_CELL * float(i)
		TallyRows.draw_pic(self, Rect2(x, r.position.y + 9.0, 44.0, 44.0), _told[i].it)
		UiKit.text(self, x + 52.0, r.position.y + 20.0, "%d%%" % int(round(_told[i].part * 100.0)), UiKit.T_CAP, UiKit.INK, false)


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
	if _sheet_on:
		if _sheet.tap(pos):
			touch_anim(0.2)
			return
		if _sheet.at(pos) >= 0:
			PickDetail.open(self, _sheet.items, _sheet.at(pos))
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
	elif id == &"info":
		_open_info()
	elif id == &"tally":
		TallyPage.open(ui, self)


## The selected card in full (nothing selected yet: the first one, which it then is).
func _open_info() -> void:
	if _cards.is_empty():
		return
	var hand: Array = []
	for c in _cards:
		hand.append(c.data)
	var i := maxi(_sel, 0)
	_select(i)
	PickDetail.open(self, StatSheet.offered(hand), i, _select)


func key(code: int) -> void:
	if _state != IDLE or t < lock_until:
		return
	if code >= KEY_1 and code <= KEY_9:
		var i := code - KEY_1
		if i < _cards.size():
			_select(i)
	elif code == KEY_ENTER or code == KEY_SPACE:
		_confirm()
	elif code == KEY_I:
		_open_info()
	elif code == KEY_R and _btn_rr.shown and _btn_rr.enabled:
		_reroll()


## A pick cannot be skipped. The cards before a run that starts further on are no fight yet, and there is no pause button
## to leave them by: there the back key goes home (the run is kept, and comes back with this very hand).
func back() -> bool:
	if _state == IDLE and t >= lock_until and G.dir != null and G.dir.before_first_fight():
		ui.save_and_quit()
	return true


func _select(i: int) -> void:
	if i == _sel:
		return
	_sel = i
	var c := _cards[i]
	if c.fig and not c.combo_read:
		_load_combo(c)
	if c.kind == "job" and c.job != null:
		Brush.fetch([c.job.id])
	c.sel_t = t
	c.clip_i = 0
	c.clip_t = -0.12                      # a beat before the first swing
	if _sheet != null and G.player != null:
		_sheet.preview(G.player, c.data, Rarity.col(c.rarity) if c.rarity > Rarity.COMMON else Pal.CHAIN)
	_btn_ok.enabled = true
	Sfx.play(&"ui_select", 0.8)
	G.haptic(1)
	touch_anim(0.3)


func _sub_id() -> String:
	return "round_%d" % int(_info.get("round", 0))


## 새로고침 and how often it may still be used in this run.
func _again() -> String:
	return "새로고침 %d번" % _left if _left > 0 else "새로고침"


func _confirm() -> void:
	if _sel < 0 or _state != IDLE:
		return
	if _sub != "":
		Save.mark_hint(_sub_id())
	_state = PICK
	_state_t = 0.0
	lock_until = INF
	release_all()
	_aim_dive()
	Brush.fetch(G.dir.hero_books())        # (browsing what he owns may have pushed out what lies on the field)
	Sfx.play(&"ui_confirm")
	G.haptic(2)
	touch_anim(PICK_HIT + PICK_DIVE + 0.1)


## Where the chosen card dives: the hero on the field.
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
	_btn_rr.set_label(_again())
	_btn_rr.enabled = false               # one per run: spent
	_btn_ok.enabled = false
	if _sheet != null and G.player != null:
		_sheet.preview(G.player, {})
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
			if _state_t >= PICK_HIT and G.world != null:
				G.world.propagate_call(&"queue_redraw")      # it stands still, drawn before the hand's books came
			if _state_t >= PICK_HIT + PICK_DIVE:
				_finish(_cards[_sel].data)
				return
	_place_cards()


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


## Where every card is this frame: its centre, scale and tilt, whether it is drawn at all, and how far
## it has stepped back behind the chosen one. The figures' clip cells follow.
func _place_cards() -> void:
	var picking := _state == PICK
	for i in _cards.size():
		var c := _cards[i]
		c.on = t >= c.born
		c.rot = 0.0
		c.dim = 0.0
		var enter := UiKit.pop(UiKit.prog(t, c.born, UiKit.DUR_IN))
		c.sc = 0.94 + 0.06 * enter
		c.mid = c.rect.get_center() + Vector2(0.0, 26.0 * (1.0 - enter))
		if _state == SWAP:
			# the old hand is swept off to the left, top card first
			var gone := UiKit.prog(_state_t, 0.012 * i, SWAP_OUT - 0.012 * (_cards.size() - 1))
			c.mid.x -= gone * gone * (c.rect.end.x + 24.0)
		elif picking and i == _sel:
			var home := c.rect.get_center()
			if _state_t < PICK_HIT:
				var hit := _state_t / PICK_HIT
				c.mid = home
				c.sc = 1.0 + 0.1 * sin(hit * PI * 1.5) * (1.0 - hit)
			else:
				var e := _shot(UiKit.prog(_state_t, PICK_HIT, PICK_DIVE))
				c.mid = _dive_at(home, e)
				c.sc = 1.0 + 0.66 * minf(e, 0.0)          # gathering: down to 0.92
				c.on = e <= 0.1                           # then it is a dart (drawn by _draw_pick)
		elif picking:
			# Blown off the screen, away from the chosen card: a shove on the first frame, then faster
			# and faster, tilting as it goes. The further cards go further, so none overlap.
			var u := UiKit.prog(_state_t, 0.0, BLOWN)
			c.on = c.on and u < 1.0
			var side := -1.0 if i < _sel else 1.0
			var far := 0.7 + 0.2 * absf(float(i - _sel))
			c.mid.y += side * (0.22 * u + 0.78 * u * u) * canvas().y * far
			c.rot = side * (0.05 if (i & 1) == 0 else -0.07) * u
		elif i == _sel:
			# chosen: it lifts a little and stays lifted
			var up := UiKit.out(UiKit.prog(t, c.sel_t, 0.12))
			c.sc *= 1.0 + 0.018 * up + 0.02 * sin(UiKit.prog(t, c.sel_t, 0.18) * PI)
			c.mid.y -= 3.0 * up
		elif _sel >= 0:
			c.dim = UiKit.out(UiKit.prog(t, _cards[_sel].sel_t, 0.1))
		if c.cell != null:
			c.cell.visible = c.on
			if c.on:
				var pad := (c.rect.size.y - c.side) * 0.5
				var tl := Vector2(-c.rect.size.x * 0.5 + pad, -c.rect.size.y * 0.5 + pad)
				c.cell.position = c.mid + (tl * c.sc).rotated(c.rot)
				c.cell.rotation = c.rot
				c.cell.scale = Vector2(c.sc, c.sc)
				# At rest they only breathe, and slowly: every other frame is enough for each, in turn. Five men in
				# their skins would cost as much as a fight for as long as the player reads. (Not at 30 frames.)
				var still := _state == IDLE and i != _sel and t > c.born + 0.4 and (_sel < 0 or t > _cards[_sel].sel_t + 0.3)
				if not still or Engine.max_fps == 30 or (i + Engine.get_process_frames()) & 1 == 0:
					(c.cell as FigCell).paint.queue_redraw()


func _draw() -> void:
	wash()
	var picking := _state == PICK
	if not picking:
		var te := UiKit.out(UiKit.prog(t, 0.0, 0.12))
		UiKit.text(self, _title_at.x - 14.0 * (1.0 - te), _title_at.y, _title, UiKit.T_TITLE, UiKit.a(UiKit.INK, te), false)
		if _sub != "":
			UiKit.text(self, _title_at.x, _title_at.y + UiKit.T_TITLE + 10.0, _sub, UiKit.T_CAP, UiKit.a(UiKit.GREY, te), false)
		draw_buttons()
		_draw_tally()
		if _sheet_on and t >= 0.06:
			_sheet.draw(self)
	for i in _cards.size():
		var c := _cards[i]
		if c.on:
			_draw_card(c, i == _sel)
	if picking and _sel >= 0:
		_draw_pick(_cards[_sel])


## The chosen card of a pick. PICK_HIT: it kicks (up fast, a little past, back under, settled) and
## speed lines shoot off its edges. PICK_DIVE: it gathers — pulls back from the hero and tightens —
## then shoots into him in three frames: the card collapses into a dart with a tail.
func _draw_pick(c: Card) -> void:
	var home := c.rect.get_center()
	if _state_t < PICK_HIT:
		_draw_burst(c, home, _state_t / PICK_HIT)
		return
	var u := UiKit.prog(_state_t, PICK_HIT, PICK_DIVE)
	var e := _shot(u)
	if e <= 0.1:
		return
	var at := _dive_at(home, e)
	var half := _dart(c, e)
	if half.x < half.y * 1.6:
		# narrow enough to be a dart: a wedge of a tail back to where it was a frame and a half ago
		var e0 := maxf(0.0, _shot(maxf(0.0, u - 0.026 / PICK_DIVE)))
		Ink.taper(self, _dive_at(home, e0), at, minf(half.x, half.y) * 0.5, minf(half.x, half.y) * 2.0, _dart_col(c))
	Ink.rrect(self, Rect2(at - half, half * 2.0), minf(UiKit.RADIUS, minf(half.x, half.y)), _dart_col(c))


## The chosen card flies into the hero in its grade's colour (일반: ink).
static func _dart_col(c: Card) -> Color:
	return UiKit.INK if c.rarity == Rarity.COMMON else Rarity.col(c.rarity)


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


func _draw_card(c: Card, selected: bool) -> void:
	var half := c.rect.size * 0.5
	var r := Rect2(-half, c.rect.size)
	var pad := (c.rect.size.y - c.side) * 0.5
	var tile := Rect2(-half.x + pad, -half.y + pad, c.side, c.side)
	draw_set_transform(c.mid, c.rot, Vector2(c.sc, c.sc))
	# the panel: outlined in its grade's colour; thick when it is the chosen one, pale when another is
	var hand := UiKit.hand_at(c.rect)
	UiKit.tile(self, r, UiKit.PAPER, UiKit.RADIUS, hand)
	if c.rarity == Rarity.COMMON:
		UiKit.panel(self, r, Color(0, 0, 0, 0), UiKit.INK.lerp(UiKit.FAINT, c.dim * 0.8), UiKit.LINE_BOLD if selected else UiKit.LINE, UiKit.RADIUS, hand)
	else:
		Rarity.frame(self, r, c.rarity, UiKit.LINE_BOLD if selected else UiKit.LINE + 0.5, UiKit.RADIUS, 1.0 - 0.6 * c.dim, hand)
	# the picture on its tile, tinted with the grade
	var tile_bg := UiKit.SOFT if c.rarity == Rarity.COMMON and not selected else Rarity.tint(c.rarity, 0.2 if selected else 0.1)
	UiKit.tile(self, tile, tile_bg, UiKit.RADIUS_S, hand)
	if not c.fig:
		var k := c.sc
		if selected:
			k *= 1.0 + 0.12 * (1.0 - UiKit.pop(UiKit.prog(t, c.sel_t, 0.16)))
		CardArt.paint(self, c.art, c.mid + (tile.get_center() * c.sc).rotated(c.rot), c.side * 0.84 * k, c.accent, c.rot)
		draw_set_transform(c.mid, c.rot, Vector2(c.sc, c.sc))
	# the words: the name large, one or two short lines under it
	var x := tile.end.x + TEXT_GAP
	var y := -c.text_h * 0.5
	UiKit.text(self, x, y, c.title, c.title_fs, UiKit.INK, false)
	y += c.title_fs + NAME_GAP
	var pitch := float(c.body_fs) * 1.3
	for ln in c.body:
		UiKit.text(self, x, y, ln, c.body_fs, UiKit.TEXT2, false)
		y += pitch
	if c.cap != "":
		UiKit.text(self, x, y + 12.0 - (pitch - c.body_fs), c.cap, UiKit.T_CAP, UiKit.GREY, false)
	# top right: the grade's chip, the small print left of it — and, once chosen, the tick
	var rx := half.x - TEXT_R + 4.0
	var ry := -half.y + 16.0
	if selected:
		var tick := Rarity.col(c.rarity) if c.rarity > Rarity.COMMON else UiKit.INK
		UiKit.check(self, Vector2(rx - 16.0, half.y - 34.0), 18.0, tick, UiKit.pop(UiKit.prog(t, c.sel_t, 0.16)))
	Rarity.chip(self, rx, ry, c.rarity, CHIP_FS, true)
	if c.meta != "":
		UiKit.text(self, rx - c.chip_w - 12.0, ry + 4.0, c.meta, UiKit.T_CAP, UiKit.GREY, false, UiKit.R, c.meta_w)
	# another card is chosen: this one steps back
	if c.dim > 0.01:
		UiKit.panel(self, r.grow(-UiKit.LINE), UiKit.a(UiKit.PAPER, 0.46 * c.dim), Color(0, 0, 0, 0), 0.0, UiKit.RADIUS - UiKit.LINE, hand)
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
