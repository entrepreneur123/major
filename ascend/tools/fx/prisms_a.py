"""The prisms of src/augments/prisms_look.gd, first half (스킬 달인 to 스킬 한 번 더). Each of them is ONE thing anybody can
name, and no two are alike: a thumb that goes up, a fly swatter, a whirlwind, lightning, a paint brush, a toy dart,
a zipper, a pair of scissors, a saw, horns, popcorn, a pinwheel, a wind-up key, a soap bubble, a tumbler doll, cactuses, a
shadow that scribbles. White paper and the hero's colour before black."""
from brush import *
from toys_prisms import small, closed, turned

OUT = 9.0                                          # the contour of a thing that is kept at .5 of its size


def jag(p, pts, n):
    """no two hands draw the same corner"""
    return [(x + p.rng.uniform(-n, n), y + p.rng.uniform(-n, n)) for x, y in pts]


def grown(pts, g, most=3.0):
    """a closed outline with straight sides, grown by g all round, its corners left SHARP (most = how far a point may run)"""
    q = np.asarray(pts, float)
    n = len(q)
    a = sum(q[i][0] * q[(i + 1) % n][1] - q[(i + 1) % n][0] * q[i][1] for i in range(n))
    s = 1 if a > 0 else -1
    out = []
    for i in range(n):
        d0, d1 = q[i] - q[i - 1], q[(i + 1) % n] - q[i]
        d0, d1 = d0 / max(np.hypot(*d0), 1e-6), d1 / max(np.hypot(*d1), 1e-6)
        n0, n1 = np.array([d0[1], -d0[0]]) * s, np.array([d1[1], -d1[0]]) * s
        m = n0 + n1
        l = np.hypot(*m)
        if l < 1e-3:
            out.append(q[i] + d0 * g * most)
            continue
        m /= l
        out.append(q[i] + m * min(g / max(m @ n0, .05), g * most))
    return out


def sharp(p, pts, fill, lw, lean=(.3, .42)):
    """Page.poly_ink with corners that stay pointed: for what is all edge"""
    o = grown(pts, lw)
    for t in (0, .25, .5, .75, 1):
        p.poly([(x + lw * lean[0] * t, y + lw * lean[1] * t) for x, y in o], INK)
    p.poly(pts, fill)


# --- 스킬 달인: 엄지 척 ----------------------------------------------------------------------------------------

def thumb(f, v):
    """well done! a hand comes up (its wrist is the spot): the fist is still shut · the thumb shoots up, too long · it stands ·
    it waggles once more"""
    p = Page(262, 390, 100 + f, (124, 320))
    lean, tall, open_ = ((.10, .80, 0), (-.10, 1.16, 1), (.05, 1.0, 1), (-.16, .98, 1))[f]
    at = turned(p.c, lean, 1.0, tall)
    R = p.rng.uniform
    # the sleeve: a cuff in the colour
    p.shape(jag(p, [at(-46, -34), at(42, -36), at(38, 10), at(-40, 12)], 2), COL, OUT)
    p.stroke([at(-43, -12), at(0, -15), at(40, -13)], 8, WHT, .1, .1, .04)
    # the back of the hand, and the thumb grown out of it
    if open_:
        hand = [at(-40, 8), at(-56, 42), at(-55, 84), at(-40, 104), at(-32, 128), at(-34, 166), at(-28, 190), at(-10, 196), at(6, 184),
                at(10, 156), at(12, 126), at(36, 112), at(48, 70), at(38, 10), at(0, 4)]
    else:
        hand = [at(-40, 8), at(-56, 42), at(-55, 86), at(-34, 112), at(2, 120), at(36, 112), at(48, 70), at(38, 10), at(0, 4)]
    p.shape(closed(hand), WHT, OUT)
    # four fingers rolled in, one above the other, none as long as the next
    for i, (y, l) in enumerate(((20, 40), (44, 52), (69, 55), (94, 46))):
        q = [at(-6, y - 11), at(l - 8, y - 14), at(l + 7, y - 3), at(l + 5, y + 9), at(l - 12, y + 13), at(-4, y + 12), at(-16, y)]
        p.shape(closed(jag(p, q, 1.5)), WHT, OUT * .82)
    if not open_:                                  # the thumb lies over them, about to go
        p.shape(closed([at(-44, 84), at(-10, 88), at(28, 74), at(38, 58), at(24, 46), at(-8, 58), at(-40, 52)]), WHT, OUT * .9)
    if f == 0:
        for x in (-66, 68):
            p.stroke([at(x, -40), at(x * 1.02, -8), at(x * .96, 26)], 13, INK, .2, .7, .06)
    elif f == 1:                                   # it has shot up: the floor of the air under it, and a crack round its tip
        for x, l in ((-74, 70), (66, 84)):
            p.stroke([at(x, -30), at(x * 1.04, 4), at(x, l)], 14, INK, .15, .7, .06)
        for a, r0, r1, c in ((-2.45, 40, 74, INK), (-1.72, 42, 84, COL), (-1.0, 40, 76, INK), (-.35, 42, 68, COL)):
            p.dash(a, r0, r1, 17, c, at(-12, 168), .2, .7)
    elif f == 2:
        for a, r0, r1, c in ((-2.6, 58, 82, COL), (-1.62, 60, 84, INK), (-.62, 58, 84, COL)):
            p.dash(a, r0, r1, 13, c, at(-12, 164), .3, .7)
    else:
        for a, r in ((-2.5, 78), (-.7, 80)):
            q = polar(at(-12, 160), a, r)
            p.drop(q, a, 18, 11, INK if a < -1 else COL)
    return p


def tick(f, v):
    """ready again: a tick, drawn quickly: down · and up · the hair of the brush splits"""
    p = Page(236, 214, 120 + f, (98, 150))
    x, y = p.c
    way = [(x - 50, y - 42), (x - 22, y - 14), (x - 2, y + 24), (x + 22, y - 34), (x + 56, y - 84), (x + 96, y - 122)]
    if f == 0:
        p.stroke([way[0], (x - 26, y - 16), (x - 4, y + 22)], 34, INK, .25, .3, .06)
        p.stroke([(x - 44, y - 36), (x - 24, y - 14), (x - 6, y + 14)], 15, COL, .25, .4, .06)
    elif f == 1:
        pr = [(0, .35), (.12, .75), (.34, 1), (.5, .92), (.75, .62), (1, .08)]
        p.stroke(way, 40, INK, press=pr, rough=.07)
        p.stroke([(a + 1, b + 1) for a, b in way[:-1]] + [(x + 88, y - 113)], 19, COL, press=pr, rough=.07)
    else:
        pr = [(0, .1), (.2, .5), (.36, .8), (.6, .6), (1, .05)]
        p.stroke(way, 22, COL, press=pr, rough=.1, dry=.9)
        for d in ((58, -62), (-60, -8), (30, 22)):
            p.dash(math.atan2(d[1], d[0]), math.hypot(*d) * .9, math.hypot(*d) * 1.35, 11, INK, (x, y), .3, .6)
    return p


# --- 두 번 치기: 파리채 ----------------------------------------------------------------------------------------

def swat(f, v):
    """a fly swatter comes down once more on the spot (its handle comes from the left): it whips over, bent · flat on, the whole
    grid of it · it springs back · the print it leaves"""
    p = Page(366, 262, 140 + f, (216, 126))
    x, y = p.c
    R = p.rng.uniform
    if f == 3:                                     # what stays: the holes of the grid, printed
        for i in range(4):
            for j in range(4):
                if (i, j) in ((0, 0), (3, 1), (1, 3), (2, 2)):
                    continue
                q = (x - 46 + 30 * i + R(-3, 3), y - 44 + 29 * j + R(-3, 3) + i * 2)
                s = R(6, 9)
                p.poly([(q[0] - s, q[1] - s), (q[0] + s, q[1] - s + R(-2, 2)), (q[0] + s * R(.7, 1), q[1] + s), (q[0] - s, q[1] + s * R(.6, 1))], COL if (i + j) % 3 else INK)
        return p
    # where the head is, how far it is tipped back, how the handle bends
    turn, face, off, grip = ((-.42, .42, (-22, -34), (-176, 96)), (.02, 1.0, (0, 0), (-196, 26)), (-.24, .74, (-10, -16), (-188, 72)))[f]
    ca, sa = math.cos(turn), math.sin(turn)

    def at(a, b):
        b *= face
        return (x + off[0] + a * ca - b * sa, y + off[1] + a * sa + b * ca)
    neck = at(-66, 0)
    way = [(x + grip[0], y + grip[1]), ((x + grip[0]) * .5 + neck[0] * .5, (y + grip[1]) * .5 + neck[1] * .5 + (26, -3, 16)[f]), at(-84, 0), neck]
    p.stroke(way, 23, INK, .03, .03, .03)
    p.stroke(way, 8, WHT, .05, .05, .03)
    p.stroke([way[0], (way[0][0] * .72 + way[1][0] * .28, way[0][1] * .72 + way[1][1] * .28)], 31, INK, .1, .1, .03)
    # the head: a frame in the colour with a grid in it, and the paper showing through
    w = (60, 64, 60)[f]
    rim = [at(-66, -20), at(-52, -w), at(-20, -w - 5), at(40, -w - 2), at(66, -w + 14), at(70, 0), at(66, w - 12), at(38, w + 2), at(-22, w + 4), at(-54, w - 2), at(-66, 20)]
    for i in range(1, 5):
        t = -66 + 27.5 * i
        p.stroke([at(t + R(-3, 3), -w), at(t + R(-3, 3), 0), at(t + R(-3, 3), w)], 7, INK, .02, .02, .05)
    for i in range(1, 5):
        t = -w + (2 * w) / 5 * i
        p.stroke([at(-62, t + R(-2, 2)), at(0, t + R(-3, 3)), at(66, t + R(-2, 2))], 7, INK, .02, .02, .05)
    c = closed(rim)
    q = np.vstack([c, c[:8]])
    for k, col in ((27, INK), (11, COL)):
        p.stroke(q[::3], k, col, press=[(0, 1), (1, 1)], rough=.03, n=140)
    p.shape([at(-88, -13), at(-60, -19), at(-54, 0), at(-60, 19), at(-88, 13)], WHT, 8)       # what holds it on the stick
    if f == 0:                                     # the way it came
        for r, a0, a1, k in ((150, 214, 262, 13), (118, 222, 258, 10)):
            p.stroke(ring_pts((x - 60, y + 74), r, a0 + 30, a1 + 34), k, INK if r > 130 else COL, .7, .2, .06)
    elif f == 1:                                   # smack: off all four corners, and away in front
        for a, r0, r1, k, c2 in ((-.72, 104, 136, 19, INK), (.70, 104, 138, 19, INK), (-2.32, 98, 124, 16, INK), (2.36, 98, 122, 16, INK), (.0, 90, 118, 18, COL)):
            p.dash(a, r0, r1, k, c2, (x, y), .15, .75)
    else:
        for a, r in ((-.6, 112), (.62, 112), (2.3, 104)):
            p.drop(polar((x, y), a, r), a, 18, 10, INK if a > 0 else COL)
    return p


# --- 칼바람: 회오리 --------------------------------------------------------------------------------------------

def _furl(p, a, b, r, w, col, up=-1, turns=.8, dry=0.0):
    """a gust: loaded where it is let go (a), drawn out thin on its way back to b, where it just begins to roll itself up"""
    c = (b[0], b[1] + up * r)
    pts = [a, (a[0] * .62 + b[0] * .38, a[1] * .8 + b[1] * .2 - up * 5), (b[0] + r * 1.1, b[1] - up * 2)]
    for t in np.linspace(0, TAU * turns, 16):
        k = r * (1 - .5 * t / (TAU * turns))
        pts.append((c[0] - math.sin(t) * k, c[1] - up * math.cos(t) * k))
    p.stroke(pts, w, col, press=[(0, .55), (.12, 1), (.45, .62), (.8, .36), (1, .1)], rough=.07, dry=dry, n=140)


def gale(f, v):
    """a whirlwind that stands on its point (the spot is its middle): bent bands, wide on top, that wind round something you do
    not see; the near side thick, the far side a hair, and paper between them (three drawings that take turns)"""
    p = Page(350, 350, 160 + f, (175, 175))
    x, y = p.c
    R = p.rng.uniform
    ph = f / 3
    n = 6
    sway = lambda t: 15 * math.sin(3.6 * t + ph * TAU)               # the whole of it bends like a rope
    # far side first
    for i in range(n):
        t = (i + ph) / n
        w = 22 + 104 * (1 - t) ** 1.15
        c = (x + sway(t), y - 122 + 248 * t)
        h = 7 + w * .15
        p.stroke([(c[0] + w * math.cos(u), c[1] - h * math.sin(u)) for u in np.linspace(.35, 2.6, 9)], 6.5 + 3 * (1 - t), COL if i % 2 else INK, .5, .5, .06)
    for i in range(n):
        t = (i + ph) / n
        w = 22 + 104 * (1 - t) ** 1.15
        c = (x + sway(t), y - 122 + 248 * t)
        h = 7 + w * .15
        k = 25 - 11 * t
        q = [(c[0] - w * math.cos(u), c[1] + h * math.sin(u) + 9 * (u / math.pi - .5)) for u in np.linspace(-.25, 2.75, 12)]
        p.stroke(q, k + 9, INK, press=[(0, .08), (.16, .6), (.45, 1), (.8, .7), (1, .06)], rough=.05)
        p.stroke(q[1:-1], k - 1, (COL, WHT)[i % 2], press=[(0, .1), (.16, .6), (.45, 1), (.8, .6), (1, .06)], rough=.06, dry=.25 if i % 2 == 0 else 0)
    # what it carries along, and its point that drags on the floor
    for (dx, dy, a, l, c) in (((-118, -58, 2.6, 26, INK), (112, 12, .2, 22, COL), (-64, 74, 2.9, 20, COL)),
                              ((124, -76, -.5, 26, INK), (-104, 6, 3.0, 22, COL), (60, 70, .3, 20, INK)),
                              ((-126, -96, 2.4, 22, COL), (120, -30, .1, 26, INK), (66, 92, .4, 18, COL)))[f]:
        p.dash(a, 0, l, 13, c, (x + dx, y + dy), .3, .7, bend=.3)
    for s in (-1, 1):
        p.stroke([(x + sway(1) + s * 12, y + 140), (x + sway(1) + s * 46, y + 134)], 11, INK, .2, .7)
    return p


def whiff(f, v):
    """it went through somebody: a curl of the wind stays on him · it opens · a hair of it"""
    p = Page(230, 180, 180 + f, (115, 90))
    x, y = p.c
    if f == 0:
        _furl(p, (x + 90, y - 30), (x - 30, y + 24), 32, 34, INK, -1, .9)
        p.stroke([(x + 84, y + 26), (x + 26, y + 52), (x - 34, y + 56)], 24, COL, .1, .8, .06, .5)
    elif f == 1:
        _furl(p, (x + 98, y - 46), (x + 6, y + 12), 34, 22, COL, -1, .7, .6)
        p.stroke([(x + 94, y + 32), (x + 48, y + 54), (x + 2, y + 60)], 15, INK, .1, .8, .06, .8)
    else:
        p.stroke([(x + 100, y - 52), (x + 64, y - 28), (x + 40, y - 2)], 11, INK, .3, .6)
        p.stroke([(x + 98, y + 42), (x + 70, y + 58)], 10, COL, .4, .5)
    return p


# --- 벼락 -------------------------------------------------------------------------------------------------------

def _zig(pts, w, lie=0.0):
    """a bolt round the corners pts, as wide as w says there: its two sides are the same line moved apart sideways (lie = 1:
    up and down), so that it thins where it turns, like a folded blade"""
    c, s = math.cos(lie * math.pi / 2), math.sin(lie * math.pi / 2)
    l = [(x - a / 2 * c - a * .1 * s, y - a / 2 * s - a * .1 * c) for (x, y), a in zip(pts, w)]
    r = [(x + a / 2 * c + a * .1 * s, y + a / 2 * s + a * .1 * c) for (x, y), a in zip(pts, w)]
    return l + r[::-1]


def _sliver(p, q0, q1, w, col, lw=0.0, at=.35):
    """a splinter of light from q0 to q1: fat at one place, pointed at both ends, one side straighter than the other"""
    a, b = np.array(q0, float), np.array(q1, float)
    d = b - a
    n = np.array([-d[1], d[0]]) / max(np.hypot(*d), 1e-6)
    pts = [a, a + d * at + n * w * .62, a + d * (at + .3) + n * w * .3, b, a + d * (at + .12) - n * w * .38]
    if lw:
        sharp(p, pts, col, lw)
    else:
        p.poly(pts, col)


def bolt(f, v):
    """lightning comes down on the spot: a black crack in the paper · it is there, folded and forked, and the floor spits · it
    comes apart in long splinters · the last of them"""
    p = Page(290, 390, 200 + f, (138, 332))
    x, y = p.c
    P = [(x + 44, y - 306), (x - 14, y - 196), (x + 34, y - 184), (x - 24, y - 92), (x + 20, y - 80), (x - 2, y + 2)]
    if f == 0:
        p.poly(_zig(P, (8, 14, 11, 16, 13, 1)), INK)
        _sliver(p, (x + 30, y - 180), (x + 88, y - 104), 13, INK, at=.2)
        _sliver(p, (x - 20, y - 88), (x - 72, y - 44), 11, INK, at=.2)
        for a, l in ((-.45, 66), (-2.6, 60)):
            p.dash(a, 12, l, 20, INK, (x, y), .1, .85)
    elif f == 1:
        arm = [(x + 30, y - 176), (x + 74, y - 136), (x + 62, y - 128), (x + 116, y - 62)]
        sharp(p, _zig(arm, (22, 24, 17, 1)), COL, 7)
        arm = [(x - 26, y - 88), (x - 62, y - 62), (x - 54, y - 56), (x - 98, y - 16)]
        sharp(p, _zig(arm, (17, 18, 13, 1)), COL, 6)
        sharp(p, _zig(P, (34, 60, 48, 58, 42, 1)), COL, 9)
        q = [(a - 7, b) for a, b in P]                 # the white of it lies to one side, broken at the folds
        p.poly(_zig([q[0], q[1]], (10, 27)), WHT)
        p.poly(_zig([(q[2][0], q[2][1] + 4), q[3]], (17, 26)), WHT)
        p.poly(_zig([(q[4][0] + 3, q[4][1] + 6), (x - 3, y - 26)], (17, 4)), WHT)
        for a, l, k, c in ((-.10, 116, 17, INK), (-.44, 98, 19, COL), (-2.72, 96, 19, COL), (-3.05, 118, 17, INK)):
            p.dash(a, 34, l, k, c, (x, y + 10), .12, .85, bend=.06)
    elif f == 2:
        _sliver(p, (x + 46, y - 304), (x - 4, y - 200), 19, COL, 6, .56)
        _sliver(p, (x + 38, y - 214), (x - 30, y - 96), 23, WHT, 6, .24)
        _sliver(p, (x + 24, y - 112), (x - 4, y - 6), 16, COL, 5.5, .2)
        _sliver(p, (x + 58, y - 262), (x + 40, y - 214), 9, INK, at=.5)
        _sliver(p, (x + 58, y - 168), (x + 108, y - 92), 15, INK, at=.4)
        _sliver(p, (x - 34, y - 88), (x - 84, y - 34), 13, INK, at=.4)
        _sliver(p, (x - 22, y - 230), (x - 40, y - 170), 11, INK, at=.4)
        for a, l, k, c in ((-.2, 122, 14, INK), (-.72, 96, 13, COL), (-2.4, 98, 13, COL), (-2.94, 124, 14, INK)):
            p.dash(a, l * .56, l, k, c, (x, y + 8), .3, .7)
    else:
        for a, b, c, d, w, col in ((44, -286, 30, -246, 11, INK), (8, -178, -14, -142, 13, COL), (92, -112, 110, -80, 9, INK), (14, -76, 4, -42, 10, COL), (-74, -44, -90, -22, 8, INK)):
            _sliver(p, (x + a, y + b), (x + c, y + d), w, col, at=.45)
        for a in (-.16, -2.98):
            p.dash(a, 100, 126, 10, INK, (x, y + 6), .4, .6)
    return p


def fork(f, v):
    """it jumps on to the next one (the thin end): a folded blade of light · torn at every fold · splinters (a strip)"""
    L, H = 300, 84
    p = Page(L, H, 220 + 10 * v + f)
    m = H / 2
    R = p.rng.uniform
    X = ((0, 62, 74, 146, 156, 232, 238, 298), (0, 44, 58, 118, 132, 198, 206, 298))[v]
    Y = ((2, -17, 13, -20, 16, -14, 12, 0), (-4, 16, -16, 18, -18, 13, -12, 0))[v]
    pts = [(a + 1, m + b) for a, b in zip(X, Y)]
    w = (17, 21, 21, 19, 17, 14, 12, 2)
    if f == 0:
        sharp(p, _zig(pts, w, 1.0), COL, 6)
        for i in (0, 2, 4):
            a, b = pts[i], pts[i + 1]
            p.poly(_zig([(a[0] + 6, a[1] - 1), (b[0] - 4, b[1] - 2)], (w[i] * .45, w[i] * .3), 1.0), WHT)
    elif f == 1:
        for i in range(0, 7, 2):
            a, b = pts[i], pts[i + 1]
            _sliver(p, (a[0] - 2, a[1] + R(-3, 3)), (b[0] + 2, b[1] + R(-3, 3)), w[i] * .62, COL if i % 4 == 0 else WHT, 5, (.2, .3, .5, .35)[i // 2])
    else:
        for i in range(0, 7, 2):
            a, b = pts[i], pts[i + 1]
            t = R(.3, .5)
            _sliver(p, (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + R(-6, 6)), (b[0] - 4, b[1] + R(-6, 6)), 8, INK if i % 4 else COL)
    return p


# --- 결정타: 큰 붓 ---------------------------------------------------------------------------------------------

def brush(f, v):
    """a paint brush as long as he is, its wet tip on the spot, its stick leaning ahead of the way it goes (+x): pressed down,
    all its hair bent back · whipping on · lifted off, a drop under it"""
    p = Page(350, 350, 300 + f, (120, 246))
    x, y = p.c
    a = (-.80, -.62, -.98)[f]
    d, n = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
    foot = (x + (30, 34, 12)[f], y - (34, 28, 52)[f])

    def at(u, w):                                      # u up along the stick, w across it
        return (foot[0] + d[0] * u + n[0] * w, foot[1] + d[1] * u + n[1] * w)
    # the hair: black, full of paint, its tip in the colour
    if f < 2:
        hair = [at(4, -25), (x - 6, y - 36), (x - 42, y - 12), (x - 74, y + 8), (x - 40, y + 15), (x + 4, y + 14), (x + 34, y + 4), at(6, 27)]
        tip = [(x - 24, y - 22), (x - 46, y - 8), (x - 74, y + 8), (x - 40, y + 14), (x + 2, y + 13), (x + 22, y + 6), (x - 2, y - 2)]
    else:
        hair = [at(4, -24), at(-22, -27), at(-52, -15), (x - 6, y + 12), at(-46, 14), at(-20, 27), at(6, 26)]
        tip = [at(-34, -21), at(-54, -13), (x - 6, y + 12), at(-46, 13), at(-30, 21), at(-38, 2)]
    h = closed(hair)
    p.shape(h, INK, 8)
    p.shape(closed(tip), COL, 0, None)
    p.stroke([at(-2, -8), at(-18, -10), ((x + at(-20, -8)[0]) / 2, (y - 20 + at(-20, -8)[1]) / 2)], 7, WHT, .2, .6, .08)
    # its collar and its stick, thick in the middle
    stick = [at(28, -13), at(84, -20), at(150, -14), at(196, -7), at(206, 0), at(196, 8), at(150, 14), at(84, 19), at(28, 13)]
    p.shape(closed(stick), WHT, 9)
    p.stroke([at(150, -13), at(154, 0), at(150, 13)], 11, COL, .05, .05)
    p.stroke([at(166, -11), at(170, 0), at(166, 11)], 7, COL, .05, .05)
    p.shape([at(-2, -27), at(30, -17), at(32, 0), at(30, 17), at(0, 28), at(-6, 0)], COL, 9)
    if f == 2:
        p.drop((x - 12, y + 52), 1.7, 24, 17, COL, INK, 5)
    else:
        for u, r, k in (((-104, -26), 9, INK), ((-90, -54), 6, COL)) if f == 0 else (((-112, -10), 8, COL), ((-84, -46), 7, INK)):
            p.blot((x + u[0] * .82, y + u[1]), r, k, .2)
    return p


def sweep(f, v):
    """the one stroke it paints, tail first (a strip bent round the blow, its outer edge up): wet and whole · the hairs show ·
    dry, torn into lanes · rags"""
    L, H = 460, 104
    p = Page(L, H, 320 + f)
    m = H / 2
    R = p.rng.uniform
    way = [(6, m + 8), (L * .3, m + 2), (L * .66, m - 3), (L - 5, m)]
    if f == 0:
        pr = [(0, .06), (.03, .5), (.10, .74), (.4, .9), (.8, 1), (.94, .94), (.985, .6), (1, .1)]
        p.stroke(way, 84, INK, press=pr, rough=.06)
        p.stroke([(18, m + 6), (L * .3, m), (L * .66, m - 4), (L - 17, m - 1)], 62, COL, press=pr, rough=.07)
        p.stroke([(L * .3, m - 17), (L * .6, m - 24), (L * .93, m - 20)], 12, WHT, .5, .3, .12)
        for i in range(5):                             # where it was set down the hair stands apart
            y = m - 18 + i * 11
            p.stroke([(2, y + 6), (24, y + 5), (L * R(.12, .26), y)], 5, OFF, .1, .6)
    elif f == 1:
        pr = [(0, .04), (.05, .4), (.4, .82), (.8, 1), (.95, .9), (.985, .55), (1, .08)]
        p.stroke(way, 80, INK, press=pr, rough=.08)
        p.stroke([(L * .06, m + 5), (L * .4, m - 1), (L * .97, m - 2)], 54, COL, press=pr, rough=.1)
        for i in range(16):
            x0, y = L * R(-.02, .62), m + R(-.5, .5) * 58
            p.stroke([(x0, y + 5), (x0 + L * R(.1, .2), y + 1), (x0 + L * R(.24, .4), y)], R(3, 6.5), OFF, .3, .6, n=40)
    elif f == 2:
        for i, dy in enumerate((-32, -20, -7, 6, 19, 31)):
            x0 = L * (.44, .3, .5, .36, .26, .52)[i]
            p.stroke([(x0, m + dy + 5), (L * .72, m + dy * 1.06), (L * (.99, .96, .985, .94, .98, .95)[i], m + dy)], (15, 19, 17, 20, 17, 13)[i], (INK, COL, COL, INK, COL, INK)[i], .5, .16, .1, dry=.8)
    else:
        for i in range(8):
            x0, dy = L * R(.5, .92), -34 + 9.6 * i
            p.stroke([(x0, m + dy + 2), (x0 + L * R(.03, .08), m + dy)], R(9, 13), INK if i % 3 == 0 else COL, .5, .4, .12, dry=.4)
    return p


def bead(f, v):
    """the brush is full: a fat drop of paint hangs there and trembles (two) · it falls, the next one is already coming"""
    p = Page(124, 182, 340 + f, (62, 40))
    x, y = p.c
    if f < 2:
        s = (0, 7)[f]
        q = [(x - 9, y - 8), (x - 15, y + 18 + s), (x - 29 + s * .5, y + 46 + s), (x - 25, y + 68 + s), (x - 2, y + 80 + s), (x + 24, y + 69 + s), (x + 28 - s * .5, y + 46 + s), (x + 14, y + 18 + s), (x + 8, y - 9)]
    else:
        q = [(x - 12, y - 8), (x - 17, y + 8), (x - 14, y + 24), (x, y + 30), (x + 14, y + 23), (x + 16, y + 7), (x + 10, y - 9)]
        c = [(x + 1, y + 50), (x - 13, y + 78), (x - 16, y + 98), (x, y + 111), (x + 16, y + 98), (x + 12, y + 76)]
        p.shape(closed(c), COL, 9)
        p.stroke([(x - 5, y + 82), (x - 7, y + 96)], 7, WHT, .4, .4)
    p.shape(closed(q), COL, 9)
    if f < 2:
        p.stroke([(x - 12, y + 34 + s), (x - 15, y + 50 + s), (x - 9, y + 62 + s)], 9, WHT, .4, .4)
    return p


# --- 집중 공격: 빨판 화살 ---------------------------------------------------------------------------------------

def dart(f, v):
    """a toy dart sticks to the top of somebody's head by its rubber cup (the spot): its shaft still trembles, to and fro
    (three) · a blow makes it whip right over"""
    p = Page(270, 312, 360 + f, (130, 272))
    x, y = p.c
    bend = (-16, 5, 22, 78)[f]
    l = 172

    def shaft(t, w=0.0):                               # t 0 at the cup .. 1 at the end, w across
        a = -math.pi / 2 + bend / 78 * 1.05 * t ** 1.3
        q = np.array([0.0, 0.0])
        for u in np.linspace(0, t, 12)[1:]:
            b = -math.pi / 2 + bend / 78 * 1.05 * u ** 1.3
            q = q + np.array([math.cos(b), math.sin(b)]) * l * t / 11
        return (x + q[0] - math.sin(a) * w, y - 26 + q[1] + math.cos(a) * w)
    # two feathers, their ends cut slanting
    for s in (-1, 1):
        q = [shaft(.62, s * 5), shaft(.72, s * 30), shaft(1.06, s * 33), shaft(1.0, s * 5)]
        p.poly_ink(q, COL if s > 0 else WHT, 8)
        p.stroke([shaft(.76, s * 24), shaft(.90, s * 8)], 5.5, INK, .1, .4)
        p.stroke([shaft(.88, s * 27), shaft(.98, s * 9)], 5.5, INK, .1, .4)
    way = [shaft(t) for t in (0, .25, .5, .75, 1.04)]
    p.stroke(way, 25, INK, .02, .02, .03)
    p.stroke(way, 11, WHT, .04, .04, .03)
    for t in (.24, .44):
        p.stroke([shaft(t, -5), shaft(t + .02, 5)], 12, COL, .05, .05)
    # the cup: a rubber bell pressed flat
    k = (0, 0, 0, 5)[f]
    p.shape(closed([(x - 11, y - 42), (x - 15, y - 26), (x - 32 - k, y - 10), (x - 36 - k, y + 2), (x, y + 6), (x + 36 + k, y + 2), (x + 32 + k, y - 10), (x + 15, y - 26), (x + 11, y - 42), (x, y - 45)]), COL, 9)
    p.stroke([(x - 23, y - 8), (x - 12, y - 24)], 7, WHT, .3, .3)
    if f == 3:
        for s in (-1, 1):
            p.stroke([(x + s * 50, y + 2), (x + s * 74, y - 6)], 13, INK, .2, .7, .06)
        p.stroke([(x + 8, y - 212), (x + 52, y - 214), (x + 92, y - 190)], 12, INK, .7, .3, .07, dry=.4)
    elif f != 1:
        s = -1 if f == 0 else 1
        p.stroke([shaft(.8, 50 * s), shaft(.96, 52 * s)], 9, INK, .3, .5, .06)
    return p


# --- 달리며 베기: 지퍼 -------------------------------------------------------------------------------------------

def seam(f, v):
    """the way he ran, still shut: the little teeth of a zipper, hooked into each other (a strip)"""
    L, H = 470, 40
    p = Page(L, H, 380)
    m = H / 2
    R = p.rng.uniform
    for i in range(29):
        x = 10 + i * 15.8
        s = -1 if i % 2 else 1
        p.stroke([(x - 2 + R(-1, 1), m + s * R(11, 14)), (x + R(-1, 1), m + s * 3), (x + R(-1, 2), m - s * 5)], 8.5, INK, .1, .25, .06)
    return p


def zip_(f, v):
    """a zipper is torn open along the way he ran (a strip; the slider runs to the right): begun · nearly there · wide open ·
    the teeth jump off it"""
    L, H = 470, 120
    p = Page(L, H, 384 + f)
    m = H / 2
    R = p.rng.uniform
    end = (190, 350, 440, 0)[f]
    wide = (17, 27, 31, 40)[f]

    def gap(x, e):                                     # half of how far it gapes at x
        t = np.clip(x / e, 0, 1)
        return wide * np.sin(np.clip(t * 1.35, 0, 1) * math.pi / 2) ** .8 * np.clip((1 - t) * 3.2, 0, 1) ** .7
    if f == 3:
        for i in range(13):
            x = 26 + i * 34 + R(-7, 7)
            s = -1 if i % 2 else 1
            y = m + s * R(24, 44)
            a = s * R(.3, 1.4)
            q = [(-4.5, -8), (4.5, -8), (5.5, 8), (-5.5, 7)]
            q = [(x + u * math.cos(a) - w * math.sin(a), y + u * math.sin(a) + w * math.cos(a)) for u, w in q]
            p.poly_ink(q, WHT if i % 3 else COL, 4)
        for s in (-1, 1):
            p.stroke([(L * .3, m + s * 13), (L * .62, m + s * 17), (L * .9, m + s * 8)], 9, COL if s < 0 else INK, .4, .5, .08, dry=.7)
        return p
    xs = np.linspace(4, end, 60)
    g = gap(xs, end)
    up, dn = np.c_[xs, m - g], np.c_[xs, m + g]
    p.poly(np.vstack([np.c_[xs, m - g - 4], np.c_[xs, m + g + 4][::-1]]), COL)
    p.stroke(up[::6], 9, INK, .05, .05, .06)
    p.stroke(dn[::6], 11, INK, .05, .05, .06)
    k = 0
    for x in np.arange(18, end - 16, 17.0):
        h = float(gap(np.array([x]), end)[0])
        for s in (-1, 1):
            xx = x + (0 if s < 0 else 8)
            q = [(xx - 5, m + s * (h + 5)), (xx + 5, m + s * (h + 4)), (xx + 4 + R(-1, 1), m + s * (h - 8)), (xx - 4 + R(-1, 1), m + s * (h - 7))]
            p.poly_ink(q, WHT, 3.6)
        k += 1
    for i in range(int((end + 40) / 15.8), 29):        # still shut ahead of it
        x = 10 + i * 15.8
        s = -1 if i % 2 else 1
        p.stroke([(x - 2, m + s * 12), (x, m + s * 3), (x + 1, m - s * 5)], 8.5, INK, .1, .25, .06)
    # the slider, its tab flung back
    x = min(end, L - 30)
    p.poly_ink([(x - 20, m - 17), (x + 8, m - 19), (x + 25, m - 9), (x + 26, m + 9), (x + 8, m + 19), (x - 20, m + 16), (x - 9, m)], WHT, 6)
    p.stroke([(x + 4, m), (x - 16, m - 22), (x - 44, m - 34)], 15, INK, .1, .1)
    p.stroke([(x - 12, m - 19), (x - 40, m - 32)], 6, COL, .1, .1)
    p.blot((x + 5, m), 7, INK)
    return p


# --- 마무리: 가위 ----------------------------------------------------------------------------------------------

def snip(f, v):
    """a pair of scissors comes from the left and cuts the spot (it lies between the blades): wide open · snapped shut, the air
    parts to both sides · it is gone, what it cut falls in two · bits of paper"""
    p = Page(396, 260, 400 + f, (254, 130))
    x, y = p.c
    if f < 2:
        half = (.50, .055)[f]
        piv = (x + (-74, -58)[f], y)
        for s in (1, -1):                              # the lower blade first, the upper one over it
            a = half * s

            def at(u, w, a=a, s=s):
                w *= s
                return (piv[0] + u * math.cos(a) - w * math.sin(a), piv[1] + u * math.sin(a) + w * math.cos(a))
            # the bow for the fingers: a fat bent loop in the colour, with a hole in it (it lies on the other side of the screw)
            k = 1.0 if s > 0 else .86
            loop = [at(-34, -10), at(-60, -34 * k), at(-94, -42 * k), at(-122, -28 * k), at(-124, -4), at(-100, 11), at(-66, 6)]
            c = closed(loop)
            q = np.vstack([c, c[:6]])
            p.stroke([at(10, 1), at(-16, -3), at(-40, -9)], 33, INK, .05, .05, .03)
            for w, col in ((31, INK), (13, COL)):
                p.stroke(q[::3], w, col, press=[(0, 1), (1, 1)], rough=.03, n=120)
            p.stroke([at(8, 1), at(-16, -3), at(-42, -11)], 14, COL, .05, .05, .03)
            # the blade: a straight cutting edge inside, a bellied back
            sharp(p, [at(-6, -9), at(30, -7), at(124, -3), at(112, 5), at(66, 17), at(18, 19), at(-6, 13)], WHT, 8)
            p.stroke([at(24, 6), at(58, 6), at(92, 3)], 5.5, INK, .2, .5, .05)
        p.blot(piv, 13, INK, .05)
        p.blot((piv[0] - 1, piv[1] - 1), 5.5, WHT, .05)
    if f == 1:                                         # snip
        for a, r0, r1, w, c in ((-1.30, 40, 98, 22, INK), (1.30, 40, 96, 22, INK), (-.62, 78, 116, 17, COL), (.62, 78, 114, 17, COL), (0, 88, 122, 15, INK)):
            p.dash(a, r0, r1, w, c, (x + 6, y), .12, .8)
    elif f == 2:                                       # a strip of paper, cut through: its two halves tip away from each other
        for s, da in ((-1, -.34), (1, .30)):
            at = turned((x + 26 * s, y + 8), da, 1.0)
            q = [at(-15, 58), at(16, 60), at(15, 8 + 9 * s), at(-14, 8 - 9 * s)]
            q2 = [at(-14, -2 - 9 * s), at(15, -2 + 9 * s), at(14, -56), at(-16, -58)]
            p.poly_ink(q if s < 0 else q2, COL if s < 0 else WHT, 8)
            k = q if s < 0 else q2
            m0 = ((k[0][0] + k[3][0]) / 2, (k[0][1] + k[3][1]) / 2)
            m1 = ((k[1][0] + k[2][0]) / 2, (k[1][1] + k[2][1]) / 2)
            p.stroke([m0, m1], 6, WHT if s < 0 else COL, .05, .05)
        for a, r0, r1, w, c in ((-2.6, 60, 88, 12, INK), (.35, 64, 94, 12, INK), (-.9, 72, 94, 11, COL)):
            p.dash(a, r0, r1, w, c, (x, y), .3, .7)
    elif f == 3:
        for i, (dx, dy, a) in enumerate(((-44, -30, .4), (30, -52, 1.2), (52, 18, .2), (-20, 48, 2.0), (6, -8, .8))):
            c, s_ = math.cos(a), math.sin(a)
            q = [(-10, -6), (9, -7), (11, 6), (-8, 6)]
            p.poly([(x + dx + u * c - w * s_, y + dy + u * s_ + w * c) for u, w in q], (COL, INK, COL)[i % 3])
    return p


# --- 회전 칼날: 톱날 -------------------------------------------------------------------------------------------

def saw(f, v):
    """the disc of a saw: hooked teeth, no two of a size, one of them broken; the hub in the colour (three drawings, each a
    little further round)"""
    p = Page(260, 260, 420 + f, (130, 130))
    c = p.c
    R = p.rng.uniform
    n = 9
    a0 = TAU / n * f / 3
    size = (1.0, .92, 1.06, .97, .70, 1.03, .94, 1.08, .96)
    pts = []
    for i in range(n):
        a = a0 + TAU * i / n
        s = size[i]
        # a tooth: a long slow back, a tip that hangs over, a deep throat
        pts += [polar(c, a + .02, 60), polar(c, a + .20, 70 + 4 * s), polar(c, a + .44, 78 + 14 * s), polar(c, a + .66, 78 + 22 * s if s > .8 else 84)]
        if s < .8:
            pts += [polar(c, a + .60, 77)]
        else:
            pts += [polar(c, a + .61, 82), polar(c, a + .64, 68)]
    o = []
    for q in pts:
        o.append((q[0] + R(-1, 1), q[1] + R(-1, 1)))
    o = np.array(o)
    g = np.array(grown(o, 8.0, 1.7))
    for t in (0, .5, 1):
        p.poly(g + (2.5 * t, 4 * t), INK)
    p.poly(ring_pts(c, 78, 0, 360), INK)
    p.poly(o, WHT)
    # slots cut into the blade, and a gleam
    for i in range(3):
        a = a0 + TAU * i / 3 + .5
        p.stroke([polar(c, a, 40), polar(c, a + .12, 50), polar(c, a + .34, 58)], 8, INK, .3, .5, .06)
    p.stroke(ring_pts(c, 62, 205, 262), 7, COL, .5, .5, .08)
    p.blot(c, 30, INK, .05)
    p.blot((c[0] - 1, c[1] - 1), 22, COL, .06)
    q = turned(c, -a0 - .3, 1.0)
    p.poly([q(-8, -8), q(9, -7), q(8, 9), q(-7, 8)], INK)
    return p


def whir(f, v):
    """the air it has cut, thickest at the disc (a strip, tail first): two drawings that take turns"""
    p = Page(200, 60, 430 + f)
    m = 30
    p.stroke([(4, m + 10), (90, m + 2), (194, m - 6)], 17, COL, .7, .15, .07, dry=.7)
    p.stroke([((50, 80)[f], m - 14), (130, m - 13), (190, m - 17)], 9, INK, .7, .2, .07, dry=.4)
    p.stroke([((96, 60)[f], m + 18), (150, m + 12), (192, m + 8)], 8, INK, .7, .2, .07, dry=.4)
    return p


# --- 다칠수록 세게: 뿔 -------------------------------------------------------------------------------------------

def horn(f, v):
    """a horn grows out of the side of a head (its root is the spot, it bends outwards and up): a bud · longer · bent · full and
    ringed. v: the other horn, not quite the same"""
    p = Page(220, 260, 440 + 10 * v + f, (66, 200))
    x, y = p.c
    l = (.36, .62, .84, 1.0)[f] * (1.0, .94)[v]
    b = (.30, .62, .9, 1.0)[f]
    w = 27 + 6 * l
    mid = [(x, y), (x + 40 * b + 8, y - 34 * l), (x + 84 * b * l + 6, y - 78 * l), (x + 80 * b * l + (2, 10)[v], y - 128 * l), (x + 46 * b * l + (0, 14)[v], y - 168 * l)]
    m = curve(mid, 60)
    d = np.gradient(m, axis=0)
    d /= np.hypot(*d.T)[:, None]
    n = np.c_[-d[:, 1], d[:, 0]]
    t = np.linspace(0, 1, 60)
    h = (w * (1 - t) ** .72 + 1.0)[:, None]
    a_, b_ = m + n * h, m - n * h
    p.poly_ink(np.vstack([a_, b_[::-1]]), WHT, 9)
    # its outer half in the colour, and the rings it has grown
    p.poly(np.vstack([(m + n * h * .1)[2:], (m + n * h)[2:][::-1]]), COL)
    for i, u in enumerate(((.3,), (.2, .5), (.16, .36, .58), (.14, .31, .48, .66))[f]):
        k = int(u * 59)
        q0, q1 = m[k] - n[k] * h[k] * 1.02, m[k] + n[k] * h[k] * 1.02
        p.stroke([q0, m[k] + d[k] * 7, q1], 8 - i, INK, .1, .1, .05)
    return p


# --- 터지는 치명타: 팝콘 -----------------------------------------------------------------------------------------

def _puffed(p, q, a, s, fill, lw=7.0, kind=0):
    """one piece of popcorn: fat knobs of all sizes that have burst out of a bit of husk, with deep notches between them"""
    knobs = (((-16, -8, 19), (10, -14, 22), (20, 12, 16), (-4, 17, 20)),
             ((-14, 4, 23), (15, -9, 18), (8, 19, 17), (-6, -20, 13)),
             ((0, -14, 21), (-19, 10, 16), (16, 12, 21)),
             ((-26, -14, 17), (-3, -29, 18), (23, -19, 16), (29, 8, 15), (-29, 14, 14), (2, 20, 20)))[kind]
    ca, sa = math.cos(a) * s, math.sin(a) * s
    K_ = [(q[0] + x * ca - y * sa, q[1] + x * sa + y * ca, r * s * p.rng.uniform(.93, 1.07)) for x, y, r in knobs]
    m = (q[0], q[1])
    out = []
    for t in np.linspace(0, TAU, 90, endpoint=False):          # the outline of all of them together
        d = (math.cos(t), math.sin(t))
        far = 4.0
        for x, y, r in K_:
            fx, fy = m[0] - x, m[1] - y
            bb = fx * d[0] + fy * d[1]
            disc = bb * bb - (fx * fx + fy * fy - r * r)
            if disc > 0:
                far = max(far, -bb + math.sqrt(disc))
        out.append((m[0] + d[0] * far, m[1] + d[1] * far))
    for t in (0, .5, 1):
        p.poly([(m[0] + (x - m[0]) + lw * .3 * t, m[1] + (y - m[1]) + lw * .45 * t) for x, y in grown(out, lw, 1.5)], INK)
    p.poly(out, WHT)
    # the husk it sits in, off to one side, and the crease where two knobs meet
    x, y, r = K_[-1]
    t = math.atan2(y - m[1], x - m[0])
    p.poly([polar((x, y), t + u, r * k) for u, k in ((-1.5, .97), (-.75, 1.0), (0, .98), (.75, 1.0), (1.5, .97), (1.9, .55), (2.6, .12), (-2.3, .3), (-1.8, .5))], fill)
    x, y, r = K_[0]
    t = math.atan2(m[1] - y, m[0] - x)
    p.stroke([polar((x, y), t + u, r * .98) for u in (.75, .3, -.15)], 5.5 * min(1.2, s + .2), INK, .1, .7, .05)


def pop(f, v):
    """popcorn (the game turns its white into a crit's gold): the kernel splits · it jumps open, huge, small ones with it · they fly apart, no two alike · the last ones, small"""
    p = Page(364, 364, 460 + f, (180, 184))
    c = p.c
    R = p.rng.uniform
    if f == 0:
        at = turned(c, .3, 1.25)
        p.shape(closed([at(0, -44), at(-34, -14), at(-30, 20), at(0, 36), at(30, 22), at(34, -12)]), WHT, 10)
        for q, r in ((at(-15, 34), 17), (at(13, 38), 20), (at(-2, 52), 15)):          # the white swells out of its top
            p.blot(q, r + 6, INK, .04)
        for q, r in ((at(-15, 34), 15), (at(13, 38), 18), (at(-2, 52), 13), (at(0, 34), 13)):
            p.blot(q, r, COL, .04)
        p.stroke([at(-31, 24), at(-16, 14), at(-6, 24), at(6, 12), at(18, 22), at(31, 20)], 7, INK, .1, .1)      # the torn edge
        p.stroke([at(6, 12), at(-2, -4), at(7, -16)], 7, INK, .05, .6)                                    # it runs down
        for a, r in ((-2.6, 80), (-.35, 82), (.7, 70), (2.5, 70)):
            p.dash(a, r - 16, r + 10, 15, INK, c, .2, .7)
    elif f == 1:                                       # one big one, the others small and anywhere
        for i, (a, r, s) in enumerate(((-2.45, 104, .62), (-1.25, 116, .8), (.12, 122, .5), (2.05, 100, .72))):
            _puffed(p, polar(c, a, r), a * 1.7, s, COL, 7, i % 3)
        q = (c[0] - 3, c[1] + 2)
        _puffed(p, q, .1, 1.78, COL, 10, 3)
        for t, r0, r1, bow in ((-2.55, 58, 20, .5), (-1.25, 60, 14, -.45), (-.1, 60, 26, .5), (2.75, 60, 24, -.4)):    # the folds between its knobs
            p.stroke([polar(q, t, r0), polar(q, t + bow * .5, (r0 + r1) / 2), polar(q, t + bow, r1)], 9, INK, .05, .7, .05)
        p.stroke([polar(q, .75, 34), polar(q, 1.35, 26), polar(q, 2.0, 36)], 8, WHT, .3, .3, .05)          # the kernel it came out of
        for a, r in ((-.55, 104), (.95, 96), (-1.85, 100), (2.95, 98)):
            p.dash(a, r - 8, r + 22, 13, INK, c, .3, .6)
    elif f == 2:
        for i, (a, r, s) in enumerate(((-2.3, 92, 1.32), (-.62, 116, 1.05), (.9, 84, .78), (2.45, 122, .62), (-1.42, 136, .5), (.22, 140, .42))):
            q = polar(c, a, r)
            for d in (-.16, .1):                       # where it came from
                p.stroke([polar(c, a + d, r - 26 - 34 * s), polar(c, a + d * .9, r - 14 - 24 * s)], 9, INK, .6, .2, .05)
            _puffed(p, q, a * 2.3 + 1, s, COL, 7 if s > .7 else 6, (i + 1) % 3)
    else:
        for i, (a, r, s) in enumerate(((-2.2, 122, .62), (-.5, 144, .46), (1.05, 118, .34))):
            _puffed(p, polar(c, a, r), a * 2.9 + 2, s, COL, 5, i)
        for i, (a, r) in enumerate(((-1.3, 150), (.3, 138), (2.6, 140))):
            at = turned(polar(c, a, r), a, .7)
            p.poly([at(-12, -6), at(0, -12), at(13, -4), at(6, 9), at(-8, 8)], COL if i % 2 else INK)
    return p


# --- 몰아치기: 바람개비 ------------------------------------------------------------------------------------------

def wheel(f, v):
    """a pinwheel on its stick (the pin is the spot): four folded sails of paper, two in the colour, further round each time
    (three) · spinning too fast to see: every sail is smeared out behind its tip (two)"""
    p = Page(300, 344, 480 + f, (150, 152))
    c = p.c
    R = p.rng.uniform
    p.stroke([(c[0] + 3, c[1] + 6), (c[0] + 6, c[1] + 84), (c[0] + 2, c[1] + 170)], 14, INK, .03, .05, .03)
    p.stroke([(c[0] + 2, c[1] + 40), (c[0] + 4, c[1] + 90), (c[0] + 1, c[1] + 160)], 5, WHT, .1, .1, .03)
    if f < 3:
        a0 = f * (TAU / 4) / 3 + .1
        for i in range(4):
            a = a0 + TAU / 4 * i
            at = turned(c, -a, (1.0, .93, 1.04, .97)[i])
            sail = [at(2, 4), at(10, 52), at(40, 84), at(92, 78), at(78, 42), at(46, 14)]
            p.poly_ink(np.vstack([curve(sail[:4], 16), curve(sail[3:] + [sail[0]], 16)[1:-1]]), COL if i % 2 else WHT, 8)
            p.poly_ink([at(2, 4), at(38, 40), at(92, 78), at(78, 42), at(46, 14)], WHT if i % 2 else COL, 5)  # the side that is folded over
    else:                                              # each sail is drawn out behind its tip, in a bend, down to bristles
        a0 = (f - 3) * TAU / 8 + .35
        for i in range(4):
            a = a0 + TAU / 4 * i
            at = turned(c, -a, (1.0, .95, 1.03, .98)[i])
            back = [at(98 * math.cos(t), 98 * math.sin(t)) for t in (.62, .30, -.02, -.34, -.62)]
            deep = [at(q * math.cos(t), q * math.sin(t)) for q, t in ((76, -.50), (62, -.24), (48, -.02), (30, .10))]
            p.poly_ink(np.vstack([curve([at(3, 3), at(24, 40), back[0]], 12), curve(back, 20)[1:], curve(deep, 14), [at(3, 3)]]), COL if i % 2 else WHT, 8)
            for q in (90, 77, 65):                     # the wind of it
                k = (q - 60) / 30
                p.stroke([at(q * math.cos(t), q * math.sin(t)) for t in (.42 - .1 * k, .1, -.22, -.5 - .25 * k)], 7, WHT if i % 2 else INK, .2, .7, .05, dry=.5)
    p.blot(c, 14, INK, .06)
    p.blot((c[0] - 1, c[1] - 1), 7, WHT, .06)
    return p


# --- 스킬 충전: 태엽 열쇠 ----------------------------------------------------------------------------------------

def key(f, v):
    """the key of a clockwork toy (what it is stuck into is to the right, at the spot): seen flat · turned half away · on edge ·
    flat again, it clicks"""
    p = Page(276, 236, 500 + f, (216, 118))
    x, y = p.c
    h = (1.0, .62, .20, 1.0)[f]
    p.stroke([(x + 10, y), (x - 40, y + 1), (x - 78, y)], 27, INK, .03, .03, .03)
    p.stroke([(x + 4, y - 2), (x - 40, y - 1), (x - 74, y - 2)], 10, WHT, .05, .05, .03)
    p.poly_ink([(x - 24, y - 17), (x - 10, y - 18), (x - 9, y + 17), (x - 23, y + 18)], COL, 7)
    for s in (-1, 1):                                  # its two wings, each with a hole
        w = [(x - 76, y + s * 2), (x - 84, y + s * 22 * h), (x - 70, y + s * 54 * h), (x - 88, y + s * 84 * h), (x - 124, y + s * 88 * h), (x - 146, y + s * 60 * h), (x - 138, y + s * 26 * h), (x - 108, y + s * 5 * h)]
        if h > .5:
            p.shape(closed(jag(p, w, 1.5)), COL, 10)
            p.blot((x - 108, y + s * 54 * h), 19, INK, .06, squash=max(.5, h))
            p.blot((x - 107, y + s * 54 * h), 12, WHT, .06, squash=max(.5, h))
        elif s < 0:
            p.shape(closed([(x - 72, y - 13), (x - 104, y - 19), (x - 144, y - 14), (x - 148, y + 6), (x - 112, y + 17), (x - 72, y + 12)]), COL, 10)
            p.stroke([(x - 130, y - 3), (x - 104, y - 1), (x - 84, y - 3)], 7, WHT, .3, .3)
    if f in (1, 2):                                    # which way it goes round
        s = 1 if f == 1 else -1
        p.stroke([(x - 152, y - 66 * s), (x - 170, y - 30 * s), (x - 170, y + 14 * s)], 13, INK, .7, .2, .06)
    if f == 3:                                         # click
        for a, r0, r1, w, c in ((-2.5, 116, 142, 15, INK), (2.5, 116, 142, 15, INK), (-1.86, 100, 122, 13, COL), (1.86, 100, 122, 13, COL)):
            p.dash(a, r0 * .72, r1 * .72, w, c, (x - 74, y), .2, .7)
    return p


# --- 보호막: 비눗방울 -------------------------------------------------------------------------------------------

def bubble(f, v):
    """a soap bubble as tall as he is (its middle is the spot): its skin wobbles like jelly, a window of light bends over it,
    and three small bubbles cling to it on the outside (three drawings that take turns)"""
    p = Page(356, 396, 520 + f, (170, 196))
    x, y = p.c
    W_ = ((0, 8, -5, 4, -6, 5, 7, -5), (6, -5, 5, -4, 3, 7, -5, 3), (-5, 4, 7, 5, -3, -2, 3, 7))[f]
    pts = []
    for i in range(8):
        a = math.radians(-100 + 45 * i)
        pts.append((x + math.cos(a) * (112 + W_[i]), y + math.sin(a) * (146 + W_[(i + 3) % 8])))
    c = closed(pts)
    n = len(c)
    m = np.array([x, y])

    def skin(a, b, k=1.0, steps=24):
        return m + (np.array([c[int((a + (b - a) * t) * n) % n] for t in np.linspace(0, 1, steps)]) - m) * k
    p.stroke(skin(.90, 1.30, 1), 8, INK, .3, .3, .05)              # thin where the light falls through it ..
    p.stroke(skin(.27, .93, 1, 40), 13, INK, .22, .22, .05)        # .. thick round the rest
    # the colours that swim in it, one long and one short, and one up on the right
    p.stroke(skin(.44, .66, .89), 12, COL, .4, .6, .06)
    p.stroke(skin(.50, .60, .78), 8, COL, .4, .6, .06)
    p.stroke(skin(.09, .20, .88), 13, COL, .5, .4, .06)
    # the window: two bent panes and the bar between them
    for a, b in ((.800, .850), (.862, .925)):
        o, i = skin(a, b, .87, 8), skin(a, b, .70, 8)
        p.poly_ink(np.vstack([o, i[::-1]]), OFF, 6)
    # the small ones that cling to it
    for t, r, k in ((.305, 30, 1.10), (.375, 19, 1.115), (.74, 21, 1.10)):
        q = m + (np.array(c[int((t + (0, .006, -.006)[f]) * n) % n]) - m) * k
        p.shape(closed([polar(q, u, r * (1 + .06 * math.sin(3 * u + f))) for u in np.linspace(0, TAU, 9)[:-1]]), WHT, 8)
        p.stroke([polar(q, u, r * .66) for u in (.2, .8, 1.5)], r * .3, COL, .3, .3)
        p.stroke([polar(q, u, r * .60) for u in (3.0, 3.5, 4.0, 4.5)], 4.5, INK, .3, .3)
    return p


def bubpop(f, v):
    """it bursts: a hole on the right, the skin runs back from it all round and curls up · it hangs in the air in curled rags,
    with drops between · the last drops"""
    p = Page(420, 470, 540 + f, (205, 235))
    x, y = p.c
    R = p.rng.uniform

    def on(a, k):
        t = math.radians(a)
        return (x + math.cos(t) * 112 * k, y + math.sin(t) * 146 * k)
    if f == 0:
        q = [on(34, .84), on(28, 1.0), on(40, 1.08), on(62, 1.04)] + [on(t, 1.0 + .03 * math.sin(t)) for t in range(84, 280, 14)] + [on(296, 1.05), on(316, 1.1), on(330, 1.02), on(322, .86)]
        p.stroke(q, 19, INK, press=[(0, .3), (.05, .9), (.3, .8), (.55, .6), (.8, .8), (.95, 1), (1, .3)], rough=.06, n=240)
        p.stroke(q[1:-1], 8, COL, press=[(0, .5), (.3, .9), (.55, .5), (.8, .9), (1, .6)], rough=.06, n=240)
        for a, r0, r1, w, c in ((-.42, 60, 128, 21, INK), (0, 74, 150, 24, COL), (.44, 60, 124, 19, INK)):
            p.dash(a, r0, r1, w, c, (x + 34, y), .2, .75)
    elif f == 1:
        for i, (a, l, k) in enumerate(((8, 16, 1.2), (58, 26, 1.12), (108, 18, 1.2), (150, 24, 1.1), (200, 17, 1.18), (244, 25, 1.12), (296, 17, 1.22), (334, 13, 1.12))):
            s = 1 if i % 2 else -1
            q = [on(a - s * l, k * .96), on(a - s * l * .3, k * 1.03), on(a + s * l * .5, k * 1.0), on(a + s * l * .95, k * .90), on(a + s * l * .7, k * .80)]
            p.stroke(q, 16, INK, press=[(0, .1), (.4, .9), (.8, 1), (1, .3)], rough=.07)
            p.stroke(q, 6.5, COL if i % 3 else WHT, press=[(0, .1), (.4, .9), (.8, 1), (1, .2)], rough=.07)
        for a, k, r in ((34, 1.32, 9), (82, 1.24, 6), (128, 1.30, 8), (176, 1.34, 6), (222, 1.28, 9), (270, 1.22, 6), (314, 1.36, 8)):
            p.blot(on(a, k), r, INK if r < 8 else COL, .12)
    else:
        for i, a in enumerate(range(14, 360, 45)):
            a += R(-10, 10)
            p.blot(on(a, 1.42), R(4, 7.5), COL if i % 2 else INK, .15)
    return p


def suds(f, v):
    """small bubbles go up from where he stands: three · they have risen, one is gone · the last one bursts"""
    p = Page(230, 250, 560 + f, (115, 180))
    x, y = p.c
    for i, (dx, dy, r) in enumerate((((-52, 14, 25), (34, -4, 32), (-8, -46, 15), (66, 32, 13)),
                                     ((-58, -48, 24), (42, -66, 32), (-4, -98, 16)),
                                     ((48, -124, 28), (-60, -106, 0), (-2, -148, 14)))[f]):
        q = (x + dx, y + dy)
        if r == 0:
            for a in (-2.6, -1.6, -.6, .5, 1.6, 2.7):
                p.dash(a, 14, 27, 9, INK, q, .3, .6)
            continue
        p.blot(q, r, INK, .05)
        p.blot(q, r - 7, WHT, .05)
        if r > 20:
            p.stroke(ring_pts(q, r - 11, 20, 120), 7, COL, .5, .5)
            p.stroke(ring_pts(q, r - 13, 200, 262), 5, INK, .4, .4)
    return p


# --- 오뚝이 -----------------------------------------------------------------------------------------------------

def doll(f, v):
    """the tumbler that always stands up again (its round bottom is the spot): knocked flat to the left · it swings over to the
    right · back · not so far · it stands. A white face without a mouth: he is in front of it"""
    p = Page(600, 400, 580 + f, (300, 366))
    a = (-1.22, .74, -.46, .22, 0)[f]
    # it rolls on its bottom: the middle of that circle stays over the floor and wanders along
    r = 118
    mid = (p.c[0] + r * a * .62, p.c[1] - r)
    ca, sa = math.cos(a), math.sin(a)

    def at(u, w):                                      # u to the right, w up from the middle of the bottom circle
        return (mid[0] + u * ca + w * sa, mid[1] + u * sa - w * ca)
    body = [at(0, -r), at(-66, -98), at(-110, -46), at(-112, 12), at(-78, 58), at(-60, 84), at(-70, 124), at(-46, 168), at(0, 184),
            at(46, 168), at(70, 124), at(60, 84), at(78, 58), at(112, 12), at(110, -46), at(66, -98)]
    c = closed(body)
    p.shape(c, WHT, 10)
    # the colour: its belly, and the hood round the face
    belly = [at(0, -r + 4), at(-64, -94), at(-105, -45), at(-107, 8), at(-60, 20), at(0, 12), at(60, 20), at(107, 8), at(105, -45), at(64, -94)]
    p.shape(closed(belly), COL, 0, None)
    p.stroke([at(-106, 12), at(-60, 24), at(0, 15), at(60, 24), at(106, 12)], 8, INK, .1, .1, .05)
    hood = [at(-64, 96), at(-68, 126), at(-45, 164), at(0, 180), at(45, 164), at(68, 126), at(64, 96), at(48, 128), at(22, 150), at(-22, 150), at(-48, 128)]
    p.poly(hood, COL)
    p.stroke([at(-62, 92), at(-46, 130), at(-20, 150), at(20, 150), at(46, 130), at(62, 92)], 7, INK, .1, .1, .05)
    p.stroke([at(-58, 80), at(0, 62), at(58, 80)], 7, INK, .1, .1, .05)
    # a white band down its belly, and two buttons
    for w in (-22, -62):
        p.blot(at(0, w), 13, INK, .07)
        p.blot(at(-1, w + 1), 7, WHT, .07)
    p.stroke([at(-86, -18), at(-82, -50), at(-60, -78)], 10, WHT, .4, .4, .06)
    # its eyes: shut tight while it is down, open when it is up
    for s in (-1, 1):
        if f == 0:
            p.stroke([at(18 * s, 122), at(28 * s, 114), at(20 * s, 104)], 7, INK, .2, .2)
        else:
            p.blot(at(23 * s, 113), 7.5, INK, .1)
    # the way it swung, and the floor that takes it
    if f in (0, 1, 2):
        s = (-1, 1, -1)[f]
        for rr, k, col in ((226, 15, INK), (202, 11, COL)):
            a1 = -90 + math.degrees(a)
            p.stroke(ring_pts(mid, rr, a1 - s * (72 if rr > 220 else 60), a1 - s * 34), k, col, .7, .3, .07, dry=.5)
    for s in ((-1, 1) if f < 3 else ()):
        p.stroke([(mid[0] + s * 60, p.c[1] + 12), (mid[0] + s * 112, p.c[1] + 8)], 12, INK, .2, .7, .06)
    return p


# --- 반격: 선인장 -----------------------------------------------------------------------------------------------

def cactus(f, v):
    """a cactus jumps out of the floor (its foot is the spot): the floor bulges, a green tip · up, too tall, all its thorns out ·
    it stands · it sinks back. v: with two arms · a round one · with one arm"""
    p = Page(270, 330, 600 + 10 * v + f, (135, 286))
    x, y = p.c
    R = p.rng.uniform
    tall, wide = ((.30, 1.12), (1.10, .92), (.96, 1.04), (.40, 1.10))[f]
    tall *= (1.0, .62, .84)[v]
    lean = (.05, -.04, -.07)[v] * (1 if f != 1 else -1)
    at = turned((x, y), lean, 1.0, tall)
    w = (30, 52, 31)[v] * wide
    top = 190
    thorns = []

    def limb(pts, w):
        p.stroke(pts, w + 18, INK, press=[(0, .9), (.1, 1), (.9, 1), (1, .72)], rough=.04)
        p.stroke(pts, w, COL, press=[(0, .9), (.1, 1), (.9, 1), (1, .7)], rough=.04)
    arms = ()
    if f in (1, 2):
        arms = (((-1, 76, 62, 134), (1, 56, 60, 112)), (), ((1, 66, 64, 132),))[v]
        for s, h0, dx, h1 in arms:
            tip = at(s * dx * 1.04, h1)
            p.blot(tip, 20, INK, .04)
            limb([at(s * 8, h0), at(s * dx * .72, h0 - 3), at(s * dx, h0 + 12), at(s * dx * 1.05, h0 + 34), tip], 25)
            p.blot(tip, 12, COL, .04)
            thorns += [(at(s * (dx + 17), h0 + 16), 0 if s > 0 else math.pi), (at(s * dx * 1.04, h1 + 16), -1.57)]
    body = closed([at(-w * .8, -2), at(-w, 50), at(-w * 1.02, 110), at(-w * .8, top - 24), at(0, top), at(w * .8, top - 22), at(w, 110), at(w * 1.02, 50), at(w * .8, -2)])
    p.shape(body, COL, 9)
    # its ribs, white
    for k in ((-.42, .42) if v != 1 else (-.55, 0, .55)):
        p.stroke([at(w * k * 1.05, 8), at(w * k * 1.12, 80), at(w * k * .7, top - 30)], 7, WHT, .3, .4, .06)
    if f in (1, 2):
        n = 3 if v != 1 else 4
        for i in range(n):
            h = 36 + i * (118 / (n - 1))
            thorns += [(at(-w - 2, h), math.pi + .3), (at(w + 2, h + 12), -.3)]
        thorns += [(at(-w * .4, top + 2), -2.0), (at(w * .4, top + 2), -1.1)]
        for q, a in thorns:
            p.dash(a + R(-.15, .15), -5, 25 if f == 1 else 17, 8, INK, q, .1, .8)
    for s in (-1, 1):                                  # the floor breaks open round it
        p.stroke([at(s * (w + 6), -4 / tall), at(s * (w + 34), (10 if f == 1 else 2) / tall)], (16, 18, 12, 11)[f], INK, .2, .7, .07)
        if f == 1:
            p.dash(-1.57 + s * .75, w + 12, w + 38, 12, INK, (x, y), .2, .6)
    return p


# --- 스킬 한 번 더: 낙서하는 그림자 ---------------------------------------------------------------------------------

def eyes(f, v):
    """the eyes of the shadow, looking back over its shoulder (+x is where it faces): narrow and pleased · wide open"""
    p = Page(120, 90, 630 + f, (60, 45))
    x, y = p.c
    for s, w in ((-1, 15), (1, 17)):
        c = (x + s * 23, y + s * 2)
        if f == 0:
            p.poly([(c[0] - w, c[1] - 9 - s * 3), (c[0] + w, c[1] - 9 + s * 5), (c[0] + w * .8, c[1] + 11), (c[0] - w * .3, c[1] + 15), (c[0] - w * .9, c[1] + 6)], WHT)
            p.blot((c[0] + 4, c[1] + 4), 5, INK, .1)
        else:
            p.blot(c, w * .95, WHT, .06, squash=1.15)
            p.blot((c[0] + 4, c[1] + 1), 6, INK, .1)
    return p


def tail(f, v):
    """where it hangs on to the floor: a shadow's foot, scribbled out to a point (a strip, thin end first)"""
    p = Page(260, 60, 640 + f)
    m = 30
    pts = [(4, m)]
    for i in range(1, 15):
        t = i / 15
        pts.append((4 + 246 * t, m + (1 if (i + f) % 2 else -1) * 19 * t ** .6))
    p.stroke(pts, 13, COL, .2, .1, .07, n=260)
    return p


def scrib(f, v):
    """it crosses you out: a pencil goes to and fro, quickly, never the same · all over · and is wiped off again"""
    p = Page(290, 260, 650 + 10 * v + f, (145, 130))
    x, y = p.c
    R = p.rng.uniform
    n = (5, 9, 9)[f]
    pts = []
    for i in range(n):
        t = i / 8 - .5
        s = -1 if (i + v) % 2 else 1
        l = 88 * (1 - 1.1 * t * t) * R(.86, 1.12)
        pts.append((x + s * l + t * 66 + R(-6, 6), y + t * 150 - s * 26 * (1 if v == 0 else -.4) + R(-7, 7)))
    way = curve(pts, 240)
    if f < 2:
        p.stroke(way[::4], 21, INK, press=[(0, .3), (.1, 1), (.9, .9), (1, .2)], rough=.1, n=260)
        p.stroke(way[::4], 9.5, COL, press=[(0, .3), (.1, 1), (.9, .9), (1, .1)], rough=.12, n=260)
        if f == 1:
            for a in (-.5, .45, 2.7, -2.7):
                p.dash(a, 100, 118, 13, INK, (x, y), .3, .7)
    else:
        for i in range(0, 200, 34):
            q = way[i:i + 20:3]
            p.stroke(q, 12, COL if (i // 34) % 2 else INK, .3, .6, .1, dry=.8)
    return p


# --- what the prisms share --------------------------------------------------------------------------------------

def shove(f, v):
    """swept away (one of the marks that stand round him, +x is outwards): a broad brush wipes over the floor, once: loaded ·
    torn into its hairs, further out · the ends of them"""
    p = Page(240, 146, 680 + 10 * v + f, (94, 73))
    x, y = p.c
    R = p.rng.uniform
    b = (8, -10, 3)[v]
    if f == 0:
        p.stroke([(x - 70, y + b), (x - 10, y - b * .4), (x + 70, y + b * .5)], 50, COL, press=[(0, .12), (.2, .8), (.6, 1), (.9, .8), (1, .2)], rough=.14, dry=.9)
        for dy, x0, w in ((-22, -40, 10), (4, -66, 8), (24, -30, 11)):
            p.stroke([(x + x0, y + dy + b * .6), (x + 10, y + dy - b * .3), (x + 78, y + dy * 1.1 + b * .4)], w, INK, .4, .5, .1, dry=.6)
    elif f == 1:
        for i in range(6):
            dy = -26 + 10.4 * i + R(-2, 2)
            x0 = x + R(-34, 6)
            p.stroke([(x0, y + dy + b * .4), (x0 + 50, y + dy - b * .2), (x + R(84, 122), y + dy * 1.12)], R(9, 14), COL if i % 3 else INK, .3, .5, .1, dry=.8)
    else:
        for i in range(4):
            dy = -26 + 17 * i + R(-3, 3)
            x0 = x + R(60, 84)
            p.stroke([(x0, y + dy), (x0 + R(24, 42), y + dy * 1.05)], 9, INK if i % 2 else COL, .4, .5, .1, dry=.6)
    return p


def conf(f, v):
    """a piece of cut paper, falling: the one side · on its edge. v: a square, a ribbon, a triangle, a curl"""
    p = Page(110, 110, 710 + 10 * v + f, (55, 55))
    c = p.c
    at = turned(c, (.3, -.5, .15, .6)[v] + f * .5, 1.0, (1.0, .42)[f])
    col = (COL, WHT, COL, INK)[v]
    if v == 0:
        p.poly_ink(jag(p, [at(-17, -15), at(16, -18), at(19, 14), at(-14, 18)], 1.5), col if f == 0 else WHT, 6)
    elif v == 1:
        p.poly_ink(jag(p, [at(-28, -8), at(-4, -13), at(24, -6), at(27, 9), at(2, 5), at(-26, 10)], 1.2), col if f == 0 else COL, 6)
    elif v == 2:
        p.poly_ink(jag(p, [at(-19, -14), at(20, -10), at(-2, 20)], 1.5), col, 6)
    else:
        w = [at(-26, 4), at(-12, 18), at(0, 2), at(10, -16), at(25, -4)]
        p.stroke(w, 15, INK, .15, .15, .05)
        p.stroke(w, 6, COL if f else WHT, .15, .15, .05)
    return p


BOOK = {
    "a_thumb": (small(thumb, .4), 4, 1, False),
    "a_tick": (small(tick, .34), 3, 1, False),
    "a_swat": (small(swat, .45), 4, 1, False),
    "a_gale": (small(gale, .42), 3, 1, False),
    "a_whiff": (small(whiff, .42), 3, 1, False),
    "a_bolt": (small(bolt, .55), 4, 1, False),
    "a_fork": (small(fork, .48), 3, 2, True),
    "a_brush": (small(brush, .43), 3, 1, False),
    "a_sweep": (small(sweep, .54), 4, 1, True),
    "a_bead": (small(bead, .28), 3, 1, False),
    "a_dart": (small(dart, .38), 4, 1, False),
    "a_seam": (small(seam, .36), 1, 1, True),
    "a_zip": (small(zip_, .54), 4, 1, True),
    "a_snip": (small(snip, .42), 4, 1, False),
    "a_saw": (small(saw, .34), 3, 1, False),
    "a_whir": (small(whir, .44), 2, 1, True),
    "a_horn": (small(horn, .32), 4, 2, False),
    "a_pop": (small(pop, .39), 4, 1, False),
    "a_wheel": (small(wheel, .39), 5, 1, False),
    "a_key": (small(key, .38), 4, 1, False),
    "a_bubble": (small(bubble, .45), 3, 1, False),
    "a_bubpop": (small(bubpop, .38), 3, 1, False),
    "a_suds": (small(suds, .39), 3, 1, False),
    "a_doll": (small(doll, .39), 5, 1, False),
    "a_cactus": (small(cactus, .35), 4, 3, False),
    "a_eyes": (small(eyes, .36), 2, 1, False),
    "a_tail": (small(tail, .38), 2, 1, True),
    "a_scrib": (small(scrib, .39), 3, 2, False),
    "a_shove": (small(shove, .38), 3, 3, False),
    "a_conf": (small(conf, .42), 2, 4, False),
}
