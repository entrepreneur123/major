extends Job
## 졸라맨 — the bare figure every run starts as: fists only, no skill, no trait.
## It is also the REFERENCE IMPLEMENTATION of the Job contract: real jobs follow this shape.

static var STANCE_N: PackedFloat32Array = Rig.pose({
	"torso": 8, "head": -2, "armF": 52, "elbowF": 84, "armB": 26, "elbowB": 96, "legF": 18, "kneeF": 16, "legB": -16, "kneeB": 12,
}, Rig.STANCE)

static var JAB: Array = Rig.clip(STANCE_N, [
	{"t": 0.0, "p": {"armF": 18, "elbowF": 118, "torso": 3}},
	{"t": 0.3, "p": {"armF": 90, "elbowF": 2, "torso": 18, "legF": 26, "kneeF": 22, "legB": -22}, "e": "out_expo"},
	{"t": 0.55, "p": {"armF": 88, "elbowF": 6, "torso": 16, "legF": 24, "kneeF": 20, "legB": -20}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])
static var CROSS: Array = Rig.clip(STANCE_N, [
	{"t": 0.0, "p": {"armB": 0, "elbowB": 120, "torso": 2, "armF": 60, "elbowF": 70}},
	{"t": 0.32, "p": {"armB": 96, "elbowB": 2, "armF": 10, "elbowF": 124, "torso": 26, "legF": 30, "kneeF": 26, "legB": -28, "kneeB": 4}, "e": "out_expo"},
	{"t": 0.58, "p": {"armB": 92, "elbowB": 6, "armF": 12, "elbowF": 120, "torso": 24, "legF": 28, "kneeF": 24, "legB": -26}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])
static var KICK: Array = Rig.clip(STANCE_N, [
	{"t": 0.0, "p": {"legF": 44, "kneeF": 96, "torso": 0, "armF": 30, "elbowF": 70, "armB": 40, "elbowB": 70}},
	{"t": 0.36, "p": {"legF": 98, "kneeF": 2, "torso": -18, "head": 8, "armF": -34, "elbowF": 30, "armB": 58, "elbowB": 40, "legB": -8, "kneeB": 14}, "e": "out_expo"},
	{"t": 0.62, "p": {"legF": 92, "kneeF": 8, "torso": -14, "head": 6, "armF": -30, "elbowF": 34, "armB": 54, "elbowB": 44, "legB": -8, "kneeB": 14}},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
])


func _init() -> void:
	id = &"novice"
	name = "졸라맨"
	title = "아무것도 없는"
	tags = "맨주먹"
	tagline = "맨주먹 하나로 시작한다."
	glyph = "맨"
	base_stats = {"max_hp": 100.0, "atk": 10.0, "aspd": 1.0, "move": 250.0}
	skill_label = ""
	combo_len = 3
	aim_range = 200.0
	stance = STANCE_N


func basic(_p: Player, step: int) -> Dictionary:
	match step:
		0:
			return _punch(&"novice_jab", JAB, 0.30, 0.8, &"light", 60.0)
		1:
			return _punch(&"novice_cross", CROSS, 0.34, 0.9, &"medium", 64.0)
	return {
		"id": &"novice_kick", "kind": &"basic", "dur": 0.46, "aspd": true, "clip": KICK, "move": 0.4, "cancel": 0.7,
		"aim_pose": 0.35,
		"lunge": {"from": 0.08, "to": 0.34, "dist": 54.0, "stop": 46.0},
		"events": [{"t": 0.33, "fn": _kick_hit}],
	}


func _punch(action_id: StringName, clip: Array, dur: float, mult: float, feel: StringName, reach: float) -> Dictionary:
	return {
		"id": action_id, "kind": &"basic", "dur": dur, "aspd": true, "clip": clip, "move": 0.85, "cancel": 0.62,
		"lunge": {"from": 0.05, "to": 0.3, "dist": 46.0, "stop": 40.0},
		"events": [{"t": 0.28, "fn": func(p: Player) -> void:
			Sfx.play(&"swing", 0.7)
			var from := p.chest() + p.aim * 18.0
			G.fx.thrust(from, from + p.aim * 50.0 * p.area(), 12.0, Ink.INK, 0.1)
			p.melee(Hit.make(&"basic", mult, feel).with_tag(action_id), reach, 58.0)}],
	}


func _kick_hit(p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.8)
	G.fx.slash(p.chest() + Vector2(0, 14), p.aim.angle(), 58.0 * p.area(), 150.0, {"thick": 15.0, "life": 0.16, "sweep": float(p.facing), "squash": 0.6})
	p.melee(Hit.make(&"basic", 1.3, &"heavy").with_tag(&"novice_kick"), 72.0, 70.0)


func card_lines() -> Array[String]:
	return ["주먹 2연타 후 발차기", "스킬 없음", "전직으로 강해진다"]
