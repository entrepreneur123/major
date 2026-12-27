extends Node
## --tool=resume_probe: leaves the run and picks it up again, over and over, in the middle of a played run
## (use it with --bot --savetest), and compares what stood on the floor before with what stands there after.
##   --resume-every=SEC   seconds of play between two leaves (default 3)
##   --resume-n=N         quit after N of them (default 40)
##   --resume-win         leave only in the middle of a win gesture (the bot's thumb rests in every clear beat)
## Prints one line per leave: RESUME n stage phase foes ok | FAIL <what differs>, then RESUME_DONE.

var _next: float = 0.0
var _n: int = 0
var _bad: int = 0
var _by_phase: Dictionary = {}
var _worst_us: int = 0
var _sum_us: int = 0
var _pack_us: int = 0
var _bytes: int = 0


func _process(_dt: float) -> void:
	var dir := G.dir
	if dir == null or dir.phase == Director.Phase.IDLE or not dir.can_save():
		return
	if G.args.has("resume-win"):
		G.bot_node.set(&"_idle", dir.phase == Director.Phase.CLEAR)
		if not G.world.player.winning():
			return
	if _next <= 0.0:
		_next = dir.run_time + float(G.args.get("resume-every", "3"))
	if dir.run_time < _next or dir.phase == Director.Phase.AUGMENT:
		return
	_n += 1
	_leave_and_resume()
	_next = G.dir.run_time + float(G.args.get("resume-every", "3"))
	if _n >= int(G.args.get("resume-n", "40")):
		print("RESUME_DONE n=%d bad=%d phases=%s save_us_avg=%d max=%d of_it_packing=%d file_bytes=%d" % [_n, _bad, str(_by_phase), _sum_us / _n, _worst_us, _pack_us / _n, _bytes])
		get_tree().quit()


func _look() -> Dictionary:
	var dir := G.dir
	var p := G.player
	var foes: Array[String] = []
	for e in G.world.enemies:
		if e.dead:
			continue
		# a foe on its way in is compared by its post: it comes in again
		var at := e.post if e.posted else e.position
		foes.append("%s %.0f,%.0f hp%.2f/%.0f dmg%.2f %s%s%s pl%d r%.1f sq%d %s" % [e.kind, at.x, at.y, e.hp, e.max_hp, e.dmg,
			"E" if e.is_elite else "-", "C" if e.is_champ else "-", String(e.affix), e.plating, e.radius, e.squad, "post" if e.posted else "free"])
	foes.sort()
	return {
		"stage": dir.stage, "wave": "%d/%d" % [dir.wave, dir.waves], "foes": foes, "t": "%.2f" % dir.stage_time, "age": "%.2f" % (G.t - dir._wave_at),
		"mid": dir._midline_armed, "frenzy": G.world.frenzy, "at": "%.0f,%.0f" % [p.position.x, p.position.y],
		"hp": "%.2f/%.2f" % [p.hp, p.max_hp], "shield": "%.2f" % p.shield, "cd": "%.2f" % p.cd_skill.left(), "cd2": "%.2f" % p.cd_sub.left(),
		"spent": str(dir._spent()), "keep": _keeps(p), "calm": "%.2f" % Prisms.barrier_calm(p), "digest": _build(p), "time": "%.2f" % dir.run_time,
	}


## The plain numbers among what his job and his cards keep (--tool=resume_check looks at all of it, with what may differ and why).
func _keeps(p: Player) -> String:
	var out := PackedStringArray()
	var d := p.pack_keeps()
	for k: String in d:
		if d[k] is float:
			out.append("%s=%.3f" % [k, d[k]])
	return " ".join(out)


## The hero's build without what comes and goes by itself (a buff for standing still, for a kill …): that is
## earned again within a second and is not kept.
func _build(p: Player) -> String:
	var all := p.stats.mods
	p.stats.mods = all.filter(func(m: Dictionary) -> bool: return m.kind != "buff")
	p.stats._dirty = true
	var out := G.dir._digest()
	p.stats.mods = all
	p.stats._dirty = true
	return out


func _leave_and_resume() -> void:
	var dir := G.dir
	var ph: String = Director.Phase.keys()[dir.phase]
	_by_phase[ph] = int(_by_phase.get(ph, 0)) + 1
	var a := _look()
	var fighting := dir.phase == Director.Phase.FIGHT
	var won := dir.phase == Director.Phase.CLEAR
	var t0 := Time.get_ticks_usec()
	FightSave.pack(dir)
	G.player.pack_keeps()
	_pack_us += Time.get_ticks_usec() - t0
	t0 = Time.get_ticks_usec()
	dir.save_on_leave()
	var took := Time.get_ticks_usec() - t0
	_worst_us = maxi(_worst_us, took)
	_sum_us += took
	var fa := FileAccess.open("user://run.cfg", FileAccess.READ)
	if fa != null:
		_bytes = maxi(_bytes, int(fa.get_length()))
		fa.close()
	dir.to_title()
	Save._load_run()                  # what a fresh start of the app reads
	var bad := PackedStringArray()
	if not dir.resume_run():
		bad.append("resume_run refused")
	else:
		var b := _look()
		if fighting:
			for k: String in a:
				if k.begins_with("cd") and float(b[k]) < float(a[k]):
					continue                 # (the share of a skill that came to nothing: --tool=resume_check looks at how much)
				if str(a[k]) != str(b[k]):
					bad.append("%s: %s -> %s" % [k, str(a[k]), str(b[k])])
		elif won:
			if dir.stage != int(a.stage) + 1:
				bad.append("won round %d came back at %d" % [a.stage, dir.stage])
		elif dir.stage != int(a.stage):
			bad.append("round %d came back at %d" % [a.stage, dir.stage])
	if not bad.is_empty():
		_bad += 1
	print("RESUME %d stage=%d %s foes=%d %s" % [_n, a.stage, ph, (a.foes as Array).size(), "ok" if bad.is_empty() else "FAIL " + " | ".join(bad)])
