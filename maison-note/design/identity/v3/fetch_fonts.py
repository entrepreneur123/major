#!/usr/bin/env python3
"""Download the OFL fonts build.py outlines, from the google/fonts repository at a pinned commit,
into a folder OUTSIDE the repository (font binaries are not committed), and check their SHA-256.

    python3 fetch_fonts.py /path/to/font-cache
    python3 build.py --fonts /path/to/font-cache

Only the standard library is used. Each family lands in <dest>/<family>/ with its OFL.txt.
"""
import hashlib
import json
import os
import sys
import urllib.parse
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))


def main():
    if len(sys.argv) != 2:
        sys.exit('usage: fetch_fonts.py <dest folder outside the repo>')
    dest = os.path.abspath(sys.argv[1])
    manifest = json.load(open(os.path.join(HERE, 'fonts.json'), encoding='utf-8'))
    base = f"https://raw.githubusercontent.com/google/fonts/{manifest['commit']}/ofl"
    bad = 0
    for family, info in manifest['families'].items():
        os.makedirs(os.path.join(dest, family), exist_ok=True)
        for name, sha in list(info['files'].items()) + [('OFL.txt', None)]:
            path = os.path.join(dest, family, name)
            if not os.path.exists(path):
                url = f'{base}/{family}/{urllib.parse.quote(name)}'
                print('get', url)
                with urllib.request.urlopen(url) as r, open(path + '.part', 'wb') as f:
                    f.write(r.read())
                os.replace(path + '.part', path)
            if sha:
                got = hashlib.sha256(open(path, 'rb').read()).hexdigest()
                ok = got == sha
                bad += not ok
                print('ok ' if ok else 'BAD', family, name, got if not ok else '')
    if bad:
        sys.exit(f'{bad} file(s) do not match fonts.json: the outlines would differ from the committed SVGs')
    print('fonts ready in', dest)


if __name__ == '__main__':
    main()
