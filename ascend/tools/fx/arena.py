"""THE PLACES: the hand that draws an arena. Same brush as every effect of the game (brush.py), but on a sheet of real colours: a
place is a few big shapes with a flat pale tint in them and an ink line round them that swells, thins, runs past its corner and
does not quite meet the tint.

A Sheet has its origin on the hero's mark (his feet), y grows downward, one unit = one px of the game's 720 px wide canvas.
Far things have thinner and paler lines than near ones: that is all the depth there is, no blur, no gradient.

    s.tint(pts, col)            a flat shape without a line, its edge a little unsteady
    s.pen(pts, w)               one stroke of the brush through the points, over whatever lies there (its dry end lets that show)
    s.block(pts, col, w)        a thing with corners: its tint, and one stroke for every side, each running a little past its corner
    s.soft(pts, col, w)         a thing without corners (a bush, a cloth): its tint and one stroke that goes round it
    View                        where a point of the street lies on the sheet (one vanishing point)
See places.py for the drawings, ../gen_arena.py for what becomes of them."""
import math
import numpy as np
from PIL import Image, ImageDraw
from brush import Page, SS, INK, OFF, curve, noise1, TAU

BLACK = (24, 24, 28)
EVEN = [(0, .5), (.06, .92), (.5, .84), (.93, 1), (1, .55)]          # a line that was drawn, not fired: it settles, runs, stops
SIDES = (                                                             # ... and how a full brush leans on the long side of a thing
    [(0, .3), (.05, .95), (.25, 1.2), (.62, .74), (.94, .98), (1, .4)],
    [(0, .6), (.08, 1.22), (.4, .8), (.8, .66), (1, .16)],
    [(0, .24), (.2, .72), (.58, 1.12), (.9, 1.22), (1, .5)],
    [(0, .8), (.1, 1.05), (.5, .7), (.78, 1.1), (1, .3)],
)
QUICK = [(0, .9), (.12, 1), (.55, .72), (.88, .42), (1, .08)]        # ... one that was flicked off
SWELL = [(0, .12), (.25, .7), (.55, 1), (.82, .7), (1, .1)]          # ... a mark inside a shape


def mix(a, b, k):
    return tuple(int(round(x + (y - x) * k)) for x, y in zip(a, b))


class View:
    """The street: X across, Y up (negative), both in px as they would be beside the hero, Z = how many times further than he."""

    def __init__(s, vx, vy):
        s.v = (vx, vy)

    def at(s, X, Y, Z):
        return (s.v[0] + (X - s.v[0]) / Z, s.v[1] + (Y - s.v[1]) / Z)

    def quad(s, X, z0, z1, y0, y1):
        """A piece of a wall that runs away from us at X: near bottom, near top, far top, far bottom."""
        return [s.at(X, y0, z0), s.at(X, y1, z0), s.at(X, y1, z1), s.at(X, y0, z1)]


class Sheet:
    def __init__(s, box, seed=1, ground=None):
        """box = (left, top, right, bottom) in px from the hero's mark. Without a ground the sheet is glass: only what is drawn is there."""
        s.box = box
        s.w, s.h = box[2] - box[0], box[3] - box[1]
        s.im = Image.new("RGB", (s.w * SS, s.h * SS), ground or (255, 255, 255))
        s.d = ImageDraw.Draw(s.im)
        s.cov = None if ground else Image.new("L", s.im.size, 0)
        s.dc = None if ground else ImageDraw.Draw(s.cov)
        s.rng = np.random.default_rng(seed)
        s.ink = BLACK
        s.lw = 5.0

    # --- the sheet --------------------------------------------------------------------------------------

    def _px(s, pts):
        return [((float(x) - s.box[0]) * SS, (float(y) - s.box[1]) * SS) for x, y in pts]

    def wob(s, pts, amp=1.0, close=True):
        """The outline as a hand cuts it: every side bows a little and trembles less than one sees."""
        out = []
        n = len(pts)
        for i in range(n if close else n - 1):
            a, b = np.array(pts[i], float), np.array(pts[(i + 1) % n], float)
            l = float(np.hypot(*(b - a)))
            k = max(2, int(l / 9))
            u = np.linspace(0, 1, k, endpoint=False)
            nr = np.array([-(b - a)[1], (b - a)[0]]) / max(l, 1e-6)
            bow = s.rng.uniform(-1, 1) * min(3.2, l * .012) * amp
            off = np.sin(u * math.pi) * bow + noise1(s.rng, k, 7) * .7 * amp * np.sin(u * math.pi)
            out += [tuple(a + (b - a) * t + nr * o) for t, o in zip(u, off)]
        if not close:
            out.append(tuple(pts[-1]))
        return out

    def tint(s, pts, col, amp=1.0, by=(0.0, 0.0)):
        q = s.wob(pts, amp) if amp else pts
        s.flat([(x + by[0], y + by[1]) for x, y in q], col)

    def flat(s, pts, col):
        q = s._px(pts)
        s.d.polygon(q, fill=col)
        if s.dc:
            s.dc.polygon(q, fill=255)

    def pen(s, pts, w=None, col=None, press=EVEN, dry=0.0, rough=.07, tines=0, wob=1.0, tail=.6):
        """One stroke of the game's own brush. It is made on a scrap of its own, so what the dry hairs leave open shows what is there."""
        w = s.lw if w is None else w
        pts = [tuple(map(float, p)) for p in pts]
        if wob and len(pts) == 2:
            pts = s._bow(pts, wob)
        x = [p[0] for p in pts]
        y = [p[1] for p in pts]
        m = w * 1.6 + 6
        x0, y0 = math.floor(min(x) - m), math.floor(min(y) - m)
        pw, ph = math.ceil(max(x) + m) - x0, math.ceil(max(y) + m) - y0
        p = Page(pw, ph, int(s.rng.integers(1 << 30)))
        long = sum(math.hypot(x[i + 1] - x[i], y[i + 1] - y[i]) for i in range(len(x) - 1))
        p.stroke([(a - x0, b - y0) for a, b in pts], w, INK, press=press, rough=rough, dry=dry, tines=tines, tail=tail, n=int(min(420, max(40, long / 3.0))))
        at = (int((x0 - s.box[0]) * SS), int((y0 - s.box[1]) * SS))
        s.im.paste(col or s.ink, at, p.im.getchannel(0))
        if s.cov:
            s.cov.paste(255, at, p.im.getchannel(0))

    def _bow(s, pts, amp):
        a, b = np.array(pts[0]), np.array(pts[1])
        l = float(np.hypot(*(b - a)))
        nr = np.array([-(b - a)[1], (b - a)[0]]) / max(l, 1e-6)
        k = s.rng.uniform(-1, 1) * min(3.4, l * .011) * amp
        j = s.rng.uniform(-1, 1) * min(1.6, l * .006) * amp
        return [tuple(a), tuple(a + (b - a) * .33 + nr * (k + j)), tuple(a + (b - a) * .68 + nr * (k - j)), tuple(b)]

    def side(s, a, b, w=None, col=None, past=None, press=None, **kw):
        """One side of a thing: the stroke begins a little before its corner and ends a little past the next."""
        l = math.hypot(b[0] - a[0], b[1] - a[1])
        w = s.lw if w is None else w
        o = min(l * .06, w * 1.1) if past is None else past
        d = ((b[0] - a[0]) / max(l, 1e-6), (b[1] - a[1]) / max(l, 1e-6))
        e0, e1 = o * s.rng.uniform(.1, 1.0), o * s.rng.uniform(.3, 1.4)
        if s.rng.random() < .5:
            a, b, e0, e1, d = b, a, e0, e1, (-d[0], -d[1])
        if press is None:
            press = SIDES[int(s.rng.integers(len(SIDES)))] if l > 60 else EVEN
        s.pen([(a[0] - d[0] * e0, a[1] - d[1] * e0), (b[0] + d[0] * e1, b[1] + d[1] * e1)], w * s.rng.uniform(.9, 1.16), col, press, **kw)

    def wash(s, pts, w, col, dry=.5, tines=3):
        """A wide, half dry stroke of a tint: a shade, a stain. No line round it."""
        s.pen(pts, w, col, [(0, .5), (.1, .95), (.6, 1), (.9, .8), (1, .5)], dry=dry, tines=tines, rough=.1, tail=.34)

    def block(s, pts, col, w=None, ink=None, skip=(), heavy=(), by=None, amp=1.0):
        """A thing with corners. skip = sides that get no line, heavy = sides drawn with more weight (its underside, its shaded side)."""
        w = s.lw if w is None else w
        if col is not None:
            s.tint(pts, col, amp, by if by is not None else (w * .3 * s.rng.uniform(-.6, 1), w * .3 * s.rng.uniform(-.6, 1)))
        n = len(pts)
        for i in range(n):
            if i not in skip:
                s.side(pts[i], pts[(i + 1) % n], w * (1.45 if i in heavy else 1.0), ink)

    def soft(s, pts, col, w=None, ink=None, press=None, start=0, gap=0.0, n=140, by=None):
        """A thing without corners: a smooth outline through the points, one stroke round it that ends a little past where it began."""
        w = s.lw if w is None else w
        pts = list(pts)
        c = curve(pts + pts[:1], n)
        # (curve() ends flat at an open end: a closed one is taken from the middle of a run that goes round twice)
        c = curve(pts + pts + pts[:2], n * 2)
        k = len(c) * len(pts) // (2 * len(pts) + 1)
        i0 = k // 2
        ring = c[i0:i0 + k]
        if col is not None:
            o = by if by is not None else (w * .25, w * .3)
            s.flat([(x + o[0], y + o[1]) for x, y in ring], col)
        i = int(start * k)
        m = int(k * (1.03 - gap))
        way = np.array([ring[(i + j) % k] for j in range(m)])[::max(1, k // 60)]
        ph = s.rng.uniform(0, TAU)
        if press is None:
            press = [(0, .3)] + [(u, .82 + .2 * math.sin(u * TAU + ph) + .08 * math.sin(u * 17 + ph)) for u in np.linspace(.04, .95, 12)] + [(1, .25)]
        if w > 0:
            s.pen(way, w, ink, press, wob=0)

    def done(s, k):
        to = (round(s.w * k), round(s.h * k))
        im = s.im.resize(to, Image.BOX)
        if s.cov is None:
            return im
        # the glass: what the white behind it added to a half covered px is taken out again
        a = np.asarray(s.cov.resize(to, Image.BOX), float)[:, :, None] / 255
        c = (np.asarray(im, float) - 255 * (1 - a)) / np.maximum(a, 1e-3)
        return Image.fromarray(np.dstack([np.clip(np.where(a > 0, c, 255), 0, 255), a * 255]).round().astype(np.uint8), "RGBA")
