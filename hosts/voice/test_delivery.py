#!/usr/bin/env python3
"""Tests for a script's delivery in the voice host's pipeline: what each word's `x` and acts do to the
take once the model has made it - its volume and tremor (`_emphasize`), its effort (`_effort`, held short of a muffled voice),
its whisper (`_whisper`), its fry (fry.py), a
word cut off (`_cut_off`), the rest after it (`_pauses_of`), the curve each is laid on (`_word_curve`), a quality drawn on one
syllable of a word (`_said_curve`), and the one file of
acts the app and the host both read (data/delivery/acts.json, `bank_contours`).

Run it directly with the voice venv's python (no pytest):

    ~/.local/share/godot/app_userdata/ghost/voice_venv/bin/python hosts/voice/test_delivery.py

Every check has its control: a take whose words say nothing comes back as it went in.
"""

from __future__ import annotations

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

SR = 22050
FAILS: list = []


def check(cond, what: str) -> None:
    print(("    ok  " if cond else "    FAIL ") + what)
    if not cond:
        FAILS.append(what)


def _take():
    """Three words of a steady tone with silence between: (audio, edges, group) - edges {token: (first, last) seconds}."""
    import numpy as np

    t = np.arange(int(1.6 * SR)) / SR
    tone = 0.3 * np.sin(2.0 * np.pi * 220.0 * t)
    gate = ((t > 0.1) & (t < 0.5)) | ((t > 0.6) & (t < 1.0)) | ((t > 1.1) & (t < 1.5))
    audio = (tone * gate).astype(np.float32)
    edges = {0: (0.1, 0.5), 1: (0.6, 1.0), 2: (1.1, 1.5)}
    group = [{"text": "one"}, {"text": "two"}, {"text": "three"}]
    return audio, edges, group


def _rms(a, t0: float, t1: float) -> float:
    import numpy as np

    seg = a[int(t0 * SR):int(t1 * SR)].astype(np.float64)
    return float(np.sqrt(np.mean(seg * seg)))


def curve() -> None:
    import numpy as np
    from backends.piper import _word_curve

    audio, edges, group = _take()
    check(_word_curve(edges, group, "volume", audio.size, SR) is None, "a take whose words say nothing has no curve (control)")
    group[1]["x"] = {"volume": 6.0}
    c = _word_curve(edges, group, "volume", audio.size, SR)
    check(c is not None and abs(c[int(0.8 * SR)] - 6.0) < 1e-6 and abs(c[int(0.3 * SR)]) < 1e-6
          and abs(c[int(1.3 * SR)]) < 1e-6, "a word's value is held over its own sounds and nowhere else's")
    check(0.0 < c[int(0.55 * SR)] < 6.0, "...and eased straight across the gap before it")
    check(np.allclose(_word_curve(edges, group, "volume", audio.size, SR, 2.0), 2.0 * c), "a scale scales it")


def volume() -> None:
    from backends.piper import EMPHASIS_CEILING, _emphasize

    audio, edges, group = _take()
    same = _emphasize(audio, edges, group, SR)
    check(same is audio, "a take whose words say nothing is left alone (control)")
    group[1]["x"] = {"volume": 6.0}
    group[2]["x"] = {"volume": -6.0}
    out = _emphasize(audio, edges, group, SR)
    check(abs(_rms(out, 0.2, 0.4) - _rms(audio, 0.2, 0.4)) < 1e-4, "a word with no volume keeps its level")
    up = _rms(out, 0.7, 0.9) / _rms(audio, 0.7, 0.9)
    down = _rms(out, 1.2, 1.4) / _rms(audio, 1.2, 1.4)
    check(1.9 < up < 2.1 and 0.48 < down < 0.52, "a word's volume is its dB (%.2f, %.2f)" % (up, down))
    loud, edges2, group2 = _take()
    loud = loud * 3.0
    group2[1]["x"] = {"volume": 8.0}
    check(float(abs(_emphasize(loud, edges2, group2, SR)).max()) <= EMPHASIS_CEILING + 1e-3, "a louder word never clips")


def tremor() -> None:
    import numpy as np
    from backends.piper import _emphasize

    audio, edges, group = _take()
    group[1]["x"] = {"tremor": 1.0}
    out = _emphasize(audio, edges, group, SR)
    hop = int(0.02 * SR)
    env = [_rms(out, 0.62 + k * 0.02, 0.62 + (k + 1) * 0.02) for k in range(17)]
    env0 = [_rms(audio, 0.62 + k * 0.02, 0.62 + (k + 1) * 0.02) for k in range(17)]
    check(np.ptp(20 * np.log10(env)) > 2.0 and np.ptp(20 * np.log10(env0)) < 0.5 and hop > 0,
          "a tremor shakes the word's level (%.2f dB)" % float(np.ptp(20 * np.log10(env))))


def effort() -> None:
    import numpy as np
    from backends.piper import _effort, _word_curve

    audio, edges, group = _take()
    noise = np.random.default_rng(3).standard_normal(audio.size).astype(np.float32) * 0.05
    mixed = (audio + noise * (np.abs(audio) > 0)).astype(np.float32)
    check(_effort(mixed, SR, 0.0, 0.0, None) is mixed, "no effort and no curve leaves the take alone (control)")
    group[1]["x"] = {"effort": 1.0}
    out = _effort(mixed, SR, 0.0, 0.0, _word_curve(edges, group, "effort", mixed.size, SR, 0.45))

    def hi_share(a, t0, t1):
        seg = a[int(t0 * SR):int(t1 * SR)].astype(np.float64)
        spec = np.abs(np.fft.rfft(seg)) ** 2
        f = np.fft.rfftfreq(seg.size, 1.0 / SR)
        return float(spec[f > 2000.0].sum() / spec.sum())

    check(hi_share(out, 0.65, 0.95) > 1.5 * hi_share(mixed, 0.65, 0.95)
          and abs(hi_share(out, 0.15, 0.45) - hi_share(mixed, 0.15, 0.45)) < 0.25 * hi_share(mixed, 0.15, 0.45) + 1e-3,
          "a word's effort tilts it brighter, the others barely")


def held_tilt() -> None:
    """However far the Effort dial is turned, a sentence at the end of its paragraph and section is darker and never
    muffled - and no duller for a hushed approach or a soft word there - while a word told to be muffled is."""
    import numpy as np
    from backends.piper import EFFORT_TILT, TILT_DULL, _discourse_plan, _effort, _word_curve

    rng = np.random.default_rng(5)
    noise = rng.standard_normal(SR).astype(np.float32) * 0.05

    def shelf(out) -> float:
        """The highs against the lows, dB, over what they were."""
        def ratio(a):
            p = np.abs(np.fft.rfft(a.astype(np.float64))) ** 2
            f = np.fft.rfftfreq(a.size, 1.0 / SR)
            return 10.0 * np.log10(p[(f > 2000.0) & (f < 8000.0)].sum() / p[(f > 50.0) & (f < 250.0)].sum())
        return float(ratio(out) - ratio(noise))

    def closing(effort: float, lean: float = 0.0) -> float:
        return _discourse_plan([[{"text": "one", "punct": "."}]],
                               {"effort": effort, "plan_u": 1.0, "plan_v": 1.0, "lean_effort": lean})[0]["tilt"]

    top = closing(2.5)
    check(top < -1.0, "the dial at its top asks for more than any voice does (control: %.2f)" % top)
    far, mid, low = (shelf(_effort(noise, SR, closing(e), 0.0)) for e in (2.5, 1.57, 0.2))
    check(-6.0 < far < -3.0, "...and the sentence is at most a few dB darker (%.1f)" % far)
    check(far - 0.2 <= mid < low < -0.5, "a lower dial darkens it less (%.1f, %.1f, %.1f)" % (far, mid, low))
    small = 0.05
    check(abs(shelf(_effort(noise, SR, -small, 0.0)) - 20.0 * np.log10((1 - small) / (1 + small))) < 0.3,
          "a small tilt is itself")
    hushed = shelf(_effort(noise, SR, closing(1.57, -0.24), 0.0))
    check(abs(hushed - mid) < 0.5, "a hushed approach there is no duller (%.1f against %.1f)" % (hushed, mid))

    def word(effort: float, tilt: float) -> float:
        group = [{"text": "one", "x": {"effort": effort}}]
        return shelf(_effort(noise, SR, tilt, 0.0, _word_curve({0: (0.0, 1.0)}, group, "effort", noise.size, SR,
                                                               EFFORT_TILT)))

    check(word(-0.4, closing(2.5)) > far - 0.5, "a soft word there is no duller than the sentence")
    muffled = word(-0.8, 0.0)
    check(muffled < far - 1.5 and abs(word(-0.8, closing(2.5)) - muffled) < 0.5,
          "a word told to be muffled is, wherever it stands (%.1f)" % muffled)
    check(TILT_DULL < 1.0, "no tilt turns the highs over")


def whisper() -> None:
    import numpy as np
    from backends.piper import _whisper, _word_curve

    audio, edges, group = _take()
    check(_whisper(audio, SR, 0.0, None) is audio, "no whisper leaves the take alone (control)")
    group[2]["x"] = {"whisper": 1.0}
    out = _whisper(audio, SR, 0.0, _word_curve(edges, group, "whisper", audio.size, SR))

    def tonal(a, t0, t1):
        seg = a[int(t0 * SR):int(t1 * SR)].astype(np.float64)
        spec = np.abs(np.fft.rfft(seg)) ** 2
        f = np.fft.rfftfreq(seg.size, 1.0 / SR)
        return float(spec[(f > 200) & (f < 240)].sum() / spec.sum())

    check(tonal(out, 1.2, 1.4) < 0.5 * tonal(audio, 1.2, 1.4) and tonal(out, 0.2, 0.4) > 0.8 * tonal(audio, 0.2, 0.4),
          "a whispered word loses its voicing, the others keep theirs")


def placed() -> None:
    """A curve of a quality lies on its own place of its own word."""
    import numpy as np
    from backends.piper import _said_curve

    audio, edges, group = _take()
    syllables = {1: ([(0.62, 0.7), (0.8, 0.9)], 0)}
    row = {"axis": "fry", "at": "last", "points": [[0.0, 0.0], [0.5, 1.0], [1.0, 1.0]]}
    n = audio.size
    group[1]["curves"] = [{**row, "axis": "pitch"}]
    check(_said_curve(edges, group, "fry", n, SR, syllables) is None, "a pitch curve is no fry (control)")
    group[1]["curves"] = [row]
    c = _said_curve(edges, group, "fry", n, SR, syllables)
    at = lambda t: float(c[int(t * SR)])  # noqa: E731
    check(at(0.3) == 0.0 and at(0.7) == 0.0 and at(0.82) < 0.3 and at(0.95) > 0.95 and at(1.2) == 0.0,
          "fry on a word's last syllable is there, drawn as it is, and nowhere else")
    check(at(1.05) > 0.95, "its last value holds into the rest after the word")
    check(float(np.max(np.abs(np.diff(c)))) < 0.02, "it steps nowhere")
    group[1]["curves"] = [{**row, "at": "stress"}]
    c = _said_curve(edges, group, "fry", n, SR, syllables)
    check(at(0.75) > 0.9 and at(0.9) == 0.0, "on the stressed syllable it ends where the next one starts")
    group[1]["x"] = {"fry": 0.2}
    c = _said_curve(edges, group, "fry", n, SR, syllables)
    check(abs(at(0.95) - 0.2) < 0.01 and at(0.75) > 1.1, "it is added to what the word has over the stretch")


def _vowel(f0: float, secs: float = 0.8):
    """A voice on one vowel: pulses at `f0` through three resonances."""
    import numpy as np

    n = int(secs * SR)
    e = (np.diff(np.floor(np.arange(n + 1) * f0 / SR)) > 0.0).astype(np.float64)
    e = np.convolve(e, np.exp(-np.arange(60) / 12.0))[:n]
    size = 1 << (2 * n).bit_length()
    x, w = np.fft.rfft(e, size), np.exp(-2j * np.pi * np.fft.rfftfreq(size))
    for f, b in ((700, 90), (1200, 110), (2600, 160)):
        r = np.exp(-np.pi * b / SR)
        x = x / (1.0 - 2.0 * r * np.cos(2.0 * np.pi * f / SR) * w + r * r * w * w)
    out = np.fft.irfft(x, size)[:n]
    return (0.4 * out / np.abs(out).max()).astype(np.float32)


def fried() -> None:
    """Fry is the voice struck slower and unevenly, the mouth the same, and it is measured as such."""
    import fry
    import measure
    import numpy as np

    noise = (np.random.default_rng(3).standard_normal(SR) * 0.1).astype(np.float32)
    for f0 in (110.0, 210.0):
        a = _vowel(f0)
        check(fry.fried(a, SR, None) is a and fry.fried(a, SR, np.zeros(a.size)) is a, "no fry leaves the take alone (control)")
        b = fry.fried(a, SR, np.ones(a.size))
        s = np.abs(b[int(0.1 * SR):int(0.7 * SR)])
        env = np.convolve(s, np.hanning(60) / 30.0, "same")
        peaks = [i for i in range(1, env.size - 1) if env[i] > 0.35 * env.max() and env[i] == env[max(0, i - 90):i + 90].max()]
        gaps = np.diff(peaks) / float(SR)
        check(35.0 < 1.0 / gaps.mean() < 50.0 and gaps.std() / gaps.mean() > 0.1,
              "a %.0f Hz voice in fry is struck %.0f times a second, unevenly (%.2f)" % (f0, 1.0 / gaps.mean(),
                  gaps.std() / gaps.mean()))
        check(np.median([env[p:q].min() / env[p] for p, q in zip(peaks, peaks[1:])]) < 0.05, "each pulse dies before the next")

        def tall(x, lo, hi):
            sp = np.convolve(np.abs(np.fft.rfft(x, 1 << 16)) ** 2, np.hanning(700), "same")
            f = np.fft.rfftfreq(1 << 16, 1.0 / SR)
            on = (f > lo) & (f < hi)
            return float(f[on][np.argmax(sp[on])])

        check(abs(tall(b, 450, 950) - 700) < 60 and abs(tall(b, 2200, 3000) - 2600) < 150, "its resonances stay where they were")
        plain, creaked = measure.of_samples(a.astype(np.float64), SR), measure.of_samples(b.astype(np.float64), SR)
        check(plain["fry"] == 0.0 and creaked["fry"] > 0.5,
            "it is measured in fry (%.2f s), the plain voice in none" % creaked["fry"])
        half = np.zeros(a.size)
        half[a.size // 2:] = 1.0
        c = fry.fried(a, SR, half)
        check(np.allclose(c[:a.size // 2 - int(0.02 * SR)], a[:a.size // 2 - int(0.02 * SR)], atol=1e-4),
            "nothing before it is touched")
    check(measure.of_samples(noise.astype(np.float64), SR)["fry"] == 0.0, "noise is not fry (control)")
    hiss = fry.fried(noise, SR, np.ones(noise.size))
    check(np.corrcoef(hiss, noise)[0, 1] > 0.9, "what is not voiced is left as it is")


def cut() -> None:
    from backends.piper import _cut_off

    audio, edges, group = _take()
    said = [{"p": "t", "t0": 0.6, "t1": 0.7, "w": 1}, {"p": "u", "t0": 0.7, "t1": 0.8, "w": 1}, {"p": "z", "t0": 0.8, "t1": 1.0,
        "w": 1}]
    check(_cut_off(audio, said, group, SR) is audio, "a take with no word cut off is left alone (control)")
    group[1]["acts"] = [["cut off", 1.0]]
    out = _cut_off(audio, said, group, SR)
    check(_rms(out, 0.81, 0.99) == 0.0 and _rms(out, 0.71, 0.78) > 0.1 and _rms(out, 0.2, 0.4) > 0.1,
          "a word cut off goes silent from its first vowel's end, and nothing else does")


def pauses() -> None:
    from backends.piper import _pauses_of

    from backends.piper import _rest_seconds

    check(_pauses_of({"text": "a"}) == 1.0 and _pauses_of({"x": {"pauses": 0.5}}) == 0.5,
          "a word's rest is as long as its delivery says, its own where it says none")
    check(abs(_pauses_of({"x": {"pauses": 0.5, "commas": 2.0}}) - 1.0) < 1e-9 and _pauses_of({"x": {"ends": 3.0}}) == 1.0,
          "a comma's rest follows `pauses` times `commas`, never a sentence's own axis (control)")
    check(_rest_seconds({"x": {"commas_s": 0.4}}, "commas") == 0.4 and _rest_seconds({"x": {"commas": 2.0}}, "commas") is None,
          "a comma's rest in seconds is read, and none where the delivery gives none (control)")


def contours() -> None:
    import inflection

    q = inflection.RULES["question"]["fields"]
    marks, _ = inflection.delivered([{"text": "so", "acts": [["rise-fall", 1.0]]}], q)
    check(marks[0].shapes() == [inflection.act_mark("rise-fall", 1.0, q).pitch],
        "an act with no contour of its own draws its own row's (control)")
    own = [["stress<", 0.0], [1.0, 5.0]]
    marks, _ = inflection.delivered([{"text": "so", "acts": [["rise-fall", 2.0, own]]}], q)
    check(marks[0].shapes() == [[("stress<", 0.0), (1.0, 10.0)]],
        "an act's own contour is drawn in place of the row's, times its degree")
    marks, _ = inflection.delivered([{"text": "so", "acts": [["drawn", 4.0, [[0.0, 0.0], [0.5, 2.0]]]]}], q)
    check(marks[0].settles == [(0.0, 0.0), (0.5,
        4.0)] and not marks[0].shapes() and abs(marks[0].held - 4.0 * inflection.DRAWN_SECONDS) < 1e-9,
          "a drawn word's own pitch is laid on what it holds, times the square root of its degree, and the word still held")


def bank_contours() -> None:
    """The app and the host read the one file of acts (data/delivery/acts.json): delivery_bank.gd reads it and holds no
    rows of its own, the host's ACTS are its rows, and each contour a Lab shows is the one the host draws at degree 1 (the
    rise's by the question rule's defaults)."""
    import json
    import re
    import inflection

    path = HERE.parent.parent / "data" / "delivery" / "acts.json"
    rows = json.loads(path.read_text())["acts"]
    src = (HERE.parent.parent / "src" / "voice" / "delivery_bank.gd").read_text()
    check('static var ACTS: Dictionary = Data.read("delivery"' in src and not re.search(r"^const ACTS\b", src, re.M),
          "delivery_bank.gd reads its acts from data/delivery/acts.json and holds none of its own")
    check(inflection.ACTS == rows and inflection._acts_file() == path.resolve(), "the host's acts are the file's rows")
    q = inflection.RULES["question"]["fields"]
    found = 0
    for name, row in rows.items():
        check(isinstance(row.get("label"), str) and isinstance(row.get("blurb"), str) and row.get("kind") in
              ("contour", "timing", "emph"), "%s is a row: a label, a blurb and a kind" % name)
        if "contour" not in row:
            continue
        found += 1
        shown = [tuple(p) for p in row["contour"]]
        c = inflection.act_mark(name, 1.0, q)
        check(c is not None and [tuple(p) for p in c.pitch or c.settles] == shown,
              "%s's contour as the Lab shows it is the host's (%s, %s)" % (name, shown, (c.pitch or c.settles) if c else None))
    check(found >= 12, "every act's contour is read from the file (%d)" % found)
    off = {**q, "rise": 4.0}
    check([tuple(p) for p in inflection.act_mark("rise", 1.0, off).pitch] != [tuple(p) for p in rows["rise"]["contour"]],
          "a rise drawn by other question fields is not the Lab's (control)")
    marks, replaced = inflection.delivered([{"text": "so", "acts": [["none", 1.0]]}, {"text": "it", "acts": [["hit", 1.0]]}], q)
    check(marks == {} and replaced == {0}, "an act that asks nothing of the host makes no Mark, and `none` still replaces")


def measured() -> None:
    import numpy as np
    import measure

    t = np.arange(int(1.0 * SR)) / SR
    tone = 0.3 * np.sin(2.0 * np.pi * 200.0 * t)
    m = measure.of_samples(tone, SR)
    check(m["pitch"] is not None and abs(m["pitch"] - 12.0) < 0.2 and m["voiced"] > 0.9,
          "a 200 Hz tone measures 12 semitones over 100 Hz, voiced throughout (%s)" % m["pitch"])
    noise = np.random.default_rng(1).standard_normal(SR) * 0.1
    check(measure.of_samples(noise, SR)["voiced"] < 0.1, "noise is not voiced (control)")
    up = measure.of_samples(0.3 * np.sin(2.0 * np.pi * np.cumsum(np.linspace(150.0, 300.0, SR)) / SR), SR)
    tenths = [p for p in up["pitch_tenths"] if p is not None]
    check(len(tenths) >= 8 and tenths[-1] - tenths[0] > 9.0, "a glide up measures rising across its tenths (%s)" % tenths)


if __name__ == "__main__":
    for fn in (curve, volume, tremor, effort, held_tilt, whisper, placed, fried, cut, pauses, contours, bank_contours, measured):
        print(fn.__name__)
        fn()
    print(f"\n{len(FAILS)} failed" if FAILS else "\nall passed")
    raise SystemExit(1 if FAILS else 0)
