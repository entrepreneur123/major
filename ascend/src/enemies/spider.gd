extends Enemy
## 으악거미 (spider) — a spider who knits: a jumper, a bobble hat, eight socks. Her wool lies about everywhere.
##
## Loop: keeps some way off
##   SPIN    0.55 s: she turns her back and up goes her behind,
##   SHOOT   a ball of wool flies from there over the spot the hero is walking to and leaves a thread on the floor (Snag, a web): up to LEN
##           px long, for STAND seconds. It hurts nobody. In it he walks at 42 % of his speed, and after HOLD seconds of walking in it it is
##           torn. No more than WEBS of them at a time,
##   and whenever he stands in one (hers or a friend's), the nearest spider comes down on him at RUSH px/s and bites:
##   BITE    a red fan of BITE_R px, WIND s; then she lies there with all her legs out for 1.0 s. The moment to hit her.
## She bites, too, when he comes close by himself.
##
## Tests: src/test/snag_check.gd (a web slows and tears, she comes when it is trodden on), motion_check, resume_check.

const RING := 205.0
const START_R := 400.0
const SPIN := 0.55
const LEN := 410.0
const SHOOT := 900.0             # px/s the ball flies
const HALF := 8.0
const STAND := 8.0
const HOLD := 0.6
const WEBS := 4                  # so many threads lie about at a time, whoever has thrown them
const SPIN_CD := 2.6             # x Tune.tempo
const RUSH := 470.0
const RUSH_MAX := 0.9            # s she runs at most
const NEAR := 46.0               # ... and she stops this far from him
const BITE_R := 80.0
const HALF_DEG := 46.0
const WIND := 0.6
const SNAP := 0.12
const REST := 1.0
const BITE_CD := 1.3             # x Tune.tempo

var _spin_at: float = 0.0        # when she may throw the next ball ...
var _bite_at: float = 0.0        # ... and bite again
var _aim: Vector2 = Vector2.LEFT
var _web: Snag = null            # the thread that is on its way
var _end: Vector2 = Vector2.ZERO # ... and where it will end


func setup() -> void:
	radius = 25.0
	body_h = 62.0
	poise = true
	_spin_at = G.t + spawn_delay + SPAWN_TIME + 0.4 + float(seed_id % 9) * 0.17


func think(dt: float) -> void:
	match state:
		&"idle":
			if world.player.dead:
				return
			var d := dist_to_player()
			if G.t >= _bite_at:
				if (mark(wind_of(WIND)) - position).length() < BITE_R - 8.0 and _bite():
					return
				if d >= BITE_R - 8.0 and _caught() and _nearest():
					set_state(&"rush")
					Sfx.play(&"dash", 0.3, 1.6)
					return
			if G.t >= _spin_at and d < START_R and _room():
				_aim_thread()
				face_to(-_aim.x * 100.0)
				set_state(&"spin")
				Sfx.play(&"sheathe", 0.35, 1.7)
				return
			intent = &"flank" if surround(dt, RING, 0.9) > 0.0 else &"wait"
		&"spin":
			_aim_thread()
			face_to(-_aim.x * 100.0)
			if st >= SPIN:
				_shoot_thread()
		&"shoot":
			_fly(dt)
		&"rush":
			face_player()
			var v := to_player()
			if (v.length() <= NEAR + 6.0 or st >= RUSH_MAX and v.length() <= BITE_R) and _bite():
				return                                 # (it is not her turn yet: she stays at his heels and asks again)
			if st >= RUSH_MAX:
				_bite_at = maxf(_bite_at, G.t + 0.5)
				set_state(&"idle")
				return
			position = Mx.clamp_to_rect(position.move_toward(world.player.position - v.normalized() * NEAR, RUSH * dt), Cfg.ARENA, Cfg.ARENA_PAD)
		&"snap":
			if st >= SNAP:
				set_state(&"rest")
		&"rest":
			if st >= REST:
				release_token()
				set_state(&"idle")


# --- the wool ---------------------------------------------------------------------------------------------

func _room() -> bool:
	var n := 0
	for s in world.snags:
		n += 1 if s.by == kind and s.up() else 0
	for e in world.enemies:
		n += 1 if e.kind == kind and e.state == &"spin" and not e.dead else 0
	return n < WEBS


## Over the spot he is walking to.
func _aim_thread() -> void:
	var v := world.hero_at((SPIN - minf(st, SPIN) if state == &"spin" else SPIN) + 0.48) - position
	_aim = v.normalized() if v.length() > 4.0 else Vector2(-facing, 0.0)
	var box := Cfg.ARENA.grow(-6.0)
	var l := LEN
	if absf(_aim.x) > 0.01:
		l = minf(l, ((box.end.x if _aim.x > 0.0 else box.position.x) - position.x) / _aim.x)
	if absf(_aim.y) > 0.01:
		l = minf(l, ((box.end.y if _aim.y > 0.0 else box.position.y) - position.y) / _aim.y)
	_end = position + _aim * maxf(l, 30.0)


func _shoot_thread() -> void:
	if not world.fair_snag({"kind": Snag.WEB, "a": position, "b": _end, "half": HALF}):
		_spin_at = G.t + 0.7                       # (it would hold him in what is coming down already: she waits)
		set_state(&"idle")
		return
	_web = Snag.put(world, {"kind": Snag.WEB, "by": kind, "a": position, "b": position + _aim, "half": HALF, "hold": HOLD, "grow": 1.0},
		STAND, PackedVector2Array([position]))
	set_state(&"shoot")
	pop_squash(1.12, 0.9)
	Sfx.play(&"ui_flip", 0.55, 1.5)


func _fly(dt: float) -> void:
	if _web == null or not is_instance_valid(_web) or not _web.up():
		_let_go()
		set_state(&"idle")
		return
	_web.b = _web.b.move_toward(_end, SHOOT * dt)
	_web.redraw()
	if _web.b.distance_to(_end) < 1.0:
		_let_go()
		_spin_at = G.t + tempo(SPIN_CD) * (0.7 if affix == &"swift" else 1.0)
		set_state(&"idle")


## The ball is down (or she has been struck while it flew: then the thread ends there).
func _let_go() -> void:
	if _web != null and is_instance_valid(_web):
		_web.grow = 0.0
		_web.redraw()
	_web = null


## (A thread that is out is a thread: after it she waits as after a whole one.)
func on_break(was: StringName) -> void:
	_let_go()
	match was:
		&"spin":
			_spin_at = maxf(_spin_at, again_at(SPIN_CD))
		&"shoot":
			_spin_at = again_at(SPIN_CD, 1.0)
		&"rush", &"wind":
			_bite_at = maxf(_bite_at, again_at(BITE_CD))


func on_death(_h: Hit) -> void:
	_let_go()


## He stands in a thread.
func _caught() -> bool:
	if world.player.z > 1.0:
		return false
	for s in world.snags:
		if s.by == kind and s.up() and s.covers(world.player.position, Snag.BODY):
			return true
	return false


## ... and nobody of them is nearer, or on her way already.
func _nearest() -> bool:
	var d := dist_to_player()
	for e in world.enemies:
		if e != self and e.kind == kind and not e.dead and (e.state in [&"rush", &"wind"] or e.state == &"idle" and e.dist_to_player() < d):
			return false
	return true


# --- the bite ---------------------------------------------------------------------------------------------

func _bite() -> bool:
	if not want_token():
		return false
	var v := mark(wind_of(WIND)) - position
	_aim = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
	face_to(v.x)
	_warn()
	set_state(&"wind")
	return true


func plan(c: Telegraph) -> bool:
	var v := mark(wind_of(WIND)) - position
	c.shape = Telegraph.Shape.SECTOR
	c.pos = position
	c.r = BITE_R
	c.dir = v.normalized() if v.length() > 2.0 else Vector2(facing, 0.0)
	c.half = deg_to_rad(HALF_DEG)
	c.dur = WIND * windup_mul()
	return true


func _warn() -> void:
	warn_sector(position, BITE_R, _aim, HALF_DEG, WIND, dmg, {"then": _bitten})


func _bitten(_landed: bool) -> void:
	_bite_at = G.t + SNAP + REST + tempo(BITE_CD)
	set_state(&"snap")
	Sfx.play(&"slash", 0.55, 1.2)
	G.fx.star(position + _aim * 44.0 + Vector2(0.0, -24.0), 26.0, 5, Pal.DANGER, 0.1)


# ======== LOOK ========
# One drawing (the jumper and her face), a hat that is late behind her head, and eight legs that the game draws: up to a knee that is higher
# than she is and down into a sock. The socks stand on the floor while she goes over them.
#   idle     bobs in her legs; one front leg taps the floor and listens
#   spin     her back to him, her face on the floor, her behind up and trembling
#   rush     low, all legs a blur
#   wind     up on her hind legs, the four in front in the air, red socks
#   snap     down on him, face first
#   rest     flat on her belly, legs out to all sides

static var A_BODY := Brush.art(&"foes", &"spider")
static var A_HAT := Brush.art(&"foes", &"spider_hat")
static var A_SOCK := Brush.art(&"foes", &"spider_sock")
static var A_BALL := Brush.art(&"foes", &"spider_ball")

const HIPS: PackedVector2Array = [Vector2(-10, -26), Vector2(-4, -28), Vector2(4, -28), Vector2(11, -26)]
const TOES: PackedVector2Array = [Vector2(-50, 0), Vector2(-27, 0), Vector2(3, 0), Vector2(50, 0)]
const FACE: PackedVector2Array = [Vector2(21.0, -25.0), Vector2(18.0, -21.0), Vector2(22.0, -17.0)]      # the middle of her face in the three drawings

var _bob := Man.Lag.new(2.7, 0.24)       # she hangs in her legs as in springs
var _hat := Man.Lag.new(4.4, 0.18)


func draw_body() -> void:
	Kit.begin(self)
	var live := not preview and dying_t < 0.0
	var act := state if live else &"idle"
	var dt := 0.0 if Kit.mo == null else Kit.mo._dt
	var t := (G.rt if preview else G.t) + Kit.phase
	var pose := 0
	var high := 0.0                  # how far she stands up in her legs
	var rot := 0.0
	var at := Vector2.ZERO
	var up := 0.0                    # the four front legs in the air
	var out := 0.0                   # all legs out flat
	var heat := 0.0
	var sq2 := Kit.breathe(0.02, 2.6)
	match act:
		&"spin":
			var u := clampf(st / SPIN, 0.0, 1.0)
			pose = 1
			high = 3.0 * smoothstep(0.0, 0.5, u) + 1.2 * sin(st * 60.0) * smoothstep(0.4, 1.0, u)
			sq2 = Kit.stretch(0.07 * u)
		&"shoot":
			pose = 1
			high = -5.0 * exp(-9.0 * st)
		&"rush":
			high = -7.0
			rot = 0.09
			at.x = 3.0
		&"wind":
			var u := clampf(st / wind_of(WIND), 0.0, 1.0)
			up = Mx.ease(Mx.E.OUT_CUBIC, minf(u * 2.0, 1.0))
			rot = -0.42 * up
			high = 8.0 * up + 0.9 * sin(st * 64.0) * smoothstep(0.5, 1.0, u)
			at.x = -7.0 * up
			heat = smoothstep(0.15, 0.7, u)
		&"snap":
			var u := clampf(st / SNAP, 0.0, 1.0)
			var d := Vector2(_aim.x * float(facing), _aim.y)
			at = d * 26.0 * sin(PI * minf(u * 0.8 + 0.2, 1.0))
			rot = 0.3 * (1.0 - u)
			up = 1.0 - Mx.ease(Mx.E.OUT_CUBIC, u)
			heat = 1.0 - u
			high = -3.0
		&"rest":
			var u := st / REST
			out = smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.84, 1.0, u))
			pose = 2 if out > 0.5 else 0
			sq2 = Vector2(1.0, 1.0 + 0.045 * sin(st * 12.0) * out)
			high = -2.0 * out
	if live and stun_t > 0.0:
		rot += 0.1 * sin(t * 4.4)
		high += 2.0 * cos(t * 4.4)
	var g := 0.0 if Kit.mo == null else Kit.mo.gait
	high = _bob.to(high + (1.6 * sin(t * 2.1) if act == &"idle" else 0.0), dt)
	var base := at + Vector2(0.0, -high)
	# the legs: the far ones first, the near ones after the body (but for the foremost, which would run across her face)
	var sock := Kit.shade.lerp(Pal.DANGER, heat)
	for i in 4:
		_leg(i, 0, base, rot, up, out, sock, act, t)
	_leg(3, 1, base, rot, up, out, sock, act, t)
	Kit.pic(self, A_BODY, pose, 0, base, sq2, Kit.recoil(self, 0.3), rot)
	var f := FACE[pose]
	Kit.eyes_on(self, f.x + 1.6, f.y - 1.2, 7.0, 2.7, Kit.Eye.BALL, Kit.SHUT if pose == 2 and sin(st * 12.0) > 0.3 else Kit.AUTO)
	var vx := 0.0 if Kit.mo == null else Kit.mo.vel.x * Kit.side
	var tip := _hat.to(clampf(-vx * 0.0016, -0.4, 0.4) + 0.06 * sin(t * 2.1) * (1.0 - g), dt)
	Kit.prop(self, A_HAT, 0, 0, Kit.on(f.x - 0.6, f.y - 8.0), Vector2.from_angle(rot + 0.12 + tip), 0.92)
	for i in 3:
		_leg(i, 1, base, rot, up, out, sock, act, t)


func _leg(i: int, near: int, base: Vector2, rot: float, up: float, out: float, sock: Color, act: StringName, t: float) -> void:
	var dy := 7.0 if near == 1 else -6.0
	var foot := Kit.foot(i * 2 + near, 8, 96.0, 22.0, 8.0) + Vector2(TOES[i].x - (float(i * 2 + near) / 7.0 - 0.5) * 96.0, dy)
	var hip := base + HIPS[i].rotated(rot) + Vector2(0.0, 3.0 * float(near))
	var knee := Vector2((hip.x + foot.x) * 0.5 + signf(TOES[i].x) * 7.0, minf(hip.y, foot.y) - 25.0 + 5.0 * float(near))
	var toe := Vector2.RIGHT if TOES[i].x > 0.0 else Vector2.LEFT
	if i >= 2 and up > 0.0:
		# in the air, claws of wool over her head
		var air := base + Vector2(20.0 + 15.0 * float(i - 2) + 5.0 * float(near), -62.0 + 15.0 * float(i - 2) + 5.0 * float(near) + 2.0 * sin(t * 31.0 + float(i)))
		foot = foot.lerp(air, up)
		knee = knee.lerp((hip + air) * 0.5 + Vector2(-9.0, -9.0), up)
		toe = Vector2.RIGHT.rotated(-0.7 * up)
	elif i == 3 and near == 1 and act == &"idle" and Kit.beat() >= 1.0:
		foot.y -= 6.0 * maxf(0.0, sin(t * 5.2)) * float(int(t * 0.6) % 2)      # it taps and listens
	if out > 0.0:
		foot += Vector2(signf(TOES[i].x) * 13.0, 0.0) * out
		knee = knee.lerp((hip + foot) * 0.5 + Vector2(0.0, -3.0), out)
	Kit.curve(self, hip, knee, foot + Vector2(0.0, -4.0))
	Kit.prop(self, A_SOCK, 0, 0, foot, toe, 0.86, toe.x < 0.0, sock.lerp(Pal.LIGHT, 0.0 if i >= 2 else 1.0) if up > 0.0 else sock)


## A thread: two strands of wool twisted round each other, a little loose, looser while he pulls at it; the ball lies at its end.
static func snag_draw(ci: CanvasItem, s: Snag, _no: int) -> void:
	var down := s.gone()
	var to := s.b - s.a
	var l := to.length()
	if l < 4.0 or down >= 1.0:
		return
	var d := to / l
	var n := d.orthogonal()
	var wide := 4.6 + s.give().length() * 0.6
	var k := maxi(int(l / 8.0), 2)
	for strand: float in [1.0, -1.0]:
		var pts := PackedVector2Array()
		for i in k + 1:
			var u := float(i) / float(k)
			var ends := minf(minf(u, 1.0 - u) * l / 24.0, 1.0)
			var bend := sin(u * l * 0.029 + float(s.seed_id)) * 5.0 + 9.0 * down * sin(float(i) * 1.3 * strand)
			pts.append(to * u + n * (strand * sin(u * l * 0.105) * wide + bend) * ends)
		Brush.lay(ci, Telegraph.A_RIM, s.seed_id % 3, 0, pts, 3.6, Pal.ENEMY, Brush.FLAT)
	if s.grow != 0.0:
		Brush.put(ci, A_BALL, 0, 0, to + Vector2(0.0, -12.0), Vector2.from_angle(l * 0.05), Kit.PIC, Kit.GREY_L, Brush.FOE)
	else:
		Brush.put(ci, A_BALL, 0, 0, to, Vector2.from_angle(float(s.seed_id)), Kit.PIC * 0.8 * (1.0 - down), Kit.GREY_L, Brush.FOE)


# ---- a run left and taken up again (Enemy.go_on) ----

const KEPT: Array[StringName] = [&"_aim"]
const KEPT_T: Array[StringName] = [&"_spin_at", &"_bite_at"]            # (moments)
const KEPT_P: Array[StringName] = [&"_end"]            # (places)


func keep() -> Dictionary:
	var d := go_on(KEPT, KEPT_T, KEPT_P)
	d["snag"] = Snag.number(world, _web)
	return d


func take_back(d: Dictionary) -> void:
	go_back(d, KEPT, KEPT_T, KEPT_P)
	_web = Snag.numbered(world, int(d.get("snag", -1)))
	if _web != null and state == &"shoot":
		_web.grow = 1.0
