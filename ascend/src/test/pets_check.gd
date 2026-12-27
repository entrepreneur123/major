extends "res://src/test/job_kit.gd"
## Test tool: which dog he has, and what the pirate throws.
##   tools/run.sh 170 --headless -- --play --nosave --fixed --stage=5 --job=tamer --seed=1 --tool=pets_check
## - his dog is of one breed for the whole run, also after leaving and going on; the second one is of another; every breed turns up;
## - in the pack no two alike run side by side; what hangs on a dog stays in its bounds and nothing of it jumps in one frame;
## - the keg: never the same thing twice in a row, all four turn up; it lands and goes off when it always did, on its feet.

const Look := preload("res://src/jobs/tamer_look.gd")
const Pack := preload("res://src/jobs/tamer_pack.gd")
const Keg := preload("res://src/jobs/pirate_keg.gd")


func _ready() -> void:
	if not G.args.has("kit-only"):
		G.args["kit-only"] = "breed,going_on,pack,loose,keg"         # (what every job must pass is the business of tamer_check)
	super()


func job_id() -> StringName:
	return &"tamer"


func rows() -> Array:
	return [["breed", _breed], ["going_on", _going_on], ["pack", _pack], ["loose", _loose], ["keg", _keg]]


func _breed() -> void:
	var was := G.seed_base
	var seen := {}
	var same := 0
	var steady := true
	for s in 500:
		G.seed_base = s * 7919 + 3
		var a := Look.mine()
		seen[a] = int(seen.get(a, 0)) + 1
		same += 1 if Look.mine(true) == a else 0
		steady = steady and Look.mine() == a
	G.seed_base = was
	check("breed", "breeds that turn up in 500 runs %s" % seen, Look.BREEDS, seen.size())
	check("breed", "runs in which the second dog is like the first", 0, same)
	yes("breed", "asked twice it is the same dog", steady)


func _dogs() -> Array:
	return p.job.get(&"_dogs")


func _going_on() -> void:
	fresh([], true, &"tamer")
	await run(0.3)
	var a: int = _dogs()[0].breed
	var b: int = _dogs()[1].breed
	yes("going_on", "two dogs, breeds %d and %d" % [a, b], a != b and a == Look.mine() and b == Look.mine(true))
	# he leaves, another run is dealt, and he goes on with the saved one (as traits_b_check does it: nothing is written)
	var saved := {"picks": ["job:tamer", "awaken"], "pick_stage": [1, 13], "stage": 16, "seed": G.seed_base, "hp": 1.0, "picked": true}
	while Look.mine() == a:
		G.seed_base += 1
	Save.run = saved
	yes("going_on", "the save came back", d.resume_run())
	Save.run = {}
	await run(0.3)
	check("going_on", "his dog when he goes on", a, int(_dogs()[0].breed))
	check("going_on", "the second one", b, int(_dogs()[1].breed))
	d._end_hold()
	d.phase = Director.Phase.IDLE


func _pack() -> void:
	var worst := 0
	var kinds := 99
	for c in 60:
		var k := Pack.new()
		k.cast_id = c
		k.n = 9
		k.start(Vector2.ZERO, Vector2.RIGHT, 1.0)
		var seen := {}
		for i in 9:
			seen[k._breed[i]] = true
			worst += 1 if i > 0 and k._breed[i] == k._breed[i - 1] else 0
		kinds = mini(kinds, seen.size())
		k.free()
	check("pack", "neighbours alike in 60 packs of 9", 0, worst)
	check("pack", "breeds in every pack of 9", Look.BREEDS, kinds)


func _loose() -> void:
	for b in Look.BREEDS:
		fresh([], false, &"tamer")
		w.clear_all()
		post(HOME + Vector2(110.0, 0.0))
		await run(0.1)
		var g: Node2D = _dogs()[0]
		g.breed = b
		auto()
		var ear := 0.0
		var tail := 0.0
		var give := 0.0
		var was_e := 0.0
		var was_t := 0.0
		var fine := true
		var n := 0
		var to := G.t + 4.0
		while G.t < to:
			await get_tree().process_frame
			var ps: PackedFloat32Array = g._ps
			var e := ps[Look.D_EAR] + ps[Look.D_EAR2]
			var t := ps[Look.D_TAIL] + ps[Look.D_TAIL2]
			if n > 0:
				ear = maxf(ear, absf(e - was_e))
				tail = maxf(tail, absf(t - was_t))
			was_e = e
			was_t = t
			give = maxf(give, absf(g._give.x))
			fine = fine and is_finite(e) and is_finite(t) and is_finite(g._side)
			n += 1
		yes("loose", "breed %d, %d frames: the tip of an ear at most %.0f degrees in a frame, of the tail %.0f, pressed %.2f" % [b, n, ear, tail, give], fine and ear < 45.0 and tail < 45.0 and give <= 0.24)


func _keg() -> void:
	var seen := {}
	var twice := 0
	var was := -1
	for i in 200:
		var k := Keg.new()
		seen[k.kind] = int(seen.get(k.kind, 0)) + 1
		twice += 1 if k.kind == was else 0
		was = k.kind
		k.free()
	check("keg", "kinds in 200 throws %s" % seen, Keg.COAT.size(), seen.size())
	check("keg", "the same thing twice in a row", 0, twice)
	var k := Keg.new()
	var at := {"land": -1, "boom": -1, "n": 0}
	k.fuse = 0.4
	k.on_land = func(_q: Vector2) -> void: at.land = at.n
	k.on_boom = func(_q: Vector2) -> void: at.boom = at.n
	k.lob(Vector2(90.0, 0.0), 0.35, 80.0)
	var turned := 0.0
	while not k.dead and at.n < 200:
		at.n += 1
		k.tick(1.0 / 60.0)
		if k.flying:
			turned = k.spin
	check("keg", "frames until it lands (0.35 s)", 21, at.land)
	check("keg", "frames until it goes off (0.4 s more)", 46, at.boom)
	yes("keg", "a frame before the ground it has nearly come round: %.2f of a turn" % (turned / TAU), turned / TAU > 0.93)
	k.free()
