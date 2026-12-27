"""The second half of the prisms (src/augments/prisms_look.gd from 튕기는 평타 on, prisms_play_look.gd, growth.gd).
One thing each, several different drawings of it."""
import brush
from brush import *
from toys_prisms import closed, turned


M = 26                                                 # empty px round every page, so that nothing is cut off by its edge


class Page(brush.Page):
    def __init__(s, w, h=None, seed=1, c=None, r=100.0, strip=False):
        s.m = 0 if strip else M
        c = c or (w / 2.0, (h or w) / 2.0)
        super().__init__(w + 2 * s.m, (h or w) + 2 * s.m, seed, c, r)

    def poly(s, pts, col):
        super().poly(np.asarray(pts, float) + s.m, col)

    def _fat(s, pts, g, col):
        super()._fat(np.asarray(pts, float) + s.m, g, col)


def small(fn, k):
    """The same drawing kept at k of its size: things that are small in the game need no big picture."""
    def out(f, v):
        p = fn(f, v)
        w, h = p.w, p.h
        p.w, p.h = round(w * k), round(h * k)
        p.im = p.im.resize((p.w * SS, p.h * SS), Image.LANCZOS)
        p.c, p.r = ((p.c[0] + p.m) * k, (p.c[1] + p.m) * k), p.r * k
        return p
    return out


def lined(p, pts, w, fill=WHT, lw=8.0, press=None, n=90, line=INK, rough=.05):
    """a limb: a tapering stroke in `fill` inside a contour that is heavier below"""
    pr = press or [(0, 1), (.6, .72), (1, .12)]
    p.stroke([(x + lw * .22, y + lw * .3) for x, y in pts], w + 2 * lw, line, press=pr, n=n, rough=rough)
    p.stroke(pts, w + 1.7 * lw, line, press=pr, n=n, rough=rough)
    q = pts[:-1] + [(pts[-2][0] * .18 + pts[-1][0] * .82, pts[-2][1] * .18 + pts[-1][1] * .82)]
    p.stroke(q, w, fill, press=pr, n=n, rough=rough)


def limb(pts, w0, w1, n=40):
    """the outline of a finger: along pts, w0 thick where it begins (open there), w1 before its round end"""
    c = curve(pts, n)
    d = np.gradient(c, axis=0)
    d /= np.maximum(np.hypot(*d.T), 1e-6)[:, None]
    m = np.c_[-d[:, 1], d[:, 0]]
    w = np.linspace(w0, w1, n)[:, None] / 2
    t = math.atan2(d[-1][1], d[-1][0])
    end = [polar(c[-1], t + a, w1 / 2) for a in np.linspace(-math.pi / 2, math.pi / 2, 12)]
    return np.vstack([c - m * w, end, (c + m * w)[::-1]])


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
    p = Page(L, H, 120 + f, strip=True)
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


def _bit(p, pts, w, hairs):
    """a length of root: thick where it tore, wavy, with thin rootlets that leave it"""
    q = curve(pts, 40)
    for t, a, l in hairs:                              # (where along it, which way from its own way, how long)
        i = int(t * (len(q) - 2))
        d = math.atan2(q[i + 1][1] - q[i][1], q[i + 1][0] - q[i][0])
        lined(p, [tuple(q[i]), polar(q[i], d + a, l * .55), polar(q[i], d + a * .45, l)], w * .5, WHT, 6, [(0, .9), (1, .1)], 24)
    lined(p, pts, w, WHT, 7, [(0, 1), (.3, .85), (.65, .55), (1, .08)], 60)
    g = math.atan2(q[0][1] - q[3][1], q[0][0] - q[3][0])
    for k, l in ((-.5, .8), (.08, 1.15), (.55, .7)):   # it tore: fibres stand out of the end
        p.stroke([polar(q[0], g + 2.2 * k, w * .3), polar(q[0], g + k, w * l + 7)], 6.5, INK if k else COL, .1, .6, n=20)


def torn(f, v):
    """he walks off and they tear: each whips up from its torn end, still in the ground with its tip · bits whirl in the air · crumbs"""
    p = Page(430, 250, 210 + f, (215, 170))
    R = p.rng.uniform
    x, y = p.c
    if f == 0:
        for z, w, h in (([(40, -96), (52, -58), (84, -30), (112, -14), (164, 14)], 19, ((.35, -1.0, 40), (.6, 1.0, 38))),
                        ([(-28, -80), (-44, -44), (-74, -20), (-104, -4), (-150, 16)], 19, ((.34, 1.0, 38), (.62, -1.0, 38))),
                        ([(104, -78), (120, -44), (152, -22), (192, -4)], 14, ((.45, -1.0, 30),)),
                        ([(-98, -70), (-112, -38), (-146, -16), (-188, 0)], 14, ((.5, 1.0, 30),))):
            _bit(p, [(x + a, y + b) for a, b in z], w, h)
    elif f == 1:
        for bx, h, a, l in ((-74, 88, .5, 1), (70, 100, -2.5, 1.05), (-146, 44, 2.2, .75), (146, 52, -.7, .78), (4, 38, 2.9, .72)):
            k = turned((x + bx, y - h), a, l)
            _bit(p, [k(-46, 10), k(-16, -4), k(14, 2), k(34, -8), k(60, 6)], 17 * l, ((.36, 1.0, 34 * l), (.6, -1.0, 32 * l)))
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
    # the head: narrow where the shaft goes through and comes out on top, broad at both ends, the end that strikes painted
    L, H = 100 * sq, 60 / sq ** .5
    o = 208
    p.shape([at(-20, o + H * .5), at(-17 + J(), o + H * 1.02), at(2, o + H * 1.12), at(20 + J(), o + H * .98), at(20, o + H * .5)], WHT, 10)
    p.stroke([at(-4, o + H * .78), at(4, o + H * 1.04)], 8, INK, .2, .3)
    top = [at(-L, o + H * .94 + J()), at(-L * .74, o + H * .97), at(-L * .3, o + H * .74 + J()), at(L * .16, o + H * .72), at(L * .6, o + H * .98 + J()), at(L * .95, o + H * 1.04)]
    bot = [at(L * .95, o - H * 1.04), at(L * .6, o - H * .98 + J()), at(L * .16, o - H * .72), at(-L * .3, o - H * .74 + J()), at(-L * .74, o - H * .97), at(-L, o - H * .94 + J())]
    back = [at(-L - 8, o - H * .4), at(-L - 9, o + H * .3)]
    p.shape(np.vstack([curve(top, 60), curve(bot, 60), curve([bot[-1]] + back + [top[0]], 20)]), WHT, 11)
    paint = [at(L * .5, o + H * .8), at(L * .93, o + H * .94), at(L * .93, o - H * .94), at(L * .5, o - H * .8), at(L * .57, o - H * .4), at(L * .46, o - H * .05), at(L * .56, o + H * .42)]
    p.poly(paint, COL)
    # cloth wound round it where the shaft goes in; two chips in the wood
    p.stroke([at(-4, o - H * .68), at(-9, o), at(-4, o + H * .68)], 40, COL, .02, .02, .03)
    for h in (-.44, -.02, .4):
        p.stroke([at(-29, o + H * (h - .13)), at(-6, o + H * h), at(21, o + H * (h + .17))], 9, INK, .12, .12, .05)
    for u, h, l in ((-.74, .34, 24), (-.8, -.42, 30)):
        p.stroke([at(L * u - l / 2, o + H * h), at(L * u, o + H * h + 4), at(L * u + l, o + H * h)], 8, INK, .2, .6)
    # the face, with the rings of the tree
    face = [at(L * .95 + math.cos(a) * 21, o + math.sin(a) * H * 1.02 + J(1)) for a in np.linspace(0, TAU, 13, endpoint=False)]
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
        p.shape([at(-14, 250), at(-10, 288), at(14, 290), at(20, 250)], WHT, 10)
        hd = [at(-28, 262), at(10, 252), at(44, 266), at(88, 272), at(100, 208), at(88, 144), at(44, 150), at(10, 162), at(-28, 152)]
        p.shape(curve(hd, 80), WHT, 11)
        p.poly(curve([at(52, 262), at(86, 266), at(94, 208), at(86, 150), at(52, 154), at(60, 208)], 60), COL)
        p.stroke([at(4, 164), at(8, 208), at(4, 250)], 34, COL, .02, .02, .03)
        for h in (178, 206, 234):
            p.stroke([at(-15, h - 8), at(4, h), at(24, h + 10)], 9, INK, .12, .12, .05)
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
            for b, a, l, w in ((-26, 112, 100, 13), (12, 122, 122, 17), (50, 100, 84, 12)):
                a += 38 * f
                l *= (1, .6)[f]
                p.stroke([(x + s * a, y + b), (x + s * (a + l * .5), y + b * 1.12 - 5), (x + s * (a + l), y + b * 1.2 - 2)], w * (1, .7)[f], INK if b != 12 else COL, .1, .7, .06, dry=.25 + .2 * f)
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
            p.stroke([at(-15, -3 + J()), at(0, 3), at(15, -2 + J())], 17 * k, COL if i != 4 else INK, .35, .5, .12, n=24)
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
    """the sole of a shoe, toe to +x: it comes down · its whole print · the print goes on without him, in stripes · scraps"""
    p = Page(420, 230, 390 + f, (200, 115))
    R = p.rng.uniform
    J = lambda k=2: R(-k, k)
    x, y = p.c
    at = turned(p.c, 0.0)
    if f == 0:
        at = turned(p.c, 0.0, .8)
        for b in (-1, 1):
            p.stroke([(x - 70, y + 74 * b), (x + 6, y + 80 * b), (x + 92, y + 74 * b)], 12, COL, .5, .4)
    def bar(u, h, w, col, dry=0.0):                    # one rib of the tread: a wavy bar right across
        p.stroke([at(u - 7, h), at(u + 5, h * .4), at(u - 5, -h * .4), at(u + 6, -h)], w, col, .06, .1, .06, dry=dry, n=50)
    if f < 2:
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


# --- 별 다섯 개 ----------------------------------------------------------------------------------------------------------

STARS = (   # the five of them were cut out by hand, in a hurry: how far each point goes, where it stands, how fat it is
    ((96, 82, 100, 88, 78), (0, -.12, .08, .05, -.10), .60, -.10),
    ((112, 90, 76, 94, 86), (.10, .02, -.14, .10, .06), .55, .06),
    ((90, 104, 92, 84, 100), (-.08, .10, 0, -.12, .04), .66, .02),
    ((84, 88, 98, 104, 92), (.12, -.10, .06, 0, -.10), .58, -.05),
    ((100, 78, 90, 96, 106), (-.04, .14, -.06, .08, 0), .62, .10))


def star(f, v):
    """a fat star cut out of gold paper and stuck up there, five of them and no two alike (a hand each), with a face: it is pressed on,
    flat, one point still up · it sits · it laughs, all five are together"""
    p = Page(300, 290, 420 + 10 * v + f, (150, 150))
    R = p.rng.uniform
    c = p.c
    far, off, fat, rot = STARS[v]
    k = (1.12, 1.0, 1.05)[f]
    q = []
    for i in range(5):
        a = -math.pi / 2 + rot + TAU * i / 5 + off[i]
        b = -math.pi / 2 + rot + TAU * (i + .5) / 5 + (off[i] + off[(i + 1) % 5]) / 2
        r = far[i] * k * (.9 if f == 0 and i == 1 else 1)
        for d, m in ((-.13, .90), (0, 1.0), (.13, .91)):    # the points are blunt: scissors, not a ruler
            q.append(polar(c, a + d, r * m + R(-1.5, 1.5)))
        q.append(polar(c, b, 96 * k * fat + R(-2, 2)))
    o = closed(q, 200)
    p.shape(o, COL, 11)
    # a paper edge that catches the light, on one side only
    a0 = -math.pi / 2 + rot + TAU * 4 / 5 + off[4]
    p.stroke([polar(c, a0 - .12, far[4] * k * .70), polar(c, a0 + .34, 58 * k), polar(c, -math.pi / 2 + rot - .16, far[0] * k * .62)], 10, WHT, .4, .4, .07, n=40)
    at = turned((c[0], c[1] + 4), rot * .8)
    if f == 2:
        for s in (-1, 1):
            p.stroke([at(s * 27 - 11, 2), at(s * 27, 15), at(s * 27 + 11, 2)], 9.5, INK, .15, .15, n=24)
        p.poly_ink(closed([at(-20, -12), at(0, -15), at(20, -12), at(11, -33), at(-9, -34)], 50), WHT, 7)
    else:
        for s in (-1, 1):
            p.blot(at(s * (22 + v % 3 * 2), 10 + (4 if (v + (s > 0)) % 3 == 0 else 0)), 8.5, INK, .08, 1.25, 1.57)
        m = ((-17, -14, 2, -24, 18, -12), (-12, -18, 2, -20, 15, -16), (-16, -12, 0, -26, 16, -13), (-10, -20, 4, -19, 14, -13), (-17, -16, -2, -22, 13, -18))[v]
        if f == 0:
            p.blot(at(1, -20), 9, INK, .1)
        else:
            p.stroke([at(*m[0:2]), at(*m[2:4]), at(*m[4:6])], 8.5, INK, .2, .2, n=30)
    if f == 0:                                         # slapped on
        for a, l in ((-.35, 24), (.5, 20), (2.5, 24), (3.5, 22)):
            p.dash(a, 112, 112 + l, 13, INK, c, .15, .7)
    return p


def comet(f, v):
    """one of the stars runs home (+x), its eyes shut, the paper crumpled by the speed: two drawings"""
    p = Page(380, 230, 480 + f, (250, 115))
    c = p.c
    R = p.rng.uniform
    for b, l, w, col in ((-34, 70, 15, INK), (-8, 128, 26, COL), (22, 96, 20, COL), (44, 60, 14, INK)):
        l *= (1, .8)[f] if b in (-8, 44) else (.8, 1)[f]
        p.stroke([(c[0] - 62 - l, c[1] + b * .8 + R(-4, 4)), (c[0] - 60 - l * .4, c[1] + b * .95), (c[0] - 40, c[1] + b)], w, col, .85, .08, .06, dry=.35, n=60)
    q = []
    for i in range(5):
        a = .06 + TAU * i / 5
        r = (104, 82, 74, 72, 84)[i]
        for d, m in ((-.13, .9), (0, 1), (.13, .9)):
            x, y = polar((0, 0), a + d, r * m)
            q.append((c[0] + x * 1.06 - 8, c[1] + y * .84))
        x, y = polar((0, 0), a + TAU / 10, 54)
        q.append((c[0] + x - 8, c[1] + y * .9))
    p.shape(closed(q, 200), COL, 11)
    for s in (-1, 1):
        p.stroke([(c[0] + 6, c[1] + 17 * s - 6), (c[0] + 20, c[1] + 16 * s), (c[0] + 6, c[1] + 17 * s + 7)], 9, INK, .1, .1, n=24)
    return p


# --- 고기 한 점 ----------------------------------------------------------------------------------------------------------

def meat(f, v):
    """a drumstick, its bone to +x: it tumbles (two) · somebody has bitten off its thick end · only the bone is left"""
    p = Page(330, 240, 430 + f)
    R = p.rng.uniform
    at = turned(p.c, .06)
    J = lambda k=2: R(-k, k)
    lw = 10
    knob = [at(112, -12), at(124, -31 + J()), at(145, -27), at(148, -8), at(139, 1), at(149, 12), at(142, 30 + J()), at(122, 30), at(112, 12)]
    if f == 3:
        other = [at(-104, 10), at(-114, 28 + J()), at(-134, 25), at(-137, 7), at(-129, -1), at(-138, -13), at(-129, -29 + J()), at(-110, -26), at(-102, -10)]
        p.shape(np.vstack([curve([other[0], at(-50, 13), at(30, 9 + J()), knob[-1]], 40), curve(knob[::-1], 30), curve([knob[0], at(30, -9 + J()), at(-50, -12), other[-1]], 40), curve(other[::-1], 30)]), WHT, lw)
        for x, w in ((-36, 26), (18, 34)):             # shreds still on it
            p.stroke([at(x - w / 2, 10), at(x, 17), at(x + w / 2, 10)], 13, COL, .3, .4)
        return p
    p.shape(np.vstack([curve(knob, 40), [at(52, 11), at(52, -11)]]), WHT, lw)
    # lean and thick on the left, drawn in to the bone on the right, with a cuff there
    top = [at(-142, 2 + J()), at(-128, 44 + J()), at(-84, 72), at(-34, 70 + J()), at(18, 44), at(58, 24), at(84, 25 + J())]
    bot = [at(86, -22), at(56, -26), at(16, -50 + J()), at(-36, -76), at(-90, -70 + J()), at(-130, -40)]
    if f == 2:
        top = [at(-52, -10), at(-60, 8), at(-38, 14), at(-44, 34), at(-20, 33), at(-14, 50), at(4, 44), at(18, 44), at(58, 24), at(84, 25)]
        bot = [at(86, -22), at(56, -26), at(16, -50), at(-30, -72), at(-52, -66), at(-44, -46), at(-64, -36)]
        p.shape(curve([at(-20, 12), at(-86, 12), at(-104, 20), at(-112, 4), at(-104, -10), at(-86, -8), at(-20, -10)], 40), WHT, lw)
    p.shape(closed(top + bot, 130), COL, lw)
    if f != 2:
        p.stroke([at(-112, 22), at(-96, 44), at(-64, 54)], 17, WHT, .3, .4, .06)
        for x, y, l in ((-98, -36, 44), (-56, -52, 50), (-34, -32, 38)) if f == 0 else ((-110, -26, 38), (-74, -48, 50), (-26, -48, 36)):
            p.stroke([at(x, y), at(x + l * .5, y - 3), at(x + l, y + 5)], 10, INK, .2, .6)
        p.stroke([at(0, 22), at(16, 16), at(30, 18)], 9, INK, .3, .5)
    else:
        p.stroke([at(-10, -44), at(16, -34), at(40, -22)], 10, INK, .2, .6)
    p.stroke([at(74, 24), at(66, 2), at(75, -22)], 10, INK, .15, .3)
    return p


# --- 외상: a till receipt that has stuck to his heel ---------------------------------------------------------------------

def bill(f, v):
    """the receipt, long and narrow (a strip: it starts at his heel, its torn end is the head): two drawings, the paper moves"""
    L, H = 300, 74
    p = Page(L, H, 440 + f)
    m = H / 2 - 1
    R = p.rng.uniform
    n = 46
    t = np.linspace(0, 1, n)
    up = np.c_[3 + t * (L - 22), m - 27 + 2.0 * np.sin(t * 9 + 2 * f)]
    dn = np.c_[3 + t * (L - 22), m + 27 + 2.0 * np.sin(t * 8 + 1 + 2 * f)]
    teeth = [(L - 19 + (13 if i % 2 else -1) + R(-2, 2), m - 27 + 54 * i / 7) for i in range(1, 7)]
    p.shape(np.vstack([up, teeth, dn[::-1]]), WHT, 7)
    p.poly(np.vstack([up[3:9] + (0, 4), dn[3:9][::-1] - (0, 4)]), COL)      # the colour of the shop at its head
    p.stroke([(L * .19 + 8, m - 22), (L * .19 + 10, m + 22)], 5, INK, .05, .05, n=20)
    return p


def tally(f, v):
    """one stroke, two, three, four · and the fifth across them; two ways to write them"""
    p = Page(70, 74, 446 + f + 10 * v, (31, 37))
    R = p.rng.uniform
    for i in range(min(f + 1, 4)):
        x = 11 + 12.5 * i + R(-1.5, 1.5)
        p.stroke([(x + R(0, 4), 12 + R(-3, 3)), (x + R(-2, 2), 36), (x + R(-3, 2), 61 + R(-3, 3))], 7.5, INK, .15, .4, .05, n=30)
    if f == 4:
        p.stroke([(3, 52), (28, 38), (62, 18)] if v == 0 else [(2, 20), (30, 36), (63, 54)], 9, COL, .15, .4, .05, n=40)
    return p


def paid(f, v):
    """a piece of the debt is paid: torn off, it jumps up, a big tick on it · it turns over · it is thrown away, crumpled"""
    p = Page(210, 210, 470 + f, (105, 105))
    R = p.rng.uniform
    at = turned(p.c, (.18, -.5, .3)[f], 1.0, (1.0, .62, 1.0)[f])
    if f < 2:
        q = [at(-58, 40), at(-20, 44), at(24, 39), at(56, 43), at(48, 24), at(60, 10), at(49, -8), at(61, -26), at(50, -42), at(10, -38), at(-26, -43), at(-60, -38), at(-49, -20), at(-61, -4), at(-50, 16)]
        p.shape(q, WHT, 8)
        for i in range(4 if f == 0 else 0):
            p.stroke([at(-34 + 19 * i + R(-2, 2), 26), at(-37 + 19 * i, -24)], 7.5, INK, .15, .4, n=24)
        if f == 0:                                     # a tick right through them, over the edge of the paper
            p.stroke([at(-44, 2), at(-12, -34)], 21, INK, .1, .1, n=30)
            p.stroke([at(-14, -34), at(20, 12), at(74, 72)], 21, INK, .1, .4, .06, n=50)
            p.stroke([at(-40, -2), at(-13, -31)], 11, COL, .1, .1, n=30)
            p.stroke([at(-13, -31), at(20, 12), at(68, 66)], 11, COL, .1, .5, .06, n=50)
        else:
            p.stroke([at(-20, 4), at(20, 2)], 10, COL, .3, .5, n=20)
        for a, l in ((2.4, 26), (3.0, 22), (.5, 24)):
            p.dash(a, 74, 74 + l, 11, INK, None, .15, .7)
        return p
    q = [at(*polar((0, 0), TAU * i / 11, R(26, 40))) for i in range(11)]
    p.shape(q, WHT, 8)
    p.stroke([at(-18, 10), at(2, 0), at(-4, -20)], 7, INK, .1, .4, n=24)
    p.stroke([at(2, 0), at(22, 8)], 7, COL, .1, .4, n=20)
    return p


# --- 빨대 ------------------------------------------------------------------------------------------------------------------

def straw(f, v):
    """a short striped straw (a strip, from its bent end to the one it is stuck in): the stripes walk up it, three drawings"""
    L, H = 176, 44
    p = Page(L, H, 760 + f)
    m = H / 2
    q = [(2, m - 14), (L * .5, m - 15), (L - 4, m - 13), (L - 1, m), (L - 4, m + 14), (L * .5, m + 15), (2, m + 14)]
    p.poly([(x + (0 if x < 9 else 0), y + (5.5 if y > m else -5.5 if y < m else 0)) for x, y in q], INK)
    p.poly([(5, m - 13)] + q[1:6] + [(5, m + 13)], WHT)
    step = 50
    for i in range(-1, 5):
        x = i * step - f * step / 3 + 12
        a, b = x + 13, x + 13 + 23
        z = [(a, m - 14.5), (b, m - 14.5), (b - 15, m + 14.5), (a - 15, m + 14.5)]
        z = [(min(max(u, 5), L - 6), w) for u, w in z]
        if z[1][0] - z[0][0] > 4 or z[2][0] - z[3][0] > 4:
            p.poly(z, COL)
    p.stroke([(14, m - 6), (L * .5, m - 7), (L - 16, m - 6)], 4.5, WHT, .05, .05, .06, n=60)
    return p


def sip(f, v):
    """one mouthful hops over to him (to +x): a heavy drop with a shine on it · it lands and spatters"""
    p = Page(200, 150, 790 + f + 10 * v, (112, 75))
    c, R = p.c, p.rng.uniform
    if f == 0:
        p.drop((c[0] + 6, c[1] + (0, -3, 3)[v]), (0, -.05, .06)[v], (92, 76, 84)[v], (54, 46, 50)[v], COL, INK, 7)
        p.stroke([(c[0] - 4, c[1] - 13), (c[0] + 14, c[1] - 14)], 9, WHT, .25, .4, n=20)
    else:
        p.blot(c, 27, INK, .16, .8, 0)
        p.blot(c, 19, COL, .14, .8, 0)
        for a, l in ((-1.9, 58), (-.7, 52), (.8, 56), (2.0, 50), (3.1, 62)):
            a += .3 * v
            p.drop(polar(c, a, l), a, R(20, 30), R(12, 17), COL, INK, 4)
    return p


# --- 방패 세 개 -----------------------------------------------------------------------------------------------------------

def _shield(p, v, at, part=0):
    """v: a pointed one with a slanting band · a round one of planks · a tall one. part: 0 = all of it, -1 / 1 = its left / right half"""
    J = lambda k=1.5: p.rng.uniform(-k, k)
    lw = 10
    crack = [(6, 104), (-10, 66), (12, 38), (-14, 8), (10, -22), (-6, -58), (4, -104)]
    if v == 0:
        out = [(-72, 78), (-36, 72), (0, 90), (36, 72), (72, 78), (74, 26), (60, -28), (32, -70), (0, -98), (-32, -70), (-60, -28), (-74, 26)]
    elif v == 1:
        out = [(math.cos(a) * 84 * p.rng.uniform(.97, 1.03), math.sin(a) * 86 * p.rng.uniform(.97, 1.03)) for a in np.linspace(math.pi, -math.pi, 14, endpoint=False)]
    else:
        out = [(-52, 92), (-26, 100), (0, 102), (26, 100), (52, 92), (58, 40), (59, 0), (57, -44), (50, -92), (24, -100), (0, -102), (-24, -100), (-50, -92), (-57, -44), (-59, 0), (-58, 40)]
    q = [tuple(z) for z in (curve(out + [out[0]], 130) if v != 0 else np.vstack([curve(out[:3], 20), curve(out[2:5], 20), curve(out[4:9], 40), curve(out[8:] + [out[0]], 40)]))]
    side = lambda z: np.interp(-z[1], [-c[1] for c in crack], [c[0] for c in crack])
    if part:
        q = [z for z in q if (z[0] - side(z)) * part > 0]
        k = int(np.argmax([math.hypot(q[i][0] - q[i - 1][0], q[i][1] - q[i - 1][1]) for i in range(len(q))]))      # (where it was cut open)
        q = q[k:] + q[:k]
        edge = crack if q[-1][1] > q[0][1] else crack[::-1]
        q += [c for c in edge if abs(c[1]) < 96]
    p.shape([at(*z) for z in q], WHT, lw)
    ok = lambda z: not part or (z[0] - side(z)) * part > 6

    def line(pts, w, col, *a):
        r = [z for z in curve(pts, 40) if ok(z)]
        if len(r) > 5:
            p.stroke([at(*z) for z in r[::3]], w, col, *(a or (.06, .06, .05)))
    if v == 0:
        line([(-62, -10), (-10, 20), (62, 62)], 30, COL)
        line([(-60, -32), (-6, -4), (66, 38)], 7, INK)
        line([(-66, 14), (-16, 42), (44, 74)], 7, INK)
    elif v == 1:
        for x in (-44, 44):
            line([(x, 68), (x + 3, 0), (x, -68)], 7, INK)
        line([(-80, 4), (0, 7), (80, 2)], 24, COL)
        line([(-78, -11), (0, -8), (78, -12)], 6.5, INK)
        line([(-78, 18), (0, 21), (78, 16)], 6.5, INK)
        if not part:
            p.shape(closed([at(math.cos(a) * 24, 5 + math.sin(a) * 24) for a in np.linspace(0, TAU, 9, endpoint=False)]), WHT, 8)
            p.stroke([at(-9, 12), at(-3, 17), at(6, 16)], 6, INK, .3, .4)
    else:
        line([(0, 92), (2, 0), (0, -92)], 34, COL)
        for x in (-20, 21):
            line([(x, 94), (x + 1, 0), (x, -94)], 6.5, INK)
        for y in (62, -62):
            for x in (-40, 40):
                if ok((x, y)):
                    p.blot(at(x, y), 7, INK, .1)


def shield(f, v):
    """three shields that are not alike. whole · struck from +x: it bends, the blow springs off · in two halves · bits"""
    p = Page(330, 270, 480 + 10 * v + f, (150, 135))
    if f == 0:
        _shield(p, v, turned(p.c, 0))
        return p
    if f == 1:
        at0 = turned((p.c[0] - 8, p.c[1]), .1)
        _shield(p, v, lambda x, y: at0(x * .86 - 16 * (1 - (y / 100) ** 2), y * 1.06))
        for a, r, l, w, c in ((-1.02, 92, 60, 20, INK), (-.5, 82, 74, 24, INK), (-.02, 78, 60, 22, COL), (.5, 82, 74, 24, INK), (1.0, 92, 58, 20, INK)):
            p.dash(a, r, r + l, w, c, None, .1, .7)
        return p
    if f == 2:
        _shield(p, v, turned((p.c[0] - 26, p.c[1] + 4), .3), -1)
        _shield(p, v, turned((p.c[0] + 26, p.c[1] - 2), -.36), 1)
        return p
    R = p.rng.uniform
    for i, (x, y, k) in enumerate(((-96, -18, 1), (-50, 58, .8), (-22, -72, .7), (40, 66, 1), (84, -40, .9), (112, 34, .6))):
        at = turned((p.c[0] + x, p.c[1] + y), i * 1.4 + v, k)
        if i % 3 == v:
            p.shape([at(-20, -8), at(-14, 14), at(8, 16), at(22, 4), at(6, -2), at(2, -16)], COL, 7)
        else:
            p.shape([at(-22, 0), at(-6, 14), at(16, 11), at(22, -6), at(2, -4), at(-8, -14)], WHT, 7)
    return p


# --- 폭탄 돌리기 ----------------------------------------------------------------------------------------------------------

BOMB_TIP = ((62, 150), (50, 128), (34, 108), (22, 94))      # where its string burns (from the middle, y up), see PlayLook.BOMB_TIP


def bomb(f, v):
    """a round bomb: its string is long · half · short, it swells · gone, it is about to go"""
    p = Page(290, 340, 520 + f, (140, 205))
    R = p.rng.uniform
    at = turned(p.c, 0)
    r = (86, 87, 91, 96)[f]
    bump = (.012, .012, .035, .06)[f]
    out = [at(math.cos(a) * r * (1 + R(-bump, bump)), math.sin(a) * r * (1 + R(-bump, bump))) for a in np.linspace(0, TAU, (14, 14, 11, 9)[f], endpoint=False)]
    q = closed(out)
    p._fat(np.asarray(q), 6, INK)
    p.poly(q, INK)
    # the neck, the string
    t = BOMB_TIP[f]
    p.stroke([at(12, 74), at(20, 100)] if f < 3 else [at(10, 80), at(17, 99)], 46, INK, .02, .02, .03)
    p.stroke([at(1, 101 + 4), at(22, 104), at(39, 96)], 13, COL, .1, .1)
    if f < 3:
        s = [at(20, 100), at(22 - 3 * f, 100 + (t[1] - 100) * .5), at((20 + t[0]) * .5 + 6, 100 + (t[1] - 100) * (.98 - .1 * f)), at(*t)]
        p.stroke(s, 17, INK, .05, .05, .06)
        c = curve(s, 40)
        for k in range(4, 38, 9 if f < 2 else 14):     # it is twisted
            p.stroke([tuple(c[k] + [-5, 3]), tuple(c[min(k + 3, 39)] + [5, -3])], 5, WHT, .1, .1, n=14)
    # the light on it
    p.stroke([at(-58, 4), at(-54, 34), at(-32, 54)], 19, WHT, .3, .4, .06)
    p.blot(at(-12, 62), 8, WHT, .1)
    if f >= 2:                                         # it bursts its seams: one sees the fire through them
        for z, w in (([(10, 66), (-4, 40), (14, 18), (-8, -14), (4, -44)], (13, 19)), ([(74, 6), (48, -4), (40, -30), (16, -40)], (9, 14)), ([(-74, -26), (-46, -22), (-34, -46), (-12, -48)], (0, 13)))[:f]:
            q = [at(*t) for t in z]
            for a, b in zip(q, q[1:]):
                p.stroke([a, b], w[f - 2] * 1.0, COL, .02, .02, .05, n=20)
                if f == 3:
                    p.stroke([a, b], w[1] * .4, WHT, .05, .05, .05, n=20)
        if f == 3:
            for s in (-1, 1):                          # it trembles
                p.stroke([at(s * 116, 34), at(s * 124, 4), at(s * 114, -30)], 13, INK, .3, .4)
    return p


def fuse(f, v):
    """the fire at the end of the string: two licks of it"""
    p = Page(120, 130, 530 + f, (60, 78))
    x, y = p.c
    for k, c in ((1, INK), (.74, COL), (.34, WHT)):
        for a, l, b in (((-1.75, 62, .3), (-.8, 44, -.3), (-2.7, 40, .35), (.35, 30, .2)) if f == 0 else ((-1.35, 60, -.35), (-2.35, 46, .3), (-.35, 40, .3), (2.7, 28, .2))):
            e = polar((x, y), a, l * (.35 + .65 * k))
            m = polar((x, y), a + b, l * .5 * (.35 + .65 * k))
            p.stroke([(x, y), m, e], 34 * k, c, .3, .3, .05, press=[(0, 1), (.45, .8), (1, .04)], n=40)
    return p


def fire(pts, n=14):
    """the outline of a fire over [foot, tip, dip, tip, dip, ..., foot]: every tongue has a round belly on the side the wind comes
    from and is hollow on the side it licks to, so all of them lean over the same way"""
    out = []
    u = np.linspace(0, 1, n)[:, None]
    bend = lambda a, m, b: [tuple(z) for z in (1 - u) ** 2 * a + 2 * u * (1 - u) * m + u ** 2 * b]
    for k in range(1, len(pts), 2):
        a, t, b = (np.asarray(q, float) for q in pts[k - 1:k + 2])
        h, w = a[1] - t[1], max(20.0, b[0] - a[0])
        out += bend(a, np.array([a[0] - w * .22, a[1] - h * .72]), t)
        out += bend(t, np.array([b[0] - w * .42, b[1] - (b[1] - t[1]) * .42]), b)
    return out


def blast(f, v):
    """it goes (radius 1 = as far as it reaches): the shell breaks, white inside · fire tears up out of it, tongue beside tongue, and
    along the floor · it curls over and lets go of the ground · last licks of it high up, shell comes down · scraps"""
    p = Page(500, 460, 540 + f, (250, 320))
    R = p.rng.uniform
    c = p.c

    def shell(at_, k):
        for i, (x, y, a) in enumerate(at_):
            at = turned((c[0] + x, c[1] + y), a, k)
            p.poly(curve([at(-6, 36), at(14, 24), at(22, 0), at(15, -26), at(-4, -38), at(3, -12), at(-9, 4), at(2, 17), at(-6, 36)], 40), INK)
            p.stroke([at(9, 17), at(14, 0), at(10, -15)], 6, WHT, .3, .4, n=24)
    x, y = c
    G = lambda pts: [(x + a, y + b) for a, b in pts]
    if f == 0:
        p.blot(c, 78, INK, .07)
        p.blot(c, 66, WHT, .1)
        for i, a in enumerate((-1.9, -.6, .5, 1.6, 2.7)):
            at = turned(polar(c, a, 78), -a)
            p.poly(curve([at(-6, 46), at(16, 34), at(24, 0), at(16, -34), at(-6, -46), at(2, -16), at(-10, 2), at(3, 18), at(-6, 46)], 40), INK)
        for a in (-1.25, .02, 1.05, 2.1, 3.3):
            p.dash(a, 74, 128, 22, COL, None, .1, .7)
        return p
    if f in (1, 2):
        if f == 1:
            big = fire([(-112, 12), (-106, -96), (-62, -36), (-34, -164), (-8, -78), (46, -226), (52, -66), (112, -138), (92, -40), (152, -72), (110, 16)])
            low = [(80, 32), (24, 24), (-30, 36), (-84, 28)]
            core = fire([(-80, 10), (-70, -44), (-44, -14), (-18, -92), (6, -34), (40, -140), (44, -28), (84, -72), (74, 10)])
            for s in (-1, 1):                          # along the floor
                for a, b, l, w, col in ((118, 22, 78, 24, INK), (120, 20, 58, 12, COL), (74, 46, 62, 17, INK)):
                    p.stroke([(x + s * a, y + b), (x + s * (a + l * .5), y + b + 2), (x + s * (a + l), y + b - 8)], w, col, .15, .7, .06, n=40)
        else:                                          # it has let go of the floor: hollow below
            big = fire([(-130, -46), (-128, -150), (-80, -92), (-60, -216), (-22, -126), (46, -272), (50, -112), (122, -196), (96, -92), (174, -120), (128, -44)])
            low = [tuple(z) for q in ([(128, -44), (104, -76), (84, -62), (58, -10)], [(58, -10), (46, -66), (14, -74), (-6, -48)],
                    [(-6, -48), (-22, -80), (-52, -66), (-84, -8)], [(-84, -8), (-90, -58), (-114, -60), (-130, -46)]) for z in curve(q, 14)]
            core = fire([(-88, -74), (-82, -112), (-54, -88), (-32, -154), (-4, -104), (40, -196), (44, -98), (92, -138), (82, -82)])
        p.shape(G(big + low), COL, 10)
        q = G(core + ([(40, 18), (-40, 18)] if f == 1 else [tuple(z) for z in curve([(78, -92), (40, -100), (8, -84), (-30, -98), (-60, -88), (-88, -74)], 40)]))
        p.poly(q, WHT)
        shell(((-176, -96, 2.6), (182, -112, .5), (92, -206, 1.0), (-112, -206, 2.0)) if f == 1 else ((-206, -46, 3.4), (206, -60, -.3), (150, -226, .2), (-150, -232, 2.8)), 1)
    elif f == 3:
        for x, y, a, l, w in ((-92, -168, -2.0, 46, 30), (-26, -214, -1.4, 58, 34), (54, -196, -1.8, 48, 30), (112, -150, -1.1, 42, 26), (4, -128, -1.5, 34, 22)):
            q = (c[0] + x, c[1] + y)
            z = [polar(q, a + 3.0, l * .6), polar(q, a + 1.2, l * .16), polar(q, a - .3, l * .7), polar(q, a + .5, l)]
            for k, col in ((1, INK), (.68, COL), (.24, WHT)):
                p.stroke(z, w * k, col, .1, .1, .05, press=[(0, .1), (.35, 1), (1, .04)], n=50)
        shell(((-204, 0, 4.4), (206, -26, -1.3), (150, -150, -.7), (-168, -146, 3.7)), .9)
    else:
        for i, (x, y) in enumerate(((-196, 14), (-120, 34), (-60, 40), (66, 38), (132, 26), (200, 6), (-40, -176), (48, -160))):
            q = (c[0] + x + R(-8, 8), c[1] + y)
            p.stroke([(q[0] - 10, q[1] + 3), (q[0], q[1] - 4), (q[0] + 11, q[1] + 2)], R(9, 14), INK if i % 3 else COL, .3, .5, .06, n=24)
    return p


# --- 부메랑 ---------------------------------------------------------------------------------------------------------------

def wood(f, v):
    """a bent piece of wood with painted ends: at rest · it whirls (against the clock's hand; two)"""
    p = Page(330, 330, 560 + f)
    J = lambda k=2: p.rng.uniform(-k, k)
    at = turned(p.c, 0)
    if f:                                              # what the two ends leave behind in the air (it turns to the right)
        for a in (.37, math.pi - .37):
            for r, l, w, c in ((114, (1.3, 1.0)[f - 1], 27, INK), (111, (1.1, .85)[f - 1], 15, COL), (80, (.6, .8)[f - 1], 9, INK)):
                p.stroke(ring_pts(p.c, r, math.degrees(a - .1 - l), math.degrees(a - .1)), w, c, .85, .1, .06, dry=.25, n=70)
    arm = curve([at(-108, -42 + J()), at(-60, -20), at(-22, 22), at(0, 34), at(22, 22), at(60, -20), at(108, -42 + J())], 60)
    d = np.gradient(arm, axis=0)
    d /= np.maximum(np.hypot(*d.T), 1e-6)[:, None]
    n = np.c_[-d[:, 1], d[:, 0]]
    ww = np.interp(np.linspace(0, 1, 60), (0, .12, .5, .88, 1), (18, 22, 25, 22, 18))[:, None]
    up, dn = arm - n * ww, arm + n * ww
    e0, e1 = arm[0] - d[0] * 15, arm[-1] + d[-1] * 15
    p.shape(np.vstack([up, curve([up[-1], e1 - n[-1] * 9, e1 + n[-1] * 9, dn[-1]], 14), dn[::-1], curve([dn[0], e0 + n[0] * 9, e0 - n[0] * 9, up[0]], 14)]), WHT, 11)
    for a, b in ((4, 15), (44, 55)):                   # the painted bands
        p.poly(np.vstack([up[a:b] + n[a:b] * 2, (dn[a:b] - n[a:b] * 2)[::-1]]), COL)
        for k in (a, b):
            p.stroke([tuple(up[k]), tuple(arm[k] + d[k] * 4), tuple(dn[k])], 8, INK, .05, .05, n=20)
    p.stroke([tuple(arm[k] - n[k] * 6) for k in (22, 30, 37)], 8, INK, .3, .5)
    p.stroke([tuple(arm[k] + n[k] * 8) for k in (26, 32, 40)], 7, INK, .3, .5)
    return p


def back(f, v):
    """the spot on the floor it comes back to: the prints of his two shoes, where he stood when he threw · strokes round them that
    call him there"""
    p = Page(300, 220, 570 + f, (150, 110))
    R = p.rng.uniform
    for x, y, a, s in ((116, 112, -1.70, 1), (184, 104, -1.40, -1)):      # (seen from above, a little squeezed; the right one a step ahead)
        def at(u, w):
            q = turned((0, 0), a)(u, w * s)
            return (x + q[0], y + q[1] * .78)
        ball = [at(-12, 15), at(16, 24), at(46, 25), at(70, 13), at(76, -5), at(60, -20), at(28, -19), at(-8, -11), at(-18, 2)]
        heel = [at(-66, 12), at(-48, 18), at(-34, 14), at(-31, -8), at(-46, -15), at(-64, -11), at(-72, 1)]
        for q in (ball, heel):
            p.poly(closed(q), COL)
        for u, h in ((6, 17), (28, 21), (50, 18), (-50, 12)):
            p.stroke([at(u - 4, h), at(u + 4, 0), at(u - 4, -h)], 8, OFF, .1, .1, .05, n=24)
    k = (1.0, 1.12)[f]
    for a, l in ((-2.75, 30), (-2.1, 26), (-1.0, 26), (-.4, 30), (.42, 28), (2.7, 28)):
        q = (p.c[0] + math.cos(a) * 112 * k, p.c[1] + math.sin(a) * 82 * k)
        e = (q[0] + math.cos(a) * l, q[1] + math.sin(a) * l * .74)
        p.stroke([q, e], (17, 13)[f], INK if a in (-2.1, -.4, 2.7) else COL, .15, .6, .06, n=24)
    return p


def quiver(f, v):
    """it is caught and still trembles in the hand: strokes on both sides, wide · less"""
    p = Page(270, 230, 576 + f)
    for s in (-1, 1):
        for r, h, w in (((96, 58, 20), (122, 36, 15)) if f == 0 else ((106, 34, 13),)):
            c = p.c
            p.stroke([(c[0] + s * r * .9, c[1] - h), (c[0] + s * (r + 7), c[1] - h * .3), (c[0] + s * (r - 5), c[1] + h * .3), (c[0] + s * r * .94, c[1] + h)], w, COL if r > 110 else INK, .2, .3, .06, n=60)
    return p


# --- 주사위 ---------------------------------------------------------------------------------------------------------------

PIPS = {1: ((0, 0),), 2: ((-1, -1), (1, 1)), 3: ((-1, -1), (0, 0), (1, 1)), 4: ((-1, -1), (1, -1), (-1, 1), (1, 1)),
        5: ((-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)), 6: ((-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1))}


def die(f, v):
    """a die seen a little from the side: landed with 1 .. 6 to the front · it tumbles (four)"""
    p = Page(250, 250, 590 + f)
    R = p.rng.uniform
    if f < 6:
        ax, ay, az = -.42, -.44, (.05, -.04, .06, -.05, .04, -.05)[f]
        n = f + 1
    else:
        ax, ay, az = ((-.7, .5, .5), (-.55, .8, 1.2), (.65, -.7, 2.2), (-.6, -.5, 2.9))[f - 6]
        n = (3, 5, 2, 4)[f - 6]
    cx, sx, cy, sy, cz, sz = math.cos(ax), math.sin(ax), math.cos(ay), math.sin(ay), math.cos(az), math.sin(az)
    M = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    h = 66
    P = lambda q: (p.c[0] + (M @ np.asarray(q, float))[0] * h, p.c[1] + (M @ np.asarray(q, float))[1] * h)
    side = 2 if n not in (2, 5) else 3
    top = {1: 4, 6: 4, 2: 4, 5: 4, 3: 5, 4: 5}[n]
    F = [((0, 0, 1), (1, 0, 0), (0, 1, 0), n), ((1, 0, 0), (0, 0, -1), (0, 1, 0), side), ((-1, 0, 0), (0, 0, 1), (0, 1, 0), 7 - side), ((0, -1, 0), (1, 0, 0), (0, 0, 1), top), ((0, 1, 0), (1, 0, 0), (0, 0, -1), 7 - top)]
    F = [q for q in F if (M @ np.asarray(q[0], float))[2] > .02]
    F.sort(key=lambda q: (M @ np.asarray(q[0], float))[2])
    J = {}
    for z in [(x, y, w) for x in (-1, 1) for y in (-1, 1) for w in (-1, 1)]:
        J[z] = (R(-3, 3), R(-3, 3))

    def cor(nm, u, w, a, b, k=1.0):
        z = tuple(int(round(t)) for t in np.asarray(nm) + np.asarray(u) * a + np.asarray(w) * b)
        q = P(np.asarray(nm) + (np.asarray(u) * a + np.asarray(w) * b) * k)
        return (q[0] + J[z][0], q[1] + J[z][1])
    quads = []
    for nm, u, w, m in F:
        out = []
        for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):  # its corners are worn round
            e = cor(nm, u, w, a, b)
            for a2, b2 in (((-1, 1), (1, -1)) if False else ((a, b),)):
                out.append((e, a, b))
        q = []
        for i in range(4):
            e, l, r = np.array(out[i][0]), np.array(out[i - 1][0]), np.array(out[(i + 1) % 4][0])
            q += [tuple(e + (l - e) * .17), tuple(e + (l - e) * .05 + (r - e) * .05), tuple(e + (r - e) * .17)]
        quads.append((q, nm, u, w, m))
    for q, *_ in quads:
        p._fat(np.asarray(q), 10, INK)
        p._fat(np.asarray(q) + np.array([3, 4]), 9, INK)
    for i, (q, nm, u, w, m) in enumerate(quads):
        z = (M @ np.asarray(nm, float))
        dark = i < len(quads) - 1 and z[1] > -.2       # the side away from the light
        p.poly(q, COL if dark else WHT)
        for a in range(4):                             # the edges between them
            b = (a + 1) % 4
            p.stroke([q[a * 3 + 2], q[b * 3]], 7.5, INK, .05, .05, .05, n=24)
        for a, b in PIPS[m]:
            c = P(np.asarray(nm) + (np.asarray(u) * a + np.asarray(w) * b) * (.52 if m > 1 else 0))
            e1, e2 = (M @ np.asarray(u, float))[:2], (M @ np.asarray(w, float))[:2]
            r = 15.5 if m > 1 else 23
            pt = [(c[0] + (e1[0] * math.cos(t) + e2[0] * math.sin(t)) * r * R(.95, 1.05), c[1] + (e1[1] * math.cos(t) + e2[1] * math.sin(t)) * r * R(.95, 1.05)) for t in np.linspace(0, TAU, 14, endpoint=False)]
            p.poly(closed(pt, 50), WHT if dark else (COL if m in (1, 6) and i == len(quads) - 1 else INK))
    return p


def pip(f, v):
    """one eye of the die, thrown (to +x): a drop · it lands flat and spatters · specks"""
    p = Page(210, 180, 606 + f + 10 * v, (100, 90))
    R = p.rng.uniform
    c = p.c
    if f == 0:
        p.drop((c[0] + 8, c[1]), 0, 74, 38, INK, WHT, 5)
    elif f == 1:
        p.blot(c, 37, WHT, .08, 1.3, 0)
        p.blot(c, 31, INK, .16, 1.35, 0)
        for a, l in ((-1.7, 58), (-.45, 84), (.3, 70), (1.5, 54)):
            a += v * .5
            p.stroke([polar(c, a, 20), polar(c, a, l * .8)], 12, INK, .1, .5, n=24)
            p.blot(polar(c, a, l), 7.5, INK, .15)
        p.stroke([(c[0] - 8, c[1] - 12), (c[0] + 4, c[1] - 15)], 8, WHT, .3, .4, n=20)
    else:
        for a in (-1.7, -.45, .3, 1.5):
            a += v * .5
            p.blot(polar(c, a, R(66, 84)), R(5, 8.5), INK if a > -1 else COL, .2)
    return p


# --- 돼지 저금통 ----------------------------------------------------------------------------------------------------------

def pig(f, v):
    """a pig of clay with a slot in its back, to +x, its feet at the anchor: thin, it walks (three) · fat, it walks (three) · full,
    it hops with its eyes shut and a coin in the slot (two)"""
    p = Page(330, 290, 620 + f, (160, 262))
    J = lambda k=2: p.rng.uniform(-k, k)
    kind, s = (0, f) if f < 3 else ((1, f - 3) if f < 6 else (2, f - 6))
    bx, by, h = ((78, 50, 96), (92, 70, 108), (100, 82, 118))[kind]
    lift = (0, 3, 0)[s] if kind < 2 else (0, 14)[s]
    at0 = turned(p.c, 0)
    at = lambda x, y: at0(x + J(1), y + lift + J(1))
    lw = 10
    # legs: the far ones first
    st = ((1, -1), (0, 0), (-1, 1))[s] if kind < 2 else ((.3, -.3), (.9, -.9))[s]
    top = h - by * .55
    for far in (1, 0):
        for x, q in ((bx * .52, st[far]), (-bx * .5, st[1 - far])):
            x += 15 if far else 0
            foot = 9 if kind < 2 and abs(q) > .5 and (q > 0) == (far == 0) else 0
            a, b = at(x, top), at0(x + q * 15, foot + (lift * .5 if kind == 2 else 0) + 4)
            p.stroke([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), b], 38, INK, .02, .05, .03, n=30)
            if not far:
                p.stroke([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), (b[0], b[1] - 9)], 19, WHT, .02, .1, .03, n=30)
    # the tail: one curl
    t = at(-bx + 4, h + 6)
    p.stroke([t, (t[0] - 20, t[1] - 8), (t[0] - 27, t[1] - 25), (t[0] - 13, t[1] - 30), (t[0] - 12, t[1] - 14), (t[0] - 34, t[1] - 10 - 5 * s)], 11, INK, .05, .3, .04, n=60)
    # the body and the head in one line, the snout in front
    n = [at(-bx, h - 4), at(-bx * .9, h + by * .55), at(-bx * .45, h + by * .97), at(bx * .1, h + by), at(bx * .55, h + by * .86), at(bx * .95, h + by * .5), at(bx * 1.12, h + 2), at(bx * .98, h - by * .5), at(bx * .5, h - by * .9), at(-bx * .1, h - by), at(-bx * .65, h - by * .84)]
    p.shape(closed(n, 130), WHT, lw)
    p.stroke([at(-bx * .62, h - by * .62), at(-bx * .1, h - by * .78), at(bx * .44, h - by * .68)], 15, COL, .4, .4, .07)
    sn = at(bx * 1.12, h - 4)
    p.shape(closed([(sn[0] + math.cos(a) * 15, sn[1] + math.sin(a) * 25) for a in np.linspace(0, TAU, 10, endpoint=False)]), COL, 9)
    for q in (-8, 8):
        p.stroke([(sn[0] + 1, sn[1] + q - 3), (sn[0] + 1, sn[1] + q + 4)], 7, INK, .3, .3, n=14)
    # ears, eye, the slot
    for x, a, c in ((bx * .42, .15, COL), (bx * .66, -.25, COL)):
        e = turned(at(x, h + by * .84), a)
        p.shape(closed([e(-18, -6), e(-14, 18), e(6, 40), e(16, 14), e(17, -9)], 50), c, 8)
    ey = at(bx * .74, h + by * .3)
    if kind < 2:
        p.blot(ey, 8.5, INK, .05)
        p.blot((ey[0] + 2.5, ey[1] - 3), 3, WHT, .05)
    else:
        p.stroke([(ey[0] - 14, ey[1] + 5), (ey[0] - 1, ey[1] - 7), (ey[0] + 12, ey[1] + 5)], 9, INK, .15, .15, n=24)
        p.stroke([at(bx * .86, h - by * .3), at(bx * .76, h - by * .36), at(bx * .68, h - by * .26)], 8, INK, .2, .3, n=20)
    sl = at(-bx * .22, h + by * .97)
    if kind == 2:                                      # no more goes in
        k = turned((sl[0], sl[1] - 16), .2)
        p.shape(closed([k(math.cos(a) * 25, math.sin(a) * 27) for a in np.linspace(0, TAU, 10, endpoint=False)]), WHT, 8)
        p.stroke([k(-2, 13), k(1, -3)], 9, COL, .1, .1, n=14)
        p.poly([at(-bx * .62, h + by * .78), at(-bx * .2, h + by * .94), at(bx * .18, h + by * .92), at(bx * .1, h + by * .5), at(-bx * .5, h + by * .5)], WHT)
    p.stroke([at(-bx * .22 - 26, h + by * (.93 if kind < 2 else .9)), at(-bx * .22, h + by * .975), at(-bx * .22 + 27, h + by * .985)], 13, INK, .1, .1, .04, n=30)
    p.stroke([at(-bx * .8, h + by * .14), at(-bx * .74, h + by * .46), at(-bx * .52, h + by * .68)], 10, INK if kind == 0 else COL, .3, .5, .05, n=30)
    return p


def crock(f, v):
    """what is left of it: the face with its ear · the snout · the rump with the curl · a foot · a piece with half the slot"""
    p = Page(200, 190, 640 + v)
    at = turned(p.c, 0)
    lw = 9
    if v == 0:
        p.shape([at(-56, 8), at(-40, 40), at(0, 52), at(40, 40), at(56, 8), at(34, -4), at(22, -34), at(2, -18), at(-16, -40), at(-30, -10)], WHT, lw)
        e = turned(at(-8, 44), .1)
        p.shape(closed([e(-18, -6), e(-14, 18), e(6, 40), e(16, 14), e(17, -9)], 50), COL, 8)
        p.stroke([at(12, 20), at(26, 6)], 9, INK, .1, .1, n=14)
        p.stroke([at(12, 6), at(26, 20)], 9, INK, .1, .1, n=14)
    elif v == 1:
        p.shape([at(-40, 20), at(-10, 40), at(20, 36), at(20, -30), at(-14, -38), at(-26, -14), at(-46, -8)], WHT, lw)
        p.shape(closed([at(22 + math.cos(a) * 20, 3 + math.sin(a) * 34) for a in np.linspace(0, TAU, 10, endpoint=False)]), COL, lw)
        for q in (-11, 12):
            p.stroke([at(23, 3 + q - 5), at(23, 3 + q + 5)], 9, INK, .3, .3, n=14)
    elif v == 2:
        p.shape([at(-34, 38), at(-46, 0), at(-34, -40), at(0, -48), at(14, -26), at(38, -22), at(24, 2), at(36, 22), at(4, 24), at(-6, 46)], WHT, lw)
        t = at(-44, 8)
        p.stroke([t, (t[0] - 18, t[1] - 6), (t[0] - 25, t[1] - 23), (t[0] - 11, t[1] - 28), (t[0] - 10, t[1] - 12), (t[0] - 32, t[1] - 10)], 11, INK, .05, .3, .04, n=60)
        p.stroke([at(-22, -26), at(4, -34)], 13, COL, .3, .4, n=20)
    elif v == 3:
        p.shape([at(-44, 36), at(-20, 22), at(4, 40), at(22, 20), at(44, 30), at(36, 0), at(18, -8), at(17, -44), at(-17, -44), at(-16, -6), at(-38, 4)], WHT, lw)
        p.poly([at(17, -26), at(17, -44), at(-17, -44), at(-17, -26)], INK)
    else:
        p.shape([at(-52, -4), at(-30, 30), at(10, 38), at(50, 22), at(30, 4), at(38, -16), at(8, -10), at(-6, -34), at(-24, -12)], WHT, lw)
        p.stroke([at(-14, 22), at(14, 23), at(40, 14)], 14, INK, .1, .1, n=20)
    return p


def coin(f, v):
    """a coin that turns over: its face · from the side · its edge"""
    p = Page(140, 140, 650 + f)
    at = turned(p.c, (.1, -.15, .2)[f])
    k = (1, .6, .2)[f]
    p.shape(closed([at(math.cos(a) * 50 * k, math.sin(a) * 52) for a in np.linspace(0, TAU, 14, endpoint=False)]), WHT, 10)
    if f < 2:
        p.stroke(ring_pts(p.c, 37, 130, 250, 1, 7) if f == 0 else [at(-17, 24), at(-22, 2), at(-16, -22)], 7, INK, .3, .5, n=40)
        p.stroke([at(1, 25), at(-1, 0), at(2, -24)], 19 * (k * .5 + .5), COL, .06, .06, .05, n=20)
        p.stroke([at(-9 * k, 12), at(1, 25)], 13, COL, .1, .1, n=14)
    else:
        for y in (-24, -8, 8, 24):
            p.stroke([at(-9, y), at(9, y + 3)], 6, INK, .1, .1, n=12)
    return p


# --- 그대로 멈춰라 ---------------------------------------------------------------------------------------------------------

def palm(f, v):
    """STOP: a hand, its wrist at the anchor, comes up half shut · it is flung wide open, the shout goes off it · it holds · it shuts"""
    p = Page(400, 380, 660 + f, (200, 330))
    J = lambda k=2: p.rng.uniform(-k, k)
    at0 = turned(p.c, (.16, 0, -.03, -.1)[f])
    s = (.78, 1.08, 1.0, .8)[f]
    at = lambda x, y: at0(x * s, y * s)
    sp = (.32, 1.0, .9, .3)[f]                         # how far the fingers are spread
    ln = (.62, 1.06, 1.0, .5)[f]
    lw = 11
    fing = [((-46, 128), -.40, 92, 33), ((-17, 140), -.13, 112, 36), ((14, 140), .11, 108, 36), ((43, 128), .38, 84, 31), ((52, 62), 1.02, 78, 36)]
    base = [(-40, 0), (-44, 26), (-60, 60), (-64, 100), (-56, 130), (0, 146), (52, 132), (60, 100), (58, 66), (42, 28), (38, 0)]
    # everything in ink first, then in white: so palm and fingers are one piece
    q = closed([at(x + J(), y + J()) for x, y in base], 120)
    ways = []
    for (x, y), a, l, w in fing:
        a *= sp if a < 1 else (.55 + .45 * sp)
        e = (x + math.sin(a) * l * ln, y + math.cos(a) * l * ln)
        m = (x + math.sin(a * .8) * l * ln * .5, y + math.cos(a * .8) * l * ln * .5)
        ways.append(([at(x - math.sin(a) * 16, y - 26), at(*m), at(*e)], w * s))
    fs = [limb(z, w, w * .84) for z, w in ways]
    for o in [np.asarray(q)] + fs:
        p._fat(o, lw * .9, INK)
        p._fat(o + np.array([3, 4]), lw * .9, INK)
    p.poly(q, WHT)
    for o in fs:
        p.poly(o, WHT)
    # the lines of the hand, the cuff
    p.stroke([at(38, 84), at(10, 74), at(-4, 46), at(0, 24)], 9, INK, .2, .4, n=50)
    p.stroke([at(-48, 104), at(-14, 100), at(22, 112)], 8, INK, .3, .4, n=50)
    if f in (1, 2):
        p.stroke([at(-46, 76), at(-20, 66), at(-8, 50)], 8, INK, .3, .5, n=40)
    p.shape([at(-52, 18), at(-2, 12), at(50, 18), at(54, -22), at(0, -30), at(-56, -22)], COL, lw)
    p.stroke([at(-34, 2), at(-32, -14)], 8, INK, .2, .4, n=14)
    if f == 1:
        for a, r, l, w in ((-2.86, 128, 58, 22), (-2.42, 176, 50, 19), (-1.86, 236, 56, 20), (-1.3, 236, 58, 21), (-.72, 176, 54, 20), (-.2, 136, 54, 21)):
            c = at0(0, 74)
            p.dash(a, r * .82, r * .82 + l, w, INK if a not in (-1.86, -.72) else COL, c, .12, .6)
    if f == 2:
        for a, r, l, w in ((-2.6, 160, 34, 13), (-1.58, 236, 30, 13), (-.5, 160, 34, 13)):
            p.dash(a, r * .92, r * .92 + l, w, INK, at0(0, 74), .3, .6)
    return p


def plinth(f, v):
    """the stone a statue stands on, its feet at the anchor: it stands · it shakes and crumbles, soon he is free"""
    p = Page(280, 130, 670 + f, (140, 34))
    J = lambda k=2: p.rng.uniform(-k, k)
    x, y = p.c
    if f == 1:
        x += 3
    # the foot of it, narrower, rough; then the slab with its worn edge on top
    p.shape([(x - 78, y + 10), (x + 76, y + 10), (x + 82, y + 44 + J()), (x + 96, y + 52), (x + 98, y + 70), (x + 40, y + 74 + J()), (x - 30, y + 71), (x - 97, y + 74), (x - 98, y + 54), (x - 83, y + 44)], WHT, 9)
    p.stroke([(x - 80, y + 50), (x - 10, y + 53), (x + 80, y + 50)], 6.5, INK, .1, .2, n=40)
    top = [(x - 84, y - 12), (x - 30, y - 16 + J()), (x + 40, y - 14), (x + 88, y - 11), (x + 106, y + 2), (x + 103, y + 16)] + ([(x + 60, y + 21), (x + 52, y + 14), (x + 36, y + 22)] if f == 0 else [(x + 72, y + 19), (x + 62, y + 9), (x + 44, y + 13), (x + 30, y + 22)]) + [(x - 40, y + 20 + J()), (x - 104, y + 18), (x - 107, y + 3)]
    p.shape(top, WHT, 9)
    p.stroke([(x - 88, y + 6), (x - 20, y + 8), (x + 84, y + 5)], 6, INK, .2, .5, n=40)
    p.shape([(x - 34, y + 26), (x + 32, y + 27), (x + 31, y + 43), (x - 33, y + 43)], COL, 6)
    for a in (-64, -52, 52, 62):
        p.stroke([(x + a, y + 27), (x + a - 3, y + 41)], 6, INK, .2, .5, n=16)
    if f == 1:
        for q in ([(-58, -12), (-50, 4), (-62, 20), (-54, 44), (-60, 70)], [(58, 24), (50, 44), (62, 58), (56, 72)]):
            p.stroke([(x + a, y + b) for a, b in q], 9, INK, .1, .3, n=40)
        for s in (-1, 1):
            p.stroke([(x + s * 122, y - 6), (x + s * 128, y + 16), (x + s * 120, y + 38)], 11, INK, .3, .4, n=30)
    return p


# --- 박치기 -----------------------------------------------------------------------------------------------------------------

def _tooth(p, at, k=1.0):
    p.shape(closed([at(-24 * k, 14 * k), at(-14 * k, 28 * k), at(0, 21 * k), at(15 * k, 29 * k), at(25 * k, 13 * k), at(19 * k, -8 * k), at(16 * k, -33 * k), at(7 * k, -30 * k), at(1 * k, -10 * k), at(-7 * k, -31 * k), at(-16 * k, -31 * k), at(-19 * k, -8 * k)], 90), WHT, 8.5)
    p.stroke([at(-13 * k, 13 * k), at(-11 * k, 1 * k)], 7, COL, .3, .4, n=14)


def bonk(f, v):
    """two heads meet (along x): what was between them is squashed flat and squirts out above and below, a tooth with it · the tooth
    is high up, the rest is rags · it comes down, turning"""
    p = Page(330, 470, 680 + f, (165, 270))
    R = p.rng.uniform
    x, y = p.c
    if f == 0:
        # squashed air: narrow in the middle, thrown wide and ragged at both ends, no two rags the same
        up = [(-20, -8), (-26, -52), (-62, -92), (-34, -92), (-46, -140), (-14, -112), (4, -168), (18, -116), (52, -150), (38, -98), (78, -100), (28, -56), (22, -10)]
        dn = [(24, 34), (62, 70), (36, 72), (40, 116), (10, 88), (-10, 128), (-20, 84), (-56, 104), (-36, 66), (-66, 58), (-24, 32)]
        z = [(x + a, y + b) for a, b in up + dn]
        g = np.array(z)
        p.poly(g + (g - (x, y)) * .11 + (2, 4), INK)
        p._fat(np.vstack([g, g[:1]]), 11, INK)
        p.poly(g, COL)
        p.poly([(x + a * .56, y + b * .62) for a, b in up + dn], WHT)
        _tooth(p, turned((x + 38, y - 196), .5))
        for s in (-1, 1):                              # how hard each of them came
            for b, l in ((-34, 46), (0, 62), (30, 40)):
                p.stroke([(x + s * 62, y + b * .8), (x + s * (62 + l), y + b * 1.1)], 14, INK, .1, .75, .06, n=30)
    elif f == 1:
        _tooth(p, turned((x + 58, y - 228), 2.1))
        for a, r, l, w, c in ((-1.95, 96, 66, 21, COL), (-1.42, 128, 60, 23, INK), (-1.0, 92, 60, 20, COL), (1.2, 84, 46, 18, INK), (1.62, 100, 48, 20, COL), (2.1, 80, 46, 18, INK)):
            p.dash(a, r, r + l, w, c, None, .5, .3, bend=.12)
        for s in (-1, 1):
            p.stroke([(x + s * 84, y - 24), (x + s * 74, y), (x + s * 84, y + 26)], 12, INK, .4, .4, n=24)
    else:
        _tooth(p, turned((x + 72, y - 172), 3.6), .92)
        p.stroke([(x + 42, y - 226), (x + 62, y - 236), (x + 80, y - 224)], 9, INK, .3, .5, n=20)
        for a, r, c in ((-2.0, 172, COL), (-1.5, 196, INK), (1.5, 150, COL), (2.2, 130, INK)):
            p.blot(polar(p.c, a, r), R(6, 9), c, .25)
    return p


def icebag(f, v):
    """he has got a bag of ice on his head (its underside is the spot): it leans left · it stands · it leans right, a drop falls"""
    p = Page(230, 230, 690 + f, (115, 160))
    J = lambda k=2: p.rng.uniform(-k, k)
    a, sq = ((-.20, 1.0), (0, .94), (.20, 1.0))[f]
    at = turned(p.c, a, 1.0, sq)
    # the bag hangs over his skull on both sides
    q = [at(-72, -22), at(-86, 8 + J()), at(-72, 48), at(-40, 76 + J()), at(-16, 86), at(16, 86), at(44, 74 + J()), at(74, 46), at(86, 6 + J()), at(70, -24), at(40, -8), at(0, 2), at(-40, -8)]
    p.shape(closed(q, 150), COL, 10)
    # lumps of ice press through it
    for x, y, s in ((-44, 26, 15), (2, 34, 17), (44, 22, 14)):
        p.stroke([at(x - s, y - s * .6), at(x - s * .6, y + s * .8), at(x + s * .7, y + s)], 8.5, WHT, .15, .3, n=30)
    # its screw cap, with a gathered neck
    p.shape([at(-24, 84), at(-27, 100), at(-22, 114 + J()), at(22, 115), at(28, 100), at(24, 84), at(0, 80)], WHT, 9)
    for x in (-9, 8):
        p.stroke([at(x, 109), at(x, 95)], 6.5, INK, .1, .3, n=12)
    for s in (-1, 1):
        p.stroke([at(s * 24, 78), at(s * 36, 62)], 7, INK, .1, .6, n=16)
    if f != 1:
        s = -1 if f == 0 else 1
        x, y = at(s * 86, -40)
        p.drop((x, y), math.pi / 2, 22, 15, COL, INK, 5)
    return p


# --- what a picked stat looks like (growth.gd): small, four steps, hardly noticed ----------------------------------------

def heavy(f, v):
    """강격, a blow that weighs more (along +x): the brush is pressed down flat, in his colour, and runs dry · what is left of it"""
    p = Page(290, 190, 700 + f, (125, 95))
    c = p.c
    p.stroke([(c[0] - 96, c[1] + 14), (c[0] - 20, c[1] - 6), (c[0] + 60, c[1] + 2), (c[0] + 138, c[1] - 10)], (70, 44)[f], COL, .1, .5, .1, dry=(.45, .75)[f], tines=5, n=110)
    p.stroke([(c[0] - 78, c[1] + 2), (c[0] - 10, c[1] - 14), (c[0] + 74, c[1] - 6)], (15, 8)[f], WHT, .3, .6, .1, dry=.4, n=70)
    p.stroke([(c[0] - 98, c[1] + 34), (c[0] - 30, c[1] + 24), (c[0] + 62, c[1] + 24), (c[0] + 128, c[1] + 8)], (15, 9)[f], INK, .2, .7, .08, dry=.3, n=70)
    return p


def bite(f, v):
    """사냥: a set of teeth shuts on it from above and below: open · shut · the marks"""
    p = Page(300, 330, 710 + f)
    x, y = p.c
    R = p.rng.uniform
    g = (64, 12, 8)[f]
    for s in (-1, 1):
        for i, (u, h) in enumerate(((-66, 34), (-36, 52), (0, 46), (36, 54), (66, 32))):
            u += 10 * s
            z = [(x + u - 16, y + s * (g + h + abs(u) * -.18 + 10)), (x + u + R(-3, 3), y + s * g), (x + u + 16, y + s * (g + h + abs(u) * -.18 + 10))]
            if f < 2:
                p.shape(z, WHT, 8)
            else:
                p.stroke([(x + u, y + s * (g + 26)), (x + u, y + s * g)], 11, INK if i % 2 else COL, .3, .5, n=20)
        if f < 2:                                      # the gum
            p.stroke([(x - 84, y + s * (g + 24)), (x - 44, y + s * (g + 56)), (x + 10, y + s * (g + 66)), (x + 60, y + s * (g + 52)), (x + 92, y + s * (g + 22))], 21, COL, .2, .2, .05, n=70)
    return p


def rise(f, v):
    """something new in him: strokes that go up round him, foot at the anchor (radius 1 = 50 px): from the floor · high · gone"""
    p = Page(330, 330, 720 + f, (165, 280))
    x, y = p.c
    R = p.rng.uniform
    for i, (u, b, l, w) in enumerate(((-118, 0, 66, 15), (-78, 20, 104, 21), (-36, 30, 74, 14), (40, 30, 90, 17), (82, 18, 116, 21), (120, -2, 60, 14))):
        z = y + b - (0, 92, 168)[f] * (1 + .12 * (i % 3))
        l *= (.8, 1, .4)[f]
        p.stroke([(x + u, z), (x + u * .96, z - l * .5), (x + u * .99, z - l)], w * (1, .85, .6)[f], INK if i % 3 == 0 else COL, .12, .7, .06, dry=.12 * f, n=40)
    return p


BOOK = {
    "b_ball": (small(ball, .28), 4, 1, False),
    "b_hop": (small(hop, .5), 2, 1, True),
    "b_bird": (small(bird, .34), 6, 1, False),
    "b_peck": (small(peck, .34), 3, 1, False),
    "b_root": (small(root, .42), 6, 1, False),
    "b_sprout": (small(sprout, .34), 3, 1, False),
    "b_torn": (small(torn, .36), 3, 1, False),
    "b_bowl": (small(bowl, .37), 6, 1, False),
    "b_gloss": (small(gloss, .4), 1, 1, False),
    "b_pin": (small(pin, .3), 2, 1, False),
    "b_tok": (small(tok, .36), 3, 2, False),
    "b_hammer": (small(hammer, .42), 4, 1, False),
    "b_thump": (small(thump, .38), 4, 1, False),
    "b_band": (small(band, .21), 7, 1, False),
    "b_fist": (small(fist, .27), 4, 2, False),
    "b_legs": (small(legs, .33), 3, 2, False),
    "b_sole": (small(sole, .35), 4, 1, False),
    "b_star": (small(star, .2), 3, 5, False),
    "b_comet": (small(comet, .2), 2, 1, False),
    "b_meat": (small(meat, .26), 4, 1, False),
    "b_bill": (small(bill, .44), 2, 1, True),
    "b_tally": (small(tally, .46), 5, 2, False),
    "b_paid": (small(paid, .3), 3, 1, False),
    "b_straw": (small(straw, .42), 3, 1, True),
    "b_sip": (small(sip, .26), 2, 3, False),
    "b_shield": (small(shield, .29), 4, 3, False),
    "b_bomb": (small(bomb, .32), 4, 1, False),
    "b_fuse": (small(fuse, .34), 2, 1, False),
    "b_blast": (small(blast, .36), 5, 1, False),
    "b_wood": (small(wood, .32), 3, 1, False),
    "b_back": (small(back, .34), 2, 1, False),
    "b_quiver": (small(quiver, .32), 2, 1, False),
    "b_die": (small(die, .3), 10, 1, False),
    "b_pip": (small(pip, .24), 3, 2, False),
    "b_pig": (small(pig, .33), 8, 1, False),
    "b_crock": (small(crock, .3), 1, 5, False),
    "b_coin": (small(coin, .26), 3, 1, False),
    "b_palm": (small(palm, .33), 4, 1, False),
    "b_plinth": (small(plinth, .36), 2, 1, False),
    "b_bonk": (small(bonk, .31), 3, 1, False),
    "b_icebag": (small(icebag, .25), 3, 1, False),
    "b_heavy": (small(heavy, .3), 2, 1, False),
    "b_bite": (small(bite, .26), 3, 1, False),
    "b_rise": (small(rise, .28), 3, 1, False),
}
