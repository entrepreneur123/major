"""The second half of the prisms (src/augments/prisms_look.gd from 튕기는 평타 on, prisms_play_look.gd, growth.gd).
One thing each, several different drawings of it."""
from brush import *
from toys_prisms import small, closed, turned


def lined(p, pts, w, fill=WHT, lw=8.0, press=None, n=90, line=INK, rough=.05):
    """a limb: a tapering stroke in `fill` inside a contour that is heavier below"""
    pr = press or [(0, 1), (.6, .72), (1, .12)]
    p.stroke([(x + lw * .22, y + lw * .3) for x, y in pts], w + 2 * lw, line, press=pr, n=n, rough=rough)
    p.stroke(pts, w + 1.7 * lw, line, press=pr, n=n, rough=rough)
    q = pts[:-1] + [(pts[-2][0] * .18 + pts[-1][0] * .82, pts[-2][1] * .18 + pts[-1][1] * .82)]
    p.stroke(q, w, fill, press=pr, n=n, rough=rough)


# --- 튕기는 평타: a rubber ball ---------------------------------------------------------------------------------

def ball(f, v):
    """a rubber ball on its way along +x: drawn out long (two) · flat against whom it hits · round"""
    p = Page(380, 290, 100 + f, (205, 145))
    R = p.rng.uniform
    x, y = p.c
    L, H, sh = ((112, 66, 0), (104, 70, 0), (52, 108, 34), (82, 82, 0))[f]
    a = np.linspace(0, TAU, 15, endpoint=False)
    # an egg when it flies: blunt in front, drawn out behind
    k = (.24, .2, 0, 0)[f]
    out = closed([(x + sh + math.cos(t) * L * (1 - k * (1 - math.cos(t)) * -.3 if math.cos(t) < 0 else 1) + R(-2, 2), y + math.sin(t) * H * (1 + k * math.cos(t)) + R(-2, 2)) for t in a])
    p.shape(out, COL, 15)
    # the pale band that goes round it, another way round in every drawing
    t = (.5, 1.7, 0.15, .9)[f]
    ca, sa = math.cos(t), math.sin(t)

    def on(u, w):                                      # a spot on the ball, turned by t, squeezed like it
        X, Y = u * ca - w * sa, u * sa + w * ca
        return (x + sh + X * L, y + Y * H)
    up = [on(u, -.20 - .22 * (1 - u * u)) for u in np.linspace(-.94, .94, 9)]
    dn = [on(u, .24 - .26 * (1 - u * u)) for u in np.linspace(-.92, .92, 9)]
    p.poly(np.vstack([curve(up, 40), curve(dn, 40)[::-1]]), WHT)
    p.stroke(up, 9, INK, .05, .1, .06)
    p.stroke(dn, 9, INK, .05, .1, .06)
    p.stroke([on(-.62, -.62), on(-.2, -.8), on(.12, -.8)], 13, WHT, .3, .5, .06)
    if f < 2:                                          # the air it leaves
        for dy, l in ((-34, 46), (4, 62), (38, 40)):
            x0 = x - L - 14 + abs(dy) * .5
            p.stroke([(x0 - l * (1 if f == 0 else .7), y + dy), (x0 - 12, y + dy * .96)], 13, INK, .7, .2, .06)
    if f == 2:                                         # what it gives to the one it hits
        for q, l in ((-1.05, 40), (-.42, 34), (.5, 36), (1.1, 42)):
            p.dash(q, 100, 100 + l, 17, INK, (x + sh - 10, y), .2, .6)
    return p


def hop(f, v):
    """the way it came: the short dashes one draws behind a bouncing ball, heavier the nearer to it · nearly gone"""
    L, H = 420, 44
    p = Page(L, H, 120 + f)
    m, R = H / 2, p.rng.uniform
    at = ((14, 40), (78, 58), (166, 68), (262, 74), (360, 48)) if f == 0 else ((96, 30), (184, 36), (282, 40), (368, 30))
    for i, (x0, l) in enumerate(at):
        p.stroke([(x0, m + R(-3, 3)), (x0 + l * .5, m + R(-2, 2)), (x0 + l, m + R(-3, 3))], (12 + 4 * i) if f == 0 else 9 + 2 * i, COL if i == 2 else INK, .3, .35, .05, n=22)
    return p


# --- 작은 새: a sparrow ------------------------------------------------------------------------------------------

def bird(f, v):
    """a plump little bird that flies to the right: its wings up · half way · down · half way back · it dives (two)"""
    p = Page(330, 330, 140 + f, (172, 176))
    R = p.rng.uniform
    dive = f >= 4
    at0 = turned(p.c, (-.03, .02, .05, .02, 0, .04)[f])
    J = lambda k=1.5: R(-k, k)

    def at(u, w):
        return at0(u + J(), w + J() + (0, 3, 7, 3, 0, 0)[f])
    lw = 9.5
    # the far wing, plain
    if f == 0:
        far = [at(18, 26), at(30, 70), at(26, 112), at(8, 138), at(-6, 104), at(-14, 62), at(-12, 28)]
    elif f in (1, 3):
        far = [at(20, 26), at(4, 62), at(-26, 86), at(-58, 92), at(-46, 66), at(-34, 42), at(-14, 24)]
    elif f == 2:
        far = None
    else:
        far = None
    if far:
        p.shape(closed(far), WHT, lw)
    # the tail: three feathers, spread a little
    sp = 1.0 if not dive else .45
    for a, l, c in ((.34 * sp, 76, WHT), (-.22 * sp, 74, WHT), (.05, 88, COL)):
        q = at(-44, 0)
        e = polar(q, math.pi - .12 + a, l)
        n = polar((0, 0), math.pi - .12 + a + 1.57, 11)
        p.shape(curve([(q[0] + n[0] * .5, q[1] + n[1] * .5), (e[0] + n[0], e[1] + n[1]), (e[0] - (e[0] - q[0]) * -.06, e[1]), (e[0] - n[0], e[1] - n[1]), (q[0] - n[0] * .5, q[1] - n[1] * .5)], 30), c, lw * .8)
    # all of him in one line: back, crown, breast, belly
    body = [at(-60, 2), at(-44, 26), at(-16, 38), at(4, 56), at(32, 70), at(62, 62), at(76, 38), at(70, 14), at(62, -14), at(38, -42), at(4, -52), at(-30, -40), at(-52, -20)]
    if dive:
        body = [at(-66, 4), at(-44, 26), at(-12, 34), at(12, 46), at(40, 54), at(68, 42), at(78, 18), at(68, -6), at(48, -28), at(18, -42), at(-16, -42), at(-46, -24)]
    b = closed(body)
    p.shape(b, WHT, lw)
    # his cap and his back in the colour
    if dive:
        cap = [at(-60, 6), at(-42, 22), at(-12, 31), at(12, 43), at(40, 51), at(64, 40), at(72, 24), at(48, 28), at(26, 22), at(4, 10), at(-30, 4)]
    else:
        cap = [at(-54, 4), at(-41, 23), at(-15, 35), at(5, 53), at(32, 67), at(59, 59), at(71, 41), at(48, 42), at(28, 32), at(10, 14), at(-24, 4)]
    p.poly(closed(cap), COL)
    # the tuft
    for a, l in ((2.35, 30), (2.75, 24)):
        q = at(26, 66) if not dive else at(30, 50)
        p.stroke([q, polar(q, -a + .2, l * .6), polar(q, -a - (.25 if not dive else .5), l)], 12, INK, .1, .6)
    # the beak, the eye, a cheek
    if dive:
        p.shape([at(74, 28), at(116, 4), at(68, 4)], INK, 5)
        e = at(52, 18)
    else:
        p.shape([at(72, 42), at(108, 28), at(71, 20)], INK, 5)
        e = at(50, 34)
    p.blot(e, 9.5, INK, .05)
    p.blot((e[0] + 3, e[1] - 3.5), 3.2, WHT, .05)
    # the near wing, with its feathers
    if f == 0:
        w = [at(14, 10), at(8, 58), at(-14, 104), at(-46, 140), at(-54, 112), at(-68, 100), at(-62, 74), at(-66, 58), at(-48, 36), at(-32, 8), at(-8, -4)]
        qs = [(at(-46, 100), at(-24, 60)), (at(-50, 66), at(-22, 34))]
    elif f in (1, 3):
        s = 0 if f == 1 else 8
        w = [at(16, 10), at(-10, 38 + s), at(-52, 62 + s), at(-104, 66 + s), at(-94, 46 + s), at(-100, 30 + s), at(-78, 20 + s), at(-70, 4), at(-40, -8), at(-6, -12)]
        qs = [(at(-84, 44 + s), at(-46, 32 + s)), (at(-66, 18 + s), at(-34, 14 + s))]
    elif f == 2:
        w = [at(18, 14), at(-8, 14), at(-38, -14), at(-62, -58), at(-68, -96), at(-46, -88), at(-34, -98), at(-22, -78), at(-8, -80), at(2, -52), at(16, -20)]
        qs = [(at(-46, -72), at(-26, -28)), (at(-20, -64), at(-6, -26))]
    else:
        s = 0 if f == 4 else 6
        w = [at(24, 8), at(-10, 18), at(-56, 26 + s), at(-112, 40 + s), at(-98, 22 + s), at(-106, 10 + s), at(-80, 4), at(-60, -10), at(-20, -14), at(12, -10)]
        qs = [(at(-86, 22 + s), at(-40, 12)), (at(-66, 6), at(-26, 0))]
    p.shape(closed(w), COL, lw)
    for a, b2 in qs:
        p.stroke([a, ((a[0] + b2[0]) / 2 + 3, (a[1] + b2[1]) / 2), b2], 8, INK, .1, .6)
    return p


def peck(f, v):
    """tock: the beak strikes (it comes along +x) · a down feather jumps off · it hangs"""
    p = Page(200, 200, 160 + f, (100, 100))
    R = p.rng.uniform
    if f == 0:
        for a, l, w in ((-.95, 44, 17), (-.2, 34, 15), (.62, 50, 18)):
            p.dash(a, 26, 26 + l, w, INK if a != -.2 else COL, None, .15, .6)
        return p
    x, y = ((112, 66), (122, 48))[f - 1]
    b = (18, -10)[f - 1]
    p.shape(curve([(x - 30, y + 14), (x - 12, y - 14 - b * .4), (x + 20, y - 20 - b), (x + 38, y - 12 - b), (x + 22, y + 6 - b * .4), (x - 4, y + 15), (x - 30, y + 14)], 40), WHT, 8)
    p.stroke([(x - 40, y + 18), (x - 6, y - 2 - b * .2), (x + 22, y - 9 - b)], 7, INK, .2, .6)
    if f == 1:
        for a in (-1.1, .2, 1.2):
            p.dash(a, 66, 86, 12, COL if a > 1 else INK, None, .3, .5)
    return p


# --- 뿌리내리기: roots ------------------------------------------------------------------------------------------------

ROOTS = [                                              # (the way of a root: it humps up out of the ground and goes in again, its girth, twigs)
    [((4, 6), (34, -14), (66, -10), (96, 14), (132, 12), (166, 30)), 42, ((.6, .9, 38),)],
    [((-4, 6), (-30, -8), (-64, -4), (-92, 18), (-134, 8), (-172, 26)), 42, ((.55, 2.2, 40),)],
    [((0, 10), (22, 22), (26, 44), (8, 62), (22, 88)), 34, ((.5, .5, 30),)],
    [((8, -2), (40, -34), (80, -30), (112, -12), (150, -26), (186, -12)), 34, ((.6, -1.0, 34),)],
    [((-6, 8), (-34, 24), (-46, 46), (-82, 52), (-108, 72)), 33, ((.55, 1.5, 28),)],
]


def _root(p, i):
    R = p.rng.uniform
    x, y = p.c
    way, w, twigs = ROOTS[i]
    way = [(x + a + R(-2, 2), y + b + R(-1.5, 1.5)) for a, b in way]
    c = curve(way, 60)
    for u, a, l in twigs:
        q = tuple(c[int(u * 59)])
        lined(p, [q, polar(q, a - .4, l * .55), polar(q, a, l)], 13, WHT, 9, [(0, 1), (1, .15)], 30)
    pr = [(0, .25), (.05, .8), (.2, 1), (.38, .72), (.5, .74), (.62, .5), (.8, .42), (1, .1)]
    lined(p, way, w, WHT, 10, pr, 80, rough=.06)
    n = np.gradient(c, axis=0)
    n = np.c_[-n[:, 1], n[:, 0]] / np.maximum(np.hypot(*n.T), 1e-6)[:, None]
    n *= np.where(n[:, 1:] < 0, -1, 1)                 # (always downward)
    # the shaded side below in the colour, two lines of bark, a knot
    p.stroke([tuple(c[k] + n[k] * w * .24) for k in (4, 12, 21, 30)], w * .3, COL, .2, .5, .08)
    p.stroke([tuple(c[k] - n[k] * w * .12) for k in (9, 18, 28)], 8, INK, .2, .6)
    e = c[-1]
    d = math.copysign(1, e[0] - x)
    p.stroke([(e[0] - 10 * d, e[1] + 13), (e[0] + 4 * d, e[1] + 9), (e[0] + 15 * d, e[1] + 11)], 7, INK, .3, .6)      # it goes in there


def root(f, v):
    """what has come out of the ground round his feet so far: two tips feel about · one root · two · three · four · all five"""
    p = Page(430, 230, 180 + f, (212, 90))
    x, y = p.c
    if f == 0:
        lined(p, [(x + 10, y + 8), (x + 26, y - 8), (x + 46, y - 4), (x + 58, y + 10)], 20, WHT, 7, [(0, .8), (.4, 1), (1, .15)], 40)
        lined(p, [(x - 8, y + 10), (x - 22, y - 2), (x - 34, y + 3), (x - 40, y + 13)], 17, WHT, 7, [(0, .8), (.4, 1), (1, .15)], 40)
        return p
    for i in [q for q in (3, 0, 1, 4, 2) if q < f]:    # the ones behind first
        _root(p, i)
    return p


def sprout(f, v):
    """a shoot with two leaves, its foot at the anchor: three ways it nods"""
    p = Page(230, 200, 200 + f, (112, 182))
    R = p.rng.uniform
    a = (-.12, .03, .16)[f]
    at = turned(p.c, a)
    p.stroke([at(0, 0), at(5, 42), at(-1, 84)], 13, INK, .05, .1)
    for s, h, l in ((-1, 74, 62), (1, 84, 72)):
        q = at(0, h - 4)
        lf = [q, at(s * 20, h + 28), at(s * l * .74, h + 38), at(s * l, h + 26 - 8 * s * f), at(s * l * .72, h + 2), at(s * 24, h - 8)]
        p.shape(closed(lf), COL, 9)
        p.stroke([at(s * 12, h + 4), at(s * l * .7, h + 18)], 7, INK, .1, .6)
    return p


def torn(f, v):
    """he walks off and they tear: each springs up from its torn end, still in the ground with its tip · bits whirl in the air · crumbs"""
    p = Page(430, 250, 210 + f, (215, 170))
    R = p.rng.uniform
    x, y = p.c
    if f == 0:
        for s, a, b, c, w in ((1, (44, -62), (64, -20), (136, 18), 27), (-1, (40, -54), (72, -30), (142, 14), 27), (1, (96, -52), (118, -22), (176, -6), 19), (-1, (18, -14), (34, 18), (82, 44), 22)):
            q = [(x + s * a[0], y + a[1]), (x + s * b[0], y + b[1]), (x + s * (b[0] + c[0]) / 2, y + (b[1] + c[1]) / 2 + 6), (x + s * c[0], y + c[1])]
            for k in (-.55, .05, .6):                  # the fibres of the torn end
                g = -1.9 if s > 0 else -1.25
                p.stroke([q[0], polar(q[0], g + k, R(19, 28))], 9, INK, .1, .6, n=24)
            lined(p, q, w, WHT, 7.5, [(0, .8), (.12, 1), (.5, .7), (1, .1)], 60)
            p.stroke([q[0], q[1]], w * .2, COL, .3, .6)
    elif f == 1:
        for s, bx, h, a, l in ((-1, 74, 84, .7, 1), (1, 70, 96, -.5, 1.1), (-1, 142, 44, -.9, .8), (1, 146, 52, .9, .8), (1, 6, 40, 2.6, .7)):
            k = turned((x + s * bx, y - h), a)
            for g in (-8, 1, 9):
                p.stroke([k(-26 * l, g * .5), k(-44 * l, g * 1.5)], 8, INK, .1, .6, n=24)
            lined(p, [k(-28 * l, -4), k(-6, 9), k(18 * l, 6), k(40 * l, -12)], 18 * l, WHT, 7, [(0, .85), (.3, 1), (1, .1)], 40)
        for i in range(5):
            p.blot((x + (i - 2) * 58 + R(-12, 12), y - R(4, 34)), R(5, 8), INK if i % 3 else COL, .25)
    else:
        for i in range(7):
            q = (x + (i - 3) * 50 + R(-10, 10), y - R(12, 82))
            p.stroke([(q[0] - 9, q[1]), (q[0] + 9, q[1] + R(-7, 7))], R(8, 12), INK if i % 3 else COL, .3, .4, .04, n=24)
    return p


# --- 볼링 ------------------------------------------------------------------------------------------------------------

def bowl(f, v):
    """a bowling ball that rolls to +x: six turns of it, the three holes and the marble go round with it"""
    p = Page(268, 268, 230 + f)
    R = p.rng.uniform
    x, y = p.c
    r = 100
    p.shape(closed([polar(p.c, a, r * R(.985, 1.015)) for a in np.linspace(0, TAU, 16, endpoint=False)]), COL, 9.5)
    th = TAU * f / 6

    def ps(la, lo):                                    # a spot of the ball: across the way, round the way -> where one sees it
        lo += th
        return (x + math.sin(lo) * math.cos(la) * r * .97, y + math.sin(la) * r * .97, math.cos(lo) * math.cos(la))
    # white veins in it
    for la0, lo0, ln, wob, w in ((-.55, .6, 2.4, .34, 17), (.62, 2.2, 2.1, .3, 14), (.05, 3.7, 2.0, .5, 19), (-.95, 4.4, 1.3, .2, 10)):
        run = []
        for t in np.linspace(0, 1, 26):
            q = ps(la0 + wob * math.sin(t * 5 + la0 * 4), lo0 + ln * t)
            if q[2] > .12:
                run.append(q[:2])
            else:
                if len(run) > 4:
                    p.stroke(run[::3] + [run[-1]], w, WHT, .5, .5, .12)
                run = []
        if len(run) > 4:
            p.stroke(run[::3] + [run[-1]], w, WHT, .5, .5, .12)
    # the holes for the fingers
    for la, lo, s in ((0, 0, 1.12), (.27, .46, 1), (-.27, .46, 1)):
        q = ps(la, lo)
        if q[2] > .1:
            p.blot(q[:2], 14 * s, INK, .05, max(q[2], .3), 1.57)
    p.stroke(ring_pts((x - 3, y - 3), 84, 20, 76), 9, INK, .3, .5, .06)
    return p


def gloss(f, v):
    """the light on something round and polished"""
    p = Page(130, 110, 250, (55, 45))
    p.stroke([(18, 66), (32, 36), (64, 20)], 22, WHT, .3, .4, .06)
    p.blot((88, 20), 9, WHT, .1)
    return p


def pin(f, v):
    """a bowling pin: upright · seen a little from above, two short strokes of the turn beside it"""
    p = Page(210, 296, 256 + f, (105, 152))
    at = turned(p.c, 0.0)
    J = lambda: p.rng.uniform(-1.5, 1.5)
    side = [(0, 112), (19, 107), (27, 88), (21, 66), (15, 48), (20, 26), (36, -4), (42, -38), (34, -76), (24, -98)]
    out = [at(a + J(), b + J()) for a, b in side] + [at(-a + J(), b + J()) for a, b in side[:0:-1]]
    p.shape(closed(out), WHT, 10.5)
    for h, k in ((62, 19.5), (44, 15)):
        p.stroke([at(-k, h + 2), at(0, h - 5), at(k, h + 1)], 12, COL, .05, .05, .05)
    p.stroke([at(-21, 74), at(-15, 50), at(-20, 24)], 10, INK, .1, .1, .05)
    p.stroke([at(22, -8), at(27, -38), at(20, -74)], 9, INK, .3, .5, .05)
    if f == 1:
        for s in (-1, 1):
            p.stroke([at(s * 62, 74 * s - 10), at(s * 76, 40 * s), at(s * 70, 4 * s + 6)], 12, INK, .3, .6)
    return p


def tok(f, v):
    """wood on wood: two hard short strokes · they part, a chip between · specks (away along +x)"""
    p = Page(250, 230, 262 + 10 * v + f, (70, 115))
    R = p.rng.uniform
    s = -1 if v else 1
    if f == 0:
        p.dash(-.7 * s, 30, 104, 24, INK, None, .12, .5)
        p.dash(.34 * s, 34, 88, 20, INK, None, .12, .5)
    elif f == 1:
        p.dash(-.62 * s, 66, 118, 17, INK, None, .3, .6)
        p.dash(.8 * s, 56, 100, 14, INK, None, .3, .6)
        k = turned((158, 115 - 6 * s), .5 * s)
        p.shape([k(-19, -7), k(-9, 11), k(16, 8), k(21, -5), k(3, -13)], WHT, 7)
    else:
        for a, r0 in ((-.8, 116), (.1, 128), (.9, 104)):
            p.drop(polar(p.c, a * s, r0 if a != .1 else 138), a * s, R(14, 20), R(8, 11), COL if a == .1 else INK)
    return p


# --- 큰 망치 -------------------------------------------------------------------------------------------------------------

def _mallet(p, at, sq=1.0, bend=0.0, wob=0):
    """a big wooden mallet, its grip at (0, 0), its head round (0, 208): the round face it strikes with looks to +x"""
    J = lambda k=2: p.rng.uniform(-k, k)
    # the shaft: a little bent, thicker where it goes in, bound with cloth where one holds it
    shaft = [at(-6, -30), at(-3 + bend * .4, 70), at(bend, 150)]
    p.stroke([(x + 3, y + 3) for x, y in shaft], 46, INK, press=[(0, .86), (1, 1)], rough=.03)
    p.stroke(shaft, 27, WHT, press=[(0, .84), (1, 1)], rough=.03)
    p.stroke([at(-6, -27), at(-4 + bend * .2, 34)], 29, COL, press=[(0, 1), (1, 1)], rough=.03)
    for h in (-12, 8, 26):
        p.stroke([at(-20, h - 8), at(0, h), at(14, h + 7)], 8, INK, .1, .1)
    # the head: a barrel, two hoops
    L, H = 100 * sq, 62 / sq ** .5
    o = 208
    top = [at(-L, o + H * .82 + J()), at(-L * .5, o + H + J()), at(0, o + H * 1.05), at(L * .5, o + H + J()), at(L * .92, o + H * .84)]
    bot = [at(L * .92, o - H * .84), at(L * .5, o - H + J()), at(0, o - H * 1.05), at(-L * .5, o - H + J()), at(-L, o - H * .82 + J())]
    back = [at(-L - 9, o - H * .3), at(-L - 10, o + H * .3)]
    out = np.vstack([curve(top, 40), curve(bot, 40), curve([bot[-1]] + back + [top[0]], 20)])
    p.shape(out, WHT, 11)
    for u in (-.56, .5):                               # the hoops in the colour
        a = [at(L * u + k * 7, o + H * 1.0 * math.cos(t) + 0) for k, t in ((-1.4, 0), (-2.2, 1.0), (-2.2, 2.1), (-1.4, math.pi))]
        p.stroke(a, 27, COL, .02, .02, .04)
        for d in (-15, 15):
            p.stroke([(x + (at(d, 0)[0] - at(0, 0)[0]), y + (at(d, 0)[1] - at(0, 0)[1])) for x, y in a], 7, INK, .05, .05, .05)
    # the grain of the wood
    for u, h, l in ((-.18, .5, 26), (.1, -.1, 30), (-.2, -.5, 22)):
        p.stroke([at(L * u - l / 2, o + H * h), at(L * u, o + H * h + 4), at(L * u + l, o + H * h)], 8, INK, .2, .6)
    # the face, with the rings of the tree
    face = [at(L * .95 + math.cos(a) * 21, o + math.sin(a) * H * .9 + J(1)) for a in np.linspace(0, TAU, 13, endpoint=False)]
    p.shape(closed(face), WHT, 10)
    p.stroke([at(L * .95 + math.cos(a) * 11, o + math.sin(a) * H * .52) for a in np.linspace(.6 + wob, 5.8 + wob, 12)], 7.5, INK, .2, .3)
    p.stroke([at(L * .95 - 1, o - 9), at(L * .95 + 1, o + 9)], 8, INK, .3, .4)


def hammer(f, v):
    """a mallet, its grip at the anchor, its head up (-y), it strikes to +x: raised · raised, drawn again · the smear of the swing ·
    it lands: short and thick, the shaft bends, splinters"""
    if f < 2:
        p = Page(330, 400, 300 + f, (150, 330))
        _mallet(p, turned(p.c, 0.0), 1.0, (0, -9)[f], (0, 1.2)[f])
        return p
    if f == 2:                                         # (its head is at the end of a wide torn bow that comes from behind)
        p = Page(480, 400, 302, (300, 330))
        c = p.c
        R = p.rng.uniform
        p.stroke(ring_pts(c, 206, 196, 268), 112, INK, press=[(0, .02), (.3, .5), (.7, .9), (1, .96)], rough=.05, n=120)
        p.stroke(ring_pts(c, 208, 206, 266), 88, COL, press=[(0, .02), (.3, .45), (.7, .9), (1, .96)], rough=.06, n=120)
        for i in range(9):
            r = 206 + (i - 4) * 11 + R(-3, 3)
            a = R(196, 214)
            p.stroke(ring_pts(c, r, a, a + R(24, 46)), R(4, 8), OFF, .5, .5, .05, n=50)
        for r, a, b in ((236, 214, 256), (186, 224, 258)):
            p.stroke(ring_pts(c, r, a, b), 12, WHT, .6, .3, .06)
        at = turned(c, 0.0)
        shaft = [at(-6, -30), at(-22, 60), at(-6, 160)]
        p.stroke(shaft, 42, INK, .05, .05, .03)
        p.stroke(shaft, 25, WHT, .05, .05, .03)
        p.stroke(shaft[:2], 24, COL, .1, .2, .03)
        hd = [at(-24, 268), at(20, 274), at(84, 268), at(98, 208), at(86, 150), at(24, 142), at(-22, 148)]
        p.shape(curve(hd, 60), WHT, 11)
        p.stroke([at(40, 270), at(50, 208), at(40, 146)], 26, COL, .02, .02, .04)
        p.stroke([at(24, 270), at(34, 208), at(25, 146)], 7, INK, .05, .05)
        p.stroke([at(57, 270), at(68, 208), at(57, 146)], 7, INK, .05, .05)
        return p
    p = Page(330, 460, 303, (150, 380))
    at = turned(p.c, 0.0)
    _mallet(p, at, .84, 24, 2.0)
    for h, a, l in ((302, .7, 42), (322, 1.3, 36), (112, -.6, 40), (90, -1.2, 34)):      # splinters off the rim of the face
        q = at(86, h)
        p.dash(-a, 0, l, 15, INK if h != 322 else COL, q, .15, .6)
    return p


def thump(f, v):
    """the floor after a heavy blow (radius 1 = how far it is felt): it is swept bare to both sides and what lay about hops · hangs
    in the air and turns · falls back · the last crumbs"""
    p = Page(500, 360, 310 + f, (250, 245))
    R = p.rng.uniform
    x, y = p.c
    if f < 2:
        for s in (-1, 1):
            for b, a, l, w in ((-44, 96, 78, 17), (-8, 112, 104, 25), (34, 104, 92, 20), (66, 70, 60, 14)):
                a += 34 * f
                l *= (1, .62)[f]
                p.stroke([(x + s * a, y + b), (x + s * (a + l * .5), y + b * 1.12 - 5), (x + s * (a + l), y + b * 1.2 - 2)], w * (1, .6)[f], INK if b != -8 else COL, .1, .7, .06, dry=.2 * f)
    #        where on the floor, how high, how big, how round it is (paper for the three big ones)
    lumps = ((-158, -8, 58, 1.35, 1), (-112, -50, 104, .6, 0), (-46, -60, 128, 1.05, 1), (52, -64, 84, .5, 0), (92, -46, 122, .72, 0), (150, -22, 72, 1.5, 1), (126, 44, 34, .55, 0), (-96, 48, 40, .7, 0))
    if f == 3:
        for i, (u, b, h, k, big) in enumerate(lumps):
            p.stroke([(x + u * 1.14 - 9, y + b + 2), (x + u * 1.14, y + b - 3), (x + u * 1.14 + 10, y + b + 2)], 9 * min(k, 1.1), COL if i % 3 == 1 else INK, .3, .4, .04, n=22)
        return p
    for i, (u, b, h, k, big) in enumerate(lumps):
        q = (x + u * (1, 1.08, 1.13)[f], y + b - h * (.55, 1, .3)[f] - 6)
        at = turned(q, i * 1.3 + f * (.9 - .3 * k), k * 1.1)
        J = lambda: R(-3, 3)
        if big:                                        # a clod: a broken edge below, a crest of floor on top
            p.shape([at(-20 + J(), -4), at(-15, 9 + J()), at(1, 13 + J()), at(19 + J(), 7), at(22, -3), at(11, -9 + J()), at(5, -5), at(-3, -15 + J()), at(-9, -8)], WHT, 7)
            p.stroke([at(-13, 4), at(2, 7), at(15, 2)], 9 * k, COL, .2, .4, .06, n=30)
        else:
            p.stroke([at(-17, -3 + J()), at(0, 3), at(17, -2 + J())], 21 * k, COL if i % 3 == 1 else INK, .35, .5, .12, n=24)
        if f == 0:                                     # the way up
            p.stroke([(q[0] - 3, q[1] + 26), (q[0] - 1, q[1] + 34 + h * .22)], 10, INK, .1, .7, n=24)
    return p


# --- 시작이 반 ----------------------------------------------------------------------------------------------------------

def band(f, v):
    """a headband tied round a head of radius 1 that looks to +x: its two ends fly behind (four) · they hang and stir (three)"""
    p = Page(620, 400, 330 + f, (420, 180))
    x, y = p.c
    R = p.rng.uniform
    lw = 16
    at = turned(p.c, 0.0)
    kn = at(-100, 20)
    ph = f * TAU / 4
    for i in range(2):
        if f < 4:
            l, lift, w = ((228, 34, 46), (186, -26, 42))[i]
            pts = [kn] + [(kn[0] - l * t, kn[1] - lift * t * (1.2 - t * .4) + math.sin(ph + i * 1.9 - t * 4.6) * 30 * t) for t in (.22, .44, .66, .86, 1.0)]
        else:
            s = (f - 5) * 12
            l, w = ((150, 44), (118, 40))[i]
            pts = [kn, (kn[0] - 26 - 16 * i, kn[1] + 18), (kn[0] - 34 - 26 * i + s * .4, kn[1] + l * .5), (kn[0] - 24 - 34 * i + s, kn[1] + l * .8), (kn[0] - 34 - 40 * i + s * 1.6, kn[1] + l)]
        c = curve(pts, 40)
        d = np.gradient(c, axis=0)
        d /= np.maximum(np.hypot(*d.T), 1e-6)[:, None]
        n = np.c_[-d[:, 1], d[:, 0]]
        ww = (np.linspace(.5, 1.0, 40) * w / 2 * (1 + .12 * np.sin(np.linspace(0, 7, 40) + ph)))[:, None]
        a, b = c + n * ww, c - n * ww
        e = c[-1] - d[-1] * w * .42                    # the end is cut to a swallow's tail
        p.shape(np.vstack([a, [tuple(e)], b[::-1]]), COL, lw)
        k = 21 + 5 * i
        p.stroke([tuple(c[10]), tuple(c[k]), tuple(c[33])], 10, INK if i else WHT, .3, .5, .05)
    # round the forehead: wider in front, lower at the back
    up = [at(94, 58), at(62, 82), at(14, 88), at(-44, 74), at(-98, 40)]
    dn = [at(-103, 2), at(-46, 30), at(12, 42), at(64, 34), at(101, 12)]
    p.shape(np.vstack([curve(up, 40), curve(dn, 40)]), COL, lw)
    p.stroke([at(-66, 52), at(-10, 68), at(40, 66)], 11, WHT, .3, .5, .05)
    p.stroke([at(66, 66), at(74, 48), at(72, 32)], 9, INK, .2, .5)
    p.stroke([at(-72, 24), at(-60, 38), at(-58, 50)], 9, INK, .2, .5)
    # the knot
    p.shape(closed([at(-90, 36), at(-104, 46), at(-128, 38), at(-136, 16), at(-122, -6), at(-100, -6), at(-88, 10)]), COL, lw)
    p.stroke([at(-104, 28), at(-114, 14), at(-110, 2)], 10, INK, .2, .5)
    return p


# --- 주먹세례 -----------------------------------------------------------------------------------------------------------

def fist(f, v):
    """a bare fist that comes along +x with its sleeve: the smear of it · it is there · it is there (the blow shakes it) · it is
    drawn back, small and tired. two hands: seen from the thumb, seen from the back of the hand"""
    p = Page(420, 250, 350 + 10 * v + f, (265, 125))
    R = p.rng.uniform
    J = lambda k=2: R(-k, k)
    lw = 10.5
    s = (1.24, 1.0, 1.04, .8)[f]
    q = 1.0 if f else .82

    def at(a, b):
        return (p.c[0] + a * s, p.c[1] - b * q * (1 if f != 3 else .8) + (6 if f == 3 else 0))
    if f == 0:                                         # what the eye keeps of the way
        for b, l, w, c in ((52, 128, 18, INK), (20, 168, 30, COL), (-16, 176, 24, INK), (-50, 120, 17, INK)):
            p.stroke([at(-44 - l * .8, b * .72), at(-90, b * .9), at(-40, b)], w, c, .8, .12, .06, dry=.3)
    # the sleeve
    if f:
        l = (0, 104, 98, 90)[f]
        p.shape([at(-52, 36), at(-l, 44 + J()), at(-l - 10, 10), at(-l + 2, -12), at(-l - 8, -44 + J()), at(-52, -36)], COL, lw)
        p.stroke([at(-l + 14, 30), at(-l + 26, 8)], 8, INK, .2, .6)
    if v == 0:
        # from the thumb's side: the fingers rolled up in front, the thumb laid over them from below
        body = [at(-58, 40), at(-22, 57 + J()), at(22, 60 + J()), at(54, 50), at(67, 30), at(60, 17), at(71, 5), at(62, -9), at(66, -26), at(52, -46), at(16, -56 + J()), at(-26, -50 + J()), at(-56, -36)]
        p.shape(closed(body), WHT, lw)
        for b, l in ((17, 34), (-8, 30)):
            p.stroke([at(62, b), at(62 - l * .5, b + 2), at(62 - l, b - 3)], 8.5, INK, .05, .4)
        th = curve([at(-40, -8), at(-14, 8), at(14, 12), at(40, 2), at(52, -14), at(44, -30), at(26, -30), at(6, -22), at(-14, -34)], 40)
        p.poly(th, WHT)
        p.stroke([tuple(q) for q in th[::4]], 9.5, INK, .2, .2, .04)
        p.stroke([at(38, -8), at(45, -17)], 6, INK, .3, .5)
    else:
        # from the back of the hand: knuckles like four hills in front
        body = [at(-58, 38), at(-20, 54 + J()), at(30, 56), at(56, 50), at(68, 38), at(58, 28), at(73, 14), at(61, 1), at(73, -13), at(59, -25), at(65, -40), at(46, -54), at(0, -56 + J()), at(-56, -38)]
        p.shape(curve(body + [body[0]], 100), WHT, lw)
        for b in (27, 1, -25):
            p.stroke([at(58, b), at(38, b - 1), at(14, b - 3)], 8.5, INK, .05, .5)
        p.stroke([at(-34, 30), at(-18, 38), at(4, 40)], 8, INK, .3, .5)
    if f == 2:
        for a, l in ((.62, 40), (.0, 34), (-.62, 42)):
            p.dash(a, 92, 92 + l, 16, INK if a else COL, None, .15, .6)
    if f == 3:
        for b in (-1, 1):
            p.stroke([at(-20, b * 84), at(8, b * 90), at(32, b * 82)], 9, INK, .4, .5)
    return p


# --- 도움닫기 -----------------------------------------------------------------------------------------------------------

def legs(f, v):
    """he runs so fast (to +x, his hip at the anchor, radius 1 = down to the floor) that he has more legs than two: three
    drawings; first hand: three more, second: six more"""
    p = Page(370, 230, 380 + f + 10 * v, (190, 46))
    R = p.rng.uniform
    h = p.c
    #        the knee, the heel, which way the shoe points
    all6 = [((44, 46), (92, 66), .1), ((-10, 62), (-70, 84), .9), ((24, 62), (34, 122), .12), ((-30, 54), (-98, 40), 1.35), ((52, 30), (78, 92), .3), ((2, 66), (-34, 118), .5)]
    k = f * .33
    some = all6[f::2] if v == 0 else all6
    for i, (kn, he, a) in enumerate(some):
        s = 1 + .1 * math.sin(i * 2.2 + f * 2.1)
        kn = (h[0] + kn[0] * s + R(-5, 5), h[1] + kn[1] + R(-4, 4))
        he = (h[0] + he[0] * s + (f - 1) * 7, h[1] + he[1] + R(-5, 5))
        c = COL if (i + f) % 3 == 1 else INK
        p.stroke([(h[0] + (kn[0] - h[0]) * .35, h[1] + (kn[1] - h[1]) * .35), kn, he], 13, c, .7, .1, .07, dry=.3, n=70)
        at = turned(he, -a)
        p.shape(closed([at(-13, 6), at(-2, 11), at(14, 4), at(32, 0), at(36, -8), at(26, -12), at(-8, -12), at(-16, -4)], 40), c, 5)
        p.stroke([at(-6, -12), at(12, -13), at(32, -11)], 6, WHT, .1, .1, .04, n=24)
    return p


def sole(f, v):
    """the sole of a shoe, toe to +x: it comes down (only its edge) · its whole print · the print goes on without him, in stripes · scraps"""
    p = Page(420, 230, 390 + f, (200, 115))
    R = p.rng.uniform
    J = lambda k=2: R(-k, k)
    x, y = p.c
    at = turned(p.c, 0.0)
    if f == 0:
        p.shape(closed([at(-60, 34), at(-20, 40), at(40, 52), at(84, 40), at(96, 0), at(82, -40), at(36, -46), at(-24, -34), at(-62, -30), at(-74, 2)]), INK, 7)
        p.stroke([at(-44, 8), at(10, 6), at(60, 14)], 26, WHT, .4, .4, .08)
        for b, l in ((66, 66), (-62, 72)):
            p.stroke([at(-40, b), at(10, b * 1.12), at(10 + l, b * 1.1)], 13, INK, .4, .5)
        return p
    def bar(u, h, w, col, dry=0.0):                    # one rib of the tread: a wavy bar right across
        p.stroke([at(u - 7, h), at(u + 5, h * .4), at(u - 5, -h * .4), at(u + 6, -h)], w, col, .06, .1, .06, dry=dry, n=50)
    if f == 1:
        # the ball of the foot, and the heel for itself
        ball = [at(-44, 30), at(-6, 42), at(46, 60 + J()), at(96, 58), at(134, 30), at(140, -10), at(114, -44), at(66, -56 + J()), at(14, -46), at(-34, -34), at(-50, -2)]
        heel = [at(-146, 30), at(-122, 47 + J()), at(-88, 42), at(-72, 24), at(-74, -18), at(-92, -42), at(-128, -44), at(-150, -14)]
        p.shape(closed(ball), WHT, 11)
        p.shape(closed(heel), WHT, 11)
        for u, h, w, c in ((-20, 20, 14, INK), (16, 30, 19, COL), (54, 40, 21, INK), (92, 38, 19, COL)):
            bar(u, h, w, c)
        for u, h, c in ((-128, 22, INK), (-98, 22, COL)):
            bar(u, h, 16, c)
        return p
    if f == 2:
        for u, h, w, c in ((-108, 32, 17, INK), (-70, 26, 12, COL), (-4, 30, 15, INK), (42, 44, 21, COL), (92, 48, 23, INK), (138, 34, 15, COL)):
            bar(u, h, w, c, .35)
        for b in (-1, 1):
            p.stroke([at(-150, 60 * b), at(-40, 70 * b), at(40, 72 * b)], 11, INK, .6, .3, .07, dry=.4)
        return p
    for i, (u, b) in enumerate(((40, 38), (92, -30), (120, 26), (158, -4), (174, 40))):
        p.stroke([at(u - 6, b + 12), at(u + 6, b), at(u - 4, b - 12)], R(10, 15), (INK, COL)[i % 2], .2, .3, .06, n=30)
    return p


BOOK = {
    "b_ball": (small(ball, .32), 4, 1, False),
    "b_hop": (small(hop, .5), 2, 1, True),
    "b_bird": (small(bird, .4), 6, 1, False),
    "b_peck": (small(peck, .34), 3, 1, False),
    "b_root": (small(root, .5), 6, 1, False),
    "b_sprout": (small(sprout, .34), 3, 1, False),
    "b_torn": (small(torn, .42), 3, 1, False),
    "b_bowl": (small(bowl, .44), 6, 1, False),
    "b_gloss": (small(gloss, .4), 1, 1, False),
    "b_pin": (small(pin, .3), 2, 1, False),
    "b_tok": (small(tok, .36), 3, 2, False),
    "b_hammer": (small(hammer, .5), 4, 1, False),
    "b_thump": (small(thump, .5), 4, 1, False),
    "b_band": (small(band, .24), 7, 1, False),
    "b_fist": (small(fist, .3), 4, 2, False),
    "b_legs": (small(legs, .4), 3, 2, False),
    "b_sole": (small(sole, .42), 4, 1, False),
}
