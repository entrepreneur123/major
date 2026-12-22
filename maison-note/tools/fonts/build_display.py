#!/usr/bin/env python3
"""Builds the two display fonts of the app (both SIL Open Font License 1.1).

  python3 -I tools/fonts/build_display.py <dir with Hahmlet[wght].ttf and BodoniModa[opsz,wght].ttf>

Hahmlet 200 and 300: titles. Subset: every Hangul syllable of the bundled Pretendard plus ASCII and punctuation.
Bodoni Moda 400 at the largest optical size: A-Z and 0-9 only, for the model initials ("letter plates").
"""
import pathlib, sys
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools import subset

src = pathlib.Path(sys.argv[1])
out = pathlib.Path(__file__).resolve().parents[2] / 'web/assets/fonts'
have = set(TTFont(str(next(out.glob('Pretendard-Regular*')))).getBestCmap())

def save(font, chars, name, feats=('kern', 'liga', 'calt', 'ccmp', 'vert', 'vrt2', 'locl', 'mark')):
    o = subset.Options(); o.flavor = 'woff2'; o.layout_features = list(feats); o.hinting = False; o.desubroutinize = True
    s = subset.Subsetter(o); s.populate(unicodes=chars); s.subset(font)
    font.flavor = 'woff2'; font.save(str(out / name)); print(name, (out / name).stat().st_size // 1024, 'KB', len(font.getBestCmap()), 'characters')

find = lambda pat: str(next(p for p in src.rglob('*.ttf') if pat in p.name))
for w in (200, 300):
    f = instantiateVariableFont(TTFont(find('Hahmlet')), {'wght': w})
    save(f, have, f'Hahmlet-{w}.subset.woff2')
f = TTFont(find('BodoniModa')); f = instantiateVariableFont(f, {'wght': 400, 'opsz': max(a.maxValue for a in f['fvar'].axes if a.axisTag == 'opsz')})
save(f, set(range(0x41, 0x5B)) | set(range(0x30, 0x3A)), 'BodoniModa-letters.woff2', ('kern',))
