class_name Feel
## The hit-feel table: ONE place that decides how every class of hit responds, so the whole game
## feels consistent. Jobs only choose a feel class per hit (Hit.feel).
##
##   stop    seconds the world freezes (once per strike, not per target)
##   shake   camera trauma added (0..1)
##   knock   default knockback slide in px (Hit.knock >= 0 overrides)
##   sparks  ink streak count per target
##   sfx     impact sound id
##   haptic  0 none | 1 light | 2 medium | 3 heavy
##   zoom    camera zoom punch
##   num     damage number size

const TABLE := {
	&"light":  {"stop": 0.035, "shake": 0.15, "knock": 10.0, "sparks": 5, "sfx": &"hit_light", "haptic": 1, "zoom": 0.0, "num": 24, "star": 26.0},
	&"medium": {"stop": 0.050, "shake": 0.22, "knock": 24.0, "sparks": 7, "sfx": &"hit_medium", "haptic": 1, "zoom": 0.0, "num": 26, "star": 34.0},
	&"heavy":  {"stop": 0.085, "shake": 0.42, "knock": 60.0, "sparks": 11, "sfx": &"hit_heavy", "haptic": 2, "zoom": 0.035, "num": 30, "star": 52.0},
	&"blade":  {"stop": 0.040, "shake": 0.16, "knock": 14.0, "sparks": 6, "sfx": &"hit_blade", "haptic": 1, "zoom": 0.0, "num": 24, "star": 0.0},
	&"blade_heavy": {"stop": 0.075, "shake": 0.38, "knock": 40.0, "sparks": 11, "sfx": &"hit_heavy", "haptic": 2, "zoom": 0.03, "num": 30, "star": 0.0},
	&"skill":  {"stop": 0.060, "shake": 0.35, "knock": 30.0, "sparks": 8, "sfx": &"hit_heavy", "haptic": 2, "zoom": 0.02, "num": 28, "star": 40.0},
	&"shot":   {"stop": 0.018, "shake": 0.12, "knock": 20.0, "sparks": 5, "sfx": &"hit_shot", "haptic": 1, "zoom": 0.0, "num": 24, "star": 24.0},
	&"blast":  {"stop": 0.085, "shake": 0.45, "knock": 120.0, "sparks": 8, "sfx": &"hit_heavy", "haptic": 3, "zoom": 0.035, "num": 30, "star": 0.0},
	&"proc":   {"stop": 0.0, "shake": 0.05, "knock": 0.0, "sparks": 3, "sfx": &"", "haptic": 0, "zoom": 0.0, "num": 20, "star": 0.0},
	&"dot":    {"stop": 0.0, "shake": 0.0, "knock": 0.0, "sparks": 0, "sfx": &"", "haptic": 0, "zoom": 0.0, "num": 18, "star": 0.0},
}

const CRIT_STOP := 0.03
const CRIT_SHAKE := 0.10
const KILL_STOP_MIN := 0.07
const KILL_SHAKE := 0.12


static func row(id: StringName) -> Dictionary:
	return TABLE.get(id, TABLE[&"light"])


## Per-target response: sparks, impact star, damage number. `index` = how many targets this
## strike already hit (sparks only for the first few, to keep big hits readable and cheap).
static func hit(e: Enemy, h: Hit, index: int) -> void:
	if h.silent:
		return
	var fx := G.fx
	var r := row(h.feel)
	var at := e.chest()
	var dir := h.dir if h.dir != Vector2.ZERO else (e.position - h.origin).normalized()
	at -= dir * e.radius * 0.3
	if index < 4:
		var n: int = r.sparks
		if n > 0:
			fx.sparks(at, dir, n, Ink.INK, 460.0 if h.src != &"proc" else 300.0, 0.6, 0.2, 3.0)
		if float(r.star) > 0.0:
			fx.star(at, float(r.star), 5, Ink.INK, 0.1)
		if h.melee and (h.feel == &"blade" or h.feel == &"blade_heavy"):
			# a quick cut line through the body, along the swing
			var n2 := dir.orthogonal() * (26.0 if h.feel == &"blade" else 40.0)
			fx.line(at - n2 - dir * 8.0, at + n2 + dir * 8.0, Ink.INK, 5.0, 0.1)
		if h.crit:
			fx.sparks(at, dir, 6, Ink.RED, 700.0, 0.7, 0.22, 3.5)
			fx.star(at, 60.0, 7, Ink.RED, 0.14)
	if h.src != &"dot" or h.amount >= 1.0:
		fx.number(at + Vector2(0, -24), h.amount, h.crit, Ink.INK, int(r.num))
	if h.blocked:
		fx.text(at + Vector2(0, -50), "막힘", Ink.INK_SOFT, 18, 0.5)


## Once per strike: hitstop, shake, zoom, haptics, impact sound.
static func strike(h: Hit, hits: int, any_crit: bool, any_kill: bool) -> void:
	if h.silent or hits <= 0:
		return
	var fx := G.fx
	var r := row(h.feel)
	var stop: float = r.stop
	var shake: float = r.shake
	if stop > 0.0:
		stop += minf(0.024, 0.008 * (hits - 1))
		if any_crit:
			stop += CRIT_STOP
		if any_kill and h.is_direct():
			stop = maxf(stop, KILL_STOP_MIN)
		# fast attackers get shorter stops so the combo keeps flowing
		stop *= clampf(pow(G.player.stats.get_stat(&"aspd"), -0.5), 0.5, 1.0)
		fx.hitstop(stop)
	if any_crit:
		shake += CRIT_SHAKE
	if any_kill and h.is_direct():
		shake += KILL_SHAKE
	if shake > 0.0:
		fx.shake(shake, 0.6 if (h.src == &"basic" or h.src == &"proc") else 1.0)
	var zoom: float = r.zoom
	if any_crit:
		zoom += 0.012
	if zoom > 0.0:
		fx.zoom_punch(zoom)
	var hap: int = r.haptic
	if any_crit:
		hap = maxi(hap, 2)
	G.haptic(hap)
	if any_crit:
		Sfx.play(&"hit_crit")
	var sfx: StringName = r.sfx
	if sfx != &"":
		Sfx.play(sfx, 1.0, 1.0 + minf(hits - 1, 4) * 0.03)


## An enemy just died (still on screen for the 0.15 s swell).
static func kill(e: Enemy, h: Hit) -> void:
	if e.is_boss:
		boss_kill(e)
		return
	Sfx.play(&"kill_big" if e.is_elite else &"kill")
	if e.is_elite:
		G.fx.shake(0.4)
		G.fx.zoom_punch(0.04)


## The body bursts: shards + ink splat.
static func enemy_burst(e: Enemy) -> void:
	var fx := G.fx
	var c := e.chest()
	fx.shards(c, 8 if not e.is_elite else 14, Ink.INK_SOFT, 460.0, 9.0 * e.draw_scale)
	fx.ink_burst(c, 6, Ink.INK, 300.0, 6.0)
	fx.splat(e.position, (e.radius + 8.0) * e.draw_scale)
	fx.ring(e.position, e.radius, e.radius * 3.2, 0.2, Ink.INK, 4.0)


static func boss_kill(e: Enemy) -> void:
	var fx := G.fx
	fx.hitstop(0.22, true)
	fx.impact_frame(4)
	fx.shake(1.0)
	fx.slowmo(0.25, 0.9)
	fx.zoom_punch(0.16)
	fx.flash(Ink.PAPER, 0.7, 0.3)
	fx.crack(e.position, 180.0, 9, 6.0)
	for i in 3:
		fx.ring(e.position, 30.0, 260.0 + i * 120.0, 0.45 + i * 0.12, Ink.INK, 8.0)
	fx.shards(e.chest(), 20, Ink.INK_SOFT, 620.0, 14.0)
	fx.ink_burst(e.chest(), 16, Ink.INK, 460.0, 9.0, 0.7)
	Sfx.play(&"boss_die")
	G.haptic(3)


static func player_hurt(p: Player, h: Hit, big: bool) -> void:
	var fx := G.fx
	fx.hitstop(0.12 if big else 0.09)
	fx.shake(0.8 if big else 0.5)
	fx.vignette(0.5 if big else 0.35)
	fx.shards(p.chest(), 6, Ink.INK, 380.0, 7.0)
	fx.sparks(p.chest(), (p.position - h.origin).normalized(), 6, Ink.RED, 520.0, 0.8, 0.24, 3.5)
	fx.number(p.chest() + Vector2(0, -30), h.amount, false, Ink.RED, 26)
	if big:
		fx.slowmo(0.6, 0.12)
	Sfx.play(&"hurt")
	G.haptic(3)


static func player_death(p: Player) -> void:
	var fx := G.fx
	fx.hitstop(0.3, true)
	fx.impact_frame(4)
	fx.slowmo(0.15, 1.2)
	fx.zoom_punch(0.22)
	fx.shake(0.9)
	fx.dim(0.45)
	fx.ink_burst(p.chest(), 14, Ink.INK, 380.0, 8.0, 0.8)
	Sfx.play(&"player_death")
	G.haptic(3)


## Shared "a skill was cast" beat for jobs.
static func cast(p: Player) -> void:
	G.fx.ring(p.position, 10.0, 96.0, 0.22, Ink.INK, 5.0)
	G.fx.zoom_punch(0.03)
