extends Node
## Autoload "Save": settings + best record in user://ascend.cfg.
##   [settings] sound (bool), haptic (bool), reduce_fx (bool), btn_scale (0.85 .. 1.15)
##   [best]     stage (highest stage cleared), time (run seconds when it was cleared)
##   [hints]    seen ({id: true})
## The pause menu edits sound and haptic; reduce_fx and btn_scale have no UI and keep their defaults.

const PATH := "user://ascend.cfg"

var sound: bool = true
var haptic: bool = true
var reduce_fx: bool = false
var btn_scale: float = 1.0
var best_stage: int = 0
var best_time: float = 0.0
var hints: Dictionary = {}


func _ready() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	sound = cf.get_value("settings", "sound", true)
	haptic = cf.get_value("settings", "haptic", true)
	reduce_fx = cf.get_value("settings", "reduce_fx", false)
	btn_scale = clampf(float(cf.get_value("settings", "btn_scale", 1.0)), 0.85, 1.15)
	best_stage = int(cf.get_value("best", "stage", 0))
	best_time = float(cf.get_value("best", "time", 0.0))
	hints = cf.get_value("hints", "seen", {})


func write() -> void:
	if G.bot:
		return
	var cf := ConfigFile.new()
	cf.set_value("settings", "sound", sound)
	cf.set_value("settings", "haptic", haptic)
	cf.set_value("settings", "reduce_fx", reduce_fx)
	cf.set_value("settings", "btn_scale", btn_scale)
	cf.set_value("best", "stage", best_stage)
	cf.set_value("best", "time", best_time)
	cf.set_value("hints", "seen", hints)
	cf.save(PATH)


## Settings changed from the pause menu are stored at once.
func set_sound(on: bool) -> void:
	sound = on
	if not on:
		Sfx.bgm(false)
	write()


func set_haptic(on: bool) -> void:
	haptic = on
	write()


## Record a cleared stage. Returns true if it is a new best.
func note_progress(stage: int, time: float) -> bool:
	if stage > best_stage:
		best_stage = stage
		best_time = time
		write()
		return true
	return false


func hint_seen(id: String) -> bool:
	return hints.get(id, false)


func mark_hint(id: String) -> void:
	if not hints.get(id, false):
		hints[id] = true
		write()
