"""빠꾸도치: a porcupine who goes everywhere backwards. A pear lying down with a shovel of a nose, and on its back the quills: combed flat, or
standing up like a sunrise (the game paints them red). The quills are a drawing of their own BEHIND the body. (Feet on (0, 0).)"""
from foebase import *


def body(f, v):
    """0 on his way, nose in front · 1 he looks round, over his shoulder: that is how he reverses · 2 flat on his belly, out of breath"""
    p = pg(88, 54, 711 + f * 5 + v, 12)
    j = (0, .8)[v]
    if f == 2:
        form(p, [(-26, -3), (-29, -12), (-22, -22), (-8, -26.6), (6, -24), (17, -17.6), (29, -11), (35.4, -7.6), (32, -2.6), (18, -1.4), (0, -.8), (-16, -1)], WHT)
        form(p, [(29.4, -12), (34.6, -13), (38, -9.4), (35.4, -5.6), (30.6, -7)], INK, 1.0)
        ln(p, [(20, -4.6), (25, -3), (29.4, -4.4)], 2.2, head=.2, tail=.3)
        form(p, [(24.6, -2.6), (29, -4), (31.6, 1.4), (28.6, 5.6), (24.8, 3)], WHT, 2.6)                       # his tongue is out
        form(p, [(1.6, -23), (2.6, -28.4), (7, -28.8), (9, -24), (6, -21)], GRY, 2.8)
        return p
    form(p, [(-24, -6.6), (-28.6, -16), (-25, -28 - j), (-14, -36), (-1, -37.6), (9, -34), (16, -28), (26.6, -23), (32.4, -19.6), (31, -14.6), (20, -12), (13, -6.4), (0, -4.4), (-13, -4.4)], WHT)
    if f == 0:
        form(p, [(27.4, -24), (33, -25), (36.8, -21), (34, -17), (28.6, -18.6)], INK, 1.0)
        ln(p, [(20, -14.4), (24.6, -14.8), (28, -16.6)], 2.3, head=.3, tail=.2)
        form(p, [(3, -34), (3.2, -39.4), (7.4, -41), (10.4, -37.4), (9.6, -32)], GRY, 2.8)          # (grey: a white ear with a line in it is an eye)
    else:
        # the head has come round: the nose points back over his rump
        form(p, [(15, -25), (17.6, -35), (12, -43), (3, -44.6), (-6, -41), (-15.6, -39.4), (-20, -35), (-16, -30.6), (-6, -28.6), (4, -23.6)], WHT)
        form(p, [(-15, -40.6), (-20.4, -40.6), (-23, -36), (-19.6, -32.6), (-14.6, -35)], INK, 1.0)
        ln(p, [(-10, -31), (-6, -31.6), (-3, -34)], 2.2, head=.3, tail=.2)
        form(p, [(9.6, -42), (12.6, -46.4), (16.6, -44.4), (16.6, -39.4), (12.8, -38)], GRY, 2.8)
    return p


def quills(f, v):
    """0 combed flat over his back · 1 half up · 2 standing, a fan from his neck to his tail"""
    p = pg(130, 76, 731 + f * 3 + v, 12)
    n = 11
    q = []
    for i in range(n):
        u = i / (n - 1)
        if f == 0:
            a = math.radians(-104 - 66 * u)
            root = (-1 - 23 * u, -33 + 17 * u * u)
            tip = 17 - 2 * (i % 2)
        else:
            a = math.radians(-58 - 128 * u if f == 2 else -92 - 90 * u)
            root = (5 - 28 * u, -31 - 4 * math.sin(math.pi * u) + 17 * u * u)
            tip = (36 if f == 2 else 26) - 5 * (i % 2) + (1.6 if (i + v) % 3 == 0 else 0)
        b = a + math.radians(5.4 if f == 2 else 7)
        q.append((root[0] + tip * math.cos(a), root[1] + tip * math.sin(a)))
        q.append((root[0] - 2.2 + 11 * math.cos(b - .16), root[1] + 11 * math.sin(b - .16)))
    q += [(-20, -7), (0, -8), (12, -20)]
    form(p, q, GRY, 3.0, tuple(range(len(q))))
    if f == 2:
        for i in range(1, n - 1, 2):                                                          # a dark band on every other one, as they have
            u = i / (n - 1)
            a = math.radians(-58 - 128 * u)
            x, y = 5 - 28 * u, -31 - 4 * math.sin(math.pi * u) + 17 * u * u
            ln(p, [(x + 13 * math.cos(a), y + 13 * math.sin(a)), (x + 22 * math.cos(a), y + 22 * math.sin(a))], 1.9, head=.1, tail=.3)
    return p


BOOK = {"porcupine": (body, 3, 2, False), "porcupine_quills": (quills, 3, 2, False)}
