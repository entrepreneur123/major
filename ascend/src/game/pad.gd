extends Node
## Autoload "Pad": the one input surface gameplay reads. Touch controls, keyboard and the test
## bot all write into it. Buttons: &"attack", &"skill", &"sub", &"dash", &"pause".
##   Pad.stick            movement vector, length 0..1
##   Pad.down(name)       is the button held?
##   Pad.take(name, buf)  consume a press made within the last `buf` seconds (input buffering)
##   Pad.peek(name, buf)  same without consuming

var stick: Vector2 = Vector2.ZERO
var touch_stick: Vector2 = Vector2.ZERO
var touch_active: bool = false
var bot_stick: Vector2 = Vector2.ZERO
var keyboard_enabled: bool = true

var _down: Dictionary = {}
var _pressed_at: Dictionary = {}
var _keys_prev: Dictionary = {}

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


func peek(name: StringName, buffer: float = Cfg.INPUT_BUFFER) -> bool:
	return G.rt - float(_pressed_at.get(name, -99.0)) <= buffer


func take(name: StringName, buffer: float = Cfg.INPUT_BUFFER) -> bool:
	if peek(name, buffer):
		_pressed_at[name] = -99.0
		return true
	return false


func set_touch_stick(v: Vector2, active: bool) -> void:
	touch_stick = v.limit_length(1.0)
	touch_active = active


func reset() -> void:
	_down.clear()
	_pressed_at.clear()
	touch_stick = Vector2.ZERO
	touch_active = false
	bot_stick = Vector2.ZERO
	stick = Vector2.ZERO


func _process(_delta: float) -> void:
	if G.bot:
		stick = bot_stick.limit_length(1.0)
		return
	var kb := Vector2.ZERO
	if keyboard_enabled:
		kb.x = float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		kb.y = float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
		for name: StringName in KEYS:
			var now := false
			for k: int in KEYS[name]:
				if Input.is_physical_key_pressed(k):
					now = true
			var was: bool = _keys_prev.get(name, false)
			if now and not was:
				press(name)
			elif was and not now:
				release(name)
			_keys_prev[name] = now
	stick = touch_stick if touch_active else kb.limit_length(1.0)
