#!/usr/bin/env python3
"""Makes the flat ground of background-removed product photos transparent, so that they can stand on
a letter plate. Works on the files in web/img/p that the credit records mark as "cutout".

  python3 -I tools/photos/alpha.py [id ...]        files that already have transparency are skipped

holes.json lists openings the rule cannot tell from a pale surface (inside a handle, between lug and strap):
{ id: [[x, y], ...] }, one point inside each, checked by eye. They are opened in finished files too.

Every cut-out was saved on one flat colour (#F4F3F1). Ground = pixels of exactly that colour (+-4) in areas that
touch the border, or enclosed areas (inside a handle) of at least 0.05 % of the picture. The soft edge is
un-mixed from the ground colour so no light rim is left.
"""
import json, pathlib, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

# Checked by eye: here every enclosed pale area is ground (strap loops), so smaller and noisier ones count too.
LOOPS = {'jimmy-choo-clue', 'ysl-manhattan', 'delvaux-tempete', 'delvaux-brillant-mm', 'mulberry-alexa', 'dior-saddle', 'ysl-le-57'}
ROOT = pathlib.Path(__file__).resolve().parents[2]
P = ROOT / 'web/img/p'
ids = sys.argv[1:]
if not ids:
    for f in sorted((ROOT / 'tools/photos').glob('credits-*.json')):
        if 'logos' not in f.name:
            ids += [r['id'] for r in json.loads(f.read_text('utf-8')) if r.get('file') and r.get('mode') == 'cutout']
HOLES = json.loads((ROOT / 'tools/photos/holes.json').read_text('utf-8'))
GROUND = np.array([0xF4, 0xF3, 0xF1], np.float32)
done = skip = 0
for i in dict.fromkeys(ids):
    big = P / f'{i}.webp'
    if not big.exists():
        continue
    im = Image.open(big)
    seeds = HOLES.get(i, [])
    old = None
    if im.mode == 'RGBA':
        px = np.asarray(im)
        seeds = [(x, y) for x, y in seeds if px[y, x, 3] > 250]
        if not seeds:
            skip += 1; continue
        old = px[..., 3].astype(np.float32) / 255
        a = px[..., :3].astype(np.float32) * old[..., None] + GROUND * (1 - old[..., None])
    else:
        a = np.asarray(im.convert('RGB')).astype(np.float32)
    h, w, _ = a.shape
    edge = np.concatenate([a[:3].reshape(-1, 3), a[-3:].reshape(-1, 3), a[:, :3].reshape(-1, 3), a[:, -3:].reshape(-1, 3)])
    bg = np.median(edge, axis=0)
    d = np.abs(a - bg).max(axis=2)
    flat = d <= 4
    lab, n = nd.label(flat)
    size = nd.sum(flat, lab, range(1, n + 1))
    touch = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    # enclosed: must be large and truly even (a pale dial or lining has texture, the ground has none)
    keep = np.zeros(n + 1, bool); keep[touch] = True; keep[0] = False
    for k in range(1, n + 1):
        if keep[k] or size[k - 1] < h * w * (.0001 if i in LOOPS else .0005):
            continue
        if i in LOOPS or (d[lab == k].std() < .9 and d[lab == k].mean() < 1.2):
            keep[k] = True
    ground = keep[lab]
    if old is not None:
        ground = np.zeros((h, w), bool)
    if seeds:
        soft, _ = nd.label(d <= 9)
        for x, y in seeds:
            if soft[y, x]:
                ground |= (soft == soft[y, x]) & (old is None or old > .98)
    near = nd.binary_dilation(ground, iterations=3) & ~ground
    alpha = np.where(ground, 0., 1.)
    # edge pixels: how far the colour has moved from the ground towards the inside colour next to it
    inside = ~nd.binary_dilation(ground, iterations=3)
    idx = nd.distance_transform_edt(~inside, return_distances=False, return_indices=True)
    fg = a[idx[0], idx[1]]
    v = fg - bg; t = ((a - bg) * v).sum(2) / np.maximum((v * v).sum(2), 60)
    alpha = np.where(near, np.clip(t, 0, 1), alpha)
    if old is not None:
        alpha = np.minimum(alpha, old)
    al = alpha[..., None]
    rgb = np.where(al > .02, (a - bg * (1 - al)) / np.maximum(al, .02), fg)
    out = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), alpha * 255]).round().astype(np.uint8), 'RGBA')
    out.save(big, 'WEBP', quality=84, alpha_quality=90, method=6)
    out.resize((450, 540), Image.LANCZOS).save(P / f'{i}@s.webp', 'WEBP', quality=82, alpha_quality=90, method=6)
    done += 1
print(f'{done} made transparent, {skip} already were')
