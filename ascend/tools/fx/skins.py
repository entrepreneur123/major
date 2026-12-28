"""WHAT HE LEAVES BEHIND AS HE WALKS (the skins of that place, src/game/walk_trail.gd): a cat's paw, leaves, the splash of a
puddle, electric cracks, notes, hearts, ducklings ..., the flecks a copy of him goes out in; and the tongue of fire of the body and
the shoes that burn (skin_body.gd, skin_shoes.gd). They are seen about 20 px across, so each one is a silhouette first: few parts, a
heavy line, one colour, and nothing that would close up when it is that small."""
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


# --- dust ---------------------------------------------------------------------------------------------------------

def dust(f, v):
    """Kicked up behind his heel (he goes to +x, the floor is the spot's own height): a low burst · the cloud · it lifts off, torn
    in two · a last flat wisp of each."""
    p = Page(260, 200, (1003, 1011)[v] + f, (170, 160))
    x0, y0 = p.c
    if f == 0:
        inked(p, [soft([(x0 + x, y0 + y) for x, y in ((6, 2), (-4, -16), (-24, -20), (-34, -38), (-50, -22), (-78, -26), (-66, -8), (-88, 2), (-40, 6))])], COL, 8, tip=(x0 + 6, y0 + 2))
    elif f == 1:
        p.cloud((x0 - 52, y0 - 36), 50, 6, COL, 7.5, .76)
    elif f == 2:
        p.cloud((x0 - 96, y0 - 36 - 12 * v), 27, 5, COL, 7, .72, False)
        p.cloud((x0 - 40, y0 - 52 + 12 * v), 37, 5, COL, 7, .72)
    else:
        for x, y, w, h in ((-46, -66, 25, 8), (-108, -52, 15, 6)):
            o = soft([(x0 + x + a * w, y0 + y - 8 * v + b * h) for a, b in ((1, .1), (.66, -.7), (.16, -.62), (-.2, -1), (-.74, -.62), (-1, .16), (-.6, .8), (-.1, .42), (.5, .86))])
            inked(p, [o], WHT, 7.5)
    return p


# --- notes --------------------------------------------------------------------------------------------------------

def note(f, v):
    """A note that hums its way up: leaning left · leaning right · it goes off, three ticks round nothing. Three of them: one
    with a flag, a pair under a beam, one with two flags."""
    p = Page(230, 230, 1040 + 10 * v + f)
    cx, cy = p.c
    if f == 2:
        for a, r0, r1 in ((-2.2, 26, 62), (-.7, 30, 72), (.6, 26, 58), (2.5, 28, 66)):
            p.dash(a + .2 * v, r0, r1, 20, INK, head=.3, tail=.7)
            p.dash(a + .2 * v, r0 + 6, r1 - 8, 9, COL, head=.3, tail=.7)
        return p
    t = (-.2, .16)[f]
    ca, sa = math.cos(t), math.sin(t)
    at = lambda x, y: (cx + x * ca - y * sa, cy + x * sa + y * ca)

    def head(x, y):
        a = np.linspace(0, TAU, 26, endpoint=False)
        return [at(x + math.cos(u) * 27 * .92 - math.sin(u) * 19 * -.38, y + math.cos(u) * 27 * -.38 + math.sin(u) * 19 * .92) for u in a]
    lw = 9.5
    if v == 1:
        parts = [head(-50, 48), head(38, 36), [at(x, y) for x, y in ((-38, 46), (-26, 46), (-26, -46), (-38, -46))], [at(x, y) for x, y in ((50, 34), (62, 34), (62, -58), (50, -58))],
                 [at(x, y) for x, y in ((-38, -62), (12, -68), (62, -76), (62, -46), (12, -38), (-38, -32))]]
    else:
        parts = [head(-26, 52), [at(x, y) for x, y in ((-14, 50), (-1, 50), (-1, -76), (-14, -76))]]
        for q in range(1 if v == 0 else 2):
            d = 30 * q
            parts.append(soft([at(x, y + d) for x, y in ((-10, -78), (4, -62), (30, -46), (44, -22), (36, 2), (30, -14), (10, -34), (-10, -40))]))
    inked(p, parts, COL, lw)
    hx, hy = (-50, 48) if v == 1 else (-26, 52)
    p.stroke([at(hx - 14, hy + 2), at(hx - 6, hy - 8), at(hx + 6, hy - 10)], 7, WHT, .4, .5, .03, n=30)
    return p


# --- soap ---------------------------------------------------------------------------------------------------------

def bubble(f, v):
    """A soap bubble: it wobbles wide · round · tall · it bursts, bits of its skin where it stood · drops."""
    p = Page(230, 230, 1080 + 10 * v + f)
    c = p.c
    if f < 3:
        sx, sy = ((1.1, .92), (1, 1), (.93, 1.08))[f]
        o = lambda k, dx=0.0, dy=0.0: [(c[0] + dx + math.cos(a) * 84 * k * sx, c[1] + dy + math.sin(a) * 84 * k * sy) for a in np.linspace(0, TAU, 64, endpoint=False)]
        p.poly(o(1.06, 1.5, 2.5), INK)
        p.poly(o(1.03), INK)
        p.poly(o(.93), COL)
        p.poly(o(.76, 7, -8), WHT)
        # the window that is mirrored in it, and the light that comes round from below
        p.stroke([(c[0] - 46 * sx, c[1] - 8 * sy), (c[0] - 40 * sx, c[1] - 34 * sy), (c[0] - 16 * sx, c[1] - 50 * sy)], 17, COL, .3, .4, .02, n=40)
        p.blot((c[0] - 50 * sx, c[1] + 14 * sy), 7, COL, .05)
    else:
        n = 7 if f == 3 else 5
        for i in range(n):
            a = TAU * (i + .3 * v) / n + p.rng.uniform(-.15, .15)
            if f == 3:
                p.stroke(ring_pts(c, 86, math.degrees(a) - 15, math.degrees(a) + 13, n=5), 15, INK, .4, .5, .04, n=30)
                p.stroke(ring_pts(c, 86, math.degrees(a) - 10, math.degrees(a) + 8, n=5), 6, COL, .4, .5, .04, n=30)
            else:
                p.blot(polar(c, a, 96), 9 if i % 2 else 6, INK, .08)
    return p


# --- hearts -------------------------------------------------------------------------------------------------------

HEART = ((0, 74), (-34, 44), (-74, 8), (-80, -34), (-50, -66), (-16, -56), (0, -30), (16, -56), (50, -66), (80, -34), (74, 8), (34, 44))


def heart_pts(c, k, t=0.0, sx=1.0, sy=1.0):
    ca, sa = math.cos(t), math.sin(t)
    o = curve(list(HEART) + [HEART[0]], 90)
    # the notch and the point stay sharp: each half by itself
    L = curve([HEART[0]] + list(HEART[1:6]) + [HEART[6]], 50)
    R = curve([HEART[6]] + list(HEART[7:]) + [HEART[0]], 50)
    o = np.vstack([L, R[1:-1]])
    return [(c[0] + (x * sx * ca - y * sy * sa) * k, c[1] + (x * sx * sa + y * sy * ca) * k) for x, y in o]


def heart(f, v):
    """A heart that beats on its way up: drawn in · blown up · between the two · it breaks in half."""
    p = Page(230, 230, 1110 + 10 * v + f)
    c = p.c
    t = (-.16, .2)[v]
    if f < 3:
        k, sx, sy = ((.84, .94, 1.06), (1.06, 1.04, .97), (.95, 1, 1))[f]
        inked(p, [heart_pts(c, k, t, sx, sy)], COL, 10, tip=heart_pts(c, k, t, sx, sy)[0])
        q = [(-50, -8), (-52, -32), (-34, -46)]
        ca, sa = math.cos(t), math.sin(t)
        p.stroke([(c[0] + (x * ca - y * sa) * k, c[1] + (x * sa + y * ca) * k) for x, y in q], 15, WHT, .4, .5, .02, n=40)
        return p
    crack = [(0, -30), (-13, -10), (9, 8), (-9, 30), (3, 48), (0, 74)]
    L = [tuple(q) for q in curve([HEART[0]] + list(HEART[1:6]) + [HEART[6]], 40)]
    R = [tuple(q) for q in curve([HEART[6]] + list(HEART[7:]) + [HEART[0]], 40)]
    for half, dx, a in ((L[:-1] + crack[:-1], -17, -.24), (R + crack[::-1][1:-1], 17, .24)):
        ca, sa = math.cos(t + a), math.sin(t + a)
        inked(p, [[(c[0] + dx + (x * ca - y * sa) * .8, c[1] + (x * sa + y * ca) * .8) for x, y in half]], COL, 9)
    return p


# --- petals -------------------------------------------------------------------------------------------------------

def petal(f, v):
    """One petal over and over: flat to us, a notch in its tip and a pale foot · it tips, the far half in shade · its edge, a
    bent sliver · its pale back · its edge again, bowed the other way."""
    p = Page(230, 200, 1140 + 10 * v + f)
    cx, cy = p.c
    at = lambda x, y: (cx + x, cy + y)
    P = lambda k, bend=0.0: soft([at(x, y * k + bend * math.cos(x / 60)) for x, y in ((-86, 0), (-52, -26), (0, -52), (48, -50), (84, -24), (66, -4), (86, 20), (46, 48), (-4, 48), (-54, 24))])
    if f in (0, 1, 3):
        k = (1, .66, .84)[(0, 1, 3).index(f)]
        inked(p, [P(k, (0, -10, 8)[(0, 1, 3).index(f)])], COL if f != 3 else WHT, 10)
        if f == 1:
            p.poly(soft([at(x, y * k - 8) for x, y in ((-70, 6), (-10, 6), (58, 4), (76, 20), (42, 42), (-4, 42), (-50, 22))]), WHT)
        elif f == 0:
            p.stroke([at(-76, 0), at(-46, 0), at(-8, -4)], 22, WHT, press=[(0, .5), (.4, 1), (1, .1)], rough=.04, n=40)
            for a, b in (((-30, -10), (30, -26)), ((-26, 8), (36, 20))):
                p.stroke([at(*a), at((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - 2), at(*b)], 6, WHT, .3, .7, .03, n=30)
        else:
            p.stroke([at(-72, 4), at(-20, 8), at(34, 2)], 9, COL, press=[(0, 1), (1, .1)], rough=.04, n=40)
    else:
        s = 1 if f == 2 else -1
        q = [at(-84, 22 * s), at(-34, -8 * s), at(20, -14 * s), at(82, 20 * s)]
        inked(p, [ribbon(q, 30, [(0, .1), (.35, .8), (.65, 1), (1, .35)])], COL, 9, tip=q[0])
    return p


# --- snow ---------------------------------------------------------------------------------------------------------

SNOW = (       # one arm out of the middle: strokes (from, to) in polar steps along and beside the arm, then whether its heart is closed
    (((0, 0), (84, 0)), ((44, 0), (66, 24)), ((44, 0), (66, -24))),
    (((0, 0), (78, 0)), ((30, 0), (48, 20)), ((30, 0), (48, -20)), ((58, 0), (76, 17)), ((58, 0), (76, -17))),
    (((0, 0), (70, 0)), ((40, 17), (40, -17)), ((66, 9), (66, -9))),
)


def snow(f, v):
    """A crystal, no two of the three alike: sharp · turned a little, its arms shorter · melting, only what is left of the arms."""
    p = Page(220, 220, 1170 + 10 * v + f)
    c = p.c
    rot, k = ((.1, 1.0), (.3, .9), (.42, .8))[f]
    L = []
    for i in range(6):
        a = rot + TAU * i / 6
        ca, sa = math.cos(a), math.sin(a)
        for (x0, y0), (x1, y1) in SNOW[v]:
            if f == 2:
                if (i + v) % 2 or y0 != y1 or x0:
                    continue
                x0, x1 = 40, 66
            L.append([(c[0] + (x * ca - y * sa) * k, c[1] + (x * sa + y * ca) * k) for x, y in ((x0, y0), ((x0 + x1) / 2, (y0 + y1) / 2), (x1, y1))])
    for w, col, off in ((23, INK, (2, 3)), (23, INK, (0, 0)), (10.5, COL, (0, 0))):
        for q in L:
            p.stroke([(x + off[0], y + off[1]) for x, y in q], w, col, press=[(0, .9), (1, .9)], rough=.02, n=24)
            for x, y in (q[0], q[-1]):
                p.blot((x + off[0], y + off[1]), w * .45, col, .03)
    if f < 2:
        p.blot(c, 12, WHT, .04)
    return p


# --- the brush ----------------------------------------------------------------------------------------------------

def swipe(f, v):
    """One pull of a wide brush along his way (a strip, its head is where he is): wet and full · the hairs show, the end is torn ·
    only what soaked in: three lanes with gaps."""
    p = Page(330, 110, 1200 + 10 * v + f, (165, 55), 50)
    y = 55
    s = 1 if v == 0 else -1
    if f < 2:
        q = [(10, y + 5 * s), (90, y - 4 * s), (200, y + 3 * s), (320, y - 2 * s)]
        p.stroke(q, (78, 70)[f], COL, press=[(0, .42), (.14, .8), (.5, 1), (.86, .96), (1, .66)] if f == 0 else [(0, .3), (.2, .7), (.6, .95), (1, .6)], rough=.05, n=120)
        # hairs that ran dry, from the tail on; a wet edge below
        for i in range((5, 11)[f]):
            z = p.rng.uniform(-28, 28)
            a, b = p.rng.uniform(14, 90), p.rng.uniform(100, (170, 290)[f])
            p.stroke([(a, y + z), ((a + b) / 2, y + z * 1.03 - 2 * s), (b, y + z)], p.rng.uniform(3, 6.5), OFF, .3, .7, .1, n=40)
        p.stroke([(60, y + 27), (170, y + 32), (300, y + 26)], (9, 6)[f], INK, .3, .5, .06, n=60)
        for x, z, r in ((22, -26, 5), (44, 34, 4)):
            p.blot((x, y + z * s), r, COL, .1)
    else:
        for z, a, b, w in ((-22, 60, 180, 13), (-20, 210, 300, 11), (2, 24, 120, 9), (4, 150, 312, 15), (25, 80, 160, 9), (24, 200, 270, 11)):
            p.stroke([(a, y + z * s), ((a + b) / 2, y + z * s - 3), (b, y + z * s)], w, COL, .3, .6, .08, n=40)
    return p


# --- paper --------------------------------------------------------------------------------------------------------

def plane(f, v):
    """A paper plane from the side, nose to +x: level · the nose up · the nose down · it has landed on its nose, crumpled."""
    p = Page(260, 190, 1230 + 10 * v + f)
    cx, cy = p.c
    t = (0, -.26, .3, .5)[f]
    ca, sa = math.cos(t), math.sin(t)
    at = lambda x, y: (cx + x * ca - y * sa, cy + x * sa + y * ca)
    lw = 9
    nose = at(98, 6) if f < 3 else at(70, 14)
    if f < 3:
        # the keel hangs under the wings; the far wing first
        inked(p, [[nose, at(-70, -52), at(-30, 2)]], WHT, lw, tip=nose)
        inked(p, [[nose, at(-46, 8), at(-34, 46), at(-6, 26)]], COL, lw, tip=nose)
        inked(p, [[nose, at(-92, -22), at(-44, 10)]], WHT, lw, tip=nose)
        p.stroke([at(-40, 6), at(20, 5), at(76, 5)], 5, INK, .2, .7, .03, n=40)
    else:
        inked(p, [[nose, at(26, 6), at(-72, -50), at(-40, 0)]], WHT, lw, tip=at(-72, -50))
        inked(p, [[nose, at(30, 14), at(-50, 14), at(-34, 44), at(8, 34)]], COL, lw)
        inked(p, [[nose, at(34, -2), at(20, 12), at(-92, -14), at(-44, 16), at(20, 24)]], WHT, lw, tip=at(-92, -14))
    return p


def bill(f, v):
    """A bank note in the air: flat, bent like a sail, its ring and its two corners · it tips · its edge, an S · its plain back."""
    p = Page(250, 200, 1260 + 10 * v + f)
    cx, cy = p.c
    s = 1 if v == 0 else -1

    def sheet(h, bow, k=1.0, x=88):
        n = 24
        u = np.linspace(-1, 1, n)
        b = bow * np.sin(u * math.pi * .9) * s
        top = np.c_[cx + u * x, cy - h + b]
        bot = np.c_[cx + u * x * k, cy + h + b]
        return top, bot
    if f == 2:
        q = [(cx - 90, cy + 20 * s), (cx - 40, cy - 16 * s), (cx + 36, cy + 14 * s), (cx + 90, cy - 20 * s)]
        inked(p, [ribbon(q, 17, [(0, .8), (.5, 1), (1, .8)])], COL, 9)
        return p
    h, bow, k = ((42, 13, .96), (26, -15, .86), (36, -10, 1.04))[(0, 1, 3).index(f)]
    a, b = sheet(h, bow, k)
    inked(p, [np.vstack([a, b[::-1]])], COL, 9.5)
    if f == 3:
        return p
    e = h * .74
    mid = lambda u, z: (cx + u * 88, cy + z + bow * math.sin(u * math.pi * .9) * s)
    p.poly([mid(math.cos(q) * .3, math.sin(q) * e * .84) for q in np.linspace(0, TAU, 30, endpoint=False)], WHT)
    p.stroke([mid(0, -e * .4), mid(0, 0), mid(0, e * .4)], 10, INK, .3, .3, .02, n=20)
    for u in (-.72, .72):
        p.poly([mid(u - .09, -e * .5), mid(u + .09, -e * .5), mid(u + .09, e * .5), mid(u - .09, e * .5)], WHT)
    return p


# --- fire that is not hot --------------------------------------------------------------------------------------------

LICK = (       # the edge of a tongue of fire from its foot up and down again; its foot is at (0, 0), up is up
    ((-26, 2), (-34, -26), (-22, -50), (-30, -78), (-8, -112), (-6, -84), (14, -66), (20, -40), (34, -52), (32, -18), (20, 4)),
    ((-24, 4), (-30, -22), (-38, -48), (-18, -62), (-14, -98), (10, -124), (4, -92), (24, -70), (18, -44), (32, -20), (22, 4)),
    ((-22, 4), (-34, -30), (-26, -44), (-34, -66), (-10, -80), (2, -106), (14, -76), (32, -82), (24, -50), (34, -24), (22, 2)),
    ((-24, 2), (-28, -30), (-14, -54), (-24, -74), (0, -118), (0, -88), (22, -74), (14, -50), (30, -36), (30, -16), (20, 4)),
)


def lick(f, v):
    """A tongue of fire that stands on a spot (up is up): four that follow each other, the tip never where it was."""
    p = Page(180, 200, 1290 + f, (90, 160))
    cx, cy = p.c
    P = LICK[f]
    o = soft([(cx + x, cy + y) for x, y in P], 160)
    top = min(o, key=lambda q: q[1])
    inked(p, [o], COL, 8, tip=tuple(top))
    p.poly(soft([(cx + x * .5 + 1, cy + y * .52 - 4) for x, y in P]), WHT)
    return p


def wisp(f, v):
    """A ghost light that comes along behind him, with a face (he goes to +x): four drawings of its fire, on the third it blinks ·
    it goes out: a ring of smoke and two sparks."""
    p = Page(230, 250, 1300 + 10 * v + f, (115, 150))
    cx, cy = p.c
    if f == 4:
        p.stroke(ring_pts((cx, cy - 10), 44, 200, 500, .8), 17, INK, .3, .6, .05, n=70)
        p.stroke(ring_pts((cx, cy - 10), 44, 215, 480, .8), 6, COL, .3, .6, .05, n=70)
        for x, y, r in ((-30, -70, 9), (26, -86, 7)):
            p.blot((cx + x, cy + y), r, INK, .1)
        return p
    a, b = ((-22, -8), (-34, 4), (-18, 6), (-40, -6))[f]
    o = soft([(cx + x, cy + y) for x, y in ((0, 58), (44, 44), (62, 6), (50, -34), (26, -52), (14, -78 + b), (-24 + a * .4, -112 + b), (-20 + a * .2, -82), (-46 + a * .5, -74 + b), (-48, -40), (-62, -2), (-46, 42))], 170)
    inked(p, [o], COL, 10.5, tip=(cx - 24 + a * .4, cy - 112 + b))
    p.poly(soft([(cx + x, cy + y) for x, y in ((2, 46), (36, 34), (48, 6), (36, -26), (4, -40), (-28, -26), (-42, 4), (-30, 34))]), WHT)
    if f == 2:
        for x in (8, 32):
            p.stroke([(cx + x - 9, cy + 2), (cx + x, cy + 6), (cx + x + 9, cy + 2)], 7, INK, .3, .3, .02, n=20)
    else:
        for x in (8, 32):
            p.blot((cx + x, cy), 7.5, INK, .03, 1.35)
    p.stroke([(cx + 13, cy + 22), (cx + 21, cy + 27), (cx + 29, cy + 21)], 6, INK, .3, .3, .02, n=20)
    return p


# --- ducklings --------------------------------------------------------------------------------------------------------

def duck(f, v):
    """A duckling on its way (to +x, its feet on the spot): left foot, right foot, each with a wobble and the wing up or down ·
    a little hop, the beak open · it sits down and tucks in · gone: three feathers."""
    p = Page(280, 270, 1330 + 10 * v + f, (126, 238))
    cx, cy = p.c
    if f == 4:
        for x, y, a in ((-40, -40, .5), (10, -84, -.6), (46, -34, 1.9)):
            q = [polar((cx + x, cy + y), a + math.pi, 20), (cx + x, cy + y - 5), polar((cx + x, cy + y), a, 22)]
            inked(p, [ribbon(q, 20, [(0, .2), (.5, 1), (1, .1)])], COL, 7)
        return p
    t, up, dy = ((-.08, 0, 0), (.09, 0, -4), (0, 1, -26), (.02, 0, 30))[f]
    ca, sa = math.cos(t), math.sin(t)
    at = lambda x, y: (cx + x * ca - (y - 14) * sa, cy + dy + x * sa + (y - 14) * ca)
    lw = 10
    # feet (ink: there is no orange in this game's hero)
    if f < 3:
        for x, fx, fy in ((-14, (-34, -2, -26)[f], (0, -12, 4)[f]), (12, (22, 4, 24)[f], (-12, 0, 8)[f])):
            p.stroke([at(x, -34), (cx + fx - 4, cy + dy + fy - 14), (cx + fx, cy + dy + fy)], 9, INK, press=[(0, 1), (1, 1)], rough=.02, n=20)
            p.stroke([(cx + fx - 6, cy + dy + fy), (cx + fx + 8, cy + dy + fy), (cx + fx + 22, cy + dy + fy + 1)], 10, INK, press=[(0, .8), (1, .8)], rough=.02, n=20)
    body = soft([at(x, y) for x, y in ((-86, -86), (-66, -72), (-30, -84), (10, -86), (44, -66), (46, -38), (14, -22), (-34, -24), (-66, -46))])
    head = soft([at(x, y) for x, y in ((44, -164), (74, -148), (80, -118), (62, -92), (32, -86), (8, -102), (4, -134), (20, -158))])
    inked(p, [body, head], COL, lw)
    # the beak, white
    if f == 2:
        inked(p, [soft([at(76, -136), at(100, -146), at(116, -138), at(98, -126), at(78, -122)])], WHT, 8)
        inked(p, [soft([at(76, -116), at(94, -114), at(104, -106), at(88, -102), at(72, -106)])], WHT, 8)
    else:
        inked(p, [soft([at(76, -130), at(98, -128), at(118, -118), at(100, -108), at(74, -110)])], WHT, 8)
    # the tuft, the eye, the wing
    p.stroke([at(34, -160), at(26, -176), at(12, -182)], 8, INK, .2, .6, .03, n=24)
    if f == 3:
        p.stroke([at(44, -124), at(52, -119), at(60, -125)], 7, INK, .3, .3, .02, n=20)
    else:
        p.blot(at(52, -128), 8, INK, .03, 1.2)
    w = ((-44, -62), (-16, -72), (16, -58), (-6, -42), (-34, -42)) if not up else ((-6, -58), (-40, -92), (-60, -124), (-24, -112), (12, -76))
    inked(p, [soft([at(x, y) for x, y in w])], WHT if up else COL, 7)
    return p


# --- fireworks ----------------------------------------------------------------------------------------------------------

def firework(f, v):
    """It climbs, a streak with a fat head · it goes off: a small hard star · it opens: arms, no two as long, a drop at each end ·
    only the drops, further out, falling · the last of them go out."""
    p = Page(300, 300, 1360 + 10 * v + f)
    c = p.c
    n = 9
    R = np.random.default_rng(77 + v)
    A = [TAU * (i + R.uniform(-.2, .2)) / n - .3 for i in range(n)]
    L = [R.uniform(.78, 1.12) for _ in range(n)]
    if f == 0:
        p.stroke([(c[0] - 4, c[1] + 120), (c[0] + 5, c[1] + 60), (c[0], c[1] + 6)], 27, INK, press=[(0, .1), (.7, .6), (1, 1)], rough=.05, n=60)
        p.stroke([(c[0] - 1, c[1] + 84), (c[0] + 4, c[1] + 50), (c[0], c[1] + 7)], 13, COL, press=[(0, .1), (.7, .6), (1, 1)], rough=.05, n=60)
        p.blot(c, 15, INK, .05)
        p.blot(c, 8, WHT, .05)
    elif f == 1:
        p.flare(c, 74, n, COL, .46, 9, INK, 0, .2, .2)
        p.blot(c, 24, WHT, .1)
    elif f == 2:
        for w, col, g in ((25, INK, 0), (12, COL, 6)):
            for a, l in zip(A, L):
                r0, r1 = 34 + g, 104 * l - g * .4
                p.stroke([polar(c, a, r0), polar(c, a, (r0 + r1) / 2), (polar(c, a, r1)[0], polar(c, a, r1)[1] + 5)], w, col, press=[(0, .15), (.6, .55), (.9, 1), (1, .9)], rough=.03, n=36)
        for i, a in enumerate(A):
            if i % 2 == 0:
                q = polar(c, a, 104 * L[i] - 9)
                p.blot((q[0], q[1] + 4), 4.6, WHT, .04)
        p.flare(c, 26, 5, WHT, .5, 6, INK)
    else:
        for i, (a, l) in enumerate(zip(A, L)):
            if f == 4 and i % 2:
                continue
            # it falls: the tail points back up along the way it came
            x, y = polar(c, a, (112, 118)[f - 3] * l)
            y += (12, 26)[f - 3]
            to = math.atan2(math.sin(a) + (.5, 1.1)[f - 3], math.cos(a))
            ln, w = ((40, 17), (22, 12))[f - 3]
            p.drop((x, y), to, ln * l, w, COL if i % 3 else WHT, INK, 6)
    return p


BOOK = {                                             # name: (drawing, frames, hands, strip?). In the picture of the cards each is called t_<name>
    "paw": (lambda f, v: small(paw(f, v), .75), 4, 3, False),
    "leaf": (lambda f, v: small(leaf(f, v), .8), 6, 2, False),
    "leafend": (lambda f, v: small(leaf_end(f, v), .75), 3, 2, False),
    "splash": (lambda f, v: small(splash(f, v), .8), 5, 2, False),
    "crack": (lambda f, v: small(crack(f, v), .8), 3, 4, True),
    "fork": (lambda f, v: small(fork(f, v), .75), 2, 3, False),
    "fleck": (lambda f, v: small(fleck(f, v), .7), 4, 2, False),
    "dust": (lambda f, v: small(dust(f, v), .68), 4, 2, False),
    "note": (lambda f, v: small(note(f, v), .68), 3, 3, False),
    "bubble": (lambda f, v: small(bubble(f, v), .68), 5, 1, False),
    "heart": (lambda f, v: small(heart(f, v), .68), 4, 2, False),
    "petal": (lambda f, v: small(petal(f, v), .66), 5, 1, False),
    "snow": (lambda f, v: small(snow(f, v), .68), 3, 3, False),
    "swipe": (lambda f, v: small(swipe(f, v), .8), 3, 2, True),
    "plane": (lambda f, v: small(plane(f, v), .68), 4, 1, False),
    "bill": (lambda f, v: small(bill(f, v), .66), 4, 2, False),
    "lick": (lambda f, v: small(lick(f, v), .68), 4, 1, False),
    "wisp": (lambda f, v: small(wisp(f, v), .68), 5, 1, False),
    "duck": (lambda f, v: small(duck(f, v), .68), 5, 1, False),
    "firework": (lambda f, v: small(firework(f, v), .66), 5, 1, False),
}
