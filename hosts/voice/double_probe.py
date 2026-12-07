#!/usr/bin/env python3
"""What the Voice card's Double makes of a line (twin.py): the line read at each amount, the two ears pulled back apart and
compared - how alike the two waveforms are (their correlation: 1 the same take, 0 two performances), how far apart their
spectra are (dB) and their pitch (cents, over the frames both voice).

    ~/.local/share/godot/app_userdata/ghost/voice_venv/bin/python hosts/voice/double_probe.py \
        [--out dist/double] [--line "That is how Sparta told it, anyway."] [--amounts 0.1,0.25,0.5,1] [--blend "<line>"]

Written: `<out>/<amount>.wav`, each the stereo take as a reading hears it.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

LINE = "That is how Sparta told it, anyway."
BLEND = ("mix american: bm_george 29, bm_fable 47/46/47/47/47, af_nicole 24/25/25/25/24; "
         "breath 0.37/0.11/0.25/0.04/0.4; noise wander 0.2 44")


def spectra_apart(a, b, n: int = 1024, hop: int = 256) -> float:
    """The mean log-spectral distance (dB) between two takes over the frames the first is heard in."""
    import numpy as np

    win = np.hanning(n)
    fa = np.array([np.abs(np.fft.rfft(a[i:i + n] * win)) for i in range(0, a.size - n, hop)])
    fb = np.array([np.abs(np.fft.rfft(b[i:i + n] * win)) for i in range(0, b.size - n, hop)])
    heard = fa.sum(1) > 0.05 * fa.sum(1).max()
    d = 20 * np.log10(fa[heard] + 1e-6) - 20 * np.log10(fb[heard] + 1e-6)
    return float(np.sqrt(np.mean(d * d, axis=1)).mean())


def main() -> int:
    import numpy as np

    import twin
    from backends.kokoro import KokoroBackend
    from inflection_probe import pitch_track, tokens_of

    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="dist/double")
    ap.add_argument("--line", default=LINE)
    ap.add_argument("--amounts", default="0.1,0.25,0.5,1")
    ap.add_argument("--blend", default=BLEND)
    ap.add_argument("--pace", type=float, default=1.1)
    args = ap.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    (out / ".gdignore").touch()  # inside the project: the editor would import every take
    k = KokoroBackend()
    base = {"tokens": tokens_of(args.line), "blend": args.blend, "plan_span": [0.0, 1.0], "inflect": True,
            "length_scale": 1.0 / args.pace, "pause_scale": 3.0}
    for amount in [float(x) for x in args.amounts.split(",")]:
        path = out / f"{amount:g}.wav"
        got = k.synthesize(args.line, "kokoro", str(path), {**base, "double": amount})
        import wave

        with wave.open(str(path), "rb") as w:
            ch, sr = w.getnchannels(), w.getframerate()
            pcm = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768.0
        if ch != 2:
            print(f"{amount:4g}: single (the ears drifted apart)")
            continue
        left, right = pcm[0::2], pcm[1::2]
        s = twin.share(amount)
        a = (s * left - (1 - s) * right) / (2 * s - 1)
        b = (s * right - (1 - s) * left) / (2 * s - 1)
        fa, fb = np.asarray(pitch_track(a, sr)), np.asarray(pitch_track(b, sr))
        both = (fa > 0) & (fb > 0)
        cents = np.abs(1200 * np.log2(fa[both] / fb[both])) if both.any() else np.zeros(1)
        corr = float(np.dot(a, b) / (np.sqrt(np.dot(a, a) * np.dot(b, b)) + 1e-12))
        print(f"{amount:6g}: {a.size / sr:4.2f}s  alike {corr:5.3f}  spectra apart {spectra_apart(a, b):4.2f} dB"
              f"  pitch apart median {np.median(cents):5.1f} cents (90th {np.percentile(cents, 90):5.1f})")
    print(f"written to {out.resolve()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
