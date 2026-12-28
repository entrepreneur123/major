class_name UiScreen
extends Control
## Base of every full-screen overlay (augment, awakening, title, pause, result). The Ui root
## routes every touch here while the screen is open; nothing below it receives input.
##
## A screen subclass:
##   func setup(...)            data from the game (called by Ui before it is shown)
##   func layout()              place and MEASURE everything from ui.size and the insets (open + resize)
##   func opened()              start sounds; set `lock_until` so a thumb still down cannot act
##   func tick(dt)              call super.tick(dt): advances `t`, the buttons, and redraws when needed
##   func _draw()               wash() first, then the content
##   func pressed_button(id)    a Btn fired (finger released on it)
##   func denied_button(id)     a disabled Btn was tapped (it already shook and played `ui_deny`)
##   func tapped(pos)           touch-down that hit no button
##   func back() -> bool        Android back / Esc; return true when handled
##
## Redraw policy: a screen redraws only while something moves — until `anim_until`, while a button
## animates, or while `live` is true (a screen with an idling figure: as often as Ui.stale says). Call touch_anim(sec) /
## queue_redraw() when state changes.

var ui: Ui
var t: float = 0.0                      # real seconds since it opened
var lock_until: float = 0.0             # touches that start before t reaches this are ignored
var anim_until: float = 0.4             # keep redrawing at least until t reaches this
var live: bool = false                  # true = a figure breathes on it
var stirs: bool = false                 # a figure moves on it, on a layer of its own (a frame that takes long would be seen)
var runs: bool = false                  # something moves fast on it: never drawn at 30 a second (Ui._process)
var veil: float = 1.0                   # opacity of the white wash (screens animate it when they leave)
var buttons: Array[UiKit.Btn] = []
var over: UiScreen = null               # a sheet lying over this screen (PickDetail): it gets every touch and key

var _down_btn: UiKit.Btn = null
var _down_index: int = -1
var _age: float = 0.0                   # s since the last picture of a live screen


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = Ink.mat()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func layout() -> void:
	pass


func opened() -> void:
	pass


func tick(dt: float) -> void:
	t += dt
	_age += dt
	var moving := t <= anim_until + dt or (live and ui.stale(_age))
	for b in buttons:
		if b.tick(dt):
			moving = true
	if moving or Brush.missed:
		if over == null:
			Brush.missed = false             # (else the sheet over it, whose turn is next, has to hear of it too)
		_age = 0.0
		queue_redraw()


# --- helpers for subclasses -------------------------------------------------------------------------------

## The logical canvas size (720 × 1280 … 1600, wider on tablets).
func canvas() -> Vector2:
	return ui.size if ui != null else size


## Keep redrawing for `sec` more seconds (something started to move).
func touch_anim(sec: float) -> void:
	anim_until = maxf(anim_until, t + sec)
	queue_redraw()


func add_button(id: StringName, label: String, look: int = UiKit.Btn.OUTLINE) -> UiKit.Btn:
	var b := UiKit.Btn.new(id, label, look)
	buttons.append(b)
	return b


func draw_buttons() -> void:
	for b in buttons:
		b.paint(self, t)


## The court washes out to white: a paper-coloured sheet over the world that arrives in 0.12 s.
func wash(k: float = 1.0) -> void:
	var f := UiKit.prog(t, 0.0, 0.12) * veil * k
	UiKit.fill(self, Rect2(Vector2.ZERO, canvas()), UiKit.a(UiKit.PAPER, f))


# --- input ------------------------------------------------------------------------------------------------

## THE SECOND TAP OF A DOUBLE TAP is not meant for what the first one uncovered (닫기 of a sheet lies over 선택, 계속, 다시 하기):
## so soon and so near, only the very button that has just fired takes it. Shared by all pages, for the first tap may have opened one.
const TWICE := 0.35
const TWICE_NEAR := 70.0
static var _fired: int = 0
static var _fired_rt: float = 0.0
static var _fired_at: Vector2 = Vector2.ZERO


## Buttons: press on touch-down, fire on release over the same button. A touch-down on nothing goes
## to tapped(). While a button is held, or before `lock_until`, new touches are ignored whole — and a
## finger that was already down when the screen opened never reaches it (its release has no press).
func touch(index: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		if _down_btn != null or t < lock_until:
			return
		var second := _fired != 0 and G.rt - _fired_rt < TWICE and pos.distance_to(_fired_at) < TWICE_NEAR
		for b in buttons:
			if not b.hit(pos):
				continue
			if second and b.get_instance_id() != _fired:
				return
			if not b.enabled:
				b.deny()
				Sfx.play(&"ui_deny", 0.6)
				queue_redraw()
				denied_button(b.id)
				return
			b.down = true
			_down_btn = b
			_down_index = index
			Sfx.play(&"ui_tap", 0.6)
			queue_redraw()
			return
		if not second:
			tapped(pos)
	elif index == _down_index and _down_btn != null:
		var b2 := _down_btn
		_down_btn = null
		_down_index = -1
		var fire := b2.down and b2.hit(pos)
		b2.release(fire)
		queue_redraw()
		if fire:
			_fired = b2.get_instance_id()
			_fired_rt = G.rt
			_fired_at = pos
			pressed_button(b2.id)


## A finger that slides off its button lets go of it (and takes it back when it returns).
func drag(index: int, pos: Vector2) -> void:
	if index == _down_index and _down_btn != null:
		var on := _down_btn.hit(pos)
		if on != _down_btn.down:
			_down_btn.down = on
			queue_redraw()


func tapped(_pos: Vector2) -> void:
	pass


func pressed_button(_id: StringName) -> void:
	pass


func denied_button(_id: StringName) -> void:
	pass


func key(_code: int) -> void:
	pass


## What a page of Ui.META has to be opened with to be as it is now: one comes back to it from a page that was opened from it.
func place() -> Dictionary:
	return {}


## Android back / Esc. Return true when handled.
func back() -> bool:
	return true


## Let go of everything (the screen is about to animate out or lost focus).
func release_all() -> void:
	if _down_btn != null:
		_down_btn.down = false
	_down_btn = null
	_down_index = -1
