#!/usr/bin/env python3
"""A take made twice, once for each ear (the Voice card's Double, a request's `double`): the second reading is the first
read again on the first's own plan, its style nudged, then let wander a few milliseconds behind it, as a second
performance would.

    curve(amount)                    -> the dial as everything below takes it: exponential, a hair at the bottom
    nudge(amount)                    -> the style offset [256] the second reading is read in
    feeds_key(session, feeds)        -> what a graph call is, every feed of it: the key a reading's plan is kept under
    lay(a, b, rows_a, rows_b, sr)    -> `b` on `a`'s clock (each word where `a` has it), None where they drifted apart
    held(a, b)                       -> `b` with its phase kept within PHASE_MOST of `a`'s, each frequency, its level its own
    kept_to(a, b, amount, sr)        -> `b` no further from `a`, moment by moment, than the dial allows (WIDTH_MOST)
    wander(b, amount, sr)            -> `b` read a slowly moving few milliseconds late (DELAY_MOST, DELAY_SWAY)
    ears(a, b, amount)               -> (left, right): each take `share(amount)` in its own ear and the rest in the other

THE DIAL RUNS FROM ONE VOICE TO TWO: 0 is one take, a little is that voice made wider, 1 is two performances of one reader
(double-tracked). Every measure below is taken through `curve`, so the bottom of the dial is fine and the top is wide.

THE PLAN IS THE FIRST READING'S: the Kokoro backend keeps every call's plan by `feeds_key` (`KokoroBackend._ran`), and
the second reading's calls are told those frames outright (`dur_scale` 0, `rest_floor` the frames), its planner calls
answered with what the first was answered. So a nudge moves pitch, energy and the decoder's color; its durations, which
round to whole 25 ms frames, never move. What is measured off the audio after the graph (a rest's cut, a pause topped
up) may still land a few samples apart, and `lay` puts each word of the second where the first has it.

THE NUDGE is a draw over the ways Kokoro's readers differ from one another (kokoro_axes.json `spread`, as blend.py's noise is)
plus a step along Breath and along Push, each signed by the draw: Double 1 is NUDGE_MOST of a reader's distance from the readers'
mean and LANE_MOST sigmas on each lane. The seed is fixed, so the second ear is the same voice through a
whole reading and every reading.

THE PHASE IS HELD TO THE FIRST'S: the decoder makes its own phase, and a nudge can turn a stretch of the second reading upside
down against the first (correlation -0.8 over a syllable) - mixed 70/30, that is one quiet voice out of phase with itself, heard
as the two swapping sides. `held` keeps each frequency of the second within PHASE_MOST of the first, so the two can differ in
level and color and only a little in phase, and never cancel.

THE DIAL IS THE WIDTH: how far the decoder carries one nudge depends on the line (the same 0.05 leaves one sentence 0.997
alike and another 0.8), so `kept_to` holds the second reading's difference from the first, frame by frame, to WIDTH_MOST
of the first times the curved dial: Double 0.1 is nearly one voice on every line, and no stretch of any line flares wider.

THE PITCH AND TIME ARE THE WANDER'S: the plan is shared, so the two readings' pitch is one. `wander` reads the second a
moving DELAY_MOST late, swaying by DELAY_SWAY over seconds - its pitch bends as the delay moves, a few cents either way, and
its words land a few milliseconds off the first's, never far enough to be heard as an echo. The first keeps the line's clock.

MONO IS THE MEAN: left plus right is both takes equally, so a phone's speaker hears the two averaged.
"""

from __future__ import annotations

import hashlib

# how sharply the dial bends: `curve` is (e^(CURVE x) - 1) / (e^CURVE - 1), so 0.1 is 2% of the top and 0.5 is 18%
CURVE = 3.0
# each take's share of its own ear at the bottom of the dial and at its top: the far ear keeps the rest
SHARE = 0.7
SHARE_MOST = 0.85
# Double at 1: this share of a reader's distance from the readers' mean (blend.py NOISE_MOST is 0.6 at noise 1)
NUDGE_MOST = 0.006
# ...and this many sigmas along each of Breath and Push
LANE_MOST = 0.012
SEED = 2
# radians: the most the second reading's phase strays from the first's at any frequency (the middle never dips past 0.7 dB)
PHASE_MOST = 0.785
# the most the second reading differs from the first in color, as a share of the first's level, at Double 1
WIDTH_MOST = 0.9
# s: the frames `kept_to` measures the difference over, and how far its gain is eased either way
WIDTH_FRAME = 0.02
WIDTH_EASE = 0.06
# samples: the window and hop `held` compares the two readings in
HELD_WINDOW = 1024
HELD_HOP = 256
# s: how late the second reading is at Double 1, on the mean, and how far either way it sways from that
DELAY_MOST = 0.012
DELAY_SWAY = 0.006
# s: the periods of the slow sways the delay is made of
SWAY_PERIODS = (2.3, 3.7, 6.1)
# s: past this far apart anywhere, the two readings did not keep one plan and the take stays single
DRIFT_MOST = 0.04


# what the second ear is made by: a take kept under one make is made again under another
MAKE = 2


def curve(amount: float) -> float:
    """The dial (0 to 1) as every measure takes it: 0 at 0, 1 at 1, exponential between."""
    import math

    x = min(1.0, max(0.0, float(amount)))
    return math.expm1(CURVE * x) / math.expm1(CURVE)


def share(amount: float) -> float:
    """Each take's share of its own ear at Double `amount`: SHARE at the bottom, SHARE_MOST at the top."""
    return SHARE + (SHARE_MOST - SHARE) * curve(amount)


def nudge(amount: float, seed: int = SEED, table: dict | None = None):
    """The style offset [256] the second reading is read in at Double `amount` (0 to 1, through `curve`) - zeros where
    the axes are missing."""
    import numpy as np

    import blend

    table = blend.axes() if table is None else table
    out = np.zeros(256, dtype=np.float64)
    if amount <= 0.0 or not table:
        return out
    amount = curve(amount)
    rng = np.random.default_rng([seed, 0x7717])
    if "spread" in table:
        basis = np.asarray(table["spread"]["axes"], dtype=np.float64)
        sd = np.asarray(table["spread"]["sd"], dtype=np.float64)
        out += amount * NUDGE_MOST * (rng.standard_normal(len(sd)) * sd) @ basis
    for lane in ("breath", "push"):
        if lane in table:
            sign = 1.0 if rng.random() < 0.5 else -1.0
            out += sign * amount * LANE_MOST * float(table[lane]["sigma"]) * np.asarray(table[lane]["axis"], dtype=np.float64)
    return out


def feeds_key(session, feeds: dict) -> str:
    """One graph call as a key: the session and every feed, the style too - a call planned in two styles (a lane's bare
    plan beside its own) is two plans. The second ear is keyed by the feeds it is handed, before its nudge (`_ran`)."""
    import numpy as np

    h = hashlib.blake2b(digest_size=20)
    h.update(str(id(session)).encode())
    for name in sorted(feeds):
        arr = np.ascontiguousarray(feeds[name])
        h.update(name.encode())
        h.update(str(arr.dtype).encode())
        h.update(str(arr.shape).encode())
        h.update(arr.tobytes())
    return h.hexdigest()


def nudged(feeds: dict, offset) -> dict:
    """`feeds` with `offset` added to every row of its style ([1, 256] or a row a token)."""
    import numpy as np

    out = dict(feeds)
    style = np.asarray(feeds["style"], dtype=np.float32)
    rows = style.reshape(-1, 256) + np.asarray(offset, dtype=np.float32).reshape(1, 256)
    out["style"] = rows.reshape(style.shape).astype(np.float32)
    return out


def lay(a, b, rows_a: list, rows_b: list, sr: int):
    """`b` on `a`'s clock, as long as `a`: each word's start and end where `a` has them (the host's token rows, `index`
    `t0` `t1` in seconds), the way between them eased - None where a word of one is missing from the other or any is
    DRIFT_MOST apart. Where none moved, `b` is only cut or padded to `a`'s length."""
    import numpy as np

    of_b = {int(r["index"]): r for r in rows_b}
    pairs = []
    for r in rows_a:
        other = of_b.get(int(r["index"]))
        if other is None:
            return None
        for key in ("t0", "t1"):
            pairs.append((float(r[key]), float(other[key])))
    n = a.size
    out = np.zeros(n, dtype=np.float32)
    if not pairs:
        m = min(n, b.size)
        out[:m] = b[:m]
        return out
    pairs.sort()
    at_a = np.array([p[0] for p in pairs]) * sr
    at_b = np.array([p[1] for p in pairs]) * sr
    moved = at_b - at_a
    if np.max(np.abs(moved)) > DRIFT_MOST * sr:
        return None
    if np.all(np.abs(moved) < 0.5):
        m = min(n, b.size)
        out[:m] = b[:m]
        return out
    # each sample of `a`'s clock read from `b` that far on, the offset eased between the words' edges
    t = np.arange(n, dtype=np.float64)
    shift = np.interp(t, at_a, moved)
    out[:] = np.interp(t + shift, np.arange(b.size, dtype=np.float64), b, left=0.0, right=0.0)
    return out


def _frames(x, n: int, hop: int):
    """The short-time spectrum of `x`, Hann-windowed, padded a window either side."""
    import numpy as np

    pad = np.pad(np.asarray(x, dtype=np.float64), (n, n + hop))
    count = (pad.size - n) // hop
    idx = np.arange(n)[None, :] + hop * np.arange(count)[:, None]
    return np.fft.rfft(pad[idx] * np.hanning(n + 1)[:n], axis=1)


def _unframe(spec, size: int, n: int, hop: int):
    """`_frames` undone: the overlapped windows added back and evened out, cut to `size`."""
    import numpy as np

    win = np.hanning(n + 1)[:n]
    parts = np.fft.irfft(spec, n, axis=1) * win
    out = np.zeros((spec.shape[0] - 1) * hop + n)
    norm = np.zeros_like(out)
    for k in range(spec.shape[0]):
        out[k * hop : k * hop + n] += parts[k]
        norm[k * hop : k * hop + n] += win * win
    return (out / np.maximum(norm, 1e-8))[n : n + size]


def held(a, b, most: float = PHASE_MOST, n: int = HELD_WINDOW, hop: int = HELD_HOP):
    """`b` (as long as `a`) with each frequency's phase kept within `most` of `a`'s, frame by frame, its level its own: a
    small difference kept nearly whole, one upside down turned back onto `a`'s."""
    import numpy as np

    fa, fb = _frames(a, n, hop), _frames(b, n, hop)
    # folded, not clipped: a frequency upside down against the first (pi apart, where a clip would jump between its two
    # bounds frame to frame) comes back on the first's own phase, and the largest stray is at a quarter turn
    apart = most * np.sin(np.angle(fb * np.conj(fa)))
    return _unframe(np.abs(fb) * np.exp(1j * (np.angle(fa) + apart)), a.size, n, hop).astype(np.float32)


def kept_to(a, b, amount: float, sr: int):
    """`b` (as long as `a`) moved toward `a` wherever it differs by more than WIDTH_MOST x `curve(amount)` of `a`'s level,
    frame by frame (WIDTH_FRAME), the gain eased over WIDTH_EASE so it never steps; where it is within that, `b` as it was."""
    import numpy as np

    a = np.asarray(a, dtype=np.float64)
    diff = np.asarray(b, dtype=np.float64) - a
    n = max(1, int(round(WIDTH_FRAME * sr)))
    frames = int(np.ceil(a.size / n))
    pad = frames * n - a.size
    level_a = np.sqrt(np.mean(np.pad(a, (0, pad)).reshape(frames, n) ** 2, axis=1))
    level_d = np.sqrt(np.mean(np.pad(diff, (0, pad)).reshape(frames, n) ** 2, axis=1))
    # a frame of near silence is held to the take's own level, so a quiet stretch is not left free to differ
    floor = 0.05 * float(np.sqrt(np.mean(a * a))) if a.size else 0.0
    allowed = WIDTH_MOST * curve(amount) * np.maximum(level_a, floor)
    gain = np.minimum(1.0, allowed / np.maximum(level_d, 1e-12))
    k = max(1, int(round(WIDTH_EASE / WIDTH_FRAME)))
    if k > 1 and frames > 1:
        # eased by the frames around, the least of them winning, so a flare is held from just before it
        gain = np.array([gain[max(0, i - k) : i + k + 1].min() for i in range(frames)])
        gain = np.convolve(np.pad(gain, (k, k), mode="edge"), np.ones(2 * k + 1) / (2 * k + 1), mode="valid")
    at = (np.arange(frames) + 0.5) * n
    per = np.interp(np.arange(a.size), at, gain)
    return (a + diff * per).astype(np.float32)


def delay_of(amount: float, n: int, sr: int, seed: int = SEED):
    """The seconds `wander` reads each of `n` samples late at Double `amount`: DELAY_MOST x `curve(amount)` on the mean,
    swaying DELAY_SWAY x `curve(amount)` either way over SWAY_PERIODS, each sway's phase drawn from `seed`."""
    import numpy as np

    c = curve(amount)
    t = np.arange(n, dtype=np.float64) / sr
    rng = np.random.default_rng([seed, 0x5A7])
    sway = sum(np.sin(2.0 * np.pi * t / p + rng.uniform(0.0, 2.0 * np.pi)) for p in SWAY_PERIODS) / len(SWAY_PERIODS)
    return c * (DELAY_MOST + DELAY_SWAY * sway)


def wander(b, amount: float, sr: int, seed: int = SEED):
    """`b` read `delay_of` late, sample by sample, as long as it was: its pitch bent as the delay moves, its words a few
    milliseconds behind where they were. `b` as it was at Double 0."""
    import numpy as np

    b = np.asarray(b, dtype=np.float64)
    if curve(amount) <= 0.0 or b.size == 0:
        return b.astype(np.float32)
    at = np.arange(b.size, dtype=np.float64) - delay_of(amount, b.size, sr, seed) * sr
    return np.interp(at, np.arange(b.size, dtype=np.float64), b, left=0.0, right=0.0).astype(np.float32)


def ears(a, b, amount: float = 0.0):
    """(left, right): `a` `share(amount)` of the left and `b` of the right, each the rest of the other."""
    s = share(amount)
    return s * a + (1.0 - s) * b, (1.0 - s) * a + s * b


def write_stereo(path: str, left, right, sample_rate: int) -> None:
    """PCM16 stereo, written whole and renamed over `path`."""
    import wave
    from pathlib import Path

    import numpy as np

    pcm = np.empty(left.size * 2, dtype="<i2")
    pcm[0::2] = (np.clip(left, -1.0, 1.0) * 32767.0).astype("<i2")
    pcm[1::2] = (np.clip(right, -1.0, 1.0) * 32767.0).astype("<i2")
    tmp = path + ".part"
    with wave.open(tmp, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(sample_rate)
        w.writeframes(pcm.tobytes())
    Path(tmp).replace(path)


def read_mono(path: str):
    """A PCM16 mono file as floats."""
    import wave

    import numpy as np

    with wave.open(path, "rb") as w:
        data = w.readframes(w.getnframes())
    return np.frombuffer(data, dtype="<i2").astype(np.float32) / 32768.0
