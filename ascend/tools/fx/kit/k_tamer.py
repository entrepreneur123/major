"""조련사: a ranger hat, a throwing disc, and dogs. The dogs are drawn like him: a line for the body, only the head is somebody."""
from kitbase import *
from cards_b import _fig as fig
from cards_c import _fit as fit


def sheet(seed):
    """A page with a wide margin: a scene may stand anywhere on it, fit() lays it into the real page."""
    return Page(380, 380, seed, (190, 190), 100)


def inside(p, room=106.0):
    """What was drawn for a button, laid into its circle: made smaller round the middle of the page if any of it stands out."""
    ys, xs = np.nonzero(np.asarray(p.im).max(2) > 100)
    k = min(1.0, room * SS / float(np.hypot(xs - MID * SS, ys - MID * SS).max()))
    c = p.im.resize((round(p.im.width * k), round(p.im.height * k)), Image.LANCZOS)
    p.im.paste(OFF, (0, 0, p.im.width, p.im.height))
    p.im.paste(c, ((p.im.width - c.width) // 2, (p.im.height - c.height) // 2))
    return p


# --- his things ---------------------------------------------------------------------------------------------------------

def ranger(p, x, y, k=1.0, deg=0.0, m=1, lw=LW):
    """His hat, the middle of its brim at (x, y), about 116 k px wide, 56 k px high."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-28, 2), (-30, -20), (-25, -40), (-8, -45), (6, -41), (22, -44), (31, -36), (30, -16), (29, 2)]), 9), COL, lw)
    p.poly(sm(T([(-30, -2), (-31, -17), (0, -11), (31, -17), (30, -2), (0, 4)]), 8), INK)
    p.stroke(T([(-20, -26), (-17, -34), (-8, -37)]), 6 * k ** .5, WHT, .3, .5, n=24)
    p.shape(sm(T([(-60, -20), (-44, -6), (-20, 0), (0, 2), (20, 0), (44, -8), (60, -24), (54, -2), (34, 11), (0, 16), (-34, 12), (-54, 1)]), 9, (0, 6)), COL, lw)


def disc(p, x, y, k=1.0, deg=0.0, sq=.55, lw=LW):
    """The throwing disc seen from above on the slant, its middle at (x, y), 100 k px wide; sq = how round it is seen."""
    E = lambda r, a0, a1, n, dy=0.0: at(p, [(math.cos(a) * r, math.sin(a) * r * sq + dy) for a in np.radians(np.linspace(a0, a1, n))], x, y, deg, k)
    d = 13 * (1 - sq) + 4
    p.shape(E(50, 0, 180, 24, d) + E(50, 180, 360, 24), INK, lw)
    p.shape(E(50, 0, 345, 40), WHT, lw * .5)
    for a in ((205, 335), (25, 150)):
        p.stroke(E(30, *a, 9), 18 * k * (.4 + .6 * sq), COL, .3, .3, .05, n=60)


# --- the dogs -----------------------------------------------------------------------------------------------------------

def muzzle(p, x, y, k=1.0, deg=0.0, m=1, ear=0.0, mouth="shut", look="dot", dark=False, lw=LW, tongue=1.0, prey=None):
    """The head of a dog from the side, 90 k px wide, 58 k px high, its middle at (x, y), looking right (m = -1: left).
    ear = degrees it flies up behind it; mouth: shut | pant | snarl; look: dot | glad | angry | wide; dark = the second dog;
    prey = draws what it has between its teeth."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg, k)
    f, c, g = (INK, WHT, k ** .5) if dark else (WHT, INK, k ** .5)
    if mouth != "shut":
        p.shape(sm(T([(-14, 8), (10, 14), (32, 24), (38, 33), (28, 39), (6, 34), (-16, 24)]), 9), f, lw)
        p.poly(sm(T([(-6, 8), (40, 4), (32, 25), (10, 18)]), 6), INK)
        if mouth == "pant":
            t = tongue
            p.shape(sm(T([(16, 14), (32, 16), (38 + 2 * t, 26 + 6 * t), (36, 40 + 12 * t), (24, 42 + 12 * t), (20, 28)]), 8), COL, lw * .8)
        else:
            for a, h in ((12, 9), (22, 10), (32, 11)):
                p.poly(T([(a - 4, 20 + (a - 12) * .3), (a + 1, 20 - h + (a - 12) * .3), (a + 6, 22 + (a - 12) * .3)]), WHT)
    if prey:
        prey()
    p.shape(sm(T([(-32, 6), (-33, -14), (-20, -30), (0, -33), (14, -24), (30, -16), (46, -14), (54, -4), (48, 7), (30, 10), (10, 12), (-10, 22), (-26, 18)]), 10), f, lw)
    if mouth == "snarl":
        for a, h in ((22, 10), (32, 9), (42, 8)):
            p.poly_ink(T([(a - 4, 9 - (a - 22) * .1), (a + 1, 9 + h), (a + 5, 8 - (a - 22) * .1)]), WHT, 3 * g)
        p.stroke(T([(22, -8), (30, -4), (38, -6)]), 5 * g, c, .3, .4, n=20)
    p.shape(sm(T([(42, -17), (52, -18), (59, -10), (54, -2), (45, -4)]), 8), INK, 1.5)
    q = T([(9, -10)])[0]
    if look == "wide":
        p.blot(q, 9.5 * k, INK, .06); p.blot(q, 6.4 * k, WHT, .06); p.blot((q[0] + 2 * k * m, q[1]), 3.2 * k, INK, .06)
    elif look == "glad":
        p.stroke(T([(1, -7), (9, -14), (17, -8)]), 6 * g, c, .3, .3, n=24)
    else:
        p.blot(q, 5.2 * k, c, .08)
        if look == "angry":
            p.stroke(T([(-2, -23), (8, -20), (18, -13)]), 6.5 * g, c, .3, .3, n=20)
    a = math.radians(ear)
    R = lambda q: T([(-14 + (u + 14) * math.cos(a) - (v + 22) * math.sin(a), -22 + (u + 14) * math.sin(a) + (v + 22) * math.cos(a)) for u, v in q])
    o = sm(R([(-9, -27), (-22, -30), (-36, -14), (-43, 8), (-38, 27), (-26, 27), (-16, 12), (-9, -6)]), 9)
    if dark:
        for g, c in ((9.0, INK), (3.4, WHT), (.2, COL)):
            p._fat(o, g, c)
    else:
        p.shape(o, COL, lw)


def leg(p, pts, w=10.0):
    """A leg with its paw: the last point lies before the foot."""
    limb(p, pts, w)
    p.blot(pt(p, *pts[-1]), w * .62, INK, .06, n=30)


def trunk(p, spine, far, near, tail, k=1.0):
    """Everything of a dog but its head, in page points: spine from the rump to the neck, the legs behind it and before it, the tail."""
    w = 10.5 * k
    for l in far:
        leg(p, l, w * .9)
    p.stroke(at(p, tail), w * .9, INK, press=[(0, 1), (1, .5)], n=50)
    p.stroke(at(p, spine), 25 * k, INK, press=[(0, .74), (.35, .68), (.8, 1), (1, .8)], n=80)
    for e, r in ((spine[0], 9.4), (spine[-1], 9)):
        p.blot(pt(p, *e), r * k, INK, .05)
    for l in near:
        leg(p, l, w)


def dog(p, x, y, k=1.0, pose="fly", deg=0.0, m=1, head_=0.0, **q):
    """A whole dog, about 170 k px long, the middle of its back at (x, y), looking to the right (m = -1: left).
    pose: fly (stretched out in a run) | stand | sit"""
    G = lambda pts: [(a - p.c[0], b - p.c[1]) for a, b in at(p, [(u * m, v) for u, v in pts], x, y, deg, k)]
    spine, far, near, tail, h = {
        "fly": ([(-40, 0), (-14, 6), (14, 4), (36, -6), (54, -28)], [[(30, 4), (54, 26), (80, 20)], [(-36, 2), (-58, 16), (-80, 8)]], [[(26, 6), (42, 34), (66, 40)], [(-34, 4), (-50, 30), (-76, 32)]],
                [(-38, -2), (-62, -16), (-72, -42)], (64, -40)),
        "stand": ([(-38, 0), (-12, 4), (16, 2), (34, -8), (44, -28)], [[(32, 2), (40, 24), (38, 48)], [(-34, 2), (-26, 24), (-32, 48)]], [[(26, 4), (22, 26), (24, 50)], [(-36, 2), (-48, 24), (-46, 50)]],
                  [(-38, -4), (-58, -18), (-62, -44)], (54, -44)),
        "sit": ([(-30, 34), (-14, 12), (4, -10), (14, -30)], [[(8, -6), (24, 20), (26, 48)]], [[(4, -4), (12, 22), (12, 50)], [(-30, 34), (-8, 26), (-14, 48), (2, 50)]], [(-32, 38), (-54, 42), (-68, 22)], (26, -46))}[pose]
    trunk(p, G(spine), [G(l) for l in far], [G(l) for l in near], G(tail), k)
    h = G([h])[0]
    muzzle(p, h[0], h[1], k, deg + head_, m, **q)


def goo(p, pts, fill=WHT, lw=LW, sharp=()):
    """A slime in whatever form it has just been forced into."""
    p.shape(sm(at(p, pts), 10, sharp), fill, lw)


def snout(p, x, y, k=1.0, deg=0.0, ears=(30, 30), mouth="pant", look="dot", dark=False, lw=LW):
    """The head of a dog from the front, 74 k px wide without its ears, 78 k px high, its middle at (x, y).
    ears = how many degrees the left and the right one stand off (0 = hanging down, 90 = level)."""
    T = lambda q: at(p, q, x, y, deg, k)
    f, c, g = (INK, WHT, k ** .5) if dark else (WHT, INK, k ** .5)
    if mouth == "pant":
        p.shape(sm(T([(-14, 22), (0, 24), (14, 22), (17, 40), (12, 54), (0, 58), (-12, 54), (-16, 40)]), 8), COL, lw * .9)
        p.stroke(T([(0, 30), (1, 40), (0, 47)]), 5 * g, INK, .2, .5, n=20)
    p.shape(sm(T([(-24, -32), (0, -38), (24, -32), (33, -10), (30, 8), (34, 22), (22, 35), (0, 32), (-22, 35), (-34, 22), (-30, 8), (-33, -10)]), 10), f, lw)
    for s, a in zip((-1, 1), ears):
        a = math.radians(a)
        q = [(-6, -4), (9, -6), (20, 12), (22, 36), (13, 54), (0, 52), (-7, 34), (-8, 12)]
        o = sm(T([(s * (24 + u * math.cos(a) + v * math.sin(a)), -29 - u * math.sin(a) + v * math.cos(a)) for u, v in q]), 9)
        if dark:
            for g, h in ((9.0, INK), (3.4, WHT), (.2, COL)):
                p._fat(o, g, h)
        else:
            p.shape(o, COL, lw)
    p.shape(sm(T([(-13, -2), (0, -5), (13, -2), (10, 9), (0, 14), (-10, 9)]), 8), INK if not dark else WHT, 1.2)
    if mouth == "snarl":
        p.shape(sm(T([(-24, 17), (0, 14), (24, 17), (22, 33), (0, 36), (-22, 33)]), 8), INK, 2)
        for i in range(5):
            a = -18 + 9 * i
            p.poly(T([(a - 5, 16), (a, 28 if i % 4 == 0 else 24), (a + 5, 16)]), WHT)
    else:
        p.stroke(T([(-21, 16), (-12, 23), (0, 14), (12, 23), (21, 16)]), 5.6 * g, c, .2, .2, n=60)
    for s in (-1, 1):
        q = T([(s * 14, -13)])[0]
        if look == "wide":
            p.blot(q, 9.5 * k, INK, .06); p.blot(q, 6.4 * k, WHT, .06); p.blot(q, 3.2 * k, INK, .06)
        elif look == "glad":
            p.stroke(T([(s * 14 - 7, -10), (s * 14, -17), (s * 14 + 7, -10)]), 6 * g, c, .3, .3, n=24)
        else:
            p.blot(q, 5.2 * k, c, .08)
            if look == "angry":
                p.stroke(T([(s * 25, -27), (s * 15, -23), (s * 6, -17)]), 6.5 * g, c, .3, .3, n=20)


def wind(p, pts, w, lw=6.0, dry=.4):
    """The air something fast has torn after it, along pts."""
    q = at(p, pts)
    pr = [(0, .04), (.4, .6), (.75, 1), (.93, .7), (1, .15)]
    p.stroke(q, w + 2 * lw, INK, press=pr, rough=.05, n=110)
    p.stroke(q, w, COL, press=pr, rough=.06, dry=dry, n=110)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def comet(p, pts, w, k, deg=0.0, m=1, **q):
    """A dog so fast that only its head is left of it, and the air behind it: the way pts ends at its neck."""
    c = at(p, pts)
    pr = [(0, .03), (.3, .4), (.7, .86), (1, 1)]
    p.stroke(c, w + 14, INK, press=pr, rough=.05, n=120)
    p.blot(c[-1], w / 2 + 7, INK, .04)
    p.stroke(c, w, COL, press=pr, rough=.06, dry=.35, n=120)
    p.blot(c[-1], w / 2, COL, .04)
    x, y = pts[-1]
    a = math.radians(deg)
    muzzle(p, x + (16 * m * math.cos(a) + 6 * math.sin(a)) * k, y + (16 * m * math.sin(a) - 6 * math.cos(a)) * k, k, deg, m, **q)


def pawed(p, pts, k=1.0, deg=0.0):
    """A foreleg thrown forward, seen from in front: at the end of pts a paw with its sole to us."""
    limb(p, pts, 15 * k)
    T = lambda q: at(p, q, *pts[-1], deg, k)
    p.shape(sm(T([(-23, 4), (-20, -16), (-8, -24), (8, -25), (21, -16), (24, 5), (15, 22), (0, 26), (-15, 22)]), 9), WHT, 8 * k ** .5)
    p.shape(sm(T([(-11, 11), (-6, 1), (6, 1), (12, 10), (6, 17), (-6, 17)]), 8), COL, 0, None)
    for a, b in ((-13, -5), (-5, -14), (6, -14), (14, -5)):
        p.blot(T([(a, b)])[0], 4.8 * k, COL, .08)


def ic_pack(f, v):
    """모두 달려: he whistles, and there they go."""
    p = page(801)
    comet(p, [(-98, -26), (-60, -40), (-14, -46), (14, -44)], 50, .96, -4, mouth="snarl", ear=30, look="angry", dark=True)
    comet(p, [(-98, 56), (-62, 44), (-22, 35), (8, 32)], 62, 1.12, -8, mouth="pant", ear=38, look="glad", lw=8)
    return inside(p)


def ic_pack_awake(f, v):
    """The captain's pack turns round and comes back: there is no end to them."""
    p = page(802)
    for a, d, m, q in ((-62, 16, 1, dict(mouth="shut", look="glad")), (118, 16, -1, dict(mouth="snarl", look="angry", dark=True))):
        r = [(math.cos(math.radians(t)) * 58, math.sin(math.radians(t)) * 58) for t in np.linspace(a - 150, a - 4, 8)]
        comet(p, r, 50, 1.0, d, m, ear=16, lw=7.5, **q)
    return inside(p)


def ic_dog(f, v):
    """Handed down: one of them, and it jumps right at you."""
    p = page(803)
    p.flare(pt(p, 0, 24), 88, 13, COL, .74, 8, rot=.3, sq=.9, rough=.14)
    pawed(p, [(-20, 40), (-50, 60)], .98, -18)
    pawed(p, [(20, 40), (54, 52)], .98, 16)
    snout(p, 0, -20, 1.26, -5, (38, 66), "pant", "dot", lw=8)
    return inside(p)


# --- the cards --------------------------------------------------------------------------------------------------------------

def same(f, v):
    """맞힌 적 물기: the disc is still sticking in it, and there the dog hangs already."""
    p = sheet(811)
    trunk(p, [(-118, 88), (-116, 60), (-110, 30), (-92, 4)], [[(-106, 26), (-82, 44), (-76, 64)], [(-118, 86), (-100, 102), (-102, 122)]],
          [[(-110, 28), (-92, 50), (-96, 70)], [(-118, 88), (-130, 108), (-124, 126)]], [(-120, 90), (-142, 102), (-148, 82)], .95)
    muzzle(p, -84, -10, .95, -8, look="angry", ear=26, mouth="snarl", prey=lambda: goo(
        p, [(-26, 97), (-18, 56), (-14, 26), (-30, 12), (-58, 14), (-70, 6), (-66, -8), (-48, -10), (-20, -12), (2, -38), (24, -64), (52, -68), (74, -46), (88, -4), (96, 48), (98, 97), (40, 101)]))
    wind(p, [(-126, -84), (-70, -112), (-10, -114), (40, -96), (64, -84)], 34)
    disc(p, 48, -84, 1.0, -24, .52)
    p.poly(sm(at(p, [(12, -44), (26, -62), (50, -58), (74, -46), (82, -18), (50, -20), (22, -24)]), 9), WHT)
    ln(p, [(8, -50), (38, -58), (78, -44)], 7)
    eye(p, 24, -6, 13, "wide", -.8, .2)
    eye(p, 56, -6, 14, "wide", -.8, .2)
    ln(p, [(30, 34), (42, 28), (54, 36), (66, 30)], 7)
    return fit(p)


def hold(f, v):
    """꽉 물기: once those teeth are shut they are shut."""
    p = sheet(812)
    def prey():
        goo(p, [(4, 24), (26, 16), (52, 14), (66, 28), (74, 66), (88, 104), (88, 134), (44, 142), (0, 136), (-10, 108), (2, 70)])
        eye(p, 22, 74, 13, "wide", 0, -1)
        eye(p, 54, 72, 13, "wide", 0, -1)
        ln(p, [(26, 110), (38, 104), (50, 112)], 7)
    muzzle(p, -10, -20, 2.1, -4, mouth="snarl", look="angry", ear=-6, lw=8.5, prey=prey)
    return fit(p)


def far(f, v):
    """멀리 던지기: so far that it comes back from behind."""
    p = sheet(813)
    p.blot(pt(p, 2, 22), 66, INK, .02)
    p.blot(pt(p, 0, 20), 58, WHT, .02)
    p.shape(sm(at(p, [(-46, -8), (-24, -26), (-4, -20), (-8, 0), (-22, 8), (-16, 28), (-28, 42), (-44, 26)]), 8), COL, 5)
    p.shape(sm(at(p, [(14, 26), (38, 14), (50, 26), (40, 50), (18, 66), (8, 48)]), 8), COL, 5)
    swoosh(p, 0, 20, 92, -52, 192, 32)
    disc(p, -86, 6, .84, -80, .5)
    fig(p, .86, None, head=(4, -110), neck=(3, -90), hip=(-2, -62), el1=(22, -84), ha1=(42, -96), el2=(-16, -80), ha2=(-30, -66), kn1=(12, -50), ft1=(17, -34), kn2=(-12, -48), ft2=(-18, -34), lw=7)
    head(p, 4, -110, 20, "calm", 5)
    ranger(p, 1, -131, .82, -9)
    return fit(p)


def joy(f, v):
    """신나서 달리기: the dog is beside itself with joy, and he has to see that he keeps up."""
    p = sheet(814)
    wind(p, [(-136, 74), (-90, 62), (-20, 60), (40, 68), (74, 62)], 30)
    fig(p, 1.05, None, head=(-36, -72), neck=(-56, -64), hip=(-98, -72), el1=(-28, -40), ha1=(2, -30), el2=(-34, -46), ha2=(4, -36), kn1=(-122, -92), ft1=(-146, -108), kn2=(-126, -66), ft2=(-150, -72), lw=8)
    head(p, -36, -72, 23, None)
    eye(p, -34, -76, 5.5, "wide", .5, 0)
    eye(p, -19, -75, 6, "wide", .5, 0)
    p.blot(pt(p, -27, -60), 5, INK, .1, 1.3)
    ranger(p, -43, -100, .8, -20)
    dog(p, 14, 24, 1.05, "fly", -4, mouth="pant", ear=24, look="glad")
    limb(p, [(-28, -40), (4, -26), (24, -26)], 9.5)
    return fit(p)


def guard(f, v):
    """주인 지키기: whoever wants to get at him has to get past this first."""
    p = sheet(821)
    p.flare(pt(p, 0, -44), 104, 17, COL, .8, 8, rot=.1, rough=.12)
    for s in (-1, 1):
        limb(p, [(s * 42, -4), (s * 62, 44), (s * 60, 100)], 17)
        p.shape(sm(at(p, [(s * 40, 114), (s * 38, 98), (s * 52, 88), (s * 72, 90), (s * 86, 104), (s * 84, 116)]), 9), WHT, 7)
        for u in (55, 68):
            ln(p, [(s * u, 101), (s * u, 112)], 5.5)
    for s in (-1, 1):
        limb(p, [(s * 12, 106), (s * 30, 112), (s * 22, 92)], 9)
    head(p, 0, 88, 25, None)
    for x in (-9, 10):
        eye(p, x, 90, 7, "wide", 0, -.7)
    ranger(p, 0, 66, .72, 5)
    snout(p, 0, -40, 1.5, 0, (24, 38), "snarl", "angry", lw=8.5)
    return fit(p)


def more(f, v):
    """세 마리 더: he whistled for six. That is not six."""
    p = sheet(822)
    for x, y, k, d, e, q in ((2, -92, .88, 6, (60, 66), dict(mouth="pant", look="glad")),
                             (-42, -26, .94, -10, (66, 24), dict(mouth="snarl", look="angry", dark=True)), (50, -30, .94, 10, (18, 66), dict(mouth="pant", look="dot")),
                             (-80, 52, 1.0, -12, (56, 8), dict(mouth="pant", look="glad")), (82, 48, 1.0, 10, (8, 54), dict(mouth="pant", look="dot", dark=True)),
                             (0, 62, 1.12, 3, (36, 44), dict(mouth="pant", look="wide"))):
        snout(p, x, y, k, d, e, **q)
    return fit(p)


def refund(f, v):
    """많이 넘어뜨리기: he has heaped them all up on the big button, and it goes down."""
    p = sheet(823)
    button(p, 0, 122, 1.46, .2, lw=8)
    for y, w, x in ((40, 80, 0), (5, 74, 5), (-30, 68, -5)):
        goo(p, [(x - w + 6, y + 14), (x - w, y), (x - w * .84, y - 16), (x, y - 13), (x + w * .84, y - 18), (x + w, y), (x + w - 5, y + 14), (x + w * .6, y + 21), (x - w * .6, y + 21)])
    for x, y, r, kind in ((-36, 46, 7, "squint"), (32, 11, 6.5, "out"), (-42, -27, 7, "out")):
        for i in (-1, 1):
            eye(p, x + 12 * i, y, r, kind, -i)
    dog(p, 4, -92, .94, "sit", 0, mouth="pant", look="glad", ear=8)
    return fit(p)


def weak(f, v):
    """겁먹은 적: it is only a very small dog. All the same."""
    p = sheet(824)
    for a, b in ((-24, -40), (24, 42)):
        p.shape(at(p, [(a - 9, 40), (a + 9, 40), (b + 8, 108), (b - 8, 108)]), COL, 6.5)
    p.shape(at(p, [(-24, 72), (24, 72), (26, 83), (-26, 83)]), COL, 6)
    p.shape(sm(at(p, [(-52, 32), (0, 27), (52, 32), (52, 46), (0, 51), (-52, 46)]), 8, (0, 2, 3, 5)), COL, LW)
    goo(p, [(-40, 34), (-46, 6), (-38, -20), (-44, -52), (-26, -88), (4, -98), (32, -86), (46, -52), (40, -20), (48, 4), (42, 34), (0, 38)])
    eye(p, -13, -56, 13, "wide", .7, .8)
    eye(p, 18, -56, 14, "wide", .7, .8)
    p.shape(sm(at(p, [(-14, -18), (4, -28), (22, -18), (24, 2), (4, 12), (-15, 2)]), 8), INK, 1.5)
    p.shape(sm(at(p, [(-8, 2), (4, -5), (18, 2), (4, 8)]), 8), COL, 0, None)
    for q in ([(-60, -62), (-54, -46), (-62, -30)], [(-74, -56), (-69, -46), (-75, -34)], [(62, -66), (57, -50), (65, -34)], [(76, -60), (72, -49), (78, -38)]):
        ln(p, q, 7)
    dog(p, 122, 80, .64, "sit", 0, -1, mouth="pant", look="glad", lw=6)
    return fit(p)


def nag(f, v):
    """강아지: it does not let go, and it finds that a very good game."""
    p = sheet(831)
    trunk(p, [(-70, -22), (-44, -2), (-10, 26), (18, 40), (40, 30)], [[(20, 42), (52, 62), (90, 60)], [(-70, -20), (-46, 22), (-62, 66)]], [[(6, 44), (22, 76), (66, 80)], [(-72, -18), (-88, 24), (-82, 78)]],
          [(-70, -26), (-62, -56), (-44, -76)], 1.15)
    swoosh(p, -72, -26, 68, -170, -28, 26, dry=.5)
    muzzle(p, 48, 6, 1.2, 8, mouth="snarl", look="glad", ear=14, lw=8, prey=lambda: goo(
        p, [(66, 22), (84, 12), (104, 20), (122, 6), (146, 8), (164, 34), (168, 76), (132, 82), (96, 78), (92, 48), (74, 38)]))
    eye(p, 122, 36, 10, "wide", -1, -.2)
    eye(p, 146, 38, 11, "wide", -1, -.2)
    return fit(p)


def ride(f, v):
    """원반 던지기: it went out alone and comes back with company."""
    p = sheet(832)
    swoosh(p, 6, -28, 92, -34, -206, 40)
    disc(p, 6, 36, 1.7, -12, .42, lw=8.5)
    goo(p, [(-52, 42), (-64, 18), (-56, -18), (-32, -44), (-4, -50), (18, -32), (32, -4), (50, 16), (44, 32), (10, 42), (-22, 48)])
    eye(p, -14, -14, 12, "wide", 1, .6)
    eye(p, 14, -10, 12, "wide", 1, .6)
    ln(p, [(-6, 18), (6, 12), (18, 19)], 7)
    return fit(p)


def paw(p, x, y, k=1.0, deg=0.0, sq=.7):
    """What a paw leaves behind, going up the page."""
    T = lambda q: [(p.c[0] + x + u * k, p.c[1] + y + v * k * sq) for u, v in [(a - p.c[0], b - p.c[1]) for a, b in at(p, q, 0, 0, deg)]]
    p.shape(sm(T([(-13, 12), (-8, -1), (0, -4), (8, -1), (13, 12), (5, 18), (-5, 18)]), 8), COL, 4.5)
    for a, b in ((-18, -5), (-7, -17), (7, -17), (18, -5)):
        c = T([(a, b)])[0]
        p.blot(c, 6.6 * k + 3.4, INK, .06, .85); p.blot(c, 6.6 * k, COL, .06, .85)


def gone(f, v):
    """모두 달려: right over it and away. One can see where they went."""
    p = sheet(833)
    goo(p, [(-120, 72), (-114, 44), (-78, 26), (-22, 20), (32, 21), (82, 28), (114, 46), (120, 72), (92, 96), (32, 104), (-36, 104), (-94, 96)])
    for x in (-82, -54):
        eye(p, x, 60, 8, "out")
    ln(p, [(-80, 85), (-69, 79), (-57, 86)], 7)
    for x, y, k, d in ((-8, 74, 1.05, 60), (38, 50, 1.0, 66), (78, 74, 1.05, 60)):
        paw(p, x, y, k, d)
    dog(p, 66, -84, .66, "fly", -16, mouth="shut", look="glad", ear=44, lw=6.5)
    dog(p, 6, -46, .76, "fly", -12, mouth="snarl", look="angry", ear=40, dark=True, lw=6.5)
    dog(p, -62, -14, .84, "fly", -10, mouth="pant", look="glad", ear=36, lw=7)
    return fit(p)


TINT = (94, 125, 106)
BOOK = {
    "ic_tamer_pack": flat(ic_pack),
    "ic_tamer_pack_awake": flat(ic_pack_awake),
    "ic_sub_pack": flat(ic_dog),
    "t_same": flat(same),
    "t_hold": flat(hold),
    "t_far": flat(far),
    "t_joy": flat(joy),
    "t_guard": flat(guard),
    "t_more": flat(more),
    "t_refund": flat(refund),
    "t_weak": flat(weak),
    "l_dog": flat(nag),
    "l_disc": flat(ride),
    "l_pack": flat(gone),
}
