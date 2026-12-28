#!/usr/bin/env python3
"""soak.py PROJ OUTDIR --jobs chain,ninja,pirate --skills 0.7 --seeds 1,2,3,4 [--secs 900] [--par 3] [--extra "..."]
Runs whole bot runs from round 1 (headless, --fixed), prints per cell the round reached."""
import argparse, json, os, re, statistics, subprocess, sys, concurrent.futures as cf
ap = argparse.ArgumentParser()
ap.add_argument('proj'); ap.add_argument('out')
ap.add_argument('--jobs', default='chain,ninja,pirate'); ap.add_argument('--skills', default='0.7')
ap.add_argument('--seeds', default='1,2,3,4'); ap.add_argument('--secs', type=int, default=3000)     # (a whole land: 50 stages; it was one of 30 rounds before)
ap.add_argument('--par', type=int, default=3); ap.add_argument('--extra', default=''); ap.add_argument('--stage', default='')
a = ap.parse_args()
RUN = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'run.sh')
os.makedirs(a.out, exist_ok=True)
def one(job, skill, seed):
    log = os.path.join(a.out, f'{job}_{skill}_{seed}.log')
    args = ['--bot', '--botui', '--autopick=0.3', '--fixed', '--fast=8', f'--seed={seed}', f'--bot-skill={skill}', f'--job={job}', f'--quit-after={a.secs}']
    if a.stage: args.append(f'--stage={a.stage}')
    args += a.extra.split()
    env = dict(os.environ, PROJ=os.path.abspath(a.proj))
    with open(log, 'w') as f:
        subprocess.run([RUN, str(max(240, a.secs)), '--headless', '--'] + args, env=env, stdout=f, stderr=subprocess.STDOUT)
    txt = open(log, errors='replace').read()
    m = re.findall(r'^BOT (\{.*\})$', txt, re.M)
    err = len(re.findall(r'SCRIPT ERROR', txt))
    return job, skill, seed, (json.loads(m[-1]) if m else None), err
cells = [(j, s, int(k)) for j in a.jobs.split(',') for s in a.skills.split(',') for k in a.seeds.split(',')]
res = {}
with cf.ThreadPoolExecutor(a.par) as ex:
    for job, skill, seed, b, err in ex.map(lambda c: one(*c), cells):
        res.setdefault((job, skill), []).append((seed, b, err))
for (job, skill), rows in sorted(res.items()):
    st = [b['stage'] for _, b, _ in rows if b]; ends = [b['end'] for _, b, _ in rows if b]
    tm = [b['time'] / max(1, b['stage']) for _, b, _ in rows if b]
    hp = [b.get('hp_min_pct', 0) for _, b, _ in rows if b]
    kinds = {}
    for _, b, _ in rows:
        if b:
            for k, v in b.get('dmg_by_kind', {}).items(): kinds[k] = kinds.get(k, 0) + v
    top = sorted(kinds.items(), key=lambda x: -x[1])[:4]
    errs = sum(e for _, _, e in rows); nob = sum(1 for _, b, _ in rows if not b)
    if not st: print(f'{job} skill={skill}: NO RESULT ({nob} runs without a BOT line, errors {errs})'); continue
    print(f"{job:7s} skill={skill}: reached {sorted(st)} median {statistics.median(st)}  ends {sorted(set(ends))}  s/round {statistics.median(tm):.0f}  hp_min {min(hp):.2f}..{max(hp):.2f}  top dmg {[(k, round(v)) for k, v in top]}  err={errs} nobot={nob}")
