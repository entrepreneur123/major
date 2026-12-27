#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""ASCEND - one sheet with every designed formation (src/stages/formations.gd).

usage:
    godot --headless --path . -- --tool=formation_sheet --sheet-json=/tmp/formations.json
    python3 tools/formation_sheet.py /tmp/formations.json out.png [--times bot.json] [--cols 6]

The JSON is Formations.export_data(): the court, the roster and every stage fully resolved.
Each panel is one stage: its number, the kinds that debut there, the one-line idea, the court with
the midline and the hero's mark, every unit at its post, and the wave list.
    wave 1 = solid marks (it stands there when the stage opens)
    wave 2 = outlined marks, wave 3 = grey outlined marks; a small number says which wave
    a line from the border = the unit walks in across that edge; a chevron = it drops in
    circle = front kind (advances), square = ranged kind (holds its post), diamond = special
    red ring = elite / the boss-slot champion
--times FILE: {"1": {"t": 21.3, "dmg": 4.0}, ...} adds the measured bot clear time to each panel.
Needs Pillow. Fonts: assets/fonts/Pretendard-*.otf (next to this script's project).
"""
import json
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(HERE, "..", "assets", "fonts")

PAPER = (241, 238, 229)
SHADE = (230, 226, 214)
LINE = (210, 205, 191)
INK = (19, 20, 22)
SOFT = (70, 72, 78)
FAINT = (142, 144, 150)
RED = (229, 57, 31)

SHORT = {
    "slime": "꿀", "grunt": "냄", "slinger": "돌", "charger": "소", "bomber": "조", "shield": "문",
    "splitter": "셋", "mite": "막", "shaman": "중", "sniper": "꺽", "stalker": "뒤", "mortar": "포",
    "bannerman": "응", "brute": "형",
    "gnat": "앵", "pigeon": "닭", "sneezer": "코", "frog": "메", "roller": "콩", "hen": "꼬", "chick": "삐", "crab": "게",
    "drummer": "쿵", "thief": "도", "cactus": "건", "roly": "칠", "mole": "땅", "cloud": "구", "squid": "먹", "healer": "약",
    "pinwheel": "바", "bulb": "전", "sumo": "씨", "train": "기", "eye": "뭘", "monkey": "원", "band": "고",
}
RADIUS = {"brute": 40, "splitter": 30, "charger": 26, "mortar": 26, "shield": 24, "bannerman": 24}
ARRIVE = {"stand": "대기", "drop": "낙하", "sides": "양옆", "left": "왼쪽", "right": "오른쪽", "top": "위", "bottom": "아래"}

SS = 2                      # supersampling
K = 0.46 * SS               # court px per world px
PAD = 22 * SS
HEAD = 118 * SS
FOOT = 112 * SS            # room for five wave lines + the totals line


def font(size, black=False):
    name = "Pretendard-Black.otf" if black else "Pretendard-SemiBold.otf"
    return ImageFont.truetype(os.path.join(FONTS, name), int(size * SS))


F_NUM = font(40, True)
F_TAG = font(13, True)
F_IDEA = font(13.5)
F_WAVE = font(12.5)
F_UNIT = font(12, True)
F_TINY = font(9, True)
F_TITLE = font(30, True)
F_LEG = font(14)
F_LEGB = font(14, True)


def wrap(d, text, fnt, width):
    out, line = [], ""
    for word in text.split(" "):
        test = (line + " " + word).strip()
        if d.textlength(test, font=fnt) <= width or not line:
            line = test
        else:
            out.append(line)
            line = word
    if line:
        out.append(line)
    return out


def mark(d, cx, cy, r, shape, wave, kind_letter, elite, champ):
    """One unit. wave: 0-based."""
    fill = INK if wave == 0 else (PAPER if wave == 1 else SHADE)
    edge = INK if wave <= 1 else FAINT
    width = int(2.2 * SS) if wave <= 1 else int(1.8 * SS)
    if shape == "square":
        pts = [(cx - r, cy - r), (cx + r, cy - r), (cx + r, cy + r), (cx - r, cy + r)]
        d.polygon(pts, fill=fill, outline=edge, width=width)
    elif shape == "diamond":
        q = r * 1.22
        pts = [(cx, cy - q), (cx + q, cy), (cx, cy + q), (cx - q, cy)]
        d.polygon(pts, fill=fill, outline=edge, width=width)
    else:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill, outline=edge, width=width)
    if elite or champ:
        rr = r * (1.3 if shape == "diamond" else 1.0) + 4.5 * SS
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], outline=RED, width=int(2.4 * SS))
    tw = d.textlength(kind_letter, font=F_UNIT)
    d.text((cx - tw / 2, cy - 7.6 * SS), kind_letter, font=F_UNIT, fill=PAPER if wave == 0 else (INK if wave == 1 else SOFT))


def arrow(d, x0, y0, x1, y1, col):
    d.line([x0, y0, x1, y1], fill=col, width=int(1.6 * SS))
    a = math.atan2(y1 - y0, x1 - x0)
    for s in (-0.5, 0.5):
        d.line([x1, y1, x1 - math.cos(a + s) * 7 * SS, y1 - math.sin(a + s) * 7 * SS], fill=col, width=int(1.6 * SS))


def hero(d, x, y):
    s = SS * 1.15
    d.ellipse([x - 5 * s, y - 31 * s, x + 5 * s, y - 21 * s], outline=INK, width=int(2 * SS))
    d.line([x, y - 21 * s, x, y - 8 * s], fill=INK, width=int(2 * SS))
    d.line([x - 7 * s, y - 16 * s, x + 7 * s, y - 16 * s], fill=INK, width=int(2 * SS))
    d.line([x, y - 8 * s, x - 6 * s, y], fill=INK, width=int(2 * SS))
    d.line([x, y - 8 * s, x + 6 * s, y], fill=INK, width=int(2 * SS))


def panel(d, ox, oy, st, data, times):
    court = data["court"]
    cw, ch = court[2] * K, court[3] * K
    pw = cw + PAD * 2
    kinds = data["kinds"]
    n = st["stage"]
    # --- header
    title = "몸풀기" if n == 0 else str(n)
    d.text((ox + PAD, oy + 4 * SS), title, font=F_NUM if n else font(26, True), fill=INK)
    tx = ox + PAD + d.textlength(title, font=F_NUM if n else font(26, True)) + 10 * SS
    ty = oy + 12 * SS
    tags = []
    if st["boss"]:
        tags.append(("보스 자리", RED))
    for k in st["debut"]:
        tags.append((kinds[k]["name"] + " 등장", INK))
    if st.get("round"):
        tags.append(("입장 전 · " + st["round"], SOFT))
    if n == 0:
        tags.append(("다음 · 직업 선택", SOFT))
    for text, col in tags:
        w = d.textlength(text, font=F_TAG) + 12 * SS
        if tx + w > ox + pw - PAD * 0.5:
            tx = ox + PAD + d.textlength(title, font=F_NUM) + 10 * SS
            ty += 20 * SS
        d.rounded_rectangle([tx, ty, tx + w, ty + 17 * SS], radius=4 * SS, outline=col, width=int(1.4 * SS))
        d.text((tx + 6 * SS, ty + 1.5 * SS), text, font=F_TAG, fill=col)
        tx += w + 5 * SS
    iy = oy + 62 * SS
    for line in wrap(d, st["idea"], F_IDEA, pw - PAD * 2)[:3]:
        d.text((ox + PAD, iy), line, font=F_IDEA, fill=INK)
        iy += 17 * SS
    # --- court
    cx0, cy0 = ox + PAD, oy + HEAD
    d.rectangle([cx0, cy0, cx0 + cw, cy0 + ch], fill=(248, 246, 240), outline=INK, width=int(2 * SS))
    midy = cy0 + (0 - court[1]) * K
    d.line([cx0, midy, cx0 + cw, midy], fill=LINE, width=int(1.6 * SS))

    def to_px(x, y):
        return cx0 + (x - court[0]) * K, cy0 + (y - court[1]) * K

    hx, hy = to_px(*data["hero"])
    hero(d, hx, hy)
    waves = st["waves"]
    # walk-in lines first (under the marks)
    for wi, w in enumerate(waves):
        col = SOFT if wi <= 1 else FAINT
        for u in w["units"]:
            px, py = to_px(u["x"], u["y"])
            a = u["arrive"]
            if a == "left":
                arrow(d, cx0 - 8 * SS, py, px - 16 * SS, py, col)
            elif a == "right":
                arrow(d, cx0 + cw + 8 * SS, py, px + 16 * SS, py, col)
            elif a == "top":
                arrow(d, px, cy0 - 8 * SS, px, py - 16 * SS, col)
            elif a == "bottom":
                arrow(d, px, cy0 + ch + 8 * SS, px, py + 16 * SS, col)
    for wi in reversed(range(len(waves))):
        w = waves[wi]
        for u in w["units"]:
            kind = u["kind"]
            px, py = to_px(u["x"], u["y"])
            champ = bool(u.get("champ"))
            r = max(RADIUS.get(kind, 20) * K * (1.35 if champ else 1.0), 10.5 * SS)
            role = kinds.get(kind, {}).get("role", "front")
            shape = "square" if role == "ranged" else ("diamond" if role == "special" else "circle")
            if shape != "circle":
                r *= 0.9
            mark(d, px, py, r, shape, wi, SHORT.get(kind, "?"), "elite" in u, champ)
            if u["arrive"] == "drop":
                d.line([px - 5 * SS, py - r - 9 * SS, px, py - r - 4 * SS, px + 5 * SS, py - r - 9 * SS], fill=SOFT, width=int(1.6 * SS))
            if wi >= 1:
                bx, by = px + r * 0.78, py - r * 0.78
                d.ellipse([bx - 6.5 * SS, by - 6.5 * SS, bx + 6.5 * SS, by + 6.5 * SS], fill=PAPER, outline=SOFT, width=int(1.2 * SS))
                t = str(wi + 1)
                d.text((bx - d.textlength(t, font=F_TINY) / 2, by - 5.6 * SS), t, font=F_TINY, fill=INK)
            if champ and u.get("title"):
                t = u["title"]
                tw = d.textlength(t, font=F_TAG)
                d.text((px - tw / 2, py - r - 24 * SS), t, font=F_TAG, fill=RED)
    # --- footer: the wave list
    fy = cy0 + ch + 8 * SS
    for wi, w in enumerate(waves):
        counts = {}
        for u in w["units"]:
            counts[u["kind"]] = counts.get(u["kind"], 0) + 1
        who = " ".join("%s%d" % (kinds[k]["name"], c) for k, c in counts.items())
        if wi == len(waves) - 1:
            nxt = ""
        elif w["time"] < 1.2:
            nxt = "  → 곧바로"
        else:
            nxt = "  → %d 남으면 / %d초" % (w["left"], round(w["time"]))
        text = "%d파 %s · %s%s" % (wi + 1, ARRIVE.get(w["arrive"], w["arrive"]), who, nxt)
        lines = wrap(d, text, F_WAVE, pw - PAD * 2)
        for line in lines[:2]:
            if fy > oy + HEAD + ch + FOOT - 34 * SS:      # never write into the totals line
                break
            d.text((ox + PAD, fy), line, font=F_WAVE, fill=INK if wi == 0 else SOFT)
            fy += 15.5 * SS
    info = "총 %d · 동시 최대 %d" % (st["total"], st["peak"])
    t = times.get(str(n))
    if t:
        info += "   봇 %.0f초 · 피해 %.0f" % (t["t"], t.get("dmg", 0.0))
    d.text((ox + PAD, oy + HEAD + ch + FOOT - 17 * SS), info, font=F_TAG, fill=FAINT)
    return pw, HEAD + ch + FOOT


def legend(d, ox, oy, data, width):
    kinds = data["kinds"]
    y = oy
    d.text((ox, y), "읽는 법", font=F_LEGB, fill=INK)
    y += 26 * SS
    rows = [
        ("circle", 0, "앞줄 — 줄 순서로 전진"),
        ("square", 0, "원거리 — 자리를 지키며 사격"),
        ("diamond", 0, "특수 — 늦게, 제 방식대로"),
        ("circle", 1, "2파 (윤곽선)"),
        ("circle", 2, "3파 (회색)"),
    ]
    for shape, wave, text in rows:
        mark(d, ox + 13 * SS, y + 10 * SS, 10.5 * SS, shape, wave, "", False, False)
        d.text((ox + 34 * SS, y + 1 * SS), text, font=F_LEG, fill=INK)
        y += 27 * SS
    mark(d, ox + 13 * SS, y + 10 * SS, 9 * SS, "circle", 0, "", True, False)
    d.text((ox + 34 * SS, y + 1 * SS), "정예 / 보스 자리 대장", font=F_LEG, fill=INK)
    y += 27 * SS
    arrow(d, ox + 1 * SS, y + 10 * SS, ox + 24 * SS, y + 10 * SS, SOFT)
    d.text((ox + 34 * SS, y + 1 * SS), "그 변에서 걸어 들어옴", font=F_LEG, fill=INK)
    y += 27 * SS
    d.line([ox + 7 * SS, y + 5 * SS, ox + 13 * SS, y + 12 * SS, ox + 19 * SS, y + 5 * SS], fill=SOFT, width=int(1.6 * SS))
    d.text((ox + 34 * SS, y + 1 * SS), "위에서 낙하", font=F_LEG, fill=INK)
    y += 40 * SS
    d.text((ox, y), "적 (등장 스테이지)", font=F_LEGB, fill=INK)
    y += 26 * SS
    order = sorted((k for k in kinds if 0 < kinds[k]["debut"] < 90), key=lambda k: kinds[k]["debut"])
    for k in order:
        role = kinds[k]["role"]
        shape = "square" if role == "ranged" else ("diamond" if role == "special" else "circle")
        mark(d, ox + 13 * SS, y + 10 * SS, 10.5 * SS * (0.9 if shape != "circle" else 1.0), shape, 0, SHORT.get(k, "?"), False, False)
        d.text((ox + 34 * SS, y + 1 * SS), "%s  %d" % (kinds[k]["name"], kinds[k]["debut"]), font=F_LEG, fill=INK)
        y += 27 * SS
    y += 14 * SS
    for line in wrap(d, "증강: 1 직업 · 4 부 직업 · 7 능력치 · 10 프리즘 · 13 최종 각성 · 16+ 능력치", F_LEG, width):
        d.text((ox, y), line, font=F_LEG, fill=SOFT)
        y += 19 * SS
    y += 8 * SS
    for line in wrap(d, "18 이후: 같은 진형이 반복되고 정예가 늘어난다.", F_LEG, width):
        d.text((ox, y), line, font=F_LEG, fill=SOFT)
        y += 19 * SS
    probs = data.get("problems", [])
    y += 10 * SS
    d.text((ox, y), "설계 점검: %s" % ("이상 없음" if not probs else "%d건" % len(probs)), font=F_LEGB, fill=INK if not probs else RED)


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    src, dst = sys.argv[1], sys.argv[2]
    times = {}
    cols = 6
    args = sys.argv[3:]
    for i, a in enumerate(args):
        if a == "--times" and i + 1 < len(args):
            with open(args[i + 1], encoding="utf-8") as f:
                times = json.load(f)
        if a == "--cols" and i + 1 < len(args):
            cols = int(args[i + 1])
    with open(src, encoding="utf-8") as f:
        data = json.load(f)
    stages = [s for s in data["stages"] if s["stage"] > 0]
    warm = [s for s in data["stages"] if s["stage"] == 0]
    court = data["court"]
    pw = int(court[2] * K + PAD * 2)
    ph = int(HEAD + court[3] * K + FOOT)
    rows = math.ceil(len(stages) / cols)
    top = 74 * SS
    side = pw                # the left column: warm-up + legend
    W = side + cols * pw + PAD
    H = top + rows * ph + PAD
    img = Image.new("RGB", (W, H), PAPER)
    d = ImageDraw.Draw(img)
    d.text((PAD, 18 * SS), "ASCEND — 스테이지 진형 1–%d" % len(stages), font=F_TITLE, fill=INK)
    sub = "코트 600×1000 · 위쪽 절반이 진형, 아래가 주인공 · 매 판 같은 배치"
    d.text((PAD + d.textlength("ASCEND — 스테이지 진형 1–%d" % len(stages), font=F_TITLE) + 18 * SS, 32 * SS), sub, font=F_LEG, fill=SOFT)
    if warm:
        panel(d, 0, top, warm[0], data, times)
    legend(d, PAD, top + ph + 6 * SS, data, side - PAD * 2)
    for i, st in enumerate(stages):
        ox = side + (i % cols) * pw
        oy = top + (i // cols) * ph
        if st["boss"]:
            d.rectangle([ox + 6 * SS, oy + 2 * SS, ox + pw - 6 * SS, oy + ph - 6 * SS], fill=SHADE)
        panel(d, ox, oy, st, data, times)
    img = img.resize((W // SS, H // SS), Image.LANCZOS)
    img.save(dst)
    print("formation_sheet.py: %s  %dx%d  (%d stages)" % (dst, W // SS, H // SS, len(stages)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
