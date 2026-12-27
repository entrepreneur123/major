"""WHAT HE LEAVES BEHIND AS HE WALKS (the skins of that place, src/game/walk_trail.gd): a cat's paw, leaves, the splash of a
puddle, electric cracks, and the flecks a copy of him goes out in. They are seen about 20 px across, so each one is a silhouette
first: few parts, a heavy line, one colour, and nothing that would close up when it is that small."""
from brush import *
from base import small
from water import Water, soft

TINT = (30, 150, 90)


def inked(p, parts, fill, lw, heavy=(.3, .42), tip=None):
    """Closed shapes that run into one, filled flat, in one even contour that is heavier on its lower right. A hair-clean line:
    these drawings are also shown large, in the wardrobe. tip = a point of the outline toward which the line thins out, so
    that it stays a point."""
    for off in (heavy, (0, 0)):
        for o in parts:
            o = np.vstack([np.asarray(o, float), np.asarray(o[:1], float)])
            s = np.r_[0, np.cumsum(np.hypot(*np.diff(o, axis=0).T))]
            u = np.arange(0, s[-1], .8)
            X, Y = np.interp(u, s, o[:, 0]), np.interp(u, s, o[:, 1])
            k = np.ones(len(u)) if tip is None else .16 + .84 * np.clip(np.hypot(X - tip[0], Y - tip[1]) / (lw * 3.6), 0, 1) ** .8
            for x, y, r in zip(X + off[0] * lw * k, Y + off[1] * lw * k, lw * k):
                p.d.ellipse(((x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS), fill=INK)
            p.poly(np.c_[X + off[0] * lw * k, Y + off[1] * lw * k], INK)
    for o in parts:
        p.poly(o, fill)


def ribbon(q, w, pr, n=60):
    """The outline of a stroke along q, w wide times what pr says: smooth, for inked()."""
    c = curve(q, n)
    t = np.gradient(c, axis=0)
    t /= np.maximum(np.hypot(t[:, 0], t[:, 1])[:, None], 1e-6)
    u, k = (np.array(v, float) for v in zip(*pr))
    h = np.interp(np.linspace(0, 1, n), u, k)
    h = np.convolve(np.pad(h, 5, mode="edge"), np.hanning(13)[1:-1] / np.hanning(13)[1:-1].sum(), "valid") * w / 2
    nr = np.c_[-t[:, 1], t[:, 0]] * h[:, None]
    return np.vstack([c + nr, (c - nr)[::-1]])


# --- the cat ------------------------------------------------------------------------------------------------

PAD = ((-10, -24), (-34, -46), (-61, -39), (-58, -17), (-67, 0), (-58, 17), (-61, 39), (-34, 46), (-10, 24), (4, 0))       # three lobes behind, a soft point ahead
TOES = ((20, -51, -.42, 21, 14), (52, -20, -.12, 24, 15), (52, 20, .12, 24, 15), (20, 51, .42, 21, 14))                    # where, turned, half as long, half as wide


def paw(f, v):
    """A cat has gone this way (to +x): pressed down, the toes spread · the print · it cracks up and dries off · crumbs."""
    p = Page(210, 210, 700 + 10 * v + f)
    cx, cy = p.c
    R = p.rng.uniform
    k, sp = ((1.1, 1.1), (1.0, 1.0), (.98, 1.05), (1, 1.12))[f]
    at = lambda x, y: (cx + x, cy + y)

    def toe(x, y, a, l, w, col=COL):
        # a toe is a drop: blunt ahead, narrower where it meets the pad
        ca, sa = math.cos(a), math.sin(a)
        o = [(l, 0), (l * .55, w * .92), (-l * .3, w * .86), (-l * .95, w * .3), (-l * .95, -w * .3), (-l * .3, -w * .86), (l * .55, -w * .92)]
        p.poly(soft([at(x + u * ca - z * sa + R(-1, 1), y + u * sa + z * ca + R(-1, 1)) for u, z in o]), col)
    if f < 2:
        p.poly(soft([at(x * k + R(-2, 2), y * k + R(-2, 2)) for x, y in PAD]), COL)
        for i, (x, y, a, l, w) in enumerate(TOES):
            toe(x * sp + R(-2, 2), y * sp + R(-2, 2), a + R(-.12, .12), l * k * (1.06 if f == 0 else 1), w * k * (1.12 if f == 0 else 1))
        if f == 0:
            # what the paw presses out at its sides
            for x, y, a, l in ((-34, 74, 1.9, 9), (-6, -80, -1.3, 7), (-84, -34 + 20 * v, 3.4, 8)):
                toe(x, y, a, l, 5)
    elif f == 2:
        # the pad comes apart in three, along two cracks that run through it
        for o in (((-14, -22), (-34, -43), (-58, -37), (-54, -18), (-38, -12), (-24, -10)),
                  ((-52, -8), (-34, -3), (-17, -1), (-24, 10), (-42, 14), (-56, 8)),
                  ((-14, 12), (-26, 21), (-46, 25), (-56, 34), (-36, 42), (-16, 26))):
            mx, my = (sum(q[i] for q in o) / len(o) for i in (0, 1))
            p.poly(soft([at(mx * 1.04 + (x - mx) * .94 + R(-2, 2), my * 1.1 + (y - my) * .94 + R(-2, 2)) for x, y in o]), COL)
        for i, (x, y, a, l, w) in enumerate(TOES):
            toe(x * sp, y * sp, a, l * (.8, .56, .82, .6)[(i + v) % 4], w * (.8, .5, .78, .56)[(i + v) % 4])
    else:
        for i, (x, y, l, w) in enumerate(((-44, -40, 13, 8), (-36, 4, 10, 6), (-48, 38, 11, 9), (22, -58, 10, 7), (58, 20, 10, 6), (56, -26, 6, 5))):
            if i != 5 - v:
                toe(x, y, R(0, 3), l, w)
    return p


# --- leaves --------------------------------------------------------------------------------------------------

LW = 12.0
LEAF = (       # two kinds: (the upper edge, the lower one) from the stem to the tip, unit = half its length
    (((-.62, 0), (-.34, -.34), (.06, -.45), (.5, -.3), (.98, .05)), ((-.62, 0), (-.36, .26), (.02, .4), (.46, .3), (.98, .05))),            # long and pointed
    (((-.52, 0), (-.5, -.38), (-.08, -.62), (.42, -.42), (.86, -.02)), ((-.52, 0), (-.46, .36), (-.06, .57), (.4, .42), (.86, -.02))),    # broad, almost a heart
)


def leaf(f, v):
    """One leaf over and over, as it turns in the air: flat to us · it tips, one half goes dark · its edge, a bent sliver · its
    pale back, the tip curled over · it rolls, both sides at once · its edge again, bowed the other way."""
    p = Page(250, 220, 760 + 10 * v + f, (125, 110))
    cx, cy = p.c
    S = 88
    R = p.rng.uniform
    U, D = LEAF[v % 2]

    def edge(E, k, bend=0.0, n=40):
        c = curve(E, n)
        u = (c[:, 0] - c[0, 0]) / (c[-1, 0] - c[0, 0])
        return np.c_[cx + c[:, 0] * S, cy + (c[:, 1] * k + bend * np.sin(u * math.pi)) * S]

    def rib(bend, u0=.0, u1=.9, w=7.0, col=WHT):
        a, b = U[0][0], U[-1][0]
        q = [(cx + (a + (b - a) * t) * S, cy + (U[-1][1] * t + bend * math.sin(t * math.pi)) * S) for t in (u0, (u0 + u1) / 2, u1)]
        p.stroke(q, w, col, press=[(0, 1), (.6, .8), (1, .15)], rough=.08, n=40)

    def stem(bend, l=.42, dy=.1):
        a = U[0][0]
        p.stroke([(cx + (a + .12) * S, cy + bend * .2 * S), (cx + (a - l * .5) * S, cy + (bend * .1 + dy * .3) * S), (cx + (a - l) * S, cy + dy * S)], LW * 1.15, INK, press=[(0, .7), (.6, .7), (1, 1)], rough=.05, n=40)

    def body(ku, kd, bend, fu, fd):
        a, b = edge(U, ku, bend), edge(D, kd, bend)
        inked(p, [np.vstack([a, b[::-1]])], fu, LW, tip=a[-1])
        if fd is not None:
            m = edge([(x, U[-1][1] * (x - U[0][0]) / (U[-1][0] - U[0][0])) for x, _ in U], 1, bend)
            p.poly(np.vstack([m, b[::-1]]), fd)
    if f == 0:
        stem(0, .4, .14)
        body(1, 1, 0, COL, None)
        rib(0)
        for t, s in ((.3, -1), (.5, 1), (.62, -1)):
            x = U[0][0] + (U[-1][0] - U[0][0]) * t
            p.stroke([(cx + x * S, cy + s * 4), (cx + (x + .17) * S, cy + s * .2 * S)], 6, WHT, press=[(0, 1), (1, .2)], n=24)
    elif f == 1:
        stem(-.1, .4, -.08)
        body(.86, .34, -.1, COL, INK)
        rib(-.1, .05, .8, 6)
    elif f == 2:
        q = [(cx - .98 * S, cy + .3 * S), (cx - .5 * S, cy + .04 * S), (cx + .1 * S, cy - .12 * S), (cx + .56 * S, cy - .02 * S), (cx + .94 * S, cy + .26 * S)]
        p.stroke(q[:2], LW * 1.1, INK, press=[(0, 1), (.6, .7), (1, .7)], rough=.02, n=40)
        inked(p, [ribbon(q[1:], 27 + 7 * (v % 2), [(0, .1), (.25, .62), (.55, 1), (.8, .66), (1, 0)])], COL, LW * .9, tip=q[-1])
    elif f == 3:
        stem(.08, .36, .2)
        body(.62, .8, .06, WHT, None)
        rib(.06, .02, .74, 8, COL)
        # the tip comes over and shows the green side
        T = [(.3, -.3), (.62, -.24), (.96, -.02), (.7, .06), (.46, .3), (.4, .0)] if v % 2 == 0 else [(.24, -.36), (.6, -.3), (.86, -.02), (.62, .08), (.4, .34), (.3, .0)]
        inked(p, [soft([(cx + x * S, cy + (y * .9 + .05) * S) for x, y in T])], COL, LW * .75, (.1, .1))
    elif f == 4:
        stem(.1, .34, -.12)
        body(.4, .92, .1, INK, COL)
        rib(.1, .08, .84, 6)
    else:
        q = [(cx - .9 * S, cy - .34 * S), (cx - .46 * S, cy - .06 * S), (cx + .06 * S, cy + .14 * S), (cx + .5 * S, cy + .06 * S), (cx + .86 * S, cy - .28 * S)]
        p.stroke(q[:2], LW * 1.1, INK, press=[(0, 1), (.6, .7), (1, .7)], rough=.02, n=40)
        inked(p, [ribbon(q[1:], 36 + 7 * (v % 2), [(0, .1), (.3, .8), (.55, 1), (.8, .6), (1, 0)])], COL, LW * .9, tip=q[-1])
        p.stroke([(x, y - 5) for x, y in q[1:4]], 9, WHT, .3, .6, .03)
    return p


def leaf_end(f, v):
    """It lies: flat on the floor, seen from the side · dry, rolled up, two bits off it · the bits."""
    p = Page(230, 150, 790 + 10 * v + f, (115, 88))
    cx, cy = p.c
    m = 1
    at = lambda x, y: (cx + x * m, cy + y)
    if f == 0:
        p.stroke([at(-50, 2), at(-76, -8), at(-96, -20)], LW * 1.1, INK, press=[(0, .7), (1, 1)], rough=.02, n=30)
        inked(p, [soft([at(-56, 2), at(-22, -26), at(24, -30 - 6 * v), at(60, -14), at(90, -2), at(52, 14), at(0, 18), at(-34, 14)])], COL, LW, tip=at(90, -2))
        p.stroke([at(-48, 1), at(6, -5), at(62, -3)], 7, WHT, press=[(0, 1), (.6, .8), (1, .15)], rough=.03, n=40)
    elif f == 1:
        # rolled up like a boat, dark inside, a bit gone off its tip
        p.stroke([at(-50, -10), at(-66, -22), at(-70, -38)], LW, INK, press=[(0, .8), (1, 1)], rough=.02, n=30)
        inked(p, [soft([at(-56, -16), at(-34, -14), at(10, -16), at(44, -34), at(50, -16), at(30, 6), at(-6, 14), at(-40, 6)])], COL, LW * .92, tip=at(47, -34))
        p.poly(soft([at(-44, -11), at(-6, -9), at(34, -23), at(8, -1), at(-26, 1)]), INK)
        inked(p, [soft([at(74, -8), at(90, -15), at(96, -3), at(82, 4)])], COL, LW * .6)
    else:
        for x, y, w, h in ((-34, -4, 26, 13), (14, -14, 18, 11), (62, 0, 16, 9)) if v == 0 else ((-44, 0, 16, 10), (4, -8, 27, 13), (56, -12, 15, 10)):
            p.poly(soft([at(x - w * .6, y + 2), at(x - w * .1, y - h * .7), at(x + w * .6, y - h * .2), at(x + w * .1, y + h * .5)]), INK if w < 17 else COL)
    return p


# --- the puddle ------------------------------------------------------------------------------------------------

def splash(f, v):
    """He stamps in it (the foot comes down on the spot, up is up): two lips of water start out from under the shoe · the crown,
    its arms of different length, each with its drop · it is torn, only arms and drops · the drops come down round a flat ring ·
    the last of them."""
    p = Page(330, 250, 820 + 10 * v + f, (165, 200))
    A = 6.5
    w = Water(p, A, p.c, INK, COL, WHT)
    e = Water(p, A * .92, p.c, INK, COL, WHT)
    m = -1 if v == 1 else 1
    M = lambda *q: [(x * m, y) for x, y in q]
    big = v == 1
    if f == 0:
        w.arm(M((-8, 4), (-46, -4), (-74, -28)), 24, 28, 14, bead=11).arm(M((6, 4), (40, -2), (62, -20)), 24, 26, 13, bead=10)
        w.arm(M((-16, 2), (-34, -28)), 22, 11, bead=8)
        w.arm(M((-30, 6), (0, 8), (30, 6)), 14, 22, 14)
        w.ink(4, 19)
    elif f == 1:
        # the puddle itself, a flat lip of it on both sides
        for q, k in (((-122, -2), (-104, 9), (-66, 15), (-30, 17)), 15), (((44, 16), (84, 12), (112, 4), (122, -6)), 14):
            p.stroke([(p.c[0] + x, p.c[1] + y) for x, y in M(*q)], k, INK, press=[(0, .2), (.5, 1), (1, .3)], rough=.04)
        w.sheet(*M((-40, 8), (-52, -14), (-34, -26), (0, -20), (36, -27), (48, -13), (38, 8), (0, 13)))
        w.arm(M((-40, -10), (-72, -40), (-94, -70)), 30, 14, 10, bead=16).arm(M((-20, -16), (-34, -54), (-46, -92)), 28, 12, 9, bead=13)
        w.arm(M((10, -14), (18, -42), (20, -66)), 26, 12, 9, bead=12).arm(M((38, -10), (66, -46), (84, -82)), 30, 14, 10, bead=16)
        w.arm(M((42, -2), (84, -14), (106, -34)), 20, 10, 8, bead=10)
        if big:
            w.arm(M((-44, 0), (-88, -10), (-112, -30)), 20, 10, 8, bead=11)
        w.ink(5, 30)
        e.bead(*M((-4, -118)), 11, 1.3, -1.5).bead(*M((52, -122)), 9, 1.3, -1.2).bead(*M((-90, -116)), 8, 1.3, -2.0)
        e.ink(2, 10)
    elif f == 2:
        w.arm(M((-70, -40), (-92, -72), (-116, -96)), 11, 20, 12, bead=14).arm(M((-30, -64), (-42, -96)), 12, 13, bead=11)
        w.arm(M((62, -40), (86, -74), (112, -100)), 11, 19, 12, bead=13).arm(M((20, -56), (22, -84)), 11, 12, bead=10)
        w.arm(M((-58, 0), (-24, -10), (22, -9), (56, 1), (18, 11), (-26, 11), (-58, 0)), 13, 13, 13)
        w.ink(4, 19)
        e.bead(*M((-70, -128)), 9, 1.3, .8).bead(*M((58, -140)), 10, 1.3, -.8).bead(*M((-6, -146)), 8, 1.2, 1.5).bead(*M((124, -46)), 8, 1.4, .9)
        e.ink(2, 10)
    elif f == 3:
        for q, k in (((-84, 2), (-52, -9), (-6, -13), (30, -12)), 12), (((-50, 11), (-4, 15), (48, 11), (86, 0)), 13):
            p.stroke([(p.c[0] + x, p.c[1] + y) for x, y in M(*q)], k + 7, INK, press=[(0, .3), (.4, 1), (1, .3)], rough=.06)
            p.stroke([(p.c[0] + x, p.c[1] + y - 1) for x, y in M(*q)], k - 3, COL, press=[(0, .2), (.4, 1), (1, .2)], rough=.06)
        e.bead(*M((-120, -58)), 14, 1.3, 1.9).bead(*M((-52, -84)), 10, 1.4, 1.7).bead(*M((112, -62)), 13, 1.35, 1.2).bead(*M((44, -98)), 11, 1.35, 1.4).bead(*M((2, -56)), 8, 1.3, 1.6)
        e.ink(2.4, 13)
    else:
        for q in ((-106, 3), (-78, -7), (-40, -11)), ((30, 13), (72, 10), (106, -2)):
            p.stroke([(p.c[0] + x, p.c[1] + y) for x, y in M(*q)], 13, INK, press=[(0, .2), (.5, 1), (1, .2)], rough=.06)
        e.bead(*M((-112, -14)), 10, 1.4, 1.7).bead(*M((94, -26)), 9, 1.4, 1.4).bead(*M((14, -20)), 7, 1.4, 1.6)
        e.ink(2, 10)
    return p


# --- the electric ones -----------------------------------------------------------------------------------------

# A crack from the left edge to the right one, by hand: (along 0..1, off its way in px, how wide): the long flat stretches carry the
# weight and it is a hair where it doubles back. Then where a thin one leaves it: (at which corner, over dx, dy).
CRACKS = (
    (((0, 6, 0), (.23, -20, 21), (.19, 13, 9), (.6, -10, 25), (.53, 21, 9), (1, -8, 0)), (3, 52, -26)),
    (((0, -8, 0), (.34, 17, 24), (.28, -17, 9), (.56, 4, 20), (.52, -22, 9), (1, 8, 0)), (1, 46, 24)),
    (((0, 4, 0), (.16, -18, 17), (.13, 12, 9), (.62, -14, 27), (.55, 20, 10), (1, -2, 0)), (3, 50, -22)),
    (((0, 10, 0), (.42, -16, 25), (.35, 18, 10), (.7, -6, 21), (.65, 20, 9), (1, 4, 0)), (1, 44, -26)),
)


def bolt(p, K, w=1.0, lw=5.6, heart=.38, heavy=(2.0, 4.0)):
    """A crack along the corners of K: every stretch is a blade, the corners are cut hard, an end that is 0 wide is a point.
    Violet, a little heavier below, with a white heart where it is thick (0 = none)."""
    def lay(k, g, off, col):
        W = [(q[2] * w * k / 2 + g) if q[2] else 0 for q in K]
        N = []
        for i in range(len(K) - 1):
            (x0, y0, _), (x1, y1, _) = K[i], K[i + 1]
            l = math.hypot(x1 - x0, y1 - y0) or 1
            N.append((-(y1 - y0) / l, (x1 - x0) / l))
        for i, (nx, ny) in enumerate(N):
            (x0, y0, _), (x1, y1, _) = K[i], K[i + 1]
            a, b = W[i], W[i + 1]
            oa, ob = (off if a else (0, 0)), (off if b else (0, 0))
            o = [(x0 + nx * a + oa[0], y0 + ny * a + oa[1]), (x1 + nx * b + ob[0], y1 + ny * b + ob[1]), (x1 - nx * b + ob[0], y1 - ny * b + ob[1]), (x0 - nx * a + oa[0], y0 - ny * a + oa[1])]
            if i:
                # the corner itself: cut a little short of where the two edges would meet
                mx, my = N[i - 1]
                k = max(.2, math.hypot(nx + mx, ny + my))
                k = min(1.3, 2 / k) / k
                for s in (1, -1):
                    p.poly([(x + off[0], y + off[1]) for x, y in ((x0, y0), (x0 + nx * a * s, y0 + ny * a * s), (x0 + (nx + mx) * a * s * k, y0 + (ny + my) * a * s * k), (x0 + mx * a * s, y0 + my * a * s))], col)
            p.poly(o, col)
    lay(1, lw, heavy, COL)
    lay(1, lw, (0, 0), COL)
    if heart:
        lay(heart, 0, (0, 0), WHT)


def crack(f, v):
    """It jumps from one spot of his way to the next (a strip, its head is where he is): a hard kinked one with a white heart ·
    the next moment it takes another way, thin · bits of it."""
    p = Page(330, 110, 860 + 10 * v + f, (165, 55), 50)
    y = 53
    if f < 2:
        K, (c, dx, dy) = CRACKS[(v + 2 * f) % 4]
        s = 1 if f == 0 else -1
        Q = [(14 + x * 302, y + o * s, g) for x, o, g in K]
        if f == 0:
            x, z = Q[c][:2]
            bolt(p, [(x, z, 9), (x + dx * .6, z + dy * .24, 6), (x + dx * .44, z + dy * .56, 4), (x + dx, z + dy, 0)], 1, 2, 0)
        if f == 0:
            bolt(p, Q, 1.12)
        else:
            bolt(p, Q, .56, 4, .42, (1.4, 2.6))
    else:
        K, _ = CRACKS[v]
        Q = [(14 + x * 302, y - o * .9, g) for x, o, g in K]
        for i, t0, t1 in ((0, .3, .95), (2, .1, .56), (4, .1, .5)) if v % 2 == 0 else ((0, .5, 1), (2, .5, 1), (4, .3, .8)):
            (x0, y0, _), (x1, y1, _) = Q[i], Q[i + 1]
            a, b = (x0 + (x1 - x0) * t0, y0 + (y1 - y0) * t0), (x0 + (x1 - x0) * t1, y0 + (y1 - y0) * t1)
            bolt(p, [(*a, 0), ((a[0] + 2 * b[0]) / 3, (a[1] + 2 * b[1]) / 3 - 3, 8), (*b, 0)], 1, 1.6, 0, (0, 0))
    return p


FORKS = (      # round his heel: the ways it jumps out behind him, corner by corner (up is up, he goes to +x)
    (((6, 4, 0), (-42, -26, 25), (-26, -40, 12), (-104, -84, 0)), ((6, 6, 0), (-54, 6, 17), (-44, -7, 9), (-116, 2, 0))),
    (((8, 4, 0), (-24, -46, 24), (-4, -54, 12), (-52, -116, 0)), ((6, 6, 0), (-54, -10, 18), (-44, 3, 9), (-120, -20, 0))),
    (((6, 6, 0), (-60, -4, 25), (-48, 9, 12), (-124, -8, 0)), ((6, 2, 0), (-30, -42, 18), (-14, -50, 9), (-66, -100, 0))),
)


def fork(f, v):
    """Out of the ground under his heel: two crooked fingers, one of them the long one · another two, thinner."""
    p = Page(200, 190, 910 + 10 * v + f, (160, 145))
    x, y = p.c
    k = (1, .84)[f]
    A, B = [[(x + a * k, y + b * k, g) for a, b, g in K] for K in FORKS[(v + f) % 3]]
    if f == 0:
        bolt(p, B, .95, 4)
        bolt(p, A, 1.05, 4.6)
    else:
        bolt(p, B, .5, 3, 0)
        bolt(p, A, .56, 3.2, .36, (1.4, 2.6))
    return p


# --- where a copy of him goes out -------------------------------------------------------------------------------

FLECK = (      # flicks of a small brush, thrown off a spot: (which way, from, to, how wide); most of it goes one way
    ((-1.1, 26, 96, 24), (-.45, 40, 80, 13), (.3, 30, 74, 19), (2.5, 28, 84, 20), (-2.6, 44, 74, 12)),
    ((-1.9, 28, 92, 22), (-2.7, 38, 76, 13), (-.5, 28, 80, 20), (1.2, 30, 70, 17), (.4, 46, 82, 12)),
    ((-.8, 26, 90, 23), (-1.6, 42, 84, 13), (3.0, 30, 86, 20), (1.7, 30, 66, 16), (2.3, 48, 78, 11)),
)


def fleck(f, v):
    """It goes out in a spatter of its own colour: a dab dragged one way · flicks off it, no two alike · further, only their
    ends · dots."""
    p = Page(270, 270, 940 + 10 * v + f)
    c = p.c
    F = FLECK[v]
    if f == 0:
        a = F[0][0]
        p.stroke([polar(c, a + math.pi, 30), c, polar(c, a, 62)], 46, COL, press=[(0, .3), (.3, 1), (.7, .6), (1, .1)], rough=.03)
        p.stroke([polar(c, F[3][0] + math.pi, 10), polar(c, F[3][0], 54)], 24, COL, .3, .6, .03)
    elif f == 1:
        for a, r0, r1, w in F:
            p.drop(polar(c, a, r1), a, r1 - r0, w * 1.1, COL)
    elif f == 2:
        for i, (a, r0, r1, w) in enumerate(F):
            if i % 2 == 0:
                p.drop(polar(c, a, r1 * 1.2), a, (r1 - r0) * .62, w * .86, COL)
            else:
                p.blot(polar(c, a, r1 * 1.12), w * .36, COL, .12)
    else:
        for i, k in ((0, .38), (1, .3), (3, .3)):
            a, _, r1, w = F[i]
            p.blot(polar(c, a + .05, r1 * 1.28), w * k, COL, .12)
    return p


BOOK = {                                             # name: (drawing, frames, hands, strip?)
    "paw": (lambda f, v: small(paw(f, v), .85), 4, 3, False),
    "leaf": (leaf, 6, 2, False),
    "leafend": (lambda f, v: small(leaf_end(f, v), .85), 3, 2, False),
    "splash": (splash, 5, 2, False),
    "crack": (crack, 3, 4, True),
    "fork": (lambda f, v: small(fork(f, v), .85), 2, 3, False),
    "fleck": (lambda f, v: small(fleck(f, v), .7), 4, 2, False),
}
