"""요리사: cast iron. It lands flat and it RINGS: the air on both sides of the blow shivers in short fat bent strokes.
And what comes out of the pan: sauce that slaps up in tongues, steam that curls."""
from brush import *

TINT = (91, 58, 41)


def _shiver(p, c, r, a0, a1, w, col=INK, amp=3.0, waves=3.0, sq=1.0, dry=0.0, head=.3, tail=.55, ph=0.0, lean=0.0):
    """a piece of ringing: a bent stroke that trembles along its length"""
    pts = []
    for i in range(22):
        k = i / 21.0
        a = math.radians(a0 + (a1 - a0) * k)
        rr = r * (1 + lean * (k - .5)) + amp * math.sin(ph + k * waves * TAU) * math.sin(k * math.pi)
        pts.append((c[0] + math.cos(a) * rr, c[1] + math.sin(a) * rr * sq))
    p.stroke(pts, w, col, head, tail, .06, dry, n=110)


def hit(f, v):
    p = Page(360, 310, 40 * v + f, (170, 155))
    c = p.c
    x, y = c
    t = 10 if v else -8                             # the pan never comes in quite straight
    if f == 0:                                      # flat on: two fat strokes back to back, nothing between them
        _shiver(p, (x + 46, y), 40, 118 + t, 244 + t, 27, INK, 0, 1, head=.4, tail=.5)
        _shiver(p, (x - 34, y), 40, -74 + t, 66 + t, 38, INK, 0, 1, head=.4, tail=.5)
        _shiver(p, (x - 34, y), 41, -40 + t, 40 + t, 13, COL, 0, 1, head=.4, tail=.5)
    elif f == 1:                                    # it rings: near ones long and fat, far ones short, never the same on both sides
        _shiver(p, (x - 24, y), 88, -62 + t, 54 + t, 34, INK, 2.6, 3)
        _shiver(p, (x - 24, y), 88, -40 + t, 36 + t, 15, COL, 2.6, 2)
        _shiver(p, (x - 24, y), 136, -34 + t, 42 + t, 23, INK, 2.6, 3, ph=2)
        _shiver(p, (x - 24, y), 178, -22 + t, 10 + t, 13, INK, 2, 1)
        _shiver(p, (x + 26, y), 84, 130 + t, 238 + t, 28, INK, 2.6, 3, ph=1)
        _shiver(p, (x + 26, y), 132, 158 + t, 212 + t, 18, INK, 2.6, 2, ph=2)
    elif f == 2:                                    # the same iron a moment later: thinner, wider, still trembling
        _shiver(p, (x - 24, y), 100, -48 + t, 66 + t, 23, INK, 4.5, 4, ph=2, dry=.4)
        _shiver(p, (x - 24, y), 150, -40 + t, 26 + t, 17, COL, 4, 3, ph=1, dry=.3)
        _shiver(p, (x - 24, y), 190, -8 + t, 20 + t, 10, INK, 2, 1)
        _shiver(p, (x + 26, y), 96, 122 + t, 224 + t, 20, INK, 4.5, 4, ph=3, dry=.4)
        _shiver(p, (x + 26, y), 146, 164 + t, 200 + t, 12, INK, 3, 2, dry=.3)
    elif f == 3:
        for ox, r, a0, a1, w, col in ((-24, 116, -56, -14, 14, INK), (-24, 114, 16, 50, 12, INK), (-24, 172, -24, 8, 11, COL), (26, 112, 140, 172, 13, INK), (26, 108, 196, 226, 11, INK)):
            _shiver(p, (x + ox, y), r, a0 + t, a1 + t, w, col, 3, 1.5, dry=.5)
    else:
        for ox, r, a0, a1, w, col in ((-24, 134, -46, -28, 8, INK), (-24, 188, 6, 18, 7, COL), (26, 128, 152, 168, 7, INK)):
            _shiver(p, (x + ox, y), r, a0 + t, a1 + t, w, col, 1, 1)
    return p


# --- strokes along a path ------------------------------------------------------------------------------

def swing(f, v):
    """the rim of a pan went through here: it bends round in front and runs back in two lines, the lower one longer,
    nothing but a few dry hairs in the hollow · it comes apart · rags · crumbs"""
    L, H = 384, 108
    p = Page(L, H, 300 + 40 * v + f)
    m = H / 2
    d = 5 if v else 0
    if f == 0:
        # one stroke: in from far behind along the bottom, heavy round the front, back along the top and dry
        p.stroke([(4, m + 21), (L * .34, m + 33 - d), (L * .7, m + 35), (L * .9, m + 25), (L * .965, m - 2), (L * .9, m - 27), (L * .74, m - 35 + d), (L * .5, m - 29)],
                 27, INK, press=[(0, 0), (.2, .34), (.42, .72), (.6, 1), (.74, .8), (.88, .42), (1, 0)], rough=.09, dry=.5, n=130)
        p.stroke([(L * .3, m + 13), (L * .6, m + 13 - d), (L * .83, m + 5), (L * .885, m - 8)], 25, COL, press=[(0, 0), (.3, .4), (.72, 1), (1, .3)], rough=.09, dry=.5)
        p.stroke([(L * .5, m - 11 + d), (L * .66, m - 14), (L * .8, m - 13)], 7, INK, .55, .4, .1, dry=.6)
    elif f == 1:
        p.stroke([(L * .16, m + 28), (L * .5, m + 38 - d), (L * .8, m + 33), (L * .95, m + 12)], 21, INK, press=[(0, 0), (.3, .45), (.7, 1), (.92, .6), (1, .1)], rough=.12, dry=.7)
        p.stroke([(L * .96, m - 12), (L * .88, m - 31), (L * .7, m - 38 + d), (L * .52, m - 33)], 14, INK, press=[(0, .3), (.2, 1), (.6, .5), (1, 0)], rough=.12, dry=.7)
        p.stroke([(L * .38, m + 6), (L * .62, m + 4 + d), (L * .84, m - 3)], 12, COL, .6, .3, .12, dry=.7)
    elif f == 2:
        for i, (yy, x0, x1, w) in enumerate(((-37, .68, .96, 11), (3 + d, .5, .76, 9), (36, .4, .8, 15), (27, .84, .98, 8))):
            p.stroke([(L * x0, m + yy * .9), (L * (x0 + x1) / 2, m + yy), (L * x1, m + yy * .8)], w, COL if i == 1 else INK, .6, .34, .1, dry=.7)
    else:
        for i, (yy, x0, x1, w) in enumerate(((-34, .84, .97, 7), (8, .66, .76, 6), (35, .66, .84, 9))):
            p.stroke([(L * x0, m + yy), (L * x1, m + yy * .86)], w, COL if i == 1 else INK, .6, .36, .1, dry=.4)
    return p


# --- on a spot -------------------------------------------------------------------------------------------

def clang(f, v):
    """the pan goes down flat on the floor (drawn flat): iron rings out to its two sides, more to the one than to the other,
    the front stays open · near ones fat, far ones short · thinner, trembling · rags"""
    p = Page(380, 210, 400 + 40 * v + f, (190, 106))
    c = p.c
    q = .5
    s = -1 if v else 1
    # (where on the round, how long, how far out, width): 0 = to the side it rang the most
    def ring(at, span, r, w, col=INK, amp=0.0, waves=2.0, dry=0.0, lean=0.0):
        a = at if s > 0 else 180 - at
        _shiver(p, c, r, a - span / 2, a + span / 2, w, col, amp, waves, q, dry, .35, .5, lean=lean * s)
    if f == 0:
        ring(12, 138, 62, 25, lean=.1)
        ring(8, 84, 62, 9, COL, lean=.07)
        ring(193, 108, 60, 17, dry=.3)
        ring(100, 22, 78, 9)
    elif f == 1:
        ring(10, 136, 100, 23, amp=1.6, waves=3, dry=.4, lean=.2)
        ring(10, 88, 100, 10, COL, 1.6, 2, .4, lean=.14)
        ring(-2, 74, 140, 13, amp=1.6, dry=.3, lean=.06)
        ring(14, 26, 172, 8)
        ring(196, 108, 98, 16, amp=1.6, waves=3, dry=.5, lean=.1)
        ring(183, 50, 138, 10, amp=1.4)
        ring(116, 16, 116, 7)
    elif f == 2:
        ring(18, 112, 120, 13, amp=3, waves=4, dry=.7, lean=.2)
        ring(-4, 58, 158, 10, COL, 2.6, 3, .5, lean=.05)
        ring(14, 14, 180, 6)
        ring(200, 84, 118, 11, amp=3, waves=3, dry=.7, lean=.1)
        ring(180, 26, 154, 7, amp=1.5)
    elif f == 3:
        ring(30, 26, 134, 10, amp=3, waves=1.5, dry=.5)
        ring(-24, 24, 138, 9, amp=3, waves=1.5, dry=.5)
        ring(2, 18, 170, 8, COL, 2, 1)
        ring(202, 26, 132, 9, amp=3, waves=1.5, dry=.5)
    else:
        ring(26, 10, 152, 6)
        ring(-20, 8, 158, 5.5)
        ring(204, 9, 150, 5.5)
    return p


def _gush(p, x, y, pts, w, fill=COL, lw=5.5, glint=False, dry=0.0):
    """sauce thrown out of the pan in one go: heavy where it leaves, thin where it is torn off, bent over by its own weight"""
    q = [(x + a, y + b) for a, b in pts]
    pr = [(0, 0), (.07, .62), (.2, 1), (.42, .76), (.7, .42), (.9, .2), (1, 0)]
    p.stroke(q, w + 2 * lw, INK, press=pr, rough=.05, dry=dry)
    if fill != INK:
        c = curve(q, 60)[2:50]
        p.stroke([tuple(k) for k in c[::6]], w, fill, press=[(0, 0), (.08, .6), (.2, 1), (.42, .76), (.7, .46), (1, 0)], rough=.05)
    if glint:
        c = curve(q, 60)
        n = np.gradient(c, axis=0)
        n = np.c_[n[:, 1], -n[:, 0]] / np.maximum(np.hypot(n[:, 0], n[:, 1])[:, None], 1e-6)
        g = c[9:36] + n[9:36] * w * .2
        p.stroke([tuple(k) for k in g[::5]], max(5.0, w * .2), WHT, .4, .6)


def _drip(p, x, y, a, w, col=COL):
    """a drop on its way: a heavy round end and a thin tail"""
    d = (math.cos(a), math.sin(a))
    def one(g, c):
        p.stroke([(x - d[0] * (w * 2.6 + g), y - d[1] * (w * 2.6 + g)), (x - d[0] * w, y - d[1] * w), (x + d[0] * g * .3, y + d[1] * g * .3)], w + 2 * g, c, press=[(0, 0), (.35, .3), (.7, .95), (.88, 1), (1, .5)], rough=.03, n=50)
    if col != INK:
        one(4, INK)
    one(0, col)


def splash(f, v):
    """what was in the pan leaves it (the pan is the spot): a mouthful · one long tongue and two short ones · torn off · it falls"""
    p = Page(360, 280, 500 + 40 * v + f, (180, 214))
    x, y = p.c
    s = -1 if v else 1
    m = lambda q: [(a * s, b) for a, b in q]
    side = lambda a: a if s > 0 else math.pi - a
    if f == 0:
        _gush(p, x, y, m([(-26, 2), (-16, -28), (8, -58), (44, -72)]), 44)
        _gush(p, x, y, m([(22, 4), (40, -18), (66, -24)]), 30)
        _drip(p, x + 66 * s, y - 88, side(-.7), 9, INK)
    elif f == 1:
        _gush(p, x, y, m([(30, 4), (62, -30), (104, -40), (142, -14)]), 30)
        _gush(p, x, y, m([(-34, 8), (-22, -56), (14, -116), (66, -146), (118, -136)]), 46, glint=True)
        p.stroke([(x + a, y + b) for a, b in m([(-62, -2), (-8, 13), (62, 8)])], 13, INK, .4, .5)
        _drip(p, x + 146 * s, y - 116, side(.45), 13)
        _drip(p, x + 98 * s, y - 88, side(-.2), 8, INK)
        _drip(p, x - 58 * s, y - 84, side(-2.3), 10, INK)
        _drip(p, x - 84 * s, y - 36, side(-2.7), 7, COL)
    elif f == 2:
        _gush(p, x, y, m([(16, -74), (36, -128), (80, -150), (128, -134)]), 25, dry=.4)
        _gush(p, x, y, m([(66, -20), (104, -26), (138, 0)]), 15, INK, dry=.5)
        for dx, dy, w, col, a in ((158, -104, 12, COL, .8), (-58, -92, 11, COL, -2.4), (-116, -34, 10, INK, 2.5), (8, -52, 9, INK, -1.5), (34, -186, 8, INK, -1.1)):
            _drip(p, x + dx * s, y + dy, side(a), w, col)
    elif f == 3:
        for dx, dy, w, col, a in ((92, -146, 12, COL, .5), (152, -56, 11, COL, 1.2), (44, -108, 9, INK, 1.0), (-76, -72, 10, INK, 2.2), (-124, 2, 9, COL, 1.9), (120, -100, 7, INK, .9)):
            _drip(p, x + dx * s, y + dy, side(a), w, col)
    else:
        for dx, dy, w, a in ((104, -66, 8, 1.3), (158, 8, 7, 1.5), (-86, -14, 7, 1.8)):
            _drip(p, x + dx * s, y + dy, side(a), w, INK)
    return p


def _wisp(p, x, y, h, w, sway, col=INK, ph=0.0):
    """steam: one soft thread that swings over twice on its way up, thin where it starts and where it is lost"""
    pts = [(x + sway * math.sin(ph + i / 15.0 * 5.6) * (.35 + .65 * i / 15.0), y - h * i / 15.0) for i in range(16)]
    p.stroke(pts, w, col, press=[(0, .05), (.2, .5), (.5, 1), (.75, .72), (1, 0)], rough=.05, n=120)


def steam(f, v):
    """it stands over something hot, on and on (played round): two or three threads, each let go of a little higher every time"""
    p = Page(170, 210, 600 + f, (85, 192), 60)
    x, y = p.c
    k = f / 4.0
    _wisp(p, x - 24, y - 30 * k, 118 - 8 * f, 17 - f, 15, INK, TAU * k)
    _wisp(p, x + 26, y - 12 - 34 * ((k + .5) % 1), 92 - 5 * f, 14, -13, COL if f % 2 else INK, TAU * k + 1.5)
    _wisp(p, x + 2, y - 4 - 60 * ((k + .25) % 1), 54, 10, 8, INK if f % 2 else COL, TAU * k + 3)
    return p


def hiss(f, v):
    """cold iron on the fire: steam bursts out from under it to both sides, low and long, and rises off in rags"""
    p = Page(380, 250, 700 + 40 * v + f, (190, 172))
    x, y = p.c
    s = -1 if v else 1

    def curl(cx, cy, r, a0, a1, w, roll=.3, k=.86, white=True):
        """one roll of steam: paper white, and only the way the brush went round it: thick on the shoulder, open below"""
        if white:
            p.blot((x + cx * s, y + cy), r, WHT, .08, k)
        b0, b1 = (a0, a1) if s > 0 else (180 - a0, 180 - a1)
        pts = []
        for i in range(26):
            u = i / 25.0
            a = math.radians(b0 + (b1 - b0) * u)
            rr = r * (1.06 - roll * u ** 1.5)                   # (it rolls in)
            pts.append((x + cx * s + math.cos(a) * rr, y + cy + math.sin(a) * rr * k))
        p.stroke(pts, w, INK, press=[(0, .08), (.3, 1), (.62, .6), (1, 0)], rough=.12, dry=.4)

    if f == 0:
        # fat spits it out low, far to one side and a little to the other
        for x0, h0, x1, h1, w in ((26, 2, 146, -10, 20), (34, -14, 104, -34, 12), (-22, 3, -92, -2, 17), (-30, -10, -58, -24, 9)):
            p.stroke([(x + x0 * s, y + h0), (x + (x0 + x1) / 2 * s, y + (h0 + h1) / 2 - 7), (x + x1 * s, y + h1)], w, INK, .2, .75, .12, dry=.7)
        p.stroke([(x + 44 * s, y + 9), (x + 82 * s, y + 9), (x + 118 * s, y + 4)], 8, COL, .3, .7, .1, dry=.5)
        _drip(p, x + 122 * s, y - 52, -.8 if s > 0 else math.pi + .8, 7, INK)
        _wisp(p, x + 4 * s, y - 14, 40, 10, 7 * s, INK, 1.0)
    elif f == 1:
        # it rolls away along the floor: one great roll and a small one to the one side, one flat one to the other
        curl(58, -14, 24, 196, 352, 9)
        curl(112, -30, 41, 158, 512, 15, .62)
        # (the other side runs flat and low: two licks over each other, not a second wheel)
        p.stroke([(x - 40 * s, y - 2), (x - 74 * s, y - 27), (x - 118 * s, y - 25), (x - 158 * s, y - 4)], 15, INK, .3, 1, .12, dry=.5)
        p.stroke([(x - 62 * s, y + 7), (x - 98 * s, y - 6), (x - 132 * s, y + 5)], 8, INK, .3, .8, .12, dry=.6)
        p.stroke([(x + 96 * s, y + 10), (x + 134 * s, y + 7), (x + 172 * s, y + 9)], 8, COL, .3, .6, .12, dry=.6)
        for x0, h, a, w in ((-4, -26, 70, 14), (24, -44, 40, 9)):
            _wisp(p, x + x0 * s, y + h, a, w, 9 * s, INK, 1.0)
    elif f == 2:
        curl(128, -54, 32, 176, 500, 11, .66)
        p.stroke([(x - 78 * s, y - 28), (x - 112 * s, y - 50), (x - 156 * s, y - 38)], 10, INK, .3, 1, .12, dry=.6)
        p.stroke([(x + 128 * s, y - 8), (x + 160 * s, y - 10), (x + 180 * s, y - 8)], 6, COL, .3, .6, .12, dry=.6)
        _wisp(p, x + 6 * s, y - 60, 84, 12, -10 * s, INK, .4)
        _wisp(p, x - 40 * s, y - 40, 52, 8, 8 * s, COL, 2.0)
    elif f == 3:
        curl(124, -92, 18, 196, 380, 7)
        curl(-130, -82, 15, -10, -190, 6)
        _wisp(p, x - 2 * s, y - 98, 46, 8, 7 * s, INK, 1.2)
    else:
        curl(130, -118, 11, 200, 340, 5, white=False)
        curl(-136, -100, 8, -20, -160, 4.5, white=False)
    return p


def lift(f, v):
    """tossed: fat flies up after what was thrown (its feet are the spot): two torn strings of it, a long one and a short
    one, leaning over the same way, and drops ahead of them · the strings break · last drops"""
    p = Page(214, 290, 800 + 40 * v + f, (107, 248))
    x, y = p.c
    s = -1 if v else 1

    def string(q, w, col=COL, dry=.6):
        p.stroke([(x + a * s, y - b) for a, b in q], w, col, press=[(0, .05), (.12, .7), (.3, 1), (.55, .42), (.8, .6), (1, 0)], rough=.14, dry=dry)

    def drop(dx, dy, w, lean, col=COL):
        _drip(p, x + dx * s, y - dy, -math.pi / 2 + lean * s, w, col)
    if f == 0:
        string([(-46, 6), (-40, 60), (-18, 112), (22, 150)], 17)
        string([(24, 2), (34, 34), (52, 62)], 11, INK)
        drop(36, 178, 13, .5)
        drop(66, 98, 9, .45, INK)
        drop(-22, 164, 8, .1, INK)
    elif f == 1:
        string([(-26, 112), (-4, 150), (32, 178)], 9)
        string([(46, 66), (60, 84)], 6, INK)
        drop(50, 214, 12, .6)
        drop(80, 138, 8, .7, INK)
        drop(-22, 206, 8, .1, INK)
        drop(8, 100, 6, .3, INK)
    else:
        drop(62, 226, 9, .9)
        drop(88, 138, 6, 1.2, INK)
        drop(-22, 224, 6, 0, INK)
    return p


# --- on the floor, past him -----------------------------------------------------------------------------------

def start(f, v):
    """two round flat feet push off to +x: a pat for each, and crumbs · the pats thin · crumbs"""
    p = Page(210, 130, 2200 + 100 * v + f, (160, 92), 50)
    x, y = p.c
    if f == 0:
        p.stroke(ring_pts((x - 14, y + 2), 24, 60, 236, .5), 14, INK, .3, .5, dry=.2)
        p.stroke(ring_pts((x - 58, y - 8 + 8 * v), 20, 70, 240, .5), 11, INK, .3, .5, dry=.2)
        for a, r, k in ((3.28, 118, 10), (3.62, 104, 8), (4.1, 72, 6)):
            _drip(p, *polar((x, y), a, r), a, k, INK)
    elif f == 1:
        p.stroke(ring_pts((x - 26, y), 31, 90, 226, .52), 9, INK, .3, .6, dry=.5)
        p.stroke(ring_pts((x - 74, y - 10 + 8 * v), 25, 100, 232, .52), 7, COL, .3, .6, dry=.4)
        for a, r, k in ((3.3, 142, 8), (3.66, 126, 6.5), (4.05, 94, 5)):
            _drip(p, *polar((x, y), a, r), a, k, INK)
    else:
        p.stroke(ring_pts((x - 44, y - 2), 34, 120, 200, .52), 6, INK, .3, .6)
        for a, r, k in ((3.3, 154, 5.5), (3.6, 140, 4.5)):
            _drip(p, *polar((x, y), a, r), a, k, INK)
    return p


def stop(f, v):
    """he sits back on his heels, what is in the pan does not: heels drag, a spoonful goes on to +x · it falls · dots"""
    p = Page(250, 150, 2400 + 100 * v + f, (100, 110), 50)
    x, y = p.c
    s = 6 if v else 0
    if f == 0:
        p.stroke([(x - 66, y + 1), (x - 20, y + 5), (x + 12, y - 1)], 17, INK, .7, .18, .08, dry=.2)
        p.stroke([(x - 30, y + 17), (x + 10, y + 19), (x + 40, y + 12)], 12, INK, .7, .18, .08)
        p.stroke(ring_pts((x + 30, y - 4), 22, -70, 40, .7), 11, INK, .3, .5)
        p.stroke(ring_pts((x + 34, y - 8), 46, -58 + s, -4 + s, .7), 8, COL, .3, .5)
    elif f == 1:
        p.stroke([(x - 40, y + 4), (x + 2, y + 5)], 7, INK, .6, .3, .1, dry=.5)
        p.stroke(ring_pts((x + 36, y - 6), 40, -60, 30, .7), 8, INK, .3, .6, dry=.4)
        _drip(p, x + 112, y - 48 + s, -.35, 14)
        _drip(p, x + 78, y - 74 + s, -.8, 8, INK)
    else:
        p.stroke(ring_pts((x + 46, y - 8), 48, -34, 10, .7), 5.5, INK, .3, .6)
        _drip(p, x + 134, y - 20 + s, .9, 9, INK)
        _drip(p, x + 106, y - 44 + s, .7, 6, COL)
    return p


def miss(f, v):
    """he rolled out of the way of it: a fat bent band of air on one side · rag · ends"""
    p = Page(310, 236, 2600 + 100 * v + f, None, 80)
    x, y = p.c
    a = 180 if v else 0
    if f == 0:
        p.stroke(ring_pts((x, y + 10), 100, -142 + a, -34 + a, .74), 29, INK, .6, .3, .07, dry=.4)
        p.stroke(ring_pts((x, y + 10), 100, -118 + a, -50 + a, .74), 12, WHT, .5, .4, .07)
    elif f == 1:
        p.stroke(ring_pts((x, y + 8), 114, -116 + a, -28 + a, .72), 14, INK, .6, .3, .1, dry=.7)
        p.stroke(ring_pts((x, y + 10), 92, -140 + a, -84 + a, .74), 9, COL, .6, .3, .1, dry=.4)
    else:
        p.stroke(ring_pts((x, y + 6), 122, -64 + a, -26 + a, .7), 7, INK, .6, .3, .1)
        p.stroke(ring_pts((x, y + 10), 96, -120 + a, -98 + a, .74), 5.5, COL, .6, .3, .1)
    return p


class Kept:
    """A page kept smaller than it is drawn (it is shown at half its size or less: more would be wasted room in the book)."""
    def __init__(s, p, k):
        s.p, s.k, s.w, s.h, s.r, s.c = p, k, p.w * k, p.h * k, p.r * k, (p.c[0] * k, p.c[1] * k)

    def done(s, k=1.0):
        return s.p.done(k * s.k)


def kept(fn, k):
    return lambda f, v: Kept(fn(f, v), k)


BOOK = {
    "hit": (kept(hit, 0.7), 5, 2, False),
    "swing": (kept(swing, 0.85), 4, 2, True),
    "clang": (kept(clang, 0.8), 5, 2, False),
    "splash": (kept(splash, 0.75), 5, 2, False),
    "steam": (steam, 4, 1, False),
    "hiss": (kept(hiss, 0.75), 5, 2, False),
    "lift": (kept(lift, 0.8), 3, 2, False),
    "start": (start, 3, 2, False),
    "stop": (stop, 3, 2, False),
    "miss": (miss, 3, 2, False),
}
