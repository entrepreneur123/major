"""메딕: medicine. Thick wet drops with a light in them, glass that breaks, soapy bubbles, and white cloth.
Everything here is round, wet and soft where the other jobs are sharp."""
from brush import *

TINT = (10, 147, 201)


ROUND = [(.94, 1), (.975, .78), (.992, .42), (1, .02)]     # the end of a stroke that is wet: it closes round


# --- his things --------------------------------------------------------------------------------------------

def fat(p, q, ang, r, ln, fill=COL, lw=5.0, light=True):
    """One heavy drop on its way along `ang`: a round belly in front (radius r), drawn out to a tail ln behind; a light in it."""
    d = np.array((math.cos(ang), math.sin(ang)))
    n = np.array((-d[1], d[0]))
    q = np.array(q, float)
    R = p.rng.uniform
    b = R(-.12, .12) * ln
    P = curve([q - d * ln + n * b, q - d * ln * .45 + n * r * .5, q - d * r * .1 + n * r * R(.94, 1.05), q + d * r * .75 + n * r * .62,
               q + d * r * R(.98, 1.06), q + d * r * .72 - n * r * .66, q - d * r * .12 - n * r * R(.94, 1.05), q - d * ln * .45 - n * r * .46, q - d * ln + n * b], 64)
    p.shape(P, fill, lw)
    if light:
        up = n if n[1] < 0 else -n
        e = q + up * r * .34 + d * r * .1
        p.stroke([e - d * r * .5, e + up * r * .16, e + d * r * .34], r * .3, WHT, .4, .6, n=30)


def spill(p, c, r, arms, body, fill=COL, lw=6.0, sq=.86, light=True):
    """Medicine thrown on the ground: a crooked puddle and the tongues that shot out of it, all run together in one contour.
    arms = [(angle, reach 0..1, width px, bend)]: long ones are drawn out thin with a heavy end, short ones are fat."""
    R = p.rng.uniform
    parts = []
    for a, l, w, b in arms:
        P = [(c[0] + math.cos(a + b * k * k) * r * l * k, c[1] + math.sin(a + b * k * k) * r * l * k * sq) for k in np.linspace(.2, 1, 7)]
        parts.append((P, w, R(.86, 1.12), R(.5, .72)))
    st = p.rng.bit_generator.state
    for g, col in ((lw, INK), (0, fill)):
        p.rng.bit_generator.state = st
        o = lw * .22 if col == INK else 0
        p.blot((c[0] + o, c[1] + o), r * body + g, col, .2, sq, 0, 90)
        for P, w, h, n in parts:
            d = np.array(P[-1]) - np.array(P[-2])
            d = d / max(np.hypot(*d), 1) * g * .8
            Q = [(x + o, y + o) for x, y in P] + [(P[-1][0] + o + d[0], P[-1][1] + o + d[1])]
            W = max(w * 1.9, 1)
            q = [(0, 1), (.22, .74), (.48, n * .62), (.7, .5 * h), (.86, .62 * h), (.94, .54 * h), (.98, .3 * h), (1, .04)]
            p.stroke(Q, W + 2 * g, col, press=[(u, min(1, (v * W + 2 * g) / (W + 2 * g)) if u < .97 else v) for u, v in q], rough=.05, n=70)
    if light:
        p.stroke(ring_pts((c[0], c[1]), r * body * .68, 200, 286, sq), r * .075, WHT, .4, .6)
        for (P, w, h, n) in parts:
            if w > 21:
                e = P[-2]
                p.stroke([(e[0] - w * .28, e[1] - w * .1), (e[0] - w * .12, e[1] - w * .3), (e[0] + w * .1, e[1] - w * .34)], w * .2, WHT, .4, .6, n=20)


def shard(p, q, t, l, w, lw=4.0, fill=WHT):
    """A splinter of glass with a light on it."""
    d = (math.cos(t), math.sin(t))
    n = (-d[1], d[0])
    R = p.rng.uniform
    V = [(-.5, -.3 + R(-.1, .1)), (.1, -.5), (.62, R(-.1, .1)), (.0, .42), (-.42, .3)]
    p.poly_ink([(q[0] + d[0] * l * a + n[0] * w * b, q[1] + d[1] * l * a + n[1] * w * b) for a, b in V], fill, lw)
    if l > 22:
        p.stroke([(q[0] - d[0] * l * .24, q[1] - d[1] * l * .24), (q[0] + d[0] * l * .3, q[1] + d[1] * l * .3)], w * .26, COL if fill == WHT else WHT, .3, .6, n=24)


# --- the needle goes in ------------------------------------------------------------------------------------

def hit(f, v):
    """a needle going in: the prick and the skin round it · one fat drop squeezed out · it stretches, three small ones ahead of it · it bursts · the last"""
    p = Page(410, 330, 40 * v + f, (164, 165))
    x, y = p.c
    R = p.rng.uniform
    b = 7 if v else -6
    if f == 0:
        # it is flattened against him and spatters back past the needle: tongues, one long, no two alike
        spill(p, (x + 14, y), 118, [(-1.95 + b * .02, 1.0, 21, -.3), (-1.2, .74, 25, .2), (-2.6, .62, 14, .2), (-.35, .52, 24, 0),
                                    (.75, .62, 22, 0), (1.62, .9, 23, .25), (2.35 - b * .02, .78, 15, .2)], .43, COL, 7, 1.0)
        p.stroke([(x - 136, y + 3), (x - 66, y + 1), (x + 8, y)], 14, INK, .5, .12, .05)
    elif f == 1:
        for a, l, r in ((-1.12, 74, 14), (.8, 92, 8)):
            fat(p, polar((x, y), a + R(-.1, .1), l + 26), a, r + 3, 40, COL, 5)
        fat(p, (x + 34, y + b * .4), .03, 66, 116, COL, 7.5)
        p.stroke([(x - 126, y + 2), (x - 92, y + 1), (x - 58, y)], 8, INK, .5, .5)
    elif f == 2:
        fat(p, (x + 72, y + b), .04, 50, 142, COL, 7)
        for a, l, r in ((-.5, 150, 17), (.06, 188, 21), (.56, 144, 14)):
            a += R(-.05, .05)
            fat(p, polar((x, y), a, l), a, r, r * 2.2, COL if a > 0 else WHT, 5.4, r > 15)
    elif f == 3:
        for a, l, r, k in ((-.86, 116, 17, 2.4), (-.36, 176, 22, 2.0), (.08, 146, 30, 1.7), (.5, 184, 16, 2.4), (.98, 122, 13, 2.4)):
            a += R(-.05, .05)
            fat(p, polar((x, y), a, l), a, r, r * k, WHT if r < 15 else COL, 5.6, r > 15)
        p.stroke(ring_pts((x + 30, y + 4), 42, 150, 290), 9, INK, .4, .6, dry=.5)
    else:
        for a, l, r in ((-.7, 152, 9), (-.2, 200, 12), (.34, 192, 10), (.86, 142, 7)):
            a += R(-.06, .06) + .05 * v
            fat(p, polar((x, y), a, l), a + .3, r, r * 2.2, COL, 4.4, False)
    return p


# --- strokes ------------------------------------------------------------------------------------------------

def jab(f, v):
    """the needle's way: a thin black line in a wet sheath · the sheath tears · beads run along it"""
    p = Page(330, 56, 200 + f)
    L, m = 330, 28
    R = p.rng.uniform
    if f == 0:
        p.stroke([(2, m), (L * .5, m), (L - 6, m)], 44, INK, press=[(0, .05), (.4, .36), (.72, .9), (.86, 1), (.95, .5), (1, .1)], rough=.05)
        p.stroke([(20, m), (L * .5, m), (L - 16, m)], 31, COL, press=[(0, .05), (.4, .34), (.74, .9), (.88, 1), (.96, .4), (1, .1)], rough=.05)
        p.stroke([(L * .42, m - 5), (L * .66, m - 7), (L * .86, m - 4)], 8, WHT, .4, .6)
        p.stroke([(L * .3, m), (L * .7, m), (L - 2, m)], 5, INK, .3, .2)
    elif f == 1:
        for y, x0, x1, w in ((-13, .3, .88, 10), (1, .12, .98, 13), (14, .42, .92, 9)):
            p.stroke([(L * x0, m + y), (L * (x0 + x1) / 2, m + y * 1.1), (L * x1, m + y * .7)], w, COL if y == 1 else INK, .7, .3, .08, dry=.3)
    else:
        for x, r in ((.42, 5), (.58, 7), (.74, 9), (.9, 7)):
            fat(p, (L * x, m + R(-9, 9)), R(-.2, .2), r, r * 2, COL, 3.6, False)
    return p


def rise(f, v):
    """the wet swing: liquid flung off the needle in one sheet · it hangs in drips · the drips come off · beads"""
    p = Page(384, 100, 300 + 40 * v + f)
    L, m = 384, 46
    R = p.rng.uniform
    way = [(3, m), (L * .5, m - 2), (L - 3, m)]
    if f == 0:
        pr = [(0, .02), (.2, .16), (.5, .5), (.78, 1), (.9, .86), (.97, .4), (1, .04)]
        p.stroke(way, 66, INK, press=pr, rough=.04, one=.7)
        p.stroke([(18, m), (L * .5, m - 2), (L - 14, m)], 48, COL, press=pr, rough=.04, one=.7)
        p.stroke([(L * .36, m - 11), (L * .62, m - 15), (L * .88, m - 10)], 11, WHT, .5, .5)
    elif f == 1:
        T = [(L * .06, m - 8), (L * .3, m - 21), (L * .6, m - 27), (L * .86, m - 22), (L * .985, m - 8), (L * .93, m + 4)]
        B = []
        for x, d in ((.86, 34), (.74, 20), (.64, 42), (.52, 16), (.43, 30), (.32, 9)):
            B += [(L * (x + .035), m - 2), (L * (x + .016), m + d * .8), (L * x, m + d), (L * (x - .016), m + d * .78), (L * (x - .034), m - 3)]
        p.shape(curve(T + B + [(L * .06, m - 8)], 190), COL, 5)
        p.stroke([(L * .34, m - 13), (L * .6, m - 18), (L * .84, m - 13)], 8, WHT, .5, .5)
    elif f == 2:
        p.stroke([(L * .4, m - 22), (L * .68, m - 27), (L * .97, m - 14)], 12, INK, .7, .25, .08, dry=.4)
        p.stroke([(L * .5, m - 8), (L * .7, m - 12), (L * .9, m - 5)], 8, COL, .7, .25, .08, dry=.4)
        for x, y, r in ((.36, 14, 7), (.5, 28, 9), (.66, 18, 11), (.8, 34, 8), (.93, 14, 9)):
            fat(p, (L * x, m + y), 1.57 + R(-.3, .3), r, r * 2.1, COL, 4, r > 8)
    else:
        for x, y, r in ((.5, 22, 5), (.66, 40, 7), (.82, 28, 6), (.95, 38, 4)):
            fat(p, (L * x, m + y), 1.57 + R(-.3, .3), r, r * 2, COL, 3.6, False)
    return p


def push(f, v):
    """the plunger goes home: a rope of medicine as thick as an arm · its head splits · it breaks up into drops · beads"""
    p = Page(400, 110, 500 + f)
    L, m = 400, 55
    R = p.rng.uniform
    if f == 0:
        T = curve([(8, m - 4), (L * .22, m - 12), (L * .44, m - 14), (L * .62, m - 24), (L * .82, m - 36), (L * .95, m - 22), (L * .985, m + 2), (L * .94, m + 24), (L * .8, m + 34),
                   (L * .6, m + 20), (L * .4, m + 14), (L * .2, m + 11), (8, m + 5)], 120)
        p.shape(T, COL, 6)
        p.stroke([(L * .3, m - 3), (L * .62, m - 10), (L * .86, m - 20)], 11, WHT, .5, .5)
        p.drop((L * .93, m - 42), -.7, 12, 8, INK)
    elif f == 1:
        T = [(L * .1, m - 5), (L * .3, m - 13), (L * .5, m - 11), (L * .64, m - 20), (L * .76, m - 42), (L * .84, m - 46), (L * .88, m - 36), (L * .82, m - 20), (L * .86, m - 11), (L * .95, m - 8),
             (L * .985, m + 3), (L * .94, m + 12), (L * .84, m + 13), (L * .8, m + 22), (L * .84, m + 38), (L * .78, m + 45), (L * .7, m + 37), (L * .6, m + 18), (L * .42, m + 11), (L * .26, m + 13), (L * .1, m + 5), (L * .1, m - 5)]
        p.shape(curve(T, 200), COL, 5.6)
        p.stroke([(L * .34, m - 3), (L * .56, m - 2), (L * .8, m - 2)], 9, WHT, .5, .5)
        fat(p, (L * .955, m - 34), -.5, 9, 18, COL, 4, False)
    elif f == 2:
        p.stroke([(L * .3, m - 6), (L * .46, m - 9), (L * .6, m - 5)], 9, INK, .4, .6, .1, dry=.5)
        for x, y, r, a in ((.42, 8, 8, 0), (.56, -4, 12, .1), (.7, 18, 11, .4), (.74, -24, 13, -.4), (.88, 0, 17, 0), (.93, 34, 8, .5)):
            fat(p, (L * x, m + y), a, r, r * 2.3, COL if r != 11 else WHT, 5, r > 9)
    else:
        for x, y, r, a in ((.62, 12, 5, .3), (.78, -26, 7, -.2), (.86, 24, 6, .5), (.955, 2, 8, .1)):
            fat(p, (L * x, m + y), a, r, r * 2.1, COL, 4, False)
    return p


# --- the bottle ----------------------------------------------------------------------------------------------

def splat(f, v):
    """the bottle bursts: a white-rimmed fist of medicine · the medicine shoots out, a long tongue here, a fat one there · it runs out thin and is open in the middle · drops · flecks"""
    p = Page(380, 380, 700 + 40 * v + f, None, 160)
    c = p.c
    R = p.rng.uniform
    m = -1 if v else 1
    A = [(-.18, 1.0, 19, .1), (.42, .66, 26, -.1), (.98, .98, 16, .16), (1.72, .7, 25, .1), (2.5, .93, 20, -.12), (3.1, .62, 22, .1), (3.72, 1.0, 17, .1), (4.42, .74, 27, -.14), (5.1, .96, 15, .12), (5.62, .6, 20, .1)]
    if v:
        A = [(math.pi - a + .3, l, w, -b) for a, l, w, b in A]
    if f == 0:
        # still a fist of medicine, white where the glass gives way; the first tongues are only stubs
        spill(p, c, 104, [(a, l * R(.62, 1.0), w * 1.5, b) for a, l, w, b in A[::2]], .62, WHT, 7, .92, False)
        spill(p, (c[0] + 3 * m, c[1] + 4), 72, [(a + .1, l * .8, w * 1.1, b) for a, l, w, b in A[::2]], .56, COL, 0, .92, False)
        for a, l in ((-1.05, 1.0), (.2, .8), (2.75, .9)):
            a = (math.pi - a) if v else a
            p.stroke([polar(c, a, 122), polar(c, a, 122 + 46 * l)], 9, INK, .3, .6, .06)
    elif f == 1:
        spill(p, c, 150, [(a, l, w * 1.25, b) for a, l, w, b in A], .5, COL, 7)
    elif f == 2:
        spill(p, c, 160, [(a, l, w * .86, b * 1.4) for a, l, w, b in A], .55, COL, 6.4, light=False)
        for g, col in ((0, INK), (6, WHT)):
            p.rng = np.random.default_rng(77 + v)
            p.blot((c[0] - 4 * m, c[1] - 5), 66 - g, col, .24, .8, .2 * m, 90)
        for i in range(4):
            a = TAU * (i + R(-.25, .25)) / 4 + .9
            fat(p, polar(c, a, R(160, 172)), a, 9, 16, COL, 4, False)
    elif f == 3:
        for i in range(8):
            a = .4 * v + TAU * (i + R(-.3, .3)) / 8
            r = R(8, 19)
            fat(p, polar(c, a, R(112, 160)), a, r, r * R(1.9, 2.8), COL if i % 4 else WHT, 5.4, r > 12)
        for a0 in (20, 150, 265):
            a0 += R(-16, 16)
            p.stroke(ring_pts(c, R(74, 100), a0, a0 + R(34, 60), .84), 11, COL, .3, .6, .1, dry=.6)
    else:
        for i in range(7):
            a = .4 * v + .3 + TAU * (i + R(-.35, .35)) / 7
            r = R(4.5, 9)
            fat(p, polar(c, a, R(138, 174)), a, r, r * 1.9, COL, 4, False)
    return p


def glass(f, v):
    """what is left of the bottle: its neck and its splinters jump up · turn over · the last of them"""
    p = Page(320, 300, 900 + f, (160, 190), 90)
    c = p.c
    R = p.rng.uniform
    r = (64, 100, 122)[f]
    k = (1, .9, .62)[f]
    for i, (a, l, w) in enumerate(((-2.8, 34, 17), (-2.25, 44, 22), (-1.1, 46, 20), (-.55, 34, 18), (-.1, 28, 14))):
        if f == 2 and i in (0, 3):
            continue
        shard(p, polar(c, a, r * R(.86, 1.05)), a + (.4, 1.5, 2.7)[f] * (1 if i % 2 else -1), l * k, w * k, 4.2, WHT if i != 3 else COL)
    if f < 2:
        # the neck, still corked
        q = polar(c, -1.66, r * 1.04)
        t = -1.2 + 1.7 * f
        d = np.array((math.cos(t), math.sin(t)))
        n = np.array((-d[1], d[0]))
        q = np.array(q)
        p.poly_ink([q + n * 10 - d * 13, q + n * 9 + d * 10, q - n * 9 + d * 10, q - n * 10 - d * 11, q - n * 3 - d * 18, q + n * 4 - d * 12], WHT, 4.4)
        p.stroke([q + d * 15 - n * 9, q + d * 15 + n * 9], 13, INK, .05, .05, n=20)
    return p


def bubble(f, v):
    """what the poison does: one soapy bubble swells out of him · a second one · the big one goes pop · its bits"""
    p = Page(130, 170, 1000 + 40 * v + f, (65, 120), 45)
    x, y = p.c
    s = -1 if v else 1
    R = p.rng.uniform

    def bub(q, r):
        st = p.rng.bit_generator.state
        k, t = R(.8, 1.12), R(-.5, .5)
        for o, g, col in ((1.4, 5, INK), (0, 0, COL)):
            p.rng.bit_generator.state = st
            p.blot((q[0] + o, q[1] + o * 1.4), r + g, col, .13, k, t, 50)
        p.stroke(ring_pts(q, r * .6, 185, 285), r * .3, WHT, .4, .6, n=30)
    if f == 0:
        bub((x, y - 8), 15)
        bub((x + 20 * s, y + 6), 6)
    elif f == 1:
        bub((x + 24 * s, y - 14), 10)
        bub((x - 4 * s, y - 34), 23)
        bub((x - 24 * s, y - 2), 6)
    elif f == 2:
        bub((x + 25 * s, y - 40), 12)
        q = (x - 6 * s, y - 62)
        for i in range(6):
            p.stroke(ring_pts(q, 27, 60 * i + R(-8, 8), 60 * i + R(26, 40)), 6.4, COL if i % 3 == 0 else INK, .3, .5, n=24)
        for a in (-2.3, -1.4, -.5):
            p.dash(a + R(-.1, .1), 34, 45, 5.5, INK, c=q, tail=.8)
    else:
        q = (x - 6 * s, y - 70)
        for a in (-2.9, -2.0, -1.1, -.1):
            fat(p, polar(q, a, R(30, 38)), a, 4, 8, COL, 3.4, False)
        p.stroke(ring_pts((x + 25 * s, y - 58), 12, 200, 330), 5, INK, .4, .6, n=30)
    return p


# --- cloth ----------------------------------------------------------------------------------------------------

def cloth(p, x0, x1, y, w, waves, ph, lw, torn=False, blue=6.0):
    """A strip of bandage from the side: it turns over on its way (narrow where it stands on edge), a blue line woven in along
    one edge, a dark fold where it turns. torn = its left end is ripped."""
    R = p.rng.uniform
    n = 90
    X = np.linspace(x0, x1, n)
    u = np.linspace(0, 1, n)
    turn = np.cos(u * waves * math.pi + ph)
    sway = w * .16 * np.sin(u * waves * math.pi * .7 + ph * 1.7)
    h = w * .5 * (.42 + .58 * np.abs(turn))
    if torn:                             # its end lies flat and flares: it must never look like a wrist and a hand
        e = np.clip((X - x0) / (w * 1.5), 0, 1)
        e = e * e * (3 - 2 * e)
        h = h * e + w * (.56 - .1 * np.clip((X - x0) / w, 0, 1)) * (1 - e)
    a = y + sway - h + w * .04 * noise1(p.rng, n, 9)
    b = y + sway + h + w * .04 * noise1(p.rng, n, 9)
    top, bot = list(zip(X, a)), list(zip(X, b))[::-1]
    end = []
    if torn:
        # cut on the slant with a deep notch: two points, the upper one longer
        H = b[0] - a[0]
        end = [(x0 + .02 * w, b[0] + .02 * H), (x0 + .5 * w, a[0] + .6 * H), (x0 - .4 * w, a[0] - .02 * H)]
        p.poly_ink(top + bot + end, WHT, lw, (.1, .4))
    else:
        p.poly(np.vstack([np.c_[X, a - lw], np.c_[X, b + lw * 1.3][::-1]]), INK)
        p.poly(np.vstack([np.c_[X, a], np.c_[X, b][::-1]]), WHT)
    k = .3
    m = 0
    if torn:                             # two short blue bars across the end, as woven into a roll of bandage
        m = int(n * w * .95 / (x1 - x0))
        for d in (.62, .8):
            i = min(int(n * w * d / (x1 - x0)), n - 2)
            p.stroke([(X[i] + w * .05, a[i] + lw * .55), (X[i] - w * .03, b[i] - lw * .55)], blue * .8, COL, .06, .06, .1, n=20)
    p.stroke([(X[i], a[i] * (1 - k) + b[i] * k) for i in list(range(m, n - 1, 8)) + [n - 1]], blue, COL, .04, .02, .1, n=80)
    for i in range(4, n - 9):
        if turn[i - 1] * turn[i] < 0:
            p.stroke([(X[i - 4], a[i - 4] + lw * .3), ((X[i] + X[i + 8]) / 2, (a[i] + b[i + 8]) / 2), (X[i + 8], b[i + 8] - lw * .3)], lw * 1.05, INK, .25, .5, n=24)


def tail(f, v):
    """the loose end of his bandage, its torn end first: three drawings that go round, it flutters"""
    p = Page(200, 80, 1200 + f)
    cloth(p, 26, 204, 40, 44, (1.7, 2.1, 1.9)[f], (.3, 1.9, 3.7)[f], 6.4, True, 7.5)
    return p


def band(f, v):
    """the same cloth in the middle of its roll: for the turns round his body"""
    p = Page(150, 66, 1300 + f)
    cloth(p, -4, 154, 32, 46, (.7, .8, .6)[f], (-1.0, -.5, -1.3)[f], 6.4, False, 7.5)
    return p


def whip(f, v):
    """a long bandage cracked like a whip, its torn end first · it turns over · it tears into rags"""
    p = Page(400, 92, 1350 + f)
    if f < 2:
        cloth(p, 28, 404, 46, 52 - 6 * f, (3.6, 4.8)[f], (.4, 1.6)[f], 5.8, True, 6.5)
    else:
        for x0, x1, y, w in ((60, 130, 40, 20), (178, 262, 46, 28), (300, 372, 36, 24)):
            cloth(p, x0, x1, y, w, 1.3, x0 * .1, 4.6, True, 4)
    return p


def knot(f, v):
    """tied: a flat knot, its two torn ends still flying · pulled tight, they flap the other way · they hang"""
    p = Page(190, 140, 1400 + f, None, 46)
    x, y = p.c
    R = p.rng.uniform
    e = ((-26, -10), (8, -26), (22, 16))[f]
    for k, dy, l in ((-1, e[0], 56), (1, e[1], 62)):
        a, b = (x + k * 6, y - 5), (x + k * 6, y + 7)
        m = (x + k * l * .55, y + dy * .15 - 9)
        q = (x + k * l, y + dy)
        w = 17
        P = list(curve([a, m, (q[0], q[1] - w * .62)], 24)) + [(q[0] + k * 9, q[1] - w * .66), (q[0] - k * 5, q[1]), (q[0] + k * 2, q[1] + w * .66)] + list(curve([(q[0], q[1] + w * .66), (m[0], m[1] + w * .9), b], 24))
        p.poly_ink(P, WHT, 4.2)
        p.stroke([(x + k * 13, y - 3), (m[0], m[1] + 5), (q[0] - k * 9, q[1] - 3)], 4.6, COL, .2, .3, n=40)
    p.shape(curve([(x - 9, y - 10), (x + 3, y - 13), (x + 11, y - 6), (x + 9, y + 9), (x - 2, y + 13), (x - 11, y + 6), (x - 9, y - 10)], 34), WHT, 4.6)
    p.stroke([(x - 4, y - 6), (x + 1, y + 1), (x - 2, y + 8)], 3.4, INK, .3, .5, n=20)
    return p


def plus(f, v):
    """painted in two strokes of a wet brush: down · across, and it is a plus · it jumps · its four ends fly off"""
    p = Page(200, 200, 1500 + f, None, 60)
    x, y = p.c
    R = p.rng.uniform
    t, k = ((.04, .96), (.06, 1.0), (-.12, 1.14), (.2, 1))[f]

    def q(a, b):
        return (x + (a * math.cos(t) - b * math.sin(t)) * k, y + (a * math.sin(t) + b * math.cos(t)) * k)

    def arms(S):
        for g, col in ((6.5, INK), (0, COL)):
            for P in S:
                n = len(P)
                # a loaded brush set down: round where it lands, a little dry where it lifts
                p.stroke(P, 32 * k + 2 * g, col, press=[(0, .03), (.015, .5), (.05, .86), (.12, 1), (.5, .88), (.88, .97), (.95, .84), (.985, .48), (1, .03)], rough=.05)
    if f == 0:
        arms([[q(-5, -64), q(1, -10), q(-2, 58)]])
        p.stroke([q(-11, -46), q(-9, -14)], 8, WHT, .3, .6, n=20)
    elif f in (1, 2):
        arms([[q(-4, -60), q(2, 0), q(-2, 60)], [q(-62, 5), q(0, -2), q(60, -5)]])
        p.stroke([q(-11, -44), q(-10, -22)], 8, WHT, .3, .6, n=20)
        p.stroke([q(-46, -5), q(-24, -9)], 7, WHT, .3, .6, n=20)
        if f == 2:
            for a, l in ((-2.3, 76), (-.7, 80), (.86, 78), (2.36, 74)):
                p.dash(a, 56, l, 8, INK, tail=.8)
    else:
        for i, a in enumerate((-1.5, -.02, 1.64, 3.0)):
            fat(p, polar(p.c, a + .3, R(62, 74)), a + .3, 8, 18, COL if i % 2 == 0 else WHT, 4.2, False)
    return p


# --- the awakening ----------------------------------------------------------------------------------------------

def spot(f, v):
    """where the bottle will come down: a crooked ring of short wet strokes and a plus in it (three drawings that go round)"""
    p = Page(230, 180, 1450 + f, None, 100)
    c = p.c
    R = p.rng.uniform
    for a, ln, w in ((-20, 74, 10), (78, 40, 7), (140, 88, 11), (252, 58, 8.5)):
        a += R(-6, 6) + 6 * f
        p.stroke(ring_pts(c, R(92, 99), a, a + ln + R(-8, 8), .74), w, COL, .15, .6, .08, dry=.3)
    for d in ((0, 1), (1, 0)):
        l = R(17, 21)
        p.stroke([(c[0] - d[0] * l, c[1] - d[1] * l * .8 + R(-2, 2)), (c[0] + d[0] * l, c[1] + d[1] * l * .8 + R(-2, 2))], 11, COL, .1, .15, .08, n=30)
    return p


def drop(f, v):
    """one drop, flying to the right (three drawings that go round: it trembles)"""
    p = Page(130, 76, 1480 + f, (80, 38), 20)
    b = (0, 3.5, -3)[f]
    fat(p, (80, 38 + b * .3), b * .02, (20, 18.5, 19)[f], (44, 52, 40)[f], COL, 6)
    return p


def fount(f, v):
    """two needles shoot at the sky: two ropes of medicine go up · they lean apart, curl over and tear · it comes down round him in fat drops · the last"""
    p = Page(420, 360, 1600 + f, (210, 320), 150)
    x, y = p.c
    R = p.rng.uniform

    def rope(P, w, lw=5.6):
        st = p.rng.bit_generator.state
        for g, col in ((lw, INK), (0, COL)):
            p.rng.bit_generator.state = st
            o = lw * .25 if col == INK else 0
            p.stroke([(a + o, b + o) for a, b in P], w + 2 * g, col, press=[(0, .3), (.3, .45), (.65, .8), (.88, 1)] + ROUND, rough=.05, n=120)
        c = curve(P, 40)[9:33:4]
        d = [(a - w * .12, b - w * .06) for a, b in c]
        p.stroke(d, w * .2, WHT, .4, .5, .1, n=60)
    if f == 0:
        rope([(x - 9, y), (x - 13, y - 90), (x - 24, y - 170), (x - 34, y - 236)], 34)
        rope([(x + 9, y), (x + 11, y - 100), (x + 22, y - 196), (x + 26, y - 276)], 38)
    elif f == 1:
        rope([(x - 9, y - 16), (x - 16, y - 120), (x - 42, y - 200), (x - 92, y - 218), (x - 130, y - 170), (x - 142, y - 110)], 32)
        rope([(x + 9, y - 16), (x + 14, y - 140), (x + 38, y - 236), (x + 88, y - 262), (x + 132, y - 218), (x + 150, y - 140)], 37)
        rope([(x + 1, y - 90), (x - 4, y - 190), (x + 2, y - 284)], 22)
        for q, r, a in (((-66, -262), 12, -2.2), ((22, -284), 8, -1.4), ((-168, -196), 9, 2.4)):
            fat(p, (x + q[0], y + q[1]), a, r, r * 2, COL, 4.6, False)
    elif f == 2:
        for q, r in (((-160, -92), 15), ((-122, -158), 19), ((-74, -120), 12), ((-40, -206), 17), ((10, -252), 13), ((40, -172), 20), ((92, -222), 14), ((100, -116), 11), ((136, -156), 19), ((164, -70), 13)):
            fat(p, (x + q[0], y + q[1] + R(-10, 10)), 1.57 + q[0] * -.004, r, r * R(1.9, 2.8), COL if r != 14 else WHT, 5.4, r > 12)
    else:
        for q, r in (((-172, -26), 9), ((-116, -74), 11), ((-52, -44), 8), ((20, -84), 11), ((76, -30), 8), ((128, -66), 11), ((168, -18), 8)):
            fat(p, (x + q[0], y + q[1] + R(-8, 8)), 1.57, r, r * 2.2, COL, 4.4, False)
    return p


# --- his feet -----------------------------------------------------------------------------------------------------

def start(f, v):
    """off on quick small feet: two short scuffs one behind the other · a little puff each · ticks"""
    p = Page(170, 90, 1700 + 40 * v + f, (136, 64), 50)
    x, y = p.c
    if f == 0:
        p.stroke([(x, y + 3), (x - 22, y + 1), (x - 42, y - 9)], 11, INK, .1, .8, .1, dry=.4)
        p.stroke([(x - 50, y + 3), (x - 66, y + 1), (x - 80, y - 6)], 7.5, INK, .1, .8, .1, dry=.4)
    elif f == 1:
        p.cloud((x - 32, y - 5), 14, 5, WHT, 4, .8, False)
        p.cloud((x - 74, y - 4), 9.5, 5, WHT, 3.6, .8, False)
    else:
        p.stroke(ring_pts((x - 46, y - 10), 9, 160, 350), 4.6, INK, .4, .6, n=30)
        p.stroke(ring_pts((x - 86, y - 7), 6, 170, 340), 4, INK, .4, .6, n=30)
    return p


def stop(f, v):
    """two little steps and he stands: a tick under each foot, the second one ahead · two small puffs · a curl"""
    p = Page(170, 100, 1800 + 40 * v + f, (60, 74), 50)
    x, y = p.c
    if f == 0:
        p.stroke([(x - 40, y + 3), (x - 18, y + 4), (x - 4, y)], 9, INK, .7, .2, .1)
        p.stroke([(x + 14, y + 3), (x + 36, y + 4), (x + 52, y - 2)], 9, INK, .7, .2, .1)
        for a in (-.35, -.8):
            p.dash(a, 14, 34, 7.5, INK, c=(x + 46, y), tail=.8)
    elif f == 1:
        p.cloud((x + 6, y - 6), 11, 5, WHT, 3.8, .8, False)
        p.cloud((x + 62, y - 9), 16, 5, WHT, 4.2, .82, False)
    else:
        p.stroke(ring_pts((x + 70, y - 14), 11, -200, 20), 5, INK, .4, .6, n=30)
        p.stroke(ring_pts((x + 14, y - 8), 6, -190, 10), 4, INK, .4, .6, n=30)
    return p


class Kept:
    """A page that is kept smaller than it was drawn: big soft drawings do not need every px (the shader pulls the edge tight)."""

    def __init__(s, p, q):
        s.p, s.q, s.w, s.h, s.r, s.c = p, q, int(p.w * q), int(p.h * q), p.r * q, (p.c[0] * q, p.c[1] * q)

    def done(s, k=1.0):
        return s.p.done(k * s.q)


def at(q, fn):
    return lambda f, v: Kept(fn(f, v), q)


BOOK = {
    "hit": (at(0.8, hit), 5, 2, False),
    "jab": (at(0.75, jab), 3, 1, True),
    "rise": (at(0.62, rise), 4, 1, True),
    "push": (at(0.68, push), 4, 1, True),
    "splat": (at(0.62, splat), 5, 2, False),
    "glass": (at(0.62, glass), 3, 1, False),
    "bubble": (at(0.7, bubble), 4, 2, False),
    "tail": (at(0.5, tail), 3, 1, True),
    "band": (at(0.5, band), 3, 1, True),
    "whip": (at(0.62, whip), 3, 1, True),
    "knot": (at(0.6, knot), 3, 1, False),
    "spot": (at(0.7, spot), 3, 1, False),
    "drop": (at(0.62, drop), 3, 1, False),
    "plus": (at(0.62, plus), 4, 1, False),
    "fount": (at(0.56, fount), 4, 1, False),
    "start": (at(0.72, start), 3, 1, False),
    "stop": (at(0.7, stop), 3, 1, False),
}
