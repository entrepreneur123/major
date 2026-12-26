"""불의 마법사: flames boil. Every flame is a few licks run together in one ink skin, fat at the root, the tips whipped
over, white where it is hottest; the next drawing is another flame, never the last one moved."""
from brush import *
from mage import small

TINT = (235, 149, 0)


PROF = ((0, .55), (.17, 1), (.4, .76), (.64, .4), (.84, .16), (1, 0))
FREE = ((0, 0), (.16, .7), (.32, 1), (.52, .72), (.74, .3), (.88, .12), (1, 0))      # torn off: thin at both ends
HOT = ((0, 0), (.2, .8), (.36, 1), (.6, .5), (.82, .16), (1, 0))


def lick(p, at, a, l, w, bend, prof=PROF, n=40, back=0.0):
    """The outline of one lick: from `at` along a, l long, w wide, its tip whipped over by `bend` (px, + = to its right)."""
    d = np.array([math.cos(a), math.sin(a)])
    r = np.array([-d[1], d[0]])
    at = np.array(at, float) - d * back
    c = curve([at, at + d * l * .3 - r * bend * .5, at + d * l * .64 - r * bend * .22, at + d * l * .88 + r * bend * .5, at + d * l * .98 + r * bend * 1.25], n)
    t = np.gradient(c, axis=0)
    t /= np.maximum(np.hypot(t[:, 0], t[:, 1])[:, None], 1e-6)
    m = np.c_[-t[:, 1], t[:, 0]]
    u = np.linspace(0, 1, n)
    px, py = (np.array(q, float) for q in zip(*prof))
    h = np.interp(u, px, py)
    h = np.convolve(np.pad(h, 3, mode="edge"), np.ones(7) / 7, "valid") * np.clip((1 - u) * 9, 0, 1) * w / 2
    A = h * (1 + .13 * noise1(p.rng, n, 7) + .05 * noise1(p.rng, n, 2))
    B = h * (1 + .13 * noise1(p.rng, n, 7) + .05 * noise1(p.rng, n, 2))
    lean = 1 + .2 * (1 if bend > 0 else -1)
    return np.vstack([c - m * (A * lean)[:, None], (c + m * (B * (2 - lean))[:, None])[::-1]])


def fire(p, licks, lw=6.0, core=(), root=None, fill=COL, hot=WHT, soot=0.0, free=False):
    """Licks run together: first all their ink, then all their colour, so the ink goes round the whole flame and runs
    out in points of its own. soot > 0: the black stands further out than the fire does."""
    for at, a, l, w, b in licks:
        g = lw * (1 + soot)
        q = lick(p, at, a + soot * p.rng.uniform(-.05, .05), l + lw * 3.4 + l * .1 * soot, w + 2 * g, b * (1 + .3 * soot), prof=FREE if free else PROF, back=lw * (1.8 if free else .8))
        p.poly(q, INK)
        p.poly(q + np.array((.3, .45)) * lw, INK)
    if root:
        p.blot((root[0] + lw * .3, root[1] + lw * .4), root[2] + lw * 1.1, INK, .12, root[3] if len(root) > 3 else 1)
    for k in licks:
        p.poly(lick(p, *k, prof=FREE if free else PROF), fill)
    if root:
        p.blot(root[:2], root[2], fill, .12, root[3] if len(root) > 3 else 1)
    for k in core:
        p.poly(lick(p, *k, prof=HOT), hot)


UP = -math.pi / 2


def torn(p, at, a, l, w, bend, lw=5.5, core=False, fill=COL):
    """A bit of fire that has let go and burns on its own: a small flame with a heel and a second, shorter tip, never a sickle."""
    k = 1 if bend > 0 else -1
    q = (at[0] + math.cos(a) * w * .3, at[1] + math.sin(a) * w * .3)
    fire(p, [(q, a - .5 * k, l * p.rng.uniform(.5, .68), w * .56, bend * .5), (q, a, l, w * .8, bend * .8)], lw,
         [(q, a, l * .5, w * .4, bend * .4)] if core else (), (q[0], q[1], w * .36, .9), fill=fill)


def hit(f, v):
    """Three tongues lick over him the way the blow goes; they tear off and burn out on their own."""
    p = Page(380, 350, 40 * v + f, (116, 196))
    c = p.c
    s = -1 if v else 1
    at = lambda x, y: (c[0] + x, c[1] + y)
    # heat goes up: every tip is whipped over the same way (up), whichever way the tongue was thrown
    if f == 0:
        fire(p, [(at(-22, -10), -.86, 84, 40, -14), (at(-18, 14), .5, 74, 34, -12), (at(-26, 2), -.04, 148, 62, -26)], 8,
             [(at(-16, 2), -.04, 92, 32, -14), (at(-14, -10), -.86, 40, 16, -6)], (c[0] - 8, c[1] + 2, 27), soot=.3)
    elif f in (1, 2):
        g = f - 1
        L = ((150, 92, 204), (112, 128, 214))[g] if v == 0 else ((104, 132, 210), (156, 88, 200))[g]
        A = [(at(-22, -16), -.74 + .08 * g, L[0], 46, -26), (at(-20, 22), .52 - .1 * g, L[1], 40, -20), (at(-34, 4), -.08 + .06 * g, L[2], 64, (-34, -22)[g])]
        fire(p, A, 8, [(at(-20, 5), -.08 + .06 * g, 132 - 34 * g, 30 - 6 * g, (-18, -10)[g]), (at(-14, -14), -.74, L[0] * .5, 18 - 4 * g, -10)], (c[0] - 20, c[1] + 4, 33), soot=.35)
        if g:
            torn(p, at(84, -96), -.7, 58, 24, -14)
        else:
            torn(p, at(98, 66), -.1, 46, 20, -12)
    elif f == 3:
        torn(p, at(78, -6 * s), -.12, 116, 44, -26, 6.5, True)
        torn(p, at(34, -66), -.95, 78, 32, -16, 6)
        torn(p, at(52, 58), .1, 54, 24, -14)
        p.stroke([at(-36, 18), at(-14, 32), at(22, 32)], 12, INK, .4, .6, .08, .8, 2)
        p.stroke([at(-34, -26), at(-22, -44), at(0, -54)], 8, INK, .4, .6, .08, .8)
    else:
        torn(p, at(150, -30 * s), -.5, 48, 20, -12, 5)
        torn(p, at(66, -116), -1.2, 40, 17, -9, 5)
        p.stroke([at(74, 68), at(96, 72), at(120, 60)], 8, INK, .4, .6, .08, .6)
        p.stroke([at(96, -50), at(116, -62), at(144, -60)], 7, INK, .4, .6, .08, .6)
    return p


def flame(f, v):
    """It stands and boils: six drawings round and round. (0, 0) is where it burns."""
    p = Page(160, 210, 100 + f, (80, 176), 50)
    c = p.c
    at = lambda x, y: (c[0] + x, c[1] + y)
    big = [(-2, 146, -19), (5, 128, 22), (-5, 152, 17), (3, 122, -25), (6, 144, -15), (-3, 132, 22)][f]
    le = [(-23, 74, -14), (-22, 50, 11), (-25, 66, 12), (-24, 90, -13), (-20, 46, -10), (-25, 72, 13)][f]
    ri = [(20, 48, 12), (23, 84, -12), (20, 52, -11), (22, 44, 12), (24, 72, 15), (21, 88, -11)][f]
    fire(p, [(at(le[0], -4), UP - .2, le[1], 30, le[2]), (at(ri[0], -4), UP + .22, ri[1], 28, ri[2]), (at(big[0], 0), UP, big[1], 54, big[2])], 6.5,
         [(at(big[0] * .5, 2), UP, big[1] * .55, 25, big[2] * .5), (at(le[0] * .7, 0), UP - .1, le[1] * .44, 12, le[2] * .5)], (c[0], c[1] - 5, 27, .6), soot=.12)
    if f in (1, 4):
        torn(p, at(-17 if f == 1 else 22, -118 if f == 1 else -110), UP + (.2 if f == 1 else -.3), 36, 15, 9 if f == 1 else -10, 5)
    return p


def ball(f, v):
    """In the air: a lump of fire that drags its flames after it."""
    p = Page(330, 190, 140 + f, (244, 98), 50)
    c = p.c
    at = lambda x, y: (c[0] + x, c[1] + y)
    B = math.pi
    a, b, d = [(-30, 20, 14), (24, -26, -16), (34, 16, -20)][f]
    fire(p, [(at(8, -18), B + .16, 142 + 12 * (f == 1), 46, a * .8), (at(8, 18), B - .14, 116 + 20 * (f == 2), 42, b * .8), (at(16, 0), B, 196 - 14 * f, 62, d),
             (at(24, -14), B + .72, 66, 30, -16 + 12 * f), (at(22, 16), B - .74, 58, 27, 14 - 10 * f)], 8,
         [(at(18, -3), B + .03, 96 - 8 * f, 36, d * .5), (at(12, 14), B - .1, 58, 16, b * .4)], (c[0] + 6, c[1], 41))
    return p


def cast(f, v):
    """A spurt off the end of the staff."""
    p = Page(306, 212, 160 + 7 * v + f, (70, 106), 100)
    c = p.c
    s = -1 if v else 1
    at = lambda x, y: (c[0] + x, c[1] + y * s)
    if f == 0:
        fire(p, [(at(-18, -4), -.6 * s, 66, 30, -12), (at(-20, 0), .02, 104, 52, -20)], 7.5, [(at(-12, 0), .02, 62, 26, -10)], (c[0] - 2, c[1], 22), soot=.3)
    elif f == 1:
        fire(p, [(at(-6, -10), -.6 * s, 92, 30, -16), (at(-4, 10), .44 * s, 74, 26, -14), (at(-14, 0), -.04 * s, 174, 46, -26)], 7,
             [(at(0, 0), -.04 * s, 96, 22, -12)], (c[0] - 2, c[1], 22), soot=.3)
    else:
        torn(p, at(92, 2), .02, 78, 26, 15 * s)
        torn(p, at(62, -44), -.6 * s, 50, 19, 11, 5)
        p.stroke([at(40, 34), at(60, 42), at(82, 42)], 9, INK, .4, .6, .08, .7, 2)
    return p


def burst(f, v):
    """The big one: it opens low along the floor, stands up and leans over, rolls into soot and leaves rags of fire."""
    p = Page(490, 440, 200 + f, (232, 318), 140)
    c = p.c
    at = lambda x, y: (c[0] + x, c[1] + y)
    if f == 0:
        fire(p, [(at(-20, 20), math.pi + .1, 118, 52, 22), (at(6, 20), -.16, 176, 70, -26), (at(14, 8), UP + .5, 112, 74, 24)], 11,
             [(at(4, 16), -.16, 112, 38, -14), (at(12, 8), UP + .5, 72, 40, 12), (at(-14, 18), math.pi + .1, 60, 24, 10)], (c[0], c[1] + 8, 48, .78), soot=.5)
    elif f == 1:
        fire(p, [(at(-54, 34), math.pi + .1, 124, 48, 24), (at(-62, 10), UP - .5, 150, 72, -36), (at(66, 28), -.4, 150, 62, -34), (at(40, 4), UP + .74, 112, 54, 30), (at(6, 14), UP + .1, 252, 118, 54)], 12,
             [(at(8, 14), UP + .1, 158, 66, 28), (at(-50, 18), UP - .48, 84, 34, -18), (at(56, 28), -.4, 82, 28, -14), (at(-48, 32), math.pi + .1, 62, 20, 10)], (c[0], c[1] + 18, 76, .56), soot=.55)
    elif f == 2:
        fire(p, [(at(-58, 36), math.pi - .06, 96, 38, -18), (at(-60, 14), UP - .82, 158, 58, 38), (at(62, 34), -.12, 134, 46, 26), (at(56, 12), UP + .6, 196, 66, -46), (at(-8, 14), UP - .1, 268, 96, -62)], 12,
             [(at(-6, 14), UP - .1, 118, 42, -22), (at(50, 18), UP + .6, 74, 24, -14)], (c[0] - 2, c[1] + 20, 70, .5), soot=.7)
        torn(p, at(-122, -112), UP - .3, 62, 26, 18, 7)
    elif f == 3:
        # soot rolls up where the fire was: brush curls, not a ball
        for x, y, r, a, t, w in ((-58, -30, 62, 1.7, .66, 38), (62, -66, 50, 1.1, -.62, 29), (-6, -150, 44, 2.3, .72, 24)):
            q = at(x, y)
            p.stroke([(q[0] + math.cos(a + t * TAU * u) * (r - r * .5 * u), q[1] + math.sin(a + t * TAU * u) * (r - r * .5 * u)) for u in np.linspace(0, 1, 16)], w, INK, .3, .5, .08, .6, 4)
        torn(p, at(-120, 22), math.pi + .8, 78, 32, 20, 8)
        torn(p, at(118, 4), -.7, 104, 40, -26, 8, True)
        torn(p, at(48, -178), UP + .3, 74, 30, 20, 7.5)
        torn(p, at(-4, 40), UP - .3, 66, 34, -16, 7.5)
    else:
        torn(p, at(-152, -40), UP - .5, 46, 20, 12, 6)
        torn(p, at(156, -92), UP + .4, 54, 22, -14, 6)
        p.stroke([at(-50, -128), at(-24, -156), at(12, -148)], 16, INK, .4, .6, .08, .8, 3)
        p.stroke([at(64, -196), at(86, -206), at(104, -188)], 11, INK, .4, .6, .08, .8, 2)
        p.stroke([at(-98, 34), at(-78, 42), at(-50, 40)], 10, INK, .4, .6, .08, .7, 2)
        p.stroke([at(84, 30), at(100, 36), at(118, 32)], 8, INK, .4, .6, .08, .7)
    return p


BOOK = {"hit": (hit, 5, 2, False), "flame": (flame, 6, 1, False), "ball": (ball, 3, 1, False), "cast": (cast, 3, 2, False),
        "burst": (small(.8, burst), 5, 1, False)}
