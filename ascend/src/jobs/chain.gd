extends Job
## 사슬꾼 — the chain. A mid-range crowd sweeper: a weighted chain of square links swung in great
## arcs over the head (the founder's sketch 2), under the wide flat hat of sketch 1.
##
## HOW A SWING IS MADE
##   The WEIGHT flies an authored arc: rows of (time, angle from the aim, radius, ease, height) in
##   P_* below, around the hero. That arc is the hit area — the same every time — and it is what
##   the smear is drawn from. The links between fist and weight are simulated (chain_links.gd):
##   they lag, bow and whip, and they are never reset, so one swing's follow-through is the next
##   one's wind-up and the chain is simply let go when the combo ends. Every arc starts from where
##   the weight IS (row 0 is filled in at the start of the action), whatever happened before.
##   The body is a keyframed clip per swing (hips, spine, off arm, squash); the chain arm is
##   solved every frame toward a point a little AHEAD of the weight, so the hand leads the chain.
##   Angles are measured from the aim, in the direction of the swing hand (`_hs`): the court is seen
##   from above, so an arc around the hero on screen is an arc around him on the ground.
##
## Trait 묵직한 끝: the outer part of the reach (TIP_FROM and beyond) is the TIP — +50% damage, a
## heavier hit, drawn in the job colour.
## Awakening 유성추: the tail end gets its own weight. Both ends fly: every sweep is answered by
## the other end on the far side, the whirl hits all round twice, the slam lands twice.
##
## JOB-ONLY AUGMENTS (traits()): brace, long, heavy, bind, gather, haul, pile, roam. Each is read where its
## rule applies (has_trait) and shows on the chain itself: a longer chain, a bigger weight, links round a
## foot. Without one of them every number below is the one the job always had.

const Links := preload("res://src/jobs/chain_links.gd")

static var A_SWING := Brush.art(&"chain", &"swing")      # his drawings (tools/fx/jobs/chain.py)
static var A_SLAM := Brush.art(&"chain", &"slam")
static var A_CRASH := Brush.art(&"chain", &"crash")
static var A_FURROW := Brush.art(&"chain", &"furrow")
static var A_TUG := Brush.art(&"chain", &"tug")
static var A_LINKS := Brush.art(&"chain", &"links")
static var A_BRACE := Brush.art(&"chain", &"brace")

const R_BASIC := 158.0         # reach of the basic chain (px at area 1)
const R_STORM := 232.0         # reach of 쇠사슬 폭풍
const R_SLAM := 64.0           # radius of the slam's ring (the ring drawn IS this circle)
const B_MULT: Array[float] = [0.55, 0.55, 0.7, 1.5]        # the four basics (a body the tip meets: x TIP_MULT)
const AW_BACK := 0.4         # awakened: the weight on the other end, behind him
const AW_WHIRL := 0.5        # ... each of the two turns
const AW_SLAM2 := 0.8        # ... the second slam
const AW_TICK := 1.25        # ... the storm drags harder ...
const AW_STORM2 := 1.2       # ... and comes down twice
const TIP_FROM := 0.64         # from this fraction of the reach outward a hit is a TIP hit
const TIP_MULT := 1.5
const CEN_H := 54.0            # height of the centre the weight flies round (px above the feet)
const REST_LEN := 40.0         # chain let out of the fist at rest
const RUN_LEN := 20.0           # ... and this much more on the run
const TAIL_LEN := 27.0
const ARM := 34.0
const WEIGHT := 9.0            # half size of the weight
const DEPTH_Y := -50.0         # links above this line pass BEHIND the body (they are further up the court)
const LW := 2.6
const HEAD_W := 14.0          # weight centre → first link
const HEAD_T := 9.0           # tail spike → first link
const SM_N := 28               # points of a smear
const HAT_K := 560.0           # the hat's spring (1/s²) ...
const HAT_C := 15.0            # ... and its damping: one overshoot, then it sits
const SMEAR_ARC := 165.0       # degrees: the longest arc one smear covers
const SMEAR_WIDE := 27.0       # px: a smear at its fullest
const SMEAR_THIN := 5.5        # px: a fading smear thinner than this is not drawn
const SMEAR_MIN := 105.0       # px the weight must have flown in the smear window (three frames) to smear at all

const S_DUR: Array[float] = [0.44, 0.44, 0.54, 0.66]
const S_CANCEL: Array[float] = [0.68, 0.64, 0.74, 0.80]
const S_AIM: Array[float] = [0.27, 0.18, 0.10, 0.33]      # the aim follows the target until here
const S_LEAD: Array[float] = [0.06, 0.06, 0.03, 0.05]     # how far ahead of the weight the hand is
const T_SWEEP := 0.38
const T_BACK := 0.30
const T_WHIRL_A := 0.36
const T_WHIRL_B := 0.52
const T_SLAM := 0.44
const T_SLAM2 := 0.53

# job-only augments (전용 증강)
const TR_BRACE := 0.50           # 회전 방어: damage cut while the storm winds up
const TR_LONG := 1.25            # 긴 사슬: reach of the basics and of the storm
const TR_LONG_REST := 17.0       # ... and this much more chain hangs from his fist at rest
const TR_HEAVY := 1.9            # 무거운 추: what a TIP hit is worth (instead of TIP_MULT)
const TR_HEAVY_K := 1.45         # ... and the size the weight is drawn at
const TR_BIND := 0.40            # 발 묶기: a TIP hit takes this much off the walk ...
const TR_BIND_BOSS := 0.20       # ... of a boss: this much
const TR_BIND_T := 1.5
const TR_GATHER := 80.0          # 끌어모으기: px the whirl drags a body toward the aimed one
const TR_GATHER_GAP := 30.0      # ... it stops this far (edge to edge) from it
const TR_HAUL := 0.70            # 추 당겨 오기: the slammed weight on its way back
const TR_HAUL_R := 30.0          # half width of that way
const TR_HAUL_PULL := 40.0
const TR_HAUL_KNOCK := 12.0      # ... so the slam itself no longer throws them out of its way
const T_HAUL := 0.745
const TR_PILE := 0.15            # 모아 찍기: the storm's slam, per enemy the whirl has passed over ...
const TR_PILE_MAX := 0.75        # ... at most
const TR_ROAM_MOVE := 1.0        # 돌면서 달리기: the storm's movement multiplier until the slam
const SK_MOVE := 0.4             # ... which is this without it, and after the slam
const BIND := &"chain_bind"      # meta on an enemy: until when its feet are bound
const SK_DUR := 1.7
const SK_T_SLAM := 0.643
const SK_TICKS: Array[float] = [0.13, 0.19, 0.25, 0.31, 0.37, 0.43, 0.49]
const SK_TICK_MULT := 0.28
const SK_SLAM_MULT := 3.2
const SK_PULL := 46.0          # px an enemy is dragged inward per tick
const SK_KEEP := 62.0          # ... but never closer than this

const CINE_DUR := 1.4
const CINE_T_SLAM := 0.62

const LEG_SWEEP_R := 132.0
const LEG_SWEEP_MULT := 0.7
const LEG_STORM_R := 196.0
const LEG_STORM_MULT := 3.0
const LEG_STORM_DUR := 0.9
const LEG_STORM_CD := 12.0
const LEG_MOM_STEP := 0.015       # legacy 원심력: per hit
const LEG_MOM_MAX := 10
const LEG_MOM_KEEP := 2.5

# eases of a path row
const E_LIN := 0.0
const E_OUT := 1.0             # arrives slowing (follow-through, wind-up)
const E_IN := 2.0              # the strike: it barely moves, then it is there
const E_IO := 3.0
const E_OUTQ := 4.0
const E_SLAM := 5.0            # a strike that also rises and comes DOWN
const E_SPIN := 6.0            # a whirl that gathers speed
const E_DROP := 7.0            # it falls (the bounce after a slam): not a stroke, no smear
const E_TURN := 8.0            # a full turn that swells and ebbs but never stands still
const E_CARRY := 9.0           # it flies on after a stroke: fast at first, still moving at the end
const E_FALL := 10.0           # it flies on and comes DOWN: the way round slows, the fall gathers speed (not a stroke)
const E_REEL := 11.0           # reeled in: it turns faster as the loop tightens

# rows: t, angle (degrees from the aim), radius (fraction of the reach; < 0 = × where the slam lands),
#       ease INTO the row, height of the centre (× CEN_H). Row 0 is where the weight is.
# A swing is timed like a drawn one: the weight is swung back and all but HANGS at the top of its
# wind-up (a pendulum, never a stop), is lashed through in four frames, flies on, and comes down
# with a thud — or does not stop at all and goes round into the next swing.
static var P_SWEEP: PackedFloat32Array = PackedFloat32Array([
	0.00, 0.0, 0.0, E_LIN, 1.4,
	0.27, -152.0, 0.80, E_OUTQ, 1.4,         # swung back low and up behind him: it slows as it climbs ...
	0.43, 118.0, 1.00, E_IN, 0.95,           # ... and is lashed down across the front
	0.56, 177.0, 0.86, E_FALL, 0.12,         # spent, it flies on round behind him and comes down
	0.62, 174.0, 0.83, E_OUT, 0.36,          # one skip off the ground
	0.68, 172.0, 0.81, E_DROP, 0.12,
	1.00, 169.0, 0.74, E_OUT, 0.12,
])
static var P_BACK: PackedFloat32Array = PackedFloat32Array([
	0.00, 0.0, 0.0, E_LIN, 0.12,
	0.18, 170.0, 0.80, E_OUT, 0.12,          # the weight lies behind him: he hauls the chain taut
	0.34, -118.0, 1.00, E_IN, 1.1,           # ripped off the ground, round the near side and up across the front
	0.64, -450.0, 0.92, E_CARRY, 1.4,        # it does not stop: once more round over his head, slowing ...
	1.00, -570.0, 0.55, E_FALL, 0.12,        # ... and, if nothing follows, down behind him
])
static var P_WHIRL: PackedFloat32Array = PackedFloat32Array([
	0.00, 0.0, 0.0, E_LIN, 1.4,
	0.15, -180.0, 0.95, E_OUT, 0.7,          # it is going round already: it swoops down behind him ...
	0.65, -720.0, 1.00, E_REEL, 1.5,         # ... and a turn and a half over his head, faster and faster
	0.80, -836.0, 0.66, E_CARRY, 2.0,        # still turning, it climbs
	1.00, -900.0, 0.50, E_FALL, 0.12,
])
static var P_SLAM: PackedFloat32Array = PackedFloat32Array([
	0.00, 0.0, 0.0, E_LIN, 3.8,
	0.12, -180.0, 0.50, E_LIN, 3.8,          # reeled in and up ...
	0.32, -550.0, 0.44, E_SPIN, 4.1,         # ... one quick loop over his head (a lasso seen from the side): the wind-up ...
	0.44, -720.0, -1.0, E_SLAM, 0.12,        # ... and straight DOWN on the spot
	0.50, -719.0, -0.97, E_OUT, 0.8,         # it jumps off the ground ...
	0.57, -718.0, -0.95, E_DROP, 0.12,       # ... and lies
	0.68, -718.0, -0.95, E_LIN, 0.12,
	0.80, -716.0, -0.55, E_IN, 0.55,         # snatched back off the ground
	1.00, -700.0, 0.30, E_OUT, 0.45,
])
## The slam of 추 당겨 오기: the same, but the weight is hauled ALL the way back to him.
static var P_SLAM_HAUL: PackedFloat32Array = PackedFloat32Array([
	0.00, 0.0, 0.0, E_LIN, 3.8,
	0.12, -180.0, 0.50, E_LIN, 3.8,
	0.32, -550.0, 0.44, E_SPIN, 4.1,
	0.44, -720.0, -1.0, E_SLAM, 0.12,
	0.50, -719.0, -0.97, E_OUT, 0.8,
	0.57, -718.0, -0.95, E_DROP, 0.12,
	0.66, -718.0, -0.95, E_LIN, 0.12,
	0.80, -717.0, -0.20, E_IN, 0.45,         # torn off the ground and home, along the ground
	1.00, -700.0, 0.30, E_OUT, 0.45,
])
static var P_STORM: PackedFloat32Array = PackedFloat32Array([
	0.00, 0.0, 0.0, E_LIN, 1.6,
	0.06, -180.0, 0.46, E_OUT, 1.6,
	0.52, -1800.0, 1.00, E_SPIN, 1.5,        # four and a half turns, let out as it goes
	0.60, -2350.0, 0.26, E_REEL, 3.9,        # reeled in over his head: the tighter the loop, the faster it turns
	0.643, -2520.0, -1.0, E_SLAM, 0.12,
	0.68, -2519.0, -0.96, E_OUT, 0.9,
	0.72, -2518.0, -0.93, E_DROP, 0.12,
	0.80, -2518.0, -0.93, E_LIN, 0.12,
	0.89, -2516.0, -0.5, E_IN, 0.6,          # snatched back off the ground
	1.00, -2500.0, 0.30, E_OUT, 0.45,
])
static var P_CINE: PackedFloat32Array = PackedFloat32Array([
	0.00, 0.0, 0.0, E_LIN, 1.7,
	0.08, -180.0, 0.45, E_OUT, 1.7,
	0.50, -1260.0, 0.95, E_SPIN, 1.6,
	0.575, -1630.0, 0.26, E_REEL, 4.0,
	0.62, -1800.0, -1.0, E_SLAM, 0.12,
	0.66, -1799.0, -0.96, E_OUT, 0.9,
	0.70, -1798.0, -0.93, E_DROP, 0.12,
	0.84, -1798.0, -0.93, E_LIN, 0.12,
	1.00, -1880.0, 0.5, E_IO, 0.6,
])
static var P_LEG_SWEEP: PackedFloat32Array = PackedFloat32Array([
	0.00, 0.0, 0.0, E_LIN, 0.9,
	0.10, -36.0, 0.5, E_OUT, 0.9,
	0.14, -40.0, 0.52, E_LIN, 0.9,
	0.70, -400.0, 1.0, E_IO, 0.9,
	1.00, -440.0, 0.5, E_OUT, 0.9,
])
static var P_LEG_STORM: PackedFloat32Array = PackedFloat32Array([
	0.00, 0.0, 0.0, E_LIN, 1.3,
	0.06, -180.0, 0.40, E_OUT, 1.3,
	0.50, -900.0, 1.00, E_SPIN, 1.3,
	0.60, -1270.0, 0.26, E_REEL, 3.6,
	0.66, -1440.0, -1.0, E_SLAM, 0.12,
	0.72, -1439.0, -0.96, E_OUT, 0.75,
	0.78, -1438.0, -0.93, E_DROP, 0.12,
	0.86, -1438.0, -0.93, E_LIN, 0.12,
	1.00, -1420.0, 0.4, E_IO, 0.6,
])

# He holds the chain a hand's width in front of the hip; the off hand keeps the coil at the belt.
static var STANCE_C: PackedFloat32Array = Rig.pose({
	"torso": 3, "spine": 4, "head": 2, "armF": 22, "elbowF": 36, "armB": -22, "elbowB": 62,
	"legF": 21, "kneeF": 6, "legB": -20, "kneeB": 6, "twist": 1.5,
})

# The body of each swing. Key times match the path rows. Every swing is thrown by the legs: a
# coil onto the back leg, then a lunge (or a rise onto the toes) that ARRIVES BEFORE THE HIT — the
# frame the world stops on is the finished drawing — that drawing held, a recoil, and a low wide
# stance while the chain is still in the air. Legs are keyed so that BOTH feet stay on the floor
# (a straight back leg, kneeB near 0): a lunge has weight only if it stands.
static var C_SWEEP: Array = Rig.clip(STANCE_C, [
	# the coil: he sinks onto the back leg and turns away, the off hand points at what he will hit
	{"t": 0.00, "p": {"torso": -14, "spine": -10, "twist": -6, "hips": 4, "squash": -0.07, "rootX": -6, "head": 8, "armB": 58, "elbowB": 30, "legF": 32, "kneeF": 4, "legB": -18, "kneeB": 24}},
	{"t": 0.20, "p": {"torso": -30, "spine": -20, "twist": -9, "hips": 6, "squash": -0.12, "rootX": -12, "head": 16, "armB": 92, "elbowB": 8, "legF": 40, "kneeF": 4, "legB": -14, "kneeB": 40}, "e": "out_quad"},
	{"t": 0.25, "p": {"torso": -33, "spine": -23, "squash": -0.14, "rootX": -13}},
	# the lash: the BODY goes first — a long lunge, the chest over the front knee, the off arm flung
	# back — and is there two frames before the weight comes round (the frame the world stops on is
	# the finished drawing)
	{"t": 0.315, "p": {"torso": 46, "spine": 26, "twist": 10, "hips": -5, "squash": -0.08, "rootX": 12, "head": -20, "armB": -108, "elbowB": 6, "legF": 44, "kneeF": 44, "legB": -36, "kneeB": 0}, "e": "in_quad"},
	{"t": 0.43, "hold": true, "p": {"torso": 48}},
	{"t": 0.55, "p": {"torso": 15, "spine": 6, "twist": 6, "hips": -2, "squash": 0.0, "rootX": 6, "head": -4, "armB": -66, "elbowB": 30, "legF": 40, "kneeF": 36, "legB": -34, "kneeB": 0}, "e": "out_back"},
	{"t": 0.70, "p": {"torso": 12, "spine": 6, "twist": 6, "hips": -2, "squash": -0.03, "rootX": 4, "head": 4, "armB": -34, "elbowB": 46, "legF": 40, "kneeF": 36, "legB": -34, "kneeB": 0}, "e": "in_out_quad"},
	{"t": 1.00, "p": {"torso": 6, "twist": 3, "rootX": 2}, "e": "settle"},
], {"lag": {"head": 0.03, "armB": 0.02}})
static var C_BACK: Array = Rig.clip(STANCE_C, [
	# the haul: low over the front knee, the chain taut behind him
	{"t": 0.00, "p": {"torso": 14, "spine": 8, "twist": 7, "hips": -2, "squash": -0.04, "rootX": 4, "head": 6, "armB": -30, "elbowB": 50, "legF": 40, "kneeF": 36, "legB": -34, "kneeB": 0}},
	{"t": 0.13, "p": {"torso": 38, "spine": 22, "twist": 10, "hips": -5, "squash": -0.14, "rootX": 12, "head": -8, "armB": -14, "elbowB": 64, "legF": 52, "kneeF": 62, "legB": -40, "kneeB": 0}, "e": "out_quad"},
	# the rip: he comes UP with it, ahead of the weight — off the floor, back arched, the off arm thrown down behind
	{"t": 0.225, "p": {"torso": -28, "spine": -24, "twist": -9, "hips": 5, "squash": 0.12, "rootX": -3, "rootY": -5, "head": 0, "armB": -88, "elbowB": 4, "legF": 26, "kneeF": 4, "legB": -26, "kneeB": 2}, "e": "in_quad"},
	{"t": 0.35, "hold": true, "p": {"torso": -30}},
	{"t": 0.46, "p": {"torso": -14, "spine": -12, "twist": -6, "squash": -0.02, "head": -4, "armB": -60, "elbowB": 20, "legF": 34, "kneeF": 26, "legB": -30, "kneeB": 0}, "e": "out_back"},
	# under the turning chain he sits down into a wide stance: the breath before the whirl
	{"t": 0.66, "p": {"torso": -5, "spine": -4, "twist": -3, "squash": -0.12, "head": -10, "armB": -52, "elbowB": 26, "legF": 50, "kneeF": 58, "legB": -40, "kneeB": 0}, "e": "in_out_quad"},
	{"t": 1.00, "p": {"torso": 2, "squash": -0.02}, "e": "settle"},
], {"lag": {"head": 0.03, "armB": 0.02}})
static var C_WHIRL: Array = Rig.clip(STANCE_C, [
	{"t": 0.00, "p": {"torso": -4, "spine": -4, "twist": -3, "squash": -0.12, "head": -10, "armB": -52, "elbowB": 26, "legF": 50, "kneeF": 58, "legB": -40, "kneeB": 0}},
	# wound down like a spring ...
	{"t": 0.15, "p": {"torso": 4, "spine": 2, "twist": -5, "squash": -0.18, "head": -6, "armB": -30, "elbowB": 44, "legF": 54, "kneeF": 68, "legB": -42, "kneeB": 0}, "e": "out_quad"},
	# ... he rides the turns: up as the weight crosses in front, down as it goes round behind
	{"t": 0.36, "p": {"torso": -3, "spine": -4, "squash": -0.03, "head": -16, "armB": -78, "elbowB": 8, "legF": 46, "kneeF": 50, "legB": -38, "kneeB": 0}, "e": "out_back"},
	{"t": 0.52, "p": {"torso": 2, "spine": 0, "squash": -0.16, "head": -12, "armB": -58, "elbowB": 24, "legF": 54, "kneeF": 68, "legB": -42, "kneeB": 0}, "e": "in_out_quad"},
	{"t": 0.66, "p": {"torso": -6, "spine": -8, "squash": 0.02, "rootY": -1, "head": -20, "armB": -30, "elbowB": 40, "legF": 40, "kneeF": 40, "legB": -34, "kneeB": 0}, "e": "out_back"},
	{"t": 0.80, "p": {"torso": -10, "spine": -8, "squash": 0.04, "rootY": -1, "head": -6, "armB": 90, "elbowB": 44, "legF": 26, "kneeF": 10, "legB": -26, "kneeB": 2}, "e": "in_out_quad"},
	{"t": 1.00, "p": {"torso": 2, "squash": -0.02}, "e": "settle"},
], {"lag": {"head": 0.03}})
static var C_SLAM: Array = Rig.clip(STANCE_C, [
	{"t": 0.00, "p": {"torso": -10, "spine": -8, "twist": -4, "squash": 0.03, "rootY": -1, "head": -6, "armB": 96, "elbowB": 44, "legF": 26, "kneeF": 10, "legB": -26, "kneeB": 2}},
	# he grows under the loop: up on his toes, bent back like a bow, both arms overhead
	{"t": 0.12, "p": {"torso": -16, "spine": -14, "twist": -6, "hips": 3, "squash": 0.08, "rootX": -5, "rootY": -3, "head": 4, "armB": 150, "elbowB": 30, "legF": 24, "kneeF": 4, "legB": -22, "kneeB": 0}, "e": "out_quad"},
	{"t": 0.30, "p": {"torso": -27, "spine": -26, "twist": -10, "hips": 6, "squash": 0.16, "rootX": -11, "rootY": -8, "head": 14, "armB": 172, "elbowB": 12, "legF": 20, "kneeF": 0, "legB": -14, "kneeB": 0}, "e": "in_out_quad"},
	# and folds, two frames ahead of the weight: everything he has goes down with it
	{"t": 0.385, "p": {"torso": 46, "spine": 26, "twist": 10, "hips": -6, "squash": -0.19, "rootX": 12, "head": -22, "armB": -114, "elbowB": 6, "legF": 44, "kneeF": 44, "legB": -36, "kneeB": 0}, "e": "in_cubic"},
	{"t": 0.48, "hold": true, "p": {"torso": 48}},
	{"t": 0.57, "p": {"torso": 27, "spine": 11, "twist": 8, "hips": -4, "squash": -0.02, "rootX": 9, "head": -24, "armB": -84, "elbowB": 22, "legF": 52, "kneeF": 62, "legB": -40, "kneeB": 0}, "e": "out_back"},
	{"t": 0.68, "hold": true, "p": {"torso": 24, "squash": -0.03}},
	# he snatches the chain back
	{"t": 0.80, "p": {"torso": -8, "spine": -10, "twist": -5, "squash": 0.05, "rootX": -4, "rootY": -2, "head": -6, "armB": 40, "elbowB": 46, "legF": 30, "kneeF": 6, "legB": -20, "kneeB": 16}, "e": "in_out_back"},
	{"t": 1.00, "p": {"torso": -8, "spine": -5, "twist": -3, "rootX": -3, "armB": 30, "elbowB": 52}, "e": "settle"},
], {"lag": {"head": 0.03, "armB": 0.02}})
static var C_STORM: Array = Rig.clip(STANCE_C, [
	{"t": 0.00, "p": {"torso": -8, "spine": -6, "twist": -5, "squash": -0.15, "head": -8, "armB": -30, "elbowB": 70, "legF": 50, "kneeF": 58, "legB": -40, "kneeB": 0}},
	{"t": 0.06, "p": {"torso": -4, "spine": -4, "twist": -5, "squash": -0.2, "head": -12, "armB": -20, "elbowB": 74, "legF": 54, "kneeF": 68, "legB": -42, "kneeB": 0}, "e": "out_quad"},
	{"t": 0.13, "p": {"torso": 3, "spine": 2, "twist": 2, "squash": 0.07, "rootY": -2, "head": -16, "armB": -64, "elbowB": 16, "legF": 34, "kneeF": 22, "legB": -32, "kneeB": 0}, "e": "out_back"},
	# the whirl pulls at him: he sinks lower and wider as it opens
	{"t": 0.52, "p": {"torso": -4, "spine": -3, "twist": 4, "squash": -0.12, "head": -14, "armB": -76, "elbowB": 10, "legF": 54, "kneeF": 66, "legB": -42, "kneeB": 0}, "e": "in_quad"},
	# reeled in, the chain lifts him: off the ground, bent back like a bow, both arms over his head
	{"t": 0.592, "p": {"torso": -24, "spine": -24, "twist": -10, "hips": 6, "squash": 0.16, "rootX": -10, "rootY": -24, "air": 1.0, "head": 12, "armB": 168, "elbowB": 14, "legF": 30, "kneeF": 62, "legB": -8, "kneeB": 74}, "e": "out_quad"},
	# ... and he comes down with it
	{"t": 0.624, "p": {"torso": 46, "spine": 22, "twist": 10, "hips": -6, "squash": -0.24, "rootX": 15, "head": -26, "armB": -116, "elbowB": 6, "legF": 60, "kneeF": 84, "legB": -50, "kneeB": 2}, "e": "in_cubic"},
	{"t": 0.67, "hold": true, "p": {"torso": 46}},
	{"t": 0.72, "p": {"torso": 27, "spine": 11, "twist": 8, "hips": -4, "squash": -0.03, "rootX": 11, "head": -28, "armB": -88, "elbowB": 22, "legF": 56, "kneeF": 76, "legB": -46, "kneeB": 0}, "e": "out_back"},
	{"t": 0.80, "hold": true, "p": {"torso": 24, "squash": -0.04}},
	# he snatches the chain back and comes up with it
	{"t": 0.89, "p": {"torso": -10, "spine": -10, "twist": -5, "squash": 0.06, "rootX": -4, "rootY": -2, "head": -6, "armB": 40, "elbowB": 46, "legF": 30, "kneeF": 6, "legB": -20, "kneeB": 16}, "e": "in_out_back"},
	{"t": 1.00, "p": {"torso": 2, "squash": 0.0}, "e": "settle"},
], {"lag": {"head": 0.02}})
static var C_CINE: Array = Rig.clip(STANCE_C, [
	{"t": 0.00, "p": {"torso": -6, "spine": -6, "squash": -0.16, "head": -10, "armB": -24, "elbowB": 76, "legF": 50, "kneeF": 58, "legB": -40, "kneeB": 0}},
	{"t": 0.08, "p": {"torso": -3, "spine": -4, "squash": -0.21, "head": -14, "armB": -12, "elbowB": 80, "legF": 54, "kneeF": 68, "legB": -42, "kneeB": 0}, "e": "out_quad"},
	{"t": 0.18, "p": {"torso": 2, "spine": -2, "squash": 0.08, "rootY": -3, "head": -14, "armB": 150, "elbowB": 30, "legF": 34, "kneeF": 22, "legB": -32, "kneeB": 0}, "e": "out_back"},
	# he rides the two chains: down and wide as they open, up a little with every turn
	{"t": 0.30, "p": {"torso": -2, "spine": -4, "squash": -0.12, "head": -14, "armB": 168, "elbowB": 18, "legF": 54, "kneeF": 66, "legB": -42, "kneeB": 0}, "e": "in_out_quad"},
	{"t": 0.40, "p": {"torso": 0, "spine": -4, "squash": -0.02, "head": -16, "armB": 170, "elbowB": 16, "legF": 46, "kneeF": 50, "legB": -38, "kneeB": 0}, "e": "in_out_quad"},
	{"t": 0.50, "p": {"torso": -2, "spine": -6, "squash": -0.15, "head": -16, "armB": 172, "elbowB": 16, "legF": 56, "kneeF": 72, "legB": -44, "kneeB": 0}, "e": "in_out_quad"},
	# both chains reeled in: he is off the ground under them ...
	{"t": 0.565, "p": {"torso": -22, "spine": -26, "squash": 0.18, "rootX": -8, "rootY": -34, "air": 1.0, "head": 12, "armB": 184, "elbowB": 6, "legF": 34, "kneeF": 70, "legB": -6, "kneeB": 84}, "e": "out_quad"},
	# ... and lands with both
	{"t": 0.598, "p": {"torso": 36, "spine": 28, "squash": -0.26, "head": -10, "armB": 96, "elbowB": 8, "legF": 64, "kneeF": 92, "legB": -52, "kneeB": 0}, "e": "in_cubic"},
	{"t": 0.66, "hold": true, "p": {}},
	{"t": 0.74, "p": {"torso": 24, "spine": 16, "squash": -0.11, "head": -14, "armB": 84, "elbowB": 16, "legF": 58, "kneeF": 80, "legB": -48, "kneeB": 0}, "e": "out_back"},
	{"t": 0.86, "p": {"torso": 16, "spine": 10, "squash": -0.06, "head": 0, "armB": 60, "elbowB": 30, "legF": 50, "kneeF": 60, "legB": -40, "kneeB": 0}},
	{"t": 1.00, "p": {"torso": -4, "spine": -6, "squash": 0.03, "head": -8}, "e": "in_out_quad"},
])

## The win gesture (win_clip): the weight goes once round his hand, over the shoulder, and hangs at his back.
const W_OVER := 0.38            # the turn round the hand is over: it is thrown over the shoulder ...
const W_HANG := 0.48            # ... and thumps against his back
const W_FREE := 0.80            # it slides off again, down behind him and through to the front
const W_R := 25.0               # the turn's radius
const W_BACK := Vector2(-32.0, -45.0)   # where it hangs (figure space)
static var C_WIN: Array = Rig.clip(STANCE_C, [
	{"t": 0.00, "p": {}},
	# he lets it swing back, and goes down a little with it ...
	{"t": 0.09, "p": {"torso": 9, "spine": 6, "squash": -0.06, "head": 4, "armF": 0, "elbowF": 38, "armB": -30, "elbowB": 66, "legF": 26, "kneeF": 18, "legB": -22, "kneeB": 10}, "e": "out_quad"},
	# ... and up it comes round the raised hand, all wrist
	{"t": 0.20, "p": {"torso": -1, "spine": 0, "squash": 0.02, "head": -4, "armF": 54, "elbowF": 36, "armB": -36, "elbowB": 74, "legF": 22, "kneeF": 8, "legB": -18, "kneeB": 4}, "e": "out_quad"},
	{"t": W_OVER, "p": {"torso": -3, "spine": -2, "squash": 0.04, "head": -8, "armF": 72, "elbowF": 44, "armB": -42, "elbowB": 80, "legF": 20, "kneeF": 4, "legB": -16, "kneeB": 2}, "e": "in_out_quad"},
	# over the shoulder: the fist follows it to the collar, and the thump rocks him
	{"t": W_HANG, "p": {"torso": 5, "spine": 6, "squash": -0.07, "rootX": 3, "head": 4, "armF": 12, "elbowF": 152, "armB": -44, "elbowB": 84, "legF": 24, "kneeF": 14, "legB": -16, "kneeB": 8}, "e": "in_quad"},
	{"t": 0.57, "p": {"torso": -11, "spine": -9, "twist": -2, "squash": 0.03, "rootX": -2, "head": -2, "armF": 20, "elbowF": 152, "armB": -47, "elbowB": 82, "legF": 22, "kneeF": 2, "legB": -15, "kneeB": 2}, "e": "out_back"},
	{"t": W_FREE, "hold": true, "p": {"torso": -9, "head": 0}},
	{"t": 1.00, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.03}})

# HOW HE MOVES (Job.moves). A swagger: long lazy steps on deep knees, the chest out, and on every second step the
# shoulder dips and he heaves the weight along behind him. What he drags is never in step with him: it stays
# behind when he sets off, goes past him when he stops and has to be hauled in again.
const STEP_K := 0.86
static var M_START: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 15, "spine": 10, "head": -14, "armF": -26, "elbowF": -4, "strAF": 0.12, "armB": 46, "elbowB": 22, "rootY": 3, "squash": -0.09, "twist": -7}},
	{"t": 0.34, "p": {"torso": 16, "spine": 9, "head": -13, "armF": -32, "elbowF": -6, "strAF": 0.14, "armB": 30, "elbowB": 14, "rootY": 3, "squash": -0.05, "twist": -6}, "e": "out_quad"},
	{"t": 0.70, "p": {"torso": -5, "spine": -4, "head": 3, "armF": 16, "elbowF": 22, "armB": -8, "rootY": -1, "squash": 0.04, "twist": -3}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"armF": 0.05}})
static var M_STOP: Array = Rig.clip(Player.ZERO, [
	# he sits back against it ...
	{"t": 0.0, "p": {"torso": -19, "spine": -11, "head": 11, "armF": -8, "elbowF": -6, "armB": 34, "elbowB": 20, "rootX": -9, "rootY": 9, "squash": -0.12, "twist": -5}},
	{"t": 0.12, "p": {"torso": -14, "spine": -8, "head": 7, "armF": 6, "elbowF": -14, "armB": 26, "elbowB": 14, "rootX": -6, "rootY": 8, "squash": -0.10, "twist": -4}, "e": "out_quad"},
	# ... the weight comes past him and takes his arm and half of him along ...
	{"t": 0.38, "p": {"torso": 25, "spine": 13, "head": -15, "armF": 56, "elbowF": -30, "strAF": 0.12, "armB": -46, "elbowB": -24, "rootX": 10, "rootY": 5, "squash": -0.07, "twist": 7}, "e": "in_out_sine"},
	{"t": 0.50, "hold": true, "p": {"torso": 23, "armF": 52}},
	# ... and with a roll of the shoulder he fetches it home
	{"t": 0.72, "p": {"torso": -11, "spine": -8, "head": 6, "armF": -24, "elbowF": 44, "armB": 10, "elbowB": 8, "rootX": -5, "rootY": 1, "squash": 0.04, "twist": -6}, "e": "in_out_quad"},
	{"t": 0.87, "p": {"torso": 3, "spine": 2, "head": -2, "armF": 5, "elbowF": -6, "rootX": 1, "rootY": 1, "squash": -0.02, "twist": 1}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.03, "armF": 0.03}})
## Turned round he runs past his own weight: the arm points at it, then it is behind him again.
static var M_TURN: Array = Rig.clip(Player.ZERO, [
	{"t": 0.0, "p": {"torso": 12, "spine": 8, "head": -10, "armF": 70, "elbowF": -6, "armB": -34, "elbowB": 18, "rootY": 4, "squash": -0.12, "twist": 7}},
	{"t": 0.30, "p": {"torso": 15, "spine": 8, "head": -11, "armF": 54, "elbowF": 2, "armB": -40, "elbowB": 10, "rootY": 5, "squash": -0.09, "twist": 7}, "e": "out_quad"},
	{"t": 0.68, "p": {"torso": -4, "spine": -4, "head": 3, "armF": -12, "elbowF": -4, "armB": 14, "rootY": 0, "squash": 0.04, "twist": -4}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_sine"},
], {"lag": {"head": 0.03}})
## Struck: he is driven back behind his shoulder, the fist with the chain thrown down behind him; then he
## hangs over his knees for a moment and looks up from under the brim.
static var M_HURT_B: Array = Rig.clip(STANCE_C, [
	{"t": 0.0, "p": {"torso": -24, "spine": -22, "head": -26, "armF": -66, "elbowF": 10, "strAF": 0.1, "armB": 84, "elbowB": 62, "legF": 46, "kneeF": 22, "legB": -28, "kneeB": 28,
		"rootX": -9, "squash": 0.02, "headSq": 0.09, "twist": -9}},
	{"t": 0.24, "hold": true, "p": {"torso": -28, "spine": -25, "head": -32, "armF": -74, "armB": 94, "elbowB": 54, "legF": 50, "kneeB": 34, "rootX": -11, "squash": -0.03}},
	{"t": 0.6, "p": {"torso": 32, "spine": 20, "head": -16, "armF": 4, "elbowF": 16, "armB": 34, "elbowB": 30, "legF": 50, "kneeF": 62, "legB": -36, "kneeB": 14, "rootX": 2, "squash": -0.17,
		"headSq": -0.05, "twist": 6}, "e": "in_quad"},
	{"t": 1.0, "p": {"torso": 8, "spine": 6, "head": 0, "armF": 18}, "e": "in_out_sine"},
], {"lag": {"head": 0.05, "armB": 0.03}})
static var M_HURT_F: Array = Rig.clip(STANCE_C, [
	{"t": 0.0, "p": {"torso": 24, "spine": -24, "head": -30, "armF": -96, "elbowF": 10, "strAF": 0.1, "armB": 44, "elbowB": 66, "legF": 48, "kneeF": 34, "legB": -38, "kneeB": 26,
		"rootX": 8, "squash": 0.03, "headSq": 0.09, "twist": -5}},
	{"t": 0.24, "hold": true, "p": {"torso": 29, "spine": -26, "head": -36, "armF": -108, "armB": 54, "legF": 54, "kneeF": 44, "legB": -42, "kneeB": 18, "rootX": 11, "squash": -0.02}},
	{"t": 0.6, "p": {"torso": 42, "spine": 24, "head": -22, "armF": 26, "elbowF": 10, "armB": 2, "elbowB": 44, "legF": 58, "kneeF": 72, "legB": -42, "kneeB": 4, "rootX": 8, "squash": -0.18,
		"headSq": -0.05, "twist": 4}, "e": "in_quad"},
	{"t": 1.0, "p": {"torso": 10, "spine": 6, "head": 0, "armF": 18}, "e": "in_out_sine"},
], {"lag": {"head": 0.05, "armB": 0.03}})

## The opening (open_clip): a fist on the hip, the weight hanging. One slow turn of it over his head, and it drops
## into the other hand; he weighs it, looks at them, and lets it fall.
const OP_UP := 0.30             # it is over his head ...
const OP_DOWN := 0.70           # ... goes once round, and comes down ...
const OP_CATCH := 0.80          # ... into the off hand
const OP_DROP := 0.92           # he opens the hand
const OP_AT := Vector2(4.0, -134.0)     # the middle of the turn (figure space): clear of the hat
const OP_R := Vector2(60.0, 13.0)
static var C_OPEN: Array = Rig.clip(STANCE_C, [
	{"t": 0.0, "p": {"torso": -5, "spine": -7, "head": 5, "rootX": -3, "armF": 12, "elbowF": 22, "armB": -44, "elbowB": 104, "legF": 24, "kneeF": 4, "legB": -14, "kneeB": 12, "twist": -2}},
	# he goes down after it as it swings back ...
	{"t": 0.13, "p": {"torso": 20, "spine": 12, "head": -10, "rootX": -4, "armF": -34, "elbowF": 16, "armB": 6, "elbowB": 66, "legF": 40, "kneeF": 44, "legB": -28, "kneeB": 24, "squash": -0.13, "twist": -6}, "e": "in_out_sine"},
	# ... and throws it up with his legs
	{"t": OP_UP, "p": {"torso": -9, "spine": -10, "head": -8, "rootX": 3, "armF": 132, "elbowF": 16, "strAF": 0.12, "armB": -36, "elbowB": 40, "legF": 20, "kneeF": 2, "legB": -20, "kneeB": 2, "squash": 0.10, "twist": 7}, "e": "in_out_quad"},
	# the turn: his hips go round under it, always on the other side
	{"t": 0.42, "p": {"torso": -14, "spine": -10, "head": -10, "rootX": -6, "armF": 138, "elbowF": 24, "armB": -50, "elbowB": 34, "legF": 32, "kneeF": 16, "legB": -16, "kneeB": 14, "squash": -0.01, "twist": 3}, "e": "in_out_sine"},
	{"t": 0.56, "p": {"torso": 6, "spine": -4, "head": -20, "rootX": 6, "armF": 156, "elbowF": 6, "armB": -30, "elbowB": 50, "legF": 26, "kneeF": 24, "legB": -28, "kneeB": 4, "squash": -0.06, "twist": 4}, "e": "in_out_sine"},
	{"t": OP_DOWN, "p": {"torso": -12, "spine": -10, "head": -10, "rootX": -4, "armF": 126, "elbowF": 24, "armB": 58, "elbowB": 36, "legF": 26, "kneeF": 6, "legB": -16, "kneeB": 10, "squash": 0.06, "twist": 3}, "e": "in_out_sine"},
	# caught: it is heavy
	{"t": OP_CATCH, "p": {"torso": 19, "spine": 14, "head": 6, "rootX": 4, "armF": 40, "elbowF": 44, "armB": 42, "elbowB": 34, "legF": 40, "kneeF": 42, "legB": -30, "kneeB": 18, "squash": -0.15, "twist": -5}, "e": "in_quad"},
	{"t": 0.86, "p": {"torso": -3, "spine": -2, "head": -4, "rootX": -1, "armF": 34, "elbowF": 46, "armB": 34, "elbowB": 62, "legF": 24, "kneeF": 10, "legB": -20, "kneeB": 8, "squash": 0.05, "twist": -4}, "e": "out_quad"},
	{"t": OP_DROP, "p": {"torso": 1, "spine": 1, "head": 9, "armF": 30, "elbowF": 42, "armB": 36, "elbowB": 56, "legF": 22, "kneeF": 8, "legB": -20, "kneeB": 7, "twist": -3}, "e": "in_out_sine"},
	{"t": 1.0, "p": {}, "e": "in_out_quad"},
], {"lag": {"head": 0.02}})

## One frame of chain, as drawn: links of both chains, their weights and smears, in figure space.
## The live frame is `_now`; with --tool (motion sheets) every frame is also kept in a ring so that
## a sheet can draw frame N's chain on frame N's figure.
class Shot:
	var k0 := Vector2.ZERO
	var k1 := Vector2.ZERO
	var k2 := Vector2.ZERO
	var a_n: int = 0
	var b_n: int = 0
	var a_lk := PackedVector2Array()
	var a_ld := PackedVector2Array()
	var b_lk := PackedVector2Array()
	var b_ld := PackedVector2Array()
	var a_tip := Vector2.ZERO
	var a_dir := Vector2.DOWN
	var b_tip := Vector2.ZERO
	var b_dir := Vector2.DOWN
	var a_blur: int = 0           # this many links next to the weight are one fast stroke
	var b_blur: int = 0
	var a_k: float = 1.0          # size of the link at the fist (it is coming out of the hand)
	var b_k: float = 1.0
	var a_sm := PackedVector2Array()
	var b_sm := PackedVector2Array()
	var a_sn: int = 0
	var b_sn: int = 0
	var a_sw: float = 0.0
	var b_sw: float = 0.0
	var a_sf: int = 0             # ... and which drawing of it
	var b_sf: int = 0
	var a_mv := Vector2.ZERO      # the weight is a streak this far back along its way (fastest frames)
	var b_mv := Vector2.ZERO
	var twin: bool = false        # the second chain carries a weight
	var acc: bool = false         # a legacy chain on another job: no tail, no hat
	var wk: float = 1.0           # size of the weights (무거운 추, 모아 찍기)

	func _init() -> void:
		a_lk.resize(Links.MAX_N)
		a_ld.resize(Links.MAX_N)
		b_lk.resize(Links.MAX_N)
		b_ld.resize(Links.MAX_N)
		a_sm.resize(SM_N)
		b_sm.resize(SM_N)

	func take(o: Shot) -> void:
		k0 = o.k0
		k1 = o.k1
		k2 = o.k2
		a_n = o.a_n
		b_n = o.b_n
		for i in a_n:
			a_lk[i] = o.a_lk[i]
			a_ld[i] = o.a_ld[i]
		for i in b_n:
			b_lk[i] = o.b_lk[i]
			b_ld[i] = o.b_ld[i]
		a_tip = o.a_tip
		a_dir = o.a_dir
		b_tip = o.b_tip
		b_dir = o.b_dir
		a_blur = o.a_blur
		b_blur = o.b_blur
		a_k = o.a_k
		b_k = o.b_k
		a_sn = o.a_sn
		b_sn = o.b_sn
		a_sw = o.a_sw
		b_sw = o.b_sw
		a_sf = o.a_sf
		b_sf = o.b_sf
		a_mv = o.a_mv
		b_mv = o.b_mv
		for i in a_sn:
			a_sm[i] = o.a_sm[i]
		for i in b_sn:
			b_sm[i] = o.b_sm[i]
		twin = o.twin
		acc = o.acc
		wk = o.wk


var _ca: Links = Links.new()          # the chain: fist → weight
var _cb: Links = Links.new()          # the tail in the off hand (awakened: the second weight)
var _now: Shot = Shot.new()
var _ring: Array[Shot] = []           # motion-sheet history (only with --tool)
var _ring_i: int = 0

var _rows: PackedFloat32Array = P_SWEEP
var _flying: bool = false             # an action of mine is driving the chain
var _fly_id: StringName = &""
var _fly_b: int = 0                   # second chain: 0 loose, 1 opposite the first, 2 just behind it
var _ph0: float = 0.0
var _rh0: float = 0.2
var _reach: float = R_BASIC
var _win_a0: float = 90.0             # the win gesture: where the weight was round the hand (degrees) ...
var _win_r0: float = 40.0             # ... and how far off
var _slam_d: float = 0.8
var _aim_a: float = 0.0
var _aim_lock: float = 1.0            # fraction of the action after which the aim no longer turns the arc
var _hs: float = 1.0
var _lead: float = 0.05
var _raise0: float = 2.0              # the hand is carried overhead between these fractions
var _raise1: float = 2.0
var _raise_fall: float = 0.16         # ... and comes down over this long
var _drive: float = 0.0
var _drive_b: float = 0.0
var _t_seen: float = -1.0
var _t_shown: float = 0.0             # the fraction of the action the chain was last drawn at
var _touch: float = -1.0              # a blow landed this step: the fraction at which the weight is ON the victim
var _swing: int = 0
var _slam_at := Vector2.ZERO
var _cine: bool = false               # the awakening is playing: the second weight is already out
var _carry_seen: float = -9.0
var _carry_live: bool = false
var _carry_a: float = 0.0
var _carry_e: float = 0.0
var _carry_ab: float = 0.0
var _carry_eb: float = 0.0
var _acc_mode: bool = false           # this instance is a legacy on another job
var _acc_t0: float = -9.0             # legacy sweep / storm: world time it began
var _acc_dur: float = 0.3
var _leg_n: int = 0                   # legacy sweep: swings counted
var _leg_trait: bool = false
var _leg_stack: int = 0               # legacy 원심력: momentum wound up so far
var _leg_last: float = -9.0
var _leg_sweep: bool = false
var _leg_clip: Array = []             # legacy storm: its body clip, built once for the host job's stance
var _leg_clip_base := PackedFloat32Array()
var _hit_a: Array[Enemy] = []
var _hit_b: Array[Enemy] = []
var _hat_o := Vector2.ZERO            # the hat, away from where it sits on the head (figure space) ...
var _hat_v := Vector2.ZERO            # ... and how fast: it is left behind by what the head does and springs back
var _hat_seen := Vector2.ZERO
var _hat_live: bool = false
var _sm_t := PackedFloat32Array()     # smear scratch: time and distance flown at each coarse sample
var _sm_d := PackedFloat32Array()
var _sm_frame: int = 0                # ... and the drawing the last smear is shown with
var _pile: Dictionary = {}            # 모아 찍기: instance ids the running storm has passed over
var _weight_shown: float = 1.0        # the weight's size, eased
var _bind_node: Node2D = null         # 발 묶기: draws the links round bound feet


func _init() -> void:
	id = &"chain"
	name = "사슬꾼"
	title = "쇠사슬 싸움꾼"
	tags = "중거리 / 넓게 / 끌어오기"
	tagline = "멀리서 크게 휘둘러 쓸어버린다."
	glyph = "사"
	base_stats = {"max_hp": 104.0, "atk": 9.5, "aspd": 1.0, "move": 250.0, "def": 0.04, "crit": 0.08, "crit_dmg": 1.5}
	skill_label = "쇠사슬 폭풍"
	skill_icon = &"chain_storm"
	skill_cd = 9.0
	combo_len = 4
	aim_range = 290.0
	engage_range = 144.0
	stance = STANCE_C
	_sm_t.resize(SM_N)
	_sm_d.resize(SM_N)
	run_style = Rig.run_style({"lean": 9.0, "arm_swing": 38.0, "arm_b": 6.0, "elbow": 46.0, "knee": 54.0, "bob": 4.8, "sink": 4.0, "spine": 3.0,
		"sq": 0.055, "twist": 8.0, "cycle_px": TAU / (Player.RUN_PHASE_PER_PX * STEP_K)})
	moves = {&"start": [M_START, 0.25], &"stop": [M_STOP, 0.58], &"turn": [M_TURN, 0.34], &"hurt_b": M_HURT_B, &"hurt_f": M_HURT_F}
	handling = {"kick": 0.55, "accel": 0.85, "stop": 0.9}
	awake_gain = {"max_hp": 90.0, "atk": 0.20, "aspd": 0.10, "area": 0.15}
	awaken_name = "쇠사슬 대장"
	awaken_title = "사슬꾼 각성"
	awaken_tagline = "반대쪽 끝에도 추가 달린다. 양 끝이 함께 난다."


func facts() -> Array[Dictionary]:
	return [
		body_fact(),
		blows_fact("사슬 휘두르기", "두 번 쓸고, 한 바퀴 돌리고, 내려찍는다. 쓸고 도는 동안 둘레의 적이 모두 맞는다.",
			[["쓸기", B_MULT[0], "b1"], ["되받아치기", B_MULT[1], "b2"], ["한 바퀴", B_MULT[2], "b3"], ["내려찍기", B_MULT[3], "b4"]], [["닿는 거리", share(R_BASIC)]]),
		fact("특성", "묵직한 끝", "사슬 끝의 추에 맞은 적은 더 아프고 더 멀리 밀려난다. 평타에만 붙는다.",
			[["끝에 맞은 피해", num(TIP_MULT) + "배", "t_tip"], ["사슬 끝", "닿는 거리의 바깥쪽 " + pct(1.0 - TIP_FROM)]]),
		fact("스킬", skill_label, "사슬을 크게 돌려 둘레의 적을 끌어모은 뒤 내려찍어 띄운다. 돌리는 동안에는 천천히 걷는다.",
			[["한 적에게 모두", "%s × %d + %s" % [pct(SK_TICK_MULT), SK_TICKS.size(), pct(SK_SLAM_MULT)], "skill"], ["쿨타임", sec(skill_cd), "cd"], ["닿는 거리", share(R_STORM)], ["돌리는 동안 걸음", pct(SK_MOVE)]]),
		fact("각성", awaken_name, "반대쪽 끝에도 추가 달려 뒤쪽까지 쓴다. 두 바퀴 돌고, 두 번 내려찍는다.",
			gain_nums(awake_gain, awake_heal) + [["뒤쪽 쓸기", pct(AW_BACK)], ["두 바퀴", pct(AW_WHIRL) + " × 2", "a_b3"], ["둘째 내려찍기", pct(AW_SLAM2)],
			["스킬, 한 적에게", "%s × %d + %s + %s" % [pct(SK_TICK_MULT * AW_TICK), SK_TICKS.size(), pct(SK_SLAM_MULT), pct(AW_STORM2)], "a_skill"]]),
		fact("강점", "", "여섯 명이 둘러싸도 한 번에 다 친다. 사슬 끝이 닿을 만큼 떨어져 싸울수록 세다."),
		fact("약점", "", "코앞에 붙은 적에게는 피해가 작다. 적이 하나뿐이면 오래 걸린다."),
	]


func card_lines() -> Array[String]:
	return ["평타: 휩쓸기 → 되받아치기 → 회전 → 내려찍기", "특성 · 묵직한 끝: 사슬 끝에 맞으면 피해 +%s, 강타" % [pct(TIP_MULT - 1.0)], "스킬 · 쇠사슬 폭풍: 끌어모아 내려찍기 %s. 쿨타임 %s" % [pct(SK_SLAM_MULT), sec(skill_cd)]]


func awaken_lines() -> Array[String]:
	return ["반대쪽 끝에도 추. 휘두르면 뒤쪽도 쓸린다", "회전은 두 바퀴, 내려찍기는 두 번", "폭풍이 더 넓게 끌고 두 번 터진다"]


func equip(p: Player) -> void:
	_ca.live = false
	_cb.live = false
	_flying = false
	_drive = 0.0
	_drive_b = 0.0
	_t_seen = -1.0
	_carry_live = false


## On the run the chain hand stays low behind him and the weight skips along the ground. Once in two steps he
## heaves at it: the shoulder goes down, the elbow comes in; on the other step he is upright, chest out.
func run_pose(p: Player, out: PackedFloat32Array, phase: float) -> void:
	var ph := phase * STEP_K
	Rig.run(out, stance, ph, run_style)
	var roll := sin(ph - 0.7)
	var late := sin(ph - 1.2)
	out[Rig.TORSO] += 2.0 + 8.0 * roll
	out[Rig.SPINE] += 7.0 * late
	out[Rig.HEAD] += 2.0 - 9.0 * late
	out[Rig.TWIST] += 2.5 * sin(ph)
	var heave := pow(maxf(sin(ph - 1.0), 0.0), 1.6)
	out[Rig.ARM_F] = -64.0 + 36.0 * heave
	out[Rig.ELBOW_F] = 6.0 + 36.0 * pow(maxf(sin(ph - 1.4), 0.0), 1.6)
	if awakened:
		# two weights to drag: a heave with the one hand, a heave with the other
		heave = pow(maxf(-sin(ph - 1.0), 0.0), 1.6)
		out[Rig.ARM_B] = -58.0 + 34.0 * heave
		out[Rig.ELBOW_B] = 10.0 + 34.0 * pow(maxf(-sin(ph - 1.4), 0.0), 1.6)
	_carry(p, out, 20.0)


const IDLE_EACH := 4.8          # seconds from one swing of the weight to the next
const IDLE_SWING := 0.94        # ... the time a weight on that much chain takes there and back
const IDLE_LEN := 2.5


## Now and then he lets the weight swing: twice there and back at the end of his arm, the hips going the other
## way, and then a jerk of the wrist makes it hop, and it hangs still.
func idle_pose(p: Player, out: PackedFloat32Array, time: float) -> void:
	Rig.idle(out, stance, time)
	var u := fposmod(time + 3.2, IDLE_EACH)
	if u < IDLE_LEN and (p == null or p.stop_frac() < 0.0):
		var go := smoothstep(0.0, 0.5, u) * (1.0 - smoothstep(1.75, 1.95, u))
		var w := sin(u / IDLE_SWING * TAU) * go
		var tug := sin(clampf((u - 1.8) / 0.5, 0.0, 1.0) * PI)
		tug *= tug
		out[Rig.ARM_F] += 30.0 * w - 4.0 * go + 16.0 * tug
		out[Rig.ELBOW_F] += 26.0 * go - 20.0 * w + 34.0 * tug
		out[Rig.TORSO] -= 5.0 * w + 6.0 * tug
		out[Rig.SPINE] -= 4.0 * w + 5.0 * tug
		out[Rig.HEAD] += 9.0 * go + 4.0 * w - 6.0 * tug
		out[Rig.TWIST] += 3.0 * w - 4.0 * tug
		out[Rig.SQUASH] += 0.03 * tug
		Rig.plant(out, out, -3.6 * w, 1.2 * go)
	_carry(p, out, 8.0 if u < 1.7 else 16.0)


## The chain hand never jerks between standing and running (a jerk of the fist throws the weight
## over his shoulder): it eases to where the pose wants it, from wherever an action left it.
func _carry(p: Player, out: PackedFloat32Array, rate: float) -> void:
	if p == null or p.job != self:
		return
	if p.acting():
		_carry_live = false
		return
	var dt := clampf(G.t - _carry_seen, 0.0, 0.05)
	_carry_seen = G.t
	if not _carry_live:
		_carry_live = true
		_carry_a = p.pose[Rig.ARM_F]
		_carry_e = p.pose[Rig.ELBOW_F]
		_carry_ab = p.pose[Rig.ARM_B]
		_carry_eb = p.pose[Rig.ELBOW_B]
	var k := 1.0 - exp(-rate * dt)
	_carry_a = lerpf(_carry_a, out[Rig.ARM_F], k)
	_carry_e = lerpf(_carry_e, out[Rig.ELBOW_F], k)
	out[Rig.ARM_F] = _carry_a
	out[Rig.ELBOW_F] = _carry_e
	_carry_ab = lerpf(_carry_ab, out[Rig.ARM_B], k)
	_carry_eb = lerpf(_carry_eb, out[Rig.ELBOW_B], k)
	if awakened:
		out[Rig.ARM_B] = _carry_ab
		out[Rig.ELBOW_B] = _carry_eb


func update(p: Player, dt: float) -> void:
	if _flying and p.acting() and p.act_frac() < _aim_lock:
		# the arc turns with the aim while the swing is still winding up — never in one jump
		_aim_a = lerp_angle(_aim_a, p.aim.angle(), 1.0 - exp(-16.0 * dt))
	_hat_step(p, dt)


## The hat has its own weight: the head leaves it behind (it stays up when he drops, slides back
## when he lunges), then it catches up, overshoots once and sits. No world time, no motion.
func _hat_step(p: Player, dt: float) -> void:
	if dt <= 0.0 or p.j == null:
		return
	var hp := p.j.p[Rig.J_HEAD]
	var d := hp - _hat_seen
	_hat_seen = hp
	if not _hat_live or d.length_squared() > 2500.0:
		_hat_live = true              # the first frame, or a cut: it sits
		_hat_o = Vector2.ZERO
		_hat_v = Vector2.ZERO
		return
	_hat_o -= d * 0.42
	var h := minf(dt, 0.034)
	_hat_v += (_hat_o * -HAT_K - _hat_v * HAT_C) * h
	_hat_o += _hat_v * h
	_hat_o = Vector2(clampf(_hat_o.x, -9.0, 9.0), clampf(_hat_o.y, -11.0, 2.0))


# --- the path ----------------------------------------------------------------------------------------------

static func _ease(e: int, u: float) -> float:
	match e:
		1: return 1.0 - pow(1.0 - u, 2.4)
		2: return pow(u, 1.6)
		3: return u * u * (3.0 - 2.0 * u)
		4: return 1.0 - (1.0 - u) * (1.0 - u)
		5: return pow(u, 1.7)
		6: return u * (0.56 + 0.44 * u)
		7: return u * u
		8: return 0.5 * u + 0.5 * u * u * (3.0 - 2.0 * u)
		9, 10: return u * (1.45 - 0.45 * u)
		11: return u * (0.7 + 0.3 * u)
	return u


## (angle in degrees from the aim, radius as a fraction of the reach, centre height × CEN_H) at `t`.
func _path(t: float) -> Vector3:
	var rows := _rows
	var n := rows.size() / 5
	var i := 1
	while i < n - 1 and t > rows[i * 5]:
		i += 1
	var t0 := rows[(i - 1) * 5]
	var t1 := rows[i * 5]
	var u := clampf((t - t0) / maxf(t1 - t0, 0.0001), 0.0, 1.0)
	var e := int(rows[i * 5 + 3])
	var a0 := _ph0
	var r0 := _rh0
	var h0 := rows[9]
	if i > 1:
		a0 = rows[(i - 1) * 5 + 1]
		r0 = rows[(i - 1) * 5 + 2]
		h0 = rows[(i - 1) * 5 + 4]
		if r0 < 0.0:
			r0 = -r0 * _slam_d
	var r1 := rows[i * 5 + 2]
	if r1 < 0.0:
		r1 = -r1 * _slam_d
	var k := _ease(e, u)
	var kr := k
	if e == 2 or e == 5:
		kr = 1.0 - (1.0 - u) * (1.0 - u)     # a lash: the chain is at full length long before the weight is round
	elif e == 6 or e == 11:
		kr = 1.0 - pow(1.0 - u, 1.6)         # a whirl: the chain is let out (or taken in) early, the speed comes after
	var kh := u * u if e == 10 else k        # what falls, falls faster and faster
	var out := Vector3(lerpf(a0, rows[i * 5 + 1], k), lerpf(r0, r1, kr), lerpf(h0, rows[i * 5 + 4], kh))
	if e == 5:
		# a slam is thrown STRAIGHT over the top — from where the loop let it go, across the ground
		# under him, to the spot — never round the side. It climbs a little before it comes down.
		var a1 := deg_to_rad(rows[i * 5 + 1])
		# The way of a hammer: forward over the head first, then the plunge.
		var q := (Vector2.from_angle(deg_to_rad(a0)) * r0).lerp(Vector2.from_angle(a1) * r1, sin(k * PI * 0.5))
		out.y = q.length()
		if out.y > 0.001:
			out.x = rows[i * 5 + 1] + rad_to_deg(angle_difference(a1, q.angle()))
		out.z = lerpf(h0, rows[i * 5 + 4], 1.0 - cos(k * PI * 0.5))
	return out


## Where the weight is at fraction `t` of the action, screen space. `turn` = extra degrees (the
## second chain flies the same arc turned round).
func _tip_at(p: Player, t: float, turn: float = 0.0, scale_r: float = 1.0) -> Vector2:
	var v := _path(t)
	var ang := _aim_a + deg_to_rad(v.x + turn) * _hs
	var r := v.y * _reach * scale_r
	return p.position + Vector2(cos(ang) * r, sin(ang) * r * _flat(v.z) - CEN_H * v.z - p.z)


## A loop swung OVER the head is seen edge on: the higher its centre, the flatter it is drawn (a
## lasso over a figure seen from the side). At swing height it is the full circle of the hit area.
static func _flat(h: float) -> float:
	return 1.0 - 0.6 * smoothstep(1.9, 3.1, h)


## Start flying `rows`: the arc begins where the weight is right now.
func _begin(p: Player, rows: PackedFloat32Array, reach: float, lock: float, lead: float, second: int, wind: float = 0.0) -> void:
	_rows = rows
	_reach = reach
	_aim_lock = lock
	_lead = lead
	_fly_b = second if (_twin() and not _acc_mode) else 0
	_raise0 = 2.0
	_raise1 = 2.0
	_raise_fall = 0.16
	_aim_a = p.aim.angle()
	_hs = float(p.facing)
	var c := p.position + Vector2(0.0, -CEN_H * rows[9] - p.z)
	var from := _ca.tip() if _ca.live else p.hand_world(true)
	var v := from - c
	v.y /= _flat(rows[9])
	_rh0 = clampf(v.length() / maxf(reach, 1.0), 0.04, 1.3)
	var rel := rad_to_deg(angle_difference(_aim_a, v.angle())) * _hs
	var first := rows[6]
	var diff := wrapf(rel - first, -180.0, 180.0)
	# `wind` > 0: the weight is swung back on the near side of him (low, like a pendulum), not over his head
	if wind < -1.5:
		diff = wrapf(rel - first, 40.0, 400.0)       # it is going round already: it goes on the same way
	elif wind > 0.0 and diff > 120.0:
		diff -= 360.0
	elif wind < 0.0 and diff < -120.0:
		diff += 360.0
	_ph0 = first + diff
	_flying = true
	_t_shown = 0.0
	_touch = -1.0
	_fly_id = p.act.get("id", &"") if p.acting() else &""


func _release(_p: Player, _interrupted: bool) -> void:
	_flying = false


## Both ends carry a weight (awakened, or the awakening is playing).
func _twin() -> bool:
	return awakened or _cine


# --- actions -----------------------------------------------------------------------------------------------

## How far the chain reaches, as a multiple of its plain length: the area stat, and 긴 사슬.
func _span(p: Player) -> float:
	return p.area() * TR_LONG if has_trait(&"long") else p.area()


func _tip_mult() -> float:
	return TR_HEAVY if has_trait(&"heavy") else TIP_MULT


func basic(_p: Player, idx: int) -> Dictionary:
	var i := clampi(idx, 0, 3)
	var a := {
		"id": [&"chain_sweep", &"chain_back", &"chain_whirl", &"chain_slam"][i], "kind": &"basic", "dur": S_DUR[i], "aspd": true,
		"move": 0.86, "aim_pose": 0.0, "aim_range": R_BASIC * 1.5 * (TR_LONG if has_trait(&"long") else 1.0), "strike_t": S_AIM[i], "hit_t": [T_SWEEP, T_BACK, T_WHIRL_A, T_SLAM][i], "cancel": S_CANCEL[i], "blend": 0.034,
		"on_end": _release,
	}
	match i:
		0:
			a["pose_fn"] = _pose_sweep
			a["on_start"] = _start_sweep
			a["events"] = [{"t": 0.27, "fn": _snd_swing}, {"t": T_SWEEP, "fn": _hit_sweep}, {"t": 0.57, "fn": _ev_drop}]
		1:
			a["pose_fn"] = _pose_back
			a["on_start"] = _start_back
			a["events"] = [{"t": 0.18, "fn": _ev_rip}, {"t": T_BACK, "fn": _hit_back}]
		2:
			a["pose_fn"] = _pose_whirl
			a["on_start"] = _start_whirl
			a["events"] = [{"t": 0.14, "fn": _snd_whirl}, {"t": T_WHIRL_A, "fn": _hit_whirl_a}, {"t": T_WHIRL_B, "fn": _hit_whirl_b}]
		3:
			a["pose_fn"] = _pose_slam
			a["on_start"] = _start_slam
			a["armor"] = [0.2, 0.5]
			a["events"] = [{"t": 0.33, "fn": _snd_whirl}, {"t": T_SLAM, "fn": _hit_slam}]
			if awakened:
				a["events"].append({"t": T_SLAM2, "fn": _hit_slam2})
			if has_trait(&"haul"):
				a["events"].append({"t": T_HAUL, "fn": _hit_haul})
	return a


func _start_sweep(p: Player) -> void:
	_begin(p, P_SWEEP, R_BASIC * _span(p), S_AIM[0], S_LEAD[0], 1, 1.0)


func _start_back(p: Player) -> void:
	_begin(p, P_BACK, R_BASIC * _span(p), S_AIM[1], S_LEAD[1], 1, 1.0)
	_raise0 = 0.36                  # the lash goes on round over his head: the hand goes up with it


func _start_whirl(p: Player) -> void:
	_begin(p, P_WHIRL, R_BASIC * _span(p), S_AIM[2], S_LEAD[2], 1, -2.0)
	_raise0 = -0.2
	_raise1 = 0.9


func _start_slam(p: Player) -> void:
	var reach := R_BASIC * _span(p)
	_slam_d = 0.84
	var e := p.aim_target
	if is_instance_valid(e) and not e.dead:
		_slam_d = clampf(p.position.distance_to(e.position) / reach, 0.5, 0.94)
	_begin(p, P_SLAM_HAUL if has_trait(&"haul") else P_SLAM, reach, S_AIM[3], S_LEAD[3], 2, -2.0)
	_raise0 = -0.2
	_raise1 = 0.34
	_raise_fall = 0.09


func _pose_sweep(p: Player, t: float, out: PackedFloat32Array) -> void:
	Rig.sample(C_SWEEP, t, out)
	_arms(p, t, out)


func _pose_back(p: Player, t: float, out: PackedFloat32Array) -> void:
	Rig.sample(C_BACK, t, out)
	_arms(p, t, out)
	_sway(p, t, out, 13.0)


func _pose_whirl(p: Player, t: float, out: PackedFloat32Array) -> void:
	Rig.sample(C_WHIRL, t, out)
	_arms(p, t, out)
	_sway(p, t, out, 16.0)


func _pose_slam(p: Player, t: float, out: PackedFloat32Array) -> void:
	Rig.sample(C_SLAM, t, out)
	_arms(p, t, out)


func _pose_storm(p: Player, t: float, out: PackedFloat32Array) -> void:
	Rig.sample(C_STORM, t, out)
	_arms(p, t, out)
	_sway(p, t, out, 19.0)


func _pose_cine(p: Player, t: float, out: PackedFloat32Array) -> void:
	Rig.sample(C_CINE, t, out)
	_arms(p, t, out)
	_sway(p, t, out, 6.0)
	# both hands go up with the chains
	if t > 0.16 and t < 0.6:
		_ik(p, out, false, Vector2(0.0, -25.0) + (_tip_at(p, t, 180.0) - p.chest()).normalized() * 9.5, false)


## The chain arm (and, awakened, the off arm): the hand reaches for a point a little AHEAD of the
## weight on its arc, as far out as the chain is flying. Overhead whirls carry the hand above the head.
func _arms(p: Player, t: float, out: PackedFloat32Array) -> void:
	if not _flying:
		return
	var tl := minf(t + _lead, 1.0)
	var pr := _path(tl)
	var fresh := p.act_t < 0.075
	var sh := p.to_world(p.j.p[Rig.J_SH_F])
	var tipw := _tip_at(p, tl)
	var v := tipw - sh
	var d := v.length()
	var dirv := v / d if d > 0.01 else Vector2(float(p.facing), 0.0)
	var ext := clampf(0.48 + 0.56 * pr.y, 0.55, 1.0)
	var hv := dirv * (ARM * ext)
	var up := smoothstep(_raise0, _raise0 + 0.14, t) * (1.0 - smoothstep(_raise1, _raise1 + _raise_fall, t))
	if up > 0.0:
		hv = hv.lerp(Vector2(0.0, -23.0) + dirv * 13.0, up)
	_ik(p, out, true, hv, fresh)
	# the reach of the strike: the arm is a little longer than it is on the fastest frames
	var now := _path(t)
	var was := _path(maxf(t - 0.02, 0.0))
	var spin := absf(now.x - was.x)
	out[Rig.STR_AF] = clampf((spin - 14.0) * 0.008, 0.0, 0.2)
	# the head goes with the weight (never round to the back)
	var hd := _tip_at(p, t) - p.to_world(p.j.p[Rig.J_HEAD])
	if hd.length() > 1.0:
		hd = hd.normalized()
		var front := clampf(hd.x * float(p.facing) + 0.55, 0.0, 1.0)
		out[Rig.HEAD] += clampf(hd.y * 30.0, -26.0, 20.0) * front
	if _fly_b > 0:
		var tb := _tip_b(p, tl)
		var shb := p.to_world(p.j.p[Rig.J_SH_B])
		var vb := tb - shb
		var db := vb.length()
		if db > 0.01:
			var hb := vb / db * (ARM * ext)
			if up > 0.0:
				hb = hb.lerp(Vector2(0.0, -24.0) + vb / db * 9.0, up)
			_ik(p, out, false, hb, fresh)


## Two-bone reach: put the hand `hv` px from its shoulder (screen space).
func _ik(p: Player, out: PackedFloat32Array, front: bool, hv: Vector2, fresh: bool) -> void:
	var ch_a := Rig.ARM_F if front else Rig.ARM_B
	var ch_e := Rig.ELBOW_F if front else Rig.ELBOW_B
	var d := clampf(hv.length(), 9.0, ARM - 0.25)
	var a := rad_to_deg(atan2(hv.x * float(p.facing), hv.y))
	var bend := rad_to_deg(acos(d / ARM))
	var arm := a - bend
	if fresh:
		# blending in: stay next to the pose being shown, so the arm never goes the long way round
		var ref: float = p.pose[ch_a]
		arm = ref + wrapf(arm - ref, -180.0, 180.0)
	else:
		arm = wrapf(arm, -150.0, 210.0)
	out[ch_a] = arm
	out[ch_e] = bend * 2.0


## The body leans away from the weight as it goes round (a whirl is carried by the hips).
func _sway(p: Player, t: float, out: PackedFloat32Array, amount: float) -> void:
	if not _flying:
		return
	var up := smoothstep(_raise0, _raise0 + 0.14, t) * (1.0 - smoothstep(_raise1, _raise1 + _raise_fall, t))
	if up <= 0.0:
		return
	var v := _path(t)
	var ang := _aim_a + deg_to_rad(v.x) * _hs
	var cx := cos(ang) * float(p.facing)
	out[Rig.TORSO] -= cx * amount * up
	out[Rig.SPINE] -= cx * amount * 0.35 * up
	out[Rig.ROOT_X] -= cx * amount * 0.5 * up
	out[Rig.HIPS] += cx * amount * 0.22 * up
	out[Rig.SQUASH] += sin(ang) * 0.04 * up


# --- the win gesture ---------------------------------------------------------------------------------------

func win_clip() -> Dictionary:
	return win(&"chain_win", C_WIN, 0.76, [W_HANG, W_FREE], {"on_start": _win_start, "on_end": _release,
		"events": [{"t": W_HANG, "fn": _win_thump}]})


func _win_start(p: Player) -> void:
	_flying = true
	_fly_id = p.act.id
	_fly_b = 0
	_t_shown = 0.0
	_touch = -1.0
	var v := (_ca.tip() if _ca.live else p.hand_world(true) + Vector2(0.0, REST_LEN)) - p.hand_world(true)
	v.x *= p.facing
	_win_r0 = v.length()
	_win_a0 = 90.0 + wrapf(rad_to_deg(v.angle()) - 90.0, -120.0, 240.0)


func open_clip() -> Dictionary:
	return open_move(&"chain_open", C_OPEN, 0.95, {"on_start": _win_start, "on_end": _release,
		"events": [{"t": 0.24, "fn": _open_whirl}, {"t": OP_CATCH, "fn": _open_catch}]})


func _open_whirl(_p: Player) -> void:
	Sfx.play(&"swing", 0.4, 0.7)


func _open_catch(_p: Player) -> void:
	Sfx.play(&"jump_land", 0.4, 1.15)


## Where the weight is at fraction `t` of the opening, screen space.
func _open_at(p: Player, t: float) -> Vector2:
	var h := p.j.hand(true)
	var q := Vector2.ZERO
	var side := OP_AT + Vector2(OP_R.x, 0.0)
	if t < 0.13:
		var u := smoothstep(0.0, 0.13, t)
		q = (h + Vector2.from_angle(deg_to_rad(_win_a0)) * _win_r0).lerp(Vector2(-30.0, -15.0), u)
	elif t < OP_UP:
		var u := (t - 0.13) / (OP_UP - 0.13)
		u *= 0.4 + 0.6 * u
		q = Vector2(-30.0, -15.0).bezier_interpolate(Vector2(34.0, 12.0), Vector2(78.0, -70.0), side, u)
	elif t < OP_DOWN:
		# away from him first: it goes round behind his head and comes back in front of the hat's brim
		var a := -TAU * (t - OP_UP) / (OP_DOWN - OP_UP)
		q = OP_AT + Vector2(cos(a) * OP_R.x, sin(a) * OP_R.y)
	else:
		var u := minf((t - OP_DOWN) / (OP_CATCH - OP_DOWN), 1.0)
		u *= 0.55 + 0.45 * u
		var hold := p.j.hand(false) + Vector2(4.0, -5.0)
		q = side.lerp(Vector2(74.0, -84.0), u).lerp(Vector2(74.0, -84.0).lerp(hold, u), u)
	return p.position + Vector2(q.x * float(p.facing), q.y - p.z)


func _win_thump(_p: Player) -> void:
	Sfx.play(&"jump_land", 0.35, 1.3)


## Where the weight is at fraction `t` of the gesture, screen space. Angles round the hand: 0 ahead of him,
## 90 down, 180 behind him, 270 up.
func _win_at(p: Player, t: float) -> Vector2:
	var h := p.j.hand(true)
	var q := W_BACK
	if t < W_HANG:
		var r := lerpf(_win_r0, W_R, smoothstep(0.0, 0.14, t))
		var a := lerpf(_win_a0, 132.0, _ease(4, t / 0.09))
		if t > 0.09:
			a = lerpf(132.0, -398.0, _ease(6, minf((t - 0.09) / (W_OVER - 0.09), 1.0)))
		var v := Vector2.from_angle(deg_to_rad(a)) * r
		if v.x < 0.0 and t > 0.09:
			v.x *= 0.6                    # on his side the turn is seen narrower: it never comes before his face
		q = h + v
		if t > W_OVER:
			var u := (t - W_OVER) / (W_HANG - W_OVER)
			q = q.lerp(Vector2(4.0, -138.0), u).lerp(Vector2(-22.0, -122.0).lerp(W_BACK, u), u)
	elif t > W_FREE:
		var u := (t - W_FREE) / (1.0 - W_FREE)
		u *= lerpf(0.55, 1.0, u)
		var end := Vector2(h.x + 3.0, minf(h.y + REST_LEN, -10.0))
		q = W_BACK.lerp(Vector2(-13.0, 2.0), u).lerp(Vector2(-13.0, 2.0).lerp(end, u), u)
	else:
		# it knocks against him twice and is still
		q.x -= 7.0 * absf(sin((t - W_HANG) * 26.0)) * exp(-(t - W_HANG) * 13.0)
	return p.position + Vector2(q.x * float(p.facing), q.y - p.z)


## While it hangs at his back the chain runs from the fist over the shoulder and down.
func _win_drape(p: Player, t: float) -> void:
	var k := smoothstep(W_OVER + 0.03, W_HANG, t) * (1.0 - smoothstep(W_FREE, W_FREE + 0.07, t))
	if k <= 0.0 or _ca.lcount < 2:
		return
	var h := p.j.hand(true)
	var top := p.j.p[Rig.J_SH] + Vector2(-5.0, -6.0)
	var w := _ca.tip_at
	var l0 := h.distance_to(top)
	var l1 := top.distance_to(w)
	var n := _ca.lcount
	for i in n:
		var s := (l0 + l1) * (float(i) + 1.0) / float(n + 1)       # from the weight up
		var at := w.lerp(top, s / l1) if s < l1 else top.lerp(h, (s - l1) / l0)
		var way := (w - top if s < l1 else top - h).normalized()
		_ca.lk[i] = _ca.lk[i].lerp(at, k)
		_ca.ld[i] = _ca.ld[i].lerp(way, k).normalized()
	_ca.tip_dir = _ca.tip_dir.lerp((w - top).normalized(), k)


# --- hits --------------------------------------------------------------------------------------------------

## Everything in the arc `mid` ± `half` (radians, screen angles) out to the chain's reach. The near
## ones take `mult`, the ones at the TIP take the bonus and the heavier class. Returns the count.
func _strike_arc(p: Player, reach: float, mid: float, half: float, mult: float, tag: StringName, feel_in: StringName, feel_tip: StringName,
		knock: float, turn: float) -> int:
	_hit_a.clear()
	_hit_b.clear()
	var c := p.position
	for e: Enemy in p.world.enemies_in_circle(c, reach):
		var v := e.position - c
		var d := v.length()
		if half < PI - 0.01 and d > 1.0:
			var off := absf(angle_difference(mid, v.angle()))
			if off > half + asin(clampf(e.radius / d, 0.0, 1.0)):
				continue
		if d + e.radius * 0.5 >= reach * TIP_FROM:
			_hit_b.append(e)
		else:
			_hit_a.append(e)
	# bodies are carried along the swing: the blow comes from the side the chain came from
	var org := c - Vector2(cos(mid + turn * PI * 0.5), sin(mid + turn * PI * 0.5)) * 70.0
	var n := 0
	if not _hit_a.is_empty():
		var h := Hit.make(&"basic", mult, feel_in).with_tag(tag).with_origin(org).with_knock(knock * 0.5)
		h.swing_id = _swing
		n += p.world.strike_list(_hit_a, h)
	if not _hit_b.is_empty():
		var ht := Hit.make(&"basic", mult * _tip_mult(), feel_tip).with_tag(tag).with_origin(org).with_knock(knock).with_accent(Pal.CHAIN)
		ht.swing_id = _swing
		Tally.made(ht, Tally.OWN, TIP_MULT)
		Tally.made(ht, &"trait:chain:heavy", _tip_mult() / TIP_MULT)
		n += p.world.strike_list(_hit_b, ht)
		if has_trait(&"bind"):
			_bind(p)
	return n


## The frame a blow lands on is the frame the eye keeps — the world stops on it. So that frame
## shows the weight ON the victim: of the stretch of arc flown in this step, the point nearest to
## him, not wherever the arc has got to by the end of the step (a quarter turn further on).
func _land(p: Player, n: int) -> void:
	if n <= 0 or not _flying:
		return
	var e: Enemy = null
	var aimed := p.aim_target
	if is_instance_valid(aimed) and (_hit_b.has(aimed) or _hit_a.has(aimed)):
		e = aimed
	elif not _hit_b.is_empty():
		e = _hit_b[0]
	elif not _hit_a.is_empty():
		e = _hit_a[0]
	if not is_instance_valid(e):
		return
	var t1 := p.act_frac()
	var t0 := minf(_t_shown, t1)
	var want := (e.position - p.position).angle()
	var best := t1
	var best_d := 9.0
	for k in 9:
		var tk := lerpf(t0, t1, float(k) / 8.0)
		var d := absf(angle_difference(_aim_a + deg_to_rad(_path(tk).x) * _hs, want))
		if d < best_d - 0.0001:
			best_d = d
			best = tk
	_touch = best


func _hit_sweep(p: Player) -> void:
	_swing = p.begin_swing(&"chain_sweep")
	var reach := R_BASIC * _span(p)
	_land(p, _strike_arc(p, reach, _aim_a, deg_to_rad(115.0), B_MULT[0], &"chain_sweep", &"light", &"medium", 40.0, _hs))
	if awakened:
		_strike_arc(p, reach * 0.94, _aim_a + PI, deg_to_rad(76.0), AW_BACK, &"chain_sweep_b", &"light", &"medium", 30.0, _hs)


func _hit_back(p: Player) -> void:
	_swing = p.begin_swing(&"chain_back")
	var reach := R_BASIC * _span(p)
	_land(p, _strike_arc(p, reach, _aim_a, deg_to_rad(115.0), B_MULT[1], &"chain_back", &"light", &"medium", 40.0, -_hs))
	if awakened:
		_strike_arc(p, reach * 0.94, _aim_a + PI, deg_to_rad(72.0), AW_BACK, &"chain_back_b", &"light", &"medium", 30.0, -_hs)


func _hit_whirl_a(p: Player) -> void:
	_swing = p.begin_swing(&"chain_whirl")
	var reach := R_BASIC * _span(p)
	if awakened:
		_land(p, _strike_arc(p, reach, _aim_a, PI, AW_WHIRL, &"chain_whirl", &"light", &"medium", 46.0, -_hs))
	else:
		_land(p, _strike_arc(p, reach, _aim_a, PI * 0.5, B_MULT[2], &"chain_whirl", &"light", &"medium", 46.0, -_hs))
	if has_trait(&"gather"):
		_gather(p, reach)


func _hit_whirl_b(p: Player) -> void:
	var reach := R_BASIC * _span(p)
	if awakened:
		_land(p, _strike_arc(p, reach, _aim_a + PI, PI, AW_WHIRL, &"chain_whirl_b", &"light", &"medium", 46.0, -_hs))
	else:
		_land(p, _strike_arc(p, reach, _aim_a + PI, PI * 0.5, B_MULT[2], &"chain_whirl", &"light", &"medium", 46.0, -_hs))
	if has_trait(&"gather"):
		_gather(p, reach)


func _hit_slam(p: Player) -> void:
	_swing = p.begin_swing(&"chain_slam")
	var reach := R_BASIC * _span(p)
	_slam_at = p.position + Vector2(cos(_aim_a), sin(_aim_a)) * (_slam_d * reach)
	var r := R_SLAM * sqrt(p.area())
	_fx_slam(_slam_at, r, false)
	var h := Hit.make(&"basic", B_MULT[3], &"heavy").with_tag(&"chain_slam").with_origin(_slam_at - Vector2(cos(_aim_a), sin(_aim_a)) * 30.0)
	h.with_knock(TR_HAUL_KNOCK if has_trait(&"haul") else 78.0, 24.0).with_accent(Pal.CHAIN)
	h.swing_id = _swing
	p.world.strike_circle(_slam_at, r, h)


func _hit_slam2(p: Player) -> void:
	var reach := R_BASIC * _span(p)
	var ang := _aim_a + deg_to_rad(26.0) * _hs
	var at := p.position + Vector2(cos(ang), sin(ang)) * (minf(_slam_d + 0.08, 1.0) * reach)
	var r := R_SLAM * sqrt(p.area())
	_fx_slam(at, r, false)
	var h := Hit.make(&"basic", AW_SLAM2, &"medium").with_tag(&"chain_slam_b").with_origin(at - Vector2(cos(ang), sin(ang)) * 30.0)
	h.with_knock(TR_HAUL_KNOCK if has_trait(&"haul") else 60.0, 20.0).with_accent(Pal.CHAIN)
	h.swing_id = _swing
	p.world.strike_circle(at, r, h)


## 추 당겨 오기: the weight is torn off the ground and hauled home; what lies on its way is struck once
## more and comes along a little. The way is the line from the spot it landed on to where he is NOW.
func _hit_haul(p: Player) -> void:
	var to := p.position
	Sfx.play(&"swing_heavy", 0.7, 1.15)
	_fx_haul(p, _slam_at)
	var list := p.world.enemies_in_capsule(_slam_at, to, TR_HAUL_R * sqrt(p.area()))
	if list.is_empty():
		return
	var h := Hit.make(&"basic", TR_HAUL, &"medium").with_tag(&"chain_haul").with_origin(_slam_at).with_knock(0.0).with_accent(Pal.CHAIN)
	h.swing_id = _swing
	p.world.strike_list(list, h)
	for e in list:
		_drag(e, to, TR_HAUL_PULL, SK_KEEP)


## Drag one body `px` toward `to`, never closer to it than `keep`. Elites half, bosses and armoured not at all.
func _drag(e: Enemy, to: Vector2, px: float, keep: float) -> void:
	if not is_instance_valid(e) or e.dead or e.leads() or e.armored():
		return
	var v := to - e.position
	var d := v.length()
	if d <= keep + 4.0:
		return
	e.knockback(v / d, minf(px, d - keep) * (0.5 if e.is_elite else 1.0))
	_fx_pull(e, v / d)


## 끌어모으기: the bodies the whirl has just struck come together beside the one it is aimed at (where the
## slam that follows will land). Nobody is dragged across the hero. Awakened, the whirl passes everybody
## twice: half the way each time.
func _gather(p: Player, reach: float) -> void:
	var px := TR_GATHER * (0.5 if awakened else 1.0)
	var at := p.position + Vector2(cos(_aim_a), sin(_aim_a)) * (reach * 0.8)
	var mid: Enemy = p.aim_target if is_instance_valid(p.aim_target) and not p.aim_target.dead else null
	if mid != null:
		at = mid.position
	for list: Array[Enemy] in [_hit_a, _hit_b]:
		for e in list:
			if not is_instance_valid(e) or e == mid:
				continue
			if Mx.seg_dist(p.position, e.position, e.position.move_toward(at, px)) < SK_KEEP * 0.75:
				continue
			_drag(e, at, px, TR_GATHER_GAP + e.radius + (mid.radius if mid != null else 0.0))


## 발 묶기: the ones the TIP has just struck walk slower for a while, a turn of chain round their feet.
func _bind(p: Player) -> void:
	for e in _hit_b:
		if not is_instance_valid(e) or e.dead:
			continue
		e.add_slow(1.0 - (TR_BIND_BOSS if e.leads() else TR_BIND), TR_BIND_T)
		e.set_meta(BIND, G.t + TR_BIND_T)
	if not is_instance_valid(_bind_node):
		_bind_node = Bound.new()
		p.world.add_extra(_bind_node)


# --- 쇠사슬 폭풍 ---------------------------------------------------------------------------------------------

func skill(_p: Player) -> Dictionary:
	var ev: Array = [{"t": 0.0, "fn": _storm_cast}, {"t": 0.59, "fn": _snd_whirl}, {"t": SK_T_SLAM, "fn": _storm_slam}]
	if has_trait(&"pile"):
		for i in SK_TICKS.size():
			ev.append({"t": SK_TICKS[i], "fn": _pile_tick})
	for t in SK_TICKS:
		ev.append({"t": t, "fn": _storm_tick})
	if awakened:
		ev.append({"t": SK_T_SLAM + 0.075, "fn": _storm_slam2})
	var strikes := SK_TICKS + [SK_T_SLAM]
	if awakened:
		strikes.append(SK_T_SLAM + 0.075)
	return {
		"id": &"chain_storm", "kind": &"skill", "strikes": strikes, "dur": SK_DUR, "aspd": false, "pose_fn": _pose_storm,
		"move": TR_ROAM_MOVE if has_trait(&"roam") else SK_MOVE,
		"aim_pose": 0.0, "aim_range": R_STORM * 1.4 * (TR_LONG if has_trait(&"long") else 1.0), "strike_t": 0.6, "cancel": 0.8, "dash_cancel": false, "blend": 0.05,
		"armor": [0.0, 0.7], "on_start": _start_storm, "on_end": _release, "events": ev,
	}


func _start_storm(p: Player) -> void:
	_slam_d = 0.46
	_pile.clear()
	_begin(p, P_STORM, _storm_reach(p), 0.6, 0.02, 1)
	_raise0 = 0.03
	_raise1 = 0.60
	_raise_fall = 0.045


func _storm_reach(p: Player) -> float:
	return R_STORM * _span(p) * (1.12 if awakened else 1.0)


func _storm_cast(p: Player) -> void:
	Feel.cast(p)
	Sfx.play(&"swing_heavy", 0.9, 0.8)


## The whirl drags them in: everything the weight has passed so far is hit and pulled.
func _storm_tick(p: Player) -> void:
	var f := p.act_frac()
	var r := _path(f).y * _reach + 18.0
	var list := p.world.enemies_in_circle(p.position, r)
	Sfx.play(&"swing", 0.7, 1.0 + f)
	if list.is_empty():
		return
	var h := Hit.make(&"skill", SK_TICK_MULT * (AW_TICK if awakened else 1.0), &"light").with_tag(&"chain_storm_tick").with_knock(0.0).with_accent(Pal.CHAIN)
	Tally.made(h, Tally.AWAKEN, h.mult / SK_TICK_MULT)
	h.cast_id = p.cast_id
	h.origin = p.position
	p.world.strike_list(list, h)
	for e in list:
		_drag(e, p.position, SK_PULL, SK_KEEP)


## 모아 찍기: whoever the whirling chain has passed over so far counts for the slam, once each.
func _pile_tick(p: Player) -> void:
	for e: Enemy in p.world.enemies_in_circle(p.position, _path(p.act_frac()).y * _reach + 18.0):
		if e.targetable:
			_pile[e.get_instance_id()] = true


## ... and what that slam is worth (1 without the augment).
func _pile_mult() -> float:
	return 1.0 + minf(TR_PILE * float(_pile.size()), TR_PILE_MAX) if has_trait(&"pile") else 1.0


func _storm_slam(p: Player) -> void:
	if has_trait(&"roam") and p.acting():
		p.act["move"] = SK_MOVE          # the run ends where the weight comes down (skill() made this table)
		p.act["legs"] = false
	var r := _storm_reach(p)
	var dirv := Vector2(cos(_aim_a), sin(_aim_a))
	var at := p.position + dirv * (_slam_d * _reach)
	_fx_storm_slam(p, at, r)
	var h := Hit.make(&"skill", SK_SLAM_MULT * _pile_mult(), &"blast").with_tag(&"chain_storm").with_knock(150.0, 96.0).with_accent(Pal.CHAIN)
	Tally.made(h, &"trait:chain:pile", _pile_mult())
	h.cast_id = p.cast_id
	h.origin = p.position
	p.world.strike_circle(p.position, r, h)


func _storm_slam2(p: Player) -> void:
	var r := _storm_reach(p)
	var ang := _aim_a + PI
	var at := p.position + Vector2(cos(ang), sin(ang)) * (_slam_d * _reach)
	_fx_slam(at, R_SLAM * 1.5 * sqrt(p.area()), true)
	var h := Hit.make(&"skill", AW_STORM2 * _pile_mult(), &"skill").with_tag(&"chain_storm_b").with_knock(60.0, 40.0).with_accent(Pal.CHAIN)
	Tally.made(h, &"trait:chain:pile", _pile_mult())
	h.cast_id = p.cast_id
	h.origin = p.position
	p.world.strike_circle(p.position, r, h)


# --- awakening -----------------------------------------------------------------------------------------------

func awaken(p: Player) -> void:
	if awakened:
		return
	awakened = true
	gain(p, awake_gain, awake_heal)
	_cine = false
	p.cd_skill.reset()


func awaken_cinematic(p: Player) -> float:
	p.start_action({
		"id": &"chain_awaken", "kind": &"other", "dur": CINE_DUR, "aspd": false, "pose_fn": _pose_cine, "move": 0.0,
		"aim": "keep", "aim_pose": 0.0, "iframes": [0.0, 1.0], "cancel": 2.0, "dash_cancel": false, "blend": 0.05,
		"on_start": _cine_start, "on_end": _cine_end,
		"events": [{"t": CINE_T_SLAM, "fn": _cine_slam}, {"t": CINE_T_SLAM + 0.02, "fn": _cine_title}],
	})
	return CINE_DUR


func _cine_start(p: Player) -> void:
	p.aim = Vector2(p.facing, 0.0)
	p.vel = Vector2.ZERO
	_slam_d = 0.62
	_cine = true                     # the second weight comes out now (the stats come in awaken())
	_begin(p, P_CINE, R_BASIC * 1.1, 0.0, 0.02, 1)
	_fly_b = 1
	_raise0 = 0.08
	_raise1 = 0.575
	_raise_fall = 0.045
	Sfx.play(&"awaken_charge", 1.0)
	_fx_cine_begin(p)


func _cine_slam(p: Player) -> void:
	Sfx.play(&"awaken_burst", 1.0)
	Sfx.play(&"boss_slam", 0.8, 1.1)
	G.haptic(3)
	G.world.add_hitstop(0.10, true)
	var dirv := Vector2(cos(_aim_a), sin(_aim_a))
	_fx_cine_slam(p, p.position + dirv * (_slam_d * _reach), p.position - dirv * (_slam_d * _reach))
	var list: Array[Enemy] = []
	for e: Enemy in G.world.enemies:
		if not e.dead and e.targetable and G.world.on_screen(e.position):
			list.append(e)
	if not list.is_empty():
		var h := Hit.make(&"proc", 3.0, &"skill").with_tag(&"chain_awaken").with_knock(300.0).with_stun(1.0).with_accent(Pal.CHAIN)
		h.origin = p.position
		G.world.strike_list(list, h)


func _cine_title(p: Player) -> void:
	# without the awakening screen (bot / headless) the job floats the name itself
	if G.ui == null or not G.ui_rounds or not G.ui.has_method("open_awaken"):
		_fx_cine_title(p)


func _cine_end(_p: Player, _interrupted: bool) -> void:
	_flying = false
	_fly_b = 0


# --- job-only augments (전용 증강) ----------------------------------------------------------------------------------

func traits() -> Array[Dictionary]:
	return [
		{
			"id": &"brace", "name": "회전 방어", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "폭풍을 돌리는 동안 받는 피해 -%s" % pct(TR_BRACE),
			"detail": "쇠사슬 폭풍을 쓴 순간부터 약 %s 동안이다. 웅덩이에서 받는 피해도 줄어든다." % [sec(snappedf(SK_T_SLAM * SK_DUR, 0.1))],
		},
		{
			"id": &"long", "name": "긴 사슬", "group": "유", "build": "평타", "rarity": Rarity.EPIC,
			"desc": "평타와 폭풍이 %s 더 멀리 닿는다" % [pct(TR_LONG - 1.0)],
			"detail": "첫째부터 셋째 평타와 폭풍은 더 넓게 쓸고, 넷째는 더 먼 곳을 찍는다. 사슬 끝 자리와 평타를 시작하는 거리도 %s 멀어진다." % [pct(TR_LONG - 1.0)],
		},
		{
			"id": &"heavy", "name": "무거운 추", "group": "공", "build": "평타", "rarity": Rarity.EPIC,
			"desc": "사슬 끝에 맞으면 피해 %s배 (원래 %s배)" % [num(TR_HEAVY), num(TIP_MULT)],
			"detail": "사슬이 닿는 거리의 바깥쪽 3분의 1쯤이 사슬 끝이다.",
		},
		{
			"id": &"bind", "name": "발 묶기", "group": "방", "build": "생존", "rarity": Rarity.RARE,
			"desc": "사슬 끝에 맞은 적이 %s 느려진다" % pct(TR_BIND),
			"detail": "사슬의 바깥쪽 3분의 1쯤이 사슬 끝이다. %s 동안 느려지고, 정예도 %s다. 또 맞으면 %s를 새로 센다." % [sec(TR_BIND_T), pct(TR_BIND), sec(TR_BIND_T)],
		},
		{
			"id": &"gather", "name": "끌어모으기", "group": "유", "build": "평타", "rarity": Rarity.RARE,
			"desc": "회전 평타가 적을 한곳으로 모은다",
			"detail": "세 번째 평타에 맞은 적이 노리는 적 곁으로 화면 폭의 1/7쯤 끌려온다.",
		},
		{
			"id": &"haul", "name": "추 당겨 오기", "group": "공", "build": "평타", "rarity": Rarity.RARE,
			"desc": "내려찍은 추를 당겨 오며 또 때린다",
			"detail": "추가 돌아오는 길 위의 적에게 공격력 %s 피해를 주고 화면 폭의 1/15쯤 끌어온다." % pct(TR_HAUL),
		},
		{
			"id": &"pile", "name": "모아 찍기", "group": "공", "build": "스킬", "rarity": Rarity.EPIC,
			"desc": "폭풍에 휘말린 적마다 내려찍기 +%s" % pct(TR_PILE),
			"detail": "내려찍기 전에 쓰러진 적도 센다. 각성 뒤 두 번째 내려찍기에도 붙는다.",
		},
		{
			"id": &"roam", "name": "돌면서 달리기", "group": "유", "build": "기동", "rarity": Rarity.RARE,
			"desc": "폭풍을 돌리면서도 그대로 달린다",
			"detail": "내려찍을 때까지 약 %s 동안이다. 원래는 그동안 걸음이 %s로 느려진다." % [sec(snappedf(SK_T_SLAM * SK_DUR, 0.1)), pct(SK_MOVE)],
		},
	]


func on_trait(p: Player, trait_id: StringName) -> void:
	match trait_id:
		&"long":
			engage_range *= TR_LONG         # he starts to swing from as far as he now reaches
			aim_range *= TR_LONG
		&"brace":
			p.on(&"pre_hurt", func(h: Hit) -> void:
				if p.acting() and p.act.get("id", &"") == &"chain_storm" and p.act_frac() < SK_T_SLAM:
					h.amount *= 1.0 - TR_BRACE, &"trait")


# --- legacies (taken as a sub job) -----------------------------------------------------------------------------

func legacies() -> Array[Dictionary]:
	return [
		{
			"id": &"wonsim", "kind": "trait", "name": "원심력", "desc": "연속 타격마다 피해 +%s. 최대 +%s." % [pct(LEG_MOM_STEP), pct(LEG_MOM_STEP * LEG_MOM_MAX)],
			"detail": "적을 하나 칠 때마다 쌓이고, 여럿을 치면 그 수만큼 쌓인다. 평타, 스킬, 유산 스킬, 달리며 베기를 센다. 맞아도 줄지 않는다.",
			"apply": func(p: Player) -> void: _legacy(p, &"wonsim"),
		},
		{
			"id": &"sweep", "kind": "basic", "name": "사슬 휩쓸기", "desc": "평타 4번마다 사슬이 주변을 쓴다. %s." % pct(LEG_SWEEP_MULT),
			"detail": "빗나간 평타도 세고, 스테이지가 바뀌어도 이어 센다. 화면 폭의 1/5쯤 안의 적이 맞고, 바깥쪽 3분의 1쯤에서 맞으면 피해가 %s배다." % num(TIP_MULT),
			"apply": func(p: Player) -> void: _legacy(p, &"sweep"),
		},
		{
			"id": &"storm", "kind": "skill", "name": "쇠사슬 폭풍", "desc": "끌어모아 내려찍기 %s + 띄우기. 쿨타임 %s." % [pct(LEG_STORM_MULT), sec(LEG_STORM_CD)],
			"detail": "화면 폭의 1/3쯤 안의 적을 끌어오며 25%%씩 세 번, 끝에 내려찍어 %s를 준다." % pct(LEG_STORM_MULT),
			"apply": func(p: Player) -> void: _legacy(p, &"storm"),
		},
	]


## Every chain legacy of a run lives on ONE instance (kept in p.vars): it owns the hooks and the
## chain at the belt. The sub-job instance the player holds only forwards its drawing to it.
func _legacy(p: Player, which: StringName) -> void:
	var host: Object = p.vars.get(&"chain_legacy", null)
	if host == null or not is_instance_valid(host):
		host = self
		p.vars[&"chain_legacy"] = self
	host.call(&"_legacy_on", p, which)


func _legacy_on(p: Player, which: StringName) -> void:
	_acc_mode = true
	_now.acc = true
	match which:
		&"wonsim":
			_leg_trait = true
			_leg_stack = 0
			p.off_owner(&"legacy_chain_trait")
			p.on(&"pre_hit", _leg_pre_hit, &"legacy_chain_trait")
			p.keep_vars(&"chain_trait", self, [&"_leg_stack"], [&"_leg_last"])
		&"sweep":
			_leg_sweep = true
			_leg_n = 0
			p.off_owner(&"legacy_chain_sweep")
			p.on(&"basic_swing", _leg_on_swing, &"legacy_chain_sweep")
			p.keep_vars(&"chain_sweep", self, [&"_leg_n"])
		&"storm":
			p.set_sub_skill("폭풍", LEG_STORM_CD, _leg_storm_cast, &"sub_storm")


## 원심력 as a legacy: every direct hit winds the momentum up a notch; it runs down when he stops hitting.
func _leg_pre_hit(h: Hit, _e: Enemy) -> void:
	if not h.is_direct() or h.mult == 0.0:
		return                       # (mult 0: the repeat of a hit that already had the bonus, see Perks._boost)
	if G.t - _leg_last > LEG_MOM_KEEP:
		_leg_stack = 0
	var k := 1.0 + LEG_MOM_STEP * float(_leg_stack)
	h.mult *= k
	h.flat *= k
	Tally.more(h, &"legacy:chain:wonsim", k)
	if _leg_stack >= LEG_MOM_MAX and h.accent.a <= 0.0:
		h.accent = Pal.CHAIN
	if _leg_stack == LEG_MOM_MAX - 1:
		_fx_leg_full()
	_leg_stack = mini(_leg_stack + 1, LEG_MOM_MAX)
	_leg_last = G.t


func _leg_on_swing(_swing_id: int, _tag: StringName) -> void:
	var p := G.player
	if p == null or p.dead:
		return
	_leg_n = mini(_leg_n + 1, 4)
	if _leg_n < 4 or G.t - _acc_t0 < _acc_dur:      # (it goes with the next one while the last chain still flies)
		return
	_leg_n = 0
	_acc_fly(p, P_LEG_SWEEP, LEG_SWEEP_R * p.area(), 0.32)
	Sfx.play(&"swing", 0.7, 0.8)
	p.world.defer(0.14, func() -> void:
		if not is_instance_valid(p) or p.dead:
			return
		_leg_strike(p, LEG_SWEEP_R * p.area(), LEG_SWEEP_MULT))


## The belt chain flies `rows` by itself for `dur` seconds (no action of the hero is used).
func _acc_fly(p: Player, rows: PackedFloat32Array, reach: float, dur: float) -> void:
	_begin(p, rows, reach, 0.0, 0.0, 0)
	_fly_id = &""
	_acc_t0 = G.t
	_acc_dur = dur


func _leg_strike(p: Player, reach: float, mult: float) -> void:
	_hit_a.clear()
	_hit_b.clear()
	for e: Enemy in p.world.enemies_in_circle(p.position, reach):
		if p.position.distance_to(e.position) + e.radius * 0.5 >= reach * TIP_FROM:
			_hit_b.append(e)
		else:
			_hit_a.append(e)
	_fx_leg_sweep(p, reach)
	if not _hit_a.is_empty():
		p.world.strike_list(_hit_a, Hit.make(&"proc", mult, &"proc").with_tag(&"chain_leg_sweep").with_origin(p.position).with_knock(24.0))
	if not _hit_b.is_empty():
		p.world.strike_list(_hit_b, Hit.make(&"proc", mult * TIP_MULT, &"proc").with_tag(&"chain_leg_sweep").with_origin(p.position).with_knock(44.0).with_accent(Pal.CHAIN))


func _leg_storm_cast(p: Player) -> Dictionary:
	if p.world.nearest_enemy(p.position, LEG_STORM_R * p.area() + 60.0) == null:
		Sfx.play(&"ui_deny", 0.7)
		return {}
	var base: PackedFloat32Array = p.job.stance if p.job != null else Rig.STANCE
	if _leg_clip.is_empty() or _leg_clip_base != base:
		_leg_clip_base = base
		_leg_clip = Rig.clip(base, [
			{"t": 0.0, "p": {"squash": -0.12, "torso": -6, "spine": -4}},
			{"t": 0.5, "p": {"squash": 0.06, "torso": -10, "spine": -8}, "e": "out_back"},
			{"t": 0.60, "p": {"squash": 0.10, "torso": -20, "spine": -14, "rootY": -3}, "e": "out_quad"},
			{"t": 0.66, "p": {"squash": -0.16, "torso": 30, "spine": 16, "rootY": 3}, "e": "in_quad"},
			{"t": 0.84, "p": {"squash": -0.06, "torso": 22, "spine": 10}, "e": "out_back"},
			{"t": 1.0, "p": {}, "e": "in_out_quad"},
		])
	return {
		"id": &"chain_sub_storm", "kind": &"sub", "strikes": [0.2, 0.34, 0.48, 0.66], "dur": LEG_STORM_DUR, "aspd": false, "clip": _leg_clip, "move": 0.5,
		"aim": "keep", "aim_pose": 0.0, "cancel": 0.9, "on_start": _leg_storm_start,
		"events": [{"t": 0.2, "fn": _leg_storm_tick}, {"t": 0.34, "fn": _leg_storm_tick}, {"t": 0.48, "fn": _leg_storm_tick}, {"t": 0.66, "fn": _leg_storm_slam}],
	}


func _leg_storm_start(p: Player) -> void:
	_slam_d = 0.5
	_acc_fly(p, P_LEG_STORM, LEG_STORM_R * p.area(), LEG_STORM_DUR)
	Sfx.play(&"swing_heavy", 0.9, 0.85)


func _leg_storm_tick(p: Player) -> void:
	var r := _path(p.act_frac()).y * _reach + 18.0
	var list := p.world.enemies_in_circle(p.position, r)
	Sfx.play(&"swing", 0.7, 1.1)
	if list.is_empty():
		return
	var h := Hit.make(&"sub", 0.25, &"light").with_tag(&"chain_sub_tick").with_knock(0.0).with_accent(Pal.CHAIN)
	h.cast_id = p.cast_id
	h.origin = p.position
	p.world.strike_list(list, h)
	for e in list:
		if not is_instance_valid(e) or e.dead or e.leads() or e.armored():
			continue
		var v := p.position - e.position
		var d := v.length()
		if d > SK_KEEP + 4.0:
			e.knockback(v / d, minf(SK_PULL, d - SK_KEEP) * (0.5 if e.big() else 1.0))
			_fx_pull(e, v / d)


func _leg_storm_slam(p: Player) -> void:
	var r := LEG_STORM_R * p.area()
	_fx_storm_slam(p, p.position + Vector2(cos(_aim_a), sin(_aim_a)) * (_slam_d * _reach), r)
	var h := Hit.make(&"sub", LEG_STORM_MULT, &"blast").with_tag(&"chain_sub_storm").with_knock(130.0, 80.0).with_accent(Pal.CHAIN)
	h.cast_id = p.cast_id
	h.origin = p.position
	p.world.strike_circle(p.position, r, h)


# --- sounds --------------------------------------------------------------------------------------------------

func _snd_swing(p: Player) -> void:
	Sfx.play(&"swing", 0.85, 0.78 + 0.06 * float(p.combo_step % 2))


func _snd_whirl(_p: Player) -> void:
	Sfx.play(&"swing_heavy", 0.9, 0.9)


## The back swing tears the weight off the ground it lay on.
func _ev_rip(p: Player) -> void:
	_snd_swing(p)
	if _flying and _ca.live:
		_fx_ground(_ca.tip(), 3)


## Spent, the weight comes down behind him.
func _ev_drop(_p: Player) -> void:
	if _flying and _ca.live:
		_fx_ground(_ca.tip(), 2)


# --- the chain, once per shown frame ---------------------------------------------------------------------------

## Second chain: where its weight is at fraction `t`.
func _tip_b(p: Player, t: float) -> Vector2:
	if _fly_b == 2:
		return _tip_at(p, maxf(t - 0.09, 0.0), 26.0, 1.0)
	return _tip_at(p, t, 180.0, 0.94)


## Step both chains up to the world clock and lay their links out for drawing. Runs from the hero's
## own draw (after his pose is solved), so the fist and the first link are always the same frame.
func _sync(p: Player, fig: Rig.Joints, anchor_a: Vector2, anchor_b: Vector2, face: float) -> void:
	var now := G.t
	var dt := now - _t_seen
	if _t_seen < 0.0 or dt < 0.0 or dt > 0.3:
		dt = 0.0
		_ca.live = false
		_cb.live = false
		_drive = 0.0
		_drive_b = 0.0
	_t_seen = now
	var t := 0.0
	var fly := _flying
	if _acc_mode:
		t = (now - _acc_t0) / maxf(_acc_dur, 0.01)
		fly = fly and t < 1.0 and not p.dead
		if not fly:
			_flying = false
	else:
		fly = fly and p.acting() and not p.dead and p.act.get("id", &"") == _fly_id
		# a held frame shows what the last moving frame showed; the frame a blow landed shows the contact
		t = _t_shown
		if dt > 0.0:
			t = p.act_frac()
			if _touch >= 0.0:
				t = clampf(_touch, minf(_t_shown, t), t)
		_t_shown = t
	_touch = -1.0
	var won := fly and not _acc_mode and _fly_id == &"chain_win"
	var opens := fly and not _acc_mode and _fly_id == &"chain_open"
	if opens and t >= OP_DROP:
		opens = false                 # he opened the hand: it falls by itself
		fly = false
	var floor_y := p.position.y - 1.0
	var twin := _twin() and not _acc_mode
	_weight_shown = move_toward(_weight_shown, _weight_k(p), dt * 3.0) if dt > 0.0 else _weight_shown
	var grown := WEIGHT * (_weight_shown - 1.0)
	_ca.head = HEAD_W + grown
	_cb.head = HEAD_W + grown if twin else HEAD_T
	var rest := REST_LEN + (TR_LONG_REST if has_trait(&"long") else 0.0) + grown
	if not _ca.live:
		_ca.lay(anchor_a, rest)
	if not _cb.live:
		_cb.lay(anchor_b, rest if twin else TAIL_LEN)
	if dt > 0.0:
		_drive = move_toward(_drive, 1.0 if fly else 0.0, dt / (0.05 if fly else 0.16))
		var goal := _ca.tip()
		# running, a little more chain is let out: the weight trails behind on the ground
		var want := rest + RUN_LEN * clampf(p.vel.length() / 180.0, 0.0, 1.0)
		if won:
			goal = _win_at(p, t)
			want = anchor_a.distance_to(goal) * 1.03 + 2.0 + 14.0 * smoothstep(W_OVER, W_HANG, t) * (1.0 - smoothstep(W_FREE, W_FREE + 0.1, t))
		elif opens:
			goal = _open_at(p, t)
			want = anchor_a.distance_to(goal) * 1.05 + 4.0
		elif fly:
			goal = _tip_at(p, t)
			want = _let_out(anchor_a, goal, _tip_at(p, minf(t + 0.05, 1.0)), _ca.goal, dt)
		_ca.advance(anchor_a, dt, goal, _drive, want, floor_y)
		var fly_b := fly and _fly_b > 0
		_drive_b = move_toward(_drive_b, 1.0 if fly_b else 0.0, dt / (0.07 if fly_b else 0.16))
		var goal_b := _cb.tip()
		var want_b := rest if twin else TAIL_LEN
		if fly_b:
			goal_b = _tip_b(p, t)
			want_b = _let_out(anchor_b, goal_b, _tip_b(p, minf(t + 0.05, 1.0)), _cb.goal, dt)
		_cb.advance(anchor_b, dt, goal_b, _drive_b, want_b, floor_y)
	if dt <= 0.0 and _ca.live and _cb.live:
		_ca.follow(anchor_a)        # a held frame: the fist may still move, the chain goes with it
		_cb.follow(anchor_b)
	_ca.layout(p.position, face, p.z)
	_cb.layout(p.position, face, p.z)
	if won:
		_win_drape(p, t)
	var s := _now
	s.twin = _twin() and not _acc_mode
	s.acc = _acc_mode
	s.wk = _weight_shown
	s.a_n = _ca.lcount
	for i in s.a_n:
		s.a_lk[i] = _ca.lk[i]
		s.a_ld[i] = _ca.ld[i]
	s.a_tip = _ca.tip_at
	s.a_dir = _ca.tip_dir
	s.a_k = _ca.fist_k
	s.b_k = _cb.fist_k
	s.b_n = _cb.lcount if not _acc_mode else 0
	for i in s.b_n:
		s.b_lk[i] = _cb.lk[i]
		s.b_ld[i] = _cb.ld[i]
	s.b_tip = _cb.tip_at
	s.b_dir = _cb.tip_dir
	# smears: the stretch of arc the weight flew in the last three frames, while it is fast enough
	s.a_sn = 0
	s.b_sn = 0
	s.a_blur = 0
	s.b_blur = 0
	s.a_mv = Vector2.ZERO
	s.b_mv = Vector2.ZERO
	if fly and _drive > 0.6 and not won and not opens:
		var wild := clampf(p.stats.get_stat(&"aspd") - 1.0, 0.0, 1.2)
		var span := (0.05 + 0.012 * wild) / maxf(p.act_dur if not _acc_mode else _acc_dur, 0.05)
		s.a_sw = _smear(p, t, span, 0.0, 1.0, s.a_sm, face)
		s.a_sn = SM_N if s.a_sw > 0.0 else 0
		s.a_sf = _sm_frame
		s.a_blur = int(float(s.a_n) * 0.5 * clampf(s.a_sw / 16.0, 0.0, 1.0)) if s.a_sn > 0 else 0
		if s.a_sn > 0:
			s.a_mv = _streak(s.a_sm, s.a_sw)
		if _fly_b > 0 and _drive_b > 0.6:
			var turn := 26.0 if _fly_b == 2 else 180.0
			var tb := maxf(t - 0.09, 0.0) if _fly_b == 2 else t
			s.b_sw = _smear(p, tb, span, turn, 1.0 if _fly_b == 2 else 0.94, s.b_sm, face)
			s.b_sn = SM_N if s.b_sw > 0.0 else 0
			s.b_sf = _sm_frame
			s.b_blur = int(float(s.b_n) * 0.5 * clampf(s.b_sw / 16.0, 0.0, 1.0)) if s.b_sn > 0 else 0
			if s.b_sn > 0:
				s.b_mv = _streak(s.b_sm, s.b_sw)
	if G.args.has("tool"):
		_keep(fig)


## How big the weight is: 무거운 추, and with 모아 찍기 it swells with every body the storm picks up.
func _weight_k(p: Player) -> float:
	var k := TR_HEAVY_K if has_trait(&"heavy") else 1.0
	if not _pile.is_empty() and p.acting() and p.act.get("id", &"") == &"chain_storm":
		k *= 1.0 + 0.14 * float(mini(_pile.size(), 5))
	return minf(k, 2.0)


## How much chain the fist lets out for a weight flying to `goal` (and to `ahead` a moment later):
## what the arc needs, and slack to bow and whip with while it is fast. A weight that has stopped
## (the slam on the ground) is pulled taut.
func _let_out(anchor: Vector2, goal: Vector2, ahead: Vector2, was: Vector2, dt: float) -> float:
	var k := clampf(goal.distance_to(was) / dt / 600.0, 0.0, 1.0)
	var d := anchor.distance_to(goal)
	var d2 := anchor.distance_to(ahead)
	if d2 > d:
		d = d2
	# held up over the fist a chain cannot stand: it is given more, and hangs from the weight in a hook
	var over := clampf((anchor.y - goal.y) / maxf(d, 1.0), 0.0, 1.0) * (1.0 - k)
	return d * (lerpf(1.085, 1.07, k) + 0.12 * over) + lerpf(4.0, 5.0, k)


## Fill `into` with the weight's last `span` of arc (figure space, oldest first) and return the
## smear's width at its head — 0 when the weight is not fast enough to smear.
func _smear(p: Player, t: float, span: float, turn: float, scale_r: float, into: PackedVector2Array, face: float) -> float:
	# a smear belongs to a STROKE (the eased rows that strike or whirl): never to a wind-up, and
	# after the stroke its tail thins out over two frames instead of hanging in the air
	var rows := _rows
	var i := 1
	var n := rows.size() / 5
	while i < n - 1 and t > rows[i * 5]:
		i += 1
	var from := rows[(i - 1) * 5]
	var fade := 1.0
	if not _is_stroke(int(rows[i * 5 + 3])):
		if i < 2 or not _is_stroke(int(rows[(i - 1) * 5 + 3])):
			return 0.0
		fade = 1.0 - (t - from) / (span * 0.7)
		if fade <= 0.0:
			return 0.0
		i -= 1
		from = rows[(i - 1) * 5]
	while i >= 2 and _is_stroke(int(rows[(i - 1) * 5 + 3])):
		i -= 1
		from = rows[(i - 1) * 5]
	var t0 := maxf(t - span, from)
	# fading, the tail is eaten up toward the head: what is left is a short comma behind the weight,
	# never a long thin wire hanging in the air
	t0 = lerpf(t0, t, 1.0 - fade)
	if t - t0 < 0.0005:
		return 0.0
	# never further round than a slash can be read (a longer one would be a ring). A slam is a
	# straight throw: its angle says nothing about how far round it went.
	if int(rows[i * 5 + 3]) != 5 or fade < 1.0:
		var a_head := _path(t).x
		for k in range(SM_N - 2, -1, -1):
			var tk := lerpf(t0, t, float(k) / float(SM_N - 1))
			if absf(a_head - _path(tk).x) > SMEAR_ARC:
				t0 = lerpf(t0, t, float(k + 1) / float(SM_N - 1))
				break
	# coarse pass, even in TIME: how far the weight flew, and when
	var run := 0.0
	var prev := Vector2.ZERO
	for k in SM_N:
		var tk := lerpf(t0, t, float(k) / float(SM_N - 1))
		var w := _tip_at(p, tk, turn, scale_r)
		if k > 0:
			run += w.distance_to(prev)
		prev = w
		_sm_t[k] = tk
		_sm_d[k] = run
	if run < SMEAR_MIN:
		return 0.0
	var wide := clampf(run * 0.085, 9.0, SMEAR_WIDE) * sqrt(p.area()) * (0.55 + 0.45 * fade) * (0.5 + 0.5 * _weight_shown)
	if wide < SMEAR_THIN:
		return 0.0                   # a smear is a shape: it is cut before it becomes a hairline
	_sm_frame = 2 if fade < 0.8 else int(G.t * 13.0) % 2
	# fine pass, even along the ARC (on a lash the time samples crowd at the tail and would leave the
	# fast end in corners). The outer edge keeps to the arc: every point moves in by half its width.
	var c := p.position + Vector2(0.0, -CEN_H * _path(t).z - p.z)
	var at := 1
	for k in SM_N:
		var u := float(k) / float(SM_N - 1)
		# the width grows evenly from point to point: crowding the points at the tail makes the
		# stroke swell quickly and stay full — a brush pressed down, not a wedge
		var far := run * pow(u, 1.7)
		while at < SM_N - 1 and _sm_d[at] < far:
			at += 1
		var seg := _sm_d[at] - _sm_d[at - 1]
		var w2 := _tip_at(p, lerpf(_sm_t[at - 1], _sm_t[at], (far - _sm_d[at - 1]) / seg if seg > 0.0001 else 0.0), turn, scale_r)
		w2 += (c - w2).normalized() * (wide * 0.5 * u)
		into[k] = Vector2((w2.x - p.position.x) * face, w2.y - p.position.y + p.z)
	return wide


## On the fastest frames the weight itself is a streak: this far back along the way it came.
static func _streak(sm: PackedVector2Array, wide: float) -> Vector2:
	var d := sm[SM_N - 1] - sm[SM_N - 3]
	var l := d.length()
	if l < 0.5 or wide < 13.0:
		return Vector2.ZERO
	return d * (minf((wide - 13.0) * 2.0, 24.0) / l)


static func _is_stroke(e: int) -> bool:
	return e == 2 or e == 3 or e == 5 or e == 6 or e == 8 or e == 9 or e == 11


func _keep(fig: Rig.Joints) -> void:
	if _ring.is_empty():
		for i in 420:
			_ring.append(Shot.new())
	var s := _ring[_ring_i]
	_ring_i = (_ring_i + 1) % _ring.size()
	_now.k0 = fig.p[Rig.J_HA_F]
	_now.k1 = fig.p[Rig.J_HEAD]
	_now.k2 = fig.p[Rig.J_FT_B]
	s.take(_now)


## The frame of chain that belongs to the figure `j`: the live one for the hero himself, a kept one
## for a motion-sheet snapshot, null for any other drawing (cards, previews).
func _shot_for(ci: CanvasItem, j: Rig.Joints) -> Shot:
	if _is_hero(ci, j):
		return _now
	if _ring.is_empty():
		return null
	var k0 := j.p[Rig.J_HA_F]
	var k1 := j.p[Rig.J_HEAD]
	var k2 := j.p[Rig.J_FT_B]
	for n in _ring.size():
		var s := _ring[(_ring_i - 1 - n + _ring.size() * 2) % _ring.size()]
		if s.k0 == k0 and s.k1 == k1 and s.k2 == k2:
			return s
	return null


# ======== LOOK ========

## The figure being drawn is the hero himself: his own joints, or (fallen) his death figure.
func _is_hero(ci: CanvasItem, j: Rig.Joints) -> bool:
	var p := G.player
	return p != null and ci == p and (p.dead or j == p.j)


## A point of the figure being drawn, in screen space (a fallen hero keeps the side he fell to).
static func _fig_world(p: Player, at: Vector2, face: float) -> Vector2:
	return p.position + Vector2(at.x * face, at.y - p.z)


func draw_back(ci: CanvasItem, j: Rig.Joints) -> void:
	if _is_hero(ci, j):
		var p := G.player
		var face := p.draw_face()
		_sync(p, j, _fig_world(p, j.hand(true), face), _fig_world(p, j.hand(false), face), face)
	var s := _shot_for(ci, j)
	if s == null:
		return
	_paint_chain(ci, s, true)


func draw_front(ci: CanvasItem, j: Rig.Joints) -> void:
	var s := _shot_for(ci, j)
	if s == null:
		# a card or a preview: the chain hangs from the fist, the tail from the off hand
		Links.draw_hanging(ci, j.hand(true), 3 if has_trait(&"long") else 2, 0.0, LW, Pal.DARK, Pal.LIGHT, WEIGHT * (TR_HEAVY_K if has_trait(&"heavy") else 1.0))
		Links.draw_hanging(ci, j.hand(false), 1, 0.0, LW, Pal.DARK, Pal.LIGHT, WEIGHT if awakened else 0.0)
	else:
		_paint_chain(ci, s, false)
		if not s.twin:
			_draw_coil(ci, j)
	_draw_hat(ci, j)


## 회전 방어: while the storm winds up a ring of links stands close round him.
func draw_world(ci: CanvasItem, p: Player) -> void:
	if ci != p or not has_trait(&"brace") or not p.acting() or p.act.get("id", &"") != &"chain_storm":
		return
	var f := p.act_frac()
	if f >= SK_T_SLAM:
		return
	var r := 42.0 * smoothstep(0.0, 0.05, f)
	Brush.stamp(ci, A_BRACE, int(G.t * 11.0) % 3, 0, Vector2(0.0, -4.0 + p.z), Vector2(r, 0.0), Vector2(0.0, r), Pal.CHAIN)


## 발 묶기: a turn of chain lies round the feet of every body it holds. A world extra under the bodies
## (freed by World.clear_all with everything else, made again by the next tip hit).
class Bound extends Node2D:
	var dead: bool = false
	var _on: bool = false

	func _init() -> void:
		z_index = -1

	func tick(_dt: float) -> void:
		var any := false
		for e: Enemy in G.world.enemies:
			if not e.dead and G.t < float(e.get_meta(BIND, -1.0)):
				any = true
				break
		if any or _on:
			queue_redraw()
		_on = any

	func _draw() -> void:
		for e: Enemy in G.world.enemies:
			if e.dead:
				continue
			var left := float(e.get_meta(BIND, -1.0)) - G.t
			if left <= 0.0:
				continue
			# the job's own link ring, lying flat round the feet; it falls open at the very end
			var rx := (e.radius + 6.0) * (1.0 + 0.4 * (1.0 - smoothstep(0.0, 0.12, left)))
			var c := e.position + Vector2(0.0, -2.0)
			for i in 6:
				var a := TAU * (float(i) + 0.5) / 6.0
				_arc(c, rx, a - 0.24, a + 0.24, 5.4)
				_arc(c, rx, a + 0.24, a + 0.81, 2.0)

	## A stretch of the flat ring.
	func _arc(c: Vector2, rx: float, a0: float, a1: float, w: float) -> void:
		var am := (a0 + a1) * 0.5
		var p0 := c + Vector2(cos(a0) * rx, sin(a0) * rx * 0.4)
		var p1 := c + Vector2(cos(am) * rx, sin(am) * rx * 0.4)
		var p2 := c + Vector2(cos(a1) * rx, sin(a1) * rx * 0.4)
		Ink.stroke(self, p0, p1, w, Pal.DARK)          # (a coloured ring at somebody's feet means the hero)
		Ink.stroke(self, p1, p2, w, Pal.DARK)


## A legacy on another job: a chain at the belt. Drawn by the sub-job instance the player holds;
## the instance that owns the hooks (p.vars.chain_legacy) has the chain itself.
func draw_accessory(ci: CanvasItem, j: Rig.Joints) -> void:
	var p := G.player
	var host: Object = p.vars.get(&"chain_legacy", null) if p != null else null
	if host == null or not is_instance_valid(host):
		Links.draw_hanging(ci, j.p[Rig.J_HP_B] + Vector2(-2.0, 2.0), 1, 0.0, LW, Pal.DARK, Pal.LIGHT, WEIGHT * 0.8)
		return
	host.call(&"_acc_draw", ci, j)


func _acc_draw(ci: CanvasItem, j: Rig.Joints) -> void:
	var p := G.player
	var belt := j.p[Rig.J_HP_B] + Vector2(-2.0, 2.0)
	if _is_hero(ci, j):
		var face := p.draw_face()
		var at := _fig_world(p, belt, face)
		_sync(p, j, at, at, face)
	var s := _shot_for(ci, j)
	if s == null:
		Links.draw_hanging(ci, belt, 1, 0.0, LW, Pal.DARK, Pal.LIGHT, WEIGHT * 0.8)
		return
	_paint_chain(ci, s, true)
	_paint_chain(ci, s, false)


## One pass of the chain: `back` = the part that is further up the court than the body.
func _paint_chain(ci: CanvasItem, s: Shot, back: bool) -> void:
	if back:
		# smears lie under everything: the arc the weight has just flown, in the job colour
		if s.a_sn > 0:
			_smudge(ci, s.a_sm, s.a_sw, s.a_sf, Pal.CHAIN)
		if s.b_sn > 0:
			_smudge(ci, s.b_sm, s.b_sw, s.b_sf, Pal.CHAIN_B)
	_paint_one(ci, s.a_lk, s.a_ld, s.a_n, s.a_blur, s.a_tip, s.a_dir, WEIGHT * s.wk, back, s.a_k, s.a_mv)
	if s.b_n > 0:
		_paint_one(ci, s.b_lk, s.b_ld, s.b_n, s.b_blur, s.b_tip, s.b_dir, WEIGHT * s.wk if s.twin else -1.0, back, s.b_k, s.b_mv)


## A smear with the chain's print in it; the clean edge of the drawing lies outward, whichever way round it goes.
static func _smudge(ci: CanvasItem, pts: PackedVector2Array, w: float, frame: int, col: Color) -> void:
	var mid := pts[SM_N / 2]
	var round_ := (mid - pts[0]).cross(pts[SM_N - 1] - mid)
	Brush.lay(ci, A_SWING, frame, 0, pts, (w * 1.3 + 4.0) * (1.0 if round_ >= 0.0 else -1.0), col)


func _paint_one(ci: CanvasItem, lk: PackedVector2Array, ld: PackedVector2Array, n: int, blur: int, tip: Vector2, tdir: Vector2, weight: float,
		back: bool, fist_k: float, mv: Vector2) -> void:
	# A chain of square links as a hand draws it: every second link is seen face on (a square of
	# paper with an ink edge), the ones between edge on (a stroke that reaches under its neighbours).
	# Link 0 is the stroke that holds the weight.
	if blur >= 2 and back:
		# the fastest frames: the outer links are one brush stroke, heavy at the weight
		Ink.path(ci, lk, 10.5, Pal.DARK, Links.BAR + 0.6, blur)
	var from := maxi(blur, 0)
	for i in range(from, n):
		if i % 2 == 0 and (lk[i].y < DEPTH_Y) == back:
			Links.bar(ci, lk[i], ld[i], Links.LINK * 0.5 + 2.5, Pal.DARK)
	for i in range(from, n):
		if i % 2 == 1 and (lk[i].y < DEPTH_Y) == back:
			Links.link(ci, lk[i], ld[i], Links.SIDE * (fist_k if i == n - 1 else 1.0), LW, Pal.DARK, Pal.LIGHT)
	if (tip.y < DEPTH_Y) == back:
		if weight > 0.0:
			if mv != Vector2.ZERO:
				# ... and the weight is drawn long: iron smeared along its way
				Ink.taper(ci, tip - mv, tip, 2.0, weight * 1.9, Pal.DARK)
			Links.block(ci, tip, tdir, weight, Pal.DARK, Pal.LIGHT)
		else:
			# the tail ends in a spike
			var root := tip - tdir * 4.5
			Ink.taper(ci, root, root + tdir * 13.0, 8.4, 0.9, Pal.DARK)


## The coil the off hand keeps: two links held together.
func _draw_coil(ci: CanvasItem, j: Rig.Joints) -> void:
	var h := j.hand(false)
	Links.link(ci, h + Vector2(-3.0, 3.0), Vector2(0.6, 0.8), Links.SIDE * 0.9, LW, Pal.DARK, Pal.LIGHT)
	Links.link(ci, h + Vector2(3.0, 7.0), Vector2(-0.5, 0.866), Links.SIDE * 0.9, LW, Pal.DARK, Pal.LIGHT)


## The hat's crown (x = forward, y = up, px above the brim line): low, soft-shouldered, a little
## fuller toward the back, as a hand draws a felt hat.
static var CROWN_U: PackedVector2Array = Ink.closed_curve(PackedVector2Array([
	Vector2(-11.4, 0.2), Vector2(-11.0, 7.2), Vector2(-8.2, 12.8), Vector2(-1.5, 14.6),
	Vector2(6.4, 13.2), Vector2(9.6, 8.0), Vector2(10.6, 0.0), Vector2(0.0, -1.2),
]), 3)
## ... and its brim: one long stroke, a touch lower at both ends, the front end longer. It is drawn
## in two halves that meet under the crown, so it swells toward the middle and thins to both tips.
static var BRIM_BACK_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(-28.5, -2.6), Vector2(-19.0, -0.4), Vector2(-9.0, 0.3), Vector2(0.0, 0.5),
]), 3)
static var BRIM_FRONT_U: PackedVector2Array = Ink.open_curve(PackedVector2Array([
	Vector2(0.0, 0.5), Vector2(10.0, 0.3), Vector2(20.0, -0.2), Vector2(30.5, -2.8),
]), 3)


## The hat of sketch 1: a wide brim and a low crown. It sits on the head a beat late — it
## stays up when he drops and slides back when he lunges.
func _draw_hat(ci: CanvasItem, j: Rig.Joints) -> void:
	var hp := j.p[Rig.J_HEAD]
	var ax := j.head_ax
	if ax.length_squared() < 0.5:
		ax = Vector2.UP
	var side := Vector2(-ax.y, ax.x)
	var r := j.head_r
	var mv := hp - j.q[Rig.J_HEAD]
	var lift := clampf(mv.y * 0.3, -1.0, 5.0)
	var slip := clampf(-mv.x * 0.22, -4.0, 4.0)
	if _is_hero(ci, j) and _hat_live and not G.player.dead:
		lift = clampf(_hat_o.dot(ax), -1.5, 10.0)
		slip = clampf(_hat_o.dot(side), -7.0, 7.0)
	var base := hp + ax * (r * 0.74 + lift) + side * slip
	var tilt := side.rotated(clampf(slip * 0.045, -0.26, 0.26))
	var up := Vector2(tilt.y, -tilt.x)
	Ink.form(ci, CROWN_U, base, tilt, up, Pal.CHAIN if awakened else Pal.LIGHT, Pal.DARK, 0.0, Vector2(0.0, 6.0))
	# the band: the job's one colour, a thin strip round the foot of the crown
	if not awakened:
		Ink.seg(ci, base - tilt * 10.6 + up * 3.4, base + tilt * 10.2 + up * 3.4, 3.2, Pal.CHAIN)
	Ink.form(ci, CROWN_U, base, tilt, up, Color(0, 0, 0, 0), Pal.DARK, Rig.LW, Vector2(0.0, 6.0))
	Ink.line_form(ci, BRIM_BACK_U, base, tilt, up, 2.8, Pal.DARK, 5.6)
	Ink.line_form(ci, BRIM_FRONT_U, base, tilt, up, 5.6, Pal.DARK, 2.8)


# --- effects (every G.fx call lives here) ----------------------------------------------------------------------

## The slam: where the weight comes down the floor breaks up, as wide as the hit circle.
func _fx_slam(at: Vector2, r: float, big: bool) -> void:
	G.fx.play(A_SLAM, at, Vector2(-1.0 if at.x < G.player.position.x else 1.0, 0.0), r * (0.92 if not big else 1.0), 0.24 if not big else 0.28, {"under": true, "col": Pal.CHAIN, "flip": at.x < G.player.position.x})
	G.fx.dust(at, 6 if not big else 9, 150.0)
	G.fx.shake(0.15 if not big else 0.5)
	G.fx.kick(Vector2.DOWN, 5.0 * Feel.BASIC_KICK if not big else 8.0)
	Sfx.play(&"jump_land", 0.9, 0.72)


## THE CHAIN'S AREA MARK: `n` lengths of chain whip out from `c`, all bent the way he swung and their ends as far out as he
## struck, long and short, no two gaps alike; they bounce and come apart. `turn` -1 = he swung the other way round.
static func _flung(c: Vector2, r: float, n: int, w: float, life: float, col: Color, turn: float = 1.0) -> void:
	var opts := {"under": true, "col": col}
	var rng := G.rng_fx
	var a := rng.randf() * TAU
	for i in n:
		var u := a + rng.randf_range(-0.24, 0.24)
		var wide := w * (1.0 if i % 3 == 0 else (0.66 if i % 3 == 1 else 0.82))
		# a half circle from him to the edge of his reach; the chain lies on its outer part
		var h := (r * (1.0 if i % 3 == 0 else rng.randf_range(0.84, 0.97)) - wide * 0.3) * 0.5
		G.fx.play_arc(A_LINKS, c + Vector2.from_angle(u) * h, h, u - turn * minf(wide * 4.4 / h, 1.75), u, wide, life, opts)
		a += TAU / float(n)


## A little dust where the weight meets the ground or is torn off it.
func _fx_ground(at: Vector2, n: int) -> void:
	G.fx.dust(at, n, 110.0)


## 추 당겨 오기: the furrow the weight tears on its way home, from the spot it lay on to his feet.
func _fx_haul(p: Player, from: Vector2) -> void:
	var to := p.position
	var d := (to - from).normalized()
	G.fx.play_line(A_FURROW, from - d * 6.0, to - d * 22.0, 40.0, 0.2, {"under": true, "col": Pal.CHAIN})
	G.fx.dust(from, 4, 130.0)
	G.fx.kick(d, 4.0)


func _fx_pull(e: Enemy, dir: Vector2) -> void:
	G.fx.play_line(A_TUG, e.chest() + dir * 66.0, e.chest() - dir * 2.0, 17.0, 0.12, {"under": true, "col": Pal.CHAIN})


## The biggest moment on the screen: the graphic frame (when it is due), the ring of the whole reach, a hard shake.
func _fx_storm_slam(p: Player, at: Vector2, r: float) -> void:
	var c := p.position
	Feel.auto_frame(3, at, Vector2.DOWN)
	G.fx.play(A_CRASH, at, Vector2(-1.0 if at.x < c.x else 1.0, 0.0), 92.0, 0.34, {"under": true, "col": Pal.CHAIN, "flip": at.x < c.x})
	_flung(c, r, 5, 34.0, 0.26, Pal.CHAIN)
	G.fx.dust(at, 12, 220.0)
	G.fx.shake(0.85)
	G.fx.kick(Vector2.DOWN, 14.0, true)
	G.fx.zoom_punch(0.06)
	G.fx.speed_lines(0.2)
	G.haptic(3)
	Sfx.play(&"boss_slam", 0.9, 1.05)
	Sfx.play(&"explosion_s", 0.7, 0.9)


## Legacy 원심력 wound up to the top: a ring closes on him, once.
func _fx_leg_full() -> void:
	var p := G.player
	if p == null or p.dead:
		return
	G.fx.play(A_BRACE, p.position + Vector2(0.0, -30.0), Vector2(1.0, 0.0), 54.0, 0.2, {"col": Pal.CHAIN, "follow": p, "grow": -0.6})
	Sfx.play(&"mark_pop", 0.7, 1.25)


func _fx_leg_sweep(p: Player, reach: float) -> void:
	_flung(p.position + Vector2(0.0, -30.0), reach, 4, 21.0, 0.17, Pal.CHAIN)


func _fx_cine_begin(p: Player) -> void:
	G.fx.zoom_punch(0.08)
	_flung(p.position, 210.0, 5, 32.0, 0.3, Pal.CHAIN_B, -1.0)
	G.fx.speed_lines(0.6)


func _fx_cine_slam(p: Player, a: Vector2, b: Vector2) -> void:
	G.fx.impact_frame(3, p.chest(), Vector2.DOWN)
	G.fx.dust(a, 9, 150.0)
	G.fx.dust(b, 9, 150.0)
	Sfx.play(&"jump_land", 0.9, 0.72)
	G.fx.play(A_CRASH, a, Vector2(1.0, 0.0), 86.0, 0.36, {"under": true, "col": Pal.CHAIN})
	G.fx.play(A_CRASH, b, Vector2(-1.0, 0.0), 86.0, 0.36, {"under": true, "col": Pal.CHAIN_B, "flip": true, "from": 1})
	_flung(p.position, 350.0, 5, 46.0, 0.34, Pal.CHAIN)
	G.fx.shake(1.0)
	G.fx.zoom_punch(0.1)
	G.fx.kick(Vector2.DOWN, 16.0, true)


func _fx_cine_title(p: Player) -> void:
	G.fx.text(p.position + Vector2(0.0, -176.0), awaken_name, Pal.AWAKEN, 36, 0.48)
