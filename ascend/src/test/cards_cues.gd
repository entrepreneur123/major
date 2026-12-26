extends Node
## Dev tool (--tool=cards_cues): says when the rule cards show something, so that a second run with the same
## arguments and --gfx --shots=DIR --shot-at=.. can photograph it. Use with --fixed and without --fast.
## Prints CUE ring <real time>  (Perks._cue)  and  CUE heal <real time> +<n>  (the life-steal number).

var _ring := -1.0
var _show := 0.0


func _process(_dt: float) -> void:
	if G.world == null or G.world.player == null:
		return
	var p: Player = G.world.player
	var at := float(p.vars.get(&"perk_cue", -1.0))
	if at > _ring:
		print("CUE ring %.2f" % G.rt)
	_ring = at
	if p._ls_show < _show - 1.5:
		print("CUE heal %.2f +%d" % [G.rt, int(_show)])
	_show = p._ls_show
