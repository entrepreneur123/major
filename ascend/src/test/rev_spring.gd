extends Node
## Review tool (--tool=rev_spring): how long a struck body's squash and lean take to settle, in game
## seconds, when the world steps 60 or 30 times a second. Prints SPRING lines and quits.
## A body's hit reaction must take the same time on a 30 fps (power-saving) phone as at 60.

func _ready() -> void:
	for hz: int in [60, 45, 30, 20]:
		var a := Actor.new()
		a.pop_squash(0.7, 1.12)
		a.hit_reel(Vector2.RIGHT, 0.35)
		var dt := 1.0 / float(hz)
		var t := 0.0
		var sq_done := -1.0
		var reel_done := -1.0
		var over := 0.0
		for i in 600:
			a.call(&"_tick_squash", dt)
			a.call(&"_tick_reel", dt)
			t += dt
			over = maxf(over, a.squash.x - 1.0)
			if sq_done < 0.0 and a.squash == Vector2.ONE:
				sq_done = t
			if reel_done < 0.0 and float(a.get(&"_reel")) == 0.0:
				reel_done = t
			if sq_done >= 0.0 and reel_done >= 0.0:
				break
		print("SPRING hz=%d squash_settled=%.3f s  reel_settled=%.3f s  squash_overshoot=%.3f" % [hz, sq_done, reel_done, over])
		a.free()
	get_tree().quit()
