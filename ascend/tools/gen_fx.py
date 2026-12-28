#!/usr/bin/env python3
"""gen_fx.py [book ...]     draws the effect books and packs each into one picture for the game.

    tools/fx/base.py          the drawings every job shares                -> assets/fx/base.png + src/fx/base.gd
    tools/fx/toys.py          the playthings of the augments               -> assets/fx/toys.png + src/fx/toys.gd
    tools/fx/cards.py         the scenes on the ordinary cards; with them tools/fx/skins.py, what the hero leaves behind
                              as he walks (every hero's books have it)   -> assets/fx/cards.png + src/fx/cards.gd
    tools/fx/meta.py          coins, gems and the account's small pictures -> assets/fx/meta.png + src/fx/meta.gd
    tools/fx/home.py          what only the home screen draws             -> assets/fx/home.png + src/fx/home.gd
    tools/fx/foes/f_*.py      every enemy, and what it throws              -> assets/fx/foes.png + src/fx/foes.gd
    tools/fx/jobs/<job>.py    what only this job draws (its hit, its blade) -> assets/fx/<job>.png + src/fx/<job>.gd
    tools/fx/kit/k_<job>.py   the pictures on its buttons and its cards       -> the same book

A book is a python file with BOOK = {"name": (drawing(frame, hand) -> Page, frames, hands, strip?)}.
  frames  the drawings of one play-through, in order        hands  how many different versions there are
  strip   False: a picture put on a spot (Brush.stamp)      True: a stroke laid along a path (Brush.lay / arc / line)
Everything is seeded: the same source gives the same picture. Needs python3 with numpy and Pillow.
After a run let Godot import the pictures once:  godot --headless --path . --import
"""
import importlib, math, os, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [os.path.join(HERE, "fx"), os.path.join(HERE, "fx", "jobs"), os.path.join(HERE, "fx", "kit"), os.path.join(HERE, "fx", "foes")]
KEEP = 0.75                                        # kept at this share of the size it is drawn at (the shader pulls the edge tight again)
SHARED = ("base", "toys", "prisms", "cards", "foes", "meta", "home")
GAP = 6                                            # empty px round every drawing: the small mip levels must not mix neighbours
IC_MAX = 1.18                                      # a button's picture: how far from its middle it may reach (the ring lies at about 1.24)
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/fx/%s.png"

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/normal_map=2
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=3
process/fix_alpha_border=false
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/size_limit=0
detect_3d/compress_to=0
"""


def book_of(name):
    """All drawings of a book: a job's effects and, if it has them, the pictures of its buttons and cards."""
    if name == "foes":
        book = {}
        for f in sorted(os.listdir(os.path.join(HERE, "fx", "foes"))):
            if f.startswith("f_") and f.endswith(".py"):
                m = importlib.import_module(f[:-3])
                for a, row in m.BOOK.items():
                    assert a not in book, "two drawings of one name in foes: %s (%s)" % (a, f)
                    book[a] = tuple(row) + (getattr(m, "K", 0.64),)
        return book
    book = dict(importlib.import_module(name).BOOK)
    if name == "cards":
        book.update({"t_" + a: row for a, row in importlib.import_module("skins").BOOK.items()})
    if os.path.exists(os.path.join(HERE, "fx", "kit", "k_%s.py" % name)):
        kit = importlib.import_module("k_" + name).BOOK
        both = set(book) & set(kit)
        assert not both, "two drawings of one name in %s: %s" % (name, sorted(both))
        book.update(kit)
    return book


def build(name):
    book = book_of(name)
    cells = []                                     # (art, index, picture, x0, y0, x1, y1 in radii)
    for art, (fn, frames, hands, strip, *own) in book.items():
        K = own[0] if own else KEEP                # (an enemy is drawn larger than it is ever shown)
        for v in range(hands):
            for f in range(frames):
                p = fn(f, v)
                im = p.done(K)
                if own:
                    im = im.point([v if v > 9 else 0 for v in range(256)] * 3)      # (what the shrinking leaves beside an edge)
                if strip:
                    box = (0, 0, im.width, im.height)
                else:
                    box = im.getbbox() or (0, 0, 2, 2)
                    box = (max(0, box[0] - 1), max(0, box[1] - 1), min(im.width, box[2] + 1), min(im.height, box[3] + 1))
                    if box[0] == 0 or box[1] == 0 or box[2] == im.width or box[3] == im.height:
                        print(f"  {name}/{art} frame {f} hand {v}: the drawing touches the edge of its page ({p.w}x{p.h})")
                k = K
                if art.startswith("ic_"):          # a button's picture stays off the button's ring
                    ys, xs = np.nonzero(np.asarray(im).max(2) > 100)
                    k *= max(1.0, float(np.hypot(xs / K - p.c[0], ys / K - p.c[1]).max()) / p.r / IC_MAX)
                cells.append((art, v * frames + f, im.crop(box), [(box[i] - p.c[i % 2] * K) / k / p.r for i in range(4)]))
    area = sum((c[2].width + GAP) * (c[2].height + GAP) for c in cells)
    best = None
    for W in range(192, 2049, 16):
        order = sorted(range(len(cells)), key=lambda i: (-cells[i][2].height, -cells[i][2].width))
        if max(c[2].width for c in cells) + GAP > W:
            continue
        x = y = GAP // 2
        row = 0
        at = {}
        for i in order:
            w, h = cells[i][2].size
            if x + w + GAP // 2 > W:
                x, y, row = GAP // 2, y + row + GAP, 0
            at[i] = (x, y)
            x += w + GAP
            row = max(row, h)
        H = y + row + GAP // 2
        P = (H + 3) // 4 * 4
        # the smallest one, but one within 1024 x 1024 before any that is not
        if P <= 2048 and max(W, P) <= 2.5 * min(W, P) and (best is None or (max(W, P) > 1024, W * P) < (max(best[0], best[1]) > 1024, best[0] * best[1])):
            best = (W, P, at)
    if best is None:
        sys.exit(f"{name}: does not fit 2048 x 2048")
    W, H, at = best
    out = Image.new("RGB", (W, H))
    arts = {a: [None] * (d[1] * d[2]) for a, d in book.items()}
    for i, (art, k, im, r) in enumerate(cells):
        x, y = at[i]
        out.paste(im, (x, y))
        arts[art][k] = [x / W, y / H, (x + im.width) / W, (y + im.height) / H] + r
    if name == "base":
        out = out.point([(i * 31 + 127) // 255 * 255 // 31 for i in range(256)] * 3)      # 32 steps are enough for an edge the shader pulls tight: a third smaller
    png = os.path.join(ROOT, "assets", "fx", name + ".png")
    os.makedirs(os.path.dirname(png), exist_ok=True)
    out.save(png, optimize=True)
    imp = png + ".import"
    if not os.path.exists(imp):
        open(imp, "w").write(IMPORT % name)
    src = "tools/fx/foes/f_*.py" if name == "foes" else "tools/fx/cards.py and tools/fx/skins.py" if name == "cards" else " and ".join("tools/fx/%s.py" % s for s in ([name] if name in SHARED else ["jobs/" + name, "kit/k_" + name]) if os.path.exists(os.path.join(ROOT, "tools", "fx", s + ".py")))
    L = ["# made by tools/gen_fx.py from %s: do not edit" % src,
         "# art: frames, hands, then u0 v0 u1 v1 (in the picture) x0 y0 x1 y1 (round the spot, 1 = the radius) per drawing",
         "const ART := {"]
    for art, (fn, frames, hands, strip, *_) in book.items():
        L.append('\t&"%s": [%d, %d, [%s]],' % (art, frames, hands, ", ".join("%.5g" % v for c in arts[art] for v in c)))
    L.append("}")
    gd = os.path.join(ROOT, "src", "fx", name + ".gd")
    os.makedirs(os.path.dirname(gd), exist_ok=True)
    open(gd, "w").write("\n".join(L) + "\n")
    print(f"{name}: {len(cells)} drawings, {W} x {H}, {100 * area / (W * H):.0f} % used, {os.path.getsize(png) / 1024:.0f} KB")


if __name__ == "__main__":
    names = sys.argv[1:] or list(SHARED) + sorted(f[:-3] for f in os.listdir(os.path.join(HERE, "fx", "jobs")) if f.endswith(".py") and not f.startswith("_"))
    for n in names:
        build(n)
