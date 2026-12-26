extends Node
## Dev tool: `--tool=layout_probe`. Checks that the full-screen playfield (Cfg.VIEW / ARENA / FIELD, see
## Cfg.layout) follows the screen WHILE THE GAME RUNS, and measures what a frame costs.
##
##   --resize=T:WxH;T:WxH    at real time T (s) the window becomes W × H px (a rotation lock, a fold, a
##                           split screen). Needs a real window (--gfx); under Xvfb the virtual screen
##                           must be at least as big as the biggest size asked for.
##   --canvas-at=T:WxH;...   the same for a headless run: the logical canvas (--canvas) changes at T.
##   --inset-at=T:TOP,BOTTOM[,SIDE];...   the safe area changes at T (logical px, like --inset).
##   --probe-every=SEC       print a LAYOUT line every SEC seconds (default: only when the layout changes)
##   --frame-cost            print FRAMECOST at exit: mean / p95 / worst ms of World._physics_process +
##                           the frame's draw, measured between consecutive _process calls, and the
##                           process / physics time the engine reports
##
## Prints
##   LAYOUT rt=… rev=… canvas=(w, h) view=(x, y, w, h) arena=(…) field=(…) mark=(x, y) s=(s1, s2)
##          cam=(x, y) zoom=… lint=N
##     whenever Cfg.layout_rev changes (lint = Formations.problems().size() on that screen), and
##   LAYOUT-BAD rt=… <what>
##     for every frame in which a body that is in play stands outside the walls, the hero's mark is
##     outside the keep-clear field, a formation post lies under the HUD strip or under the buttons,
##     a walk-in has been on its way for more than WALK_MAX seconds, or the camera does not show
##     exactly Cfg.VIEW; and, once per layout, for every wall point that World.on_screen does not
##     count as on screen (casters wait to be on screen before they act).
##   At exit: "LAYOUT-SUMMARY changes=N bad=N" and
##   "LAYOUT-STATS frames=N hero_under_buttons=P% hero_head_in_hud=P% foe_head_in_hud=P% row2=P% row1=P%
##    worst=Npx(kind) foe_air_in_hud=P% foe_under_buttons=P% hits_under_buttons=N of M": how much of the
##     FIGHT (frames with a living enemy) ran where the floating UI covers it — the hero's feet in the
##     buttons' zone; his head above the top line; a STANDING fightable enemy's head above the top line
##     at all / far enough to reach the HUD's second row / its first row (and the worst case); a body
##     in the AIR drawn above the line (a juggle); an enemy's feet in the buttons' zone — and how many
##     of the hits the hero took landed while he stood under the buttons.

var _events: Array[Dictionary] = []
var _i: int = 0
var _rev: int = -1
var _bad: int = 0
var _changes: int = 0
var _every: float = -1.0
var _next: float = 0.0
var _cost: bool = false
var _last_usec: int = 0
var _ms: PackedFloat32Array = PackedFloat32Array()
var _done: bool = false
var _walk_since: Dictionary = {}           # instance id -> world time a walk-in was first seen on its way
var _fight_frames: int = 0
var _hero_low: int = 0
var _hero_high: int = 0
var _foe_high: int = 0
var _foe_row2: int = 0
var _foe_row1: int = 0
var _foe_air: int = 0
var _foe_worst: float = 0.0
var _foe_worst_kind: StringName = &""
var _foe_low: int = 0
var _hp_seen: float = -1.0
var _hits: int = 0
var _hits_low: int = 0

const WALK_MAX := 9.0                      # s (world): no walk-in takes this long from the screen edge to its post
const HERO_H := 103.0                      # the hero's height, world px
const SEEN_MARGIN := 40.0                  # the widest margin game code passes to World.on_screen
const ROW2_REACH := 17.0                   # world px above the top line at which a head reaches the HUD's second row
const ROW1_REACH := 30.0                   # ... and its first row (HP bar, stage, pause)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000                    # after the world and the UI
	_parse("resize", &"resize")
	_parse("canvas-at", &"canvas")
	_parse("inset-at", &"inset")
	_events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.t) < float(b.t))
	_every = float(G.args.get("probe-every", "-1"))
	_cost = G.args.has("frame-cost")
	tree_exiting.connect(_finish)


func _parse(arg: String, kind: StringName) -> void:
	for part: String in String(G.args.get(arg, "")).split(";", false):
		var kv := part.split(":")
		if kv.size() < 2:
			continue
		_events.append({"t": float(kv[0]), "kind": kind, "v": kv[1]})


func _process(_delta: float) -> void:
	if _cost:
		var now := Time.get_ticks_usec()
		if _last_usec != 0 and G.rt > 1.0:
			_ms.append(float(now - _last_usec) / 1000.0)
		_last_usec = now
	while _i < _events.size() and G.rt >= float(_events[_i].t):
		_apply(_events[_i])
		_i += 1
	var w := G.world
	if w == null:
		return
	if Cfg.layout_rev != _rev or (_every > 0.0 and G.rt >= _next):
		if Cfg.layout_rev != _rev:
			_changes += 1
		_rev = Cfg.layout_rev
		_next = G.rt + maxf(_every, 0.0)
		_print_layout(w)
		_check_reach(w)
	_check(w)


func _apply(ev: Dictionary) -> void:
	var v := String(ev.v)
	match ev.kind:
		&"resize":
			var wh := v.split("x")
			get_window().size = Vector2i(int(wh[0]), int(wh[1]))
			print("LAYOUT-EVENT rt=%.2f resize %s" % [G.rt, v])
		&"canvas":
			G.args["canvas"] = v
			if G.world != null:
				G.world.set("_canvas_arg", Vector2.ZERO)
			_remeasure()
			print("LAYOUT-EVENT rt=%.2f canvas %s" % [G.rt, v])
		&"inset":
			G.args["inset"] = v
			_remeasure()
			print("LAYOUT-EVENT rt=%.2f inset %s" % [G.rt, v])


func _remeasure() -> void:
	if G.ui != null and G.ui.has_method("measure"):
		G.ui.call(&"measure")
	elif G.world != null:
		G.world.relayout()


func _print_layout(w: World) -> void:
	var cv := w.canvas_size()
	print("LAYOUT rt=%.2f rev=%d canvas=(%d, %d) view=%s arena=%s field=%s mark=(%d, %d) s=(%.3f, %.3f) cam=(%d, %d) zoom=%.3f lint=%d" % [
		G.rt, Cfg.layout_rev, int(cv.x), int(cv.y), _r(Cfg.VIEW), _r(Cfg.ARENA), _r(Cfg.FIELD),
		int(Cfg.PLAYER_START.x), int(Cfg.PLAYER_START.y), Cfg.map_s1, Cfg.map_s2,
		int(w.cam.position.x), int(w.cam.position.y), w.cam.zoom.x, Formations.problems().size()])


static func _r(r: Rect2) -> String:
	return "(%d, %d, %d, %d)" % [int(round(r.position.x)), int(round(r.position.y)), int(round(r.size.x)), int(round(r.size.y))]


func _check(w: World) -> void:
	var walls := Cfg.ARENA.grow(-Cfg.ARENA_PAD + 1.0)
	var p := w.player
	if p != null and not p.dead and not walls.has_point(p.position):
		_say("hero outside the walls at (%d, %d)" % [int(p.position.x), int(p.position.y)])
	for e in w.enemies:
		# a walk-in is still on its way from beyond the screen edge until it can be hit
		if e.dead or not e.targetable or (e.posted and e.arrival == &"walk"):
			continue
		if not walls.has_point(e.position):
			_say("%s outside the walls at (%d, %d)" % [e.kind, int(e.position.x), int(e.position.y)])
	if not Cfg.FIELD.has_point(Cfg.PLAYER_START):
		_say("the hero's mark is outside the keep-clear field")
	_check_posts(w)
	_stats(w)
	if w.cam.position.distance_to(Cfg.VIEW.get_center()) > 0.5:
		_say("camera off the view centre")
	# what the camera shows = the viewport / zoom; it must be Cfg.VIEW (a real window only)
	if not G.args.has("canvas") and DisplayServer.get_name() != "headless":
		var shown := get_viewport().get_visible_rect().size / maxf(w.fit_zoom(), 0.001)
		if absf(shown.x - Cfg.VIEW.size.x) > 1.0 or absf(shown.y - Cfg.VIEW.size.y) > 1.0:
			_say("camera shows %s, the view is %s" % [shown, Cfg.VIEW.size])


## Whoever stands inside the walls is "on screen" for the game's own tests (World.on_screen with the
## margins the enemies and jobs ask for, SEEN_MARGIN at most): the walls are the screen's edges now, and
## a wall strip that does not count as on screen is a place where casters never cast.
func _check_reach(w: World) -> void:
	var a := Cfg.ARENA.grow(-Cfg.ARENA_PAD)
	var pts: Array[Vector2] = [a.position, Vector2(a.end.x, a.position.y), a.end, Vector2(a.position.x, a.end.y),
		Vector2(a.position.x, 0.0), Vector2(a.end.x, 0.0), Vector2(0.0, a.end.y)]
	for pt in pts:
		if not w.on_screen(pt, SEEN_MARGIN):
			_say("a body at the wall (%d, %d) does not count as on screen (margin %d)" % [int(pt.x), int(pt.y), int(SEEN_MARGIN)])


## Formation posts are AUTHORED: they stay in the keep-clear field. And every walk-in arrives.
func _check_posts(w: World) -> void:
	var seen := {}
	for e in w.enemies:
		if e.dead or not e.has_post:
			continue
		if e.posted and (e.post.y > Cfg.FIELD.end.y + 0.5 or e.post.y < Cfg.FIELD.position.y + Cfg.HEAD_PAD):
			_say("%s holds a post outside the keep-clear field at (%d, %d)" % [e.kind, int(e.post.x), int(e.post.y)])
		if e.posted and e.arrival == &"walk" and not e.targetable and e._arrived:
			var id := e.get_instance_id()
			seen[id] = true
			if not _walk_since.has(id):
				_walk_since[id] = G.t
			elif G.t - float(_walk_since[id]) > WALK_MAX:
				_say("%s has been walking in for %.1f s, now at (%d, %d), post (%d, %d)" % [
					e.kind, G.t - float(_walk_since[id]), int(e.position.x), int(e.position.y), int(e.post.x), int(e.post.y)])
				_walk_since[id] = G.t
	for id: int in _walk_since.keys():
		if not seen.has(id):
			_walk_since.erase(id)


## How much of the fight runs under the floating UI (see LAYOUT-STATS in the header).
func _stats(w: World) -> void:
	var p := w.player
	if p == null or p.dead or w.paused:
		return
	var line := Cfg.FIELD.position.y
	var low := Cfg.FIELD.end.y
	var hp: float = p.hp
	if _hp_seen >= 0.0 and hp < _hp_seen - 0.01:
		_hits += 1
		if p.position.y > low:
			_hits_low += 1
	_hp_seen = hp
	var foes := 0
	var over := 0.0              # how far the highest standing head is above the top line this frame
	var air := false
	var under := false
	for e in w.enemies:
		if e.dead or not e.targetable:
			continue
		foes += 1
		var head := e.position.y - e.body_h * e.draw_scale
		if e.z > 1.0:
			air = air or head - e.z < line - 1.0
		elif line - head > over:
			over = line - head
			if over > _foe_worst:
				_foe_worst = over
				_foe_worst_kind = e.kind
		if e.position.y > low:
			under = true
	if foes == 0:
		return
	_fight_frames += 1
	if p.position.y > low:
		_hero_low += 1
	if p.z <= 1.0 and p.position.y - HERO_H < line - 1.0:
		_hero_high += 1
	if over > 1.0:
		_foe_high += 1
	if over >= ROW2_REACH:
		_foe_row2 += 1
	if over >= ROW1_REACH:
		_foe_row1 += 1
	if air:
		_foe_air += 1
	if under:
		_foe_low += 1


func _say(what: String) -> void:
	_bad += 1
	if _bad <= 12:
		print("LAYOUT-BAD rt=%.2f %s" % [G.rt, what])


func _finish() -> void:
	if _done:
		return
	_done = true
	print("LAYOUT-SUMMARY changes=%d bad=%d" % [_changes, _bad])
	var n := maxf(float(_fight_frames), 1.0)
	print("LAYOUT-STATS frames=%d hero_under_buttons=%.1f%% hero_head_in_hud=%.1f%% foe_head_in_hud=%.1f%% row2=%.1f%% row1=%.1f%% worst=%dpx(%s) foe_air_in_hud=%.1f%% foe_under_buttons=%.1f%% hits_under_buttons=%d of %d" % [
		_fight_frames, 100.0 * float(_hero_low) / n, 100.0 * float(_hero_high) / n, 100.0 * float(_foe_high) / n,
		100.0 * float(_foe_row2) / n, 100.0 * float(_foe_row1) / n, int(_foe_worst), _foe_worst_kind,
		100.0 * float(_foe_air) / n, 100.0 * float(_foe_low) / n, _hits_low, _hits])
	if _cost and _ms.size() > 10:
		var s := Array(_ms)
		s.sort()
		var sum := 0.0
		for v: float in s:
			sum += v
		print("FRAMECOST frames=%d mean=%.2f ms p50=%.2f p95=%.2f worst=%.2f" % [
			s.size(), sum / float(s.size()), float(s[s.size() / 2]), float(s[int(float(s.size()) * 0.95)]), float(s[s.size() - 1])])
