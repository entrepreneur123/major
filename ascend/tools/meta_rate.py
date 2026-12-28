#!/usr/bin/env python3
"""meta_rate.py OUTDIR [--jobs knight,batter,cook,boxer] [--skills 0.35,0.7] [--seeds 1,2] [--land 1] [--par 2] [--read]
How often the events of the quests happen (src/meta/quests.gd): whole bot runs from stage 1 with src/test/meta_rate.gd beside them,
and the table per skill. --read: only the table, from the logs of an earlier call.
Hours are a person's: the world's clock, and what it does not count: the faces before a fight (FACE s) and reading a hand (HAND s)."""
import argparse, os, re, subprocess, concurrent.futures as cf
ap = argparse.ArgumentParser()
ap.add_argument('out'); ap.add_argument('--jobs', default='knight,batter,cook,boxer'); ap.add_argument('--skills', default='0.35,0.7')
ap.add_argument('--seeds', default='1,2'); ap.add_argument('--land', default='1'); ap.add_argument('--par', type=int, default=2); ap.add_argument('--read', action='store_true')
a = ap.parse_args()
HERE = os.path.dirname(os.path.abspath(__file__))
FACE, HAND, OVER = 1.6, 6.0, 12.0          # seconds a stage, an odd stage, a run (its last page, the home page)
FAST, LOW, FROM = 20.0, 0.3, 5              # (FROM: clean, fast and run count from this stage on, as in Quests)
os.makedirs(a.out, exist_ok=True)
def one(c):
    job, skill, seed = c
    log = os.path.join(a.out, f'l{a.land}_{job}_{skill}_{seed}.log')
    if not a.read:
        args = ['--bot', '--botui', '--autopick=0.3', '--fixed', '--fast=8', '--nosave', f'--seed={seed}', f'--bot-skill={skill}', f'--job={job}', f'--land={a.land}', '--quit-after=3000', '--tool=meta_rate']
        with open(log, 'w') as f:
            subprocess.run([os.path.join(HERE, 'run.sh'), '900', '--headless', '--'] + args, stdout=f, stderr=subprocess.STDOUT)
    if not os.path.exists(log): return skill, None
    txt = open(log, errors='replace').read()
    rows = [list(map(float, m.split())) for m in re.findall(r'^RATE (.*)$', txt, re.M)]
    return skill, rows if 'BOT {' in txt else None
cells = [(j, s, k) for j in a.jobs.split(',') for s in a.skills.split(',') for k in a.seeds.split(',')]
runs = {}
with cf.ThreadPoolExecutor(a.par) as ex:
    for skill, rows in ex.map(one, cells):
        if rows is not None: runs.setdefault(skill, []).append(rows)
for skill, rr in sorted(runs.items()):
    n = len(rr); st = [r for run in rr for r in run]
    if not st: continue
    secs = sum((run[-1][5] if run else 0) + FACE * len(run) + HAND * (len(run) / 2) + OVER for run in rr)
    h = secs / 3600.0
    ev = {'stage': len(st), 'kill': sum(r[4] for r in st), 'boss': sum(r[0] % 5 == 0 for r in st), 'clean': sum(r[2] == 0 and r[0] >= FROM for r in st),
          'fast': sum(r[1] <= FAST and r[0] >= FROM for r in st), 'low': sum(r[3] < LOW for r in st), 'prism': sum((run[-1][6] if run else 0) for run in rr), 'run': sum(len(r) + 1 >= FROM for r in rr)}
    print(f'land {a.land} skill {skill}: {n} runs, stage reached {sorted(len(r) + 1 for r in rr)}, {h * 60 / n:.1f} min a run')
    print('   ' + '  '.join(f'{k} {v / n:.1f}/run {v / h:.0f}/h' for k, v in ev.items()))
    for lo, hi in ((1, 10), (11, 20), (21, 30), (31, 50)):
        s = [r for r in st if lo <= r[0] <= hi]
        if s: print(f'   stages {lo}-{hi}: n {len(s)}  fight {sum(r[1] for r in s) / len(s):.1f}s  fast {sum(r[1] <= FAST for r in s) / len(s):.0%}  clean {sum(r[2] == 0 for r in s) / len(s):.0%}  low {sum(r[3] < LOW for r in s) / len(s):.0%}  kills {sum(r[4] for r in s) / len(s):.1f}  hits {sum(r[2] for r in s) / len(s):.1f}  combo {max(r[7] for r in s):.0f}')
    # what the quests of today's build ask for, in minutes of this player
    for name, path in (('QUEST', 'chars.gd'), ('DAILY', 'quests.gd'), ('WEEKLY', 'quests.gd')):
        src = open(os.path.join(HERE, '..', 'src', 'meta', path)).read()
        part = re.search(r'^const ' + name + r'\b.*?^[\]}]', src, re.M | re.S).group(0)
        out = []
        for who, e, of in re.findall(r'(?:&"(\w+)": )?\{(?:"id": "\w+", )?"ev": "(\w+)", "of": (\d+)', part):
            if ev.get(e): out.append(f'{who + " " if who else ""}{e} {of}: {int(of) / (ev[e] / h) * 60:.0f}')
        print(f'   {name}, minutes: ' + ' | '.join(out))
