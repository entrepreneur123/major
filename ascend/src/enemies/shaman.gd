extends Enemy
## 주술사 (S10) — a floating caster that stays far away and calls a blast down on the spot where the
## hero stands. Tests "keep moving" and "hunt the caster".
##
## Loop: drift to RANGE_MIN–RANGE_MAX from the hero, squeezed to where the portrait view can see it
## (Enemy.keep_range) → cast CAST_TIME: a warning circle BLAST_R on the hero's position, locked at
## the start; it stands still with super armor → blast → spent for SPENT_TIME → COOLDOWN while it
## drifts again (the punish window: it is slow, 80 px/s, and has no other attack).
## The circle belongs to the caster: killing or stunning it mid-cast removes the circle (시전 차단).
## Takes the "ranged" attack-token slot.

const RANGE_MIN := 380.0
const RANGE_MAX := 520.0         # when it stands ABOVE the hero (the view shows ≈ 600 px up)
const RANGE_MAX_BELOW := 440.0   # BELOW the hero the thumbs cover the screen from ≈ 420 px down
const MAX_DX := 290.0            # never further than this to the side of the hero (view ≈ ±400)
const CAST_TIME := 1.0
const BLAST_R := 80.0
const BLAST_KNOCK := 60.0
const COOLDOWN := 3.5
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
			keep_range(dt, RANGE_MIN, RANGE_MAX_BELOW if below else RANGE_MAX, 1.0, MAX_DX)
			if G.t >= _cd_until and world.on_screen(position, 30.0) and want_token(true):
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


func _cast() -> void:
	_target = world.player.position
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
	_cd_until = G.t + COOLDOWN * (0.7 if affix == &"swift" else 1.0)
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
		_cd_until = G.t + COOLDOWN * 0.5
		_fx_cast_cancel()


func on_death(h: Hit) -> void:
	if h != null and state == &"cast":      # not when the director clears the floor (die(null))
		_fx_cast_cancel()


# ======== LOOK ========
# Everything below is presentation. Figure space: origin at the feet, +x = facing, y down.
# The body floats HOVER px above the ground (drawn only: `z` stays 0 so the shadow stays put).

const HOVER := 16.0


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
	G.fx.line(tal, target, Pal.a(Pal.DANGER, 0.55), 2.5, 0.3)
	G.fx.ring(position, 14.0, 60.0, 0.25, Pal.DARK, 3.0)
	G.fx.ring(target, BLAST_R, BLAST_R * 0.5, 0.3, Pal.a(Pal.DANGER, 0.6), 3.0, 1.0)


## The strike frame: a bolt from above and a blast exactly as wide as the warned circle.
func _fx_blast(center: Vector2, landed: bool) -> void:
	G.fx.bolt(center + Vector2(50.0, -760.0), center, Pal.DANGER, 8.0, 0.2)
	G.fx.bolt(center + Vector2(-30.0, -760.0), center, Pal.DARK, 4.0, 0.16)
	G.fx.blast(center, BLAST_R, 0.28, Pal.DARK, 1.0)
	G.fx.ring(center, BLAST_R * 0.6, BLAST_R * 1.25, 0.26, Pal.DARK, 5.0, 1.0)
	G.fx.star(center + Vector2(0.0, -16.0), BLAST_R * 0.8, 8, Pal.DANGER, 0.12)
	G.fx.sparks(center + Vector2(0.0, -16.0), Vector2.ZERO, 10, Pal.DARK, 560.0, 3.2, 0.3, 3.5)
	G.fx.scorch(center, BLAST_R * 0.7)
	G.fx.crack(center, BLAST_R * 0.7, 5)
	G.fx.flash(Pal.LIGHT, 0.22, 0.08)
	if not landed:
		G.fx.shake(0.3)


## The caster was killed or stunned mid-cast: the circle is gone.
func _fx_cast_cancel() -> void:
	G.fx.text(chest() + Vector2(0.0, -56.0), "시전 차단", Pal.DARK, 22, 0.9)
	G.fx.shards(chest() + Vector2(0.0, -40.0), 5, Pal.LIGHT, 320.0, 7.0)
	G.fx.ring(_target, BLAST_R, BLAST_R * 0.6, 0.2, Pal.a(Pal.DARK, 0.5), 3.0, 1.0)


func draw_body() -> void:
	var c := tint()
	var live := dying_t < 0.0
	var casting := state == &"cast" and live and not preview
	var up := _lift()
	var sway := sin(G.t * 2.1 + _wob) * 2.5 if not preview else 0.0
	var flare := 6.0 if casting else 0.0
	# pointed hood + robe: one tall triangle, wide at the hem, floating
	var apex := Vector2(2.0, -70.0 - up)
	var hl := Vector2(-25.0 - flare + sway, -up)
	var hr := Vector2(25.0 + flare + sway, -up)
	Ink.tri(self, apex, hl, hr, c)
	Ink.stroke(self, apex, hl, 5.0, c)
	Ink.stroke(self, apex, hr, 5.0, c)
	Ink.stroke(self, hl, hr, 5.0, c)
	# ragged hem
	for i in 3:
		var x := lerpf(hl.x + 7.0, hr.x - 7.0, float(i) / 2.0)
		Ink.tri(self, Vector2(x - 7.0, -up), Vector2(x + 7.0, -up), Vector2(x + sway * 0.8, -up + 11.0), c)
	if not live:
		return
	# two eyes deep in the hood
	var eye := Pal.DANGER if casting else Pal.ENEMY_EYE
	Ink.disc(self, Vector2(3.0, -44.0 - up), 2.6, eye)
	Ink.disc(self, Vector2(11.0, -43.0 - up), 2.6, eye)
	# the talisman: carried in front, thrust overhead while casting
	var tp := Vector2(24.0, -34.0 - up + sin(G.t * 3.4 + _wob) * 2.0)
	if casting:
		var f := Mx.ease(Mx.E.OUT_BACK, clampf(st / 0.25, 0.0, 1.0))
		tp = tp.lerp(Vector2(2.0, -96.0 - up), f)
		Ink.stroke(self, Vector2(6.0, -52.0 - up), tp + Vector2(0.0, 10.0), 5.0, c)
		var pulse := 13.0 + 4.0 * sin(G.t * 22.0)
		Ink.ring(self, tp, pulse, 2.5, Pal.DANGER)
	else:
		Ink.stroke(self, Vector2(8.0, -40.0 - up), tp + Vector2(-3.0, 4.0), 5.0, c)
	Ink.rect(self, Rect2(tp.x - 7.0, tp.y - 11.0, 14.0, 22.0), Pal.DARK)
	Ink.rect(self, Rect2(tp.x - 5.0, tp.y - 9.0, 10.0, 18.0), Pal.LIGHT)
	Ink.stroke(self, tp + Vector2(0.0, -5.0), tp + Vector2(0.0, 5.0), 2.0, Pal.DANGER if casting else Pal.DARK)


func draw_glow(ci: CanvasItem) -> void:
	if state == &"cast" and dying_t < 0.0:
		var f := clampf(st / CAST_TIME, 0.0, 1.0)
		Ink.glow(ci, Vector2(2.0 * float(facing), -96.0 - HOVER - 10.0), 26.0 + 30.0 * f, Pal.a(Pal.DANGER, 0.35 + 0.4 * f))
