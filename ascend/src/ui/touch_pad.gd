extends Control
## The controls, input AND drawing: a FLOATING STICK and up to three skill buttons. There is no
## joystick widget and no attack button — the hero attacks by himself.
##
## STICK. A touch that goes down anywhere outside a button is the stick's origin; dragging gives the
## direction and the speed (tiny dead zone, full speed after Cfg.STICK_FULL px). Beyond Cfg.STICK_RIM
## the origin FOLLOWS the thumb, so turning round never needs more than one rim of travel. Lifting
## the thumb stops the hero. Drawn only while touching: a thin ring at the origin, a dot under the thumb.
##
## BUTTONS. One row in the bottom strip (Cfg.CTRL_ZONE above the bottom safe inset), centred, in fixed
## slots that never move during a run:   [ 부 ]  [ 회피 ]  [ 스킬 ]
##   회피 (dash) sits dead centre: it is the reflex button, the middle of the bottom edge is the one
##   spot either thumb finds without looking, and it is the only button that always exists.
##   스킬 (job.skill_label) is the next slot on the right, 부 (the sub-job's legacy skill) the one on the
##   left. A button whose skill does not exist is not drawn and its slot belongs to the stick again.
##   `mirrored` swaps the two side slots (setting / --mirror).
## A press is sent on touch-DOWN (Pad buffers it); a stick finger sliding over a button presses nothing
## and a finger that went down on a button never steers. A thumb that lands a little beside a button
## still presses it (the nearest one; the dash is the most forgiving) instead of starting a stick.
##
## Robustness: every finger is tracked by its touch index (a second finger can tap a skill while the
## first keeps steering). The pad always knows which fingers are physically on the glass (it watches
## every touch event, also the ones routed to an overlay), so:
##   - overlays, focus loss, app pause, rotation / resize and any Pad.reset() let go of everything; a
##     finger still resting on the glass afterwards becomes the stick again as soon as it moves;
##   - a finger whose lift was swallowed elsewhere (an overlay, the pause button) is let go, and a
##     stray event of a finger that is not down is ignored — the stick can never be left "taken";
##   - a second finger (or a palm) resting on the court never blocks the controls: the stick goes to
##     the finger that actually drags, but is never taken from a thumb that is steering;
##   - a mouse-emulated touch whose button-up was lost (web, outside the canvas) is let go.
##
## Called by the Ui root: tick(dt), touch(index, pos, pressed), drag(index, pos), release_all().
## For the HUD / other screens:
##   strip_rect()      the control strip in canvas px — keep HUD elements out of it
##   buttons_rect()    box around the buttons that are shown right now (Rect2() if none)
##   button_rect(id)   box of one button (&"dash" | &"skill" | &"sub"), Rect2() when it is not shown
##   set_mirrored(on)  swap the side slots and remember it

const DASH_LABEL := "회피"
const HINT := "화면을 누른 채 끌어서 이동"
const HINT_ID := "move"
const LINE := 4.0                       # outline width of a button (logical px at scale 1)
const SLOP_DASH := 26.0                 # px beyond its rim a touch still presses the dash (the reflex button) ...
const SLOP := 18.0                      # ... and the skill buttons

const K_STICK := 0
const K_BTN := 1
const K_DEAD := 2                       # a finger that must do nothing until it lifts
const K_WAIT := 3                       # on the court while another finger has the stick


class Btn:
	var id: StringName = &""
	var slot: int = 0                   # -1 / 0 / +1 from the centre (before mirroring)
	var label: String = ""
	var lines: PackedStringArray = PackedStringArray()
	var shown: bool = false
	var c: Vector2 = Vector2.ZERO
	var r: float = 60.0
	var hit_r: float = 60.0
	var finger: int = -1
	var cd: Cooldown = null
	var press_k: float = 0.0            # 0 → 1 while held (inverted, slightly smaller)
	var pop: float = 0.0                # 1 → 0 after it became ready
	var deny: float = 0.0               # 1 → 0 after a tap that cannot fire yet
	var was_ready: bool = true

	func ready_now() -> bool:
		return cd == null or cd.ready()


var ui: Ui = null
var _dirty_layout: bool = true
var mirrored: bool = false

var _btns: Array[Btn] = []
var _dash := Btn.new()
var _skill := Btn.new()
var _sub := Btn.new()

var _fingers: Dictionary = {}           # touch index -> true: physically down (from _input, whoever got the event)
var _kind: Dictionary = {}              # touch index -> K_*
var _held: Dictionary = {}              # touch index -> Btn it holds
var _born_btn: Dictionary = {}          # touch index -> true: went down on a button (never steers)
var _wait_at: Dictionary = {}           # touch index -> where a K_WAIT finger rests
var _emu: Dictionary = {}               # touch index -> true: emulated from the mouse
var _stick_id: int = -1
var _origin: Vector2 = Vector2.ZERO
var _thumb: Vector2 = Vector2.ZERO
var _vec: Vector2 = Vector2.ZERO
var _moving: bool = false

var _k: float = 1.0                     # control scale
var _canvas: Vector2 = Vector2.ZERO
var _epoch: int = 0
var _hint_on: bool = false
var _hint_k: float = 0.0
var _moved: float = 0.0
var _time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = Ink.mat()
	_dash.id = &"dash"
	_dash.slot = 0
	_dash.label = DASH_LABEL
	_dash.lines = _split(DASH_LABEL)
	_skill.id = &"skill"
	_skill.slot = 1
	_sub.id = &"sub"
	_sub.slot = -1
	_btns = [_sub, _dash, _skill]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_epoch = Pad.epoch
	_hint_on = not G.bot and (G.args.has("hint") or not Save.hint_seen(HINT_ID))
	_hint_k = 1.0 if _hint_on else 0.0


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			Pad.reset()
			release_all()
		NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				_drop_all()


## Only LOOKS at the events (the Ui root routes them, and runs after this): which fingers are on the
## glass right now, and which of them are the mouse in disguise.
func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		var e := ev as InputEventScreenTouch
		if e.pressed:
			_fingers[e.index] = true
			_emu[e.index] = e.device == InputEvent.DEVICE_ID_EMULATION
			_born_btn.erase(e.index)
		else:
			_fingers.erase(e.index)


# --- layout ------------------------------------------------------------------------------------------

func _read_mirrored() -> bool:
	if G.args.has("mirror"):
		return true
	var v: Variant = Save.get("pad_mirror")         # a settings screen may add this field to Save
	if v != null:
		return bool(v)
	return bool(Save.hints.get("pad_mirror", false))


func set_mirrored(on: bool) -> void:
	Save.hints["pad_mirror"] = on
	Save.write()
	_dirty_layout = true


func _canvas_size() -> Vector2:
	return ui.size if ui != null else get_viewport_rect().size


func _inset_bottom() -> float:
	return ui.inset_bottom if ui != null else 0.0


func strip_rect() -> Rect2:
	var sz := _canvas_size()
	return Rect2(0.0, sz.y - _inset_bottom() - Cfg.CTRL_ZONE, sz.x, Cfg.CTRL_ZONE)


func buttons_rect() -> Rect2:
	var out := Rect2()
	var any := false
	for b in _btns:
		if not b.shown:
			continue
		var r := Rect2(b.c - Vector2(b.r, b.r), Vector2(b.r, b.r) * 2.0)
		out = r if not any else out.merge(r)
		any = true
	return out


func button_rect(id: StringName) -> Rect2:
	for b in _btns:
		if b.id == id and b.shown:
			return Rect2(b.c - Vector2(b.r, b.r), Vector2(b.r, b.r) * 2.0)
	return Rect2()


func stick_active() -> bool:
	return _stick_id != -1


func _layout() -> void:
	_dirty_layout = false
	var sz := _canvas_size()
	var changed := _canvas != Vector2.ZERO and not sz.is_equal_approx(_canvas)
	_canvas = sz
	_k = ui.ctrl_scale if ui != null else 1.0
	mirrored = _read_mirrored()
	var strip := strip_rect()
	var cx := sz.x * 0.5
	var cy := strip.position.y + strip.size.y * 0.5
	var side := -1.0 if mirrored else 1.0
	for b in _btns:
		b.r = (Cfg.BTN_R if b != _sub else Cfg.BTN_R_SUB) * _k
		# equal gaps between the rims: a smaller button sits a little closer
		var pitch := (Cfg.BTN_PITCH - (Cfg.BTN_R * _k - b.r) / maxf(_k, 0.01)) * _k
		b.c = Vector2(cx + side * float(b.slot) * pitch, cy)
	for b in _btns:
		# touch target: the disc plus a margin for a thumb that lands beside it (where two targets
		# overlap the nearer button wins, see _btn_at). All of it stays inside the control strip.
		b.hit_r = maxf(b.r + (SLOP_DASH if b == _dash else SLOP) * _k, Cfg.BTN_MIN_HIT * 0.5)
		b.hit_r = minf(b.hit_r, strip.size.y * 0.5 - 4.0)
	if changed:
		# rotation / resize: nothing is where the fingers think it is
		Pad.reset()
		release_all()


# --- touches -----------------------------------------------------------------------------------------

func _btn_at(pos: Vector2) -> Btn:
	var best: Btn = null
	var best_d := INF
	for b in _btns:
		if not b.shown:
			continue
		var d := pos.distance_to(b.c)
		if d <= b.hit_r and d < best_d:
			best_d = d
			best = b
	return best


func touch(index: int, pos: Vector2, pressed: bool) -> void:
	if _dirty_layout:
		_layout()
	if not pressed:
		_lift(index)
		_born_btn.erase(index)
		_emu.erase(index)
		return
	if _kind.has(index):
		_lift(index)                    # a second "down" for a finger whose "up" got lost
	var b := _btn_at(pos)
	if b != null:
		_born_btn[index] = true
		if b.finger != -1:
			_kind[index] = K_DEAD
			return
		_kind[index] = K_BTN
		_held[index] = b
		b.finger = index
		b.press_k = 1.0
		Pad.press(b.id)
		if b.ready_now():
			G.haptic(1)
		elif b.cd != null and b.cd.left() > Cfg.SKILL_BUFFER:
			b.deny = 1.0                # too early even for the buffer: say so, quietly
	elif _stick_id == -1:
		_begin_stick(index, pos)
	else:
		_kind[index] = K_WAIT           # the stick is taken: wait (see drag)
		_wait_at[index] = pos


func drag(index: int, pos: Vector2) -> void:
	var kind: int = _kind.get(index, -1)
	if kind == K_STICK:
		_thumb = pos
		_apply_stick()
		return
	if kind == -1:
		# A finger that is down but unknown — it rested on the glass through a pause, an overlay or a
		# focus change. It may steer again (unless it went down on a button, or is not down at all).
		if _born_btn.has(index) or not _fingers.has(index):
			return
		kind = K_WAIT
		_kind[index] = K_WAIT
		_wait_at[index] = pos
	if kind != K_WAIT:
		return
	if _stick_id == -1:
		_begin_stick(index, pos)        # nobody steers: this finger does, from where it is now
	elif not _moving:
		# The stick finger rests, this one drags: the stick goes to the finger that moves.
		var from: Vector2 = _wait_at.get(index, pos)
		if pos.distance_to(from) > Cfg.STICK_DEAD * _k * 1.5:
			_kind[_stick_id] = K_WAIT
			_wait_at[_stick_id] = _thumb
			_stick_id = -1
			_begin_stick(index, from)
			_thumb = pos
			_apply_stick()


func _begin_stick(index: int, pos: Vector2) -> void:
	_kind[index] = K_STICK
	_wait_at.erase(index)
	_stick_id = index
	_origin = pos
	_thumb = pos
	_moving = false
	_apply_stick()


func _lift(index: int) -> void:
	var kind: int = _kind.get(index, -1)
	_kind.erase(index)
	_wait_at.erase(index)
	if kind == K_STICK:
		_end_stick()
	elif kind == K_BTN:
		var b: Btn = _held.get(index)
		_held.erase(index)
		if b != null:
			b.finger = -1
			Pad.release(b.id)


func _end_stick() -> void:
	_stick_id = -1
	_vec = Vector2.ZERO
	_moving = false
	Pad.set_touch_stick(Vector2.ZERO, false)


## Thumb offset → stick vector. Analog near the centre, saturated before the rim, and the origin
## trails the thumb at the rim.
func _apply_stick() -> void:
	var v := _thumb - _origin
	var d := v.length()
	var rim := Cfg.STICK_RIM * _k
	if d > rim:
		_origin = _thumb - v * (rim / d)
		v = _thumb - _origin
		d = rim
	var dead := Cfg.STICK_DEAD * _k
	if _moving:
		_moving = d >= dead * 0.6       # a little hysteresis: a resting thumb does not flicker
	else:
		_moving = d > dead
	if _moving and d > 0.001:
		var t := clampf((d - dead * 0.6) / maxf(Cfg.STICK_FULL * _k - dead * 0.6, 1.0), 0.0, 1.0)
		_vec = v * (lerpf(Cfg.STICK_MIN, 1.0, t) / d)
	else:
		_vec = Vector2.ZERO
	Pad.set_touch_stick(_vec, true)


## Forget every finger without waiting for it to lift (called by the Ui root around overlays).
func release_all() -> void:
	_drop_all()
	_epoch = Pad.epoch


func _drop_all() -> void:
	if _stick_id != -1:
		_end_stick()
	for b in _btns:
		if b.finger != -1:
			b.finger = -1
			Pad.release(b.id)
	_kind.clear()
	_held.clear()
	_wait_at.clear()


# --- frame -------------------------------------------------------------------------------------------

func tick(dt: float) -> void:
	_time += dt
	if _dirty_layout or (ui != null and not ui.size.is_equal_approx(_canvas)):
		_layout()
	if Pad.epoch != _epoch:
		release_all()                   # someone reset the Pad: these fingers are stale
	_watch_fingers()
	_sync_buttons()
	for b in _btns:
		var want := 1.0 if b.finger != -1 else 0.0
		b.press_k = move_toward(b.press_k, want, dt / (0.03 if want > b.press_k else 0.09))
		b.pop = maxf(0.0, b.pop - dt / 0.28)
		b.deny = maxf(0.0, b.deny - dt / 0.22)
		var now_ready := b.ready_now()
		if b.shown and now_ready and not b.was_ready:
			b.pop = 1.0
			if b != _dash:
				Sfx.play(&"ui_ready", 0.3, 1.2)
		b.was_ready = now_ready
	_tick_hint(dt)
	queue_redraw()


## Fingers that are no longer on the glass must not hold anything: a lift that was routed elsewhere
## (an overlay, the pause button), or a mouse button released outside the window.
func _watch_fingers() -> void:
	if _kind.is_empty():
		return
	var mouse_up := not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	for index: int in _kind.keys():
		if mouse_up and _emu.get(index, false):
			_fingers.erase(index)
		if not _fingers.has(index):
			_lift(index)
			_emu.erase(index)


func _sync_buttons() -> void:
	var p := G.player
	var alive := p != null and is_instance_valid(p)
	_set_btn(_dash, alive, DASH_LABEL, p.cd_dash if alive else null)
	var has_skill := alive and p.job != null and p.job.skill_label != ""
	_set_btn(_skill, has_skill, p.job.skill_label if has_skill else "", p.cd_skill if has_skill else null)
	var has_sub := alive and not p.sub_skill.is_empty()
	var sub_label: String = p.sub_skill.get("label", "") if has_sub else ""
	_set_btn(_sub, has_sub, sub_label, p.cd_sub if has_sub else null)


func _set_btn(b: Btn, shown: bool, label: String, cd: Cooldown) -> void:
	if b.label != label:
		b.label = label
		b.lines = _split(label)
	b.cd = cd
	if b.shown == shown:
		return
	b.shown = shown
	b.was_ready = true
	b.pop = 0.0
	if not shown and b.finger != -1:
		# its skill is gone under the finger: let go, and that finger does nothing more
		_kind[b.finger] = K_DEAD
		_held.erase(b.finger)
		b.finger = -1
		Pad.release(b.id)


## Short labels on one line, longer ones on two (at the space, else in the middle).
static func _split(label: String) -> PackedStringArray:
	var s := label.strip_edges()
	var n := s.length()
	if n <= 3:
		return PackedStringArray([s])
	var cut := s.find(" ")
	if cut > 0:
		return PackedStringArray([s.substr(0, cut), s.substr(cut + 1).strip_edges()])
	if n == 4:
		return PackedStringArray([s])
	return PackedStringArray([s.substr(0, (n + 1) / 2), s.substr((n + 1) / 2)])


func _tick_hint(dt: float) -> void:
	if not _hint_on:
		_hint_k = maxf(0.0, _hint_k - dt / 0.3)
		return
	var p := G.player
	if p != null and Pad.steering() and p.vel.length() > 40.0:
		_moved += dt
		if _moved >= 0.35:
			_hint_on = false
			if not G.args.has("hint"):
				Save.mark_hint(HINT_ID)


# --- drawing -----------------------------------------------------------------------------------------

func _draw() -> void:
	if _hint_k > 0.01:
		var strip := strip_rect()
		var size := int(round(22.0 * maxf(_k, 0.85)))
		var font := G.font_bold
		var y := strip.position.y - 22.0
		draw_string(font, Vector2(0.0, y), HINT, HORIZONTAL_ALIGNMENT_CENTER, _canvas.x, size, Pal.a(Pal.DARK, 0.6 * _hint_k))
	for b in _btns:
		if b.shown:
			_draw_btn(b)
	if _stick_id != -1:
		Ink.ring(self, _origin, Cfg.STICK_RIM * _k, 3.0, Pal.a(Pal.DARK, 0.22))
		Ink.disc(self, _thumb, 17.0 * _k, Pal.a(Pal.DARK, 0.26))


func _draw_btn(b: Btn) -> void:
	var lw := maxf(3.0, LINE * _k)
	var ready := b.ready_now()
	var pop_s := sin(b.pop * PI) * 0.09 if b.pop > 0.0 else 0.0     # one small swell, back to rest
	var r := b.r * (1.0 - 0.06 * b.press_k + pop_s)
	var c := b.c
	if b.deny > 0.0:
		c.x += sin(_time * 55.0) * 4.0 * _k * b.deny
	var fill := Pal.LIGHT.lerp(Pal.DARK, b.press_k)
	var ink := Pal.DARK.lerp(Pal.LIGHT, b.press_k)
	if b.pop > 0.0:
		var e := 1.0 - b.pop
		Ink.ring(self, c, b.r * (1.0 + 0.3 * (1.0 - (1.0 - e) * (1.0 - e))), maxf(1.0, lw * b.pop), Pal.a(Pal.DARK, 0.7 * b.pop))
	Ink.disc(self, c, r, fill)
	if not ready:
		# what is LEFT of the cooldown: a grey wedge that empties clockwise from twelve o'clock
		var a0 := -PI * 0.5 + TAU * (1.0 - b.cd.frac())
		Ink.sector(self, c, r - lw * 0.5, a0, PI * 1.5, Pal.a(ink, 0.18), 40)
	Ink.ring(self, c, r - lw * 0.5, lw, Pal.a(Pal.DARK, 1.0 if ready else 0.4), 1.0, 0.0, TAU, 48)
	if not ready:
		var secs := str(int(ceilf(b.cd.left())))
		_text(G.font_black, c, secs, int(round(r * 0.74)), Pal.a(ink, 0.9))
		return
	var n := b.lines.size()
	if n == 1:
		var len1 := b.lines[0].length()
		var k1 := 0.52 if len1 <= 2 else (0.43 if len1 == 3 else 0.35)
		_text(G.font_black, c, b.lines[0], int(round(r * k1)), ink)
	elif n >= 2:
		var size := int(round(r * 0.36))
		var gap := float(size) * 0.6
		_text(G.font_black, c + Vector2(0.0, -gap), b.lines[0], size, ink)
		_text(G.font_black, c + Vector2(0.0, gap), b.lines[1], size, ink)


## One line of text centred on `c` (both axes).
func _text(font: Font, c: Vector2, s: String, size: int, col: Color) -> void:
	if s == "" or size < 6:
		return
	var w := 400.0
	var base := c.y + (font.get_ascent(size) - font.get_descent(size)) * 0.5
	draw_string(font, Vector2(c.x - w * 0.5, base), s, HORIZONTAL_ALIGNMENT_CENTER, w, size, col)
