#!/usr/bin/env python3
"""What is every augment worth? Lists for test/cards_meter.gd, and the ranking out of what it wrote.

  tools/cards_audit.py lists <dir> [repeats]      -> <dir>/a.txt and <dir>/b.txt (two halves, run them side by side)
  tools/run.sh 9000 --headless -- --tool=cards_meter --play --nosave --bot --botui --fixed --fast=64 --stage=5 --job=chain \\
        --cm-list=<dir>/a.txt --cm-out=<dir>/a.csv
  tools/cards_audit.py rank <dir> [ids ...]       -> one line per card, best first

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
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
JOBS = ["ninja", "archer", "axe", "tamer"]            # one who goes close, one who keeps away, a slow heavy one, one with a dog
STAGES = [8, 9, 10, 18, 19, 20, 34, 35, 36]
# Cards that share a gauge of the meter (health given back, shield, cooldown given back, enemies held) never share a round.
GAUGE = {
    "heal": "leech leech_skill leech_low leech_big ls feast drain undying",
    "shield": "shell barrier drain",
    "back": "chain recast prompt overload charge stars dice",
    "held": "slow push scare ouch flick slip rps balloon close statues bonk bubble possum",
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


if __name__ == "__main__":
    if len(sys.argv) < 3 or sys.argv[1] not in ("lists", "rank"):
        sys.exit(__doc__)
    if sys.argv[1] == "lists":
        lists(Path(sys.argv[2]), int(sys.argv[3]) if len(sys.argv) > 3 else 1, sys.argv[4:])
