"""THE ENEMIES' DRAWINGS (tools/fx/foes/f_<kind>.py): what they share.

An enemy is drawn like the slimes and the stick men on the cards: a white body in one fat brush line that is heavier on its lower
right, a light grey for its second thing, ink for what is black. Few lines, one idea, seen from the side, looking to the RIGHT.

MEASURE. All numbers are px of the GAME. Its feet stand at (0, 0), x grows the way it looks, y grows DOWNWARD (up is minus).
One px of the game = 2 px of the page (U), the line of a body is LINE px thick. Kit.pic puts the page's (0, 0) on its feet.

    def body(f, v):                       # f = which drawing of the run (a pose), v = the same pose drawn once more ("hands")
        p = pg(70, 60, 11 + v)            # 70 px wide, 60 above the feet; the last number seeds the hand: another one per drawing
        form(p, [(…), …])                 # a closed outline, filled white
        return p
    BOOK = {"slime": (body, 1, 3, False)}  # name: (function, frames, hands, False). Names begin with the kind.

EYES are not drawn into a body: the game puts them on (Kit.eyes_on), they follow the hero and change with its mood."""
from brush import *
from toys_cards import sm

U = 2.0                                   # page px per game px
LINE = 3.7                                # the line of a body, game px
GRY = COL                                 # the middle tone: the light grey (Kit.shade) in the game


def pg(w, up, seed, down=8.0):
    """A page w px wide with room for `up` px above the feet and `down` below them."""
    return Page(w * U, (up + down) * U, seed, (w * U / 2, up * U), 100)


def P(p, pts, x=0.0, y=0.0, deg=0.0, k=1.0, kx=1.0):
    """Points round (x, y), turned by deg, k times as big, kx times as wide -> on the page."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    return [(p.c[0] + (x + (u * kx * ca - v * sa) * k) * U, p.c[1] + (y + (u * kx * sa + v * ca) * k) * U) for u, v in pts]


def form(p, pts, fill=WHT, lw=LINE, sharp=(), n=10, **q):
    """A closed outline drawn THROUGH the points and filled flat. `sharp` = the numbers of the points that are corners."""
    o = sm(P(p, pts, **q), n, sharp)
    p.shape(o, fill, lw * U)
    return o


def wet(p, pts, fill=GRY, sharp=(), n=10, **q):
    """A flat patch without a line (a belly, a shadow, a spot)."""
    p.poly(sm(P(p, pts, **q), n, sharp), fill)


def ln(p, pts, w=3.0, col=INK, head=.3, tail=.45, n=44, **q):
    """A line that swells and runs out: a fold, a mouth, a shine, a hair."""
    p.stroke(P(p, pts, **q), w * U, col, head, tail, n=n)


def limb(p, pts, w=4.2, col=INK, **q):
    """An arm, a leg, a stick: even, round at its ends."""
    c = P(p, pts, **q)
    p.stroke(c, w * U, col, press=[(0, .92), (.5, 1), (1, .9)], n=60)
    for e in (c[0], c[-1]):
        p.blot(e, w * U * .47, col, .05, n=30)


def dab(p, x, y, r, col=INK, **q):
    """A dot by hand: a nostril, a button, a knot."""
    p.blot(P(p, [(x, y)], **q)[0], r * U, col, .07)


def disc(p, x, y, r, fill=WHT, lw=LINE, sq=1.0, **q):
    """Something round in a line (a head, a wheel, a coin): by hand, never a compass circle."""
    c = P(p, [(x, y)], **q)[0]
    p.blot((c[0] + lw * U * .24, c[1] + lw * U * .36), (r + lw * .5) * U, INK, .035, sq)
    p.blot(c, (r - lw * .5) * U, fill, .035, sq)
