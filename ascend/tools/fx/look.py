#!/usr/bin/env python3
"""look.py <book> <out.png> [r,g,b] [name,name]   every drawing of a book on one sheet, tinted (to look at)."""
import importlib, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
for sub in ("jobs", "kit"):
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), sub))
from brush import *
bk = importlib.import_module(sys.argv[1])
col = tuple(int(x) for x in sys.argv[3].split(",")) if len(sys.argv) > 3 else getattr(bk, "TINT", (120, 40, 230))
only = sys.argv[4].split(",") if len(sys.argv) > 4 else list(bk.BOOK)
rows = []
for name in only:
    fn, n, hands, strip = bk.BOOK[name]
    for v in range(hands):
        rows.append([tint(fn(f, v).done(), col) for f in range(n)])
W = max(sum(i.width + 6 for i in r) for r in rows)
H = sum(max(i.height for i in r) + 6 for r in rows)
out = Image.new("RGB", (W, H), "white")
y = 0
for r in rows:
    x = 0
    for i in r:
        out.paste(i, (x, y)); x += i.width + 6
    y += max(i.height for i in r) + 6
out.save(sys.argv[2])
print(out.size)
