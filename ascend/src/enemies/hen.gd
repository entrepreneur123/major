extends Enemy
## 꼬꼬댁 — the hen from upstairs: a fresh perm, an apron, one wing on her hip, and never in a good mood.
## Loop: waddles up to him. Every LAY_EVERY s (each time a little later) she sits down where she is and bears down
## for SIT s → there lies an EGG (chick.gd: it hatches HATCH s later) → gets up, proud. Whoever stands in her reach is
## pecked: she rears up (a small fan, PECK_R) → bangs her beak on the floor → stays there and sees stars (REST).
## Beat it: hit her while she sits — struck, she gets up without having laid. An egg on the floor takes one or two
## blows; broken in time nothing comes out. Her eggs hatch without her as well: do not leave them for later.
## The round ends all the same: at most BROOD of hers lie or run about at once, COURT on the whole court, LAID_MAX
## in her whole life.

const RING := 88.0               # she wants to be this near
const PECK_R := 80.0
const PECK_HALF := 36.0
const PECK_FROM := 74.0
const PECK_UP := 0.55
const PECK_LEAD := 0.07          # her head comes down this long before the fan fires
const REST := 0.95
const PECK_CD := 1.7             # x Tune.tempo
const SIT := 0.95
const UP := 0.4
const FIRST_EGG := 1.5
const LAY_EVERY := 5.2           # x Tune.tempo ...
const LAY_MORE := 0.7            # ... and this much more for every one she has laid
const BROOD := 3
const COURT := 8
const LAID_MAX := 7
const EGG_KIND := &"chick"

var rest_until: float = 0.0      # she does not peck before this
var _tele: Telegraph = null
var _dir: Vector2 = Vector2.RIGHT
var _lay_at: float = -1.0
var _laid: int = 0
var _no: int = 0                 # her eggs carry this number


func setup() -> void:
	radius = 27.0
	body_h = 78.0
	_no = seed_id


func keep() -> Dictionary:
	return {"laid": _laid, "no": _no}


func take_back(d: Dictionary) -> void:
	_laid = int(d.get("laid", 0))
	_no = int(d.get("no", _no))


func think(dt: float) -> void:
	match state:
		&"idle":
			if _lay_at < 0.0:
				_lay_at = G.t + FIRST_EGG + float(seed_id % 13) * 0.12
			if dist_to_player() <= PECK_FROM + Cfg.PLAYER_RADIUS and G.t >= rest_until:
				_dir = to_player().normalized() if dist_to_player() > 1.0 else Vector2(facing, 0.0)
				if want_token():
					_tele = warn_sector(position, PECK_R, _dir, PECK_HALF, PECK_UP, dmg, {"then": _pecked, "knock": 40.0})
					face_player()
					set_state(&"rear")
					return
			if G.t >= _lay_at:
				if _may_lay():
					face_player()
					Sfx.play(&"telegraph_tick", 0.25, 0.6)
					rest_until = G.t + SIT + UP
					set_state(&"sit")
					return
				_lay_at = G.t + 1.0
			_waddle(dt)
		&"rear":
			if _tele == null or _tele.cancelled:
				_tele = null
				release_token()
				set_state(&"idle")
			elif _tele.dur - _tele.t <= PECK_LEAD:
				rest_until = G.t + PECK_LEAD + REST
				set_state(&"peck")
		&"peck":
			if _tele != null and _tele.cancelled:
				_tele = null
				release_token()
				set_state(&"idle")
			elif st >= PECK_LEAD + REST:
				rest_until = G.t + tempo(PECK_CD)
				pop_squash(0.94, 1.08)
				set_state(&"idle")
		&"sit":
			if st >= SIT:
				_lay()
				set_state(&"up")
		&"up":
			if st >= UP:
				set_state(&"idle")


func _waddle(dt: float) -> void:
	if dist_to_player() > RING + 70.0:
		walk_to(world.player.position, dt)
		intent = &"close"
	elif surround(dt, RING, 0.85, smart()) > 0.0:
		intent = &"flank"
	elif feint_step(dt):
		intent = &"feint"
	else:
		intent = &"wait"


## Room for one more?
func _may_lay() -> bool:
	if _laid >= LAID_MAX:
		return false
	var hers := 0
	var all := 0
	for e: Enemy in world.enemies:
		if e.kind == EGG_KIND and not e.dead:
			all += 1
			if e.get(&"hen_no") == _no:
				hers += 1
	return hers < BROOD and all < COURT


func _lay() -> void:
	_laid += 1
	_lay_at = G.t + tempo(LAY_EVERY + LAY_MORE * float(_laid))
	var at := Mx.clamp_to_rect(position + Vector2(-16.0 * facing, 3.0), Cfg.ARENA, Cfg.ARENA_PAD)
	var e := world.spawn_enemy(EGG_KIND, at)
	if e != null and e.has_method(&"lie"):
		e.call(&"lie", _no)
	pop_squash(0.8, 1.25)
	G.fx.dust(at, 3)
	Sfx.play(&"mark_pop", 0.45, 0.75)


func _pecked(_landed: bool) -> void:
	_tele = null
	release_token()
	Sfx.play(&"enemy_swing", 0.4, 1.35)
	G.fx.dust(position + Vector2(44.0 * facing, 2.0), 3)


func plan(c: Telegraph) -> bool:
	c.shape = Telegraph.Shape.SECTOR
	c.pos = position
	c.r = PECK_R
	c.dir = _dir
	c.half = deg_to_rad(PECK_HALF)
	c.dur = PECK_UP * windup_mul()
	return true


## Struck while she sits: nothing comes of it, she has to start again.
func on_flinch() -> void:
	_tele = null
	_lay_at = maxf(_lay_at, G.t + 1.3)


func stun(sec: float) -> void:
	super.stun(sec)
	if state == &"idle":
		on_flinch()


# ======== LOOK ========
# A bowling pin with a perm. Her body says it:
#   idle     waddles, all of her tips from leg to leg; waiting she taps her foot
#   sit      flat and wide on the floor, eyes screwed up, she trembles more and more ... and is suddenly lighter
#   up       chest out, beak up: look what I did
#   rear     the same, further back, and it shakes: this one is meant for him
#   peck     all of her behind her beak; it stays on the floor a while, then she gets up in rings

static var A_BODY := Brush.art(&"foes", &"hen")
static var A_SIT := Brush.art(&"foes", &"hen_sit")
static var A_BACK := Brush.art(&"foes", &"hen_back")
static var A_PECK := Brush.art(&"foes", &"hen_peck")
const LIFT := Vector2(0.0, -4.0)
const STRIDE := 13.0


func draw_body() -> void:
	Kit.begin(self)
	if not preview and dying_t < 0.0 and stagger_t <= 0.0 and stun_t <= 0.0:
		match state:
			&"sit":
				var u := clampf(st / SIT, 0.0, 1.0)
				var push_ := maxf(0.0, sin(u * TAU * 2.5)) * (0.4 + 0.6 * u)
				var down := Kit.stretch(0.3 * (1.0 - smoothstep(0.0, 0.16, u)) - 0.12 * push_)
				Kit.pic(self, A_SIT, 0, 0, Vector2(sin(st * 74.0) * 1.5 * push_, -1.0), down)
				_eye(15.5, -44.5, Kit.OUCH if push_ > 0.05 else Kit.SHUT)
				return
			&"up":
				var s := Kit.spring(st, 3.6, 7.0)
				_legs()
				Kit.pic(self, A_BACK, 0, 0, LIFT, Kit.stretch(0.12 * s), 0.08 * s)
				_eye(1.0, -62.0, Kit.SHUT)
				return
			&"rear":
				var u := clampf(st / PECK_UP, 0.0, 1.0)
				_legs()
				Kit.pic(self, A_BACK, 0, 0, LIFT + Vector2(sin(st * 70.0) * 1.2 * smoothstep(0.5, 1.0, u), 0.0),
					Kit.stretch(0.1 * smoothstep(0.0, 0.4, u)), 0.0, -0.16 * smoothstep(0.0, 0.7, u))
				_eye(1.0, -62.0, Kit.ANGRY)
				return
			&"peck":
				var on_floor := st < PECK_LEAD + REST * 0.5
				if on_floor:
					_legs()
					var hit := Kit.spring(maxf(st - PECK_LEAD, 0.0), 6.0, 9.0)
					Kit.pic(self, A_PECK, 0, 0, LIFT + Vector2(3.0, 0.0), Vector2(1.0 + 0.1 * hit, 1.0 - 0.1 * hit), 0.0, 0.08 + 0.03 * hit)
					_eye(43.0, -31.0, Kit.OUCH)
				else:
					# up again, and her head goes round
					var w := st - PECK_LEAD - REST * 0.5
					_legs()
					Kit.pic(self, A_BODY, 0, 0, LIFT + Vector2(2.5 * sin(w * 15.0), 0.0), Kit.stretch(0.05 * Kit.spring(w, 4.0, 5.0)), 0.13 * sin(w * 15.0))
					_eye(15.5, -60.0, Kit.SHUT)
				return
	# she waddles; when she stands one foot taps
	var tap := 0.0
	if mo.gait < 0.1 and state == &"idle" and fposmod(Kit.t * 0.6 + Kit.phase, 1.0) < 0.6:
		tap = maxf(0.0, sin(Kit.t * 11.0 + Kit.phase))
	_legs(tap)
	var g := Kit.gait(2.0, 0.08)
	Kit.pic(self, A_BODY, 0, Kit.boil(2), LIFT + Vector2(0.0, -g.x), Kit.breathe(0.03), Kit.recoil(self, 0.4), g.y)
	_eye(15.5, -60.0, Kit.ANGRY if stun_t <= 0.0 and stagger_t <= 0.0 and dying_t < 0.0 else Kit.AUTO)


func _eye(x: float, y: float, mood: int) -> void:
	Kit.eyes_on(self, x, y, 0.0, 5.4, Kit.Eye.BALL, mood)


## `tap` 0..1: how high the front foot is.
func _legs(tap: float = 0.0) -> void:
	for i in 2:
		var at := Kit.foot(i, 2, 16.0, STRIDE, 5.0)
		if i == 1:
			at.y -= 4.0 * tap
		var top := Vector2(-6.0 + 12.0 * float(i), -15.0)
		Kit.leg(self, top, at, 7.0, -0.5 - Kit.knee(top, at, 15.0))
