class_name Untouchable
## NOTHING CAN HURT HIM RIGHT NOW: the one look of it, whichever augment gave it to him, and the one door to it.
##
##   Untouchable.wear(p)        once, when such a card is taken: the coat hangs behind his figure from then on
##   Untouchable.give(p, sec)   nothing hurts him for so long (Player.set_invuln: everything in the game that asks whether he
##                              can be struck asks that), and he is seen in it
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


## Behind his figure and behind its white edge, so that not a line of him is covered. It works only while it is on.
class Coat extends Node2D:
	var p: Player
	var until: float = -1.0
	var at: float = -9.0

	func _ready() -> void:
		set_process(false)

	func _process(_dt: float) -> void:
		if G.t >= until or p.dead:
			visible = false
			set_process(false)
			return
		queue_redraw()

	func put_on(to: float) -> void:
		if G.t >= until:
			at = G.t
		until = maxf(until, to)
		visible = true
		set_process(true)

	func _draw() -> void:
		var left := until - G.t
		if p == null or left <= 0.0 or p.dead or p.cloaked or left < BLINK and int(left * 13.0) % 2 == 1:
			return
		var up := minf((G.t - at) / GROW, 1.0)
		var beat := int(G.t * 11.0) % 3
		var s := p.big
		draw_set_transform(Vector2(0.0, -p.z), 0.0, Vector2(p.draw_face() * s, s))
		var w := W * (1.0 + 0.9 * (1.0 - up)) + (0.0 if beat == 0 else 0.9 if beat == 1 else -0.7)      # (a hand never lays the same line twice)
		var base := Rig.LW * p.j.s + Player.EDGE * 2.0 / s
		Rig.draw_flat(self, p.j, Pal.DARK, base + (w + LINE) * 2.0 / s, Rig.HEAD_AUTO)
		Rig.draw_flat(self, p.j, Pal.GOLD, base + w * 2.0 / s, Rig.HEAD_AUTO)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func wear(p: Player) -> void:
	var c := _coat(p)
	c.until = -1.0
	p.keep(&"untouchable", FightSave.take.bind(c, [], [&"until"]), func(d: Variant) -> void:
		FightSave.give(d, c, [], [&"until"])
		if G.t < c.until:
			c.put_on(c.until))


static func give(p: Player, sec: float) -> void:
	p.set_invuln(sec)
	_coat(p).put_on(G.t + sec)


## Who gave it to him ends it early: only if nothing else has made it longer since (`to` = when it would have ended).
static func cut(p: Player, to: float) -> void:
	if p.invuln_until > to + 0.001:
		return
	p.invuln_until = G.t
	_coat(p).until = G.t


## Is he seen in it? (tests)
static func on(p: Player) -> bool:
	return G.t < _coat(p).until


## There is one for each hero, for good: a new run only empties it.
static func _coat(p: Player) -> Coat:
	var c := p.get_node_or_null(^"Untouchable") as Coat
	if c == null:
		c = Coat.new()
		c.name = &"Untouchable"
		c.p = p
		c.show_behind_parent = true
		c.material = Ink.mat()
		p.add_child(c)
		p.move_child(c, 0)
	return c
