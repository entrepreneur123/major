#!/usr/bin/env python3
"""gen_arena.py [land ...]     draws the places of the lands: the scene of the home screen and the rim of the ground in a fight.

    tools/fx/places.py  ->  assets/arena/home<land>.png      the whole place, ink on white (home0: the gate of every land that is not made yet)
                            assets/arena/ground<land>.png    its pieces for the fight: far end, both sides, two marks
Where the pieces lie in ground<land>.png stands in src/game/arena.gd (Ground), in world px times K_GROUND, in the order they are laid
here: the far end on top, under it the left side and the right side in three lengths each, then the two marks.
Everything is seeded: the same source gives the same picture. After a run:  godot --headless --path . --import
"""
import os, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(HERE, "fx"))
import places

K_HOME = 1.5            # px per canvas px: a 1080 px wide phone shows it one to one
K_GROUND = 1.25         # px per world px (a 1080 px wide phone: 1.8). Pale lines four px wide lose nothing by it
GAP = 4                 # world px of nothing between two pieces
OVER = 2                # px that a length of kerb goes on into it at both ends: the next one joins it without a hairline
OUT = os.path.join(ROOT, "assets", "arena")
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/arena/%s.png"

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.9
compress/normal_map=2
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/size_limit=0
detect_3d/compress_to=0
"""


def save(im, name):
    os.makedirs(OUT, exist_ok=True)
    png = os.path.join(OUT, name + ".png")
    im.save(png, optimize=True)
    if not os.path.exists(png + ".import"):
        open(png + ".import", "w").write(IMPORT % name)
    print("%-10s %4d x %4d  %4d KB" % (name, im.width, im.height, os.path.getsize(png) // 1024))


def ground(land):
    top, side, mark = places.GROUNDS[land]
    k = K_GROUND
    px = lambda v: round(v * k)
    tw, th = places.TOP[2] - places.TOP[0], places.TOP[3] - places.TOP[1]
    sw, sh = places.SIDE[2], places.SIDE[3] // 3
    mw, mh = places.MARK[2] - places.MARK[0], places.MARK[3] - places.MARK[1]
    out = Image.new("RGBA", (px(tw), px(th + GAP + sh) + OVER), (255, 255, 255, 0))
    out.paste(top().done(k), (0, 0))
    y = px(th + GAP)
    for r in (0, 1):
        im = side(r).done(k)
        x0 = px(-places.SIDE[0])
        for i in range(3):
            p = im.crop((x0, px(sh * i) - OVER, x0 + px(sw), px(sh * i) + px(sh) + OVER))
            for at, row in ((0, OVER), (p.height - OVER, p.height - OVER - 1)) if i in (0, 2) else ():      # (the strip itself ends here)
                if (at == 0) == (i == 0):
                    p.paste(p.crop((0, row, p.width, row + 1)).resize((p.width, OVER)), (0, at))
            out.paste(p.transpose(Image.FLIP_LEFT_RIGHT) if r else p, (px((sw + GAP) * (r * 3 + i)), y - OVER))
        out.paste(mark(r).done(k), (px((sw + GAP) * 6), y + px((mh + GAP) * r)))
    return out


if __name__ == "__main__":
    want = [int(a) for a in sys.argv[1:]] or sorted(places.HOMES)
    for n in want:
        save(places.HOMES[n]().done(K_HOME), "home%d" % n)
        if n in places.GROUNDS:
            save(ground(n), "ground%d" % n)
