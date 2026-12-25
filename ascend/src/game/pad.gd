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
##   Pad.press(name) / release(name)     buttons: &"skill", &"sub", &"dash", &"pause" (+ &"attack", dev only)
##   Pad.down(name)            is the button held?
##   Pad.take(name, buf, hold) consume a press made within the last `buf` seconds — or, with `hold` > 0,
##                             a press that is still held and not older than `hold` seconds (input buffering)
##   Pad.peek(name, buf, hold) same without consuming
##   Pad.reset()               let go of everything (overlays, focus loss, rotation). `epoch` counts resets:
##                             the touch pad drops its fingers whenever it changes.
## Buffered presses and the direction memory do not age while the world is frozen by hitstop, so a tap
## that lands during an impact freeze is never lost.

const STEER := 0.25                 # stick length from which the thumb counts as steering
const MEMO_MIN := 0.35              # stick length from which a push is remembered as a direction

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
var _keys_prev: Dictionary = {}
var _move_dir: Vector2 = Vector2.ZERO
var _move_at: float = -99.0
var _last_rt: float = 0.0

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


## The direction the stick was last pushed, if that was within `window` seconds (real time, not
## counting hitstop). ZERO when the thumb has been off the stick for longer.
func recent_dir(window: float = Cfg.DASH_DIR_MEMORY) -> Vector2:
	if G.rt - _move_at <= window:
		return _move_dir
	return Vector2.ZERO


func reset() -> void:
	_down.clear()
	_pressed_at.clear()
	_keys_prev.clear()
	touch_stick = Vector2.ZERO
	touch_active = false
	bot_stick = Vector2.ZERO
	stick = Vector2.ZERO
	_move_dir = Vector2.ZERO
	_move_at = -99.0
	epoch += 1


func _process(_delta: float) -> void:
	# Hitstop freezes the world, not the player's thumb: what was pressed just before or during the
	# freeze must still be fresh when the world moves again.
	var now := G.rt
	var gap := now - _last_rt
	_last_rt = now
	if gap > 0.0 and G.world != null and G.world.hitstop > 0.0:
		_move_at += gap
		for k: StringName in _pressed_at:
			_pressed_at[k] = float(_pressed_at[k]) + gap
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
