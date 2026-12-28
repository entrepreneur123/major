extends Node
## Dev tool: HOW OFTEN WHAT THE QUESTS COUNT REALLY HAPPENS. Beside a bot's run it prints a line for every stage that was won, from
## which tools/meta_rate.py makes the table the numbers in Chars.QUEST and Quests stand on.
##   run.sh 300 --headless -- --bot --botui --autopick=0.3 --fixed --fast=8 --nosave --job=knight --bot-skill=0.35 --seed=1 --tool=meta_rate
## RATE stage time hurt hp kills run_time prisms combo       (time: of the fight; run_time: of the whole run so far, both in world seconds)

var _seen := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_dt: float) -> void:
	var n := Acct.stat("stage")
	if n == _seen or G.dir == null:
		return
	_seen = n
	var d := G.dir
	var p := G.world.player
	print("RATE %d %.2f %d %.3f %d %.1f %d %d" % [d.stage, d.stage_time, d.hurt_n, p.hp / maxf(p.max_hp, 1.0), p.kills - d._kills_then, d.run_time, Acct.stat("prism"), d._round_combo])
