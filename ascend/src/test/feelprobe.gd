extends Node
## Dev tool: the hit-feel probe. An empty court, dummies, and scripted hits — to look at every hit
## class frame by frame, alone and under load.
##   --tool=feelprobe --probe=<scene>[,<scene>...] [--probe-kind=grunt] [--probe-bare]
## Scenes (each takes about 1.2 s; the first starts at real time 1.0):
##   light medium heavy blade blade_heavy skill shot blast proc   one hit of that class
##   crit        a medium hit that crits            kill      a medium hit that kills
##   heavykill   a heavy crit that kills
##   wallkill    the same, two steps from the court wall: the body is thrown into it and bursts there
##   triple      a skill kills three (impact frame) explosion World.explode on a group
##   dash        the hero dashes                    hurt / hurtbig   the hero is hit
##   frame       Fx.impact_frame on its own         kit       every job-facing effect call, in a row
##   load        30 enemies die in the same frame (prints frame cost)
##   rapid       8 strikes per second for 2 s while the hero runs in a circle (prints how long the
##               world was frozen and the hero's shortest step: a hitch would show as a step near 0)
##   --tool=feelprobe --probe-watch[=sec]   no scenes: watch a REAL fight (use with --bot --job=.. --stage=..)
##               and print every `sec` seconds (default 4) how much of the time the world stood
##               frozen, the longest freeze, the hardest camera kick and the peak effect counts.
## Record with:  --gfx -- --fixed --noui --tool=feelprobe --probe=heavy --rec=DIR --rec-at=0.95 --rec-len=0.8
## --touch=<row of Touch.TABLE>[,<row>...] [--touch-col=<hex>]  the blows land like that job's own (several: one
##   row a scene, in turn; any row, also of a
##   job that is not in the game yet; add --job=... for its hero)
## --probe-bare keeps the game's own court instead of the plain one drawn here.

const SCENE_LEN := 1.25

var _events: Array = []            # [real time, Callable]
var _i: int = 0
var _ready_done: bool = false
var _court: Node2D = null
var _stats_until: float = -1.0
var _stats_label: String = ""
var _frames: int = 0
var _max_ms: float = 0.0
var _sum_ms: float = 0.0
var _frozen: int = 0
var _moved: float = 0.0
var _prev_pos: Vector2 = Vector2.ZERO
var _min_step: float = 9999.0
var _circle: bool = false          # the hero runs in a circle (constant speed: any hitch shows as a short step)
var _last_usec: int = 0
var _watch: float = 0.0            # > 0: watch mode, the length of one report window
var _run: int = 0                  # frozen frames in a row right now
var _run_max: int = 0
var _kick_max: float = 0.0
var _peak_parts: int = 0
var _peak_shapes: int = 0
var _peak_texts: int = 0
var _tot_frames: int = 0
var _tot_frozen: int = 0
var _peak_dc: int = 0               # most draw calls in one frame of the window (0 when headless)
var _fz_n: int = 0                 # frozen frames with the stick pushed (and the hero free to move)
var _fz_sum: float = 0.0           # how far the hero moved on them
var _fz_stuck: int = 0             # ... and how many of them he did not move at all
var _fz_root: int = 0              # ... and on how many of THOSE the running attack itself allows no movement (act.move = 0)
var _nm_n: int = 0                 # the same for ordinary frames
var _nm_sum: float = 0.0
var _ac_n: int = 0                 # ... and for ordinary frames in the middle of an attack (the fair comparison:
var _ac_sum: float = 0.0           #     a freeze only ever happens mid-attack)


class Court extends Node2D:
	func _draw() -> void:
		# the game's own plain ground (World.draw_floor): no box, the midline at y = 0
		var v := Cfg.VIEW.grow(900.0)
		draw_rect(v, Pal.LIGHT)
		draw_line(Vector2(v.position.x, 0.0), Vector2(v.end.x, 0.0), Pal.COURT_MID, World.MIDLINE_W)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -50


func _setup() -> void:
	_ready_done = true
	var w := G.world
	if G.args.has("probe-watch"):
		_watch = maxf(float(String(G.args.get("probe-watch", "4")).to_float()), 0.0)
		if _watch <= 0.0:
			_watch = 4.0
		_last_usec = Time.get_ticks_usec()
		return
	G.dir.to_title()
	w.player.input_locked = true
	w.player.position = Vector2(-70.0, 60.0)
	w.player.facing = 1
	if not G.args.has("probe-bare"):
		w.arena.visible = false
		_court = Court.new()
		_court.z_index = -20
		w.add_child(_court)
	var t := 1.0
	var rows := String(G.args.get("touch", "")).split(",", false)
	if rows.size() == 1:
		_touch(StringName(rows[0]))
	for s: String in String(G.args.get("probe", "medium")).split(",", false):
		if rows.size() > 1:
			_at(t - 0.15, _touch.bind(StringName(rows[int(t / SCENE_LEN) % rows.size()])))
		_scene(StringName(s), t)
		t += SCENE_LEN
	_events.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))


func _process(_delta: float) -> void:
	if G.world == null:
		return
	if not _ready_done:
		_setup()
	if _watch > 0.0:
		_watch_track()
		return
	while _i < _events.size() and G.rt >= float(_events[_i][0]):
		var fn: Callable = _events[_i][1]
		_i += 1
		G.world.defer(0.0, fn)      # inside the world tick, where real hits happen
	if _circle:
		_stick(Vector2.RIGHT.rotated(G.rt * 2.6))
	if _stats_until > 0.0:
		_track()


func _touch(id: StringName) -> void:
	Touch.force = id
	Touch.force_col = Color(String(G.args["touch-col"])) if G.args.has("touch-col") else load("res://src/test/touch_sheet.gd").colour(id)


func _at(t: float, fn: Callable) -> void:
	_events.append([t, fn])


# --- helpers ---------------------------------------------------------------------------------------------

func _kind() -> StringName:
	return StringName(G.args.get("probe-kind", "grunt"))


func _dummy(at: Vector2, hp: float = 99999.0, kind: StringName = &"") -> Enemy:
	var e := G.world.spawn_enemy(kind if kind != &"" else _kind(), at, {"instant": true, "hp": hp, "stage": 1})
	if e != null:
		e.stagger_t = 99999.0
		e.no_token_until = 99999.0
	return e


func _stick(v: Vector2) -> void:
	Pad.set_touch_stick(v, v != Vector2.ZERO)


func _clear() -> void:
	var w := G.world
	w.clear_all()
	w.player.position = Vector2(-70.0, 60.0)
	w.player.facing = 1
	w.player.vel = Vector2.ZERO
	w.player.hp = w.player.max_hp
	w.player.mercy_until = 0.0
	w.player.invuln_until = 0.0
	_stick(Vector2.ZERO)


func _hit(feel: StringName, crit: bool = false, src: StringName = &"basic") -> Hit:
	var h := Hit.make(src, 1.0, feel)
	h.can_crit = false
	h.force_crit = crit
	h.origin = G.world.player.position
	return h


## A swing: the arc from the hero's hand and the hit on everything in front.
func _swing(feel: StringName, crit: bool = false, src: StringName = &"basic") -> void:
	var w := G.world
	var p := w.player
	var c := p.chest()
	var big := feel == &"heavy" or feel == &"blade_heavy" or feel == &"skill"
	if feel != &"shot" and feel != &"proc" and feel != &"blast":
		w.fx.slash(c, 0.0, 96.0 if big else 78.0, 170.0 if big else 140.0, {"thick": 26.0 if big else 18.0, "life": 0.15 if big else 0.12})
	if feel == &"blast":
		w.explode(p.position + Vector2(110.0, 0.0), 110.0, _hit(feel, crit, &"skill"), false)
	else:
		w.strike_circle(p.position + Vector2(100.0, 0.0), 80.0, _hit(feel, crit, src))


func _scene(id: StringName, t: float) -> void:
	var w := G.world
	match id:
		&"light", &"medium", &"heavy", &"blade", &"blade_heavy", &"skill", &"shot", &"blast", &"proc":
			_at(t - 0.6, func() -> void:
				_clear()
				_dummy(Vector2(40.0, 60.0)))
			_at(t, func() -> void: _swing(id, false, &"proc" if id == &"proc" else (&"skill" if id == &"skill" else &"basic")))
		&"crit":
			_at(t - 0.6, func() -> void:
				_clear()
				_dummy(Vector2(40.0, 60.0)))
			_at(t, func() -> void: _swing(&"medium", true))
		&"kill":
			_at(t - 0.6, func() -> void:
				_clear()
				_dummy(Vector2(40.0, 60.0), 3.0))
			_at(t, func() -> void: _swing(&"medium"))
		&"heavykill":
			_at(t - 0.6, func() -> void:
				_clear()
				_dummy(Vector2(40.0, 60.0), 3.0))
			_at(t, func() -> void: _swing(&"heavy", true, &"skill"))
		&"wallkill":
			_at(t - 0.6, func() -> void:
				_clear()
				w.player.position = Vector2(110.0, 60.0)
				_dummy(Vector2(215.0, 60.0), 3.0))
			_at(t, func() -> void: _swing(&"heavy", true, &"skill"))
		&"triple":
			_at(t - 0.6, func() -> void:
				_clear()
				_dummy(Vector2(30.0, 20.0), 3.0)
				_dummy(Vector2(60.0, 70.0), 3.0)
				_dummy(Vector2(20.0, 110.0), 3.0))
			_at(t, func() -> void: _swing(&"medium", false, &"skill"))
		&"explosion":
			_at(t - 0.6, func() -> void:
				_clear()
				_dummy(Vector2(10.0, 30.0))
				_dummy(Vector2(110.0, 70.0))
				_dummy(Vector2(60.0, -20.0), 3.0))
			_at(t, func() -> void:
				w.explode(Vector2(50.0, 50.0), 120.0, _hit(&"blast", false, &"skill"), true)
				Sfx.play(&"explosion_s", 0.8))
		&"dash":
			_at(t - 0.6, _clear)
			_at(t, func() -> void:
				w.player.input_locked = false
				w.player.cd_dash.ready_at = 0.0
				_stick(Vector2.RIGHT)
				Pad.press(&"dash"))
			_at(t + 0.05, func() -> void: Pad.release(&"dash"))
			_at(t + 0.5, func() -> void:
				_stick(Vector2.ZERO)
				w.player.input_locked = true)
		&"hurt", &"hurtbig":
			_at(t - 0.6, _clear)
			_at(t, func() -> void:
				var p := w.player
				w.hurt_player(p.max_hp * (0.3 if id == &"hurtbig" else 0.08), p.position + Vector2(90.0, -30.0), 60.0 if id == &"hurtbig" else 36.0, id == &"hurtbig"))
		&"frame":
			_at(t - 0.6, func() -> void:
				_clear()
				_dummy(Vector2(40.0, 60.0))
				_dummy(Vector2(-160.0, -140.0))
				_dummy(Vector2(150.0, 220.0)))
			_at(t, func() -> void:
				_swing(&"heavy", true, &"skill")
				w.fx.impact_frame(3))
		&"kit":
			_at(t - 0.6, func() -> void:
				_clear()
				_dummy(Vector2(120.0, -260.0)))
			_kit(t)
		&"load":
			_at(t - 0.6, func() -> void:
				_clear()
				for k in 30:
					_dummy(Vector2(-200.0 + 80.0 * float(k % 6), -160.0 + 70.0 * float(k / 6)), 3.0, &"grunt" if k % 3 != 0 else &"slime")
				_stats("load-idle", 0.5))
			_at(t, func() -> void:
				var h := _hit(&"heavy", false, &"skill")
				h.origin = Vector2(0.0, 300.0)
				w.strike_circle(Vector2.ZERO, 900.0, h)
				_stats("load-30-deaths", 0.9))
		&"rapid":
			_at(t - 0.6, func() -> void:
				_clear()
				w.player.position = Vector2(0.0, 180.0)
				for k in 5:
					_dummy(Vector2(-160.0 + 80.0 * float(k), -40.0)))
			_at(t, func() -> void:
				w.player.input_locked = false
				_circle = true
				_stats("rapid", 2.0))
			for k in 16:
				_at(t + 0.125 * float(k), func() -> void:
					var p := w.player
					w.fx.slash(p.chest(), -PI * 0.5, 80.0, 150.0, {"follow": p})
					var h := _hit(&"light")
					h.dir = Vector2.UP
					w.strike_circle(p.position, 600.0, h))
			_at(t + 2.05, func() -> void:
				_circle = false
				_stick(Vector2.ZERO)
				w.player.input_locked = true)
		_:
			push_warning("feelprobe: unknown scene '%s'" % id)


## Every effect call a job author uses, one after another, left to right and top to bottom.
func _kit(t: float) -> void:
	var fx := G.world.fx
	var p := G.world.player
	_at(t, func() -> void:
		fx.slash(Vector2(-200.0, -330.0), 0.0, 80.0, 150.0, {})
		fx.slash(Vector2(-40.0, -330.0), 0.0, 96.0, 190.0, {"col": Pal.NINJA, "thick": 26.0, "life": 0.16})
		fx.slash(Vector2(120.0, -330.0), PI, 90.0, 200.0, {"col": Pal.PIRATE, "thick": 30.0, "sweep": -1.0, "squash": 0.55, "life": 0.16})
		var pts := PackedVector2Array()
		for k in 9:
			var a := -2.2 + 0.36 * float(k)
			pts.append(Vector2(-200.0, -160.0) + Vector2(cos(a) * 90.0, sin(a) * 60.0 - float(k) * 4.0))
		fx.ribbon(pts, 18.0, Pal.CHAIN, 0.14))
	_at(t + 0.02, func() -> void:
		fx.impact(Vector2(-40.0, -170.0), Vector2.RIGHT, 0.0)
		fx.impact(Vector2(60.0, -170.0), Vector2.RIGHT, 1.0)
		fx.impact(Vector2(190.0, -170.0), Vector2.RIGHT, 2.0))
	_at(t + 0.04, func() -> void:
		fx.impact(Vector2(-180.0, 0.0), Vector2(1.0, -0.4), 3.0, Pal.DARK, Pal.CRIT)
		fx.impact(Vector2(20.0, 0.0), Vector2.RIGHT, 4.5, Pal.NINJA, Pal.LIGHT)
		fx.cut(Vector2(200.0, 0.0), Vector2(0.4, -1.0), 120.0, Pal.DARK, 9.0))
	_at(t + 0.06, func() -> void:
		fx.burst(Vector2(-180.0, 190.0), 80.0)
		fx.explosion(Vector2(10.0, 200.0), 80.0, false)
		fx.burst(Vector2(200.0, 190.0), 80.0, Pal.PIRATE, Pal.PIRATE_B, 0.16, 0.7))
	_at(t + 0.08, func() -> void:
		fx.trail(Vector2(-260.0, 330.0), Vector2(-170.0, 300.0), Pal.DARK, 8.0, 0.12)
		fx.thrust(Vector2(-120.0, 330.0), Vector2(20.0, 330.0), 16.0, Pal.DARK, 0.14)
		fx.bolt(Vector2(60.0, 300.0), Vector2(250.0, 350.0), Pal.NINJA_B, 6.0, 0.18)
		fx.line(Vector2(-260.0, 380.0), Vector2(-100.0, 380.0), Pal.DARK, 5.0, 0.14)
		fx.ring(Vector2(0.0, 400.0), 10.0, 70.0, 0.2, Pal.DARK, 5.0)
		fx.star(Vector2(200.0, 410.0), 40.0, 7, Pal.DARK, 0.12))
	_at(t + 0.1, func() -> void:
		fx.buff(p, Pal.PIRATE)
		fx.sparks(Vector2(-220.0, 450.0), Vector2.RIGHT, 8, Pal.DARK)
		fx.shards(Vector2(-60.0, 450.0), 8, Pal.DARK)
		fx.ink_burst(Vector2(80.0, 450.0), 8, Pal.DARK)
		fx.dust(Vector2(220.0, 460.0), 6, 120.0)
		fx.number(Vector2(-200.0, -420.0), 128.0, false)
		fx.number(Vector2(-60.0, -420.0), 512.0, true)
		fx.text(Vector2(120.0, -420.0), "대폭발!", Pal.DARK, 24))


# --- measurements ----------------------------------------------------------------------------------------

func _stats(label: String, sec: float) -> void:
	if _stats_until > 0.0:
		_report()
	_stats_label = label
	_stats_until = G.rt + sec
	_frames = 0
	_max_ms = 0.0
	_sum_ms = 0.0
	_frozen = 0
	_moved = 0.0
	_min_step = 9999.0
	_prev_pos = G.world.player.position
	_last_usec = Time.get_ticks_usec()


func _track() -> void:
	var now := Time.get_ticks_usec()
	var ms := float(now - _last_usec) / 1000.0
	_last_usec = now
	_frames += 1
	_sum_ms += ms
	_max_ms = maxf(_max_ms, ms)
	if G.dt <= 0.0:
		_frozen += 1
	_peak_dc = maxi(_peak_dc, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	_peak_parts = maxi(_peak_parts, G.world.fx._parts.size())
	_peak_shapes = maxi(_peak_shapes, G.world.fx._shapes.size() + G.world.fx._under_shapes.size())
	var step := G.world.player.position.distance_to(_prev_pos)
	_moved += step
	if _frames > 12:
		_min_step = minf(_min_step, step)
	_prev_pos = G.world.player.position
	if G.rt >= _stats_until:
		_report()


func _report() -> void:
	_stats_until = -1.0
	print("FEELPROBE %s frames=%d frozen=%d (%.1f%%) frame_ms avg=%.2f max=%.2f | hero moved=%.0fpx min_step=%.2fpx | peak parts=%d shapes=%d | draw_calls now=%d peak=%d" % [
		_stats_label, _frames, _frozen, 100.0 * float(_frozen) / maxf(float(_frames), 1.0),
		_sum_ms / maxf(float(_frames), 1.0), _max_ms, _moved, _min_step,
		_peak_parts, _peak_shapes,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), _peak_dc])
	_peak_dc = 0
	_peak_parts = 0
	_peak_shapes = 0


# --- watch mode: a real fight ------------------------------------------------------------------------------

func _watch_track() -> void:
	var w := G.world
	if w.player == null:
		return
	var fx := w.fx
	var now := Time.get_ticks_usec()
	var ms := float(now - _last_usec) / 1000.0
	_last_usec = now
	_frames += 1
	_sum_ms += ms
	_max_ms = maxf(_max_ms, ms)
	if w.frozen:
		_frozen += 1
		_run += 1
		_run_max = maxi(_run_max, _run)
	else:
		_run = 0
	var pl := w.player
	var step := pl.position.distance_to(_prev_pos)
	_prev_pos = pl.position
	if Pad.stick.length() > 0.5 and not pl.dead and pl.stun_t <= 0.0 and not pl.input_locked and step < 40.0:
		if w.frozen:
			_fz_n += 1
			_fz_sum += step
			if step < 0.05:
				_fz_stuck += 1
				if pl.acting() and float(pl.act.get("move", 0.2)) <= 0.001:
					_fz_root += 1
		elif pl.acting():
			_ac_n += 1
			_ac_sum += step
		else:
			_nm_n += 1
			_nm_sum += step
	_kick_max = maxf(_kick_max, fx.shake_offset.length())
	_peak_parts = maxi(_peak_parts, fx._parts.size())
	_peak_shapes = maxi(_peak_shapes, fx._shapes.size() + fx._under_shapes.size())
	_peak_texts = maxi(_peak_texts, fx._texts.size())
	if _stats_until < 0.0:
		_stats_until = G.rt + _watch
	if G.rt >= _stats_until:
		_tot_frames += _frames
		_tot_frozen += _frozen
		print("FEELWATCH t=%.1f frames=%d frozen=%d (%.1f%%, total %.1f%%) longest_freeze=%d frames | frame_ms avg=%.2f max=%.2f | kick_max=%.1fpx | peak parts=%d shapes=%d texts=%d | enemies=%d | hero px/frame with stick: running %.2f, mid-attack %.2f, frozen %.2f (%d frames, %d stuck, %d of them rooted by the attack itself)" % [
			G.rt, _frames, _frozen, 100.0 * float(_frozen) / maxf(float(_frames), 1.0),
			100.0 * float(_tot_frozen) / maxf(float(_tot_frames), 1.0), _run_max,
			_sum_ms / maxf(float(_frames), 1.0), _max_ms, _kick_max, _peak_parts, _peak_shapes, _peak_texts, w.enemies.size(),
			_nm_sum / maxf(float(_nm_n), 1.0), _ac_sum / maxf(float(_ac_n), 1.0), _fz_sum / maxf(float(_fz_n), 1.0), _fz_n, _fz_stuck, _fz_root])
		_stats_until = G.rt + _watch
		_frames = 0
		_frozen = 0
		_sum_ms = 0.0
		_max_ms = 0.0
		_run_max = 0
		_kick_max = 0.0
		_peak_parts = 0
		_peak_shapes = 0
		_peak_texts = 0
