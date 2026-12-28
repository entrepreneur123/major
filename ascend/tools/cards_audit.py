#!/usr/bin/env python3
"""What is every augment worth? Lists for test/cards_meter.gd, and the ranking out of what it wrote.

  tools/cards_audit.py lists <dir> [repeats]      -> <dir>/a.txt and <dir>/b.txt (two halves, run them side by side)
  tools/run.sh 9000 --headless -- --tool=cards_meter --play --nosave --bot --botui --fixed --fast=64 --stage=5 --job=chain \\
        --cm-list=<dir>/a.txt --cm-out=<dir>/a.csv
  tools/cards_audit.py rank <dir> [ids ...]       -> one line per card, best first
  tools/cards_audit.py lots <dir> <n> <repeats> <ids ...>   -> lists with n copies of ONE card in a round (or prism:<id>), against the round without
  tools/cards_audit.py each <dir>                 -> what one of those copies adds to the speed of the fight
  tools/cards_audit.py jobs <dir>                 -> lists with every card for every job there is
  tools/cards_audit.py idle <dir>                 -> card and job where the card did next to nothing: is it dealt to him?

A round holds seven ordinary cards or three prisms, drawn at random, so that every card is measured once in every cell
(job x stage x repeat). What a card adds to the damage is booked by the game itself (Tally): that needs few rounds. What
cannot be booked (speed, reach, time won) comes out of a least-squares fit over all rounds: log(damage per second) =
cell + one term per card.

Worth of a card = extra damage + blows it takes off (or health it gives back) + what the fit finds, in percent. The
yardstick is the plain card of the same tier that costs no thought: 공격력 강화.
"""
import math
import random
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
JOBS = ["ninja", "archer", "axe", "tamer"]            # one who goes close, one who keeps away, a slow heavy one, one with a dog
STAGES = [8, 9, 10, 18, 19, 20, 34, 35, 36]
# Cards that share a gauge of the meter (health given back, shield, cooldown given back, enemies held) never share a round.
GAUGE = {
    "heal": "leech leech_skill leech_low ls feast drain undying",
    "shield": "shell barrier drain",
    "back": "chain recast prompt close overload charge stars dice",
    "held": "slow scare ouch flick slip rps balloon statues bonk possum",
}


def ids():
    aug = ROOT / "src/augments"
    deck = (aug / "deck.gd").read_text(encoding="utf-8")
    perks = (aug / "perks.gd").read_text(encoding="utf-8")
    prisms = (aug / "prisms.gd").read_text(encoding="utf-8")

    def rows(text, name):
        body = text[text.index("const " + name):]
        body = body[:body.index("\n]")]
        return re.findall(r'^\t\{"id": &"(\w+)"', body, re.M)

    return (["stat:%s:1" % i for i in rows(deck, "STAT_CARDS") + rows(perks, "CARDS")],
            ["prism:%s" % i for i in rows(prisms, "LIST")])


def gauges(card):
    name = card.split(":")[1]
    return {g for g, who in GAUGE.items() if name in who.split()}


def deal(cards, size, rng):
    """The cards in heaps of `size`; two of one gauge never in the same heap."""
    n = math.ceil(len(cards) / size)
    while True:
        heaps = [[] for _ in range(n)]
        used = [set() for _ in range(n)]
        order = sorted(cards, key=lambda c: (not gauges(c), rng.random()))
        for c in order:
            free = [i for i in range(n) if len(heaps[i]) < size and not used[i] & gauges(c)]
            if not free:
                break
            low = min(len(heaps[i]) for i in free)
            i = rng.choice([i for i in free if len(heaps[i]) == low])
            heaps[i].append(c)
            used[i] |= gauges(c)
        else:
            return heaps


def lists(where, repeats, only=()):
    rng = random.Random(5)
    stat, prism = ids()
    if only:
        stat = [c for c in stat if c.split(":")[1] in only]
        prism = [c for c in prism if c.split(":")[1] in only]
    lines = []
    for r in range(repeats):
        block = []
        for job in JOBS:
            for i, stage in enumerate(STAGES):
                seed = i % 3 + r * 3
                block.append("none %s %d %d" % (job, stage, seed))
                for heap in (deal(stat, 7, rng) if stat else []) + (deal(prism, 3, rng) if prism else []):
                    block.append("%s %s %d %d" % ("+".join(heap), job, stage, seed))
        rng.shuffle(block)
        lines += block
    where.mkdir(parents=True, exist_ok=True)
    for k, name in enumerate("ab"):
        (where / (name + ".txt")).write_text("\n".join(lines[k::2]) + "\n", encoding="utf-8")
    print(len(lines), "rounds")


def lots(where, n, repeats, only):
    """n copies of one card at a time, every round paired with the same round without it."""
    lines = []
    for r in range(repeats):
        for job in JOBS:
            for i, stage in enumerate(STAGES):
                for c in ["none"] + [i if ":" in i else "stat:%s:1*%d" % (i, n) for i in only]:
                    lines.append("%s %s %d %d" % (c, job, stage, i % 3 + r * 3))
    random.Random(5).shuffle(lines)
    where.mkdir(parents=True, exist_ok=True)
    for k, name in enumerate("ab"):
        (where / (name + ".txt")).write_text("\n".join(lines[k::2]) + "\n", encoding="utf-8")
    print(len(lines), "rounds")


def each(where):
    """What one copy adds to damage per second (percent, standard error), and what it changes in blows and health lost."""
    rows = read(where)
    base = {(r["job"], r["stage"], r["seed"]): r for r in rows if r["with"] == "none"}
    for c in sorted({r["with"] for r in rows} - {"none"}):
        n = int(c.split("*")[1]) if "*" in c else 1
        got = [(r, base[(r["job"], r["stage"], r["seed"])]) for r in rows if r["with"] == c and (r["job"], r["stage"], r["seed"]) in base]
        gain = [math.log(max(a["dealt"], 1) / a["t"]) - math.log(max(b["dealt"], 1) / b["t"]) for a, b in got]
        mean = sum(gain) / len(gain)
        se = math.sqrt(sum((g - mean) ** 2 for g in gain) / max(len(gain) - 1, 1) / len(gain))
        lost = 1 - sum(a["lost"] for a, b in got) / max(sum(b["lost"] for a, b in got), .01)
        print("%-16s n=%3d  speed %+5.1f +-%3.1f %% a copy   health lost %+5.1f %% a copy" % (
            c, len(got), 100 * mean / n, 100 * se / n, -100 * lost / n))


def jobs(where):
    every = sorted(p.stem for p in (ROOT / "src/jobs").glob("*.gd") if 'extends Job' in p.read_text(encoding="utf-8")[:400] and p.stem not in ("novice", "job", "job_db", "db"))
    rng = random.Random(5)
    stat, prism = ids()
    lines = []
    for job in every:
        for stage, seed in ((9, 0), (20, 1)):
            lines += ["%s %s %d %d" % ("+".join(h), job, stage, seed) for h in deal(stat, 8, rng) + deal(prism, 4, rng)]
    rng.shuffle(lines)
    where.mkdir(parents=True, exist_ok=True)
    for k, name in enumerate("ab"):
        (where / (name + ".txt")).write_text("\n".join(lines[k::2]) + "\n", encoding="utf-8")
    print(len(every), "jobs,", len(lines), "rounds")


def idle(where):
    rows = read(where)
    share = {}
    for r in rows:
        share.setdefault(r["card"], {}).setdefault(r["job"], []).append((r["mine"] / r["dealt"], r["on"] + r["struck"] + r["fired"] + r["sat"]))
    for card, by in sorted(share.items()):
        mean = sum(v for l in by.values() for v, _ in l) / sum(len(l) for l in by.values())
        if mean < .003:                                           # (nothing of it is booked)
            never = [j for j, l in sorted(by.items()) if sum(n for _, n in l) == 0]
            if 0 < len(never) < len(by):
                print("%-20s never seen to act: %s" % (card, " ".join(never)))
            continue
        low = ["%s %.1f" % (j, 100 * sum(v for v, _ in l) / len(l)) for j, l in sorted(by.items()) if sum(v for v, _ in l) / len(l) < .2 * mean]
        if low:
            print("%-20s mean %4.1f %%: %s" % (card, 100 * mean, ", ".join(low)))


def read(where):
    rows = []
    for f in sorted(where.glob("*.csv")):
        for line in f.read_text(encoding="utf-8").splitlines():
            try:
                r = dict(kv.split("=", 1) for kv in line.split(","))
                float(r["wait"])
            except (ValueError, KeyError):
                continue                                          # (the line that is being written)
            for k in r:
                if k not in ("card", "with", "job"):
                    r[k] = float(r[k])
            rows.append(r)
    return rows


def fit(rounds, cards, value):
    """Least squares with a little ridge: value(round) = cell + sum of the cards in it. -> {card: (effect, standard error)}"""
    import numpy as np
    cells = sorted({(r["job"], r["stage"], r["seed"]) for r in rounds})
    at = {c: i for i, c in enumerate(cells)}
    col = {c: len(cells) + i for i, c in enumerate(cards)}
    A = np.zeros((len(rounds), len(cells) + len(cards)))
    y = np.zeros(len(rounds))
    for i, r in enumerate(rounds):
        A[i, at[(r["job"], r["stage"], r["seed"])]] = 1
        for c in r["with"].split("+"):
            if c in col:
                A[i, col[c]] = 1
        y[i] = value(r)
    lam = np.full(A.shape[1], 1e-6)
    H = np.linalg.inv(A.T @ A + np.diag(lam))
    b = H @ A.T @ y
    s2 = ((y - A @ b) ** 2).sum() / max(1, len(rounds) - A.shape[1])
    return {c: (b[k], math.sqrt(s2 * H[k, k])) for c, k in col.items()}


def table(where):
    """{card: numbers in percent}, over all cells and by job and by part of the run."""
    rows = read(where)
    rounds = list({(r["with"], r["job"], r["stage"], r["seed"]): r for r in rows}.values())
    out = {}
    for kind in ("stat:", "prism:"):
        some = [r for r in rounds if r["with"] == "none" or r["with"].startswith(kind)]
        cards = sorted({r["card"] for r in rows if r["card"].startswith(kind)})
        if not cards:
            continue
        speed = fit(some, cards, lambda r: math.log(max(r["dealt"], 1) / r["t"]))
        for c in cards:
            mine = [r for r in rows if r["card"] == c]
            o = {"n": len(mine), "fit": 100 * speed[c][0], "se": 100 * speed[c][1]}

            def share(rs):
                a, d = sum(r["mine"] / r["dealt"] for r in rs), len(rs)
                a = a / max(d, 1)
                return 100 * a / max(1 - a, .01)
            lost = sum(r["lost"] for r in mine)
            o["dmg"] = share(mine)
            o["by"] = {j: share([r for r in mine if r["job"] == j]) for j in JOBS}
            o["part"] = [share([r for r in mine if lo <= r["stage"] <= hi]) for lo, hi in ((0, 12), (13, 25), (26, 99))]
            o["save"] = 100 * sum(r["saved"] for r in mine) / max(lost + sum(r["saved"] for r in mine), .01)
            o["on"] = 100 * sum(r["on"] for r in mine) / max(sum(r["asked"] for r in mine), 1)
            o["sat"] = 100 * sum(r["sat"] for r in mine) / max(sum(r["hits"] for r in mine), 1)
            o["times"] = sum(r["struck"] + r["fired"] for r in mine) / max(len(mine), 1)
            g = gauges(c)
            o["heal"] = 100 * sum(r["healed"] for r in mine) / len(mine) if "heal" in g else 0.0
            o["shield"] = 100 * sum(r["shield"] for r in mine) / len(mine) if "shield" in g else 0.0
            o["back"] = 100 * sum(r["back"] for r in mine) / max(sum(r["wait"] for r in mine), 1) if "back" in g else 0.0
            o["held"] = 100 * sum(r["held"] + .4 * r["slow"] for r in mine) / max(sum(r["foe"] for r in mine), 1) if "held" in g else 0.0
            o["lost"] = 100 * lost / len(mine)
            o["safe"] = sum(r["safe"] for r in mine) / len(mine)
            out[c] = o
    return out


def rank(where, only=()):
    t = table(where)
    print("%-20s %3s %6s %6s ±%4s | %5s %5s %5s | %5s %5s %5s %5s | %5s %5s %5s | %4s %4s %5s | %4s %4s %4s %4s %4s %5s" % (
        "card", "n", "dmg%", "fit%", "se", "9", "19", "35", "nin", "arc", "axe", "tam", "save%", "sat%", "lost", "on%", "x", "", "heal", "shld", "back", "held", "safe", ""))
    for c, o in sorted(t.items(), key=lambda kv: (kv[0][:4], -max(kv[1]["dmg"], kv[1]["save"], 0))):
        if only and c.split(":")[1] not in only:
            continue
        print("%-20s %3d %6.1f %6.1f ±%4.1f | %5.1f %5.1f %5.1f | %5.1f %5.1f %5.1f %5.1f | %5.1f %5.1f %5.1f | %4.0f %4.1f %5s | %4.1f %4.1f %4.1f %4.1f %4.1f" % (
            c, o["n"], o["dmg"], o["fit"], o["se"], *o["part"], *[o["by"][j] for j in JOBS], o["save"], o["sat"], o["lost"],
            o["on"], o["times"], "", o["heal"], o["shield"], o["back"], o["held"], o["safe"]))


if __name__ == "__main__":
    if len(sys.argv) < 3 or sys.argv[1] not in ("lists", "rank", "lots", "each", "jobs", "idle"):
        sys.exit(__doc__)
    if sys.argv[1] == "lists":
        lists(Path(sys.argv[2]), int(sys.argv[3]) if len(sys.argv) > 3 else 1, sys.argv[4:])
    elif sys.argv[1] == "lots":
        lots(Path(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5:])
    elif sys.argv[1] in ("each", "jobs", "idle"):
        {"each": each, "jobs": jobs, "idle": idle}[sys.argv[1]](Path(sys.argv[2]))
    else:
        rank(Path(sys.argv[2]), sys.argv[3:])
