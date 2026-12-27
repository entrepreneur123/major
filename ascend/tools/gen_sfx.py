#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""ASCEND - offline procedural SFX synthesiser (numpy only, deterministic).

usage:
    python3 gen_sfx.py <out_dir>                    # render every id + bgm_loop.wav, then verify
    python3 gen_sfx.py <out_dir> --only hit_heavy,kill
    python3 gen_sfx.py <out_dir> --no-bgm
    python3 gen_sfx.py <out_dir> --manifest FILE.md # also write the manifest table (full set only)
    python3 gen_sfx.py <out_dir> --check            # do not render, only verify what is on disk (every id
                                                    # must be there, and nothing without a recipe)

Output: <id>.wav, 44.1 kHz / 16-bit PCM / mono. bgm_loop.wav: 22.05 kHz mono, 882000-frame loop
plus one guard frame (a copy of frame 0), loop points 0..882000 in a RIFF 'smpl' chunk.

Mastering chain per sound (see finalize()):
    synth -> 18 Hz DC blocker -> safety fade-out -> peak to CEIL_DB -> loudness trim (<= 0 dB)
    -> trim to the -60 dBFS gate -> fade-in (3 ms, or 0.5 ms for impact-class sounds so the 1-3 ms
    transient survives) -> zero-forcing tail fade -> exact zero mean -> int16

Loudness trims are not set by ear (nobody listened). Each sound has a target for
L = (LK + LA) / 2, where LK / LA are the BS.1770 K-weighted / A-weighted max RMS over a 125 ms
sliding window (dB re full scale, not LUFS). LK follows full-range loudness, LA discounts
everything a phone speaker cannot reproduce; the mean is a proxy for "perceived loudness of a
short sound on both". The gain is min(0, target - L_at_ceiling): a sound that cannot reach its
target stays at the peak ceiling (flagged '*' in the table).

Determinism: every sound draws from its own np.random.RandomState(SEED ^ crc32(id)), so adding or
reordering sounds never changes the others.
"""
import os
import struct
import sys
import wave
import zlib
import hashlib

import numpy as np

SR = 44100               # helpers read this at call time; make_bgm() switches it temporarily
SFX_SR = 44100
BGM_SR = 22050
SEED = 0x00A5CE2D
CEIL_DB = -1.5           # peak ceiling, dBFS
SIL_DB = -60.0           # "silence" gate used for trimming and for the verifier, dBFS
FADE_IN_MS = 3.0         # sustained / whoosh / tonal sounds
FADE_IN_PERC_MS = 0.5    # impact-class sounds (set to 3.0 for a strict 3 ms everywhere)
TAIL_PAD_MS = 4.0        # zero-forcing fade after the last sample above the gate
DC_HP_HZ = 18.0
LOUD_WIN = 0.125         # s, loudness integration window
BGM_PEAK_DB = -9.0


# =============================================================================== small utils
def N(dur):
    return max(1, int(round(dur * SR)))


def T(dur):
    return np.arange(N(dur)) / SR


def lin(db):
    return 10.0 ** (db / 20.0)


def dbv(x):
    return 20.0 * np.log10(max(float(x), 1e-12))


def nrm(x):
    m = float(np.max(np.abs(x))) if len(x) else 0.0
    return x / m if m > 0 else x


def rng_for(name):
    return np.random.RandomState((SEED ^ zlib.crc32(name.encode("ascii"))) & 0xFFFFFFFF)


def _pow2(n):
    return 1 << max(1, (int(n) - 1).bit_length())


def mix(*parts):
    """parts = (signal, start_seconds, gain); returns their sum (length = latest end)."""
    parts = [(np.asarray(s, float), t0, g) for s, t0, g in parts]
    n = max(int(round(t0 * SR)) + len(s) for s, t0, g in parts)
    out = np.zeros(n)
    for s, t0, g in parts:
        i = int(round(t0 * SR))
        out[i:i + len(s)] += g * s
    return out


def fade_tail(x, ms):
    k = min(len(x), N(ms * 1e-3))
    y = np.array(x, float)
    y[-k:] *= np.cos(0.5 * np.pi * (np.arange(k) + 1) / k) ** 2
    return y


# =============================================================================== envelopes
def env_exp(dur, tau, a=0.0003):
    """exp(-t/tau) with a raised-cosine attack of `a` seconds (starts at exactly 0)."""
    t = T(dur)
    e = np.exp(-t / tau)
    na = min(len(t), int(a * SR))
    if na > 1:
        e[:na] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(na) / na)
    return e


def env_bell(dur, peak=0.5, pr=1.0, pf=1.0):
    """asymmetric bell: sin^2 rise to `peak` (fraction of dur), cos^2 fall; pr/pf sharpen."""
    n = N(dur)
    u = np.arange(n) / n
    rise = np.sin(0.5 * np.pi * np.clip(u / peak, 0, 1)) ** (2 * pr)
    fall = np.cos(0.5 * np.pi * np.clip((u - peak) / (1 - peak), 0, 1)) ** (2 * pf)
    return np.where(u < peak, rise, fall)


def env_pts(dur, pts):
    """piecewise-linear envelope through (seconds, value) points (ADSR and friends)."""
    xs, ys = zip(*pts)
    return np.interp(T(dur), xs, ys)


def env_adsr(dur, a, d, s, r):
    return env_pts(dur, [(0, 0), (a, 1), (a + d, s), (max(a + d, dur - r), s), (dur, 0)])


# =============================================================================== pitch + oscillators
def glide(dur, f0, f1, tau=None):
    """pitch sweep f0 -> f1: exponential approach with time constant tau, else log-linear."""
    t = T(dur)
    if tau:
        return f1 + (f0 - f1) * np.exp(-t / tau)
    return f0 * (f1 / f0) ** (t / max(t[-1], 1e-9))


def fpts(dur, pts):
    """log-interpolated frequency trajectory through (fraction 0..1, Hz) points."""
    xs, ys = zip(*pts)
    return np.exp(np.interp(np.linspace(0, 1, N(dur)), xs, np.log(ys)))


def phase(freq, n=None):
    f = np.asarray(freq, float)
    if f.ndim == 0:
        f = np.full(n, float(f))
    ph = np.cumsum(f) * (2 * np.pi / SR)
    return ph - ph[0]


def osc(freq, shape="sin", n=None, ph0=0.0):
    """sin / tri / band-limited additive saw and square; freq is Hz (scalar + n, or array)."""
    ph = phase(freq, n) + ph0
    if shape == "sin":
        return np.sin(ph)
    if shape == "tri":
        return (2 / np.pi) * np.arcsin(np.sin(ph))
    f = np.broadcast_to(np.asarray(freq, float), ph.shape)
    kmax = int(min(64, (0.45 * SR) / max(20.0, float(f.min()))))
    out = np.zeros_like(ph)
    for k in range(1, kmax + 1, 1 if shape == "saw" else 2):
        out += np.where(k * f < 0.45 * SR, np.sin(k * ph) / k, 0.0)
    return out * ((2 / np.pi) if shape == "saw" else (4 / np.pi))


def modal(dur, parts, a=0.0003):
    """sum of decaying sines; parts = (hz, tau_s, amp[, phase]) - wood, metal, glass, drum modes."""
    t = T(dur)
    y = np.zeros(len(t))
    for p in parts:
        f, tau, amp = p[0], p[1], p[2]
        if f < 0.45 * SR:
            y += amp * np.exp(-t / tau) * np.sin(2 * np.pi * f * t + (p[3] if len(p) > 3 else 0.0))
    na = min(len(t), int(a * SR))
    if na > 1:
        y[:na] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(na) / na)
    return y


def thump(dur, f0, f1, tau_p, tau_a, shape="sin", a=0.0003):
    """pitched body: f0 drops to f1 (time constant tau_p), amplitude decays with tau_a."""
    return osc(glide(dur, f0, f1, tau_p), shape) * env_exp(dur, tau_a, a)


def tick(f=4000.0, cycles=1.5):
    """band-limited impulse: Hann-windowed sine burst."""
    n = max(4, int(SR * cycles / f))
    return np.sin(2 * np.pi * f * np.arange(n) / SR) * np.hanning(n)


def droplet(f0, f1, dur=0.015):
    """wet blip: short rising sine."""
    return osc(glide(dur, f0, f1), "sin") * env_bell(dur, 0.25, 1.0, 1.5)


# =============================================================================== noise
def white(r, dur):
    return r.standard_normal(N(dur))


def band_noise(r, dur, lo, hi, order=2):
    """band-limited noise (FFT-shaped, Butterworth-like skirts), unit RMS. Periodic in `dur`."""
    n = N(dur)
    X = np.fft.rfft(r.standard_normal(n))
    f = np.fft.rfftfreq(n, 1.0 / SR)
    f[0] = 1e-6
    H = 1.0 / np.sqrt(1 + (lo / f) ** (2 * order)) / np.sqrt(1 + (f / hi) ** (2 * order))
    y = np.fft.irfft(X * H, n)
    return y / (np.sqrt(np.mean(y * y)) + 1e-12)


def tilt_noise(r, dur, slope=-3.0, lo=25.0):
    """coloured noise with `slope` dB/oct (-3 pink, -6 brown), flat below `lo`; unit RMS."""
    n = N(dur)
    X = np.fft.rfft(r.standard_normal(n))
    f = np.maximum(np.fft.rfftfreq(n, 1.0 / SR), lo)
    y = np.fft.irfft(X * (f / 1000.0) ** (slope / 6.0206), n)
    return y / (np.sqrt(np.mean(y * y)) + 1e-12)


def nburst(r, dur, lo, hi, tau, a=0.0002, order=2):
    """filtered noise burst with exp decay, unit peak."""
    return nrm(band_noise(r, dur, lo, hi, order) * env_exp(dur, tau, a))


def click(r, ms=1.5, lo=2500.0, hi=14000.0):
    """1-3 ms transient: band-limited noise with a ~0.1 ms attack, unit peak."""
    dur = ms * 6e-3
    return nrm(band_noise(r, dur, lo, hi) * env_exp(dur, ms * 1e-3 / 2.2, 0.00012))


def crackle(r, dur, rate0, rate1, lo, hi):
    """sparse random pops (Poisson, rate0 -> rate1 per second), band-limited: debris, sparks."""
    n = N(dur)
    rate = rate0 * (rate1 / rate0) ** np.linspace(0, 1, n)
    imp = (r.random_sample(n) < rate / SR) * r.uniform(0.3, 1.0, n) * r.choice([-1.0, 1.0], n)
    return hp(lp(imp, hi), lo)


# =============================================================================== filters
def _resp(x, hfun, tail=0.25):
    """apply a causal IIR response exactly via FFT (zero-padded so the ring-out cannot wrap)."""
    n = len(x)
    nfft = _pow2(n + int(tail * SR))
    z1 = np.exp(-2j * np.pi * np.arange(nfft // 2 + 1) / nfft)       # z^-1 on the unit circle
    return np.fft.irfft(np.fft.rfft(x, nfft) * hfun(z1), nfft)[:n]


def _rbj(kind, fc, q, g=0.0):
    fc = min(max(float(fc), 5.0), 0.49 * SR)
    w0 = 2 * np.pi * fc / SR
    c, s = np.cos(w0), np.sin(w0)
    al = s / (2 * q)
    if kind == "lp":
        b, a = [(1 - c) / 2, 1 - c, (1 - c) / 2], [1 + al, -2 * c, 1 - al]
    elif kind == "hp":
        b, a = [(1 + c) / 2, -(1 + c), (1 + c) / 2], [1 + al, -2 * c, 1 - al]
    elif kind == "bp":                                                # 0 dB peak gain
        b, a = [al, 0.0, -al], [1 + al, -2 * c, 1 - al]
    else:                                                             # "pk": peaking EQ, g dB
        A = 10 ** (g / 40.0)
        b, a = [1 + al * A, -2 * c, 1 - al * A], [1 + al / A, -2 * c, 1 - al / A]
    return b, a


def biquad(x, kind, fc, q=0.7071, g=0.0, order=1):
    b, a = _rbj(kind, fc, q, g)
    return _resp(x, lambda z: ((b[0] + b[1] * z + b[2] * z * z) / (a[0] + a[1] * z + a[2] * z * z)) ** order)


def lp(x, fc, q=0.7071, order=1):
    return biquad(x, "lp", fc, q, order=order)


def hp(x, fc, q=0.7071, order=1):
    return biquad(x, "hp", fc, q, order=order)


def bp(x, fc, q=1.0, order=1):
    return biquad(x, "bp", fc, q, order=order)


def lp1(x, fc):
    """one-pole low-pass (6 dB/oct)."""
    p = np.exp(-2 * np.pi * fc / SR)
    return _resp(x, lambda z: (1 - p) / (1 - p * z))


def hp1(x, fc):
    """one-pole high-pass (6 dB/oct)."""
    return x - lp1(x, fc)


def svf(x, fc, q=1.0, mode="bp"):
    """time-varying TPT state-variable filter (per-sample cutoff array); bp has unity peak gain."""
    n = len(x)
    fc = np.asarray(fc, float)
    fc = np.full(n, float(fc)) if fc.ndim == 0 else fc
    g = np.tan(np.pi * np.clip(fc, 10.0, 0.45 * SR) / SR)
    k = 1.0 / q
    a1 = 1.0 / (1.0 + g * (g + k))
    a2 = g * a1
    a3 = g * a2
    xl, a1, a2, a3 = x.tolist(), a1.tolist(), a2.tolist(), a3.tolist()
    v1s, v2s = [0.0] * n, [0.0] * n
    ic1 = ic2 = 0.0
    for i in range(n):
        v3 = xl[i] - ic2
        v1 = a1[i] * ic1 + a2[i] * v3
        v2 = ic2 + a2[i] * ic1 + a3[i] * v3
        ic1 = 2.0 * v1 - ic1
        ic2 = 2.0 * v2 - ic2
        v1s[i] = v1
        v2s[i] = v2
    v1, v2 = np.array(v1s), np.array(v2s)
    if mode == "lp":
        return v2
    if mode == "hp":
        return np.asarray(x) - k * v1 - v2
    return k * v1


def sweep_noise(r, dur, pts, q, mode="bp", src=None):
    """noise through a swept SVF; pts = (fraction, Hz). The core of every whoosh."""
    return svf(white(r, dur) if src is None else src, fpts(dur, pts), q, mode)


# =============================================================================== dynamics + space
def sat(x, drive=2.0):
    """tanh soft clipper, unity at |x| = 1. Feed it a peak-normalised signal."""
    return np.tanh(np.asarray(x) * drive) / np.tanh(drive)


def weight(low, mid, drive_low=2.5, drive_mid=2.0, mid_gain=0.7, glue=1.6):
    """heavy-impact bus: soft-clip the sub layer and the mid/high layer separately (so the sub
    cannot eat all the headroom and the sound still reads on small speakers), sum, glue-clip."""
    x = mix((sat(nrm(low), drive_low), 0, 1.0), (sat(nrm(mid), drive_mid), 0, mid_gain))
    return sat(nrm(x), glue)


def darken(x, f0, f1, tau):
    """time-varying low-pass whose cutoff falls f0 -> f1 (time constant tau): the highs of a
    blast die first, which keeps the onset crisp and the tail free of fizz."""
    t = np.arange(len(x)) / SR
    return svf(np.asarray(x, float), f1 + (f0 - f1) * np.exp(-t / tau), 0.7071, "lp")


def comb(x, delay_ms, fb, extra=0.0):
    """feedback comb / feedback delay: y[n] = x[n] + fb * y[n - d]; `extra` s of ring-out."""
    d = max(1, int(round(delay_ms * 1e-3 * SR)))
    y = np.concatenate([np.asarray(x, float), np.zeros(N(extra) if extra > 0 else 0)])
    for i in range(d, len(y), d):
        seg = y[i:i + d]
        seg += fb * y[i - d:i - d + len(seg)]
    return y


def _fftconv(a, b):
    n = len(a) + len(b) - 1
    nfft = _pow2(n)
    return np.fft.irfft(np.fft.rfft(a, nfft) * np.fft.rfft(b, nfft), nfft)[:n]


def reverb_ir(r, rt, lo=180.0, hi=5500.0):
    """synthetic room: decaying band noise, highs die ~2x faster; unit energy."""
    dur = max(0.03, rt * 1.1)
    t = T(dur)
    split = min(1200.0, hi * 0.5)
    ir = band_noise(r, dur, lo, split) * np.exp(-6.91 * t / rt)
    ir = ir + 0.8 * band_noise(r, dur, split, hi) * np.exp(-6.91 * t / (rt * 0.55))
    k = min(len(ir), N(0.002))
    ir[:k] *= np.linspace(0, 1, k)
    return ir / np.sqrt(np.sum(ir * ir))


def reverb(x, r, rt=0.3, wet=0.15, pre_ms=6.0, lo=180.0, hi=5500.0):
    """short convolution reverb tail (dry + wet * room); output is longer than the input."""
    if wet <= 0:
        return np.asarray(x, float)
    ir = np.concatenate([np.zeros(N(pre_ms * 1e-3)), reverb_ir(r, rt, lo, hi)])
    w = _fftconv(np.asarray(x, float), ir)
    w[:len(x)] = w[:len(x)] * wet + x
    w[len(x):] *= wet
    return w


# =============================================================================== instruments
def taiko(r, f=80.0, dur=0.6, hard=1.0, tail=1.0, drive=2.2, mid_gain=1.0):
    """drum: membrane with pitch drop (low bus) + inharmonic head modes, skin slap, stick noise
    and shell knock (mid bus, so the drum still reads on small speakers)."""
    low = mix((thump(dur, f * 2.3, f, 0.016, 0.16 * tail), 0, 1.0),
              (thump(dur, f * 1.59 * 1.5, f * 1.59, 0.012, 0.085 * tail), 0, 0.5))
    modes = modal(dur, [(f * 2.14, 0.070 * tail, 0.30), (f * 2.30, 0.060 * tail, 0.22), (f * 2.65, 0.050 * tail, 0.18),
                        (f * 2.92, 0.045 * tail, 0.14), (f * 3.60, 0.030 * tail, 0.10), (f * 4.06, 0.025 * tail, 0.08)])
    mid = mix((nrm(modes), 0, 1.0), (nburst(r, 0.10, 150, 1400, 0.025, order=1), 0, 0.7),
              (nburst(r, 0.06, 700, 5200, 0.007), 0, 0.6 * hard),
              (modal(0.12, [(f * 5.1, 0.022, 1.0), (f * 8.3, 0.014, 0.7)]), 0, 0.35),
              (click(r, 1.2, 3000, 11000), 0, 0.45 * hard))
    return weight(low, mid, drive, 1.8, mid_gain, 1.5)


def woodblock(r, f=900.0, dur=0.09, tail=1.0):
    x = mix((modal(dur, [(f, 0.030 * tail, 1.0), (f * 2.37, 0.016 * tail, 0.5), (f * 3.86, 0.008 * tail, 0.25)]), 0, 1.0),
            (click(r, 0.8, 2500, 10000), 0, 0.4))
    return nrm(x)


def ching(r, base, dur, ratios=(1.0, 1.34, 1.79, 2.41, 2.76, 3.33, 4.07, 5.4), tau0=0.16):
    """struck metal: inharmonic partials, each doubled with a slightly detuned twin (beating)."""
    parts = []
    for q in ratios:
        f = base * q * (1 + r.uniform(-0.004, 0.004))
        tau, amp = tau0 / q ** 0.8, 1.0 / q ** 0.55
        parts += [(f, tau, amp, r.uniform(0, 6.283)), (f * 1.0045, tau * 0.9, amp * 0.55, r.uniform(0, 6.283))]
    return modal(dur, parts, a=0.0004)


def brush(r, dur, pts, q, peak, grain=0.3, air=0.25, pf=1.3):
    """ink-brush whoosh: grainy noise through a swept band-pass plus an 'air' band 2.3x higher,
    low-passed above the sweep so it stays soft instead of hissy."""
    src = white(r, dur) * np.clip(1.0 + grain * 2.0 * nrm(band_noise(r, dur, 90, 420)), 0.1, None)
    fc = fpts(dur, pts)
    main = nrm(svf(src, fc, q, "bp"))
    hi = nrm(svf(src, fc * 2.3, q * 1.4, "bp"))
    e = env_bell(dur, peak, 1.2, pf) * (1 + 0.18 * nrm(band_noise(r, dur, 12, 45)))
    return lp(main + air * hi, 3.2 * float(fc.max()) * (1.0 + air)) * e


def splat(r, dur, f_hi, f_lo, tau, q=1.4):
    """ink splat: noise through a low-pass that slams shut."""
    return nrm(sweep_noise(r, dur, [(0, f_hi), (1, f_lo)], q, "lp")) * env_exp(dur, tau, 0.001)


def growl(r, dur, f_pts, rough=(26.0, 34.0), breath=0.35,
          formants=((420.0, 3.5, 1.0), (1050.0, 4.5, 0.7), (2350.0, 5.0, 0.35))):
    """monster voice: jittery saw + sub-octave, roughness AM, breath noise, formant band-passes."""
    f = fpts(dur, f_pts) * (1 + 0.035 * nrm(band_noise(r, dur, 3, 12)) + 0.012 * nrm(band_noise(r, dur, 40, 150)))
    src = osc(f, "saw") + 0.7 * osc(f * 0.5, "saw") + 0.3 * osc(f * 1.5, "saw")
    am = 0.6 + 0.4 * np.sin(phase(glide(dur, rough[0], rough[1])) + 1.5 * nrm(band_noise(r, dur, 5, 30)))
    src = nrm(src) * am + breath * 0.3 * tilt_noise(r, dur, -3.0)
    out = 0.5 * lp(src, 260)
    for fc, q, g in formants:
        out = out + g * bp(src, fc, q)
    return out


def explosion(r, dur, f0, f1, tau_boom, lp0, lp1_, tau_rum, drive, rt, wet, deb_dur, mid_gain=1.7, glue=2.2):
    """low bus (sub boom + low-pass-swept rumble); mid bus (100-700 Hz body, crack, blast roar,
    debris); room; then a low-pass that closes over the first few hundred ms."""
    rum = nrm(sweep_noise(r, dur, [(0, lp0), (0.2, lp0 * 0.3), (1, lp1_)], 0.8, "lp",
                          src=tilt_noise(r, dur, -4.5))) * env_exp(dur, tau_rum, 0.0015)
    low = mix((thump(dur, f0, f1, 0.035, tau_boom), 0, 1.0), (rum, 0, 0.8))
    body = mix((thump(min(dur, 0.6), f0 * 2.6, f1 * 2.4, 0.03, tau_boom * 0.5, "tri"), 0, 0.8),
               (nburst(r, min(dur, 0.7), 100, 700, tau_rum * 0.7, order=1), 0, 1.0))
    crack = mix((click(r, 2.0, 1500, 14000), 0, 1.0), (nburst(r, 0.10, 1500, 9000, 0.016), 0, 0.9))
    blast = nburst(r, min(dur, 0.6), 250, 3500, tau_rum * 0.55, order=1)
    deb = nrm(crackle(r, deb_dur, 1400, 40, 1000, 5000)) * env_exp(deb_dur, deb_dur / 3.0, 0.004)
    mid = mix((body, 0, 1.0), (crack, 0, 0.7), (blast, 0, 0.8), (deb, 0.02, 0.35))
    x = reverb(weight(low, mid, drive, 2.2, mid_gain, glue), r, rt=rt, wet=wet)
    return sat(nrm(darken(x, 14000.0, 2200.0, 0.12)), 1.4)


# =============================================================================== registry
REG = {}                 # id -> dict(fn, target, perc, fade_out, max_ms, desc, group)
_GROUP = [""]


def group(name):
    _GROUP[0] = name


def sfx(name, target, perc=False, fade_out=12.0, max_ms=None, desc=""):
    """target = loudness target (A-weighted 125 ms max RMS, dB re full scale)."""
    def deco(fn):
        REG[name] = dict(fn=fn, target=target, perc=perc, fade_out=fade_out, max_ms=max_ms,
                         desc=desc, group=_GROUP[0])
        return fn
    return deco


# ------------------------------------------------------------------------------- UI
group("ui")


@sfx("ui_tap", -29.0, perc=True, desc="soft wood/paper tick")
def s_ui_tap(r):
    body = modal(0.05, [(1150, 0.009, 1.0), (2710, 0.005, 0.45), (640, 0.012, 0.30)])
    return mix((body, 0, 1.0), (click(r, 0.8, 2500, 8000), 0, 0.35))


@sfx("ui_select", -28.0, perc=True, desc="brighter tok with an upward inflection")
def s_ui_select(r):
    tone = osc(glide(0.09, 760, 930, 0.012), "tri") * env_exp(0.09, 0.022, 0.001)
    ring = modal(0.09, [(1860, 0.014, 0.5), (2790, 0.008, 0.2)])
    return mix((tone, 0, 1.0), (ring, 0, 0.6), (nburst(r, 0.02, 3000, 8000, 0.004), 0, 0.25))


@sfx("ui_confirm", -20.5, perc=True, desc="heavy seal-stamp thud: low thump + wooden handle knock + ink press")
def s_ui_confirm(r):
    thud = thump(0.26, 150, 62, 0.018, 0.055)
    handle = modal(0.12, [(312, 0.024, 1.0), (523, 0.018, 0.6), (887, 0.011, 0.35), (1420, 0.007, 0.2)])
    press = nburst(r, 0.12, 80, 1300, 0.024)
    snap = nburst(r, 0.03, 1800, 6000, 0.005)
    mid = mix((handle, 0, 1.0), (press, 0, 0.6), (snap, 0, 0.45), (click(r, 1.2), 0, 0.45))
    return reverb(weight(thud, mid, 2.2, 1.8, 1.8), r, rt=0.12, wet=0.06)


@sfx("ui_deny", -26.0, perc=True, desc="two dull muted knocks, falling")
def s_ui_deny(r):
    def knock(f):
        k = modal(0.08, [(f, 0.022, 1.0), (f * 1.518, 0.014, 0.5), (f * 2.76, 0.008, 0.4)])
        return k + 0.25 * lp(osc(f * 0.5, "saw", N(0.08)) * env_exp(0.08, 0.02), 700)
    x = mix((knock(250.0), 0, 1.0), (knock(187.0), 0.078, 0.95),
            (nburst(r, 0.02, 300, 1500, 0.006), 0, 0.45), (nburst(r, 0.02, 300, 1500, 0.006), 0.078, 0.45))
    return lp(x, 2200)


@sfx("ui_ready", -25.5, desc="skill-ready ping: small bell with a grace note, beating partials")
def s_ui_ready(r):
    f = 1568.0
    ping = modal(0.33, [(f, 0.11, 1.0), (f * 1.003, 0.10, 0.5), (f * 2.0, 0.06, 0.35), (f * 2.99, 0.04, 0.22),
                        (f * 4.2, 0.028, 0.12), (f * 1.5, 0.08, 0.25)], a=0.001)
    grace = modal(0.1, [(f * 0.75, 0.03, 1.0)], a=0.001)
    return mix((grace, 0, 0.35), (ping, 0.045, 1.0), (click(r, 0.6, 4000, 12000), 0.045, 0.12))


@sfx("ui_flip", -28.5, desc="card flip: short paper fwip + edge snap")
def s_ui_flip(r):
    sw = nrm(sweep_noise(r, 0.065, [(0, 2400), (1, 5600)], 1.6)) * env_bell(0.065, 0.3, 1.0, 1.5)
    return mix((sw, 0, 1.0), (click(r, 0.7, 3000, 10000), 0.05, 0.5), (modal(0.03, [(820, 0.006, 1.0)]), 0.05, 0.2))


@sfx("card_in", -21.0, perc=True, desc="card slam: paper slap + table thump + wood knock")
def s_card_in(r):
    slap = nburst(r, 0.06, 500, 5500, 0.011)
    table = thump(0.18, 175, 84, 0.012, 0.036)
    wood = modal(0.1, [(418, 0.018, 1.0), (693, 0.013, 0.6), (1130, 0.008, 0.3)])
    flutter = nburst(r, 0.12, 2000, 6500, 0.03, a=0.004)
    x = mix((click(r, 1.2, 2500, 12000), 0, 0.7), (slap, 0, 1.0), (table, 0, 1.0), (wood, 0, 0.7), (flutter, 0.008, 0.15))
    return sat(nrm(x), 1.8)


@sfx("reroll", -25.5, desc="six rising card ticks over a sweeping riffle")
def s_reroll(r):
    parts = []
    for i in range(6):
        t0 = 0.012 + i * 0.045
        tk = nrm(bp(white(r, 0.03), 2100 * 1.09 ** i, 3.0) * env_exp(0.03, 0.008))
        tn = osc(470 * 2 ** (2 * i / 12.0), "tri", N(0.04)) * env_exp(0.04, 0.011, 0.001)
        parts += [(tk, t0, 0.8), (tn, t0, 0.45)]
    sw = nrm(sweep_noise(r, 0.32, [(0, 500), (1, 4200)], 1.3)) * env_bell(0.32, 0.7, 1.5, 1.0)
    return mix((sw, 0, 0.5), *parts)


# ------------------------------------------------------------------------------- player basics
group("player")


@sfx("swing_1", -27.0, desc="light brush whoosh, low and soft, single band, grainy")
def s_swing_1(r):
    return brush(r, 0.15, [(0, 480), (0.6, 1150), (1, 1500)], 1.1, 0.50, grain=0.45, air=0.10)


@sfx("swing_2", -26.0, desc="medium brush whoosh, two bands, more air")
def s_swing_2(r):
    return brush(r, 0.17, [(0, 620), (0.55, 1700), (1, 2300)], 1.4, 0.48, grain=0.30, air=0.40)


@sfx("swing_3", -25.0, desc="rising brush whoosh with a resonant whistle on top")
def s_swing_3(r):
    dur = 0.19
    b = brush(r, dur, [(0, 800), (0.5, 2500), (1, 3400)], 1.8, 0.45, grain=0.20, air=0.45, pf=1.6)
    wh = nrm(sweep_noise(r, dur, [(0, 1300), (1, 2900)], 9.0)) * env_bell(dur, 0.45, 1.5, 1.8)
    return b + 0.3 * wh


@sfx("swing_heavy", -22.5, desc="heavy swing: low band + sub 'womp' + mid air, slow build")
def s_swing_heavy(r):
    dur = 0.30
    low = nrm(sweep_noise(r, dur, [(0, 170), (0.55, 700), (1, 420)], 0.9))
    mid = nrm(sweep_noise(r, dur, [(0, 500), (0.5, 2200), (1, 1200)], 1.2))
    e = env_bell(dur, 0.55, 1.6, 1.0) * (1 + 0.2 * nrm(band_noise(r, dur, 10, 40)))
    womp = osc(fpts(dur, [(0, 70), (0.55, 105), (1, 80)]), "sin") * env_bell(dur, 0.55, 2.0, 1.2)
    return (low + 0.5 * mid) * e + 0.35 * womp


@sfx("slash_1", -25.0, desc="blade swish up-sweep with a thin air-cut 'shing'")
def s_slash_1(r):
    dur = 0.13
    main = nrm(sweep_noise(r, dur, [(0, 2500), (1, 6500)], 2.5)) * env_exp(dur, 0.035, 0.012)
    shing = nrm(sweep_noise(r, dur, [(0, 7000), (1, 9200)], 14.0)) * env_exp(dur, 0.030, 0.020)
    sizz = nrm(hp(white(r, dur), 9000)) * env_exp(dur, 0.015, 0.004)
    return mix((main, 0, 1.0), (shing, 0, 0.35), (sizz, 0, 0.15))


@sfx("slash_2", -25.0, desc="blade swish down-sweep, comb-coloured, with a low body band")
def s_slash_2(r):
    dur = 0.15
    main = nrm(sweep_noise(r, dur, [(0, 6200), (1, 2200)], 2.2)) * env_exp(dur, 0.042, 0.010)
    body = nrm(sweep_noise(r, dur, [(0, 950), (1, 480)], 1.2)) * env_exp(dur, 0.035, 0.012)
    return nrm(comb(main, 1.1, 0.5)) + 0.28 * body


@sfx("slash_3", -24.5, desc="wide two-stage slash: fast up-sweep, blade ring, airy tail")
def s_slash_3(r):
    dur = 0.17
    up = nrm(sweep_noise(r, dur, [(0, 1800), (0.55, 8000), (1, 6000)], 3.5)) * env_bell(dur, 0.32, 1.2, 1.8)
    ring = modal(0.12, [(5230, 0.05, 1.0), (7910, 0.035, 0.6), (6480, 0.04, 0.5)], a=0.004)
    tail = nrm(hp(white(r, dur), 6000)) * env_bell(dur, 0.5, 2.0, 1.5)
    return mix((up, 0, 1.0), (ring, 0.03, 0.16), (tail, 0, 0.3))


@sfx("thrust", -25.0, desc="stab: sharp air burst + narrow up-chirp whistle + small push")
def s_thrust(r):
    dur = 0.12
    air = nrm(lp(hp(white(r, dur), 3000, order=2), 9000)) * env_exp(dur, 0.022, 0.004)
    wh = nrm(sweep_noise(r, dur, [(0, 1200), (0.35, 4500), (1, 5200)], 11.0)) * env_exp(dur, 0.03, 0.006)
    push = osc(glide(0.06, 190, 120), "sin") * env_bell(0.06, 0.3)
    return mix((air, 0, 1.0), (wh, 0, 0.6), (push, 0, 0.12))


@sfx("dash", -23.5, desc="fast airy whip: band shoots 0.65k -> 5k then falls, high whip crest")
def s_dash(r):
    dur = 0.21
    main = nrm(sweep_noise(r, dur, [(0, 650), (0.38, 5200), (1, 1800)], 1.2)) * env_bell(dur, 0.30, 1.0, 1.6)
    whip = nrm(hp(white(r, dur), 6000, order=2)) * env_bell(dur, 0.36, 3.0, 2.5)
    tone = osc(glide(0.1, 280, 560), "sin") * env_bell(0.1, 0.4)
    return mix((main, 0, 1.0), (whip, 0, 0.45), (tone, 0, 0.12))


@sfx("graze", -26.0, desc="something shot past the ear: a thin band that drops in pitch as it goes by, no body")
def s_graze(r):
    dur = 0.19
    main = nrm(sweep_noise(r, dur, [(0, 3400), (0.34, 5200), (0.55, 2600), (1, 1100)], 1.8)) * env_bell(dur, 0.34, 2.0, 1.8)
    air = nrm(hp(white(r, dur), 7000, order=2)) * env_bell(dur, 0.32, 3.5, 3.0)
    return mix((main, 0, 1.0), (air, 0, 0.3))


@sfx("jump_land", -22.5, perc=True, desc="soft foot thud + dusty scuff")
def s_jump_land(r):
    th = thump(0.16, 125, 58, 0.016, 0.04)
    dull = nburst(r, 0.1, 60, 900, 0.024)
    scuff = nrm(band_noise(r, 0.14, 1400, 3200)) * env_bell(0.14, 0.12, 1.0, 2.5)
    x = mix((th, 0, 1.0), (dull, 0, 0.5), (scuff, 0.004, 0.35), (click(r, 1.0, 1500, 6000), 0, 0.3))
    return sat(nrm(x), 1.5)


# ------------------------------------------------------------------------------- hits
group("hit")


@sfx("hit_light_1", -21.5, perc=True, desc="light hit: click + 270->128 Hz sine drop + 1-3 kHz noise")
def s_hit_light_1(r):
    x = mix((click(r, 1.2, 3000, 11000), 0, 0.7), (thump(0.09, 270, 128, 0.010, 0.026), 0, 1.0),
            (nburst(r, 0.07, 1100, 3000, 0.015), 0, 0.8))
    return sat(nrm(x), 1.6)


@sfx("hit_light_2", -21.5, perc=True, desc="light hit, woody: tick + triangle 360->185 Hz + 905 Hz block mode")
def s_hit_light_2(r):
    x = mix((click(r, 0.9, 4000, 13000), 0, 0.6), (tick(3300, 1.5), 0, 0.4),
            (thump(0.09, 360, 185, 0.008, 0.020, "tri"), 0, 0.9),
            (modal(0.08, [(905, 0.013, 1.0), (1490, 0.008, 0.4)]), 0, 0.5),
            (nburst(r, 0.05, 1900, 4200, 0.011), 0, 0.45))
    return sat(nrm(x), 1.4)


@sfx("hit_medium_1", -19.0, perc=True, desc="medium hit: 200->82 Hz thump + broad noise body + slap")
def s_hit_medium_1(r):
    x = mix((click(r, 1.5, 2500, 10000), 0, 0.7), (thump(0.16, 200, 82, 0.014, 0.046), 0, 1.0),
            (nburst(r, 0.12, 200, 2300, 0.026), 0, 0.8), (nburst(r, 0.04, 3000, 6500, 0.007), 0, 0.6))
    return sat(nrm(x), 2.0)


@sfx("hit_medium_2", -19.0, perc=True, desc="medium hit, drum-rim: triangle 175->96 Hz + shell modes 523/831 Hz")
def s_hit_medium_2(r):
    x = mix((click(r, 1.2, 2000, 9000), 0, 0.6), (thump(0.17, 175, 96, 0.020, 0.05, "tri"), 0, 1.0),
            (modal(0.12, [(523, 0.022, 1.0), (831, 0.015, 0.6), (1340, 0.009, 0.3)]), 0, 0.5),
            (nburst(r, 0.12, 600, 1900, 0.028, order=1), 0, 0.5))
    return sat(nrm(x), 1.8)


@sfx("hit_heavy", -15.5, perc=True, desc="deep thump (135->47 Hz) + double crack, saturated, tiny room")
def s_hit_heavy(r):
    low = mix((thump(0.32, 135, 47, 0.022, 0.095), 0, 1.0), (nburst(r, 0.25, 50, 500, 0.06), 0, 0.4))
    mid = mix((click(r, 1.8, 1500, 8000), 0, 0.8), (nburst(r, 0.06, 900, 4200, 0.010), 0, 0.7),
              (nburst(r, 0.05, 700, 3500, 0.009), 0.011, 0.4), (thump(0.2, 215, 104, 0.016, 0.045, "tri"), 0, 0.8),
              (nburst(r, 0.2, 280, 2400, 0.04, order=1), 0, 1.0), (modal(0.12, [(410, 0.03, 1.0), (640, 0.02, 0.6)]), 0, 0.5))
    return darken(reverb(weight(low, mid, 2.6, 2.6, 1.5, 2.0), r, rt=0.22, wet=0.07), 12000.0, 2500.0, 0.03)


@sfx("hit_blade_1", -20.5, perc=True, desc="dry slice: high transient + 7.5k->2.4k 'shk' + thin steel ring")
def s_hit_blade_1(r):
    dur = 0.13
    sl = nrm(sweep_noise(r, dur, [(0, 7500), (1, 2400)], 2.0)) * env_exp(dur, 0.028, 0.0008)
    ring = modal(0.1, [(4630, 0.03, 1.0), (6210, 0.02, 0.6), (8140, 0.012, 0.4)])
    x = mix((click(r, 0.9, 5000, 15000), 0, 0.8), (sl, 0, 1.0), (ring, 0, 0.28),
            (thump(0.09, 210, 105, 0.012, 0.022), 0, 0.5))
    return sat(nrm(x), 1.5)


@sfx("hit_blade_2", -20.5, perc=True, desc="wet slice: slice noise + wobbling squelch formant + droplets")
def s_hit_blade_2(r):
    dur = 0.19
    sl = nrm(sweep_noise(r, 0.12, [(0, 5200), (1, 1500)], 1.8)) * env_exp(0.12, 0.03, 0.0008)
    sq = nrm(sweep_noise(r, dur, [(0, 950), (0.3, 420), (0.6, 1350), (1, 600)], 4.5)) * env_exp(dur, 0.055, 0.006)
    drops = [(droplet(700 + 260 * i, 1500 + 380 * i, 0.014), 0.045 + 0.034 * i + r.uniform(0, 0.008), 0.30 - 0.06 * i)
             for i in range(3)]
    x = mix((click(r, 1.0, 3500, 12000), 0, 0.6), (sl, 0, 0.9), (sq, 0.006, 0.75),
            (thump(0.1, 175, 88, 0.014, 0.028), 0, 0.6), *drops)
    return sat(nrm(x), 1.6)


@sfx("hit_crit", -16.0, perc=True, desc="crit: bright metallic ching (2.35 kHz cluster) over a saturated thud")
def s_hit_crit(r):
    mid = mix((click(r, 1.5, 2500, 14000), 0, 1.0), (nburst(r, 0.05, 1500, 5000, 0.009), 0, 0.6),
              (nburst(r, 0.12, 400, 2500, 0.03, order=1), 0, 0.8))
    thud = weight(thump(0.2, 165, 60, 0.018, 0.045), mid, 2.4, 2.0, 1.4, 1.8)
    x = mix((thud, 0, 0.8), (nrm(ching(r, 2350.0, 0.40)), 0, 1.0), (nburst(r, 0.06, 6000, 16000, 0.013), 0, 0.45))
    return sat(nrm(x), 1.4)


@sfx("hit_shot", -21.0, perc=True, desc="bullet impact: hard tick + 3.5 kHz snap + short ping")
def s_hit_shot(r):
    x = mix((click(r, 0.8, 4000, 15000), 0, 0.9), (tick(5200, 2), 0, 0.5),
            (nrm(bp(white(r, 0.07), 3500, 1.5) * env_exp(0.07, 0.010)), 0, 0.8),
            (thump(0.08, 330, 140, 0.007, 0.018), 0, 0.8),
            (modal(0.08, [(5480, 0.02, 1.0), (7350, 0.012, 0.5)]), 0.002, 0.22))
    return sat(nrm(x), 1.5)


@sfx("kill", -18.5, perc=True, desc="ink splat pop: 430->95 Hz pop + closing low-pass splat + droplets")
def s_kill(r):
    drops = [(droplet(520 + 230 * i, 1150 + 420 * i, 0.016), 0.055 + 0.03 * i + r.uniform(0, 0.01), 0.26 - 0.05 * i)
             for i in range(4)]
    x = mix((click(r, 1.0, 2500, 9000), 0, 0.5), (thump(0.16, 430, 95, 0.014, 0.04), 0, 1.0),
            (splat(r, 0.16, 3600, 400, 0.042), 0.002, 0.7), *drops)
    return sat(nrm(x), 1.7)


@sfx("kill_big", -15.5, perc=True, desc="big ink burst: deeper pop + sub + double splat + droplet spray")
def s_kill_big(r):
    drops = [(droplet(r.uniform(450, 900), r.uniform(1100, 2400), 0.018), 0.08 + 0.036 * i + r.uniform(0, 0.012),
              0.24 * np.exp(-i / 5.0)) for i in range(7)]
    x = mix((click(r, 1.5, 2000, 10000), 0, 0.6), (thump(0.36, 310, 55, 0.024, 0.085), 0, 1.0),
            (thump(0.3, 110, 45, 0.03, 0.09), 0, 0.6), (splat(r, 0.3, 4200, 250, 0.09), 0.002, 0.75),
            (splat(r, 0.22, 2600, 300, 0.06), 0.065, 0.5), *drops)
    return reverb(sat(nrm(x), 2.2), r, rt=0.2, wet=0.06)


# ------------------------------------------------------------------------------- ninja
group("ninja")


@sfx("mark_pop", -23.5, perc=True, desc="tick, then a 900->380 Hz pop 14 ms later")
def s_mark_pop(r):
    pop = thump(0.07, 900, 380, 0.006, 0.014)
    n = nrm(bp(white(r, 0.04), 2200, 1.2) * env_exp(0.04, 0.008))
    return mix((click(r, 0.8, 5000, 15000), 0, 0.7), (tick(6000, 2), 0, 0.3), (pop, 0.014, 1.0), (n, 0.014, 0.35))


@sfx("blink", -23.0, desc="short whip in: rising 0.9k->7k suck that ends in a snap")
def s_blink(r):
    dur = 0.078
    rise = fade_tail(nrm(sweep_noise(r, dur, [(0, 900), (1, 7200)], 1.6)) * np.linspace(0, 1, N(dur)) ** 2.2, 2.0)
    snap = mix((click(r, 1.0, 3000, 14000), 0, 1.0), (nburst(r, 0.035, 2500, 9000, 0.008), 0, 0.6),
               (thump(0.04, 520, 240, 0.006, 0.01), 0, 0.3))
    return mix((rise, 0, 0.8), (snap, dur - 0.002, 1.0))


@sfx("sheathe", -22.5, desc="dry 'chak': 25 ms steel slide, then a wood/metal click, no room")
def s_sheathe(r):
    slide = fade_tail(nrm(hp(white(r, 0.026), 3500)) * np.linspace(0.05, 1, N(0.026)) ** 1.5, 1.5)
    chak = mix((click(r, 1.0, 2500, 12000), 0, 1.0),
               (modal(0.06, [(1120, 0.010, 1.0), (1930, 0.007, 0.6), (640, 0.012, 0.4)]), 0, 0.7),
               (modal(0.06, [(4810, 0.016, 1.0), (7230, 0.009, 0.5)]), 0, 0.3),
               (nburst(r, 0.03, 1500, 6000, 0.005), 0, 0.5))
    return mix((slide, 0, 0.35), (chak, 0.025, 1.0))


@sfx("flurry_end", -13.0, perc=True, max_ms=1100, desc="detonation: click, 30 ms gap, 60 Hz boom + noise blast")
def s_flurry_end(r):
    ck = mix((click(r, 1.6, 2500, 15000), 0, 1.0), (tick(4500, 2), 0, 0.5), (modal(0.02, [(3100, 0.004, 1.0)]), 0, 0.4))
    boom = thump(0.85, 118, 60, 0.03, 0.24)                       # settles on 60 Hz
    harm = thump(0.6, 150, 120, 0.05, 0.12, "tri")
    blast = nrm(sweep_noise(r, 0.7, [(0, 6500), (0.25, 1400), (1, 280)], 0.9, "lp",
                            src=tilt_noise(r, 0.7, -3.0))) * env_exp(0.7, 0.13, 0.001)
    crack = nburst(r, 0.08, 1800, 10000, 0.012)
    deb = nrm(crackle(r, 0.45, 900, 60, 1500, 7000)) * env_exp(0.45, 0.16, 0.004)
    body = weight(mix((boom, 0, 1.0), (harm, 0, 0.3)), mix((blast, 0, 1.0), (crack, 0, 0.7), (deb, 0.03, 0.35)),
                  3.0, 2.2, 1.2, 2.2)
    body = sat(nrm(darken(reverb(body, r, rt=0.55, wet=0.13), 12000.0, 2200.0, 0.10)), 1.5)
    return mix((ck, 0, 0.8), (body, 0.032, 1.0))


# ------------------------------------------------------------------------------- pirate
group("pirate")


@sfx("gun_shot", -15.0, perc=True, max_ms=650, desc="flintlock: dry powder crack + 175->55 Hz boom + hiss, saturated")
def s_gun_shot(r):
    crack = mix((click(r, 1.5, 2000, 16000), 0, 1.0), (nburst(r, 0.09, 1800, 12000, 0.012), 0, 0.9),
                (nburst(r, 0.05, 900, 4000, 0.02), 0.004, 0.5))
    boom = thump(0.4, 175, 55, 0.016, 0.07, a=0.004)
    powder = nrm(band_noise(r, 0.25, 1400, 5200) * env_exp(0.25, 0.06, 0.002)
                 * (1 + 0.5 * nrm(band_noise(r, 0.25, 40, 160))))
    rumble = nburst(r, 0.42, 50, 520, 0.14)
    x = weight(mix((boom, 0, 1.0), (rumble, 0, 0.5)), mix((crack, 0, 1.0), (powder, 0.006, 0.35)), 3.0, 2.4, 1.7, 2.0)
    return darken(reverb(x, r, rt=0.38, wet=0.10, hi=4500), 16000.0, 3000.0, 0.06)


@sfx("keg_kick", -19.5, perc=True, desc="hollow wooden tok: barrel modes 186/371/592 Hz + cavity comb")
def s_keg_kick(r):
    x = mix((click(r, 1.0, 1500, 7000), 0, 0.5),
            (modal(0.16, [(186, 0.042, 1.0), (371, 0.030, 0.7), (592, 0.018, 0.45), (913, 0.010, 0.3),
                          (1410, 0.006, 0.15)]), 0, 1.0),
            (nburst(r, 0.05, 200, 1300, 0.009), 0, 0.45))
    return comb(sat(nrm(x), 1.6), 5.4, 0.3, extra=0.03)


@sfx("fuse", -26.0, fade_out=30.0, desc="fuse sizzle: 2.5-8 kHz hiss with fluttering level + spark pops")
def s_fuse(r):
    dur = 0.40
    hiss = band_noise(r, dur, 2500, 8000) * (0.55 + 0.45 * np.clip(nrm(band_noise(r, dur, 25, 110)), -1, 1))
    spit = crackle(r, dur, 260, 420, 2500, 12000)
    e = env_pts(dur, [(0, 0.6), (0.05, 0.85), (dur - 0.06, 1.0), (dur, 0.75)])
    return (0.8 * nrm(hiss) + 0.9 * nrm(spit)) * e


@sfx("explosion_s", -12.5, perc=True, max_ms=900, desc="small explosion: crack + 105->42 Hz boom + closing rumble + debris")
def s_explosion_s(r):
    return explosion(r, 0.6, 105, 42, 0.15, 3000, 160, 0.15, 2.6, 0.45, 0.12, 0.3)


@sfx("explosion_l", -11.5, perc=True, max_ms=1600, fade_out=60.0,
     desc="large explosion: 88->30 Hz boom + after-boom at 90 ms + long rumble + debris, hard-saturated")
def s_explosion_l(r):
    x = explosion(r, 1.25, 88, 30, 0.36, 4200, 90, 0.36, 3.3, 0.0, 0.0, 0.75, mid_gain=2.0)
    x = mix((x, 0, 1.0), (thump(0.8, 95, 46, 0.08, 0.3), 0.09, 0.3))
    return sat(nrm(reverb(sat(nrm(x), 1.4), r, rt=0.85, wet=0.17)), 2.2)


@sfx("cannon_far", -20.0, max_ms=1200, fade_out=80.0, desc="distant cannon: soft-onset boom, no highs, two terrain echoes")
def s_cannon_far(r):
    boom = thump(0.8, 82, 44, 0.05, 0.2, a=0.006)
    rum = nburst(r, 0.9, 35, 480, 0.28, a=0.008)
    x = sat(nrm(mix((boom, 0, 1.0), (rum, 0, 0.7))), 1.8)
    x = mix((x, 0, 1.0), (lp(x, 700), 0.17, 0.42), (lp(x, 450), 0.36, 0.2))
    return lp(reverb(x, r, rt=0.9, wet=0.3, pre_ms=25, hi=1500), 1300, order=2)


# ------------------------------------------------------------------------------- player state
group("state")


@sfx("hurt", -17.5, perc=True, desc="player hurt: falling low-passed saw growl + crunch + thump")
def s_hurt(r):
    gr = lp(osc(glide(0.2, 230, 92, 0.05), "saw"), 1300) * env_exp(0.2, 0.07, 0.002)
    x = mix((click(r, 1.3, 2000, 9000), 0, 0.6), (nrm(gr), 0, 0.8), (nburst(r, 0.08, 500, 2200, 0.022), 0, 0.6),
            (thump(0.14, 150, 68, 0.016, 0.04), 0, 0.9))
    return sat(nrm(x), 2.2)


@sfx("player_death", -15.5, perc=True, max_ms=1500, fade_out=60.0,
     desc="death: saw stack sliding 300->44 Hz through a closing filter + sub hit + ink wash")
def s_player_death(r):
    dur = 1.25
    f = glide(dur, 300, 44, 0.33)
    voice = osc(f, "saw") + 0.6 * osc(f * 1.498, "saw") + 0.5 * osc(f * 0.5, "tri")
    voice = svf(nrm(voice), fpts(dur, [(0, 1700), (1, 180)]), 1.2, "lp") * env_pts(dur, [(0, 0), (0.01, 1), (0.3, 0.75), (dur, 0)])
    wash = nrm(sweep_noise(r, dur, [(0, 2400), (1, 200)], 0.8, "lp")) * env_exp(dur, 0.38, 0.004)
    hit = mix((click(r, 1.5, 2000, 10000), 0, 0.7), (nburst(r, 0.1, 300, 2500, 0.03), 0, 0.7))
    x = mix((nrm(voice), 0, 0.7), (thump(0.9, 78, 36, 0.05, 0.3), 0, 1.0), (wash, 0, 0.45), (hit, 0, 0.6))
    return reverb(sat(nrm(x), 2.2), r, rt=0.6, wet=0.16)


@sfx("heal", -24.0, desc="heal: three soft rising sine bells (A4-E5-A5) with faint shimmer")
def s_heal(r):
    parts = []
    for f, t0 in ((440.0, 0.0), (659.26, 0.07), (880.0, 0.14)):
        parts.append((modal(0.26, [(f, 0.10, 1.0), (f * 2, 0.06, 0.22), (f * 3.01, 0.035, 0.08), (f * 1.004, 0.10, 0.4)],
                            a=0.012), t0, 0.8))
    shim = nrm(band_noise(r, 0.36, 5000, 11000)) * env_bell(0.36, 0.35, 1.5, 2.0)
    return mix((shim, 0, 0.06), *parts)


@sfx("orb_pickup", -25.5, desc="orb: 700->1050 Hz up-chirp, then a 1.4 kHz drop-ping")
def s_orb_pickup(r):
    a = osc(glide(0.07, 700, 1050, 0.012), "sin") * env_exp(0.07, 0.03, 0.002)
    b = modal(0.1, [(1400, 0.035, 1.0), (2800, 0.02, 0.2)], a=0.002)
    return mix((a, 0, 0.9), (b, 0.05, 1.0))


@sfx("shield_up", -21.5, desc="shield up: rising band swell + glassy 660/990/1485 Hz chord + lock tick")
def s_shield_up(r):
    dur = 0.34
    sw = nrm(sweep_noise(r, dur, [(0, 400), (0.5, 2400), (1, 3000)], 2.0)) * env_bell(dur, 0.4, 1.5, 1.5)
    chord = modal(0.28, [(660, 0.13, 1.0), (990, 0.11, 0.7), (1485, 0.09, 0.5), (1988, 0.07, 0.3), (663, 0.13, 0.5)], a=0.06)
    hum = osc(glide(dur, 110, 165), "tri") * env_bell(dur, 0.4, 1.0, 1.5)
    lock = mix((click(r, 0.8, 3000, 10000), 0, 1.0), (modal(0.05, [(2100, 0.012, 1.0)]), 0, 0.6))
    return mix((sw, 0, 0.5), (chord, 0.04, 0.9), (hum, 0, 0.35), (lock, 0.135, 0.3))


@sfx("shield_break", -16.5, perc=True, desc="glass shatter: crack + ~40 random 2-9 kHz shard pings + high wash")
def s_shield_break(r):
    crack = mix((click(r, 1.5, 2500, 16000), 0, 1.0), (nburst(r, 0.06, 2000, 12000, 0.010), 0, 0.9))
    parts = [(crack, 0, 1.0), (thump(0.1, 190, 88, 0.012, 0.03), 0, 0.55),
             (nburst(r, 0.4, 5000, 14000, 0.11, a=0.002), 0, 0.3)]
    ts = np.sort(r.exponential(0.085, 44))
    for t0 in ts[ts < 0.40]:
        f, tau = r.uniform(2200, 9500), r.uniform(0.006, 0.04)
        shard = modal(0.12, [(f, tau, 1.0), (f * r.uniform(1.4, 1.9), tau * 0.6, 0.5)], a=0.0002)
        parts.append((shard, 0.004 + t0, r.uniform(0.15, 0.5) * np.exp(-t0 / 0.25)))
    return mix(*parts)


@sfx("revive", -16.5, max_ms=1250, fade_out=50.0, desc="revive: 450 ms rising swell into a drum hit + C-major bell chord")
def s_revive(r):
    pre = 0.45
    ramp = np.linspace(0, 1, N(pre))
    rise = fade_tail(nrm(sweep_noise(r, pre, [(0, 300), (1, 3200)], 1.5)) * ramp ** 2.5, 3.0)
    gl = fade_tail(osc(glide(pre, 110, 440), "tri") * ramp ** 2, 3.0)
    bell = modal(0.62, [(523.25, 0.22, 1.0), (783.99, 0.20, 0.8), (1046.5, 0.17, 0.7), (1567.98, 0.12, 0.5),
                        (2093.0, 0.08, 0.3), (525.0, 0.22, 0.5), (1049.5, 0.17, 0.35)], a=0.002)
    x = mix((rise, 0, 0.5), (gl, 0, 0.3), (taiko(r, 84, 0.5, mid_gain=1.4), pre, 1.0), (nrm(bell), pre, 0.55),
            (nburst(r, 0.4, 6000, 14000, 0.12, a=0.002), pre, 0.12))
    return reverb(x, r, rt=0.5, wet=0.14)


# ------------------------------------------------------------------------------- enemies
group("enemy")


@sfx("telegraph_tick", -24.5, perc=True, desc="warning tick: hard high wood block 1.65/2.48 kHz")
def s_telegraph_tick(r):
    return mix((click(r, 0.7, 3500, 12000), 0, 0.6),
               (modal(0.06, [(1650, 0.010, 1.0), (2480, 0.006, 0.6), (3900, 0.004, 0.3)]), 0, 1.0))


@sfx("enemy_swing", -27.0, desc="enemy swing: dark low whoosh (340->920->520 Hz) with low air")
def s_enemy_swing(r):
    dur = 0.17
    x = nrm(sweep_noise(r, dur, [(0, 340), (0.55, 920), (1, 520)], 1.0)) * env_bell(dur, 0.5, 1.3, 1.2)
    return x + 0.25 * osc(fpts(dur, [(0, 90), (0.5, 130), (1, 100)]), "sin") * env_bell(dur, 0.5, 2.0, 1.5)


@sfx("enemy_shot", -21.5, perc=True, desc="enemy shot: dull 'pft-tok', band falls 1.3k->480 Hz, triangle body")
def s_enemy_shot(r):
    pf = nrm(sweep_noise(r, 0.16, [(0, 1300), (1, 480)], 1.3)) * env_exp(0.16, 0.035, 0.001)
    x = mix((click(r, 1.2, 1500, 6000), 0, 0.6), (pf, 0, 0.9), (thump(0.14, 195, 78, 0.012, 0.032, "tri"), 0, 0.8))
    return sat(nrm(x), 2.0)


@sfx("enemy_leap", -25.0, desc="enemy leap: rising low whoosh + 90->260 Hz body tone")
def s_enemy_leap(r):
    dur = 0.22
    wh = nrm(sweep_noise(r, dur, [(0, 250), (1, 1500)], 1.1)) * env_bell(dur, 0.6, 1.3, 1.2)
    tone = lp(osc(glide(dur, 90, 260), "tri"), 900) * env_bell(dur, 0.45, 1.0, 1.5)
    return mix((wh, 0, 1.0), (tone, 0, 0.45))


@sfx("charger_rush", -20.0, fade_out=45.0, desc="charger rush: pulsing low rumble (22->40 Hz AM) + saw grit, crescendo")
def s_charger_rush(r):
    dur = 0.42
    am = 0.55 + 0.45 * np.sin(phase(glide(dur, 22, 40)))
    low = nrm(band_noise(r, dur, 90, 520)) * am
    grit = nrm(lp(osc(glide(dur, 55, 85), "saw"), 600)) * am
    wh = nrm(sweep_noise(r, dur, [(0, 380), (1, 1900)], 1.2)) * np.linspace(0.2, 1, N(dur))
    e = env_pts(dur, [(0, 0), (0.02, 0.35), (dur * 0.8, 1.0), (dur, 0.6)])
    return sat(nrm((0.9 * low + 0.6 * grit + 0.35 * wh) * e), 1.8)


@sfx("bomber_beep", -25.5, desc="bomber beep: rounded 1.88 kHz tone (sine + weak partials) with a wood tick")
def s_bomber_beep(r):
    dur, f = 0.085, 1880.0
    t = T(dur)
    tone = np.sin(2 * np.pi * f * t) + 0.22 * np.sin(2 * np.pi * 2 * f * t) + 0.10 * np.sin(2 * np.pi * 3.01 * f * t)
    tone = tone * env_pts(dur, [(0, 0), (0.004, 1), (0.05, 0.8), (dur, 0)])
    return mix((tone, 0, 1.0), (modal(0.04, [(940, 0.008, 1.0)]), 0, 0.3))


@sfx("thunder", -13.0, perc=True, max_ms=1600, fade_out=80.0, desc="thunder: jagged 4-part crack, then a rolling low rumble + sub")
def s_thunder(r):
    dur = 1.45
    cr = mix((click(r, 2.0, 1500, 15000), 0, 1.0),
             *[(nburst(r, 0.12, 900, 7000, 0.02 + 0.01 * i), t0, g)
               for i, (t0, g) in enumerate(((0, 1.0), (0.031, 0.7), (0.067, 0.85), (0.118, 0.45)))])
    roll_e = env_exp(dur, 0.5, 0.004) * (0.55 + 0.45 * np.clip(nrm(band_noise(r, dur, 2.5, 9.0)), -1, 1))
    roll = nrm(sweep_noise(r, dur, [(0, 1800), (0.15, 600), (1, 220)], 0.8, "lp", src=tilt_noise(r, dur, -5.0))) * roll_e
    x = weight(mix((roll, 0, 1.0), (thump(1.0, 72, 34, 0.06, 0.3), 0.01, 0.8)), cr, 2.6, 2.0, 1.2, 2.0)
    return sat(nrm(darken(reverb(x, r, rt=1.0, wet=0.2, hi=3500), 14000.0, 1500.0, 0.15)), 1.5)


@sfx("boss_slam", -13.5, perc=True, max_ms=1100, fade_out=50.0, desc="boss slam: 78->28 Hz sub + body + ground crack + debris")
def s_boss_slam(r):
    crack = mix((click(r, 2.0, 1500, 12000), 0, 1.0), (nburst(r, 0.2, 1400, 8000, 0.05), 0, 0.7))
    deb = nrm(crackle(r, 0.4, 700, 50, 900, 6000)) * env_exp(0.4, 0.14, 0.004)
    low = mix((thump(0.85, 78, 28, 0.045, 0.26), 0, 1.0), (nburst(r, 0.7, 30, 340, 0.22), 0, 0.7))
    mid = mix((thump(0.3, 190, 70, 0.02, 0.07, "tri"), 0, 1.0), (nburst(r, 0.35, 200, 2500, 0.09, order=1), 0, 0.8),
              (crack, 0, 0.7), (deb, 0.06, 0.4))
    return sat(nrm(darken(reverb(weight(low, mid, 3.0, 2.6, 1.9, 2.6), r, rt=0.6, wet=0.14), 12000.0, 2000.0, 0.10)), 1.3)


@sfx("boss_roar", -14.5, max_ms=1500, fade_out=60.0, desc="boss roar: rough formant growl, 78->104->62 Hz, heavy saturation")
def s_boss_roar(r):
    dur = 1.15
    g = growl(r, dur, [(0, 78), (0.15, 104), (0.6, 92), (1, 62)])
    e = env_pts(dur, [(0, 0), (0.07, 1.0), (0.55, 0.9), (0.85, 0.5), (dur, 0)])
    x = mix((sat(nrm(g * e), 3.2), 0, 1.0), (thump(0.5, 70, 38, 0.05, 0.2, a=0.01), 0, 0.35))
    return reverb(x, r, rt=0.7, wet=0.18)


@sfx("boss_intro", -15.0, perc=True, max_ms=1260, fade_out=45.0, desc="boss intro: low drum hit, then a 1.2 s rising swell that cuts off")
def s_boss_intro(r):
    dur = 1.22
    u = np.linspace(0, 1, N(dur))
    swell = 0.03 + 0.97 * u ** 2.2
    ns = nrm(sweep_noise(r, dur, [(0, 220), (1, 4200)], 1.4)) * swell
    f = glide(dur, 55, 82.4)
    dr = nrm(osc(f, "saw") + 0.7 * osc(f * 1.004, "saw") + 0.5 * osc(f * 2.0, "tri"))
    trem = 1 - 0.35 * u * (0.5 + 0.5 * np.sin(phase(glide(dur, 6, 19))))
    dr = nrm(svf(dr, fpts(dur, [(0, 220), (1, 2600)]), 1.3, "lp")) * swell * trem
    x = mix((taiko(r, 56, 0.9, hard=0.8, tail=1.6, mid_gain=1.5), 0, 1.0), (ns, 0, 0.7), (dr, 0, 1.0))
    return reverb(sat(nrm(x), 1.8), r, rt=0.4, wet=0.1)


@sfx("boss_die", -11.5, perc=True, max_ms=1600, fade_out=80.0, desc="boss death: large explosion + groan falling 170->40 Hz")
def s_boss_die(r):
    ex = explosion(r, 1.2, 92, 28, 0.38, 3800, 90, 0.36, 3.0, 0.0, 0.0, 0.7)
    gro = growl(r, 1.2, [(0, 170), (0.2, 120), (1, 40)]) * env_pts(1.2, [(0, 0), (0.04, 1), (0.5, 0.7), (1.2, 0)])
    x = mix((ex, 0, 1.0), (sat(nrm(gro), 2.5), 0.03, 0.5))
    return sat(nrm(reverb(sat(nrm(x), 1.5), r, rt=0.9, wet=0.18)), 1.6)


# ------------------------------------------------------------------------------- flow
group("flow")


@sfx("stage_start", -17.0, perc=True, max_ms=800, desc="single big taiko (78 Hz) in a small room")
def s_stage_start(r):
    return reverb(taiko(r, 78, 0.6, hard=1.0, tail=1.2, mid_gain=1.5), r, rt=0.45, wet=0.12)


@sfx("wave_start", -19.5, perc=True, desc="small high drum (168 Hz) + wood-block accent")
def s_wave_start(r):
    x = mix((taiko(r, 168, 0.3, hard=1.2, tail=0.5), 0, 1.0), (woodblock(r, 980, 0.08), 0, 0.22))
    return reverb(x, r, rt=0.2, wet=0.08)


@sfx("stage_clear", -16.5, perc=True, max_ms=1300, fade_out=50.0, desc="don-DON taiko, then a seal stamp with a bright C bell chord")
def s_stage_clear(r):
    stamp = mix((thump(0.26, 160, 66, 0.018, 0.06), 0, 1.0),
                (modal(0.12, [(330, 0.024, 1.0), (560, 0.018, 0.6), (930, 0.011, 0.35)]), 0, 0.5),
                (nburst(r, 0.1, 100, 1500, 0.022), 0, 0.4), (click(r, 1.3, 2000, 12000), 0, 0.5))
    bell = modal(0.6, [(1046.5, 0.24, 1.0), (1567.98, 0.20, 0.8), (2093.0, 0.16, 0.6), (3135.96, 0.10, 0.4),
                       (4186.0, 0.06, 0.2), (1049.8, 0.24, 0.5), (2099.0, 0.16, 0.3)], a=0.001)
    x = mix((taiko(r, 90, 0.4, hard=0.9, tail=0.8, mid_gain=1.4), 0, 0.75), (taiko(r, 74, 0.6, hard=1.1, tail=1.2, mid_gain=1.4), 0.19, 1.0),
            (sat(nrm(stamp), 2.2), 0.43, 0.9), (nrm(bell), 0.43, 0.5), (nburst(r, 0.35, 6000, 15000, 0.10, a=0.002), 0.43, 0.1))
    return sat(nrm(reverb(x, r, rt=0.5, wet=0.13)), 1.5)


@sfx("awaken_charge", -17.0, max_ms=1215, fade_out=30.0, desc="rising drone 1.2 s: saw stack 55->220 Hz, opening filter, quickening tremolo")
def s_awaken_charge(r):
    dur = 1.2
    u = np.linspace(0, 1, N(dur))
    f = 55.0 * 4.0 ** (u ** 1.6)
    dr = osc(f, "saw") + 0.8 * osc(f * 1.006, "saw") + 0.6 * osc(f * 1.5, "saw") + 0.5 * osc(f * 0.5, "tri")
    dr = nrm(svf(nrm(dr), fpts(dur, [(0, 250), (0.7, 1500), (1, 5000)]), 1.6, "lp"))
    trem = 1 - 0.4 * u * (0.5 + 0.5 * np.sin(phase(glide(dur, 7, 30))))
    ns = nrm(sweep_noise(r, dur, [(0, 400), (1, 6000)], 1.3))
    return sat(nrm((0.8 * dr * trem + 0.4 * ns * u ** 1.5) * (0.08 + 0.92 * u ** 2.2)), 1.6)


@sfx("awaken_burst", -11.0, perc=True, max_ms=1600, fade_out=80.0, desc="huge impact: crack + 120->38 Hz boom + noise blast + metal ching + saw chord tail")
def s_awaken_burst(r):
    ck = mix((click(r, 2.0, 1500, 16000), 0, 1.0), (nburst(r, 0.12, 1500, 12000, 0.018), 0, 0.9))
    blast = nrm(sweep_noise(r, 1.0, [(0, 8000), (0.2, 2000), (1, 250)], 0.8, "lp",
                            src=tilt_noise(r, 1.0, -3.0))) * env_exp(1.0, 0.2, 0.001)
    low = weight(mix((thump(1.2, 120, 38, 0.04, 0.36), 0, 1.0), (thump(0.4, 240, 80, 0.02, 0.09, "tri"), 0, 0.5)),
                 mix((blast, 0, 1.0), (nburst(r, 0.6, 250, 4000, 0.16, order=1), 0, 0.9), (ck, 0, 0.8)), 3.4, 2.4, 1.9, 2.4)
    n = N(1.3)
    chord = lp(osc(110.0, "saw", n) + osc(165.2, "saw", n) + osc(220.5, "saw", n), 2000) * env_exp(1.3, 0.4, 0.004)
    x = mix((darken(low, 14000.0, 3000.0, 0.15), 0, 1.0), (nrm(ching(r, 1760.0, 0.9, tau0=0.32)), 0, 0.38), (nrm(chord), 0.01, 0.28))
    return sat(nrm(reverb(x, r, rt=1.0, wet=0.2)), 2.0)


@sfx("prism_get", -20.0, max_ms=1000, fade_out=60.0, desc="prism: rising glass arpeggio (C6..G7) with beating twins, sparkle grains, 90 ms echo")
def s_prism_get(r):
    parts = []
    for i, f in enumerate((1046.5, 1318.5, 1568.0, 2093.0, 2637.0, 3136.0)):
        fj = f * (1 + r.uniform(-0.002, 0.002))
        parts.append((modal(0.5, [(fj, 0.15, 1.0), (fj * 1.006, 0.14, 0.6), (fj * 2.76, 0.05, 0.25), (fj * 5.4, 0.02, 0.1)],
                            a=0.003), 0.04 * i, 0.8 - 0.06 * i))
    for t0 in np.sort(r.uniform(0.02, 0.6, 22)):
        parts.append((modal(0.05, [(r.uniform(4000, 11000), r.uniform(0.005, 0.02), 1.0)], a=0.0005), t0,
                      r.uniform(0.04, 0.14) * (1 - t0)))
    x = comb(mix(*parts), 90.0, 0.3, extra=0.2)
    return reverb(x, r, rt=0.5, wet=0.15, lo=800, hi=12000)


@sfx("level_tick", -27.0, perc=True, desc="combo tick: 1.48 kHz triangle blip + click (made to be pitch-laddered)")
def s_level_tick(r):
    return mix((click(r, 0.6, 4000, 13000), 0, 0.5), (osc(1480.0, "tri", N(0.045)) * env_exp(0.045, 0.009, 0.0005), 0, 1.0),
               (modal(0.04, [(2960, 0.005, 0.4)]), 0, 1.0))


@sfx("clock_tick", -25.5, perc=True, desc="the round's last seconds: a dry clock escapement, two wooden ticks 45 ms apart")
def s_clock_tick(r):
    return mix((click(r, 0.8, 2500, 9000), 0, 0.5), (modal(0.05, [(1180, 0.011, 1.0), (2010, 0.007, 0.5)]), 0, 1.0),
               (modal(0.04, [(880, 0.009, 1.0), (1530, 0.005, 0.4)]), 0.045, 0.42))


@sfx("time_up", -17.0, perc=True, max_ms=1100, fade_out=60.0,
     desc="the round's time is over: an alarm clock's bell struck three times, the last one choked by a low thud")
def s_time_up(r):
    def ding(k):
        return modal(0.34, [(1318.5, 0.085, 1.0), (1322.9, 0.080, 0.5), (2637.0, 0.045, 0.45), (3560.0, 0.028, 0.3), (5270.0, 0.015, 0.15)], a=0.0005) * k
    thud = mix((thump(0.34, 150, 58, 0.02, 0.085), 0, 1.0), (nburst(r, 0.12, 90, 900, 0.03), 0, 0.5))
    x = mix((ding(1.0), 0, 0.8), (click(r, 0.8, 3000, 11000), 0, 0.2), (ding(1.0), 0.12, 0.8), (ding(1.0), 0.24, 0.9), (thud, 0.36, 1.25))
    return reverb(x, r, rt=0.25, wet=0.1)


@sfx("heartbeat", -23.5, desc="low double thump (66 then 74 Hz) with a 170-310 Hz knock so it survives small speakers")
def s_heartbeat(r):
    def beat(f):
        mid = mix((thump(0.12, f * 4.2, f * 2.6, 0.012, 0.03, "tri", a=0.002), 0, 1.0),
                  (nburst(r, 0.06, 100, 700, 0.018, a=0.002), 0, 0.5))
        return weight(thump(0.2, f * 2.0, f, 0.02, 0.055, a=0.002), mid, 2.0, 1.8, 2.2, 1.4)
    return mix((beat(66.0), 0, 1.0), (beat(74.0), 0.17, 0.72))


# ------------------------------------------------------------------------------- job hits
# One family of three sounds per job (mage: one before he has an element, then one per element): hit_<job>_1 / _2 for the light and
# medium blows, heard several times a second, and heavy_<job> for heavy blows and skills. Every
# job is built from what its weapon IS (a ring, a plate, a pan, a log, a leather cushion, water,
# a key switch ...), not from one recipe with other numbers. All hits share one loudness target
# and all heavies another, so no job is louder than its neighbour.
group("job")
JOB_SETS = ("chain", "ninja", "pirate", "mage", "mage_fire", "mage_ice", "mage_bolt", "archer", "knight", "axe", "medic",
            "hacker", "driver", "batter", "cook", "boxer", "fireman", "fisher", "carp", "magic", "tamer")
JOB_IDS = [i for j in JOB_SETS for i in ("hit_%s_1" % j, "hit_%s_2" % j, "heavy_%s" % j)] + ["bite_tamer_1", "bite_tamer_2"]
JOB_HIT_L, JOB_HEAVY_L = -21.0, -16.0
JOB_HIT_MS, JOB_HEAVY_MS = (60.0, 160.0), (150.0, 450.0)
JOB_MIN_HI = 0.35        # least share of the energy above 300 Hz: a phone speaker plays little below that


def job_hit(name, desc, perc=True, fade=16.0):
    return sfx(name, JOB_HIT_L, perc=perc, fade_out=fade, max_ms=JOB_HIT_MS[1] - 4.0, desc=desc)


def job_heavy(name, desc, perc=True, fade=40.0):
    return sfx(name, JOB_HEAVY_L, perc=perc, fade_out=fade, max_ms=JOB_HEAVY_MS[1] - 4.0, desc=desc)


def low_body(dur, f0, f1, tau_p, tau_a, shape="sin", a=0.0003):
    """thump() whose tail is faded instead of cut: a cut low note clicks."""
    return fade_tail(thump(dur, f0, f1, tau_p, tau_a, shape, a), 400.0 * dur)


# ---- chain: a closed iron link
def iron_link(r, f, dur, tau, dull):
    """bending modes of a ring (1 : 2.83 : 5.42 : 8.77), each split in two because the link is oval;
    the neighbours hold it, so it dies quickly, and the slow contact keeps it dull."""
    parts = []
    for q, amp in ((1.0, 1.0), (2.83, 0.75), (5.42, 0.40), (8.77, 0.15)):
        for s, g in ((1.0, 1.0), (0.925, 0.75)):
            parts.append((f * q * s * (1 + r.uniform(-0.006, 0.006)), tau / q ** 0.5, amp * g, r.uniform(0, 6.283)))
    return nrm(lp(modal(dur, parts, a=0.0007), dull))


def clank(r, dur, links, tau, dull, thud):
    """links = (Hz, start, gain): one blow, then the next links falling against it."""
    parts = [(iron_link(r, f, dur - t0, tau, dull), t0, g) for f, t0, g in links]
    parts += [(nburst(r, 0.02, 700, 2600, 0.0035), t0, 0.35 * g) for f, t0, g in links]
    parts.append((low_body(min(dur, 0.2), thud * 1.7, thud, 0.010, 0.022), 0, 0.45))
    return sat(nrm(mix(*parts)), 1.7)


@job_hit("hit_chain_1", "iron link clank: split ring modes of 540 Hz, a second link 13 ms later")
def s_hit_chain_1(r):
    return clank(r, 0.15, ((540, 0, 1.0), (655, 0.013, 0.6)), 0.034, 3000, 170)


@job_hit("hit_chain_2", "iron link clank, lower and looser: three links, 430 / 590 / 500 Hz")
def s_hit_chain_2(r):
    return clank(r, 0.15, ((430, 0, 1.0), (590, 0.009, 0.7), (500, 0.031, 0.5)), 0.030, 2500, 150)


@job_heavy("heavy_chain", "big link clank (320 Hz ring) over a thud, five links rattling out")
def s_heavy_chain(r):
    links = ((320, 0, 1.0), (415, 0.018, 0.7), (520, 0.047, 0.5), (445, 0.088, 0.4), (610, 0.140, 0.26), (540, 0.205, 0.16))
    x = clank(r, 0.42, links, 0.075, 2700, 95)
    return sat(nrm(mix((x, 0, 1.0), (low_body(0.25, 180, 82, 0.014, 0.05), 0, 0.55))), 1.5)


# ---- ninja: a razor, all air and edge, no body
def razor(r, dur, f0, f1, cut, q=2.6):
    """a thin band of air that swells for `cut` seconds and is chopped off by a dry tick."""
    n = N(cut)
    sw = nrm(sweep_noise(r, cut, [(0, f0), (1, f1)], q)) * np.linspace(0.12, 1.0, n) ** 1.6
    edge = mix((nburst(r, 0.02, 2300, 4600, 0.0028), 0, 1.0), (click(r, 0.7, 6000, 15000), 0, 0.6))
    air = nrm(hp(white(r, dur - cut), 5200, order=2)) * env_exp(dur - cut, 0.009, 0.0005)
    return mix((fade_tail(sw, 1.2), 0, 0.9), (edge, cut - 0.001, 1.0), (air, cut, 0.4))


def rip(r, dur, rate0, rate1, lo, hi):
    """cloth giving way thread by thread: a quickening row of tiny snaps."""
    x = np.zeros(N(dur))
    t = 0.0
    while t < dur - 0.004:
        k = tick(r.uniform(lo, hi), 1.5)
        i = int(t * SR)
        k = k[:len(x) - i]
        x[i:i + len(k)] += k * r.uniform(0.5, 1.0) * r.choice([-1.0, 1.0])
        t += r.uniform(0.7, 1.3) / (rate0 * (rate1 / rate0) ** (t / dur))
    return x


@job_hit("hit_ninja_1", "dry 'swick': air band 3.4->7.6 kHz for 24 ms, cut off by a dry tick, nothing after it", fade=8.0)
def s_hit_ninja_1(r):
    return razor(r, 0.068, 3400, 7600, 0.024)


@job_hit("hit_ninja_2", "dry 'shick': the same razor drawn the other way, 8.2->3 kHz, longer draw", fade=8.0)
def s_hit_ninja_2(r):
    return sat(nrm(razor(r, 0.080, 8200, 3000, 0.036, 2.0)), 2.2)


@job_heavy("heavy_ninja", "long razor cut: swick, a quick thread-by-thread rip (260->900 snaps/s), one last tick", fade=12.0)
def s_heavy_ninja(r):
    a = razor(r, 0.09, 2600, 7000, 0.030, 2.2)
    tear = nrm(rip(r, 0.125, 260, 900, 1700, 5200)) * env_pts(0.125, [(0, 0.5), (0.02, 1.0), (0.09, 0.75), (0.125, 0.3)])
    b = razor(r, 0.05, 6000, 2800, 0.012, 1.8)
    return sat(nrm(mix((a, 0, 1.0), (tear, 0.031, 0.75), (b, 0.146, 0.8), (nburst(r, 0.06, 420, 1300, 0.012), 0.029, 0.5))), 1.8)


# ---- pirate: powder, short and dull, with grit in it
def powder(r, dur, f0, f1, tau, top, grit_dur, grit, grain_hz):
    """a dull report: noise whose top falls at once, a pushed-out body, then separate grains of grit
    pattering down (few enough to be heard one by one)."""
    blast = darken(nrm(band_noise(r, dur, 260, top) * env_exp(dur, tau, 0.0006)), top * 1.8, 620, tau * 0.7)
    body = low_body(dur, f0, f1, 0.011, tau * 0.8, "tri")
    grains = nrm(crackle(r, grit_dur, 700, 160, grain_hz, grain_hz * 2.6)) * env_exp(grit_dur, grit_dur * 0.5, 0.006)
    x = sat(nrm(mix((nrm(blast), 0, 1.0), (body, 0, 0.45), (nburst(r, 0.012, 900, 5000, 0.0015), 0, 0.4))), 3.2)
    return mix((x, 0, 1.0), (grains, 0.010, grit))


@job_hit("hit_pirate_1", "short dull powder bang (2 kHz top falling to 620 Hz), then grit pattering down")
def s_hit_pirate_1(r):
    return powder(r, 0.14, 380, 165, 0.024, 2000, 0.135, 0.80, 1100)


@job_hit("hit_pirate_2", "short dull powder bang, tighter and higher, coarser grit")
def s_hit_pirate_2(r):
    return powder(r, 0.12, 480, 210, 0.017, 2300, 0.120, 0.9, 1300)


@job_heavy("heavy_pirate", "deep dull bang (220->80 Hz), a gravel tail and one low echo")
def s_heavy_pirate(r):
    x = powder(r, 0.40, 380, 130, 0.055, 2100, 0.39, 0.75, 1000)
    return sat(nrm(mix((x, 0, 1.0), (low_body(0.3, 220, 80, 0.016, 0.055), 0, 0.55), (lp(x, 900)[:N(0.28)], 0.110, 0.30))), 1.8)


# ---- mage before the choice: three light strokes of air that turn round the body
def whirl(r, dur, notes, gap, tau, bend, air):
    """'fwi-ri-rip': no metal, no wood, nothing struck. A few soft notes, each bent upward and laid over the
    end of the one before, and a thin breath that follows their pitch."""
    parts = []
    for i, f in enumerate(notes):
        d = max(0.03, dur - gap * i)
        fc = f * (1.0 + bend * (1.0 - np.exp(-T(d) / (tau * 0.7))))
        e = env_exp(d, tau, 0.004)
        note = (osc(fc, "sin") + 0.30 * osc(fc * 2.0, "sin", ph0=0.7) + 0.10 * osc(fc * 3.0, "sin")) * e
        breath = nrm(svf(tilt_noise(r, d, -1.5), fc * 2.4, 3.0, "bp")) * e
        parts.append((note + air * breath, gap * i, 0.82 ** (len(notes) - 1 - i)))
    return mix(*parts)


@job_hit("hit_mage_1", "three soft bent notes climbing, 620 / 830 / 1110 Hz 21 ms apart, a breath with them", perc=False)
def s_hit_mage_1(r):
    return whirl(r, 0.135, (620, 830, 1110), 0.021, 0.026, 0.16, 0.55)


@job_hit("hit_mage_2", "the same turn the other way: 1180 / 880 / 990 Hz, quicker", perc=False)
def s_hit_mage_2(r):
    return whirl(r, 0.115, (1180, 880, 990), 0.017, 0.022, 0.20, 0.65)


@job_heavy("heavy_mage", "a wide turn: six notes run round and up over a soft round push, the breath swirls out behind", perc=False)
def s_heavy_mage(r):
    dur = 0.40
    run = whirl(r, 0.30, (440, 590, 520, 700, 880, 1180), 0.030, 0.045, 0.12, 0.5)
    fc = fpts(dur, [(0, 500), (0.25, 1500), (0.6, 900), (1, 2300)])
    swirl = nrm(svf(tilt_noise(r, dur, -2.0), fc, 3.5, "bp")) * env_bell(dur, 0.30, 1.0, 1.3) * (0.62 + 0.38 * np.sin(phase(glide(dur, 11.0, 22.0))))
    return sat(nrm(mix((run, 0, 1.0), (swirl, 0.01, 0.55), (low_body(0.2, 330, 150, 0.030, 0.060, a=0.003), 0, 0.75))), 1.5)


# ---- mage: fire / ice / bolt
def whoomp(r, dur, pts, flut, peak, crack):
    """a flame catching: air with no click at all, a vowel band that opens and closes, fluttering."""
    fc = fpts(dur, pts)
    src = tilt_noise(r, dur, -3.0)
    band = nrm(svf(src, fc, 2.4, "bp")) + 0.45 * nrm(svf(src, fc * 2.6, 2.0, "bp"))
    fl = 1.0 - 0.5 * (0.5 + 0.5 * np.sin(phase(glide(dur, flut * 1.5, flut)) + 1.2 * nrm(band_noise(r, dur, 8, 30))))
    hum = osc(fc * 0.42, "tri")
    x = (band * fl + 0.40 * hum) * env_bell(dur, peak, 0.8, 1.2)
    if crack > 0:
        x = mix((x, 0, 1.0), (nrm(crackle(r, dur, 40, 130, 1500, 5000)) * env_bell(dur, 0.5), 0, crack))
    return sat(nrm(x), 1.5)


@job_hit("hit_mage_fire_1", "small 'whoomp': vowel band 380->820->420 Hz, no click, flutters", perc=False)
def s_hit_mage_fire_1(r):
    return whoomp(r, 0.156, [(0, 380), (0.32, 820), (1, 420)], 24.0, 0.24, 0.0)


@job_hit("hit_mage_fire_2", "small 'fwoop': the band only climbs, 420->1150 Hz, quicker flutter", perc=False)
def s_hit_mage_fire_2(r):
    return whoomp(r, 0.145, [(0, 420), (0.7, 1050), (1, 1150)], 34.0, 0.36, 0.0)


@job_heavy("heavy_mage_fire", "big 'whoomp': band 230->760->300 Hz, 15 Hz flutter, embers crackling in the tail", perc=False)
def s_heavy_mage_fire(r):
    x = whoomp(r, 0.445, [(0, 230), (0.22, 760), (0.5, 520), (1, 300)], 15.0, 0.20, 0.22)
    return mix((x, 0, 1.0), (osc(fpts(0.3, [(0, 90), (0.3, 170), (1, 85)]), "sin") * env_bell(0.3, 0.25, 1.0, 1.4), 0, 0.35))


def ice_crack(r, dur, chirp, tc, shards, lo, hi, tau, spread):
    """ice splitting: the crack runs through the sheet and its highs arrive first (a very fast falling
    chirp), then a few thin splinters ring on their own."""
    f0, f1 = chirp
    ch = osc(glide(0.05, f0, f1, tc), "sin") * env_exp(0.05, tc * 1.7, 0.0002)
    parts = [(click(r, 0.9, 2500, 15000), 0, 0.8), (ch, 0, 1.0), (nburst(r, 0.03, 1100, 5200, 0.004), 0, 0.6)]
    for i in range(shards):
        t0 = 0.004 + spread * (i / max(1, shards)) ** 1.5 * r.uniform(0.8, 1.2)
        f = lo * (hi / lo) ** r.random_sample()
        s = modal(max(0.02, dur - t0), [(f, tau, 1.0), (f * r.uniform(1.52, 1.70), tau * 0.5, 0.45)], a=0.0002)
        parts.append((s, t0, 0.55 * np.exp(-1.6 * i / max(1, shards)) * r.uniform(0.7, 1.0)))
    return mix(*parts)


@job_hit("hit_mage_ice_1", "ice crack: 7->1.5 kHz chirp in 4 ms, four thin splinters")
def s_hit_mage_ice_1(r):
    return ice_crack(r, 0.12, (7000, 1500), 0.0040, 4, 2700, 5200, 0.017, 0.040)


@job_hit("hit_mage_ice_2", "ice crack in two steps: a small one, then the bigger 9 ms later, higher splinters")
def s_hit_mage_ice_2(r):
    return mix((ice_crack(r, 0.05, (8000, 2600), 0.0025, 1, 4200, 6000, 0.010, 0.01), 0, 0.6),
               (ice_crack(r, 0.11, (6000, 1150), 0.0052, 5, 2800, 5800, 0.020, 0.050), 0.009, 1.0))


@job_heavy("heavy_mage_ice", "ice block bursts: three running cracks, then a dozen splinters falling apart, small knock")
def s_heavy_mage_ice(r):
    x = mix((ice_crack(r, 0.40, (6500, 900), 0.0070, 13, 2100, 6400, 0.034, 0.27), 0, 1.0),
            (ice_crack(r, 0.10, (7500, 1700), 0.0040, 2, 3000, 6000, 0.018, 0.02), 0.019, 0.7),
            (ice_crack(r, 0.10, (5500, 1250), 0.0050, 2, 2500, 5000, 0.018, 0.02), 0.052, 0.5),
            (low_body(0.12, 520, 210, 0.008, 0.024, "tri"), 0, 0.9), (nburst(r, 0.08, 500, 2200, 0.016), 0, 0.5))
    return sat(nrm(x), 1.6)


def spark(r, dur, hum, strikes, gap, q_f, amount=0.75):
    """an electric snap: one hard spike, then the arc re-striking at the rate of its own buzz."""
    n = N(dur)
    ts = np.concatenate([[0.0], np.cumsum(r.exponential(gap, strikes) + 0.004)])
    x = mix((click(r, 0.6, 1500, 16000), 0, 1.0), (tick(2600, 1.0), 0, 0.7),
            *[(mix((click(r, 0.4, 1800, 12000), 0, 1.0), (tick(q_f, 1.2), 0, 0.6)), t0, 0.75 * np.exp(-1.8 * t0 / dur))
              for t0 in ts[1:] if t0 < dur - 0.008])
    buzz = np.sign(np.sin(phase(hum * (1 + 0.025 * nrm(band_noise(r, dur, 20, 90)))))) * (0.75 + 0.25 * r.random_sample(n))
    buzz = nrm(bp(buzz, q_f * 0.62, 1.1)) * env_exp(dur, dur * 0.34, 0.001)
    return mix((sat(nrm(x), 2.5), 0, 1.0), (buzz, 0, amount))


@job_hit("hit_mage_bolt_1", "electric snap: hard spike, 190 Hz arc buzz, re-strikes")
def s_hit_mage_bolt_1(r):
    return sat(nrm(spark(r, 0.105, 190.0, 7, 0.009, 2300)), 2.8)


@job_hit("hit_mage_bolt_2", "electric snap, shorter and brighter: 260 Hz buzz, two re-strikes")
def s_hit_mage_bolt_2(r):
    return sat(nrm(spark(r, 0.080, 260.0, 4, 0.009, 3200)), 2.8)


@job_heavy("heavy_mage_bolt", "big snap, then the arc keeps biting: 120 Hz buzz torn into bursts, a crack at 60 ms")
def s_heavy_mage_bolt(r):
    dur = 0.36
    gate = (nrm(band_noise(r, dur, 14, 55)) > -0.12).astype(float)
    gate = np.convolve(gate, np.hanning(N(0.003)) / np.hanning(N(0.003)).sum(), "same")
    gate[:N(0.03)] = 1.0
    arc = spark(r, dur, 120.0, 12, 0.018, 1900, 1.25) * gate
    x = mix((arc, 0, 1.0), (spark(r, 0.09, 170.0, 5, 0.007, 2500), 0.061, 0.8),
            (low_body(0.12, 420, 130, 0.007, 0.022, "tri"), 0, 0.8), (nburst(r, 0.05, 700, 5000, 0.006), 0, 0.5))
    return sat(nrm(x), 2.0)


# ---- archer: the arrow goes in, the shaft trembles
def arrow_in(r, dur, f, t_quiver, rate, amount):
    """'tock': free-bar modes (1 : 2.76 : 5.40), short because the target holds the head; the shaft
    behind it trembles, which is heard as the same note beating against the wood."""
    tock = modal(dur, [(f, 0.0135, 1.0), (f * 2.756, 0.006, 0.42), (f * 5.404, 0.003, 0.16)], a=0.0005)
    touch = nburst(r, 0.03, 700, 3000, 0.0050)
    t = T(dur)
    beat = (0.5 - 0.5 * np.cos(2 * np.pi * rate * t * (1 + 0.25 * t / dur))) ** 3
    q = nrm(modal(dur, [(f * 0.79, 1.0, 1.0), (f * 1.58, 1.0, 0.5), (f * 2.37, 1.0, 0.28)])) * beat * np.exp(-t / t_quiver)
    return mix((tock, 0, 1.0), (touch, 0, 0.85), (q, 0.004, amount))


@job_hit("hit_archer_1", "woody 'tock': bar modes of 670 Hz, gone at once, two or three beats of shaft tremble")
def s_hit_archer_1(r):
    return sat(nrm(arrow_in(r, 0.120, 670, 0.034, 52.0, 0.62)), 1.5)


@job_hit("hit_archer_2", "woody 'tock', lower (530 Hz), a feather hiss just before it")
def s_hit_archer_2(r):
    hiss = fade_tail(nrm(band_noise(r, 0.012, 2800, 6000)) * np.linspace(0.1, 1, N(0.012)), 1.0)
    return mix((hiss, 0, 0.16), (sat(nrm(arrow_in(r, 0.120, 530, 0.036, 41.0, 0.70)), 1.5), 0.011, 1.0))


@job_heavy("heavy_archer", "deep 'tock' (470 Hz) and the shaft goes on trembling at 36 Hz for a quarter second")
def s_heavy_archer(r):
    x = arrow_in(r, 0.36, 470, 0.095, 36.0, 1.0)
    return sat(nrm(mix((x, 0, 1.0), (low_body(0.12, 260, 120, 0.010, 0.026), 0, 0.5), (nburst(r, 0.04, 400, 2000, 0.007), 0, 0.6))), 2.4)


# ---- knight: a flat steel plate, many modes and no note
def steel_plate(r, dur, f0, tau0, n_modes, bright):
    """bending modes of a rectangular plate, f ~ (m/a)^2 + (n/b)^2, struck off centre: dense, no pitch."""
    asp, sx, sy = 1.37, r.uniform(0.28, 0.40), r.uniform(0.22, 0.36)
    k0 = 1.0 + 1.0 / asp ** 2
    md = sorted((f0 * (m * m + (n / asp) ** 2) / k0, abs(np.sin(np.pi * m * sx) * np.sin(np.pi * n * sy)))
                for m in range(1, 7) for n in range(1, 8))
    parts = []
    for f, amp in md[:n_modes]:
        f *= 1 + r.uniform(-0.01, 0.01)
        parts.append((f, tau0 / (f / f0) ** 0.42, (0.12 + amp) * (f / f0) ** bright, r.uniform(0, 6.283)))
    return nrm(modal(dur, parts, a=0.0002))


@job_hit("hit_knight_1", "steel plate clang: 24 plate modes from 390 Hz, held short", fade=30.0)
def s_hit_knight_1(r):
    x = mix((steel_plate(r, 0.156, 390, 0.054, 24, 0.22), 0, 1.0), (click(r, 1.0, 2500, 9000), 0, 0.5),
            (low_body(0.08, 230, 130, 0.010, 0.022), 0, 0.35))
    return sat(nrm(x), 1.5)


@job_hit("hit_knight_2", "steel plate clang, smaller and brighter plate (540 Hz), scraped edge", fade=30.0)
def s_hit_knight_2(r):
    scrape = nrm(sweep_noise(r, 0.035, [(0, 2600), (1, 4600)], 3.0)) * env_bell(0.035, 0.3)
    x = mix((steel_plate(r, 0.150, 540, 0.042, 22, 0.10), 0, 1.0), (click(r, 0.8, 3000, 10000), 0, 0.5), (scrape, 0.004, 0.3))
    return sat(nrm(x), 1.5)


@job_heavy("heavy_knight", "full steel clang: 34 plate modes from 210 Hz over a body blow, cut off by the arm behind it", fade=110.0)
def s_heavy_knight(r):
    x = mix((steel_plate(r, 0.44, 210, 0.150, 34, 0.12), 0, 1.0), (steel_plate(r, 0.30, 430, 0.080, 20, 0.05), 0.003, 0.5),
            (click(r, 1.4, 2000, 10000), 0, 0.6), (low_body(0.2, 210, 90, 0.014, 0.040), 0, 0.45), (nburst(r, 0.06, 400, 2500, 0.010), 0, 0.5))
    return sat(nrm(x), 1.8)


# ---- axe: a log splitting
def split_log(r, dur, f, snaps, span, dry):
    """wood gives in fibres: a run of snaps with growing gaps, each kicking the log (wide, low-Q modes)."""
    parts = []
    for i in range(snaps):
        u = i / max(1, snaps - 1)
        t0 = span * u ** 1.6 + (r.uniform(-0.0012, 0.0012) if i else 0.0)
        k = r.uniform(0.84, 1.22)
        d = min(0.12, dur - t0)
        s = mix((modal(d, [(f * k, 0.0120, 1.0), (f * k * 1.83, 0.0085, 0.9), (f * k * 3.1, 0.0050, 0.7), (f * k * 4.7, 0.0030, 0.45)]), 0, 1.0),
                (nburst(r, 0.02, 900, 4600, 0.0020), 0, dry))
        parts.append((sat(nrm(s), 1.8), max(0.0, t0), (1.0 if i == 0 else 0.95 * np.exp(-0.9 * u)) * r.uniform(0.8, 1.0)))
    return mix(*parts)


@job_hit("hit_axe_1", "wood crack: five fibre snaps in 38 ms on a 350 Hz log, thud under it")
def s_hit_axe_1(r):
    return weight(low_body(0.15, 230, 105, 0.013, 0.034), split_log(r, 0.150, 350, 5, 0.038, 1.2), 1.8, 2.0, 2.6, 1.4)


@job_hit("hit_axe_2", "wood crack, drier: three wide snaps over 44 ms on a 430 Hz log")
def s_hit_axe_2(r):
    return weight(low_body(0.15, 260, 120, 0.013, 0.026), split_log(r, 0.150, 430, 3, 0.044, 1.4), 1.8, 2.0, 2.4, 1.4)


@job_heavy("heavy_axe", "the log splits: deep crack (250 Hz log), a 65 Hz thud under it, then fibres letting go for 180 ms")
def s_heavy_axe(r):
    crack = mix((split_log(r, 0.20, 250, 5, 0.026, 1.0), 0, 1.0), (split_log(r, 0.30, 390, 9, 0.185, 1.3), 0.045, 0.60),
                (nburst(r, 0.12, 300, 1500, 0.022), 0, 0.5))
    low = mix((low_body(0.32, 150, 65, 0.016, 0.085), 0, 1.0), (low_body(0.2, 290, 160, 0.012, 0.045, "tri"), 0, 0.6))
    return weight(low, crack, 2.4, 2.4, 1.7, 2.0)


# ---- medic: a drop and a glass tick
def pook(r, dur, f0, f1, tp, tau, glass, g_amp):
    """a bubble opening at the surface (its note rises as it opens) behind soft lips; a needle's tick."""
    t = T(dur)
    f = f0 * (f1 / f0) ** np.clip(t / tp, 0, 1) ** 1.4
    e = np.where(t < 0.005, np.sin(0.5 * np.pi * np.clip(t / 0.005, 0, 1)) ** 2, 1.0) * np.where(t < tp, 1.0, np.exp(-(t - tp) / tau))
    bub = np.sin(phase(f)) + 0.18 * np.sin(2 * phase(f))
    lips = nburst(r, 0.02, 260, 900, 0.004, a=0.001)
    gl = modal(0.05, [(glass, 0.0075, 1.0), (glass * 1.62, 0.004, 0.4)], a=0.0002)
    return mix((bub * e, 0, 1.0), (lips, 0, 0.4), (gl, 0, g_amp))


@job_hit("hit_medic_1", "small wet 'pook': a bubble note 330->880 Hz in 30 ms, 4.9 kHz glass tick on top")
def s_hit_medic_1(r):
    return pook(r, 0.075, 330, 880, 0.030, 0.0085, 4900, 0.34)


@job_hit("hit_medic_2", "small wet 'pook', lower (290->720 Hz), the tick comes after it with a droplet")
def s_hit_medic_2(r):
    return mix((pook(r, 0.085, 290, 720, 0.036, 0.010, 4900, 0.0), 0, 1.0),
               (modal(0.03, [(5600, 0.006, 1.0), (9000, 0.003, 0.3)]), 0.034, 0.30), (droplet(900, 1500, 0.014), 0.046, 0.35))


@job_heavy("heavy_medic", "big 'pook' 190->720 Hz, a squirt of liquid, three drops after it, glass tick")
def s_heavy_medic(r):
    sq = nrm(sweep_noise(r, 0.13, [(0, 900), (0.5, 2600), (1, 1500)], 3.0)) * env_bell(0.13, 0.35, 1.0, 1.4)
    drops = [(droplet(620 + 210 * i, 1180 + 330 * i, 0.020), 0.125 + 0.042 * i, 0.50 - 0.11 * i) for i in range(3)]
    x = mix((pook(r, 0.15, 190, 720, 0.058, 0.020, 4300, 0.42), 0, 1.0), (pook(r, 0.10, 310, 980, 0.034, 0.012, 6100, 0.3), 0.056, 0.55),
            (sq, 0.030, 0.30), (low_body(0.12, 210, 110, 0.012, 0.030), 0, 0.5), *drops)
    return sat(nrm(x), 1.4)


# ---- hacker: a key and a blip, all steps and flat tops
def key_press(r, f, travel):
    """a key: the switch clicks, `travel` seconds later the cap lands on its plate."""
    top = mix((click(r, 0.5, 2500, 9000), 0, 0.7), (modal(0.02, [(f, 0.0028, 1.0), (f * 1.71, 0.0018, 0.5)]), 0, 1.0))
    land = mix((modal(0.04, [(f * 0.31, 0.0060, 1.0), (f * 0.52, 0.0040, 0.7)]), 0, 1.0), (nburst(r, 0.012, 900, 3500, 0.0018), 0, 0.6))
    return mix((top, 0, 0.75), (land, travel, 1.0))


def blip(f, dur, top=3600.0):
    """one flat square-wave step (1 ms edges), rounded off above `top`."""
    return nrm(lp(osc(float(f), "square", N(dur)), top)) * env_pts(dur, [(0, 0), (0.001, 1), (dur - 0.001, 1), (dur, 0)])


@job_hit("hit_hacker_1", "key press, then a square blip in two steps, 740 -> 1110 Hz", fade=4.0)
def s_hit_hacker_1(r):
    return mix((key_press(r, 2100, 0.010), 0, 1.0), (blip(740, 0.020), 0.018, 0.34), (blip(1110, 0.026), 0.038, 0.34))


@job_hit("hit_hacker_2", "key press, then one lower square blip, 554 Hz", fade=4.0)
def s_hit_hacker_2(r):
    return mix((key_press(r, 1750, 0.013), 0, 1.0), (blip(554, 0.044), 0.022, 0.36))


@job_heavy("heavy_hacker", "the big key: thock, four square steps falling 988->370 Hz, a crushed noise burst between them", fade=6.0)
def s_heavy_hacker(r):
    held = np.repeat(r.uniform(-1, 1, 200), int(SR / 2600))[:N(0.035)]
    steps = [(blip(f, 0.034, 3000), 0.030 + 0.044 * i, 0.50) for i, f in enumerate((988.0, 740.0, 494.0, 370.0))]
    x = mix((key_press(r, 1500, 0.012), 0, 1.0), (low_body(0.07, 420, 190, 0.008, 0.016, "tri"), 0.012, 0.7),
            (lp(held, 5000) * env_pts(0.035, [(0, 1), (0.034, 1), (0.035, 0)]), 0.116, 0.30), *steps)
    return sat(nrm(x), 1.3)


# ---- driver: rubber, then sheet metal
def tyre(r, dur, f0, f1, rough):
    """stick-slip of rubber: a saw-like squeal with an unsteady pitch, plus the air it scrubs."""
    f = glide(dur, f0, f1) * (1 + rough * nrm(band_noise(r, dur, 30, 160)))
    x = nrm(bp(osc(f, "saw"), 1.6 * f0, 0.8)) + 0.35 * nrm(band_noise(r, dur, f0 * 1.2, f0 * 3.0))
    return fade_tail(x * env_bell(dur, 0.45, 0.8, 0.6), 2.0)


def body_bump(r, dur, f, tau):
    """a pressed car panel: low, close, heavily damped modes with a dent of noise, no ring."""
    parts = [(f * q * (1 + r.uniform(-0.015, 0.015)), tau / q ** 0.6, a, r.uniform(0, 6.283))
             for q, a in ((1.0, 0.7), (1.48, 0.8), (2.07, 1.0), (2.91, 0.9), (3.72, 0.7), (5.1, 0.5))]
    return nrm(mix((nrm(modal(dur, parts, a=0.0012)), 0, 1.0), (nburst(r, min(dur, 0.09), 220, 1500, 0.012, a=0.0008), 0, 0.8),
                   (low_body(min(dur, 0.12), f * 1.5, f * 0.75, 0.012, tau * 0.6), 0, 0.4)))


@job_hit("hit_driver_1", "rubber chirp 1250->900 Hz for 29 ms into a dull panel bump (175 Hz)")
def s_hit_driver_1(r):
    return sat(nrm(mix((tyre(r, 0.029, 1250, 900, 0.03), 0, 0.85), (body_bump(r, 0.120, 175, 0.030), 0.025, 1.0))), 1.8)


@job_hit("hit_driver_2", "shorter, higher chirp 1700->1350 Hz into a lighter bump (225 Hz)")
def s_hit_driver_2(r):
    return sat(nrm(mix((tyre(r, 0.021, 1700, 1350, 0.05), 0, 0.95), (body_bump(r, 0.11, 225, 0.024), 0.017, 1.0))), 1.8)


@job_heavy("heavy_driver", "tyres bite (1200->780 Hz, 52 ms), then a big panel crunch (115 Hz) and a loose plate rattling")
def s_heavy_driver(r):
    rattle = [(body_bump(r, 0.05, 520 + 60 * (i % 2), 0.007), 0.108 + 0.036 * i * (1 + 0.10 * i), 0.34 * np.exp(-i / 2.6)) for i in range(5)]
    crunch = nrm(crackle(r, 0.12, 900, 200, 500, 2600)) * env_exp(0.12, 0.035, 0.001)
    x = mix((tyre(r, 0.052, 1200, 780, 0.035), 0, 0.75), (body_bump(r, 0.32, 115, 0.075), 0.044, 1.0),
            (body_bump(r, 0.2, 290, 0.030), 0.046, 0.6), (crunch, 0.046, 0.4), *rattle)
    return sat(nrm(x), 2.4)


# ---- batter: a hard ball on seasoned wood
def bat_crack(r, dur, f, flam, ring):
    """'ttak': the ball flattens (a first, thinner touch), then the bat answers with its stiff modes;
    contact is about a millisecond, so it is all bright and gone at once."""
    bat = modal(dur, [(f, 0.0080 * ring, 1.0), (f * 1.52, 0.0060 * ring, 0.8), (f * 2.18, 0.0042 * ring, 0.55), (f * 3.1, 0.003 * ring, 0.3),
                      (f * 0.42, 0.012 * ring, 0.55)], a=0.0002)
    pop = nburst(r, 0.02, 900, 4500, 0.0022)
    return mix((pop, 0, 0.55), (nrm(bat), flam, 1.0), (pop, flam, 0.9), (click(r, 0.6, 3000, 11000), flam, 0.45))


@job_hit("hit_batter_1", "bright wooden 'ttak': two touches 5 ms apart, bat modes from 1.24 kHz")
def s_hit_batter_1(r):
    return sat(nrm(bat_crack(r, 0.085, 1240, 0.0050, 1.0)), 2.2)


@job_hit("hit_batter_2", "bright wooden 'ttak', rounder: touches 7.5 ms apart, bat modes from 980 Hz")
def s_hit_batter_2(r):
    return sat(nrm(bat_crack(r, 0.090, 980, 0.0075, 1.15)), 2.2)


@job_heavy("heavy_batter", "full-swing crack: ttak with a long bat ring (1.08 kHz) and one slap back from the stands at 95 ms")
def s_heavy_batter(r):
    c = sat(nrm(bat_crack(r, 0.15, 1080, 0.0060, 2.1)), 2.6)
    back = lp(hp(c, 500), 2600)[:N(0.13)]
    x = mix((c, 0, 1.0), (low_body(0.12, 330, 170, 0.008, 0.026, "tri"), 0.006, 0.55), (back, 0.095, 0.26), (back, 0.152, 0.10))
    return sat(nrm(x), 2.2)


# ---- cook: an iron pan, one clear note that sways
def pan(r, dur, f, tau, bend, soft):
    """a round plate with a rim: 1 : 1.73 : 2.33 : 3.91 : 4.11, the first far stronger than the rest, so it
    has a note; each mode is a pair a few Hz apart (the sway), and the note settles from a little higher."""
    t = T(dur)
    ph = np.cumsum(1 + bend * np.exp(-t / 0.018)) / SR
    y = np.zeros(len(t))
    for q, amp, k in ((1.0, 1.0, 1.0), (1.73, 0.16, 0.6), (2.33, 0.40, 0.62), (3.91, 0.14, 0.34), (4.11, 0.20, 0.36), (6.30, 0.08, 0.2)):
        p0 = r.uniform(0, 6.283)                                       # both halves start together: loud first, then the sway
        for df, g in ((0.0, 1.0), (11.0, 0.55)):
            y += amp * g * np.exp(-t / (tau * k)) * np.sin(2 * np.pi * (f * q + df) * ph + p0)
    na = N(soft)
    y[:na] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(na) / na)
    return nrm(y)


@job_hit("hit_cook_1", "small pan 'daeng': clear 760 Hz note with a second at 1.77 kHz, stopped by the hand", fade=50.0)
def s_hit_cook_1(r):
    return mix((pan(r, 0.156, 760, 0.075, 0.05, 0.0009), 0, 1.0), (nburst(r, 0.02, 350, 1600, 0.004), 0, 0.4))


@job_hit("hit_cook_2", "small pan 'dang': the rim side, 1010 Hz, stopped sooner", fade=40.0)
def s_hit_cook_2(r):
    return mix((pan(r, 0.140, 1010, 0.050, 0.03, 0.0006), 0, 1.0), (nburst(r, 0.02, 500, 2200, 0.0035), 0, 0.5))


@job_heavy("heavy_cook", "big iron pan 'daeng': 520 Hz note swaying at 11 Hz, rings 0.3 s", fade=120.0)
def s_heavy_cook(r):
    x = mix((pan(r, 0.445, 520, 0.170, 0.07, 0.0012), 0, 1.0), (nburst(r, 0.05, 250, 1300, 0.008), 0, 0.55),
            (low_body(0.12, 230, 110, 0.010, 0.030), 0, 0.5))
    return sat(nrm(x), 1.3)


# ---- boxer: a padded glove
def leather(r, dur, f0, f1, tau, vowel, slap, t_back):
    """'puk': the padding takes 4 ms to close, so there is no click; the air pushed out of it gives an
    open vowel (two formants), the skin a short slap, and it lets go of the target again `t_back` later."""
    body = low_body(dur, f0, f1, 0.014, tau, "sin", a=0.0040)
    air = tilt_noise(r, dur, -3.0)
    vow = nrm(nrm(bp(air, vowel, 3.0)) + 0.75 * nrm(bp(air, vowel * 1.75, 3.5))) * env_exp(dur, tau * 0.8, 0.004)
    skin = nburst(r, 0.03, 900, 2000, 0.0035, a=0.0015)
    return mix((body, 0, 0.75), (vow, 0, 1.0), (skin, 0.002, slap), (skin, t_back, slap * 0.45))


@job_hit("hit_boxer_1", "leather 'puk': padded 560->300 Hz body, 700 Hz vowel, no click, the skin lets go after 30 ms")
def s_hit_boxer_1(r):
    return sat(nrm(leather(r, 0.095, 560, 300, 0.018, 700, 0.38, 0.030)), 2.0)


@job_hit("hit_boxer_2", "leather 'pak': shorter, 640->340 Hz, more skin, lets go after 21 ms")
def s_hit_boxer_2(r):
    return sat(nrm(leather(r, 0.075, 640, 340, 0.013, 900, 0.60, 0.021)), 2.0)


@job_heavy("heavy_boxer", "deep 'puk' (300->110 Hz), a second push 26 ms later, the padding breathing out")
def s_heavy_boxer(r):
    breath = nrm(sweep_noise(r, 0.13, [(0, 1700), (1, 800)], 1.6)) * env_bell(0.13, 0.2, 1.0, 1.6)
    mid = mix((leather(r, 0.20, 440, 210, 0.040, 520, 0.5, 0.060), 0, 1.0), (leather(r, 0.13, 560, 280, 0.026, 760, 0.35, 0.040), 0.026, 0.8),
              (breath, 0.034, 0.24))
    return weight(low_body(0.2, 300, 110, 0.016, 0.042, a=0.003), mid, 2.0, 2.4, 2.3, 1.8)


# ---- fireman: a slap of water, then spray
def water_slap(r, dur, f_hi, f_lo, tau, spray, spray_tau, t_spray):
    """a flat sheet of water: noise that starts wide and closes, then the spray hisses off."""
    sl = nrm(sweep_noise(r, dur, [(0, f_hi), (0.25, f_lo * 1.6), (1, f_lo)], 1.0, "lp")) * env_exp(dur, tau, 0.0012)
    hiss = nrm(band_noise(r, dur - t_spray, 4200, 9500)) * env_exp(dur - t_spray, spray_tau, 0.014)
    grain = 0.55 + 0.45 * np.clip(nrm(band_noise(r, dur - t_spray, 60, 260)) * 1.6, -1, 1)
    return mix((hp(sl, 260), 0, 1.0), (hiss * grain, t_spray, spray))


@job_hit("hit_fireman_1", "wet slap (4.2 kHz closing to 700 Hz), then a short hiss of spray", fade=30.0)
def s_hit_fireman_1(r):
    return sat(nrm(water_slap(r, 0.150, 4200, 700, 0.017, 0.42, 0.040, 0.010)), 1.3)


@job_hit("hit_fireman_2", "wet slap, lower and fuller (2.6 kHz closing to 520 Hz), the spray breaks off in drops", fade=30.0)
def s_hit_fireman_2(r):
    drops = [(droplet(1100 + 300 * i, 1900 + 420 * i, 0.012), 0.050 + 0.024 * i, 0.26 - 0.05 * i) for i in range(3)]
    return sat(nrm(mix((water_slap(r, 0.140, 2600, 520, 0.023, 0.30, 0.026, 0.016), 0, 1.0), *drops)), 1.3)


@job_heavy("heavy_fireman", "a hose full of water: slap, 160 ms of gushing with bubbles in it, long hiss", fade=90.0)
def s_heavy_fireman(r):
    gush = nrm(sweep_noise(r, 0.30, [(0, 600), (0.3, 1500), (1, 650)], 1.3)) * env_bell(0.30, 0.22, 1.0, 1.5)
    gush *= 1 + 0.45 * nrm(band_noise(r, 0.30, 18, 60))
    bub = [(droplet(r.uniform(420, 900), r.uniform(950, 1700), 0.022), 0.05 + 0.028 * i + r.uniform(0, 0.012), 0.22) for i in range(7)]
    x = mix((water_slap(r, 0.42, 3800, 480, 0.032, 0.36, 0.115, 0.020), 0, 1.0), (gush, 0.008, 0.75),
            (low_body(0.14, 300, 130, 0.012, 0.032), 0, 0.6), *bub)
    return sat(nrm(x), 1.6)


# ---- fisher: a wet fish, 'chal' then 'pak'
def fish_slap(r, dur, gap, ch_f, pak_f, tau):
    """the wet skin arrives first ('ch': a narrow splash), the fat body `gap` later ('pak': flat, no
    note), and the film of water between them squelches: a formant that opens and shuts."""
    d = dur - gap
    ch = nrm(sweep_noise(r, gap + 0.012, [(0, ch_f), (1, ch_f * 0.62)], 2.6)) * env_bell(gap + 0.012, 0.22, 0.7, 0.9)
    pak = mix((nrm(bp(tilt_noise(r, d, -3.0), pak_f, 1.5)) * env_exp(d, tau, 0.0015), 0, 1.0),
              (low_body(d, pak_f * 0.75, pak_f * 0.40, 0.014, tau * 0.8, a=0.001), 0, 0.4),
              (nburst(r, min(d, 0.06), 1900, 5600, 0.009, a=0.0008), 0, 0.70))
    sq = nrm(sweep_noise(r, d, [(0, pak_f * 1.2), (0.25, pak_f * 2.6), (0.55, pak_f * 1.1), (1, pak_f * 2.9)], 5.5)) * env_exp(d, tau * 1.9, 0.010)
    return mix((ch, 0, 0.75), (sat(nrm(pak), 2.0), gap, 1.0), (sq, gap + 0.004, 0.80))


@job_hit("hit_fisher_1", "wet 'chal-pak': 3 kHz splash, 28 ms later a fat flat slap at 720 Hz that squelches")
def s_hit_fisher_1(r):
    return fish_slap(r, 0.150, 0.028, 3000, 720, 0.024)


@job_hit("hit_fisher_2", "wet 'ch-puk': closer together (18 ms), the slap lower (560 Hz)")
def s_hit_fisher_2(r):
    return fish_slap(r, 0.140, 0.018, 2300, 560, 0.028)


@job_heavy("heavy_fisher", "big wet flop: splash, fat slap (500 Hz) and the tail coming down 110 ms later, drops")
def s_heavy_fisher(r):
    drops = [(droplet(650 + 170 * i, 1300 + 300 * i, 0.018), 0.198 + 0.036 * i, 0.32 - 0.06 * i) for i in range(4)]
    x = mix((fish_slap(r, 0.25, 0.034, 2700, 500, 0.040), 0, 1.0), (fish_slap(r, 0.17, 0.026, 3000, 680, 0.026), 0.118, 0.80),
            (low_body(0.16, 230, 95, 0.016, 0.040), 0.034, 0.4), *drops)
    return sat(nrm(x), 1.9)


# ---- carp: a nail under the hammer
def nail(r, dur, f, tau, board, b_amp):
    """a thin steel rod in a board: one hard high note (bar modes 1 : 2.76, so nothing near it), a very
    short contact, and the board's dry knock."""
    rod = modal(dur, [(f, tau, 1.0), (f * 1.004, tau * 0.8, 0.35), (f * 2.756, tau * 0.35, 0.28), (f * 0.5, tau * 0.25, 0.25)], a=0.00015)
    knock = modal(min(dur, 0.06), [(board, 0.0060, 1.0), (board * 2.1, 0.0035, 0.5)])
    return mix((rod, 0, 1.0), (click(r, 0.5, 3000, 13000), 0, 0.8), (knock, 0, b_amp))


@job_hit("hit_carp_1", "nail 'tang': one hard note at 2.2 kHz over a dry board knock")
def s_hit_carp_1(r):
    return sat(nrm(nail(r, 0.115, 2200, 0.022, 470, 0.75)), 1.4)


@job_hit("hit_carp_2", "nail 'ting': the nail sits deeper, note up to 2.7 kHz and shorter, more board")
def s_hit_carp_2(r):
    return sat(nrm(nail(r, 0.095, 2700, 0.014, 560, 1.0)), 1.4)


@job_heavy("heavy_carp", "big nail 'tang' (1.9 kHz, 45 ms), driven home 88 ms later: 'tok' of the board", fade=50.0)
def s_heavy_carp(r):
    home = mix((modal(0.12, [(290, 0.020, 1.0), (610, 0.011, 0.7), (1130, 0.006, 0.4)]), 0, 1.0), (nburst(r, 0.03, 600, 3000, 0.0035), 0, 0.6))
    x = mix((nail(r, 0.25, 1900, 0.045, 330, 0.9), 0, 1.0), (nail(r, 0.10, 2350, 0.012, 330, 0.2), 0.088, 0.35), (nrm(home), 0.088, 0.75),
            (low_body(0.12, 260, 110, 0.009, 0.028), 0, 0.6))
    return sat(nrm(x), 1.7)


# ---- magic: a card
def card_flick(r, n, gap0, gap1, f, soft):
    """a card's edge running over a finger: n paper ticks closing up."""
    parts, t0 = [], 0.0
    for i in range(n):
        u = i / max(1, n - 1)
        tk = nrm(bp(white(r, 0.014), f * (1 + 0.35 * u), 1.7) * env_exp(0.014, 0.0022, 0.0004))
        parts.append((tk, t0, soft + (1 - soft) * u))
        t0 += gap0 + (gap1 - gap0) * u
    return mix(*parts), t0


def soft_pop(f0, f1, dur, tau):
    """a round pop: a puff-cheeked sine, no noise in it."""
    f = glide(dur, f0, f1, 0.010)
    return (np.sin(phase(f)) + 0.12 * np.sin(3 * phase(f))) * env_exp(dur, tau, 0.0025)


@job_hit("hit_magic_1", "card flick (five paper ticks closing up), then a soft round pop at 1.05->0.7 kHz")
def s_hit_magic_1(r):
    fl, t0 = card_flick(r, 5, 0.0062, 0.0038, 2900, 0.40)
    return mix((fl, 0, 0.60), (soft_pop(1050, 700, 0.075, 0.015), t0, 1.0))


@job_hit("hit_magic_2", "card flick, three slower ticks, a higher pop at 1.4->0.95 kHz")
def s_hit_magic_2(r):
    fl, t0 = card_flick(r, 3, 0.0085, 0.0070, 3600, 0.55)
    return mix((fl, 0, 0.60), (soft_pop(1400, 950, 0.065, 0.013), t0, 1.0))


@job_heavy("heavy_magic", "a quick flick, a big soft pop, then the cards of the fan fluttering away, slower and slower, two little pops among them")
def s_heavy_magic(r):
    fl, t0 = card_flick(r, 5, 0.0062, 0.0040, 2500, 0.4)
    fan, _ = card_flick(r, 13, 0.0075, 0.0230, 3300, 1.0)
    fan *= env_exp(len(fan) / SR, 0.110)[:len(fan)]
    puff = nrm(sweep_noise(r, 0.16, [(0, 1100), (1, 2600)], 1.1)) * env_bell(0.16, 0.15, 1.0, 2.0)
    return mix((fl, 0, 0.60), (soft_pop(760, 430, 0.13, 0.030), t0, 1.0), (puff, t0, 0.17), (fan, t0 + 0.030, 0.50),
               (soft_pop(1180, 820, 0.07, 0.014), t0 + 0.082, 0.42), (soft_pop(1560, 1100, 0.06, 0.012), t0 + 0.150, 0.28))


# ---- tamer: a disc, and the dog's bite
def pong(r, dur, f, fb, tau, bend):
    """a hollow disc: a puff through a closed pipe (only odd harmonics, which is what sounds hollow),
    the note springing up a little as the rim lets go."""
    t = T(dur)
    ph = np.cumsum(1 - bend * np.exp(-t / 0.014)) / SR * 2 * np.pi
    y = sum(a * np.exp(-t / (tau / q ** 0.7)) * np.sin(q * f * ph) for q, a in ((1, 1.0), (3, 0.50), (5, 0.22)))
    pipe = nrm(comb(nburst(r, dur, 250, 3000, 0.005), 500.0 / f, -fb))
    y = nrm(y)
    na = N(0.0018)
    y[:na] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(na) / na)
    return mix((y, 0, 1.0), (pipe, 0, 0.55))


@job_hit("hit_tamer_1", "hollow 'pong' of a disc: 490 Hz with odd harmonics only, springs up", fade=30.0)
def s_hit_tamer_1(r):
    return pong(r, 0.156, 490, 0.80, 0.046, 0.13)


@job_hit("hit_tamer_2", "hollow 'pong', smaller and shorter, 625 Hz", fade=25.0)
def s_hit_tamer_2(r):
    return pong(r, 0.140, 625, 0.76, 0.036, 0.10)


@job_heavy("heavy_tamer", "big disc 'pong' (430 Hz) that bounces twice more, quicker and smaller", fade=60.0)
def s_heavy_tamer(r):
    x = mix((pong(r, 0.25, 430, 0.84, 0.066, 0.15), 0, 1.0), (pong(r, 0.16, 505, 0.76, 0.040, 0.12), 0.118, 0.60),
            (pong(r, 0.12, 590, 0.70, 0.028, 0.10), 0.203, 0.36), (low_body(0.12, 210, 120, 0.010, 0.030), 0, 0.4))
    return sat(nrm(x), 1.4)


def yip(r, dur, f_pts, formants, breath):
    """a small dog's voice: a bright glottal saw through three formants, straight up and off."""
    f = fpts(dur, f_pts) * (1 + 0.015 * nrm(band_noise(r, dur, 30, 120)))
    src = nrm(osc(f, "saw")) + breath * tilt_noise(r, dur, -3.0)
    y = sum(g * bp(src, fc, q) for fc, q, g in formants)
    return nrm(y) * env_bell(dur, 0.35, 0.8, 0.9)


def jaws(r, f):
    """teeth meeting: two small bones 4 ms apart."""
    k = [mix((modal(0.03, [(f * q, 0.0032, 1.0), (f * q * 1.58, 0.0020, 0.6), (f * q * 0.37, 0.0050, 0.5)]), 0, 1.0),
             (click(r, 0.5, 2000, 9000), 0, 0.6)) for q in (1.0, 1.19)]
    return mix((k[0], 0, 0.7), (k[1], 0.004, 1.0))


@job_hit("bite_tamer_1", "dog snap: a quick 'yip' (520->980->700 Hz) shut by a clack of teeth", fade=6.0)
def s_bite_tamer_1(r):
    v = yip(r, 0.052, [(0, 520), (0.45, 980), (1, 700)], ((1050, 3.0, 1.0), (2300, 4.0, 0.7), (3500, 5.0, 0.3)), 0.12)
    return mix((v, 0, 0.75), (jaws(r, 2000), 0.046, 1.0))


@job_hit("bite_tamer_2", "dog snap, lower and gruffer: teeth first, then a short 'arf' (380->560->330 Hz)", fade=8.0)
def s_bite_tamer_2(r):
    v = yip(r, 0.078, [(0, 380), (0.3, 560), (1, 330)], ((760, 3.0, 1.0), (1500, 4.0, 0.7), (2900, 5.0, 0.3)), 0.30)
    return mix((jaws(r, 1700), 0, 0.9), (v, 0.010, 0.85))


# =============================================================================== mastering
def _weight_curve(f, sr, kind):
    """magnitude response of the loudness weighting at frequencies f (Hz)."""
    if kind == "A":                                                    # IEC 61672 A-weighting
        f2 = f * f
        return 1.2589 * (12194.0 ** 2 * f2 * f2) / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2))
                                                    * (f2 + 12194.0 ** 2))
    z = np.exp(-2j * np.pi * f / sr)                                   # "K": ITU-R BS.1770 pre-filter
    k = np.tan(np.pi * 1681.974450955533 / sr)                         # stage 1: +4 dB high shelf
    vh = 10 ** (3.999843853973347 / 20.0)
    vb = vh ** 0.4996667741545416
    q = 0.7071752369554196
    a0 = 1 + k / q + k * k
    h1 = ((vh + vb * k / q + k * k) + 2 * (k * k - vh) * z + (vh - vb * k / q + k * k) * z * z) / \
         (a0 + 2 * (k * k - 1) * z + (1 - k / q + k * k) * z * z)
    k = np.tan(np.pi * 38.13547087602444 / sr)                         # stage 2: RLB high-pass
    q = 0.5003270373238773
    a0 = 1 + k / q + k * k
    h2 = (1 - 2 * z + z * z) / (1 + 2 * (k * k - 1) / a0 * z + (1 - k / q + k * k) / a0 * z * z)
    return np.abs(h1 * h2)


def loudness(x, sr=None, kind="K"):
    """weighted max RMS over a sliding LOUD_WIN window, dB re full scale. kind 'K' = BS.1770
    K-weighting (NOT LUFS: no -0.691 offset, 125 ms window, no gating); kind 'A' = A-weighting,
    used as a small-speaker proxy because it discounts everything below ~300 Hz."""
    sr = sr or SR
    nwin = int(LOUD_WIN * sr)
    n = _pow2(len(x) + nwin)
    y = np.fft.irfft(np.fft.rfft(x, n) * _weight_curve(np.fft.rfftfreq(n, 1.0 / sr), sr, kind), n)
    c = np.concatenate([[0.0], np.cumsum(y * y)])
    return 10.0 * np.log10(float(np.max(c[nwin:] - c[:-nwin])) / nwin + 1e-20)


def loudness_mix(x, sr=None):
    """the trim metric: mean of the K-weighted (full-range playback) and A-weighted (small
    speaker) levels, so neither listening situation is more than half the K-A gap off."""
    return 0.5 * (loudness(x, sr, "K") + loudness(x, sr, "A"))


def finalize(x, spec):
    """mastering chain -> (float signal in [-1, 1] ready for int16, info dict)."""
    x = np.asarray(x, float)
    if not np.all(np.isfinite(x)):
        raise ValueError("non-finite samples from synth")
    if spec["max_ms"]:
        x = x[:N(spec["max_ms"] * 1e-3)]
    x = hp(np.concatenate([x, np.zeros(N(0.02))]), DC_HP_HZ)           # DC / subsonic blocker
    x = fade_tail(x[:len(x) - N(0.02)], spec["fade_out"])              # safety fade-out
    x = x * (lin(CEIL_DB) / np.max(np.abs(x)))                         # peak to ceiling
    at_ceiling = loudness_mix(x)
    trim = min(0.0, spec["target"] - at_ceiling)                       # loudness trim, never boosts
    x = x * lin(trim)
    gate = lin(SIL_DB + 2.0)                                           # 2 dB inside the verifier's gate
    idx = np.nonzero(np.abs(x) >= gate)[0]
    i0, i1 = int(idx[0]), int(idx[-1])
    fi = N((FADE_IN_PERC_MS if spec["perc"] else FADE_IN_MS) * 1e-3)
    start = max(0, i0 - fi)
    end = min(len(x), i1 + 1 + N(TAIL_PAD_MS * 1e-3))
    x = x[start:end].copy()
    fi = min(fi, len(x))
    x[:fi] *= np.sin(0.5 * np.pi * np.arange(fi) / fi) ** 2            # fade-in, x[0] == 0
    k = len(x) - (i1 + 1 - start)
    if k > 0:
        x[-k:] *= np.cos(0.5 * np.pi * (np.arange(k) + 1) / k) ** 2    # force the tail to exactly 0
    else:
        x[-1] = 0.0
    w = np.hanning(len(x))
    x = x - w * (x.sum() / w.sum())                                    # exact zero mean, ends stay 0
    pk = float(np.max(np.abs(x)))
    if pk > lin(CEIL_DB):
        x = x * (lin(CEIL_DB) / pk)
    return x, dict(trim=trim, at_ceiling=at_ceiling, limited=spec["target"] > at_ceiling + 0.05)


def to_int16(x):
    return np.round(np.clip(x, -1.0, 1.0) * 32767.0).astype("<i2")


def write_wav(path, x16, sr, loop=None):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(x16.tobytes())
    if loop is not None:                                               # append a RIFF 'smpl' chunk
        start, end = loop
        smpl = struct.pack("<9I", 0, 0, int(round(1e9 / sr)), 60, 0, 0, 0, 1, 0)
        smpl += struct.pack("<6I", 0, 0, start, end, 0, 0)
        with open(path, "r+b") as f:
            f.seek(0, 2)
            f.write(b"smpl" + struct.pack("<I", len(smpl)) + smpl)
            size = f.tell()
            f.seek(4)
            f.write(struct.pack("<I", size - 8))


def render(name):
    spec = REG[name]
    x, info = finalize(spec["fn"](rng_for(name)), spec)
    return to_int16(x), info


# =============================================================================== bgm
def make_bgm():
    """16 bars @ 96 BPM (40.000 s), 22.05 kHz mono -> (int16 samples, downbeat offset in samples).
    Everything is mixed circularly (hits wrap around the loop point, the room is a circular
    convolution, every drone partial completes whole cycles), so sample N-1 runs straight into
    sample 0. The loop is finally rotated so the file starts on a zero crossing a few ms before
    the first downbeat (clean start/stop; the returned offset says where bar 1 begins)."""
    global SR
    sr_old, SR = SR, BGM_SR
    try:
        r = rng_for("bgm_loop")
        bpm, bars = 96.0, 16
        step = 60.0 / bpm / 4.0                                        # one 16th note, s
        n = int(round(bars * 16 * step * SR))                          # 882000 samples
        L = n / SR
        drums = np.zeros(n)

        def put(s, t, g):
            idx = (int(round(t * SR)) + np.arange(len(s))) % n
            drums[idx] += g * s

        kit = {
            "D": [taiko(r, 68.0 * k, 1.1, hard=0.7, tail=1.2, drive=1.8, mid_gain=2.6) for k in (0.99, 1.0, 1.012)],    # o-daiko
            "d": [taiko(r, 104.0 * k, 0.6, hard=0.8, tail=0.9, drive=1.8, mid_gain=2.2) for k in (0.985, 1.0, 1.01)],   # chu-daiko
            "s": [taiko(r, 210.0 * k, 0.25, hard=1.1, tail=0.45, mid_gain=1.5) for k in (0.99, 1.0, 1.015)], # shime
            "w": [woodblock(r, 880.0 * k, 0.09) for k in (0.99, 1.0, 1.02)],                                 # wood block
            "k": [nrm(mix((click(r, 1.0, 2000, 9000), 0, 1.0),
                          (modal(0.04, [(1250 * k, 0.008, 0.8), (2100 * k, 0.005, 0.4)]), 0, 1.0)))
                  for k in (0.98, 1.0, 1.03)],                                                               # rim 'ka'
        }
        level = {"D": 1.0, "d": 0.85, "s": 0.8, "w": 0.8, "k": 0.7}
        A = [(0, "D", 1.0), (6, "d", 0.5), (8, "D", 0.7), (12, "w", 0.5), (14, "k", 0.35)]
        B = [(0, "D", 0.9), (4, "k", 0.3), (7, "d", 0.45), (10, "D", 0.65), (12, "w", 0.5), (14, "d", 0.4)]
        F1 = [(0, "D", 1.0), (6, "d", 0.5), (8, "D", 0.7), (12, "s", 0.30), (13, "s", 0.36), (14, "s", 0.45), (15, "s", 0.56)]
        F2 = [(0, "D", 1.0), (6, "d", 0.5), (8, "d", 0.6), (10, "d", 0.72), (11, "s", 0.30), (12, "s", 0.38),
              (13, "s", 0.46), (14, "s", 0.56), (15, "s", 0.68)]
        song = [A, B, A, F1, A, B, A, F1, A, B, A, F1, A, B, A, F2]
        count = {}
        for b, pat in enumerate(song):
            hits = list(pat)
            if 4 <= b < 12 or b >= 14:                                 # quiet off-beat wood ostinato
                hits += [(2, "w", 0.2), (10, "w", 0.24)]
            for st, inst, vel in hits:
                vel = float(np.clip(vel * (1 + r.uniform(-0.08, 0.08)), 0.05, 1.0))
                t = (b * 16 + st) * step + (0.0 if st == 0 else r.uniform(-0.0025, 0.0025))
                i = count.get(inst, 0)
                count[inst] = i + 1
                s = kit[inst][i % 3]
                if vel < 0.8:                                          # softer hit = darker hit
                    s = lp(s, 900.0 + 7000.0 * vel)
                put(s, t, level[inst] * vel ** 1.3)
        ir = reverb_ir(r, 0.7, 150.0, 4500.0)
        drums = drums + 0.16 * np.fft.irfft(np.fft.rfft(drums) * np.fft.rfft(ir, n), n)   # circular room
        t = np.arange(n) / SR
        drone = np.zeros(n)
        for f, a, cyc, ph in ((110.0, 1.0, 2, 0.0), (165.0, 0.6, 3, 1.3), (220.0, 0.6, 1, 2.1), (330.0, 0.35, 4, 0.7),
                              (440.0, 0.15, 6, 4.0), (55.0, 0.4, 5, 2.9)):
            assert abs(f * L - round(f * L)) < 1e-9                    # whole cycles per loop
            drone += a * (0.6 + 0.4 * np.sin(2 * np.pi * cyc * t / L + ph)) * np.sin(2 * np.pi * f * t)
        air = band_noise(r, L, 250.0, 1200.0) * (0.5 + 0.5 * np.sin(2 * np.pi * 2 * t / L))
        x = nrm(drums) + 0.2 * nrm(drone) + 0.03 * air
        x = np.tanh(1.4 * nrm(x)) / np.tanh(1.4)
        X = np.fft.rfft(x)
        X[np.fft.rfftfreq(n, 1.0 / SR) < 28.0] = 0.0                   # circular DC / subsonic cut
        x = np.fft.irfft(X, n)
        lo, hi = n - int(0.018 * SR), n - int(0.006 * SR)              # 6..18 ms before the downbeat
        zc = [i for i in range(lo, hi) if x[i - 1] * x[i] <= 0.0]
        i = min(zc, key=lambda j: abs(x[j])) if zc else n
        x = np.roll(x, n - i)                                          # file starts at x[i]
        return to_int16(x * (lin(BGM_PEAK_DB) / np.max(np.abs(x)))), n - i
    finally:
        SR = sr_old


# =============================================================================== verification
def read_wav(path):
    with wave.open(path, "rb") as w:
        fmt = dict(ch=w.getnchannels(), width=w.getsampwidth(), sr=w.getframerate(), frames=w.getnframes(),
                   comp=w.getcomptype())
        raw = w.readframes(w.getnframes())
    return fmt, np.frombuffer(raw, dtype="<i2").astype(np.float64) / 32768.0


def analyze(path):
    """everything here is measured from the file on disk, nothing is taken from the synth."""
    fmt, x = read_wav(path)
    sr, n = fmt["sr"], len(x)
    idx = np.nonzero(np.abs(x) >= lin(SIL_DB))[0]
    mag = np.abs(np.fft.rfft(x))
    f = np.fft.rfftfreq(n, 1.0 / sr)
    nz = x[x != 0]
    return dict(fmt, finite=bool(np.all(np.isfinite(x))), ms=1000.0 * n / sr,
                peak=dbv(np.max(np.abs(x))), rms=dbv(np.sqrt(np.mean(x * x))),
                mean=float(np.mean(x)), first=float(x[0]), last=float(x[-1]),
                lead_ms=1000.0 * idx[0] / sr, trail_ms=1000.0 * (n - 1 - idx[-1]) / sr,
                zcr=float(np.sum(nz[1:] * nz[:-1] < 0)) / (n / sr),
                centroid=float(np.sum(f * mag) / (np.sum(mag) + 1e-20)),
                centroid_p=float(np.sum(f * mag * mag) / (np.sum(mag * mag) + 1e-20)),
                lk=loudness(x, sr, "K"), la=loudness(x, sr, "A"), bytes=os.path.getsize(path),
                hi=float(np.sum(mag[f >= 300.0] ** 2) / (np.sum(mag * mag) + 1e-20)))   # share a phone speaker can play


def check_sfx(a):
    bad = []
    if (a["ch"], a["width"], a["sr"], a["comp"]) != (1, 2, SFX_SR, "NONE"):
        bad.append("format")
    if not a["finite"]:
        bad.append("non-finite")
    if a["peak"] > -1.0:
        bad.append("peak>-1dBFS")
    if a["lead_ms"] > 5.0:
        bad.append("lead>5ms")
    if a["trail_ms"] > 5.0:
        bad.append("trail>5ms")
    if abs(a["mean"]) > 1.0 / 32768.0:
        bad.append("dc>1LSB")
    if a["first"] != 0.0 or a["last"] != 0.0:
        bad.append("endpoint!=0")
    if a["ms"] > 1650.0:
        bad.append("too long")
    return bad


def check_job(name, a):
    """extra rules for the job hits: the set is only worth having if no job is louder, longer or duller than agreed."""
    heavy = name.startswith("heavy_")
    lo, hi = JOB_HEAVY_MS if heavy else JOB_HIT_MS
    bad = []
    if not lo <= a["ms"] <= hi:
        bad.append("length")
    if abs(0.5 * (a["lk"] + a["la"]) - (JOB_HEAVY_L if heavy else JOB_HIT_L)) > 0.5:
        bad.append("loudness")
    if a["hi"] < JOB_MIN_HI:
        bad.append("too little above 300Hz")
    return bad


def read_smpl(path):
    """(start, end) of the first loop in the RIFF 'smpl' chunk, or None."""
    with open(path, "rb") as f:
        raw = f.read()
    pos = 12
    while pos + 8 <= len(raw):
        cid, size = raw[pos:pos + 4], struct.unpack("<I", raw[pos + 4:pos + 8])[0]
        if cid == b"smpl" and size >= 60 and struct.unpack("<I", raw[pos + 36:pos + 40])[0] >= 1:
            return struct.unpack("<2I", raw[pos + 52:pos + 60])
        pos += 8 + size + (size & 1)
    return None


def loop_check(path):
    """is the wrap N-1 -> 0 as smooth as the body of the loop? Content-agnostic: the first and
    second differences across the seam and the HF energy of the frame straddling it are compared
    with their distributions over the whole loop. The file's last frame must be the guard copy
    of frame 0 and is not part of the loop body."""
    fmt, xf = read_wav(path)
    guard = bool(len(xf) > 2 and xf[-1] == xf[0])
    x = xf[:-1] if guard else xf
    n = len(x)
    d1, d2 = np.abs(np.diff(x)), np.abs(np.diff(x, 2))
    seam_d2 = max(abs(x[0] - 2 * x[-1] + x[-2]), abs(x[1] - 2 * x[0] + x[-1]))
    xx = np.concatenate([x[-128:], x, x[:128]])                        # circular context
    win = np.hanning(256)
    hf = np.array([10 * np.log10(float(np.sum(np.abs(np.fft.rfft(xx[i:i + 256] * win)[64:]) ** 2)) + 1e-20)
                   for i in range(0, n, 128)])                         # energy above sr/4; frame 0 straddles the seam
    return dict(fmt, file_frames=len(xf), guard=guard, smpl=read_smpl(path), frames=n, seconds=n / fmt["sr"],
                first=float(x[0]), last=float(x[-1]),
                seam_d1=abs(x[0] - x[-1]), d1_median=float(np.median(d1)), d1_p99=float(np.percentile(d1, 99)),
                seam_d2=seam_d2, d2_median=float(np.median(d2)), d2_p99=float(np.percentile(d2, 99)),
                seam_hf=float(hf[0]), hf_median=float(np.median(hf[1:])), hf_p99=float(np.percentile(hf[1:], 99)),
                peak=dbv(np.max(np.abs(x))), rms=dbv(np.sqrt(np.mean(x * x))), mean=float(np.mean(x)),
                finite=bool(np.all(np.isfinite(xf))), bytes=os.path.getsize(path))


def loop_ok(b):
    return ((b["ch"], b["width"], b["sr"], b["comp"]) == (1, 2, BGM_SR, "NONE") and b["finite"] and b["peak"] <= -1.0
            and b["guard"] and b["smpl"] == (0, b["frames"])
            and b["seam_d1"] <= b["d1_p99"] and b["seam_d2"] <= b["d2_p99"] and b["seam_hf"] <= b["hf_p99"]
            and abs(b["mean"]) <= 1.0 / 32768.0)


def gd_array(ids):
    rows = []
    for g in dict.fromkeys(REG[i]["group"] for i in ids):
        rows.append("\t" + ", ".join('&"%s"' % i for i in ids if REG[i]["group"] == g) + ",")
    return "const SFX_IDS: Array[StringName] = [\n" + "\n".join(rows) + "\n]"


# Facts below were executed against Godot 4.7.2.stable.official.ed1daf0bf (headless, Dummy audio
# driver, mix rate 44100) in a scratch project, on the render whose sha256 prefix is GODOT_PROBE_SHA.
GODOT_PROBE_SHA = "2900c4622fb73481"
GODOT_NOTES = """- Every `<id>.wav` and `bgm_loop.wav` imported with `--headless --import` without errors and loaded as
  `AudioStreamWAV` (mono, `mix_rate` 44100 / 22050, `loop_mode` 0 for the sfx).
- The default import is lossy: the generated `.import` files carry `compress/mode=2` and the streams load
  with `format == AudioStreamWAV.FORMAT_QOA` (3). Decoded through `AudioStreamPlayback.mix_audio()`, the QOA
  versions differ from the PCM versions by an SNR of 15.6 / 31.8 / 62.6 dB (min / median / max over the 65 sfx);
  13 sounds are under 25 dB, all bright noise or metal (blink 15.6, fuse 17.5, sheathe 17.6, dash 18.1,
  shield_break 18.7, hit_blade_1 20.3, slash_3 20.3, thrust 20.8, ...). Decoded peaks move by at most +0.65 dB
  (highest decoded peak -1.26 dBFS, nothing clips). bgm_loop: 32.3 dB SNR, decoded peak -8.74 dBFS.
  Nobody listened, so whether that is audible is unknown. PCM import avoids the question: `compress/mode=0`
  in a file's `.import`, or project-wide `[importer_defaults]` / `wav={"compress/mode": 0}` in `project.godot`
  (both executed: streams then load with `format == FORMAT_16_BITS` (1) and the mixer output equals the file
  samples exactly, 2 frames late).
- Forward loops: `loop_end` is taken verbatim from the `smpl` chunk. The mixer plays frames
  `loop_begin..loop_end` inclusive and then resumes at `loop_begin + 1` (measured on a ramp). A file of N frames
  with `loop_end = N - 1` therefore drops frame 0 on every repeat, and `loop_end = N` reads one frame past the
  data (0 in one run, -14656 in another). `bgm_loop.wav` has N + 1 frames (the last is a copy of the first) and
  `loop_end = N`: its mixer output repeats with a period of exactly 2 * 882000 output frames.
  Import option `edit/loop_mode=2` (Forward) with `edit/loop_end=-1` gives `loop_end = frames - 1`, i.e. the
  same loop for this file. Setting `loop_mode` in code needs an explicit `loop_end = 882000`.
- `mix_audio()` on a non-looping stream stops 3-6 frames before the end of the data; every sfx ends in a 4 ms
  fade to exact zero, so nothing audible is lost there."""


def write_manifest(path, stats, infos, bgm, sha=""):
    ids = list(REG)
    L = ["# ASCEND SFX manifest", "",
         "Generated by `ascend/tools/gen_sfx.py` (numpy only, SEED=0x%08X). Files: `ascend/assets/sfx/<id>.wav`," % SEED,
         "44.1 kHz / 16-bit PCM / mono. Every number below is measured from the WAV files on disk.",
         "Nobody has listened to these files: loudness balance and timbre are verified numerically only.", "",
         "| id | duration ms | peak dBFS | RMS dBFS | description |", "|---|---:|---:|---:|---|"]
    for i in ids:
        a = stats[i]
        L.append("| %s | %.0f | %.1f | %.1f | %s |" % (i, a["ms"], a["peak"], a["rms"], REG[i]["desc"]))
    total = sum(stats[i]["bytes"] for i in ids)
    L += ["", "Total: %d files, %d bytes (%.2f MB), %.1f s of audio. sha256 over all sfx files in id order: `%s`." %
          (len(ids), total, total / 1e6, sum(stats[i]["ms"] for i in ids) / 1000.0, sha),
          "", "## Sanity table", "",
          "- LK / LA = BS.1770 K-weighted / A-weighted max RMS over a 125 ms sliding window, dB re full scale (not LUFS).",
          "  LA discounts everything below ~300 Hz, so LA far below LK means the sound lives on bass a phone speaker",
          "  will not reproduce.",
          "- L = (LK + LA) / 2 is the metric the per-sound trims were set against. `trim` = gain below the %.1f dBFS" % CEIL_DB,
          "  peak ceiling; `*` = the loudness target was not reachable under the ceiling.",
          "- ZCR = sign changes per second. cen P / cen M = power- / magnitude-weighted mean frequency of one",
          "  whole-file FFT (P follows the body of the sound, M also reacts to quiet wide-band transients).",
          "- lead / trail = time before the first / after the last sample at or above %.0f dBFS." % SIL_DB,
          "- fade-in: 3 ms raised-sine, except impact-class sounds (lead < 0.2 ms below), which use 0.5 ms so the",
          "  1-3 ms transient survives. The first and last sample of every file are exactly 0.", "",
          "| id | group | ms | peak | RMS | LK | LA | L | trim | ZCR /s | cen P Hz | cen M Hz | lead ms | trail ms |",
          "|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|"]
    for i in ids:
        a, inf = stats[i], infos.get(i)
        tr = ("%.1f%s" % (inf["trim"], "*" if inf["limited"] else "")) if inf else "-"
        L.append("| %s | %s | %.0f | %.1f | %.1f | %.1f | %.1f | %.1f | %s | %.0f | %.0f | %.0f | %.2f | %.2f |" %
                 (i, REG[i]["group"], a["ms"], a["peak"], a["rms"], a["lk"], a["la"], 0.5 * (a["lk"] + a["la"]), tr,
                  a["zcr"], a["centroid_p"], a["centroid"], a["lead_ms"], a["trail_ms"]))
    if bgm:
        L += ["", "## bgm_loop.wav (optional music bed)", "",
              "%d Hz mono 16-bit, loop of %d frames = %.3f s (16 bars @ 96 BPM, bar = %d frames) + 1 guard frame (copy of" %
              (bgm["sr"], bgm["frames"], bgm["seconds"], bgm["frames"] // 16),
              "frame 0) = %d frames in the file, %d bytes, peak %.1f dBFS, RMS %.1f dBFS. RIFF `smpl` chunk: loop %d..%d." %
              (bgm["file_frames"], bgm["bytes"], bgm["peak"], bgm["rms"], bgm["smpl"][0], bgm["smpl"][1]),
              "Loop seam (frame N-1 -> frame 0) against the whole loop: first difference %.5f (median %.5f, 99th pct %.5f);" %
              (bgm["seam_d1"], bgm["d1_median"], bgm["d1_p99"]),
              "second difference %.5f (median %.5f, 99th pct %.5f); HF energy (> sr/4) of the frame straddling the seam %.1f dB" %
              (bgm["seam_d2"], bgm["d2_median"], bgm["d2_p99"], bgm["seam_hf"]),
              "(median frame %.1f dB, 99th pct %.1f dB). First sample %.5f, last loop sample %.5f." %
              (bgm["hf_median"], bgm["hf_p99"], bgm["first"], bgm["last"])]
        if "offset" in bgm:
            L += ["The file starts on a zero crossing %d frames (%.2f ms) before the first downbeat: bar k (0-based) starts at" %
                  (bgm["offset"], 1000.0 * bgm["offset"] / bgm["sr"]),
                  "`(%d + k * %d) / %d` s." % (bgm["offset"], bgm["frames"] // 16, bgm["sr"])]
    L += ["", "## Godot 4.7.2 notes (executed in a scratch project, not in the game project)", ""]
    if sha and not sha.startswith(GODOT_PROBE_SHA):
        L += ["(These were measured on an earlier render, sha256 prefix `%s`; the files have changed since.)" % GODOT_PROBE_SHA, ""]
    L += [GODOT_NOTES]
    L += ["", "## GDScript id list", "", "```gdscript", gd_array(ids), "```", ""]
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(L))


# =============================================================================== cli
def main(argv):
    rest = argv[1:]
    only = manifest = None
    pos = []
    i = 0
    while i < len(rest):
        if rest[i] == "--only":
            only = rest[i + 1].split(",")
            i += 1
        elif rest[i] == "--manifest":
            manifest = rest[i + 1]
            i += 1
        elif not rest[i].startswith("--"):
            pos.append(rest[i])
        i += 1
    if len(pos) != 1:
        print(__doc__)
        return 2
    out_dir = pos[0]
    no_bgm, check_only = "--no-bgm" in rest, "--check" in rest
    unknown = [i for i in (only or []) if i not in REG]
    if unknown:
        print("unknown ids:", ", ".join(unknown))
        return 2
    os.makedirs(out_dir, exist_ok=True)
    ids = [i for i in REG if (only is None or i in only)]
    infos = {}
    if not check_only:
        for i in ids:
            x16, infos[i] = render(i)
            write_wav(os.path.join(out_dir, i + ".wav"), x16, SFX_SR)
        if not no_bgm and only is None:
            x16, bgm_offset = make_bgm()
            # Godot 4.7.2 (measured): a forward loop plays loop_end inclusive, then resumes at
            # loop_begin + 1. So the file carries one guard frame (copy of frame 0) and loop_end = N.
            write_wav(os.path.join(out_dir, "bgm_loop.wav"), np.concatenate([x16, x16[:1]]), BGM_SR,
                      loop=(0, len(x16)))
    stats, fails, sha = {}, 0, hashlib.sha256()
    if only is None:                                                   # the set on disk and the recipes must agree
        have = {f[:-4] for f in os.listdir(out_dir) if f.endswith(".wav")} - {"bgm_loop"}
        for what, names in (("no recipe for the job sound", [i for i in JOB_IDS if i not in REG]),
                            ("missing file", [i for i in ids if i not in have]), ("file without a recipe", sorted(have - set(REG)))):
            if names:
                fails += len(names)
                print("FAIL %s: %s" % (what, ", ".join(names)))
        ids = [i for i in ids if i in have]
    print("%-15s %5s %6s %6s %6s %6s %6s %7s %6s %6s %6s %5s %5s  %s" %
          ("id", "ms", "peak", "rms", "LK", "LA", "L", "trim", "zcr/s", "cen_p", "cen_m", "lead", "trail", "checks"))
    for i in ids:
        p = os.path.join(out_dir, i + ".wav")
        a = stats[i] = analyze(p)
        with open(p, "rb") as f:
            sha.update(f.read())
        bad = check_sfx(a) + (check_job(i, a) if i in JOB_IDS else [])
        fails += bool(bad)
        inf = infos.get(i)
        print("%-15s %5.0f %6.1f %6.1f %6.1f %6.1f %6.1f %7s %6.0f %6.0f %6.0f %5.2f %5.2f  %s" %
              (i, a["ms"], a["peak"], a["rms"], a["lk"], a["la"], 0.5 * (a["lk"] + a["la"]),
               ("%.1f%s" % (inf["trim"], "*" if inf["limited"] else "")) if inf else "-",
               a["zcr"], a["centroid_p"], a["centroid"], a["lead_ms"], a["trail_ms"],
               "ok" if not bad else "FAIL " + ",".join(bad)))
    total = sum(a["bytes"] for a in stats.values())
    print("%d sfx, %d bytes (%.2f MB), %.1f s, sha256 %s" %
          (len(ids), total, total / 1e6, sum(a["ms"] for a in stats.values()) / 1000.0, sha.hexdigest()[:16]))
    print("L = (LK + LA) / 2 is the trim metric; trim: dB below the %.1f dBFS ceiling; * = target not reachable" % CEIL_DB)
    bgm = None
    bgm_path = os.path.join(out_dir, "bgm_loop.wav")
    if only is None and not no_bgm and os.path.exists(bgm_path):
        bgm = loop_check(bgm_path)
        if not check_only:
            bgm["offset"] = bgm_offset
        ok = loop_ok(bgm)
        fails += not ok
        print("bgm_loop: %d Hz, loop %d frames (%.3f s) + guard = %d frames in file, smpl %s, %d bytes, peak %.2f, rms %.2f" %
              (bgm["sr"], bgm["frames"], bgm["seconds"], bgm["file_frames"], bgm["smpl"], bgm["bytes"], bgm["peak"], bgm["rms"]))
        print("  x[0] %.5f, x[N-1] %.5f | seam d1 %.5f (median %.5f, p99 %.5f) | seam d2 %.5f (median %.5f, p99 %.5f) | "
              "seam HF %.1f dB (median %.1f, p99 %.1f) | downbeat offset %s frames  %s" %
              (bgm["first"], bgm["last"], bgm["seam_d1"], bgm["d1_median"], bgm["d1_p99"], bgm["seam_d2"], bgm["d2_median"],
               bgm["d2_p99"], bgm["seam_hf"], bgm["hf_median"], bgm["hf_p99"], bgm.get("offset", "?"), "ok" if ok else "FAIL"))
    if manifest and only is not None:
        print("manifest skipped: it documents the full set, --only renders a subset")
    elif manifest:
        write_manifest(manifest, stats, infos, bgm, sha.hexdigest())
        print("manifest ->", manifest)
    print("VERIFY:", "FAILED (%d)" % fails if fails else "all checks passed")
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
