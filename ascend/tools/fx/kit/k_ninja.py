"""닌자: his things are the black band with its two long tails, a short straight blade and the throwing star. What one sees of him is
mostly where he has just been: a cut is a thin leaf that is open for a moment, and it is COL inside."""
from kitbase import *
from toys_cards import union


# --- his things ---------------------------------------------------------------------------------------------------------

def tails(p, x, y, k=1.0, deg=0.0, lw=LW, long=1.0):
    """The two ends of his headband, tied at (x, y), flying off to the left (deg turns them), about 60 k px long."""
    T = lambda q: at(p, [(a * long, b) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(4, -5), (-18, 0), (-34, 14), (-52, 22), (-48, 32), (-30, 29), (-10, 13), (3, 6)]), 8, (3, 4)), COL, lw * .85)
    p.shape(sm(T([(5, -7), (-18, -13), (-38, -8), (-66, -16), (-62, -3), (-38, 6), (-16, 3), (4, 6)]), 8, (3, 4)), COL, lw * .85)


def band(p, x, y, k=1.0, deg=0.0, look=1, mood="calm", fly=0.0, lw=LW, long=1.0):
    """The band round his head: the middle of his head at (x, y), his head 21 k px in radius. look = 1 / -1: where he faces.
    mood = how the slit is cut: calm | angry | shut. fly = how the tails fly (degrees, up is plus), long = 0: no tails."""
    T = lambda q: at(p, [(a * look, b) for a, b in q], x, y, deg, k)
    if long:
        q = T([(-20, -7)])[0]
        d = deg + (0 if look > 0 else 180)
        tails(p, q[0] - p.c[0], q[1] - p.c[1], k, d + fly * look, lw, long)
        p.blot(q, 6.5 * k + 1, INK, .08)
    p.poly(sm(T([(-22, -12), (-8, -17), (8, -15), (22, -11), (23, 2), (10, 5), (-8, 2), (-23, 1)]), 8), INK)
    o = {"calm": [(1, -7), (11, -6), (20, -4), (20, -1), (10, -2), (1, -3)],
         "angry": [(0, -10), (10, -6), (20, -2), (20, 2), (9, 0), (0, -4)],
         "shut": [(1, -4), (10, -2), (20, -3), (20, -1), (10, 1), (1, -1)]}[mood]
    p.poly(sm(T(o), 6), WHT)


def him(p, k, look=1, mood="calm", tilt=0.0, fly=0.0, long=1.0, **q):
    """The stick man with his band, every joint given in page points (head, neck, hip, el1, ha1, ...)."""
    man(p, 0, 0, k, {n: (x / k, y / k) for n, (x, y) in q.items()})
    band(p, q["head"][0], q["head"][1], k, tilt, look, mood, fly, long=long)


def blade(p, x, y, k=1.0, deg=0.0, fill=WHT, lw=LW):
    """His short straight sword, held at (x, y), its point 108 k px off along deg, the grip 24 k px behind."""
    T = lambda q: at(p, q, x, y, deg, k)
    g = lw / k
    p.shape(sm(T([(-24, -4), (8, -5), (8, 5), (-24, 4)]), 6, (0, 1, 2, 3)), INK, lw * .8)
    edge = [(12, -7), (52, -8.5), (86, -7), (108, 7), (64, 8.5), (12, 7)]
    tip = np.array(T([(84 + .46 * g, -7.6 - .73 * g), (108 + 2.3 * g, 7.5 + .7 * g), (84, 8 + .86 * g), (70, 0)]))
    p.poly(tip, INK)
    p.poly(tip + np.array([.28, .4]) * lw, INK)
    p.shape(sm(T(edge), 8, (0, 3, 5)), fill, lw)
    p.stroke(T([(20, 1.5), (54, 1), (86, 2)]), 4.0 * k ** .5, INK if fill is WHT else WHT, .3, .6, n=30)
    p.shape(sm(T([(5, -14), (12, -14), (12, 14), (5, 14)]), 6, (0, 1, 2, 3)), INK, lw * .5)


def star(p, x, y, r, deg=0.0, lw=LW):
    """A throwing star with four hooked points, r = middle to point."""
    s, c = math.sin(math.radians(deg)), math.cos(math.radians(deg))
    def way(g):
        o = []
        for i in range(4):
            for a, u, v in ((0, 1, 2.3), (.2, .66, 1.1), (.62, .42, 1), (1.12, .44, 1), (1.42, .68, 1.1)):
                q = TAU * i / 4 + a
                o.append((math.cos(q) * (r * u + g * v), math.sin(q) * (r * u + g * v)))
        return sm(at(p, [(u * c - v * s, u * s + v * c) for u, v in o], x, y), 7, (0, 5, 10, 15))
    p.poly(way(lw), INK)
    p.poly(way(lw) + np.array([.28, .4]) * lw, INK)
    p.poly(way(0), COL)
    p.shape(sm(at(p, [(math.cos(t) * r * .15, math.sin(t) * r * .15) for t in np.linspace(0, TAU, 7)[:-1]], x, y), 6), WHT, lw * .75)


def cut(p, x, y, l, w, deg=0.0, bow=.06, lw=5.0):
    """A cut he made: a leaf l px long and w px wide, open for a moment, sharp at both ends."""
    T = lambda q: at(p, q, x, y, deg)
    h = l / 2
    leaf = lambda g: T([(-h - g * 2.4, 0)] + [(-h * u, -bow * l * (1 - u * u) - (w / 2 + g) * (1 - abs(u) ** 1.8)) for u in (.7, .35, 0, -.35, -.7)]
                       + [(h + g * 2.4, 0)] + [(h * u, -bow * l * (1 - u * u) + (w / 2 + g) * (1 - abs(u) ** 1.8)) for u in (.7, .35, 0, -.35, -.7)])
    p.poly(sm(leaf(lw), 8, (0, 6)), INK)
    p.poly(sm([(a + lw * .25, b + lw * .4) for a, b in leaf(lw)], 8, (0, 6)), INK)
    p.poly(sm(leaf(0), 8, (0, 6)), COL)


def corn(p, x, y, k=1.0, deg=0.0):
    """What pops out of a mark: a small burst thing with three fat ears, like corn."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-5, 10), (-16, 9), (-18, -3), (-9, -8), (-8, -18), (5, -19), (9, -9), (19, -5), (17, 8), (6, 9), (1, 14)]), 8), COL, 6)
    p.stroke(T([(-6, -1), (1, -5), (7, 0)]), 4.4, INK, .3, .4, n=20)


def look(p, x, y, k, kind, deg=0.0, kx=1.0, r=9.0, dx=0.0, dy=0.0, apart=11.0, at_=(9, -34)):
    """The two eyes of a slime that was drawn with foe(p, x, y, k, eyes="none", deg=deg, kx=kx)."""
    for i in (-1, 1):
        q = at(p, [(at_[0] + i * apart, at_[1])], x, y, deg, k, kx)[0]
        eye(p, q[0] - p.c[0], q[1] - p.c[1], r, kind, dx if kind != "squint" else -i, dy)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_flurry(f, v):
    """그림자 베기: the blade at the end of its way, the air open behind it."""
    p = page(601)
    swoosh(p, 0, 0, 78, 172, -40, 46)
    blade(p, -48, 48, 1.4, -45, lw=9)
    return p


def ic_flurry_awake(f, v):
    """Three blades at once, each with its own way behind it."""
    p = page(602)
    for a in (-52, 68, 188):
        swoosh(p, 0, 0, 74, a + 116, a + 3, 36)
    for a in (-52, 68, 188):
        q = polar((0, 0), math.radians(a), 13)
        blade(p, q[0], q[1], .68, a, lw=8)
    return p


def ic_sub(f, v):
    """Handed down: three cuts side by side, the air still open."""
    p = page(603)
    for (x, y), r, w in (((-33, -34), .96, 27), ((0, 6), 1.24, 41), ((40, 44), .84, 25)):
        q = [(x - 62 * r, y + 46 * r), (x - 26 * r, y + 2 * r), (x + 20 * r, y - 34 * r), (x + 68 * r, y - 52 * r)]
        pr = [(0, .02), (.3, .6), (.62, 1), (.88, .5), (1, .02)]
        p.stroke(at(p, q), w + 17, INK, press=pr, rough=.05, n=110)
        p.stroke(at(p, q), w, COL, press=pr, rough=.05, dry=.3, n=110)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def left(f, v):
    """왼손 칼: a second blade in the left hand, and he shows it."""
    p = page(611)
    him(p, 1.25, 1, "angry", -4, 8, head=(-8, -40), neck=(-4, -10), hip=(0, 30), el1=(30, -4), ha1=(44, -20), el2=(-34, 4), ha2=(-48, 24),
        kn1=(38, 44), ft1=(56, 95), kn2=(-34, 50), ft2=(-46, 95), long=.8)
    blade(p, 44, -20, .78, -57, COL)
    blade(p, -46, 26, .6, 132)
    return p


def quick(f, v):
    """빠른 표식: only two cuts in its forehead, and up it goes."""
    p = page(612)
    p.flare(pt(p, -3, 2), 95, 11, COL, .86, 8, rot=.2, rough=.1)
    foe(p, 0, 62, 1.46, eyes="none", deg=-8)
    look(p, 0, 62, 1.46, "wide", -8, r=12.5, at_=(6, -22), apart=11)
    cut(p, 0, -21, 48, 11, -20)
    cut(p, 4, -3, 54, 11, -20)
    return p


def more(f, v):
    """세 번 더 베기: he has long turned away; only now the trunk notices how often it was cut."""
    p = page(613)
    n, w = 6, 25
    him(p, 1.05, -1, "shut", 4, 40, head=(-52, 0), neck=(-48, 26), hip=(-36, 60), el1=(-66, 40), ha1=(-82, 26), el2=(-30, 42), ha2=(-18, 30),
        kn1=(-68, 62), ft1=(-66, 95), kn2=(-30, 92), ft2=(-4, 94), long=.75)
    blade(p, -84, 24, .8, -84)
    for i in range(n):
        y = 92 - i * 30.5
        x = 50 + (0, 9, -5, 10, -8, 12)[i]
        p.shape(sm(at(p, [(-w, 0), (-w, -20), (w, -34), (w, -14), (w * .4, 1), (-w * .4, 6)], x, y), 8, (1, 2)), COL, LW)
        p.shape(sm(at(p, [(-w, -20), (-w * .3, -33), (w * .7, -40), (w, -34), (w * .3, -21), (-w * .7, -14)], x, y), 8), WHT, 5.5)
    return p


def relay(f, v):
    """뚫고 또 뚫기: right through one and through the next; the tail of his band has them strung like beads."""
    p = page(614)
    rib = lambda q, a, b: union(p, [(q, 15, [(0, a), (1, b)])], COL, 6)
    rib([(99, 60), (84, 48), (62, 58), (44, 52)], .3, .8)
    foe(p, 38, 96, .98, eyes="none", deg=5)
    look(p, 38, 96, .98, "out", 5, r=7, at_=(8, -50))
    p.blot(pt(p, 24, 66), 11, INK, .06)
    rib([(24, 66), (6, 66), (-12, 56), (-26, 44)], .8, .9)
    foe(p, -48, 72, .98, eyes="none", deg=-6)
    look(p, -48, 72, .98, "wide", -6, r=9, at_=(8, -50))
    p.blot(pt(p, -62, 42), 11, INK, .06)
    rib([(-62, 42), (-92, 26), (-96, -20), (-72, -62), (-34, -76), (-8, -74)], .9, 1)
    him(p, .98, 1, "angry", -10, 0, head=(10, -70), neck=(-2, -50), hip=(-34, -26), el1=(22, -40), ha1=(38, -54), el2=(10, -32), ha2=(32, -40),
        kn1=(-6, -14), ft1=(-22, 2), kn2=(-54, -18), ft2=(-72, -36), long=0)
    blade(p, 36, -50, .54, -22)
    return p


def throw(f, v):
    """표창: up there no blade reaches it, it thinks."""
    p = page(615)
    p.poly(sm(at(p, [(24, 94), (52, 89), (82, 94), (52, 99)]), 8), INK)
    p.stroke(at(p, [(56, -26), (50, -14), (58, 2), (54, 12)]), 5.5, INK, .1, .1, n=40)
    p.shape(sm(at(p, [(56, -24), (32, -40), (22, -66), (34, -92), (60, -99), (84, -86), (90, -60), (78, -38)]), 10), WHT, LW)
    p.poly_ink(at(p, [(50, -24), (62, -24), (65, -16), (48, -16)]), INK, 2)
    p.stroke(at(p, [(38, -62), (42, -78), (54, -86)]), 6.5, INK, .3, .5, n=30)
    foe(p, 54, 76, .96, eyes="none", deg=6)
    look(p, 54, 76, .96, "wide", 6, r=10.5, dx=-.9, dy=0, at_=(4, -34))
    swoosh(p, 52, 44, 118, 152, 206, 30, dry=.5)
    star(p, -34, -8, 54, 24)
    return p


def recharge(f, v):
    """베고 바로 채우기: who is cut down lands on the big button, and he sits on top: it goes down again."""
    p = page(616)
    button(p, 0, 84, 1.42, .3)
    form(p, [(-56, 22), (-66, 6), (-46, -12), (-4, -18), (42, -13), (66, 4), (58, 22), (22, 27), (-22, 27)])
    eye(p, 14, 5, 7.5, "out")
    eye(p, 40, 4, 7.5, "out")
    him(p, 1.05, 1, "calm", 0, 6, head=(-10, -76), neck=(-10, -50), hip=(-12, -14), el1=(10, -38), ha1=(22, -52), el2=(-30, -34), ha2=(-34, -14),
        kn1=(18, -28), ft1=(26, -2), kn2=(-2, -24), ft2=(-2, 4), long=.9)
    blade(p, 22, -52, .56, -40)
    return p


def smoke(f, v):
    """연막: a bang of smoke, and in it nobody but two eyes."""
    p = page(617)
    tails(p, -30, -58, 1.0, 14)
    p.cloud(pt(p, 0, -12), 78, 8, COL, 8, curls=False)
    p.poly(sm(at(p, [(-46, -34), (-14, -42), (20, -40), (42, -32), (44, -6), (18, 2), (-14, 2), (-46, -6)]), 8), INK)
    p.poly(sm(at(p, [(-34, -30), (-8, -18), (-10, -8), (-28, -10)]), 6, (0, 1)), WHT)
    p.poly(sm(at(p, [(34, -28), (8, -18), (10, -8), (28, -10)]), 6, (0, 1)), WHT)
    foe(p, 56, 94, 1.0, eyes="none", deg=12)
    look(p, 56, 94, 1.0, "out", 12, r=7.5)
    dust(p, -58, 78, 1.15, -1, 7)
    return p


def mend(f, v):
    """표식 회복: it pops, and he eats what pops out."""
    p = page(618)
    for x, y, d in ((-70, -2, 10), (-28, -4, -30), (-50, -22, 60)):
        corn(p, x, y, 1.15, d)
    form(p, [(-98, 94), (-98, 52), (-88, 8), (-76, 22), (-62, 6), (-48, 24), (-34, 6), (-22, 22), (-10, 10), (-4, 52), (-2, 94), (-50, 98)], sharp=(2, 3, 4, 5, 6, 7, 8))
    eye(p, -64, 52, 11, "wide", .3, -.9)
    eye(p, -36, 52, 11, "wide", .3, -.9)
    ln(p, [(-62, 78), (-50, 73), (-38, 78)], 6.5)
    corn(p, -20, -66, 1.0, 20)
    him(p, 1.15, -1, "shut", 22, -78, head=(46, -26), neck=(54, 2), hip=(52, 50), el1=(30, 26), ha1=(12, 42), el2=(70, 24), ha2=(66, 46),
        kn1=(22, 54), ft1=(18, 96), kn2=(34, 62), ft2=(38, 96), long=.66)
    p.blot(pt(p, 32, -17), 7.5, INK, .1)
    corn(p, 10, -40, .9, -20)
    return p


def mark(f, v):
    """표식: the third cut is on its forehead, and it is as round as it can get."""
    p = page(619)
    form(p, [(-40, 96), (-76, 84), (-96, 48), (-92, 4), (-66, -34), (-20, -50), (28, -44), (66, -16), (84, 28), (76, 70), (46, 92), (4, 97)])
    ln(p, [(-78, 40), (-76, 8), (-56, -16)], 8)
    for i, w in enumerate((74, 92, 84)):
        cut(p, 2 + i * 2, -22 + i * 23, w, 17, -14, lw=5.5)
    eye(p, -18, 59, 14, "wide", .3, -1)
    eye(p, 18, 57, 14, "wide", -.1, -1)
    ln(p, [(-10, 85), (2, 81), (14, 85)], 7)
    blade(p, 88, -86, .7, 142)
    return p


def ambush(f, v):
    """기습: it is having a nice day under the tree; look up."""
    p = page(620)
    foe(p, -44, 97, 1.16, eyes="none", deg=-4)
    look(p, -44, 97, 1.16, "shut", -4, r=8, at_=(6, -32), apart=13)
    ln(p, [(-45, 72), (-36, 78), (-26, 72)], 6)
    him(p, 1.2, 1, "angry", 184, 84, head=(42, 26), neck=(46, -4), hip=(50, -56), el1=(22, -8), ha1=(12, -26), el2=(72, 4), ha2=(80, 30),
        kn1=(42, -70), ft1=(42, -84), kn2=(62, -70), ft2=(62, -84), long=.85)
    blade(p, 10, -26, .8, 166)
    leaves = [(-80, -78, 20), (-52, -72, 23), (-20, -78, 24), (12, -72, 21), (44, -80, 23), (76, -76, 21), (-66, -88, 14), (-34, -92, 12), (28, -92, 12), (62, -92, 12), (0, -90, 14)]
    for g, c in ((8, INK), (0, COL)):
        for x, y, r in leaves:
            p.blot(pt(p, x + g * .3, y + g * .4), r + g, c, .06)
    for x, y, r in (leaves[1], leaves[2], leaves[4]):
        p.stroke(ring_pts(pt(p, x, y), r * .62, 170, 290), 6, INK, .35, .7, n=40)
    return p


def shade(f, v):
    """그림자 베기: he only stands there; it is his shadow that does it."""
    p = page(621)
    man(p, 0, 0, 1.3, {n: (x / 1.3, y / 1.3) for n, (x, y) in dict(head=(-6, -56), neck=(-8, -18), hip=(-26, 40), el1=(44, -22), ha1=(72, -76), el2=(16, 14), ha2=(34, 40),
        kn1=(-22, 72), ft1=(-52, 97), kn2=(-60, 66), ft2=(-66, 97)).items()}, None, 17, COL, col=COL)
    tails(p, -30, -64, 1.0, 4, 0)
    p.poly(at(p, [(-22, -8), (10, -9), (10, -20), (19, -20), (19, -10), (86, -8), (104, 8), (19, 9), (19, 20), (10, 20), (10, 8), (-22, 8)], 73, -74, 97), COL)
    p.poly(sm(at(p, [(-8, -66), (18, -54), (16, -44), (-6, -52)]), 6, (0, 1)), WHT)
    foe(p, 64, 97, .86, eyes="none", deg=4)
    look(p, 64, 97, .86, "wide", 4, r=9.5, dy=-1)
    him(p, .84, 1, "shut", 0, 0, head=(-62, 14), neck=(-62, 34), hip=(-62, 64), el1=(-48, 46), ha1=(-64, 52), el2=(-76, 46), ha2=(-60, 56),
        kn1=(-56, 80), ft1=(-54, 97), kn2=(-68, 80), ft2=(-70, 97), long=.55)
    return p


TINT = (122, 44, 245)
BOOK = {
    "ic_ninja_flurry": flat(ic_flurry),
    "ic_ninja_flurry_awake": flat(ic_flurry_awake),
    "ic_sub_slash": flat(ic_sub),
    "t_left": flat(left),
    "t_quick": flat(quick),
    "t_more": flat(more),
    "t_relay": flat(relay),
    "t_star": flat(throw),
    "t_recharge": flat(recharge),
    "t_smoke": flat(smoke),
    "t_mend": flat(mend),
    "l_mark": flat(mark),
    "l_ambush": flat(ambush),
    "l_slash": flat(shade),
}
