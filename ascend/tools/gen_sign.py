#!/usr/bin/env python3
"""The game's few BIG words: assets/fonts/Sign.ttf (words: page titles, a boss's name, 클리어) and Sign-Tall.ttf (ASCEND, the numbers of a round).

  pip install fonttools shapely numpy
  python3 tools/gen_sign.py ["only these syllables, to look at them"]

The hand-lettered title card of an old cartoon: tall narrow letters, one felt pen held the same way all through, ends cut off
square, no line quite straight. Nobody's font is in here: every letter is a few strokes of a pen, written down below as the points
the pen goes through, and a Hangul syllable is put together from the strokes of its letters. A stroke is given its thickness, its
small waver and its cut ends here; which waver a letter gets hangs on the letter alone, so the file comes out the same every time.
Everything that is READ (sentences, names in lists, numbers in a fight) is Pretendard: these two are for looking at."""
import math
import multiprocessing
import os
import random
import sys

import numpy as np
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from shapely.geometry import MultiPolygon, Point, Polygon
from shapely.ops import unary_union

UPEM = 2048
ASC, DESC = 1950, 494                    # the line of Pretendard: a word of either sits in the same box (UiKit.BASE)
HAN_TOP, HAN_FOOT = 0.806, -0.092        # a syllable, em
CAP = 0.76                               # a capital and a figure in Sign.ttf, em
TALL = 0.9                               # ... and in Sign-Tall.ttf (RoundShow.CAP, TitleScreen.NAME_CAP)
AIR = 0.34                               # between a first letter and the upright beside it, in thicknesses of the pen

# --- strokes -------------------------------------------------------------------------------------------------
# A letter is a list of strokes, a stroke a list of points in the letter's own box (x to the right, y UP, both 0 .. 1). The pen turns
# a sharp corner at (x, y) and glides through (x, y, 1).


def oval(cx, cy, rx, ry, start=1.95, over=0.35, turn=1):
    """a ring, begun near its top and run a little past its beginning"""
    n = 12
    return [[(cx + rx * math.cos(start + turn * (math.tau + over) * i / n), cy + ry * math.sin(start + turn * (math.tau + over) * i / n), 1) for i in range(n + 1)]]


G_SIDE = [[(0.0, 0.93), (0.93, 0.97), (0.80, 0.50, 1), (0.46, 0.17, 1), (0.04, 0.0)]]
G_OVER = [[(0.0, 0.93), (0.96, 0.96), (0.90, 0.0)]]
JAMO = {
    "ㄴ": [[(0.05, 1.0), (0.03, 0.05), (1.0, 0.10)]],
    "ㄷ": [[(0.0, 0.94), (0.93, 0.97)], [(0.07, 0.96), (0.05, 0.05), (1.0, 0.09)]],
    "ㄹ": [[(0.0, 0.95), (0.93, 0.97), (0.90, 0.53), (0.06, 0.50), (0.04, 0.04), (1.0, 0.08)]],
    "ㅁ": [[(0.05, 1.0), (0.07, 0.0)], [(0.02, 0.94), (0.95, 0.97), (0.93, 0.0)], [(0.05, 0.05), (0.96, 0.07)]],
    "ㅂ": [[(0.05, 1.0), (0.07, 0.02)], [(0.95, 1.0), (0.93, 0.0)], [(0.05, 0.53), (0.95, 0.55)], [(0.05, 0.05), (0.95, 0.06)]],
    "ㅅ": [[(0.55, 1.0), (0.44, 0.55, 1), (0.0, 0.0)], [(0.47, 0.66), (0.70, 0.30, 1), (1.0, 0.02)]],
    "ㅇ": oval(0.5, 0.5, 0.48, 0.48),
    "ㅈ": [[(0.03, 0.94), (0.97, 0.97)], [(0.55, 0.95), (0.42, 0.45, 1), (0.0, 0.0)], [(0.46, 0.56), (0.70, 0.24, 1), (1.0, 0.02)]],
    "ㅊ": [[(0.49, 1.0), (0.51, 0.82)], [(0.03, 0.75), (0.97, 0.78)], [(0.54, 0.76), (0.42, 0.36, 1), (0.0, 0.0)], [(0.46, 0.45), (0.70, 0.19, 1), (1.0, 0.02)]],
    "ㅌ": [[(0.0, 0.95), (0.94, 0.98)], [(0.07, 0.52), (0.88, 0.54)], [(0.07, 0.97), (0.05, 0.05), (1.0, 0.08)]],
    "ㅍ": [[(0.0, 0.94), (1.0, 0.97)], [(0.21, 0.94), (0.25, 0.06)], [(0.79, 0.94), (0.75, 0.06)], [(0.0, 0.04), (1.0, 0.07)]],
    "ㅎ": [[(0.49, 1.0), (0.51, 0.86)], [(0.02, 0.76), (0.98, 0.79)]] + oval(0.5, 0.29, 0.40, 0.29),
}
TWO = {"ㄲ": "ㄱㄱ", "ㄸ": "ㄷㄷ", "ㅃ": "ㅂㅂ", "ㅆ": "ㅅㅅ", "ㅉ": "ㅈㅈ", "ㄳ": "ㄱㅅ", "ㄵ": "ㄴㅈ", "ㄶ": "ㄴㅎ", "ㄺ": "ㄹㄱ", "ㄻ": "ㄹㅁ", "ㄼ": "ㄹㅂ",
       "ㄽ": "ㄹㅅ", "ㄾ": "ㄹㅌ", "ㄿ": "ㄹㅍ", "ㅀ": "ㄹㅎ", "ㅄ": "ㅂㅅ"}
FIRST = "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"
VOWEL = "ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ"
LAST = " ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ"

# the vowels that stand beside: how wide (parts of a syllable), and their strokes; "t" = a tick, laid at one or two heights
SIDE = {
    "ㅣ": (0.10, [[(0.5, 1.0), (0.45, 0.0)]]),
    "ㅏ": (0.33, [[(0.15, 1.0), (0.12, 0.0)], [(0.15, 0.53), (1.0, 0.55)]]),
    "ㅑ": (0.33, [[(0.15, 1.0), (0.12, 0.0)], [(0.15, 0.66), (1.0, 0.68)], [(0.15, 0.41), (1.0, 0.43)]]),
    "ㅓ": (0.33, [[(0.88, 1.0), (0.85, 0.0)], [(0.0, 0.53), (0.86, 0.55)]]),
    "ㅕ": (0.33, [[(0.88, 1.0), (0.85, 0.0)], [(0.0, 0.67), (0.86, 0.69)], [(0.0, 0.41), (0.86, 0.43)]]),
    "ㅐ": (0.38, [[(0.12, 0.96), (0.12, 0.04)], [(0.92, 1.0), (0.89, 0.0)], [(0.12, 0.52), (0.9, 0.54)]]),
    "ㅒ": (0.40, [[(0.12, 0.96), (0.12, 0.04)], [(0.92, 1.0), (0.89, 0.0)], [(0.12, 0.64), (0.9, 0.66)], [(0.12, 0.40), (0.9, 0.42)]]),
    "ㅔ": (0.52, [[(0.47, 0.96), (0.46, 0.04)], [(0.95, 1.0), (0.94, 0.0)], [(0.0, 0.52), (0.46, 0.54)]]),
    "ㅖ": (0.52, [[(0.47, 0.96), (0.46, 0.04)], [(0.95, 1.0), (0.94, 0.0)], [(0.0, 0.66), (0.46, 0.68)], [(0.0, 0.40), (0.46, 0.42)]]),
}
# the vowels that lie below
UNDER = {
    "ㅡ": [[(0.0, 0.42), (1.0, 0.47)]],
    "ㅗ": [[(0.0, 0.08), (1.0, 0.13)], [(0.49, 1.0), (0.50, 0.10)]],
    "ㅛ": [[(0.0, 0.08), (1.0, 0.13)], [(0.31, 1.0), (0.33, 0.10)], [(0.69, 1.0), (0.67, 0.11)]],
    "ㅜ": [[(0.0, 0.88), (1.0, 0.93)], [(0.51, 0.90), (0.49, 0.0)]],
    "ㅠ": [[(0.0, 0.88), (1.0, 0.93)], [(0.33, 0.90), (0.29, 0.0)], [(0.67, 0.90), (0.69, 0.0)]],
}
BOTH = {"ㅘ": "ㅗㅏ", "ㅙ": "ㅗㅐ", "ㅚ": "ㅗㅣ", "ㅝ": "ㅜㅓ", "ㅞ": "ㅜㅔ", "ㅟ": "ㅜㅣ", "ㅢ": "ㅡㅣ"}

# capitals and figures: how wide (parts of their height), strokes
LATIN = {
    "A": (0.40, [[(0.0, 0.0), (0.46, 1.0), (1.0, 0.0)], [(0.14, 0.26), (0.84, 0.28)]]),
    "B": (0.36, [[(0.06, 1.0), (0.04, 0.0)], [(0.04, 0.97), (0.62, 0.95, 1), (0.84, 0.76, 1), (0.60, 0.56, 1), (0.06, 0.53)], [(0.10, 0.53), (0.72, 0.49, 1), (0.98, 0.26, 1), (0.66, 0.04, 1), (0.02, 0.03)]]),
    "C": (0.36, [[(1.0, 0.80), (0.84, 0.96, 1), (0.54, 1.0, 1), (0.16, 0.84, 1), (0.02, 0.48, 1), (0.14, 0.14, 1), (0.50, 0.0, 1), (0.84, 0.06, 1), (1.0, 0.20)]]),
    "D": (0.37, [[(0.06, 1.0), (0.05, 0.0)], [(0.0, 0.97), (0.50, 0.94, 1), (0.88, 0.76, 1), (1.0, 0.44, 1), (0.82, 0.14, 1), (0.42, 0.03, 1), (0.0, 0.03)]]),
    "E": (0.31, [[(0.98, 0.97), (0.04, 0.95), (0.05, 0.03), (1.0, 0.05)], [(0.06, 0.50), (0.86, 0.53)]]),
    "F": (0.30, [[(1.0, 0.97), (0.04, 0.95), (0.05, 0.0)], [(0.06, 0.50), (0.84, 0.53)]]),
    "G": (0.38, [[(0.98, 0.82), (0.80, 0.97, 1), (0.50, 1.0, 1), (0.14, 0.82, 1), (0.02, 0.46, 1), (0.16, 0.12, 1), (0.52, 0.0, 1), (0.94, 0.10), (0.96, 0.44), (0.58, 0.43)]]),
    "H": (0.37, [[(0.05, 1.0), (0.03, 0.0)], [(0.97, 1.0), (0.96, 0.0)], [(0.04, 0.50), (0.96, 0.52)]]),
    "I": (0.06, [[(0.55, 1.0), (0.45, 0.0)]]),
    "J": (0.30, [[(0.94, 1.0), (0.93, 0.24, 1), (0.62, 0.02, 1), (0.22, 0.05, 1), (0.0, 0.24)]]),
    "K": (0.36, [[(0.06, 1.0), (0.04, 0.0)], [(0.95, 0.99), (0.07, 0.42)], [(0.30, 0.56), (1.0, 0.0)]]),
    "L": (0.30, [[(0.06, 1.0), (0.04, 0.04), (1.0, 0.06)]]),
    "M": (0.50, [[(0.02, 0.0), (0.10, 1.0), (0.46, 0.40), (0.86, 1.0), (0.98, 0.0)]]),
    "N": (0.40, [[(0.03, 0.0), (0.05, 1.0)], [(0.04, 0.99), (0.90, 0.02)], [(0.95, 1.0), (0.96, 0.0)]]),
    "O": (0.40, oval(0.5, 0.5, 0.49, 0.5)),
    "P": (0.34, [[(0.06, 1.0), (0.05, 0.0)], [(0.0, 0.97), (0.62, 0.95, 1), (0.98, 0.74, 1), (0.66, 0.48, 1), (0.06, 0.44)]]),
    "Q": (0.40, oval(0.5, 0.5, 0.49, 0.5) + [[(0.58, 0.24), (1.02, -0.06)]]),
    "R": (0.36, [[(0.06, 1.0), (0.05, 0.0)], [(0.0, 0.97), (0.62, 0.95, 1), (0.94, 0.75, 1), (0.64, 0.52, 1), (0.06, 0.49)], [(0.42, 0.50), (1.0, 0.0)]]),
    "S": (0.34, [[(0.96, 0.84), (0.78, 0.97, 1), (0.44, 0.99, 1), (0.10, 0.80, 1), (0.24, 0.58, 1), (0.74, 0.43, 1), (0.96, 0.22, 1), (0.66, 0.02, 1), (0.26, 0.02, 1), (0.0, 0.18)]]),
    "T": (0.36, [[(0.0, 0.95), (1.0, 0.98)], [(0.52, 0.96), (0.48, 0.0)]]),
    "U": (0.37, [[(0.03, 1.0), (0.04, 0.26, 1), (0.28, 0.02, 1), (0.70, 0.02, 1), (0.94, 0.26, 1), (0.97, 1.0)]]),
    "V": (0.38, [[(0.0, 1.0), (0.48, 0.0), (1.0, 1.0)]]),
    "W": (0.54, [[(0.0, 1.0), (0.24, 0.0), (0.52, 0.66), (0.78, 0.0), (1.0, 1.0)]]),
    "X": (0.37, [[(0.03, 1.0), (1.0, 0.0)], [(0.95, 1.0), (0.0, 0.0)]]),
    "Y": (0.37, [[(0.0, 1.0), (0.48, 0.50)], [(1.0, 1.0), (0.48, 0.48), (0.46, 0.0)]]),
    "Z": (0.36, [[(0.02, 0.95), (0.97, 0.98), (0.03, 0.03), (1.0, 0.05)]]),
    "0": (0.36, oval(0.5, 0.5, 0.48, 0.5)),
    "1": (0.17, [[(0.0, 0.78), (0.72, 0.99), (0.66, 0.0)]]),
    "2": (0.36, [[(0.02, 0.76), (0.18, 0.95, 1), (0.52, 1.0, 1), (0.88, 0.84, 1), (0.84, 0.58, 1), (0.42, 0.26, 1), (0.02, 0.03), (1.0, 0.05)]]),
    "3": (0.34, [[(0.02, 0.86), (0.28, 0.99, 1), (0.70, 0.96, 1), (0.88, 0.76, 1), (0.70, 0.60, 1), (0.34, 0.54), (0.78, 0.47, 1), (0.98, 0.26, 1), (0.74, 0.04, 1), (0.34, 0.0, 1), (0.0, 0.14)]]),
    "4": (0.38, [[(0.66, 1.0), (0.0, 0.32), (1.0, 0.34)], [(0.74, 0.62), (0.72, 0.0)]]),
    "5": (0.34, [[(0.94, 0.97), (0.14, 0.95), (0.08, 0.56), (0.44, 0.64, 1), (0.86, 0.50, 1), (0.96, 0.26, 1), (0.70, 0.04, 1), (0.32, 0.0, 1), (0.0, 0.12)]]),
    "6": (0.35, [[(0.82, 0.98), (0.36, 0.80, 1), (0.06, 0.42, 1), (0.12, 0.12, 1), (0.48, 0.0, 1), (0.88, 0.10, 1), (0.95, 0.34, 1), (0.66, 0.53, 1), (0.30, 0.48, 1), (0.08, 0.30)]]),
    "7": (0.34, [[(0.0, 0.94), (0.97, 0.97), (0.62, 0.50, 1), (0.36, 0.0)]]),
    "8": (0.35, [[(0.40, 0.50), (0.74, 0.62, 1), (0.88, 0.80, 1), (0.52, 1.0, 1), (0.14, 0.82, 1), (0.28, 0.62, 1), (0.74, 0.42, 1), (0.97, 0.22, 1), (0.54, 0.0, 1), (0.04, 0.20, 1), (0.20, 0.40, 1), (0.46, 0.51)]]),
    "9": (0.35, [[(0.92, 0.70), (0.64, 0.50, 1), (0.28, 0.50, 1), (0.05, 0.72, 1), (0.30, 0.97, 1), (0.70, 0.97, 1), (0.95, 0.74, 1), (0.86, 0.36, 1), (0.48, 0.0)]]),
    "!": (0.05, [[(0.55, 1.0), (0.45, 0.30)], [(0.42, 0.09), (0.44, 0.0)]]),
    "?": (0.30, [[(0.0, 0.80), (0.26, 0.98, 1), (0.70, 0.97, 1), (0.95, 0.76, 1), (0.60, 0.52, 1), (0.48, 0.30)], [(0.46, 0.09), (0.47, 0.0)]]),
    ".": (0.05, [[(0.45, 0.10), (0.5, 0.0)]]),
    ",": (0.06, [[(0.8, 0.10), (0.1, -0.10)]]),
    ":": (0.05, [[(0.45, 0.66), (0.5, 0.56)], [(0.45, 0.20), (0.5, 0.10)]]),
    "·": (0.07, [[(0.2, 0.52), (0.5, 0.42)]]),
    "-": (0.22, [[(0.0, 0.43), (1.0, 0.46)]]),
    "+": (0.30, [[(0.0, 0.44), (1.0, 0.47)], [(0.5, 0.64), (0.49, 0.27)]]),
    "×": (0.26, [[(0.0, 0.62), (1.0, 0.26)], [(0.97, 0.63), (0.03, 0.25)]]),
    "/": (0.30, [[(1.0, 1.04), (0.0, -0.06)]]),
    "(": (0.13, [[(1.0, 1.06), (0.15, 0.78, 1), (0.0, 0.45, 1), (0.2, 0.12, 1), (1.0, -0.12)]]),
    ")": (0.13, [[(0.0, 1.06), (0.85, 0.78, 1), (1.0, 0.45, 1), (0.8, 0.12, 1), (0.0, -0.12)]]),
    "%": (0.46, oval(0.20, 0.78, 0.18, 0.20) + oval(0.80, 0.22, 0.18, 0.20) + [[(0.86, 1.0), (0.12, 0.0)]]),
    "'": (0.05, [[(0.55, 1.02), (0.4, 0.84)]]),
    "~": (0.32, [[(0.0, 0.40), (0.26, 0.53, 1), (0.70, 0.40, 1), (1.0, 0.52)]]),
}


# --- the pen -------------------------------------------------------------------------------------------------

def way(points):
    """the points the pen goes through, close together: sharp where it turns, round where it glides"""
    pts = [np.array(p[:2], float) for p in points]
    soft = [len(p) > 2 for p in points]
    out = []
    i = 0
    while i < len(pts) - 1:
        j = i + 1
        while j < len(pts) - 1 and soft[j]:
            j += 1
        run = pts[i:j + 1]
        if len(run) == 2:
            seg = [run[0] + (run[1] - run[0]) * k / 18 for k in range(19)]
        else:
            seg = []
            for k in range(len(run) - 1):
                p1, p2 = run[k], run[k + 1]
                p0 = run[k - 1] if k > 0 else p1 * 2 - p2
                p3 = run[k + 2] if k + 2 < len(run) else p2 * 2 - p1
                # (centripetal: no loops where the points lie close)
                t0 = 0.0
                t1 = t0 + max(np.linalg.norm(p1 - p0), 1e-6) ** 0.5
                t2 = t1 + max(np.linalg.norm(p2 - p1), 1e-6) ** 0.5
                t3 = t2 + max(np.linalg.norm(p3 - p2), 1e-6) ** 0.5
                for s in range(17 if k == len(run) - 2 else 16):
                    t = t1 + (t2 - t1) * s / 16
                    a1 = (t1 - t) / (t1 - t0) * p0 + (t - t0) / (t1 - t0) * p1
                    a2 = (t2 - t) / (t2 - t1) * p1 + (t - t1) / (t2 - t1) * p2
                    a3 = (t3 - t) / (t3 - t2) * p2 + (t - t2) / (t3 - t2) * p3
                    b1 = (t2 - t) / (t2 - t0) * a1 + (t - t0) / (t2 - t0) * a2
                    b2 = (t3 - t) / (t3 - t1) * a2 + (t - t1) / (t3 - t1) * a3
                    seg.append((t2 - t) / (t2 - t1) * b1 + (t - t1) / (t2 - t1) * b2)
        out += seg if not out else seg[1:]
        i = j
    return np.array(out)


def pen(line, thick, rng, waver):
    """one stroke: `line` in units, `thick` wide; it wavers a little, swells and thins, and its ends are cut off square"""
    steps = np.linalg.norm(np.diff(line, axis=0), axis=1)
    far = np.concatenate([[0.0], np.cumsum(steps)])
    long = far[-1]
    ph = [rng.uniform(0, math.tau) for _ in range(5)]
    amp = waver * min(1.0, long / 900.0)
    n = len(line)
    shape = []
    pts, half = [], []
    for i in range(n):
        d = line[min(i + 1, n - 1)] - line[max(i - 1, 0)]
        d = d / max(np.linalg.norm(d), 1e-6)
        side = np.array([-d[1], d[0]])
        s = far[i]
        off = amp * (math.sin(s / 330.0 + ph[0]) * 0.75 + math.sin(s / 128.0 + ph[1]) * 0.25)
        pts.append(line[i] + side * off)
        half.append(thick * 0.5 * (1.0 + 0.075 * math.sin(s / 240.0 + ph[2]) + 0.035 * math.sin(s / 74.0 + ph[3]) - 0.05 * math.cos(math.pi * s / max(long, 1.0))))
    # a little past both ends, so that the cut ends stand where the letter ends (and nobody holds a pen at a right angle)
    def side_of(i):
        d = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        d = d / max(np.linalg.norm(d), 1e-6)
        return d, np.array([-d[1], d[0]])

    # cut at the sharp turns: between two of them the ink is one band, and a disc fills the elbow
    turns = [0]
    for i in range(1, n - 1):
        u, v = pts[i] - pts[i - 1], pts[i + 1] - pts[i]
        if np.dot(u, v) < 0.8 * np.linalg.norm(u) * np.linalg.norm(v):
            turns.append(i)
            shape.append(Point(pts[i]).buffer(half[i], 8))
    turns.append(n - 1)
    tilt = thick * 0.10 * math.sin(ph[4])
    for a, b in zip(turns, turns[1:]):
        left, right = [], []
        for i in range(a, b + 1):
            if i == a or i == b:
                d = pts[i + 1] - pts[i] if i == a else pts[i] - pts[i - 1]
                d = d / max(np.linalg.norm(d), 1e-6)
                side = np.array([-d[1], d[0]])
                push = d * (thick * 0.16 * (-1.0 if i == 0 else 1.0 if i == n - 1 else 0.0))
                lean = d * (tilt if i in (0, n - 1) else 0.0)
            else:
                d, side = side_of(i)
                push = lean = np.zeros(2)
            left.append(pts[i] + push + side * half[i] + lean)
            right.append(pts[i] + push - side * half[i] - lean)
        band = Polygon(left + right[::-1])
        shape.append(band if band.is_valid else unary_union([Polygon([left[k], left[k + 1], right[k + 1], right[k]]).buffer(0.01) for k in range(len(left) - 1)]))
    return unary_union(shape)


def ink(strokes, box, thick, seed, waver=13.0, slant=0.0):
    """strokes in a letter's box -> the shape of their ink. box = x, y, w, h in units"""
    rng = random.Random(seed)
    x, y, w, h = box
    out = []
    for st in strokes:
        ln = way(st)
        out.append(pen(ln * np.array([w, h]) + np.array([x, y]), thick, rng, waver))
    return out


def clean(shape, thick):
    """soft corners, no crumbs"""
    r = thick * 0.13
    s = shape.buffer(r * 0.5).buffer(-r * 1.5).buffer(r)
    s = s.simplify(1.1)
    polys = list(s.geoms) if isinstance(s, MultiPolygon) else [s]
    return [p for p in polys if p.area > thick * thick * 0.2]


# --- letters -------------------------------------------------------------------------------------------------

def jamo(ch, where):
    """[(strokes, x0, x1)]: a letter of the alphabet, or two side by side. where = side | over | last"""
    if ch == "ㅃ":                                   # the upright in the middle belongs to both: two of them side by side are a blot
        return [([[(0.03, 1.0), (0.04, 0.02)], [(0.97, 1.0), (0.96, 0.0)], [(0.49, 1.0), (0.50, 0.02)], [(0.03, 0.53), (0.97, 0.55)],
                  [(0.03, 0.05), (0.97, 0.06)]], 0.0, 1.0)]
    if ch in TWO:
        a, b = TWO[ch]
        gap = 0.10
        return [(st, x0 * (0.5 - gap / 2), x1 * (0.5 - gap / 2)) for st, x0, x1 in jamo(a, where if a == b else "last")] + \
               [(st, 0.5 + gap / 2 + x0 * (0.5 - gap / 2), 0.5 + gap / 2 + x1 * (0.5 - gap / 2)) for st, x0, x1 in jamo(b, where if a == b else "last")]
    if ch in "ㄱㅋ":
        st = G_SIDE if where == "side" else G_OVER
        if ch == "ㅋ":
            st = st + ([[(0.04, 0.53), (0.80, 0.55)]] if where == "side" else [[(0.03, 0.49), (0.92, 0.51)]])
        return [(st, 0.0, 1.0)]
    return [(JAMO[ch], 0.0, 1.0)]


def syllable(code, width, thick):
    """The outline of one syllable and its width. Its first letter keeps clear of an upright beside it (ㅇ and ㅏ that touch are
    read as another letter) and of a bar under it (ㄷ on ㅜ is a blot): it is made smaller until there is air between the two."""
    cut = 0.0
    while True:
        shape, wide, air = _syllable(code, width, thick, cut)
        if air >= AIR or cut > 0.2:
            return shape, wide
        cut += 0.015


def _syllable(code, width, thick, cut):
    n = code - 0xAC00
    a, v, z = FIRST[n // 588], VOWEL[n % 588 // 28], LAST[n % 28]
    last = z != " "
    H = (HAN_TOP - HAN_FOOT) * UPEM
    parts = []                                      # (strokes, x0, y0, x1, y1) in parts of the syllable; the first letter first
    near = []                                       # what stands beside it or lies under it: the long strokes only
    double = a in TWO
    # heavy syllables are a little wider
    W = width * (1.0 + (0.13 if v in "ㅐㅒ" else 0.20 if v in "ㅔㅖ" else 0.22 if v in "ㅙㅞ" else 0.0) + (0.24 if a in "ㅃㅉ" else 0.14 if double else 0.0) + (0.05 if v in BOTH else 0.0) + (0.06 if z in TWO else 0.0))

    def put(ch, where, x0, y0, x1, y1):
        for st, u0, u1 in jamo(ch, where):
            parts.append((st, x0 + (x1 - x0) * u0, y0, x0 + (x1 - x0) * u1, y1))

    begins = 2 if double and a != "ㅃ" else 1        # how many of the parts are the first letter
    if v in SIDE:
        vw, vs = SIDE[v]
        vw *= width / W * (1.13 if v in "ㅐㅒ" else 1.08 if v in "ㅔㅖ" else 1.0)
        reach = 0.12 if v in "ㅓㅔㅕㅖ" else 0.0       # (its tick reaches towards the first letter)
        right = 1.0 - vw - 0.12 + reach * 0.35
        if v == "ㅣ":
            right = 0.70
        if a in "ㅁㅂㅃㅍ":
            right -= 0.05                           # (its own right side would lean on the vowel)
        right -= cut
        if last:
            put(a, "side", 0.02, 0.46 if a in "ㅎㅊ" else 0.50, right, 1.0 if a in "ㅎㅊ" else 0.97)
            parts.append((vs, 1.0 - vw, 0.40, 1.0, 1.0))
            put(z, "last", 0.16, 0.0, 0.98, 0.31)
        else:
            put(a, "side", 0.0, 0.17, right, 0.86)
            parts.append((vs, 1.0 - vw, 0.0, 1.0, 1.0))
    elif v in UNDER:
        flat = v == "ㅡ"
        lift = cut if v in "ㅡㅜㅠ" else 0.0
        if last:
            tall = 0.05 if a in "ㅎㅊㄹㅌㅍ" else 0.0     # (many lines lie over each other in it)
            put(a, "over", 0.14, (0.68 if not flat else 0.62) - tall + lift, 0.86, 1.0)
            parts.append((UNDER[v], 0.0, 0.38 - lift * 0.3, 1.0, (0.62 if not flat else 0.52) - tall - lift * 0.6))
            put(z, "last", 0.12, 0.0, 0.88, 0.29)
        else:
            up = v in "ㅗㅛ"
            put(a, "over", 0.12, (0.44 if up else 0.52) - (0.04 if a in "ㅎㅊ" else 0.0) + lift, 0.88, 1.0)
            parts.append((UNDER[v], 0.0, 0.05, 1.0, 0.36) if up else (UNDER[v], 0.0, 0.10, 1.0, 0.40) if flat else (UNDER[v], 0.0, 0.0, 1.0, 0.42))
    else:
        low, side = BOTH[v]
        vw, vs = SIDE[side]
        vw *= 0.82 if side != "ㅣ" else 1.0
        right = 1.0 - vw - (0.10 if side in "ㅏㅣㅐ" else 0.02)
        first = right - cut
        lift = cut if low != "ㅗ" else 0.0
        if last:
            put(a, "over", 0.06, 0.70 + lift * 0.7, first - 0.04, 0.99)
            parts.append((UNDER[low], 0.0, 0.43, right + 0.02, 0.63))
            parts.append((vs, 1.0 - vw, 0.38, 1.0, 1.0))
            put(z, "last", 0.16, 0.0, 0.96, 0.29)
        else:
            put(a, "over", 0.05, 0.52 + lift, first - 0.05, 0.95)
            parts.append((UNDER[low], 0.0, 0.12, right + 0.02, 0.42))
            parts.append((vs, 1.0 - vw, 0.0, 1.0, 1.0))
    for st, x0, y0, x1, y1 in parts[begins:]:
        if v in BOTH or v in SIDE:
            if x1 == 1.0:
                near.append(([q for q in st if abs(q[0][0] - q[-1][0]) < 0.1], x0, y0, x1, y1))
        if st in (UNDER["ㅡ"], UNDER["ㅜ"], UNDER["ㅠ"]):
            near.append((st[:1], x0, y0, x1, y1))
    # a crowded syllable is written with less pressure
    many = sum(len(p[0]) for p in parts)
    t = thick * max(0.66, 1.0 - 0.034 * max(0, many - 5))
    inset = t * 0.5

    def box(x0, y0, x1, y1):
        return (inset + x0 * (W - 2 * inset), HAN_FOOT * UPEM + inset + y0 * (H - 2 * inset), (x1 - x0) * (W - 2 * inset), (y1 - y0) * (H - 2 * inset))

    drawn = [ink(p[0], box(*p[1:]), t, code * 31 + k) for k, p in enumerate(parts)]
    air = 9.0
    if near:
        beside = unary_union(sum([ink(p[0], box(*p[1:]), t, code) for p in near], []))
        air = unary_union(sum(drawn[:begins], [])).distance(beside) / t
    return clean(unary_union(sum(drawn, [])), t), W, air


def latin(ch, high, thick, widen=1.0):
    w, st = LATIN[ch]
    h = high * UPEM
    inset = thick * 0.5
    wide = max(w * h * widen, 1.0)
    shape = ink(st, (inset, inset, wide, h - 2 * inset), thick, ord(ch) * 57 + int(high * 100))
    return clean(unary_union(shape), thick), wide + 2 * inset


def glyph(polys, dx):
    p = TTGlyphPen(None)
    for poly in polys:
        for ring, outer in [(poly.exterior, True)] + [(r, False) for r in poly.interiors]:
            c = [(round(x + dx), round(y)) for x, y in ring.coords[:-1]]
            area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(c, c[1:] + c[:1]))
            if (area > 0) == outer:                 # (TrueType: the outside runs clockwise)
                c.reverse()
            c = [q for i, q in enumerate(c) if q != c[i - 1]]
            if len(c) < 3:
                continue
            p.moveTo(c[0])
            for q in c[1:]:
                p.lineTo(q)
            p.closePath()
    return p.glyph()


def build(path, family, letters, space):
    names = [".notdef", "space"] + ["u%04X" % ord(c) for c in letters]
    glyphs = {".notdef": TTGlyphPen(None).glyph(), "space": TTGlyphPen(None).glyph()}
    metrics = {".notdef": (space, 0), "space": (space, 0)}
    for c, (polys, adv, left) in letters.items():
        g = glyph(polys, left)
        n = "u%04X" % ord(c)
        glyphs[n] = g
        metrics[n] = (round(adv), 0)
    fb = FontBuilder(UPEM, isTTF=True)
    fb.setupGlyphOrder(names)
    fb.setupCharacterMap({32: "space", 160: "space", **{ord(c): "u%04X" % ord(c) for c in letters}})
    fb.setupGlyf(glyphs)
    glyf = fb.font["glyf"]
    fb.setupHorizontalMetrics({n: (a, glyf[n].xMin if glyf[n].numberOfContours else 0) for n, (a, _l) in metrics.items()})
    fb.setupHorizontalHeader(ascent=ASC, descent=-DESC)
    fb.setupNameTable({"familyName": family, "styleName": "Regular", "uniqueFontIdentifier": family + " 1", "fullName": family, "psName": family.replace(" ", ""), "version": "Version 1.0"})
    fb.setupOS2(sTypoAscender=ASC, sTypoDescender=-DESC, usWinAscent=ASC, usWinDescent=DESC, sTypoLineGap=0)
    fb.setupPost()
    fb.font["head"].created = fb.font["head"].modified = 3849984000      # (the same file every time)
    fb.font.recalcTimestamp = False
    fb.save(path)
    print("%s: %d letters, %d KB" % (os.path.basename(path), len(letters), os.path.getsize(path) // 1024))


def common_syllables():
    """the 2350 of KS X 1001 (a rarer one is written in Pretendard: G._sign)"""
    return [c for c in range(0xAC00, 0xD7A4) if len(chr(c).encode("euc_kr", "replace")) == 2]


def main():
    here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "fonts")
    thick = 0.080 * UPEM
    side = 0.050 * UPEM
    words = {}
    codes = common_syllables() if len(sys.argv) < 2 else sorted({ord(c) for c in sys.argv[1] if ord(c) >= 0xAC00})      # (a few of them only: to look at)
    with multiprocessing.Pool() as pool:
        for code, (polys, w) in zip(codes, pool.starmap(syllable, [(c, 0.530 * UPEM, thick) for c in codes], 40)):
            words[chr(code)] = (polys, w + side * 2, side)
    for ch in LATIN:
        polys, w = latin(ch, CAP, thick)
        words[ch] = (polys, w + side * 2.2, side * 1.1)
    build(os.path.join(here, "Sign.ttf"), "Ascend Sign", words, round(0.26 * UPEM))
    tall = {}
    thin = 0.060 * UPEM
    for ch in LATIN:
        polys, w = latin(ch, TALL, thin, 0.74)
        tall[ch] = (polys, w + side * 2.0, side)
    build(os.path.join(here, "Sign-Tall.ttf"), "Ascend Sign Tall", tall, round(0.20 * UPEM))


if __name__ == "__main__":
    main()
