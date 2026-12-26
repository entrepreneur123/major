class_name Pal
## SEMANTIC colours. Gameplay code (jobs, enemies, augments, effects it spawns) names colours ONLY
## through these constants, never with literals: the values belong to the art direction and change
## with it, the meanings do not.
##
## THE LOOK: a white sheet, black line art, ONE red. Everything on screen is one of
##   LIGHT  the ground and every fill          DARK  every line, every figure, every enemy
##   DANGER enemy threat, nothing else         the job's accent (+ its _B sibling) for the hero's effects
##   GOLD   crit / reward
## HEAL / SHIELD / AWAKEN / PRISM are rare signals on top of that. Colour is information: if a
## shape does not mean one of the things above it is drawn in DARK.
##
## CONTRAST (WCAG ratio against LIGHT, measured with contrast(); `--tool=enemy_sheet --sheet=pal`
## prints the table): DARK 18.8 · MID 3.3 · DANGER 4.1 · CHAIN 5.1 / CHAIN_B 2.6 · NINJA 6.0 /
## NINJA_B 3.3 · PIRATE 6.4 / PIRATE_B 2.0 · AWAKEN 4.1 · HEAL 3.0 · SHIELD 2.6 · GOLD 1.8.
##   - Anything >= 3 reads alone on white as a thin line or small text.
##   - The _B siblings and SHIELD read alone as flat SHAPES (slash cores, sparks), not as hairlines.
##   - GOLD / CRIT / ELITE are light: use them as a FILL next to ink (a burst behind a black number,
##     a mark with an ink edge), never as a thin line or text on white by themselves.
##   - Player colours never come close to DANGER (hue 357): no job accent sits within 40 degrees of
##     it (none between hue 317 and 37), and none may be a colour a red-green colour-blind eye takes
##     for it. Measured (CIEDE2000 against DANGER; normal / deuteranopia / protanopia, Machado 2009):
##       CHAIN 47 / 66 / 55 · NINJA 44 / 66 / 56 · PIRATE 54 / 43 / 27 · PIRATE_B 64 / 40 / 41.
##     The pirate's first accent was an orange (hue 23): 15 / 6 / 12 against DANGER and 10 / 4
##     against GOLD: one olive with both to that eye. A warm accent cannot pass, so he took the sea's.
##   - RED IS THE ENEMY'S, GOLD IS THE REWARD'S: the hero's side never paints either as an attack, and
##     never leaves a FILLED area waiting on the ground. A hero's mark that waits (a thrown keg's
##     landing ring, the reach ring) is a thin OUTLINE in the job's accent.

const LIGHT := Color("ffffff")          # the ground, the fill of every outlined shape, text on dark
const DARK := Color("111114")           # ink: outlines, figures, enemies, text
const MID := Color("8b8e96")            # neutral grey: dust, smoke, debris, quiet secondary marks

const DANGER := Color("f5222d")         # ENEMY threat only: telegraphs, enemy attacks, enemy projectiles
const HURT := DANGER                    # the hero taking damage (the same one red)
const CRIT := Color("ffb400")           # critical hits
const HEAL := Color("10ac5c")
const SHIELD := Color("00b2c8")
const GOLD := Color("ffb400")           # rewards, records, rare
const ELITE := GOLD                     # elite enemies' mark (a reward target): a fill with an ink edge

const HERO := DARK                      # the jobless hero's own effects
# Job colours: A = the job's accent, B = its brighter sibling (same hue family; slash cores, sparks).
const NINJA := Color("7a2cf5")
const NINJA_B := Color("b16cff")
const PIRATE := Color("006a70")         # deep sea teal: far from DANGER in hue (174 degrees) and darker
const PIRATE_B := Color("30c9c9")       # shallow water
const CHAIN := Color("1f5eff")          # 사슬꾼
const CHAIN_B := Color("4da6ff")
const AWAKEN := Color("e012c6")         # awakening accents (on top of the job colours)

const PRISM: Array[Color] = [Color("00b8e6"), Color("f02bd0"), Color("ffc400")]

const ENEMY := DARK                     # enemy line / silhouette: the same ink as the hero
const ENEMY_B := Color("2e3036")        # second tone of the legacy solid-body enemies (still ink)
const ENEMY_EYE := LIGHT                # eyes ON a solid ink body (legacy shapes, solid heads); Kit eyes on a hollow body are DARK

const COURT := DARK                     # the court's outline
const COURT_MID := Color("b0b3bb")      # the court's midline (lighter and thinner than the outline); the spot a body will sprout from
const TRACK := Color("e4e6ea")          # empty part of a bar; the flat mark under an airborne body


# --- V4 shared contract (the look decision of 2026-12-26) -------------------------------------------
# The act's colours and the two constants of the hand-made look. The scene pass sets the act colours
# when it paints a stage; everything else only READS them (at run time: never copy into a const).
static var GROUND := Color("d8a51f")    # the act colour the fight stands on (edge to edge)
static var SKY := Color("e3b53a")       # the horizon band's sky
static var RIDGE := Color("b9b4a8")     # flat grey of the far plane
static var SHADOW := Color("b5861a")    # flat one-tone cast shadow on GROUND
static var PAPER := Color("fbf7ec")     # warm paper white: the fill of every drawn thing
static var INK := Color("2a1c17")       # the one warm dark ink
static var act_rev: int = 0             # goes up whenever the act colours changed


static func a(c: Color, alpha: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * alpha)


## Flat tint: `c` laid over white at `k` (0 = white, 1 = c) as an OPAQUE colour. Use it where two
## translucent fills would otherwise stack into a darker patch.
static func tint(c: Color, k: float) -> Color:
	return Color(lerpf(1.0, c.r, k), lerpf(1.0, c.g, k), lerpf(1.0, c.b, k), 1.0)


static func _lin(v: float) -> float:
	return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)


## WCAG contrast ratio between two opaque colours (1 = identical, 21 = black on white).
static func contrast(x: Color, y: Color) -> float:
	var lx := 0.2126 * _lin(x.r) + 0.7152 * _lin(x.g) + 0.0722 * _lin(x.b)
	var ly := 0.2126 * _lin(y.r) + 0.7152 * _lin(y.g) + 0.0722 * _lin(y.b)
	return (maxf(lx, ly) + 0.05) / (minf(lx, ly) + 0.05)
