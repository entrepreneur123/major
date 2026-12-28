extends Control
## The controls, input AND drawing: a FLOATING STICK and at most two skill buttons. There is no
## joystick widget, no attack button and NO DODGE — the hero attacks by himself, and moving is his
## only defence, so the stick is the whole game under the thumb.
##
## STICK. A touch that goes down anywhere outside a button is the stick's origin; dragging gives the
## direction and the speed (tiny dead zone, full speed after Cfg.STICK_FULL px). Beyond Cfg.STICK_RIM
## the origin FOLLOWS the thumb, so turning round never needs more than one rim of travel. Lifting
## the thumb stops the hero. Nothing of it is fixed on the screen: while a thumb is down a thin ring
## (the UI's line weight) marks the origin and a small nub shows the stick's VALUE (centre = rest, on
## the ring = full speed), so it peeks out from under the thumb in the direction of travel. It is
## there on the frame of the touch, quiets down while it is held and fades when the thumb lifts.
##
## BUTTONS. Round, white, the UI's thin dark outline, and inside a PICTURE of what the skill does
## (src/ui/skill_icons.gd) — never a word. They FLOAT over the playfield, Cfg.CTRL_GAP above the
## bottom safe inset, inside the buttons' zone (Cfg.ctrl_zone):
##   one skill   → one button, dead centre (the one spot either thumb finds without looking)
##   two skills  → a centred pair: the job's skill on the right, the handed-down skill on the left
##                 (`mirrored` swaps them: setting / --mirror)
##   no skill    → NO button at all (the jobless hero): the whole screen is the stick.
##   Nothing is reserved for them — the hero may run underneath. The playfield only keeps what is
##   AUTHORED (formation posts, the hero's mark) above their zone (Cfg.FIELD / Cfg.pad_zone()), and a
##   button that has a body under it (the hero, an enemy) turns SEE-THROUGH for as long as it does:
##   its disc thins out, the outline and the picture stay. So nothing that matters is ever hidden.
## A press is sent on touch-DOWN (Pad buffers it); a stick finger sliding over a button presses nothing.
## A finger that went down on a button and is dragged PULL px steers from there on: the button sits where a
## thumb rests, and a hero who stands still under a swipe reads as broken controls. A thumb that lands a little beside a button
## still presses it (the nearest one) instead of starting a stick. A second finger can press a button
## while the first keeps steering.
## States (draw_button() draws them, and the sheet tool src/test/skill_sheet.gd shows them all):
##   ready        crisp: ink outline, the picture in ink with the job's colour on what moves.
##                The moment a cooldown ends the button pops once and a thin ring leaves it.
##   cooling      the picture in light grey, a flat grey wedge that is wiped away
##                clockwise from twelve as the skill comes back, the seconds left as one numeral.
##   pressed      squashed a little, the disc light grey.
##   unavailable  (the hero is down, or a cinematic has the controls) the picture in light grey, nothing else.
##   awakened     one more ring round the button, in the job's colour between two black lines.
##
## Robustness: every finger is tracked by its touch index. The pad always knows which fingers are
## physically on the glass (it watches every touch event, also the ones routed to an overlay), so:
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
##   button_rect(id)   box of one button (&"skill" | &"sub"), Rect2() when it is not shown (&"dash"
##                     always is: that button no longer exists)
##   set_mirrored(on)  swap the two slots and remember it
##   stick_latency()   frames between the last touch-down and the first frame the stick had a value

## What a new player is told, each once in an account and gone the moment he has done it.
const HINT := "누른 채 끌어서 이동 · 공격은 저절로"
const HINT_ID := "move"
const HINT_SKILL := "그림을 누르면 스킬"
const HINT_SKILL_ID := "skill"
const PULL := 24.0                      # px a finger that came down on a button is dragged until it steers
const SLOP := 18.0                      # px beyond its rim a touch still presses a button
const ICON_K := 0.74                    # half the picture's box / button radius
const NUM_K := 0.74                     # size of the seconds numeral / button radius
const SHOW_SECS := false       # the seconds left as a numeral over the picture: off — the wedge already says it, and
                               # the numeral hid the picture (a button is a picture, not text)
const RING_R := 70.0                    # radius of the stick's ring (just outside Cfg.STICK_RIM) ...
const LEASH := 8.0                      # px past full speed the thumb may go before the origin follows it
const NUB_R := 9.0                      # ... and of the nub that shows the stick's value
const RING_A := 0.5                     # the ring's ink on the frame of the touch ...
const RING_REST := 0.26                 # ... and once the thumb has been down for RING_SETTLE seconds (see-through: bodies pass under it)
const RING_SETTLE := 0.3
const RING_FADE := 0.12                 # seconds it takes to fade after the lift
const PRESS_SC := -0.07                 # scale offset of a held button (the squash)
const SPRING_K := 900.0                 # a released button springs back (about one small overshoot) ...
const SPRING_C := 30.0
const POP_V := 4.6                      # ... and the same spring gets this kick when a cooldown ends
const PULSE_T := 0.34                   # seconds the ring of a skill that has just come back takes to leave
const SLIDE := 10.0                     # 1/s: how fast a button glides to a new slot (a second skill arrived)
const COUNT_MIN := 4.0                  # cooldowns at least this long (s) show the seconds left
const INV_MIN := 0.07                   # seconds the pressed look stays at least (a tap can be one frame)
const SEE_FILL := 0.2                   # a button with a body under it: opacity of its disc ...
const SEE_ICON := 0.45                  # ... and of the fills of its picture (its lines and the outline stay whole)
const SEE_RATE := 9.0                   # how fast it thins out / fills in again (1/s)
const BODY_W := 26.0                    # a body's half width and height above its feet (world px) for that test
const BODY_H := 104.0
const GREY := 0.24                      # ink in the light grey of a cooling / unavailable button
const QUIET_NUM := 0.3                   # how much lighter still the picture is while a numeral stands on it
const SUB_ICON := {&"chain": &"sub_storm", &"ninja": &"sub_slash", &"pirate": &"sub_keg"}

const K_STICK := 0
const K_BTN := 1
const K_DEAD := 2                       # a finger that must do nothing until it lifts
const K_WAIT := 3                       # on the court while another finger has the stick


class Btn:
	var id: StringName = &""
	var slot: int = 0                   # -1 = the left of a pair, +1 = the right (before mirroring)
	var icon: StringName = &""          # the picture (SkillIcons id) and the colour that goes with it
	var src: StringName = &""           # ... and what it was chosen from (so it is chosen once)
	var tint: Color = Pal.DARK
	var awake: bool = false
	var shown: bool = false
	var c: Vector2 = Vector2.ZERO       # where it is drawn and pressed ...
	var home: Vector2 = Vector2.ZERO    # ... and its slot (it glides there when the row changes)
	var r: float = 60.0
	var hit_r: float = 60.0
	var finger: int = -1
	var cd: Cooldown = null
	var inv: float = 0.0                # seconds the pressed look still stays after the press
	var sc: float = 0.0                 # scale offset (0 = rest) and its speed: a spring
	var sv: float = 0.0
	var deny: float = 0.0               # 1 → 0 after a tap that cannot fire yet
	var pulse: float = 0.0              # 1 → 0 after the cooldown ended: the ring that leaves the button
	var num: int = -1                   # seconds shown while cooling, and their text (built when they change)
	var num_s: String = ""
	var was_ready: bool = true
	var see: float = 0.0                # 0 = solid, 1 = see-through (a body is under it)
	var covers: bool = false            # a body is under it this frame
	var fresh: bool = false             # shown since this frame: it takes its slot without a glide

	func ready_now() -> bool:
		return cd == null or cd.ready()


var ui: Ui = null
var _dirty_layout: bool = true
var mirrored: bool = false

var _btns: Array[Btn] = []
var _skill := Btn.new()
var _sub := Btn.new()
var _off: bool = false                  # the controls are unavailable (hero down, cinematic)
var _run_t: float = 0.0                 # G.t at the last tick (it only goes back when a new run starts)
var _dirty_slots: bool = false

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
var _hint_text: String = HINT
var _teach: bool = false                # he has not pressed a skill yet, ever
var _hint_k: float = 0.0
var _hint_y: float = 0.0
var _moved: float = 0.0
var _time: float = 0.0
var _stick_t: float = 0.0               # seconds the thumb has been down
var _stick_a: float = 0.0               # the indicator's opacity (1 while down, fades after the lift)
var _draw_origin: Vector2 = Vector2.ZERO
var _draw_vec: Vector2 = Vector2.ZERO
var _redraw: bool = true
var _down_frame: int = -1               # frame of the last stick touch-down ...
var _lat: int = -1                      # ... and frames from it to the first stick value (see stick_latency)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = Ink.mat()
	_skill.id = &"skill"
	_skill.slot = 1
	_sub.id = &"sub"
	_sub.slot = -1
	_btns = [_sub, _skill]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_epoch = Pad.epoch
	_hint_on = not G.bot and (G.args.has("hint") or not Save.hint_seen(HINT_ID))
	_teach = not G.bot and not Save.hint_seen(HINT_SKILL_ID)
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


## Frames from the last stick touch-down to the first frame the stick carried a value (-1: never).
## 0 = the touch and the value are the same frame. (Measured with --tap-log / the uidrive probe.)
func stick_latency() -> int:
	return _lat


func _layout() -> void:
	_dirty_layout = false
	var sz := _canvas_size()
	var changed := _canvas != Vector2.ZERO and not sz.is_equal_approx(_canvas)
	_canvas = sz
	_k = ui.ctrl_scale if ui != null else 1.0
	mirrored = _read_mirrored()
	_place(true)
	_redraw = true
	if changed:
		# rotation / resize: nothing is where the fingers think it is
		Pad.reset()
		release_all()


## Slots: one button sits dead centre, two are a centred pair. `snap` = no glide.
func _place(snap: bool) -> void:
	var n := 0
	for b in _btns:
		if b.shown:
			n += 1
	var cx := _canvas.x * 0.5
	var r := Cfg.BTN_R * _k
	var cy := _canvas.y - _inset_bottom() - Cfg.CTRL_GAP - r
	var side := -1.0 if mirrored else 1.0
	for b in _btns:
		b.r = r
		var dx := side * float(b.slot) * Cfg.BTN_PITCH * _k * 0.5 if n >= 2 else 0.0
		b.home = Vector2(cx + dx, cy)
		if snap or not b.shown or b.fresh:
			b.c = b.home                # (a button that has just appeared is simply there)
			b.fresh = false
		# touch target: the disc plus a margin for a thumb that lands beside it (where two targets
		# overlap the nearer button wins, see _btn_at). Everything else on the screen is the stick's.
		b.hit_r = maxf(b.r + SLOP * _k, Cfg.BTN_MIN_HIT * 0.5)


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
		_wait_at[index] = pos
		if _teach:
			_teach = false
			Save.mark_hint(HINT_SKILL_ID)
			if _hint_text == HINT_SKILL:
				_hint_on = false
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
	if kind == K_BTN:
		# The thumb rests where the button is, and it was put down to run: the skill went off on the touch, and from here on
		# this finger steers — from where it came down, so nothing of the swipe is lost.
		if _stick_id != -1:
			_wait_at[index] = pos       # (another finger steers: how far this one has slid by then does not count once the stick is free)
			return
		var at: Vector2 = _wait_at.get(index, pos)
		if pos.distance_to(at) > PULL * _k:
			_lift(index)
			_born_btn.erase(index)
			_begin_stick(index, at)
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
	elif _moving:
		_wait_at[index] = pos           # (as above: what it slides while another finger steers does not count)
	else:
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
	_stick_t = 0.0
	_stick_a = 1.0                      # the ring is there on this very frame
	_draw_origin = pos
	_draw_vec = Vector2.ZERO
	_down_frame = G.frame
	_redraw = true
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


## Thumb offset → stick vector.
##   dead zone   Cfg.STICK_DEAD px round the origin do nothing (0.6 x of it once moving: no flicker)
##   curve       from Cfg.STICK_MIN just outside it to 1 at Cfg.STICK_FULL px, eased OUT (most of the
##               speed comes in the first half of the travel: a short swipe already runs)
##   radius      the origin never lets the thumb get further away than the leash below: past it the
##               origin FOLLOWS, so the stick's direction is always the thumb's last few tens of px
##               and a reversal starts after one leash of travel wherever the thumb has wandered.
func _apply_stick() -> void:
	var v := _thumb - _origin
	var d := v.length()
	var rim := minf(Cfg.STICK_RIM, Cfg.STICK_FULL + LEASH) * _k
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
		t = 1.0 - (1.0 - t) * (1.0 - t)
		_vec = v * (lerpf(Cfg.STICK_MIN, 1.0, t) / d)
		if _down_frame >= 0:
			_lat = G.frame - _down_frame
			_down_frame = -1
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
	if G.t < _run_t:
		# The run clock went back: a NEW RUN. A cooldown the last run left running did not "come back":
		# no pop, no ring and no sound on the first frame of the new one.
		for b in _btns:
			b.was_ready = true
			b.pulse = 0.0
	_run_t = G.t
	_watch_fingers()
	_sync_buttons()
	_tick_see(dt)
	var sdt := minf(dt, 1.0 / 30.0)     # (the spring must survive a long frame)
	for b in _btns:
		if not b.shown:
			continue
		if b.c != b.home:
			b.c = b.c.lerp(b.home, minf(1.0, SLIDE * dt)) if b.c.distance_squared_to(b.home) > 0.25 else b.home
			_redraw = true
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
		if b.pulse > 0.0:
			b.pulse = maxf(0.0, b.pulse - dt / PULSE_T)
			_redraw = true
		var now_ready := b.ready_now()
		if not now_ready:
			_redraw = true                  # the wipe moves
		if now_ready and not b.was_ready:
			if not held:
				b.sv += POP_V
			b.pulse = 1.0
			Sfx.play(&"ui_ready", 0.3, 1.2)
			_redraw = true
		b.was_ready = now_ready
	# the stick's mark: whole on the frame of the touch, quieter while held, gone soon after the lift
	if _stick_id != -1:
		_stick_t += dt
		_stick_a = 1.0
		_draw_origin = _origin
		_draw_vec = _vec
		_redraw = true
	elif _stick_a > 0.0:
		_stick_a = maxf(0.0, _stick_a - dt / RING_FADE)
		_draw_vec = _draw_vec.move_toward(Vector2.ZERO, dt * 14.0)
		_redraw = true
	_tick_hint(dt)
	if _redraw or Brush.missed:                # (it only ticks while no page is open: it takes the word from none)
		_redraw = false
		Brush.missed = false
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
	var off := alive and (p.dead or p.input_locked)
	if off != _off:
		_off = off
		_redraw = true
	# the job's skill: its picture, or the awakened one once the job has awakened
	var has_skill := alive and p.job != null and p.job.skill_label != ""
	if has_skill:
		var woke: bool = p.job.awakened
		if _skill.src != p.job.skill_icon or _skill.awake != woke or _skill.icon == &"":
			_skill.src = p.job.skill_icon
			_skill.awake = woke
			_skill.icon = SkillIcons.awake_of(_skill.src) if woke else _skill.src
			if not SkillIcons.has(_skill.icon):
				_skill.icon = &"generic"
			_skill.tint = SkillIcons.accent(_skill.icon)
			_redraw = true
	_set_btn(_skill, has_skill, p.cd_skill if has_skill else null)
	# the skill handed down by the sub-job: the picture it names, else the one of the job it came from
	var has_sub := alive and not p.sub_skill.is_empty()
	if has_sub:
		var want: StringName = p.sub_skill.get("icon", &"")
		if want == &"" and p.sub_job != null:
			want = SUB_ICON.get(p.sub_job.id, &"generic")
		if _sub.src != want or _sub.icon == &"":
			_sub.src = want
			_sub.icon = want if SkillIcons.has(want) else &"generic"
			_sub.tint = SkillIcons.accent(_sub.icon)
			_redraw = true
	_set_btn(_sub, has_sub, p.cd_sub if has_sub else null)
	if _dirty_slots:
		_dirty_slots = false
		_place(false)                   # one button ↔ a pair: the row is centred again (it glides)


func _set_btn(b: Btn, shown: bool, cd: Cooldown) -> void:
	if b.cd != cd:
		b.cd = cd
		b.was_ready = true              # another hero's cooldown (a new run): nothing "came back"
		b.pulse = 0.0
	if b.shown == shown:
		return
	b.shown = shown
	b.was_ready = true
	b.sc = 0.0
	b.sv = 0.0
	b.inv = 0.0
	b.pulse = 0.0
	b.fresh = shown
	if not shown:
		b.icon = &""
		b.src = &""
	_dirty_slots = true
	_redraw = true
	if not shown and b.finger != -1:
		# its skill is gone under the finger: let go, and that finger does nothing more
		_kind[b.finger] = K_DEAD
		_held.erase(b.finger)
		b.finger = -1
		Pad.release(b.id)


func _tick_hint(dt: float) -> void:
	if not _hint_on:
		if _hint_k > 0.0:
			_hint_k = maxf(0.0, _hint_k - dt / 0.3)
			_redraw = true
		elif _teach and _skill.shown and _skill.ready_now() and not _off and G.dir != null and G.dir.phase == Director.Phase.FIGHT:
			_hint_text = HINT_SKILL
			_hint_on = true
			_hint_k = 1.0
			_redraw = true
		return
	# one quiet line just above the buttons (the same place on every screen)
	var y := strip_rect().position.y - 34.0
	if absf(y - _hint_y) > 0.5:
		_hint_y = y
		_redraw = true
	if _hint_text == HINT_SKILL:
		if not _skill.shown:
			_hint_on = false             # (another round, another button: it is said again when there is one)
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
		var fs := int(round(22.0 * maxf(_k, 0.85)))
		draw_string(G.font_bold, Vector2(0.0, _hint_y), _hint_text, HORIZONTAL_ALIGNMENT_CENTER, _canvas.x, fs, Pal.a(Pal.DARK, 0.5 * _hint_k))
	var lw := maxf(2.0, UiKit.LINE * _k)
	for b in _btns:
		if not b.shown:
			continue
		var c := b.c
		if b.deny > 0.0:
			c.x += sin(_time * 55.0) * 4.0 * _k * b.deny
		var cooling := not b.ready_now()
		var secs := ""
		if cooling and b.cd.total >= COUNT_MIN:
			var n := int(ceilf(b.cd.left()))
			if n != b.num:
				b.num = n
				b.num_s = str(n)
			secs = b.num_s
		draw_button(self, c, b.r, lw, b.icon, b.tint, b.awake, b.cd.frac() if cooling else 0.0, secs,
			b.finger != -1 or b.inv > 0.0, _off, b.sc, b.see, b.pulse)
	if _stick_a > 0.004:
		draw_stick(self, _draw_origin, _draw_vec, _k, _stick_a * lerpf(RING_A, RING_REST, clampf(_stick_t / RING_SETTLE, 0.0, 1.0)))


## A circle by brush, drawn round once: `ro` = its outer edge, `w` = how wide the stroke is laid (about half of it is
## ink), `hand` = which of its drawings, `past` = how far it runs over its own start (0 for a see-through one).
static func _hoop(ci: CanvasItem, c: Vector2, ro: float, w: float, hand: int, col: Color, past: float = 0.22) -> void:
	var a := -2.2 + 1.9 * float(hand)
	Brush.arc(ci, Brush.art(&"base", &"rim"), hand % 3, 0, c, ro - w * 0.5, a, a + TAU + past, w, col, 1.0, Brush.FLAT, 1.0, 9.0)


## The stick's mark: a thin ring round the origin (the UI's line weight) and a nub for the value.
static func draw_stick(ci: CanvasItem, origin: Vector2, vec: Vector2, k: float, alpha: float) -> void:
	var lw := maxf(2.0, UiKit.LINE * k)
	var rr := RING_R * k
	_hoop(ci, origin, rr + lw * 0.8, lw * 2.6, 1, Pal.a(Pal.DARK, alpha), 0.05)
	Ink.disc(ci, origin + vec * (rr - (NUB_R + 7.0) * k), NUB_R * k, Pal.a(Pal.DARK, minf(1.0, alpha * 1.6)))


## ONE skill button in one state (the pad draws its buttons with it; the sheet tool every state).
##   c, r      centre and rest radius, canvas px          lw   outline weight (UiKit.LINE x control scale)
##   icon      SkillIcons id                              tint the job's colour
##   awake     the job has awakened: one more ring, in the job's colour between two black lines
##   cd        0 = ready .. 1 = just cast (the share of the cooldown that is left)
##   secs      the seconds left as text ("" = no numeral)
##   pressed   held, or tapped a moment ago               off  unavailable: the picture in light grey
##   sc        scale offset (the press squash, the ready pop)
##   see       0 = solid .. 1 = see-through (a body stands under it)
##   pulse     1 → 0: the ring that leaves a button whose skill has just come back
static func draw_button(ci: CanvasItem, c: Vector2, r0: float, lw: float, icon: StringName, tint: Color, awake: bool,
		cd: float, secs: String, pressed: bool, off: bool, sc: float = 0.0, see: float = 0.0, pulse: float = 0.0) -> void:
	var r := r0 * (1.0 + sc)
	var cooling := cd > 0.0
	var grey := Pal.LIGHT.lerp(Pal.DARK, GREY)
	var quiet := cooling or off
	var body := 1.0 if pressed else lerpf(1.0, SEE_FILL, see)
	var mark := 1.0 if pressed else lerpf(1.0, SEE_ICON, see)
	var hand := String(icon).length()                  # (two buttons side by side: two different circles)
	# the ring that leaves it when the skill is back
	if pulse > 0.0 and not quiet:
		var u := 1.0 - pulse
		_hoop(ci, c, r0 * (1.06 + 0.32 * (1.0 - (1.0 - u) * (1.0 - u))), lw * 4.4 * pulse, int(u * 6.0), Pal.DARK, 0.0)      # (it thins out; faded, black is grey)
	# awakened: the job's ring, outside the outline
	if awake:
		_hoop(ci, c, r + lw * 5.0, lw * 2.0, hand + 1, Pal.DARK)
		_hoop(ci, c, r + lw * 2.9, lw * 2.9, hand + 1, Pal.tint(tint, 0.4) if quiet else tint)
	Ink.disc(ci, c, r - 1.0, Pal.a(Pal.TRACK if pressed and not quiet else Pal.LIGHT, body))
	if cooling and not off:
		# what is still to wait: a flat wedge, wiped away clockwise from twelve
		Ink.pie(ci, c, r - lw * 0.5, -PI * 0.5 + TAU * (1.0 - cd), PI * 1.5, Pal.a(Pal.TRACK, body), maxi(3, int(ceilf(40.0 * cd))))
	_hoop(ci, c, r + lw * 0.3, lw * 3.0, hand + (3 if pressed else 0), Pal.DARK)
	var half := r * ICON_K
	var box := Rect2(c.x - half, c.y - half, half * 2.0, half * 2.0)
	# The picture's ink is always OPAQUE: strokes that cross (the middle of a cut, the links of a chain)
	# would show as darker dots under a see-through ink. A quieter picture is a LIGHTER ink, and over a
	# body only its fills thin out.
	var num := SHOW_SECS and secs != "" and cooling and not off
	SkillIcons.draw(ci, icon, box, (grey.lerp(Pal.LIGHT, QUIET_NUM) if num else grey) if quiet else tint, mark, quiet)
	if num:
		var fs := int(round(r0 * NUM_K))
		var font := G.font_black
		var base := c.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5
		ci.draw_string_outline(font, Vector2(c.x - 200.0, base), secs, HORIZONTAL_ALIGNMENT_CENTER, 400.0, fs, maxi(4, int(lw * 2.0)), Pal.LIGHT)
		ci.draw_string(font, Vector2(c.x - 200.0, base), secs, HORIZONTAL_ALIGNMENT_CENTER, 400.0, fs, Pal.DARK)
