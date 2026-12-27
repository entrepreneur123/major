"""닌자: a razor and a shadow. Everything he cuts is one very long thin slit whose two halves slide apart
before they are gone; where he was there is a wet stroke of ink that the wind of his going wipes away."""
from brush import *

TINT = (122, 44, 245)
NEEDLE = [(0, 0), (.1, .16), (.32, .62), (.55, 1), (.74, .82), (.92, .24), (1, 0)]      # a slit: fattest a little past its middle
THORN = [(0, 0), (.06, .5), (.2, 1), (.5, .72), (.8, .3), (1, 0)]                       # a sliver: fat where it was torn off


def _way(c, a):
    """(along, across) of a line at angle a through c -> page"""
    ux, uy = math.cos(a), math.sin(a)
    return lambda x, y=0.0: (c[0] + ux * x - uy * y, c[1] + uy * x + ux * y)


def _slit(p, at, x0, x1, bow, w, col=INK, dry=0.0, press=NEEDLE, y=0.0):
    p.stroke([at(x0, y + bow * .3), at(x0 + (x1 - x0) * .5, y - bow), at(x1, y + bow * .3)], w, col, press=press, rough=.05, dry=dry)


def _rip(p, at, x0, x1, w, side=1, k=(1, 1, 1), lead=.72, bend=1.0):
    """A cut torn open: a bent line that gathers its weight late, all of it hanging to one side, and flicks off; the colour and the
    white lie off its middle. k = how much of (ink, colour, white)"""
    pr = [(0, 0), (lead * .2, .2), (lead * .62, .5), (lead, 1), (lead + (1 - lead) * .5, .7), (lead + (1 - lead) * .84, .16), (1, 0)]

    def q(a, b, o):
        f = lambda u: at(x0 + (x1 - x0) * (a + (b - a) * u), side * (o + w * .3 * bend * math.cos(4.4 * (a + (b - a) * u))))
        return [f(0), f(.34), f(.7), f(1)]
    if k[0]:
        p.stroke(q(0, 1, 0), w * k[0], INK, press=pr, rough=.08, dry=.35)
    if k[1]:
        p.stroke(q(.2, .96, -w * .1), w * .56 * k[1], COL, press=pr, rough=.07, dry=.15)
    if k[2]:
        p.stroke(q(.5, .92, -w * .14), w * .27 * k[2], WHT, press=NEEDLE, rough=.08)


def hit(f, v):
    p = Page(350, 350, 40 * v + f, (175, 175))
    at = _way(p.c, -.86 + (.2 if v else 0))         # the cut lies aslant across the way of the blow
    s = -1 if v else 1
    if f == 0:                                      # the blade is still in it: one hot line, thrown
        _rip(p, at, -112, 118, 27, s, (1, 0, 2.2), .66)
        _slit(p, _way(at(-30, 15 * s), -.86 - .3 * s), -24, 26, 0, 6, INK, .3, THORN)
    elif f == 1:                                    # it opens, longer than the body is tall; the skin of it curls away
        _rip(p, at, -146, 160, 44, s)
        _slit(p, _way(at(38, 25 * s), -.86 + .34 * s), -40, 34, 5, 12, INK, .3, THORN)
        _slit(p, _way(at(-52, -13 * s), -.86 + .42 * s), -30, 26, -3, 9, INK, .3, THORN)
        _slit(p, _way(at(-6, 30 * s), -.86 + .7 * s), -10, 14, 0, 6.5, COL, press=THORN)
    elif f == 2:                                    # and comes in two: the halves start to slip along each other
        _rip(p, _way(at(26, -15), -.86), -128, 146, 25, s, (1, .9, 0), .78, .6)
        _rip(p, _way(at(-26, 15), -.86), 118, -146, 23, s, (1, .7, 0), .7, .6)
    elif f == 3:
        _slit(p, at, -56, 186, 6, 14, INK, .8, y=-19)
        _slit(p, at, -186, 44, -4, 12, COL, .5, y=18)
        for i in range(4):
            x, y = p.rng.uniform(-70, 70), p.rng.uniform(26, 58) * (-1 if i % 2 else 1)
            _slit(p, _way(at(x, y), p.rng.uniform(-1.7, .1)), -9, p.rng.uniform(9, 16), 0, p.rng.uniform(5, 8), INK if i else COL, press=THORN)
    else:
        _slit(p, at, 52, 192, 3, 7, INK, .7, y=-28)
        _slit(p, at, -186, -70, -2, 6, COL, .3, y=27)
        _slit(p, at, -20, 30, 0, 4.5, INK, y=-34)
    return p


# --- strokes along a path ------------------------------------------------------------------------------

def swing(f, v):
    """the razor's way through the air: a long nothing, then a hooked thin blade of ink · it splits along its length · hairs"""
    L, H = 384, 84
    p = Page(L, H, 300 + 40 * v + f)
    m = H / 2
    b = 4 if v else 0
    pr = [(0, 0), (.22, .14), (.45, .42), (.68, .86), (.8, 1), (.9, .7), (.97, .06), (1, 0)]
    if f == 0:
        p.stroke([(3, m + 2), (L * .5, m), (L - 2, m - 4)], 54, INK, press=pr, rough=.04, one=.8)
        p.stroke([(L * .24, m - 3), (L * .6, m - 6), (L * .955, m - 6)], 27, COL, press=pr, rough=.04, one=.8)
        p.stroke([(L * (.46 + b * .01), m + 6), (L * .72, m + 5), (L * .9, m + 2)], 8, WHT, press=NEEDLE)
        for x0, x1, y in ((.02, .4, 13), (.2, .56, 24 - b)):
            p.stroke([(L * x0, m + y), (L * (x0 + x1) / 2, m + y + 1), (L * x1, m + y - 3)], 6, INK, press=NEEDLE)
    elif f == 1:
        p.stroke([(4, m - 6), (L * .5, m - 10), (L - 2, m - 10)], 40, INK, press=pr, rough=.05, one=.8, dry=.2)
        p.stroke([(L * .3, m - 9), (L * .6, m - 13), (L * .95, m - 12)], 15, COL, press=pr, rough=.05, one=.8)
        p.stroke([(L * .12, m + 17), (L * .5, m + 20), (L * .86, m + 15)], 17, INK, press=NEEDLE, rough=.06, dry=.4)
    elif f == 2:
        p.stroke([(L * .34, m - 22), (L * .68, m - 24), (L * .99, m - 18)], 18, INK, press=NEEDLE, dry=.6)
        p.stroke([(L * .22, m + 4 + b), (L * .5, m + 6 + b), (L * .76, m + 4)], 11, COL, press=NEEDLE)
        p.stroke([(L * .16, m + 27), (L * .36, m + 29), (L * .58, m + 26)], 8, INK, press=NEEDLE, dry=.4)
    else:
        p.stroke([(L * .66, m - 27), (L * .84, m - 28), (L * .99, m - 23)], 10, INK, press=NEEDLE, dry=.3)
        p.stroke([(L * .48, m + 1 + b), (L * .6, m + 2 + b), (L * .73, m)], 6.5, COL, press=NEEDLE)
    return p


def issen(f, v):
    """ONE CUT: the line his blade drew · it comes in two · the halves slide off along it · hairs. Also what stays pinned on them."""
    L, H = 400, 72
    p = Page(L, H, 400 + 40 * v + f)
    m = H / 2
    if f == 0:
        # the hand that threw it: it leans in, gathers its weight late and flicks off; all the ink hangs on its one side
        s = -1 if v else 1
        pr = [(0, 0), (.08, .16), (.3, .3), (.52 + .08 * v, .62), (.76, 1), (.88, .74), (.96, .2), (1, 0)]
        q = lambda x0, x1, o: [(L * x0 + 2, m + s * (12 + o)), (L * (x0 + .34 * (x1 - x0)), m + s * (4 + o)), (L * (x0 + .7 * (x1 - x0)), m + s * (-7 + o)), (L * x1 - 2, m + s * (-3 + o))]
        p.stroke(q(0, 1, 0), 45, INK, press=pr, rough=.08, dry=.4)
        p.stroke(q(.22, .97, -4), 25, COL, press=pr, rough=.07, dry=.2)
        p.stroke(q(.56, .93, -6), 11, WHT, press=NEEDLE, rough=.08)
        # what the edge tore off beside it: never along it
        for x0, y0, x1, y1, w in ((.12, 23, .44, 15, 8), (.3, -4, .52, -21, 7), (.02, -2, .16, -9, 5)):
            p.stroke([(L * x0 + 3, m + s * y0), (L * (x0 + x1) / 2, m + s * ((y0 + y1) / 2 + 2)), (L * x1, m + s * y1)], w, INK, press=NEEDLE, rough=.1, dry=.3)
    elif f == 1:
        # two halves, and they are not alike: one runs on ahead and lifts its end, one stays behind and hangs
        s = -1 if v else 1
        up = [(0, 0), (.3, .24), (.62, .7), (.8, 1), (.92, .5), (1, 0)]
        dn = [(0, 0), (.1, .7), (.26, 1), (.5, .6), (.78, .2), (1, 0)]
        q = lambda *k: [(L * x, m + s * y) for x, y in k]
        p.stroke(q((.12, -3), (.4, -9), (.72, -11), (.995, -24)), 25, INK, press=up, rough=.09, dry=.5)
        p.stroke(q((.36, -8), (.66, -12), (.93, -20)), 10, COL, press=up, rough=.08)
        p.stroke(q((.005, 20), (.24, 14), (.5, 9), (.86, 12)), 23, INK, press=dn, rough=.09, dry=.5)
        p.stroke(q((.06, 17), (.26, 12), (.56, 9)), 9, WHT if v else COL, press=dn, rough=.08)
        p.stroke(q((.44, 2), (.52, -2), (.62, 0)), 6, INK, press=NEEDLE, rough=.1)
    elif f == 2:
        s = -1 if v else 1
        q = lambda *k: [(L * x, m + s * y) for x, y in k]
        p.stroke(q((.42, -17), (.68, -21), (.995, -31)), 15, INK, press=[(0, 0), (.4, .4), (.8, 1), (1, 0)], rough=.1, dry=.9)
        p.stroke(q((.005, 29), (.26, 23), (.6, 18)), 14, COL if v else INK, press=[(0, 0), (.2, 1), (.6, .4), (1, 0)], rough=.1, dry=.7)
        p.stroke(q((.44, 4), (.52, -2), (.62, 1)), 6, COL, press=NEEDLE, rough=.1)
    else:
        p.stroke([(L * .66, m - 27), (L * .84, m - 28), (L - 3, m - 25)], 8, INK, press=NEEDLE, dry=.4)
        p.stroke([(4, m + 27), (L * .14, m + 28), (L * .3, m + 26)], 7, COL, press=NEEDLE)
    return p


# --- on a spot -------------------------------------------------------------------------------------------

def pop(f, v):
    """the marks he scratched into someone tear open: three claw cuts side by side, none like the other, and the splinters they throw"""
    p = Page(300, 280, 500 + 40 * v + f, (150, 140))
    c = p.c
    s = -1 if v else 1
    # (how far to the side, half length up, half length down, width, lean)
    C = ((-47, 62, 84, 17, 1.0), (-3, 122, 108, 25, 1.08), (43, 74, 50, 15, 1.2))
    for i, (o, l0, l1, w, a) in enumerate(C):
        a = a if s > 0 else math.pi - a
        q = _way((c[0] + o * s, c[1] + (6, 0, -10)[i]), a)
        if f == 0:
            _rip(p, q, -l0 * .56, l1 * .5, w * 1.1, s, (1, 0, 1.8), .4)
        elif f == 1:
            # a claw: it bites in at the top and is drawn out thin below
            _rip(p, q, -l0, l1, (w + 12) * (1 if i == 1 else .9), s, (1, 1.05, 1.1), (.34, .3, .4)[i], 1.5)
        elif f == 2:
            _slit(p, q, -l0 * 1.08, l1 * .1, 0, w * .8, INK, .4, y=-6)
            _slit(p, q, -l0 * .1, l1 * 1.1, 0, w * .85, COL if i == 1 else INK, .4, y=7)
    if f == 1:
        for a, r0, r1, w in ((-.3, 82, 122, 10), (2.75, 92, 128, 9), (3.3, 86, 110, 6)):
            p.dash(a * s if s > 0 else math.pi - a, r0, r1, w, INK, head=.15, tail=.85)
    if f == 3:
        for a, r0, r1, w, col in ((-1.3, 66, 128, 11, INK), (-.42, 78, 116, 7, COL), (.3, 88, 134, 9, INK), (1.75, 74, 126, 12, INK), (2.5, 92, 118, 6, COL), (3.4, 72, 130, 10, INK)):
            p.stroke([polar(c, a * s, r0), polar(c, a * s + .03, r1)], w, col, press=THORN[::1], rough=.05, dry=.3)
    if f == 4:
        for a, r0, r1, w, col in ((-1.2, 116, 134, 5.5, INK), (.35, 118, 140, 5.5, INK), (2.0, 112, 132, 5, COL), (3.5, 120, 136, 5, INK)):
            p.stroke([polar(c, a * s, r0), polar(c, a * s, r1)], w, col, press=THORN, rough=.05)
    return p


def bloom(f, v):
    """착: every cut he made opens at once. The place is hatched through from all sides, the same hand, the same way, two cuts across, and falls to splinters"""
    p = Page(360, 340, 600 + 40 * v + f)
    c = p.c
    s = -1 if v else 1
    # (angle, how far past the middle on either side, how far beside the middle, width): the short ones first, the long one last
    # Four go one way, beside each other like hatching, two across them: never all through one point (that is a star).
    K = ((-.8, 76, 94, 66, 16), (.5, 96, 70, 38, 17), (-.46, 104, 70, -62, 19), (-.94, 104, 66, -26, 20), (.24, 92, 134, -30, 22), (-.64, 142, 166, 14, 33))
    if f < 2:
        g = .6 if f == 0 else 1.0
        for i, (a, l0, l1, off, w) in enumerate(K):
            if f == 0 and i in (0, 2, 3):
                continue
            q = _way(c, a * s)
            at = lambda x, y=0.0, q=q, off=off * g * s: q(x, y + off)
            lead = (.7, .34, .62, .3, .66, .74)[i]
            if f:
                _rip(p, at, -l0, l1, w * 1.35, s if i % 2 else -s, (1, 1 if i % 2 else 0, 1.1 if i % 2 else 1.7), lead)
            else:
                _rip(p, at, -l0 * g, l1 * g, w, s if i % 2 else -s, (1, 0, 1.6), lead)
    elif f == 2:
        for i, (a, l0, l1, off, w) in enumerate(K):
            q = _way(c, a * s)
            _slit(p, q, 6 + 12 * (i % 3), l1 * 1.06, 3, w * .7, INK, .4, y=off * s - 6)
            _slit(p, q, -l0 * 1.06, 4 - 14 * (i % 2), 3, w * .6, COL if i % 2 else INK, .4, y=off * s + 6)
    elif f == 3:
        for i, (a, r, k, w, t) in enumerate(((-.8, 112, 30, 13, .2), (-.2, 138, 19, 9, .9), (.45, 96, 24, 10, -.4), (1.2, 118, 28, 12, .5), (2.2, 104, 20, 9, -.7), (2.75, 136, 31, 13, .3), (3.6, 100, 18, 8, 1.1), (4.3, 116, 24, 11, -.3))):
            _splint(p, polar(c, a * s, r), a * s + t, k, w, COL if i in (2, 5) else (WHT if i in (0, 3) else INK))
    else:
        for i, (a, r, k, w, t) in enumerate(((-.75, 150, 12, 6, .4), (.95, 126, 14, 6, -.5), (2.7, 154, 13, 6.5, .2), (4.35, 128, 9, 5, .9))):
            _splint(p, polar(c, a * s, r), a * s + t, k, w, COL if i == 2 else INK)
    return p


def _splint(p, c, a, k, w, fill):
    """a piece of what was cut: long, one straight side, one broken one"""
    q = _way(c, a)
    if fill == WHT:
        p.stroke([q(-k - 7), q(0, -w * .12), q(k + 9)], w + 7, INK, press=THORN, rough=.05)
        p.stroke([q(-k + 1), q(0, -w * .12), q(k - 3)], w - 2, WHT, press=THORN, rough=.05)
    else:
        p.stroke([q(-k), q(0, -w * .12), q(k)], w, fill, press=THORN, rough=.06, dry=.25)


def gone(f, v):
    """where he stood a moment ago (his feet are the spot, he left to +x): a wet body-long stroke, and the wind of his going wipes it out"""
    p = Page(250, 190, 700 + 40 * v + f, (120, 158), 50)
    x, y = p.c
    j = 5 if v else 0
    if f == 0:                                      # head, back and the leg he pushed off with, in one go of the brush
        p.stroke([(x + 26, y - 104), (x + 12, y - 84), (x + 2 + j, y - 52), (x - 8, y - 26), (x - 26, y - 1)], 30, INK, press=[(0, .5), (.12, .86), (.26, .52), (.5, .95), (.78, .5), (1, .1)], rough=.07)
        p.blot((x + 25, y - 101), 15, INK, .08)
        p.stroke([(x - 2, y - 40), (x + 13, y - 22), (x + 9, y - 1)], 12, INK, .2, .7)
        for h, l, w in ((-92, 44, 9), (-62, 66, 13), (-34, 50, 10)):
            p.stroke([(x + 6, y + h), (x - l * .6, y + h + 3), (x - l - 14, y + h + 1)], w, INK, .12, .85, dry=.5)
        p.stroke([(x + 6, y - 78), (x + 1, y - 54), (x - 7, y - 30)], 8, COL, .4, .6)
    elif f == 1:
        for i, (h, x0, x1, w) in enumerate(((-105, 38, -30, 15), (-88, 24, -62, 10), (-70, 28, -84, 17), (-50, 18, -52, 12), (-31, 14, -88, 14), (-12, 4, -46, 8))):
            p.stroke([(x + x0 + j, y + h), (x + (x0 + x1) / 2, y + h - 4 + 3 * (i % 3)), (x + x1 - j, y + h + 2)], w, COL if i == 3 else INK, .14, .8, .08, dry=.6, tines=2 if w > 13 else 0)
    elif f == 2:
        for i, (h, x0, x1, w) in enumerate(((-100, 2, -50, 8), (-72, -14, -98, 10), (-48, -6, -56, 6.5), (-28, -30, -102, 8))):
            p.stroke([(x + x0, y + h), (x + (x0 + x1) / 2, y + h - 3), (x + x1, y + h + 1)], w, COL if i == 2 else INK, .2, .75, .1, dry=.6)
    else:
        for h, x0, x1, w in ((-76, -66, -106, 5.5), (-30, -80, -110, 4.5), (-54, -48, -72, 4.5)):
            p.stroke([(x + x0, y + h), (x + x1, y + h - 1)], w, INK, .2, .75, .1)
    return p


def smoke(f, v):
    """연막: ink, not a cloud. it spits out low both ways, stands as a few wet swabs that waver over each other, thins as it climbs"""
    p = Page(362, 246, 800 + f, (181, 143))
    x, y = p.c

    def drift(x0, x1, h, wave, w, tip=0.0, dry=.55, col=INK, ph=0.0):
        """one swab from x0 to x1 that wavers up and down on its way, blunt where it starts; its far end lifts and runs dry"""
        q = []
        for i in range(22):
            u = i / 21.0
            q.append((x + x0 + (x1 - x0) * u, y + h + math.sin(u * 5.2 + ph) * wave - tip * max(0.0, u - .62) ** 2 * 7.0))
        p.stroke(q, w, col, press=[(0, .15), (.05, .7), (.22, 1), (.45, .62), (.66, .9), (1, .04)], rough=.13, dry=dry)
    if f == 0:
        for x0, x1, h0, h1, w in ((-20, -146, 14, -2, 27), (14, 152, 16, 4, 25), (-10, -104, -10, -38, 15), (18, 88, -14, -52, 16)):
            p.stroke([(x + x0, y + h0), (x + (x0 + x1) * .5, y + (h0 + h1) * .5 + 5), (x + x1, y + h1)], w, INK, .1, .85, .08, dry=.5, tines=2)
        drift(-44, 58, 0, 5, 26, 0, .3)
        drift(-22, 34, -14, 3, 7, 0, .2, COL)
    elif f == 1:
        drift(-120, 158, 22, 5, 30, 8, .6, INK, .4)
        drift(96, -160, -4, 7, 27, 16, .6, INK, 1.4)
        drift(-62, 126, -34, 6, 21, 18, .65, INK, 3.0)
        drift(44, -66, -58, 5, 13, 14, .7, INK, .6)
        drift(-46, 62, 6, 4, 8, 4, .3, COL, 2.2)
    elif f == 2:
        drift(-70, 166, 12, 7, 19, 14, .8, INK, 1.0)
        drift(40, -168, -22, 8, 18, 18, .8, INK, 2.0)
        drift(-20, 132, -58, 7, 14, 18, .8, INK, 3.6)
        drift(10, -84, -84, 5, 8, 12, .8, INK, 1.2)
        drift(-10, 74, -14, 5, 5.5, 6, .4, COL, 2.8)
    elif f == 3:
        drift(56, 164, -8, 6, 10, 10, .8, INK, 1.6)
        drift(-72, -166, -44, 6, 11, 12, .8, INK, 2.6)
        drift(34, 118, -86, 5, 8, 10, .8, INK, .4)
    else:
        drift(112, 162, -30, 3, 5, 5, .7, INK, 1.6)
        drift(-118, -160, -66, 3, 5.5, 6, .7, INK, 2.6)
    return p


def pool(f, v):
    """his shadow comes to him over the floor (drawn flat): threads run in · it lies there, torn at the edge · it stirs · it lets go"""
    p = Page(370, 170, 900 + f, (185, 88))
    x, y = p.c
    # (its two ends and how far it bows, width): long wet strokes laid across each other, not spots
    S = (((-168, 4), (92, 14), -16, 30), ((-96, -24), (164, -6), 12, 28), ((-70, 26), (112, 24), 10, 24), ((-120, -10), (58, -30), -8, 20))
    if f in (1, 2):
        # four swabs of a wet brush under each other, this way and that way: each starts blunt and runs dry
        g = 1 if f == 1 else -1
        for x0, x1, dy, bow, w, dry in ((-104, 78, -31, -6, 19, .7), (128, -172, -10, 5, 33, .55), (-126, 168, 14, 7, 30, .6), (88, -70, 35, 4, 13, .8)):
            x0, x1 = (x0, x1) if g > 0 else (x0 * .93 + 9, x1 * .95 - 7)
            m = (x0 + x1) / 2
            p.stroke([(x + x0, y + dy), (x + m, y + dy + bow * g), (x + x1, y + dy + bow * .4 * g)], w, INK, press=[(0, .2), (.05, .75), (.3, 1), (.62, .8), (1, .12)], rough=.1, dry=dry)
        p.stroke([(x - 64, y - 20), (x - 8, y - 25), (x + 40, y - 21)], 5.5, COL, press=NEEDLE)
    elif f == 0:
        for (x0, y0), (x1, y1), b, w in (S[0], S[1]):
            p.stroke([(x + x0, y + y0), (x + (x0 + x1) / 2, y + b), (x + x1 * .7, y + y1 * .7)], w * .7, INK, press=NEEDLE, dry=.3)
        for x0, y0, x1, y1, w in ((-150, -26, -84, -20, 8), (92, 26, 158, 18, 9), (20, -34, 74, -28, 7)):
            p.stroke([(x + x0, y + y0), (x + x1, y + y1)], w, INK, press=NEEDLE)
    else:
        for x0, y0, x1, y1, w, col in ((-176, 2, -96, 8, 11, INK), (88, -8, 170, -4, 10, INK), (-60, 30, 14, 34, 8, INK), (-22, -34, 40, -38, 6, COL)):
            p.stroke([(x + x0, y + y0), (x + x1, y + y1)], w, col, press=NEEDLE, dry=.4)
    return p


def glint(f, v):
    """light runs along the edge: a needle of it, never a star"""
    p = Page(170, 120, 1000 + f, None, 60)
    at = _way(p.c, -.5)
    if f == 0:
        _slit(p, at, -34, 40, 0, 17)
        _slit(p, at, -24, 28, 0, 8, WHT)
    elif f == 1:
        _slit(p, at, -58, 74, 0, 19)
        _slit(p, at, -10, 46, 0, 6.5, INK, y=-19)
        _slit(p, at, -50, -16, 0, 5, INK, y=15)
        _slit(p, at, -44, 58, 0, 10.5, COL)
        _slit(p, at, -20, 34, 0, 5.5, WHT)
    else:
        _slit(p, at, 14, 78, 0, 6.5, INK, y=-7)
        _slit(p, at, -62, -14, 0, 5.5, COL, y=6)
    return p


# --- on the floor, past him -----------------------------------------------------------------------------------

def start(f, v):
    """he is off to +x: the floor is scratched flat behind him · needles · last ones"""
    p = Page(230, 110, 2200 + 100 * v + f, (190, 78), 50)
    x, y = p.c
    S = (((-2, -132, 4, 17), (-20, -92, -9, 9), (6, -60, 13, 7)), ((-40, -158, 0, 10), (-62, -128, -14, 6.5), (-22, -84, 12, 5)), ((-108, -170, -5, 6), (-86, -120, -19, 4.5)))[f]
    for i, (x0, x1, h, w) in enumerate(S):
        x0 += 6 * v * (i - 1)
        p.stroke([(x + x0, y + h), (x + (x0 + x1) / 2, y + h - 3), (x + x1, y + h - (6, 12, 2)[i])], w, INK if not (f == 1 and i == 1) else COL, .1, .85, .08, dry=.5)
    if f == 0:
        p.dash(math.pi + .7, 8, 48, 10, INK, tail=.9)
    return p


def stop(f, v):
    """a long slide on one foot and one hand to +x: two scratches side by side · they go on without him · specks"""
    p = Page(300, 134, 2400 + 100 * v + f, (186, 88), 50)
    x, y = p.c
    if f == 0:
        p.stroke([(x - 158, y - 1), (x - 60, y + 3), (x + 14, y)], 13, INK, .75, .14, .07, dry=.1)
        p.stroke([(x - 96, y + 15), (x - 10, y + 17), (x + 46, y + 12)], 9, INK, .75, .16, .07)
        for a, r0, r1, w in ((-.16, 42, 92, 10), (-.5, 34, 70, 8), (-.95, 28, 46, 6)):
            p.dash(a, r0, r1, w, INK, tail=.85)
    elif f == 1:
        p.stroke([(x - 104, y), (x - 40, y + 3), (x + 10, y + 1)], 7, INK, .7, .2, .1, dry=.6)
        p.stroke([(x - 40, y + 15), (x + 40, y + 16)], 5.5, COL, .7, .2, .1)
        for a, r0, r1, w in ((-.2, 74, 100, 7), (-.62, 66, 86, 6)):
            p.dash(a, r0, r1, w, INK, tail=.85)
    else:
        p.stroke([(x - 34, y + 2), (x + 12, y + 2)], 4.5, INK, .6, .3)
        p.dash(-.34, 88, 102, 5, INK)
    return p


def miss(f, v):
    """it cut only air: one hair line past him that comes in two"""
    p = Page(330, 190, 2600 + 100 * v + f, None, 80)
    x, y = p.c
    s = -1 if v else 1
    at = _way((x, y), -.12 * s)
    if f == 0:
        _slit(p, at, -138, 142, 8 * s, 19, y=-44 * s)
        _slit(p, at, -100, 108, 8 * s, 7, WHT, y=-44 * s)
    elif f == 1:
        _slit(p, at, -60, 144, 6 * s, 10, INK, .5, y=-54 * s)
        _slit(p, at, -142, 40, 6 * s, 9, COL, .3, y=-35 * s)
    else:
        _slit(p, at, 50, 144, 2, 6, INK, y=-60 * s)
        _slit(p, at, -140, -64, 2, 5, COL, y=-28 * s)
    return p


class Kept:
    """A page kept smaller than it is drawn (it is shown at half its size or less: more would be wasted room in the book)."""
    def __init__(s, p, k):
        s.p, s.k, s.w, s.h, s.r, s.c = p, k, p.w * k, p.h * k, p.r * k, (p.c[0] * k, p.c[1] * k)

    def done(s, k=1.0):
        return s.p.done(k * s.k)


def kept(fn, k):
    return lambda f, v: Kept(fn(f, v), k)



# --- what he throws ----------------------------------------------------------------------------------------------------------------
from toys_cards import sm, at


def throwstar(f, v):
    """The throwing star, 1 = from its middle to a point: four hooked blades round a hole, ink all round."""
    p = Page(104, 104, 700, None, 36)
    def way(g):
        o = []
        for i in range(4):
            for a, u, w in ((0, 1, 1.6), (.2, .66, 1.1), (.62, .42, 1), (1.12, .44, 1), (1.42, .68, 1.1)):
                q = TAU * i / 4 + a
                o.append((math.cos(q) * (36 * u + g * w), math.sin(q) * (36 * u + g * w)))
        return sm(at(p, o), 7, (0, 5, 10, 15))
    p.poly(way(5.4), INK)
    p.poly(way(0), COL)
    for i in range(4):                                  # the light on its edges
        a = TAU * i / 4
        p.stroke([(p.c[0] + math.cos(a + .1) * 27, p.c[1] + math.sin(a + .1) * 27), (p.c[0] + math.cos(a + .5) * 16, p.c[1] + math.sin(a + .5) * 16)], 4, WHT, .3, .5, n=14)
    p.blot(p.c, 8.4, INK, .05)
    p.blot(p.c, 5, WHT, .06)
    return p


BOOK = {
    "hit": (kept(hit, 0.6), 5, 2, False),
    "swing": (kept(swing, 0.78), 4, 2, True),
    "issen": (kept(issen, 0.78), 4, 2, True),
    "pop": (kept(pop, 0.64), 5, 2, False),
    "bloom": (kept(bloom, 0.55), 5, 2, False),
    "gone": (gone, 4, 2, False),
    "smoke": (kept(smoke, 0.68), 5, 1, False),
    "pool": (kept(pool, 0.75), 4, 1, False),
    "glint": (glint, 3, 1, False),
    "start": (start, 3, 2, False),
    "stop": (kept(stop, .85), 3, 2, False),
    "miss": (kept(miss, .8), 3, 2, False),
    "throwstar": (throwstar, 1, 1, False),
}
