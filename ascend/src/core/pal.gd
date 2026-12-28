class_name Pal
## SEMANTIC colours. Gameplay code (jobs, enemies, augments, effects it spawns) names colours ONLY
## through these constants, never with literals: the values belong to the art direction and change
## with it, the meanings do not.
##
## THE LOOK: a white sheet, BLACK ink, ONE red. Everything on screen is one of
##   LIGHT  the ground and every fill          DARK  every outline: the hero, the enemies, the screens; and text
##   GOLD   crit / reward                      DANGER enemy threat, nothing else
##                                             the job's accent (+ its _B sibling) for the hero's effects
## An outline is never grey and never in a job's colour: black on white is what sets a figure off from the ground. (The hero
## is found by what is under and round him: Player.stand_paint.)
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
##     landing ring, the reach ring) is a thin OUTLINE.

const LIGHT := Color("ffffff")          # the ground, the fill of every outlined shape, text on dark
const DARK := Color("111114")           # ink: outlines, the hero, the enemies, text
const MID := Color("8b8e96")            # neutral grey: dust, smoke, debris, quiet secondary marks

const DANGER := Color("f5222d")         # ENEMY threat only: telegraphs, enemy attacks, enemy projectiles
const HURT := DANGER                    # the hero taking damage (the same one red)
const CRIT := Color("ffb400")           # critical hits
const HEAL := Color("10ac5c")
const SHIELD := Color("00b2c8")
const GOLD := Color("ffb400")           # rewards, records, rare
const ELITE := GOLD                     # elite enemies' mark (a reward target): a fill with an ink edge

const HERO := DARK                      # the jobless hero's own effects
const HERE := Color("1ea7ff")           # the band of the ring under his feet: "this one is you" (always between black lines)
# Job colours: A = the job's accent, B = its brighter sibling (same hue family; slash cores, sparks).
const NINJA := Color("7a2cf5")
const NINJA_B := Color("b16cff")
const PIRATE := Color("006a70")         # deep sea teal: far from DANGER in hue (174 degrees) and darker
const PIRATE_B := Color("30c9c9")       # shallow water
const CHAIN := Color("1f5eff")          # 사슬꾼
const CHAIN_B := Color("4da6ff")
# 마법사: one arcane fuchsia before the awakening, then the element's own pair (jobs/mage_form.gd has the
# rules). Measured like the other accents (CIEDE2000 against DANGER; normal / deuteranopia / protanopia,
# Machado 2009) — MAGE 38 / 55 / 50 · FIRE 34 / 12 / 25 · ICE 53 / 53 / 48 · BOLT 49 / 71 / 56.
#   MAGE   hue 295: the free place between NINJA (263) and AWAKEN (308); teal is the pirate's and the shield's.
#   FIRE   sits at GOLD's hue on purpose (the lead's ruling: fire cannot be another colour). It is told from
#          the reward language by FORM alone: a flame is a shape with an ink contour and a pale core. So this
#          colour is NEVER a number, a text, a pip or a ring on an enemy, a plain disc or a star.
#   ICE    paler and bluer than the pirate's light teal; hard straight-edged shapes.
#   BOLT   a deep electric blue line with a white-blue body: every yellow-green that reads on white is DANGER's
#          twin to a red-green colour-blind eye (5c9c00: 1), every indigo is the ninja's (4338ff: 6).
const MAGE := Color("a21caf")
const MAGE_B := Color("e879f9")
const MAGE_FIRE := Color("eb9500")      # 불의 마법사 (flat fills in an ink contour, embers)
const MAGE_FIRE_B := Color("ffd426")    # the pale core of a flame (never alone on white)
const MAGE_ICE := Color("3d9bd9")       # 얼음의 마법사 (thin lines: contrast 3.0)
const MAGE_ICE_B := Color("c4e8fb")     # the flat face of a crystal, inside its contour
const MAGE_BOLT := Color("1d1acc")      # 번개의 마법사 (the line of a bolt: contrast 10)
const MAGE_BOLT_B := Color("c9d4ff")    # its white-blue body
# 기사: blued steel (contrast 4.8; CIEDE2000 46 to danger, 10 to the chain's blue).
const KNIGHT := Color("3f74b5")
const KNIGHT_B := Color("b9c4d6")
# 궁수: a deep forest green (danger 70 / 18 / 6: like every green it is told from the enemy's red by FORM, a
# thin stroke or outline and never a filled patch on the ground; darker than HEAL by 16).
const ARCHER := Color("0a7d3c")
const ARCHER_B := Color("7fd6a0")
# The next six (contrast on white / CIEDE2000 against DANGER for normal, deuteranopia, protanopia). Any
# further job takes the free hues between them, by the same measure.
const AXE := Color("3a2f6b")            # 집행자: night indigo (11.7 / 45 59 44)
const AXE_B := Color("a79be0")
const MEDIC := Color("0a93c9")          # 메딕: clean sky blue (3.5 / 57 52 46)
const MEDIC_B := Color("9fdcf5")
const HACKER := Color("00906b")         # 해커: terminal green, thin lines only like the archer's (4.0 / 68 21 16)
const HACKER_B := Color("6fe3bf")
const DRIVER := Color("4b5d00")         # 드라이버: dark olive, lines and outlines only (7.3 / 56 22 6)
const DRIVER_B := Color("c6d66a")
const BATTER := Color("1d4f91")         # 야구선수: team navy (8.1 / 48 59 44)
const BATTER_B := Color("9cc0ee")
const COOK := Color("5b3a29")           # 요리사: cast-iron brown (10.1 / 31 31 15)
const COOK_B := Color("d9b49c")
const BOXER := Color("4d7c0f")          # 권투선수: moss green, on the gloves and in outlines (5.0 / 63 12 9)
const BOXER_B := Color("b5d96a")
const FIREMAN := Color("0e7490")        # 소방관: deep water blue (5.4 / 58 47 35)
const FIREMAN_B := Color("7ad3e6")
const FISHER := Color("7c6f3a")         # 낚시꾼: khaki, lines and outlines only (5.0 / 38 13 4)
const FISHER_B := Color("d8cfa0")
const CARP := Color("4a4fc4")           # 목수: work-clothes blue (6.5 / 44 62 50)
const CARP_B := Color("a9adf0")
const MAGIC := Color("7e4b8e")          # 마술사: velvet plum (6.4 / 35 49 41)
const MAGIC_B := Color("cfa6dc")
const TAMER := Color("5e7d6a")          # 조련사: sage, lines and outlines only (4.5 / 49 23 15)
const TAMER_B := Color("b4d2bf")
const AWAKEN := Color("e012c6")         # awakening accents (on top of the job colours)

# The hero's own body, when a skin colours it (Skins, SkinLook.BODY). The same rule as for the jobs: no hue between
# 317 and 37 (the enemy's red), none of the reward's gold, and at least 3 : 1 on white, he is a thin line.
const BODY_NAVY := Color("2742a6")
const BODY_GREEN := Color("0b8a45")
const BODY_SKY := Color("0f8fd4")
const BODY_VIOLET := Color("8a35e0")
const BODY_RAINBOW: Array[Color] = [Color("009fcf"), Color("2b6cf0"), Color("8a3df0"), Color("c42bd0"), Color("0f9d6e")]
# Patterns on him (SkinBody). The dark ones stand on white by themselves; the others are fills inside a heavy ink outline.
const BODY_JEANS := Color("2f6fd6")
const BODY_JEANS_B := Color("a9ccf7")   # the turn-up at the ankle
const BODY_MELON := Color("35b957")
const BODY_MELON_B := Color("0b5b2c")   # the dark flashes of its rind
const BODY_BAMBOO := Color("5fbf4a")
const BODY_BAMBOO_B := Color("d3f0b4")
const BODY_GOLD := Color("f2b61c")      # (metal between two ink lines; the reward's gold is never a line of the hero's)
const BODY_GOLD_B := Color("fff0a8")
const BODY_VOLT := Color("25e4ff")      # the light that runs through a black body
const BODY_NIGHT := Color("20185c")     # the night sky, and his chest one shade nearer to morning
const BODY_NIGHT_B := Color("3a1d86")
const BODY_FLAME := Color("22b4ff")     # blue fire: an ink body burns in it
# His shoes (SkinShoes): flat fills inside an ink contour, so they may be lighter than 3 : 1. Same hue rule.
const SHOE_BLUE := Color("2563eb")      # the sneaker's flash
const SHOE_RUBBER := Color("0fa08c")    # the rain boot, and its turned-down rim
const SHOE_RUBBER_B := Color("8fe3d3")
const SHOE_LILAC := Color("bfaaf5")     # inside a rabbit's ear; the bathroom slipper
const SHOE_SKATE := Color("7b4be0")     # the roller skate's boot
const SHOE_CYAN := Color("22bfe6")      # its wheels; the winged shoe and the roots of its feathers
const SHOE_SOCK := Color("d9e2ec")      # an old white sock, and its stripes
const SHOE_JADE := Color("a9e5cf")      # a rubber shoe the colour of jade
const SHOE_HEEL := Color("b43ce0")
const SHOE_FIN := Color("b6e04a")       # the diver's fins, and their ribs
const SHOE_FIN_B := Color("6f9c12")
const SHOE_CLEAT := Color("3bd46a")
const SHOE_STEEL := Color("c3cbd8")     # a blade, a spring, a rocket's nozzle
const SHOE_SHARK := Color("7f9dbd")
const SHOE_FUR := Color("6a4fd8")       # the monster's feet
const SHOE_FUR_B := Color("9d8bf0")
const SHOE_CLOUD := Color("bfe0ff")     # the shaded side of a cloud
# The marks on his face that are not ink (SkinFaces): the light on a pair of glasses, the eyes that burn on a dark head.
const FACE_GLINT := Color("9ed2ff")
const FACE_GLOW := Color("25e4ff")
const FACE_TONGUE := Color("9a6cf5")    # (a red one would be the enemy's)
const FACE_PLASTER := Color("ffe08a")
const FACE_CAT := Color("8fd93b")
const FACE_LOLLY := Color("12b5c9")
const FACE_LED := Color("8dff5a")       # the lamps of a face that is a screen
# What he leaves behind as he walks (WalkTrail): small drawings that lie on the bare floor for a moment. Same hue rule.
const TRAIL_PAW := Color("3b3d45")      # a cat's print: ink that has dried
const TRAIL_LEAF := Color("189646")
const TRAIL_WATER := Color("2f96f0")
const TRAIL_BOLT := Color("4a32f0")     # MAGE_BOLT's blue, brighter: it stands on white without an ink contour
const TRAIL_DUST := Color("b8b09e")     # (from here on: fills inside an ink contour, so they may be light)
const TRAIL_SOAP := Color("78cdff")
const TRAIL_HEART := Color("d63ce8")
const TRAIL_PETAL := Color("cea0ff")
const TRAIL_SNOW := Color("96dcff")
const TRAIL_BRUSH := Color("4656c8")    # one wide pull of blue ink, no contour
const TRAIL_PAPER := Color("96b0d6")    # the shaded side of a paper plane
const TRAIL_CASH := Color("46b460")
const TRAIL_WISP := Color("22a0ff")
const TRAIL_DUCK := Color("ffd428")

const PRISM: Array[Color] = [Color("00b8e6"), Color("f02bd0"), Color("ffc400")]

# The line of every enemy and of what it does (when that is not red). The same black as everything else: they were slate for a
# while, and a grey line is lost on the white floor.
const ENEMY := DARK                     # ink of every enemy and of what it throws, breaks and kicks up (Brush.FOE)
const ENEMY_B := DARK
const STRUCK := Color("505667")         # the one tone a struck enemy's whole body goes for a frame or two: in black, a crowd under fire is a flicker of blots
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
