"""먹통문어: an octopus whose head is a bottle of ink. Eyes that have never met, a mouth like a kiss, arms too short to be of use."""
from foebase import *


def soft(p, outline, arms, lw=LINE, sharp=()):
    """one skin over the head and all its arms: every line first, every filling after. Returns the head's outline."""
    w = lw * U
    o = sm(P(p, outline), 10, sharp)
    for a, k0, k1 in arms:
        c = P(p, a)
        for d, g in ((0, 1.9), (.4, 1.5)):
            q = [(x + w * d * .7, y + w * d) for x, y in c]
            p.stroke(q, k0 * U + w * g, INK, press=[(0, 1), (.5, 1), (1, k1 / k0 * 1.1)], n=60, rough=.02)
            p.blot(q[-1], (k1 * U + w * g) / 2, INK, .03)
    p._fat(o, w * .86, INK)
    p._fat(o + np.array((.28, .4)) * w, w * .86, INK)
    for a, k0, k1 in arms:
        c = P(p, a)
        p.stroke(c, k0 * U, WHT, press=[(0, 1), (.5, 1), (1, k1 / k0 * 1.1)], n=60, rough=.02)
        p.blot(c[-1], k1 * U / 2, WHT, .03)
    p.poly(o, WHT)
    p.poly(P(p, [(-15, -12), (15, -12), (15, -4.4), (-15, -4.4)]), WHT)
    return o


def arms(s, k=1.0):
    """five of them, the ends curled up; s = which ones are lifted (two steps of its shuffle)"""
    a, b = ((0, -3.4), (-3.4, 0))[s]
    return [([(-9, -14), (-24, -11), (-31 * k, -3 + a), (-38 * k, -4 + a), (-39 * k, -10 + a)], 8, 5),
            ([(-7, -11), (-14, -4), (-20 * k, -1 + b), (-26 * k, -2 + b)], 8, 5.6),
            ([(9, -11), (15, -4), (21 * k, -1 + a), (27 * k, -2.6 + a)], 8, 5.6),
            ([(10, -14), (25, -11), (32 * k, -3 + b), (39 * k, -4 + b), (40 * k, -10 + b)], 8, 5),
            ([(0, -10), (0, -4 + b * .6), (3, -.6 + b * .6), (8, -1.4 + b * .6)], 8, 5.6)]


def kiss(p, x, y, deg=0.0, k=1.0):
    """the mouth: a short pipe with a fat rim, stuck out in front of the face"""
    q = dict(x=x, y=y, deg=deg, k=k)
    form(p, [(-8, -5), (2, -4.2), (5, -7.4), (9.6, -6.4), (11.4, 0), (9.6, 6.6), (5, 7.4), (2, 4.4), (-8, 5)], WHT, 3.4, **q)
    p.poly(sm(P(p, [(-13, -4.4), (-5, -4.8), (-3, 0), (-5, 4.8), (-13, 4.4)], **q), 6), WHT)
    form(p, [(7.6, -2.6), (9.2, 0), (7.6, 2.8), (6.4, 0)], INK, .6, **q)


def idle(f, v):
    p = pg(98, 66, 21 + v * 3 + f * 7, 11)
    j = (0, 1)[v]
    soft(p, [(11, -9), (13.6, -17), (22, -27), (24, -40), (16, -51.6 - j), (3, -56.6), (-11, -54.6 + j), (-22, -45), (-24, -32), (-17, -20), (-12.4, -9), (0, -6)], arms(f))
    ln(p, [(-15, -44), (-9.6, -49.6), (-3, -51.4)], 3.2)
    kiss(p, 18, -22, 12)
    return p


def full(f, v):
    """the head pumped up with ink, up to the eyes"""
    p = pg(106, 88, 41, 11)
    o = soft(p, [(12, -9), (18, -15), (33, -28), (38, -46), (31, -64), (14, -75), (-5, -76.6), (-24, -69), (-36, -53), (-36, -34), (-24, -19), (-13, -9), (0, -6)], arms(0, 1.03))
    y0 = P(p, [(0, -47)])[0][1]
    n = len(o)
    i0 = next(i for i in range(n) if o[i][1] <= y0 < o[(i + 1) % n][1])                # (down its left side, round the bottom, up its right one)
    low = []
    for i in range(1, n):
        q = o[(i0 + i) % n]
        if q[1] <= y0:
            break
        low.append(q)
    p.poly(low + list(curve(P(p, [(38, -46.6), (31, -50.4), (22, -45), (11, -50.6), (0, -45.4), (-12, -50.6), (-23, -45.4), (-31, -49.6), (-36.6, -46.6)]), 60)), GRY)
    p.poly(sm(P(p, [(-13, -14), (0, -17), (14, -14), (9, -5), (-9, -5)]), 6), WHT)
    ln(p, [(-26, -57), (-19, -66), (-8, -70.4)], 3.6)
    kiss(p, 27.6, -24, 8, .8)
    ln(p, [(19, -34), (16, -27), (18.4, -20)], 3)
    return p


def spit(f, v):
    """everything goes out through the mouth"""
    p = pg(120, 70, 51, 11)
    form(p, [(13, -12), (21, -22), (33, -37), (32, -43), (42, -50), (51, -44), (50.6, -34), (42.6, -31.6), (33, -20), (22, -9)], WHT, 3.6, (3, 7))
    form(p, [(38, -45.6), (43, -46), (47, -42), (47, -37), (43, -37.6), (39, -41)], INK, .8)
    soft(p, [(12, -9), (22, -14), (27, -25), (21, -36), (6, -41), (-12, -40.6), (-25, -34), (-28, -22), (-20, -13), (-12, -9), (0, -6)], arms(1))
    p.poly(sm(P(p, [(14, -14), (22, -24), (30, -32), (36, -26), (28, -18), (20, -10)]), 6), WHT)
    ln(p, [(-15, -36), (-19.6, -29), (-17, -21)], 3)
    return p


def empty(f, v):
    """nothing left in it: the head hangs over like a wet sock"""
    p = pg(112, 50, 61 + v * 3, 11)
    j = (0, 1)[v]
    soft(p, [(12, -9), (18, -17), (17, -28), (8, -36 + j), (-7, -39 + j), (-24, -37 + j), (-38, -28), (-46, -14), (-47, -3 - j), (-41, 1.6), (-34.6, -1), (-32, -10), (-26, -18), (-18, -18.6), (-12.4, -9), (0, -6)], arms(0)[1:])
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


BOOK = {"squid": (idle, 2, 2, False), "squid_full": (full, 1, 1, False), "squid_spit": (spit, 1, 1, False), "squid_empty": (empty, 1, 1, False), "squid_blob": (blob, 2, 1, False)}
