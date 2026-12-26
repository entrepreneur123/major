class_name Mx
## Small math helpers shared by gameplay and effects.

enum E { LINEAR, IN_QUAD, OUT_QUAD, IN_OUT_QUAD, IN_CUBIC, OUT_CUBIC, IN_OUT_CUBIC, IN_EXPO, OUT_EXPO, OUT_BACK, OUT_QUINT }

const EASE_NAMES := {
	"linear": E.LINEAR, "in_quad": E.IN_QUAD, "out_quad": E.OUT_QUAD, "in_out_quad": E.IN_OUT_QUAD,
	"in_cubic": E.IN_CUBIC, "out_cubic": E.OUT_CUBIC, "in_out_cubic": E.IN_OUT_CUBIC,
	"in_expo": E.IN_EXPO, "out_expo": E.OUT_EXPO, "out_back": E.OUT_BACK, "out_quint": E.OUT_QUINT,
}


static func ease(e: int, t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	match e:
		E.IN_QUAD: return t * t
		E.OUT_QUAD: return 1.0 - (1.0 - t) * (1.0 - t)
		E.IN_OUT_QUAD: return 2.0 * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 2.0) * 0.5
		E.IN_CUBIC: return t * t * t
		E.OUT_CUBIC: return 1.0 - pow(1.0 - t, 3.0)
		E.IN_OUT_CUBIC: return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 3.0) * 0.5
		E.IN_EXPO: return 0.0 if t <= 0.0 else pow(2.0, 10.0 * t - 10.0)
		E.OUT_EXPO: return 1.0 if t >= 1.0 else 1.0 - pow(2.0, -10.0 * t)
		E.OUT_BACK:
			var c1 := 1.70158
			var u := t - 1.0
			return 1.0 + (c1 + 1.0) * u * u * u + c1 * u * u
		E.OUT_QUINT: return 1.0 - pow(1.0 - t, 5.0)
	return t


## Frame-rate independent exponential smoothing toward b.
static func damp(a: float, b: float, lambda: float, dt: float) -> float:
	return lerpf(a, b, 1.0 - exp(-lambda * dt))


static func damp_v(a: Vector2, b: Vector2, lambda: float, dt: float) -> Vector2:
	return a.lerp(b, 1.0 - exp(-lambda * dt))


## Unit vector from an angle in radians (0 = +x / right, clockwise on screen because y is down).
static func dir(ang: float) -> Vector2:
	return Vector2(cos(ang), sin(ang))


## Distance from point p to segment ab.
static func seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Is point p inside the circular sector (centre c, radius r, facing unit vector d, half-angle half)?
## `pad` grows the sector by the target's own radius.
static func in_sector(p: Vector2, c: Vector2, r: float, d: Vector2, half: float, pad: float = 0.0) -> bool:
	var v := p - c
	var dist := v.length()
	if dist > r + pad:
		return false
	if dist < pad + 6.0 or half >= PI - 0.001:
		return true
	var ang := absf(d.angle_to(v))
	# widen the angle a little for fat targets close to the edge
	return ang <= half + asin(clampf(pad / dist, 0.0, 1.0))


static func clamp_to_rect(p: Vector2, r: Rect2, pad: float = 0.0) -> Vector2:
	return Vector2(clampf(p.x, r.position.x + pad, r.end.x - pad), clampf(p.y, r.position.y + pad, r.end.y - pad))


static func fmt_time(sec: float) -> String:
	var s := int(sec)
	return "%02d:%02d" % [s / 60, s % 60]


## Weighted pick. `weights` is an array of floats; returns an index, or -1 when the total is zero.
static func weighted(rng: RandomNumberGenerator, weights: Array) -> int:
	var total := 0.0
	for w in weights:
		total += float(w)
	if total <= 0.0:
		return -1
	var x := rng.randf() * total
	for i in weights.size():
		x -= float(weights[i])
		if x <= 0.0:
			return i
	return weights.size() - 1
