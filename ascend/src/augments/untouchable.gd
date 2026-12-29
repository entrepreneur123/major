class_name Untouchable
## NOTHING CAN HURT HIM RIGHT NOW: the one look of it, whichever augment gave it to him, and the one door to it.
##
##   Untouchable.wear(p)        once, when such a card is taken: the coat hangs behind his figure from then on
##   Untouchable.give(p, sec)   nothing hurts him for so long (Player.set_invuln: everything in the game that asks whether he
##                              can be struck asks that), and he is seen in it
##   Untouchable.hold(p, to)    the same up to that moment, but he may end it himself: let_go(p). What others gave him goes on
##
## How it is read at a glance: his whole outline is laid a second time in gold, thick, in a black line, by a hand that never
## lays it quite the same twice. Nothing else in the game has a second outline, and gold is never an attack. In the last
## moment it blinks: then he can be struck again. (The beat after a blow is not this: there he only blinks in his job's colour.)
##
## It never lasts: whoever gives it states how long and how often in the card's text. It saves nobody from the end of the
## round's time (Director.time_up asks nothing).

const W := 5.5                      # px of gold beyond the white edge every hero has
const LINE := 2.8                   # ... and of black round it
const BLINK := 0.45                 # so long before it is over it blinks
const GROW := 0.14                  # s it takes to come up


## What is on him: two moments of the run's clock. They lie in p.vars, which a new run empties; the coat itself stays for good.
class Worn:
	var until: float = -1.0
	var at: float = -9.0


## Behind his figure and behind its white edge, so that not a line of him is covered. It works only while it is on.
class Coat extends Node2D:
	var p: Player

	func _ready() -> void:
		set_process(false)

	func _process(_dt: float) -> void:
		if G.t >= Untouchable.ends(p) or p.dead:
			visible = false
			set_process(false)
			return
		queue_redraw()

	func _draw() -> void:
		if p == null or p.dead or p.cloaked:
			return
		var left := Untouchable.ends(p) - G.t
		if left <= 0.0 or left < BLINK and int(left * 13.0) % 2 == 1:
			return
		var up := clampf((G.t - Untouchable._worn(p).at) / GROW, 0.0, 1.0)
		var beat := int(G.t * 11.0) % 3
		var s := p.big
		draw_set_transform(Vector2(0.0, -p.z), 0.0, Vector2(p.draw_face() * s, s))
		var w := W * (1.0 + 0.9 * (1.0 - up)) + (0.0 if beat == 0 else 0.9 if beat == 1 else -0.7)      # (a hand never lays the same line twice)
		var base := Rig.LW * p.j.s + Player.EDGE * 2.0 / s
		Rig.draw_flat(self, p.j, Pal.DARK, base + (w + LINE) * 2.0 / s, Rig.HEAD_AUTO)
		Rig.draw_flat(self, p.j, Pal.GOLD, base + w * 2.0 / s, Rig.HEAD_AUTO)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func wear(p: Player) -> void:
	var c := _worn(p)
	var kept: Array[StringName] = [&"at", &"until"]
	p.keep(&"untouchable", FightSave.take.bind(c, [], kept), func(d: Variant) -> void:
		FightSave.give(d, c, [], kept)
		if G.t < c.until:
			_put_on(p))


static func give(p: Player, sec: float) -> void:
	p.set_invuln(sec)
	var c := _worn(p)
	if G.t >= ends(p):
		c.at = G.t
	c.until = maxf(c.until, G.t + sec)
	_put_on(p)


static func hold(p: Player, to: float) -> void:
	if G.t >= ends(p):
		_worn(p).at = G.t
	p.vars[&"held_until"] = to
	_put_on(p)


static func let_go(p: Player) -> void:
	p.vars.erase(&"held_until")


## Is he seen in it? (tests)
static func on(p: Player) -> bool:
	return G.t < ends(p)


## The moment it comes off.
static func ends(p: Player) -> float:
	return maxf(_worn(p).until, p.held_until())


static func _worn(p: Player) -> Worn:
	var c := p.vars.get(&"untouchable") as Worn
	if c == null:
		c = Worn.new()
		p.vars[&"untouchable"] = c
	return c


## There is one coat for each hero, for good.
static func _put_on(p: Player) -> void:
	var c := p.get_node_or_null(^"Untouchable") as Coat
	if c == null:
		c = Coat.new()
		c.name = &"Untouchable"
		c.p = p
		c.show_behind_parent = true
		c.material = Ink.mat()
		p.add_child(c)
		p.move_child(c, 0)
	c.visible = true
	c.set_process(true)
