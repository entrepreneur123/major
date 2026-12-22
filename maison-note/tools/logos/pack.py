#!/usr/bin/env python3
"""Turns the PNG logos in web/img/brand into lossless WebP (about half the size, same pixels).

  python3 -I tools/logos/pack.py        # then: node tools/photos/build_media.cjs
"""
import pathlib
from concurrent.futures import ProcessPoolExecutor
from PIL import Image, ImageChops

DIR = pathlib.Path(__file__).resolve().parents[2] / 'web/img/brand'


def pack(f):
    im = Image.open(f).convert('RGBA')
    out = f.with_suffix('.webp')
    im.save(out, 'WEBP', lossless=True, quality=100, method=4)
    # Compared as it is seen: on white, because the colour of fully transparent pixels does not matter.
    flat = [Image.alpha_composite(Image.new('RGBA', i.size, 'white'), i) for i in (im, Image.open(out).convert('RGBA'))]
    if ImageChops.difference(*flat).getbbox():
        out.unlink()
        return f'{f.name}: not identical, PNG kept', 0, 0
    sizes = f.stat().st_size, out.stat().st_size
    f.unlink()
    return '', *sizes


if __name__ == '__main__':
    with ProcessPoolExecutor(4) as pool:
        done = list(pool.map(pack, sorted(DIR.glob('*.png'))))
    for note, *_ in done:
        if note:
            print(note)
    print(f'{len(done)} logos, {sum(d[1] for d in done) // 1024} KB -> {sum(d[2] for d in done) // 1024} KB')
