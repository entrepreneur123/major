class_name Feel
## The hit-feel table: ONE place that decides how every class of hit answers, so the whole game
## feels like one game. A job only picks a class per hit (Hit.feel); everything else — the freeze,
## the blink, the starburst, the camera kick, the number, the sound — happens here.
##
##   stop    seconds the world freezes, once per strike (60 fps: 0.017 = one frame)
##   kick    camera kick in px along the hit
##   knock   default knockback slide in px (Hit.knock >= 0 overrides)
##   squash  how far the victim is flattened along the hit (0..0.4)
##   power   size of the impact drawing: 0 light · 1 medium · 2 heavy (crit +1, kill +1, big hit +0.5..1)
##   style   &"star" starburst · &"cut" blade mark · &"flick" small flash · &"none" nothing per victim
##   zoom    camera zoom punch
##   num     damage number size
##   sfx     impact sound
##   haptic  0 none | >0 = milliseconds of buzz (heavy hits only; kills and hurt have their own)
##   shake / sparks / star   kept for content that reads the old columns (Feel.row(id).shake)
##
## Escalation is automatic: crits, kills, hits that take a big bite out of the victim and multi-kills
## get more spikes, a ring and a stronger kick; a skill that kills three at once and an elite's death
## get an impact frame (auto_frame). Nothing here needs job code.
##
## CALM WHERE IT REPEATS, LOUD WHERE HE PRESSED. A basic attack lands two or three times a second all
## fight long: its weight is in the freeze, the squash and the sound; the camera hardly answers it and
## the screen never does. The kick, the zoom and the graphic frame belong to skills, elites and the
## end of a round. (Asked for after 0.11: "too hectic, I cannot see where I am".)
##
## WHOSE HAND IT WAS: the main job's own basics and skills are answered through its row in Touch —
## its own mark instead of the burst, and its own share of the stop, the kick, the squash and the
## slide below. Everything else in the game gets the plain answer of this table.
##
## Budgets (so it never turns sticky or sick): the freeze is paid from a small refilling pool in
## World.add_hitstop and the biggest request of a frame wins; basic attacks freeze less the faster
## the hero attacks; the camera kick is budgeted in Fx.kick; impact frames, haptics and per-frame
## drawings are rate-limited.

const TABLE := {
	&"light":  {"stop": 0.034, "kick": 2.4, "knock": 12.0, "squash": 0.16, "power": 0.0, "style": &"star", "zoom": 0.0, "num": 24, "sfx": &"hit_light", "haptic": 0, "shake": 0.15, "sparks": 5, "star": 26.0},
	&"medium": {"stop": 0.058, "kick": 4.2, "knock": 26.0, "squash": 0.22, "power": 1.0, "style": &"star", "zoom": 0.0, "num": 26, "sfx": &"hit_medium", "haptic": 0, "shake": 0.22, "sparks": 7, "star": 34.0},
	&"heavy":  {"stop": 0.116, "kick": 9.5, "knock": 64.0, "squash": 0.32, "power": 2.0, "style": &"star", "zoom": 0.03, "num": 30, "sfx": &"hit_heavy", "haptic": 14, "shake": 0.42, "sparks": 11, "star": 52.0},
	&"blade":  {"stop": 0.040, "kick": 2.8, "knock": 14.0, "squash": 0.16, "power": 0.4, "style": &"cut", "zoom": 0.0, "num": 24, "sfx": &"hit_blade", "haptic": 0, "shake": 0.16, "sparks": 6, "star": 0.0},
	&"blade_heavy": {"stop": 0.100, "kick": 8.5, "knock": 42.0, "squash": 0.3, "power": 2.0, "style": &"cut", "zoom": 0.028, "num": 30, "sfx": &"hit_heavy", "haptic": 14, "shake": 0.38, "sparks": 11, "star": 0.0},
	&"skill":  {"stop": 0.075, "kick": 6.5, "knock": 32.0, "squash": 0.26, "power": 1.6, "style": &"star", "zoom": 0.02, "num": 28, "sfx": &"hit_heavy", "haptic": 12, "shake": 0.35, "sparks": 8, "star": 40.0},
	&"shot":   {"stop": 0.017, "kick": 1.6, "knock": 18.0, "squash": 0.14, "power": 0.0, "style": &"flick", "zoom": 0.0, "num": 24, "sfx": &"hit_shot", "haptic": 0, "shake": 0.12, "sparks": 5, "star": 24.0},
	&"blast":  {"stop": 0.100, "kick": 10.0, "knock": 120.0, "squash": 0.3, "power": 1.0, "style": &"none", "zoom": 0.035, "num": 30, "sfx": &"hit_heavy", "haptic": 16, "shake": 0.45, "sparks": 8, "star": 0.0},
	&"proc":   {"stop": 0.0, "kick": 0.8, "knock": 0.0, "squash": 0.08, "power": 0.0, "style": &"flick", "zoom": 0.0, "num": 20, "sfx": &"", "haptic": 0, "shake": 0.05, "sparks": 3, "star": 0.0},
	&"dot":    {"stop": 0.0, "kick": 0.0, "knock": 0.0, "squash": 0.0, "power": 0.0, "style": &"none", "zoom": 0.0, "num": 18, "sfx": &"", "haptic": 0, "shake": 0.0, "sparks": 0, "star": 0.0},
}

const CRIT_STOP := 0.025          # a crit holds the frame a little longer
const KILL_STOP := 0.075          # a kill by a direct hit freezes at least this long
const MULTI_STOP := 0.008         # per extra target of the same strike (max 3)
const BASIC_KICK := 0.5           # basic attacks land two or three times a second: they get half the kick of the table ...
const BASIC_KICK_CAP := 3.5       # ... and they and procs never kick the camera harder than this
const FRAME_GAP := 5.0            # seconds between two automatic impact frames: an accent, not the light of the room
const DRAWN_HITS := 3             # bodies of one strike that get a drawing of their own (crits and kills always do)
const MULTI_WINDOW := 0.3         # kills this close together count as one multi-kill
const BUZZ_GAP := 0.22            # haptics: at most ~4 per second
const POP_LEAD := 0.033           # head start of a thrown body's clock (World pops it at 0.15 s)

static var _acc_dir: Vector2 = Vector2.ZERO     # sum of the hit directions of the strike being resolved
static var _acc_at: Vector2 = Vector2.ZERO      # where its strongest hit landed
static var _acc_pow: float = -1.0
static var _acc_kills: int = 0
static var _frame_rt: float = -9.0
static var _multi_t: float = -9.0
static var _multi_n: int = 0
static var _buzz_rt: float = -9.0
static var _kill_rt: float = -9.0
static var _die_frame: int = -1
static var _die_n: int = 0
static var _flash_frame: int = -1
static var _flash_n: int = 0          # bodies painted solid by blows of this frame


## THE HEAT OF THE RUN, 0..3: how long the hero's running combo is (the HUD's own counter:
## 8 / 20 / 40 hits in a row). The kit reads it (Fx.impact, Fx.pop): the hotter the run, the bigger
## the same hit is drawn, the more lobes its burst has and the further its petals fly; from 3
## every kill puffs a size bigger. It costs no extra
## freeze and nothing it adds is drawn over a figure — a late run looks wilder, never less clear.
const HEAT_AT: Array[int] = [8, 20, 40]
## ... and how far the run has come: a combo of 40 is reached in the first round, so the combo alone
## would make round 1 as loud as round 15. Heat 2 opens at round 4, heat 3 at round 9.
const HEAT_STAGE: Array[int] = [4, 9]


static func tier() -> int:
	var p := G.player
	if p == null or p.dead:
		return 0
	var c := p.combo_hits
	if c < HEAT_AT[0]:
		return 0
	var top := 3
	var w := G.world
	if w != null and w.stage < HEAT_STAGE[1]:
		top = 1 if w.stage < HEAT_STAGE[0] else 2
	if c < HEAT_AT[1]:
		return 1
	return mini(top, 2 if c < HEAT_AT[2] else 3)


static func row(id: StringName) -> Dictionary:
	return TABLE.get(id, TABLE[&"light"])


## Per-target answer: the impact drawing and the damage number (the body's own reaction — blink,
## squash, knockback — is Enemy.apply_hit). `index` = how many targets this strike already hit.
## ONE SWING, ONE BIG DRAWING: the first body gets the full impact (burst, lines, ring); every
## other body of the same strike gets a solid shape behind it or a spark on it, and blades leave
## their cut on each — so a swing through a crowd reads as one blow, not as a pile of starbursts.
## An explosion's own burst is its big drawing: the bodies in it only get the small one.
static func hit(e: Enemy, h: Hit, index: int) -> void:
	if h.silent:
		return
	var fx := G.fx
	var r := row(h.feel)
	var dir := h.dir if h.dir != Vector2.ZERO else (e.position - h.origin)
	dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.ZERO
	var at := e.chest() - dir * e.radius * 0.2
	var style: StringName = r.style
	# whose mark it shows: the table's row, or for a blast and the sub job's skill the row of the job it belongs to
	var touch := Touch.look(h)
	if not touch.is_empty() and Touch.art(touch) == null:
		touch = Touch.of(h)
	# ONE SOLID BODY A BLOW, two at most in a frame: every other one keeps its paper and answers with its squash, its
	# squeezed eyes and a thick torn line (Kit). A crowd that is all solid ink is a blot, not five hits.
	if _flash_frame != G.frame:
		_flash_frame = G.frame
		_flash_n = 0
	if index > 0 or _flash_n >= 2:
		e.tone_off()
	else:
		_flash_n += 1
	var drawn := index < DRAWN_HITS or h.crit or h.killed
	if drawn and (style != &"none" or h.crit or h.killed or not touch.is_empty()):
		var pw: float = float(r.power) + bite(e, h)
		if h.crit:
			pw += 1.0
		if h.killed and h.is_direct():
			pw += 1.0
		var col := h.accent if h.accent.a > 0.0 else Pal.DARK
		var col2 := Pal.CRIT if h.crit else Pal.LIGHT
		var lead := index == 0 and not h.explosion
		var half := e.body_h * e.draw_scale * 0.5
		if index >= 5 and touch.is_empty():
			fx.star(at, 20.0 + 6.0 * pw, 5, col, 0.08)
		elif not touch.is_empty():
			# the main job's own blow: its own mark, the size of the same burst
			var way := dir if dir != Vector2.ZERO else Vector2(float(G.player.facing), 0.0)
			var mp := pw + float(touch.plus)
			# where the chest really is: the blow has already leaned the body over (Actor.hit_reel)
			var c := e.chest()
			c.x += (e.position.y - c.y) * sin(e.skew)
			c += way * e.radius * (-0.5 if mp < 0.8 else 0.3)
			fx.mark(Touch.art(touch), bool(touch.under) and index < 4, c, way, mark_size(mp, half, lead) * float(touch.size), Touch.look_colour(h), mp >= 1.6, not lead, h.crit)
		elif style == &"cut" and h.melee:
			# a blade: the cut mark crosses the body at right angles to the swing, a small burst behind
			var across := dir.orthogonal() if dir != Vector2.ZERO else Vector2.RIGHT
			if (index + e.seed_id) % 2 == 1:
				across = -across
			# ... at a slant, like the stroke of a brush: a mark straight up a standing body is lost on it
			fx.cut(at, (across * 0.78 + dir * 0.62).normalized(), 112.0 + 38.0 * pw, col, 9.0 + 1.8 * pw)
			if lead:
				fx.impact(at, dir, maxf(pw - 1.0, 0.0), col, col2, half * 0.84)
			elif pw >= 1.6 or h.crit or h.killed:
				fx.backing(at, dir, maxf(half * 0.84, 26.0 + 9.0 * pw), col)
		elif style == &"flick" and pw < 1.0:
			# a shot, a proc: a small spark on the near side of the body
			fx.spark(e.chest() - dir * e.radius * 0.6, dir, 18.0 if h.src == &"proc" else 23.0, col, col2)
		elif pw < 0.8:
			# a quick blow: the spark sits where it landed, on the side it came from
			fx.impact(e.chest() - dir * e.radius * 0.6, dir, pw, col, col2)
		elif lead:
			fx.impact(at, dir, pw, col, col2, half)
		elif h.explosion:
			# the blast is the drawing; a body caught in it shows a spark where it was struck
			fx.spark(e.chest() - dir * e.radius * 0.5, dir, 22.0 + 4.0 * pw, col, col2)
		else:
			fx.backing(at, dir, maxf(half, 30.0 + 10.0 * pw), col)
		if pw > _acc_pow:
			_acc_pow = pw
			_acc_at = at
	_acc_dir += dir
	if h.killed:
		_acc_kills += 1
	var head := e.position + Vector2(0.0, -e.body_h * e.draw_scale - e.z - 30.0)   # clear of the HP bar
	if h.src != &"dot" or h.amount >= 1.0:
		fx.number_on(e.get_instance_id(), head, h.amount, h.crit, Pal.DARK, int(r.num), h.src == &"dot" or h.src == &"proc")
	if h.blocked:
		fx.text(head + Vector2(0.0, -26.0), "막힘", Pal.MID, 18, 0.5)


## The radius of a job's mark for a hit of this power on a body `half` its height tall: a quick hit
## is a small one ON the body, a medium one is as tall as the body, a heavy one stands out all round
## it. The run's heat makes it a size bigger; a further body of the same swing gets a smaller one.
static func mark_size(pw: float, half: float, lead: bool) -> float:
	var r := 30.0 + 24.0 * pw if pw < 0.8 else maxf(38.0 + 18.0 * minf(pw, 4.0), minf(half, 96.0))
	return r * (1.0 + 0.04 * float(tier())) * (1.0 if lead else 0.44)


## How big a bite this hit took out of its victim: 0 for a scratch, up to 1 for a one-shot. This is
## what makes a grown build LOOK grown — the same swing that used to chip now lands as a heavy hit.
static func bite(e: Enemy, h: Hit) -> float:
	if e.is_boss or h.src == &"dot" or h.src == &"proc":
		return 0.0
	var f := h.amount / maxf(e.max_hp, 1.0)
	return clampf((f - 0.34) * 1.5, 0.0, 1.0)


## Once per strike: the freeze, the camera kick, the zoom punch, sound, haptics and — for the big
## moments — the impact frame.
static func strike(h: Hit, hits: int, any_crit: bool, any_kill: bool) -> void:
	var dir := _acc_dir
	var at := _acc_at
	var top := _acc_pow
	var kills := _acc_kills
	_acc_dir = Vector2.ZERO
	_acc_pow = -1.0
	_acc_kills = 0
	if h.silent or hits <= 0:
		return
	var fx := G.fx
	var r := row(h.feel)
	var touch := Touch.of(h)          # the main job's own blow: its own weight, way and sound (empty = plain)
	var own := not touch.is_empty()
	var basic := h.src == &"basic" or h.src == &"proc"
	var direct := h.is_direct()
	# --- freeze
	var stop: float = r.stop
	if stop > 0.0:
		stop += MULTI_STOP * float(mini(hits - 1, 3))
		if any_crit:
			stop += CRIT_STOP
		if own:
			stop *= float(touch.stop)
		if any_kill and direct:
			# (a job that hardly stops is held half as shy by a kill)
			stop = maxf(stop, KILL_STOP * (0.5 + 0.5 * float(touch.stop) if own else 1.0))
		if basic and G.player != null:
			# fast attackers get shorter stops so the combo keeps flowing
			stop *= clampf(pow(G.player.stats.get_stat(&"aspd"), -0.8), 0.4, 1.0)
		fx.hitstop(stop)
	# --- camera
	var kick: float = r.kick
	if kick > 0.0:
		kick *= 1.0 + 0.12 * float(mini(hits - 1, 4))
		if any_crit:
			kick += 2.0
		if any_kill and direct:
			kick += 1.5 + 0.8 * float(mini(kills - 1, 4))
		var most := BASIC_KICK_CAP
		var d := dir.normalized() if dir.length() > 0.35 * float(hits) else Vector2.ZERO
		if own:
			kick *= float(touch.kick)
			most *= clampf(float(touch.kick), 0.5, 1.3)
			d = Touch.kick_dir(touch, d)
		if basic:
			kick = minf(kick * BASIC_KICK, most)
		if not own or touch.way != &"none":
			fx.kick(d, kick, kick >= 14.0)
	var zoom: float = r.zoom
	if any_crit and not basic:
		zoom += 0.012
	if own and not bool(touch.zoom):
		zoom = 0.0
	if kills >= 3:
		zoom += 0.02
	if zoom > 0.0:
		fx.zoom_punch(zoom)
	# --- the big moments go graphic
	# (only for what he PRESSED and only when it clears a group: a basic attack turns the screen black for an elite's death alone)
	if direct and top >= 0.0 and kills >= 3 and (h.src == &"skill" or h.src == &"sub"):
		auto_frame(2, at, dir)
	# --- sound and touch
	var ms: int = r.haptic
	if any_crit:
		ms = maxi(ms, 12)
	if ms > 0:
		if own and not (touch.buzz as Array).is_empty():
			buzz_run(touch.buzz)
		else:
			buzz(ms)
	if any_crit:
		Sfx.play(&"hit_crit")
	var sfx: StringName = r.sfx
	if sfx != &"":
		var voice := touch if own else Touch.look(h)
		if not voice.is_empty():
			var loud := float(r.power) >= 1.6 or ((h.src == &"skill" or h.src == &"sub") and float(r.power) >= 0.4)
			var mine: StringName = voice.heavy if loud else voice.sfx
			if Sfx.has(mine):
				sfx = mine
		Sfx.play(sfx, 1.0, 1.0 + minf(hits - 1, 4) * 0.03)


## The impact frame of everything that comes again and again (a job's skill that lands, a group cleared, an elite
## down): at most one every FRAME_GAP seconds for all of them together, so a fast build gets its accents and
## never a strobe. Fx.impact_frame directly is for scenes that come once.
static func auto_frame(frames: int, at: Vector2, dir: Vector2 = Vector2.ZERO) -> void:
	if G.rt - _frame_rt < FRAME_GAP:
		return
	_frame_rt = G.rt
	G.fx.impact_frame(frames, at, dir)


## A short buzz on the phone, only when the player wants it, never more than a few per second.
## `strong` (the hero being hurt) may cut the line.
static func buzz(ms: int, strong: bool = false) -> void:
	if ms <= 0 or not Save.haptic or G.bot:
		return
	if G.rt - _buzz_rt < (0.1 if strong else BUZZ_GAP):
		return
	_buzz_rt = G.rt
	_run = Touch.NO_BUZZ
	Input.vibrate_handheld(ms)


# A buzz with a rhythm (milliseconds on, off, on ...): the first beat goes out with the blow, the
# others when their time has come (Fx.tick asks every frame). One run at a time, a new one ends it.
static var _run: Array = Touch.NO_BUZZ
static var _run_i: int = 0
static var _run_at: float = 0.0


## The shortest beat worth sending: a phone's motor hardly moves for less.
const BUZZ_MIN := 10


static func buzz_run(beats: Array) -> void:
	var was := _buzz_rt
	buzz(maxi(int(beats[0]), BUZZ_MIN))
	if _buzz_rt != was and beats.size() > 2:
		_run = beats
		_run_i = 2
		_run_at = G.rt + 0.001 * float(int(beats[0]) + int(beats[1]))


static func buzz_tick() -> void:
	if _run.is_empty() or G.rt < _run_at:
		return
	if not Save.haptic:
		_run = Touch.NO_BUZZ               # (switched off in the middle of one)
		return
	var beats := _run
	var i := _run_i
	Input.vibrate_handheld(maxi(int(beats[i]), BUZZ_MIN))
	if i + 2 < beats.size():
		_run_i = i + 2
		_run_at = G.rt + 0.001 * float(int(beats[i]) + int(beats[i + 1]))
	else:
		_run = Touch.NO_BUZZ


## Bodies killed by the same blow do not pop in the same frame: each next one pops a frame and a
## bit sooner than the one before — a string of bangs instead of one flat one. Returns the head
## start (seconds) Enemy.die gives the body's flight clock: the first body flies for seven frames
## (long enough to see it tumble, short enough that the pop still belongs to the blow).
static func pop_lead() -> float:
	if G.frame != _die_frame:
		_die_frame = G.frame
		_die_n = 0
	_die_n += 1
	return POP_LEAD + minf(0.021 * float(_die_n - 1), 0.066)


## An enemy just died. Its body is already in flight (Enemy.die); this is the beat of the kill.
## `h` is null when the director clears the floor.
static func kill(e: Enemy, h: Hit) -> void:
	if e.is_boss:
		boss_kill(e)
		return
	var fx := G.fx
	if G.t < _multi_t or G.t - _multi_t > MULTI_WINDOW:      # (a new run starts its clock over)
		_multi_n = 0
	_multi_t = G.t
	_multi_n += 1
	if G.rt - _kill_rt > 0.03 or e.is_elite:
		Sfx.play(&"kill_big" if e.is_elite else &"kill", 1.0, 1.0 + minf(float(_multi_n - 1), 5.0) * 0.04)
	_kill_rt = G.rt
	if h == null:
		return
	buzz(16 if e.is_elite else 10)
	if e.is_elite:
		fx.kick(h.dir, 12.0, false)
		fx.zoom_punch(0.04)
		auto_frame(2, e.chest(), h.dir)
	elif _multi_n == 3:
		fx.kick(h.dir, 6.0)
	elif _multi_n == 6:
		fx.zoom_punch(0.03)
		fx.kick(h.dir, 9.0)


## The body pops (World calls this when the corpse's short flight is over): a ring, a white spiky
## pop and a few line fragments — and then nothing at all is left on the floor.
static func enemy_burst(e: Enemy) -> void:
	var c := G.fx.corpse_end(e)       # where the flying body was drawn (and the node is back on the floor)
	var level := 2 if e.is_elite else 1
	if _multi_n >= 4 and G.t - _multi_t < MULTI_WINDOW:
		level = maxi(level, 2)
	# a body that was overkilled pops bigger: a grown build makes bigger bangs out of the same enemies
	G.fx.pop(c, maxf(e.radius, e.body_h * 0.36) * e.draw_scale * (1.0 + 0.22 * minf(e.overkill, 1.5)), Touch.colour(), level)


static func boss_kill(e: Enemy) -> void:
	var fx := G.fx
	var c := e.chest()
	fx.hitstop(0.25, true)
	_frame_rt = G.rt
	fx.impact_frame(3, c)
	fx.kick(Vector2.ZERO, 24.0, true)
	fx.slowmo(0.25, 0.9)
	fx.zoom_punch(0.15)
	fx.burst(e.position + Vector2(0.0, -e.body_h * 0.3), 230.0, Pal.DARK, Pal.LIGHT, 0.2, 0.85)
	for i in 3:
		fx.ring(e.position, 40.0 + 20.0 * float(i), 300.0 + 150.0 * float(i), 0.34 + 0.1 * float(i), Pal.DARK, 8.0 - 1.5 * float(i), 0.6)
	fx.shards(c, 12, Pal.DARK, 680.0, 16.0)
	fx.shards(c, 10, Pal.DARK, 420.0, 11.0)
	Sfx.play(&"boss_die")
	buzz(40, true)


## The hero was hit: unmistakable and clean — a hard freeze, the camera thrown the way the blow
## went, red teeth biting in from the screen edges, a red burst behind him, the number of HP lost,
## and for a big hit two graphic frames with red focus lines.
static func player_hurt(p: Player, h: Hit, big: bool) -> void:
	var fx := G.fx
	var d := h.dir if h.dir != Vector2.ZERO else (p.position - h.origin)
	d = d.normalized() if d.length_squared() > 0.0001 else Vector2.ZERO
	var c := p.chest()
	# straight to the world: the kit's freeze bank (Fx.hitstop) is for the hero's own blows — in the
	# thick of a fight it is full, and the one freeze that must never be refused is this one
	G.world.add_hitstop(0.116 if big else 0.085)
	fx.kick(d, 15.0 if big else 10.0, big)
	fx.hurt_wash(big)
	fx.impact(c, d, 2.6 if big else 1.6, Pal.HURT, Pal.LIGHT, p.body_h * 0.5)
	if big:
		# a big one goes graphic for two frames: black court, the hero dark in his white burst, red lines
		fx.hurt_frame(2, c, d)
	# the number stands clear above the burst, not in it
	fx.text(p.position + Vector2(0.0, -p.body_h - p.z - (86.0 if big else 70.0)), "-%d" % maxi(1, int(round(h.amount))), Pal.HURT, 34 if big else 28, 0.6)
	if big:
		fx.slowmo(0.6, 0.12)
		fx.zoom_punch(0.03)
	Sfx.play(&"hurt")
	buzz(55 if big else 36, true)


## A puddle bites (Player.STING): a small number and a small sound. No freeze, no kick: he is walking out of it.
static func player_sting(p: Player, h: Hit) -> void:
	G.fx.text(p.position + Vector2(0.0, -p.body_h - p.z - 58.0), "-%d" % maxi(1, int(round(h.amount))), Pal.HURT, 22, 0.45)
	Sfx.play(&"hurt", 0.45, 1.25)
	buzz(14)


## Missed by a hair (World.graze): time holds its breath for an instant, what missed him leaves its strokes, and
## he leaves himself behind for a moment. Quiet next to a blow: no freeze, no shake.
static var _shave_t := -9.0           # world time: a pause does not bring the next one nearer


static func graze(p: Player, along: Vector2) -> void:
	var fx := G.fx
	var d := along.normalized() if along.length_squared() > 0.01 else Vector2(p.facing, 0.0)
	fx.miss(p.chest(), d)
	fx.ghost(p, 0.2, p.job_accent(), 0.5)
	if G.t - _shave_t > 1.4 or G.t < _shave_t:      # (a new run starts the clock at 0 again)
		_shave_t = G.t
		fx.slowmo(0.4, 0.09)
	Sfx.play(&"graze")
	buzz(12)


static func player_death(p: Player) -> void:
	var fx := G.fx
	var c := p.chest()
	fx.hitstop(0.3, true)
	_frame_rt = G.rt
	fx.impact_frame(3, c)
	fx.slowmo(0.15, 1.2)
	fx.zoom_punch(0.2)
	fx.kick(Vector2.ZERO, 20.0, true)
	fx.burst(c, 120.0, Pal.HURT, Pal.LIGHT, 0.18)
	fx.ring(p.position, 30.0, 220.0, 0.3, Pal.HURT, 6.0, 0.6)
	fx.shards(c, 9, Pal.DARK, 420.0, 12.0)
	Sfx.play(&"player_death")
	buzz(70, true)


## He stands up again: a ring that throws the others back, and gold, the one colour nothing in a fight has.
static func player_revive(p: Player) -> void:
	var fx := G.fx
	fx.hitstop(0.08, true)
	fx.zoom_punch(0.1)
	fx.ring(p.position, 24.0, 300.0, 0.34, Pal.DARK, 8.0, 0.6)
	fx.burst(p.chest(), 110.0, Pal.GOLD, Pal.LIGHT, 0.2)
	fx.text(p.chest() + Vector2(0, -70), "부활", Pal.DARK, 34, 1.2)
	Sfx.play(&"awaken_burst", 0.8)
	buzz(40, true)


## The round's time ran out: nobody struck him, so no red and no splinters: everything stops, and he drops.
static func time_up(_p: Player) -> void:
	var fx := G.fx
	fx.hitstop(0.22, true)
	fx.slowmo(0.15, 1.2)
	fx.zoom_punch(0.08)
	Sfx.play(&"time_up")
	buzz(70, true)


## Shared "a skill was cast" beat for jobs.
static func cast(p: Player) -> void:
	G.fx.ring(p.position, 10.0, 96.0, 0.2, Pal.DARK, 5.0)
	G.fx.zoom_punch(0.03)
