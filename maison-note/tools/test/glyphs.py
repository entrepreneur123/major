#!/usr/bin/env python3
"""Checks that every character the app's own text uses exists in the bundled fonts, so nothing falls back to a system face.

  python3 -I maison-note/tools/test/glyphs.py

Scans web/js/**/*.js and web/index.html (data, copy, labels). MN Sans together with MN Rest must hold every
character. Text that users type is not covered: the system font may show it.
"""
import pathlib, re, sys
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parents[2] / 'web'
F = ROOT / 'assets/fonts'
has = lambda name: set(TTFont(str(F / name)).getBestCmap())
sans = set.intersection(*(has(f'MNSans-{w}.woff2') for w in (400, 500, 600))) | has('MNRest-400.woff2')

used = {}
for f in [x for x in (ROOT / 'js').rglob('*.js') if 'lang' not in x.parts and x.name != 'i18n.js'] + [ROOT / 'index.html']:  # other languages: system fonts
    text = f.read_text(encoding='utf-8')
    text = re.sub(r'/\*.*?\*/', '', text, flags=re.S)          # block comments
    text = re.sub(r'(?m)^\s*//.*$', '', text)                   # whole-line comments
    if f.name == 'market.js': text = re.sub(r'[\w.-]+\.\w+/[^"\s]*', '', text)  # addresses are followed, never shown
    text = re.sub(r'(?i)[^"\\\n]*\.(?:jpe?g|png|webp|avif)[^"\\\n]*', '', text)  # so are the addresses of pictures
    for ch in set(text):
        if ord(ch) >= 0x80 and ch != '\ufeff':
            used.setdefault(ch, set()).add(f.relative_to(ROOT).as_posix())

bad = []
credits_only = 0  # js/media.js and js/d/p*.js hold photographers' names in any script: a warning only
for ch, fs in sorted(used.items()):
    if ord(ch) in sans:
        continue
    if all(f == 'js/media.js' or f.startswith('js/d/p') for f in fs):
        credits_only += 1; print(f'warn U+{ord(ch):04X} {ch!r} (photo credits)')
    else:
        bad.append(ch); print(f'MISSING U+{ord(ch):04X} {ch!r}: {", ".join(sorted(fs))}')
print(f'{len(used)} non-ASCII characters used, {len(bad)} missing from the bundled fonts ({credits_only} only in photo credits)')
sys.exit(1 if bad else 0)
