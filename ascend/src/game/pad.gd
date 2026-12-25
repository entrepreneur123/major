extends Node
## Autoload "Pad": the one input surface gameplay reads. The touch pad (src/ui/touch_pad.gd), the
## keyboard and the test bot all write into it; the Player only ever reads it.
##
## ONE THUMB. There is no attack button: the hero attacks by himself. The thumb steers with a
## floating stick and LEAVES it to tap a button, so at the moment of a tap the stick is zero. That is
## why Pad remembers the last direction the stick was pushed (`recent_dir`) and why presses are buffered.
##
##   Pad.stick                 movement vector, length 0..1 (assigning it also feeds `recent_dir`)
##   Pad.steering()            is the thumb really pushing the stick right now?
##   Pad.recent_dir(sec)       unit vector of the last push made within `sec` seconds, else ZERO
##   Pad.press_dir(name)       where the stick was pushed (or had just been pushed) when `name` was last
##                             pressed, else ZERO — the direction a buffered tap was MEANT for, however
##                             much later the action comes out
##   Pad.press(name) / release(name)     buttons: &"skill", &"sub", &"dash", &"pause" (+ &"attack", dev only)
##   Pad.down(name)            is the button held?
##   Pad.take(name, buf, hold) consume a press made within the last `buf` seconds — or, with `hold` > 0,
##                             a press that is still held and not older than `hold` seconds (input buffering)
##   Pad.peek(name, buf, hold) same without consuming
##   Pad.reset()               let go of everything (overlays, focus loss, rotation). `epoch` counts resets:
##                             the touch pad drops its fingers whenever it changes. A key that is still
##                             held stays "seen": it presses again only after it was let go.
## Buffered presses age with the WORLD, not the wall clock: hitstop and slow motion do not use them
## up (by at most BUFFER_STRETCH seconds per press), so a tap that lands during an impact freeze or a
## slow-motion beat is never lost. A DASH press also cuts the freeze short. The direction memory is
## real time (it models the thumb's trip from the stick to a button) and is captured at the press.

const STEER := 0.25                 # stick length from which the thumb counts as steering
const MEMO_MIN := 0.35              # stick length from which a push is remembered as a direction
const FREEZE_KEEP := 0.016          # a dash press leaves at most this much of a running hitstop (the frame
                                    # of the press: the dash is out on the next one)
const FREEZE_MAX := 0.32            # longer freezes are cinematic: a dash press does not touch them
const BUFFER_STRETCH := 0.6         # most real time a freeze / slow motion can keep one press alive
const PRESS_DIR_LIFE := 1.5         # a press's direction is only good for the action that press starts

var stick: Vector2 = Vector2.ZERO:
	set(v):
		stick = v
		if v.length_squared() >= MEMO_MIN * MEMO_MIN:
			_move_dir = v.normalized()
			_move_at = G.rt
var touch_stick: Vector2 = Vector2.ZERO
var touch_active: bool = false
var bot_stick: Vector2 = Vector2.ZERO
var keyboard_enabled: bool = true
var epoch: int = 0

var _down: Dictionary = {}
var _pressed_at: Dictionary = {}
var _stretched: Dictionary = {}     # name -> real seconds its press was already kept alive
var _press_dir: Dictionary = {}     # name -> direction memory captured at the press
var _press_rt: Dictionary = {}      # name -> real time of that press (take() does not clear it)
var _keys_prev: Dictionary = {}
var _move_dir: Vector2 = Vector2.ZERO
var _move_at: float = -99.0
var _last_rt: float = 0.0
var _last_t: float = 0.0

const KEYS := {
	&"attack": [KEY_J, KEY_SPACE, KEY_Z],
	&"skill": [KEY_K, KEY_X],
	&"sub": [KEY_L, KEY_C],
	&"dash": [KEY_SHIFT, KEY_I, KEY_V],
	&"pause": [KEY_ESCAPE, KEY_P],
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100       # before the world reads input


func press(name: StringName) -> void:
	_down[name] = true
	_pressed_at[name] = G.rt
	_stretched[name] = 0.0
	_press_dir[name] = stick.normalized() if steering() else recent_dir()
	_press_rt[name] = G.rt
	if name == &"dash":
		_cut_freeze()


## The dash is a reflex. A hit's freeze frames (hitstop) exist for weight, never to make the player
## wait: a dash that could come out right now ends the freeze after FREEZE_KEEP seconds at the latest.
## (Long cinematic freezes — boss kill, awakening — are left alone.)
func _cut_freeze() -> void:
	var w := G.world
	if w == null or w.paused or w.hitstop <= FREEZE_KEEP or w.hitstop > FREEZE_MAX:
		return
	var p := G.player
	if p != null and not p.dead and not p.input_locked and p.cd_dash.ready():
		w.hitstop = FREEZE_KEEP


func release(name: StringName) -> void:
	_down[name] = false


func down(name: StringName) -> bool:
	return _down.get(name, false)


func peek(name: StringName, buffer: float = Cfg.INPUT_BUFFER, hold: float = 0.0) -> bool:
	var age := G.rt - float(_pressed_at.get(name, -99.0))
	if age <= buffer:
		return true
	return hold > 0.0 and age <= hold and bool(_down.get(name, false))


func take(name: StringName, buffer: float = Cfg.INPUT_BUFFER, hold: float = 0.0) -> bool:
	if peek(name, buffer, hold):
		_pressed_at[name] = -99.0
		return true
	return false


func set_touch_stick(v: Vector2, active: bool) -> void:
	touch_stick = v.limit_length(1.0) if active else Vector2.ZERO
	touch_active = active
	if not G.bot:
		stick = touch_stick       # same frame: the world must not wait for the next _process


func steering() -> bool:
	return stick.length_squared() > STEER * STEER


## The direction the stick was last pushed, if that was within `window` seconds (real time).
## ZERO when the thumb has been off the stick for longer.
func recent_dir(window: float = Cfg.DASH_DIR_MEMORY) -> Vector2:
	if G.rt - _move_at <= window:
		return _move_dir
	return Vector2.ZERO


## Where the thumb was pushing when it pressed `name` (see the header). ZERO: nowhere.
func press_dir(name: StringName) -> Vector2:
	if G.rt - float(_press_rt.get(name, -99.0)) > PRESS_DIR_LIFE:
		return Vector2.ZERO
	return _press_dir.get(name, Vector2.ZERO)


func reset() -> void:
	_down.clear()
	_pressed_at.clear()
	_stretched.clear()
	_press_dir.clear()
	_press_rt.clear()
	# (_keys_prev is NOT cleared: a key that is still held must not count as pressed again — Esc
	# would close the pause menu it has just opened, a held dash key would dash after every overlay.)
	touch_stick = Vector2.ZERO
	touch_active = false
	bot_stick = Vector2.ZERO
	stick = Vector2.ZERO
	_move_dir = Vector2.ZERO
	_move_at = -99.0
	epoch += 1


func _process(_delta: float) -> void:
	# Hitstop and slow motion hold the world back, not the player's thumb: what was pressed just
	# before or during them must still be fresh when the world moves again. (Not while paused or
	# while a closing screen ramps the clock back up: the UI lets go of everything there anyway.)
	var now := G.rt
	var gap := now - _last_rt
	var lost := gap - (G.t - _last_t) if G.t >= _last_t else 0.0     # (a new run starts its clock over)
	_last_rt = now
	_last_t = G.t
	var w := G.world
	if lost > 0.0005 and gap > 0.0 and w != null and not w.paused and w.time_scale >= 1.0:
		for k: StringName in _pressed_at:
			var add := minf(lost, BUFFER_STRETCH - float(_stretched.get(k, 0.0)))
			if add > 0.0:
				_pressed_at[k] = float(_pressed_at[k]) + add
				_stretched[k] = float(_stretched.get(k, 0.0)) + add
	if G.bot:
		stick = bot_stick.limit_length(1.0)
		return
	var kb := Vector2.ZERO
	if keyboard_enabled:
		kb.x = float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		kb.y = float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
		for name: StringName in KEYS:
			var now_down := false
			for k: int in KEYS[name]:
				if Input.is_physical_key_pressed(k):
					now_down = true
			var was: bool = _keys_prev.get(name, false)
			if now_down and not was:
				press(name)
			elif was and not now_down:
				release(name)
			_keys_prev[name] = now_down
	stick = touch_stick if touch_active else kb.limit_length(1.0)
