"""Pictures of the ordinary cards, second part: the two leeches with a condition, and the cards that name WHICH enemy (near, far, fresh,
hurt, bunched, last, winding up, alone, shooting, at the wall, marked) or HOW he stands when he hits. Every one is a small scene."""
from cardbase import *
from toys_cards import union

_F = [(0, .92), (.6, 1), (1, .92)]                     # the pressure of a finger, an arm, a nub


# --- helpers --------------------------------------------------------------------------------------------------

def _fig(p, k, face=None, look=1, turn=0.0, lw=LW, **q):
    """The stick man, every joint given in page points (head, neck, hip, el1, ha1, ...). look = 1 / -1 / 0: where he faces."""
    man(p, 0, 0, k, pose={n: (x / k, y / k) for n, (x, y) in q.items()}, lw=lw)
    if face:
        _face(p, q["head"], k, face, look, turn)


def _face(p, h, k, kind, look=1, turn=0.0):
    """His two eyes: eyes | calm | tired | angry | happy. look: they sit on the side he faces."""
    T = lambda pts: at(p, [(a, b) for a, b in pts], h[0], h[1], turn, k)
    for i, ex in enumerate((-6 + 5.5 * look, 6 + 5.5 * look)):
        if kind == "eyes":
            p.blot(T([(ex, -1)])[0], 3.4 * k, INK, .1)
        elif kind == "calm":
            p.stroke(T([(ex - 5, -2), (ex, 2), (ex + 5, -2)]), 4.6 * k ** .5, INK, .3, .3, n=16)
        elif kind == "happy":
            p.stroke(T([(ex - 4.5, 1), (ex, -4), (ex + 4.5, 1)]), 4.6 * k ** .5, INK, .3, .3, n=16)
        elif kind == "tired":
            p.stroke(T([(ex - 5, -1), (ex + 5, 1)]), 4.8 * k ** .5, INK, .3, .3, n=16)
        elif kind == "angry":
            s = 1 if i == 0 else -1
            p.stroke(T([(ex - 5 * s, -9), (ex + 4 * s, -4)]), 4.6 * k ** .5, INK, .3, .3, n=16)
            p.blot(T([(ex, 1)])[0], 3.0 * k, INK, .1)


def _eyes(p, a, b, kind="open", k=1.0, look=(0, 0)):
    """The two eyes of a slime at the page points a and b. look = where the pupils of wide eyes go (-1..1)."""
    for i, q in enumerate((a, b)):
        q = at(p, [q])[0]
        if kind == "open":
            p.blot(q, 5.6 * k, INK, .1)
        elif kind == "wide":
            p.blot(q, 11 * k, INK, .07)
            p.blot(q, 7.0 * k, WHT, .07)
            p.blot((q[0] + look[0] * 3.4 * k, q[1] + look[1] * 3.4 * k), 3.5 * k, INK, .08)
        elif kind == "squeeze":                            # > <
            s = 1 if i == 0 else -1
            p.stroke([(q[0] - 6 * k * s, q[1] - 6 * k), (q[0] + 5 * k * s, q[1]), (q[0] - 6 * k * s, q[1] + 6 * k)], 5.4 * k ** .5, INK, .2, .25, n=26)
        elif kind == "out":
            for s in (1, -1):
                p.stroke([(q[0] - 6 * k, q[1] - 6 * k * s), (q[0] + 6 * k, q[1] + 6 * k * s)], 5.2 * k ** .5, INK, .2, .3, n=16)
        elif kind == "shut":
            p.stroke([(q[0] - 7 * k, q[1] - 1), (q[0], q[1] + 4 * k), (q[0] + 7 * k, q[1] - 1)], 5 * k ** .5, INK, .3, .3, n=20)
        elif kind == "sad":                                # an open eye under a brow that hangs outward
            s = 1 if i == 0 else -1
            p.blot(q, 5.4 * k, INK, .1)
            p.stroke([(q[0] - 8 * k * s, q[1] - 8 * k), (q[0] + 5 * k * s, q[1] - 14 * k)], 5 * k ** .5, INK, .3, .3, n=16)
        elif kind == "angry":
            s = 1 if i == 0 else -1
            p.blot(q, 5.4 * k, INK, .1)
            p.stroke([(q[0] - 9 * k * s, q[1] - 15 * k), (q[0] + 7 * k * s, q[1] - 8 * k)], 5.6 * k ** .5, INK, .25, .25, n=16)


def _blob(p, o, x=0, y=0, k=1.0, deg=0.0, sharp=(), fill=WHT, lw=LW, kx=1.0):
    p.shape(sm(at(p, o, x, y, deg, k, kx), 10, sharp), fill, lw)


def _ink(p, pts, w=6.0, head=.3, tail=.5, col=INK):
    p.stroke(at(p, pts), w, col, head, tail, .05, n=40)


def _hit(p, x, y, rays, w=8.0):
    """Two to four short uneven strokes thrown out from (x, y): rays = [(angle in degrees, from, to), ...]"""
    c = at(p, [(x, y)])[0]
    for a, r0, r1 in rays:
        p.dash(math.radians(a), r0, r1, w, INK, c, .35, .5)


def _hammer(p, x, y, deg, ln=44, k=1.0, fill=COL, lw=LW):
    """A mallet held at (x, y), its handle running along deg for ln px."""
    p.stroke(at(p, [(-8, 1), (ln * .5, -1), (ln, 0)], x, y, deg), 9.5 * k ** .5 * lw / LW, INK, .06, .06, .04)
    o = [(-15, -27), (13, -29), (16, 25), (-13, 28)]
    p.poly_ink(sm(at(p, [(a * k + ln, b * k) for a, b in o], x, y, deg), 6, (0, 1, 2, 3)), fill, lw * .9)


def _fist(p, x, y, k=1.0, deg=0.0, sleeve=COL, lw=LW, mirror=False):
    """The fist of cardbase with a shorter cuff, so that it can be big on this page. Knuckles 36 k before (x, y), cuff 50 k behind."""
    m = -1 if mirror else 1
    T = lambda q: at(p, [(a, b * m) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-50, -25), (-30, -25), (-30, 25), (-49, 27)]), 6, (0, 1, 2, 3)), sleeve, lw)
    p.shape(sm(T([(-34, -21), (-14, -31), (12, -34), (28, -31), (34, -20), (36, 0), (33, 22), (20, 31), (-8, 30), (-34, 22)]), 10), WHT, lw)
    for yy in (-13, 3, 18):
        p.stroke(T([(33, yy - 3), (20, yy), (11, yy + 1)]), 6.5 * k ** .5, INK, .2, .5, n=26)
    p.stroke(T([(-20, -8), (-2, -6), (10, 2), (8, 14), (-4, 17), (-16, 13)]), 6.5 * k ** .5, INK, .3, .3, n=40)


def _sweat(p, x, y, deg, r, lw=5.5):
    """A fat drop thrown off along deg: still a drop when the colour of the card is black."""
    o = [(-2.1, 0), (-1.0, -.6), (0, -1), (.8, -.66), (1.05, .05), (.75, .7), (-.05, 1), (-1.0, .56)]
    p.shape(sm(at(p, o, x, y, deg, r), 8, (0,)), COL, lw)
    p.stroke(at(p, [(-.5, -.35), (.2, -.5)], x, y, deg, r), 4.6, WHT, .3, .3, n=14)


def _within(p, poly, draw):
    """Whatever draw() draws, only inside the outline poly: things that are wrapped round a body end at its edge."""
    keep, d = p.im, p.d
    p.im = keep.copy()
    p.d = ImageDraw.Draw(p.im)
    draw()
    m = Image.new("L", keep.size, 0)
    ImageDraw.Draw(m).polygon([(float(x) * SS, float(y) * SS) for x, y in poly], fill=255)
    keep.paste(p.im, (0, 0), m)
    p.im, p.d = keep, d


def _page(seed):
    """A sheet with room to spare: _fit() brings what is on it into the page of a card."""
    return Page(300, 300, seed, (150, 150), 100)


def _fit(fn):
    """The drawing in the middle of a page of 230 x 230, made a little smaller where it would come nearer than 7 px to the edge."""
    def draw(f, v):
        p = fn(f, v)
        x0, y0, x1, y1 = p.im.convert("RGB").getbbox()
        k = min(1.0, (SIZE - 14.0) * SS / max(x1 - x0, y1 - y0))
        a, b = (x0 + x1) / 2 - MID * SS / k, (y0 + y1) / 2 - MID * SS / k
        p.im = p.im.transform((SIZE * SS, SIZE * SS), Image.AFFINE, (1 / k, 0, a, 0, 1 / k, b), Image.BILINEAR)
        p.d, p.w, p.h, p.c = ImageDraw.Draw(p.im), SIZE, SIZE, (MID, MID)
        return p
    return draw


def _arm(p, pts, w=17):
    """A stub of an arm that grows out of a white body: the first point lies inside the body, no line closes it there."""
    union(p, [(pts, w, _F)], WHT, 6.5)
    q = at(p, pts[:1])[0]
    p.blot((q[0] - 1, q[1] + 1), w / 2 + 9.5, WHT, .03)


# --- the pictures ----------------------------------------------------------------------------------------------

def leech_low(f, v):
    """he is done: slumped against the slime he sits there, and sucks at it through an endless straw"""
    p = _page(201)
    flat = [(0, 1), (1, 1)]
    _blob(p, [(-46, 0), (-46, -22), (-30, -44), (-37, -72), (-20, -97), (6, -101), (30, -84), (35, -60), (25, -44), (43, -22), (46, 0), (18, 6), (-18, 6)], 70, 98, 1.0, 0, (0, 10))
    _eyes(p, (60, 33), (87, 33), "wide", 1.12, (-.5, -.9))
    # the straw: from his mouth, once round itself, over the top and down into the slime
    p.stroke(at(p, [(-26, 41), (-58, 36), (-76, 10), (-70, -20), (-46, -40), (-20, -34), (-14, -14), (-30, -1), (-46, -3)]), 11, COL, line=INK, lw=6, press=flat, rough=.02, n=130)
    p.stroke(at(p, [(-34, -1), (-64, -8), (-91, -30), (-97, -60), (-70, -88), (-14, -97), (42, -88), (67, -56), (71, 12)]), 11, COL, line=INK, lw=6, press=flat, rough=.02, n=140)
    p.stroke(at(p, [(-29, -1), (-44, -3)]), 11, COL, press=flat, rough=.0)
    p.stroke(at(p, [(-46, -92), (-14, -97), (20, -94)]), 4.6, WHT, .3, .4)
    _ink(p, [(60, 12), (71, 16), (82, 12)], 6.5, .2, .2)
    _fig(p, 1.32, None, head=(-2, 32), neck=(10, 60), hip=(-28, 93), el1=(12, 82), ha1=(0, 100), el2=(-12, 78), ha2=(-30, 88),
         kn1=(-60, 68), ft1=(-88, 96), kn2=(-66, 94), ft2=(-108, 92))
    p.stroke(at(p, [(-108, 93), (-110, 80)]), 9, INK, .1, .2, n=16)
    for x, y in ((-17, 21), (2, 24)):                       # heavy lids
        _ink(p, [(x - 6.5, y - 1), (x + 5.5, y + 2)], 6, .25, .25)
    p.blot(at(p, [(-22, 41)])[0], 10.5, INK, .05, 1.15)          # the mouth that closes round it
    p.stroke(at(p, [(-25, 41), (-42, 40)]), 11, COL, press=flat, rough=.0, n=20)
    return p


def _mosquito(p, x, y, k=1.0):
    """Head down, tail up, its snout stuck in at (x, y), its belly full, the wings laid back."""
    T = lambda q: at(p, q, x, y, 0, k)
    for o in ([(36, -32), (40, -54), (54, -74), (67, -77), (69, -63), (54, -38)], [(46, -32), (62, -50), (84, -61), (97, -57), (92, -45), (68, -33)]):
        p.shape(sm(T(o), 8), WHT, 5.5)
    p.stroke(T([(48, -44), (60, -66)]), 4.6, INK, .3, .5, n=20)
    for a in ([(34, -20), (22, -12), (28, 8)], [(44, -18), (54, -2), (48, 11)], [(54, -20), (78, -4), (74, 10)]):
        p.stroke(T(a), 5.4, INK, .1, .1, n=30)
    p.shape(sm(T([(46, -32), (62, -38), (86, -37), (104, -27), (102, -13), (80, -8), (54, -13)]), 8), COL, 5.5)
    p.stroke(T([(66, -29), (82, -29)]), 5, WHT, .3, .4, n=16)
    p.blot(T([(40, -24)])[0], 12 * k, INK)
    p.blot(T([(24, -18)])[0], 9 * k, INK)
    p.stroke(T([(22, -16), (-6, 8)]), 6, INK, .1, .1, n=20)


def leech_big(f, v):
    """a mosquito on the nose of the boss, and the boss squints at it"""
    p = _page(202)
    _blob(p, [(-98, 97), (-100, 40), (-88, -20), (-52, -56), (0, -63), (52, -54), (88, -20), (100, 42), (99, 97), (40, 102), (-40, 101)], sharp=(0, 8))
    p.poly_ink(at(p, [(-32, 6), (-40, -30), (-18, -12), (-6, -40), (12, -13), (33, -31), (31, 5), (0, 11)], 22, -61, 9), WHT, 6)
    for x, y, s in ((-46, -6, 1), (48, -11, -1)):              # both pupils go to the nose
        q = at(p, [(x, y)])[0]
        p.blot(q, 25, INK, .05)
        p.blot(q, 17.5, WHT, .05)
        p.blot((q[0] + 7 * s, q[1] + 8), 8.5, INK, .08)
    _ink(p, [(-76, -30), (-56, -38), (-30, -28)], 9, .2, .3)
    _ink(p, [(78, -39), (58, -43), (32, -33)], 9, .2, .3)
    _mosquito(p, -64, 82, 1.14)
    return p


def near(f, v):
    """forehead against forehead"""
    p = _page(203)
    _blob(p, [(24, 98), (6, 66), (-1, 38), (2, 14), (3, -10), (-1, -34), (14, -56), (40, -60), (66, -45), (90, -8), (104, 42), (112, 97), (84, 103), (50, 102)], sharp=(0, 11))
    _ink(p, [(93, 44), (84, 14), (68, -16)], 7, .4, .5)
    _eyes(p, (20, -8), (46, -13), "angry", 1.4)
    _ink(p, [(22, 26), (34, 18), (50, 22)], 7, .2, .2)
    _fig(p, 1.4, "angry", 1, 4, head=(-32, -14), neck=(-56, 6), hip=(-86, 46), el1=(-82, -10), ha1=(-106, -36), el2=(-88, 10), ha2=(-114, 0),
         kn1=(-48, 62), ft1=(-66, 97), kn2=(-102, 72), ft2=(-114, 98))
    _sweat(p, -66, -74, 218, 15)
    return p


def far(f, v):
    """hidden behind a stump, he pokes a slime at the other end of the page with a pole that bends under its own length"""
    p = _page(204)
    _blob(p, [(-38, 0), (-37, -22), (-31, -48), (-15, -57), (0, -44), (13, -54), (28, -46), (36, -22), (39, 0), (14, 5), (-13, 4)], 72, 98, 1.0, 0, (0, 8))
    _eyes(p, (60, 72), (83, 72), "wide", 1.0, (0, -1))
    _fig(p, 1.32, "eyes", 1, head=(-68, -40), neck=(-74, -8), hip=(-80, 46), el1=(-44, 20), ha1=(-22, -10), el2=(-78, 26), ha2=(-54, 14),
         kn1=(-74, 60), ft1=(-72, 84), kn2=(-84, 60), ft2=(-82, 84))
    # the bamboo, joint after joint
    c = curve(at(p, [(-78, 28), (-32, -2), (6, -32), (42, -46), (70, -34), (80, 0), (71, 50)]), 131)
    p.stroke(c[::4], 20, INK, press=[(0, 1), (1, .84)], rough=.03, n=130)
    for i in range(0, 130, 26):
        p.blot(c[i], 12.5 - i * .015, INK, .08)
        p.stroke(c[i + 3:i + 24:4], 10.5 - i * .02, COL, press=[(0, .9), (.2, 1), (.8, 1), (1, .9)], rough=.03, n=30)
    for q in ((-55, 14), (-23, -9)):
        p.blot(at(p, [q])[0], 11, INK, .06)
    # the stump
    _blob(p, [(-34, -26), (-31, 2), (-42, 26), (-12, 24), (2, 33), (16, 23), (44, 27), (32, 2), (35, -26)], -68, 72, 1.0, 0, (0, 2, 6, 8))
    _blob(p, [(-36, -26), (-24, -37), (4, -40), (30, -35), (37, -25), (24, -16), (-4, -14), (-28, -17)], -68, 72)
    _ink(p, [(-80, 46), (-66, 42), (-54, 46), (-64, 50)], 5, .3, .4)
    _ink(p, [(-78, 68), (-79, 84)], 6, .3, .5)
    return p


def run(f, v):
    """he does not even stop: in running past he knocks a slime on the head, and it spins"""
    p = _page(205)
    _blob(p, [(-38, 0), (-37, -24), (-34, -50), (-18, -62), (0, -52), (18, -64), (31, -50), (38, -24), (40, 0), (16, 5), (-14, 4)], -56, 96, 1.2, -13, (0, 8))
    _eyes(p, (-70, 62), (-42, 56), "out", 1.4)
    _fig(p, 1.32, "eyes", 1, 6, head=(64, -66), neck=(47, -40), hip=(26, 10), el1=(18, -50), ha1=(-10, -34), el2=(76, -14), ha2=(98, -34),
         kn1=(70, 18), ft1=(94, 58), kn2=(24, 48), ft2=(-16, 34))
    union(p, [([(6, -48), (-32, -14), (-68, 20)], 13, [(0, .7), (1, 1.2)])], COL, 6)
    p.blot(at(p, [(-8, -35)])[0], 11, INK, .06)
    _hit(p, -74, 22, ((-168, 20, 40), (-132, 22, 48), (-98, 20, 40)), 9)
    rush(p, [(12, 94), (44, 90), (92, 92)], 10)
    rush(p, [(-80, -66), (-46, -70), (-4, -68)], 10)
    return p


def still(f, v):
    """on a stool, and the hammer never stops"""
    p = _page(206)
    S = (-48, 2)
    for a, k in ((-68, 5.0), (-30, 5.4)):
        u = (math.cos(math.radians(a)), math.sin(math.radians(a)))
        h = (S[0] + 46 * u[0], S[1] + 46 * u[1])
        _ink(p, [S, h], 6.5, .1, .1)
        _hammer(p, h[0], h[1], a, 44, .82, WHT, k)
    _blob(p, [(-48, 0), (-48, -22), (-36, -46), (-12, -34), (12, -33), (33, -46), (48, -24), (50, 0), (18, 6), (-18, 5)], 56, 98, 1.0)
    _eyes(p, (46, 82), (70, 82), "out", 1.2)
    p.poly_ink(at(p, [(-98, 52), (-46, 50), (-45, 60), (-98, 62)]), WHT, 5.5)
    for a, b in ((-90, -101), (-54, -48)):
        _ink(p, [(a, 64), (b, 99)], 9, .1, .1)
    _fig(p, 1.2, "calm", 1, head=(-64, -34), neck=(-62, -4), hip=(-70, 44), el1=(-30, 12), ha1=(-4, 6), el2=(-80, 20), ha2=(-56, 32),
         kn1=(-22, 42), ft1=(-14, 96), kn2=(-34, 52), ft2=(-32, 99))
    _hammer(p, -4, 6, 10, 56, 1.0)
    return p


def stand(f, v):
    """he sits with his eyes shut; a slime pushes with all it has and only slides"""
    p = _page(207)
    _blob(p, [(-61, -2), (-54, -13), (-18, -17), (22, -16), (54, -13), (61, -2), (50, 8), (0, 10), (-50, 8)], -42, 95, 1.0, 0, (), COL)
    _blob(p, [(50, 97), (32, 68), (13, 34), (5, 4), (4, -20), (20, -38), (46, -40), (72, -22), (94, 14), (108, 54), (115, 97), (84, 102)], sharp=(0, 10))
    _ink(p, [(98, 58), (87, 26), (68, -4)], 7, .4, .5)
    _eyes(p, (25, -4), (50, -4), "squeeze", 1.45)
    _ink(p, [(29, 22), (40, 16), (53, 22)], 6.5, .2, .2)
    _fig(p, 1.32, "calm", 0, head=(-42, -50), neck=(-42, -18), hip=(-42, 44), el1=(-12, 8), ha1=(2, 40), el2=(-76, 10), ha2=(-88, 40),
         kn1=(12, 50), ft1=(-60, 68), kn2=(-92, 50), ft2=(-24, 68))
    _sweat(p, 62, -78, 295, 13)
    _sweat(p, 98, -44, 335, 10)
    return p


def opener(f, v):
    """a fresh slime like a steamed bun, the first bite is out of it, he chews"""
    p = _page(208)
    _fig(p, 1.3, None, -1, head=(80, -52), neck=(86, -22), hip=(92, 38), el1=(108, 10), ha1=(102, 40), el2=(74, 8), ha2=(54, 28),
         kn1=(106, 66), ft1=(102, 98), kn2=(88, 68), ft2=(84, 98))
    a, b = at(p, [(80, -52), (62, -43)])                     # his head and the full cheek are one line
    for q, r in ((a, 31), (b, 21)):
        p.blot((q[0] + 1.5, q[1] + 2), r, INK, .03)
    for q, r in ((a, 24), (b, 14)):
        p.blot(q, r, WHT, .03)
    p.stroke(at(p, [(66, -54), (74, -46), (70, -34)]), 5, INK, .3, .5, n=24)
    for x in (68, 88):
        _ink(p, [(x - 5.5, -60), (x, -66), (x + 5.5, -60)], 5.4, .3, .3)
    # the bun: everything smooth but the bite, which is three round marks of teeth; inside it is the colour
    c, R = (50, -32), 58
    cut = []
    for a, b in ((190, 154), (154, 116), (116, 78)):
        A, B = (np.array(polar(c, math.radians(q), R)) for q in (a, b))
        M = np.array(polar(c, math.radians((a + b) / 2), R + 13))
        t = np.linspace(0, 1, 14)[:, None]
        cut.append((1 - t) ** 2 * A + 2 * t * (1 - t) * (2 * M - (A + B) / 2) + t ** 2 * B)
    cut = np.vstack(cut)
    rest = curve([tuple(cut[-1]), (66, 60), (64, 95)], 20), curve([(64, 95), (10, 101), (-54, 101), (-101, 93)], 30), curve([(-101, 93), (-104, 50), (-94, 2), (-68, -34), (-36, -48), tuple(cut[0])], 50)
    p.shape(at(p, np.vstack([cut, *rest])), WHT, LW)
    back = [polar(c, math.radians(a), r) for a, r in ((80, 66), (92, 86), (112, 98), (134, 102), (156, 98), (176, 84), (188, 64))]
    p.shape(at(p, np.vstack([cut, curve(back, 40)])), COL, 5.5)
    _eyes(p, (-78, 38), (-50, 52), "wide", 1.4, (1, -.6))
    for x, y, r in ((14, -66, 5), (28, -18, 4.5), (40, 0, 5)):
        p.blot(at(p, [(x, y)])[0], r, INK, .2)
    p.stroke(at(p, [(-72, -54), (-62, -68), (-74, -84), (-64, -102)]), 7.5, INK, .3, .5)
    p.stroke(at(p, [(-42, -64), (-32, -78), (-42, -90), (-34, -103)]), 7.5, INK, .3, .5)
    return p


def weak(f, v):
    """a slime with a bandaged head on a crutch, and the fist is already there"""
    p = _page(209)
    # the crutch under its arm
    _ink(p, [(80, 40), (92, 100)], 11.5, .08, .08)
    _ink(p, [(54, 48), (106, 34)], 15, .12, .12)
    o = sm(at(p, [(-48, 3), (-47, -26), (-34, -64), (-13, -88), (12, -89), (34, -68), (46, -30), (50, 0), (18, 6), (-18, 6)], 4, 96, 9, 1.12), 10, (0, 7))
    p.shape(o, WHT, LW)
    def wrap():
        for a in ([(-60, 46), (0, 34), (80, 4)], [(-36, 0), (14, 24), (80, 68)]):
            p.stroke(at(p, a), 23, WHT, line=INK, lw=5.5, press=[(0, 1), (1, 1)], rough=.02)
    _within(p, o, wrap)
    _eyes(p, (-4, 66), (27, 73), "open", 1.5)
    _ink(p, [(-3, 90), (9, 84), (21, 92)], 6.5, .2, .2)
    # the loose end of it
    p.shape(sm(at(p, [(-36, 32), (-54, 24), (-73, 28), (-64, 38), (-72, 50), (-52, 47), (-38, 49)]), 6, (0, 2, 3, 4, 6)), WHT, 5.5)
    _fist(p, -34, -54, 1.28, 58)
    return p


def bunch(f, v):
    """a frying pan comes down on three that stand too close together"""
    p = _page(210)
    T = lambda q: at(p, q, -26, 32, -13)
    _blob(p, [(-38, 0), (-42, -18), (-36, -40), (-12, -47), (14, -50), (32, -44), (40, -22), (39, 0), (14, 5), (-14, 4)], -62, 98)
    _blob(p, [(-37, 0), (-38, -24), (-32, -66), (-14, -78), (10, -80), (31, -66), (38, -28), (38, 0), (14, 5), (-14, 4)], 66, 98)
    _blob(p, [(-38, 0), (-41, -24), (-35, -54), (-14, -62), (14, -66), (34, -58), (41, -24), (39, 0), (14, 5), (-14, 4)], 2, 99)
    _eyes(p, (-72, 76), (-52, 76), "squeeze", .95)
    _eyes(p, (-8, 68), (16, 68), "wide", 1.05, (0, -1))
    _eyes(p, (58, 56), (80, 56), "out", 1.0)
    # the pan
    p.stroke(T([(66, -40), (96, -52), (134, -58)]), 17, INK, press=[(0, .7), (.5, .9), (1, 1.1)])
    p.shape(sm(T([(-76, -42), (-70, -12), (-56, 0), (0, 5), (56, 0), (70, -12), (76, -42), (40, -52), (-40, -52)]), 10, (0, 6)), COL)
    p.shape(sm(T([(-76, -42), (-54, -54), (0, -60), (54, -54), (76, -42), (54, -31), (0, -26), (-54, -31)]), 10), WHT)
    p.stroke(T([(-58, -14), (-40, -8), (-14, -5)]), 6.5, WHT, .3, .5)
    for a in ([(-84, -44), (-88, -76)], [(-52, -60), (-54, -100)], [(-16, -66), (-16, -92)]):
        _ink(p, a, 9, .6, .25)
    return p


def last(f, v):
    """the last one on the plate, and the fork"""
    p = _page(211)
    _blob(p, [(-104, -3), (-82, -22), (0, -31), (82, -22), (104, -3), (88, 14), (44, 25), (0, 28), (-44, 25), (-88, 14)], 0, 76)
    p.stroke(at(p, [(-54, 58), (-76, 70), (-62, 83), (-10, 89), (46, 86), (76, 73), (56, 59)]), 6, INK, .2, .3, n=80)
    foe(p, -12, 78, 1.0, WHT, "none", -3)
    _eyes(p, (-14, 42), (8, 41), "wide", 1.05, (.4, -.9))
    T = lambda *q: [(x - p.c[0], y - p.c[1]) for x, y in at(p, q, 6, -16, 25)]
    F, E = [(0, .7), (.3, 1), (1, 1)], [(0, 1), (1, 1)]
    union(p, [(T((x, 2 - abs(x) * .12), (x * 1.06, -20), (x * .96, -46)), 11, F) for x in (-29, 0, 29)]
          + [(T((-26, -48), (0, -55), (26, -48)), 13, E), (T((-10, -58), (10, -58)), 18, E), (T((0, -60), (1, -80), (0, -104)), 12, [(0, 1.2), (.4, .8), (1, 1.3)])], COL, 5.5)
    for x, y, r in ((-64, 71, 5), (58, 71, 5.6), (45, 80, 4)):
        p.blot(at(p, [(x, y)])[0], r, INK, .2)
    return p


def windup(f, v):
    """it swings the hammer back, and gets a finger in the face first"""
    p = _page(212)
    _hammer(p, -86, 12, -57, 84, 1.45)
    _blob(p, [(-90, 90), (-86, 58), (-80, 20), (-64, -6), (-42, -10), (-22, 4), (-8, 26), (-6, 40), (-18, 50), (-16, 60), (0, 68), (8, 84), (10, 99), (-24, 103), (-60, 100)], sharp=(0, 12))
    _ink(p, [(-50, 12), (-40, 3), (-30, 6)], 6.5, .3, .5)
    _arm(p, [(-61, 62), (-92, 48), (-87, 10)], 17)
    _eyes(p, (-54, 38), (-28, 32), "squeeze", 1.45)
    _ink(p, [(-46, 74), (-36, 68), (-26, 75), (-16, 71)], 6.5, .2, .2)
    # the finger
    union(p, [([(84, 40), (36, 47), (-3, 53)], 21, _F)], WHT, LW)
    _fist(p, 76, 52, .84, 177, WHT, LW, True)
    _hit(p, -4, 50, ((-78, 24, 54), (-46, 26, 50), (62, 26, 52)), 9)
    return p


def lone(f, v):
    """all alone on a rock in the sea, and the wave is already over it"""
    p = _page(213)
    _blob(p, [(18, 100), (24, 82), (36, 78), (42, 65), (66, 62), (92, 65), (98, 78), (108, 82), (114, 100)], sharp=(0, 2, 6, 8))
    foe(p, 67, 67, .82, WHT, "none", 3)
    _eyes(p, (58, 39), (80, 40), "wide", 1.02, (-.5, -1))
    _blob(p, [(-105, 104), (-105, 30), (-94, -34), (-66, -76), (-24, -98), (22, -96), (58, -74), (74, -40), (54, -48), (30, -56), (6, -46), (-10, -22), (-12, 12), (-6, 46), (6, 74), (22, 91),
              (42, 95), (60, 90), (78, 95), (96, 90), (115, 94), (115, 104)], sharp=(0, 7, 20, 21), fill=COL)
    union(p, [([(x, y), (x + 1, y)], w, [(0, 1), (1, 1)]) for x, y, w in ((-10, -86, 26), (14, -82, 34), (42, -68, 38), (64, -44, 34), (22, -60, 26), (46, -42, 26), (73, -20, 20))], WHT, 6)
    p.stroke(at(p, [(36, -74), (48, -68), (52, -56)]), 5.5, INK, .3, .5)
    p.stroke(at(p, [(8, -88), (20, -82), (22, -72)]), 5.5, INK, .3, .5)
    p.stroke(at(p, [(-86, 80), (-86, 20), (-66, -34), (-36, -66)]), 8, WHT, .3, .5)
    p.stroke(at(p, [(-52, 86), (-52, 36), (-38, -10)]), 7, WHT, .3, .5)
    return p


def _scissors(p, x, y, deg, k=1.0):
    """Open scissors, their screw at (x, y), the blades along deg."""
    T = lambda q: at(p, q, x, y, deg, k)
    for s in (1, -1):
        c = T([(-46, s * 23)])[0]
        p.stroke(T([(-6, s * 2), (-22, s * 9), (-34, s * 15)]), 11, COL, line=INK, lw=5.5, press=[(0, 1), (1, 1)], n=30)
        for r, col in ((23, INK), (17.5, COL), (12, INK), (7, OFF)):
            p.blot(c, r * k, col, .05, .86, math.radians(deg))
        p.stroke(T([(-20, s * 8), (-32, s * 14)]), 10, COL, press=[(0, 1), (1, 1)], n=20)
        p.shape(sm(T([(-8, s * 5), (4, s * -7), (34, s * -18), (64, s * -24), (40, s * -8), (8, s * 6)]), 8, (3,)), WHT, 5.5)
    p.blot(T([(0, 0)])[0], 4.8, INK)


def ranged(f, v):
    """it draws its bow, and somebody cuts the string"""
    p = _page(214)
    foe(p, -50, 98, 1.28, WHT, "none", -3)
    p.stroke(at(p, [(28, -66), (6, 54), (30, 98)]), 5.8, INK, .1, .1)
    p.stroke(at(p, [(18, -78), (34, -60), (64, -30), (74, 14), (64, 58), (36, 90), (22, 103)]), 13, INK, press=[(0, .5), (.5, 1.1), (1, .5)])
    p.stroke(at(p, [(2, 54), (50, 38), (86, 26)]), 8, INK, .05, .05)
    p.poly_ink(at(p, [(80, 12), (106, 19), (87, 39)]), WHT, 5)
    _arm(p, [(-38, 74), (-14, 77), (6, 56)], 17)
    _eyes(p, (-62, 50), (-34, 48), "wide", 1.3, (.6, -1))
    _scissors(p, -20, -36, 28, 1.04)
    return p


def wall(f, v):
    """flat between a hand and a wall of bricks"""
    p = _page(215)
    _blob(p, [(48, -103), (76, -105), (103, -101), (105, 0), (104, 101), (70, 103), (52, 101), (46, 60), (54, 18), (48, -24), (54, -62)], sharp=(0, 2, 4, 6), fill=COL)
    for y in (-64, -24, 18, 60):
        p.stroke(at(p, [(48, y), (78, y - 2), (104, y + 1)]), 6, WHT, .1, .1)
    for x, a, b in ((84, -103, -66), (70, -62, -26), (90, -22, 16), (74, 20, 58), (90, 62, 101)):
        p.stroke(at(p, [(x, a), (x + 1, b)]), 6, WHT, .1, .1)
    _blob(p, [(-14, -82), (4, -98), (32, -99), (49, -86), (48, -40), (52, 30), (50, 80), (36, 97), (8, 98), (-10, 82), (-2, 50), (2, 10), (-2, -34)])
    _eyes(p, (4, -66), (30, -70), "wide", 1.35, (-.7, .5))
    _ink(p, [(10, -38), (20, -44), (32, -38)], 6.5, .2, .2)
    p.shape(sm(at(p, [(-103, 20), (-70, 19), (-44, 18), (-44, 54), (-70, 57), (-103, 60)]), 6, (0, 2, 3, 5)), WHT, LW)
    union(p, [([(-38, 42), (-26, 26), (-22, 10)], 42, [(0, .9), (1, 1)]), ([(-34, 4), (-46, -18), (-52, -36)], 17, _F), ([(-24, 2), (-28, -26), (-28, -50)], 18, _F),
              ([(-12, 4), (-6, -22), (-2, -42)], 17, _F), ([(-22, 48), (-8, 62), (-2, 76)], 18, _F)], WHT, LW)
    _ink(p, [(-38, 36), (-26, 40), (-20, 50)], 5.5, .3, .4)
    return p


def mark(f, v):
    """his hat has been pulled over its eyes: it tries to get it off, and the fist comes from behind"""
    p = _page(216)
    _blob(p, [(-38, 97), (-28, 70), (-30, 42), (-20, 6), (24, -20), (66, 6), (74, 46), (80, 97), (44, 103), (0, 102)], sharp=(0, 7))
    hat(p, 24, 20, 1.42, 9)
    _arm(p, [(54, 74), (92, 76), (96, 42)], 18)
    _blob(p, [(-13, -4), (-4, -12), (8, -11), (14, -1), (10, 11), (-2, 14), (-12, 8)], 20, 68, 1.15, 0, (), INK, 0)
    _fist(p, -68, 60, 1.04, -6, WHT)
    return p


BOOK = {n: (_fit(g), 1, 1, False) for n, g in (("leech_low", leech_low), ("leech_big", leech_big), ("near", near), ("far", far), ("run", run), ("still", still),
        ("stand", stand), ("opener", opener), ("weak", weak), ("bunch", bunch), ("last", last), ("windup", windup), ("lone", lone), ("ranged", ranged),
        ("wall", wall), ("mark", mark))}
