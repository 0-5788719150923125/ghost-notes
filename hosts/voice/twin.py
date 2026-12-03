#!/usr/bin/env python3
"""A take made twice, once for each ear (the Voice card's Double, a request's `double`): the second reading is the first
read again on the first's own plan, its style nudged a hair, so the two differ in pitch and color and never in time.

    nudge(amount)                    -> the style offset [256] the second reading is read in
    feeds_key(session, feeds)        -> what a graph call is, its style aside: the key a reading's plan is kept under
    lay(a, b, rows_a, rows_b, sr)    -> `b` on `a`'s clock (each word where `a` has it), None where they drifted apart
    held(a, b)                       -> `b` with its phase kept within PHASE_MOST of `a`'s, each frequency, its level its own
    ears(a, b)                       -> (left, right): each take SHARE in its own ear and the rest in the other

THE PLAN IS THE FIRST READING'S: the Kokoro backend keeps every call's plan by `feeds_key` (`KokoroBackend._ran`), and
the second reading's calls are told those frames outright (`dur_scale` 0, `rest_floor` the frames), its planner calls
answered with what the first was answered. So a nudge moves pitch, energy and the decoder's color; its durations, which
round to whole 25 ms frames, never move. What is measured off the audio after the graph (a rest's cut, a pause topped
up) may still land a few samples apart, and `lay` puts each word of the second where the first has it.

THE NUDGE is a draw over the ways Kokoro's readers differ from one another (kokoro_axes.json `spread`, as blend.py's noise is)
plus a step along Breath and along Push, each signed by the draw: Double 1 is NUDGE_MOST of a reader's distance from the readers'
mean and LANE_MOST sigmas on each lane, the dial taken squared. The seed is fixed, so the second ear is the same voice through a
whole reading and every reading.

THE PHASE IS HELD TO THE FIRST'S: the decoder makes its own phase, and a nudge can turn a stretch of the second reading upside
down against the first (correlation -0.8 over a syllable) - mixed 70/30, that is one quiet voice out of phase with itself, heard
as the two swapping sides. `held` keeps each frequency of the second within PHASE_MOST of the first, so the two can differ in
level and color and only a little in phase, and never cancel.

MONO IS THE MEAN: left plus right is both takes equally, so a phone's speaker hears the two averaged.
"""

from __future__ import annotations

import hashlib

# each take's share of its own ear: the far ear keeps the rest (VoiceFX's lean never goes past 70/30 either)
SHARE = 0.7
# Double at 1 (its square below): this share of a reader's distance from the readers' mean (blend.py NOISE_MOST is 0.6 at
# noise 1). The decoder's waveform answers a hair: on a George, Fable and Nicole blend the readings' correlation is 0.99 at a
# quarter and about 0.4 at 1 as made, and with the phase held (`held`) 0.996 at a quarter, 0.98 at a half and 0.9 at 1.
NUDGE_MOST = 0.0024
# ...and this many sigmas along each of Breath and Push
LANE_MOST = 0.0048
SEED = 2
# radians: the most the second reading's phase strays from the first's at any frequency (the middle never dips past 0.7 dB)
PHASE_MOST = 0.785
# samples: the window and hop `held` compares the two readings in
HELD_WINDOW = 1024
HELD_HOP = 256
# s: past this far apart anywhere, the two readings did not keep one plan and the take stays single
DRIFT_MOST = 0.04


def nudge(amount: float, seed: int = SEED, table: dict | None = None):
    """The style offset [256] the second reading is read in at Double `amount` (0 to 1, taken squared: the waveform
    answers the bottom of the dial most) - zeros where the axes are missing."""
    import numpy as np

    import blend

    table = blend.axes() if table is None else table
    out = np.zeros(256, dtype=np.float64)
    if amount <= 0.0 or not table:
        return out
    amount = amount * amount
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
    """One graph call as a key: the session and every feed but the style."""
    import numpy as np

    h = hashlib.blake2b(digest_size=20)
    h.update(str(id(session)).encode())
    for name in sorted(feeds):
        if name == "style":
            continue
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


def ears(a, b):
    """(left, right): `a` SHARE of the left and `b` of the right, each the rest of the other."""
    return SHARE * a + (1.0 - SHARE) * b, (1.0 - SHARE) * a + SHARE * b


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
