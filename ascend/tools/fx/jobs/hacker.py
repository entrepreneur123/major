"""해커: a laptop taken apart. Keys jump off it and tumble (every drawing a hard step further, nothing glides), and the
windows he opens are paper: they are ripped, and the corners fly."""
from brush import *

TINT = (0, 144, 107)


def _round(q, k=.12):
    """The corners of a polygon cut, once: a knife, not a compass."""
    q = [np.array(a, float) for a in q]
    o = []
    for i in range(len(q)):
        a, b = q[i], q[(i + 1) % len(q)]
        o += [a + (b - a) * k, b - (b - a) * k]
    return o


def _hull(pts):
    P = sorted(map(tuple, pts))

    def half(s):
        h = []
        for a in s:
            while len(h) > 1 and (h[-1][0] - h[-2][0]) * (a[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (a[0] - h[-2][0]) <= 0:
                h.pop()
            h.append(a)
        return h
    return half(P)[:-1] + half(P[::-1])[:-1]


def key(p, c, s, ang, face=1.0, lay=0.0, top=WHT, side=COL, lw=6.0, dish=True):
    """A key off the board: a square cap on a wider foot, no two sides of it alike. s = half its width; face = how much
    of its top is turned to us (1 = all of it, .3 = nearly on its edge), lay = the way it is tipped over; ang = how far
    it has turned."""
    R = p.rng.uniform
    c = np.array(c, float)
    q = [(-1 + R(-.12, .12), -.9 + R(-.12, .12)), (1 + R(-.12, .12), -.96 + R(-.12, .12)), (1.05 + R(-.12, .12), .9 + R(-.12, .12)), (-.98 + R(-.12, .12), .96 + R(-.12, .12))]
    d = np.array([math.cos(lay), math.sin(lay)])
    n = np.array([-d[1], d[0]])
    ca, sa = math.cos(ang), math.sin(ang)

    def put(x, y, k):
        v = np.array([x * ca - y * sa, x * sa + y * ca]) * s * k
        return d * (v @ d) * face + n * (v @ n)
    deep = d * s * (.2 + .5 * math.sqrt(max(0.0, 1 - face * face)))
    up = _round([c + put(x, y, .86) - deep for x, y in q])
    dn = _round([c + put(x, y, 1.12) + deep * .6 for x, y in q])
    H = _hull(up + dn)
    p._fat(H, lw, INK)
    p._fat([(x + lw * .3, y + lw * .42) for x, y in H], lw, INK)
    p.poly(H, side)
    p._fat(up, lw * .5, INK)
    p.poly(up, top)
    if dish and s > 20:
        # the dent a finger has worn in it: an L along two sides
        m = c - deep
        a = [m + put(x, y, .86) for x, y in ((.56, -.5), (.6, .1), (.5, .56), (-.1, .6))]
        p.stroke(a, lw * .8, INK, .5, .6, n=36)


def scrap(p, c, w, h, ang, flip=1, lw=6.0, bar=.34, x=False, body=WHT, strip=COL, teeth=4):
    """The corner of a window torn off: two straight edges, the strip along the upper one, and the rip across, which
    bellies out like torn paper."""
    R = p.rng.uniform
    ca, sa = math.cos(ang), math.sin(ang)

    def at(u, v):
        X, Y = (u - .4) * w * flip, (v - .4) * h
        return (c[0] + X * ca - Y * sa, c[1] + X * sa + Y * ca)
    rip = []
    n = teeth * 2
    for i in range(1, n):
        t = i / n + R(-.035, .035)
        o = .17 * math.sin(math.pi * t) + (.13 if i % 2 else -.1) * R(.35, 1.5)
        rip.append((1 - t + o * .8, bar * .8 + (1 - bar * .8) * t + o * .7))
    P = [(.05, .0), (1.0, -.02), (1.03, bar * .5)] + rip + [(.04, 1.0), (0, .06)]
    q = [at(*a) for a in P]
    p._fat(q, lw, INK)
    p._fat([(a + lw * .3, b + lw * .42) for a, b in q], lw, INK)
    p.poly(q, body)
    e = 1.0
    p.poly([at(.05, 0), at(1.0, -.02), at(1.03, bar * .5), at(e - .06, bar), at(0, bar)], strip)
    p.stroke([at(0, bar), at(.5, bar + .03), at(e - .05, bar)], lw * 1.0, INK, .05, .1, .08, n=30)
    if x:
        r = bar * .27
        m = (.30, bar * .5)
        k = w / h
        p.stroke([at(m[0] - r / k, m[1] - r), at(m[0] + r / k, m[1] + r)], lw * .9, WHT, .1, .1, n=20)
        p.stroke([at(m[0] - r / k, m[1] + r), at(m[0] + r / k, m[1] - r)], lw * .9, WHT, .1, .1, n=20)


def small(p, q):
    """Kept at q of its size: a drawing that is never seen large needs no more."""
    d = p.done
    p.c = (p.c[0] * q, p.c[1] * q)
    p.r *= q
    p.done = lambda k=1.0: d(k * q)
    return p


# --- the click ------------------------------------------------------------------------------------------------

def hit(f, v):
    """A key is hit so hard that it comes off, and the window behind it rips: pressed flat · off · turned over · a step
    further, all of it · bits."""
    p = Page(370, 350, 40 * v + f, (150, 175))
    x, y = p.c
    m = -1 if v else 1
    if f == 0:
        p.stroke([(x - 40, y - 60 * m), (x - 30, y), (x - 44, y + 58 * m)], 30, INK, .3, .5, .08)
        key(p, (x + 2, y), 44, .16 * m, .5, 0.0, WHT, COL, 8, False)
        for a, l in ((-.5, 92), (.08, 108), (.62, 88)):
            p.dash(a * m, 66, l, 17, INK, head=.1, tail=.9)
    elif f in (1, 2):
        g = f - 1
        scrap(p, (x - 34 - 8 * g, y - (44 + 8 * g) * m), 128, 92 * m, -.22 * m - .16 * g * m, 1, 7.5, x=True)
        scrap(p, (x - 2 - 10 * g, y + (62 + 10 * g) * m), 92, 74 * m, 2.5 * m + .3 * g, 1, 7, strip=INK)
        for a, r0, r1, w in ((-.78, 84, 128, 18), (.52, 78, 128, 20), (2.9, 74, 116, 16)):
            p.dash(a * m, r0 + 14 * g, r1 + 12 * g, w, INK, head=.1, tail=.85, dry=.3 * g)
        key(p, (x + 38 + 22 * g, y - (2 + 12 * g) * m), 46, (.3 + .95 * g) * m, .92 - .5 * g, .7 * m + .6 * g, WHT, COL, 8)
        key(p, (x + 92 + 26 * g, y + (50 + 6 * g) * m), 20, (.9 + 1.1 * g) * m, .7, 2.0 - g, COL, INK, 6, False)
        if g:
            key(p, (x + 84, y - 92 * m), 17, .5 * m, .55, .2, WHT, INK, 5.5, False)
    elif f == 3:
        key(p, (x + 116, y - 38 * m), 35, 2.3 * m, .45, 1.5 * m, WHT, COL, 7)
        key(p, (x + 128, y + 62 * m), 17, .3 * m, .8, .4, COL, INK, 5.5, False)
        key(p, (x + 74, y - 116 * m), 14, .3 * m, .7, .4, WHT, INK, 5, False)
        scrap(p, (x - 66, y - 88 * m), 74, 56 * m, -.8 * m, 1, 6.5)
        scrap(p, (x - 44, y + 100 * m), 60, 46 * m, 2.0 * m, 1, 6, strip=INK)
        p.dash(.12 * m, 84, 126, 13, INK, head=.2, tail=.85, dry=.6)
        p.dash(2.75 * m, 78, 116, 11, INK, head=.2, tail=.85, dry=.6)
    else:
        key(p, (x + 158, y - 58 * m), 17, .9 * m, .8, .4, WHT, COL, 5.5, False)
        key(p, (x + 134, y + 84 * m), 9, .4 * m, 1, 0, INK, INK, 3, False)
        scrap(p, (x - 92, y - 112 * m), 38, 30 * m, -1.5 * m, 1, 5, .4)
        scrap(p, (x - 62, y + 122 * m), 28, 24 * m, 2.6 * m, 1, 4.5, .4, body=INK)
        p.dash(-.25 * m, 122, 146, 9, INK, tail=.9)
    return p



# --- his own hand on the board --------------------------------------------------------------------------------

def press(f, v):
    """A key is struck and its neighbours jump off the board (drawn upwards = +x): the slap · up they go, none as high
    as the other · turned over · one is left."""
    p = Page(236, 204, 200 + 100 * v + f, (48, 102), 70)
    x, y = p.c
    m = -1 if v else 1
    if f == 0:
        p.stroke([(x - 6, y - 46 * m), (x + 8, y - 4), (x - 8, y + 42 * m)], 17, INK, .4, .4, .1)
        p.dash(-.62 * m, 22, 62, 15, INK, head=.1, tail=.9)
        p.dash(.34 * m, 24, 78, 17, COL, head=.1, tail=.9)
    elif f == 1:
        key(p, (x + 62, y - 14 * m), 23, .3 * m, .62, .5 * m, WHT, COL, 5.5)
        key(p, (x + 40, y + 34 * m), 15, 1.2 * m, .8, -.4, COL, INK, 5, False)
        key(p, (x + 28, y - 48 * m), 11, .2 * m, .7, .9, WHT, INK, 4.5, False)
        p.dash(.02, 12, 34, 9, INK, tail=.8)
        p.dash(.72 * m, 14, 32, 8, INK, tail=.8)
    elif f == 2:
        key(p, (x + 104, y - 26 * m), 21, 1.6 * m, .5, 1.6 * m, WHT, COL, 5.5, False)
        key(p, (x + 72, y + 52 * m), 14, .2 * m, .6, .8, COL, INK, 5, False)
        key(p, (x + 44, y - 66 * m), 9, .9 * m, 1, 0, WHT, INK, 4, False)
        p.dash(-.2 * m, 58, 78, 7, INK, tail=.8, dry=.5)
    else:
        key(p, (x + 126, y - 40 * m), 12, .5 * m, .8, .3, WHT, COL, 4.5, False)
        key(p, (x + 88, y + 64 * m), 7, .5 * m, 1, 0, INK, INK, 2, False)
    return p


# --- the pointer ---------------------------------------------------------------------------------------------------

def _pointer(p, tip, k, a=0.0, fill=WHT, lw=6.5, dent=0.0):
    """The mouse pointer, cut out of paper with a knife: no two sides of it agree. Its tip at `tip`, looking along a."""
    R = p.rng.uniform
    q = [(0, 0), (-76, -33), (-63, -9), (-104, -13), (-103, 12), (-60, 10), (-70, 37)]
    ca, sa = math.cos(a), math.sin(a)
    P = []
    for x, y in q:
        x, y = (x + R(-3, 3)) * k, (y + R(-3, 3)) * k
        x -= dent * k * (1 if abs(y) < 14 * k else 0)
        P.append((tip[0] + x * ca - y * sa, tip[1] + x * sa + y * ca))
    P = _round(P, .1)
    p._fat(P, lw, INK)
    p._fat([(x + lw * .3, y + lw * .42) for x, y in P], lw, INK)
    p.poly(P, fill)
    return P


def arrow(f, v):
    """The pointer on its way: three drawings that take turns; the last thing it was torn from hangs on behind it."""
    p = Page(190, 124, 420 + 100 * v + f, (166, 62), 60)
    x, y = p.c
    k = [1.0, 1.04, .97][f]
    a = [.02, -.05, .05][f]
    n = [(-116, -14, .62), (-124, 9, -.4), (-112, 17, 1.4)][f]
    _pointer(p, (x, y), k, a, WHT)
    p.stroke([(x - 66 * k, y - 6 + 4 * f), (x - 44, y - 2 + 2 * f), (x - 24, y)], 9, COL, .5, .5, .1, n=30)
    key(p, (x + n[0], y + n[1]), 12, n[2], .8, n[2], COL, INK, 4.4, False)
    return p


def bit(f, v):
    """What falls off it on the way: a key · a corner · the back of a key · a shred. Never the same one twice."""
    p = Page(100, 100, 460 + f, None, 30)
    c = p.c
    if f == 0:
        key(p, c, 24, .35, .75, .6, WHT, COL, 5.5, False)
    elif f == 1:
        scrap(p, c, 58, 46, -.5, 1, 5.5)
    elif f == 2:
        key(p, c, 20, 1.1, .45, -.9, COL, INK, 5, False)
    else:
        scrap(p, c, 40, 34, 2.2, 1, 5, .4, strip=INK)
    return p


def click(f, v):
    """It clicks (it came along +x): pressed flat, the spot gives way round it · off it again, two short knocks · it
    has a dog-ear and is as good as gone. (The keys and the torn window are the blow itself: see hit.)"""
    p = Page(240, 190, 480 + 100 * v + f, (150, 95), 70)
    x, y = p.c
    m = -1 if v else 1
    if f == 0:
        _pointer(p, (x + 12, y), .8, .06 * m, WHT, 6.5, 12)
        for a0, a1, w, r in ((-66, -14, 16, 48), (18, 50, 12, 52)):
            p.stroke(ring_pts((x - 14, y), r, a0 * m, a1 * m), w, INK, .3, .5, .1)
    elif f == 1:
        _pointer(p, (x + 2, y), 1.08, -.04 * m, WHT, 6.5)
        for a, r0, r1, w in ((-.72, 34, 70, 15), (.5, 36, 58, 12)):
            p.dash(a * m, r0, r1, w, INK if a < 0 else COL, tail=.85)
    else:
        _pointer(p, (x - 18, y + 3 * m), .84, .2 * m, WHT, 6)
        p.dash(-.62 * m, 58, 76, 8, INK, tail=.85)
    return p


# --- windows ---------------------------------------------------------------------------------------------------------

def _sheet(p, c, hw, hh, m, bar=30, lw=8, bite=0.0, ang=0.0, x=True, foot=9):
    """A whole window, badly cut: crooked sides, the foot of it ripped off. `bite` = how much of it is gone."""
    R = p.rng.uniform
    ca, sa = math.cos(ang), math.sin(ang)

    def at(u, w):
        X, Y = u * hw * m, w * hh
        return (c[0] + X * ca - Y * sa, c[1] + X * sa + Y * ca)
    top = [(-1 + R(-.02, .02), -.96), (-.4, -1.02 + R(-.02, .02)), (.3, -.97 + R(-.02, .02)), (1.0, -1.0)]
    rip = []
    for i in range(foot + 1):
        t = i / foot
        u = 1 - 2 * t
        rip.append((u + R(-.05, .05), .9 - bite * (1 - abs(u + .25)) + (.1 if i % 2 else -.1) * R(.5, 1.5)))
    P = top + [(1.03 + R(-.02, .02), -.1)] + rip + [(-1.03, .1)]
    q = [at(*a) for a in P]
    p._fat(q, lw, INK)
    p._fat([(a + lw * .3, b + lw * .42) for a, b in q], lw, INK)
    p.poly(q, WHT)
    b = bar / hh
    p.poly([at(*a) for a in top] + [at(1.01, -1 + b * 1.05), at(.2, -1 + b * .92), at(-1.0, -1 + b * 1.1)], COL)
    p.stroke([at(1.01, -1 + b * 1.05), at(.2, -1 + b * .92), at(-1.0, -1 + b * 1.1)], lw * .9, INK, .1, .1, .06)
    if x:
        k = b * .26
        o = (.86, -1 + b * .5)
        w = k * hh / hw
        p.stroke([at(o[0] - w, o[1] - k), at(o[0] + w, o[1] + k)], lw * .8, WHT, .1, .1, n=20)
        p.stroke([at(o[0] - w, o[1] + k), at(o[0] + w, o[1] - k)], lw * .8, WHT, .1, .1, n=20)
    return at


def win(f, v):
    """A window is thrown open under them: a crumpled strip · wide open, its foot ripped off · again · it comes apart ·
    the corners of it."""
    p = Page(500, 356, 600 + 100 * v + f, (250, 172), 230)
    x, y = p.c
    m = -1 if v else 1
    if f == 0:
        _sheet(p, (x - 14 * m, y - 34), 150, 62, m, 34, 9, .1, -.06 * m, foot=6)
        for a in (-.4, .3, 2.7, 3.5):
            p.dash(a, 178 if abs(a) < 1 else 184, 222, 17, INK, head=.2, tail=.85)
    elif f == 1:
        _sheet(p, (x, y - 2), 207, 138, m, 36, 9.5, .22, .02 * m)
    elif f == 2:
        _sheet(p, (x + 3, y), 212, 142, m, 36, 9, .62, -.025 * m, foot=11)
        p.stroke([(x + 20 * m, y - 100), (x - 4 * m, y - 62), (x + 14 * m, y - 34)], 8, INK, .1, .7, .1)
        scrap(p, (x + 34 * m, y + 76), 74, 54, .7, m, 7, .3, strip=WHT)
    elif f == 3:
        scrap(p, (x - 128 * m, y - 70), 176, 124, -.12 * m, m, 8.5, .3)
        scrap(p, (x + 142 * m, y - 78), 142, 108, .14 * m, -m, 8.5, .33, x=True)
        scrap(p, (x + 128 * m, y + 90), 96, 76, 2.95 * m, m, 7.5, .3, strip=WHT)
        scrap(p, (x - 136 * m, y + 96), 84, 62, 3.4 * m, -m, 7, .3, strip=INK)
        key(p, (x + 6 * m, y + 34), 18, .5, .7, .9, COL, INK, 5.5, False)
    else:
        scrap(p, (x - 172 * m, y - 104), 78, 56, -.42 * m, m, 7, .32)
        scrap(p, (x + 186 * m, y - 112), 60, 48, .5 * m, -m, 6.5, .34)
        scrap(p, (x + 176 * m, y + 116), 44, 36, 2.6 * m, m, 6, .3, body=INK)
        key(p, (x + 14 * m, y + 62), 11, 1.2, .7, .3, WHT, INK, 4.5, False)
    return p


def corner(f, v):
    """One corner of a window that is held round somebody, always drawn with its point up and left. The four are four
    different pieces: the bar with its long tear · the bar with the little box to shut it · the lower edge, long · the
    lower edge with the grip one pulls it wider by, tall. None lies still: three drawings take turns."""
    p = Page(166, 172, 720 + 100 * v + f, (40, 42), 90)
    x, y = p.c
    R = p.rng.uniform
    a = [.0, .05, -.045][f]
    k = [1.0, .93, 1.05][f]
    ca, sa = math.cos(a), math.sin(a)

    def at(u, z):
        return (x + u * ca - z * sa, y + u * sa + z * ca)

    def piece(q, lw):
        q = [at(*b) for b in q]
        p._fat(q, lw, INK)
        p._fat([(b + 2.2, c + 3.2) for b, c in q], lw, INK)
        p.poly(q, WHT)
    if v == 0:
        L, H = 92 * k, 78 / k
        piece([(4, 0), (L, R(-3, 3)), (L + 5, 14), (L - 13, 22), (L - 9, 37), (L - 40, 31), (38, 40), (33, 58), (18, 50), (13, H), (-1, H - 9), (0, 6)], 7.5)
        p.poly([at(4, 0), at(L, 0), at(L + 4, 13), at(L - 12, 22), at(2, 26), at(0, 6)], COL)
        p.stroke([at(1, 27), at(L * .5, 25), at(L - 12, 23)], 7, INK, .1, .1, .08)
    elif v == 1:
        L, H = 72 * k, 72 / k                                    # short: it hangs beside a face
        piece([(4, 0), (L - 6, R(-3, 3)), (L, 17), (L - 9, 27), (L - 24, 28), (L - 30, 41), (26, 36), (22, 54), (13, H - 9), (5, H), (-2, H - 12), (0, 6)], 7.5)
        p.poly([at(4, 0), at(L - 6, 0), at(L - 1, 16), at(L - 9, 26), at(2, 27), at(0, 6)], COL)
        p.stroke([at(1, 28), at(L * .5, 27), at(L - 12, 26)], 7, INK, .1, .1, .08)
        p.poly_ink([at(12, 7), at(26, 6), at(27, 19), at(12, 20)], WHT, 4)
    elif v == 2:
        L, H = 90 * k, 58 / k                                    # a torn-off sheet with its edge, not a bracket
        piece([(3, 0), (L, R(-2, 2)), (L + 3, 11), (L - 15, 17), (L - 13, 27), (L - 36, 26), (L - 43, 43), (30, 38), (22, H), (9, H - 8), (-1, H + 3), (0, 5)], 7)
        p.poly([at(3, 0), at(L, 0), at(L + 1, 10), at(12, 11), at(11, H - 8), at(-1, H), at(0, 5)], COL)
        p.stroke([at(12, H - 9), at(12, 14), at(16, 12), at(L * .5, 11), at(L - 6, 11)], 5.5, INK, .06, .08, .06)
    else:
        L, H = 60 * k, 86 / k
        piece([(3, 0), (L, 1), (L + 3, 15), (L - 12, 22), (L - 10, 37), (L - 25, 40), (31, 60), (18, 57), (15, H), (5, H - 7), (-1, H), (0, 5)], 7)
        p.poly([at(3, 0), at(L, 1), at(L + 1, 10), at(12, 11), at(11, H - 10), at(-1, H - 4), at(0, 5)], COL)
        p.stroke([at(12, H - 12), at(12, 14), at(16, 12), at(L * .5, 11), at(L - 5, 11)], 5.5, INK, .06, .08, .06)
        # what one takes hold of to pull the window wider
        p.stroke([at(18, 34), at(35, 18)], 4.6, INK, .15, .3)
        p.stroke([at(19, 22), at(24, 17)], 4.6, INK, .15, .3)
    return p


# --- the lid ---------------------------------------------------------------------------------------------------------------

def shut(f, v):
    """The lid is bitten shut (the crack of it lies along x, his belly to the left): the clap · a row of keys is spat
    out of it, both ways and all at odds · turned over · the last three."""
    p = Page(460, 370, 800 + 100 * v + f, (210, 200), 130)
    x, y = p.c
    m = -1 if v else 1
    if f == 0:
        for a, r0, r1, w in ((-.12, 40, 150, 34), (-.62, 40, 112, 24), (3.3, 40, 128, 30), (-2.45, 38, 92, 20), (.36, 44, 96, 20)):
            p.dash(a, r0, r1 * (1 + .08 * m), w, INK, head=.12, tail=.88)
        p.dash(-.12, 58, 118, 13, COL, head=.2, tail=.8)
        p.dash(3.3, 56, 102, 12, COL, head=.2, tail=.8)
    elif f in (1, 2):
        g = f - 1
        k = 1 + .27 * g
        for i, (a, r, s, t, fa, l) in enumerate(((-.1, 128, 33, .4, .7, .6), (-.68, 116, 24, 1.1, .6, -.6), (.34, 104, 18, .2, .8, 1.3), (-1.28, 104, 15, .7, .75, .2), (3.36, 122, 28, -.5, .62, 2.6), (-2.42, 108, 20, .9, .75, -.8), (2.86, 92, 13, .3, .9, 0))):
            if g and i == 5:
                continue
            a += .06 * m
            q = polar((x, y), a, r * k)
            key(p, q, s * (1 - .1 * g), (t + 1.25 * g) * (1 if i % 2 else -1), fa if not g else 1.25 - fa, l + 1.1 * g, COL if i in (2, 5) else WHT, INK if i in (2, 3, 5, 6) else COL, 6, i in (0, 4) and not g)
            if not g and i in (0, 1, 4):
                p.dash(a, r - s - 42, r - s - 12, 11, INK, tail=.8)
        if g:
            scrap(p, (x + 96, y - 92), 62, 48, -.5 * m, 1, 6)
            scrap(p, (x - 92, y - 78), 46, 38, .6 * m, -1, 5.5, strip=INK)
    else:
        key(p, (x + 176, y - 50 * m), 19, .9, .7, .4, WHT, COL, 5.5, False)
        key(p, (x + 118, y - 116), 11, .3, .8, 1.0, COL, INK, 4.5, False)
        key(p, (x - 152, y - 44 * m), 14, .5, .55, 2.0, WHT, INK, 5, False)
        scrap(p, (x - 104, y - 110), 32, 26, 1.0, -1, 5)
    return p


def burst(f, v):
    """A held window goes off with the body in it: it bulges · every corner of it rips away, the strip in one piece ·
    further, turned · scraps and keys · the last."""
    p = Page(400, 380, 1000 + 100 * v + f, (200, 190), 140)
    x, y = p.c
    m = -1 if v else 1
    if f == 0:
        _sheet(p, (x, y - 4), 78, 88, m, 30, 9, -.05, .09 * m, foot=6)
        p.stroke([(x - 30 * m, y - 44), (x + 6 * m, y + 2), (x - 16 * m, y + 52)], 26, INK, .7, .7, .08)
        for a in (-.5, .6, 2.5, 3.7):
            p.dash(a, 116, 148, 17, INK, head=.15, tail=.85)
    elif f in (1, 2):
        g = f - 1
        k = 1 + .22 * g
        scrap(p, (x - 58 * m * k, y - 74 * k), 158, 88, (-.34 - .2 * g) * m, m, 8.5, .42)
        scrap(p, (x + 84 * m * k, y - 40 * k), 104, 92, (.5 + .35 * g) * m, -m, 8, .34, x=True)
        scrap(p, (x + 56 * m * k, y + 82 * k), 96, 74, (2.5 + .4 * g) * m, m, 7.5, .3, strip=WHT)
        scrap(p, (x - 86 * m * k, y + 58 * k), 82, 66, (3.7 - .4 * g) * m, -m, 7.5, .32, strip=INK)
        if not g:
            p.stroke([(x - 6, y - 26), (x + 8 * m, y + 6), (x - 8, y + 34)], 34, INK, .6, .6, .1)
        for a, w in ((-1.1, 15), (.35, 19), (1.7, 14), (3.05, 16)):
            p.dash(a * m, 118 + 22 * g, 150 + 18 * g, w - 4 * g, COL if w == 19 else INK, tail=.85, dry=.4 * g)
    elif f == 3:
        for a, r, w, h, t in ((-2.2, 138, 76, 52, -.9), (-.5, 146, 60, 54, 1.4), (1.0, 140, 50, 40, 3.4), (2.6, 142, 44, 38, 2.4)):
            scrap(p, polar((x, y), a * m, r), w, h, t * m, m, 6.5, .36, strip=COL if a < 1 else INK)
        key(p, polar((x, y), .25 * m, 134), 21, .8, .6, .8, WHT, COL, 5.5, False)
        key(p, polar((x, y), -1.35 * m, 128), 14, .3, .8, 2.0, COL, INK, 5, False)
    else:
        for a, r, w, h, t in ((-2.25, 160, 40, 30, -1.6), (-.46, 164, 32, 28, 2.3), (2.62, 160, 24, 22, 3.2)):
            scrap(p, polar((x, y), a * m, r), w, h, t * m, m, 5.2, .4)
        key(p, polar((x, y), .3 * m, 160), 11, 1.6, .8, .2, WHT, INK, 4.5, False)
    return p


# --- his feet, and a miss ------------------------------------------------------------------------------------------------

def start(f, v):
    """He shuffles off to +x: a long flat scrape of one sole, and a key falls off the board behind him."""
    p = Page(210, 130, 1200 + 100 * v + f, (160, 92), 50)
    x, y = p.c
    if f == 0:
        p.stroke([(x + 2, y + 5), (x - 34, y + 6), (x - 92, y + 2)], 13, INK, .15, .7, .12, dry=.7, tines=3)
        key(p, (x - 34, y - 26), 13, .5, .7, .6, WHT, COL, 4.4, False)
    elif f == 1:
        p.stroke([(x - 26, y + 6), (x - 74, y + 5), (x - 118, y + 1)], 9, INK, .3, .7, .12, dry=.9)
        key(p, (x - 66, y - 10), 13, 1.5, .5, 1.8, WHT, COL, 4.4, False)
        p.stroke([(x - 12, y - 10), (x - 28, y - 26), (x - 48, y - 30)], 6, INK, .3, .7)
    else:
        key(p, (x - 96, y - 4), 10, .3, .9, .3, WHT, INK, 4, False)
        p.stroke([(x - 84, y + 8), (x - 116, y + 6)], 5, INK, .3, .7, dry=.8)
    return p


def stop(f, v):
    """Both flat soles slide on to +x: two long lines side by side, and what lay on the board slides on without him."""
    p = Page(250, 140, 1300 + 100 * v + f, (108, 96), 50)
    x, y = p.c
    if f == 0:
        p.stroke([(x - 100, y - 3), (x - 30, y - 1), (x + 34, y - 4)], 12, INK, .75, .12, .12, dry=.5)
        p.stroke([(x - 78, y + 15), (x - 16, y + 17), (x + 48, y + 13)], 10, INK, .75, .12, .12, dry=.5)
        key(p, (x + 52, y - 34), 14, .4, .8, .4, WHT, COL, 4.6, False)
        p.dash(-.62, 22, 46, 9, INK, tail=.8)
    elif f == 1:
        p.stroke([(x - 60, y - 1), (x + 24, y - 3)], 6, INK, .6, .3, .14, dry=.8)
        p.stroke([(x - 30, y + 16), (x + 42, y + 14)], 5, INK, .6, .3, .14, dry=.8)
        key(p, (x + 84, y - 22), 14, 1.7, .5, 2.0, WHT, COL, 4.6, False)
        key(p, (x + 62, y - 54), 8, .4, .9, .2, COL, INK, 3.6, False)
    else:
        key(p, (x + 110, y - 4), 12, .2, .75, .2, WHT, COL, 4.2, False)
        key(p, (x + 92, y - 16), 7, .9, .9, .2, COL, INK, 3.2, False)
        p.stroke([(x + 60, y + 8), (x + 92, y + 6)], 5, INK, .6, .3, .1, dry=.8)
    return p


def miss(f, v):
    """It went past him by a hair, and tore the edge of what was there."""
    p = Page(300, 250, 1400 + 100 * v + f, None, 80)
    x, y = p.c
    if f == 0:
        p.stroke([(x - 114, y - 48), (x - 10, y - 66), (x + 108, y - 56)], 17, INK, .75, .2, .1, dry=.5)
        p.stroke([(x - 88, y + 58), (x + 10, y + 68), (x + 96, y + 60)], 11, INK, .75, .2, .1, dry=.5)
        scrap(p, (x + 82, y - 78), 44, 34, -.3, 1, 5)
    elif f == 1:
        p.stroke([(x - 10, y - 66), (x + 74, y - 62)], 8, INK, .7, .3, .1, dry=.8)
        scrap(p, (x + 100, y - 70), 38, 30, .8, 1, 5)
        scrap(p, (x + 72, y + 72), 28, 24, 2.4, 1, 4.4, strip=INK)
    else:
        scrap(p, (x + 114, y - 58), 24, 20, 2.0, 1, 4.2)
        key(p, (x + 98, y + 72), 7, .4, .9, .2, WHT, INK, 3.4, False)
    return p


BOOK = {                                             # name: (drawing, frames, hands, strip?)
    "hit": (lambda f, v: small(hit(f, v), .72), 5, 2, False),
    "press": (lambda f, v: small(press(f, v), .74), 4, 2, False),
    "arrow": (lambda f, v: small(arrow(f, v), .9), 3, 1, False),
    "bit": (bit, 4, 1, False),
    "click": (lambda f, v: small(click(f, v), .78), 3, 2, False),
    "win": (lambda f, v: small(win(f, v), .58), 5, 1, False),
    "corner": (lambda f, v: small(corner(f, v), .9), 3, 4, False),
    "shut": (lambda f, v: small(shut(f, v), .58), 4, 2, False),
    "burst": (lambda f, v: small(burst(f, v), .64), 5, 1, False),
    "start": (lambda f, v: small(start(f, v), .85), 3, 1, False),
    "stop": (lambda f, v: small(stop(f, v), .85), 3, 1, False),
    "miss": (lambda f, v: small(miss(f, v), .8), 3, 1, False),
}
