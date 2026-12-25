class_name Prisms
## Prism augments (stage 10): rule-changing cards. Each entry of LIST:
##   { "id": StringName, "name": String, "group": "공" | "방", "glyph": String (one Hangul syllable),
##     "chip": String (when it triggers, e.g. "평타 40%"), "text": String (card copy, ≤ 2 lines),
##     "detail": String (longer explanation, ≤ 60자) }
## apply(id, p) registers the prism's hooks on the player with owner id &"prism".

const LIST: Array[Dictionary] = []


static func apply(_id: StringName, _p: Player) -> void:
	pass
