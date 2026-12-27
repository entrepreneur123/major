#!/usr/bin/env python3
"""foe_sheet.py <out.png> f_<kind> [f_<kind> ...]   every drawing of these modules in the greys of the game, 3 x its size there (to look at).
The faint line is the ground; it also prints how much of the picture each kind takes (px of the game, squared)."""
import importlib, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from foebase import *
rows, W = [], 0
for name in sys.argv[2:]:
    room = 0
    for art, (fn, n, hands, strip) in importlib.import_module(name).BOOK.items():
        row = []
        for v in range(hands):
            for f in range(n):
                p = fn(f, v)
                im = p.done()
                b = im.getbbox() or (0, 0, 1, 1)
                room += (b[2] - b[0]) * (b[3] - b[1]) / U / U
                if b[0] == 0 or b[1] == 0 or b[2] == im.width or b[3] == im.height:
                    print("  %s frame %d hand %d touches the edge of its page" % (art, f, v))
                t = tint(im, (201, 204, 211))
                d = ImageDraw.Draw(t)
                if p.c[1] < im.height:
                    a = np.asarray(im).sum(2)[min(int(p.c[1]), im.height - 1)]
                    d.point([(x, int(p.c[1])) for x in range(0, im.width, 3) if a[x] == 0], fill=(150, 190, 255))
                row.append(t)
        rows.append(row)
        W = max(W, sum(i.width + 12 for i in row))
    print("%s: %d px²" % (name, room))
H = sum(max(i.height for i in r) + 12 for r in rows)
out = Image.new("RGB", (W, H), "white")
y = 0
for r in rows:
    x = 0
    for i in r:
        out.paste(i, (x, y))
        x += i.width + 12
    y += max(i.height for i in r) + 12
out = out.resize((out.width * 3 // 2, out.height * 3 // 2), Image.LANCZOS)
out.save(sys.argv[1])
print(out.size)
