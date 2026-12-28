extends Node
## MOTION SHEET — the animator's dev tool. It plays a move of a job on the REAL Player (same
## blending, free legs, secondary motion, smears and hitstop as in the game) and
##   (a) writes a CONTACT SHEET: every 60 fps frame side by side, large, on white, numbered, with a
##       ground line, ground ticks (they scroll with the hero: a planted foot must travel with
##       them) and, at the bottom, an onion strip with the paths of head / hands / feet (the dots
##       are the frames: their spacing is the timing);
##   (b) or plays the moves in place, large, on white, for recording with --rec.
##
## USAGE (always with --fixed: one rendered frame = one 1/60 s world step)
##   PROJ=$PROJ RES=720x1280 run.sh 90 --gfx -- --noui --fixed --tool=motion_sheet \
##        --ms=idle,run,basic0,basic1,basic2 --ms-out=$OUT/sheets [options]
##   -> $OUT/sheets/<job>_<move>.png, then the game quits.
##
##   --ms=LIST        moves, comma separated:
##                      idle[:frames]   run[:frames]   runstop (start, run, stop)   turn
##                      dash   hurt (struck from the front)   hurtback   death
##                      basicN (the job's basic(N))   combo (all basics chained at their cancel points)
##                      win   the job's win gesture (Job.win_clip) as the Director starts it: the contact sheet
##                        (what a prop does is drawn as of each frame; what is simulated — a chain, a cloth —
##                        and the effects are not on it: look at winreal for those)
##                      open  the job's opening gesture (Job.open_clip), the same way; openreal[:box] on the real screen
##                      winreal[:box]  the same gesture on the REAL SCREEN, --ms-every=N (2): every Nth frame,
##                        a `box` px square that follows the hero (default 300) -> <job>_winreal.png
##                      skill   sub   clip:NAME[:seconds] (a `static var NAME` clip of the job script)
##                      live:SEC[:frames]  the REAL game from real time SEC, nothing staged: run it with
##                        --bot --stage=N [--job=..] instead of --ms-job (the hero as it fights, turns,
##                        gets hit; each cell is labelled with what it was doing)
##                      game:SEC[:frames[:box]]  the REAL SCREEN from real time SEC: consecutive
##                        frames of the game as the player sees it (effects, enemies, the court),
##                        cropped to a `box` px square that follows the hero (default 96 frames, 200 px).
##                        Run it like live:, without --noui if the HUD should be in the picture.
##                        -> <job>_game-SEC.png, 8 frames per row, read left to right.
##                        --ms-press=dash@8 presses a pad button on that frame of the strip (for 8
##                        frames): the dash, a skill, as it looks in the middle of a real fight.
##                      bench  no sheet: prints the script cost of Rig.follow + Rig.solve and of
##                        Rig.draw per figure (run cycle poses), next to 19 plain Ink strokes
##   --ms-job=ID      novice (default) | chain | ninja | pirate      --ms-awake  awaken the job first
##   --ms-out=DIR     where the PNGs go (default user://sheets)
##   --ms-scale=2     figure scale on the sheet          --ms-cols=8   frames per row
##   --ms-cell=W,H,F  cell size in figure px and where the feet stand in it (fraction of H); default
##                    190,152,0.88. A job with a long reach (the chain) needs e.g. 420,400,0.62
##   --ms-move=X,Y    hold the stick during the move (e.g. 1,0: attack while running = free legs)
##   --ms-aim=X,Y     aim direction of basics / skills (default: straight ahead; try 0.7,-0.7)
##   --ms-post=14     frames kept after an action ends (the settle)
##   --ms-aspd=2.5    attack speed of the staged hero (basics get that much shorter)
##   --ms-speed=400   run speed of the staged hero in px/s (foot-slide checks)
##   --ms-play        do not write sheets: loop the moves in the window, big, in place, on white.
##                    Record with:  --ms-play --rec=$OUT/rec --rec-at=0.6 --rec-len=3
##                    then  tools/clip.sh $OUT/rec $OUT/move.mp4 60   (or out.gif 30 "" 360)
##
## READING A SHEET. The number is the 60 fps frame of WORLD time; "x3" = 3 rendered frames went by
## during it (hitstop or slow motion: the last of them is shown); a red figure = the hurt flash; a red dot = a gameplay event of the action fired on that frame (the
## hit: the fist / blade must have ARRIVED there). Ask of every strike: a wind-up frame the other
## way? the strike in 2-4 frames? a smear? an overshoot? a hold? a settle longer than the strike?
## If the sheet looks like evenly spaced in-betweens between two poses, it is not done.

const BG := Color.WHITE
const DOT := [Rig.J_HEAD, Rig.J_HA_F, Rig.J_HA_B, Rig.J_FT_F, Rig.J_FT_B]


class Snap:
	var j := Rig.Joints.new()
	var face := 1.0
	var sq := Vector2.ONE
	var off := Vector2.ZERO          # world displacement since the move started
	var z := 0.0
	var n := 0                       # 60 fps frame number within the move
	var held := 1                    # rendered frames this drawing stayed up
	var ev := false                  # an action event fired
	var red := false                 # drawn in the hit-flash colour
	var gone := false                # cloaked (not drawn)
	var win := -1.0                  # how far the win gesture is (Job.win_shown)
	var open := -1.0                 # ... and the opening one
	var tag := ""                    # what the hero was doing (action id / run / idle / hurt / dead)


class View:
	extends Node2D
	var paint: Callable

	func _draw() -> void:
		paint.call(self)


var p: Player
var _moves: PackedStringArray
var _out_dir := "user://sheets"
var _k := 2.0
var _cols := 8
var _cell_px := Vector2(190.0, 152.0)
var _cell_feet := 0.88
var _post := 14
var _stick := Vector2.ZERO
var _aim := Vector2.ZERO
var _play := false
var _snaps: Array[Snap] = []
var _start := Vector2.ZERO
var _n := 0
var _acc := 0.0
var _ev_seen := 0
var _act_seen := 0
var _title := ""
var _live: View = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a: Dictionary = G.args
	_moves = String(a.get("ms", "idle")).split(",", false)
	_out_dir = String(a.get("ms-out", _out_dir))
	_k = float(a.get("ms-scale", "2"))
	_cols = maxi(1, int(a.get("ms-cols", "8")))
	var cell_arg := String(a.get("ms-cell", "")).split(",", false)
	if cell_arg.size() >= 2:
		_cell_px = Vector2(maxf(float(cell_arg[0]), 60.0), maxf(float(cell_arg[1]), 60.0))
		if cell_arg.size() >= 3:
			_cell_feet = clampf(float(cell_arg[2]), 0.2, 0.98)
	_post = int(a.get("ms-post", "14"))
	_stick = _vec(String(a.get("ms-move", "")))
	_aim = _vec(String(a.get("ms-aim", "")))
	_play = a.has("ms-play")
	if G.fixed_dt <= 0.0:
		push_warning("motion_sheet: run with --fixed (one rendered frame = one 1/60 s step)")
	_main.call_deferred()


func _vec(s: String) -> Vector2:
	var parts := s.split(",", false)
	if parts.size() < 2:
		return Vector2.ZERO
	return Vector2(float(parts[0]), float(parts[1]))


func _frame() -> void:
	await get_tree().process_frame


func _main() -> void:
	await _frame()
	await _frame()
	p = G.world.player
	var staged := false
	for mv in _moves:
		staged = staged or not (mv.begins_with("live") or mv.begins_with("game"))
	if staged:
		_quiet()
		var job_id := StringName(String(G.args.get("ms-job", "novice")))
		if job_id != &"novice":
			var jb := JobDB.create(job_id)
			if jb != null:
				p.set_job(jb)
		if G.args.has("ms-awake"):
			p.job.awaken(p)
			p.awakened = true
		G.cheat_invincible = false
		for pair: Array in [["ms-aspd", &"aspd"], ["ms-speed", &"move"]]:
			if G.args.has(pair[0]):
				p.stats.base[pair[1]] = float(G.args[pair[0]])
				p.stats._dirty = true
	if _play:
		_open_live()
	DirAccess.make_dir_recursive_absolute(_out_dir)
	while true:
		for mv in _moves:
			_title = "%s  %s" % [p.job.id, mv]
			await _perform(mv)
			if not _play and not mv.begins_with("bench") and not mv.begins_with("game") and not mv.begins_with("winreal") and not mv.begins_with("openreal"):
				await _save_sheet("%s/%s_%s.png" % [_out_dir, p.job.id, mv.replace(":", "-")])
		if not _play:
			break
	print("MS done")
	get_tree().quit()


## Empty the stage: no director, no enemies, no effects left over.
func _quiet() -> void:
	var d: Director = G.dir
	d.phase = Director.Phase.IDLE
	d._auto_at = -1.0
	d._hold = false                     # (the face-off of the run behind the sheet keeps the input locked)
	d._show_info = {}
	G.world.clear_all()
	G.world.hitstop = 0.0
	G.world.time_scale = 1.0
	G.world.paused = false
	G.world._slow.clear()
	G.fx.clear()
	G.fx.dim(0.0)
	p.input_locked = false
	if p.dead:
		p.dead = false
	p.hp = p.max_hp
	p.stun_t = 0.0
	p.push = Vector2.ZERO
	p.invuln_until = 0.0
	p.mercy_until = 0.0
	p.cd_dash.reset()
	p.cd_skill.reset()
	p.cd_sub.reset()


func _hold_stick(v: Vector2) -> void:
	Pad.set_touch_stick(v, true)
	Pad.bot_stick = v


## Put the hero at a start point, let it settle into its idle, then start capturing.
func _reset_at(at: Vector2, face: int = 1) -> void:
	_quiet()
	_hold_stick(Vector2.ZERO)
	p.cancel_action()
	p.position = at
	p.vel = Vector2.ZERO
	p.facing = face
	p.aim = Vector2(face, 0)
	for i in 26:
		await _frame()
	_snaps.clear()
	_start = p.position
	_n = 0
	_acc = 0.0
	_ev_seen = p._ev_i
	_act_seen = p._act_serial


## Advance `frames` rendered frames, capturing one drawing per 1/60 s of WORLD time.
func _roll(frames: int) -> void:
	for i in frames:
		await _frame()
		_capture()


func _capture() -> void:
	var fired := false
	if p._act_serial != _act_seen:
		_act_seen = p._act_serial
		_ev_seen = 0
	if p._ev_i > _ev_seen:
		fired = true
	_ev_seen = p._ev_i
	_acc += G.dt
	var s: Snap
	if _acc < 1.0 / 60.0 - 0.0005 and not _snaps.is_empty():
		# hitstop / slow motion: less than 1/60 s of world time passed. Keep the drawing, count the
		# frame, but show what is on screen NOW (a hit snaps the pose while the world is frozen).
		s = _snaps[_snaps.size() - 1]
		s.held += 1
		s.ev = s.ev or fired
	else:
		_acc = 0.0
		s = Snap.new()
		s.n = _n
		s.ev = fired
		_n += 1
		_snaps.append(s)
	s.j.snapshot_from(p._dead_figure() if p.dead else p.j)
	s.face = p.draw_face()
	s.sq = Vector2.ONE               # the Player bends the pose for its squash, not the canvas
	s.off = p.position - _start
	s.z = p.z
	s.red = p.flash > 0.0
	s.gone = p.cloaked
	s.win = p.act_frac() if p.winning() and not p.opening() else -1.0
	s.open = p.act_frac() if p.opening() else -1.0
	if p.dead:
		s.tag = "dead"
	elif p.stun_t > 0.0:
		s.tag = "hurt"
	elif p.acting():
		s.tag = String(p.act.get("id", &"act")) + ("  +run" if p.free_legs() and p.vel.length() > 30.0 else "")
	else:
		s.tag = "run" if p.vel.length() > 30.0 else "idle"


func _perform(mv: String) -> void:
	var parts := mv.split(":", false)
	var kind := parts[0]
	var arg := parts[1] if parts.size() > 1 else ""
	var left := Vector2(Cfg.ARENA.position.x + 50.0, 120.0)
	var mid := Vector2(0.0, 120.0)
	match kind:
		"live":
			var at := float(arg) if arg != "" else 3.0
			while G.rt < at:
				await _frame()
			_snaps.clear()
			_start = p.position
			_n = 0
			_acc = 0.0
			_ev_seen = p._ev_i
			_act_seen = p._act_serial
			await _roll(int(parts[2]) if parts.size() > 2 else 96)
			return
		"game":
			var at2 := float(arg) if arg != "" else 3.0
			while G.rt < at2:
				await _frame()
			await _game_strip(int(parts[2]) if parts.size() > 2 else 96, int(parts[3]) if parts.size() > 3 else 200,
				"%s/%s_%s.png" % [_out_dir, p.job.id, mv.replace(":", "-")])
			return
		"bench":
			await _reset_at(left)
			_hold_stick(Vector2.RIGHT)
			await _roll(48)
			_hold_stick(Vector2.ZERO)
			await _bench()
			return
		"idle":
			await _reset_at(mid)
			await _roll(int(arg) if arg != "" else 64)
		"run":
			await _reset_at(left)
			_hold_stick(Vector2.RIGHT)
			for i in 22:
				await _frame()
			_start = p.position
			await _roll(int(arg) if arg != "" else 30)
		"runstop":
			await _reset_at(left)
			await _roll(3)
			_hold_stick(Vector2.RIGHT)
			await _roll(21)
			_hold_stick(Vector2.ZERO)
			await _roll(28)
		"turn":
			await _reset_at(left)
			_hold_stick(Vector2.RIGHT)
			for i in 20:
				await _frame()
			_start = p.position
			await _roll(5)
			_hold_stick(Vector2.LEFT)
			await _roll(19)
		"dash":
			await _reset_at(left if _stick == Vector2.ZERO else Vector2(-200.0, 120.0))
			_hold_stick(_stick)
			await _roll(3)
			Pad.press(&"dash")
			await _roll(11)
			Pad.release(&"dash")
			_hold_stick(Vector2.ZERO)
			await _roll(22)
		"hurt", "hurtback":
			await _reset_at(mid)
			await _roll(2)
			var side := 70.0 if kind == "hurt" else -70.0
			G.world.hurt_player(6.0, p.position + Vector2(side * p.facing, 0.0), 40.0, false)
			await _roll(60)
		"death":
			await _reset_at(mid)
			await _roll(2)
			G.world.hurt_player(99999.0, p.position + Vector2(70.0 * p.facing, 0.0), 60.0, true)
			await _roll(190)
		"combo":
			await _reset_at(left if _stick != Vector2.ZERO else mid)
			_hold_stick(_stick)
			await _roll(3)
			for i in p.job.combo_len:
				_start_act(p.job.basic(p, i))
				while p.acting() and (i == p.job.combo_len - 1 or p.act_frac() < float(p.act.get("cancel", 0.7))):
					await _roll(1)
			await _roll(_post)
		"win", "open":
			await _reset_at(mid)
			await _roll(3)
			_start_win(kind == "open")
			while p.acting():
				await _roll(1)
			await _roll(_post)
		"winreal", "openreal":
			await _reset_at(mid)
			_start_win(kind == "openreal")
			var every := maxi(1, int(G.args.get("ms-every", "2")))
			await _game_strip(int(ceil((p.act_dur * 60.0 + _post) / float(every))), int(arg) if arg != "" else 300,
				"%s/%s_%s.png" % [_out_dir, p.job.id, kind], every)
			return
		"skill", "sub":
			await _reset_at(mid)
			_hold_stick(_stick)
			await _roll(3)
			var a: Dictionary = p.job.skill(p) if kind == "skill" else (p.sub_skill.cast.call(p) if not p.sub_skill.is_empty() else {})
			if a.is_empty():
				push_warning("motion_sheet: %s gave no action" % kind)
			else:
				p.cast_id += 1
				_start_act(a)
				while p.acting():
					await _roll(1)
			await _roll(_post)
		"clip":
			await _reset_at(mid)
			await _roll(3)
			var c: Variant = p.job.get_script().get(parts[1]) if parts.size() > 1 else null
			if c is Array:
				var sec := float(parts[2]) if parts.size() > 2 else 0.4
				_start_act({"id": &"ms_clip", "kind": &"other", "dur": sec, "clip": c, "move": 0.0, "aim": "keep", "aim_pose": 0.0, "cancel": 2.0})
				while p.acting():
					await _roll(1)
			else:
				push_warning("motion_sheet: no static clip '%s' on %s" % [arg, p.job.id])
			await _roll(_post)
		_:
			if kind.begins_with("basic"):
				await _reset_at(left if _stick != Vector2.ZERO else mid)
				_hold_stick(_stick)
				if _stick != Vector2.ZERO:
					for i in 20:
						await _frame()
					_start = p.position
				await _roll(3)
				_start_act(p.job.basic(p, int(kind.trim_prefix("basic"))))
				while p.acting():
					await _roll(1)
				await _roll(_post)
			else:
				push_warning("motion_sheet: unknown move '%s'" % mv)
	_hold_stick(Vector2.ZERO)


func _start_win(open: bool = false) -> void:
	var a := p.job.open_clip() if open else p.job.win_clip()
	if a.is_empty():
		push_warning("motion_sheet: %s has no %s gesture" % [p.job.id, "opening" if open else "win"])
	p.start_win(a)
	_act_seen = p._act_serial
	_ev_seen = 0


func _start_act(a: Dictionary) -> void:
	if a.is_empty():
		return
	p.start_action(a)
	if _aim != Vector2.ZERO:
		p.aim = _aim.normalized()
		p.face_dir(p.aim)
	_act_seen = p._act_serial
	_ev_seen = 0


# --- the real screen, frame by frame ------------------------------------------------------------------

## Consecutive frames of the real viewport, each cropped to a box that follows the hero.
func _game_strip(frames: int, box: int, path: String, every: int = 1) -> void:
	var cols := 8
	var rows := int(ceil(float(frames) / float(cols)))
	var gap := 2
	var sheet := Image.create((box + gap) * cols + gap, (box + gap) * rows + gap, false, Image.FORMAT_RGB8)
	sheet.fill(Pal.MID)
	var press := String(G.args.get("ms-press", "")).split("@", false)
	var press_at := int(press[1]) if press.size() > 1 else 8
	for i in frames:
		if press.size() > 0 and i == press_at:
			Pad.press(StringName(press[0]))
		elif press.size() > 0 and i == press_at + 8:
			Pad.release(StringName(press[0]))
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var px := float(img.get_width()) / get_viewport().get_visible_rect().size.x      # (the window may be finer than the game)
		var c: Vector2 = p.get_global_transform_with_canvas().origin * px
		var zoom: float = p.get_global_transform_with_canvas().get_scale().y * px
		c.y -= 48.0 * zoom
		var x0 := clampi(int(c.x) - box / 2, 0, maxi(img.get_width() - box, 0))
		var y0 := clampi(int(c.y) - box / 2, 0, maxi(img.get_height() - box, 0))
		var w := mini(box, img.get_width())
		var h := mini(box, img.get_height())
		sheet.blit_rect(img, Rect2i(x0, y0, w, h), Vector2i(gap + (box + gap) * (i % cols), gap + (box + gap) * (i / cols)))
		if every > 1:                     # (the wait for the next drawing is a frame of its own)
			for skip in every:
				await _frame()
	var err := sheet.save_png(path)
	print("MS game %s frames=%d box=%d err=%d" % [path, frames, box, err])


# --- cost ---------------------------------------------------------------------------------------------

var _bench_us := PackedFloat64Array([0.0, 0.0, 0.0])


## Script-side cost per figure (the GPU side is not measured here): pose springs + solve, the
## figure's draw calls, and for scale the same number of plain strokes an unshaded 9-bone figure
## with an edge needs.
func _bench() -> void:
	var reps := 40
	var n := _snaps.size()
	var mo := Rig.Motion.new()
	var ps := Rig.new_pose()
	var out := Rig.new_pose()
	var jj := Rig.Joints.new()
	var style: Dictionary = p.job.run_style
	var t0 := Time.get_ticks_usec()
	for r in reps * n:
		Rig.run(ps, p.job.stance, float(r) * 0.21, style)
		Rig.follow(mo, ps, out, 1.0 / 60.0)
		Rig.solve(out, jj, 1.0, 1.0 / 60.0)
	var solve_us := float(Time.get_ticks_usec() - t0) / float(reps * n)
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var view := View.new()
	view.material = Ink.mat()
	view.paint = func(ci: CanvasItem) -> void:
		var quads := 0
		var a := Time.get_ticks_usec()
		for r in reps:
			for sn in _snaps:
				ci.draw_set_transform(Vector2(256, 400), 0.0, Vector2.ONE)
				Rig.draw(ci, sn.j, Pal.DARK, Pal.LIGHT, 2.0, Pal.LIGHT, -1.0, Rig.HEAD_RING)
				for part in 5:
					quads += Rig._cnt[part] - 1
		var b := Time.get_ticks_usec()
		for r in reps:
			for sn in _snaps:
				for i in 19:
					Ink.seg(ci, Vector2(200 + i, 100), Vector2(260, 300 + i), 6.0, Pal.DARK)
		var c := Time.get_ticks_usec()
		_bench_us[0] = float(b - a) / float(reps * n)
		_bench_us[1] = float(c - b) / float(reps * n)
		_bench_us[2] = float(quads) / float(reps * n)
	vp.add_child(view)
	for i in 3:
		await RenderingServer.frame_post_draw
	print("MS bench figures=%d  follow+solve=%.1f us  draw=%.1f us  (19 plain strokes=%.1f us)  curve quads/figure=%.1f ink, x2 with the halo pass" % [
		reps * n, solve_us, _bench_us[0], _bench_us[1], _bench_us[2]])
	vp.queue_free()
	await _frame()


# --- drawing ------------------------------------------------------------------------------------------

func _fig(ci: CanvasItem, j: Rig.Joints, at: Vector2, k: float, face: float, sq: Vector2, col: Color) -> void:
	ci.draw_set_transform(at, 0.0, Vector2(face * sq.x * k, sq.y * k))
	p.job.draw_back(ci, j)
	var list: Array = p._hooks.get(&"draw_back", [])
	for entry in list:
		entry[1].call(ci, j)
	Rig.draw(ci, j, col, BG, 2.0, BG, -1.0, Rig.HEAD_RING)
	p.job.draw_front(ci, j)
	if p.sub_job != null:
		p.sub_job.draw_accessory(ci, j)
	list = p._hooks.get(&"draw_front", [])
	for entry in list:
		entry[1].call(ci, j)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ground(ci: CanvasItem, x0: float, x1: float, y: float, cx: float, world_x: float, k: float) -> void:
	Ink.seg(ci, Vector2(x0, y), Vector2(x1, y), 2.0, Pal.a(Pal.MID, 0.45))
	var gap := 40.0 * k
	var x := cx - fposmod(world_x * k, gap)
	while x > x0 + 4.0:
		x -= gap
	x += gap
	while x < x1 - 4.0:
		Ink.seg(ci, Vector2(x, y), Vector2(x, y + 5.0 * k), 2.0, Pal.a(Pal.MID, 0.45))
		x += gap


func _cell() -> Vector2:
	return _cell_px * _k


func _save_sheet(path: String) -> void:
	var cell := _cell()
	var n := _snaps.size()
	var rows := int(ceil(float(n) / float(_cols)))
	var head := 44.0
	var size := Vector2i(int(cell.x * _cols), int(head + cell.y * rows + cell.y * 1.25))
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var view := View.new()
	view.material = Ink.mat()
	view.paint = _paint_sheet
	vp.add_child(view)
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var err := img.save_png(path)
	print("MS sheet %s frames=%d size=%dx%d err=%d" % [path, n, size.x, size.y, err])
	vp.queue_free()
	await _frame()


func _paint_sheet(ci: CanvasItem) -> void:
	var cell := _cell()
	var n := _snaps.size()
	var rows := int(ceil(float(n) / float(_cols)))
	var head := 44.0
	var font := G.font_text
	ci.draw_rect(Rect2(0, 0, cell.x * _cols, head + cell.y * (rows + 1.25)), BG)
	ci.draw_string(font, Vector2(14, 31), "%s   %d frames @60fps   scale x%.1f" % [_title, n, _k], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Pal.DARK)
	for i in n:
		var s: Snap = _snaps[i]
		var o := Vector2(cell.x * (i % _cols), head + cell.y * (i / _cols))
		var feet := o + Vector2(cell.x * 0.5, cell.y * _cell_feet)
		ci.draw_rect(Rect2(o, cell), Pal.a(Pal.MID, 0.12), false, 1.0)
		_ground(ci, o.x + 6.0, o.x + cell.x - 6.0, feet.y, feet.x, s.off.x, _k)
		var label := "%02d" % s.n
		if s.held > 1:
			label += "  x%d" % s.held
		ci.draw_string(font, o + Vector2(10, 26), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Pal.MID)
		if s.tag != "" and (i == 0 or _snaps[i - 1].tag != s.tag):
			ci.draw_string(font, o + Vector2(10, 46), s.tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Pal.a(Pal.MID, 0.75))
		if s.ev:
			Ink.disc(ci, o + Vector2(cell.x - 22.0, 20.0), 8.0, Pal.DANGER)
		p.job.win_shown = s.win
		p.job.open_shown = s.open
		if not s.gone:
			_fig(ci, s.j, feet + Vector2(0.0, -s.z * _k), _k, s.face, s.sq, Pal.HURT if s.red else Pal.DARK)
	p.job.win_shown = -1.0
	p.job.open_shown = -1.0
	# onion strip: every frame at its true displacement, the last one solid; paths of head / hands / feet
	var o2 := Vector2(0.0, head + cell.y * rows)
	var h2 := cell.y * 1.25
	var w2 := cell.x * _cols
	ci.draw_rect(Rect2(o2, Vector2(w2, h2)), Pal.a(Pal.MID, 0.12), false, 1.0)
	if n == 0:
		return
	var min_x := 0.0
	var max_x := 0.0
	for s2: Snap in _snaps:
		min_x = minf(min_x, s2.off.x)
		max_x = maxf(max_x, s2.off.x)
	var k2 := minf(_k * 1.15, (w2 - 260.0) / maxf(max_x - min_x + 180.0, 1.0))
	var base := o2 + Vector2(w2 * 0.5 - (min_x + max_x) * 0.5 * k2, h2 * 0.9)
	_ground(ci, 8.0, w2 - 8.0, base.y, base.x, 0.0, k2)
	for i in n:
		var s3: Snap = _snaps[i]
		if s3.gone:
			continue
		var at := base + Vector2(s3.off.x, -s3.z) * k2
		var last := i == n - 1
		ci.draw_set_transform(at, 0.0, Vector2(s3.face * s3.sq.x * k2, s3.sq.y * k2))
		Rig.draw_flat(ci, s3.j, Pal.a(Pal.DARK, 1.0 if last else 0.13), -1.0, Rig.HEAD_RING)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for di in DOT.size():
		var col: Color = [Pal.DANGER, Pal.CHAIN, Pal.NINJA, Pal.PIRATE, Pal.HEAL][di]
		var prev := Vector2.ZERO
		for i in n:
			var s4: Snap = _snaps[i]
			var q := s4.j.p[DOT[di]]
			var pt := base + Vector2(s4.off.x + q.x * s4.face * s4.sq.x, q.y * s4.sq.y - s4.z) * k2
			if i > 0:
				Ink.seg(ci, prev, pt, 1.5, Pal.a(col, 0.7))
			Ink.disc(ci, pt, 2.6, col)
			prev = pt


# --- play in place (for --rec) ---------------------------------------------------------------------------

func _open_live() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_live = View.new()
	_live.material = Ink.mat()
	_live.paint = _paint_live
	layer.add_child(_live)


func _process(_delta: float) -> void:
	if _live != null:
		_live.queue_redraw()


func _paint_live(ci: CanvasItem) -> void:
	var vs := get_viewport().get_visible_rect().size
	ci.draw_rect(Rect2(Vector2.ZERO, vs), BG)
	if p == null:
		return
	var k := minf(vs.x / 250.0, vs.y / 300.0)
	var feet := Vector2(vs.x * 0.5, vs.y * 0.62)
	_ground(ci, 0.0, vs.x, feet.y, feet.x, p.position.x, k)
	ci.draw_string(G.font_text, Vector2(18, 40), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Pal.MID)
	if p.cloaked:
		return
	var j := p._dead_figure() if p.dead else p.j
	_fig(ci, j, feet + Vector2(0.0, -p.z * k), k, p.draw_face(), Vector2.ONE, Pal.HURT if p.flash > 0.0 else Pal.DARK)
