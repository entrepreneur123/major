"""THE BRUSH: draws the frames of the game's effects the way a hand with a loaded brush would.

A frame is a small picture in three flat tones, one per channel, so the game can paint the same
drawing in any job's colour:
    R = ink (the dark line)      G = the job's colour      B = white
How much of a pixel is covered is their sum; nothing here is ever see-through but the edges.

What makes a mark look drawn and not constructed: a stroke swells and runs out (pressure), its edge is
never quite even, the hair splits at the end of a fast stroke and leaves paper between, contours are
heavier on one side, no two arms of a splash are alike, and every frame of a drawing is a new drawing
(never the last one scaled).
"""
import math
import numpy as np
from PIL import Image, ImageDraw

SS = 4                                             # drawn this many times larger, then averaged down
INK, COL, WHT, OFF = (255, 0, 0), (0, 255, 0), (0, 0, 255), (0, 0, 0)
TAU = 2 * math.pi


def noise1(rng, n, step):
    """A smooth wandering line of n values in -1..1 that turns every `step` samples."""
    k = max(2, int(math.ceil(n / step)) + 2)
    v = rng.uniform(-1, 1, k)
    x = np.linspace(0, k - 1.001, n)
    i = x.astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    return v[i] * (1 - f) + v[i + 1] * f


def curve(pts, n=90):
    """A smooth line through the points, evenly spaced."""
    p = np.asarray(pts, float)
    if len(p) == 2:
        p = np.array([p[0], (p[0] + p[1]) / 2, p[1]])
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(q) - 2):
        t = np.linspace(0, 1, 24, endpoint=False)[:, None]
        a, b, c, d = q[i - 1], q[i], q[i + 1], q[i + 2]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    out = np.vstack(out + [q[-2][None]])
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(out, axis=0).T))]
    u = np.linspace(0, s[-1], n)
    return np.c_[np.interp(u, s, out[:, 0]), np.interp(u, s, out[:, 1])]


def ring_pts(c, r, a0, a1, sq=1.0, n=9):
    """Points on an arc, degrees."""
    a = np.radians(np.linspace(a0, a1, n))
    return [(c[0] + math.cos(t) * r, c[1] + math.sin(t) * r * sq) for t in a]


def polar(c, a, r):
    return (c[0] + math.cos(a) * r, c[1] + math.sin(a) * r)


class Page:
    """One frame, w x h px. (cx, cy) is the point the game puts on the body; `r` px stand for radius 1."""

    def __init__(s, w, h=None, seed=1, c=None, r=100.0):
        s.w, s.h = int(w), int(h or w)
        s.im = Image.new("RGB", (s.w * SS, s.h * SS), OFF)
        s.d = ImageDraw.Draw(s.im)
        s.rng = np.random.default_rng(seed)
        s.c = c if c else (s.w / 2.0, s.h / 2.0)
        s.r = r

    def poly(s, pts, col):
        s.d.polygon([(float(x) * SS, float(y) * SS) for x, y in pts], fill=col)

    def done(s, k=1.0):
        """The finished picture, k times its nominal size."""
        return s.im.resize((round(s.w * k), round(s.h * k)), Image.BOX if k == 1.0 else Image.LANCZOS)

    # --- strokes --------------------------------------------------------------------------------------

    def stroke(s, pts, w, col=INK, head=0.12, tail=0.6, rough=0.05, dry=0.0, tines=0, line=None, lw=3.0, press=None, n=90, one=0.0):
        """One brush stroke along pts. w = its width at the heaviest; head / tail = the share of its length
        it takes to swell / to run out (press = [(where, how wide 0..1), ...] instead of both);
        dry = how torn the end is (paper shows between the hairs); tines = points the end splits into;
        line = the colour of a contour round it, lw wide; one = 0..1: only the RIGHT side of the way
        frays, the left one stays clean (a blade's outer edge)."""
        if line is not None:
            s.stroke(pts, w + 2 * lw, line, head, tail, rough, 0.0, 0, None, press=press, n=n, one=one)
        c = curve(pts, n)
        t = np.gradient(c, axis=0)
        t /= np.maximum(np.hypot(t[:, 0], t[:, 1])[:, None], 1e-6)
        nr = np.c_[-t[:, 1], t[:, 0]]
        u = np.linspace(0, 1, n)
        if press is None:
            up = np.clip(u / max(head, 1e-3), 0, 1)
            dn = np.clip((1 - u) / max(tail, 1e-3), 0, 1)
            hw = np.sin(up * math.pi / 2) ** 0.75 * np.sin(dn * math.pi / 2) ** 0.8
        else:
            px, py = (np.array(q, float) for q in zip(*press))
            hw = np.interp(u, px, py)
            m = max(3, n // 9) | 1                      # no corners in the pressure of a hand
            hw = np.convolve(np.pad(hw, m // 2, mode="edge"), np.hanning(m + 2)[1:-1] / np.hanning(m + 2)[1:-1].sum(), "valid")
        hw = hw * w / 2
        a = hw * (1 + rough * (noise1(s.rng, n, 5) + 0.5 * noise1(s.rng, n, 2)))
        b = hw * (1 + rough * (1 - 0.8 * one) * (noise1(s.rng, n, 5) + 0.5 * noise1(s.rng, n, 2)))
        s.poly(np.vstack([c + nr * a[:, None], (c - nr * b[:, None])[::-1]]), col)
        lo = -0.86 + 1.3 * one
        if tines:
            k0 = int(n * (1 - tail * 0.55))
            for i in range(tines):
                v = lo + (0.9 - lo) * (i + 0.5) / tines + s.rng.uniform(-.1, .1)
                i0 = max(0, k0 - int(s.rng.uniform(4, 14)))
                i1 = min(n - 1, int(n * s.rng.uniform(0.86, 1.0)))
                m = i1 - i0
                q = c[i0:i1] + nr[i0:i1] * (v * hw[i0] * np.linspace(0.78, s.rng.uniform(.8, 1.35), m))[:, None]
                ww = (hw[i0] / tines * s.rng.uniform(.9, 1.5) * np.linspace(1, 0, m) ** 0.8)[:, None]
                s.poly(np.vstack([q + nr[i0:i1] * ww, (q - nr[i0:i1] * ww)[::-1]]), col)
        if dry > 0:
            for _ in range(int(w * dry * 0.55) + 2):
                v = s.rng.uniform(lo, 0.86)
                a0 = s.rng.uniform(1 - 0.95 * min(1, dry + .25), 0.92)
                ln = s.rng.uniform(0.12, 0.5) * (0.5 + dry)
                i0, i1 = int(a0 * n), min(n - 1, int((a0 + ln) * n))
                m = i1 - i0
                if m < 4:
                    continue
                q = c[i0:i1] + nr[i0:i1] * (v * hw[i0:i1])[:, None]
                ww = (np.sin(np.linspace(0, math.pi, m)) ** .6 * s.rng.uniform(.5, 1.0) * max(1.0, w * 0.028))[:, None]
                s.poly(np.vstack([q + nr[i0:i1] * ww, (q - nr[i0:i1] * ww)[::-1]]), OFF)

    def dash(s, a, r0, r1, w, col=INK, c=None, head=0.2, tail=0.8, dry=0.0, bend=0.0):
        """A stroke thrown out from the middle along angle a, from radius r0 to r1."""
        c = c or s.c
        p0, p1 = polar(c, a, r0), polar(c, a, r1)
        m = ((p0[0] + p1[0]) / 2 - math.sin(a) * bend * (r1 - r0), (p0[1] + p1[1]) / 2 + math.cos(a) * bend * (r1 - r0))
        s.stroke([p0, m, p1], w, col, head, tail, 0.06, dry, n=44)

    # --- shapes with a contour -----------------------------------------------------------------------------

    def _fat(s, pts, g, col):
        """The closed outline grown by g px, round at the corners."""
        q = [(float(x) * SS, float(y) * SS) for x, y in pts]
        s.d.polygon(q, fill=col)
        s.d.line(q + [q[0], q[1]], fill=col, width=int(g * 2 * SS), joint="curve")

    def poly_ink(s, pts, fill, lw=5.0, lean=(0.28, 0.4)):
        """Like shape(), but through straight edges: things that are broken, torn or cut."""
        s._fat(pts, lw, INK)
        s._fat([(x + lw * lean[0], y + lw * lean[1]) for x, y in pts], lw, INK)
        s.poly(pts, fill)

    def shape(s, pts, fill, lw=5.0, line=INK, lean=(0.28, 0.4)):
        """A closed outline filled flat, in a contour that is heavier on its lower right (lean x lw)."""
        pts = np.asarray(pts, float)
        if line is not None and lw > 0:
            s._fat(pts, lw * 0.86, line)
            s._fat(pts + np.array(lean) * lw, lw * 0.86, line)
        s.poly(pts, fill)

    def flare(s, c, r, n, fill, inner=0.5, lw=5.0, line=INK, lean=0.0, rough=0.24, rot=None, bend=0.12, keep=1.0, sq=1.0):
        """The splash of a blow: n uneven, slightly bent points round c with hollow sides. lean > 0 throws
        the points at +x further and holds the ones behind back. Pointed right through its contour."""
        rot = s.rng.uniform(0, TAU) if rot is None else rot
        A, L, V = [], [], []
        for i in range(n):
            a = rot + TAU * (i + s.rng.uniform(-.24, .24)) / n
            k = (1.0 if i % 2 == 0 else 0.76) * s.rng.uniform(1 - rough, 1 + rough * .7)
            k *= 1 + lean * max(0.0, math.cos(a)) - 0.45 * lean * max(0.0, -math.cos(a))
            A.append(a)
            L.append(k)
        for i in range(n):
            V.append(min(inner * s.rng.uniform(.86, 1.14), .8 * min(L[i], L[(i + 1) % n])))
        B = [s.rng.uniform(-bend, bend) for _ in range(n)]

        def outline(g):
            out = []
            for i in range(n):
                j = (i + 1) % n
                a, b = A[i], A[j] + (TAU if j == 0 else 0)
                mid = (a + b) / 2
                tip = polar((0, 0), a + B[i], L[i] * r + g * 2.1)
                val = polar((0, 0), mid, V[i] * r + g)
                nxt = polar((0, 0), b + B[j], L[j] * r + g * 2.1)
                for p, q, side in ((tip, val, a), (val, nxt, b)):
                    # the side is hollow: pulled in towards the middle
                    h = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2)
                    hl = math.hypot(*h)
                    pull = 1 - 0.13 * (1 if hl > 0 else 0)
                    m = (h[0] * pull, h[1] * pull)
                    for t in np.linspace(0, 1, 9, endpoint=False):
                        out.append(((1 - t) ** 2 * p[0] + 2 * t * (1 - t) * m[0] + t * t * q[0], ((1 - t) ** 2 * p[1] + 2 * t * (1 - t) * m[1] + t * t * q[1])))
            return [(c[0] + x, c[1] + y * sq) for x, y in out]
        if line is not None and lw > 0:
            o = outline(lw)
            s.poly(o, line)
            s.poly([(x + lw * .3, y + lw * .42) for x, y in o], line)
        s.poly(outline(0.0), fill)

    def blot(s, c, r, col=INK, rough=0.12, squash=1.0, ang=0.0, n=70):
        """A wet dab: round, but by hand."""
        k = max(5, n // 9)
        a = np.linspace(0, TAU, n, endpoint=False)
        v = s.rng.uniform(-1, 1, k)
        x = np.linspace(0, k, n, endpoint=False)
        i = x.astype(int)
        f = x - i
        f = f * f * (3 - 2 * f)
        rr = r * (1 + rough * (v[i % k] * (1 - f) + v[(i + 1) % k] * f))
        X, Y = np.cos(a) * rr, np.sin(a) * rr * squash
        ca, sa = math.cos(ang), math.sin(ang)
        s.poly(np.c_[c[0] + X * ca - Y * sa, c[1] + X * sa + Y * ca], col)

    def drop(s, p, ang, ln, w, col=INK, line=None, lw=2.4):
        """A flying drop: round in front, drawn out behind."""
        d = (math.cos(ang), math.sin(ang))
        b = (p[0] - d[0] * ln, p[1] - d[1] * ln)
        if line:
            s.drop((p[0] + d[0] * lw * .6, p[1] + d[1] * lw * .6), ang, ln + lw * 2.4, w + 2 * lw, line)
        s.stroke([b, p], w, col, head=.95, tail=.10, rough=.04, n=36)

    def cloud(s, c, r, k, fill, lw=5.0, sq=0.9, curls=True):
        """A puff: a few big and small bumps run together inside one contour (no two alike, never a flower),
        curls drawn on the big ones."""
        ph = s.rng.uniform(0, TAU)
        P = []
        a = ph
        big = True
        while a < ph + TAU - .35:
            b = r * (s.rng.uniform(.42, .56) if big else s.rng.uniform(.2, .32))
            out = r * s.rng.uniform(.92, 1.06)
            P.append((c[0] + math.cos(a) * (out - b), c[1] + math.sin(a) * (out - b) * sq, b, a, big))
            a += (b / r) * s.rng.uniform(1.25, 1.6) + (.18 if big else .3) * TAU / max(k, 4)
            big = not big if s.rng.random() < .8 else big
        for x, y, b, _, _ in P:
            s.blot((x + lw * .3, y + lw * .42), b + lw, INK, .04)
            s.blot((x, y), b + lw * .9, INK, .04)
        s.blot(c, r * .72, INK, .04, sq)
        for x, y, b, _, _ in P:
            s.blot((x, y), b, fill, .04)
        s.blot(c, r * .66, fill, .04, sq)
        if curls:
            for x, y, b, a, g in P:
                if g and s.rng.random() < .8:
                    d = math.degrees(a)
                    s.stroke(ring_pts((x, y), b * .66, d - s.rng.uniform(50, 80), d + s.rng.uniform(20, 60)), lw, INK, .35, .7, n=40)


def tint(im, acc, ink=(22, 24, 29), bg=(255, 255, 255), wht=(255, 255, 255)):
    """What the game's shader does with a frame (for looking at pages outside the game)."""
    a = np.asarray(im, float) / 255
    al = np.clip(a.sum(2, keepdims=True), 0, 1)
    c = a[..., :1] * np.array(ink) + a[..., 1:2] * np.array(acc) + a[..., 2:] * np.array(wht, float)
    return Image.fromarray(np.uint8(np.clip(c + (1 - al) * np.array(bg), 0, 255)))
