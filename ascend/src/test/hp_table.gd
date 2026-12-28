extends Node
## Dev tool: how much health every stage of every land puts on the floor, how many bodies, and the lint of all formations
## on every shape of screen that matters.
##   --tool=hp_table [--hpt-land=2]  (headless is enough)

const SHAPES: Array[Vector2] = [Vector2(720, 1280), Vector2(720, 1440), Vector2(720, 1600), Vector2(960, 1280)]


func _ready() -> void:
	var only := int(G.args.get("hpt-land", "0"))
	var bad := 0
	var ok := 0
	for land in range(1, Land.last_made() + 1):
		if only > 0 and land != only:
			continue
		for n in range(1, Land.STAGES + 1):
			var f := Formations.stage(n, land)
			var raw := 0.0
			var bodies := 0
			for w: Dictionary in f.waves:
				for u: Dictionary in w.units:
					var d: Dictionary = EnemyDB.DATA[u.kind]
					var hp := float(u.get("hp", d.hp))
					if u.has("elite"):
						hp *= 2.5
					hp *= float(u.get("hp_mul", 1.0))          # (a champion's: CHAMP_HP unless its row says another)
					raw += hp
					bodies += 1
			print("HPT %d-%-2d  bodies %3d  peak %2d  waves %d  raw %6.0f  total %6.0f  dmg x%.2f  heat %4.1f" % [land, n, bodies, Formations.peak(f), f.waves.size(), raw, raw * Land.hp_at(n, land), Land.dmg_at(n, land), Land.heat_at(n, land)])
		var said := {}
		for size in SHAPES:
			Cfg.layout(size)
			for t in Formations.problems(land):
				if not said.has(t):
					said[t] = true
					print("LINT land %d (%dx%d) %s" % [land, int(size.x), int(size.y), t])
		bad += said.size()
		ok += Land.STAGES
	print("CHECK_SUM formations ok=%d fail=%d" % [ok, bad])
	get_tree().quit()
