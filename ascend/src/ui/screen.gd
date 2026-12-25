class_name UiScreen
extends Control
## Base of every full-screen overlay (augment, awakening, title, pause, result). The Ui root
## routes input here while the screen is open; nothing below it receives touches.

var ui: Ui
var t: float = 0.0                 # real seconds since it opened
var buttons: Array[UiKit.Btn] = []
var _down_btn: UiKit.Btn = null
var _down_index: int = -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = Ink.mat()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Layout from the current canvas size. Called on open and whenever the size changes.
func layout() -> void:
	pass


func opened() -> void:
	pass


func tick(dt: float) -> void:
	t += dt
	queue_redraw()


## Buttons: press on touch-down, fire on release over the same button.
func touch(index: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		if _down_btn != null:
			return
		for b in buttons:
			if b.hit(pos):
				b.down = true
				_down_btn = b
				_down_index = index
				Sfx.play(&"ui_tap", 0.6)
				return
		tapped(pos)
	elif index == _down_index and _down_btn != null:
		var b2 := _down_btn
		b2.down = false
		_down_btn = null
		_down_index = -1
		if b2.hit(pos):
			pressed_button(b2.id)
	else:
		released(index, pos)


func drag(_index: int, _pos: Vector2) -> void:
	pass


## A touch-down that hit no button.
func tapped(_pos: Vector2) -> void:
	pass


func released(_index: int, _pos: Vector2) -> void:
	pass


func pressed_button(_id: StringName) -> void:
	pass


func key(_code: int) -> void:
	pass


## Android back / Esc. Return true when handled.
func back() -> bool:
	return true


func any_touch_down() -> bool:
	return _down_btn != null


func draw_buttons(on_dark: bool = true) -> void:
	for b in buttons:
		b.draw(self, on_dark)


## Dark ink wash over the world.
func draw_dim(alpha: float = 0.9) -> void:
	Ink.rect(self, Rect2(Vector2.ZERO, ui.size), Ink.a(Ink.INK, alpha * clampf(t / 0.2, 0.0, 1.0)))
