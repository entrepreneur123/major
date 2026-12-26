"""드라이버: rubber and speed. Everything is dragged ALONG the way: a wide dry brush pulled fast, heavy where the tyre
bites, torn where it slips, with uneven gaps. Never two lines side by side."""
from brush import *

TINT = (75, 93, 0)
FAST = [(0, .02), (.12, .3), (.5, .8), (.86, 1), (1, .7)]                         # thin far behind, heavy at the front


def drag(p, pts, w, col=INK, dry=.5, tines=2, tail=.5, press=None):
    p.stroke(pts, w, col, press=press or FAST, rough=.06, dry=dry, tines=tines, tail=tail)


def gaps(p, x0, x1, m, h, n, w0, w1, lean=.5):
    """What the tread leaves out: slanted bites across the way, unevenly spaced, no two as wide."""
    x = x0
    for _ in range(n):
        x += (x1 - x0) / n * p.rng.uniform(.35, 1.7)
        if x > x1:
            break
        w = p.rng.uniform(w0, w1)
        a = m - h * p.rng.uniform(.1, .62)
        b = m + h * p.rng.uniform(.1, .62)
        s = h * lean * p.rng.uniform(.5, 1.3)
        p.poly([(x + s * .5, a), (x + w + s * .5, a + p.rng.uniform(-2, 2)), (x + w * .5 - s * .5, b), (x - s * .5 - w * .2, b)], OFF)


def lanes(p, x0, x1, y0, y1, n, w0, w1):
    for _ in range(n):
        y = p.rng.uniform(y0, y1)
        a = x0 + (x1 - x0) * p.rng.uniform(0, .6)
        b = a + (x1 - x0) * p.rng.uniform(.14, .42)
        p.stroke([(a, y), ((a + b) / 2, y + p.rng.uniform(-2, 2)), (b, y + p.rng.uniform(-3, 3))], p.rng.uniform(w0, w1), OFF, .2, .4, n=40)


def crumb(p, q, a, r, fill=INK, lw=0):
    """A scrap of rubber: a fat comma."""
    d = (math.cos(a), math.sin(a))
    n = (-d[1], d[0])
    P = [(q[0] + d[0] * r * x + n[0] * r * y, q[1] + d[1] * r * x + n[1] * r * y) for x, y in ((-1.2, -.1), (-.3, -.62), (.8, -.5), (1.1, .2), (.3, .66), (-.4, .32))]
    p.poly_ink(P, fill, lw or 1)


def wisp(p, q, l, h, w, fill=None, dry=.3, e=1):
    """Smoke is one pull of the brush: thin out of the pipe, swelling as it lifts, and it tears off where it
    is slowest. q = its foot, l along the way, h up; e = which way it goes."""
    P = [(q[0] + e * l * a, q[1] - h * b) for a, b in ((0, 0), (.32, .02), (.62, .12), (.84, .34), (.95, .64), (1, 1))]
    p.stroke(P, w, INK, press=[(0, .1), (.25, .4), (.55, .95), (.78, 1), (.93, .7), (1, .3)], rough=.09, dry=dry, tines=3, tail=.3)
    if fill:
        p.stroke(P[1:-1], w * .5, fill, press=[(0, .1), (.4, .7), (.75, 1), (1, .3)], rough=.09, dry=dry * .4)


def hit(f, v):
    """a bumper: everything is behind it, long and flat, and one blunt bow in front. It lands · shoves · goes on · breaks"""
    p = Page(430, 270, 40 * v + f, (212, 135))
    x, y = p.c
    s = -1 if v else 1

    def q(a, b):
        return (x + a, y + b * s)
    if f == 0:
        p.stroke([q(-14, -58), q(26, -30), q(32, 6), q(12, 60)], 52, INK, .16, .2, .05)
        p.stroke([q(-4, -40), q(22, -22), q(26, 6), q(12, 42)], 25, WHT, .2, .25, .05)
        drag(p, [q(-112, 10), q(-60, 6), q(-8, 4)], 30)
    elif f in (1, 2):
        g = f - 1
        o = 22 * g
        for yy, a, b, w, c in ((-44, 176, 6, 25, INK), (2, 204, -6, 44, INK), (46, 128, 2, 19, INK)):
            drag(p, [q(-a + 24 * g, yy * .8 + 6), q(-(a + b) * .5 + o, yy + 2), q(-b + o - 26 * g, yy)], w - 9 * g, c, .5 + .4 * g, 3)
        if g == 0:
            drag(p, [q(-150, 4), q(-70, 3), q(0, 0)], 17, COL, .2)
            drag(p, [q(-96, -42), q(-50, -44), q(-6, -44)], 9, COL, .2)
        else:
            drag(p, [q(-110, 6), q(-50, 3), q(0, 2)], 13, COL, .5)
        p.stroke([q(-26 + o, -92 - 8 * g), q(38 + o, -58), q(52 + o, 8), q(18 + o, 90 + 6 * g)], 64 - 16 * g, INK, .14, .2, .05, dry=.3 * g)
        p.stroke([q(-10 + o, -72 - 6 * g), q(34 + o, -46), q(44 + o, 6), q(18 + o, 66)], 36 - 13 * g, COL if g == 0 else WHT, .16, .24, .05)
        if g == 0:
            p.stroke([q(24, -48), q(50, -16), q(50, 18)], 11, WHT, .3, .5)
        for a, r0, r1, w in ((-.62, 92, 142, 21), (-.3, 96, 120, 11), (.74, 90, 108, 15)):
            p.dash(a * s, r0 + o, r1 + 30 * g, w - 4 * g, INK, head=.06, tail=.9, dry=.4 * g)
    elif f == 3:
        p.stroke([q(16, -106), q(66, -80), q(82, -36)], 25, INK, .16, .5, dry=.9, tines=3)
        p.stroke([q(82, 34), q(64, 76), q(34, 100)], 29, INK, .4, .3, dry=.9, tines=2)
        p.stroke([q(76, 40), q(62, 70)], 11, WHT, .3, .4)
        for yy, a, b, w, c in ((-40, 96, 20, 13, INK), (6, 128, -8, 20, INK), (44, 70, 14, 10, COL)):
            drag(p, [q(-a, yy), q(-(a + b) * .5, yy), q(-b, yy)], w, c, 1, 3)
        crumb(p, q(120, -10), .3, 10)
        crumb(p, q(112, 52), 1.1 * s, 12, COL, 4)
        p.dash(-.62 * s, 138, 168, 9, INK, dry=.7)
    else:
        drag(p, [q(-74, -34), q(-20, -36)], 8, INK, 1, 0)
        drag(p, [q(-40, 10), q(26, 8)], 11, INK, 1, 0)
        crumb(p, q(148, -30), 1.0, 8)
        crumb(p, q(136, 66), .2, 9, COL, 4)
        p.stroke([q(92, -66), q(104, -44)], 10, INK, .3, .5, dry=1)
    return p


def swing(f, v):
    """the tyre swung round: its tread is printed on the air, wide open at first, then slipping (outer edge up)"""
    p = Page(384, 100, 200 + 40 * v + f)
    L, m = 384, 50
    if f == 0:
        pr = [(0, .04), (.14, .28), (.45, .76), (.86, 1), (.96, .92), (1, .5)]
        p.stroke([(3, m), (L * .5, m), (L - 4, m)], 88, INK, press=pr, rough=.05, one=.6)
        p.stroke([(L * .2, m - 4), (L * .6, m - 5), (L * .93, m - 4)], 40, COL, press=pr, rough=.06, one=.4)
        gaps(p, L * .3, L * .93, m + 30, 26, 8, 4, 10, .8)
        p.stroke([(L * .4, m - 17), (L * .66, m - 20), (L * .9, m - 18)], 8, WHT, .5, .2)
    elif f == 1:
        pr = [(0, .03), (.2, .3), (.5, .76), (.9, 1), (1, .5)]
        p.stroke([(3, m), (L * .5, m), (L - 4, m)], 84, INK, press=pr, rough=.07, one=.6, dry=.5, tines=0)
        p.stroke([(L * .4, m - 10), (L * .7, m - 12), (L * .93, m - 10)], 22, COL, press=pr, rough=.08)
        gaps(p, L * .16, L * .95, m + 25, 36, 9, 7, 17, .9)
        lanes(p, 0, L, m - 6, m + 22, 6, 2.6, 7)
    elif f == 2:
        p.stroke([(L * .3, m - 20), (L * .66, m - 22), (L * .97, m - 20)], 34, INK, press=FAST, rough=.09, dry=1)
        p.stroke([(L * .56, m - 12), (L * .88, m - 14)], 10, COL, .5, .4, .1)
        for x, w in ((.46, 20), (.59, 34), (.76, 26), (.9, 17)):                 # what is left of the tread: loose blocks
            crumb(p, (L * x, m + p.rng.uniform(10, 26)), p.rng.uniform(-.5, .3), w * .42)
    else:
        p.stroke([(L * .7, m - 28), (L * .85, m - 30), (L * .98, m - 28)], 14, INK, press=FAST, dry=1)
        crumb(p, (L * .82, m + 6), .3, 7)
        crumb(p, (L * .94, m + 20), -.5, 9, COL, 4)
    return p


def skid(f, v):
    """THE TYRE MARK: one wide dry brush dragged along the way. It bites, slips, bites again: long tears, the ends in
    hairs, never the same twice (four of them). It dries and falls to pieces from behind"""
    p = Page(460, 66, 500 + 40 * v + f)
    L, m = 460, 33
    # (from, to, how wide, off the middle)
    B = (((.0, .47, .9, 3), (.36, .84, 1, -4), (.74, 1, .6, 5)), ((.03, .3, .56, -6), (.2, .9, 1, 3), (.84, 1, .4, -5)),
         ((.0, .62, 1, -2), (.5, .78, .5, 9), (.66, 1, .84, -4)), ((.05, .4, .74, 6), (.3, .56, .5, -8), (.5, 1, 1, 2)))[v]
    n = [0]
    for a, b, w, o in B:
        a2 = a + (b - a) * (0, .16, .46)[f]
        x0, x1 = 4 + (L - 8) * a2, 4 + (L - 8) * b
        y = m + o
        p.stroke([(x0, y + p.rng.uniform(-4, 4)), ((x0 + x1) / 2, y + p.rng.uniform(-4, 4)), (x1, y + p.rng.uniform(-3, 3))],
                 46 * w * (1, .9, .62)[f], INK, press=[(0, .1), (.14, .7), (.4, .95), (.72, .8), (.93, .9), (1, .3)], rough=.09, dry=(.5, .9, 1)[f], tines=3, tail=.4)
    lanes(p, 0, L, m - 16, m + 18, (7, 12, 8)[f], 2.2, (5.5, 8, 7)[f])
    gaps(p, 0, L, m, 30, (5, 8, 6)[f], 3, (9, 18, 26)[f], 1.1)
    if f == 0:
        a, b, w, o = B[1]
        p.stroke([(L * (a + .1), m + o - 3), (L * (b - .08), m + o - 2)], 7, COL, .4, .6, .1, dry=.6)
    return p


def wind(f, v):
    """HELD: the wind off his back (the head of it at the right): ONE rag that is torn along its way, and a flick that
    leaves it at an angle: never lanes side by side"""
    p = Page(330, 120, 700 + f)
    A = (((8, 58), (150, 50), (326, 62), 34), ((40, 72), (180, 66), (322, 56), 41), ((2, 52), (140, 66), (310, 60), 30))[f]
    B = (((196, 84), (252, 96), (318, 88), 14, COL), ((96, 36), (170, 26), (262, 38), 13, COL), ((214, 30), (262, 22), (312, 36), 17, INK))[f]
    p.stroke(A[:3], A[3], INK, press=[(0, .04), (.2, .3), (.5, .85), (.85, 1), (1, .5)], rough=.1, dry=.75, tines=3, tail=.6)
    p.stroke([(A[0][0] + 150, A[1][1] + 3), (A[1][0] + 100, A[1][1] + 6), (A[2][0] - 26, A[2][1])], A[3] * .34, COL, .5, .3, dry=.3)
    p.stroke(B[:3], B[3], B[4], .6, .3, .1, dry=.6)
    return p


def fumes(f, v):
    """EXHAUST, blown to +x (away from the car): a hot flat jet; it lifts and tears off; nothing round in it"""
    p = Page(330, 210, 800 + 40 * v + f, (56, 120), 100)
    x, y = p.c
    if f == 0:
        drag(p, [(x + 128, y - 16), (x + 60, y - 4), (x - 4, y)], 42, INK, .4, 3)
        drag(p, [(x + 78, y - 7), (x + 40, y - 3), (x + 4, y - 1)], 18, WHT, .1, 0)
        drag(p, [(x + 92, y + 14), (x + 50, y + 12), (x + 20, y + 10)], 12, INK, .6, 0)
    elif f == 1:
        wisp(p, (x + 6, y + 2), 178, 62, 42, WHT, .3)
        wisp(p, (x + 22, y + 14), 96, 34, 22, COL, .3)
        drag(p, [(x + 236, y - 26), (x + 206, y - 18), (x + 168, y - 12)], 13, INK, .8, 2)
    elif f == 2:
        wisp(p, (x + 60, y - 14), 158, 66, 33, WHT, .8)
        wisp(p, (x + 40, y + 6), 78, 30, 14, None, .8)
        drag(p, [(x + 260, y - 46), (x + 236, y - 38), (x + 212, y - 34)], 10, INK, .9, 0)
        crumb(p, (x + 26, y + 12), .2, 7)
    elif f == 3:
        p.stroke([(x + 112, y - 38), (x + 166, y - 50), (x + 204, y - 74), (x + 222, y - 98)], 19, INK, .5, .5, dry=.9, tines=3)
        p.stroke([(x + 70, y - 14), (x + 100, y - 24), (x + 112, y - 36)], 9, INK, .5, .5, dry=.9)
    else:
        p.stroke([(x + 176, y - 74), (x + 206, y - 90), (x + 212, y - 102)], 10, INK, .5, .5, dry=1)
        p.stroke([(x + 112, y - 46), (x + 132, y - 54)], 5, INK, .4, .6, dry=.9)
    return p


def boot(f, v):
    """the kick on the tyre: rubber gives and springs back: a fat dent of a stroke round the boot, the rest thrown BACK"""
    p = Page(260, 256, 1000 + 40 * v + f, (152, 132))
    x, y = p.c
    if f == 0:
        p.stroke([(x + 4, y - 48), (x + 26, y - 20), (x + 26, y + 16), (x + 6, y + 46)], 32, INK, .3, .3)
        p.dash(3.0, 14, 74, 30, INK, head=.1, tail=.85)
    elif f == 1:
        p.stroke([(x - 18, y - 84), (x + 28, y - 44), (x + 32, y + 24), (x - 6, y + 80)], 34, INK, .3, .35, dry=.4)
        p.stroke([(x + 4, y - 58), (x + 28, y - 30), (x + 28, y + 18)], 13, COL, .3, .4)
        for a, r0, r1, w, c in ((2.36, 30, 104, 30, INK), (2.96, 24, 138, 40, INK), (3.62, 32, 92, 23, INK), (3.2, 30, 78, 14, WHT)):
            p.dash(a, r0, r1, w, c, head=.1, tail=.85, dry=.2 if c == INK else 0)
    elif f == 2:
        p.stroke([(x + 6, y - 92), (x + 40, y - 54), (x + 46, y - 12)], 17, INK, .3, .5, dry=.9)
        for a, r0, r1, w, c in ((2.32, 78, 122, 17, INK), (2.98, 86, 146, 23, INK), (3.66, 66, 108, 12, COL)):
            p.dash(a, r0, r1, w, c, head=.12, tail=.8, dry=.7)
        crumb(p, (x - 60, y + 40), .6, 10)
    else:
        for a, r0, r1, w in ((2.28, 112, 134, 8), (3.0, 122, 144, 10)):
            p.dash(a, r0, r1, w, INK, head=.2, tail=.7, dry=.8)
        crumb(p, (x - 82, y + 52), 1.2, 7)
    return p


def start(f, v):
    """setting off to +x (thrown back): his shoes spin before they grip: two black licks of rubber and a puff"""
    p = Page(260, 130, 1200 + 40 * v + f, (170, 92), 50)
    x, y = p.c
    if f == 0:
        drag(p, [(x - 74, y + 6), (x - 34, y + 7), (x + 10, y + 5)], 17, INK, .5)
        p.dash(math.radians(196), 26, 84, 21, INK, head=.1, tail=.85, dry=.4)
        p.dash(math.radians(214), 34, 62, 12, COL, head=.1, tail=.85)
    elif f == 1:
        drag(p, [(x - 104, y + 8), (x - 60, y + 6), (x - 14, y + 7)], 12, INK, 1)
        wisp(p, (x - 26, y + 4), 96, 46, 29, WHT, .3, -1)
        wisp(p, (x - 60, y + 6), 66, 18, 13, COL, .4, -1)
        crumb(p, (x - 134, y - 6), .4, 6)
    else:
        p.stroke([(x - 62, y - 16), (x - 98, y - 26), (x - 120, y - 44), (x - 128, y - 62)], 14, INK, .5, .5, dry=.9, tines=2)
        p.stroke([(x - 128, y - 14), (x - 146, y - 20)], 5, INK, .4, .6, dry=.8)
        crumb(p, (x - 60, y + 2), 1.0, 5)
    return p


def stop(f, v):
    """braking (pushed to +x): he slides on his heels: one long torn mark behind, the dust piles up in front"""
    p = Page(270, 130, 1300 + 40 * v + f, (122, 96), 50)
    x, y = p.c
    if f == 0:
        drag(p, [(x - 104, y + 4), (x - 50, y + 6), (x + 24, y + 4)], 19, INK, .6)
        p.dash(-.2, 34, 82, 22, INK, head=.1, tail=.85, dry=.3)
        p.dash(-.72, 34, 58, 12, COL, head=.1, tail=.85)
    elif f == 1:
        drag(p, [(x - 78, y + 5), (x - 30, y + 6), (x + 14, y + 5)], 12, INK, 1)
        gaps(p, x - 70, x + 10, y + 5, 12, 4, 4, 11, .8)
        wisp(p, (x + 14, y + 2), 82, 44, 27, WHT, .3)
        wisp(p, (x + 62, y + 4), 58, 20, 13, None, .5)
        crumb(p, (x + 122, y - 4), .5, 6)
    else:
        drag(p, [(x - 34, y + 5), (x + 4, y + 5)], 6, INK, 1, 0)
        p.stroke([(x + 46, y - 18), (x + 80, y - 28), (x + 102, y - 44), (x + 110, y - 60)], 13, INK, .5, .5, dry=.9, tines=2)
        p.stroke([(x + 108, y - 16), (x + 126, y - 24)], 5, INK, .4, .6, dry=.8)
    return p


def kept(k, fn):
    """The page is kept at k of its size: it is never shown bigger than that."""
    def small(f, v):
        p = fn(f, v)
        p.w, p.h = round(p.w * k), round(p.h * k)
        p.im = p.im.resize((p.w * SS, p.h * SS), Image.LANCZOS)
        p.c, p.r = (p.c[0] * k, p.c[1] * k), p.r * k
        return p
    return small


BOOK = {
    "hit": (kept(.8, hit), 5, 2, False),
    "swing": (kept(.9, swing), 4, 1, True),
    "skid": (kept(.8, skid), 3, 4, True),
    "wind": (kept(.7, wind), 3, 1, True),
    "fumes": (kept(.8, fumes), 5, 1, False),
    "boot": (kept(.8, boot), 4, 1, False),
    "start": (start, 3, 2, False),
    "stop": (stop, 3, 2, False),
}
