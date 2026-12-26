extends Node
## Dev tool of the effect kit: fires single kit calls at given REAL times, in a real fight (HUD on)
## or on the title, so each one can be recorded frame by frame.
##   --tool=fxprobe --fx-at=T:what[;T:what ...]
## what:
##   frame        Fx.impact_frame(3) at the hero            hurtframe   Fx.hurt_frame(2)
##   speed        Fx.speed_lines(0.3)                       flash       Fx.flash()
##   teeth        Fx.hurt_wash(true)                        finisher    Fx.finisher at the nearest enemy (if the kit has one)
##   pile         twelve impacts and pops in one frame, on the hero (the pile-up cap)
##   nums         eight hits of one body and six of a second in a row (numbers fan out; one is a crit)
##   tele         one circle, one fan and one strip telegraph next to the hero (0.7 s)
##   kit          every job-facing effect call on a grid (the feelprobe "kit" scene, without its court)
##   storm        1.2 s of the worst case: every frame gives birth to more of everything than the caps hold
## --fx-budget[=sec]  prints, every `sec` real seconds (default 5), how much of the time the world
##   stood frozen (hit-stop), the worst frame, and the peak effect counts:  FXBUDGET ...

var _events: Array = []
var _i: int = 0
var _budget: float = 0.0
var _next: float = 0.0
var _frames: int = 0
var _frozen: int = 0
var _tot_frames: int = 0
var _tot_frozen: int = 0
var _run: int = 0
var _run_max: int = 0
var _last_usec: int = 0
var _max_ms: float = 0.0
var _sum_ms: float = 0.0
var _peak_shapes: int = 0
var _peak_under: int = 0
var _peak_parts: int = 0
var _peak_texts: int = 0
var _peak_en: int = 0
var _heat: Array[int] = [0, 0, 0, 0]    # frames of the window spent at each Feel.tier()
var _fx_usec: int = 0
var _fx_max: int = 0
var _storm_until: float = -1.0
var _skill_log: bool = false
var _sk_ready: bool = false


func _ready() -> void:
	_skill_log = G.args.has("fx-skill-log")
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -50
	for s: String in String(G.args.get("fx-at", "")).split(";", false):
		var kv := s.split(":", false)
		if kv.size() >= 2:
			_events.append([float(kv[0]), StringName(kv[1])])
	_events.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	if G.args.has("fx-budget"):
		_budget = maxf(String(G.args.get("fx-budget", "5")).to_float(), 0.0)
		if _budget <= 0.0:
			_budget = 5.0
		Fx.perf_on = true


func _process(_delta: float) -> void:
	var w := G.world
	if w == null or w.player == null:
		return
	while _i < _events.size() and G.rt >= float(_events[_i][0]):
		var what: StringName = _events[_i][1]
		_i += 1
		w.defer(0.0, func() -> void: _fire(what))
	if G.rt < _storm_until:
		w.defer(0.0, _storm)
	if _skill_log and w.player != null:
		# --fx-skill-log: says when the hero's skill went off (to cut a strip of it out of a recording)
		var rdy := w.player.cd_skill.ready()
		if _sk_ready and not rdy:
			print("FXSKILL t=%.3f frame=%d" % [G.t, G.frame])
		_sk_ready = rdy
	if _budget > 0.0:
		_track()


## One frame of the worst case: more impacts, pops, sparks, arcs and numbers than a real fight makes.
func _storm() -> void:
	var fx := G.world.fx
	var o := Cfg.PLAYER_START + Vector2(0.0, -260.0)
	var g := G.rng_fx
	for k in 6:
		var at := o + Vector2(g.randf_range(-240.0, 240.0), g.randf_range(-300.0, 300.0))
		var d := Mx.dir(g.randf() * TAU)
		fx.impact(at, d, float(k % 5), Pal.NINJA if k % 2 == 0 else Pal.DARK, Pal.CRIT if k == 3 else Pal.LIGHT, 40.0)
		fx.number(at + Vector2(0.0, -60.0), 20.0 + 30.0 * float(k), k == 3)
	for k in 4:
		var at2 := o + Vector2(g.randf_range(-240.0, 240.0), g.randf_range(-300.0, 300.0))
		fx.pop(at2, 24.0, Pal.DARK, 1 + (k % 2))
		fx.spark(at2 + Vector2(30.0, 10.0), Vector2.RIGHT, 24.0, Pal.DARK)
	fx.slash(o + Vector2(g.randf_range(-200.0, 200.0), g.randf_range(-200.0, 200.0)), g.randf() * TAU, 90.0, 170.0, {"col": Pal.NINJA, "thick": 24.0})
	fx.slash(o + Vector2(g.randf_range(-200.0, 200.0), g.randf_range(-200.0, 200.0)), g.randf() * TAU, 80.0, 150.0, {})
	fx.ring(o, 20.0, 160.0, 0.2, Pal.DARK, 6.0, 0.6)
	fx.burst(o + Vector2(g.randf_range(-200.0, 200.0), g.randf_range(-200.0, 200.0)), 90.0, Pal.PIRATE, Pal.PIRATE_B)
	fx.sparks(o, Vector2.ZERO, 8, Pal.DARK)
	fx.shards(o + Vector2(60.0, 0.0), 8, Pal.DARK)


func _nearest() -> Enemy:
	var w := G.world
	var best: Enemy = null
	var bd := 1e12
	for e: Enemy in w.enemies:
		if e.dead:
			continue
		var d := e.position.distance_squared_to(w.player.position)
		if d < bd:
			bd = d
			best = e
	return best


func _fire(what: StringName) -> void:
	var w := G.world
	var fx := w.fx
	var p := w.player
	match what:
		&"frame":
			fx.impact_frame(3, p.chest())
		&"hurtframe":
			fx.hurt_frame(2, p.chest(), Vector2.LEFT)
		&"speed":
			fx.speed_lines(0.3)
		&"flash":
			fx.flash(Pal.LIGHT, 0.6, 0.1)
		&"teeth":
			fx.hurt_wash(true)
		&"finisher":
			var e := _nearest()
			var at := e.chest() if e != null else p.chest() + Vector2(90.0, -40.0)
			var d := (at - p.chest()).normalized()
			if fx.has_method(&"finisher"):
				fx.call(&"finisher", at, d)
			else:
				fx.impact(at, d, 5.0)
				fx.impact_frame(3, at, d)
		&"pile":
			var c := p.chest()
			for k in 12:
				var d := Mx.dir(TAU * float(k) / 12.0)
				fx.impact(c + d * 14.0, d, 1.0 + float(k % 3), Pal.NINJA if k % 2 == 0 else Pal.DARK)
				fx.pop(c + d * 30.0, 22.0, Pal.DARK, 1 + (k % 2))
				fx.star(c - d * 20.0, 34.0, 7, Pal.NINJA, 0.12)
		&"nums":
			var a := p.position + Vector2(110.0, -150.0)
			var b := p.position + Vector2(-110.0, -150.0)
			for k in 8:
				w.defer(0.05 * float(k), func() -> void: fx.number(a, 12.0 + 7.0 * float(k), k == 5))
			for k in 6:
				w.defer(0.05 * float(k), func() -> void: fx.number_on(4242, b, 30.0 + 9.0 * float(k), k == 3))
			fx.number(p.position + Vector2(0.0, -230.0), 7.0)
			fx.number(p.position + Vector2(0.0, -300.0), 1280.0, true)
		&"tele":
			var t1 := Telegraph.new()
			t1.shape = Telegraph.Shape.CIRCLE
			t1.pos = p.position + Vector2(-150.0, -120.0)
			t1.r = 70.0
			t1.dur = 0.7
			t1.silent = true
			w.add_telegraph(t1)
			var t2 := Telegraph.new()
			t2.shape = Telegraph.Shape.SECTOR
			t2.pos = p.position + Vector2(40.0, -230.0)
			t2.r = 150.0
			t2.dir = Vector2(0.3, 1.0).normalized()
			t2.half = 0.55
			t2.dur = 0.7
			t2.silent = true
			w.add_telegraph(t2)
			var t3 := Telegraph.new()
			t3.shape = Telegraph.Shape.STRIP
			t3.pos = p.position + Vector2(-260.0, 90.0)
			t3.dir = Vector2.RIGHT
			t3.length = 420.0
			t3.width = 46.0
			t3.dur = 0.7
			t3.silent = true
			w.add_telegraph(t3)
		&"kit":
			_kit()
		&"storm":
			_storm_until = G.rt + 1.2


## Every effect call a job author uses, on a grid round the hero's mark.
func _kit() -> void:
	var fx := G.world.fx
	var p := G.world.player
	var o := Cfg.PLAYER_START + Vector2(0.0, -250.0)
	fx.slash(o + Vector2(-200.0, -330.0), 0.0, 80.0, 150.0, {})
	fx.slash(o + Vector2(-40.0, -330.0), 0.0, 96.0, 190.0, {"col": Pal.NINJA, "thick": 26.0, "life": 0.16})
	fx.slash(o + Vector2(120.0, -330.0), PI, 90.0, 200.0, {"col": Pal.PIRATE, "thick": 30.0, "sweep": -1.0, "squash": 0.55, "life": 0.16})
	var pts := PackedVector2Array()
	for k in 9:
		var a := -2.2 + 0.36 * float(k)
		pts.append(o + Vector2(-200.0, -160.0) + Vector2(cos(a) * 90.0, sin(a) * 60.0 - float(k) * 4.0))
	fx.ribbon(pts, 18.0, Pal.CHAIN, 0.14)
	fx.impact(o + Vector2(-40.0, -170.0), Vector2.RIGHT, 0.0)
	fx.impact(o + Vector2(60.0, -170.0), Vector2.RIGHT, 1.0)
	fx.impact(o + Vector2(190.0, -170.0), Vector2.RIGHT, 2.0)
	fx.impact(o + Vector2(-180.0, 0.0), Vector2(1.0, -0.4), 3.0, Pal.DARK, Pal.CRIT)
	fx.impact(o + Vector2(20.0, 0.0), Vector2.RIGHT, 4.5, Pal.NINJA, Pal.LIGHT)
	fx.cut(o + Vector2(200.0, 0.0), Vector2(0.4, -1.0), 120.0, Pal.DARK, 9.0)
	fx.burst(o + Vector2(-180.0, 190.0), 80.0)
	fx.explosion(o + Vector2(10.0, 200.0), 80.0, false)
	fx.burst(o + Vector2(200.0, 190.0), 80.0, Pal.PIRATE, Pal.PIRATE_B, 0.16, 0.7)
	fx.trail(o + Vector2(-260.0, 330.0), o + Vector2(-170.0, 300.0), Pal.DARK, 8.0, 0.12)
	fx.thrust(o + Vector2(-120.0, 330.0), o + Vector2(20.0, 330.0), 16.0, Pal.DARK, 0.14)
	fx.bolt(o + Vector2(60.0, 300.0), o + Vector2(250.0, 350.0), Pal.NINJA_B, 6.0, 0.18)
	fx.line(o + Vector2(-260.0, 380.0), o + Vector2(-100.0, 380.0), Pal.DARK, 5.0, 0.14)
	fx.ring(o + Vector2(0.0, 400.0), 10.0, 70.0, 0.2, Pal.DARK, 5.0)
	fx.star(o + Vector2(200.0, 410.0), 40.0, 7, Pal.DARK, 0.12)
	fx.pop(o + Vector2(-200.0, 470.0), 24.0, Pal.DARK, 1)
	fx.pop(o + Vector2(-90.0, 470.0), 24.0, Pal.DARK, 2)
	fx.sparks(o + Vector2(20.0, 470.0), Vector2.RIGHT, 8, Pal.DARK)
	fx.shards(o + Vector2(110.0, 470.0), 8, Pal.DARK)
	fx.ink_burst(o + Vector2(190.0, 470.0), 8, Pal.DARK)
	fx.dust(o + Vector2(260.0, 480.0), 6, 120.0)
	fx.buff(p, Pal.PIRATE)


# --- the budget: frozen time, frame cost, pile-ups ------------------------------------------------------

func _track() -> void:
	var w := G.world
	var fx := w.fx
	var now := Time.get_ticks_usec()
	if _last_usec != 0:
		var ms := float(now - _last_usec) / 1000.0
		_sum_ms += ms
		_max_ms = maxf(_max_ms, ms)
	_last_usec = now
	_frames += 1
	# what the effect layers drew last frame (their _draw runs after every _process)
	_fx_usec += Fx.perf_usec
	_fx_max = maxi(_fx_max, Fx.perf_usec)
	Fx.perf_usec = 0
	if w.frozen:
		_frozen += 1
		_run += 1
		_run_max = maxi(_run_max, _run)
	else:
		_run = 0
	_peak_shapes = maxi(_peak_shapes, fx._shapes.size())
	_peak_under = maxi(_peak_under, fx._under_shapes.size())
	_peak_parts = maxi(_peak_parts, fx._parts.size())
	_peak_texts = maxi(_peak_texts, fx._texts.size())
	_peak_en = maxi(_peak_en, w.enemies.size())
	_heat[clampi(Feel.tier(), 0, 3)] += 1
	if _next <= 0.0:
		_next = G.rt + _budget
	if G.rt >= _next:
		_next = G.rt + _budget
		_tot_frames += _frames
		_tot_frozen += _frozen
		print("FXBUDGET t=%.1f stage=%d frames=%d frozen=%d (%.1f%% of the window, %.1f%% of the run) longest_freeze=%d frames | fx_draw_ms avg=%.3f max=%.3f | peak top=%d under=%d parts=%d texts=%d enemies=%d | heat0-3 frames=%d/%d/%d/%d" % [
			G.rt, w.stage, _frames, _frozen, 100.0 * float(_frozen) / maxf(float(_frames), 1.0),
			100.0 * float(_tot_frozen) / maxf(float(_tot_frames), 1.0), _run_max,
			float(_fx_usec) / 1000.0 / maxf(float(_frames), 1.0), float(_fx_max) / 1000.0, _peak_shapes, _peak_under, _peak_parts, _peak_texts, _peak_en,
			_heat[0], _heat[1], _heat[2], _heat[3]])
		_heat = [0, 0, 0, 0]
		_fx_usec = 0
		_fx_max = 0
		_frames = 0
		_frozen = 0
		_run_max = 0
		_sum_ms = 0.0
		_max_ms = 0.0
		_peak_shapes = 0
		_peak_under = 0
		_peak_parts = 0
		_peak_texts = 0
		_peak_en = 0
