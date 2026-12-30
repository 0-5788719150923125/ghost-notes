"""Tests for a take given an actor's voice (convert.py), its model stood in for: what is held is what is done round it.

Run it directly with the voice venv's python - no pytest needed:

    ~/.local/share/godot/app_userdata/ghost/voice_venv/bin/python hosts/voice/test_convert.py

  THE LENGTH - a take comes back as many samples as it went, whatever its length, short or in several pieces (CONTROL: the
  model alone gives whole frames, more than it was given).
  THE JOIN - a take cut in pieces and joined is the take where the pieces are the take's (CONTROL: laid end to end with no
  crossing, it runs longer); no piece is over the longest, and a cut falls in the rest near it (CONTROL: with no rest, elsewhere).
  THE QUIET - where the take rests, what comes out is let down to nothing, a hiss laid over it gone (CONTROL: under the words the
  hiss is left), and the level is the take's (CONTROL: as it came it was 12 dB over).
  THE PITCH - a deep voice's pitch is heard, one in pulses too; a take made off its reference's comes back at it, as long as it
  was (CONTROL: the model alone leaves it where it was); one near enough, unheard or an octave off is left.
  THE REFERENCE - lines near the bank's usual pitch before one put on, clean before noisy, whispered where most are (CONTROL: each is taken where it is
  all there is), in the bank's order, never over the most.
"""

from __future__ import annotations

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import numpy as np  # noqa: E402

import convert as C  # noqa: E402

CHECKS = []


def check(fn):
    CHECKS.append(fn)
    return fn


def tone(secs: float, amp: float = 0.3, hz: float = 150.0):
    return (amp * np.sin(2 * np.pi * hz * np.arange(int(secs * C.RATE)) / C.RATE)).astype(np.float32)


def quiet(secs: float):
    return np.zeros(int(secs * C.RATE), dtype=np.float32)


class Same:
    """A model that says every piece as it was, in whole frames."""

    def __init__(self):
        self.sizes = []

    def convert(self, y):
        spans, made = C.pieces(y), []
        for a, b in spans:
            y1 = np.pad(y[a:b], (0, C.whole_frames(b - a) - (b - a)))
            self.sizes.append(y1.size)
            made.append(y1)
        return C.joined(made, spans, y.size)


@check
def the_length():
    for n in (1, 255, 256, 88327, 24000 * 40 + 7):
        m = Same()
        assert m.convert(np.ones(n, dtype=np.float32)).size == n, n
        assert all(s % C.FRAME == 0 for s in m.sizes), n
    assert C.whole_frames(257) == 512, "CONTROL: the model's own length is whole frames"


@check
def the_join():
    y = np.concatenate([tone(8.0), quiet(0.4), tone(8.0), quiet(0.4), tone(9.0)])
    spans = C.pieces(y)
    assert len(spans) > 1 and all((b - a) <= C.LONGEST * C.RATE for a, b in spans), spans
    got = Same().convert(y)
    assert np.abs(got - y).max() < 1e-3, float(np.abs(got - y).max())
    assert sum(b - a for a, b in spans) > y.size, "CONTROL: end to end, the pieces run longer than the take"
    cut = spans[1][0] / C.RATE
    assert 8.0 <= cut <= 8.4, "the cut falls in the rest: %.2f" % cut
    assert not 8.0 <= C.pieces(tone(26.0))[1][0] / C.RATE <= 8.4, "CONTROL: with no rest, elsewhere"


@check
def the_quiet():
    took = np.concatenate([tone(1.0), quiet(1.0), tone(1.0)])
    hiss = np.random.default_rng(1).normal(0.0, 0.004, took.size).astype(np.float32)
    made = took * 4.0 + hiss * 4.0
    got = C.held_quiet(made, took)
    mid = slice(int(1.3 * C.RATE), int(1.7 * C.RATE))
    said = slice(int(0.2 * C.RATE), int(0.8 * C.RATE))
    db = lambda x: 10.0 * np.log10(np.mean(x.astype(np.float64) ** 2) + 1e-14)
    assert db(got[mid]) < -90.0 < db(made[mid]), (db(got[mid]), db(made[mid]))
    assert abs(db(got[said]) - db(took[said])) < 0.3, (db(got[said]), db(took[said]))
    assert db(made[said]) - db(took[said]) > 11.0, "CONTROL: as it came it was louder"
    assert np.abs((got - took)[said]).max() > 1e-3, "CONTROL: under the words the hiss is left"


def line(pitch, under=40.0, seconds=4.0, level=-20.0):
    return {"seconds": seconds, "under": under, "level": level, "pitch": pitch, "voiced": seconds * 0.7}


@check
def the_reference():
    bank = [line(8.0), line(15.0), line(8.2, under=12.0), line(8.1), line(8.3), {}, line(7.9)]
    took = C.picked(bank)
    assert took == sorted(took) and 1 not in took and 2 not in took and 5 not in took, took
    secs = sum(bank[i]["seconds"] for i in took)
    assert C.REF_LEAST <= secs <= C.REF_MOST, secs
    assert C.picked([line(15.0)]) == [0] and C.picked([line(8.0, under=5.0)]) == [0], "CONTROL: taken where it is all there is"
    assert C.picked([{}]) == []
    hushed = [{**line(24.0), "voiced": 0.2} for _ in range(6)]
    took = C.picked(hushed[:3] + [line(8.0)] + hushed[3:])
    assert 3 not in took, "one who whispers is heard whispering: %s" % took
    assert 0 not in C.picked(hushed[:1] + [line(8.0)] * 6), "CONTROL: among lines said aloud, none whispered is"


def pulses(hz: float, secs: float = 2.0):
    y = np.zeros(int(secs * C.RATE), dtype=np.float32)
    y[(np.arange(0, y.size, C.RATE / hz)).astype(int)] = 1.0
    ring = np.exp(-np.arange(240) / 60.0) * np.sin(2 * np.pi * 500 * np.arange(240) / C.RATE)
    return (np.convolve(y, ring)[:y.size] * 0.4).astype(np.float32)


class Leaned(C.Kanade):
    """A model that says everything a third higher than it was asked, whoever is heard."""

    def __init__(self, pitch: float):
        self._heard = {"is": None, "pitch": pitch}

    def heard(self, reference: str):
        return None

    def _said(self, y, who):
        return pulses(75.0, y.size / C.RATE)[:y.size]


@check
def the_pitch():
    for hz in (52.0, 75.0, 140.0):
        assert abs(C.pitch_of(pulses(hz), C.RATE) - hz) < hz * 0.05, (hz, C.pitch_of(pulses(hz), C.RATE))
    assert C.pitch_of(quiet(1.0), C.RATE) == 0.0
    took = pulses(100.0)
    low = Leaned(62.0).convert(took, "")
    assert low.size == took.size and abs(C.pitch_of(low, C.RATE) - 62.0) < 3.0, C.pitch_of(low, C.RATE)
    assert abs(C.pitch_of(Leaned(0.0).convert(took, ""), C.RATE) - 75.0) < 3.0
    assert C.apart(75.0, 74.0) == 1.0 and C.apart(75.0, 0.0) == 1.0 and C.apart(75.0, 37.0) == 1.0
    assert C.apart(100.0, 70.0) == 1.0 / C.MOVED_MOST


if __name__ == "__main__":
    bad = 0
    for fn in CHECKS:
        try:
            fn()
            print("  ok    %s" % fn.__name__)
        except AssertionError as e:
            bad += 1
            print("  FAIL  %s: %s" % (fn.__name__, e))
    print("test_convert: %s" % ("ALL OK" if bad == 0 else "%d FAILED" % bad))
    raise SystemExit(1 if bad else 0)
