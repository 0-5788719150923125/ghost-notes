"""Vocal fry (creaky voice): the glottis lets go a few dozen times a second, unevenly, and each pulse has died away in the mouth
before the next, so a listener hears them one by one. `fried` makes it from any take where a script asks for it (a delivery's
`fry`, 0 to 1), so any voice has it, however it was read. Pure numpy.

Each pulse is the voice's own: a glottal pulse found in the take (`_pulse_at`) is taken back through the mouth it came out of
(linear prediction), cut to one period, and let ring through that mouth again at its new time. The formants, so the words and the
speaker, stay; only how often the voice is struck changes.

HOW DEEP: at FRY_HALF the voice is struck half as often as it was, all of it in fry; under that it is blended with the voice as it
was; from there to 1 it slows to FRY_HZ, whatever its pitch. The spacing is uneven by FRY_JITTER and the strength by
FRY_SHIMMER, the same in every take of the same words. What is not voiced (an s, a t, a whisper) is left as it is.
"""

from __future__ import annotations

# Pulses a second at 1: creak is reported from about 10 to 90, and under 70 each pulse is heard alone.
FRY_HZ = 42.0
# The share of `fry` at which all the voice is in it, struck every other time.
FRY_HALF = 0.4
# How far a gap between two pulses strays from its length, and a pulse from its strength (a share, either way at most).
FRY_JITTER = 0.35
FRY_SHIMMER = 0.3
# dB a pulse is raised: struck a fifth as often, a voice is 7 dB quieter.
FRY_LIFT = 3.0
# The most a pulse stands over the voice beside it, whatever the mouth makes of it: one ringing up alone is heard as a pop.
FRY_OVER = 1.25
# Hz the mouth's resonances are widened by, so a pulse has died before the next.
FRY_DAMP = 30.0
# A frame's autocorrelation peak where it counts as not voiced, and as wholly voiced.
FRY_VOICED = (0.3, 0.55)
FRAME = 0.032
HOP = 0.005
LOW_HZ = 60.0
HIGH_HZ = 450.0
RING = 0.06  # s a pulse is let ring
_SEED = 0xF7


def _periods(a, sr: int):
    """Every HOP: (how voiced, 0 to 1; the period in samples), held across what is not voiced."""
    import numpy as np

    win, hop = int(FRAME * sr), int(HOP * sr)
    pad = np.pad(a, (win // 2, win // 2 + hop))
    n = a.size // hop + 1
    f = pad[np.arange(win)[None, :] + hop * np.arange(n)[:, None]]
    f = (f - f.mean(axis=1, keepdims=True)) * np.hanning(win)
    size = 1 << (2 * win - 1).bit_length()
    r = np.fft.irfft(np.abs(np.fft.rfft(f, size, axis=1)) ** 2, size, axis=1)
    w = np.fft.irfft(np.abs(np.fft.rfft(np.hanning(win), size)) ** 2, size)
    lo, hi = int(sr / HIGH_HZ), min(int(sr / LOW_HZ), int(win * 0.7))
    r = r[:, :hi + 1] / np.maximum(r[:, :1], 1e-12) / np.maximum(w[:hi + 1] / w[0], 1e-3)
    seg = r[:, lo:hi + 1]
    best = seg.max(axis=1)
    # the first lag nearly as good as the best: an octave down is as periodic
    lag = lo + np.argmax(seg >= 0.88 * best[:, None], axis=1)
    for i in range(n):
        k = int(lag[i])
        while k < hi and r[i, k + 1] > r[i, k]:
            k += 1
        lag[i] = k
    a0, b0 = FRY_VOICED
    loud = np.sqrt(np.mean(f * f, axis=1))
    voiced = np.clip((best - a0) / (b0 - a0), 0.0, 1.0) * (loud > 1e-3 * max(float(loud.max()), 1e-9))
    on = np.nonzero(voiced > 0.0)[0]
    if on.size == 0:
        return voiced, lag.astype(np.float64)
    return voiced, np.interp(np.arange(n), on, lag[on].astype(np.float64))


def _mouth(x, order: int):
    """The prediction filter of one windowed stretch (Levinson)."""
    import numpy as np

    size = 1 << (2 * x.size - 1).bit_length()
    r = np.fft.irfft(np.abs(np.fft.rfft(x, size)) ** 2, size)[:order + 1]
    r[0] = r[0] * 1.0001 + 1e-9
    a = np.zeros(order + 1)
    a[0] = 1.0
    err = r[0]
    for i in range(1, order + 1):
        k = -(r[i] + float(np.dot(a[1:i], r[i - 1:0:-1]))) / err
        a[1:i] = a[1:i] + k * a[i - 1:0:-1]
        a[i] = k
        err = max(err * (1.0 - k * k), 1e-12)
    return a


def _pulse_at(a, at: int, period: float, sr: int, nfft: int):
    """The voice's pulse nearest sample `at`, let ring alone: (its samples, where in them it strikes), None at the take's
    edges."""
    import numpy as np

    half = int(FRAME * sr) // 2
    lo, hi = at - half, at + half
    if lo < 0 or hi > a.size:
        return None
    order = min(36, 2 + sr // 1000)
    x = a[lo:hi]
    coef = _mouth(x * np.hanning(x.size), order)
    e = np.convolve(x, coef)[:x.size]
    near = max(2, int(period * 0.6))
    mid = slice(half - near, half + near)
    strike = half - near + int(np.argmax(np.abs(e[mid])))
    back, on = max(2, int(0.3 * period)), max(4, int(0.6 * period))
    p0, p1 = max(order, strike - back), min(e.size, strike + on)
    cut = e[p0:p1].copy()
    cut[:strike - p0] *= np.sin(np.linspace(0.0, np.pi / 2, strike - p0)) ** 2
    tail = min(on // 2, cut.size)
    cut[-tail:] *= np.cos(np.linspace(0.0, np.pi / 2, tail)) ** 2
    damped = coef * np.exp(-np.pi * FRY_DAMP / sr * np.arange(order + 1))
    rung = np.fft.irfft(np.fft.rfft(cut, nfft) / np.fft.rfft(damped, nfft), nfft)
    n = int(RING * sr)
    rung = rung[:n] * np.concatenate((np.ones(n // 2), np.cos(np.linspace(0.0, np.pi / 2, n - n // 2)) ** 2))
    return rung, strike - p0


def fried(a, sr: int, depth):
    """Take `a` in fry by `depth` (a sample at a time, 0 to 1; None or all 0: `a` itself)."""
    import numpy as np

    if depth is None or a.size < int(FRAME * sr) * 2:
        return a
    depth = np.clip(np.asarray(depth, dtype=np.float64)[:a.size], 0.0, 1.0)
    on = np.nonzero(depth > 1e-3)[0]
    if on.size == 0:
        return a
    x = a.astype(np.float64)
    voiced, period = _periods(x, sr)
    hop = int(HOP * sr)
    at = np.arange(a.size) / float(hop)
    v = np.interp(at, np.arange(voiced.size), voiced)
    per = np.interp(at, np.arange(period.size), period)
    nfft = 1 << int(RING * sr * 2).bit_length()
    wet = np.zeros(a.size + nfft)
    rng = np.random.default_rng(_SEED)
    lift = 10.0 ** (FRY_LIFT / 20.0)
    t, end = float(on[0]), int(on[-1])
    while t <= end:
        i = int(t)
        d, p = float(depth[i]), float(per[i])
        stray, strong = rng.uniform(-1.0, 1.0, 2)
        if d <= 1e-3:
            t += p
            continue
        deep = min(max((d - FRY_HALF) / (1.0 - FRY_HALF), 0.0), 1.0)
        gap = max(2.0 * p, 1.0) ** (1.0 - deep) * max(sr / FRY_HZ, 2.0 * p) ** deep
        if v[i] > 0.0:
            got = _pulse_at(x, i, p, sr, nfft)
            if got is not None:
                rung, strike = got
                s = i - strike
                q = max(0, -s)
                n = min(rung.size, wet.size - s)
                near = int(max(p, 0.008 * sr))
                most = FRY_OVER * float(np.abs(x[max(0, i - near):i + near]).max())
                held = min(lift, most / max(float(np.abs(rung).max()), 1e-9))
                wet[s + q:s + n] += rung[q:n] * v[i] * held * (1.0 + FRY_SHIMMER * strong)
        t += gap * (1.0 + FRY_JITTER * min(1.0, 0.4 + 0.6 * deep) * stray)
    mix = np.clip(depth / FRY_HALF, 0.0, 1.0)
    # the wet is struck only where it is voiced: the voice gives way to it there alone
    out = x * np.sqrt(1.0 - mix * v) + wet[:a.size] * np.sqrt(mix)
    return np.clip(out, -1.0, 1.0).astype(np.float32)
