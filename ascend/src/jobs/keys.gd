class_name Keys
## Keys of a clip for a figure that HOLDS things. An arm is written as three numbers, [upper arm, elbow,
## held item], and the item's angle is ABSOLUTE (0 = down, 90 = forward, 180 = up, -90 = back), so what he
## holds keeps its line whatever the arm does. Rig itself counts the item from the forearm.
##   static var C_HIT := Rig.clip(STANCE, [
##       Keys.k(0.0, [140, 46, 214], [50, 44, 4], {"torso": -8, "squash": -0.06}),
##       Keys.k(0.36, [58, 4, 56], [-26, 104, -6], {"torso": 42}, "in_cubic", 1), ...])


## The body values with both arms put in.
static func arms(front: Array[float], back: Array[float], body: Dictionary) -> Dictionary:
	var p := body.duplicate()
	p["armF"] = front[0]
	p["elbowF"] = front[1]
	p["weaponF"] = front[2] - front[0] - front[1]
	p["armB"] = back[0]
	p["elbowB"] = back[1]
	p["weaponB"] = back[2] - back[0] - back[1]
	return p


static func k(t: float, front: Array[float], back: Array[float], body: Dictionary, e: String = "linear", smear: int = 0) -> Dictionary:
	return {"t": t, "p": arms(front, back, body), "e": e, "smear": smear}
