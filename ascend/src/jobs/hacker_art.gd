extends RefCounted
## 해커 — his pictures: the skill buttons (SkillIcons) and the cards of his augments and legacies (CardArt).
## Three things only, the ones the fight shows: the pointer, the window with an x, the virus (a green ball
## with a few short hairs).


# ============================================ the skill buttons ==================================================

static func icons() -> void:
	# --- 강제 종료: a window, and a great x over all of it
	SkillIcons._begin()
	_window(Vector2(0.0, 0.0), Vector2(0.80, 0.70), 0.0)
	_cross(Vector2(0.0, 0.17), 0.30, 3.4)
	SkillIcons._end(&"hacker_quit", Pal.HACKER)

	# awakened: a second window behind it, and what is inside bursts out
	SkillIcons._begin()
	_window(Vector2(0.24, -0.30), Vector2(0.64, 0.52), 0.0)
	_window(Vector2(-0.16, 0.18), Vector2(0.72, 0.62), 0.0)
	_cross(Vector2(-0.16, 0.33), 0.27, 3.2)
	SkillIcons._end(&"hacker_quit_awake", Pal.HACKER)

	# handed down: a pointer on the x of a small window
	SkillIcons._begin()
	_window(Vector2(-0.12, -0.10), Vector2(0.76, 0.62), 0.0)
	_pointer(Vector2(0.10, 0.02), 1.0)
	SkillIcons._end(&"sub_quit", Pal.HACKER)
	SkillIcons._awake[&"hacker_quit"] = &"hacker_quit_awake"


static func _window(c: Vector2, h: Vector2, rot: float) -> void:
	var bar := 0.32
	var box := SkillIcons._cr([Vector2(-h.x, -h.y + 0.09), Vector2(-h.x + 0.09, -h.y), Vector2(0.0, -h.y - 0.015), Vector2(h.x - 0.09, -h.y),
		Vector2(h.x, -h.y + 0.09), Vector2(h.x + 0.015, 0.0), Vector2(h.x, h.y - 0.09), Vector2(h.x - 0.09, h.y), Vector2(0.0, h.y + 0.012),
		Vector2(-h.x + 0.09, h.y), Vector2(-h.x, h.y - 0.09), Vector2(-h.x - 0.012, 0.0)], true, 4)
	SkillIcons._blob(SkillIcons._xf(box, rot, 1.0, c), SkillIcons.R_PAPER, SkillIcons.R_NONE)
	var y := -h.y + bar * 0.5
	SkillIcons._line(SkillIcons._xf(PackedVector2Array([Vector2(-h.x + 0.14, y), Vector2(h.x - 0.14, y)]), rot, 1.0, c), SkillIcons.R_ACCENT, bar / SkillIcons.LINE_K * 0.98)
	SkillIcons._line(SkillIcons._xf(PackedVector2Array([Vector2(-h.x, -h.y + bar), Vector2(h.x, -h.y + bar)]), rot, 1.0, c), SkillIcons.R_INK, 0.9)
	SkillIcons._blob(SkillIcons._xf(box, rot, 1.0, c), SkillIcons.R_NONE, SkillIcons.R_INK, 1.15)


static func _cross(c: Vector2, r: float, w: float) -> void:
	SkillIcons._line(PackedVector2Array([c + Vector2(-r, -r * 0.96), c + Vector2(r * 0.98, r)]), SkillIcons.R_INK, w)
	SkillIcons._line(PackedVector2Array([c + Vector2(r, -r), c + Vector2(-r * 0.97, r * 0.98)]), SkillIcons.R_INK, w)


static func _pointer(tip: Vector2, sc: float) -> void:
	var raw := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, 0.83), Vector2(0.20, 0.65), Vector2(0.34, 0.97), Vector2(0.485, 0.905),
		Vector2(0.345, 0.595), Vector2(0.605, 0.58)])
	SkillIcons._blob(SkillIcons._xf(raw, 0.0, sc, tip), SkillIcons.R_PAPER, SkillIcons.R_INK, 1.15)
	var p: SkillIcons.Part = SkillIcons._cur[-1]
	p.c = tip + Vector2(0.25, 0.575) * sc


# ================================================ the cards =======================================================

static func cards() -> void:
	# --- his own augments ---------------------------------------------------------------------------------
	# 셋에게 옮기기: one falls, three viruses leave it
	CardArt._begin(&"trait:hacker:spread")
	for a: Array in [[-27.0, -24.0, -14.0, 9.0, -30.0, -8.0], [2.0, -34.0, 0.0, 8.0, -5.0, -12.0], [31.0, -24.0, 14.0, 9.0, 29.0, -8.0]]:
		CardArt._l([a[2], a[3], a[4], a[5], a[0], float(a[1]) + 11.0], [], CardArt.INK, 0.9)
		_virus(float(a[0]), float(a[1]), 9.5, false)
	CardArt._foe(-2.0, 21.0, 1.05, CardArt.PAL, true)

	# 바이러스 일곱: one of them, seven sitting on it
	CardArt._begin(&"trait:hacker:more")
	CardArt._foe(-2.0, 14.0, 1.42)
	for q: Array in [[-33.0, -2.0], [-24.0, -18.0], [-9.0, -28.0], [8.0, -28.0], [23.0, -18.0], [32.0, -2.0], [0.0, -13.0]]:
		CardArt._oval(float(q[0]), float(q[1]), 5.8, 5.6, CardArt.ACC, CardArt.INK, 0.8)

	# 오래 멈추기: somebody in a window, and the two bars of a pause
	CardArt._begin(&"trait:hacker:stop")
	_win(0.0, 0.0, 36.0, 33.0)
	for x: float in [-10.5, 10.5]:
		CardArt._s([x - 5.4, -8.0, x, -9.2, x + 5.4, -8.2, x + 5.8, 8.0, x + 5.2, 23.0, x, 24.0, x - 5.6, 23.2, x - 5.6, 8.0], CardArt.INK, [0, 2, 4, 6], CardArt.NO)

	# 두 배로 심기: a pointer, and two viruses at its tip
	CardArt._begin(&"trait:hacker:double")
	_virus(-26.0, -14.0, 11.5)
	_virus(-2.0, -28.0, 11.5)
	_pointer_c(-8.0, -6.0, 0.0, 2.35, CardArt.WHT)

	# 힘 빠진 적: an infected one whose sword hangs down like a wet leaf
	CardArt._begin(&"trait:hacker:weak")
	CardArt._foe(-14.0, 14.0, 1.3)
	_virus(-15.0, -20.0, 9.0)
	CardArt._t(0.0, 1.0, 0.0, 0.0)
	CardArt._s([13, 4, 22, -4, 32, -5, 40, 3, 42, 16, 38, 31, 34, 18, 31, 9, 25, 5, 18, 10], CardArt.PAL, [5])
	CardArt._l([9, -2, 20, 14], [], CardArt.INK, 1.5)

	# 옮을 때마다: a virus hops from one place to the next over a clock
	CardArt._begin(&"trait:hacker:haste")
	CardArt._oval(0.0, 12.0, 24.0, 23.5, CardArt.WHT)
	CardArt._l([0, -2, 0, 12, 10, 17], [1], CardArt.INK, 1.2)
	CardArt._l([-34, -8, -26, -26, -8, -36, 10, -33, 20, -26], [], CardArt.INK, 0.9)
	_virus(30.0, -16.0, 10.5)

	# 튕기는 커서: it comes down, bounces off one spot and is on its way to the next
	CardArt._begin(&"trait:hacker:bounce")
	CardArt._l([-36, -30, -24, -12, -13, 18], [], CardArt.ACC, 1.7)
	CardArt._l([-13, 18, -2, -2, 8, -12], [], CardArt.ACC, 1.7)
	CardArt._l([-30, 26, -14, 28, 4, 26], [], CardArt.INK, 1.1)
	CardArt._l([-27, 13, -34, 7], [], CardArt.INK, 0.9)
	CardArt._l([1, 14, 8, 10], [], CardArt.INK, 0.9)
	_pointer_c(33.0, -33.0, 92.0, 1.75, CardArt.WHT)

	# 끄고 달리기: a window shut behind him, and the boot on its way
	CardArt._begin(&"trait:hacker:run")
	_win(-19.0, -17.0, 21.0, 17.0)
	CardArt._boot(9.0, 12.0, 0.86, -6.0)
	CardArt._l([-38, 16, -22, 16], [], CardArt.INK, 0.9)
	CardArt._l([-33, 28, -19, 28], [], CardArt.INK, 0.9)

	# --- what another job inherits ---------------------------------------------------------------------------
	# 바이러스: the thing itself, large
	CardArt._begin(&"legacy:hacker:virus")
	_virus(0.0, 0.0, 23.0)
	CardArt._oval(-7.0, -4.0, 3.4, 4.2, CardArt.INK, CardArt.NO)
	CardArt._oval(8.0, -4.0, 3.4, 4.2, CardArt.INK, CardArt.NO)

	# 커서 쏘기: one great pointer with its trail
	CardArt._begin(&"legacy:hacker:cursor")
	CardArt._l([38, 38, 26, 30, 14, 17], [], CardArt.ACC, 3.0)
	_pointer_c(-26.0, -29.0, -20.0, 2.9, CardArt.WHT)

	# 강제 종료: one of them shut in a window
	CardArt._begin(&"legacy:hacker:quit")
	_win(0.0, 0.0, 36.0, 34.0)
	CardArt._foe(-1.0, 12.0, 0.98, CardArt.PAL, true)


## A green ball with a few short hairs, a touch uneven. `hairs` = false: just taking off (its tail is drawn).
static func _virus(x: float, y: float, r: float, hairs: bool = true) -> void:
	CardArt._t()
	var n := 6
	for i in n:
		var a := deg_to_rad(-98.0 + 360.0 * float(i) / float(n) + (7.0 if i % 2 == 0 else -5.0))
		var d := Vector2(cos(a), sin(a))
		var k := 1.52 if i % 2 == 0 else 1.42
		if hairs or d.y < 0.4:
			CardArt._l([x + d.x * r * 0.9, y + d.y * r * 0.9, x + d.x * r * k, y + d.y * r * k], [], CardArt.INK, 0.95)
	CardArt._oval(x, y, r, r * 0.97, CardArt.ACC, CardArt.INK, 1.0)


## The pointer, its tip at (x, y), turned by `deg` from the way it stands on a screen.
static func _pointer_c(x: float, y: float, deg: float, sc: float, role: int) -> void:
	CardArt._t(deg, sc, x, y)
	CardArt._s([0, 0, 0, 16.6, 4, 13, 6.8, 19.4, 9.7, 18.1, 6.9, 11.9, 12.1, 11.6], role, [0, 1, 2, 3, 4, 5, 6], CardArt.INK, 1.05)
	CardArt._t()


## The window: a white box, the green strip on top of it and the x in its corner.
static func _win(x: float, y: float, w: float, h: float) -> void:
	CardArt._t(0.0, 1.0, x, y)
	var box: Array = [-w + 4.0, -h, 0.0, -h - 0.8, w - 4.0, -h, w, -h + 4.0, w + 0.9, 0.0, w, h - 4.0, w - 4.0, h, 0.0, h + 0.7, -w + 4.0, h, -w, h - 4.0,
		-w - 0.7, 0.0, -w, -h + 4.0]
	CardArt._s(box, CardArt.WHT, [], CardArt.NO)
	var b := 13.0
	CardArt._s([-w + 4.0, -h, 0.0, -h - 0.8, w - 4.0, -h, w, -h + 4.0, w, -h + b, 0.0, -h + b, -w, -h + b, -w, -h + 4.0], CardArt.ACC, [4, 5, 6], CardArt.NO)
	CardArt._l([-w, -h + b, w, -h + b], [], CardArt.INK, 0.85)
	CardArt._s(box, CardArt.NO)
	var c := Vector2(w - 8.0, -h + b * 0.5 + 0.2)
	CardArt._l([c.x - 3.1, c.y - 3.1, c.x + 3.1, c.y + 3.1], [], CardArt.WHT, 0.8)
	CardArt._l([c.x + 3.1, c.y - 3.1, c.x - 3.1, c.y + 3.1], [], CardArt.WHT, 0.8)
	CardArt._t()
