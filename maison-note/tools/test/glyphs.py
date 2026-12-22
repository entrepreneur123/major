#!/usr/bin/env python3
"""Checks that every character the app's own text uses exists in the bundled fonts, so nothing falls back to a system face.

  python3 -I maison-note/tools/test/glyphs.py

Scans web/js/**/*.js and web/index.html (data, copy, labels). MN Sans together with MN Rest must hold every
character; MN Read (running text) every Hangul syllable, accented letter and digit; MN Bloom every letter of the
mood and theme names. Text that users type is not covered: the system font may show it.
"""
import json, pathlib, re, subprocess, sys
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parents[2] / 'web'
F = ROOT / 'assets/fonts'
has = lambda name: set(TTFont(str(F / name)).getBestCmap())
sans = set.intersection(*(has(f'MNSans-{w}.woff2') for w in (400, 500, 600))) | has('MNRest-400.woff2')
read = has('MNRead-400.woff2')
bloom = has('MNBloom-400.woff2')

used = {}
for f in [x for x in (ROOT / 'js').rglob('*.js') if 'lang' not in x.parts and x.name != 'i18n.js'] + [ROOT / 'index.html']:  # other languages: system fonts
    text = f.read_text(encoding='utf-8')
    text = re.sub(r'/\*.*?\*/', '', text, flags=re.S)          # block comments
    text = re.sub(r'(?m)^\s*//.*$', '', text)                   # whole-line comments
    for ch in set(text):
        if ord(ch) >= 0x80 and ch != '\ufeff':
            used.setdefault(ch, set()).add(f.relative_to(ROOT).as_posix())

bad = []
credits_only = 0  # js/media.js holds photographers' names in any script: a warning only
for ch, fs in sorted(used.items()):
    letter = 0xAC00 <= ord(ch) <= 0xD7A3 or 0xC0 <= ord(ch) <= 0x17F
    for face, ok in (('MN Sans/Rest', ord(ch) in sans), ('MN Read', ord(ch) in read or not letter)):
        if ok:
            continue
        if fs == {'js/media.js'}:
            credits_only += 1; print(f'warn U+{ord(ch):04X} {ch!r} not in {face} (photo credits)')
        else:
            bad.append(ch); print(f'MISSING U+{ord(ch):04X} {ch!r} in {face}: {", ".join(sorted(fs))}')
js = "Promise.all([import(process.argv[1]+'/js/tax.js'),import(process.argv[1]+'/js/data.js')]).then(([t,d])=>console.log(JSON.stringify([...t.TAX.mood.map(m=>m.label),...d.THEMES.map(x=>x.ko)].join(''))))"
words = json.loads(subprocess.run(['node', '--input-type=module', '-e', js, str(ROOT)], capture_output=True, text=True, check=True).stdout)
for ch in sorted(set(words)):
    if ord(ch) not in bloom:
        bad.append(ch); print(f'MISSING {ch!r} in MN Bloom (mood and theme names): run tools/fonts/build_fonts.py')
print(f'{len(used)} non-ASCII characters used, {len(bad)} missing from the bundled fonts ({credits_only} only in photo credits)')
sys.exit(1 if bad else 0)
