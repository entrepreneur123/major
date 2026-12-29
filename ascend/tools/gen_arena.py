#!/usr/bin/env python3
"""gen_arena.py [land ...]     draws the places of the lands for the home screen (src/game/arena.gd). A fight has no place under it.

    tools/fx/places.py  ->  assets/arena/home<land>.png      the whole place, ink on white (home0: the gate of every land that is not made yet)
Everything is seeded: the same source gives the same picture. After a run:  godot --headless --path . --import
"""
import os, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(HERE, "fx"))
import places

K_HOME = 1.5            # px per canvas px: a 1080 px wide phone shows it one to one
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


if __name__ == "__main__":
    want = [int(a) for a in sys.argv[1:]] or sorted(places.HOMES)
    for n in want:
        save(places.HOMES[n]().done(K_HOME), "home%d" % n)
