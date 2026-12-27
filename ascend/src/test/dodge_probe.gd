extends "res://src/test/job_kit.gd"
## Dev tool (--tool=dodge_probe): CAN A PERSON DODGE THIS SHOT? One sniper aims at a hero moved by the simple
## things people really do, with a human delay between what they see and what the thumb does:
##   walk    keeps walking across the line and never reacts        turn    walks, turns back after the delay
##   stop    walks, lets go after the delay                         stand   stands, steps aside after the delay
##   PROJ=<proj> run.sh 100 headless --tool=dodge_probe --play --nosave --noui --fixed --stage=13 --job=knight
##        [--land=1|2] [--react=0.30,0.40] [--shots=12]
## Prints "DODGE land=.. stage=.. react=.. walk=<hit>/<shots> stop=.. turn=.. stand=..".

const HOWS: Array[String] = ["walk", "stop", "turn", "stand"]


func _main() -> void:
	while G.world == null or G.world.director == null or G.world.director.phase != Director.Phase.FIGHT:
		await get_tree().process_frame
	w = G.world
	p = w.player
	d = w.director
	G.bot = true                         # the pad reads bot_stick (no autopilot is running: this tool moves it)
	var shots := int(G.args.get("shots", "12"))
	for rs in String(G.args.get("react", "0.30,0.40")).split(",", false):
		var line := "DODGE land=%d stage=%d react=%.2f" % [Land.cur, int(G.args.get("stage", "13")), float(rs)]
		for how in HOWS:
			line += "  %s=%d/%d" % [how, await _shoot(how, float(rs), shots), shots]
		print(line)
	get_tree().quit()


## `n` shots at a hero who plays `how`; the number that hit him.
func _shoot(how: String, react: float, n: int) -> int:
	var hits_n := 0
	for i in n:
		fresh([], false, &"knight")
		w.set_stage(int(G.args.get("stage", "13")))
		var way := 1.0 if i % 2 == 0 else -1.0
		p.position = Vector2(-way * 210.0 if how != "stand" else 0.0, 150.0)
		var e := w.spawn_enemy(&"sniper", Vector2(-120.0 + 24.0 * float(i % 11), -300.0), {"instant": true, "stage": 13, "hp": FAR})
		var t0 := G.t
		var tele: Telegraph = null
		var locked_at := -1.0
		var x0 := p.position.x
		while G.t - t0 < 6.0:
			await get_tree().process_frame
			p.hp = p.max_hp
			p.invuln_until = 0.0
			p.mercy_until = 0.0
			if tele == null:
				for t in w.telegraphs:
					if t.owner == e:
						tele = t
				if tele == null:
					p.position.x = x0
					Pad.bot_stick = Vector2.ZERO
					continue
			if locked_at < 0.0 and tele.t >= tele.track_until:
				locked_at = G.t
			var saw := locked_at >= 0.0 and G.t - locked_at >= react
			# he crosses the line half a second before it stops, so that he is on his way when it does
			var go := tele.t >= tele.track_until - 0.5
			match how:
				"walk": Pad.bot_stick = Vector2(way, 0.0) if go else Vector2.ZERO
				"stop": Pad.bot_stick = Vector2(way, 0.0) if go and not saw else Vector2.ZERO
				"turn": Pad.bot_stick = Vector2(-way if saw else way, 0.0) if go else Vector2.ZERO
				"stand": Pad.bot_stick = Vector2(way, 0.0) if saw else Vector2.ZERO
			if G.args.has("dodge-log"):
				print("   %s t=%.3f/%.3f lock=%.2f hero=%s v=%s line=%s dir=%s stick=%s fired=%s" % [how, tele.t, tele.dur, tele.track_until, p.position, p.vel, tele.pos, tele.dir, Pad.bot_stick, tele.fired])
			if tele.fired:
				if tele.contains(p.position, Cfg.PLAYER_RADIUS):
					hits_n += 1
				break
		Pad.bot_stick = Vector2.ZERO
		w.clear_all()
	return hits_n
