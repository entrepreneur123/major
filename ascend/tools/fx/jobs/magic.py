"""The magician's drawings: everything he does is PAPER. Cards bend, crease and tear across, ribbons roll off, tissue
comes crumpled out of a hat, feathers are what a bird leaves. Mostly white, a little plum, ink only for the outlines:
his blows are light, dry flicks and never a black mass. (What he throws, and his hat, are drawn in magic_look.gd.)
"""
from brush import *

TINT = (126, 75, 142)


# --- a card ------------------------------------------------------------------------------------------------------
# A card lives in its own space: v across (-1 .. 1), u down it (-1 .. 1), and is put on the page bent and turned.

def _suit(k):
    """The outline of a suit in card space, its middle at 0: 0 spade, 1 club, 2 diamond, 3 heart."""
    if k == 0:
        q = curve([(0, -1), (.3, -.55), (.84, -.02), (.72, .42), (.24, .4), (.2, .6), (.42, .95), (-.42, .98), (-.2, .6), (-.24, .4), (-.72, .44), (-.84, 0), (-.28, -.56), (0, -1)], 60)
    elif k == 1:
        q = []
        for c, r, a0, a1 in (((-.46, .16), .44, 60, 300), ((.02, -.5), .46, 140, 400), ((.5, .14), .43, 240, 480)):
            q += ring_pts(c, r, a0, a1, 1, 14)
        q += [(.18, .55), (.38, .96), (-.38, .98), (-.18, .55)]
        q = np.array(q)
    elif k == 2:
        q = np.array([(0, -1), (.34, -.5), (.72, .02), (.36, .5), (.02, 1), (-.36, .46), (-.7, -.02), (-.32, -.52)])
    else:
        q = curve([(0, -.42), (.26, -.8), (.7, -.8), (.92, -.34), (.6, .3), (0, .96), (-.6, .32), (-.92, -.32), (-.68, -.82), (-.24, -.78), (0, -.42)], 60)
    return np.asarray(q, float)


def _rip(R, t0, slope, n=7, z=.1):
    """A tear across the card: where it runs (u) at v."""
    vs = np.linspace(-1.02, 1.02, n)
    us = np.array([t0 + slope * v + (z if i % 2 else -z) * R(.35, 1.4) for i, v in enumerate(vs)])
    return vs, us


def card(p, c, h, ang, turn=1.0, bend=0.0, suit=2, fill=WHT, pip=COL, lw=7.0, part=0, rip=None, ear=0.0, pip_r=.52, lean=0.0):
    """A playing card with its middle at c, h = half its height, turned by ang. turn = how much of its width is seen
    (0.15 = nearly on edge), bend = how far its middle bows out, lean = it is sheared, part = +1 only what is above
    the tear, -1 below it. ear = a corner folded over."""
    W = .69 * h
    ca, sa = math.cos(ang), math.sin(ang)

    def at(v, u):
        X = v * W * turn + bend * h * (1 - u * u) + lean * u * h
        Y = u * h + v * turn * bend * .5 * h * u
        return (c[0] + X * ca - Y * sa, c[1] + X * sa + Y * ca)
    us = np.linspace(-1, 1, 15)
    cut = (lambda v: np.interp(v, rip[0], rip[1])) if rip is not None else None
    lo, hi = -1.0, 1.0
    k = .13
    top = [(-1, -1 + k), (-1 + k * .5, -1 + k * .3), (-1 + k * 1.5, -1), (0, -1.012), (1 - k * 1.5, -1), (1 - k * .5, -1 + k * .3), (1, -1 + k)]
    if ear:
        top = top[:4] + [(1 - ear * 1.1, -1), (1, -1 + ear)]
    bot = [(-v, -u) for v, u in (top if not ear else [(-1, -1 + k), (-1 + k * .5, -1 + k * .3), (-1 + k * 1.5, -1), (0, -1.012), (1 - k * 1.5, -1), (1 - k * .5, -1 + k * .3), (1, -1 + k)])]
    side_r = [(1, u) for u in us if -1 + max(k, ear) < u < 1 - k]
    side_l = [(-1, u) for u in us[::-1] if -1 + k < u < 1 - k]
    if part == 0:
        q = top + side_r + bot + side_l
    elif part > 0:
        e = [(v, u) for v, u in zip(rip[0], rip[1])][::-1]
        q = top + [s for s in side_r if s[1] < cut(1)] + e + [s for s in side_l if s[1] < cut(-1)]
    else:
        e = [(v, u) for v, u in zip(rip[0], rip[1])]
        q = e + [s for s in side_r if s[1] > cut(1)] + bot + [s for s in side_l if s[1] > cut(-1)]
    q = [at(*a) for a in q]
    p._fat(q, lw * .86, INK)
    p._fat([(a + lw * .3, b + lw * .42) for a, b in q], lw * .86, INK)
    p.poly(q, fill)
    if suit is not None and turn > .3:
        s = _suit(suit) * pip_r
        s = np.c_[s[:, 0] / .69 * .8, s[:, 1]]
        if part > 0:
            s[:, 1] = np.minimum(s[:, 1], [cut(v) for v in s[:, 0]])
        elif part < 0:
            s[:, 1] = np.maximum(s[:, 1], [cut(v) for v in s[:, 0]])
        if np.ptp(s[:, 1]) > .08:
            p.poly([at(*a) for a in s], pip)
    elif suit is None and turn > .3 and fill == COL and part == 0:
        # its back: a white line runs round inside it
        r = [at(*a) for a in ((-.62, -.74), (.62, -.74), (.62, .74), (-.62, .74), (-.62, -.74))]
        for a, b in zip(r, r[1:]):
            p.stroke([a, b], lw * .55, WHT, .05, .05, .08, n=20)
    if ear and part >= 0:
        f = [at(1 - ear * 1.1, -1), at(1, -1 + ear), at(1 - ear * 1.25, -1 + ear * 1.1)]
        p.poly_ink(f, COL if fill != COL else WHT, lw * .6)
    return at


def shred(p, c, r, ang, fill=WHT, lw=5.0, n=7, sq=.62):
    """A torn bit of paper: two cut edges that do not quite agree, the long side of it ripped (small teeth, never a
    clean facet), and it is bent a little."""
    R = p.rng.uniform
    q = [(-1.05, -.52 * R(.7, 1.1)), (-.2, -.7 * R(.9, 1.1)), (R(.8, 1.05), -.5 * R(.7, 1.1)), (R(.92, 1.1), .05)]
    e0, e1 = q[-1], (-R(.7, .95), R(.5, .8))
    for i in range(1, n):
        t = i / n
        o = .2 * math.sin(math.pi * t) + (.11 if i % 2 else -.09) * R(.5, 1.5)
        q.append((e0[0] + (e1[0] - e0[0]) * t + .08 * R(-1, 1), e0[1] + (e1[1] - e0[1]) * t + o))
    q.append(e1)
    k = R(-.3, .3)
    q = [(x, y + k * (1 - x * x)) for x, y in q]
    ca, sa = math.cos(ang), math.sin(ang)
    q = [(c[0] + (x * ca - y * sq * sa) * r, c[1] + (x * sa + y * sq * ca) * r) for x, y in q]
    p._fat(q, lw * .8, INK)
    p._fat([(a + lw * .3, b + lw * .42) for a, b in q], lw * .8, INK)
    p.poly(q, fill)


def ribbon(p, pts, w, fill=COL, lw=4.0, head=.1, tail=.3):
    """A narrow paper ribbon along pts, in its contour."""
    p.stroke(pts, w, fill, head, tail, .03, line=INK, lw=lw, n=120)


def helix(p, pts, amp, w, turns, ph=0.0, lw=4.5, front=COL, back=WHT, grow=.6, run=0.0):
    """A ribbon that has been wound round a finger: it goes along pts in turns, its two sides taking turns to be seen.
    grow = how much narrower its turns are at the tail, run = that much of the tail hangs loose."""
    c = curve(pts, 240)
    t = np.gradient(c, axis=0)
    t /= np.hypot(t[:, 0], t[:, 1])[:, None]
    nr = np.c_[-t[:, 1], t[:, 0]]
    u = np.linspace(0, 1, 240)
    th = ph + turns * TAU * np.clip((u - run) / (1 - run), 0, 1) ** .9
    A = amp * (1 - grow * (1 - u)) * np.clip((u - run * .4) / .12, .0, 1)
    m = c + nr * (np.cos(th) * A)[:, None]
    W = w * np.clip(u / .1, .25, 1) * np.clip((1 - u) / .04, .5, 1) / 2
    a, b = m - t * W[:, None], m + t * W[:, None]
    k = np.floor(th / math.pi).astype(int)
    cut = [0] + [i for i in range(1, 240) if k[i] != k[i - 1]] + [239]
    seg = [(i, j, k[(i + j) // 2] % 2) for i, j in zip(cut, cut[1:]) if j - i > 2]
    for side in (1, 0):                                        # what runs behind first
        for i, j, s in seg:
            if s != side:
                continue
            q = np.vstack([a[i:j + 1], b[i:j + 1][::-1]])
            p._fat(q, lw * .8, INK)
            p.poly(q, back if side else front)


def curl(c, r, a0, turns, grow=.45, n=26, sq=1.0):
    """Points of a ribbon that rolls itself up round c: from the outside in."""
    q = []
    for i in range(n):
        t = i / (n - 1)
        a = a0 + turns * TAU * t
        k = r * (1 - (1 - grow) * t)
        q.append((c[0] + math.cos(a) * k, c[1] + math.sin(a) * k * sq))
    return q


def flick(p, a, r0, r1, w, col=INK, bend=.12, c=None):
    p.dash(a, r0, r1, w, col, c, head=.35, tail=.75, bend=bend)


def crumple(p, c, r, ang, fill=WHT, second=COL, lw=6.0, n=9, sq=.86):
    """A sheet that was a ball a moment ago: a crooked outline, and folds that run from a knot or two inside it to its
    corners; one of the facets is seen from its other side."""
    R = p.rng.uniform
    ca, sa = math.cos(ang), math.sin(ang)
    at = lambda x, y: (c[0] + (x * ca - y * sq * sa) * r, c[1] + (x * sa + y * sq * ca) * r)
    P = []
    for i in range(n):
        a = TAU * (i + R(-.3, .3)) / n
        k = R(.88, 1.12) if i % 2 else R(.66, .9)
        P.append((math.cos(a) * k, math.sin(a) * k))
    q = [at(*z) for z in P]
    p._fat(q, lw * .8, INK)
    p._fat([(x + lw * .3, y + lw * .42) for x, y in q], lw * .8, INK)
    p.poly(q, fill)
    k1, k2 = (R(-.3, -.1), R(-.2, .1)), (R(.15, .35), R(-.1, .25))
    i = int(R(0, n))
    p.poly([at(*k2), q[i], q[(i + 1) % n], q[(i + 2) % n]], second)
    fold = lambda A, B: p.stroke([A, ((A[0] + B[0]) / 2 + R(-3, 3), (A[1] + B[1]) / 2 + R(-3, 3)), B], lw * .72, INK, .1, .75, .1, n=30)
    fold(at(*k1), at(*k2))
    for j in range(0, n, 2):
        z = P[(i + j) % n]
        k = k1 if (z[0] - k1[0]) ** 2 + (z[1] - k1[1]) ** 2 < (z[0] - k2[0]) ** 2 + (z[1] - k2[1]) ** 2 else k2
        fold(at(*k), at(z[0] * .97, z[1] * .97))
    fold(at(*k2), q[(i + 2) % n])


def tissue(p, c, ang, r, wide, n, fill, lw=6.0):
    """Tissue paper pulled out of something narrow: gathered at c, spread along ang into a row of crooked points, a
    fold running down from every dent."""
    R = p.rng.uniform
    P, V = [polar(c, ang - math.pi / 2, 13)], []
    for i in range(n):
        a = ang + wide * ((i + .5) / n - .5) + R(-.05, .05)
        P.append(polar(c, a, r * R(.8, 1.12)))
        if i < n - 1:
            V.append(polar(c, a + wide / n * .5, r * R(.5, .68)))
            P.append(V[-1])
    P.append(polar(c, ang + math.pi / 2, 13))
    p.poly_ink(P, fill, lw)
    for v in V:
        q = (c[0] + (v[0] - c[0]) * .25 + R(-4, 4), c[1] + (v[1] - c[1]) * .25 + R(-4, 4))
        p.stroke([v, ((v[0] + q[0]) / 2 + R(-4, 4), (v[1] + q[1]) / 2 + R(-4, 4)), q], lw * .8, INK if fill != INK else WHT, .1, .8, .1, n=30)


# --- the blow -------------------------------------------------------------------------------------------------------

def hit(f, v):
    """A card gives before the body does: on edge and bent like a bow · it tears across, the halves spring apart ·
    further, and turned over · bits of it · scraps."""
    p = Page(400, 370, 30 * v + f + 5, (170, 185))
    x, y = p.c
    m = -1 if v else 1
    s = 2 if v == 0 else 3
    if f == 0:
        card(p, (x + 8, y), 76, .12 * m, .26, .34, None, WHT, lw=8)
        flick(p, 2.98 * m, 40, 142, 14, INK, .05)
        flick(p, 2.6 * m, 62, 116, 10, COL, .05)
    elif f == 1:
        rp = _rip(p.rng.uniform, .04, -.22, 8, .09)
        card(p, (x + 6, y - 18 * m), 94, .42 * m, .96, -.16, s, lw=7.5, part=m, rip=rp, pip_r=.56)
        card(p, (x + 34, y + 28 * m), 94, .02 * m, .9, .2, s, lw=7.5, part=-m, rip=rp, pip_r=.56)
        ribbon(p, [(x - 46, y + 34 * m), (x - 80, y + 66 * m), (x - 66, y + 98 * m), (x - 32, y + 92 * m), (x - 42, y + 72 * m)], 10, COL, 4)
        flick(p, 2.98 * m, 70, 150, 13, INK, .06)
        flick(p, -.12 * m, 120, 184, 13, INK, 0)
    elif f == 2:
        rp = _rip(p.rng.uniform, .02, .2, 9, .1)
        card(p, (x - 12, y - 46 * m), 90, .95 * m, .94, -.26, s, lw=7.2, part=m, rip=rp, pip_r=.56)
        card(p, (x + 52, y + 40 * m), 90, -.5 * m, .84, .28, s, lw=7.2, part=-m, rip=rp, pip_r=.56)
        ribbon(p, curl((x - 70, y + 74 * m), 34, -1.2 * m, .95 * m, .4), 10, COL, 4)
        shred(p, (x + 104, y - 56 * m), 30, .7 * m, COL, 5)
        shred(p, (x - 92, y - 26 * m), 20, 2.4 * m, WHT, 5)
        flick(p, -.05 * m, 134, 192, 10, INK, 0)
    elif f == 3:
        rp = _rip(p.rng.uniform, .0, .1, 7, .12)
        card(p, (x - 22, y - 84 * m), 70, 1.9 * m, .62, .4, None, COL, lw=6.5, part=1, rip=rp)
        card(p, (x + 112, y + 58 * m), 70, .7 * m, .7, -.36, s, lw=6.5, part=-1, rip=rp, pip_r=.6)
        shred(p, (x + 116, y - 70 * m), 36, .3 * m, WHT, 5.4)
        shred(p, (x - 76, y + 66 * m), 30, 1.9 * m, COL, 5)
        ribbon(p, [(x + 6, y + 88 * m), (x + 30, y + 110 * m), (x + 2, y + 126 * m), (x + 20, y + 148 * m)], 9, COL, 3.8)
    else:
        shred(p, (x + 158, y + 92 * m), 36, 1.2 * m, WHT, 5.2)
        shred(p, (x + 134, y - 98 * m), 27, .4 * m, COL, 4.8)
        shred(p, (x - 36, y - 124 * m), 31, 2.2 * m, WHT, 5, sq=.42)
        ribbon(p, [(x - 92, y + 82 * m), (x - 76, y + 102 * m), (x - 98, y + 118 * m), (x - 82, y + 134 * m)], 8, COL, 3.6)
    return p


def suits(f, v):
    """What was on the card. Hand 0: the diamond, put there with four quick strokes that miss each other's ends, a few
    lines of plum in it: there · its sides fly off · the strokes alone. Hand 1: the card that holds somebody still hangs over him; three drawings
    of it that take turns."""
    p = Page(170, 176, 90 + 10 * v + f, (85, 88), 60)
    x, y = p.c
    if v == 0:
        g = [0, 9, 20][f]
        side = lambda a, b, dx, dy, w, c: p.stroke([(x + a[0] + dx * g, y + a[1] + dy * g), (x + (a[0] + b[0]) / 2 + dx * (g + 3), y + (a[1] + b[1]) / 2 + dy * (g + 3)), (x + b[0] + dx * g, y + b[1] + dy * g)], w, c, .1, [.35, .6, .8][f], .1)
        if f < 2:
            for i, (h, l) in enumerate(((-26, 15), (-8, 27), (10, 25), (28, 13))):
                p.stroke([(x - l + 3 * g * .4, y + h + l * .55), (x, y + h), (x + l + g * .6, y + h - l * .6)], [13, 9][f], COL, .2, [.3, .7][f], .12, .2 * f)
        side((3, -66), (-41, 5), -1, -.8, [12, 11, 8][f], INK)
        side((-46, -6), (4, 62), -1, .8, [10, 9, 7][f], INK)
        side((-5, 66), (43, -3), 1, .8, [13, 11, 8][f], INK)
        side((46, 8), (-3, -60), 1, -.8, [10, 9, 7][f], INK)
    else:
        card(p, (x + [0, 2, -1][f], y + [0, -3, 1][f]), 62, [-.12, .1, .0][f], [.98, .9, .94][f], [.1, -.06, .03][f], 3, lw=6, pip_r=.66, ear=[0, .3, .16][f])
    return p


def club(f, v):
    """The clover bursts: three rough lumps of black paper on a stalk, wadded together · thrown apart, each torn off
    its own way, white where it ripped · only the rags fly on · the last of them."""
    p = Page(460, 420, 130 + f, (230, 216), 190)
    x, y = p.c
    R = p.rng.uniform

    def lump(c, r, a, lw=7, k0=.3):
        """A wad with a good piece ripped off; the rip looks along a: long uneven rags of white, a round back."""
        ca, sa = math.cos(a), math.sin(a)
        at = lambda u, z: (c[0] + (u * ca - z * sa) * r, c[1] + (u * sa + z * ca) * r)
        back = [at(math.cos(b) * R(.95, 1.05), math.sin(b) * R(.95, 1.05)) for b in np.linspace(1.15, TAU - 1.15, 20)]
        z = np.linspace(-.92, .92, 7)
        o = [k0 + d * R(.8, 1.2) for d in (.02, .2, -.06, .3, .1, .26, .0)]
        rag = [at(u, w) for u, w in zip(o, z)]
        rag2 = [at(u + d, w * .9) for u, w, d in zip(o, z, (.02, .16, .3, .14, .26, .12, .02))]
        p._fat(back + rag2, lw * .7, INK)
        p.poly(back + rag2, WHT)
        p.poly(back + rag, INK)
    if f == 0:
        for c, r in (((x - 38, y + 14), 37), ((x + 3, y - 38), 40), ((x + 42, y + 12), 36)):
            p.blot(c, r, INK, .09)
        p.poly([(x - 14, y + 0), (x + 16, y + 0), (x + 16, y + 34), (x + 30, y + 80), (x + 6, y + 74), (x - 26, y + 84), (x - 12, y + 34)], INK)
        for a, r0, r1 in ((-2.45, 86, 140), (-.55, 88, 150), (.62, 96, 142), (2.5, 94, 136)):
            flick(p, a, r0, r1, 14, INK if r1 < 145 else COL)
    elif f in (1, 2):
        g = 1.0 if f == 1 else 1.44
        s = 1.0 if f == 1 else .84
        lump((x - 82 * g, y + 34 * g), 52 * s, -.5 + 1.1 * (f - 1))
        lump((x + 6 * g, y - 84 * g), 55 * s, 1.75 - 1.3 * (f - 1))
        lump((x + 92 * g, y + 22 * g), 48 * s, 3.5 + .9 * (f - 1))
        p.poly_ink([(x - 8, y + 44 * g), (x + 2, y + 36 * g), (x + 9, y + 45 * g), (x + 24, y + 66 * g), (x + 34, y + 102 * g), (x + 4, y + 92 * g), (x - 28, y + 106 * g), (x - 14, y + 68 * g)], INK, 4)
        for i, (a, r) in enumerate(((-2.35, 132), (-.62, 142), (.86, 136), (2.2, 130), (-1.2, 164))):
            shred(p, polar((x, y), a, r * (1 + .2 * (f - 1))), 27 - 3 * f, a + i, COL if i % 2 == 0 else WHT, 5)
    elif f == 3:
        for i, (a, r, k) in enumerate(((2.7, 158, 44), (-1.45, 160, 46), (.15, 164, 40))):
            shred(p, polar((x, y), a, r), k, a * 2 + i, INK, 5, 8, .7)
        for i, (a, r) in enumerate(((-2.4, 170), (-.7, 180), (.95, 168), (2.05, 162))):
            shred(p, polar((x, y), a, r), 21, a * 3, COL if i % 2 else WHT, 4.8)
    else:
        for i, (a, r, k) in enumerate(((2.85, 178, 24), (-1.3, 180, 23), (.3, 184, 21), (-2.6, 180, 16), (1.3, 172, 16))):
            shred(p, polar((x, y), a, r), k, a * 2 + i, INK if i < 2 else (COL if i % 2 else WHT), 4.4, 6, .5)
    return p


# --- his hand ----------------------------------------------------------------------------------------------------------

def sweep(f, v):
    """Behind a quick hand (a strip, tail first, drawn along +x): the card it holds, seen at every moment of the way,
    closer and closer together; its corners draw two lines · the last three of them · two hairs."""
    p = Page(330, 84, 210 + f)

    def slat(x, h, t, b, fill):
        card(p, (x, 42), h, .12, t, b, None, fill, lw=5)
    if f == 0:
        p.stroke([(14, 50), (110, 24), (220, 13), (312, 9)], 9, INK, .8, .1, .06)
        p.stroke([(40, 54), (140, 68), (230, 73), (308, 75)], 7, COL, .8, .1, .06)
        for x, h, t, b, c in ((118, 19, .14, .2, WHT), (176, 25, .2, .16, COL), (226, 29, .3, .14, WHT), (268, 31, .46, .1, WHT), (302, 32, .62, .06, WHT)):
            slat(x, h, t, b, c)
    elif f == 1:
        p.stroke([(120, 26), (210, 15), (312, 9)], 7, INK, .7, .12, .06)
        p.stroke([(150, 66), (230, 73), (304, 75)], 6, COL, .7, .12, .06)
        for x, h, t, b, c in ((214, 25, .14, .2, COL), (266, 29, .3, .14, WHT), (304, 30, .5, .08, WHT)):
            slat(x, h, t, b, c)
    else:
        p.stroke([(200, 22), (260, 15), (318, 13)], 7, INK, .6, .3, .1)
        p.stroke([(170, 66), (240, 70), (306, 69)], 6, COL, .5, .4, .1)
    return p


def spread(f, v):
    """The whole hand thrown open (a strip along +x; up is outward): a row of cards lies over each other the way they
    are spread on a table, no two alike · they slide apart and stand up · single ones are left."""
    p = Page(440, 136, 230 + f)
    R = p.rng.uniform
    if f == 0:
        n = 9
        for i in range(n):
            t = i / (n - 1)
            card(p, (48 + 330 * t, 72 + R(-3, 3) - 5 * math.sin(3.1 * t)), 40 + 7 * math.sin(3.1 * t), .1 + .5 * t + R(-.06, .06), .8, .1, None, WHT if i % 3 else COL, lw=6)
        card(p, (380, 68), 42, .64, .9, .08, 0, WHT, INK, 6, pip_r=.5)
    elif f == 1:
        for i, t in enumerate((.05, .2, .38, .5, .68, .86, .98)):
            card(p, (44 + 346 * t, 68 + R(-7, 7)), 42 + R(-3, 3), -.1 + .9 * t + R(-.22, .22), R(.55, .9), R(-.1, .25), [2, 3, None, 1, None, 3, 0][i],
                 COL if i in (2, 4) else WHT, INK if i in (3, 6) else COL, 5.8, pip_r=.5)
    else:
        for i, t in enumerate((.1, .42, .76, .96)):
            card(p, (44 + 346 * t, 68 + (-18 if i % 2 else 14)), 27, .6 + 1.4 * i, .4 + .12 * i, .3 - .2 * i, None, WHT if i % 2 else COL, lw=5)
    return p


def tail(f, v):
    """What a flying card draws behind it (a strip, tail first): a ribbon of air that is twisted once more every
    time, plum on one side and white on the other. Three drawings take turns."""
    p = Page(260, 46, 250 + f)
    o = [0, 2.1, 4.2][f]
    xs = np.linspace(8, 252, 90)
    A = (xs - 8) / 244
    e = 12 * A ** .7 * np.clip((1 - A) / .12, 0, 1) ** .5
    s = np.sin(xs * .042 + o)
    a, b = 23 + s * e, 23 - s * e
    k = [0] + [i for i in range(1, 90) if s[i] * s[i - 1] < 0] + [89]
    for i, j in zip(k, k[1:]):
        if xs[i] > 70 and j - i > 6:
            p.poly(np.vstack([np.c_[xs, a][i:j + 1], np.c_[xs, b][i:j + 1][::-1]]), COL if s[(i + j) // 2] > 0 else WHT)
    p.stroke(np.c_[xs, a][::4], 6.5, INK, .7, .06, .06)
    p.stroke(np.c_[xs, b][(8 + 5 * f)::4], 5, INK, .7, .06, .06)
    return p


# --- out of the hat ---------------------------------------------------------------------------------------------------------

def poof(f, v):
    """Something bursts out of the mouth of the hat (it goes along +x): a wad of paper, stuck in it · everything that
    was in it at once: crumpled sheets, a card, a ribbon wound round nothing · it comes apart · scraps."""
    p = Page(340, 340, 300 + 40 * v + f, (56, 170), 110)
    x, y = p.c
    m = -1 if v else 1
    if f == 0:
        tissue(p, (x - 4, y - 4 * m), -.42 * m, 92, .95, 3, COL)
        tissue(p, (x - 4, y + 4 * m), .34 * m, 84, 1.0, 4, WHT)
        helix(p, [(x + 6, y), (x + 70, y - 16 * m), (x + 132, y - 8 * m)], 12, 15, 2.2, .4, 4.6)
        flick(p, .95 * m, 88, 132, 11, INK, .1)
        flick(p, -1.05 * m, 96, 140, 10, INK, .1)
    elif f == 1:
        helix(p, [(x + 14, y - 10 * m), (x + 60, y - 62 * m), (x + 118, y - 112 * m)], 17, 22, 2.4, .4, 5)
        card(p, (x + 92, y + 74 * m), 50, .9 * m, .86, .2, 0 if v else 1, WHT, INK, 6, pip_r=.56)
        tissue(p, (x + 30, y + 2 * m), .1 * m, 128, .8, 5, WHT)
        tissue(p, (x + 12, y + 14 * m), .72 * m, 62, .9, 3, COL)
        crumple(p, (x + 176, y - 66 * m), 40, 1.4 * m, WHT, COL, 6, 9)
        flick(p, .16 * m, 214, 258, 11, INK, 0)
        shred(p, (x + 196, y + 76 * m), 21, .4 * m, COL, 4.8)
    elif f == 2:
        crumple(p, (x + 190, y - 34 * m), 48, 1.2 * m, WHT, COL, 6, 9, .7)
        card(p, (x + 132, y + 98 * m), 40, 2.1 * m, .5, .34, None, COL, lw=5.6)
        helix(p, [(x + 62, y - 82 * m), (x + 104, y - 120 * m), (x + 156, y - 128 * m)], 13, 19, 1.8, 1.4, 4.6)
        shred(p, (x + 70, y + 40 * m), 25, 1.6 * m, WHT, 5)
        shred(p, (x + 222, y + 44 * m), 24, .4 * m, COL, 5)
    else:
        shred(p, (x + 232, y - 56 * m), 33, .9 * m, WHT, 5.2, 7, .55)
        shred(p, (x + 126, y - 132 * m), 26, 2.6 * m, COL, 5, 6, .5)
        shred(p, (x + 152, y + 122 * m), 30, .2 * m, WHT, 5, 6, .5)
        shred(p, (x + 236, y + 62 * m), 18, 1.4, COL, 4.4)
    return p


def curls(f, v):
    """A party streamer that shoots along +x (a strip, its tail first), wound like a spring, its two sides plum and
    white. The hands are three different ones: wide lazy turns · tight ones, still half a roll · one that has shaken
    itself loose at the tail. Every frame it has turned on."""
    p = Page(300, 80, 340 + 20 * v + f)
    o = -f * 1.15
    if v == 0:
        helix(p, [(10, 40), (150, 44), (284, 38)], 25, 27, 3.2, o, 4.6, grow=.7)
    elif v == 1:
        helix(p, [(16, 38), (150, 36), (280, 42)], 21, 19, 5.6, o, 4.4, WHT, INK, .75)
    else:
        helix(p, [(8, 30), (80, 50), (150, 38), (282, 42)], 24, 22, 2.6, o, 4.6, COL, WHT, .4, .42)
    return p


def bits(f, v):
    """What is left in the air: a card seen from behind · half a card · a scrap · a roll of ribbon · a corner · a card
    on edge. They turn, so every one is another drawing."""
    p = Page(116, 116, 400 + f, None, 36)
    c = p.c
    if f == 0:
        card(p, c, 32, .5, .8, .14, None, COL, lw=5)
    elif f == 1:
        card(p, (c[0], c[1] + 6), 34, -.6, .9, -.2, 3, lw=5, part=1, rip=_rip(p.rng.uniform, .2, .3, 6, .12), pip_r=.5)
    elif f == 2:
        shred(p, c, 36, .5, WHT, 5, 8, .75)
    elif f == 3:
        helix(p, [(c[0] - 36, c[1] + 10), c, (c[0] + 36, c[1] - 12)], 14, 18, 1.9, .5, 4.4, grow=.4)
    elif f == 4:
        shred(p, c, 32, 2.2, COL, 5, 7, .6)
    else:
        card(p, c, 34, -.9, .3, .3, None, WHT, lw=5)
    return p


def feather(f, v):
    """A bird was here (it came along +x): two feathers burst off · they part and turn over · one sinks."""
    p = Page(280, 260, 440 + 20 * v + f, (124, 130), 80)
    x, y = p.c
    m = -1 if v else 1

    def quill(c, ln, a, bend, lw=5, tip=INK):
        """A feather, no leaf: long and slim, its sides split open in three places down to the quill, down at its
        root, the tip of it dipped in ink."""
        ca, sa = math.cos(a), math.sin(a)
        mid = lambda u: bend * ln * math.sin(u * math.pi)
        at = lambda u, z: (c[0] + (u - .5) * ln * ca - (z * ln + mid(u)) * sa, c[1] + (u - .5) * ln * sa + (z * ln + mid(u)) * ca)
        A = [(.14, -.02), (.12, -.07), (.2, -.05), (.2, -.11), (.3, -.08), (.42, -.14), (.4, -.05), (.5, -.13), (.7, -.13), (.68, -.05), (.76, -.11), (.92, -.07), (1.03, .01)]
        B = [(.9, .08), (.74, .11), (.6, .115), (.59, .03), (.52, .11), (.34, .1), (.3, .03), (.26, .09), (.17, .06), (.18, .03)]
        q = [at(*z) for z in A + B]
        p._fat(q, lw * .8, INK)
        p._fat([(X + lw * .3, Y + lw * .42) for X, Y in q], lw * .8, INK)
        p.poly(q, WHT)
        p.poly([at(*z) for z in ((.8, -.1), (.92, -.07), (1.03, .01), (.9, .08), (.8, .09), (.84, 0))], tip)
        p.stroke([at(-.1, .02), at(.4, 0), at(.84, 0)], lw * .8, INK, .1, .5, .06, n=40)
    if f == 0:
        quill((x + 10, y - 16 * m), 132, -.55 * m, .1, tip=COL)
        quill((x + 4, y + 26 * m), 96, .6 * m, -.1)
        flick(p, 3.05 * m, 34, 112, 12, INK)
    elif f == 1:
        quill((x + 22, y - 46 * m), 130, -1.1 * m, .14, tip=COL)
        quill((x + 42, y + 48 * m), 98, 1.0 * m, -.14)
        flick(p, 3.0 * m, 62, 112, 9, INK)
    elif f == 2:
        quill((x + 38, y - 64 * m), 112, -2.2 * m, .2, 4.8, COL)
        quill((x + 78, y + 58 * m), 84, 2.3 * m, -.2, 4.6)
    else:
        quill((x + 48, y - 52 * m), 88, -2.9 * m, .22, 4.6, COL)
    return p


# --- under the rabbit ---------------------------------------------------------------------------------------------------------

def thump(f, v):
    """Something enormous comes down on a card as big as a room: hasty hatching where it will land · the card slaps
    flat, its corners fly up · it is torn in four from the middle · the pieces slide apart, one turns over · rags.
    (Seen from in front: it lies down of itself, no squash.)"""
    p = Page(580, 370, 480 + f, (290, 190), 200)
    x, y = p.c
    R = p.rng.uniform
    if f == 0:
        for i in range(9):
            t = i / 8 * 2 - 1
            w = 122 * math.sqrt(max(0.05, 1 - t * t * .9))
            o = 50 * t
            p.stroke([(x - w * R(.8, 1.05), y + o + 9), (x + R(-9, 9), y + o - 2), (x + w * R(.8, 1.05), y + o - 12)], 10, INK if i % 3 else COL, .3, .4, .1)
        return p
    turn = -.13

    def on(X, Y, dx=0.0, dy=0.0, lift=0.0, spin=0.0):
        """A spot of the card (X, Y in -1 .. 1) on the floor: turned a little, laid down, its outer parts lifted."""
        a = turn + spin
        X, Y = X * 188, Y * 134
        X, Y = X * math.cos(a) - Y * math.sin(a) + dx, X * math.sin(a) + Y * math.cos(a) + dy
        far = (X / 188) ** 2 * (Y / 134) ** 2
        return (x + X * (1 + Y * .0011), y + Y * .6 - lift * min(1.4, far * 1.6))
    k = .1
    corner = lambda sx, sy: [(sx, sy * (1 - k * 1.5)), (sx * (1 - k * .3), sy * (1 - k * .5)), (sx * (1 - k), sy)]
    if f == 1:
        P = []
        for sx, sy in ((1, -1), (1, 1), (-1, 1), (-1, -1)):
            c = corner(sx, sy)
            P += c[::-1] if sx * sy < 0 else c
        q = []
        for A, B in zip(P, P[1:] + P[:1]):
            for t in np.linspace(0, 1, 6, endpoint=False):
                q.append(on(A[0] + (B[0] - A[0]) * t, A[1] + (B[1] - A[1]) * t, lift=30))
        p._fat(q, 7, INK)
        p._fat([(X + 2, Y + 5) for X, Y in q], 7, INK)
        p.poly(q, WHT)
        for sx, sy in ((-1, -1), (1, 1)):                             # the small suit in two of its corners
            d = _suit(2) * .15
            p.poly([on(sx * .78 + z[0] * .72, sy * .66 + z[1] * 1.1, lift=30) for z in d], COL)
        for a, r0, r1 in ((.35, 60, 150), (2.6, 66, 140), (-2.2, 60, 128), (-.8, 62, 138)):
            p.stroke([(x + math.cos(a) * r0, y + math.sin(a) * r0 * .6), (x + math.cos(a + .08) * (r0 + r1) / 2, y + math.sin(a + .08) * (r0 + r1) * .3), (x + math.cos(a) * r1, y + math.sin(a) * r1 * .6)], 7, INK, .1, .8, .1)
        for a in (-2.75, -.35, .3, 2.85):
            r = 214
            p.stroke([(x + math.cos(a) * r, y + math.sin(a) * r * .62), (x + math.cos(a) * (r + 26), y + math.sin(a) * (r + 26) * .62)], 12, INK, .3, .7, .1, n=30)
        return p
    if f in (2, 3):
        g = 13 if f == 2 else 40
        lift = 34 if f == 2 else 14
        rx = [(-.02 + .1 * R(-1, 1), t) for t in np.linspace(-1, 1, 9)]
        ry = [(t, .04 + .12 * R(-1, 1)) for t in np.linspace(-1, 1, 11)]
        m = (rx[4][0], ry[5][1])
        for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
            A = [m] + [q for q in (rx[5:] if sy > 0 else rx[3::-1])]
            B = [q for q in (ry[6:] if sx > 0 else ry[4::-1])]
            c = corner(sx, sy)
            P = A[:-1] + [(A[-1][0], sy)] + c[::-1] + [(sx, B[-1][1])] + B[:-1][::-1]
            sp = 0 if f == 2 else .16 * sx * sy + .1 * R(-1, 1)
            q = [on(X, Y, sx * g * 1.25, sy * g, lift * (1.2 if sy < 0 else .8), sp) for X, Y in P]
            p._fat(q, 5.6, INK)
            p._fat([(X + 2, Y + 4) for X, Y in q], 5.6, INK)
            p.poly(q, COL if f == 3 and sx > 0 > sy else WHT)
            if sx * sy > 0:
                d = _suit(2) * .15
                p.poly([on(sx * .78 + z[0] * .72, sy * .66 + z[1] * 1.1, sx * g * 1.25, sy * g, lift, sp) for z in d], COL)
        for a, r in ((-1.75, 150), (.02, 238), (1.4, 178), (3.2, 236)):
            shred(p, (x + math.cos(a) * r, y + math.sin(a) * r * .62 - 14), 19, a * 2, WHT if a > 0 else COL, 5)
    else:
        for i, (a, r) in enumerate(((-2.6, 214), (-1.3, 196), (-.3, 220), (.55, 206), (1.8, 190), (2.75, 216))):
            shred(p, (x + math.cos(a) * r, y + math.sin(a) * r * .62), 34 if i % 2 else 24, a * 2, COL if i % 3 == 0 else WHT, 5, 7, .5)
    return p


# --- his feet, and what misses him ------------------------------------------------------------------------------------------------

def start(f, v):
    """Off on the tips of his toes: a scrap that lay there is flicked up behind him · it turns over · it is gone."""
    p = Page(120, 90, 560 + 10 * v + f, (84, 66), 27)
    x, y = p.c
    if f == 0:
        p.stroke([(x - 44, y + 9), (x - 22, y + 6), (x - 4, y + 8)], 5, INK, .8, .2, .1)
        shred(p, (x - 24, y - 12), 13, -.7, WHT if v else COL, 3.8)
    elif f == 1:
        p.stroke([(x - 62, y + 8), (x - 48, y + 6), (x - 34, y + 7)], 6, INK, .7, .3, .1)
        shred(p, (x - 44, y - 34), 11, .9, COL if v else WHT, 3.8, 5, .4)
    else:
        shred(p, (x - 62, y - 42), 7, 2.0, WHT, 3.2)
    return p


def stop(f, v):
    """He lands on his toes and lets himself slide: two fine lines, and a card slips out ahead of him · it stands on
    its corner · it falls."""
    p = Page(170, 104, 590 + f, (64, 76), 27)
    x, y = p.c
    if f == 0:
        p.stroke([(x - 48, y + 5), (x - 10, y + 2), (x + 26, y + 6)], 8, INK, .7, .2, .08)
        card(p, (x + 44, y - 8), 17, 1.3, .5, .2, None, WHT, lw=4)
    elif f == 1:
        p.stroke([(x - 20, y + 7), (x + 6, y + 5), (x + 26, y + 7)], 5, INK, .7, .3, .1)
        card(p, (x + 62, y - 26), 19, .5, .8, .1, 2, WHT, lw=4)
    else:
        card(p, (x + 80, y - 6), 15, 1.9, .4, .3, None, COL, lw=3.6)
    return p


def miss(f, v):
    """Something went right through the place where he stood (along +x), and all it has is a card: pierced · cut in
    two · the halves flutter down."""
    p = Page(210, 180, 620 + f, (92, 90), 44)
    x, y = p.c
    if f == 0:
        card(p, (x + 4, y), 46, .2, .8, -.2, 3, lw=6)
        p.stroke([(x - 66, y + 8), (x + 10, y), (x + 84, y - 6)], 9, INK, .7, .3, .08)
    elif f == 1:
        rp = _rip(p.rng.uniform, 0, .1, 7, .08)
        card(p, (x + 4, y - 14), 46, -.25, .85, .15, 3, lw=5.6, part=1, rip=rp)
        card(p, (x + 22, y + 16), 46, .5, .8, .2, 3, lw=5.6, part=-1, rip=rp)
        p.stroke([(x + 44, y - 4), (x + 74, y - 8), (x + 104, y - 14)], 7, INK, .5, .5, .1)
    else:
        shred(p, (x + 2, y - 46), 19, -.8, WHT, 4.8)
        shred(p, (x + 56, y + 44), 20, .7, COL, 4.8)
    return p


def kept(k, fn):
    def g(f, v):
        p = fn(f, v)
        d = p.done
        p.c = (p.c[0] * k, p.c[1] * k)
        p.r *= k
        p.done = lambda q=1.0: d(k * q)
        return p
    return g


BOOK = {
    "hit": (kept(.7, hit), 5, 2, False),
    "suits": (kept(.8, suits), 3, 2, False),
    "club": (kept(.52, club), 5, 1, False),
    "sweep": (kept(.8, sweep), 3, 1, True),
    "spread": (kept(.8, spread), 3, 1, True),
    "tail": (tail, 3, 1, True),
    "poof": (kept(.66, poof), 4, 2, False),
    "curls": (kept(.86, curls), 3, 3, True),
    "bits": (bits, 6, 1, False),
    "feather": (kept(.74, feather), 4, 1, False),
    "thump": (kept(.5, thump), 5, 1, False),
    "start": (kept(.85, start), 3, 2, False),
    "stop": (kept(.85, stop), 3, 1, False),
    "miss": (kept(.8, miss), 3, 1, False),
}
