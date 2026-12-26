extends Control
## The controls, input AND drawing: a FLOATING STICK and up to three skill buttons. There is no
## joystick widget and no attack button — the hero attacks by himself.
##
## STICK. A touch that goes down anywhere outside a button is the stick's origin; dragging gives the
## direction and the speed (tiny dead zone, full speed after Cfg.STICK_FULL px). Beyond Cfg.STICK_RIM
## the origin FOLLOWS the thumb, so turning round never needs more than one rim of travel. Lifting
## the thumb stops the hero. Drawn only while touching: a thin ring around the origin — wider than the
## thumb that covers its middle — and a knob that shows the stick's VALUE (centre = rest, at the ring =
## full speed), so it peeks out from under the thumb in the direction of travel.
##
## BUTTONS. They FLOAT over the playfield: one row, Cfg.CTRL_GAP above the bottom safe inset, centred, in
## fixed slots that never move during a run:   [ 부 ]  [ 회피 ]  [ 스킬 ]
##   Nothing is reserved for them — the hero may run underneath. The playfield only keeps what is
##   AUTHORED (formation posts, the hero's mark) above their zone (Cfg.FIELD / Cfg.pad_zone()), and a
##   button that has a body under it (the hero, an enemy) turns SEE-THROUGH for as long as it does:
##   its disc thins out, the outline and the label stay. So nothing that matters is ever hidden.
##   회피 (dash) sits dead centre: it is the reflex button, the middle of the bottom edge is the one
##   spot either thumb finds without looking, and it is the only button that always exists.
##   스킬 (job.skill_label) is the next slot on the right, 부 (the sub-job's legacy skill) the one on the
##   left. A button whose skill does not exist is not drawn and its slot belongs to the stick again.
##   `mirrored` swaps the two side slots (setting / --mirror).
## A press is sent on touch-DOWN (Pad buffers it); a stick finger sliding over a button presses nothing
## and a finger that went down on a button never steers. A thumb that lands a little beside a button
## still presses it (the nearest one; the dash is the most forgiving) instead of starting a stick.
## Look: a white disc with a black outline and its label. Pressed = filled black. Cooling = the outline
## draws itself round again clockwise; inside, the seconds left in grey (a cooldown too short to count,
## like the dash's, just keeps its label in grey). Ready = one small bounce. Nothing else is drawn.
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
##   strip_rect()      the buttons' zone in canvas px (Cfg.ctrl_zone(scale) above the bottom inset)
##   buttons_rect()    box around the buttons that are shown right now (Rect2() if none)
##   button_rect(id)   box of one button (&"dash" | &"skill" | &"sub"), Rect2() when it is not shown
##   set_mirrored(on)  swap the side slots and remember it

const DASH_LABEL := "회피"
const HINT := "화면을 누른 채 끌어서 이동"
const HINT_ID := "move"
const LINE := 4.0                       # outline width of a button (logical px at scale 1)
const LABEL_K := 0.45                   # label size / button radius: ONE type size for every label of a button size
const SLOP_DASH := 26.0                 # px beyond its rim a touch still presses the dash (the reflex button) ...
const SLOP := 18.0                      # ... and the skill buttons
const STICK_R := 84.0                   # radius of the drawn ring
const KNOB_R := 22.0
const PRESS_SC := -0.06                 # scale offset of a held button
const SPRING_K := 900.0                 # a released button springs back (about one small overshoot) ...
const SPRING_C := 30.0
const POP_V := 4.2                      # ... and the same spring gets this kick when a cooldown ends
const COUNT_MIN := 4.0                  # cooldowns at least this long (s) show the seconds left
const INV_MIN := 0.07                   # seconds the pressed look stays at least (a tap can be one frame)
const SEE_FILL := 0.2                   # a button with a body under it: opacity of its disc ...
const SEE_LABEL := 0.6                  # ... and of its label (the outline stays whole)
const SEE_RATE := 9.0                   # how fast it thins out / fills in again (1/s)
const BODY_W := 26.0                    # a body's half width and height above its feet (world px) for that test
const BODY_H := 104.0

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
	var inv: float = 0.0                # seconds the pressed look still stays after the press
	var sc: float = 0.0                 # scale offset (0 = rest) and its speed: a spring
	var sv: float = 0.0
	var deny: float = 0.0               # 1 → 0 after a tap that cannot fire yet
	var num: int = -1                   # seconds shown while cooling, and their text (built when they change)
	var num_s: String = ""
	var was_ready: bool = true
	var see: float = 0.0                # 0 = solid, 1 = see-through (a body is under it)
	var covers: bool = false            # a body is under it this frame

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
var _hint_y: float = 0.0
var _moved: float = 0.0
var _time: float = 0.0
var _stick_in: float = 0.0              # 0 → 1 as the ring opens under a new touch
var _stick_a: float = 0.0               # ring opacity (fades after the lift)
var _draw_origin: Vector2 = Vector2.ZERO
var _draw_vec: Vector2 = Vector2.ZERO
var _redraw: bool = true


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
	var h := Cfg.ctrl_zone(ui.ctrl_scale if ui != null else 1.0)
	return Rect2(0.0, sz.y - _inset_bottom() - h, sz.x, h)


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
	var cx := sz.x * 0.5
	var cy := sz.y - _inset_bottom() - Cfg.CTRL_GAP - Cfg.BTN_R * _k
	var side := -1.0 if mirrored else 1.0
	for b in _btns:
		b.r = (Cfg.BTN_R if b != _sub else Cfg.BTN_R_SUB) * _k
		# equal gaps between the rims: a smaller button sits a little closer
		var pitch := (Cfg.BTN_PITCH - (Cfg.BTN_R * _k - b.r) / maxf(_k, 0.01)) * _k
		b.c = Vector2(cx + side * float(b.slot) * pitch, cy)
		# touch target: the disc plus a margin for a thumb that lands beside it (where two targets
		# overlap the nearer button wins, see _btn_at). Everything else on the screen is the stick's.
		b.hit_r = maxf(b.r + (SLOP_DASH if b == _dash else SLOP) * _k, Cfg.BTN_MIN_HIT * 0.5)
	_redraw = true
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
		b.inv = INV_MIN
		b.sc = PRESS_SC
		b.sv = 0.0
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
	_stick_in = 0.0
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
	_tick_see(dt)
	var sdt := minf(dt, 1.0 / 30.0)     # (the spring must survive a long frame)
	for b in _btns:
		if not b.shown:
			continue
		var held := b.finger != -1
		if b.inv > 0.0:
			b.inv = maxf(0.0, b.inv - dt)
			_redraw = true
		if held:
			b.sc = PRESS_SC
			b.sv = 0.0
		elif b.sc != 0.0 or b.sv != 0.0:
			b.sv += (-SPRING_K * b.sc - SPRING_C * b.sv) * sdt
			b.sc += b.sv * sdt
			if absf(b.sc) < 0.001 and absf(b.sv) < 0.02:
				b.sc = 0.0
				b.sv = 0.0
			_redraw = true
		if b.deny > 0.0:
			b.deny = maxf(0.0, b.deny - dt / 0.22)
			_redraw = true
		var now_ready := b.ready_now()
		if not now_ready:
			_redraw = true                  # the cooldown arc moves
		if now_ready and not b.was_ready:
			if not held:
				b.sv += POP_V
			if b != _dash:
				Sfx.play(&"ui_ready", 0.3, 1.2)
			_redraw = true
		b.was_ready = now_ready
	# the ring: opens under a new touch, closes after the lift while the knob falls back to the middle
	if _stick_id != -1:
		_stick_in = minf(1.0, _stick_in + dt / 0.09)
		_stick_a = 1.0
		_draw_origin = _origin
		_draw_vec = _vec
		_redraw = true
	elif _stick_a > 0.0:
		_stick_a = maxf(0.0, _stick_a - dt / 0.10)
		_draw_vec = _draw_vec.move_toward(Vector2.ZERO, dt * 14.0)
		_redraw = true
	_tick_hint(dt)
	if _redraw:
		_redraw = false
		queue_redraw()


## Fingers that are no longer on the glass must not hold anything: a lift that was routed elsewhere
## (an overlay, the pause button), or a mouse button released outside the window.
func _watch_fingers() -> void:
	if _kind.is_empty():
		return
	var mouse_up := not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	while true:                         # (nothing is built to find them: this runs every frame)
		var stale := -1
		for index: int in _kind:
			if not _fingers.has(index) or (mouse_up and _emu.get(index, false)):
				stale = index
				break
		if stale == -1:
			break
		_fingers.erase(stale)
		_lift(stale)                    # (takes it out of _kind: the loop ends)
		_emu.erase(stale)
		_redraw = true


## A button with a body under it thins out so the body stays readable (see the header). The test is
## on the canvas with the camera at rest: a body's box (its feet point, BODY_H up, BODY_W to each
## side) against the button's disc.
func _tick_see(dt: float) -> void:
	var top := INF
	for b in _btns:
		b.covers = false
		if b.shown:
			top = minf(top, b.c.y - b.r)
	var w := G.world
	if top != INF and w != null and is_instance_valid(w):
		var floor_y := Cfg.to_world(Vector2(0.0, top)).y      # feet above this line cannot reach a button
		var p := w.player
		if p != null and not p.dead and p.position.y > floor_y:
			_mark_covers(p.position)
		for e in w.enemies:
			if not e.dead and e.position.y > floor_y:
				_mark_covers(e.position)
	for b in _btns:
		var want := 1.0 if (b.covers and b.shown) else 0.0
		if absf(want - b.see) > 0.001:
			b.see = move_toward(b.see, want, SEE_RATE * dt)
			_redraw = true


## Flags every shown button that covers a body standing at world point `feet`.
func _mark_covers(feet: Vector2) -> void:
	var c := Cfg.to_canvas(feet)
	var hw := BODY_W * Cfg.ZOOM
	var hh := BODY_H * Cfg.ZOOM
	for b in _btns:
		if not b.shown or b.covers:
			continue
		# nearest point of the body's box to the button's centre
		var near := Vector2(clampf(b.c.x, c.x - hw, c.x + hw), clampf(b.c.y, c.y - hh, c.y + 6.0))
		if near.distance_squared_to(b.c) < b.r * b.r:
			b.covers = true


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
		_redraw = true
	b.cd = cd
	if b.shown == shown:
		return
	b.shown = shown
	b.was_ready = true
	b.sc = 0.0
	b.sv = 0.0
	b.inv = 0.0
	_redraw = true
	if not shown and b.finger != -1:
		# its skill is gone under the finger: let go, and that finger does nothing more
		_kind[b.finger] = K_DEAD
		_held.erase(b.finger)
		b.finger = -1
		Pad.release(b.id)


## Up to three characters on one line, longer labels on two (at the space, else in the middle), so
## every label can be set in the same size.
static func _split(label: String) -> PackedStringArray:
	var s := label.strip_edges()
	var n := s.length()
	if n <= 3:
		return PackedStringArray([s])
	var cut := s.find(" ")
	if cut > 0:
		return PackedStringArray([s.substr(0, cut), s.substr(cut + 1).strip_edges()])
	return PackedStringArray([s.substr(0, (n + 1) / 2), s.substr((n + 1) / 2)])


func _tick_hint(dt: float) -> void:
	if not _hint_on:
		if _hint_k > 0.0:
			_hint_k = maxf(0.0, _hint_k - dt / 0.3)
			_redraw = true
		return
	# one quiet line just above the buttons (the same place on every screen)
	var y := strip_rect().position.y - 34.0
	if absf(y - _hint_y) > 0.5:
		_hint_y = y
		_redraw = true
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
		var fs := int(round(22.0 * maxf(_k, 0.85)))
		draw_string(G.font_bold, Vector2(0.0, _hint_y), HINT, HORIZONTAL_ALIGNMENT_CENTER, _canvas.x, fs, Pal.a(Pal.DARK, 0.5 * _hint_k))
	for b in _btns:
		if b.shown:
			_draw_btn(b)
	if _stick_a > 0.004:
		var open := 1.0 - (1.0 - _stick_in) * (1.0 - _stick_in)
		var rr := STICK_R * _k * lerpf(0.8, 1.0, open) * lerpf(0.94, 1.0, _stick_a)
		Ink.ring(self, _draw_origin, rr, maxf(2.0, 3.0 * _k), Pal.a(Pal.DARK, 0.22 * _stick_a), 1.0, 0.0, TAU, 48)
		Ink.disc(self, _draw_origin + _draw_vec * (rr - (KNOB_R + 8.0) * _k), KNOB_R * _k, Pal.a(Pal.DARK, 0.26 * _stick_a))


func _draw_btn(b: Btn) -> void:
	var lw := maxf(3.0, LINE * _k)
	var can := b.ready_now()
	var inv := b.finger != -1 or b.inv > 0.0
	var r := b.r * (1.0 + b.sc)
	var c := b.c
	if b.deny > 0.0:
		c.x += sin(_time * 55.0) * 4.0 * _k * b.deny
	var fill := Pal.DARK if inv else Pal.LIGHT
	var ink := Pal.LIGHT if inv else Pal.DARK
	if b.see > 0.0 and not inv:
		fill = Pal.a(fill, lerpf(1.0, SEE_FILL, b.see))
		ink = Pal.a(ink, lerpf(1.0, SEE_LABEL, b.see))
	Ink.disc(self, c, r, fill)
	var rim := r - lw * 0.5
	if can or inv:
		Ink.ring(self, c, rim, lw, Pal.DARK, 1.0, 0.0, TAU, 48)
	else:
		# cooling: a faint track, and the outline drawing itself round again clockwise from twelve
		Ink.ring(self, c, rim, lw, Pal.a(Pal.DARK, 0.16), 1.0, 0.0, TAU, 48)
		var done := 1.0 - b.cd.frac()
		if done > 0.004:
			Ink.ring(self, c, rim, lw, Pal.DARK, 1.0, -PI * 0.5, -PI * 0.5 + TAU * done, maxi(4, int(ceilf(48.0 * done))))
	var fs := int(round(b.r * LABEL_K))
	if not can:
		ink = Pal.a(ink, 0.9 if inv else 0.4)
		if b.cd.total >= COUNT_MIN:
			var n := int(ceilf(b.cd.left()))
			if n != b.num:
				b.num = n
				b.num_s = str(n)
			_text(G.font_black, c, b.num_s, fs, ink)
			return
	if b.lines.size() == 1:
		_text(G.font_black, c, b.lines[0], fs, ink)
	elif b.lines.size() >= 2:
		var gap := float(fs) * 0.56
		_text(G.font_black, c + Vector2(0.0, -gap), b.lines[0], fs, ink)
		_text(G.font_black, c + Vector2(0.0, gap), b.lines[1], fs, ink)


## One line of text centred on `c` (both axes).
func _text(font: Font, c: Vector2, s: String, fs: int, col: Color) -> void:
	if s == "" or fs < 6:
		return
	var w := 400.0
	var base := c.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5
	draw_string(font, Vector2(c.x - w * 0.5, base), s, HORIZONTAL_ALIGNMENT_CENTER, w, fs, col)
