"""소방관: water, and nothing but water. White where the light is in it, the job's colour where it is deep, one wet
contour round all of it; it is thrown in sheets, the sheets run out into fingers and the fingers into drops. Nothing in it
has a corner."""
from brush import *

TINT = (14, 116, 144)
EVEN = [(0, 1), (1, 1)]


def small(p, q):
    """Kept at q of its size: a drawing that is never seen large needs no more."""
    d = p.done
    p.c = (p.c[0] * q, p.c[1] * q)
    p.r *= q
    p.done = lambda k=1.0: d(k * q)
    return p


def soft(pts, n=120):
    """A closed line through the points without a corner in it."""
    P = np.asarray(pts, float)
    k = len(P)
    o = []
    for i in range(k):
        a, b, c, d = P[i - 1], P[i], P[(i + 1) % k], P[(i + 2) % k]
        t = np.linspace(0, 1, max(4, n // k), endpoint=False)[:, None]
        o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(o)


class Wet:
    """A body of water: whatever is put together here runs into one, and one contour goes round the whole of it."""

    def __init__(s, p, lw=6.0, fill=WHT):
        s.p, s.lw, s.fill, s.parts = p, lw, fill, []

    def sheet(s, *pts):
        s.parts.append(("o", soft(pts)))
        return s

    def run(s, pts, w0, w1, knob=0.0, mid=None):
        """A finger of it along pts, w0 broad where it comes out and w1 at its end; knob = the drop that forms there."""
        s.parts.append(("s", pts, w0, w1, mid if mid is not None else min(w0, w1) * .8))
        if knob:
            s.parts.append(("b", pts[-1], knob))
        return s

    def lick(s, a, b, tip, hang=.35):
        """A tongue that lifts off it between a and b (its broad foot) and ends in a point at `tip`; hang = how hollow it is
        on the side it leans over (b's)."""
        a, b, t = (np.array(q, float) for q in (a, b, tip))
        m = (a + b) / 2
        o = []
        for e, h in ((a, hang * -.45), (b, hang)):
            c = (e + t) / 2 + (m - (e + t) / 2) * h
            u = np.linspace(0, 1, 16)[:, None]
            o.append((1 - u) ** 2 * e + 2 * u * (1 - u) * c + u * u * t)
        n = a - b
        d = m - t
        d = d / max(1e-6, np.hypot(*d)) * np.hypot(*n) * .16                       # its foot goes down into the water
        s.parts.append(("o", np.vstack([o[0], o[1][::-1], [b + d], [a + d]])))
        return s

    def strand(s, pts, w, at=.66, end=.1):
        """A length of it that has come loose: thin as a hair where it tears off, heaviest at `at`, drawn out again."""
        s.parts.append(("r", pts, w, at, end))
        return s

    def crest(s, x, y, wd, h, k):
        """A wave about to break: a long hollow back up to its lip, the lip hangs over (k = to which side), hollow under it."""
        u = np.linspace(0, 1, 18)[:, None]
        def way(*q):
            a, c, b = (np.array((x + k * wd * px, y - h * py)) for px, py in q)
            return (1 - u) ** 2 * a + 2 * u * (1 - u) * c + u * u * b
        s.parts.append(("o", np.vstack([way((-.8, -.12), (.12, .02), (.5, .98)), way((.5, .98), (.68, 1.04), (.7, .74)), way((.7, .74), (.26, .72), (.42, -.12))])))
        return s

    def drop(s, q, a, ln, w):
        """On its own: round in front, its tail behind it."""
        s.parts.append(("d", q, a, ln, w))
        return s

    def _lay(s, g, off, col):
        p = s.p
        for t in s.parts:
            if t[0] == "o":
                q = t[1] + np.array(off)
                p._fat(q, g, col) if g > 0 else p.poly(q, col)
            elif t[0] == "s":
                _, pts, a, b, m = t
                w = max(a, b)
                k = 2 * g
                p.stroke([(x + off[0], y + off[1]) for x, y in pts], w + k, col, press=[(0, (a + k) / (w + k)), (.5, (m + k) / (w + k)), (1, (b + k) / (w + k))], rough=.03, n=50)
                for q, r in ((pts[0], a / 2), (pts[-1], b / 2)):
                    p.blot((q[0] + off[0], q[1] + off[1]), r + g, col, .03, n=30)
            elif t[0] == "r":
                _, pts, a, at, e = t
                p.stroke([(x + off[0], y + off[1]) for x, y in pts], a + 2 * g, col, press=[(0, .03), (at * .5, .5), (at, 1), (at + (1 - at) * .6, .66), (1, e)], rough=.04, n=56)
            elif t[0] == "b":
                p.blot((t[1][0] + off[0], t[1][1] + off[1]), t[2] + g, col, .06, n=40)
            else:
                _, q, a, ln, w = t
                d = (math.cos(a), math.sin(a))
                q = (q[0] + off[0], q[1] + off[1])
                r = w / 2 + g
                p.stroke([(q[0] - d[0] * (ln + g * 1.6), q[1] - d[1] * (ln + g * 1.6)), (q[0] - d[0] * ln * .4, q[1] - d[1] * ln * .4), q], 2 * r, col, press=[(0, .02), (.6, .62), (1, 1)], rough=.03, n=36)
                p.blot(q, r, col, .05, n=36)

    def ink(s):
        # its contour is its own colour; ink lies only where it is heavy: below, and on the side it runs to
        lw = s.lw
        s._lay(lw * 1.02, (lw * .5, lw * .72), INK)
        s._lay(lw, (0, 0), COL)
        s._lay(0, (0, 0), s.fill)
        return s


def deep(p, pts, w, col=COL, head=.25, tail=.6, press=None):
    """Where it is deep: a stroke of the job's colour that follows the way it runs."""
    p.stroke(pts, w, col, head, tail, .06, press=press, n=60)


# --- it lands -----------------------------------------------------------------------------------------------------

def hit(f, v):
    """Water on a body: it is flat against him · it stands up all round in a crown that leans the way it was going, five
    drops go first · the crown is thin and runs out into its fingers · it has come apart · drops."""
    p = Page(382, 372, 40 * v + f, (154, 186))
    x, y = p.c
    s = -1 if v else 1

    def q(a, b):
        return (x + a, y + b * s)

    def P(*k):
        return [q(*i) for i in k]
    if f == 0:
        w = Wet(p, 7.5)
        w.sheet(*P((-14, -34), (2, -70), (26, -78), (32, -40), (26, 0), (36, 30), (32, 54), (10, 52), (-12, 26), (-34, 6), (-34, -14)))
        w.lick(*P((24, -70), (0, -60), (-34, -100)), 0.5)
        w.lick(*P((30, 44), (8, 44), (-12, 88)), -0.4)
        w.lick(*P((34, -66), (20, -74), (34, -112)), 0.2)
        w.ink()
        p.stroke(P((16, -58), (14, -14), (20, 34)), 25, COL, press=[(0, .3), (.4, 1), (1, .3)], rough=.08, n=50)
        for b0, l, k in ((-16, 78, 13), (2, 104, 18), (18, 66, 10)):
            p.stroke(P((-l, b0 * 1.2), (-l * .5, b0), (-14, b0 * .9)), k, COL if k != 13 else INK, press=[(0, .1), (.6, .9), (1, 1)], rough=.08, n=40)
    elif f == 1:
        w = Wet(p, 7)
        w.sheet(*P((-50, 6), (-40, -26), (-10, -56), (18, -96), (44, -118), (64, -104), (66, -58), (56, -14), (64, 26), (62, 58), (44, 74), (10, 58), (-26, 34)))
        w.lick(*P((46, -112), (16, -92), (-12, -150)), 0.6)
        w.lick(*P((40, -108), (64, -92), (128, -142)), 0.5)
        w.lick(*P((60, -46), (56, 8), (138, -14)), 0.35)
        w.lick(*P((64, 28), (48, 66), (112, 104)), 0.45)
        w.lick(*P((40, 68), (6, 54), (-20, 108)), -0.5)
        w.lick(*P((58, -112), (42, -112), (58, -158)), 0.2)
        w.ink()
        # we look into it: its far wall is deep, the light runs down the near one
        p.poly(soft(P((44, -104), (56, -88), (54, -48), (44, -12), (52, 24), (50, 52), (32, 48), (20, 14), (20, -34), (28, -80))), COL)
        p.stroke(P((40, -78), (32, -32), (36, 18)), 10, WHT, .4, .6, .1, n=40)
        for q0, q1, q2, k in (((-32, -8), (-8, -40), (16, -80), 11), ((-20, 2), (0, -14), (10, -40), 7), ((-30, 18), (-8, 34), (14, 44), 8)):
            deep(p, P(q0, q1, q2), k)
        Wet(p, 5.4).drop(q(158, -92), -.5 * s, 38, 22).drop(q(172, -34), -.12 * s, 30, 16).drop(q(160, 34), .24 * s, 46, 25).drop(q(134, 112), .7 * s, 24, 14).drop(q(66, -164), -1.0 * s, 20, 13).ink()
    elif f == 2:
        w = Wet(p, 6)
        w.sheet(*P((-20, -4), (-2, -42), (26, -94), (52, -132), (76, -136), (84, -104), (70, -66), (62, -34), (78, -14), (86, 6), (72, 24), (60, 34), (70, 62), (66, 86), (46, 84), (20, 60), (-8, 28)))
        w.lick(*P((68, -132), (42, -114), (8, -160)), 0.6)
        w.lick(*P((66, -128), (82, -106), (152, -154)), 0.5)
        w.lick(*P((74, -26), (72, 22), (154, 2)), 0.4)
        w.lick(*P((70, 58), (52, 82), (104, 132)), 0.45)
        w.lick(*P((50, 78), (26, 60), (14, 112)), -0.5)
        w.ink()
        p.poly(soft(P((66, -124), (72, -104), (58, -64), (50, -32), (66, -8), (68, 4), (48, 32), (54, 60), (48, 70), (30, 48), (22, 4), (28, -46), (46, -98))), COL)
        p.stroke(P((50, -84), (38, -36), (40, 8)), 9, WHT, .4, .6, .1, n=40)
        deep(p, P((-6, -8), (8, -36), (26, -74)), 9)
        Wet(p, 5).drop(q(182, -112), -.4 * s, 32, 17).drop(q(192, -44), -.05 * s, 24, 12).drop(q(184, 42), .3 * s, 40, 19).drop(q(150, 134), .8 * s, 20, 12).ink()
    elif f == 3:
        Wet(p, 5.4).strand(P((22, -124), (56, -148), (108, -134)), 21).strand(P((80, -64), (97, -20), (80, 24)), 18, .5).strand(P((54, 68), (78, 90), (74, 122)), 15).ink()
        deep(p, P((54, -141), (76, -144), (96, -136)), 7)
        deep(p, P((90, -40), (92, -14), (84, 8)), 6)
        Wet(p, 4.8).drop(q(158, -140), -.6 * s, 26, 15).drop(q(188, -76), -.25 * s, 22, 11).drop(q(190, 44), .4 * s, 30, 15).drop(q(140, 116), .9 * s, 20, 11).drop(q(28, -166), -2.4 * s, 14, 10).ink()
    else:
        w = Wet(p, 4.6)
        for a, b, t, l, k in ((112, -142, .1, 14, 12), (172, -118, .3, 12, 9), (188, 10, .7, 18, 12), (150, 106, 1.1, 14, 10), (74, 124, 1.4, 11, 9)):
            w.drop(q(a, b), t * s, l, k)
        w.ink()
    return p


# --- the stream -----------------------------------------------------------------------------------------------------

def body(p, X, up, dn, lw=6.0, licks=(), deeps=(), inks=()):
    """A length of running water: X = where, up / dn = its edges there, licks = the tongues that lift off it (they lean back,
    the way they came), then the deep lanes in it and a few pulls of ink where it is heaviest."""
    P = list(curve(list(zip(X, up)), 120)) + list(curve(list(zip(X, dn)), 120))[::-1]
    w = Wet(p, lw)
    w.parts.append(("o", np.array(P)))
    for k in licks:
        w.lick(*k)
    w.ink()
    for q, k in deeps:
        p.stroke(q, k, COL, .3, .55, .1, n=70)
    for q, k in inks:
        p.stroke(q, k, INK, .3, .5, .1, n=50)


def jet(f, v):
    """The held jet, the same one three times over: it is never the same water. Tight at the nozzle, broad at its end, its
    skin torn and thrown back, the deep lanes in it have moved on in the next drawing."""
    p = Page(440, 104, 100 + f)
    L, m = 440, 52
    X = [-6, 60, 130, 200, 270, 340, 400, L + 6]
    up = [[-6, -10, -17, -26, -21, -29, -25, -30], [-6, -9, -20, -20, -28, -23, -30, -26], [-6, -11, -16, -27, -23, -26, -22, -31]][f]
    dn = [[6, 10, 19, 19, 27, 23, 30, 26], [6, 11, 16, 26, 21, 29, 24, 30], [6, 9, 20, 21, 25, 22, 31, 25]][f]
    s = (0, 66, 131)[f]
    th = []
    for x0, z, k, h in ((30, -1, 44, 11), (118, 1, 62, 15), (196, -1, 70, 17), (284, 1, 58, 16), (356, -1, 60, 14)):
        x = 84 + (x0 + s) % 344
        e = np.interp(x, X, up if z < 0 else dn)
        th.append(((x + k * .5, m + e), (x - k * .4, m + np.interp(x - k * .4, X, up if z < 0 else dn)), (x - k * .95, m + e + z * h)))
    li = []
    for x0, z, ln, k in ((0, -.5, 190, 13), (90, .34, 180, 15), (230, -.06, 190, 17), (300, .7, 120, 8), (170, -.74, 100, 7)):
        x = -50 + (x0 + s * 1.35) % 440
        q = [(x + ln * u, m + z * np.interp(x + ln * u, X, dn) * (.9 + .2 * math.sin(u * 5 + f * 2))) for u in (0, .35, .7, 1)]
        li.append((q, k * (.5 + .5 * min(1, max(0, x + ln * .5) / 180))))
    ik = []
    for x0, z, ln in ((70, .62, 80), (250, .1, 90), (350, .6, 70)):
        x = 10 + (x0 + s * 1.35) % 380
        ik.append(([(x + ln * u, m + z * np.interp(x + ln * u, X, dn)) for u in (0, .5, 1)], 5.5))
    body(p, X, [m + a for a in up], [m + a for a in dn], 5.4, th, li, ik)
    return p


def end(f, v):
    """The end of the jet, in the air: it cannot hold together, opens and lets go of drops; three drawings that take turns."""
    p = Page(252, 242, 200 + f, (80, 121), 60)
    x, y = p.c
    T = (((-34, -44, (72, -66)), (-12, -20, (98, -22)), (14, -4, (76, 30)), (36, 22, (50, 72))),
         ((-32, -44, (58, -78)), (-14, -24, (88, -44)), (8, -10, (102, 8)), (34, 16, (64, 58))),
         ((-36, -42, (46, -60)), (-10, -26, (90, -60)), (12, -6, (94, -2)), (32, 18, (78, 50))))[f]
    w = Wet(p, 5.4)
    w.sheet((x - 60, y - 26), (x - 20, y - 30), (x + 16, y - 40), (x + 34, y - 18), (x + 36, y + 14), (x + 18, y + 36), (x - 20, y + 30), (x - 60, y + 26))
    for b0, b1, t in T:
        w.lick((x + 14, y + b0 + 14), (x + 26, y + b1 - 4), (x + t[0], y + t[1]), .5)
    w.ink()
    p.poly([(x - 80, y - 60), (x - 34, y - 60), (x - 34, y + 60), (x - 80, y + 60)], OFF)
    for i, (b0, b1, t) in enumerate(T[:3]):
        p.stroke([(x - 40, y - 14 + 14 * i), (x + 10, y - 16 + 15 * i), (x + t[0] * .74, y + t[1] * .74)], (12, 15, 9)[i], COL, .3, .6, .1, n=50)
    w = Wet(p, 4.4)
    for a, r, ln, k in (((-.55, 116, 20, 13), (.02, 126, 24, 15), (.72, 104, 16, 10)), ((-.4, 122, 24, 15), (.3, 118, 18, 11), (-1.05, 100, 14, 9)), ((-.9, 100, 18, 11), (-.24, 126, 22, 14), (.44, 114, 20, 12)))[f]:
        w.drop(polar((x, y), a, r), a, ln, k)
    w.ink()
    return p


def spurt(f, v):
    """One spurt (0) and the big one (1), laid along what is in the air of it: one length, broad and torn in front · it has
    left the nozzle, its skin thrown back · it breaks into lengths · drops."""
    p = Page(344, 108, 300 + 50 * v + f)
    L, m = 344, 53
    k = 1.0 if v == 0 else 1.2
    if f < 2:
        X = [6, 60, 130, 200, 250, 286, 300]
        if f == 0:
            up, dn = [-5, -10, -15, -20, -24, -22, -10], [5, 9, 15, 19, 24, 20, 10]
        else:
            up, dn = [-2, -4, -11, -16, -24, -22, -10], [2, 6, 9, 18, 22, 22, 10]
        th = [((288, m - 24 * k), (292, m - 4 * k), (326, m - 26 * k), .5), ((292, m - 8 * k), (292, m + 10 * k), (330, m + 1 * k), .2), ((290, m + 4 * k), (282, m + 22 * k), (318, m + 25 * k), -.3)]
        if f == 0:
            th += [((226, m - 20 * k), (176, m - 16 * k), (142, m - 31 * k)), ((276, m + 21 * k), (226, m + 19 * k), (184, m + 34 * k))]
            li = [([(24, m), (110, m - 5 * k), (220, m - 9 * k), (284, m - 15 * k)], 12 * k), ([(130, m + 7 * k), (210, m + 8 * k), (296, m + 4 * k)], 15 * k)]
            ik = [([(110, m + 9 * k), (170, m + 14 * k), (220, m + 16 * k)], 5.5)]
        else:
            th += [((250, m - 22 * k), (188, m - 12 * k), (140, m - 34 * k)), ((206, m + 16 * k), (150, m + 9 * k), (104, m + 26 * k)), ((276, m + 22 * k), (236, m + 20 * k), (206, m + 38 * k))]
            li = [([(90, m), (180, m - 6 * k), (270, m - 14 * k)], 10 * k), ([(170, m + 8 * k), (230, m + 9 * k), (290, m + 3 * k)], 13 * k)]
            ik = [([(210, m + 14 * k), (240, m + 16 * k), (268, m + 14 * k)], 5)]
        body(p, X, [m + a * k for a in up], [m + a * k for a in dn], 5.6, th, li, ik)
        if f:
            Wet(p, 4.4).drop((56, m - 14 * k), 0, 24, 9).ink()
    elif f == 2:
        w = Wet(p, 5)
        w.strand([(176, m - 15 * k), (246, m - 19 * k), (322, m - 5 * k)], 25 * k, .68)
        w.strand([(194, m + 26 * k), (240, m + 16 * k), (282, m + 14 * k)], 17 * k, .64)
        w.strand([(84, m + 5 * k), (134, m - 4 * k), (180, m + 1 * k)], 16)
        w.ink()
        deep(p, [(236, m - 15 * k), (270, m - 13 * k), (308, m - 5 * k)], 9 * k)
        deep(p, [(132, m), (152, m - 1), (170, m + 2)], 5)
        Wet(p, 4.4).drop((92, m - 18 * k), 0, 22, 9).drop((324, m + 18 * k), .2, 18, 10).ink()
    else:
        w = Wet(p, 4.6)
        for x, y, a, l, r in ((310, -14, -.2, 26, 14), (290, 18, .3, 18, 11), (244, -2, 0, 22, 12), (186, 14, .1, 16, 8)):
            w.drop((x, m + y * k), a, l, r * (1.1 if v else 1))
        w.ink()
    return p


def sweep(f, v):
    """The stream swung round: a long bent sheet, its outer edge (up) smooth and heavy, the inner one torn into tongues that
    cannot keep up · torn right through · strings · drops."""
    p = Page(450, 130, 400 + f)
    L, m = 450, 40
    if f < 2:
        X = [-4, 70, 150, 230, 310, 370, 412]
        up = [[-6, -13, -18, -21, -22, -19, -8], [-1, -6, -14, -20, -22, -19, -8]][f]
        dn = [[6, 12, 18, 23, 26, 22, 10], [1, 4, 9, 13, 17, 16, 8]][f]
        F = ((92, 60, 24), (170, 84, 36), (262, 74, 32), (346, 92, 44)) if f == 0 else ((120, 66, 34), (206, 92, 54), (282, 62, 38), (356, 86, 60))
        th = [((x + w0 * .5, m + np.interp(x + w0 * .5, X, dn) - 2), (x - w0 * .42, m + np.interp(x - w0 * .42, X, dn) - 2), (x - w0 * .8, m + np.interp(x, X, dn) + h), .5) for x, w0, h in F]
        th += [((404, m - 12), (408, m + 6), (438, m - 8), .4), ((402, m + 2), (388, m + 20), (430, m + 24), -.3)]
        li = [([(40, m), (170, m - 8), (300, m - 10), (404, m - 6)], 13 - 3 * f), ([(150, m + 10), (260, m + 11), (366, m + 8)], 14 - 5 * f)]
        li += [([(x + w0 * .2, m + 14 - 4 * f), (x - w0 * .2, m + 20), (x - w0 * .55, m + 18 + h * .6)], 8 - f) for x, w0, h in F[1:]]
        body(p, X, [m + a for a in up], [m + a for a in dn], 5.6 - .4 * f, th, li, [([(110, m + 6), (190, m + 14), (240, m + 15)], 5)] if f == 0 else ())
        if f:
            Wet(p, 4.4).drop((148, m + 66), 2.3, 18, 9).drop((262, m + 74), 2.3, 20, 9).ink()
    elif f == 2:
        w = Wet(p, 5)
        w.strand([(180, m - 8), (280, m - 18), (352, m - 16), (420, m - 4)], 19, .7)
        w.strand([(338, m + 8), (292, m + 24), (252, m + 60)], 15, .4)
        w.strand([(412, m + 14), (374, m + 34), (330, m + 70)], 16, .36)
        w.strand([(104, m - 2), (140, m - 7), (176, m - 4)], 10)
        w.ink()
        deep(p, [(270, m - 17), (340, m - 16), (402, m - 8)], 7)
        Wet(p, 4.4).drop((206, m + 50), 2.3, 22, 10).drop((300, m + 74), 2.3, 16, 9).ink()
    else:
        w = Wet(p, 4.6)
        for x, y, a, l, r in ((408, -8, 0, 30, 13), (346, 24, 1.9, 20, 10), (300, -6, .1, 18, 9), (258, 56, 2.2, 20, 11), (196, 34, 2.1, 14, 8)):
            w.drop((x, m + y), a, l, r)
        w.ink()
    return p


# --- where it goes ----------------------------------------------------------------------------------------------------

def slam(f, v):
    """Against something that stands: the water comes to +x, there is nowhere to go, and it climbs up and down along it and
    curls back over itself · higher, thinner, torn · it falls away · drops."""
    p = Page(322, 392, 600 + f, (204, 198))
    x, y = p.c

    def P(*k):
        return [(x + a, y + b) for a, b in k]
    if f == 0:
        w = Wet(p, 6.4)
        w.sheet(*P((26, -76), (36, -20), (34, 38), (26, 72), (4, 74), (-22, 44), (-52, 14), (-54, -12), (-26, -40), (0, -74)))
        w.lick(*P((30, -60), (-6, -66), (-58, -124)), .55).lick(*P((34, -70), (12, -78), (14, -146)), .3)
        w.lick(*P((30, 60), (0, 62), (-46, 104)), -.5).lick(*P((30, 66), (14, 72), (8, 118)), .2)
        w.ink()
        p.stroke(P((22, -70), (27, 0), (20, 66)), 17, COL, press=[(0, .4), (.4, 1), (1, .3)], rough=.08, n=60)
        deep(p, P((-46, 2), (-14, -30), (4, -76), (-28, -108)), 13)
        deep(p, P((-38, 12), (-8, 36), (2, 66), (-20, 86)), 10)
        p.stroke(P((-6, -8), (4, 8), (0, 30)), 6, INK, .4, .5, .1, n=30)
        Wet(p, 4.8).drop(P((-88, -96))[0], 2.4, 22, 14).drop(P((-74, 88))[0], 3.4, 18, 11).ink()
    elif f == 1:
        w = Wet(p, 5.6)
        w.sheet(*P((28, -112), (36, -40), (36, 40), (28, 96), (12, 92), (4, 46), (-10, 8), (-6, -26), (6, -66), (10, -110)))
        w.lick(*P((32, -90), (2, -84), (-88, -136)), .7).lick(*P((34, -100), (14, -116), (4, -168)), .4).lick(*P((16, -20), (2, 20), (-48, 2)), .3)
        w.lick(*P((32, 74), (6, 76), (-66, 126)), -.6).lick(*P((32, 88), (16, 96), (2, 150)), .3)
        w.ink()
        p.stroke(P((24, -106), (28, -10), (22, 88)), 12, COL, press=[(0, .3), (.5, 1), (1, .3)], rough=.1, dry=.3, n=60)
        deep(p, P((14, -80), (-10, -106), (-52, -122)), 9)
        deep(p, P((14, 80), (-8, 98), (-38, 112)), 7)
        w = Wet(p, 4.8)
        for a, b, t, l, k in ((-116, -104, 2.1, 24, 14), (-70, -164, 2.9, 18, 11), (-96, 108, 3.6, 20, 12), (-70, 6, 3.1, 20, 11)):
            w.drop(P((a, b))[0], t, l, k)
        w.ink()
    elif f == 2:
        w = Wet(p, 5)
        w.strand(P((24, -118), (14, -154), (-16, -162), (-60, -144)), 19, .42)
        w.strand(P((27, -88), (32, -40), (24, 2)), 16, .6)
        w.strand(P((22, 74), (12, 118), (-28, 134)), 16, .45)
        w.drop(P((-114, -62))[0], 1.9, 26, 14).drop(P((-90, -128))[0], 2.6, 18, 11).drop(P((-96, 112))[0], 2.8, 18, 11).drop(P((-56, 14))[0], 2.4, 18, 10)
        w.ink()
        deep(p, P((18, -138), (4, -155), (-26, -156)), 6)
    else:
        w = Wet(p, 4.6)
        for a, b, t, l, k in ((-118, -18, 1.7, 22, 12), (-70, -112, 1.9, 16, 10), (18, -96, 1.6, 20, 11), (-90, 134, 2.2, 14, 9), (20, 60, 1.6, 18, 10)):
            w.drop(P((a, b))[0], t, l, k)
        w.ink()
    return p


def part(f, v):
    """The skill's water on a body: it cannot go through, so it goes round, over him and under him, and does not meet again
    behind him · longer, off him already · strings of it."""
    p = Page(362, 312, 700 + f, (142, 158))
    x, y = p.c

    def P(*k):
        return [(x + a, y + b) for a, b in k]
    if f == 0:
        w = Wet(p, 6)
        w.sheet(*P((-78, 0), (-66, -40), (-28, -76), (22, -92), (58, -86), (34, -72), (0, -62), (-30, -36), (-40, 0), (-28, 34), (4, 54), (36, 58), (14, 74), (-26, 66), (-62, 36)))
        w.lick(*P((40, -90), (24, -72), (118, -96)), .3).lick(*P((-10, -86), (-34, -70), (4, -122)), -.3).lick(*P((22, 72), (26, 56), (96, 70)), -.3)
        w.ink()
        deep(p, P((-60, 0), (-46, -40), (-6, -72), (56, -86)), 13)
        deep(p, P((-56, 14), (-34, 46), (8, 64)), 9)
        Wet(p, 4.8).drop(P((146, -78))[0], .1, 26, 15).drop(P((124, 88))[0], .35, 20, 12).drop(P((52, -118))[0], -.4, 16, 10).ink()
    elif f == 1:
        w = Wet(p, 5.2)
        w.strand(P((-52, -20), (-20, -74), (38, -102), (134, -98)), 29, .5, .05)
        w.strand(P((-44, 20), (-12, 64), (36, 82), (114, 82)), 23, .5, .05)
        w.lick(*P((26, -106), (-4, -92), (34, -132)), -.3).lick(*P((40, 86), (14, 80), (52, 108)), .3)
        w.ink()
        deep(p, P((-22, -66), (20, -94), (88, -98)), 9)
        deep(p, P((-14, 60), (24, 78), (74, 81)), 7)
        Wet(p, 4.8).drop(P((168, -92))[0], .1, 26, 14).drop(P((146, 102))[0], .4, 20, 11).drop(P((86, -128))[0], -.4, 16, 9).ink()
    else:
        w = Wet(p, 4.8)
        w.strand(P((14, -100), (62, -112), (118, -98)), 15)
        w.strand(P((18, 84), (56, 95), (102, 86)), 13)
        w.drop(P((176, -84))[0], .3, 22, 12).drop(P((150, 112))[0], .7, 18, 10).ink()
    return p


def wave(f, v):
    """Thrown out along the floor, all round him (up = away from him): a wall of water, its lip torn and going over · thin,
    all tongues · foam · drops."""
    p = Page(430, 112, 800 + f)
    L, m = 430, 78
    if f < 2:
        X = np.linspace(-4, L + 4, 14)
        a = 2 * math.pi / L
        # (its two ends are the same height: lengths of it are laid one after the other)
        h0 = (24, 17)[f]
        top = [m - h0 - 7 * math.sin(a * t + 1.1 + f) - 4 * math.sin(a * t * 2 + f * 2) for t in X]
        bot = [m + 12 - 4 * f + 4 * math.sin(a * t * 3) for t in X]
        # what is thrown up off it: no two alike, and they do not all lean the same way
        C = ((50, 112, 44, 1), (140, 46, 20, -1), (270, 124, 36, -1), (336, 40, 16, 1), (392, 66, 30, 1)) if f == 0 else ((26, 54, 32, -1), (150, 96, 50, 1), (214, 36, 18, 1), (326, 84, 42, -1), (402, 46, 24, 1))
        w = Wet(p, 5.8 - .6 * f)
        w.parts.append(("o", np.array(list(curve(list(zip(X, top)), 120)) + list(curve(list(zip(X, bot)), 120))[::-1])))
        for u, w0, h, k in C:
            w.crest(u, m - h0 + 3, w0, h, k)
        w.ink()
        for u, w0, h, k in C:
            y = m - h0
            deep(p, [(u - k * w0 * .4, y + 6), (u + k * w0 * .06, y - h * .12), (u + k * w0 * .42, y - h * .74)], (13, 9)[f] * min(1, w0 / 84))
        for u in (8, 176, 318):
            deep(p, [(u, m + 3), (u + 40, m - 2), (u + 96, m + 4)], (10, 7)[f])
        for u in (90, 268):
            deep(p, [(u, m + 10 - 4 * f), (u + 40, m + 7 - 4 * f), (u + 84, m + 10 - 4 * f)], 5, INK)
        w = Wet(p, 4.6)
        for u, h, l, k in (((166, 64, 14, 9), (332, 60, 12, 8)) if f == 0 else ((82, 60, 14, 9), (244, 64, 12, 8), (372, 58, 14, 9))):
            w.drop((u, m - h), -1.4, l, k)
        w.ink()
    elif f == 2:
        w = Wet(p, 5)
        for u, l, d, k in ((8, 66, -6, 15), (104, 40, 5, 11), (170, 84, -10, 17), (286, 50, 2, 12), (358, 52, -7, 14)):
            w.strand([(u - 6, m - 12 - d), (u + l * .5, m - 27 - d), (u + l + 6, m - 12 - d)], k * 1.25, .6)
        for u, h in ((88, 62), (268, 70), (344, 56)):
            w.drop((u, m - h), -1.2, 16, 10)
        w.ink()
        for u, d in ((34, -6), (206, -10), (380, -7)):
            deep(p, [(u, m - 22 - d), (u + 14, m - 24 - d), (u + 30, m - 18 - d)], 6)
    else:
        w = Wet(p, 4.6)
        for u, h, l, k in ((34, 30, 14, 11), (122, 46, 16, 9), (214, 26, 14, 12), (300, 50, 16, 9), (386, 34, 14, 11)):
            w.drop((u, m - h), 1.3, l, k)
        w.ink()
    return p


def drops(f, v):
    """A handful of it, from anything small that is wet: a wiped shot, the last drop out of the nozzle, a helmet."""
    p = Page(172, 172, 900 + f, (78, 86), 44)
    x, y = p.c
    w = Wet(p, 4.6)
    if f == 0:
        w.sheet((x - 24, y + 14), (x - 16, y - 4), (x + 4, y - 10), (x + 22, y - 3), (x + 26, y + 12), (x + 2, y + 20))
        w.lick((x - 20, y + 6), (x - 6, y - 5), (x - 40, y - 28), .4).lick((x - 5, y - 6), (x + 10, y - 7), (x + 16, y - 50), .3).lick((x + 14, y - 5), (x + 25, y + 8), (x + 56, y - 12), .4)
        w.drop((x + 40, y - 40), -.8, 16, 9).ink()
        deep(p, [(x - 14, y + 10), (x + 6, y + 2), (x + 12, y - 24)], 9)
    elif f == 1:
        w.drop((x + 48, y - 34), -.6, 26, 14).drop((x + 44, y + 8), .1, 18, 11).drop((x - 14, y + 40), 1.9, 20, 12).drop((x - 8, y - 38), -1.8, 14, 9).ink()
    else:
        w.drop((x + 58, y - 28), 0, 14, 9).drop((x + 50, y + 26), .8, 12, 8).drop((x - 22, y + 50), 1.7, 14, 9).ink()
    return p


def drop(f, v):
    """The last one out of the nozzle, seen on its way down · where it lands: a crown the size of a coin."""
    p = Page(110, 104, 950 + f, (55, 52), 30)
    x, y = p.c
    w = Wet(p, 4.6)
    if f == 0:
        w.drop((x + 1, y + 10), 1.62, 36, 19).ink()
        p.stroke([(x - 5, y + 8), (x - 4, y + 15), (x + 1, y + 18)], 5, COL, .4, .5, n=20)
    else:
        w.sheet((x - 24, y + 21), (x - 8, y + 11), (x + 5, y + 14), (x + 17, y + 9), (x + 30, y + 22), (x + 3, y + 24))
        w.drop((x - 30, y - 3), -2.7, 9, 8).drop((x + 7, y - 21), -1.3, 14, 9).drop((x + 29, y - 7), -.5, 7, 7).ink()
    return p


def wet(f, v):
    """Where it came down the floor is wet, and that is only a line: never closed, a ripple in it · smaller pieces of it."""
    p = Page(332, 162, 1000 + f, (166, 81), 110)
    x, y = p.c
    E = lambda a, r, q: (x + math.cos(math.radians(a)) * r, y + math.sin(math.radians(a)) * r * q)
    if f == 0:
        p.stroke([E(a, 96 + 9 * math.sin(a * .09), .36) for a in range(20, 200, 20)], 8, INK, .3, .5, .1, n=70)
        p.stroke([E(a, 100 + 9 * math.sin(a * .08), .36) for a in range(228, 356, 18)], 7, COL, .3, .5, .1, n=60)
        p.stroke([E(a, 48, .3) for a in range(200, 330, 18)], 6, COL, .3, .5, .1, n=40)
    elif f == 1:
        p.stroke([E(a, 116 + 7 * math.sin(a * .1), .36) for a in range(36, 120, 14)], 7, INK, .3, .5, .1, n=50)
        p.stroke([E(a, 118, .36) for a in range(150, 214, 12)], 6, COL, .3, .5, .1, n=40)
        p.stroke([E(a, 116, .36) for a in range(268, 340, 12)], 6, COL, .3, .5, .1, n=40)
    else:
        p.stroke([E(a, 122, .37) for a in range(52, 88, 9)], 6, INK, .3, .5, .1, n=30)
        p.stroke([E(a, 122, .37) for a in range(286, 318, 9)], 5, COL, .3, .5, .1, n=30)
    return p


# --- his boots -------------------------------------------------------------------------------------------------------

def start(f, v):
    """Heavy boots in a puddle: it is kicked out behind him, a low flat sheet and three drops after it."""
    p = Page(252, 172, 1100 + 50 * v + f, (164, 114), 68)
    x, y = p.c
    k = 1 if v == 0 else .82
    if f < 2:
        g = f
        w = Wet(p, 5 - .4 * g)
        w.sheet((x + 14 - 22 * g, y + 5), (x - 14 - 18 * g, y - 9), (x - 46 - 20 * g, y - 13 * k), (x - 60 - 22 * g, y - 5), (x - 28 - 18 * g, y + 7))
        w.lick((x - 58 - 20 * g, y - 3), (x - 44 - 18 * g, y - 12), (x - 104 - 20 * g, y - 26 * k - 4 * g), .3)
        w.lick((x - 42 - 18 * g, y - 8), (x - 24 - 16 * g, y - 9), (x - 76 - 24 * g, y - 52 * k - 6 * g), .4)
        w.lick((x - 22 - 16 * g, y - 7), (x - 8 - 14 * g, y - 5), (x - 34 - 20 * g, y - 46 * k - 14 * g), .35)
        if g:
            w.drop((x - 84, y - 62 * k), -2.2, 14, 9).drop((x - 118, y - 26), 3.4, 14, 8)
        w.ink()
        deep(p, [(x - 6 - 18 * g, y + 1), (x - 32 - 16 * g, y - 4), (x - 58 - 18 * g, y - 16 * k - 4 * g)], 6)
    else:
        Wet(p, 4.2).drop((x - 92, y - 58 * k), 2.6, 14, 9).drop((x - 120, y - 24), 2.4, 14, 9).drop((x - 62, y - 14), 2.6, 12, 7).ink()
    return p


def stop(f, v):
    """The boots dug in: they push a bow wave up in front of them; it stands, tips over and is gone."""
    p = Page(262, 186, 1200 + 50 * v + f, (100, 126), 68)
    x, y = p.c
    k = 1 if v == 0 else 1.18
    if f < 2:
        g = f
        w = Wet(p, 5.4 - .5 * g)
        w.run([(x - 40 + 28 * g, y + 1), (x + 4 + 14 * g, y), (x + 34 + 10 * g, y - 8), (x + 52 + 12 * g, y - 34 * k), (x + 78 + 18 * g, y - 44 * k + 6 * g)], 8, 5, 0, 20 - 4 * g)
        w.run([(x + 40 + 12 * g, y - 4), (x + 68 + 14 * g, y - 12), (x + 88 + 16 * g, y - 8)], 15 - 3 * g, 4)
        w.run([(x + 46 + 10 * g, y - 26 * k), (x + 46 + 12 * g, y - 50 * k), (x + 34 + 10 * g, y - 62 * k)], 11, 3)
        if g:
            w.drop((x + 118, y - 40 * k), .4, 16, 10).drop((x + 60, y - 84 * k), -1.2, 14, 9)
        w.ink()
        deep(p, [(x - 6 + 20 * g, y + 1), (x + 32 + 8 * g, y - 4), (x + 48 + 12 * g, y - 26 * k)], 7)
        p.stroke([(x - 46 + 26 * g, y + 10), (x - 14 + 24 * g, y + 11), (x + 20 + 20 * g, y + 9)], 6, INK, .2, .6, .1, dry=.5, n=40)
    else:
        Wet(p, 4.2).drop((x + 124, y - 18), 1.0, 14, 9).drop((x + 66, y - 74 * k), 1.6, 12, 8).drop((x + 94, y - 44 * k), 1.3, 14, 9).ink()
        p.stroke([(x + 20, y + 9), (x + 50, y + 8)], 6, COL, .3, .6, n=24)
    return p


def miss(f, v):
    """It went by him: the water that is always on his coat is torn off along with it, in two ribbons."""
    p = Page(302, 222, 1300 + 50 * v + f, (144, 114), 78)
    x, y = p.c
    s = 1 if v == 0 else -1

    def P(*k):
        return [(x + a, y + b * s) for a, b in k]
    if f == 0:
        Wet(p, 5).strand(P((-108, -12), (-44, -44), (12, -52), (62, -36)), 20).strand(P((-78, 28), (-24, 46), (34, 40)), 14).ink()
        deep(p, P((-40, -44), (6, -51), (44, -42)), 6)
    elif f == 1:
        Wet(p, 4.8).strand(P((-50, -44), (14, -62), (62, -50), (104, -16)), 18).strand(P((-12, 50), (40, 46), (84, 22)), 13).drop(P((-60, -34))[0], math.pi, 18, 8).ink()
        deep(p, P((16, -61), (58, -51), (86, -32)), 5.5)
    else:
        Wet(p, 4.4).strand(P((56, -52), (92, -28), (112, 6)), 13).drop(P((112, 18))[0], .9 * s, 16, 9).drop(P((66, 40))[0], .2 * s, 18, 8).ink()
    return p


BOOK = {
    "hit": (lambda f, v: small(hit(f, v), .58), 5, 2, False),
    "start": (lambda f, v: small(start(f, v), .62), 3, 1, False),
    "stop": (lambda f, v: small(stop(f, v), .62), 3, 1, False),
    "miss": (lambda f, v: small(miss(f, v), .6), 3, 1, False),
    "jet": (lambda f, v: small(jet(f, v), .86), 3, 1, True),
    "end": (lambda f, v: small(end(f, v), .66), 3, 1, False),
    "spurt": (lambda f, v: small(spurt(f, v), .8), 4, 2, True),
    "sweep": (lambda f, v: small(sweep(f, v), .82), 4, 1, True),
    "slam": (lambda f, v: small(slam(f, v), .54), 4, 1, False),
    "part": (lambda f, v: small(part(f, v), .54), 3, 1, False),
    "wave": (lambda f, v: small(wave(f, v), .8), 4, 1, True),
    "drops": (lambda f, v: small(drops(f, v), .86), 3, 1, False),
    "drop": (drop, 2, 1, False),
    "wet": (lambda f, v: small(wet(f, v), .66), 3, 1, False),
}
