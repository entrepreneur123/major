"""Playthings of the prisms (src/augments/prisms_toys.gd)."""
from brush import *


def small(fn, k):
    """The same drawing kept at k of its size: things that are small in the game need no big picture."""
    def out(f, v):
        p = fn(f, v)
        p.im = p.im.resize((round(p.w * k) * SS, round(p.h * k) * SS), Image.LANCZOS)
        p.w, p.h, p.c, p.r = round(p.w * k), round(p.h * k), (p.c[0] * k, p.c[1] * k), p.r * k
        return p
    return out


def closed(pts, n=90):
    """A smooth line through the points and round to the first again."""
    m = len(pts)
    q = curve(list(pts[-2:]) + list(pts) + list(pts[:2]), n * (m + 4) // m)
    s = np.hypot(*(q - np.asarray(pts[0], float)).T)
    e = np.argsort(s)
    i = min(j for j in e[:6])
    d = np.hypot(*(q[i + n // 2:] - np.asarray(pts[0], float)).T)
    return q[i:i + n // 2 + int(np.argmin(d))]


# --- 동그라미 그리기 ---------------------------------------------------------------------------------------

def chalk(f, v):
    """one piece of the crayon line behind him, laid end to end: fresh · worn · the last crumbs of it"""
    L, H = 200, 46
    p = Page(L, H, 100 + 10 * v + f)
    R, m = p.rng.uniform, H / 2
    if f == 2:
        for i in range(7):
            x = R(8, L - 12)
            p.stroke([(x, m + R(-9, 9)), (x + R(5, 15), m + R(-9, 9))], R(3, 8), COL, .5, .5, .3, n=14)
        return p
    w = (26, 19)[f]
    n = 60
    x = np.linspace(-4, L + 4, n)
    # the wax goes on in grains: the edge is broken up, never smooth
    hold = np.clip(np.minimum(x, L - x) / 14, 0, 1)
    top = m - w / 2 - (noise1(p.rng, n, 1.3) * 3.4 + noise1(p.rng, n, 7) * 2.2) * hold
    bot = m + w / 2 + (noise1(p.rng, n, 1.3) * 3.4 + noise1(p.rng, n, 7) * 2.2) * hold
    p.poly(np.vstack([np.c_[x, top], np.c_[x, bot][::-1]]), COL)
    for i in range((26, 50)[f]):                       # paper that the wax jumped over: short slivers along the way
        a, y, l = R(-10, L), m + R(-.5, .5) * w * 1.05, R(5, (19, 34)[f])
        p.stroke([(a, y), (a + l, y + R(-1.6, 1.6))], R(1.6, (3.6, 4.6)[f]), OFF, .4, .5, .3, n=16)
    for i in range(7):                                 # grains beside it
        a, s = R(4, L - 8), (-1 if i % 2 else 1)
        p.blot((a, m + s * (w / 2 + R(2.5, 6))), R(1.1, 2.4), COL, .4, n=12)
    return p


def dab(f, v):
    """one short touch of the crayon"""
    p = Page(66, 40, 160 + v)
    p.stroke([(5, 21), (32, 19 + v), (61, 20)], 24, COL, .3, .35, .2, dry=.5)
    return p


def crayon(f, v):
    """the stub that runs along behind him and draws by itself: upright on its tip, three shaky drawings"""
    p = Page(170, 250, 170 + f, (85, 226))
    a = (-.05, .1, .02)[f]
    ca, sa = math.cos(a), math.sin(a)
    R = p.rng.uniform

    def at(x, y):                                      # x across, y up from the tip
        return (85 + x * ca + y * sa, 226 - y * ca + x * sa)
    body = [at(-33 + R(-2, 2), 62), at(-35 + R(-2, 2), 120), at(-33, 176), at(-26, 186), at(0, 190 + R(-2, 2)), at(27, 185), at(34, 175), at(35 + R(-2, 2), 118), at(33, 60)]
    tip = [at(-31, 66), at(-13, 14), at(-7, 6), at(8, 5), at(14, 13), at(31, 66)]
    p.shape(tip, COL, 13)
    p.shape(body, COL, 13)
    band = [at(-34, 84), at(-36, 122), at(-35, 160), at(-10, 164), at(12, 163), at(35, 159), at(36, 120), at(34, 82), at(10, 79), at(-12, 80)]
    p.poly(band, WHT)
    p.stroke([at(-32, 90), at(0, 85), at(32, 89)], 9, INK, .2, .3, .1)
    p.stroke([at(-32, 154), at(2, 157), at(33, 153)], 9, INK, .2, .3, .1)
    p.stroke([at(-15, 112), at(-7, 130), at(2, 112), at(10, 129), at(17, 114)], 9, INK, .2, .3, .1)
    return p


def snap(f, v):
    """the line shuts: loaded and wet, both ends run past each other · pulled tight · the hair splits · wisps"""
    L, H = 420, 74
    p = Page(L, H, 200 + 10 * v + f)
    m = H / 2
    way = [(3, m + 2), (L * .5, m), (L - 3, m - 2)]
    if f == 0:
        pr = [(0, .12), (.03, .5), (.12, .74), (.5, .82), (.85, 1), (.96, .9), (1, .25)]
        p.stroke(way, 60, INK, press=pr, rough=.07)
        p.stroke([(10, m + 1), (L * .5, m), (L - 11, m - 2)], 40, COL, press=pr, rough=.09)
        p.stroke([(L * .1, m - 5), (L * .5, m - 7), (L * .88, m - 8)], 11, WHT, .3, .5, .12)
    elif f == 1:
        pr = [(0, .1), (.05, .5), (.4, .7), (.8, 1), (.95, .8), (1, .2)]
        p.stroke(way, 50, INK, press=pr, rough=.09)
        p.stroke([(L * .05, m - 1), (L * .5, m - 3), (L * .95, m - 3)], 24, COL, press=pr, rough=.12)
        for i in range(10):
            x0, y = L * p.rng.uniform(.0, .7), m + p.rng.uniform(-3, 22)
            p.stroke([(x0, y), (x0 + L * p.rng.uniform(.1, .3), y + p.rng.uniform(-2, 2))], p.rng.uniform(2, 5), OFF, .4, .5, n=30)
    elif f == 2:
        for i, y in enumerate((-21, -8, 5, 18)):
            for k in range(3):
                x0 = L * (k / 3 + p.rng.uniform(.0, .1))
                x1 = x0 + L * p.rng.uniform(.14, .28)
                p.stroke([(x0, m + y), ((x0 + x1) / 2, m + y * 1.15), (min(x1, L - 2), m + y)], (9, 13, 11, 8)[i], COL if i in (1, 3) else INK, .5, .4, .1, dry=.5)
    else:
        for i in range(9):
            x0, y = L * (i / 9 + p.rng.uniform(0, .04)), m + p.rng.uniform(-24, 24)
            p.stroke([(x0, y), (x0 + L * p.rng.uniform(.04, .07), y + p.rng.uniform(-4, 4))], p.rng.uniform(5, 9), INK if i % 3 else COL, .6, .35, .1)
    return p


# --- 따라쟁이 ----------------------------------------------------------------------------------------------

def mock(f, v):
    """the cheeky face of the one who copies him, on a head of radius 1: two eyes, a grin, the tongue out"""
    p = Page(220, 220, 300 + f)
    R = p.rng.uniform
    x, y = 122, 104
    for ex, h in ((-26, 21), (22, 24)):
        q = (x + ex + R(-1.5, 1.5), y - 20 + R(-1.5, 1.5))
        p.stroke([(q[0] - 1, q[1] - h), (q[0] + 1, q[1] + h * .7)], 21, INK, .4, .45, .05)
    # the tongue first, the mouth over its root
    a = (0, 5, -4)[f]
    p.shape(curve([(x - 6, y + 26), (x - 10 + a, y + 52), (x + 4 + a, y + 66), (x + 19 + a, y + 53), (x + 19, y + 25)], 30), COL, 8)
    p.stroke([(x + 6, y + 32), (x + 5 + a * .7, y + 50)], 5, INK, .3, .5)
    p.stroke([(x - 38, y + 12), (x - 14, y + 29), (x + 14, y + 29), (x + 41, y + 10)], 13, INK, .2, .25, .06)
    p.stroke([(x + 34, y + 3), (x + 46, y + 14)], 9, INK, .4, .4)
    return p


def wad(f, v):
    """a crumpled ball of paper: three turns of it"""
    p = Page(260, 260, 420 + f)
    c = p.c
    R = p.rng.uniform
    rot = f * 2.2
    knob = [(0, 96), (.36, 74), (.72, 92), (1.2, 98), (1.55, 80), (2.0, 94), (2.6, 90), (2.95, 70), (3.35, 95), (3.9, 86), (4.3, 97), (4.75, 78), (5.2, 95), (5.75, 84)]
    rim = [polar(c, rot + a + R(-.06, .06), l * R(.95, 1.05)) for a, l in knob]
    p.poly_ink(rim, WHT, 11)
    # the shaded side: two folds in the colour
    for i, j, k in ((3, 4, 5), (8, 9, 10)):
        p.poly([polar(c, rot + knob[i][0], 84), polar(c, rot + knob[j][0], 72), polar(c, rot + knob[k][0], 84), polar(c, rot + knob[j][0] + .1, 40)], COL)
    # creases: they run in from the notches and break off
    for i, bend, l in ((1, .5, 20), (4, -.4, 26), (7, .45, 14), (11, -.5, 22), (13, .3, 36)):
        a = rot + knob[i][0]
        p.stroke([polar(c, a, knob[i][1] - 2), polar(c, a + bend * .35, 52), polar(c, a + bend, l)], 9, INK, .05, .75, .05)
    p.stroke([polar(c, rot + 1.9, 16), polar(c, rot + 4.9, 22)], 8, INK, .4, .5)
    return p


# --- 거인 -------------------------------------------------------------------------------------------------

def stomp(f, v):
    """a huge foot comes down (seen lying on the floor): the floor is pushed up all round · it opens · clods · dust"""
    p = Page(430, 300, 500 + 10 * v + f, (215, 160))
    c, R = p.c, p.rng.uniform
    if f == 0:
        for i in range(9):
            a = TAU * i / 9 + R(-.2, .2)
            q = polar(c, a, 62)
            q = (q[0], c[1] + (q[1] - c[1]) * .5)
            e = polar(c, a, R(104, 128))
            e = (e[0], c[1] + (e[1] - c[1]) * .5 - 10)
            p.stroke([q, ((q[0] + e[0]) / 2, (q[1] + e[1]) / 2 + 3), e], R(17, 24), INK, .2, .7, .06)
    elif f == 1:
        for i in range(8):
            a = TAU * i / 8 + R(-.2, .2)
            b = R(24, 34)
            q = polar(c, a, R(112, 134))
            q = (q[0], c[1] + (q[1] - c[1]) * .5 - 14)
            p.cloud(q, b, 5, WHT, 6.5)
        for i in range(6):
            a = TAU * i / 6 + R(-.2, .2)
            q = polar(c, a, R(150, 170))
            p.drop((q[0], c[1] + (q[1] - c[1]) * .5 - R(24, 60)), math.atan2(-60, math.cos(a) * 60), R(16, 26), R(8, 12), COL if i % 2 else INK)
    elif f == 2:
        for i in range(7):
            a = TAU * i / 7 + R(-.2, .2)
            q = polar(c, a, R(140, 172))
            p.cloud((q[0], c[1] + (q[1] - c[1]) * .5 - 24), R(14, 22), 5, WHT, 6)
    else:
        for i in range(6):
            a = TAU * i / 6 + R(-.3, .3)
            q = polar(c, a, R(160, 184))
            y = c[1] + (q[1] - c[1]) * .5 - 34
            p.stroke(ring_pts((q[0], y), R(8, 12), 190, 330), 6, INK, .35, .6, n=20)
    return p


# --- 오리 가족 -----------------------------------------------------------------------------------------------

def duck(f, v):
    """a duckling that waddles to the right, feet at the anchor: four steps · it pecks · it flees with both wings up (two)"""
    p = Page(300, 290, 540 + f, (128, 252))
    R = p.rng.uniform
    x, y = 128, 252
    roll = (-.09, .02, .09, .0, .30, -.16, -.12)[f]
    up = (0, 9, 0, 9, 3, 20, 26)[f]
    ca, sa = math.cos(roll), math.sin(roll)

    def at(u, w):                                      # u to the right, w up, rolled about the feet
        w += up
        return (x + u * ca + w * sa + R(-1, 1), y - w * ca + u * sa + R(-1, 1))
    lw = 10
    # legs first: webbed feet, one forward and one back
    step = (26, 0, -26, 0, 6, 30, -30)[f]
    for k, s in ((-1, -step), (1, step)):
        hip = at(6 * k - 4, 34)
        foot = (x + 6 * k - 4 + s, y - (max(0, -s * k) * .25 + (10 if f in (1, 3) and k == (1 if f == 1 else -1) else 0) + (up if f >= 5 else 0)))
        p.stroke([hip, foot], 11, INK, .05, .05)
        p.shape([(foot[0] - 8, foot[1] - 4), (foot[0] + 22, foot[1] - 7), (foot[0] + 24, foot[1] + 3), (foot[0] - 9, foot[1] + 4)], COL, 7)
    # one round line for all of him: tail, back, the big head, the belly
    if f == 4:
        body = [at(-84, 116), at(-62, 92), at(-34, 98), at(-2, 102), at(12, 128), at(46, 142), at(84, 128), at(98, 96), at(84, 64), at(58, 46), at(24, 25), at(-22, 28), at(-56, 50), at(-76, 82)]
    else:
        body = [at(-84, 100), at(-64, 78), at(-38, 80), at(-18, 92), at(-20, 124), at(0, 160), at(38, 172), at(74, 158), at(90, 124), at(80, 92), at(68, 72), at(52, 40), at(20, 25), at(-22, 27), at(-54, 44), at(-74, 70)]
    p.shape(closed(body), WHT, lw)
    # beak, eye
    if f == 4:
        p.shape([at(88, 98), at(128, 62), at(120, 46), at(74, 72)], COL, 8)
        ex = at(62, 108)
    else:
        o = 11 if f >= 5 else 3
        p.shape([at(82, 138), at(120, 126 + o), at(118, 117 + o * .5), at(84, 118)], COL, 7)
        p.shape([at(83, 119), at(112, 116 - o), at(104, 107 - o), at(78, 107)], COL, 7)
        ex = at(54, 128)
    p.stroke([(ex[0], ex[1] - 11), (ex[0], ex[1] + 11)], 17, INK, .4, .4)
    # wing
    if f < 5:
        p.stroke([at(-46, 66), at(-26, 42), at(4, 44), at(18, 60)], 10, INK, .15, .5)
    elif f == 5:
        p.shape(closed([at(0, 58), at(-30, 88), at(-62, 128), at(-78, 160), at(-54, 152), at(-46, 142), at(-30, 134), at(-6, 104), at(8, 76)]), WHT, 9)
    else:
        p.shape(closed([at(4, 66), at(-34, 62), at(-76, 44), at(-104, 20), at(-92, 46), at(-80, 60), at(-62, 82), at(-28, 92), at(2, 84)]), WHT, 9)
    # three hairs on the crown
    if f != 4:
        for a in (-.5, .1):
            q = at(30, 172)
            p.stroke([q, (q[0] - 10 + 16 * a, q[1] - 20)], 8, INK, .1, .7)
    return p


def egg(f, v):
    """an egg where somebody fell: it stands · it rocks · it cracks and one eye looks out · the shell flies apart"""
    p = Page(260, 260, 580 + f, (130, 224))
    x, y = 130, 224
    R = p.rng.uniform
    a = (0, .16, -.1, 0)[f]

    def at(u, w):
        return (x + u * math.cos(a) + w * math.sin(a), y - w * math.cos(a) + u * math.sin(a))
    out = [at(-44, 14), at(-58, 52), at(-47, 98), at(-20, 132), at(4, 138), at(28, 128), at(50, 94), at(58, 50), at(44, 13), at(0, 1)]
    if f < 3:
        p.shape(closed(out), WHT, 11)
        p.blot(at(24, 46), 10, COL, .2)
        p.blot(at(-18, 34), 7, COL, .2)
        p.blot(at(2, 20), 5, COL, .2)
        p.blot(at(-6, 112), 8, COL, .2)
        p.blot(at(22, 104), 5, COL, .2)
    if f == 2:
        z = [at(-54, 70), at(-34, 84), at(-20, 66), at(0, 86), at(18, 68), at(34, 86), at(54, 72)]
        p.poly(z[1:6] + [at(20, 58), at(-22, 58)], INK)
        for i in range(6):
            p.stroke([z[i], z[i + 1]], 10, INK, .1, .1)
        p.blot(at(2, 70), 7, WHT, .1)
    if f == 3:
        for i, (b, l) in enumerate(((-2.7, 84), (-2.0, 98), (-1.2, 100), (-.4, 86))):
            q = polar((x, y - 62), b, l)
            r = R(16, 24)
            p.poly_ink([polar(q, b + 1.2, r), polar(q, b + 2.3, r * .7), polar(q, b + 3.4, r * 1.1), polar(q, b + 5.2, r)], WHT, 8)
        for i in range(5):
            p.dash(-2.9 + i * .66, 44, 66, 11, INK, (x, y - 50), .3, .6)
    return p


def feather(f, v):
    """one small feather, three ways it hangs in the air"""
    p = Page(170, 120, 600 + f)
    b = (16, -8, -22)[f]
    x, y = p.c
    p.shape(curve([(x - 56, y + 6), (x - 18, y - 20 - b * .4), (x + 34, y - 22 - b), (x + 58, y - 6 - b), (x + 30, y + 10 - b * .4), (x - 10, y + 15), (x - 56, y + 6)], 50), WHT, 7)
    p.stroke([(x - 66, y + 9), (x - 6, y - 2 - b * .2), (x + 38, y - 10 - b)], 7, INK, .2, .6)
    return p


# --- 우산 -------------------------------------------------------------------------------------------------

def brolly(f, v):
    """an open umbrella seen from the side, its stick along +x from the hand, its roof beyond (radius 1 = the middle of the
    roof): three quiet drawings · a shot dents it · it snaps back"""
    p = Page(330, 380, 640 + f, (70, 190))
    R = p.rng.uniform
    x, y = p.c
    dent = (0, 0, 0, 34, -16)[f]
    wide = (142, 145, 140, 156, 134)[f]
    # the stick and its hook
    p.stroke([(x - 14, y - 18), (x - 34, y - 14), (x - 36, y + 8), (x - 14, y + 6), (x + 60, y + 1), (x + 150 - dent, y)], 13, INK, .1, .1, .03)
    # the roof: a dome from tip to tip, four bays that hang in between
    top = x + 186 - dent
    x0, D = x + 66, top - x - 66
    ang = [-90, -66, -40, -14, 0, 14, 40, 66, 90]
    roof = curve([(x0 + D * math.cos(math.radians(q)) ** .8, y + wide * math.sin(math.radians(q))) for q in ang], 81)
    rim = [(x0 - 2, y - wide), (x0 + 10, y - wide * .5), (x0 + 4, y), (x0 + 10, y + wide * .5), (x0 - 2, y + wide)]
    rib = [0, 22, 40, 58, 80]                          # where on the roof each of them ends
    bay = []
    for i in range(4):
        a, b = rim[i], rim[i + 1]
        bay.append(curve([a, ((a[0] + b[0]) / 2 + 20 + R(-2, 2), (a[1] + b[1]) / 2), b], 14))
    hem = np.vstack([q[::-1] for q in bay[::-1]])
    p.shape(np.vstack([roof, hem]), WHT, 11)
    for i in (0, 2):                                   # every other bay in the colour
        p.poly(np.vstack([roof[rib[i]:rib[i + 1] + 1], bay[i][::-1]]), COL)
    p.stroke(np.vstack([hem[::6], hem[-1:]]), 9, INK, .02, .02, .04)
    for i in (1, 2, 3):
        q = roof[rib[i]]
        p.stroke([rim[i], ((rim[i][0] + q[0]) / 2, rim[i][1] + (q[1] - rim[i][1]) * .7), q], 8, INK, .1, .3)
    p.stroke([(top - 2, y), (top + 24, y - 1)], 13, INK, .1, .5)
    return p


def ping(f, v):
    """something bounces off (seen from the side, away along +x): short thick strokes that fly apart · thin ones · crumbs"""
    p = Page(330, 380, 700 + 10 * v + f, (60, 190))
    c, R = p.c, p.rng.uniform
    if f < 2:
        for i, q in enumerate((-68, -38, -9, 24, 55)):
            a = math.radians(q + R(-5, 5))
            r0, r1 = (34, R(100, 140)) if f == 0 else (94, R(150, 176))
            e = polar(c, a, r1)
            m = polar(c, a + R(-.06, .06), (r0 + r1) / 2)
            p.stroke([polar(c, a, r0), m, e], R(20, 27) if f == 0 else R(10, 14), COL if i in (1, 3) else INK, .15, .75, .06)
    else:
        for i in range(5):
            a = math.radians(-64 + 32 * i + R(-8, 8))
            q = polar(c, a, R(160, 180))
            p.drop(q, a, R(18, 26), R(9, 12), COL if i % 2 else INK)
    return p


def turned(o, a, k=1.0, sy=1.0):
    """at(x, y): x to the right and y UP from the spot `o`, the whole thing turned by `a` (and sized)."""
    ca, sa = math.cos(a), math.sin(a)

    def at(x, y):
        x, y = x * k, y * k * sy
        return (o[0] + x * ca + y * sa, o[1] - y * ca + x * sa)
    return at


# --- 징검다리 ----------------------------------------------------------------------------------------------

def stone(f, v):
    """a flat stone to step on, lying on the floor: it waits · he stood on it, it is pressed down and coloured"""
    p = Page(330, 190, 760 + 10 * v + f, (165, 90))
    R = p.rng.uniform
    x, y = p.c
    up = 0 if f == 0 else 13
    P = ([(-126, 6), (-108, -30), (-58, -50), (4, -56), (70, -50), (110, -22), (125, 10), (96, 40), (36, 53), (-30, 54), (-92, 40)],
         [(-120, -10), (-82, -42), (-24, -52), (38, -55), (96, -44), (126, -2), (110, 32), (58, 51), (-6, 50), (-66, 53), (-112, 24)])[v % 2]
    top = [(x + a + R(-3, 3), y + b + up + R(-2, 2)) for a, b in P]
    deep = 27 if f == 0 else 11
    low = [(a, b + deep) for a, b in top]
    q = closed(top)
    p.shape(np.vstack([closed(low), ]), INK, 7)
    p.poly([(a, b + deep * .5) for a, b in q], INK)
    p.shape(q, WHT if f == 0 else COL, 8)
    if f == 0:
        for a, b, l in ((-92, 10, 24), (74, -30, 30), (88, 14, 15)):       # the stone is not smooth
            p.stroke([(x + a, y + b), (x + a + l * .5, y + b + R(3, 7)), (x + a + l, y + b + R(-2, 3))], 7, INK, .2, .6)
        p.blot((x - 58, y - 22), 5, INK)
        p.blot((x + 34, y + 34), 4, INK)
    else:                                                                   # dust from under it
        for s in (-1, 1):
            p.stroke([(x + s * 128, y + 38), (x + s * 143, y + 33), (x + s * 151, y + 20)], 9, INK, .3, .6)
    return p


def tally(f, v):
    """one to four strokes scratched into a stone"""
    p = Page(170, 130, 790 + f)
    R = p.rng.uniform
    n = f + 1
    for i in range(n):
        x = p.c[0] + (i - (n - 1) / 2) * 31 + R(-2, 2)
        p.stroke([(x + 8, p.c[1] - 46 + R(-4, 4)), (x + R(-2, 3), p.c[1]), (x - 9, p.c[1] + 45 + R(-4, 4))], 18, INK, .12, .4, .07)
    return p


# --- 팽이 -------------------------------------------------------------------------------------------------

def top(f, v):
    """a wooden spinning top on its iron tip (the anchor): three drawings of it going round · it stands still"""
    p = Page(330, 290, 820 + f, (165, 262))
    R = p.rng.uniform
    at = turned(p.c, 0.0)
    J = lambda k=2: R(-k, k)
    # the nail it stands on
    p.shape([at(-13, 42), at(-7, 16), at(0, 0), at(7, 16), at(13, 42)], INK, 5)
    left = [at(-97 + J(), 196), at(-99 + J(), 150), at(-88 + J(), 116), at(-56, 72 + J()), at(-17, 36)]
    right = [at(17, 36), at(56, 72 + J()), at(88 + J(), 116), at(99 + J(), 150), at(97 + J(), 196)]
    body = np.vstack([curve(left, 40), curve(right, 40)])
    p.shape(body, WHT, 9)
    # what is painted on it runs round: broad slanting strokes in the colour, other ones in every drawing
    sh = (0, 34, 68, 12)[f]
    for i in range(-1, 3):
        u = -92 + sh + i * 102
        w = (30, 24, 36, 32)[f]
        a, b = [], []
        for h, half in ((190, 95), (150, 95), (116, 84), (84, 62), (56, 34)):
            m = u * half / 95 + (190 - h) * .26
            a.append((max(-half, min(half, m - w * half / 95)), h))
            b.append((max(-half, min(half, m + w * half / 95)), h))
        if a[1][0] >= 94 or b[1][0] <= -94:
            continue
        p.poly([at(*q) for q in a] + [at(*q) for q in b[::-1]], COL)
    p.stroke(curve(left, 20), 12, INK, .02, .02, .03)
    p.stroke(curve(right, 20), 15, INK, .02, .02, .03)
    # its flat face, seen a little from above, with a curl on it
    face = [at(math.cos(a) * 98 + J(1.5), 197 + math.sin(a) * 33 + J(1.5)) for a in np.linspace(0, TAU, 12, endpoint=False)]
    p.shape(closed(face), WHT, 9)
    a0 = f * 2.1
    p.stroke([at(math.cos(a0 + t) * 78 * (1 - t / 13), 197 + math.sin(a0 + t) * 25 * (1 - t / 13)) for t in np.linspace(0, 9.6, 26)], 11, COL if f == 3 else INK, .2, .3, .05)
    p.stroke([at(0, 198), at(1, 226)], 17, INK, .05, .2)
    if f < 3:                                          # air that it drags along
        for s in (-1, 1):
            h = (150, 92, 118)[(f + (s > 0)) % 3]
            w = 112 if h > 100 else 86
            p.stroke([at(s * w, h + 26), at(s * (w + 20), h), at(s * (w + 4), h - 26), at(s * (w - 22), h - 40)], 12, INK if s < 0 else COL, .3, .6, .06)
            p.stroke([at(s * (w + 26), h + 6), at(s * (w + 34), h - 14), at(s * (w + 22), h - 32)], 8, INK, .3, .6, .06)
    return p


# --- 피아노 -----------------------------------------------------------------------------------------------

def _keys(p, at, x0, x1, y, h, n, gone=()):
    """a row of piano keys from x0 to x1, their front edge at y, h deep"""
    p.shape([at(x0, y), at(x1, y), at(x1 - 5, y + h), at(x0 + 5, y + h)], WHT, 7)
    d = (x1 - x0) / n
    for i in range(1, n):
        p.stroke([at(x0 + d * i, y + 1), at(x0 + d * i, y + h * .55)], 5, INK, .02, .05, .02)
    for i in range(n):
        if i in gone:
            p.poly([at(x0 + d * i + 2, y), at(x0 + d * (i + 1) - 2, y), at(x0 + d * (i + 1) - 2, y + h), at(x0 + d * i + 2, y + h)], INK)
    for i in range(1, n):
        if i % 7 in (3, 0):
            continue
        p.poly([at(x0 + d * i - d * .3, y + h * .42), at(x0 + d * i + d * .3, y + h * .42), at(x0 + d * i + d * .28, y + h + 2), at(x0 + d * i - d * .28, y + h + 2)], INK)


def _curl(p, q, a, r, w=7, col=INK, turns=1.6):
    """a string that has sprung out of the thing: it runs out along `a` and rolls up"""
    e = polar(q, a, r * 2.4)
    c = (e[0] + math.cos(a + 1.57) * r, e[1] + math.sin(a + 1.57) * r)
    pts = [q, polar(q, a - .12, r * 1.2)]
    for t in np.linspace(0, TAU * turns, 22):
        k = r * (1 - .52 * t / (TAU * turns))
        pts.append((c[0] + math.cos(a - 1.57 + t) * k, c[1] + math.sin(a - 1.57 + t) * k))
    p.stroke(pts, w, col, .02, .25, .03, n=130)


def shade(f, v):
    """the shadow it throws while it is still in the air, seen flat on the floor and hatched with quick strokes: anybody
    can read off it what is coming (two, so that the hatching lives)"""
    p = Page(470, 236, 845 + f, (235, 128))
    R = p.rng.uniform
    x0, y0 = p.c
    # from above: the straight side with the keys below, the long tail on the left, its waist on the right
    way = closed([(x0 - 198, y0 + 84), (x0 - 206, y0 + 10), (x0 - 176, y0 - 66), (x0 - 96, y0 - 98), (x0 - 14, y0 - 76), (x0 + 42, y0 - 16),
                  (x0 + 122, y0 - 2), (x0 + 192, y0 + 26), (x0 + 206, y0 + 84), (x0, y0 + 92)], 90)
    qx, qy = way[:, 0], way[:, 1]
    lean = .42
    s = qx + lean * qy                                 # which hatching line a point of the edge lies on
    for c in np.arange(s.min() + 9, s.max() - 4, 15.5):
        c += R(-2.2, 2.2)
        hit = []
        for i in range(len(s)):
            j = (i + 1) % len(s)
            if (s[i] - c) * (s[j] - c) < 0:
                u = (c - s[i]) / (s[j] - s[i])
                hit.append(qy[i] + u * (qy[j] - qy[i]))
        hit.sort()
        for a, b in zip(hit[::2], hit[1::2]):
            if b - a < 14:
                continue
            a, b = a + R(-5, 6), b + R(-6, 5)
            m = (a + b) / 2
            p.stroke([(c - lean * b, b), (c - lean * m + R(-2, 2), m), (c - lean * a, a)], R(9.5, 13), COL, .08, .3, .12, .25)
    # its edge, gone over once with a lighter hand and left open in places
    n = len(way)
    for a, b in ((.02, .3), (.33, .62), (.66, .97)):
        p.stroke([tuple(way[int(k)]) for k in np.linspace(a * n, b * n - 1, 14)], 7, COL, .1, .3, .1, .1)
    return p


def piano(f, v):
    """a grand piano seen from where one plays it, its feet at the anchor: it falls (two) · it is flat on the floor and
    its keys jump out · it goes to pieces · what is left of it"""
    p = Page(560, 470, 850 + f, (280, 430))
    R = p.rng.uniform
    if f < 2:
        t = (-.17, -.1)[f]
        at = turned((282, 424), t)
        # the raised lid with its belly in the colour, held by a stick
        lid = [at(-150, 176), at(-176, 262 + 8 * f), at(-120, 330 + 10 * f), at(-20, 352 + 12 * f), at(92, 330 + 12 * f), at(168, 272 + 14 * f), at(196, 190), at(20, 172)]
        p.shape(curve(lid, 90), INK, 9)
        p.poly(curve([at(-132, 184), at(-150, 256 + 8 * f), at(-104, 308 + 10 * f), at(-18, 328 + 12 * f), at(84, 306 + 12 * f), at(150, 256 + 14 * f), at(172, 190), at(20, 182)], 90), COL)
        p.stroke([at(-116, 262 + 8 * f), at(-70, 300 + 10 * f), at(-10, 312 + 12 * f)], 14, WHT, .3, .5, .05)
        p.stroke([at(96, 178), at(112, 272 + 12 * f)], 10, INK, .1, .1)
        # three legs, each on a little wheel
        for x, l in ((-158, 0), (160, 0), (12, 22)):
            p.shape([at(x - 17, 92), at(x - 10, 22 + l), at(x + 10, 22 + l), at(x + 17, 92)], INK, 5)
            p.blot(at(x, 10 + l), 14, INK, .05)
            p.blot(at(x - 2, 11 + l), 6, WHT, .05)
        # its body, the lid of the keys, the keys
        p.shape(curve([at(-196, 128), at(-198, 172), at(-176, 186), at(0, 190), at(176, 186), at(200, 170), at(197, 126), at(178, 86), at(0, 80), at(-176, 86)], 90), INK, 9)
        p.shape([at(-120, 196), at(-112, 246), at(4, 250), at(8, 198)], WHT, 7)                 # the sheet of music
        for i in range(3):
            p.stroke([at(-104, 212 + 11 * i), at(-50, 214 + 11 * i), at(-8, 213 + 11 * i)], 5, INK, .1, .1)
        _keys(p, at, -172, 172, 104, 50, 15)
        p.stroke([at(-166, 172), at(-40, 176), at(120, 173)], 8, WHT, .3, .5, .05)
        return p
    x0, y0 = p.c
    at = turned((x0, y0), 0.0)
    if f == 2:
        # flat: both ends bend up, the legs go out to the sides, the keys jump
        for s in (-1, 1):
            p.shape([at(s * 150, 42), at(s * 226, 20), at(s * 236, 4), at(s * 206, 2), at(s * 140, 18)], INK, 5)
            p.blot(at(s * 246, 12), 14, INK, .05)
            p.blot(at(s * 246, 13), 6, WHT, .05)
        lid = curve([at(-216, 150), at(-150, 132), at(0, 112), at(150, 134), at(222, 158), at(196, 182), at(90, 158), at(0, 146), at(-96, 156), at(-190, 176)], 90)
        p.shape(lid, COL, 9)
        p.shape(curve([at(-226, 92), at(-222, 146), at(-120, 122), at(0, 106), at(120, 122), at(226, 148), at(228, 92), at(150, 30), at(0, 6), at(-150, 30)], 90), INK, 9)
        n = 13
        for i in range(n):
            u = (i - (n - 1) / 2) / ((n - 1) / 2)
            x, b = u * 168, 34 + 42 * u * u
            h = R(6, 74) * (1.25 - abs(u))
            a = u * .5 + R(-.16, .16)
            k = turned(at(x, b + h), a)
            p.shape([k(-11, 0), k(11, 0), k(11, 58), k(-11, 58)], WHT if i % 3 else COL, 6)
        for i in range(8):
            a = math.pi + math.pi * (i + .5) / 8
            q = (x0 + math.cos(a) * 232, y0 - 50 + math.sin(a) * 170)
            p.dash(a, 0, R(38, 62), 16, INK, q, .2, .7)
        return p
    if f == 3:
        # it goes to pieces: two halves, the lid over them, legs, strings
        for i, (x, y, a, r) in enumerate(((-40, 96, -2.0, 27), (2, 84, -1.62, 34), (44, 92, -1.05, 25))):
            _curl(p, at(x, y), a, r, 9, COL if i == 1 else INK)
        k = turned(at(12, 306), .24)
        p.shape(curve([k(-150, -30), k(-160, 14), k(-90, 54), k(10, 64), k(110, 40), k(158, -14), k(80, -24), k(-40, -34)], 80), COL, 9)
        for s in (-1, 1):
            k = turned(at(s * 128, 84), s * .42)
            edge = [k(-s * 82, 46), k(-s * 62, 26), k(-s * 88, 8), k(-s * 60, -12), k(-s * 80, -34)]      # torn
            p.poly_ink(edge + [k(s * 40, -46), k(s * 86, -26), k(s * 92, 26), k(s * 70, 48)], INK, 7)
            _keys(p, k, min(-s * 50, s * 72), max(-s * 50, s * 72), -26, 40, 5)
        for x, y, a in ((-196, 190, .8), (204, 178, -1.0), (-70, 30, 1.45)):
            k = turned(at(x, y), a)
            p.shape([k(-14, 34), k(-8, -34), k(8, -34), k(14, 34)], INK, 5)
            p.blot(k(0, -44), 12, INK, .05)
        for i in range(9):
            a = -math.pi * (i + .5) / 9
            if 2 < i < 7:
                continue
            q = (x0 + math.cos(a) * 224, y0 - 74 + math.sin(a) * 200)
            p.drop(q, a, R(22, 34), R(10, 14), INK if i % 3 else COL)
        return p
    # what is left: a heap of black boards, one leg up, strings, a row of keys like teeth
    for i, (x, y, a, r) in enumerate(((-86, 44, -2.1, 21), (16, 50, -1.6, 27), (90, 44, -1.0, 19))):
        _curl(p, at(x, y), a, r, 8, INK if i != 1 else COL)
    k = turned(at(-90, 34), .3)
    p.poly_ink([k(-104, -18), k(-96, 20), k(40, 30), k(70, 8), k(48, -4), k(76, -20)], INK, 7)
    k = turned(at(104, 38), -.36)
    p.poly_ink([k(-70, 24), k(-44, 6), k(-72, -12), k(100, -20), k(106, 20)], INK, 7)
    k = turned(at(150, 74), -.12)
    p.shape([k(-13, -30), k(-8, 34), k(8, 34), k(13, -30)], INK, 5)
    p.blot(k(0, 46), 13, INK, .05)
    p.blot(k(0, 46), 5, WHT, .05)
    k = turned(at(4, 12), .05)
    p.poly_ink([k(-118, -8), k(-110, 40), k(-30, 54), k(60, 46), k(120, 30), k(112, -8)], INK, 7)
    _keys(p, k, -92, 88, -2, 32, 8, (2, 5))
    p.poly_ink([at(-196, 2), at(-188, 26), at(-128, 20), at(-136, 2)], COL, 7)
    return p


def key(f, v):
    """one key that flew out: a white one · a black one"""
    p = Page(112, 230, 880 + f)
    k = turned(p.c, 0.0)
    if f == 0:
        p.shape([k(-26, -78), k(26, -80), k(27, 78), k(-25, 80)], WHT, 9)
        p.stroke([k(-14, -54), k(0, -58), k(15, -54)], 7, COL, .2, .3)
    else:
        p.shape([k(-19, -60), k(19, -62), k(17, 62), k(-17, 60)], INK, 7)
        p.stroke([k(-7, 44), k(-8, 0), k(-6, -40)], 9, WHT, .2, .5)
    return p


def note(f, v):
    """notes of music that fly off: one tail · two on a beam · a plain one"""
    p = Page(200, 210, 890 + f)
    k = turned(p.c, (.06, -.05, .1)[f])
    c = COL if f == 1 else INK
    if f == 1:
        for x in (-46, 40):
            p.blot(k(x - 10, -58), 27, c, .06, .74, -.35)
            p.stroke([k(x + 13, -54), k(x + 14, 60)], 13, c, .03, .03, .03)
        p.poly([k(-36, 74), k(58, 84), k(58, 54), k(-36, 44)], c)
        return p
    p.blot(k(-18, -56), 31, c, .06, .74, -.35)
    p.stroke([k(8, -52), k(10, 76)], 14, c, .03, .03, .03)
    if f == 0:
        p.stroke([k(9, 76), k(22, 44), k(48, 26), k(40, -8)], 24, c, .1, .6)
    return p


# --- 불꽃놀이 ----------------------------------------------------------------------------------------------

def rocket(f, v):
    """a rocket for a firework, on its stick (the anchor is the stick's foot): it stands in the ground, its string burns
    (two) · it flies (two) · it stands there and waits"""
    p = Page(214, 400, 910 + f, (96, 384))
    R = p.rng.uniform
    at = turned(p.c, (.05, .02, 0, 0, .04)[f])
    p.stroke([at(0, 0), at(2, 90), at(0, 190)], 13, INK, .05, .02, .04)
    if f in (2, 3):                                    # fire out of its tail
        l = (118, 92)[f - 2]
        p.shape(curve([at(-19, 176), at(-31, 140), at(-16, 124), at(-14 + 8 * (f - 2), 176 - l), at(6, 118), at(26, 132 + 6 * f), at(20, 176)], 60), COL, 7)
        p.stroke([at(0, 172), at(1, 150)], 17, WHT, .2, .6)
    p.shape([at(-33, 184), at(-35, 292), at(35, 292), at(33, 184)], WHT, 9)
    for i in range(3):                                 # a band that winds up it
        y = 190 + i * 36
        p.poly([at(-33, y), at(33, y + 24), at(33, min(y + 42, 290)), at(-33, y + 18)], COL)
    p.stroke([at(-34, 188), at(-35, 290)], 11, INK, .02, .02)
    p.stroke([at(34, 188), at(35, 290)], 14, INK, .02, .02)
    p.shape([at(-50, 286), at(-4, 366), at(5, 366), at(50, 286), at(0, 280)], INK, 8)
    p.stroke([at(-20, 306), at(-4, 336)], 10, WHT, .2, .6)
    if f == 4:                                         # the string hangs out at the side ...
        p.stroke([at(14, 184), at(20, 152), at(40, 140), at(58, 146), at(66, 126)], 10, INK, .02, .05)
    if f < 2:                                          # ... and spits
        e = ((66, 142), (60, 128))[f]
        p.stroke([at(14, 184), at(20, 152), at(38, 140), at(*e)], 10, INK, .02, .05)
        q = at(*e)
        for i in range(7):
            a = TAU * (i + .45 * f) / 7 + R(-.2, .2)
            p.dash(a, 10, R(24, 36), 13, INK if i % 2 else COL, q, .2, .7)
    return p


def spark(f, v):
    """one light of the firework, its head along +x: it shoots out · it hangs in the air · it goes out.
    three hands: in the colour, in ink, white"""
    p = Page(210, 112, 930 + 10 * v + f, (105, 56))
    c = (COL, INK, WHT)[v]
    R = p.rng.uniform
    if f == 0:
        p.stroke([(12, 56), (110, 54), (196, 56)], 30, c, .85, .1, .06, line=INK if v == 2 else None, lw=6)
        if v != 2:
            p.stroke([(16, 68), (70, 70), (120, 68)], 8, INK if v == 0 else COL, .6, .3)
    elif f == 1:
        # it crackles: three or four flicks of the brush across each other, no two as long, not through one middle
        a = R(-.3, .3)
        for i, (turn, lo, hi, w) in enumerate(((0, -47, 40, 17), (1.02 + R(-.12, .12), -24, 45, 13), (2.05 + R(-.15, .15), -40, 22, 14), (1.55, -15, 14, 9))[:4 if v else 3]):
            t = a + turn
            m = (105 + R(-6, 6), 56 + R(-6, 6))
            q = [(m[0] + math.cos(t + b) * s, m[1] + math.sin(t + b) * s) for s, b in ((lo, .0), (0, .0), (hi, R(-.08, .08)))]
            p.stroke(q, w, c, .55, .75, .08, line=INK if v == 2 else None, lw=5)
    else:
        for i in range(3):
            p.blot((105 + R(-26, 26), 56 + R(-26, 26)), R(7, 11), INK if v == 2 else c, .2)
    return p


# --- 한 줄로 묶기 --------------------------------------------------------------------------------------------

def rope(f, v):
    """a piece of twisted rope, laid end to end"""
    L, H = 240, 60
    p = Page(L, H, 960 + v)
    m, R = H / 2, p.rng.uniform
    x = np.linspace(-6, L + 6, 80)
    bump = np.abs(np.sin((x + 10) * math.pi / 40)) * 4
    up, dn = m - 17 - bump, m + 17 + np.roll(bump, 6)
    p.poly(np.vstack([np.c_[x, up - 8], np.c_[x, dn + 10][::-1]]), INK)
    p.poly(np.vstack([np.c_[x, up], np.c_[x, dn][::-1]]), WHT)
    for i in range(-1, 7):                             # the strands
        a = i * 40 + 10
        p.stroke([(a - 6, m + 21), (a + 10, m + 6), (a + 16, m - 6), (a + 32, m - 20)], 10 if i % 2 else 9, INK, .1, .1, .05)
        if i % 2 == 0:
            p.stroke([(a + 14, m + 17), (a + 27, m + 3), (a + 38, m - 12)], 12, COL, .2, .25, .05)
    return p


def wrap(f, v):
    """the rope wound round a body, seen from in front (radius 1 = the half of the body): two drawings · with a knot (two)"""
    p = Page(330, 220, 970 + 10 * v + f, (165, 96))
    R = p.rng.uniform
    x, y = p.c
    for i, h in enumerate((-24, 16)):
        a, b = R(-5, 5), R(-5, 5)
        way = [(x - 116, y + h - 17 + a), (x - 62, y + h + 6), (x, y + h + 14), (x + 62, y + h + 5), (x + 116, y + h - 19 + b)]
        p.stroke(way, 45, INK, .03, .03, .03)
        p.stroke(way, 29, WHT, .03, .03, .03)
        c = curve(way, 9)
        for j in range(1, 8):
            q = c[j]
            p.stroke([(q[0] - 9, q[1] + 11), (q[0], q[1]), (q[0] + 9, q[1] - 11)], 9 if j % 3 else 13, INK if j % 3 else COL, .1, .1, .05)
    if v == 1:                                         # tied in a bow
        q = (x + 34, y + 12)
        s = (0, 7)[f]
        for a, k in ((-.5, 1), (3.7, -1)):
            l = [q, polar(q, a - .42, 56 + s), polar(q, a, 78 + s), polar(q, a + .42, 52 + s), q]
            p.stroke(curve(l, 40), 27, INK, .05, .05, .03)
            p.stroke(curve(l, 40), 12, WHT, .05, .05, .03)
        for a in (1.05, 1.95):
            e = polar(q, a, 84 - s)
            p.stroke([q, polar(q, a + .2, 44), e], 24, INK, .05, .08)
            p.stroke([q, polar(q, a + .2, 44), polar(q, a, 78 - s)], 10, COL, .05, .08)
        p.blot(q, 25, INK, .06)
        p.blot((q[0] - 2, q[1] - 2), 14, WHT, .06)
    return p


BOOK = {
    "chalk": (chalk, 3, 3, True),
    "dab": (dab, 1, 3, True),
    "crayon": (small(crayon, .6), 3, 1, False),
    "snap": (snap, 4, 2, True),
    "mock": (small(mock, .5), 3, 1, False),
    "wad": (small(wad, .5), 3, 1, False),
    "stomp": (small(stomp, .65), 4, 1, False),
    "duck": (small(duck, .5), 7, 1, False),
    "egg": (small(egg, .5), 4, 1, False),
    "feather": (small(feather, .6), 3, 1, False),
    "brolly": (small(brolly, .6), 5, 1, False),
    "ping": (small(ping, .5), 3, 2, False),
    "slab": (small(stone, .55), 2, 2, False),
    "notch": (small(tally, .5), 4, 1, False),
    "top": (small(top, .5), 4, 1, False),
    "shade": (small(shade, .6), 2, 1, False),
    "piano": (small(piano, .72), 5, 1, False),
    "key": (small(key, .4), 2, 1, False),
    "note": (small(note, .45), 3, 1, False),
    "rocket": (small(rocket, .5), 5, 1, False),
    "spark": (small(spark, .5), 3, 3, False),
    "rope": (small(rope, .8), 1, 2, True),
    "wrap": (small(wrap, .5), 2, 2, False),
}
