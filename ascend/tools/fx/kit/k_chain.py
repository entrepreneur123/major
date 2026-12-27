"""사슬꾼: his things are a wide hat, links of iron and the weight at their end. What moves is always the iron."""
from kitbase import *


# --- his things ---------------------------------------------------------------------------------------------------------

def brim(p, x, y, k=1.0, deg=0.0, lw=LW, crown=WHT):
    """His hat, the middle of its brim at (x, y), about 84 k px wide."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-19, 0), (-21, -17), (-13, -29), (1, -27), (14, -30), (21, -17), (20, 0)]), 10), crown, lw)
    p.poly(sm(T([(-20, -3), (-21, -13), (0, -8), (21, -13), (20, -3), (0, 2)]), 8), COL)
    p.stroke(T([(-20, -13), (0, -8), (21, -13)]), 4.5, INK, .2, .2, n=40)
    p.shape(sm(T([(-44, -8), (-22, -3), (0, 0), (22, -3), (44, -9), (36, 4), (12, 8), (-12, 8), (-36, 4)]), 10, (0, 4)), WHT, lw)


def links(p, pts, n, a=13.0, b=8.0, lw=5.5, fill=WHT):
    """A chain along the way: links seen flat and links seen on edge by turns, each overlapping the next."""
    c = curve(at(p, pts), 200)
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]
    for i in range(n):
        u = (i + .5) / n * s[-1]
        q = np.array([np.interp(u, s, c[:, 0]), np.interp(u, s, c[:, 1])])
        e = np.array([np.interp(min(u + 3, s[-1]), s, c[:, 0]), np.interp(min(u + 3, s[-1]), s, c[:, 1])]) - q
        g = math.degrees(math.atan2(e[1], e[0]))
        o = lambda x, y: sm(at(p, [(-x, 0), (-x * .72, -y), (x * .72, -y), (x, 0), (x * .72, y), (-x * .72, y)], q[0] - p.c[0], q[1] - p.c[1], g), 8)
        if i % 2 == 0:
            p.shape(o(a, b), fill, lw)
            p.shape(o(a * .52, b * .34), INK, 0, None)
        else:
            p.shape(o(a * .86, b * .3), fill, lw)


def weight(p, x, y, k=1.0, deg=0.0, fill=INK, lw=LW):
    """The weight: an iron pear, its ring at the top; the middle of its body at (x, y), 78 k px wide, 96 k px high with the ring."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-11, -40), (-13, -54), (0, -63), (13, -54), (11, -40)]), 10), WHT, lw * .9)
    p.shape(sm(T([(-5, -42), (-5, -51), (0, -54), (5, -51), (5, -42)]), 8), INK, 0, None)
    p.shape(sm(T([(-15, -43), (0, -47), (15, -43), (24, -22), (38, 12), (37, 29), (22, 38), (-20, 38), (-38, 30), (-38, 12), (-25, -20)]), 10), fill, lw)
    sh = WHT if fill is not WHT else INK
    p.stroke(T([(20, -20), (29, 2), (30, 18)]), 8.5 * k ** .5, sh, .35, .5, n=40)
    p.blot(pt(p, *[v - c for v, c in zip(T([(27, 28)])[0], p.c)]), 3.6 * k ** .5, sh, .1)

def hoop(p, x, y, r, a0, a1, w, u0=0.0, u1=1.0, sq=.34, dry=.3):
    """swoosh(), but only the part u0..u1 of its way: a ring round something has a half behind it and a half before it."""
    u = np.linspace(u0, u1, 9)
    pr = list(zip(np.linspace(0, 1, 9), np.interp(u, (0, .35, .75, .93, 1), (.03, .42, .95, 1, .8))))
    way = lambda v: ring_pts(pt(p, x, y), r, a0 + (a1 - a0) * v, a0 + (a1 - a0) * u1, sq, 13)
    p.stroke(way(u0), w + 12, INK, press=pr, rough=.04, n=110)
    p.stroke(way(u0 - .04 if u0 else 0), w, COL, press=pr, rough=.05, dry=dry, n=110)


def turn(p, x, y, r, h, sag):
    """One turn of the storm seen from the front: a sickle of wind lying on its back, 2 r wide."""
    lo = [(x + math.cos(a) * r, y + math.sin(a) * (sag + h)) for a in np.linspace(math.pi * .98, .02, 9)]
    hi = [(x + math.cos(a) * r * .97, y + math.sin(a) * sag) for a in np.linspace(.12, math.pi * .88, 7)]
    p.shape(sm(at(p, lo + hi), 8), COL, 6.5)
    for u, n in ((.38, (150, 70)), (.66, (120, 40))):
        p.stroke(at(p, [(x + math.cos(math.radians(a)) * r * .92, y + math.sin(math.radians(a)) * (sag + h * u)) for a in np.linspace(*n, 7)]), 3.6, WHT, .3, .6, n=50)


def him(p, k, face=None, tip=0.0, big=.82, crown=WHT, **q):
    """The stick man under his hat, every joint given in page points (head, neck, hip, el1, ha1, ...); tip = how the hat sits."""
    man(p, 0, 0, k, {n: (x / k, y / k) for n, (x, y) in q.items()}, face)
    a = math.radians(tip)
    brim(p, q["head"][0] + math.sin(a) * 19 * k, q["head"][1] - math.cos(a) * 19 * k, big * k, tip, LW, crown)


def look(p, x, y, k, kind, deg=0.0, kx=1.0, r=9.0, dx=0.0, dy=0.0, apart=11.0, at_=(9, -34)):
    """The two eyes of a slime that was drawn with foe(p, x, y, k, eyes="none", deg=deg, kx=kx)."""
    for i in (-1, 1):
        q = at(p, [(at_[0] + i * apart, at_[1])], x, y, deg, k, kx)[0]
        eye(p, q[0] - p.c[0], q[1] - p.c[1], r, kind, dx if kind != "squint" else -i, dy)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_storm(f, v):
    """쇠사슬 폭풍: the weight flies round on its chain, the air torn after it."""
    p = page(501)
    swoosh(p, 0, 8, 78, 20, 312, 40)
    links(p, [(-14, 22), (6, 2), (30, -26)], 4, 17, 10.5, 7)
    weight(p, 50, -48, 1.02, 40)
    fist(p, -34, 38, .62, -42, sleeve=WHT, lw=8)
    return p


def ic_storm_awake(f, v):
    """Two weights, one at each end."""
    p = page(502)
    swoosh(p, 0, 0, 80, 150, 312, 38)
    swoosh(p, 0, 0, 80, -30, 132, 38)
    links(p, [(-34, 34), (0, 0), (34, -34)], 5, 16, 10, 7)
    weight(p, 52, -50, .84, 45)
    weight(p, -52, 50, .84, 225)
    return p


def ic_sub(f, v):
    """Handed down: the weight comes down, the floor jumps."""
    p = page(503)
    pow_(p, 0, 26, 92, 11, COL, .56, 8, rot=.35, heart=None)
    links(p, [(4, -104), (-4, -86), (0, -68)], 3, 14, 9, 7)
    weight(p, 0, -8, 1.24, 0)
    for s in (-1, 1):                                   # the slabs of the floor, thrown up on both sides
        p.poly_ink(at(p, [(s * 34, 52), (s * 62, 26), (s * 82, 42), (s * 58, 64)]), WHT, 6.5)
        p.poly_ink(at(p, [(s * 10, 58), (s * 40, 60), (s * 34, 82), (s * 6, 78)]), WHT, 6.5)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def brace(f, v):
    """회전 방어: behind the whirling chain nothing gets at him: what they throw flies off."""
    p = page(511)
    swoosh(p, 0, -58, 84, 50, 372, 26, sq=.36, dry=.2)
    man(p, -4, 92, 1.12, {"head": (0, -96), "el1": (14, -84), "ha1": (8, -128), "el2": (-22, -62), "ha2": (-32, -40)}, "calm")
    brim(p, -4, -30, .9)
    links(p, [(6, -50), (36, -34), (66, -40)], 5, 11, 7, 5)
    weight(p, 74, -48, .42, 60)
    for x, y, r, a in ((-86, 8, 13, 200), (84, 26, 11, -20), (-62, -96, 10, 230)):
        o = [(math.cos(t) * r * q, math.sin(t) * r * q) for t, q in zip(np.linspace(0, TAU, 7, endpoint=False), (1, .85, 1.1, .9, 1.05, .8, 1.1))]
        p.poly_ink(at(p, o, x, y), COL, 5.5)
        hit(p, x - math.cos(math.radians(a)) * 26, y - math.sin(math.radians(a)) * 26, a + 24, 12, 6)
        hit(p, x - math.cos(math.radians(a)) * 24, y - math.sin(math.radians(a)) * 24, a - 24, 12, 6)
    return p


def long(f, v):
    """긴 사슬: so long that he does not even see whom it hits."""
    p = page(512)
    man(p, -72, 94, .82, {"el1": (18, -70), "ha1": (34, -82), "el2": (-18, -64), "ha2": (-26, -46), "kn1": (16, -24), "ft1": (24, 0), "ft2": (-18, 0)}, "eyes")
    brim(p, -72, -6, .72)
    links(p, [(-42, 26), (-22, 6), (-8, 44), (14, 66), (26, 20), (4, -26), (-6, -66), (28, -88), (62, -66), (70, -34)], 21, 10.5, 6.8, 4.6)
    foe(p, 62, 94, 1.0, eyes="wide", lw=7)
    weight(p, 72, -4, .62, 170, COL)
    hit(p, 34, 30, 205, 15, 7)
    hit(p, 98, 26, -30, 10, 7)
    return p


def heavy(f, v):
    """무거운 추: under this weight a slime is a pancake."""
    p = page(513)
    weight(p, 4, -8, 1.6, 0, COL, 9)
    form(p, [(-98, 84), (-90, 66), (-62, 58), (0, 62), (64, 57), (92, 66), (99, 84), (80, 96), (0, 97), (-80, 96)])
    eye(p, -80, 50, 13, "wide", -.4, -.6)
    eye(p, 84, 48, 13, "wide", .4, -.6)
    ln(p, [(-14, 82), (0, 77), (14, 82)], 6)
    hit(p, -84, 20, 215, 17)
    hit(p, 88, 18, -35, 17)
    return p


def bind(f, v):
    """발 묶기: it runs, but its feet are in the chain and the weight stays where it is: down it goes."""
    p = page(521)
    weight(p, -66, 56, .9, -10, COL)
    limb(p, [(6, 26), (2, 56), (-10, 88), (4, 92)], 9.5)
    limb(p, [(38, 34), (24, 62), (8, 86), (22, 92)], 9.5)
    links(p, [(-76, -2), (-66, -24), (-44, -18), (-34, 14), (-26, 50), (-12, 68)], 8, 11.5, 7.2, 5)
    links(p, [(-14, 66), (4, 76), (28, 68)], 3, 14, 8.6, 5.2)
    foe(p, 20, 36, 1.5, eyes="none", deg=24)
    look(p, 20, 36, 1.5, "wide", 24, r=12, dx=.8, dy=.8, at_=(7, -36))
    sweat(p, -8, -74, 235, 9)
    return p


def gather(f, v):
    """끌어모으기: one pull, and three of them are one bundle."""
    p = page(522)
    form(p, [(-34, 92), (-40, 40), (-34, 20), (-36, -28), (-16, -58), (14, -58), (34, -30), (32, 18), (40, 42), (36, 92)])
    form(p, [(-88, 94), (-94, 62), (-78, 42), (-70, 28), (-84, 6), (-74, -26), (-46, -34), (-22, -14), (-20, 16), (-30, 34), (-22, 56), (-18, 94)])
    form(p, [(20, 95), (18, 58), (34, 38), (24, 20), (24, -6), (42, -26), (70, -20), (84, 6), (74, 30), (84, 46), (96, 66), (90, 94)])
    eye(p, -10, -30, 9, "wide", 0, .6)
    eye(p, 12, -30, 9, "wide", 0, .6)
    eye(p, -58, 0, 8, "squint", 1)
    eye(p, -36, 2, 8, "squint", -1)
    eye(p, 37, 2, 6.5, "out")
    eye(p, 58, 3, 6.5, "out")
    links(p, [(-82, 30), (-50, 44), (0, 50), (46, 42), (80, 26), (90, -14), (84, -52)], 11, 17.5, 11.5, 5.5, COL)
    fist(p, 78, -78, .6, -78, sleeve=COL)
    return p


def haul(f, v):
    """추 당겨 오기: he goes home with it over his shoulder; whoever is in the way comes along."""
    p = page(523)
    foe(p, -2, 97, .86, eyes="none", deg=8)
    foe(p, -66, 8, .84, eyes="none", deg=-24)
    look(p, -66, 8, .84, "out", -24, r=6.5)
    weight(p, -58, 46, 1.04, 66, COL)
    look(p, -2, 97, .86, "wide", 8, r=8.5, dx=-.7, dy=-.3, at_=(12, -36))
    links(p, [(2, 16), (26, 8), (52, -6)], 4, 11.5, 7.2, 5)
    him(p, 1.04, "angry", 12, .72, head=(68, -44), neck=(58, -18), hip=(50, 30), el2=(68, 10), ha2=(80, -8), el1=(76, 4), ha1=(86, -12),
        kn1=(82, 52), ft1=(78, 95), kn2=(54, 64), ft2=(44, 96))
    return p


def pile(f, v):
    """모아 찍기: the more of them lie under it, the harder it came down."""
    p = page(524)
    p.flare(pt(p, -3, -22), 95, 12, COL, .76, 8, rot=-1.31, sq=.76, rough=.1)
    form(p, [(-74, 88), (-80, 70), (-64, 56), (0, 52), (64, 57), (80, 72), (76, 90), (48, 97), (-48, 97)])
    form(p, [(-64, 48), (-70, 34), (-54, 23), (0, 26), (56, 21), (70, 33), (66, 48), (38, 56), (-42, 56)])
    form(p, [(-54, 17), (-60, 3), (-44, -5), (0, 0), (46, -7), (59, 3), (55, 17), (28, 26), (-32, 26)])
    weight(p, 0, -36, .92, 4)
    for x, y, d in ((-46, -14, -.5), (45, -17, .5)):
        eye(p, x, y, 10.5, "wide", d, -.5)
    eye(p, 26, 40, 6.5, "out")
    eye(p, 49, 39, 6.5, "out")
    eye(p, -48, 76, 8.5, "squint", 1)
    eye(p, -18, 77, 8.5, "squint", -1)
    return p


def roam(f, v):
    """돌면서 달리기: he runs inside his own storm as in a wheel."""
    p = page(525)
    swoosh(p, -4, 8, 82, -36, 306, 30, dry=.25)
    him(p, 1.02, "angry", 14, head=(10, -36), neck=(-2, -12), hip=(-16, 22), el1=(24, -4), ha1=(34, -24), el2=(-26, -2), ha2=(-42, -16),
        kn1=(20, 26), ft1=(16, 58), kn2=(-22, 50), ft2=(-52, 46))
    links(p, [(34, -24), (48, -42), (56, -56)], 3, 10, 6.6, 4.6)
    weight(p, 66, -60, .62, 45)
    return p


def wonsim(f, v):
    """원심력: he spins on one toe like a dancer, and what hangs on the brim of his hat stands out to both sides."""
    p = page(526)
    for w, c in ((30, INK), (18, COL)):                 # the floor under his toe goes round
        p.stroke(ring_pts(pt(p, 0, 84), 60, 100, 420, .2, 13), w, c, press=[(0, .1), (.45, .8), (.75, 1), (1, .1)], n=110)
    for x, y, k, d, w in ((-68, 14, .7, 156, [(-46, -44), (-58, -24), (-68, 8)]), (70, -16, .6, 142, [(48, -52), (60, -42), (69, -20)])):
        links(p, w, 4, 9.5, 6.4, 4.8)
        foe(p, x, y, k, eyes="none", deg=d if x > 0 else -d)
        look(p, x, y, k, "out", d if x > 0 else -d, r=5, apart=11.5, at_=(9, -32))
    him(p, 1.2, "calm", -4, 1.1, COL, head=(0, -30), neck=(0, -4), hip=(0, 38), el1=(22, 10), ha1=(4, 20), el2=(-22, 10), ha2=(-3, 18),
        kn1=(28, 50), ft1=(4, 64), kn2=(-2, 64), ft2=(0, 92))
    return p


def sweep(f, v):
    """사슬 휩쓸기: a hoop of iron round his hips, and all round him it is swept."""
    p = page(527)
    foe(p, 58, 2, .78, eyes="none", deg=32)
    look(p, 58, 2, .78, "out", 32, r=6)
    hoop(p, 2, 32, 80, -170, 164, 32, 0, .6)
    him(p, 1.12, "calm", -8, head=(-8, -42), neck=(-4, -16), hip=(8, 32), el1=(24, -8), ha1=(38, -30), el2=(-38, -12), ha2=(-52, -34),
        kn1=(24, 62), ft1=(20, 97), kn2=(-14, 64), ft2=(-18, 97))
    hoop(p, 2, 32, 80, -170, 164, 32, .5, 1)
    weight(p, -62, 40, .7, -74)
    return p


def storm(f, v):
    """쇠사슬 폭풍: the storm itself, and who got into it."""
    p = page(528)
    swoosh(p, 0, -56, 80, 172, 366, 18, sq=.3, dry=.15)
    foe(p, 6, -26, 1.0, eyes="none", deg=14)
    look(p, 6, -26, 1.0, "wide", 14, r=10, dx=-.5, dy=-.8)
    for x, y, r, h in ((8, 74, 18, 20), (0, 48, 34, 24), (6, 16, 52, 28), (-3, -18, 68, 32)):
        turn(p, x, y, r, h, r * .16)
    turn(p, 0, -56, 84, 36, 16)
    links(p, [(-56, 8), (-20, 26), (22, 24), (52, 4)], 7, 12, 7.8, 5.2)
    weight(p, 70, -14, .6, 58)
    return p


TINT = (31, 94, 255)
BOOK = {
    "ic_chain_storm": flat(ic_storm),
    "ic_chain_storm_awake": flat(ic_storm_awake),
    "ic_sub_storm": flat(ic_sub),
    "t_brace": flat(brace),
    "t_long": flat(long),
    "t_heavy": flat(heavy),
    "t_bind": flat(bind),
    "t_gather": flat(gather),
    "t_haul": flat(haul),
    "t_pile": flat(pile),
    "t_roam": flat(roam),
    "l_wonsim": flat(wonsim),
    "l_sweep": flat(sweep),
    "l_storm": flat(storm),
}
