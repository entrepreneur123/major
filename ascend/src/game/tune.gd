class_name Tune
## The difficulty dials the fight reads.
##
## The fight (enemy scaling, the attack director, enemy movement) multiplies by these. The land of the run
## (Land.set_cur) sets them when a run starts and when a saved run is restored; test runs may (--tune).
## Everything at 1 / 0 is the game as its tables say: how health and damage grow is the land's curve (Land.LIST).
##
##   hp      enemy health multiplier
##   dmg     enemy damage multiplier
##   tempo   multiplier on the time between enemy attacks (below 1 = they attack more often)
##   speed   enemy move speed multiplier
##   slots   extra enemies that may wind up an attack at the same time

static var hp: float = 1.0
static var dmg: float = 1.0
static var tempo: float = 1.0
static var speed: float = 1.0
static var slots: int = 0


static func apply(hp_: float, dmg_: float, tempo_: float, speed_: float, slots_: int) -> void:
	hp = maxf(0.1, hp_)
	dmg = maxf(0.1, dmg_)
	tempo = clampf(tempo_, 0.25, 4.0)
	speed = clampf(speed_, 0.25, 3.0)
	slots = clampi(slots_, 0, 8)


static func reset() -> void:
	apply(1.0, 1.0, 1.0, 1.0, 0)
