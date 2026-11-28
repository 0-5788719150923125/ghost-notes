"""Tests for the pause curve in the Piper backend (backends/piper.py `_pause_multiplier`, `_rest_from`) against the cases
the Godot side is held to (pause_cases.json, read by tests/voice/pause_curve_check.gd for Delivery).

Run it directly with the voice venv's python - no pytest needed:

    ~/.local/share/godot/app_userdata/ghost/voice_venv/bin/python hosts/voice/test_pause_curve.py

  THE CONSTANTS - piper.py's gain and ceiling are the cases' (and so Delivery's).
  THE CURVE - every case's multiplier and rest, the dial at, under and over its ceiling, within 1e-9 (CONTROL: the curve
  with no ceiling misses the cases over 10).
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

from backends import piper  # noqa: E402

CASES = json.loads((HERE / "pause_cases.json").read_text())
NEAR = 1e-9
CHECKS = []


def check(fn):
    CHECKS.append(fn)
    return fn


def ok(cond, what):
    if not cond:
        raise AssertionError(what)
    print(f"    ok   {what}")


def _misses(multiplier) -> list:
    """The cases `multiplier` (a dial scale to how much longer a rest is) puts a rest elsewhere than they say."""
    out = []
    for c in CASES["cases"]:
        m = multiplier(c["scale"])
        rest = piper._rest_from(c["dwell"], c["top_up"], m)
        if abs(m - c["multiplier"]) > NEAR or abs(rest - c["rest"]) > NEAR:
            out.append((c["scale"], c["dwell"], round(m, 9), round(rest, 9), c["rest"]))
    return out


@check
def the_constants():
    ok(piper.PAUSE_GAIN == CASES["pause_gain"], f"the gain is the cases' ({piper.PAUSE_GAIN})")
    most = getattr(piper, "MAX_PAUSE_SCALE", None)
    ok(most == CASES["max_pause_scale"], f"the dial's ceiling is the cases' ({most})")


@check
def the_curve():
    misses = _misses(lambda scale: piper._pause_multiplier({"pause_scale": scale}))
    ok(not misses, f"every one of {len(CASES['cases'])} cases' multiplier and rest, the dial past its ceiling clamped there "
       f"(missed: {misses})")
    unclamped = _misses(lambda scale: max(0.0, scale) ** piper.PAUSE_GAIN)
    over = sorted({m[0] for m in unclamped})
    ok(over and min(over) > CASES["max_pause_scale"],
       f"CONTROL: the curve with no ceiling misses only the cases over it (at {over})")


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
