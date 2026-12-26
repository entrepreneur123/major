extends Job
## 졸라맨 — the bare figure every run starts as: fists only, no skill, no trait.
## It is also the REFERENCE IMPLEMENTATION of the Job contract and of how a move is animated
## (see the how-to at the top of src/core/rig.gd): real jobs follow this shape.
##
## The three basics are one phrase: JAB (lead hand) -> CROSS (rear hand, the whole body turns into
## it) -> KICK (front leg). Each is: coil the other way -> strike in 2-3 frames into an overshot,
## stretched key -> settle onto the hit pose -> hold -> pull back. The pull-back of one is the coil
## of the next, so the auto-combo flows. Jab and cross only own the upper body (FREE LEGS: the legs
## keep running under them); the kick owns the legs.

## The founder's figure: relaxed, arms a little away from the body on both sides, feet apart.
static var STANCE_N: PackedFloat32Array = Rig.pose({
	"torso": 2, "spine": 3, "head": 0, "armF": 30, "elbowF": 10, "armB": -32, "elbowB": 12, "legF": 17, "kneeF": 4, "legB": -17, "kneeB": 5,
})

# Key times are fractions of the action. At 60 fps a 0.30 s punch is 18 frames: the strike keys
# sit on frame 5 and are HELD one frame so the stretched drawing is always shown.
# Every coil is a SILHOUETTE first: the striking elbow sticks out behind the back, the other hand
# is up in front as a guard — at game size that outline is what says "a punch is coming".
static var JAB: Array = Rig.clip(STANCE_N, [
	# coil: the lead elbow is drawn back behind the body, the lead shoulder turns away, the weight sinks
	{"t": 0.0, "p": {"armF": -48, "elbowF": 118, "armB": 38, "elbowB": 96, "torso": -6, "spine": -10, "twist": -5, "head": 4,
		"rootX": -4, "squash": -0.05, "legF": 18, "kneeF": 14, "legB": -16, "kneeB": 14}},
	{"t": 0.16, "hold": true, "p": {"torso": -9, "twist": -6, "armF": -54, "squash": -0.06}},
	# strike: 2 frames, overshot — the arm is a third longer than it is; the other elbow snaps back to the hip
	{"t": 0.27, "p": {"armF": 93, "elbowF": -3, "strAF": 0.32, "armB": -52, "elbowB": 102, "torso": 19, "spine": 11, "twist": 8, "head": -7,
		"rootX": 6, "squash": 0.03, "legF": 26, "kneeF": 24, "legB": -24, "kneeB": 3}, "e": "in_quad", "smear": 1},
	{"t": 0.3, "hold": true, "p": {}},
	# settle onto the hit pose, hold it
	{"t": 0.4, "prev": true, "p": {"strAF": 0.05, "elbowF": 3, "torso": 15, "spine": 6, "twist": 6, "rootX": 5, "squash": 0, "armB": -46}, "e": "out_back"},
	{"t": 0.52, "hold": true, "p": {"torso": 13, "head": -5}},
	# pull back through a loose arm (this is where the cross takes over), then stand
	{"t": 0.76, "p": {"armF": 34, "elbowF": 66, "armB": -34, "elbowB": 46, "torso": 3, "spine": 2, "twist": 0, "legF": 18, "kneeF": 9, "legB": -17, "kneeB": 8}, "e": "in_out_quad"},
	{"t": 1.0, "p": {}, "e": "settle"},
], {"lag": {"head": 0.03}})

static var CROSS: Array = Rig.clip(STANCE_N, [
	# load the rear hand at the cheek, its elbow back; the lead hand folds in as the guard; the shoulders turn away
	{"t": 0.0, "p": {"armB": -42, "elbowB": 138, "armF": 52, "elbowF": 88, "torso": -8, "spine": -12, "twist": 6, "head": 5,
		"rootX": -3, "squash": -0.05, "legF": 16, "kneeF": 14, "legB": -18, "kneeB": 16}},
	{"t": 0.16, "hold": true, "p": {"torso": -11, "twist": 7, "armB": -48, "squash": -0.06}},
	# strike: the rear shoulder whips through, the lead elbow snaps back behind the body
	{"t": 0.27, "p": {"armB": 97, "elbowB": -4, "strAB": 0.35, "armF": -56, "elbowF": 106, "torso": 27, "spine": 14, "twist": -9, "head": -10,
		"rootX": 8, "squash": 0.04, "legF": 29, "kneeF": 28, "legB": -26, "kneeB": 2}, "e": "in_quad", "smear": 1},
	{"t": 0.3, "hold": true, "p": {}},
	{"t": 0.4, "prev": true, "p": {"strAB": 0.06, "elbowB": 2, "torso": 22, "spine": 8, "twist": -7, "rootX": 7, "squash": 0, "armF": -50}, "e": "out_back"},
	{"t": 0.55, "hold": true, "p": {"torso": 20, "head": -8}},
	{"t": 0.78, "p": {"armB": 30, "elbowB": 64, "armF": -6, "elbowF": 50, "torso": 6, "spine": 3, "twist": -1, "rootX": 1, "legF": 20, "kneeF": 12, "legB": -17, "kneeB": 9}, "e": "in_out_quad"},
	{"t": 1.0, "p": {}, "e": "settle"},
], {"lag": {"head": 0.03}})

# 0.46 s = 27.6 frames: the strike key sits on frame 8.
static var KICK: Array = Rig.clip(STANCE_N, [
	# chamber: knee up, heel tucked, the standing leg sinks, the hands come up
	{"t": 0.0, "p": {"legF": 58, "kneeF": 118, "legB": -4, "kneeB": 16, "torso": -6, "spine": 10, "head": 2, "armF": 42, "elbowF": 82, "armB": -28, "elbowB": 64,
		"rootX": -2, "squash": -0.06}},
	{"t": 0.2, "hold": true, "p": {"legF": 66, "kneeF": 126, "torso": -9, "squash": -0.08}},
	# strike: the leg snaps out past its length, the body arches away from it, the arms fly back
	{"t": 0.29, "p": {"legF": 97, "kneeF": -4, "strLF": 0.32, "legB": 5, "kneeB": 2, "torso": -27, "spine": -14, "head": 12, "twist": -5,
		"armF": -44, "elbowF": 22, "armB": 72, "elbowB": 28, "rootX": 5, "rootY": -2, "squash": 0.06}, "e": "in_quad", "smear": 1},
	{"t": 0.32, "hold": true, "p": {}},
	{"t": 0.4, "prev": true, "p": {"strLF": 0.06, "kneeF": 3, "torso": -22, "spine": -8, "squash": 0}, "e": "out_back"},
	{"t": 0.53, "hold": true, "p": {"legF": 94, "torso": -20}},
	# fold the leg back, step down into a small squash, stand
	{"t": 0.7, "p": {"legF": 60, "kneeF": 112, "legB": -2, "kneeB": 12, "torso": -6, "spine": 8, "armF": 30, "elbowF": 70, "armB": -16, "elbowB": 56}, "e": "in_out_quad"},
	{"t": 0.87, "p": {"legF": 22, "kneeF": 22, "legB": -16, "kneeB": 18, "torso": 6, "spine": 6, "squash": -0.06}, "e": "in_quad"},
	{"t": 1.0, "p": {}, "e": "settle"},
], {"lag": {"head": 0.03, "armB": 0.02}})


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
	# cycle_px sizes the stride so the planted foot does not slide at the hero's run speed
	run_style = Rig.run_style({"lean": 18.0, "arm_swing": 56.0, "arm_f": -6.0, "arm_b": -6.0, "elbow": 70.0, "knee": 68.0, "bob": 3.6,
		"cycle_px": TAU / Player.RUN_PHASE_PER_PX})


func basic(_p: Player, step: int) -> Dictionary:
	match step:
		0:
			return {
				"id": &"novice_jab", "kind": &"basic", "dur": 0.30, "aspd": true, "clip": JAB, "move": 0.85, "cancel": 0.62,
				"lunge": {"from": 0.14, "to": 0.29, "dist": 46.0, "stop": 40.0},
				"events": [{"t": 0.27, "fn": _jab_hit}],
			}
		1:
			return {
				"id": &"novice_cross", "kind": &"basic", "dur": 0.34, "aspd": true, "clip": CROSS, "move": 0.85, "cancel": 0.62,
				"aim_back": 1.0,
				"lunge": {"from": 0.14, "to": 0.29, "dist": 46.0, "stop": 40.0},
				"events": [{"t": 0.27, "fn": _cross_hit}],
			}
	return {
		"id": &"novice_kick", "kind": &"basic", "dur": 0.46, "aspd": true, "clip": KICK, "move": 0.4, "cancel": 0.7,
		"aim_pose": 0.35, "aim_leg": 1.0,
		"lunge": {"from": 0.14, "to": 0.32, "dist": 54.0, "stop": 46.0},
		"events": [{"t": 0.28, "fn": _kick_hit}],
	}


func _jab_hit(p: Player) -> void:
	_fx_punch(p)
	p.melee(Hit.make(&"basic", 0.8, &"light").with_tag(&"novice_jab"), 60.0, 58.0)


func _cross_hit(p: Player) -> void:
	_fx_punch(p)
	p.melee(Hit.make(&"basic", 0.9, &"medium").with_tag(&"novice_cross"), 64.0, 58.0)


func _kick_hit(p: Player) -> void:
	_fx_kick(p)
	p.melee(Hit.make(&"basic", 1.3, &"heavy").with_tag(&"novice_kick"), 72.0, 70.0)


func card_lines() -> Array[String]:
	return ["주먹 2연타 후 발차기", "스킬 없음", "전직으로 강해진다"]


# ======== LOOK ========

## A punch has no swing effect of its own: the fist's swell IS the smear, and the blow shows on
## whatever it lands on. (The old dart was drawn from the chest along the aim: aimed up or down
## it crossed the hero's own body, and through a hit-stop it hung in the air next to the fist.)
func _fx_punch(_p: Player) -> void:
	Sfx.play(&"swing", 0.7)


func _fx_kick(p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.8)
	G.fx.slash(p.chest() + Vector2(0, 14), p.aim.angle(), 58.0 * p.area(), 150.0, {"thick": 15.0, "life": 0.16, "sweep": float(p.facing), "squash": 0.6})
