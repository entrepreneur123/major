#!/usr/bin/env python3
"""Checks that every character the app's own text uses exists in the bundled subsets: Pretendard (body) and Hahmlet (titles).

  python3 -I maison-note/tools/test/glyphs.py

Scans web/js/**/*.js and web/index.html (data, copy, labels). Text that users type (reviews,
nicknames) is not covered by this check: characters outside the subset fall back to the system
font, which is acceptable for user text.
"""
import pathlib, re, sys
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parents[2] / 'web'
fonts = sorted((ROOT / 'assets/fonts').glob('Pretendard-*.subset.woff2'))
if not fonts:
    sys.exit('no Pretendard subset found')
cmaps = {f.name: set(TTFont(str(f)).getBestCmap()) for f in fonts}
common = set.intersection(*cmaps.values())

used = {}
files = list((ROOT / 'js').rglob('*.js')) + [ROOT / 'index.html']
for f in files:
    text = f.read_text(encoding='utf-8')
    text = re.sub(r'/\*.*?\*/', '', text, flags=re.S)          # block comments
    text = re.sub(r'(?m)^\s*//.*$', '', text)                   # whole-line comments
    # skip the generated credits file: author names are shown in the credit line and may use any
    # script; they are checked separately below as a warning only.
    for ch in set(text):
        if ord(ch) < 0x80 or ch in '\ufeff':
            continue
        used.setdefault(ch, set()).add(f.relative_to(ROOT).as_posix())

missing = {ch: fs for ch, fs in used.items() if ord(ch) not in common}
hard = {ch: fs for ch, fs in missing.items() if fs != {'js/media.js'}}
for ch, fs in sorted(missing.items()):
    kind = 'warn' if ch not in hard else 'MISSING'
    print(f'{kind} U+{ord(ch):04X} {ch!r} in {", ".join(sorted(fs))}')
# titles: Hahmlet has fewer symbols, but a Hangul syllable or an accented letter must never fall back to another face
title = set.intersection(*(set(TTFont(str(f)).getBestCmap()) for f in (ROOT / 'assets/fonts').glob('Hahmlet-*.woff2')))
fall = {ch: fs for ch, fs in used.items() if ord(ch) not in title and (0xAC00 <= ord(ch) <= 0xD7A3 or 0xC0 <= ord(ch) <= 0x17F) and fs != {'js/media.js'}}
for ch, fs in sorted(fall.items()):
    print(f'MISSING in titles U+{ord(ch):04X} {ch!r} in {", ".join(sorted(fs))}')
hard.update({'title ' + ch: fs for ch, fs in fall.items()})
print(f'{len(used)} non-ASCII characters used, {len(hard)} missing from the font subset'
      f' ({len(missing) - len(hard)} only in photo credits)')
sys.exit(1 if hard else 0)
