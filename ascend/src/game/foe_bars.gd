class_name FoeBars
extends Node2D
## The health bars over the heads of the enemies that have one (Enemy.bar_y): one node that lies over the whole crowd, over the marks
## a job leaves on them and over the effects (World adds it on Fx top's level, under the hero). Drawn by the bodies themselves a bar went
## under whoever stood in front, under the hacker's windows and under the scrawl of the stunned.
##
## Ink round white, filled from the left: the bar of the boss and of the hero (Hud), small.

const H := 5.0                     # the filled part
const EDGE := 1.7                  # the ink round it
const HALO := 1.6                  # paper round that: keeps it off a dark body or a dark effect
const LONG := {false: 36.0, true: 50.0}       # by Enemy.is_elite

var world: World
var _on: bool = false


func _init() -> void:
	z_index = 60
	material = Ink.mat()


## Called by World every frame. A frame without a bar costs nothing: the empty drawing is kept.
func tick() -> void:
	var any := false
	for e in world.enemies:
		if e.bar_y() < INF:
			any = true
			break
	if any or _on:
		_on = any
		queue_redraw()


func _draw() -> void:
	for e in world.enemies:
		var y := e.bar_y()
		if y < INF:
			paint(self, e.position + Vector2(0.0, y), e)


static func paint(ci: CanvasItem, c: Vector2, e: Enemy) -> void:
	var w: float = LONG[e.is_elite]
	var a := c - Vector2(w * 0.5, 0.0)
	var b := c + Vector2(w * 0.5, 0.0)
	Ink.seg(ci, a - Vector2(EDGE + HALO, 0.0), b + Vector2(EDGE + HALO, 0.0), H + (EDGE + HALO) * 2.0, Pal.LIGHT)
	Ink.seg(ci, a - Vector2(EDGE, 0.0), b + Vector2(EDGE, 0.0), H + EDGE * 2.0, Pal.DARK)
	Ink.seg(ci, a, b, H, Pal.LIGHT)
	Ink.seg(ci, a, a.lerp(b, clampf(e.hp / e.max_hp, 0.0, 1.0)), H, Pal.ENEMY)
