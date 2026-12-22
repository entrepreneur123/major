#!/usr/bin/env python3
"""Builds the app's fonts (all SIL Open Font License 1.1) from their originals.

  python3 -I tools/fonts/build_fonts.py <dir>

<dir> holds: SUIT-{Regular,Medium,SemiBold} and Pretendard-Regular (ttf, otf or woff2). One typeface for the whole app:

  MN Sans    SUIT 400/500/600     all text
  MN Rest    Pretendard 400       only the characters SUIT lacks (é, –, rare syllables)

The files are cut down, so they carry our own family names: SUIT and Pretendard are reserved font names.
"""
import pathlib, sys
from fontTools import subset
from fontTools.ttLib import TTFont

src = pathlib.Path(sys.argv[1])
root = pathlib.Path(__file__).resolve().parents[2]
out = root / 'web/assets/fonts'

def find(pat):
    hits = sorted(p for p in src.rglob('*') if p.name.startswith(pat) and p.suffix in ('.ttf', '.otf', '.woff2'))
    if not hits: sys.exit(f'{pat}: not in {src}')
    return TTFont(str(hits[0]))

def save(font, chars, family, weight, file, feats):
    o = subset.Options(); o.flavor = 'woff2'; o.layout_features = feats; o.hinting = False; o.desubroutinize = True
    o.name_IDs = [0, 1, 2, 3, 4, 5, 6, 13, 14]
    s = subset.Subsetter(o); s.populate(unicodes=chars); s.subset(font)
    n = font['name']; note = n.getDebugName(0) or ''
    for i, v in {0: f'{note} Subset for MAISON NOTE.', 1: family, 2: 'Regular', 3: f'{family} {weight}', 4: f'{family} {weight}', 6: f'{family.replace(" ", "")}-{weight}'}.items():
        n.removeNames(nameID=i); n.setName(v, i, 3, 1, 0x409)
    font.flavor = 'woff2'; font.save(str(out / file))
    got = set(font.getBestCmap()); print(f'{file:26}{(out / file).stat().st_size // 1024:5} KB{len(got):6} characters'); return got

LATIN = set(range(0x20, 0x7F)) | set(range(0xA0, 0x180)) | set(map(ord, '–—‘’“”…·•×°'))
KS = {ord(bytes((a, b)).decode('euc-kr')) for a in range(0xB0, 0xC9) for b in range(0xA1, 0xFF)}  # the 2,350 common syllables
used = {ord(c) for f in (root / 'web/js').rglob('*.js') for c in f.read_text(encoding='utf-8')} | {ord(c) for c in (root / 'web/index.html').read_text(encoding='utf-8')}
want = LATIN | KS | {c for c in used if c >= 0x80}
TEXT = ['kern', 'liga', 'calt', 'ccmp', 'locl', 'mark', 'tnum']

sans = set(want)
for name, w in (('Regular', 400), ('Medium', 500), ('SemiBold', 600)):
    sans &= save(find(f'SUIT-{name}'), want, 'MN Sans', w, f'MNSans-{w}.woff2', TEXT)
save(find('Pretendard-Regular'), want - sans, 'MN Rest', 400, 'MNRest-400.woff2', TEXT)
