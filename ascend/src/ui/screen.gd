class_name UiScreen
extends Control
## Base of every full-screen overlay (augment, awakening, title, pause, result). The Ui root
## routes input here while the screen is open; nothing below it receives touches.
##
## A screen subclass:
##   func setup(...)            data from the game (called by Ui before it is shown)
##   func layout()              place everything from ui.size / ui.mx / ui.my / ui.bottom (open + resize)
##   func opened()              start sounds / timers; set `lock_until` to ignore early taps
##   func tick(dt)              call super.tick(dt) first: advances `t`, animates the widgets, redraws
##   func _draw()               base pass (this node carries Ink.mat())
##   func draw_glow()           ADDITIVE pass, drawn on `glow_layer` on top of _draw(): pass
##                              `glow_layer` as the CanvasItem (UiKit.glow / card_glow / figure_glow …).
##                              Call super.draw_glow() to keep the buttons' light.
##   func pressed_button(id)    a Btn in `buttons` fired (finger released on it; two-tap ones: 2nd tap)
##   func armed_button(id)      a two_tap Btn was armed by its first tap
##   func denied_button(id)     a disabled Btn was tapped (it already shook and played `ui_deny`)
##   func toggled(id, on)       a Toggle in `toggles` was flipped
##   func seg_changed(id, i)    a Segmented in `segs` changed
##   func tapped(pos)           touch-down that hit no widget;  released(index, pos) that finger's up
##   func drag(index, pos)      call super.drag() so a finger sliding off a button releases it
##   func key(code)             physical keycode (desktop / tests)
##   func back() -> bool        Android back / Esc; return true when handled
## Widgets in `buttons`, `toggles` and `segs` are ticked and hit-tested here; the screen lays them
## out and draws them (draw_buttons() / draw_widgets()).

var ui: Ui
var t: float = 0.0                      # real seconds since it opened
var lock_until: float = 0.0             # touches that start before t reaches this are ignored
var buttons: Array[UiKit.Btn] = []
var toggles: Array[UiKit.Toggle] = []
var segs: Array[UiKit.Segmented] = []
var glow_layer: Control                 # additive child: everything draw_glow() draws on it adds light

var _down_btn: UiKit.Btn = null
var _down_index: int = -1
var _free_mask: int = 0                 # touch indexes that went to tapped() and still owe a released()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = Ink.mat()
	glow_layer = UiKit.make_glow_layer(self, _draw_glow_layer)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Layout from the current canvas size. Called on open and whenever the size changes.
func layout() -> void:
	pass


func opened() -> void:
	pass


func tick(dt: float) -> void:
	t += dt
	for b in buttons:
		b.tick(dt)
	for tg in toggles:
		tg.tick(dt)
	for sg in segs:
		sg.tick(dt)
	queue_redraw()
	glow_layer.queue_redraw()


# --- helpers for subclasses -------------------------------------------------------------------------------

## The logical canvas size (720 × 1280 … 1600).
func canvas() -> Vector2:
	return ui.size if ui != null else size


## 0 → 1 over `dur` seconds from the moment the screen opened (`delay` shifts the start).
func fade(dur: float = 0.2, delay: float = 0.0) -> float:
	return clampf((t - delay) / maxf(dur, 0.001), 0.0, 1.0)


func add_button(id: StringName, label: String, kind: StringName = &"secondary") -> UiKit.Btn:
	var b := UiKit.Btn.new(id, label, kind)
	buttons.append(b)
	return b


func button(id: StringName) -> UiKit.Btn:
	for b in buttons:
		if b.id == id:
			return b
	return null


func add_toggle(id: StringName, on: bool) -> UiKit.Toggle:
	var tg := UiKit.Toggle.new(id, on)
	toggles.append(tg)
	return tg


func add_segmented(id: StringName, labels: PackedStringArray, index: int) -> UiKit.Segmented:
	var sg := UiKit.Segmented.new(id, labels, index)
	segs.append(sg)
	return sg


func draw_buttons() -> void:
	for b in buttons:
		b.draw(self)


## Toggles and segmented controls.
func draw_widgets() -> void:
	for tg in toggles:
		tg.draw(self)
	for sg in segs:
		sg.draw(self)


## Dark wash over the world, fading in over the first 0.2 s.
func draw_dim(k: float = 1.0) -> void:
	UiKit.dim(self, canvas(), k * fade(0.2))


## ADDITIVE pass (see the header). The default lights the buttons.
func draw_glow() -> void:
	for b in buttons:
		b.draw_glow(glow_layer)


func _draw_glow_layer() -> void:
	draw_glow()


# --- input ------------------------------------------------------------------------------------------------

## Buttons: press on touch-down, fire on release over the same button. Toggles and segmented
## controls answer on touch-down. A touch-down on nothing goes to tapped(), and only that touch gets
## a released(). While a button is held, or before `lock_until`, new touches are ignored whole.
func touch(index: int, pos: Vector2, pressed: bool) -> void:
	var bit := 1 << (index & 31)
	if pressed:
		if _down_btn != null or t < lock_until:
			return
		for b in buttons:
			if not b.hit(pos):
				continue
			if not b.enabled:
				b.deny()
				Sfx.play(&"ui_deny", 0.6)
				denied_button(b.id)
				return
			b.press()
			_down_btn = b
			_down_index = index
			Sfx.play(&"ui_tap", 0.6)
			return
		for tg in toggles:
			if tg.hit(pos):
				Sfx.play(&"ui_tap", 0.6)
				toggled(tg.id, tg.flip())
				return
		for sg in segs:
			var i := sg.index_at(pos)
			if i >= 0:
				if i != sg.index:
					sg.pick(i)
					Sfx.play(&"ui_tap", 0.6)
					seg_changed(sg.id, i)
				return
		_free_mask |= bit
		tapped(pos)
	elif index == _down_index and _down_btn != null:
		var b2 := _down_btn
		_down_btn = null
		_down_index = -1
		var was_armed := b2.armed()
		if b2.release(b2.hit(pos)):
			pressed_button(b2.id)
		elif b2.armed() and not was_armed:
			armed_button(b2.id)
	elif _free_mask & bit:
		_free_mask &= ~bit
		released(index, pos)


## A finger that slides off its button lets go of it (and takes it back when it returns).
func drag(index: int, pos: Vector2) -> void:
	if index == _down_index and _down_btn != null:
		_down_btn.down = _down_btn.hit(pos)


## A touch-down that hit no widget.
func tapped(_pos: Vector2) -> void:
	pass


func released(_index: int, _pos: Vector2) -> void:
	pass


func pressed_button(_id: StringName) -> void:
	pass


func armed_button(_id: StringName) -> void:
	pass


func denied_button(_id: StringName) -> void:
	pass


func toggled(_id: StringName, _on: bool) -> void:
	pass


func seg_changed(_id: StringName, _index: int) -> void:
	pass


func key(_code: int) -> void:
	pass


## Android back / Esc. Return true when handled.
func back() -> bool:
	return true


func any_touch_down() -> bool:
	return _down_btn != null


## Let go of everything (the screen is about to animate out or lost focus).
func release_all() -> void:
	if _down_btn != null:
		_down_btn.down = false
	_down_btn = null
	_down_index = -1
	_free_mask = 0
