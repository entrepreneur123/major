#!/usr/bin/env python3
"""Looks again at every shop in tools/data/info/shops.json, one request each, robots.txt respected.

  python3 -I tools/data/collect/shops_check.py          look and write
  python3 -I tools/data/collect/shops_check.py --dry    look only

The words we saw before ("mark") are still on the page: the day moves to today.
The page answers without them: the entry gets "gone" and leaves the app until someone reads the page again.
The page does not answer or refuses us: nothing changes; the app itself drops an entry seven days after its day.
Then: node tools/data/info.mjs build
"""
import concurrent.futures, html, json, pathlib, re, sys, time, urllib.parse, urllib.robotparser
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import os
os.chdir(HERE.parents[2])
import fetch  # noqa: E402

FILE = pathlib.Path('tools/data/info/shops.json')
flat = lambda t: re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', ' ', re.sub(r'<(script|style)\b.*?</\1>', ' ', t, flags=re.S | re.I)))).lower()


def look(x):
    host = urllib.parse.urlparse(x['url']).netloc
    rp = fetch.robots(host)
    if isinstance(rp, str) and ('403' in rp or '429' in rp): return 'refused', rp
    if isinstance(rp, urllib.robotparser.RobotFileParser) and not rp.can_fetch(fetch.UA, x['url']): return 'refused', 'robots.txt'
    try: status, url, text = fetch.get(x['url'], 25)
    except Exception as e: return 'no answer', str(e)[:80]
    last = lambda u: urllib.parse.urlparse(u).path.strip('/').split('/')[-1]  # the shop may send us to another country's page
    if last(url) != last(x['url']): return 'moved', url  # a sale that is over often leads to the front page
    mark = x['mark'].lower()
    return ('there', '') if mark in flat(text) or mark in html.unescape(text).lower() else ('gone', f'{len(text)} characters without the words')


def main():
    shops = json.loads(FILE.read_text())
    today = time.strftime('%Y-%m-%d', time.gmtime())
    with concurrent.futures.ThreadPoolExecutor(9) as pool: seen = list(pool.map(look, shops))
    for x, (state, why) in zip(shops, seen):
        print(f'{state:10}{x["id"]:16}{why}')
        if state == 'there': x['at'] = today; x.pop('gone', None)
        elif state in ('gone', 'moved'): x['gone'] = today
    if '--dry' not in sys.argv: FILE.write_text('[\n' + ',\n'.join('  ' + json.dumps(x, ensure_ascii=False) for x in shops) + '\n]\n')


if __name__ == '__main__': main()
