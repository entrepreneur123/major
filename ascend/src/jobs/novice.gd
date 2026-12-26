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

# Key times are fractions of the action; at 60 fps the jab is 18 frames, the cross 20, the kick 28.
# Each strike is drawn the same way:
#   frames 0-1  SNAP into the wind-up (the action's quick blend-in), a silhouette that says what
#               is coming: the elbow / the leg far out BEHIND the body, the weight sunk back;
#   2 frames    a moving hold: the coil gets a little deeper;
#   1 frame     the BREAKDOWN: the hips go first and low, the striking limb is left behind (drag);
#   1 frame     the strike arrives: the key is OVERSHOT (the limb a third longer than it is, the
#               body thrown after it, still low) and tagged "smear": the rig draws the path the
#               fist / foot flew on that frame;
#   1 frame     the arrival key held (hitstop freezes exactly this drawing);
#   then        a recoil onto the hit pose (out_back), a hold, a loose pull-back.
# The hit event sits on the arrival key. Wind-ups and landings keep BOTH feet level on the floor
# (the leg angles are worked out from a hip height and two foot positions), so the feet stay
# planted while the body is thrown over them.
static var JAB: Array = Rig.clip(STANCE_N, [
	# wind-up: the lead elbow far back behind the body with the fist under the shoulder, the rear
	# fist up in front of the face, the lead shoulder turned away, the knees loaded
	{"t": 0.0, "p": {"armF": -75, "elbowF": 155, "armB": 42, "elbowB": 112, "torso": -7, "spine": -9, "twist": -6, "head": 7,
		"rootX": -5, "squash": -0.07, "legF": 38, "kneeF": 49, "legB": -6, "kneeB": 33}},
	{"t": 0.155, "hold": true, "p": {"torso": -11, "twist": -7, "armF": -82, "squash": -0.09, "rootX": -6}},
	# breakdown: the hips drive off the rear leg, low; the chest is only upright and the fist is still behind
	{"t": 0.225, "p": {"rootX": 2, "torso": 3, "spine": -5, "twist": -3, "head": 3, "armF": -94, "elbowF": 150, "armB": 22, "elbowB": 118,
		"squash": -0.08, "legF": 46, "kneeF": 61, "legB": -7, "kneeB": 41}, "e": "in_quad"},
	# strike: thrown from the rear leg, long and LOW; the fist arrives a third too far, the rear elbow snaps back
	{"t": 0.27, "p": {"armF": 95, "elbowF": -5, "strAF": 0.4, "armB": -58, "elbowB": 112, "torso": 24, "spine": 13, "twist": 9, "head": -12,
		"rootX": 9, "squash": -0.05, "legF": 45, "kneeF": 51, "legB": -39, "kneeB": 0, "strLB": 0.09}, "e": "in_cubic", "smear": 1},
	{"t": 0.31, "hold": true, "p": {}},
	# recoil onto the hit pose (a jab snaps back a little, the body comes up), hold it
	{"t": 0.43, "prev": true, "p": {"strAF": 0.03, "armF": 88, "elbowF": 9, "torso": 15, "spine": 6, "twist": 6, "head": -6, "rootX": 6,
		"squash": 0, "armB": -48, "strLB": 0.05, "legF": 37, "kneeF": 40, "legB": -34, "kneeB": 0}, "e": "out_back"},
	{"t": 0.6, "hold": true, "p": {"torso": 13, "armF": 86}},
	# the fist comes home to the guard (this is where the cross takes over), then the stance
	{"t": 0.8, "p": {"armF": 36, "elbowF": 104, "armB": 22, "elbowB": 96, "torso": 2, "spine": 2, "twist": -1,
		"legF": 30, "kneeF": 31, "legB": -13, "kneeB": 14}, "e": "in_out_quad"},
	{"t": 1.0, "p": {}, "e": "out_quad"},
], {"lag": {"head": 0.035}})

static var CROSS: Array = Rig.clip(STANCE_N, [
	# wind-up: the lead hand stays OUT, measuring; the rear fist is cocked at the shoulder with its
	# elbow straight back; the chest turns away and the weight sits on the bent rear leg
	{"t": 0.0, "p": {"armF": 64, "elbowF": 38, "armB": -70, "elbowB": 148, "torso": -15, "spine": -14, "twist": 8, "head": 10,
		"rootX": -6, "squash": -0.08, "legF": 40, "kneeF": 49, "legB": -1, "kneeB": 40}},
	{"t": 0.17, "hold": true, "p": {"torso": -20, "twist": 9, "armB": -80, "squash": -0.1, "rootX": -8, "armF": 70, "elbowF": 30,
		"legF": 44, "kneeF": 55, "legB": 2, "kneeB": 47}},
	# breakdown: hips and the rear shoulder come through low, the fist is left behind, the lead hand starts back
	{"t": 0.245, "p": {"rootX": 3, "torso": 5, "spine": -9, "twist": 2, "head": 1, "armB": -98, "elbowB": 150, "armF": 26, "elbowF": 62,
		"squash": -0.09, "legF": 48, "kneeF": 62, "legB": -8, "kneeB": 41}, "e": "in_quad"},
	# strike: the whole body turns through — rear shoulder first, head down behind it — and the lead
	# arm is thrown straight back: one long spear from the rear heel to the fist
	{"t": 0.29, "p": {"armB": 99, "elbowB": -6, "strAB": 0.46, "armF": -84, "elbowF": 24, "strAF": 0.08, "torso": 37, "spine": 17, "twist": -12, "head": -19,
		"rootX": 12, "squash": -0.05, "legF": 48, "kneeF": 55, "legB": -42, "kneeB": 0, "strLB": 0.12}, "e": "in_cubic", "smear": 1},
	{"t": 0.33, "hold": true, "p": {}},
	{"t": 0.47, "prev": true, "p": {"strAB": 0.05, "armB": 93, "elbowB": 7, "strAF": 0, "armF": -66, "elbowF": 46, "torso": 27, "spine": 9, "twist": -8,
		"head": -11, "rootX": 9, "squash": 0, "strLB": 0.06, "legF": 41, "kneeF": 45, "legB": -37, "kneeB": 0}, "e": "out_back"},
	{"t": 0.62, "hold": true, "p": {"torso": 24, "armB": 90}},
	{"t": 0.82, "p": {"armB": 30, "elbowB": 86, "armF": 14, "elbowF": 70, "torso": 6, "spine": 3, "twist": -1, "rootX": 2,
		"legF": 30, "kneeF": 28, "legB": -13, "kneeB": 14}, "e": "in_out_quad"},
	{"t": 1.0, "p": {}, "e": "out_quad"},
], {"lag": {"head": 0.035}})

static var KICK: Array = Rig.clip(STANCE_N, [
	# wind-up: the kicking leg swings far BACK, heel up, the body tips forward over the standing
	# leg and the arms cross it (the leg must start far out: that is what makes its smear an arc)
	{"t": 0.0, "p": {"legF": -40, "kneeF": 36, "legB": 5, "kneeB": 15, "torso": 17, "spine": 10, "head": -9, "twist": 5,
		"armF": 62, "elbowF": 58, "armB": -52, "elbowB": 36, "rootX": -3, "squash": -0.06}},
	{"t": 0.2, "hold": true, "p": {"legF": -50, "kneeF": 44, "torso": 22, "squash": -0.09, "armF": 70, "armB": -60}},
	# breakdown: the KNEE comes through first, the foot still dragging behind it; the chest is
	# already going back the other way and the arms start to open
	{"t": 0.25, "p": {"legF": 30, "kneeF": 98, "legB": 6, "kneeB": 10, "torso": -5, "spine": -4, "head": 4, "twist": 0,
		"armF": 8, "elbowF": 40, "armB": 28, "elbowB": 30, "rootX": 1, "squash": -0.03}, "e": "in_quad"},
	# strike: the shin whips out and up past its length; the body is thrown back the other way,
	# up on the standing toes, the arms fly apart
	{"t": 0.285, "p": {"legF": 103, "kneeF": -4, "strLF": 0.36, "legB": 7, "kneeB": 1, "strLB": 0.06, "torso": -30, "spine": -15, "head": 17, "twist": -5,
		"armF": -72, "elbowF": 18, "armB": 112, "elbowB": 22, "rootX": 5, "rootY": -3, "squash": 0.07}, "e": "in_cubic", "smear": 1},
	{"t": 0.325, "hold": true, "p": {}},
	{"t": 0.41, "prev": true, "p": {"strLF": 0.04, "legF": 96, "kneeF": 4, "torso": -22, "spine": -8, "head": 10, "squash": 0, "rootY": 0, "strLB": 0,
		"armB": 100}, "e": "out_back"},
	{"t": 0.5, "hold": true, "p": {"legF": 92, "torso": -19}},
	# the leg comes DOWN like an axe and the body falls onto it: it hangs, then it is on the floor
	# a step ahead — low, wide, the arms thrown out for balance
	{"t": 0.63, "p": {"legF": 45, "kneeF": 34, "legB": -19, "kneeB": 24, "torso": 16, "spine": 10, "head": -8, "armF": -46, "elbowF": 28, "armB": 68, "elbowB": 26,
		"rootX": 3, "squash": -0.13, "twist": -2}, "e": "in_quad"},
	{"t": 0.71, "hold": true, "p": {"squash": -0.08, "torso": 13}},
	# up out of the landing a little too far, and home
	{"t": 0.87, "p": {"legF": 24, "kneeF": 12, "legB": -19, "kneeB": 6, "torso": -1, "spine": 0, "head": 2, "armF": -8, "elbowF": 18, "armB": 18, "elbowB": 20,
		"rootX": 1, "squash": 0.035}, "e": "out_quad"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.035, "armB": 0.02}})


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
	run_style = Rig.run_style({"lean": 20.0, "arm_swing": 58.0, "arm_f": -4.0, "arm_b": -8.0, "elbow": 74.0, "knee": 70.0, "bob": 3.8, "sink": 3.0, "sq": 0.03,
		"cycle_px": TAU / Player.RUN_PHASE_PER_PX})


## He cannot stand still. On top of the breathing idle, every few seconds he bounces twice in the
## knees — down, up a little too far, down again smaller — and his arms and head follow a beat
## late: they lift as the body drops and flop as it comes up. The feet stay where they are.
const TIC_EVERY := 3.7
const TIC_LEN := 0.66
const TIC_DIP := 6.0        # px the hips drop on the first bounce
static var _TIC_U := PackedFloat32Array([0.0, 0.12, 0.3, 0.47, 0.64, 0.8, 1.0])
static var _TIC_D := PackedFloat32Array([0.0, 1.0, -0.4, 0.6, -0.22, 0.1, 0.0])

func idle_pose(_p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time, 1.25)
	var u := fposmod(time + 1.3, TIC_EVERY) / TIC_LEN
	if u >= 1.0:
		return
	var d := Rig.keyed(_TIC_U, _TIC_D, u)
	var late := Rig.keyed(_TIC_U, _TIC_D, maxf(u - 0.1, 0.0))
	# the same hips Rig.idle planted, lower by the bounce
	Rig.plant(out, stance, out[Rig.ROOT_X] - stance[Rig.ROOT_X], (0.9 - sin(time * 2.5) * 0.9) * 1.25 + maxf(d, -0.25) * TIC_DIP)
	out[Rig.SQUASH] -= d * 0.035
	out[Rig.TORSO] += d * 2.5
	out[Rig.SPINE] += d * 4.0
	out[Rig.HEAD] -= late * 5.0
	out[Rig.ARM_F] += late * 9.0
	out[Rig.ARM_B] -= late * 9.0
	out[Rig.ELBOW_F] += late * 13.0
	out[Rig.ELBOW_B] += late * 11.0


func basic(_p: Player, step: int) -> Dictionary:
	match step:
		0:
			return {
				"id": &"novice_jab", "kind": &"basic", "dur": 0.30, "aspd": true, "clip": JAB, "move": 0.85, "cancel": 0.62, "blend": 0.034,
				"lunge": {"from": 0.19, "to": 0.275, "dist": 46.0, "stop": 40.0},
				"events": [{"t": 0.27, "fn": _jab_hit}],
			}
		1:
			return {
				"id": &"novice_cross", "kind": &"basic", "dur": 0.34, "aspd": true, "clip": CROSS, "move": 0.85, "cancel": 0.62, "blend": 0.034,
				"aim_back": 1.0,
				"lunge": {"from": 0.2, "to": 0.295, "dist": 46.0, "stop": 40.0},
				"events": [{"t": 0.29, "fn": _cross_hit}],
			}
	return {
		"id": &"novice_kick", "kind": &"basic", "dur": 0.46, "aspd": true, "clip": KICK, "move": 0.4, "cancel": 0.7, "blend": 0.034,
		"aim_pose": 0.35, "aim_leg": 1.0,
		"lunge": {"from": 0.2, "to": 0.29, "dist": 54.0, "stop": 46.0},
		"events": [{"t": 0.285, "fn": _kick_hit}],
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


## The kick neither: the crescent behind the leg is drawn by the rig, along the arc the foot
## really flew. (A second arc from the chest doubled it and hung in the air after the leg had gone.)
func _fx_kick(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.8)
