"""Tests for a take read twice, once for each ear (twin.py, backends/kokoro.py `_twice` and `_ran`).

Run it directly with the voice venv's python - no pytest needed:

    ~/.local/share/godot/app_userdata/ghost/voice_venv/bin/python hosts/voice/test_twin.py

No voice model is loaded: a stand-in graph makes a buzz from its plan and its style.

  THE CURVE - 0 at 0, 1 at 1, rising, a hair at the bottom (0.1 under 3% of the top).
  THE EARS - each take SHARE in its own ear at the bottom and SHARE_MOST at the top, the rest in the other, and mono (left
  plus right) both takes equally (CONTROL: a take swapped into the wrong ear is heard louder on the other side).
  LAID ON ONE CLOCK - a second take whose words land a few milliseconds late is moved back onto the first's (CONTROL:
  as it came, its words miss the first's); one past DRIFT_MOST is refused; a word missing from one is refused.
  THE PHASE HELD - a second take upside down against the first is turned to within PHASE_MOST of it, every stretch (CONTROL:
  as it came it is the first negated), its level kept; one a little apart comes back nearly as it was.
  THE DIAL IS THE WIDTH - a second take far from the first is brought to WIDTH_MOST x the curved dial of it, every stretch
  (CONTROL: as it came it is many times that); one already within it comes back as it was; a flare in one stretch is
  held there only.
  THE NUDGE - nothing at Double 0, the same draw every time, larger as the dial goes up along the curve.
  THE WANDER - nothing moved at Double 0; at 1 a buzz is read DELAY_MOST late on the mean, never more than
  DELAY_MOST + DELAY_SWAY, its delay moving smoothly enough that its pitch bends a few cents and no more (CONTROL: the
  delay at 1 does sway, by more than half of DELAY_SWAY).
  THE KEY - a call's key is every feed of it: two calls in different styles are two keys, as are two speeds (CONTROL: the
  same feeds again are one key).
  THE SECOND READING KEEPS THE FIRST'S PLAN - a stand-in graph whose plan follows its style: read through `_ran` while a
  second ear is read, it is told the first's frames and comes back as long (CONTROL: read free in the nudged style, its
  plan moves and its length with it); a planner is answered with the first's plan without being run; one planned in two
  styles (a lane's bare plan beside its own) is answered each style's own plan (CONTROL: the two plans differ).
  A SECOND EAR THAT CANNOT BE READ - the take is the first reading, single, and the next reading is not nudged (CONTROL:
  a second ear that reads is laid in both ears).
"""

from __future__ import annotations

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import numpy as np  # noqa: E402

import twin  # noqa: E402

CHECKS = []
SR = 22050


def check(fn):
    CHECKS.append(fn)
    return fn


def ok(cond, what):
    if not cond:
        raise AssertionError(what)
    print(f"    ok   {what}")


def _words(starts: list, length: float = 0.2) -> tuple:
    """A take of buzzes, one a word starting at each of `starts` (seconds), and the host's rows for it."""
    n = int((max(starts) + length + 0.3) * SR)
    audio = np.zeros(n, dtype=np.float32)
    rows = []
    for k, t0 in enumerate(starts):
        a, b = int(t0 * SR), int((t0 + length) * SR)
        audio[a:b] = 0.3 * np.sin(2 * np.pi * (140 + 20 * k) * np.arange(b - a) / SR)
        rows.append({"index": k, "t0": t0, "t1": t0 + length})
    return audio, rows


@check
def the_curve():
    ok(twin.curve(0.0) == 0.0 and abs(twin.curve(1.0) - 1.0) < 1e-12, "0 at 0, 1 at 1")
    xs = np.linspace(0, 1, 21)
    ys = [twin.curve(x) for x in xs]
    ok(all(b > a for a, b in zip(ys, ys[1:])), "rising all the way")
    ok(twin.curve(0.1) < 0.03, f"a hair at the bottom ({twin.curve(0.1):.3f} of the top at 0.1)")
    ok(abs(twin.share(0.0) - twin.SHARE) < 1e-12 and abs(twin.share(1.0) - twin.SHARE_MOST) < 1e-12,
       "each ear's share runs from SHARE to SHARE_MOST")


@check
def the_wander():
    n = 4 * SR
    tone = np.sin(2 * np.pi * 200 * np.arange(n) / SR).astype(np.float32)
    ok(np.allclose(twin.wander(tone, 0.0, SR), tone), "nothing moved at Double 0")
    d = twin.delay_of(1.0, n, SR)
    ok(abs(float(d.mean()) - twin.DELAY_MOST) < 0.4 * twin.DELAY_SWAY,
       f"late by DELAY_MOST on the mean ({d.mean() * 1e3:.1f} ms)")
    ok(float(d.max()) <= twin.DELAY_MOST + twin.DELAY_SWAY + 1e-9 and float(d.min()) >= 0.0, "never early, never past the sway")
    ok(float(d.max() - d.min()) > 0.5 * twin.DELAY_SWAY, f"CONTROL: it sways ({(d.max() - d.min()) * 1e3:.1f} ms)")
    bend = np.abs(np.diff(d) * SR)  # the rate the delay moves at is the pitch's bend, as a share
    cents = 1200 * np.log2(1 + float(bend.max()))
    ok(1.0 < cents < 40.0, f"its pitch bends a few cents at most ({cents:.1f})")
    got = twin.wander(tone, 1.0, SR)
    ok(got.size == tone.size, "as long as it was")


@check
def the_ears():
    a = np.ones(100)
    b = np.full(100, 0.5)
    left, right = twin.ears(a, b)
    ok(abs(left[0] - (twin.SHARE + (1 - twin.SHARE) * 0.5)) < 1e-9,
        "the left is the first take's share and the rest of the second")
    ok(abs((left[0] + right[0]) - 1.5) < 1e-9, "mono is both takes equally")
    swapped_l, swapped_r = twin.ears(b, a)
    ok(swapped_r[0] > swapped_l[0], "CONTROL: the first take put second is heard louder on the right")


@check
def laid_on_one_clock():
    a, rows_a = _words([0.3, 0.7, 1.1])
    late = [0.3, 0.712, 1.115]
    b, rows_b = _words(late)
    laid = twin.lay(a, b, rows_a, rows_b, SR)
    ok(laid is not None and laid.size == a.size, "the second take is laid on the first's clock, as long")
    corr = float(np.dot(a, laid) / np.sqrt(np.dot(a, a) * np.dot(laid, laid)))
    raw = b[: a.size] if b.size >= a.size else np.pad(b, (0, a.size - b.size))
    corr_raw = float(np.dot(a, raw) / np.sqrt(np.dot(a, a) * np.dot(raw, raw)))
    ok(corr > 0.95, f"its words land on the first's ({corr:.3f})")
    ok(corr_raw < corr - 0.2, f"CONTROL: as it came they miss ({corr_raw:.3f})")
    far, rows_far = _words([0.3, 0.7 + 2 * twin.DRIFT_MOST, 1.1])
    ok(twin.lay(a, far, rows_a, rows_far, SR) is None, "one word past DRIFT_MOST is refused")
    ok(twin.lay(a, b, rows_a, rows_b[:2], SR) is None, "a word missing from the second is refused")
    same = twin.lay(a, a[:-10], rows_a, rows_a, SR)
    ok(same.size == a.size and np.array_equal(same[:-10], a[:-10]), "nothing moved: cut or padded to the first's length")


def _alike(x, y) -> float:
    return float(np.dot(x, y) / np.sqrt(np.dot(x, x) * np.dot(y, y)))


@check
def the_phase_held():
    a, rows = _words([0.3, 0.7, 1.1])
    flipped = -0.8 * a
    ok(_alike(a, flipped) < -0.99, "CONTROL: the second take as it came is the first upside down")
    got = twin.held(a, flipped)
    worst = 1.0
    for _k, r in enumerate(rows):
        i, j = int((r["t0"] + 0.03) * SR), int((r["t1"] - 0.03) * SR)
        worst = min(worst, _alike(a[i:j], got[i:j]))
    ok(worst > np.cos(twin.PHASE_MOST) - 0.05, f"held, every word is within PHASE_MOST of the first ({worst:.3f})")
    level = float(np.sqrt(np.mean(got[a != 0] ** 2)) / np.sqrt(np.mean(flipped[a != 0] ** 2)))
    ok(abs(level - 1.0) < 0.05, f"its level is its own ({level:.3f})")
    t = np.arange(a.size) / SR
    near = (0.25 * np.sin(2 * np.pi * 150 * t + 0.3)).astype(np.float32)
    tone = (0.3 * np.sin(2 * np.pi * 150 * t)).astype(np.float32)
    kept = twin.held(tone, near)
    mid = slice(SR // 4, a.size - SR // 4)
    ok(_alike(kept[mid], near[mid]) > 0.99,
        f"a take a little apart comes back nearly as it was ({_alike(kept[mid], near[mid]):.4f})")


@check
def the_dial_is_the_width():
    a, rows = _words([0.3, 0.7, 1.1])
    rng = np.random.default_rng(5)
    far = (a + 0.6 * np.abs(a).max() * rng.standard_normal(a.size) * (a != 0)).astype(np.float32)

    def apart(x, y, r) -> float:
        i, j = int((r["t0"] + 0.03) * SR), int((r["t1"] - 0.03) * SR)
        return float(np.sqrt(np.mean((y[i:j] - x[i:j]) ** 2)) / np.sqrt(np.mean(x[i:j] ** 2)))

    ok(min(apart(a, far, r) for r in rows) > 0.6, "CONTROL: the second take as it came is far from the first")
    for amount in (0.3, 0.8):
        got = twin.kept_to(a, far, amount, SR)
        worst = max(apart(a, got, r) for r in rows)
        width = twin.WIDTH_MOST * twin.curve(amount)
        ok(worst <= width * 1.1, f"at Double {amount} every word is within the dial's width ({worst:.3f} of {width:.3f})")
    near = (a * 1.002).astype(np.float32)
    ok(np.allclose(twin.kept_to(a, near, 0.5, SR), near, atol=1e-6), "one already within it comes back as it was")
    flare = a.copy()
    i, j = int(0.72 * SR), int(0.88 * SR)
    flare[i:j] += 0.5 * rng.standard_normal(j - i).astype(np.float32) * 0.3
    got = twin.kept_to(a, flare, 0.5, SR)
    ok(np.allclose(got[: int(0.5 * SR)], flare[: int(0.5 * SR)], atol=1e-6), "a flare in one word is held there only")


@check
def the_nudge():
    import blend

    table = blend.axes()
    if not table:
        print("    skip no kokoro_axes.json")
        return
    ok(not np.any(twin.nudge(0.0, table=table)), "nothing at Double 0")
    ok(np.array_equal(twin.nudge(0.5, table=table), twin.nudge(0.5, table=table)), "the same draw every time")
    half, whole = np.linalg.norm(twin.nudge(0.5, table=table)), np.linalg.norm(twin.nudge(1.0, table=table))
    ok(abs(half / whole - twin.curve(0.5)) < 1e-6,
       f"along the curve: a half is {twin.curve(0.5):.3f} of the whole ({half / whole:.3f})")


@check
def the_key():
    s = object()
    f = {"input_ids": np.arange(5), "style": np.zeros((1, 256), np.float32), "speed": np.ones(1, np.float32)}
    g = {**f, "style": np.ones((1, 256), np.float32)}
    ok(twin.feeds_key(s, f) != twin.feeds_key(s, g), "two styles, two keys")
    h = {**f, "speed": np.full(1, 1.1, np.float32)}
    ok(twin.feeds_key(s, f) != twin.feeds_key(s, h), "another speed is another key")
    ok(twin.feeds_key(s, f) == twin.feeds_key(s, {k: np.copy(v) for k, v in f.items()}), "CONTROL: the same feeds, one key")


class _Arg:
    def __init__(self, name):
        self.name = name


class _Graph:
    """Stands in for Kokoro's patched graph: its plan is two frames a token plus one where the style's first number is
    over 0.5, floored by `rest_floor` and scaled by `dur_scale` before rounding; its audio a sample a frame."""

    def __init__(self):
        self.runs = 0

    def get_inputs(self):
        return [_Arg("input_ids"), _Arg("style"), _Arg("speed")]

    def get_overridable_initializers(self):
        return [_Arg("dur_scale"), _Arg("rest_floor")]

    def run(self, _names, feeds):
        self.runs += 1
        n = feeds["input_ids"].shape[1]
        style = np.asarray(feeds["style"]).reshape(-1, 256)
        planned = np.full(n, 2.0 + (1.0 if style[0, 0] > 0.5 else 0.0))
        planned = np.round(planned * np.asarray(feeds.get("dur_scale", np.ones(1)), np.float64))
        planned = np.maximum(planned, np.asarray(feeds.get("rest_floor", np.zeros(1)), np.float64))
        planned = np.maximum(planned, 1.0)
        return [np.ones(int(planned.sum()), np.float32), planned.reshape(1, -1)]


@check
def the_second_reading_keeps_the_first_plan():
    from backends.kokoro import KokoroBackend

    k = KokoroBackend.__new__(KokoroBackend)
    from collections import OrderedDict

    k._seen = OrderedDict()
    k._twin = None
    g = _Graph()
    feeds = {"input_ids": np.zeros((1, 6), np.int64), "style": np.zeros((1, 256), np.float32),
             "speed": np.ones(1, np.float32)}
    first = k._ran(g, feeds, audio=True)
    plan = k._ran(g, feeds)
    k._twin = np.full(256, 1.0)
    runs = g.runs
    told = k._ran(g, feeds, audio=True)
    ok(told[0].size == first[0].size, f"read in the nudged style it is told the first's frames ({told[0].size} samples)")
    answered = k._ran(g, feeds)
    ok(g.runs == runs + 1 and np.array_equal(answered[-1], plan[-1]), "a planner is answered with the first's plan, unrun")
    k._twin = None
    free = g.run(None, twin.nudged(feeds, np.full(256, 1.0)))
    ok(free[0].size != first[0].size, f"CONTROL: read free in the nudged style its plan moves ({free[0].size} samples)")
    # one call planned in two styles in the first ear, its own style's plan then a bare one: each kept apart
    bare = {**feeds, "style": np.full((1, 256), 0.75, np.float32)}
    own_plan = k._ran(g, feeds)[-1]
    bare_plan = k._ran(g, bare)[-1]
    k._twin = np.full(256, 1.0)
    own_again, bare_again = k._ran(g, feeds)[-1], k._ran(g, bare)[-1]
    k._twin = None
    ok(np.array_equal(own_again, own_plan) and np.array_equal(bare_again, bare_plan),
       f"planned in two styles, each is answered its own ({own_again.sum():.0f} and {bare_again.sum():.0f} frames)")
    ok(not np.array_equal(own_plan, bare_plan), "CONTROL: the two styles' plans differ")


@check
def a_second_ear_that_cannot_be_read():
    import tempfile
    from collections import OrderedDict

    from backends.kokoro import KokoroBackend

    def reading(fails: bool):
        k = KokoroBackend.__new__(KokoroBackend)
        k._seen = OrderedDict()
        k._twin = None
        audio, rows = _words([0.1, 0.5])

        def synth(_tokens, _voice, out_path, _params, _cfg, _run):
            if k._twin is not None and fails:
                raise RuntimeError("the second reading's graph refused")
            import wave

            with wave.open(out_path, "wb") as w:
                w.setnchannels(1)
                w.setsampwidth(2)
                w.setframerate(SR)
                w.writeframes((np.clip(audio, -1.0, 1.0) * 32767).astype("<i2").tobytes())
            return {"sample_rate": SR, "tokens": rows}

        k._synth_tokens = synth
        with tempfile.TemporaryDirectory() as d:
            got = k._twice([], "v", str(Path(d) / "take.wav"), {}, {}, None, 0.3)
        return k, got

    k, got = reading(True)
    ok(got.get("channels") is None and k._twin is None, "the second ear refused: the first reading is the take, single")
    _k, laid = reading(False)
    ok(laid.get("channels") == 2, "CONTROL: a second ear that reads is laid in both ears")


def main() -> int:
    failed = 0
    for fn in CHECKS:
        print(f"\n{fn.__name__}")
        try:
            fn()
        except AssertionError as exc:
            failed += 1
            print(f"    FAIL {exc}")
    print(f"\n{len(CHECKS) - failed}/{len(CHECKS)} checks passed")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
