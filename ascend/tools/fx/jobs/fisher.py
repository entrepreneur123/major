"""낚시꾼: something big and wet. His blow is the TAIL OF A FISH slapped on: it lands, folds over, throws a low wide splat to
both sides, and what stays in the air is its scales. Water of his is a thick sheet with a torn rim and fat fingers, never a
ring; and the hook is a hook."""
from water import *
from _sea import SEA

TINT = (124, 111, 58)


# --- what everything is made of ------------------------------------------------------------------------------------

def _rot(p, a, c=(0, 0)):
    ca, sa = math.cos(a), math.sin(a)
    return (c[0] + p[0] * ca - p[1] * sa, c[1] + p[0] * sa + p[1] * ca)


def scale(p, c, r, a, fill=COL, lw=5.0, turned=1.0, shade=INK):
    """A fish scale that has come off: a broken flat root, a round rim; its shadow lies along one side of the rim."""
    R = p.rng.uniform
    o = [(-.8, -.62), (-.28, -.62 + R(-.08, .08)), (.2, -.7), (.8, -.56 + R(-.1, .1)), (1.0, .0), (.66, .66), (.04, .92 + R(-.06, .1)), (-.62, .7), (-.98, .06)]

    def at(x, y):
        return _rot((x * r, y * r * turned), a, c)
    q = curve([at(x, y) for x, y in o + o[:1]], 46)[:-1]
    p.shape(q, fill, lw)
    if fill != INK and r > 9:
        p.stroke([at(.7, -.3), at(.6, .36), at(.1, .62), at(-.3, .56)], r * .42 * turned, shade, .3, .6, .1, n=30)


def bead(p, c, a, l, w, fill=WHT, lw=5.0):
    """A fat drop on its way along a: heavy in front, a blunt behind."""
    b = p.rng.uniform(-.3, .3)
    o = [(-.82, b * .8), (-.56, -.26 + b * .5), (.0, -.46), (.6, -.5), (.98, -.1), (.86, .36), (.4, .52), (-.1, .44), (-.6, .24 + b * .5)]
    q = curve([_rot((x * l * .5, y * w), a, c) for x, y in o + o[:1]], 50)[:-1]
    if fill == INK:
        p.poly(q, INK)
    else:
        p.shape(q, fill, lw)


def wet(p, body, limbs, fill=WHT, lw=7.0, shade=COL, lean=(.32, .5)):
    """Water thrown up in one piece: a body (points of a closed rim) and the ropes that leave it (points, width, how
    heavy the end). They run into one, heavy and blunt; one line round all of it, the shadow along its lower side."""
    w = Water(p, lw * .8, line=INK, shade=shade, lit=fill)
    w.sheet(*body)
    for i, (q, k, e) in enumerate(limbs):
        # a rope of it is never of one kind: every other one has its drop at the end already
        w.arm(q, k * 1.05, k * .66, k * .46, max(9.0, k * .34), bead=max(6.7, k * .25) if e > 1 or i % 2 == 0 else 0)
    w.ink(6.0, 6.0 + lw, (-lean[0], -lean[1] * 1.7), .8)


def pour(p, lw=7.0):
    """The same water, to be put together by hand (water.py)."""
    return Water(p, lw * .8, line=INK)


def sheet(p, runs, lean=(.32, .5), lw=7.0, fill=WHT, shade=COL):
    """One thin sheet of water. Its edge is made of runs (each smooth in itself, sharp where two of them meet); the
    shadow is a band along its lower side."""
    o = np.vstack([curve(r, 26) for r in runs])
    d = np.array(lean) * lw
    p._fat(o + d, lw, INK)
    p._fat(o, lw, INK)
    p.poly(o, shade)
    m = o.mean(0)
    k = 1.0 - 2.4 * lw / max(40.0, float(np.ptp(o, axis=0).max()))
    p.poly(m + (o - m) * k - d * 1.2, fill)


def tail(p, c, s, a, m=1, fold=0.0, lw=8.0):
    """The tail of a big fish: a short thick root (at -x), two unequal lobes that run out to points, a deep notch between
    them. m = -1 mirrored; fold > 0 bends the long lobe over."""
    R = p.rng.uniform

    def at(x, y):
        return _rot((x * s, y * s * m), a * m, c)
    top = [(.98, -1.02), (.72, -.5)] if fold <= 0 else [(.98 - fold * .9, -1.0 - .04 * fold), (.84 - fold * .5, -.62)]
    U = curve([at(*q) for q in ((-1.0, -.17), (-.66, -.12), (-.36, -.17), (.0, -.44), (.46, -.82), top[0])], 60)
    V = curve([at(*q) for q in (top[0], top[1], (.38, -.12))], 34)
    W = curve([at(*q) for q in ((.38, -.12), (.52, .22), (.8, .7))], 30)
    X = curve([at(*q) for q in ((.8, .7), (.34, .62), (-.04, .34), (-.36, .15), (-.68, .11), (-1.02, .19))], 60)
    # its free edge is ragged: the rays stand out of the skin
    for e in (V, W):
        n = len(e)
        i = np.arange(n)
        d = np.array(at(1, 0)) - np.array(at(0, 0))
        d = d / np.hypot(*d)
        e += d[None] * (((i % 7) / 6.0) ** 1.3 * s * .07 * np.sin(np.pi * i / (n - 1)) ** .5)[:, None]
    q = np.vstack([U, V, W, X])
    p.shape(q, COL, lw)
    # what shines on it: one long wet patch on the long lobe, a short one on the root
    p.stroke([at(-.1, -.2), at(.2, -.46), at(.56 - fold * .3, -.74)], s * .17, WHT, .3, .6, .12, dry=.15)
    p.stroke([at(-.86, -.02), at(-.6, .0), at(-.34, -.02)], s * .11, WHT, .3, .6, .1)
    for x0, y0, x1, y1, w in ((-.2, -.08, .52, -.36, .06), (-.24, -.02, .3, .0, .05), (-.24, .03, .44, .38, .075), (-.26, .07, .24, .42, .05)):
        p.stroke([at(x0, y0), at((x0 + x1) / 2, (y0 + y1) / 2 + R(-.03, .03)), at(x1, y1)], s * w * 1.5, INK, .35, .55, .12, n=34)


def _float(p, pts, w=22):
    """Water has no underside: wipe the line away along the floor, not evenly."""
    p.stroke(pts, w, OFF, press=[(0, .1), (.2, .8), (.45, .5), (.7, 1), (1, .1)], rough=.16, dry=.2)


# --- the blow ----------------------------------------------------------------------------------------------------------

def hit(f, v):
    """CHALPAK. The tail comes down flat · it lies there and the water goes out to both sides, low and wide · it flops
    over, the water is all ropes · scales and fat drops · the last two."""
    p = Page(480, 400, 40 * v + f, (220, 200), 116)
    x, y = p.c
    m = -1 if v else 1

    def q(*pts):
        return [(x + a, y + b * m) for a, b in pts]
    ln = (.32, .5)
    if f == 0:
        for a, r0, r1, w in ((1.72, 50, 104, 24), (-1.66, 56, 92, 18), (.12, 64, 104, 24)):
            p.dash(a * m, r0, r1, w, INK, head=.12, tail=.85)
        tail(p, (x - 4, y), 76, .1, m, 0, 8)
    elif f == 1:
        # the water has only one way out: under the long lobe, in one broad sheet with a torn lip
        sheet(p, [q((-60, -4), (-62, 36), (-34, 78), (6, 104), (40, 134), (56, 128)), q((56, 128), (52, 104), (60, 88)),
                  q((60, 88), (88, 98), (124, 114), (134, 102)), q((134, 102), (112, 78), (110, 60)), q((110, 60), (138, 58), (172, 46), (170, 32)),
                  q((170, 32), (128, 24), (96, -10), (40, -34), (-20, -30), (-60, -4))], ln)
        sheet(p, [q((-34, -34), (-56, -66), (-92, -86), (-104, -76)), q((-104, -76), (-84, -52), (-66, -14), (-34, -34))], ln)
        for a, b, w in (((-22, 34), (10, 74), 9), ((22, 40), (72, 68), 11)):
            p.stroke(q(a, ((a[0] + b[0]) / 2 - 3, (a[1] + b[1]) / 2 + 5), b), w, COL, .5, .5, .1, dry=.2)
        tail(p, (x + 8, y - 12 * m), 100, -.1, m, 0, 8.5)
        bead(p, q((-132, -106))[0], 3.8 * m, 30, 15, WHT, 5)
        bead(p, q((160, 128))[0], .7 * m, 34, 16, COL, 5)
        bead(p, q((8, 146))[0], 1.9 * m, 28, 13, INK)
        scale(p, q((150, -40))[0], 17, .6 * m, WHT, 5, 1, COL)
    elif f == 2:
        # the sheet has torn through: two rags of it
        sheet(p, [q((4, 42), (14, 84), (42, 128), (74, 150), (92, 140)), q((92, 140), (88, 116), (72, 94)), q((72, 94), (102, 106), (132, 108), (142, 94)),
                  q((142, 94), (110, 76), (58, 50), (4, 42))], ln)
        sheet(p, [q((82, 20), (116, 46), (154, 56), (186, 46), (186, 30), (158, 26), (82, 20))], ln)
        sheet(p, [q((-34, -6), (-66, -34), (-100, -56), (-132, -58), (-142, -44), (-126, -34), (-90, -26), (-34, -6))], ln)
        tail(p, (x + 22, y - 18 * m), 94, .22, m, .7, 8)
        scale(p, q((164, -38))[0], 21, 1.5 * m, WHT, 5.5, 1, COL)
        scale(p, q((156, 112))[0], 16, -.5 * m, COL, 5, .75)
        scale(p, q((-58, 58))[0], 15, 2.2 * m, WHT, 5, .8, COL)
        bead(p, q((-22, 116))[0], 2.1 * m, 32, 15, WHT, 5)
        bead(p, q((34, 160))[0], 1.7 * m, 26, 12, INK)
    elif f == 3:
        for c, r, a, fl, t in (((92, -34), 24, .7, COL, .95), ((18, 14), 18, 2.6, WHT, .55), ((164, 46), 19, -.6, WHT, 1), ((60, 98), 15, 1.8, COL, .65), ((-58, -52), 15, .2, WHT, 1), ((140, -104), 13, 2.4, INK, .8)):
            scale(p, q(c)[0], r, a * m, fl, 5.5, t, COL if fl == WHT else INK)
        for c, a, l, w, fl in (((98, -150), -.9, 40, 15, WHT), ((-120, -124), 3.7, 30, 12, INK), ((-124, 92), 2.7, 36, 14, WHT), ((110, 142), .9, 34, 14, COL)):
            bead(p, q(c)[0], a * m, l, w, fl, 5)
    else:
        for c, r, a, fl, t in (((126, -22), 15, 1.9, COL, .6), ((196, 62), 12, .4, WHT, 1), ((62, 132), 10, .9, INK, .8)):
            scale(p, q(c)[0], r, a * m, fl, 4.6, t, COL if fl == WHT else INK)
        for c, a, l, w, fl in (((112, -156), -1.1, 22, 9, WHT), ((-144, 104), 2.4, 20, 9, INK), ((-88, -74), 3.9, 14, 7, INK)):
            bead(p, q(c)[0], a * m, l, w, fl, 4)
    return p


# --- his feet ------------------------------------------------------------------------------------------------------------

def _boot(p, c, a, s, fill=WHT, lw=5.0):
    """The print a wet rubber boot leaves: a sole and a heel, the tread cut out of them."""
    def at(x, y):
        return _rot((x * s, y * s), a, c)
    sole = curve([at(*q) for q in ((-.2, -.3), (.4, -.42), (.92, -.24), (1.0, .08), (.72, .34), (.2, .34), (-.22, .22), (-.2, -.3))], 40)[:-1]
    heel = curve([at(*q) for q in ((-.98, -.24), (-.5, -.27), (-.42, .0), (-.52, .22), (-.94, .24), (-1.02, .0), (-.98, -.24))], 30)[:-1]
    for q in (sole, heel):
        if fill == INK:
            p.poly(q, INK)
        else:
            p.shape(q, fill, lw)


def start(f, v):
    """The stick pushes off in a wet boot: one tongue of water behind the heel · it breaks · drops."""
    p = Page(250, 190, 900 + 20 * v + f, (148, 114), 70)
    x, y = p.c
    if f == 0:
        wet(p, [(x - 34, y - 8), (x - 6, y - 18), (x + 26, y - 6), (x + 30, y + 10), (x, y + 18), (x - 30, y + 12)],
            [([(x - 10, y), (x - 40, y - 26), (x - 58, y - 64 + 8 * v)], 32, 0), ([(x - 16, y + 2), (x - 60, y - 6), (x - 100, y - 30 - 8 * v)], 26, 0)], WHT, 5, COL)
        _float(p, [(x - 34, y + 18), (x, y + 24), (x + 34, y + 12)], 16)
    elif f == 1:
        wet(p, [(x - 36, y), (x - 10, y - 8), (x + 16, y), (x + 14, y + 10), (x - 14, y + 14), (x - 34, y + 10)],
            [([(x - 20, y + 2), (x - 50, y - 12), (x - 74, y - 42)], 18, 0)], WHT, 4.5, COL)
        bead(p, (x - 92, y - 58 + 6 * v), -2.3, 26, 13, WHT, 4.5)
        bead(p, (x - 104, y - 14), -2.8, 22, 11, COL, 4.5)
        bead(p, (x - 38, y - 44), -1.9, 15, 8, INK)
    else:
        bead(p, (x - 98, y - 44 + 6 * v), -3.6, 19, 10, WHT, 4)
        bead(p, (x - 106, y + 2), -3.4, 15, 8, COL, 4)
        p.stroke([(x - 44, y + 10), (x - 16, y + 13), (x + 6, y + 9)], 6, INK, .4, .5, dry=.5)
    return p


def stop(f, v):
    """He pulls up on wet ground: a low bow wave runs ahead of the boot · it rolls over · two drops run on."""
    p = Page(270, 190, 940 + 20 * v + f, (100, 118), 70)
    x, y = p.c
    if f == 0:
        wet(p, [(x - 48, y + 2), (x - 6, y - 8), (x + 34, y - 26), (x + 46, y - 2), (x + 36, y + 16), (x - 8, y + 16)],
            [([(x + 24, y - 6), (x + 50, y - 34), (x + 88, y - 44 + 6 * v), (x + 104, y - 26)], 36, 0), ([(x - 14, y + 6), (x - 40, y + 6), (x - 66, y + 10)], 16, 0)], WHT, 5, COL)
        _float(p, [(x - 44, y + 16), (x, y + 22), (x + 36, y + 18)], 16)
    elif f == 1:
        wet(p, [(x + 6, y + 2), (x + 40, y - 14), (x + 68, y - 18), (x + 74, y + 4), (x + 50, y + 16), (x + 14, y + 14)],
            [([(x + 54, y - 4), (x + 84, y - 24), (x + 114, y - 14), (x + 116, y + 6)], 26, 0)], WHT, 4.5, COL)
        bead(p, (x + 84, y - 58 + 6 * v), -.7, 22, 12, WHT, 4.5)
        bead(p, (x + 38, y - 40), -1.1, 16, 9, INK)
        p.stroke([(x - 40, y + 10), (x - 18, y + 12), (x + 2, y + 10)], 7, INK, .5, .3, dry=.5)
    else:
        bead(p, (x + 112, y - 28 + 6 * v), .5, 18, 10, WHT, 4)
        bead(p, (x + 128, y + 6), .1, 14, 8, COL, 4)
        p.stroke([(x + 26, y + 12), (x + 54, y + 13), (x + 78, y + 9)], 6, INK, .4, .5, dry=.5)
    return p


def miss(f, v):
    """The blow that went past: his cap's peak is wet and one curl of water is wiped off it."""
    p = Page(240, 210, 980 + 20 * v + f, (120, 110))
    x, y = p.c
    if f == 0:
        wet(p, [(x - 20, y - 30), (x + 6, y - 40), (x + 18, y - 16), (x + 10, y + 12), (x - 12, y + 6)],
            [([(x, y - 22), (x + 34, y - 46), (x + 68, y - 34)], 28, 0), ([(x, y - 4), (x + 22, y + 26), (x + 14, y + 54)], 24, 0)], WHT, 5.5, COL)
    elif f == 1:
        bead(p, (x + 58, y - 42), -.4, 34, 16, WHT, 5)
        bead(p, (x + 26, y + 40), 1.4, 28, 14, COL, 5)
        bead(p, (x + 12, y - 12), -.2, 18, 10, INK)
    else:
        bead(p, (x + 76, y - 40), .3, 18, 10, WHT, 4.5)
        bead(p, (x + 30, y + 56), 1.6, 14, 8, INK)
    return p


# --- the line, the hook and the net -----------------------------------------------------------------------------------------

def _kept(k, fn):
    """Kept at k of its size: a drawing that is never seen large needs no more."""
    def g(f, v):
        p = fn(f, v)
        d = p.done
        p.c = (p.c[0] * k, p.c[1] * k)
        p.r *= k
        p.done = lambda q=1.0: d(q * k)
        return p
    return g


def _hook(p, c, s, a, lw=6.0, fill=WHT, open_=0.0):
    """A big bent hook, its point ahead (+x), its eye behind: thick in the bend, a barb inside the point."""
    def at(x, y):
        return _rot((x * s, y * s), a, c)
    way = [at(-1.05, -.5), at(-.4, -.52), at(.3, -.5), at(.86, -.3), at(.98 + open_, .14), at(.6 + open_, .52), at(.08 + open_, .5), at(-.14 + open_, .22)]
    w = s * .3
    pr = [(0, .52), (.3, .62), (.62, 1.1), (.8, .95), (.94, .5), (1, .1)]
    d = lw * .5
    for o in (0, 1):
        p.stroke([(x + o * d * .6, y + o * d) for x, y in way], w + 2 * lw, INK, press=pr, rough=.05)
        p.poly([at(-.14 + open_ - .1, .06 - .04), at(-.02 + open_, .5), at(.34 + open_, .3)], INK)
    p.stroke(way, w, fill, press=pr, rough=.05)
    p.stroke([at(.5, -.38), at(.86, -.18), at(.94 + open_, .16), at(.66 + open_, .42)], w * .4, COL, .3, .5, .1)
    # the eye the line is tied to
    p.stroke([at(-1.2, -.5), at(-1.06, -.68), at(-.9, -.52), at(-1.04, -.36), at(-1.2, -.5)], s * .1, INK, .1, .1, .1)


def bite(f, v):
    """The hook is in: it stands in what it holds · the pull: it jerks along, a scrap of cloth on the point, the line
    behind it straight as a rule · the scrap flies."""
    p = Page(310, 230, 1100 + 20 * v + f, (150, 116), 80)
    x, y = p.c
    m = -1 if v else 1
    if f == 0:
        _hook(p, (x + 6, y), 40, .18 * m, 6)
        p.dash(-.9, 46, 74, 14, INK, tail=.9)
        p.dash(1.1, 44, 66, 12, INK, tail=.9)
    elif f == 1:
        _hook(p, (x + 26, y + 2), 54, -.12 * m, 7, WHT, .06)
        p.stroke([(x - 112, y - 26), (x - 70, y - 27), (x - 36, y - 24)], 7, INK, .7, .1, dry=.3)
        q = [(x + 8, y + 26), (x + 26, y + 18), (x + 34, y + 40), (x + 22, y + 58), (x + 12, y + 46), (x - 2, y + 60), (x - 6, y + 40)]
        p.shape(q, COL, 5)
        p.dash(.62, 92, 122, 13, INK, tail=.9)
        bead(p, (x + 98, y - 46), -.5, 24, 12, WHT, 4.5)
    else:
        q = [(x + 52, y + 26), (x + 70, y + 20), (x + 76, y + 34), (x + 66, y + 48), (x + 58, y + 40), (x + 50, y + 46)]
        p.shape(q, COL, 4.5)
        bead(p, (x + 116, y - 48), -.1, 17, 9, WHT, 4)
        p.stroke([(x - 40, y - 24), (x - 4, y - 26), (x + 30, y - 22)], 5, INK, .8, .4, dry=.6)
    return p


def sweep(f, v):
    """What the wet line leaves when it is swung round: a thin lash, bowed, and the water that is flung off its outer side,
    big drops and small ones as they come. Never a blade."""
    p = Page(400, 104, 1200 + 20 * v + f, (200, 60))
    way = [(6, 86), (90, 78), (200, 66), (310, 58), (392, 60)]
    c = curve(way, 200)

    def off(u, h, k=0.0):
        i = min(199, int(u * 199))
        return (c[i][0] + k, c[i][1] - h)
    if f == 0:
        p.stroke(way, 17, INK, press=[(0, .05), (.4, .4), (.8, .9), (.97, 1), (1, .5)], rough=.08)
        p.stroke([off(.5, -1), off(.74, -1), off(.96, -1)], 7, WHT, .5, .2, .1)
        wet(p, [off(.6, -2), off(.68, 9), off(.8, 13), off(.94, 14), off(.99, 0), off(.86, -7), off(.7, -6)],
            [([off(.68, 4), off(.61, 18), off(.5, 26)], 18, 0), ([off(.84, 8), off(.77, 27), off(.67, 38)], 22, 0), ([off(.95, 6), off(.92, 26), off(.86, 42)], 18, 0)], WHT, 4.5, COL)
    elif f == 1:
        p.stroke(way, 11, INK, press=[(0, .05), (.3, .4), (.7, .9), (.9, .5), (1, .1)], rough=.08, dry=.5, tines=1)
        for u, h, l, w, fl in ((.98, 14, 36, 17, WHT), (.84, 32, 30, 15, COL), (.74, 14, 26, 13, WHT), (.6, 30, 24, 12, INK), (.5, 14, 26, 13, COL), (.36, 22, 17, 9, WHT)):
            bead(p, off(u, h, -14), -.5 - .5 * (1 - u), l, w, fl, 4.5)
    else:
        for u, h, l, w, fl in ((.94, 30, 22, 11, WHT), (.7, 38, 18, 9, COL), (.5, 26, 16, 8, INK), (.27, 22, 13, 7, WHT)):
            bead(p, off(u, h), .4, l, w, fl, 4)
        p.stroke([off(.36, 0), off(.5, 1), off(.62, 0)], 5, INK, .6, .6, dry=.6)
    return p


def _lead(p, c, r, a, lw=4.0):
    """One of the leads that hold the rim of a net down: a flat grey lump, pinched round the cord."""
    o = [(-1, -.42), (-.35, -.74), (.2, -.5), (.85, -.7), (1.08, .1), (.5, .68), (-.2, .5), (-.88, .6)]
    p.shape([_rot((x * r, y * r), a, c) for x, y in o], COL, lw)
    p.stroke([_rot((-.05 * r, -.5 * r), a, c), _rot((.1 * r, .0), a, c), _rot((.12 * r, .5 * r), a, c)], r * .34, INK, .4, .5)


def sink(f, v):
    """The near rim of the net comes down, seen as the net is, standing: four leads hit the floor, one after the other
    and none as hard as its neighbour; the water is squeezed out low, away from the net · the leads hop, the water is
    in the air · the last drops. 180 px = the net's radius."""
    p = Page(520, 190, 1300 + 20 * v + f, (260, 88), 180)
    x, y = p.c

    def q(*pts):
        return [(x + a, y + b) for a, b in pts]
    if f == 0:
        wet(p, q((-196, 2), (-170, -9), (-140, -4), (-134, 8), (-160, 16), (-186, 14)),
            [(q((-176, 2), (-202, -16), (-238, -18)), 24, 0), (q((-168, 8), (-190, 26), (-222, 36)), 18, 0)], WHT, 4.4, COL)
        wet(p, q((-66, 26), (-34, 15), (2, 20), (10, 33), (-24, 42), (-58, 38)),
            [(q((-50, 32), (-74, 48), (-104, 56)), 20, 0), (q((-16, 34), (-6, 54), (16, 66)), 22, 0)], WHT, 4.4, COL)
        wet(p, q((132, 6), (160, -6), (190, -2), (198, 10), (172, 20), (142, 18)),
            [(q((176, 2), (208, -22), (236, -46)), 28, 0), (q((172, 12), (204, 22), (232, 20)), 18, 0)], WHT, 4.4, COL)
        for c, r, a in (((-150, 0), 11, .3), ((-22, 24), 13, -.2), ((84, 24), 9, .5), ((156, 4), 12, -.5)):
            _lead(p, q(c)[0], r, a)
    elif f == 1:
        wet(p, q((-206, -8), (-186, -18), (-176, -8), (-192, 0)), [(q((-194, -10), (-216, -26), (-238, -24)), 15, 0)], WHT, 4, COL)
        wet(p, q((196, -24), (212, -40), (224, -34), (214, -20)), [(q((212, -32), (226, -52), (240, -62)), 14, 0)], WHT, 4, COL)
        for c, r, a in (((-138, -16), 11, 1.3), ((-20, 6), 13, .8), ((82, 18), 9, 1.4), ((148, -20), 12, -1.6)):
            _lead(p, q(c)[0], r, a)
        for c, a, l, w, fl in (((-212, 34), 2.7, 26, 12, WHT), ((-92, 62), 2.4, 28, 13, COL), ((22, 72), 1.2, 24, 11, WHT), ((206, 22), .3, 24, 11, INK), ((-34, 58), 1.8, 15, 7, INK)):
            bead(p, q(c)[0], a, l, w, fl, 4.2)
    else:
        for c, a, l, w, fl in (((-230, -4), 2.9, 18, 9, WHT), ((-118, 76), 2.2, 18, 9, COL), ((234, -46), -.5, 18, 9, WHT), ((214, 42), .8, 15, 7, INK)):
            bead(p, q(c)[0], a, l, w, fl, 3.8)
    return p


# --- water -------------------------------------------------------------------------------------------------------------------

def plop(f, v):
    """Something small goes through the floor as if it were a pond: the lip opens · it spits, one long curl and what is
    left of the lip on the other side · it comes apart · drops."""
    p = Page(290, 230, 1400 + 20 * v + f, (145, 152), 80)
    x, y = p.c
    m = -1 if v else 1

    def q(*pts):
        return [(x + a * m, y + b) for a, b in pts]
    if f == 0:
        wet(p, q((-52, 2), (-20, -12), (22, -14), (54, -2), (40, 14), (-6, 20), (-44, 14)), [(q((-24, -2), (-44, -20), (-70, -26)), 26, 0)], WHT, 5.5, COL)
        p.stroke(q((-30, 4), (0, -3), (36, 1)), 15, INK, .5, .5, .1)
        _float(p, q((-34, 22), (0, 27), (40, 20)), 16)
    elif f == 1:
        wet(p, q((-58, 0), (-34, -16), (20, -18), (58, -4), (44, 16), (-6, 22), (-50, 16)),
            [(q((-30, -4), (-52, -46), (-46, -88), (-8, -108)), 42, 0), (q((-36, 0), (-72, -20), (-98, -16)), 26, 0), (q((36, -4), (66, -16), (84, -40)), 30, 0)], WHT, 6, COL)
        p.stroke(q((-26, 6), (6, -1), (42, 4)), 15, INK, .5, .5, .1)
        _float(p, q((-44, 24), (0, 30), (44, 22)), 18)
        bead(p, q((28, -92))[0], -.7 if m > 0 else -2.4, 30, 15, COL, 5)
        bead(p, q((26, -48))[0], -1.2 if m > 0 else -1.9, 18, 9, INK)
        bead(p, q((-98, -48))[0], -2.4 if m > 0 else -.7, 20, 10, WHT, 4.5)
    elif f == 2:
        wet(p, q((-56, -58), (-44, -80), (-26, -84), (-34, -66), (-40, -46)), [(q((-36, -76), (-20, -96), (4, -96)), 18, 0)], WHT, 5, COL)
        for c, a, l, w, fl in (((-96, -40), -2.9, 24, 12, WHT), ((34, -100), -.6, 28, 14, COL), ((52, -56), -.4, 18, 9, INK), ((92, -42), .1, 24, 12, WHT)):
            bead(p, q(c)[0], a if m > 0 else math.pi - a, l, w, fl, 5)
        p.stroke(q((-52, 6), (-16, 12), (22, 8)), 9, INK, .5, .5, dry=.4)
        p.stroke(q((38, 8), (56, 6), (72, 0)), 6, INK, .5, .5, dry=.4)
    else:
        for c, a, l, w, fl in (((-86, -22), 2.4, 17, 9, WHT), ((8, -84), 1.2, 20, 10, COL), ((102, -14), .9, 16, 8, WHT)):
            bead(p, q(c)[0], a if m > 0 else math.pi - a, l, w, fl, 4.5)
        p.stroke(q((-30, 12), (-6, 14), (14, 11)), 6, INK, .5, .5, dry=.5)
    return p


def spout(f, v):
    """The big fish breaks through: the floor bulges · it is torn open, a high wall to one side, a low one to the other ·
    both lean out and curl · they come down in pieces · drops."""
    p = Page(400, 390, 1500 + f, (195, 292))
    x, y = p.c

    def q(*pts):
        return [(x + a, y + b) for a, b in pts]
    if f == 0:
        wet(p, q((-88, 8), (-66, -34), (-20, -72), (26, -66), (64, -28), (92, 6), (50, 26), (-40, 28)),
            [(q((-34, -44), (-44, -86), (-30, -124)), 40, 0), (q((26, -44), (46, -78), (76, -92)), 36, 0)], WHT, 7, COL)
        p.stroke(q((-50, 0), (-24, -36), (0, -46)), 9, INK, .4, .7, .1)
        _float(p, q((-70, 26), (0, 36), (74, 24)), 26)
    elif f == 1:
        wet(p, q((-104, 6), (-84, -50), (-54, -66), (-36, -10), (4, 2), (38, -8), (60, -46), (88, -34), (106, 6), (56, 30), (-50, 32)),
            [(q((-70, -30), (-84, -110), (-70, -176), (-28, -226)), 74, 0), (q((-82, -24), (-118, -74), (-146, -92)), 40, 0), (q((72, -20), (92, -84), (130, -124)), 60, 0), (q((40, -4), (40, -46), (54, -86)), 30, 0)], WHT, 7.5, COL)
        p.stroke(q((-46, 6), (0, 14), (52, 4)), 17, INK, .5, .5, .1)
        _float(p, q((-86, 28), (-10, 40), (90, 24)), 30)
        bead(p, q((8, -196))[0], -1.2, 36, 18, WHT, 5.5)
        bead(p, q((94, -166))[0], -.9, 28, 14, COL, 5)
    elif f == 2:
        wet(p, q((-108, 8), (-90, -24), (-62, -34), (-34, 0), (10, 8), (52, -2), (80, -26), (106, 6), (54, 28), (-52, 30)),
            [(q((-76, -10), (-106, -84), (-122, -146), (-154, -168)), 52, 0), (q((-60, -14), (-62, -70), (-40, -118)), 32, 0), (q((78, -8), (106, -64), (148, -82), (162, -60)), 46, 0)], WHT, 7, COL)
        _float(p, q((-96, 26), (-10, 38), (96, 24)), 34)
        for c, a, l, w, fl in (((-86, -204), -1.9, 36, 18, WHT), ((-4, -174), -1.4, 34, 17, COL), ((60, -140), -.9, 28, 14, WHT), ((22, -226), -1.2, 22, 11, INK), ((120, -136), -.6, 24, 12, INK)):
            bead(p, q(c)[0], a, l, w, fl, 5.5)
    elif f == 3:
        wet(p, q((-142, -96), (-126, -112), (-108, -92), (-116, -72), (-134, -76)), [(q((-122, -88), (-112, -58), (-124, -30)), 24, 0)], WHT, 6, COL)
        wet(p, q((114, -52), (132, -60), (146, -42), (134, -24), (118, -30)), [], COL, 6, COL)
        for c, a, l, w, fl in (((-96, -188), 2.6, 28, 14, WHT), ((4, -142), 1.4, 34, 17, COL), ((74, -104), .8, 28, 14, WHT), ((-44, -84), 2.0, 26, 13, INK), ((46, -190), .2, 20, 10, WHT)):
            bead(p, q(c)[0], a, l, w, fl, 5.5)
        p.stroke(q((-96, 14), (-56, 20), (-14, 16)), 9, INK, .4, .5, dry=.5)
        p.stroke(q((34, 18), (72, 16), (102, 8)), 7, INK, .4, .5, dry=.5)
    else:
        for c, a, l, w, fl in (((-128, -44), 2.0, 22, 11, WHT), ((-6, -64), 1.5, 26, 13, COL), ((88, -46), 1.0, 22, 11, WHT), ((-50, -26), 1.9, 16, 8, INK)):
            bead(p, q(c)[0], a, l, w, fl, 5)
    return p


def slap(f, v):
    """The big fish lands on its side: the water is squeezed out from under it to both ends · two sheets stand up there and
    lean away from each other, ragged, the left one far bigger · they tear along their tongues · pieces, scales · drops."""
    p = Page(460, 270, 1600 + f, (230, 180))
    x, y = p.c

    def q(*pts):
        return [(x + a, y + b) for a, b in pts]
    if f == 0:
        wet(p, q((-110, 6), (-70, -14), (0, -10), (72, -16), (108, 4), (66, 22), (-64, 24)),
            [(q((-84, 0), (-128, -10), (-166, -32)), 34, 0), (q((84, 0), (126, -16), (172, -20)), 32, 0), (q((60, 6), (100, 20), (140, 22)), 22, 0)], WHT, 7, COL)
        p.stroke(q((-70, 6), (0, 9), (78, 4)), 15, INK, .5, .5, .1)
        _float(p, q((-70, 28), (0, 34), (70, 26)), 22)
    elif f == 1:
        # not hands: one broad sheet each, that stands up, bends over outward and drips off its lip
        w = pour(p, 7)
        w.arm(q((-46, 8), (-84, -8), (-116, -66), (-158, -112), (-200, -96)), 30, 60, 52, 30, 15, bead=14)
        w.arm(q((-92, -40), (-82, -92), (-56, -116)), 40, 20, 12, bead=11).arm(q((-146, -100), (-150, -60), (-166, -40)), 26, 14, 11, bead=9).arm(q((-80, 12), (-136, 8), (-182, 18)), 34, 24, 11)
        w.ink(7, 14, (-.32, -.85), .8)
        w = pour(p, 7)
        w.arm(q((44, 10), (84, 0), (120, -40), (166, -58), (188, -38)), 26, 46, 38, 20, 12, bead=11)
        w.arm(q((104, -20), (106, -58)), 26, 13, bead=9).arm(q((80, 12), (128, 14), (168, 6)), 30, 20, 11)
        w.ink(7, 13, (-.32, -.85), .8)
        _float(p, q((-136, 26), (-90, 34), (-44, 22)), 24)
        _float(p, q((46, 26), (90, 34), (134, 20)), 22)
        p.stroke(q((-34, 18), (4, 22), (36, 18)), 10, INK, .5, .5, .1, dry=.3)
        bead(p, q((-172, -122))[0], -2.4, 30, 15, COL, 5)
        bead(p, q((178, -78))[0], -.6, 28, 14, WHT, 5)
    elif f == 2:
        pour(p, 6.5).arm(q((-124, 14), (-132, -24), (-158, -74), (-196, -86)), 26, 36, 24, 12, bead=12).arm(q((-146, -52), (-170, -34)), 22, 12, bead=9).ink(6, 12, (-.32, -.85), .8)
        pour(p, 6.5).arm(q((114, 14), (134, -10), (168, -34), (194, -24)), 22, 30, 16, 11, bead=10).ink(6, 12, (-.32, -.85), .8)
        _float(p, q((-150, 12), (-130, 22), (-112, 14)), 18)
        _float(p, q((112, 12), (128, 20), (146, 10)), 16)
        scale(p, q((-62, -62))[0], 17, .8, WHT, 5.5, 1, COL)
        scale(p, q((62, -76))[0], 21, 2.0, COL, 5.5, .8)
        scale(p, q((4, -30))[0], 13, .2, WHT, 5, .6, COL)
        bead(p, q((-104, -122))[0], -2.0, 32, 16, WHT, 5)
        bead(p, q((-186, -84))[0], -2.7, 24, 12, COL, 5)
        bead(p, q((134, -88))[0], -.8, 30, 15, WHT, 5)
        bead(p, q((20, -112))[0], -1.4, 18, 9, INK)
        p.stroke(q((-84, 20), (-40, 25), (4, 21)), 8, INK, .5, .5, .1, dry=.5)
    elif f == 3:
        scale(p, q((-74, -90))[0], 16, 1.9, WHT, 5.5, .7, COL)
        scale(p, q((78, -104))[0], 19, 3.0, COL, 5.5, 1)
        scale(p, q((12, -58))[0], 13, 1.2, WHT, 5, 1, COL)
        for c, a, l, w, fl in (((-184, -48), 2.7, 30, 15, WHT), ((-136, -106), 2.2, 24, 12, COL), ((148, -58), .5, 32, 16, WHT), ((186, -18), .4, 20, 10, INK)):
            bead(p, q(c)[0], a, l, w, fl, 5.5)
        p.stroke(q((-150, 18), (-112, 24), (-72, 20)), 8, INK, .4, .5, dry=.5)
        p.stroke(q((86, 20), (120, 20), (150, 12)), 7, INK, .4, .5, dry=.5)
    else:
        scale(p, q((92, -46))[0], 14, 4.2, COL, 5, .7)
        scale(p, q((-86, -34))[0], 12, 2.8, WHT, 5, 1, COL)
        for c, a, l, w, fl in (((-186, -10), 2.2, 20, 10, WHT), ((164, -12), 1.0, 22, 11, WHT), ((20, -20), 1.5, 14, 8, INK)):
            bead(p, q(c)[0], a, l, w, fl, 5)
    return p


def splat(f, v):
    """A body is let go and comes down like a wet sack: the puddle under it is pressed flat, long tongues of it shoot over
    the floor to the sides and to the front · they come loose · pieces, still sliding · drops."""
    p = Page(390, 260, 1700 + 20 * v + f, (195, 122))
    x, y = p.c
    m = -1 if v else 1

    def q(*pts):
        return [(x + a * m, y + b) for a, b in pts]

    def way(a):
        return a if m > 0 else math.pi - a
    if f == 0:
        w = pour(p, 7)
        w.sheet(*q((-78, -4), (-34, -27), (30, -21), (86, -10), (78, 14), (22, 33), (-42, 28)))
        w.arm(q((-50, 2), (-104, 2), (-144, 20)), 42, 24, 12, bead=11).arm(q((56, 2), (108, -10)), 42, 26).arm(q((4, 20), (26, 50), (10, 76)), 42, 20, 12, bead=11).arm(q((60, 12), (92, 32)), 26, 13)
        w.lane(q((-52, 0), (-10, -8), (48, -2)), 17).ink(7, 13, (-.32, -.85), .8)
    elif f == 1:
        # it has torn where it was pressed thinnest: three pieces, each on its own way over the floor
        w = pour(p, 7)
        w.arm(q((-54, 8), (-102, -4), (-158, 8)), 16, 40, 14, bead=12).arm(q((-104, 2), (-128, 32)), 26, 12, bead=9)
        w.arm(q((-36, 36), (4, 50), (14, 92)), 14, 36, 13, bead=12).arm(q((12, 46), (62, 52), (84, 66)), 28, 14, 11)
        w.arm(q((44, 6), (94, 0), (152, -18)), 14, 38, 14, bead=12).arm(q((100, 2), (130, 28)), 24, 12, bead=8)
        w.ink(6.5, 12, (-.32, -.85), .8)
        for c, a, l, w, fl in (((-116, -34), -2.6, 28, 14, WHT), ((36, 76), 1.3, 26, 13, COL), ((104, -42), -.6, 26, 13, COL)):
            bead(p, q(c)[0], way(a), l, w, fl, 5)
    elif f == 2:
        wet(p, q((-134, 2), (-110, -8), (-98, 6), (-116, 14)), [(q((-116, 2), (-138, 4), (-158, 16)), 16, 0)], WHT, 6, COL)
        wet(p, q((-88, 48), (-62, 34), (-50, 48), (-74, 64)), [(q((-70, 50), (-92, 62), (-114, 78)), 20, 0)], WHT, 6, COL)
        wet(p, q((62, 30), (88, 28), (104, 44), (80, 52)), [(q((86, 40), (112, 52), (140, 58)), 20, 0)], WHT, 6, COL)
        for c, a, l, w, fl in (((-126, -48), -2.9, 26, 13, COL), ((-6, 86), 1.6, 34, 17, WHT), ((122, -44), -.3, 28, 14, WHT), ((140, 0), .1, 22, 11, INK), ((-30, 30), 2.0, 18, 9, INK)):
            bead(p, q(c)[0], way(a), l, w, fl, 5.5)
    else:
        for c, a, l, w, fl in (((-148, 24), 2.9, 22, 11, WHT), ((-104, 78), 2.4, 20, 10, COL), ((8, 90), 1.4, 20, 10, WHT), ((142, 62), .5, 22, 11, WHT), ((146, -30), .2, 16, 8, INK)):
            bead(p, q(c)[0], way(a), l, w, fl, 5)
    return p


def wave(f, v):
    """The whole floor jumps: a breaker that runs away along it, its crest torn and thrown over the front (at the right)."""
    p = Page(410, 160, 1800 + f, (200, 100))
    y = 130

    def q(*pts):
        return [(a, y + b) for a, b in pts]
    if f == 0:
        w = pour(p, 7.5)
        w.sheet(*q((120, 14), (210, -20), (280, -58), (316, -40), (322, -4), (338, 15), (220, 17)))
        w.arm(q((12, 6), (120, -4), (220, -34), (290, -74), (348, -80), (380, -48)), 9, 24, 46, 58, 36, 18, bead=13)
        w.arm(q((334, -78), (346, -40)), 26, 12, bead=9).arm(q((246, -52), (238, -88), (262, -112)), 34, 16, 11, bead=10).arm(q((316, 4), (366, 8)), 24, 11)
        w.ink(7, 15, (-.32, -.85), .8)
        p.stroke(q((130, 2), (220, -12), (290, -44)), 11, INK, .5, .6, .1)
        p.stroke(q((216, 6), (268, -4), (302, -20)), 7, INK, .5, .6, .1)
        _float(p, q((20, 16), (150, 24), (330, 20)), 24)
    elif f == 1:
        w = pour(p, 7)
        w.sheet(*q((160, 14), (250, -10), (316, -28), (334, 0), (342, 15), (240, 17)))
        w.arm(q((84, 9), (180, -4), (262, -26), (324, -48), (372, -40), (392, -12)), 8, 20, 36, 40, 24, 13, bead=11)
        w.arm(q((296, -40), (306, -78), (332, -94)), 28, 14, 11, bead=9)
        w.ink(6.5, 13, (-.32, -.85), .8)
        p.stroke(q((200, 2), (270, -10), (316, -30)), 9, INK, .5, .6, .1)
        _float(p, q((100, 16), (220, 24), (344, 18)), 24)
        for c, a, l, w, fl in (((250, -72), -1.8, 28, 14, WHT), ((190, -46), -2.1, 22, 11, COL), ((376, -92), -.6, 28, 14, WHT)):
            bead(p, q(c)[0], a, l, w, fl, 5)
    elif f == 2:
        wet(p, q((250, 8), (300, -8), (340, -22), (358, -4), (346, 12), (296, 15)), [(q((338, -8), (366, -22), (394, -12)), 24, 0)], WHT, 6.5, COL)
        _float(p, q((256, 14), (300, 22), (346, 16)), 18)
        for c, a, l, w, fl in (((276, -62), 2.6, 26, 13, COL), ((336, -78), -.2, 30, 15, WHT), ((206, -28), 2.4, 20, 10, INK), ((388, -52), .2, 22, 11, WHT)):
            bead(p, q(c)[0], a, l, w, fl, 5)
        p.stroke(q((60, 8), (130, 11), (210, 9)), 7, INK, .5, .5, dry=.6)
    else:
        for c, a, l, w, fl in (((386, -20), .5, 22, 11, WHT), ((330, -36), .9, 20, 10, COL), ((270, -16), 1.8, 16, 8, INK)):
            bead(p, q(c)[0], a, l, w, fl, 5)
        p.stroke(q((230, 10), (290, 12), (346, 8)), 6, INK, .5, .5, dry=.6)
    return p


def wake(f, v):
    """What the great fish leaves behind it on its belly, from where it came down (left) to where it is: the water stands up to both
    sides and falls over outward · it breaks · drops."""
    p = Page(340, 200, 880 + f, (0, 100), 100)
    q = lambda *a: [(x, 100 + y) for x, y in a]
    if f == 0:
        wet(p, q((60, -26), (150, -40), (250, -36), (332, -16), (330, -4), (240, -14), (140, -20), (70, -14)),
            [(q((110, -30), (96, -58), (70, -70)), 17, 8), (q((196, -34), (188, -66), (160, -84)), 20, 10), (q((276, -26), (280, -58), (256, -78)), 19, 0)], WHT, 6, COL)
        wet(p, q((44, 24), (130, 36), (240, 34), (332, 18), (330, 5), (230, 16), (130, 18), (56, 13)),
            [(q((90, 28), (74, 48), (50, 54)), 15, 0), (q((176, 32), (166, 60), (138, 72)), 19, 9), (q((268, 26), (268, 54), (244, 70)), 18, 8)], WHT, 6, COL)
        p.stroke(q((8, 2), (90, -2), (190, 3), (300, 0)), 8, INK, .5, .4, dry=.6)
        for c, a, l, w, fl in (((36, -42), -2.6, 20, 11, COL), ((126, -86), -2.2, 22, 12, WHT), ((22, 34), 2.7, 18, 9, WHT)):
            bead(p, q(c)[0], a, l, w, fl, 5)
    elif f == 1:
        wet(p, q((120, -28), (176, -42), (230, -38), (226, -22), (170, -24), (126, -18)), [(q((150, -34), (130, -66), (104, -70)), 16, 8)], WHT, 6, COL)
        wet(p, q((230, 22), (280, 32), (322, 22), (318, 10), (270, 16)), [(q((262, 24), (246, 52), (220, 58)), 15, 7)], WHT, 6, COL)
        p.stroke(q((40, 4), (120, 0), (210, 3)), 7, INK, .5, .5, dry=.7)
        for c, a, l, w, fl in (((60, -52), -2.6, 20, 11, WHT), ((262, -62), -1.4, 22, 11, COL), ((90, 40), 2.6, 20, 10, COL), ((166, 60), 2.2, 18, 9, WHT), ((300, -34), -.8, 14, 7, INK)):
            bead(p, q(c)[0], a, l, w, fl, 5)
    else:
        p.stroke(q((130, 2), (190, 4), (260, 1)), 6, INK, .5, .5, dry=.8)
        for c, a, l, w, fl in (((84, -50), -2.6, 17, 9, WHT), ((236, -58), -1.4, 17, 9, COL), ((190, 54), 2.0, 15, 8, WHT), ((290, 30), .8, 12, 6, INK)):
            bead(p, q(c)[0], a, l, w, fl, 5)
    return p


def lip(f, v):
    """The water in front of what comes out of it or goes in: it swells over the place where the fish is cut off at the floor.
    Radius 1 = half as wide as the fish is there."""
    p = Page(330, 130, 890 + f, (165, 62), 110)
    q = lambda *a: [(165 + x, 62 + y) for x, y in a]
    if f == 0:
        wet(p, q((-128, -2), (-84, -16), (-30, -8), (20, -19), (74, -9), (126, -5), (112, 17), (50, 27), (-20, 25), (-90, 20)),
            [(q((-112, 2), (-138, -18), (-130, -40)), 17, 8), (q((104, 0), (134, -14), (138, -32)), 16, 9)], WHT, 6, COL)
    else:
        wet(p, q((-126, -4), (-74, -9), (-22, -18), (30, -8), (82, -16), (128, 0), (104, 19), (40, 25), (-34, 27), (-96, 18)),
            [(q((-108, 0), (-140, -10), (-146, -28)), 16, 9), (q((106, 2), (140, -20), (130, -42)), 17, 8)], WHT, 6, COL)
    return p


BOOK = {
    "hit": (_kept(.64, hit), 5, 2, False),
    "start": (_kept(.6, start), 3, 2, False),
    "stop": (_kept(.6, stop), 3, 2, False),
    "miss": (_kept(.6, miss), 3, 1, False),
    "bite": (_kept(.7, bite), 3, 2, False),
    "sweep": (_kept(.8, sweep), 3, 1, True),
    "sink": (_kept(.8, sink), 3, 1, False),
    "plop": (_kept(.62, plop), 4, 2, False),
    "spout": (_kept(.72, spout), 5, 1, False),
    "slap": (_kept(.78, slap), 5, 1, False),
    "splat": (_kept(.58, splat), 4, 2, False),
    "wave": (_kept(.8, wave), 4, 1, True),
    "wake": (_kept(.66, wake), 3, 1, True),
    "lip": (_kept(.6, lip), 2, 1, False),
}
BOOK.update(SEA)
