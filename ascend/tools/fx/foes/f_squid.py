"""먹통문어: an octopus whose head is a bottle of ink. Eyes that have never met, a mouth like a kiss, arms too short to be of use."""
from foebase import *


def head(p, outline, lw=LINE, sharp=(), chin=False):
    """the head by itself: its line runs round it and is open at the neck, where it grows out of the arms
    (`chin`: and under the mouth). Returns its outline."""
    w = lw * U
    o = sm(P(p, outline), 10, sharp)
    p._fat(o, w * .86, INK)
    p._fat(o + np.array((.28, .4)) * w, w * .86, INK)
    p.poly(o, WHT)
    p.poly(P(p, [(-10.6, -15), (10.6, -19), (18, -19), (17, -3.6), (-10.6, -3.6)] if chin else [(-10.6, -15), (10.6, -15), (10.8, -3.6), (-10.6, -3.6)]), WHT)
    return o


# how the arms lie: hind outer, hind inner, fore inner, fore outer, the middle one. "Fore" is the way it GOES (the game mirrors them).
#   0 it stands · 1 it reaches ahead · 2 it holds on there and pulls, the hind ones drawn out long · 3 the hind ones are drawn in ·
#   4 none of them has any strength left
ARMS = [
    [[(-9, -14), (-24, -11), (-31, -3), (-38, -4), (-39, -10)], [(-7, -11), (-14, -4), (-20, -1), (-26, -2)], [(9, -11), (15, -4), (21, -1), (27, -2.6)],
     [(10, -14), (25, -11), (32, -3), (39, -4), (40, -10)], [(0, -10), (0, -4), (3, -.6), (8, -1.4)]],
    [[(-9, -14), (-23, -11), (-31, -3), (-38, -2), (-42, -6)], [(-7, -11), (-14, -4), (-20, -1), (-26, -2)], [(9, -11), (18, -7), (28, -1.4), (35, -3)],
     [(10, -14), (28, -15), (41, -5), (49, -1.6), (54, -6)], [(0, -10), (3, -4), (8, -.6), (14, -1.8)]],
    [[(-9, -14), (-24, -9.6), (-37, -2), (-46, -.6), (-51, -2)], [(-7, -11), (-16, -5), (-25, -1), (-33, -1)], [(9, -11), (17, -9), (22, -2), (28, -1.6)],
     [(9, -14), (22, -17), (32, -10), (37, -2), (43, -4.6)], [(0, -10), (-2, -4), (-5, -.6), (-10, -1)]],
    [[(-9, -14), (-20, -15), (-28, -9), (-33, -6), (-38, -9)], [(-7, -11), (-13, -6), (-18, -1), (-24, -2)], [(9, -11), (13, -6), (17, -1), (23, -2.4)],
     [(9, -14), (20, -15), (27, -8), (30, -2), (36, -4)], [(0, -10), (-1, -4), (1, -.6), (6, -1.4)]],
    [[(-9, -13), (-25, -8), (-37, -1), (-45, .6), (-51, 1)], [(-7, -11), (-15, -4), (-22, .4), (-30, 1)], [(9, -11), (16, -4), (23, .4), (31, 1)],
     [(10, -13), (26, -8), (38, -1), (46, .6), (52, .4)], [(0, -10), (0, -4), (3, .4), (10, .8)]]]


def arms(f, v):
    """the five arms in one skin, their ends curled up; every line first, every filling after. The head stands on them."""
    p = pg(130, 28, 21 + f * 5, 14)
    w = LINE * U
    A = [(a, 8, k) for a, k in zip(ARMS[f], (5, 5.6, 5.6, 5, 5.6))]
    o = sm(P(p, [(12.4, -9), (9, -14.6), (0, -16), (-9, -14.6), (-12.4, -9), (0, -6)]), 10)
    for a, k0, k1 in A:
        c = P(p, a)
        for d, g in ((0, 1.9), (.4, 1.5)):
            q = [(x + w * d * .7, y + w * d) for x, y in c]
            p.stroke(q, k0 * U + w * g, INK, press=[(0, 1), (.5, 1), (1, k1 / k0 * 1.1)], n=60, rough=.02)
            p.blot(q[-1], (k1 * U + w * g) / 2, INK, .03)
    p._fat(o, w * .86, INK)
    for a, k0, k1 in A:
        c = P(p, a)
        p.stroke(c, k0 * U, WHT, press=[(0, 1), (.5, 1), (1, k1 / k0 * 1.1)], n=60, rough=.02)
        p.blot(c[-1], k1 * U / 2, WHT, .03)
    p.poly(o, WHT)
    p.poly(P(p, [(-15, -12), (15, -12), (15, -4.4), (-15, -4.4)]), WHT)
    return p


def kiss(p, x, y, deg=0.0, k=1.0):
    """the mouth: a short pipe with a fat rim, stuck out in front of the face"""
    q = dict(x=x, y=y, deg=deg, k=k)
    form(p, [(-8, -5), (2, -4.2), (5, -7.4), (9.6, -6.4), (11.4, 0), (9.6, 6.6), (5, 7.4), (2, 4.4), (-8, 5)], WHT, 3.4, **q)
    p.poly(sm(P(p, [(-13, -4.4), (-5, -4.8), (-3, 0), (-5, 4.8), (-13, 4.4)], **q), 6), WHT)
    form(p, [(7.6, -2.6), (9.2, 0), (7.6, 2.8), (6.4, 0)], INK, .6, **q)


def idle(f, v):
    p = pg(74, 64, 21 + v * 3)
    j = (0, 1)[v]
    head(p, [(11, -10), (13.6, -17), (22, -27), (24, -40), (16, -51.6 - j), (3, -56.6), (-11, -54.6 + j), (-22, -45), (-24, -32), (-17, -20), (-12.4, -10), (0, -9)], chin=True)
    ln(p, [(-15, -44), (-9.6, -49.6), (-3, -51.4)], 3.2)
    kiss(p, 18, -22, 12)
    return p


def full(f, v):
    """the head pumped up with ink: 0 half full · 1 up to the eyes"""
    p = pg(92, 86, 41 + f * 3)
    k = (.8, 1)[f]
    q = lambda a: [(x * k, -10 + (y + 10) * (.86, 1)[f]) for x, y in a]
    o = head(p, [(12, -10)] + q([(18, -15), (33, -28), (38, -46), (31, -64), (14, -75), (-5, -76.6), (-24, -69), (-36, -53), (-36, -34), (-24, -19)]) + [(-12.6, -10), (0, -9)])
    top = (-31, -47)[f]
    y0 = P(p, [(0, top)])[0][1]
    n = len(o)
    i0 = next(i for i in range(n) if o[i][1] <= y0 < o[(i + 1) % n][1])                # (down its left side, round the bottom, up its right one)
    low = []
    for i in range(1, n):
        c = o[(i0 + i) % n]
        if c[1] <= y0:
            break
        low.append(c)
    wave = [[(26.6, .4), (22, -3), (14, 2), (6, -3.4), (-3, 1.6), (-11, -3.4), (-19, 1.4), (-25.6, .4)], [(38, .4), (31, -3.4), (22, 2), (11, -3.6), (0, 1.6), (-12, -3.6), (-23, 1.6), (-31, -2.6), (-36.6, .4)]][f]
    p.poly(low + list(curve(P(p, [(x, top + y) for x, y in wave]), 60)), GRY)
    p.poly(sm(P(p, [(-12.4, -13), (0, -17), (12.4, -13), (9, -5), (-9, -5)]), 6), WHT)
    p.poly(P(p, [(-10.6, -13), (10.6, -13), (10.8, -3.6), (-10.6, -3.6)]), WHT)
    if f == 0:
        ln(p, [(-22, -45), (-16.4, -53.4), (-7, -57)], 3.4)
        kiss(p, 22, -22.6, 10, .9)
    else:
        ln(p, [(-26, -57), (-19, -66), (-8, -70.4)], 3.6)
        kiss(p, 27.6, -24, 8, .8)
        ln(p, [(19, -34), (16, -27), (18.4, -20)], 3)
    return p


def spit(f, v):
    """everything goes out through the mouth"""
    p = pg(116, 62, 51)
    form(p, [(13, -12), (21, -22), (33, -37), (32, -43), (42, -50), (51, -44), (50.6, -34), (42.6, -31.6), (33, -20), (22, -9)], WHT, 3.6, (3, 7))
    form(p, [(38, -45.6), (43, -46), (47, -42), (47, -37), (43, -37.6), (39, -41)], INK, .8)
    head(p, [(12, -10), (22, -14), (27, -25), (21, -36), (6, -41), (-12, -40.6), (-25, -34), (-28, -22), (-20, -13), (-12, -10), (0, -9)])
    p.poly(sm(P(p, [(12, -14), (22, -24), (30, -32), (36, -26), (28, -18), (20, -11)]), 6), WHT)
    ln(p, [(-15, -36), (-19.6, -29), (-17, -21)], 3)
    return p


def empty(f, v):
    """nothing left in it: the head hangs over like a wet sock"""
    p = pg(110, 50, 61 + v * 3)
    j = (0, 1)[v]
    head(p, [(12, -10), (18, -17), (17, -28), (8, -36 + j), (-7, -39 + j), (-24, -37 + j), (-38, -28), (-46, -14), (-47, -3 - j), (-41, 1.6), (-34.6, -1), (-32, -10), (-26, -18), (-18, -18.6), (-12.4, -10), (0, -9)])
    ln(p, [(-12, -35), (-16.4, -28), (-15.4, -21)], 3.2)
    ln(p, [(-28, -32), (-29, -26), (-25, -20.6)], 3.0)
    ln(p, [(-41.6, -16), (-37.6, -13), (-33.4, -13.6)], 2.8)
    kiss(p, 16, -15.4, 38, .86)
    return p


def blob(f, v):
    """the mouthful in the air, point behind"""
    p = pg(54, 18, 71 + f, 18)
    o = [[(12, 0), (8.6, 7), (0, 9.4), (-8, 5), (-20, -1.6), (-8, -5), (0, -9), (8.6, -7)], [(11, 1), (7, 8), (-1, 9), (-9, 4.4), (-17, 3), (-10, -3), (-2, -9.4), (7.6, -8)]][f]
    form(p, o, COL, 3.2, (4,))
    ln(p, [(3, -5.4), (7, -4), (8.6, -.4)], 2.6, WHT)
    return p


BOOK = {"squid_arms": (arms, 5, 1, False), "squid": (idle, 1, 2, False), "squid_full": (full, 2, 1, False), "squid_spit": (spit, 1, 1, False), "squid_empty": (empty, 1, 1, False),
        "squid_blob": (blob, 2, 1, False)}
