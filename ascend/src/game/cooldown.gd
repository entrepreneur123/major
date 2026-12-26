class_name Cooldown
extends RefCounted
## A cooldown on the world clock (G.t) with a refund floor, so cooldown-refund effects can
## never make an ability spammable.

var ready_at: float = 0.0
var min_ready_at: float = 0.0
var total: float = 1.0           # length of the running cooldown (for HUD rings)


## Start the cooldown. `floor_sec` is the earliest time refunds may bring it back.
func start(seconds: float, floor_sec: float = 0.0) -> void:
	total = maxf(seconds, 0.01)
	ready_at = G.t + seconds
	min_ready_at = G.t + minf(floor_sec, seconds)


func left() -> float:
	return maxf(0.0, ready_at - G.t)


func ready() -> bool:
	return G.t >= ready_at


## 0 = ready, 1 = just started.
func frac() -> float:
	return clampf(left() / total, 0.0, 1.0)


## Take `seconds` off the remaining time (clamped to the floor).
func refund(seconds: float) -> void:
	ready_at = maxf(min_ready_at, ready_at - seconds)


## Refund a fraction of the running cooldown's total length.
func refund_frac(f: float) -> void:
	refund(total * f)


## Make it ready now, ignoring the floor (awakening, cinematics).
func reset() -> void:
	ready_at = G.t
	min_ready_at = G.t
