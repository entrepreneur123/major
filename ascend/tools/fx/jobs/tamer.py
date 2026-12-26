"""조련사: a meadow, a throwing disc and a dog with nothing but nonsense in its head.

Three hands draw here. The DISC leaves long loops, wound up and springy like a line somebody has scribbled without
lifting the pen. The DOG is teeth, hair and paws. And whatever touches the floor touches GRASS: tufts, blades and
clods of earth, that is his dust. No circle is closed, no ray is even, nothing glows.
"""
import math
import numpy as np
from brush import Page, INK, COL, WHT, OFF, TAU, curve, polar

TINT = (94, 125, 106)


# --- small things -----------------------------------------------------------------------------------------------------

def loop(c, r, a0, a1, sq=1.0, ang=0.0, slide=(0, 0), grow=0.0, n=30):
    """Points of a wound line: from angle a0 to a1 (radians, more than a turn if you like), its middle sliding by
    `slide` meanwhile and its radius growing by `grow`."""
    u = np.linspace(0, 1, n)
    a = a0 + (a1 - a0) * u
    rr = r * (1 + grow * u)
    x, y = np.cos(a) * rr + slide[0] * u, np.sin(a) * rr * sq + slide[1] * u
    ca, sa = math.cos(ang), math.sin(ang)
    return np.c_[c[0] + x * ca - y * sa, c[1] + x * sa + y * ca]


def coil(p, pts, w, col=COL, lw=3.6, head=.14, tail=.5, dry=.0, press=None):
    """The disc's line: a fat soft stroke in the job's colour, in ink on both sides, white paper left in its middle."""
    p.stroke(pts, w, col, head, tail, .05, dry, line=INK, lw=lw, press=press)
    q = curve(pts, 90)[14:62]
    t = np.gradient(q, axis=0)
    t /= np.maximum(np.hypot(t[:, 0], t[:, 1])[:, None], 1e-6)
    p.stroke((q + np.c_[t[:, 1], -t[:, 0]] * w * .16)[::4], w * .24, WHT, .3, .5, .1)


def blade(p, b, ang, ln, w, bend=.2, col=COL, lw=3.4, root=.34):
    """One blade of grass from its root b: broad below, drawn out into a tip that hangs over."""
    d = (math.cos(ang), math.sin(ang))
    m = (b[0] + d[0] * ln * .55 - d[1] * ln * bend * .3, b[1] + d[1] * ln * .55 + d[0] * ln * bend * .3)
    e = (b[0] + d[0] * ln - d[1] * ln * bend, b[1] + d[1] * ln + d[0] * ln * bend)
    p.stroke([b, m, e], w, col, root, .95, .05, line=INK if lw else None, lw=lw, n=40)


def straw(p, b, ang, ln, w, bend=.4, col=COL, lw=2.6):
    """A blade that flies: long, narrow, torn off below, curled over on top like a shaving."""
    d, n = (math.cos(ang), math.sin(ang)), (-math.sin(ang), math.cos(ang))
    k = ln * 1.2
    at = lambda u, s: (b[0] + d[0] * k * u + n[0] * k * s, b[1] + d[1] * k * u + n[1] * k * s)
    s = 1 if bend >= 0 else -1
    c = abs(bend)
    p.stroke([at(0, 0), at(.32, -.10 * s), at(.66, .02 * s), at(.92, .30 * c * s), at(.96, .62 * c * s), at(.80, .74 * c * s)], w * .46, col, .3, .75, .06, line=INK, lw=lw, n=60)


def tuft(p, b, ang, ln, n=4, w=11, spread=.42, earth=0.0, col=COL, lw=3.4):
    """A tuft torn out: a few blades from one root, no two of a length, a lump of earth with hairs of root on it."""
    R = p.rng.uniform
    order = list(range(n))
    p.rng.shuffle(order)
    for i in order:
        k = (i + .5) / n - .5
        blade(p, (b[0] + R(-2, 2), b[1] + R(-2, 2)), ang + k * 2 * spread + R(-.08, .08), ln * R(.66, 1.18), w * R(.62, .92), k * 1.1 + R(-.12, .12),
              col if i % 3 else WHT, lw, .12)
    if earth:
        clod(p, b, earth, ang + math.pi)
        for i in (-1, 0, 1):
            p.stroke([polar(b, ang + math.pi + i * .5, earth * .7), polar(b, ang + math.pi + i * .6 + R(-.2, .2), earth * R(1.5, 2.1))], 4, INK, .1, .8, n=20)


def clod(p, c, r, ang=0.0):
    """A lump of earth: crooked, all ink, with one place where the light falls."""
    n = 8
    a = np.linspace(0, TAU, n, endpoint=False) + ang + p.rng.uniform(-.25, .25, n)
    rr = r * p.rng.uniform(.72, 1.15, n)
    p.poly(np.c_[c[0] + np.cos(a) * rr, c[1] + np.sin(a) * rr * .86], INK)
    if r > 9:
        p.stroke([(c[0] - r * .42, c[1] - r * .28), (c[0] - r * .05, c[1] - r * .5), (c[0] + r * .3, c[1] - r * .4)], r * .24, WHT, .3, .5, .1, n=20)


def fang(p, b, ang, ln, w, bend=.16, lw=5.0, fill=WHT):
    """A tooth from its root b: a bent wedge, white."""
    d, n = (math.cos(ang), math.sin(ang)), (-math.sin(ang), math.cos(ang))
    P = []
    for u in np.linspace(0, 1, 12):
        k = (1 - u) ** .8 * w / 2
        P.append((b[0] + d[0] * ln * u + n[0] * (k + bend * ln * u * u), b[1] + d[1] * ln * u + n[1] * (k + bend * ln * u * u)))
    for u in np.linspace(1, 0, 12):
        k = (1 - u) ** .8 * w / 2
        P.append((b[0] + d[0] * ln * u + n[0] * (-k + bend * ln * u * u), b[1] + d[1] * ln * u + n[1] * (-k + bend * ln * u * u)))
    p.shape(P, fill, lw)


def paw(p, c, r, ang, col=INK, worn=0.0):
    """A paw, pressed down hard: a crooked pad and four toes, not one like the other. (ang = the way it goes)"""
    R = p.rng.uniform
    d, n = (math.cos(ang), math.sin(ang)), (-math.sin(ang), math.cos(ang))
    at = lambda f, s: (c[0] + d[0] * f * r + n[0] * s * r, c[1] + d[1] * f * r + n[1] * s * r)
    P = [at(-.70, -.34), at(-.40, -.60), at(.02, -.44), at(.22, .02), at(.0, .46), at(-.42, .60), at(-.70, .32), at(-.56, 0)]
    q = curve(P + [P[0]], 60)
    p.poly(q, col)
    for f, s, k in ((.34, -.86, .27), (.84, -.36, .32), (.86, .32, .30), (.38, .88, .25)):
        if worn and R(0, 1) < worn:
            continue
        p.blot(at(f + R(-.05, .05), s + R(-.05, .05)), r * k * R(.86, 1.12), col, .1, .72, ang, 30)
    if worn:
        for _ in range(3):
            o = at(R(-.6, 0), R(-.5, .5))
            p.stroke([o, (o[0] + d[0] * r * .7, o[1] + d[1] * r * .7)], r * .16, OFF, .2, .6, n=16)


# --- what lands ---------------------------------------------------------------------------------------------------------

def spring(c, r, turns, pull, sq=.8, ang=0.0, start=2.6, m=1, n=64, grow=.0):
    """A wound line pulled out along `ang`: as many turns as you like, one beside the other."""
    u = np.linspace(0, 1, n)
    a = (start - TAU * turns * u) * m
    rr = r * (1 + grow * u)
    x = np.cos(a) * rr * .62 + pull * (u - .5)
    y = np.sin(a) * rr * sq
    ca, sa = math.cos(ang), math.sin(ang)
    return np.c_[c[0] + x * ca - y * sa, c[1] + x * sa + y * ca]


def cord(p, pts, w, col=COL, lw=3.8, head=.15, tail=.4, hair=2):
    """A line that lies over itself: drawn bit by bit, so that each turn runs on top of the last. hair = thin streaks of
    paper towards its end, where the pen runs dry."""
    n = 150
    c = curve(pts, n)
    u = np.linspace(0, 1, n)
    d = np.gradient(c, axis=0)
    nib = .52 + .68 * np.abs(np.sin(np.arctan2(d[:, 1], d[:, 0]) - .9)) ** 1.2          # a broad nib: thick this way, thin that way
    k = np.minimum(np.clip(u / head, 0, 1) ** .7, np.clip((1 - u) / tail, 0, 1) ** .75) * nib * (1 + .12 * np.sin(u * 23 + p.rng.uniform(0, 6)))
    step = 15
    for i in range(0, n - 1, step):
        a, b = i, min(n, i + step + 1)
        back = max(0, a - 3)
        if b - a < 4:
            continue
        for ww, cc, o in ((w, INK, a), (w, col, back)):
            seg, q = c[o:b], k[o:b]
            wd = q * ww + (2 * lw * (.45 + .6 * q) if cc is INK else 0)
            p.stroke(seg, 1.0, cc, press=[(x, y) for x, y in zip(np.linspace(0, 1, len(q)), wd)], rough=.045, n=max(24, len(q) * 3))
    for _ in range(hair):
        i0 = int(n * p.rng.uniform(.30, .72))
        i1 = min(n - 4, i0 + int(n * p.rng.uniform(.12, .24)))
        t = np.gradient(c, axis=0)[i0:i1]
        t /= np.maximum(np.hypot(t[:, 0], t[:, 1])[:, None], 1e-6)
        o = p.rng.uniform(-.28, .28) * w
        p.stroke((c[i0:i1] + np.c_[-t[:, 1], t[:, 0]] * o)[::3], max(2.0, w * .2), WHT, .3, .6, .1, n=40)


def hit(f, v):
    """The disc strikes and springs: its line lies wound tight on the body · is pulled out like a spring, one end lashing
    · long and loose · in pieces that still turn · the last ends. (flies along +x)"""
    p = Page(310, 250, 900 + 20 * v + f, (140, 125), 84)
    x, y = p.c
    m = -1 if v else 1
    t = .16 * m
    if f == 0:
        cord(p, np.vstack([[(x - 66, y + 14 * m)], spring((x + 4, y), 52, 2.45, 62, .8, t, 3.0, m)]), 10, COL, 3.8, .1, .2, 2)
        p.stroke([(x - 116, y + 10 * m), (x - 80, y + 4 * m), (x - 44, y)], 13, INK, .7, .12, .1, .3)
        p.stroke([(x + 66, y - 36 * m), (x + 98, y - 54 * m)], 10, INK, .1, .8)
        p.stroke([(x + 74, y + 26 * m), (x + 112, y + 30 * m)], 12, INK, .1, .8)
    elif f == 1:
        q = spring((x - 4, y), 78, 2.15, 132, .84, t, 2.9, m)
        d = (q[-1] - q[-4]) / np.hypot(*(q[-1] - q[-4])) * 95
        e, w = np.array([x + 150, y - 26 * m]), np.linspace(0, 1, 16)[1:, None]
        lash = (1 - w) ** 3 * q[-1] + 3 * (1 - w) ** 2 * w * (q[-1] + d) + 3 * (1 - w) * w * w * (e + np.array([-16, 46 * m])) + w ** 3 * e
        cord(p, np.vstack([q, lash]), 13, COL, 4.0, .1, .3, 5)
        p.stroke(spring((x - 6, y + 4), 46, 1.2, 60, .84, t, 1.2, m), 6, INK, .1, .7, .1, .4)
        p.stroke([(x - 96, y - 44 * m), (x - 124, y - 62 * m)], 9, INK, .1, .8)
    elif f == 2:
        cord(p, spring((x + 8, y), 92, 1.15, 104, .86, t, 3.3, m, 40), 10.5, COL, 3.4, .2, .5, 6)
        cord(p, spring((x + 62, y + 4 * m), 84, .72, 60, .86, t, 1.0, m, 30), 9, COL, 3.2, .2, .6, 4)
        p.stroke(spring((x - 24, y - 6 * m), 58, .8, 40, .86, t, 5.0, m, 30), 5, INK, .2, .7, .1, .5)
    elif f == 3:
        cord(p, spring((x - 8, y - 70 * m), 27, 1.35, 44, .8, -.5 * m, 3.6, m, 40), 6.5, COL, 2.8, .25, .5, 1)
        cord(p, spring((x + 92, y + 40 * m), 25, 1.2, 52, .8, .4 * m, 2.0, m, 40), 6.5, COL, 2.8, .25, .5, 1)
        p.stroke(spring((x + 116, y - 44 * m), 17, .8, 34, .8, -.4 * m, 3.2, m, 24), 4.5, INK, .3, .6)
        p.stroke(spring((x - 44, y + 70 * m), 14, .7, 26, .8, .6 * m, 2.6, m, 24), 4, INK, .3, .6)
    else:
        p.stroke(spring((x + 4, y - 92 * m), 15, .75, 30, .8, -.5 * m, 3.4, m, 24), 5, COL, .3, .6, line=INK, lw=2.4)
        p.stroke(spring((x + 124, y + 62 * m), 13, .7, 28, .8, .5 * m, 2.4, m, 24), 4.5, INK, .3, .6)
    return p


def bite(f, v):
    """Snap: three teeth from above and three from below, none like the next, close on it · they are shut, the hair of
    his chops flies · bent furrows where they were pulled out · hair · hair. (the dog looks along +x)"""
    p = Page(240, 236, 960 + 20 * v + f, (118, 118), 84)
    x, y = p.c
    R = p.rng.uniform
    m = -1 if v else 1
    up = [(-44, 56, 25, .22), (-6, 82, 31, .12), (36, 48, 24, -.10)]
    lo = [(-26, 50, 24, .16), (15, 76, 30, .02), (50, 40, 21, -.16)]
    if f <= 1:
        lift = (62, 42)[f]
        for s, row in ((-1, up), (1, lo)):
            for i, (dx, ln, w, tip) in enumerate(row):
                b = (x + dx * m, y + s * (lift - abs(dx) * .22))
                a = -s * math.pi / 2 + s * (tip + .1) * m
                fang(p, b, a, ln * (.86 if f == 0 else 1.0), w, .12 * m * s, 5.0)
                # the shade down one side of it: his colour
                p.stroke([(b[0] - 5 * m, b[1]), polar((b[0] - 4 * m, b[1]), a, ln * .3), polar((b[0] + 1 * m, b[1]), a, ln * .62)], w * .30, COL, .1, .8, n=20)
            g = [(x + (dx - 17 * m if i == 0 else dx + 17 * m if i == 4 else dx) * m, y + s * (lift + 5 - abs(dx) * .24)) for i, dx in enumerate((row[0][0], row[0][0], row[1][0], row[2][0], row[2][0]))]
            p.stroke(g, 8.5, INK, .3, .4, .16, .45)
        if f == 1:
            for i, (a, r0) in enumerate(((-2.5, 74), (-2.2, 82), (-.62, 74), (-.9, 80), (2.35, 72), (.72, 74), (2.7, 66))):
                c = polar((x, y), a * m, r0)
                p.stroke([c, polar(c, a * m + .3, 14), polar(c, a * m + .75, R(24, 36))], 7, COL if i % 3 == 0 else INK, .1, .85, line=INK if i % 3 == 0 else None, lw=2.6, n=24)
    elif f == 2:
        for i, (dx, l) in enumerate(((-40, 54), (-6, 86), (28, 62))):
            q = [(x + dx - 24 * m, y - l * .8), (x + dx + 2 * m, y - l * .1), (x + dx + 4 * m, y + l * .3), (x + dx - 8 * m, y + l * .8)]
            p.stroke(q, 10.5 if i % 2 else 8.5, INK, .2, .75, .08, .4)
            p.stroke([(a + 11, b - 6) for a, b in q[:3]], 6, COL, .3, .6, .08)
        for a, r0, r1 in ((-2.2, 74, 104), (-.9, 76, 110), (.7, 74, 106), (2.4, 76, 104)):
            p.dash(a + .1 * m, r0, r1, 7, INK, (x, y), .15, .8, 0, .3)
    else:
        k = f - 3
        for i, (a, r, l) in enumerate(((-2.2, 70, 30), (-.8, 82, 36), (.5, 76, 30), (2.5, 80, 28), (-1.5, 88, 24))[: 5 - 2 * k]):
            c = polar((x, y + 10 * k), a * m, r + 10 * k)
            for j in range(3 - k):
                h = a * m + 1.1 + j * .35 + R(-.1, .1)
                p.stroke([c, polar(c, h, l * .5), polar(c, h + .5, l * R(.8, 1.1))], 6.5, COL if j == 1 else INK, .1, .8, n=26)
    return p


# --- the disc -------------------------------------------------------------------------------------------------------------

def trail(f, v):
    """Behind the flying disc (a strip, tail first): the way it came, scribbled in one go, and once a loop in it, each
    time somewhere else. Three drawings take turns."""
    p = Page(320, 84, 1000 + f)
    at = (118, 176, 146)[f]
    m = (-1, 1, 1)[f]
    xs = np.linspace(10, 306, 40)
    p.stroke(np.c_[xs, 42 + 5 * np.sin(xs * .03 + f * 2)][::3], 26, COL, .9, .04, .07, .5)
    a = np.linspace(0, TAU, 26)
    L = np.c_[at + np.sin(a) * 25 + a * 3, 42 + 4 * m + m * (np.cos(a) - 1) * 13]
    pre = np.c_[np.linspace(22, at - 6, 9), 42 + 4 * m + 4 * np.sin(np.linspace(0, 3, 9) + f)]
    post = np.c_[np.linspace(at + 26, 312, 9), 42 + 4 * m - 8 * m * np.linspace(0, 1, 9)]
    p.stroke(np.vstack([pre, L[2:-2], post]), 7.5, INK, .5, .06, .08, n=160)
    p.stroke([(120 + 20 * f, 42 - 14 * m), (210, 42 - 15 * m), (308, 42 - 11 * m)], 6.5, INK, .8, .06, .08)
    p.stroke([(204 - 16 * f, 44), (258, 43), (304, 42)], 6, WHT, .6, .1, .1)
    return p


def fling(f, v):
    """His arm lets go (a strip along the sweep, tail first; up is outward): one broad pull, its end cracks like a whip ·
    the pull frays and curls · curls."""
    p = Page(360, 110, 1010 + f)
    if f == 0:
        p.stroke([(40, 66), (150, 58), (260, 50), (346, 47)], 20, COL, .8, .06, .08, .8)
        p.stroke([(8, 76), (120, 70), (240, 63), (350, 58)], 9, INK, .8, .06, .08)
        p.stroke([(120, 44), (210, 38), (320, 34)], 7.5, INK, .7, .1, .08)
        p.stroke([(90, 92), (190, 86), (306, 76)], 13, COL, .7, .12, .08, .5, line=INK, lw=3)
        p.stroke([(190, 104), (250, 98), (300, 90)], 5.5, INK, .6, .2, .08)
    elif f == 1:
        p.stroke([(100, 66), (190, 58), (276, 52), (336, 54)], 13, COL, .7, .2, .08, .8, line=INK, lw=3)
        p.stroke(np.vstack([[(150, 42), (220, 30), (280, 26)], loop((308, 40), 18, -1.6, 3.4, 1, 0, (0, 0), -.4, 12)]), 8.5, INK, .5, .3)
        p.stroke([(110, 92), (210, 88), (290, 90)], 7, INK, .4, .5)
    else:
        p.stroke(np.vstack([[(210, 58), (262, 46)], loop((304, 52), 20, -1.9, 3.2, 1, 0, (0, 0), -.45, 12)]), 9, COL, .5, .3, line=INK, lw=3.4)
        p.stroke([(150, 82), (200, 78), (240, 80)], 6.5, INK, .3, .6)
        p.stroke([(120, 50), (164, 44)], 6, INK, .3, .6)
    return p


# --- the meadow -------------------------------------------------------------------------------------------------------------

def turf(f, v):
    """Something strikes the floor there: the grass jumps up round it, roots and all · it flies, a clod under it · it comes
    down · two blades that are late. (up = up)"""
    p = Page(330, 280, 1020 + 20 * v + f, (165, 206), 100)
    x, y = p.c
    m = -1 if v else 1
    X = lambda dx: x + dx * m
    A = lambda a: -math.pi / 2 + a * m
    if f == 0:
        p.stroke([(X(-78), y + 12), (X(-20), y + 20), (X(52), y + 15), (X(92), y + 4)], 15, INK, .3, .5, .12)
        tuft(p, (X(-46), y + 4), A(-.72), 70, 4, 13)
        tuft(p, (X(8), y + 2), A(.06), 98, 5, 14, .5)
        tuft(p, (X(54), y + 4), A(.86), 62, 3, 13)
    elif f == 1:
        p.stroke([(X(-60), y + 12), (X(-16), y + 18), (X(40), y + 13)], 10, INK, .3, .5, .12)
        tuft(p, (X(-74), y - 44), A(-1.0), 58, 4, 12, .5, 14)
        tuft(p, (X(14), y - 92), A(.3), 66, 4, 13, .5, 19)
        tuft(p, (X(84), y - 38), A(1.3), 50, 3, 12, .5, 12)
        for dx, dy, r in ((-24, -58, 8), (52, -84, 9), (-100, -20, 6), (112, -12, 6)):
            clod(p, (X(dx), y + dy), r)
    elif f == 2:
        tuft(p, (X(-102), y - 26), A(-2.0), 44, 3, 11, .5, 11)
        tuft(p, (X(34), y - 78), A(1.9), 52, 3, 12, .6, 14)
        straw(p, (X(-34), y - 96), A(-1.2), 42, 10, .5)
        straw(p, (X(112), y - 34), A(2.2), 36, 10, -.4, WHT)
        for dx, dy, r in ((-8, -30, 7), (78, -20, 7), (-66, -4, 5)):
            clod(p, (X(dx), y + dy), r)
    else:
        straw(p, (X(-54), y - 44), A(-1.9), 34, 9, .5)
        straw(p, (X(60), y - 24), A(1.7), 30, 9, -.5, WHT)
        clod(p, (X(22), y - 2), 5)
    return p


def scratch(f, v):
    """A paw (or a boot) pushes off to +x, so this flies to -x: a few blades and crumbs, low · turning over · the last."""
    p = Page(190, 130, 1060 + 20 * v + f, (150, 104), 60)
    x, y = p.c
    if f == 0:
        p.stroke([(x + 14, y + 8), (x - 20, y + 12), (x - 52, y + 7)], 9, INK, .2, .7, .1)
        tuft(p, (x - 10, y), -2.55 + .2 * v, 56, 3 + v, 11, .4)
    elif f == 1:
        tuft(p, (x - 54, y - 26 - 8 * v), -2.9 + .3 * v, 40, 3, 10, .5, 8)
        clod(p, (x - 22, y - 20), 6)
        clod(p, (x - 88 + 20 * v, y - 6), 5)
    else:
        straw(p, (x - 92, y - 20), 2.6, 32, 9, .5 - v)
        straw(p, (x - 66, y - 40 + 14 * v), -2.2, 26, 8, -.4, WHT)
        clod(p, (x - 50, y - 6), 4.4)
    return p


def bits(f, v):
    """What flies about: a tuft with its root · a blade · a clod · a white blade, bent · hair · a leaf of clover."""
    p = Page(124, 124, 1100 + f, (62, 62), 40)
    if f == 0:
        tuft(p, (64, 73), -1.6, 44, 4, 11, .55, 11)
    elif f == 1:
        straw(p, (33, 74), -.5, 62, 13, .5)
    elif f == 2:
        clod(p, (62, 62), 17)
    elif f == 3:
        straw(p, (36, 51), .5, 58, 12, -.55, WHT)
    elif f == 4:
        for i in range(3):
            p.stroke([(42 + 8 * i, 80), (54 + 9 * i, 58), (76 + 6 * i, 44 + 4 * i)], 7, INK if i != 1 else COL, .1, .8, n=26)
    else:
        blade(p, (62, 80), -2.3, 42, 13, .3)
        blade(p, (64, 80), -.9, 46, 13, -.35, WHT)
        blade(p, (62, 82), -1.6, 30, 11, .1)
    return p


# --- the dogs ---------------------------------------------------------------------------------------------------------------

def rush(f, v):
    """Behind a running dog (a strip, tail first): hair and wind, low and flat, never two lines of a length."""
    p = Page(250, 64, 1110 + f)
    o = (0, 8, -6)[f]
    p.stroke([(30 + o, 36), (110, 32), (180, 34), (244, 30)], 13, COL, .8, .06, .1, .9)
    p.stroke([(70 - o * 2, 14), (150, 18), (228, 15)], 6.5, INK, .7, .12, .1)
    p.stroke([(16 + o * 3, 46), (120, 43), (236 - o, 44)], 7, INK, .8, .08, .1)
    p.stroke([(110 + o * 2, 58), (150, 55), (190 + o, 57)], 5, INK, .5, .3, .1)
    return p


def track(f, v):
    """Where it has run (they lie on the floor, going +x): two paws · pressed flat · worn off."""
    p = Page(136, 104, 1120 + 10 * v + f, (68, 52), 40)
    a = .12 if v else -.1
    if f < 2:
        paw(p, (38, 36 + 4 * v), 19, a, INK, .0 if f == 0 else .3)
        paw(p, (92, 68 - 4 * v), 19, a + .1, INK, .0 if f == 0 else .35)
    else:
        for c, s in (((38, 36 + 4 * v), .15), ((92, 68 - 4 * v), -.1)):
            for dx, dy in ((12, -8), (14, 6), (-6, 1)):
                p.blot((c[0] + dx, c[1] + dy), 3.6, INK, .2, .8, 0, 20)
    return p


def call(f, v):
    """A whistle through two fingers (it goes along +x): shrill: a line that shakes, and two that jump beside it · it
    carries · it breaks up · gone."""
    p = Page(310, 260, 1140 + f, (30, 130), 100)
    x, y = p.c

    def shrill(a, r0, r1, amp, k, w, col, ph=0.0):
        u = np.linspace(0, 1, 30)
        r = r0 + (r1 - r0) * u
        s = amp * np.sin(ph + k * u ** 1.7) * (1.35 - .75 * u) + amp * .8 * u * u          # one long swoop, then quicker and quicker
        q = np.c_[x + np.cos(a) * r - np.sin(a) * s, y + np.sin(a) * r + np.cos(a) * s]
        if col is INK:
            p.stroke(q, w, INK, .2, .5, .05, n=140)
        else:
            p.stroke(q, w, col, .2, .5, .05, line=INK, lw=2.8, n=140)
    if f == 0:
        shrill(-.05, 14, 104, 12, 13, 7, COL)
        shrill(-.62, 26, 74, 5, 9, 6, INK)
        shrill(.55, 26, 66, 5, 9, 6, INK, 2)
    elif f == 1:
        shrill(-.05, 34, 214, 21, 23, 8, COL)
        shrill(-.56, 44, 158, 9, 15, 6.5, INK)
        shrill(.48, 44, 140, 9, 14, 6.5, INK, 2)
    elif f == 2:
        shrill(-.05, 122, 256, 22, 15, 7, COL, 2)
        shrill(-.5, 120, 196, 9, 8, 8, INK, 1)
        shrill(.44, 104, 172, 9, 7, 8, INK, 2)
    else:
        shrill(-.05, 206, 262, 14, 5, 8, COL, 1)
        shrill(-.48, 176, 206, 5, 4, 6.5, INK)
    return p


# --- his feet -----------------------------------------------------------------------------------------------------------------

def start(f, v):
    """Off he goes: a tuft of grass flies up behind him, with its root · it turns over · blades."""
    p = Page(196, 146, 1160 + 20 * v + f, (142, 110), 60)
    x, y = p.c
    if f == 0:
        p.stroke([(x + 26, y + 8), (x - 14, y + 13), (x - 44, y + 7)], 10, INK, .2, .7, .1)
        tuft(p, (x - 16, y + 2), -2.3 - .2 * v, 60, 4, 12, .42)
    elif f == 1:
        tuft(p, (x - 56, y - 36 + 10 * v), -2.7 + .5 * v, 42, 4, 12, .5, 11)
        clod(p, (x - 22, y - 16), 7)
        clod(p, (x - 78, y - 4), 5)
    else:
        straw(p, (x - 74, y - 40), 2.9 + .3 * v, 34, 10, .5)
        straw(p, (x - 52, y - 12), -2.7, 28, 9, -.5, WHT)
    return p


def stop(f, v):
    """His heels dig in: the turf rolls up before them like a carpet, blades standing out of it · it bursts open · bits.
    (ahead = +x)"""
    p = Page(262, 164, 1200 + f, (86, 128), 60)
    x, y = p.c
    if f == 0:
        p.stroke([(x - 70, y + 6), (x - 10, y + 12), (x + 46, y + 9)], 11, INK, .7, .2, .1)
        for i, (dx, a, l) in enumerate(((38, -1.9, 36), (52, -1.35, 52), (66, -.8, 48), (78, -.35, 36))):
            blade(p, (x + dx, y + 2 - 2 * i), a, l, 13, .35, COL if i != 2 else WHT)
        clod(p, (x + 56, y + 5), 15)
    elif f == 1:
        p.stroke([(x - 52, y + 7), (x, y + 12), (x + 40, y + 10)], 8, INK, .7, .2, .1)
        tuft(p, (x + 84, y - 26), -.9, 52, 4, 12, .5, 13)
        tuft(p, (x + 118, y + 2), -.25, 36, 3, 11, .5)
        clod(p, (x + 56, y - 20), 8)
        clod(p, (x + 60, y + 6), 7)
    else:
        straw(p, (x + 112, y - 40), .2, 34, 10, .5)
        straw(p, (x + 128, y - 8), .7, 28, 9, -.5, WHT)
        clod(p, (x + 84, y + 2), 6)
    return p


def miss(f, v):
    """It went where he no longer is (along +x): the grass is mown there, the tips fly on · and fall."""
    p = Page(286, 182, 1220 + f, (114, 114), 66)
    x, y = p.c
    if f == 0:
        p.stroke([(x - 96, y + 6), (x - 10, y - 8), (x + 92, y - 6), (x + 142, y + 2)], 11, COL, .6, .3, .08, .9)
        p.stroke([(x - 70, y + 12), (x + 20, y + 2), (x + 128, y + 8)], 7, INK, .7, .2, .08)
        for dx, l, w, a, c in ((-66, 22, 9, -1.9, WHT), (-54, 40, 12, -1.5, COL), (-20, 27, 10, -1.15, COL), (-9, 34, 9, -1.75, WHT), (30, 44, 12, -1.3, COL), (41, 20, 9, -.95, COL)):
            blade(p, (x + dx, y + 46), a, l, w, .3 * math.cos(a) + .1, c)
    elif f == 1:
        for dx, dy, a, l, w, bend, c in ((-34, -26, -.7, 40, 12, .5, COL), (22, -58, .5, 30, 10, -.5, WHT), (54, -30, -.1, 44, 12, .4, COL), (112, -48, 1.0, 26, 9, .5, COL), (96, 4, .2, 22, 8, -.4, WHT)):
            straw(p, (x + dx, y + dy), a, l, w, bend, c)
        for dx, l in ((-57, 13), (-50, 20), (-16, 12), (31, 23), (40, 11)):
            p.stroke([(x + dx, y + 48), (x + dx + 2, y + 48 - l * .6), (x + dx + 4, y + 48 - l)], 8, INK, .3, .35, .1, n=16)
    else:
        straw(p, (x + 30, y + 2), 1.1, 34, 10, .5)
        straw(p, (x + 118, y - 20), .4, 26, 9, -.5, WHT)
        straw(p, (x + 82, y + 22), 2.0, 22, 8, .4)
    return p


def kept(k, fn):
    """The same page kept k times its size: it is small on the screen, so it may be small in the book."""
    def f2(f, v):
        p = fn(f, v)
        p.c, p.r = (p.c[0] * k, p.c[1] * k), p.r * k
        full = p.done
        p.done = lambda s=1.0: full(s * k)
        return p
    return f2


BOOK = {
    "hit": (kept(.72, hit), 5, 2, False),
    "bite": (kept(.66, bite), 5, 2, False),
    "trail": (kept(.86, trail), 3, 1, True),
    "fling": (kept(.8, fling), 3, 1, True),
    "turf": (kept(.66, turf), 4, 2, False),
    "scratch": (kept(.7, scratch), 3, 2, False),
    "bits": (kept(.8, bits), 6, 1, False),
    "rush": (kept(.86, rush), 3, 1, True),
    "track": (kept(.62, track), 3, 2, False),
    "call": (kept(.76, call), 4, 1, False),
    "start": (kept(.8, start), 3, 2, False),
    "stop": (kept(.8, stop), 3, 1, False),
    "miss": (kept(.8, miss), 3, 1, False),
}
