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
		print("RESUME_DONE n=%d bad=%d phases=%s save_us_avg=%d max=%d file_bytes=%d" % [_n, _bad, str(_by_phase), _sum_us / _n, _worst_us, _bytes])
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
		foes.append("%s %.0f,%.0f hp%.2f/%.0f dmg%.2f %s%s%s pl%d r%.1f sq%d %s" % [e.kind, at.x, at.y, e.hp, e.max_hp, _own_dmg(e),
			"E" if e.is_elite else "-", "C" if e.is_champ else "-", String(e.affix), e.plating, e.radius, e.squad, "post" if e.posted else "free"])
	foes.sort()
	return {
		"stage": dir.stage, "wave": "%d/%d" % [dir.wave, dir.waves], "foes": foes, "t": "%.2f" % dir.stage_time, "age": "%.2f" % (G.t - dir._wave_at),
		"mid": dir._midline_armed, "frenzy": G.world.frenzy, "at": "%.0f,%.0f" % [p.position.x, p.position.y],
		"hp": "%.2f/%.2f" % [p.hp, p.max_hp], "shield": "%.2f" % p.shield, "cd": "%.2f" % p.cd_skill.left(), "cd2": "%.2f" % p.cd_sub.left(),
		"spent": str(dir._spent()), "keep": _keeps(p), "calm": "%.2f" % Prisms.barrier_calm(p), "digest": _build(p), "time": "%.2f" % dir.run_time,
	}


## What it hits for by itself: a job's own passing weakness (medic, tamer, hacker) wears off within seconds and is
## not saved (FightSave), so it is taken out of the comparison.
func _own_dmg(e: Enemy) -> float:
	var j: Object = G.player.job
	if j == null:
		return e.dmg
	var weak: Variant = j.get("_weak")
	if e.has_meta(&"hacker_weak") or (weak is Array and e in (weak as Array)):
		var c: Dictionary = (j.get_script() as GDScript).get_script_constant_map()
		return e.dmg / (1.0 - float(c.get("TR_WEAK", 0.0)))
	return e.dmg


func _keeps(p: Player) -> String:
	var out := PackedStringArray()
	var d := p.pack_keeps()
	for k: String in d:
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
