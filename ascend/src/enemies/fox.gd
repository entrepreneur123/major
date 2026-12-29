extends Enemy
## 바꿔치기 (fox) — a fox with a leaf on its forehead, as foxes wear it who can be somewhere else in a moment.
##
## Loop: keeps well away from the hero
##   TRICK   it puts a parcel with a fuse down where it stands. A red circle of R px round it fills in FUSE seconds. The fox puts its paws
##           together; LEAF seconds before the trick the same leaf lies on the hero's head, too. When LEFT seconds are left on the fuse, puff:
##           the fox stands where he was, and he stands on the parcel. When it goes off, NUTS acorns fly out of it and come down across
##           the way he runs (a small red circle for each, NUT_FLY seconds): just to run on is not enough,
##   GLOAT   1.0 s: it holds its belly. The moment to hit it.
## The trick fails (OOPS: it stays where it is, its own parcel goes off under it and costs it a quarter of its life, and it sees stars for
## 1.6 s) when he is more than FAR px away by then, or in the air, or in the middle of a skill, or when he could not walk out of where he
## would be put (World.fair_at). If the fox falls before the parcel goes off, the parcel is nothing but a box.
##
## Tests: src/test/snag_check.gd (the two change places, he has the time to walk out, the trick can fail), motion_check, resume_check.

const RING := 250.0
const FROM_R := 130.0            # it begins when he is no nearer than this ...
const START_R := 370.0           # ... and no further away
const CLOSE := 1.5               # s it waits for him to go away: then it does it under his nose, and against the wall if need be
const FUSE := 2.2
const LEFT := 1.0                # s he has to walk out: LATEST at least
const LATEST := 0.92
const LEAF := 0.7
const FAR := 430.0
const R := 92.0
const WALL := 70.0               # px from the border at least: from there he can walk out to all sides
const GLOAT := 1.0
const OOPS := 1.6
const SELF := 0.25               # of its life
const NUTS := 3                  # acorns that fly out of the box when it bursts ...
const NUT_FLY := 0.75
const NUT_R := 40.0
const NUT_GAP := 84.0            # px from one to the next
const NUT_BITE := 0.6            # x its damage
const NUT_APEX := 90.0
const COOLDOWN := 4.2            # x Tune.tempo

var _cd_until: float = 0.0
var _at: Vector2 = Vector2.ZERO      # where the parcel stands
var _oops: bool = false


func setup() -> void:
	radius = 21.0
	body_h = 92.0
	poise = true
	_cd_until = G.t + spawn_delay + SPAWN_TIME + 0.6 + float(seed_id % 9) * 0.2


func think(dt: float) -> void:
	match state:
		&"idle":
			if world.player.dead:
				return
			var d := dist_to_player()
			if G.t >= _cd_until + (CLOSE if d <= FROM_R else 0.0) and d < START_R and (d <= FROM_R or Cfg.ARENA.grow(-WALL).has_point(position)) and not _another() and want_token():
				_at = position
				_oops = false
				face_player()
				_warn()
				set_state(&"trick")
				Sfx.play(&"fuse", 0.55, 1.1)
				return
			intent = &"flank" if surround(dt, RING, 0.9) > 0.0 else &"wait"
		&"trick":
			face_player()
			var left := FUSE * windup_mul() - st
			if left > LEFT or _oops:
				if left <= 0.0:
					set_state(&"idle")               # (its warning was taken away)
				return
			if _can():
				_swap()
			elif left <= LATEST:
				_oops = true
				Sfx.play(&"ui_deny", 0.6, 1.2)
		&"gloat":
			if st >= GLOAT:
				set_state(&"idle")
		&"oops":
			if st >= OOPS:
				set_state(&"idle")


func on_break(was: StringName) -> void:
	if was == &"trick":
		_cd_until = maxf(_cd_until, again_at(COOLDOWN))


## One parcel at a time: two of these tricks at once are no trick any more.
func _another() -> bool:
	for e in world.enemies:
		if e != self and e.kind == kind and not e.dead and (e.state == &"trick" or not e.telegraphs.is_empty()):
			return true
	return false


## Can he be put there now? Not in the air, not out of a skill, not where he could not walk out.
func _can() -> bool:
	var p := world.player
	return not p.dead and not p.input_locked and not world.fooled and p.z <= 1.0 and p.push.length() < 60.0 \
		and not StringName(String(p.act.get("kind", ""))) in [&"skill", &"sub"] and dist_to_player() <= FAR and world.fair_at(_at)


func _swap() -> void:
	var p := world.player
	var his := p.position
	_puff(his, position)
	position = Mx.clamp_to_rect(his, Cfg.ARENA, Cfg.ARENA_PAD)
	p.teleport(_at)
	p.pop_squash(0.8, 1.22)
	mo.still(facing)
	_cd_until = G.t + GLOAT + LEFT + tempo(COOLDOWN) * (0.7 if affix == &"swift" else 1.0)
	set_state(&"gloat")
	Sfx.play(&"blink", 0.8, 1.0)


## Smoke at both ends, and a ring round him: he is over HERE now.
func _puff(a: Vector2, b: Vector2) -> void:
	for at: Vector2 in [a, b]:
		G.fx.play(A_PUFF, at + Vector2(0.0, -34.0), Vector2.RIGHT, Kit.PIC * 1.15, 0.26, {"col": Kit.GREY_L, "mode": Brush.FOE})
	G.fx.ring(b, 20.0, 74.0, 0.3, Pal.DARK, 6.0, 1.0)


func plan(c: Telegraph) -> bool:
	c.pos = position
	c.r = R
	c.dur = FUSE * windup_mul()
	return true


func _warn() -> void:
	var tele := warn_circle(_at, R, FUSE, dmg, {"heavy": true, "knock": 60.0, "then": _boom})
	G.fx.custom(_parcel(tele, get_instance_id()), tele.dur)


## It was full of acorns: they come down where he is running to, in a row across his way. (None where it would shut him in.)
func _nuts() -> void:
	var to := world.hero_at(NUT_FLY)
	var way := to - world.hero_at(NUT_FLY - 0.2) if on_the_run() else to - _at
	var side := (way.normalized() if way.length() > 1.0 else Vector2.DOWN).orthogonal() * NUT_GAP
	for i in NUTS:
		var at := to + side * float(i - NUTS / 2)
		if not Cfg.ARENA.has_point(at) or not world.fair_circle(at, NUT_R, NUT_FLY, self):
			continue
		world.hazard_circle(at, NUT_R, NUT_FLY, dmg * NUT_BITE, {"by": kind, "knock": 30.0, "quiet": true, "then": _cracked.bind(at)})
		world.shoot({"team": 1, "pos": _at, "radius": 8.0, "amount": 0.0, "lob": {"to": at, "dur": NUT_FLY, "h": NUT_APEX}, "draw_fn": _nut_look})


static func _cracked(_landed: bool, at: Vector2) -> void:
	G.fx.foe_dust(at, 3, 100.0)
	Sfx.play(&"hit_shot", 0.4, 1.3)


static func _nut_look(p: Projectile) -> void:
	Brush.put(p, A_NUT, 0, 0, Vector2(0.0, -p.height), Vector2.from_angle(p.age * 11.0), Kit.PIC, Kit.GREY_L, Brush.FOE)


func _boom(_landed: bool) -> void:
	release_token()
	G.fx.explosion(_at, R, false, Pal.ENEMY)
	Sfx.play(&"explosion_s", 0.85)
	_nuts()
	if not _oops:
		return
	_cd_until = G.t + OOPS + tempo(COOLDOWN)
	set_state(&"oops")
	pop_squash(0.8, 1.25)
	hp = maxf(1.0, hp - max_hp * SELF)
	hp_bar_until = G.t + 2.0


# ======== LOOK ========
# A fox upright on two thin legs, tip-toe; the tail is as big as it is and has a will of its own.
#   idle     bent forward, the long nose goes first; the tail sways behind in slow arcs
#   trick    it straightens up, paws together, eyes shut; the tail stands and trembles
#   gloat    it has a parcel no more, and shakes with laughter
#   oops     hands up, mouth open; and after it black as soot, on its toes, seeing stars

static var A_BODY := Brush.art(&"foes", &"fox")
static var A_TAIL := Brush.art(&"foes", &"fox_tail")
static var A_LEAF := Brush.art(&"foes", &"fox_leaf")
static var A_PARCEL := Brush.art(&"foes", &"fox_parcel")
static var A_PUFF := Brush.art(&"foes", &"fox_puff")
static var A_NUT := Brush.art(&"foes", &"fox_nut")
const LEG := 14.0
const BROW: PackedVector2Array = [Vector2(15.0, -57.0), Vector2(8.6, -63.0), Vector2(-0.4, -65.0)]      # where the leaf sits, ...
const EYE: PackedVector2Array = [Vector2(15.0, -52.6), Vector2(10.4, -58.4), Vector2(3.4, -61.0)]     # ... and the eyes, in the three drawings

var _sway := Man.Lag.new(1.9, 0.2)
var _flap := Man.Lag.new(4.2, 0.2)


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0
	var act := state if live else &"idle"
	var dt := 0.0 if Kit.mo == null else Kit.mo._dt
	var t := (G.rt if preview else G.t) + Kit.phase
	var pose := 0
	var lean := Kit.recoil(self, 0.3)
	var sq2 := Kit.breathe(0.02, 2.3)
	var stand := 0.0                 # up on its toes
	var tail := 0.1 * sin(t * 1.7)
	var tail_k := 1.0
	var eye := Kit.AUTO
	var soot := 0.0
	var shake := 0.0
	match act:
		&"trick":
			var full := FUSE * windup_mul()
			var u := clampf(st / full, 0.0, 1.0)
			var near := smoothstep(full - LEFT - LEAF, full - LEFT, st)
			pose = 0 if st < 0.3 else (2 if _oops else 1)
			lean += 0.24 * smoothstep(0.0, 0.1, st) * (1.0 - smoothstep(0.22, 0.34, st))      # (it puts the parcel down)
			stand = 3.0 * smoothstep(0.3, 0.6, st)
			tail = 0.24 + 0.05 * sin(st * 52.0) * near
			tail_k = 1.0 + 0.1 * near
			eye = Kit.SHUT if pose == 1 else Kit.AUTO
			shake = 1.2 * near * (1.0 if not _oops else 2.0)
			sq2 = Kit.stretch(0.05 * u)
		&"gloat":
			var ha := absf(sin(st * 15.0))
			lean += -0.1 + 0.12 * ha
			sq2 = Vector2(1.0 + 0.04 * ha, 1.0 - 0.06 * ha)
			eye = Kit.SHUT
			tail = 0.25 * sin(st * 9.0)
		&"oops":
			soot = 1.0 - smoothstep(OOPS - 0.4, OOPS, st)
			pose = 2 if st < 0.35 else 0
			lean += 0.09 * sin(st * 4.4)
			tail = -0.35 + 0.1 * sin(st * 4.4 - 1.0)
			eye = Kit.SHUT
	Kit.walk(self, 2, LEG + stand, 13.0, 23.0, 7.0, 6.0, 1.5)
	var g := Kit.gait(3.0, 0.05)
	var base := Vector2(shake * sin(t * 61.0), -g.x - stand)
	var vx := 0.0 if Kit.mo == null else Kit.mo.vel.x * Kit.side
	var fur := Kit.shade.lerp(Kit.GREY_M, soot)
	tail += _sway.to(clampf(-vx * 0.0021, -0.4, 0.4) - g.y * 2.0, dt)
	Kit.prop(self, A_TAIL, 1 if absf(tail) > 0.2 else 0, 0, base + Vector2(-7.0, -13.0), Vector2.from_angle(tail - 0.1), tail_k, false, fur)
	Kit.pic(self, A_BODY, pose, 0, base, sq2, lean, g.y, fur)
	var e := EYE[pose]
	Kit.eyes_on(self, e.x, e.y, 7.6, 3.0, Kit.Eye.SLEEPY, eye)
	var b := BROW[pose]
	var flap := _flap.to(clampf(-vx * 0.0024, -0.5, 0.5), dt)
	if act != &"oops":
		Kit.prop(self, A_LEAF, 0, 0, Kit.on(b.x, b.y), Vector2.from_angle(flap + 0.12 * sin(t * 2.9) + 0.25), 0.82)


## The parcel on the floor, and in the last moments before the trick a leaf on the hero's head. (Drawn by Fx, over everybody: he stands on
## it afterwards. Made in a static function: it lives as long as its warning does, not as long as the fox.)
static func _parcel(tele: Telegraph, fox_id: int) -> Callable:
	return func(ci: CanvasItem, _u: float) -> void:
		if tele.fired or tele.cancelled:
			return
		var left := tele.dur - tele.t
		var hot := 1.0 - clampf(left / LEFT, 0.0, 1.0)
		var beat := 1.0 + 0.07 * sin(tele.t * (14.0 + 26.0 * hot)) * (0.4 + hot)
		var grow := Mx.ease(Mx.E.OUT_BACK, clampf(tele.t / 0.2, 0.0, 1.0))
		Brush.put(ci, A_PARCEL, 0, 0, tele.pos + Vector2(0.0, 4.0), Vector2.from_angle(0.05 * sin(tele.t * 31.0) * (0.3 + hot)), Kit.PIC * beat * grow, Kit.GREY_L, Brush.FOE)
		var tip := tele.pos + Vector2(9.0, -26.0 * beat)
		Ink.disc(ci, tip, 4.0 + 2.0 * sin(tele.t * 40.0), Pal.DANGER)
		var p := G.player
		var who := instance_from_id(fox_id) as Enemy if left < LEFT + LEAF else null
		if who != null and who.state == &"trick" and p != null and not p.dead:
			var k := clampf((LEFT + LEAF - left) / 0.25, 0.0, 1.0)
			Brush.put(ci, A_LEAF, 0, 0, p.position + Vector2(0.0, -Rig.BODY_H - 26.0 * (1.0 - k) - p.z), Vector2.from_angle(0.5 * (1.0 - k) + 0.12 * sin(tele.t * 9.0)), Kit.PIC * 1.25, Kit.GREY_L, Brush.FOE)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_oops"]
const KEPT_T: Array[StringName] = [&"_cd_until"]            # (moments)
const KEPT_P: Array[StringName] = [&"_at"]            # (places)


func keep() -> Dictionary:
	return go_on(KEPT, KEPT_T, KEPT_P)


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P)
	for t in telegraphs:
		G.fx.custom(_parcel(t, get_instance_id()), t.dur - t.t)      # (the box stands there again; its warning does by itself)
