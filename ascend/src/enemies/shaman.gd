extends Enemy
## 주술사 (S10) — a floating caster that stays far away and calls a blast down on the spot where the
## hero stands. Tests "keep moving" and "hunt the caster".
##
## Loop: drift to RANGE_MIN–RANGE_MAX from the hero, squeezed to where the portrait view can see it
## (Enemy.keep_range) → cast CAST_TIME: a warning circle BLAST_R on the hero's position, locked at
## the start; it stands still with super armor → blast → spent for SPENT_TIME → COOLDOWN while it
## drifts again (the punish window: it is slow, 80 px/s, and has no other attack).
## The circle belongs to the caster: killing or stunning it mid-cast removes the circle (시전 차단).
## Takes a "ranged" attack slot. While it drifts it keeps off its ranged friends' lines (Enemy.spread_lane).
## From the round it appears the circle is not centred on the hero but pushed up to PIN px to the side of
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


## Where the blast is called down: on the hero, pushed to the side of him that is away from the pack.
func _cast_point() -> Vector2:
	var pp := world.player.position
	var k := smart()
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
# Line art from the Kit: a floating robe with a round hood and two antlers, holding a talisman card.
# The body floats HOVER px above the ground (drawn only: `z` stays 0 so the shadow stays put).

const HOVER := 16.0
## The outline: a floating bell of a robe — a round hood on top, the sides flare, and the
## hem hangs in three scallops.
static var ROBE: PackedVector2Array = Kit.drawn(PackedVector2Array([
	Vector2(0.72, -0.3), Vector2(1.0, -0.06), Vector2(0.66, 0.0), Vector2(0.33, -0.08), Vector2(0.0, 0.0),
	Vector2(-0.33, -0.08), Vector2(-0.66, 0.0), Vector2(-1.0, -0.06), Vector2(-0.74, -0.3), Vector2(-0.52, -0.48),
	Vector2(-0.54, -0.62), Vector2(-0.34, -0.73), Vector2(0.06, -0.76), Vector2(0.44, -0.71), Vector2(0.58, -0.58), Vector2(0.52, -0.46),
]), 30)
## The talisman (x -1..1 across, y -1 top .. 1 foot): a paper tag with a swallow-tail foot.
static var CHARM: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(0.92, -0.2), Vector2(0.86, 0.9), Vector2(0.0, 0.62), Vector2(-0.86, 0.9), Vector2(-0.92, -0.2),
	Vector2(-0.8, -0.96), Vector2(0.0, -0.86), Vector2(0.8, -0.96),
]), 2)


## How high the robe floats right now (bob, rise while casting, sag when spent).
func _lift() -> float:
	var up := HOVER + sin(G.t * 2.6 + _wob) * 3.0
	if preview:
		return HOVER
	if state == &"cast":
		up += 10.0 * Mx.ease(Mx.E.OUT_CUBIC, clampf(st / 0.3, 0.0, 1.0))
	elif state == &"spent":
		up -= 9.0 * (1.0 - clampf(st / SPENT_TIME, 0.0, 1.0))
	return up


## The cast begins: the talisman goes up and a thread of light points at the chosen spot.
func _fx_cast_start(target: Vector2) -> void:
	var tal := position + Vector2(0.0, -(body_h + 30.0))
	G.fx.line(tal, target, Pal.DANGER, 2.5, 0.3)
	G.fx.ring(position, 14.0, 60.0, 0.25, Pal.DARK, 3.0)
	G.fx.ring(target, BLAST_R, BLAST_R * 0.5, 0.3, Pal.DANGER, 3.0, 1.0)


## The strike frame: a bolt from above and a blast exactly as wide as the warned circle.
func _fx_blast(center: Vector2, landed: bool) -> void:
	G.fx.bolt(center + Vector2(50.0, -760.0), center, Pal.DANGER, 8.0, 0.2)
	G.fx.bolt(center + Vector2(-30.0, -760.0), center, Pal.DARK, 4.0, 0.16)
	G.fx.blast(center, BLAST_R, 0.28, Pal.DARK, 1.0)
	for i in 3:
		var d := Mx.dir(float([0.35, 2.7, 3.5][i]) + 0.4 * float(G.frame % 3))
		G.fx.dust(center + d * BLAST_R * 0.8, 4, 170.0, d)
	G.fx.star(center + Vector2(0.0, -16.0), BLAST_R * 0.8, 8, Pal.DANGER, 0.12)
	G.fx.sparks(center + Vector2(0.0, -16.0), Vector2.ZERO, 10, Pal.DARK, 560.0, 3.2, 0.3, 3.5)
	G.fx.scorch(center, BLAST_R * 0.7)
	G.fx.crack(center, BLAST_R * 0.7, 5)
	G.fx.flash(Pal.LIGHT, 0.22, 0.08)
	if not landed:
		G.fx.shake(0.3)


## The caster was killed or stunned mid-cast: the circle is gone.
func _fx_cast_cancel() -> void:
	G.fx.text(chest() + Vector2(0.0, -104.0), "시전 차단", Pal.DARK, 22, 0.9)
	G.fx.shards(chest() + Vector2(0.0, -40.0), 5, Pal.LIGHT, 320.0, 7.0)
	G.fx.ring(_target, BLAST_R, BLAST_R * 0.6, 0.2, Pal.MID, 3.0, 1.0)


func draw_body() -> void:
	Kit.begin(self)
	var live := dying_t < 0.0
	var casting := state == &"cast" and live and not preview
	var spent := state == &"spent" and live and not preview
	var up := _lift()
	var sway := sin(G.t * 2.1 + _wob) * 2.5 if not preview else 0.0
	var flare := 6.0 * Mx.ease(Mx.E.OUT_BACK, clampf(st / 0.22, 0.0, 1.0)) if casting else 0.0
	var lean := Kit.recoil(self, 0.3) - sway * 0.012
	var act := Kit.breathe(0.02, 2.6)
	if casting:
		act *= Kit.stretch(0.07 * clampf(st / 0.25, 0.0, 1.0))
	elif spent:
		act *= Kit.stretch(-0.1 * (1.0 - clampf(st / SPENT_TIME, 0.0, 1.0)))
	# the hem's tassels trail behind the sway (drawn first: the robe covers where they hang from)
	for i in 3:
		var x := lerpf(-15.0 - flare, 15.0 + flare, float(i) / 2.0) + sway
		Kit.stroke(self, Vector2(x, -up - 4.0), Vector2(x - sway * 1.5, -up + 9.0))
	# round hood + robe: one outlined bell, wide at the hem, floating
	Kit.blob(self, ROBE, Vector2(sway, -up), 26.0 + flare, 74.0, act, lean)
	# the antlers it wears
	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		var root := Kit.at(0.04 + 0.26 * sx, -0.76)
		var fork := Kit.at(0.04 + 0.56 * sx, -0.9)
		Kit.stroke(self, root, fork)
		Kit.stroke(self, fork, Kit.at(0.04 + 0.5 * sx, -1.06))
		Kit.stroke(self, fork, Kit.at(0.04 + 0.94 * sx, -0.99))
	# two folds of the robe, hanging from the shoulders
	Kit.tick(self, Kit.at(-0.3, -0.34), Kit.at(-0.34, -0.2), Kit.at(-0.46, -0.1))
	Kit.tick(self, Kit.at(0.36, -0.32), Kit.at(0.36, -0.2), Kit.at(0.46, -0.1))
	Kit.eyes(self, 0.12, -0.54, 0.3, 2.5, Kit.SHUT if spent else Kit.AUTO)
	if not live:
		return
	# the talisman: carried in front, thrust overhead while casting. Its face turns red for the cast.
	var hand := Kit.at(0.66, -0.2)
	var tp := Vector2(27.0 + sway, -34.0 - up + sin(G.t * 3.4 + _wob) * 2.0)
	if casting:
		tp = tp.lerp(Vector2(4.0 + sway, -100.0 - up), Mx.ease(Mx.E.OUT_BACK, clampf(st / 0.25, 0.0, 1.0)))
		hand = Kit.at(0.16, -0.78)
	Kit.stroke(self, hand, tp + Vector2(-2.0, 9.0))
	var grow := 1.0 + 0.25 * sin(clampf(st / 0.25, 0.0, 1.0) * PI) if casting else 1.0
	var cw := 8.0 * grow
	var ch := 12.0 * grow
	var face := Pal.DANGER if casting and not Kit.solid else Kit.shade
	Kit.thing(self, CHARM, tp, Vector2(cw, 0.0), Vector2(0.0, ch), face)
	Ink.stroke(self, tp + Vector2(0.0, -ch * 0.46), tp + Vector2(0.0, ch * 0.2), 2.2, Pal.LIGHT if casting else Kit.mark)


func draw_glow(ci: CanvasItem) -> void:
	if state == &"cast" and dying_t < 0.0:
		var f := clampf(st / CAST_TIME, 0.0, 1.0)
		Ink.glow(ci, Vector2(2.0 * float(facing), -96.0 - HOVER - 10.0), 26.0 + 30.0 * f, Pal.a(Pal.DANGER, 0.35 + 0.4 * f))
