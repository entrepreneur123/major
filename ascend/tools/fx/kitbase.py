"""What the pictures of a JOB share (tools/fx/kit/k_<job>.py): the pictures on its skill buttons and on the cards only it has.

A kit is a python file with BOOK like every other; tools/gen_fx.py puts it into the job's own book. The names say what a drawing is:
    ic_<picture>    on a skill button  (src/ui/skill_icons.gd)      seen SMALL, 90 px wide: one bold thing that happens, much of it COL
    t_<trait>       on a card          (Job.traits())               a small scene that shows what the card does, like tools/fx/cards_*.py
    l_<legacy>      on a card          (Job.legacies())             the same
All pages are 230 x 230 (page(seed)), all points are given round their middle, y grows downward. Keep inside +-105; a button's
picture keeps inside a circle of 106 round the middle.

Besides cardbase (foe, man, fist, button, hat, rush) there are here the pieces of a figure one draws one by one:"""
from cardbase import *
from cards_a import _pt as pt, _ln as ln, _limb as limb, _form as form, _head as head, _eye as eye, _hit as hit
from cards_c import _coil as coil, _glove as glove, _dust as dust
from cards_b import _sweat as sweat


def flat(fn):
    """A drawing that has one frame and one hand: (picture function) -> row of a BOOK."""
    return (fn, 1, 1, False)


def swoosh(p, x, y, r, a0, a1, w, col=COL, sq=1.0, ink=True, lw=6.0, dry=.35, tines=3):
    """The way something took: a fat brush stroke round (x, y) from a0 to a1 degrees, thin where it came from, torn along its
    inside, in a contour of ink on its outer side."""
    c = pt(p, x, y)
    pts = ring_pts(c, r, a0, a1, sq, 13)
    pr = [(0, .03), (.35, .42), (.75, .95), (.93, 1), (1, .72)]
    if ink:
        p.stroke(pts, w + 2 * lw, INK, press=pr, rough=.05, n=110)
    p.stroke(pts, w, col, press=pr, rough=.06, dry=dry, n=110)


def pow_(p, x, y, r, n=11, fill=COL, inner=.52, lw=7.5, heart=WHT, k=.55, lean=0.0, rot=None):
    """The splash of a blow, a second one in it."""
    c = pt(p, x, y)
    p.flare(c, r, n, fill, inner, lw, rot=rot, lean=lean)
    if heart is not None:
        p.flare(c, r * k, max(7, n - 3), heart, inner, 0, None, rot=rot, lean=lean)


def out_cold(p, x, y, k=1.0, **q):
    """A slime that has had enough, its foot at (x, y)."""
    foe(p, x, y, k, eyes="out", **q)
