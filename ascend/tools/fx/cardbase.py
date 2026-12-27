"""The figures every card picture shares (tools/fx/cards_*.py): the slime, the stick man, a fist, the big button that stands
for a skill, the hat that stands for a trait. One page = 230 x 230 px, its middle is (0, 0) for at(), y grows downward."""
from brush import *
from toys_cards import sm, at, tear, drop

SIZE, MID, LW = 230, 115, 7.5
DARK, PAPER = INK, WHT


def page(seed):
    return Page(SIZE, SIZE, seed, (MID, MID), 100)


def foe(p, x, y, k=1.0, fill=WHT, eyes="open", deg=0.0, kx=1.0, lw=LW, look=(0, 0)):
    """The slime of the game, its foot at (x, y), about 74 k px wide and 70 k px high. eyes: open | out (two crosses) | shut |
    wide (it is startled) | none"""
    o = [(-37, 0), (-35, -22), (-26, -52), (-9, -69), (9, -69), (24, -53), (34, -24), (38, 0), (16, 5), (-14, 4)]
    p.shape(sm(at(p, o, x, y, deg, k, kx), 10, (0, 7)), fill, lw)
    p.stroke(at(p, [(-24, -26), (-19, -44), (-8, -57)], x, y, deg, k, kx), 5.5 * k ** .5, INK if fill is not INK else WHT, .4, .5, n=30)
    c = INK if fill is not INK else WHT
    for i, ex in enumerate((6, 23)):
        q = at(p, [(ex + look[0], -27 + look[1])], x, y, deg, k, kx)[0]
        if eyes == "open":
            p.blot(q, 5.2 * k, c, .1)
        elif eyes == "wide":
            p.blot(q, 9.5 * k, INK, .08)
            p.blot(q, 6.0 * k, WHT, .08)
            p.blot(q, 2.6 * k, INK, .08)
        elif eyes == "shut":
            p.stroke([(q[0] - 7 * k, q[1] - 1), (q[0], q[1] + 4 * k), (q[0] + 7 * k, q[1] - 1)], 5 * k, c, .3, .3, n=20)
        elif eyes == "out":
            for s in (1, -1):
                p.stroke([(q[0] - 6 * k, q[1] - 6 * k * s), (q[0] + 6 * k, q[1] + 6 * k * s)], 5 * k, c, .2, .3, n=16)


def man(p, x, y, k=1.0, pose=None, face=None, lw=LW, fill=WHT, deg=0.0, col=INK):
    """The stick man, his feet at (x, y), about 120 k px tall. pose = any of head, neck, hip, el1, ha1, el2, ha2, kn1, ft1, kn2, ft2 as
    (x, y) from the middle between his feet (y up is negative); face: None | "tired" | "calm" | "angry" | "eyes"."""
    P = {"head": (0, -100), "neck": (0, -78), "hip": (0, -42), "el1": (15, -62), "ha1": (22, -44), "el2": (-14, -62), "ha2": (-22, -44),
         "kn1": (9, -22), "ft1": (15, 0), "kn2": (-8, -22), "ft2": (-14, 0)}
    P.update(pose or {})
    g = lambda *n: at(p, [P[i] for i in n], x, y, deg, k)
    w = lw * 1.12
    flat = [(0, .8), (.5, 1), (1, .85)]
    p.stroke(g("neck", "el2", "ha2"), w, col, press=flat, n=60)
    p.stroke(g("hip", "kn2", "ft2"), w * 1.05, col, press=flat, n=60)
    p.stroke(g("neck", "hip"), w * 1.35, col, press=flat, n=40)
    p.stroke(g("hip", "kn1", "ft1"), w * 1.05, col, press=flat, n=60)
    h = at(p, [P["head"]], x, y, deg, k)[0]
    r = 20.5 * k
    p.blot((h[0] + lw * .2, h[1] + lw * .3), r + lw * .62, col, .035)
    p.blot(h, r - lw * .35, fill, .035)
    p.stroke(g("neck", "el1", "ha1"), w, col, press=flat, n=60)
    for n in ("ha1", "ha2", "ft1", "ft2"):              # round ends: a pen leaves no cut sticks
        p.blot(g(n)[0], w * .46, col, .05, n=30)
    if face:
        e = lambda ex, ey: at(p, [(P["head"][0] + ex, P["head"][1] + ey)], x, y, deg, k)[0]
        for ex in (0, 11):
            if face == "eyes":
                p.blot(e(ex, -1), 3.2 * k, INK, .1)
            elif face == "calm":
                p.stroke([e(ex - 4, -2), e(ex, 1), e(ex + 4, -2)], 4 * k, INK, .3, .3, n=14)
            elif face == "tired":
                p.stroke([e(ex - 5, 0), e(ex + 4, 0)], 4 * k, INK, .3, .3, n=14)
            elif face == "angry":
                s = 1 if ex else -1
                p.stroke([e(ex - 5 * s, -7), e(ex + 3 * s, -3)], 4 * k, INK, .3, .3, n=14)
                p.blot(e(ex, 1), 2.8 * k, INK, .1)


def fist(p, x, y, k=1.0, deg=0.0, fill=WHT, sleeve=COL, lw=LW, mirror=False):
    """A fist flying to the right (deg turns it), its knuckles at (x + 34 k, y), about 66 k px high, a cuff behind it."""
    m = -1 if mirror else 1
    T = lambda q: at(p, [(a, b * m) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-62, -21), (-34, -23), (-34, 23), (-62, 22)]), 6, (0, 1, 2, 3)), sleeve, lw)
    p.shape(sm(T([(-34, -21), (-14, -31), (12, -34), (28, -31), (34, -20), (36, 0), (33, 22), (20, 31), (-8, 30), (-34, 22)]), 10), fill, lw)
    for yy in (-13, 3, 18):
        p.stroke(T([(33, yy - 3), (20, yy), (11, yy + 1)]), 6.5 * k ** .5, INK, .2, .5, n=26)
    p.stroke(T([(-20, -8), (-2, -6), (10, 2), (8, 14), (-4, 17), (-16, 13)]), 6.5 * k ** .5, INK, .3, .3, n=40)


def button(p, x, y, k=1.0, down=0.0, top=COL, lw=LW, deg=0.0, base=WHT):
    """The big round push button that stands for A SKILL: seen a little from above, its foot at (x, y), 112 k px wide, 62 k high.
    down = 0..1 how far it is pressed."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-56, -16), (-50, -27), (0, -33), (50, -27), (56, -16), (55, 0), (42, 9), (0, 14), (-43, 9), (-55, 0)]), 10), base, lw)
    h = -58 + 22 * down
    p.shape(sm(T([(-37, -22), (-38, h + 6), (-24, h - 5), (0, h - 9), (25, h - 5), (38, h + 6), (37, -22), (22, -14), (0, -11), (-22, -14)]), 10), top, lw)
    p.stroke(T([(-36, h + 8), (-20, h + 15), (0, h + 17), (20, h + 15), (36, h + 8)]), 5.0, INK, .4, .4, n=40)
    p.stroke(T([(-22, h + 2), (-10, h - 2), (2, h - 3)]), 6.5 * k ** .5, WHT, .3, .5, n=26)


def hat(p, x, y, k=1.0, deg=0.0, fill=COL, lw=LW, kx=1.0):
    """The hat that stands for A TRAIT (what only this job can do): the middle of its brim at (x, y), 104 k px wide, 62 k px high."""
    T = lambda q: at(p, q, x, y, deg, k, kx)
    p.shape(sm(T([(-31, 2), (-33, -26), (-25, -50), (-8, -57), (4, -50), (18, -56), (30, -44), (33, -22), (31, 2)]), 10), fill, lw)
    p.poly(sm(T([(-32, -4), (-33, -17), (0, -10), (33, -16), (32, -3), (0, 4)]), 8), INK)
    p.shape(sm(T([(-52, -5), (-30, 0), (0, 3), (30, 0), (52, -6), (46, 7), (22, 13), (-6, 14), (-34, 11), (-49, 5)]), 10), fill, lw)


def rush(p, pts, w=6.0, col=INK):
    """One quick line behind something that moves."""
    p.stroke(at(p, pts), w, col, .25, .7, .06, n=40)
