"""해커: big headphones and a laptop. What he sends out are mouse pointers, paper windows and one green bug with a grin."""
from kitbase import *
from cards_b import _within as within

EVEN = [(0, .92), (.5, 1), (1, .92)]


# --- his things ---------------------------------------------------------------------------------------------------------

def soft(q, r=7.0):
    """A cut outline with its corners rubbed off."""
    q = np.asarray(q, float)
    out = []
    for i in range(len(q)):
        a, b, c = q[i - 1], q[i], q[(i + 1) % len(q)]
        u, w = b + (a - b) / np.hypot(*(a - b)) * r, b + (c - b) / np.hypot(*(c - b)) * r
        out += [(1 - t) ** 2 * u + 2 * t * (1 - t) * b + t * t * w for t in np.linspace(0, 1, 6)]
    return np.array(out)


def phones(p, x, y, k=1.0, deg=0.0):
    """His headphones on a head whose middle is (x, y), as big as the head of a man of k; his face stays free."""
    T = lambda q: at(p, q, x, y, deg, k)
    way = [(-19, 0), (-20, -20), (-2, -32), (17, -24), (22, -4)]
    p.stroke(T(way), 9 * k + 8, INK, press=EVEN)
    p.stroke(T(way), 9 * k - 2, WHT, press=EVEN)
    p.shape(sm(T([(20, -9), (26, -10), (30, 0), (26, 10), (20, 9)]), 8), COL, LW * .75)
    p.shape(sm(T([(-29, -12), (-20, -17), (-12, -9), (-11, 8), (-20, 16), (-30, 10), (-34, -2)]), 8), COL, LW * .9)
    p.stroke(T([(-28, 2), (-27, -6), (-22, -10)]), 5.2 * k ** .5, WHT, .3, .4, n=24)


def bug(p, x, y, r, face="grin", deg=0.0, arms=(200, 250, 292, 338, 40, 140), lw=LW, look=(0.0, 0.0)):
    """The virus: a fat green ball on stubby feelers with a knob each, two big eyes, a grin too wide for it."""
    c = pt(p, x, y)
    g = lambda q: at(p, q, x, y, deg, r / 50)
    for i, a in enumerate(arms):
        l = r * (1.42 if i % 2 else 1.52)
        a = math.radians(a + deg)
        b, e = polar(c, a, r * .8), polar(c, a, l)
        p.stroke([b, polar(c, a + .05, r * 1.2), e], lw * 1.05, INK, press=EVEN, n=24)
        p.blot(e, lw * 1.02 + r * .04, INK, .1, n=30)
    p.blot((c[0] + lw * .28, c[1] + lw * .4), r + lw * .86, INK, .05)
    p.blot(c, r + lw * .7, INK, .05)
    p.blot(c, r - lw * .1, COL, .05)
    for s, q in ((-1, 17), (1, 19)):
        ex, ey = g([(s * 17 + 2, -10)])[0]
        if face == "shut":
            p.stroke(g([(s * 17 - 9, -8), (s * 17 + 2, -17), (s * 17 + 13, -8)]), max(4.4, lw * .75), INK, .2, .2, n=24)
            continue
        p.blot((ex, ey), q * r / 50 + lw * .42, INK, .06)
        p.blot((ex, ey), q * r / 50, WHT, .06)
        p.blot((ex + look[0] * r * .15, ey + look[1] * r * .15), max(2.6, 7.5 * r / 50), INK, .08)
    if face in ("grin", "shut"):
        p.shape(sm(g([(-27, 14), (-6, 19), (14, 18), (31, 11), (22, 32), (2, 38), (-19, 31)]), 8, (0, 3)), WHT, lw * .5)
        if r > 24:
            for q in ([(-11, 18), (-10, 34)], [(4, 19), (4, 37)], [(18, 17), (17, 33)]):
                p.stroke(g(q), max(3, lw * .5), INK, .05, .05, n=12)
    elif face == "oh":
        p.blot(g([(3, 22)])[0], r * .17, INK, .1)


def pointer(p, x, y, k=1.0, deg=0.0, fill=WHT, lw=LW):
    """A mouse pointer cut out of paper: its tip at (x, y), looking along deg, about 93 k px long."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.poly_ink(T([(0, 0), (-75, -32), (-62, -9), (-94, -11), (-92, 11), (-60, 10), (-72, 31)]), fill, lw)


def window(p, x, y, w, h, deg=0.0, fill=WHT, bar=28, lw=8.0):
    """One of his windows, cut by hand: the green strip along its top with the cross in it. Gives back the outline of the
    glass and the way to put points on it (round its middle)."""
    T = lambda q: at(p, q, x, y, deg)
    a, b = w / 2, h / 2
    p.shape(soft(T([(-a, -b + 3), (a - 3, -b - 2), (a + 2, b - 2), (-a + 3, b + 2)])), fill, lw)
    p.poly(soft(T([(-a, -b + 3), (a - 3, -b - 2), (a - 2, -b + bar - 2), (-a + 1, -b + bar + 1)]), 5), COL)
    p.stroke(T([(-a, -b + bar + 1), (0, -b + bar - 1), (a - 1, -b + bar)]), 6.5, INK, .02, .02, n=40)
    for s in (1, -1):
        p.stroke(T([(a - 17 - 6, -b + bar / 2 - 6 * s), (a - 17 + 6, -b + bar / 2 + 6 * s)]), 5.6, WHT, .1, .1, n=14)
    return soft(T([(-a + 1, -b + bar + 4), (a - 2, -b + bar + 3), (a + 1, b - 3), (-a + 3, b + 1)]), 4), T


def key(p, x, y, r, deg, lw=5.5):
    """A key jumped off the board."""
    p.shape(soft(at(p, [(-r, -r * .7), (r * .9, -r), (r * 1.05, r * .8), (r * .5, r * 1.15), (-r * .8, r * 1.05)], x, y, deg), 3), COL, lw)
    p.poly(soft(at(p, [(-r * .72, -r * .55), (r * .5, -r * .75), (r * .52, r * .4), (-r * .66, r * .5)], x, y, deg), 3), WHT)


def board(p, T, y0, w0, y1, w1, h=11, rows=2, n=5, lw=8.0, out=()):
    """The half of the laptop that lies, from in front and above: its keys in rows, h px thick; out = the keys that are gone."""
    p.shape(soft(T([(-w0, y0), (w0, y0), (w1, y1), (w1 - 5, y1 + h), (-w1 + 5, y1 + h), (-w1, y1)]), 6), WHT, lw)
    p.stroke(T([(-w1, y1), (0, y1 + 1), (w1, y1)]), 5.5, INK, .02, .02, n=40)
    for i in range(rows):
        a, b = (i + .2) / rows, (i + .86) / rows
        for j in range(n):
            if i * n + j in out:
                continue
            q = []
            for u, m in ((a, j + .14), (a, j + .86), (b, j + .86), (b, j + .14)):
                w = w0 + (w1 - w0) * u - 7
                q.append((-w + 2 * w * m / n, y0 + (y1 - y0) * u))
            p.poly(soft(T(q), 2), INK)


def caught(p, glass, T, x, y, k, look=1):
    """A slime behind the glass: pressed flat against it from within. (x, y) = the middle between its eyes."""
    def body():
        p.shape(sm(T([(x + a * k, y + b * k) for a, b in ((-62, 120), (-60, 26), (-48, -14), (-22, -31), (14, -32), (44, -18), (58, 18), (62, 120))]), 9, (0, 7)), WHT, 8)
    within(p, glass, body)
    for ex, ey, r in ((-22 * look, 2, 15), (19 * look, -1, 19)):
        q = T([(x + ex * k, y + ey * k)])[0]
        p.blot((q[0] + 1, q[1] + 1.5), r * k + 6.0, INK, .05)
        p.blot(q, r * k, WHT, .05)
        p.blot((q[0] - look * (5 if ex * look > 0 else -5) * k, q[1] + 2.5 * k), max(4.0, 6.8 * k), INK, .08)
    p.shape(sm(T([(x + a * k * look, y + b * k) for a, b in ((-30, 41), (-12, 31), (10, 35), (32, 30), (38, 43), (16, 51), (-10, 47), (-26, 53))]), 8), INK, 1)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_quit(f, v):
    """강제 종료: his fist comes down on the keys, and the slime sits behind the glass."""
    p = page(601)
    T = lambda q: at(p, q, -4, -5, -6, .93)
    p.shape(soft(T([(-72, -74), (72, -76), (70, 22), (-70, 22)]), 9), WHT, 8.5)
    glass = soft(T([(-61, -63), (61, -65), (59, 15), (-59, 15)]), 6)
    p.shape(glass, COL, 4)
    caught(p, glass, T, -14, -25, .68)
    board(p, T, 27, 66, 66, 78, 11, out=(3, 4, 8, 9))
    pow_(p, 10, 40, 46, 9, COL, .7, 7, heart=None, rot=.75)
    fist(p, 37, 42, .84, 174, sleeve=INK, lw=8, mirror=True)
    key(p, -86, 18, 11, -20)
    return p


def ic_quit_awake(f, v):
    """Two screens: two of them in one go."""
    p = page(602)
    for s, g in ((1, 6), (-1, -7)):
        S = lambda q, s=s, g=g: at(p, q, s * 45, -17, g, .92)
        p.shape(soft(S([(-46, -46), (46, -46), (45, 48), (-45, 48)]), 9), WHT, 8.5)
        glass = soft(S([(-36, -36), (36, -36), (35, 40), (-35, 40)]), 6)
        p.shape(glass, COL, 4)
        caught(p, glass, S, 2, 6, .6, s)
    board(p, lambda q: at(p, q), 34, 58, 63, 68, 11, n=6)
    key(p, -4, -79, 12, 22)
    key(p, 85, 44, 10, -18)
    key(p, -86, 40, 10, 28)
    return p


def ic_sub(f, v):
    """Handed down: one window, and a slime flat against the glass."""
    p = page(603)
    glass, T = window(p, 0, 0, 146, 142, -7, COL, 34, 8.5)
    caught(p, glass, T, 0, 6, 1.0)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def spread(f, v):
    """셋에게 옮기기: one sneeze, and three of them are on their way."""
    p = page(611)
    form(p, [(-98, 94), (-98, 56), (-92, 8), (-76, -34), (-48, -52), (-22, -48), (-4, -34), (10, -20), (12, -10), (-14, 8), (-26, 18), (-12, 28), (4, 38), (2, 46), (-6, 58), (4, 94), (-40, 97)], sharp=(8, 12))
    p.poly(sm(at(p, [(10, -14), (-14, 6), (-26, 18), (-12, 28), (3, 40), (-10, 38), (-38, 24), (-40, 10), (-22, -4)]), 8, (0, 4)), INK)
    ln(p, [(-84, 44), (-80, 10), (-68, -14)], 7)
    eye(p, -50, -18, 10, "squint", 1)
    eye(p, -24, -24, 9, "squint", 1)
    for a, r0, r1, w in ((-44, 40, 70, 9), (-14, 34, 60, 11), (14, 34, 62, 9), (46, 40, 62, 8)):
        p.dash(math.radians(a), r0, r1, w, INK, pt(p, -22, 16), .3, .6)
    bug(p, 34, -66, 24, "grin", -20, (190, 250, 300, 20), 6.5)
    bug(p, 70, 4, 25, "shut", 10, (170, 262, 320, 40), 6.5)
    bug(p, 48, 68, 23, "grin", 30, (185, 240, 300, 40), 6.5)
    return p


def more(f, v):
    """바이러스 일곱: they stand on each other's shoulders, and all of them on him."""
    p = page(612)
    form(p, [(-70, 95), (-74, 80), (-58, 66), (-20, 60), (22, 62), (56, 66), (74, 80), (70, 95), (0, 97)])
    way = curve([(24, 46), (-24, 18), (14, -22), (22, -50), (-20, -76)], 100)
    for i in range(7):
        x, y = way[round(i * 99 / 6)]
        s = 1 if i % 2 else -1
        bug(p, x, y, 18.5, ("grin", "shut", "oh")[i % 3], 0, (182 - 14 * s, -2 - 14 * s) if i < 6 else (175, 225, 270, 315, 5), 6, (.3 * s, .3))
    eye(p, -30, 80, 9, "squint", 1)
    eye(p, 26, 80, 9, "squint", -1)
    ln(p, [(-11, 89), (-2, 84), (7, 89)], 6)
    return p


def stop(f, v):
    """오래 멈추기: he has stood in that window for so long that his beard has reached the floor."""
    p = page(613)
    glass, T = window(p, 0, -20, 172, 148, 3, COL, 32)

    def cobweb():
        for a, b in (((84, -40), (26, -52)), ((84, -40), (46, 6)), ((84, -40), (84, 24))):
            p.stroke(T([a, b]), 5, WHT, .05, .2, n=20)
        for r in (22, 44):
            p.stroke(ring_pts(T([(84, -42)])[0], r, 92, 176, .92), 4.5, WHT, .05, .05, n=30)

    def body():
        p.shape(sm(T([(-52, 86), (-50, 24), (-38, -14), (-14, -31), (14, -31), (36, -14), (48, 24), (50, 86)]), 9, (0, 7)), WHT, LW)
    within(p, glass, cobweb)
    within(p, glass, body)
    for s in (-1, 1):                                   # eyelids that have nearly closed, brows like brushes
        p.stroke(T([(s * 16 - 9, 4), (s * 16, 7), (s * 16 + 9, 4)]), 6, INK, .2, .2, n=20)
        p.shape(sm(T([(s * 5, -7), (s * 18, -15), (s * 33, -6), (s * 38, 4), (s * 20, -2)]), 7, (0, 3)), WHT, 5.5)
    beard = [(-32, 20), (-14, 16), (0, 21), (14, 16), (32, 20), (38, 46), (34, 74), (44, 96), (70, 104), (62, 115), (24, 116), (2, 114), (-22, 116), (-46, 108), (-32, 92), (-40, 60)]
    p.shape(sm(T(beard), 9, (8,)), WHT, LW)
    for q in ([(-18, 40), (-20, 66), (-14, 92)], [(0, 44), (2, 72), (-2, 100)], [(18, 40), (17, 66), (26, 94)]):
        p.stroke(T(q), 6, INK, .3, .5, n=30)
    p.stroke(T([(-9, 27), (0, 31), (9, 27)]), 6, INK, .2, .2, n=20)
    return p


def double(f, v):
    """두 배로 심기: he waters what he has planted, and two come up on one stem."""
    p = page(614)
    for q in ([(56, 40), (54, 20), (56, 0)], [(56, 6), (36, -10), (24, -28)], [(56, 6), (68, -10), (70, -32)]):
        p.stroke(at(p, q), 10, INK, press=EVEN)
    foe(p, 54, 95, 1.1, eyes="wide", look=(-10, -5))
    bug(p, 14, -50, 28, "grin", 0, (170, 215, 262, 310), 6.5, (-.1, .4))
    bug(p, 69, -52, 26, "shut", 0, (236, 280, 322, 10), 6.5)
    man(p, -72, 95, .9, {"head": (0, -96), "el1": (20, -62), "ha1": (42, -60), "el2": (-20, -58), "ha2": (-10, -38)}, "calm")
    phones(p, -72, 9, .9)
    T = lambda q: at(p, q, -20, 48, 20)                 # the can, its spout over the slime's head
    p.stroke(T([(-14, -12), (-6, -30), (10, -26), (14, -12)]), 7, INK, press=EVEN, n=30)
    p.shape(sm(T([(14, 8), (30, -14), (36, -25), (45, -19), (37, -6), (16, 18)]), 7), WHT, 6)
    p.shape(soft(T([(-17, -13), (17, -13), (20, 18), (-20, 18)]), 6), COL, 6)
    p.stroke(T([(-9, -4), (-10, 7)]), 6, WHT, .3, .3, n=16)
    p.drop(pt(p, 30, 44), 1.2, 13, 8, INK)
    return p


def weak(f, v):
    """힘 빠진 적: with one of these on his head even his sword hangs."""
    p = page(615)
    c = curve(at(p, [(22, 52), (34, 18), (48, -18), (68, -36), (86, -18), (88, 34)]), 60)
    t = np.gradient(c, axis=0)
    n = np.c_[-t[:, 1], t[:, 0]] / np.hypot(t[:, 0], t[:, 1])[:, None]
    p.shape(np.vstack([c[:50] + n[:50] * 11, c[-1:], (c[:50] - n[:50] * 11)[::-1]]), WHT, 7)
    p.stroke(c[8:46:3], 5, INK, .1, .3, n=60)
    p.stroke(at(p, [(9, 88), (19, 58)]), 14, INK, press=EVEN, n=20)
    p.shape(soft(at(p, [(-24, -7), (24, -7), (24, 7), (-24, 7)], 21, 54, 18), 4), COL, 6.5)
    foe(p, -48, 95, 1.26, eyes="none")
    limb(p, [(-9, 70), (4, 84), (13, 74)], 10)
    for x in (-44, -18):
        ln(p, [(x - 9, 56 + (x < -30) * 2), (x + 8, 57 - (x < -30) * 2)], 7, INK, .1, .1)
        p.blot(pt(p, x + 2, 62), 4.6, INK, .1)
    ln(p, [(-46, 83), (-35, 78), (-24, 84)], 6.5)
    bug(p, -48, -28, 38, "grin", -4, (206, 240, 274, 314, 346), LW, (.4, .5))
    return p


def haste(f, v):
    """옮으면 충전: what jumps onto the next one is a plug, and at the other end hangs the laptop."""
    p = page(616)
    p.stroke(at(p, [(48, -48), (30, -88), (-14, -84), (-24, -44), (-60, -36), (-90, -8), (-88, 44), (-70, 62)]), 9, INK, press=EVEN, n=160)
    foe(p, 50, 95, 1.18, eyes="wide", look=(-4, -3))
    for x in (38, 56):
        p.stroke(at(p, [(x, 0), (x, 22)]), 8, INK, press=EVEN, n=12)
    bug(p, 47, -24, 30, "grin", 0, (186, 354), LW, (.1, .5))
    for x, y, a in ((14, 20, 205), (84, 18, -25), (4, 40, 185), (94, 40, -5)):
        hit(p, x, y, a, 14, 7)
    T = lambda q: at(p, q, -48, 42, -4)
    p.shape(soft(T([(-44, -44), (44, -45), (43, 18), (-43, 18)]), 7), WHT, LW)
    p.shape(soft(T([(-35, -35), (35, -36), (34, 12), (-34, 12)]), 5), COL, 3.5)
    for x in (-14, 12):
        p.stroke(T([(x - 8, -12), (x, -21), (x + 8, -12)]), 6, WHT, .2, .2, n=20)
    p.shape(sm(T([(-12, -4), (0, -2), (13, -5), (8, 6), (-6, 7)]), 7), WHT, 0, None)
    board(p, T, 22, 42, 44, 50, 9, n=5, lw=LW)
    return p


def bounce(f, v):
    """튕기는 커서: off the head of the first one, down on the second one, and he rides it like a bull."""
    p = page(617)
    form(p, [(-99, 94), (-100, 70), (-96, 46), (-82, 38), (-68, 50), (-56, 58), (-44, 52), (-30, 38), (-16, 44), (-8, 68), (-10, 94), (-54, 97)])
    eye(p, -74, 73, 9, "squint", 1)
    eye(p, -40, 73, 9, "squint", -1)
    ln(p, [(-65, 89), (-57, 85), (-49, 89)], 6)
    hit(p, -90, 24, 230, 15)
    hit(p, -28, 24, -40, 14)
    rush(p, [(-62, 42), (-74, -6), (-64, -46)], 10)
    rush(p, [(-48, 38), (-52, 6), (-46, -14)], 7)
    foe(p, 62, 95, .94, eyes="wide", look=(-9, -6))
    limb(p, [(24, -20), (52, -8), (46, 14)], 8.6)
    pointer(p, 50, 36, 1.22, 50, COL)
    p.stroke(at(p, [(37, 12), (14, -16), (-14, -50)]), 8, WHT, .3, .5, n=40)
    man(p, 28, 24, .9, {"head": (28, -103), "neck": (20, -79), "hip": (0, -48), "kn1": (2, -20), "ft1": (-28, -8), "kn2": (2, -20), "ft2": (-28, -8),
                        "el1": (34, -56), "ha1": (18, -36), "el2": (-4, -84), "ha2": (-30, -112)}, "angry")
    phones(p, 53, -69, .9, 8)
    return p


def run(f, v):
    """끄고 달리기: the lid is shut, so it is a board to ride away on."""
    p = page(618)
    for a, w in (([(-104, 42), (-74, 34), (-32, 38)], 17), ([(-102, 70), (-70, 64), (-20, 60)], 21), ([(-90, 95), (-60, 92), (0, 74)], 15)):
        p.stroke(at(p, a), w + 9, INK, press=[(0, .1), (.7, 1), (1, 1)], n=50)
        p.stroke(at(p, a), w - 2, COL, press=[(0, .05), (.7, 1), (1, 1)], dry=.3, n=50)
    T = lambda q: at(p, q, 20, 56, -13)
    p.shape(soft(T([(-66, -24), (54, -24), (80, 16), (76, 34), (-48, 34), (-70, -8)]), 9), WHT, LW)
    p.stroke(T([(-68, -12), (-46, 25), (0, 26), (77, 25)]), 5, INK, .02, .02, n=90)
    p.shape(soft(T([(-66, -24), (54, -24), (80, 16), (-46, 16)]), 8), COL, 6)
    p.stroke(T([(-50, 8), (-44, -12), (-20, -15)]), 7, WHT, .3, .5, n=40)      # (it shines)
    man(p, 0, 0, 1.0, {"head": (28, -62), "neck": (14, -43), "hip": (-6, -12), "kn1": (36, 4), "ft1": (52, 38), "kn2": (-32, 18), "ft2": (-28, 58),
                       "el1": (42, -26), "ha1": (70, -30), "el2": (-14, -52), "ha2": (-44, -52)}, "angry")
    phones(p, 28, -62, 1.0, 10)
    return p


def virus(f, v):
    """바이러스: it has made a friend. The friend did not ask."""
    p = page(619)
    foe(p, 46, 95, 1.5, eyes="none", deg=5)
    eye(p, 50, 50, 13, "wide", -.6, -.2)
    eye(p, 81, 54, 10, "wide", -.6, -.2)
    ln(p, [(54, 78), (66, 72), (77, 79)], 7)
    limb(p, [(-22, 34), (2, 78), (36, 72)], 12)
    bug(p, -24, -10, 54, "grin", -8, (158, 194, 230, 268, 304), 8.5, (.5, .35))
    p.stroke(at(p, [(18, -30), (46, -44), (72, -22), (88, 10)]), 12, INK, press=EVEN)
    p.blot(pt(p, 38, 71), 9, INK, .1)
    p.blot(pt(p, 88, 10), 9, INK, .1)
    return p


def cursor(f, v):
    """커서 쏘기: it breaks right out of the screen."""
    p = page(620)
    T = lambda q: at(p, q, 8, 30, 8)
    p.shape(soft(T([(-72, -46), (72, -48), (68, 24), (-68, 24)]), 9), WHT, 8)
    p.shape(soft(T([(-61, -36), (61, -38), (58, 16), (-58, 16)]), 6), COL, 4)
    board(p, T, 29, 66, 52, 77, 10, lw=8)
    p.flare(pt(p, 20, 20), 42, 10, INK, .55, 0, None, rot=.3, sq=.8)
    pointer(p, -58, -100, 1.48, 236)
    for x, y, r, a in ((66, -50, 15, 20), (91, -14, 10, 70), (-80, -6, 12, 200), (34, -78, 10, -40)):
        p.poly_ink(at(p, [(-r, -r * .6), (r * .7, -r), (r, r * .8), (-r * .3, r * .6)], x, y, a), COL, 5.5)
    return p


def quit_(f, v):
    """강제 종료: five of them in a window for one."""
    p = page(621)
    glass, T = window(p, 0, 0, 190, 176, -4, WHT, 38)

    def crowd():
        B = lambda q, deg=0: p.shape(sm(at(p, q, 0, 0, deg), 9), WHT, LW)
        p.poly(T([(-100, -60), (100, -60), (100, 92), (-100, 92)]), COL)
        B([(-106, 10), (-100, -34), (-66, -46), (-34, -34), (-26, 6), (-40, 40), (-100, 40)])
        B([(20, 20), (20, -22), (48, -44), (88, -42), (110, -10), (104, 40), (50, 44)])
        B([(-48, 40), (-46, -4), (-24, -30), (12, -28), (32, 0), (34, 44), (-6, 60)])
        B([(-110, 100), (-104, 44), (-74, 24), (-34, 32), (-10, 60), (-6, 104)])
        B([(-14, 104), (-6, 54), (26, 32), (72, 30), (104, 54), (108, 104)])
    within(p, glass, crowd)
    for x, y, r, kind, dx, dy in ((-80, -10, 11, "wide", .5, .2), (-56, -12, 9, "wide", .5, .2), (52, -12, 9, "wide", -.4, .4), (76, -10, 12, "wide", -.4, .4),
                                  (-18, 2, 9, "squint", 1, 0), (6, 2, 9, "squint", -1, 0), (-78, 60, 8, "out", 0, 0), (-50, 60, 8, "out", 0, 0),
                                  (24, 62, 13, "wide", .2, -.6), (56, 62, 10, "wide", .2, -.6)):
        eye(p, x, y, r, kind, dx, dy)
    return p


TINT = (0, 144, 107)
BOOK = {
    "ic_hacker_quit": flat(ic_quit),
    "ic_hacker_quit_awake": flat(ic_quit_awake),
    "ic_sub_quit": flat(ic_sub),
    "t_spread": flat(spread),
    "t_more": flat(more),
    "t_stop": flat(stop),
    "t_double": flat(double),
    "t_weak": flat(weak),
    "t_haste": flat(haste),
    "t_bounce": flat(bounce),
    "t_run": flat(run),
    "l_virus": flat(virus),
    "l_cursor": flat(cursor),
    "l_quit": flat(quit_),
}
