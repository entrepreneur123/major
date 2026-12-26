"""WATER, for whoever throws it: bodies of it that run into one. Parts are laid down roughly, then the skin pulls tight over
all of them: joints are webbed, ends are round, no two edges run even, and nothing in it is a thorn or a corner."""
from brush import *
from PIL import ImageChops, ImageFilter

PAD = 48                                           # px round the page in which it may still run on


def soft(pts, n=120):
    """A closed line through the points without a corner in it."""
    P = np.asarray(pts, float)
    k = len(P)
    o = []
    for i in range(k):
        a, b, c, d = P[i - 1], P[i], P[(i + 1) % k], P[(i + 2) % k]
        t = np.linspace(0, 1, max(4, n // k), endpoint=False)[:, None]
        o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(o)


def moved(im, dx, dy):
    """The picture im, dx / dy px further on."""
    return im.transform(im.size, Image.AFFINE, (1, 0, -dx, 0, 1, -dy))


class Water:
    """One body of it. Parts are put together, melt() lets them run into each other, ink() paints the whole."""

    def __init__(s, p, lw=4.6, at=None, line=COL, shade=COL, lit=WHT):
        s.p, s.lw, s.at, s.tones = p, lw, at or (0, 0), (line, shade, lit)
        s.im = Image.new("L", ((p.w + 2 * PAD) * SS, (p.h + 2 * PAD) * SS), 0)
        s.d = ImageDraw.Draw(s.im)
        s.lanes = []
        s.used = False
        s.dark = []

    def _q(s, pts):
        s.used = True
        return [((s.at[0] + float(x) + PAD) * SS, (s.at[1] + float(y) + PAD) * SS) for x, y in pts]

    def sheet(s, *pts):
        """A broad piece of it, through the points and without a corner."""
        s.d.polygon(s._q(soft(pts)), fill=255)
        return s

    def arm(s, pts, *w, bead=0.0):
        """Water on its way along pts, w wide at even steps of it; bead = the drop that gathers at its end."""
        c = curve(pts, 70)
        hw = np.interp(np.linspace(0, 1, 70), np.linspace(0, 1, len(w)), w) / 2
        hw = np.convolve(np.pad(hw, 6, mode="edge"), np.hanning(15)[1:-1] / np.hanning(15)[1:-1].sum(), "valid")
        for (x, y), r in zip(s._q(c), hw * SS):
            s.d.ellipse((x - r, y - r, x + r, y + r), fill=255)
        if bead:
            s.bead(pts[-1], bead)
        return s

    def bead(s, c, r, long=1.0, ang=0.0):
        """A drop that has let go: seldom round, mostly longer the way it flies."""
        a = np.linspace(0, TAU, 40, endpoint=False)
        X, Y = np.cos(a) * r * long, np.sin(a) * r * (1 + .16 * np.cos(a))
        ca, sa = math.cos(ang), math.sin(ang)
        s.d.polygon(s._q(np.c_[c[0] + X * ca - Y * sa, c[1] + X * sa + Y * ca]), fill=255)
        if r < 6.6:
            s.dark.append((c, r * long + 4))                                       # too small to hold light
        return s

    def melt(s, g, by=.5):
        """Its skin pulls tight: joints fill up, corners go round (g = how far, px)."""
        a = np.asarray(s.im.filter(ImageFilter.GaussianBlur(g * SS)), float)
        k = 26 * SS
        n = s.p.rng.uniform(-1, 1, (s.im.size[1] // k + 3, s.im.size[0] // k + 3))
        n = np.asarray(Image.fromarray(np.float32(n)).resize(s.im.size, Image.BICUBIC))
        s.im = Image.fromarray(np.uint8((a > 255 * (by + .07 * n)) * 255))
        s.d = ImageDraw.Draw(s.im)
        return s

    def lane(s, pts, w, col=COL, press=None):
        """How it runs: a stroke that follows it, never outside it."""
        s.lanes.append((pts, w, col, press))
        return s

    def ink(s, g=5.0, deep=13.0, sun=(-.5, -.86), heavy=.75):
        """deep = how far the shade comes in from the side away from `sun`."""
        s.melt(g)
        p, m, lw = s.p, s.im, s.lw
        ring = m
        for i in range(20):
            a = TAU * i / 20
            ring = ImageChops.lighter(ring, moved(m, round(math.cos(a) * lw * SS), round(math.sin(a) * lw * SS)))
        box = (PAD * SS, PAD * SS, (PAD + p.w) * SS, (PAD + p.h) * SS)
        if heavy:
            p.im.paste(INK, mask=moved(ring, round(-sun[0] * lw * heavy * SS), round(-sun[1] * lw * heavy * SS)).crop(box))
        line, shade, lit = s.tones
        p.im.paste(line, mask=ring.crop(box))
        if shade != line:
            p.im.paste(shade, mask=m.crop(box))
        l = ImageChops.darker(m, moved(m, round(sun[0] * deep * SS), round(sun[1] * deep * SS)))
        l = l.filter(ImageFilter.GaussianBlur(3.0 * SS)).point(lambda v: 255 if v > 128 else 0)
        l = ImageChops.darker(l, m)
        for c, r in s.dark:
            (x, y), = s._q([c])
            ImageDraw.Draw(l).ellipse((x - r * SS, y - r * SS, x + r * SS, y + r * SS), fill=0)
        p.im.paste(lit, mask=l.crop(box))
        for pts, w, col, press in s.lanes:
            q = Page(p.w, p.h, 1)
            q.rng = p.rng
            q.stroke([(s.at[0] + x, s.at[1] + y) for x, y in pts], w, WHT, .35, .6, .08, press=press, n=60)
            p.im.paste(col, mask=ImageChops.darker(q.im.getchannel("B"), m.crop(box)))
        p.d = ImageDraw.Draw(p.im)
        return s
