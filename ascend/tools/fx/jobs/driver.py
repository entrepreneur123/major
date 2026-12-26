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


def rag(p, q, l, rise, w, fill=None, dry=.5, e=1):
    """Hot air and burnt rubber: a flat rag that is pulled off along the way, lifts a little and tears open at its far
    end. q = its foot, l along the way, rise up; e = which way it goes."""
    P = [(q[0] + e * l * a, q[1] - rise * b) for a, b in ((0, 0), (.3, -.06), (.62, .3), (1, 1))]
    p.stroke(P, w, INK, press=[(0, .25), (.14, .8), (.4, 1), (.7, .8), (1, .2)], rough=.12, dry=dry, tines=4, tail=.7)
    if fill:
        p.stroke([(P[0][0] + e * l * .1, P[0][1]), P[1], (P[2][0], P[2][1] + 1)], w * .46, fill, press=[(0, .4), (.4, 1), (1, .1)], rough=.14, dry=dry * .5)


def spray(p, c, a0, a1, r0, r1, n, w, col=INK, dry=.3):
    """Grit off a spinning wheel: thrown low, all of it to one side, the long ones low and the short ones high."""
    for i in range(n):
        u = (i + p.rng.uniform(-.3, .3)) / max(1, n - 1)
        k = 1 - .62 * u
        p.dash(a0 + (a1 - a0) * u, r0 * p.rng.uniform(.8, 1.3), r0 + (r1 - r0) * k * p.rng.uniform(.8, 1.1), w * (1 - .45 * u) * p.rng.uniform(.7, 1.2), col, head=.12, tail=.85, dry=dry, c=c)


def lug(p, x, y, l, w, lean, col=INK, dry=0.0, core=None):
    """One block of the tread, pressed on: broad, slanted, cut off flat at the rib and at the shoulder. (x, y) = its end
    at the rib, l = how far it reaches out (its sign says to which side), lean = how far the shoulder hangs back."""
    R = p.rng.uniform
    P = [(x + R(-2, 2), y), (x - lean * .4, y + l * .5), (x - lean, y + l)]
    p.stroke(P, w, col, press=[(0, .86), (.2, 1), (.8, .98), (1, .9)], rough=.07, dry=dry, tail=.5, n=40)
    if core:
        p.stroke([(x - lean * .14, y + l * .2), (x - lean * .46, y + l * .55), (x - lean * .82, y + l * .84)], w * .56, core, press=[(0, .5), (.3, 1), (.8, .8), (1, .3)], rough=.12, n=32)


def hit(f, v):
    """run over: the tyre's own print goes ALONG the blow, right through whoever stands there: two rows of broad slanted
    blocks that bite into each other, heaviest in front, slipping and dry behind. It bites · the whole print · it slips on ·
    the blocks fly · crumbs"""
    p = Page(440, 280, 40 * v + f, (222, 140))
    x, y = p.c
    s = -1 if v else 1
    R = p.rng.uniform
    #      where, how far out, how wide · of the one row, then of the other: they stand between each other
    A = ((112, 70, 50), (57, 69, 37), (11, 65, 38), (-38, 60, 30), (-76, 46, 24), (-122, 26, 15))
    B = ((84, 63, 43), (30, 67, 41), (-15, 60, 31), (-84, 44, 22), (-108, 28, 13))
    if f == 0:
        # the first pair bites, pressed twice as broad, the next one is just coming
        lug(p, x + 52, y - 5 * s, -74 * s, 58, 34, core=WHT)
        lug(p, x + 26, y + 6 * s, 70 * s, 52, 34, core=WHT)
        lug(p, x - 22, y - 5 * s, -56 * s, 30, 28, dry=.4)
        p.dash(-.3 * s, 84, 122, 22, INK, head=.14, tail=.82)
    elif f in (1, 2):
        g = f - 1
        o = 30 * g
        for row, side in ((A, -s), (B, s)):
            for i, (a, l, w) in enumerate(row):
                if g and i > 3:
                    break
                hot = a > -50
                lug(p, x + a * (1 + .1 * g) + o, y + side * (5 + 3 * g), side * (l + R(-4, 4)), w * (1 - .26 * g), l * .5, INK,
                    (.12 if hot else .8) + .55 * g, (WHT if a > 80 and not g else COL) if hot else None)
        # what it tears off in front: three licks of rubber, no two alike
        for a, r0, r1, w in ((-.4, 158, 204, 25), (.02, 140, 176, 18), (.46, 140, 172, 12)):
            p.dash(a * s, r0 + o * .7, r1 + o * .8, w - 8 * g, INK, head=.14, tail=.82, dry=.3 + .5 * g)
    elif f == 3:
        # the print comes apart: every block goes its own way
        for a, r, l, w, le, c, k in ((-.46, 128, -42, 28, 26, INK, COL), (.4, 132, 40, 27, 14, INK, WHT), (-1.2, 88, -30, 21, 22, INK, None), (1.25, 92, 30, 20, 4, INK, COL), (2.66, 84, 24, 17, 18, INK, None), (-2.5, 96, -18, 13, 14, INK, None)):
            q = polar((x, y), a * s, r)
            lug(p, q[0], q[1], l * s, w, le, c, .5, k)
        crumb(p, (x + 180, y + 40 * s), 1.2, 10, COL, 4)
    else:
        crumb(p, (x + 190, y - 34 * s), 1.0, 9)
        crumb(p, (x + 172, y + 64 * s), .2, 9, COL, 4)
        lug(p, x + 142, y - 74 * s, -16 * s, 13, 8, INK, .7)
        lug(p, x + 96, y + 84 * s, 15 * s, 11, 9, INK, .7)
    return p


def torn(p, x, m, h, deep):
    """The front of a band of rubber is torn off, not cut: four or five bites of very different depth."""
    y = m - h / 2
    while y < m + h / 2:
        w = h * p.rng.uniform(.1, .3)
        l = deep * p.rng.uniform(.2, 1.3)
        p.poly([(x + 9, y), (x - l * .5, y + w * .2), (x - l, y + w * .55), (x - l * .3, y + w * .9), (x + 9, y + w)], OFF)
        y += w * p.rng.uniform(1.0, 1.7)


def swing(f, v):
    """the tyre swung round: its tread is printed on the air, broad slanted blocks with the paper between them; then it
    slips, then only loose blocks are left (outer edge up)"""
    p = Page(384, 100, 200 + 40 * v + f)
    L, m = 384, 50
    if f == 0:
        pr = [(0, .04), (.14, .28), (.45, .76), (.86, 1), (.96, .96), (1, .8)]
        p.stroke([(3, m), (L * .5, m), (L - 6, m)], 88, INK, press=pr, rough=.05, one=.6)
        p.stroke([(L * .24, m - 9), (L * .6, m - 11), (L * .95, m - 10)], 36, COL, press=pr, rough=.09, one=.4)
        gaps(p, L * .26, L * .97, m + 9, 44, 9, 6, 13, .62)
        p.stroke([(L * .3, m - 38), (L * .62, m - 40), (L * .95, m - 38)], 9, INK, .5, .1)     # the shoulder holds it together
        torn(p, L - 6, m, 88, 17)
    elif f == 1:
        pr = [(0, .03), (.2, .3), (.5, .76), (.9, 1), (1, .7)]
        p.stroke([(3, m), (L * .5, m), (L - 6, m)], 84, INK, press=pr, rough=.07, one=.6, dry=.5)
        p.stroke([(L * .44, m - 14), (L * .7, m - 16), (L * .93, m - 14)], 20, COL, press=pr, rough=.1)
        gaps(p, L * .14, L * .96, m + 9, 46, 9, 12, 25, .7)
        lanes(p, 0, L, m - 6, m + 26, 5, 2.6, 7)
        torn(p, L - 6, m, 84, 34)
    elif f == 2:
        p.stroke([(L * .34, m - 24), (L * .66, m - 27), (L * .97, m - 25)], 24, INK, press=FAST, rough=.09, dry=1)
        for x, w, c in ((.44, 15, None), (.57, 24, COL), (.72, 20, None), (.88, 25, COL)):                 # what is left of the tread: loose blocks
            lug(p, L * x, m + p.rng.uniform(-6, 0), p.rng.uniform(24, 34), w, p.rng.uniform(12, 24), INK, .5, c)
    else:
        p.stroke([(L * .7, m - 30), (L * .85, m - 32), (L * .98, m - 30)], 11, INK, press=FAST, dry=1)
        lug(p, L * .8, m - 4, 17, 13, 12, INK, .6)
        lug(p, L * .94, m + 6, 20, 15, 6, INK, .4, COL)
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
    """EXHAUST, blown to +x (away from the car): a hot flat jet; it stretches, lifts and tears into rags of its own way"""
    p = Page(330, 210, 800 + 40 * v + f, (56, 120), 100)
    x, y = p.c
    if f == 0:
        drag(p, [(x + 128, y - 16), (x + 60, y - 4), (x - 4, y)], 42, INK, .4, 3)
        drag(p, [(x + 78, y - 7), (x + 40, y - 3), (x + 4, y - 1)], 18, WHT, .1, 0)
        drag(p, [(x + 92, y + 14), (x + 50, y + 12), (x + 20, y + 10)], 12, INK, .6, 0)
    elif f == 1:
        rag(p, (x + 10, y - 4), 188, 34, 40, WHT, .4)
        rag(p, (x + 30, y + 16), 112, 8, 19, COL, .5)
        rag(p, (x + 96, y - 34), 92, 26, 14, None, .7)
    elif f == 2:
        rag(p, (x + 78, y - 22), 160, 40, 30, WHT, .9)
        rag(p, (x + 58, y + 10), 82, 4, 13, None, .9)
        rag(p, (x + 128, y - 56), 80, 24, 12, COL, .8)
        crumb(p, (x + 34, y + 12), .2, 7)
    elif f == 3:
        rag(p, (x + 138, y - 44), 104, 30, 15, None, 1)
        rag(p, (x + 88, y - 2), 52, 4, 8, None, 1)
        rag(p, (x + 186, y - 76), 46, 16, 7, None, 1)
    else:
        rag(p, (x + 186, y - 66), 54, 16, 7, None, 1)
        rag(p, (x + 128, y - 10), 26, 2, 4, None, 1)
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
        for q in (-.95, -.5, -.12, .42):                                         # the tread shows where it gives
            t = q + p.rng.uniform(-.08, .08)
            p.stroke([polar((x - 22, y), t - .1, 34), polar((x - 22, y), t + .06, 88)], p.rng.uniform(5, 10), OFF, .1, .1, n=24)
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
    """setting off to +x (thrown back): his shoes spin before they grip: a black lick of rubber on the floor and what the
    tread throws out behind, low and flat"""
    p = Page(260, 130, 1200 + 40 * v + f, (170, 92), 50)
    x, y = p.c
    if f == 0:
        drag(p, [(x - 82, y + 6), (x - 34, y + 7), (x + 10, y + 5)], 18, INK, .6, 3)
        gaps(p, x - 60, x + 2, y + 6, 11, 4, 4, 8, .9)
        spray(p, (x - 12, y + 1), math.radians(188), math.radians(226), 14, 84, 4, 20)
        p.dash(math.radians(200), 26, 58, 9, COL, head=.15, tail=.8, c=(x - 12, y))
    elif f == 1:
        drag(p, [(x - 112, y + 7), (x - 66, y + 6), (x - 16, y + 7)], 12, INK, 1)
        spray(p, (x - 22, y), math.radians(190), math.radians(232), 46, 112, 4, 15, INK, .8)
        lug(p, x - 96, y - 28, -13, 13, 9, INK, .4)
        lug(p, x - 60, y - 40, -10, 10, 4, INK, 0, COL)
        crumb(p, (x - 134, y - 12), .4, 6)
    else:
        drag(p, [(x - 118, y + 7), (x - 84, y + 6), (x - 52, y + 7)], 5, INK, 1, 0)
        p.dash(math.radians(202), 104, 132, 7, INK, dry=.9)
        lug(p, x - 122, y - 32, -9, 9, 6, INK, .6)
        crumb(p, (x - 78, y - 2), 1.0, 6)
        crumb(p, (x - 146, y - 4), .2, 4)
    return p


def stop(f, v):
    """braking (pushed to +x): he slides on his heels: one long mark with the tread in it, and the grit is ploughed up in
    front of him, steep and short"""
    p = Page(270, 130, 1300 + 40 * v + f, (122, 96), 50)
    x, y = p.c
    if f == 0:
        drag(p, [(x - 106, y + 4), (x - 50, y + 6), (x + 26, y + 4)], 21, INK, .5, 3)
        gaps(p, x - 74, x + 14, y + 5, 13, 5, 4, 9, .9)
        spray(p, (x + 22, y), -.2, -1.15, 12, 66, 4, 21)
        p.dash(-.42, 26, 50, 9, COL, head=.15, tail=.8, c=(x + 22, y))
    elif f == 1:
        drag(p, [(x - 92, y + 5), (x - 36, y + 6), (x + 18, y + 5)], 15, INK, .9)
        gaps(p, x - 80, x + 10, y + 5, 12, 5, 5, 11, .9)
        spray(p, (x + 26, y), -.16, -1.2, 40, 96, 4, 16, INK, .8)
        lug(p, x + 100, y - 32, -14, 13, -4, INK, .3)
        lug(p, x + 72, y - 54, -11, 10, 6, INK, 0, COL)
        crumb(p, (x + 126, y - 6), .5, 7)
    else:
        drag(p, [(x - 62, y + 5), (x - 20, y + 5), (x + 6, y + 5)], 7, INK, 1, 0)
        p.dash(-.24, 98, 124, 7, INK, dry=.9, c=(x + 20, y))
        lug(p, x + 118, y - 26, -9, 9, -5, INK, .6)
        crumb(p, (x + 84, y - 48), 1.0, 5)
        crumb(p, (x + 134, y - 2), .2, 5)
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
