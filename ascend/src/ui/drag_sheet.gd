class_name DragSheet
extends Control
## A window onto a sheet that may be taller than it is: the finger drags the sheet, let go it runs on, a tap that moved
## nothing is a tap. The sheet is moved, not drawn again. It takes no input of its own: its screen hands the touches on.
##
##   var sheet := DragSheet.make(self, _draw_rows)      _draw_rows(ci: CanvasItem), from (0, 0)
##   sheet.lay(rect, height)                            where the window is, how tall the sheet
##   UiScreen.touch / tapped / drag / tick              → let_go / grab / drag / run

const DRAG := 12.0                    # a finger that went further than this drags, it does not tap
const HELD := 0.06                    # s: a finger that stood still for this long before it left lets go of it where it is
const SLOW := 4.2                     # how soon a sheet that was let go comes to rest

var x: float = 0.0                    # how far down he is, px
var x_max: float = 0.0
var _v: float = 0.0                   # ... and how fast it still runs
var _finger: int = -1
var _from := Vector2.ZERO
var _last: float = 0.0
var _far: bool = false
var _ran: bool = false                # it was running when the finger came down: that finger stops it, it taps nothing
var _by: float = 0.0                  # px the finger drew it since the last frame
var _step: float = 1.0 / 60.0         # ... and how long that frame was
var _rest: float = 0.0                # s the finger that holds it has not moved
var _face: Face = null


class Face extends Control:
	var words := Callable()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		material = Ink.mat()

	func _draw() -> void:
		words.call(self)


static func make(on: Control, words: Callable) -> DragSheet:
	var s := DragSheet.new()
	s.clip_contents = true
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s._face = Face.new()
	s._face.words = words
	s.add_child(s._face)
	on.add_child(s)
	return s


func lay(r: Rect2, tall: float) -> void:
	position = r.position
	size = r.size
	_face.size = Vector2(r.size.x, tall)
	x_max = maxf(0.0, tall - r.size.y)
	_put(clampf(x, 0.0, x_max))
	_face.queue_redraw()


func again() -> void:
	_face.queue_redraw()


func to_top() -> void:
	_v = 0.0
	_finger = -1
	_put(0.0)


## Go to `to` px down the sheet.
func at(to: float) -> void:
	_v = 0.0
	_put(clampf(to, 0.0, x_max))


func to_end() -> void:
	_v = 0.0
	_put(x_max)


func _put(to: float) -> void:
	x = to
	_face.position.y = -x


## A finger that hit no button. True: it is on the sheet, and holds it from now on.
func grab(index: int, pos: Vector2) -> bool:
	if _finger >= 0 or not Rect2(position, size).has_point(pos):
		return false
	_ran = absf(_v) > 40.0
	_v = 0.0
	_rest = 0.0
	_by = 0.0
	_far = false
	_from = pos
	_last = pos.y
	_finger = index
	return true


## True: this is the finger that holds it.
func drag(index: int, pos: Vector2) -> bool:
	if index != _finger:
		return false
	if _far or pos.distance_to(_from) >= DRAG:
		_far = true
		_rest = 0.0
		var by := _last - pos.y
		_last = pos.y
		_by += by
		_put(clampf(x + by, 0.0, x_max))
	return true


## The finger that holds it has drawn it: it is no tap any more.
func far() -> bool:
	return _far


func holds(index: int) -> bool:
	return index >= 0 and index == _finger


## The finger is gone. ≥ 0: it was a tap, that far down the sheet.
func let_go(pos: Vector2) -> float:
	_finger = -1
	if _far:
		_pull()
		if _rest > HELD:
			_v = 0.0
		return -1.0
	_v = 0.0
	if _ran:
		return -1.0
	return pos.y - position.y + x


func drop() -> void:
	_finger = -1


## How fast the finger draws it, whatever the frames a second (절전: 30).
func _pull() -> void:
	if _by != 0.0:
		_v = lerpf(_v, _by / _step, 0.5)
		_by = 0.0


## Let go it runs on. True while it does.
func run(dt: float) -> bool:
	_step = maxf(dt, 0.004)
	if _finger >= 0:
		_pull()
		_rest += dt
		return false
	if absf(_v) <= 4.0:
		return false
	_put(clampf(x + _v * dt, 0.0, x_max))
	_v = 0.0 if x <= 0.0 or x >= x_max else _v * exp(-SLOW * dt)
	return true


## A picture with a layer of its own that lies on the sheet and moves with it.
func hold(pic: Control) -> void:
	_face.add_child(pic)


## A sheet of words that goes on under its edge: a thin line there, or the cut line of writing looks like a fault.
func draw_edges(ci: CanvasItem) -> void:
	if x < x_max - 1.0:
		UiKit.rule(ci, position.x, position.x + size.x, position.y + size.y + 2.0, UiKit.FAINT, 2.0)
	if x > 1.0:
		UiKit.rule(ci, position.x, position.x + size.x, position.y - 2.0, UiKit.FAINT, 2.0)


## Beside a sheet that goes on: where he is in it.
func draw_bar(ci: CanvasItem) -> void:
	if x_max > 0.0:
		var h := size.y * size.y / (size.y + x_max)
		Ink.rrect(ci, Rect2(position.x + size.x + 10.0, position.y + (size.y - h) * x / x_max, 5.0, h), 2.5, UiKit.FAINT)
