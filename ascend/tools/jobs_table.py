#!/usr/bin/env python3
"""jobs_table.py BEFORE_DIR [AFTER_DIR] [--soak DIR DIR] [--each DIR...]     the jobs side by side, out of the logs of --tool=job_meter (src/test/job_meter.gd).

One line per job: for every stage the seconds a fight takes and the share of his health it costs, both also as the distance from the
middle job (0 = like the middle, +20 = a fifth more). `power` puts the two together over all stages: half the clear time, half the
health lost, + = better than the middle. With two directories: before -> after. --soak: the stage whole bot runs reached (BOT lines).
--each: what every single augment of a job (or legacy) adds to the bare job, from runs with --jm-each: % damage a second on one and on
five bodies, % shorter fights, % less health lost, all stages put together; and the middle of all of them. From runs with --jm-each=set
also `did`: the damage the game itself books to the card in real fights (Tally), in % of all other damage of the hero."""
import collections, glob, json, math, os, re, statistics as st, sys

GRADE = {k: g for g, ks in {"일반": "knight batter cook boxer", "희귀": "pirate archer medic fireman fisher", "영웅": "ninja mage axe driver carp tamer",
                            "프리즘": "chain hacker magic"}.items() for k in ks.split()}


def rows(d):
    out = {}
    for f in sorted(glob.glob(os.path.join(d, "*.log"))):
        for m in re.finditer(r"^JM (\{.*\})$", open(f, errors="replace").read(), re.M):
            r = json.loads(m[1])
            if not r.get("v"):
                out[(r["job"], int(r["stage"]))] = r
    return out


def off(x, mid):
    return 100.0 * (x / mid - 1.0) if mid else 0.0


def table(d):
    r = rows(d)
    jobs = sorted({j for j, _ in r}); stages = sorted({s for _, s in r})
    mid = {(s, k): st.median(max(r[(j, s)][k], 0.01) for j in jobs if (j, s) in r) for s in stages for k in ("sec", "lives", "one", "five")}
    power = {}
    for j in jobs:
        q = [0.5 * math.log(mid[(s, "sec")] / r[(j, s)]["sec"]) + 0.5 * 0.5 * math.log((mid[(s, "lives")] + 0.1) / (max(r[(j, s)]["lives"], 0.0) + 0.1)) for s in stages if (j, s) in r]
        power[j] = 100.0 * (math.exp(sum(q) / len(q)) - 1.0)
    return r, jobs, stages, mid, power


def show(d):
    r, jobs, stages, mid, power = table(d)
    print("job       " + "".join(f"| {s:>2}: sec   off  lives   off  one  five " for s in stages) + "| power")
    for j in sorted(jobs, key=lambda k: -power[k]):
        line = f"{j:9s} "
        for s in stages:
            x = r.get((j, s))
            line += "| " + (" " * 37 if x is None else f"{x['sec']:6.1f} {off(x['sec'], mid[(s, 'sec')]):+5.0f} {x['lives']:6.2f} {off(x['lives'], mid[(s, 'lives')]):+5.0f} {off(x['one'], mid[(s, 'one')]):+5.0f} {off(x['five'], mid[(s, 'five')]):+5.0f} ")
        print(line + f"| {power[j]:+5.0f}  {GRADE.get(j, '')}")
    print("middle    " + "".join(f"| {mid[(s, 'sec')]:6.1f}       {mid[(s, 'lives')]:6.2f}       {mid[(s, 'one')]:5.0f} {mid[(s, 'five')]:5.0f} " for s in stages))


def soak(d):
    got = collections.defaultdict(list)
    for f in glob.glob(os.path.join(d, "*.log")):
        m = re.findall(r"^BOT (\{.*\})$", open(f, errors="replace").read(), re.M)
        if m:
            j, sk = os.path.basename(f)[:-4].split("_")[:2]
            got[(j, sk)].append(json.loads(m[-1])["stage"])
    return got


def each(dirs):
    """(job, variant) -> {"one": %, "five": %, "sec": %, "lives": %}: how much better than the bare job, all stages together."""
    logs = collections.defaultdict(lambda: collections.defaultdict(dict))
    did = collections.defaultdict(list)
    for d in dirs:
        for f in sorted(glob.glob(os.path.join(d, "*.log"))):
            for m in re.finditer(r"^JM (\{.*\})$", open(f, errors="replace").read(), re.M):
                r = json.loads(m[1])
                for k in ("one", "five", "sec", "lives"):
                    if r.get(k):
                        logs[(r["job"], r["v"])][k][int(r["stage"])] = float(r[k])
                for v, x in r.get("by", {}).items():
                    if r["v"] in ("all", v):
                        did[(r["job"], v)].append(float(x))
    out = {}
    for (j, v), got in logs.items():
        if v:
            out[(j, v)] = {}
            for k in got:
                q = [math.log((x + (0.1 if k == "lives" else 0.0)) / (logs[(j, "")][k][s] + (0.1 if k == "lives" else 0.0))) for s, x in got[k].items() if s in logs[(j, "")][k]]
                if q:
                    out[(j, v)][k] = 100.0 * (math.exp(sum(q) / len(q) * (1.0 if k in ("one", "five") else -1.0)) - 1.0)
    for k, x in did.items():
        out.setdefault(k, {})["did"] = st.mean(x)
    return out


def show_each(dirs):
    e = each(dirs)
    for j in sorted({j for j, _ in e}):
        print(j)
        for (jj, v), x in e.items():
            if jj == j:
                print(f"  {v:14s}" + "".join(f"  {k} {x[k]:+5.0f}" if k in x else " " * (len(k) + 8) for k in ("one", "five", "sec", "lives", "did")))
    best = [max(x.get("one", 0.0), x.get("five", 0.0)) for (j, v), x in e.items() if v != "all"]
    best = [b for b in best if b >= 3.0]
    if best:
        print(f"damage augments: {len(best)}, middle {st.median(best):+.0f} %, from {min(best):+.0f} to {max(best):+.0f}")


a = sys.argv[1:]
so = []
if "--each" in a:
    i = a.index("--each"); show_each(a[i + 1:]); a = a[:i]
if "--soak" in a:
    i = a.index("--soak"); so = a[i + 1:]; a = a[:i]
for d in a:
    print(d); show(d)
if so:
    both = [soak(d) for d in so]
    for k in sorted({k for b in both for k in b}, key=lambda k: (k[1], k[0])):
        print(f"{k[0]:9s} skill {k[1]}: " + "  ->  ".join(f"median {st.median(b[k]):5.1f} {sorted(b[k])}" if k in b else "-" for b in both))
    for sk in sorted({k[1] for b in both for k in b}):
        print(f"middle of the medians, skill {sk}: " + "  ->  ".join("%.1f" % st.median(st.median(v) for k, v in b.items() if k[1] == sk) if any(k[1] == sk for k in b) else "-" for b in both))
