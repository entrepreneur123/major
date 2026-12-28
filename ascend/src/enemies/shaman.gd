extends Enemy
## 중얼중얼 (S10) — somebody old and bent in a blanket, who shuffles about far away, mutters without end and calls a blast down on
## the spot where the hero stands or, more and more often, on the one he is running to (Enemy.mark). Tests "look where the red
## comes up" and "hunt the caster".
##
## Loop: drift to RANGE_MIN–RANGE_MAX from the hero, squeezed to where the portrait view can see it
## (Enemy.keep_range) → cast CAST_TIME: a warning circle BLAST_R, locked at the start; it stands still
## with super armor → blast → spent for SPENT_TIME → COOLDOWN while it drifts again (the punish window:
## it is slow, 80 px/s, and has no other attack).
## The circle belongs to the caster: killing or stunning it mid-cast removes the circle (시전 차단).
## Takes a "ranged" attack slot. While it drifts it keeps off its ranged friends' lines (Enemy.spread_lane).
## For a hero who is not running the circle is not centred on him but pushed up to PIN px to the side of
## him that is AWAY from the melee pack: backing off from the pack keeps him inside, he has to leave
## sideways. (The director only lets the cast through if a way out is left.)

const RANGE_MIN := 380.0
const RANGE_MAX := 520.0         # when it stands ABOVE the hero (the view shows ≈ 600 px up)
const RANGE_MAX_BELOW := 440.0   # BELOW the hero the thumbs cover the screen from ≈ 420 px down
const MAX_DX := 290.0            # never further than this to the side of the hero (view ≈ ±400)
const CAST_TIME := 1.0
const BLAST_R := 80.0
const BLAST_KNOCK := 60.0
const COOLDOWN := 3.5            # x Tune.tempo
const PIN := 50.0                # the circle's centre is this far beyond the hero, away from the pack (x smart())
const PACK_R := 230.0            # melee bodies this close to the hero are "the pack"
const SPENT_TIME := 0.5
const FIRST_CAST := 1.0          # earliest first cast after rising (+ up to 0.8 s by seed)

var _tele: Telegraph = null
var _cd_until: float = 0.0
var _target: Vector2 = Vector2.ZERO
var _wob: float = 0.0


func setup() -> void:
	radius = 18.0
	body_h = 88.0
	poise = true
	body_col = Pal.ENEMY
	_wob = float(seed_id % 628) / 100.0
	_cd_until = G.t + spawn_delay + SPAWN_TIME + FIRST_CAST + float(seed_id % 9) * 0.1


func think(dt: float) -> void:
	match state:
		&"idle":
			var below := position.y > world.player.position.y
			var from := position
			keep_range(dt, RANGE_MIN, RANGE_MAX_BELOW if below else RANGE_MAX, 1.0, MAX_DX)
			spread_lane(dt)
			if position.distance_squared_to(from) > 0.01:
				intent = &"lane"
			if G.t >= _cd_until and world.on_screen(position, 30.0):
				_target = _cast_point()
				if want_token(true):
					_cast()
		&"cast":
			face_player()
			if _tele == null or _tele.cancelled:
				# the warning was taken away (the hero died): stand down
				_tele = null
				release_token()
				_cd_until = G.t + 1.0
				set_state(&"idle")
		&"spent":
			if st >= SPENT_TIME:
				set_state(&"idle")


## Where the blast is called down: where he is running to, or on the hero, pushed to the side of him that is away from the pack.
func _cast_point() -> Vector2:
	var pp := world.player.position
	var k := smart()
	if on_the_run():
		return mark(wind_of(CAST_TIME))
	if k <= 0.0:
		return pp
	var sum := Vector2.ZERO
	var n := 0
	for o: Enemy in world.enemies:
		if o == self or o.dead or o.posted or EnemyDB.role(o.kind) == &"ranged":
			continue
		if o.position.distance_squared_to(pp) <= PACK_R * PACK_R:
			sum += o.position
			n += 1
	if n == 0:
		return pp
	var away := pp - sum / float(n)
	if away.length() < 12.0:
		return pp
	return Mx.clamp_to_rect(pp + away.normalized() * PIN * k, Cfg.ARENA, Cfg.ARENA_PAD)


func plan(c: Telegraph) -> bool:
	c.pos = _target
	c.r = BLAST_R
	c.dur = CAST_TIME * windup_mul()
	return true


func _cast() -> void:
	_tele = warn_circle(_target, BLAST_R, CAST_TIME, dmg, {"on_fire": _blast, "knock": BLAST_KNOCK})
	set_state(&"cast")
	Sfx.play(&"blink", 0.4, 0.6)
	_fx_cast_start(_target)


## The circle is full. Replaces the default hit so the blast pushes away from ITS centre, not from
## the caster.
func _blast(t: Telegraph) -> void:
	_tele = null
	var pl := world.player
	var landed := false
	if not pl.dead and t.contains(pl.position, Cfg.PLAYER_RADIUS):
		landed = world.hurt_player(t.amount, t.pos, t.knock, t.heavy)
	release_token()
	_cd_until = G.t + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
	set_state(&"spent")
	Sfx.play(&"thunder", 0.8)
	_fx_blast(t.pos, landed)


func on_flinch() -> void:
	_tele = null


func stun(sec: float) -> void:
	var was_casting := state == &"cast"
	super.stun(sec)
	if was_casting and state != &"cast":
		_tele = null
		_cd_until = G.t + tempo(COOLDOWN) * 0.5
		_fx_cast_cancel()


func on_death(h: Hit) -> void:
	if h != null and state == &"cast":      # not when the director clears the floor (die(null))
		_fx_cast_cancel()


# ======== LOOK ========
# Everything below is presentation. Figure space: origin at the feet, +x = facing, y down.
# A blanket with a bent old body in it: one drawing (blanket, hump and bald head), two feet that shuffle under its hem, a hand with a
# crooked staff and a gourd that rattles from its hook. Where the mouth must be, scribbles come out of the blanket: he never stops.
#   move     he limps: he sinks onto his bad leg, bends over it, and hauls himself up again on the staff he drags after him
#   stand    now and then he raps on the floor with the staff
#   cast     ducks, then grows out of himself, the staff over his head: he shakes the rattle, slowly at first, then faster and faster,
#            his whole body with it, and so does the muttering (big and red now); at the end he draws himself up and leans back ...
#   spent    ... and comes down with all he has: the staff strikes the floor in the very frame the blast does. He is a heap in his
#            blanket then, eyes shut, silent, gets his breath back, and pulls himself up on the staff
#   stunned  sunk down, hanging on to his staff, going round with it
# He is ONE height that never jumps (`_tall`, px): it chooses the drawing (heap, bent, risen) and stretches it to fit.

static var A_BODY := Brush.art(&"foes", &"shaman")
static var A_STAFF := Brush.art(&"foes", &"shaman_staff")
static var A_GOURD := Brush.art(&"foes", &"shaman_gourd")
static var A_SAY := Brush.art(&"foes", &"shaman_say")

const HEM := 7.0                 # px the blanket hangs over the floor (his feet show)
const TALL: Array[float] = [72.0, 87.0, 56.0]      # how high he is in each drawing: bent, risen, a heap
const STEP := 13.0               # px of one step: he shuffles (longer ones would pull his legs out from under the hem)
const GRIP := 40.0               # px of the staff's foot to the hand on it
const HOOK := Vector2(-17.0, -53.0)  # from the grip to where the gourd hangs (behind him: in front is where he mutters)
const FACE: Array[Vector2] = [Vector2(15.6, -60.0), Vector2(9.4, -72.6), Vector2(19.8, -42.0)]     # his eyes, by drawing ...
const MOUTH: Array[Vector2] = [Vector2(29.0, -50.0), Vector2(23.0, -66.0), Vector2(34.0, -34.0)]   # ... and what he says

var _swing := Man.Lag.new(1.9, 0.12)      # the gourd on its string (radians)
var _hand := Man.Lag.new(5.0, 0.6)        # 0 = the staff walks with him, 1 = over his head
var _tall := Man.Lag.new(2.8, 0.42)       # his height (px), and how far he is bent forward (px per px)
var _bend := Man.Lag.new(2.6, 0.36)
var _look_at: float = -1.0
var _grip_x: float = 0.0


## The cast begins: the staff goes up and a thread of light points at the chosen spot.
func _fx_cast_start(target: Vector2) -> void:
	var tal := position + Vector2(-34.0 * facing, -(body_h + 24.0)) * draw_scale
	G.fx.line(tal, target, Pal.DANGER, 2.5, 0.3)
	G.fx.ring(position, 14.0, 60.0, 0.25, Pal.ENEMY, 3.0)
	G.fx.ring(target, BLAST_R, BLAST_R * 0.5, 0.3, Pal.DANGER, 3.0, 1.0)


## The strike frame: a bolt from above and a blast exactly as wide as the warned circle.
func _fx_blast(center: Vector2, landed: bool) -> void:
	G.fx.bolt(center + Vector2(50.0, -760.0), center, Pal.DANGER, 8.0, 0.2)
	G.fx.bolt(center + Vector2(-30.0, -760.0), center, Pal.ENEMY, 4.0, 0.16)
	G.fx.blast(center, BLAST_R, 0.28, Pal.ENEMY, 1.0)
	for i in 3:
		var d := Mx.dir(float([0.35, 2.7, 3.5][i]) + 0.4 * float(G.frame % 3))
		G.fx.foe_dust(center + d * BLAST_R * 0.8, 4, 170.0, d)
	G.fx.star(center + Vector2(0.0, -16.0), BLAST_R * 0.8, 8, Pal.DANGER, 0.12)
	G.fx.sparks(center + Vector2(0.0, -16.0), Vector2.ZERO, 10, Pal.ENEMY, 560.0, 3.2, 0.3, 3.5)
	G.fx.scorch(center, BLAST_R * 0.7)
	G.fx.crack(center, BLAST_R * 0.7, 5)
	G.fx.zoom_punch(0.016)
	if not landed:
		G.fx.shake(0.3)


## The caster was killed or stunned mid-cast: the circle is gone.
func _fx_cast_cancel() -> void:
	G.fx.shards(chest() + Vector2(0.0, -40.0), 5, Pal.LIGHT, 320.0, 7.0)
	G.fx.ring(_target, BLAST_R, BLAST_R * 0.6, 0.2, Pal.MID, 3.0, 1.0)


# The cast (share of it) and what comes after (seconds): his height, how far he leans forward, and the staff (0 = it stands on the
# floor beside him, 1 = over his head).
static var C_U := PackedFloat32Array([0.0, 0.1, 0.27, 0.38, 0.79, 0.885, 0.925, 0.97])
static var C_TALL := PackedFloat32Array([72.0, 56.0, 95.0, 87.0, 91.0, 99.0, 92.0, 70.0])
static var C_LEAN := PackedFloat32Array([0.0, 0.16, -0.12, -0.02, -0.05, -0.19, -0.1, 0.14])
static var C_HAND := PackedFloat32Array([0.0, -0.1, 1.12, 0.96, 1.0, 1.22, 1.0, 0.22])
static var S_T := PackedFloat32Array([0.0, 0.035, 0.11, 0.19, 0.3, 0.5])
static var S_TALL := PackedFloat32Array([58.0, 46.0, 60.0, 53.0, 56.0, 72.0])
static var S_LEAN := PackedFloat32Array([0.2, 0.24, 0.06, 0.12, 0.1, 0.0])


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0 and not preview
	var casting := state == &"cast" and live
	var spent := state == &"spent" and live
	var dizzy := live and stun_t > 0.0
	var now := G.rt if preview else G.t
	var dt := clampf(now - _look_at, 0.0, 0.05) if _look_at >= 0.0 else 0.0
	_look_at = now
	var u := clampf(st / wind_of(CAST_TIME), 0.0, 1.0)
	# --- the pose: how tall, how far bent, where the staff is ---
	var step := Kit.gait(2.0, 0.05)
	var eye := Kit.AUTO
	var tall := TALL[0]
	var lean := 0.0
	var up := 0.0
	var shake := 0.0             # the rattle: -1 ... 1
	if casting:
		# (he starts from however he stood)
		var from := 1.0 - smoothstep(0.0, 0.1, u)
		tall = lerpf(Rig.keyed(C_U, C_TALL, u), _tall.x, from)
		lean = lerpf(Rig.keyed(C_U, C_LEAN, u), _bend.x, from)
		up = lerpf(Rig.keyed(C_U, C_HAND, u), _hand.x, from)
		var beat := TAU * (3.0 * st + 3.0 * st * st)
		var hard := smoothstep(0.32, 0.45, u) * (1.0 - smoothstep(0.78, 0.87, u)) * (0.5 + 0.5 * u)
		shake = sin(beat) * hard
		tall -= 3.4 * sin(beat - 0.9) * hard
		lean += 0.035 * sin(beat - 0.5) * hard
	elif spent:
		var w := st * 0.5 / SPENT_TIME
		tall = Rig.keyed(S_T, S_TALL, w)
		lean = Rig.keyed(S_T, S_LEAN, w)
		up = 0.22 * (1.0 - smoothstep(0.0, 0.03, st))
		eye = Kit.SHUT
	else:
		if dizzy:
			tall = 57.0 + 2.0 * sin(G.t * 8.4)
			lean = -0.02 + 0.17 * sin(G.t * 4.2)
		elif live and stagger_t > 0.0:
			tall = 60.0
			lean = Kit.recoil(self, 0.3)
		else:
			# the limp: down and forward over the one foot, up and back on the other and the staff
			var g := 0.0 if Kit.mo == null else Kit.mo.gait
			if g > 0.02 and Kit.mo.air.size() > 1:
				tall += (3.0 * Kit.mo.air[0] - 8.0 * Kit.mo.air[1]) * g
				lean += (0.17 * Kit.mo.air[1] - 0.05 * Kit.mo.air[0]) * g
			tall += 1.5 * sin(now * 2.6 + Kit.phase)
			lean += 0.03 * sin(now * 3.3 + _wob) * (1.0 - g)       # he rocks to what he says
			if live and g < 0.1:
				# two raps with the staff
				var c := fposmod(now + Kit.phase * 5.0, 4.4 + float(seed_id % 7) * 0.5)
				if c < 0.6:
					up = 0.16 * absf(sin(c / 0.6 * TAU))
					lean -= 0.05 * sin(PI * c / 0.6)
		tall = _tall.to(tall, dt)
		lean = _bend.to(lean, dt)
		up = _hand.to(up, dt)
	if casting or spent:
		_hold(_tall, tall)
		_hold(_bend, lean)
		_hold(_hand, up)
	var f := 0
	if tall < 63.0:
		f = 2
	elif tall > 80.0:
		f = 1
	# --- feet, then the staff behind the hand, then the blanket over all that ---
	for i in 2:
		var ft := Kit.foot(i, 2, 22.0, STEP, 5.0)
		# (each leg starts well up under the blanket: however far the foot stays behind, it is his)
		Ink.stroke(self, Vector2(-1.0 - 9.0 + 18.0 * float(i), -27.0), ft + Vector2(-1.0, -2.4), Kit.lw, Kit.line)
		Ink.stroke(self, ft + Vector2(-1.0, -2.4), ft + Vector2(5.0, -2.4), Kit.lw, Kit.line)
	# the staff: its foot is put down behind him with the back foot, and it leans as he walks away from it
	var foot := Kit.foot(0, 2, 22.0, STEP, 5.0) + Vector2(-27.0, -3.0)
	var slam := 0.0
	if spent:
		slam = Kit.spring(st, 4.0, 9.0)
	var low := Vector2(-35.0, -GRIP) + Vector2(lean * 20.0, (TALL[0] - minf(tall, TALL[0])) * 0.2)
	var dir := (low - foot).normalized()
	var hand := (foot + dir * GRIP).lerp(Vector2(-19.0, -80.0), up) + Vector2(-9.0 * sin(PI * clampf(up, 0.0, 1.0)), 0.0)
	dir = dir.lerp(Vector2(-0.1, -1.0).normalized(), clampf(up, 0.0, 1.0))
	if casting:
		# (his arm goes back with him, and the wrist gives)
		hand += Vector2(lean * 45.0 * clampf(up, 0.0, 1.0), -7.0 * shake)
		dir = dir.rotated(lean * 0.8 * clampf(up, 0.0, 1.0) + 0.1 * shake)
		hand += Vector2(sin(G.t * 46.0), cos(G.t * 39.0)) * 1.6 * smoothstep(0.78, 0.88, u)
	dir = dir.normalized()
	Kit.free = true
	Ink.stroke(self, Vector2(-12.0, -42.0 - 14.0 * smoothstep(TALL[0], 90.0, tall)), hand, Kit.lw, Kit.line)
	_staff(hand, dir, dt, u if casting else 0.0, casting, slam, shake)
	Ink.disc(self, hand, Kit.lw * 0.95, Kit.line)
	# (the layer would take the change from one drawing to the next for a jump and smooth it: his height is smooth as it is)
	Kit.free = casting or spent or dizzy or f != 0
	Kit.pic(self, A_BODY, f, 0, Vector2(0.0, -HEM - step.x), Kit.stretch(tall / TALL[f] - 1.0), lean, step.y)
	Kit.free = false
	var ey := FACE[f]
	Kit.eyes_on(self, ey.x, ey.y, 10.4, 2.6, Kit.Eye.DOT, eye)
	if live and not Kit.solid and not dizzy and not spent and not Kit.hurt:
		_mutter(Kit.on(MOUTH[f].x, MOUTH[f].y), casting, u)


## The spring stands at `x`: the pose is authored just now, and it goes on from there when it is not.
static func _hold(l: Man.Lag, x: float) -> void:
	l.to(x, 0.0)
	l.x = x
	l.v = 0.0


## The staff in his hand, and the gourd on its string: it swings after the hook; while he casts it is thrown about by his shaking.
func _staff(hand: Vector2, dir: Vector2, dt: float, u: float, hot: bool, slam: float, shake: float) -> void:
	var side := Vector2(-dir.y, dir.x)
	Kit.prop(self, A_STAFF, 0, 0, hand, -side, 1.0, true)
	var hook := hand + side * HOOK.x - dir * HOOK.y
	var v := (hook.x + position.x * Kit.side / draw_scale - _grip_x) / maxf(dt, 0.004)
	_grip_x = hook.x + position.x * Kit.side / draw_scale
	var a := _swing.to(clampf(v * 0.004, -0.8, 0.8) if dt > 0.0 else 0.0, dt)
	if hot:
		a += 0.75 * shake + sin(st * 58.0) * (0.12 + 0.3 * smoothstep(0.75, 0.95, u))
	a += 0.8 * slam
	Kit.prop(self, A_GOURD, 0, 0, hook, Vector2.from_angle(a), 1.0 + 0.2 * u, false, Pal.DANGER if hot and not Kit.solid else Kit.shade)


## Three scribbles on their way out of the blanket, one after the other: each grows, drifts up and forward, and is gone.
func _mutter(at: Vector2, hot: bool, u: float) -> void:
	var life := 0.7 if hot else 1.5
	for i in 3:
		var c := (st if hot else G.t + Kit.phase) / life + float(i) / 3.0
		var a := fposmod(c, 1.0)
		if hot and c - a < 1.0 and a > st / life:
			continue                                        # (not said yet)
		var k := smoothstep(0.0, 0.2, a) * (1.0 - smoothstep(0.75, 1.0, a)) * (0.9 + 0.5 * u if hot else 0.86)
		if k < 0.12:
			continue
		var to := at + Vector2(6.0 + 20.0 * a + 3.0 * sin(a * 9.0), -4.0 - 34.0 * a)
		Brush.put(self, A_SAY, posmod(int(c) + i * 3, 4), 0, to, Vector2.from_angle(0.25 * sin(a * 7.0 + float(i))), Kit.PIC * k, Pal.DANGER if hot else Kit.line, Brush.FLAT)


func draw_glow(ci: CanvasItem) -> void:
	if state == &"cast" and dying_t < 0.0:
		var f := clampf(st / wind_of(CAST_TIME), 0.0, 1.0)
		Ink.glow(ci, Vector2(-36.0 * float(facing), -112.0) * draw_scale, 26.0 + 30.0 * f, Pal.a(Pal.DANGER, 0.35 + 0.4 * f))


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = []
const KEPT_T: Array[StringName] = [&"_cd_until"]          # moments
const KEPT_P: Array[StringName] = [&"_target"]          # places
const KEPT_W: Array[StringName] = [&"_tele"]          # warnings, shots, other bodies


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P, KEPT_W)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P, KEPT_W)
