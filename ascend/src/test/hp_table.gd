extends Node
## Dev tool: how much health every round puts on the floor, how many bodies, and the lint of all formations.
##   --tool=hp_table  (headless is enough)
func _ready() -> void:
	for n in range(1, 37):
		var f := Formations.stage(n)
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
		print("HPT %2d  bodies %3d  peak %2d  waves %d  raw %6.0f  total %6.0f  dmg x%.2f" % [n, bodies, Formations.peak(f), f.waves.size(), raw, raw * EnemyDB.hp_scale(n), EnemyDB.dmg_scale(n)])
	var bad := Formations.problems()
	for t in bad:
		print("LINT ", t)
	print("CHECK_SUM formations ok=%d fail=%d" % [Formations.count(), bad.size()])
	get_tree().quit()
