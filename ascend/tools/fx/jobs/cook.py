"""요리사: cast iron, and what is in it. A flat thing lands: everything under it is squeezed out at the rims, sauce that
slaps out in tongues and bends over, licks that run along the floor, steam that stands up like a wave and turns over."""
from brush import *

TINT = (91, 58, 41)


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


def hit(f, v):
    """something flat smacks something round: all that was between them is squeezed out at the rims, a fat tongue of sauce to
    the one side and a short one to the other, both bent over the way the blow goes · torn off · it rains · last drops"""
    p = Page(370, 344, 40 * v + f, (150, 172))
    x, y = p.c
    s = -1 if v else 1                              # (the long tongue goes up or down)
    m = lambda q: [(a, b * s) for a, b in q]
    way = lambda a: a * s
    if f == 0:                                      # the rim, seen from the edge: one fat slap of ink, and it already spits
        p.stroke([(x - 6, y - 84 * s), (x + 20, y - 34 * s), (x + 20, y + 26 * s), (x + 2, y + 66 * s)], 36, INK, press=[(0, .1), (.16, .8), (.45, 1), (.8, .7), (1, .1)], rough=.1, dry=.25)
        p.stroke([(x + 14, y - 46 * s), (x + 27, y - 10 * s), (x + 22, y + 30 * s)], 12, COL, .3, .5, .1)
        _drip(p, x + 14, y - 118 * s, way(-1.2), 11)
        _drip(p, x + 28, y + 92 * s, way(1.1), 8, INK)
    elif f == 1:
        _gush(p, x, y, m([(-4, -40), (-8, -88), (24, -132), (86, -136)]), 34, glint=True)
        _gush(p, x, y, m([(4, 40), (2, 76), (30, 98), (66, 92)]), 23)
        p.stroke([(x + 58, y - 34 * s), (x + 108, y - 48 * s), (x + 164, y - 50 * s)], 15, INK, .16, .8, .1, dry=.6)
        p.stroke([(x + 66, y + 6 * s), (x + 104, y + 8 * s), (x + 132, y + 14 * s)], 10, INK, .16, .8, .1, dry=.5)
        _drip(p, x + 122, y - 128 * s, way(.15), 11)
        _drip(p, x + 96, y + 76 * s, way(.5), 8, INK)
        _drip(p, x - 42, y - 96 * s, way(-2.3), 8, INK)
    elif f == 2:
        _gush(p, x, y, m([(6, -112), (32, -146), (78, -148), (112, -122)]), 21, dry=.4)
        _gush(p, x, y, m([(40, 104), (68, 112), (96, 98)]), 13, INK, dry=.4)
        for dx, dy, w, col, a in ((150, -106, 12, COL, .6), (134, 66, 9, COL, .3), (-62, -118, 8, INK, -2.2), (176, -40, 8, INK, .1), (-12, 104, 7, INK, 1.9)):
            _drip(p, x + dx, y + dy * s, way(a), w, col)
        p.stroke([(x + 130, y - 52 * s), (x + 178, y - 56 * s)], 6, INK, .3, .6, .1, dry=.5)
    elif f == 3:
        for dx, dy, w, col, a in ((88, -140, 10, COL, .8), (166, -82, 10, COL, 1.1), (148, 84, 7, INK, .7), (-74, -104, 7, INK, 2.6), (56, 128, 8, COL, 1.0)):
            _drip(p, x + dx, y + dy * s, way(a), w, col)
    else:
        for dx, dy, w, a in ((112, -112, 6.5, 1.2), (180, -52, 6, 1.4), (66, 136, 5.5, 1.3)):
            _drip(p, x + dx, y + dy * s, way(a), w, INK)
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
    """the pan goes down flat on the floor: what lay under it is driven out along the floor and turns up at its ends, one great
    lip to the one side, a low one to the other, small ones to us, none behind · torn · rags · crumbs"""
    p = Page(400, 240, 400 + 40 * v + f, (200, 142))
    x, y = p.c
    s = -1 if v else 1
    m = lambda q: [(a * s, b) for a, b in q]
    side = lambda a: a if s > 0 else math.pi - a
    LIP = [(0, 0), (.3, .7), (.52, 1), (.76, .6), (1, 0)]

    def lip(q, w, col=INK, dry=.4):
        p.stroke([(x + a, y + b) for a, b in m(q)], w, col, press=LIP, rough=.09, dry=dry)
    if f == 0:
        _gush(p, x, y, m([(34, 14), (72, 18), (104, 4), (118, -20)]), 21)
        lip([(-30, 12), (-66, 14), (-98, 0)], 22)
        lip([(-12, 34), (26, 42), (62, 36)], 15)
        _drip(p, x + 128 * s, y - 40, side(-1.0), 8, INK)
    elif f == 1:
        _gush(p, x, y, m([(40, 20), (98, 24), (146, 0), (156, -48), (138, -66)]), 27, glint=True)
        _gush(p, x, y, m([(-42, 16), (-92, 18), (-132, -2), (-140, -28)]), 16)
        lip([(-34, 46), (22, 57), (84, 48), (112, 34)], 17, dry=.7)
        lip([(52, -14), (92, -24), (116, -46)], 13, dry=.6)
        lip([(-88, 38), (-118, 34), (-142, 22)], 9)
        _drip(p, x + 118 * s, y - 84, side(-2.0), 10)
        _drip(p, x + 176 * s, y - 72, side(-.9), 8, INK)
        _drip(p, x - 152 * s, y - 54, side(-2.0), 8, INK)
    elif f == 2:
        _gush(p, x, y, m([(132, 14), (168, -8), (174, -48), (152, -66)]), 16, dry=.5)
        lip([(-118, 12), (-152, -4), (-158, -32)], 12, dry=.7)
        lip([(-10, 62), (46, 64), (104, 52)], 10, dry=.8)
        lip([(112, 40), (148, 32), (166, 22)], 7, COL, .6)
        _drip(p, x + 128 * s, y - 98, side(2.6), 9)
        _drip(p, x + 186 * s, y - 84, side(.3), 7, INK)
        _drip(p, x - 166 * s, y - 56, side(2.4), 7, COL)
        _drip(p, x + 62 * s, y - 62, side(-.8), 6, INK)
    elif f == 3:
        lip([(158, -22), (178, -44), (170, -66)], 8, dry=.5)
        lip([(-148, 4), (-170, -10), (-174, -26)], 7, dry=.5)
        lip([(30, 70), (70, 68), (106, 60)], 6, dry=.5)
        _drip(p, x + 112 * s, y - 76, side(1.9), 8, COL)
        _drip(p, x + 184 * s, y - 16, side(1.3), 6, INK)
    else:
        for dx, dy, w in ((172, 6, 6), (98, 30, 5), (-164, 10, 5.5)):
            _drip(p, x + dx * s, y + dy, side(.5 if dx > 0 else 2.6), w, INK)
    return p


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
    """cold iron on the fire: steam bursts out from under it to both sides, runs low along the floor, stands up and turns
    over like a wave, and rises off in commas"""
    p = Page(380, 260, 700 + 40 * v + f, (190, 182))
    x, y = p.c
    s = -1 if v else 1
    m = lambda q: [(x + a * s, y + b) for a, b in q]
    WAVE = [(0, .05), (.2, .6), (.52, 1), (.78, .62), (1, 0)]
    if f == 0:
        # fat spits it out low, far to one side and a little to the other
        for x0, h0, x1, h1, w in ((26, 2, 146, -10, 20), (34, -14, 104, -34, 12), (-22, 3, -92, -2, 17), (-30, -10, -58, -24, 9)):
            p.stroke(m([(x0, h0), ((x0 + x1) / 2, (h0 + h1) / 2 - 7), (x1, h1)]), w, INK, .2, .75, .12, dry=.7)
        p.stroke(m([(44, 9), (82, 9), (118, 4)]), 8, COL, .3, .7, .1, dry=.5)
        _drip(p, x + 122 * s, y - 52, -.8 if s > 0 else math.pi + .8, 7, INK)
        _wisp(p, x + 4 * s, y - 14, 40, 10, 7 * s, INK, 1.0)
    elif f == 1:
        # two waves: the great one stands up and leans over, the small one still runs
        p.stroke(m([(22, 6), (72, 9), (120, 0), (150, -30), (138, -70), (100, -78), (84, -58)]), 21, INK, press=WAVE, rough=.09, dry=.45)
        p.stroke(m([(66, -8), (104, -14), (120, -36), (108, -50)]), 9, COL, press=WAVE, rough=.1, dry=.4)
        p.stroke(m([(-26, 6), (-70, 10), (-122, 5), (-168, -12)]), 17, INK, .4, .55, .12, dry=.8)
        p.stroke(m([(-40, -12), (-72, -22), (-112, -20)]), 9, INK, .3, .6, .1, dry=.6)
        _wisp(p, x + 2 * s, y - 30, 82, 14, 11 * s, INK, 1.0)
        _wisp(p, x + 34 * s, y - 50, 44, 8, -7 * s, COL, .4)
    elif f == 2:
        p.stroke(m([(120, -22), (158, -40), (160, -82), (126, -98), (106, -80)]), 14, INK, press=WAVE, rough=.1, dry=.6)
        p.stroke(m([(-92, -6), (-134, -14), (-172, -36)]), 10, INK, .4, .55, .12, dry=.8)
        p.stroke(m([(96, 4), (136, 2), (166, -6)]), 6, COL, .3, .6, .12, dry=.6)
        _wisp(p, x + 6 * s, y - 72, 88, 12, -10 * s, INK, .4)
        _wisp(p, x - 44 * s, y - 44, 56, 8, 8 * s, COL, 2.0)
    elif f == 3:
        p.stroke(m([(136, -84), (158, -100), (148, -124), (128, -122)]), 8, INK, press=WAVE, rough=.1, dry=.4)
        p.stroke(m([(-128, -34), (-156, -48), (-174, -68)]), 6.5, INK, .4, .5, .1)
        _wisp(p, x - 2 * s, y - 112, 48, 8, 7 * s, INK, 1.2)
        _wisp(p, x + 62 * s, y - 88, 30, 6, -5 * s, COL, .2)
    else:
        p.stroke(m([(146, -128), (156, -142), (146, -152)]), 5.5, INK, press=WAVE, rough=.1)
        _wisp(p, x - 122 * s, y - 118, 24, 5, 4 * s, INK, 1.2)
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
    """he rolled out of the way of it: the pan's draught goes over him, one fat stroke with its tail torn, a second one after it · rags"""
    p = Page(330, 236, 2600 + 100 * v + f, None, 80)
    x, y = p.c
    s = -1 if v else 1
    m = lambda q: [(x + a, y + b * s) for a, b in q]
    if f == 0:
        p.stroke(m([(-118, 10), (-84, -44), (-20, -74), (52, -72), (112, -40)]), 30, INK, press=[(0, 0), (.3, .3), (.66, 1), (.84, .8), (1, .1)], rough=.09, dry=.7)
        p.stroke(m([(-56, -26), (-6, -42), (48, -40)]), 10, COL, .6, .3, .1, dry=.5)
    elif f == 1:
        p.stroke(m([(-54, -74), (18, -90), (84, -74), (130, -34)]), 15, INK, .7, .2, .12, dry=.8)
        p.stroke(m([(-30, -44), (24, -54), (70, -44)]), 7, COL, .6, .3, .1, dry=.5)
        _drip(p, x + 138, y - 4 * s, 1.1 * s, 8, INK)
    else:
        p.stroke(m([(52, -92), (98, -76), (128, -50)]), 7, INK, .6, .3, .1, dry=.4)
        _drip(p, x + 144, y + 26 * s, 1.4 * s, 6, COL)
    return p


class Kept:
    """A page kept smaller than it is drawn (it is shown at half its size or less: more would be wasted room in the book)."""
    def __init__(s, p, k):
        s.p, s.k, s.w, s.h, s.r, s.c = p, k, p.w * k, p.h * k, p.r * k, (p.c[0] * k, p.c[1] * k)

    def done(s, k=1.0):
        return s.p.done(k * s.k)


def kept(fn, k):
    return lambda f, v: Kept(fn(f, v), k)



# --- the great pan ---------------------------------------------------------------------------------------------------------------
from toys_cards import sm, at


def bigpan(f, v):
    """The great pan of the toss lies on the floor in front of him, 1 = half its width: lying · it rings from the blow. 0 the pan, 1 the
    wok of the awakened. Its floor stays light, because they lie in it in ink. (col = iron, or what glows)"""
    p = Page(290, 210, 700 + 4 * v + f, (138, 84), 100)
    T = lambda q: at(p, q, 0, 0)
    b = (0, 5)[f]                                       # how far its rim is bent
    d = (34, 58)[v]
    if v:                                               # (the second ear of the wok)
        p.stroke(T([(88, -14), (118, -26), (132, -8), (120, 10), (92, 12)]), 9, INK, press=[(0, 1), (1, 1)], n=60)
    side = [(-100, 0 + b), (-90, 14 + d * .5), (-62, 28 + d * .86), (0, 36 + d), (62, 28 + d * .86), (90, 14 + d * .5), (100, 0 - b), (0, 20)]
    p.shape(sm(T(side), 10, (0, 6)), COL, 8)
    p.poly(sm(T([(-93, 14), (-60, 34 + d * .3), (0, 42 + d * .36), (60, 34 + d * .3), (93, 14), (50, 34), (0, 40), (-50, 34)]), 9, (0, 4)), INK)
    p.stroke(T([(-70, 30 + d * .55), (-46, 34 + d * .74), (-18, 37 + d * .84)]), 7.5, WHT, .3, .5, n=40)
    rim = [(-101, 0 + b), (-76, -29), (0, -45 - b), (76, -29), (101, 0 - b), (76, 30), (0, 45 + b), (-76, 30)]
    p.shape(sm(T(rim), 11), WHT, 8.5)
    p.shape(sm(T([(x * .86, y * .8 + 1) for x, y in rim]), 11), COL, 5)
    p.stroke(T([(-62, -4), (-48, -19), (-18, -27)]), 8.5, WHT, .3, .5, n=40)
    p.stroke(T([(56, 14), (40, 21), (22, 24)]), 4.5, INK, .3, .5, n=24)
    if f:                                               # what the iron does then
        for x, y, u, w in ((-116, -22, -132, -34), (-104, -36, -114, -52), (106, -34, 118, -50), (0, -54, 1, -72)):
            p.stroke(T([(x, y), (u, w)]), 8, INK, press=[(0, 1), (1, .5)], n=14)
        p.stroke(T([(-22, 6), (-6, 0), (8, 8), (26, 1)]), 5, INK, .2, .3, n=30)
    else:
        p.stroke(T([(-14, 8), (4, 11), (20, 8)]), 4, INK, .3, .5, n=24)
    return p


def bighandle(f, v):
    """Its handle, from the fist to the rim."""
    p = Page(210, 44, 720)
    p.stroke([(8, 22), (60, 21), (130, 23), (206, 22)], 31, INK, press=[(0, .9), (.1, 1), (.5, .74), (1, .92)], rough=.02, n=90)
    p.stroke([(62, 18), (100, 18.5), (150, 20)], 5, WHT, .3, .5, n=40)
    p.blot((24, 22), 6, WHT, .06)
    return p


BOOK = {
    "hit": (kept(hit, 0.62), 5, 2, False),
    "swing": (kept(swing, 0.85), 4, 2, True),
    "clang": (kept(clang, 0.7), 5, 2, False),
    "splash": (kept(splash, 0.66), 5, 2, False),
    "steam": (steam, 4, 1, False),
    "hiss": (kept(hiss, 0.66), 5, 2, False),
    "lift": (kept(lift, 0.8), 3, 2, False),
    "start": (start, 3, 2, False),
    "stop": (stop, 3, 2, False),
    "miss": (miss, 3, 2, False),
    "bigpan": (bigpan, 2, 2, False),
    "bighandle": (bighandle, 1, 1, True),
}
