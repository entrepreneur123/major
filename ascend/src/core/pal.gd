class_name Pal
## SEMANTIC colours. Gameplay code (jobs, enemies, augments, effects it spawns) names colours ONLY
## through these constants, never with literals: the values belong to the art direction and change
## with it, the meanings do not.

const DARK := Ink.INK                  # darkest tone: outlines, silhouettes, shadows
const LIGHT := Ink.PAPER               # lightest tone: highlights, cores of slashes, text on dark
const MID := Ink.INK_SOFT              # neutral mid tone (smoke, dust, debris)

const DANGER := Ink.RED                # ENEMY threat only: telegraphs, enemy attacks, enemy projectiles
const HURT := Ink.RED                  # the hero taking damage
const CRIT := Color("ffb400")          # critical hits
const HEAL := Color("3ddc84")
const SHIELD := Color("5ab8ff")
const GOLD := Color("ffc93c")          # rewards, records, rare
const ELITE := Color("b455ff")         # elite enemies' mark

const HERO := Ink.INK                  # the jobless hero's own effects
const NINJA := Color("7a5cff")         # job colours: A = main, B = hot accent
const NINJA_B := Color("35e0ff")
const PIRATE := Color("ff7a1a")
const PIRATE_B := Color("ffd23c")
const CHAIN := Color("2f7bff")         # 사슬꾼
const CHAIN_B := Color("8fe3ff")
const AWAKEN := Color("ff2e63")        # awakening accents (on top of the job colours)

const PRISM: Array[Color] = [Color("35e0ff"), Color("ff3df0"), Color("ffe14a")]

const ENEMY := Ink.INK                 # enemy bodies' base tone
const ENEMY_B := Ink.INK_SOFT          # enemy secondary tone
const ENEMY_EYE := Ink.RED


static func a(c: Color, alpha: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * alpha)
