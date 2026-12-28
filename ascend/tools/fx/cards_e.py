"""Pictures of the cards of the moment in which nothing hurts him. They share one sign: he is laid round a second time, thick, in
the colour of the card (in the round it is gold: src/augments/untouchable.gd)."""
from cardbase import *
from cards_b import _fig, _eyes, _blob, _hit, _fit, _page


def _safe(p, k, face=None, look=1, turn=0.0, wide=6.5, **q):
    """The stick man inside his second outline, every joint in page points (see cards_b._fig): white next to his own line, then
    the colour, then ink."""
    pose = {n: (x / k, y / k) for n, (x, y) in q.items()}
    for g, c in ((5 + wide + 4.5, INK), (5 + wide, COL), (5, WHT)):
        w = LW + 2 * g / 1.12
        man(p, 0, 0, k, pose=pose, lw=w, col=c, fill=c)
        p.blot(at(p, [q["head"]])[0], 20.5 * k + LW * .62 + g + (1.2 if c is INK else 0), c, .02)
        for n in ("ha1", "ha2", "ft1", "ft2"):
            p.blot(at(p, [q[n]])[0], w * .56, c, .02, n=40)
    _fig(p, k, face, look, turn, **q)


def _palm(p, x, y, k=1.0, deg=0.0):
    """An open hand held out: four fingers up, the thumb to the side."""
    T = lambda q: at(p, q, x, y, deg, k)
    for a, b, ln in ((-15, -12, 24), (-5, -16, 29), (6, -16, 28), (16, -11, 22)):
        q = T([(a, b), (a * 1.16, b - ln)])
        p.stroke(q, 15 * k, INK, press=[(0, 1), (1, .9)], n=30)
        p.blot(q[1], 7.2 * k, INK, .04, n=30)
    for a, b, ln in ((-15, -12, 24), (-5, -16, 29), (6, -16, 28), (16, -11, 22)):
        q = T([(a, b), (a * 1.16, b - ln)])
        p.stroke(q, 6.5 * k, WHT, press=[(0, 1), (1, .9)], n=30)
        p.blot(q[1], 3.1 * k, WHT, .04, n=30)
    p.shape(sm(T([(-22, -14), (0, -21), (22, -14), (21, 8), (9, 22), (-10, 22), (-22, 8)]), 10), WHT, LW * .8)
    p.stroke(T([(-20, 6), (-32, -2), (-36, -12)]), 15 * k, INK, press=[(0, 1), (1, .8)], n=30)
    p.stroke(T([(-18, 5), (-31, -3), (-35, -11)]), 6.5 * k, WHT, press=[(0, 1), (1, .8)], n=30)


@_fit
def mercy(f, v):
    """one blow is enough: a plaster on his head, he holds up his hand, and the fist stops dead in front of it"""
    p = _page(11)
    _safe(p, 1.15, "calm", 1, head=(-62, -46), neck=(-60, -20), hip=(-64, 24), el1=(-34, -10), ha1=(-10, -22), el2=(-84, 0), ha2=(-74, 22),
          kn1=(-50, 54), ft1=(-44, 88), kn2=(-78, 56), ft2=(-86, 88))
    p.shape(sm(at(p, [(-20, -7), (20, -7), (22, 0), (20, 7), (-20, 7), (-22, 0)], -66, -66, -18), 8), COL, 5.5)
    p.blot(at(p, [(-66, -66)])[0], 3.6, WHT)
    _palm(p, -2, -20, .95, 8)
    fist(p, 74, -24, .95, 180, mirror=True)
    for a, r0, r1 in ((-64, 50, 72), (-38, 58, 82), (52, 50, 70)):
        q = math.radians(a)
        p.stroke([at(p, [(30 + math.cos(q) * r0, -24 + math.sin(q) * r0)])[0], at(p, [(30 + math.cos(q) * r1, -24 + math.sin(q) * r1)])[0]], 8, INK, .2, .6, n=24)
    return p


@_fit
def timeout(f, v):
    """he makes a T with his hands, and the slime that was already in the air has to wait"""
    p = _page(12)
    _safe(p, 1.2, "tired", 1, head=(-50, -56), neck=(-48, -26), hip=(-46, 24), el1=(-24, 12), ha1=(2, 22), el2=(-64, 4), ha2=(-26, -8),
          kn1=(-32, 54), ft1=(-26, 88), kn2=(-60, 54), ft2=(-68, 88))
    # the two hands lie over everything: one upright, the other flat on its tip
    for w, c in ((20, INK), (9, WHT)):
        p.stroke(at(p, [(4, 30), (4, -4)]), w, c, press=[(0, 1), (1, 1)], n=30)
        p.stroke(at(p, [(-24, -12), (32, -12)]), w, c, press=[(0, 1), (1, 1)], n=30)
        for q in ((-24, -12), (32, -12), (4, 30)):
            p.blot(at(p, [q])[0], w * .5, c, .03, n=30)
    foe(p, 72, 22, .98, eyes="wide", deg=-16)
    for x, y, r in ((36, 62, 1), (62, 70, 1), (88, 62, 1)):            # it hangs there: nothing under it but three dots
        p.blot(at(p, [(x, y)])[0], 6, INK, .1)
    return p


@_fit
def hush(f, v):
    """on top of the big button he sits with his eyes shut; the slime that wants to disturb him is flat against nothing"""
    p = _page(13)
    button(p, -28, 88, 1.0, .35)
    _safe(p, 1.08, "calm", 1, head=(-28, -62), neck=(-28, -36), hip=(-28, 14), el1=(-4, -16), ha1=(6, 10), el2=(-54, -16), ha2=(-62, 10),
          kn1=(10, 8), ft1=(-16, 24), kn2=(-66, 8), ft2=(-42, 24))
    # squashed: tall and narrow, its near side as flat as a wall
    _blob(p, [(0, 0), (-3, -30), (-3, -78), (2, -92), (16, -88), (32, -60), (40, -24), (42, 0), (22, 6)], 56, 86, 1.0, sharp=(0, 3))
    _eyes(p, (65, 26), (80, 28), "squeeze", .9)
    for a, b, c, d in ((42, -26, 54, -40), (40, 6, 50, -4)):
        p.stroke(at(p, [(a, b), (c, d)]), 7, INK, .2, .6, n=20)
    return p


@_fit
def ram(f, v):
    """he runs straight through them, and they fly"""
    p = _page(14)
    for y, x0, x1 in ((-46, -112, -78), (-8, -120, -74), (34, -116, -84)):
        rush(p, [(x0, y + 3), ((x0 + x1) / 2, y), (x1, y)], 9)
    foe(p, 78, -34, .82, eyes="out", deg=52)
    foe(p, 20, -78, .66, eyes="out", deg=-140)
    _safe(p, 1.18, "angry", 1, head=(6, -22), neck=(-8, 0), hip=(-34, 36), el1=(20, 14), ha1=(36, -4), el2=(-34, 0), ha2=(-54, 16),
          kn1=(2, 48), ft1=(-6, 84), kn2=(-52, 62), ft2=(-84, 60))
    _hit(p, 52, 0, [(-62, 14, 36), (-22, 18, 44), (24, 16, 36)])
    return p


@_fit
def possum(f, v):
    """flat on his back, a flower on his chest, and one eye is not quite shut; the slime pokes him with a stick"""
    p = _page(15)
    p.stroke(at(p, [(-108, 74), (-20, 78), (104, 73)]), 7, INK, .3, .5, n=50)
    foe(p, 66, 66, 1.0, eyes="wide", look=(-3, 0))
    _safe(p, 1.1, None, 1, head=(-80, 34), neck=(-54, 46), hip=(-8, 50), el1=(-40, 28), ha1=(-20, 36), el2=(-44, 62), ha2=(-24, 62),
          kn1=(14, 34), ft1=(28, 60), kn2=(16, 58), ft2=(40, 62))
    for s in (1, -1):                                                 # one eye crossed out, the other peeps
        p.stroke(at(p, [(-92, 24 - 5 * s), (-82, 24 + 5 * s)]), 5.2, INK, .2, .3, n=16)
    p.blot(at(p, [(-69, 23)])[0], 4.6, INK, .08)
    p.stroke(at(p, [(-75, 14), (-64, 13)]), 4.6, INK, .3, .3, n=14)
    p.shape(sm(at(p, [(-84, 44), (-74, 44), (-73, 56), (-79, 60), (-85, 55)]), 8), COL, 4.5)      # his tongue
    # the flower
    p.stroke(at(p, [(-22, 34), (-20, 6), (-26, -18)]), 8, INK, .1, .2, n=30)
    for i in range(6):
        a = math.tau * i / 6 + .2
        c = at(p, [(-27 + 13 * math.cos(a), -30 + 13 * math.sin(a))])[0]
        p.blot(c, 11.5, INK, .05, n=40)
    for i in range(6):
        a = math.tau * i / 6 + .2
        c = at(p, [(-27 + 13 * math.cos(a), -30 + 13 * math.sin(a))])[0]
        p.blot(c, 6.6, WHT, .05, n=40)
    p.blot(at(p, [(-27, -30)])[0], 8, COL, .05)
    # the stick
    p.stroke(at(p, [(62, 20), (28, 26), (-2, 38)]), 8, INK, .1, .25, n=40)
    return p


BOOK = {n: (fn, 1, 1, False) for n, fn in (("mercy", mercy), ("timeout", timeout), ("hush", hush), ("ram", ram), ("possum", possum))}
