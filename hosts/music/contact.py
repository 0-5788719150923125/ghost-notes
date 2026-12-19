#!/usr/bin/env python3
"""contact.py - the sound a thing makes, made by the motion that makes it.

    contact.py <spec.json>

The spec, never argv, is a RECIPE of the app's one sound schema (`Synth`: a sound `{play, ...}`, its play a row of
`Synth.PLAYS`), of play `contact`: {"play": "contact", "secs", "tail", "seed", "lane_rate", "contacts", "hits", "out",
"done"} - writes a stereo WAV at the set's rate at `out` and, when finished, `done`: {"ok", "wav", "seconds", "heard"} or
{"ok": false, "error"}, and beside the WAV `NAME.heard.json`, what it sounds like (`heard`). A pure function of the spec and
its set: the same lanes and seed are the same samples. Its set is data/sounds/hands.json (sound_sets.py), which the app reads
too: its rate, the kinds of contact (`kinds`), what things are made of (`materials`, each a row of the numbers this reads, a
tool's way with fur its `on_fur`) and what rings (`bodies`).

A LAYER is every contact of one kind, or every hit (`hit`), and each is TUNED by its knobs: the set's `tune` knobs every layer
takes (its level, a low cut, a high cut, a tilt) and its kind's own (`kinds.K.knobs`, `hit.knobs`: the numbers its model is
made from - a slosh's bloops and plips, a hit's thud and ring), each a row `{label, blurb, value, lo, hi, unit}`. The
spec's `tune` sets any of them for one layer, `{layer: {knob: number}}`; one it does not say is its row's `value`.

A CONTACT is one thing sliding on another for the whole act: {"kind", "on", "by", "lanes", "body"} - `kind` rub
(fingertips), brush (bristles), scratch (nails), scrape (a rigid thing on another), cup (a hand closed round it) or
slosh (a liquid moving in its vessel); `on` and `by` materials (MATERIALS; a slosh `by` liquid, `on` its vessel);
`lanes` {x, y, z, speed, force}, one value each `1 / lane_rate` seconds: where the contact is round the microphone
(meters: x to the viewer's right, y up, z toward the viewer; the capsule at 0), how fast it slides (m/s) and how hard it
presses (N); `body` what rings, {shape, size [x, y, z] m, material} (BODIES), or none.
A HIT is one strike: {"t", "speed" m/s, "on", "by", "at" [x, y, z], "body", "handling"} - `handling` true for a strike on
the microphone itself, heard through its body as well as the air. A contact's or a hit's `body2` is the other
body where both ring (a block on a block).

What each sounds like, from the motion (van den Doel, Kry and Pai, "FoleyAutomatic", 2001; Conan et al., Computer Music
Journal 2014; Farnell, "Designing Sound", 2010):

- FUR (a windscreen over the capsule): a pressure rumble where it is pushed toward the capsule, from the change in force
  (20-150 Hz, near the capsule and so loud); a swish whose band rises with the speed; a deep drag under it; fiber crackle,
  micro-clicks at a rate the speed sets, heavy-tailed in loudness and brighter as it goes faster. A brush adds its tips'
  airy swish; nails make the crackle dense and bright.
- A HARD SURFACE rubbed, brushed or scratched: its grain read at the sliding speed - a band of noise between speed / coarse
  and speed / grain, so it sounds higher as it goes faster and louder as it presses harder - softened by a soft tool (a
  fingertip's pulp, its ridges passing), crackling where a nail or a bristle catches, ringing the body under it.
- A SCRAPE: the same grain, with coarse bumps read from a profile along the way it has slid (going back over a place
  sounds it again), and stick-slip where it is slow and pressed hard - slips at speed / SLIP_STEP, a creak - every bit of
  it ringing both bodies' modes, damped by the hands.
- A SLOSH (a liquid moving in its vessel), a sound of its own whatever moves it: each time it surges up the wall it folds over
  a little air that rings as it closes - a bloop, a bubble's note at its Minnaert pitch (3.26 m Hz over its radius) rising as
  it rings (van den Doel, "Physically Based Models for Liquid Sounds", ACM TAP 2005) - the drops it threw plip a moment later
  as they fall back, a soft touch at each surge under them, a few bloops as it only moves, and, only where it is thrown hard,
  a big low glug now and then; the vessel rings a little under it. A wash of noise along the wall and a hollow ring over it
  are knobs, off as made. Its knobs are written for a vessel `size_ref` wide: a narrower one is higher (every frequency over
  its radius, `size_pitch`) and quieter (`size_level`), so a slosh in a tumbler is a few small, high bloops and a full pail
  deep ones.
- A HIT: a contact pulse as long as the softer material makes it (a fingertip several milliseconds, a nail or wood on wood
  a fraction of one), its spectrum falling past one over that; the near-field pressure of the body stopping (a deep thud
  close to the capsule) and both bodies' modes.

WHERE IT IS HEARD: a spherical head of radius HEAD at the capsule, its left and right the viewer's and its front toward the chair,
as the microphone faces whoever speaks into it. Each ear's own distance (so a
sound a few centimeters from one ear is far louder there); the far ear's head shadow (Brown and Duda, "A structural model
for binaural sound synthesis", 1998: one pole and one zero, alpha by the angle); the path round the head as a moving
fractional delay (cubic), so its Doppler comes free; darker from behind (the camera's side); a pinna notch that rises with
height; and the capsule's proximity bass, more the nearer it is. Then the microphone's color (presence and air), a small
dry room and a soft limiter. LEVELS ARE ABSOLUTE (GAIN): a sound far from the capsule is quiet, never normalized.

A WINDOW of a long act is a spec of its own (`skip`, `fade`: render), and a spec of `batch` makes several in one process,
the done file saying each one's result by where it was written (`made`).

THE HEARD NUMBERS (`heard`): `frames` every FRAME seconds - loudness each ear (dBFS), the balance (left minus right, dB) and
brightness (spectral centroid, Hz); `peak_db`; `seconds`; and `layers`, each layer as made before the act's squeeze and room
- its loudness (dBFS over the act), its loudest FRAME, its brightness and the band most of it lies in (Hz, a tenth of its
energy under and over).
"""

from __future__ import annotations

import json
import sys
import traceback
import wave
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import numpy as np  # noqa: E402
from scipy import signal  # noqa: E402

import dsp  # noqa: E402
import sound_sets  # noqa: E402

# The hands' sound set, and the play a contact's recipe is.
HANDS = sound_sets.read("hands")
PLAY = "contact"
RATE = int(HANDS["rate"])
# The loudest sample (full scale) the limiter lets through.
CEILING = 0.89
# What a spec may ask: the longest act (s), its tail, the most contacts and hits, the slowest and quickest lanes.
LONGEST = 180.0
TAIL_MOST = 6.0
CONTACTS_MOST = 8
HITS_MOST = 4000
# The most a window may run before itself (s), the longest equal-power fade at its ends (s), and the most windows one process
# makes.
SKIP_MOST = 4.0
FADE_MOST = 2.0
BATCH_MOST = 16
LANE_RATES = (50.0, 2000.0)
KINDS = tuple(HANDS["kinds"])
# The speed of sound (m/s), the head's radius (m), the nearest an ear is ever taken to be (m) and the distance heard at
# its own level (m).
SOUND_SPEED = 343.0
HEAD = 0.0875
EAR_NEAREST = 0.035
EAR_REF = 0.1
# Brown and Duda's head shadow: the least alpha (the far ear's highs), at this angle from the ear (degrees).
ALPHA_LEAST = 0.1
THETA_LEAST = 150.0
# How much darker a sound wholly behind the head is above BACK_HZ (share of the highs taken), and the pinna notch's depth
# and its band (Hz, low to high as the sound rises).
BACK_DARK = 0.55
BACK_HZ = 3800.0
NOTCH_DEPTH = 0.45
NOTCH_HZ = (6200.0, 10500.0)
# The capsule's proximity bass: a cardioid's sqrt(1 + 1/(2kr)^2) at PROX_AT Hz, lifted under PROX_HZ, at most PROX_MOST
# times (about +9 dB at 10 cm, +15 dB at 5 cm).
PROX_AT = 120.0
PROX_HZ = 220.0
PROX_MOST = 4.5
# The whole sound's level: a fingertip rubbing the fur at a brisk 0.12 m/s and 1 N is heard about 18 dB under full scale.
GAIN = 0.25
# Each act is pressed a little, as an ASMR mix is (dsp.compress): above this level (dBFS), by this ratio.
SQUEEZE_DB = -20.0
SQUEEZE = 2.0
# A scrape's rasp: its wood fibers caught every RASP_STEP meters slid, heard between these (Hz).
RASP_STEP = 0.0001
RASP_HZ = (900.0, 6500.0)
# The heard numbers' frame (s).
FRAME = 0.1
# Where a layer's tilt turns (Hz), and the quietest a layer is said to be (dBFS: silent).
TILT_HZ = 1000.0
SILENT_DB = -120.0
# A hit's parts, for a pulse of unit area: the near-field thud of the body stopping, a hard edge's click, and its modes.
THUD = 60.0
CLICK = 26.0
RING = 7.0
# The longest a struck body is heard ringing (s).
RING_LONGEST = 6.0
# A body with a liquid in it ([modes_of], its `wet`): how much lower it rings full (its modes over the root of one more this
# times the cube of how full it is) and how much more its wall loses.
WET_DROP = 1.2
WET_LOSS = 2.0
# A strike on the microphone itself (`handling`): carried through its body into the capsule, a deep thump in both ears.
HANDLING = 14.0
# A contact's reference speed (m/s) and force (N): what its levels are written against.
V0 = 0.1
F0 = 1.0
# Stick-slip: below this speed (m/s) and above this force (N) a scrape catches, slipping every SLIP_STEP meters.
SLIP_SPEED = 0.035
SLIP_FORCE = 1.2
SLIP_STEP = 0.00035

# What things are made of, the set's `materials`: `pulse` the contact time a hit on itself takes (s: the softer, the longer);
# `grain` its finest texture (m) and `coarse` its bumps (m); `rough` how loud its grain is (a share); `E` and `rho` (Pa,
# kg/m3) its stiffness and density, `loss` its loss factor (what rings long rings low loss); `soft` a thing that does not
# ring; `on_fur` a tool's way with fur - its contact's width (m), its crackle's rate at V0 (clicks a second), its crackle's
# band (Hz, low and high), and how much rumble, swish and air it makes (shares). A tool with none is a fingertip there.
MATERIALS = HANDS["materials"]
# What a body rings as, the set's `bodies`: its modes from its shape, size and material.
BODIES = HANDS["bodies"]
# The knobs every layer takes, and each layer's own (a kind of contact's, or `hit`): what a spec's `tune` may set.
TUNE = HANDS["tune"]["knobs"]
LAYERS = KINDS + ("hit",)


def knob_rows(layer: str) -> dict:
    """Every knob `layer` takes: the set's `tune` knobs, then its own."""
    own = HANDS["hit"] if layer == "hit" else HANDS["kinds"][layer]
    return {**TUNE, **own.get("knobs", {})}


def knobs_of(layer: str, tune: dict | None) -> dict:
    """`layer`'s knobs as `tune` sets them: each its row's value where it says none."""
    told = (tune or {}).get(layer, {})
    return {k: float(told.get(k, r["value"])) for k, r in knob_rows(layer).items()}


def tuned(x: np.ndarray, kn: dict) -> np.ndarray:
    """A layer's sound through its `tune` knobs: its low cut and high cut, its tilt about TILT_HZ and its level."""
    if kn["lowcut"] > TUNE["lowcut"]["value"] + 0.5:
        x = dsp.butter(x, "highpass", kn["lowcut"], 2, RATE)
    if kn["highcut"] < TUNE["highcut"]["value"] - 0.5:
        x = dsp.butter(x, "lowpass", min(kn["highcut"], RATE * 0.45), 2, RATE)
    if kn["tilt"] != 0.0:
        hi = dsp.butter(x, "highpass", TILT_HZ, 1, RATE)
        g = 10.0 ** (kn["tilt"] / 40.0)
        x = (x - hi) / g + hi * g
    return x * 10.0 ** (kn["level"] / 20.0)


# --- the spec ---------------------------------------------------------------------------------------------------------

def check(spec: dict) -> str:
    """Why `spec` cannot be made, "" where it can."""
    why = sound_sets.play_problem(spec, PLAY)
    if why:
        return why
    secs = float(spec.get("secs", 0.0))
    if not (0.05 <= secs <= LONGEST):
        return "secs %.2f is outside 0.05-%g" % (secs, LONGEST)
    if not (0.0 <= float(spec.get("tail", 0.0)) <= TAIL_MOST):
        return "tail is outside 0-%g" % TAIL_MOST
    if not (0.0 <= float(spec.get("skip", 0.0)) <= SKIP_MOST):
        return "skip is outside 0-%g" % SKIP_MOST
    fade = spec.get("fade")
    if fade is not None and not (isinstance(fade, list) and len(fade) == 2 and all(0.0 <= float(f) <= FADE_MOST for f in fade)):
        return "fade is not two lengths of 0-%g s" % FADE_MOST
    lr = float(spec.get("lane_rate", 300.0))
    if not (LANE_RATES[0] <= lr <= LANE_RATES[1]):
        return "lane_rate %g is outside %g-%g" % (lr, *LANE_RATES)
    why = _check_tune(spec.get("tune"))
    if why:
        return why
    contacts = spec.get("contacts", [])
    hits = spec.get("hits", [])
    if len(contacts) > CONTACTS_MOST:
        return "more than %d contacts" % CONTACTS_MOST
    if len(hits) > HITS_MOST:
        return "more than %d hits" % HITS_MOST
    for i, c in enumerate(contacts):
        if c.get("kind") not in KINDS:
            return "contact %d: no kind %r (%s)" % (i, c.get("kind"), ", ".join(KINDS))
        for side in ("on", "by"):
            if c.get(side) not in MATERIALS:
                return "contact %d: no material %r" % (i, c.get(side))
        lanes = c.get("lanes", {})
        for k in ("x", "y", "z", "speed", "force"):
            if not isinstance(lanes.get(k), list) or not lanes[k]:
                return "contact %d: lane %s is missing" % (i, k)
        why = _check_body(c.get("body")) or _check_body(c.get("body2"))
        if why:
            return "contact %d: %s" % (i, why)
    for i, h in enumerate(hits):
        for side in ("on", "by"):
            if h.get(side) not in MATERIALS:
                return "hit %d: no material %r" % (i, h.get(side))
        why = _check_body(h.get("body")) or _check_body(h.get("body2"))
        if why:
            return "hit %d: %s" % (i, why)
    return ""


def _check_body(b) -> str:
    if b is None:
        return ""
    if b.get("shape") not in BODIES:
        return "no body shape %r" % b.get("shape")
    if b.get("material") not in MATERIALS or MATERIALS[b["material"]].get("soft"):
        return "a body of %r does not ring" % b.get("material")
    size = b.get("size", [])
    if len(size) != 3 or min(float(s) for s in size) <= 0.0 or max(float(s) for s in size) > 2.0:
        return "a body's size is three lengths in meters"
    if not 0.0 <= float(b.get("wet", 0.0)) <= 1.0:
        return "a body's wet is the share of its inside a liquid fills, 0 to 1"
    return ""


def _check_tune(t) -> str:
    """Why a spec's `tune` cannot be heard, "" where it can: every layer one there is, every knob one it takes, every number
    within its row."""
    if t is None:
        return ""
    if not isinstance(t, dict):
        return "tune is {layer: {knob: number}}"
    for layer, told in t.items():
        if layer not in LAYERS:
            return "tune: no layer %r (%s)" % (layer, ", ".join(LAYERS))
        if not isinstance(told, dict):
            return "tune: %s is {knob: number}" % layer
        rows = knob_rows(layer)
        for k, v in told.items():
            if k not in rows:
                return "tune: %s has no knob %r (%s)" % (layer, k, ", ".join(rows))
            if isinstance(v, bool) or not isinstance(v, (int, float)) or not rows[k]["lo"] <= float(v) <= rows[k]["hi"]:
                return "tune: %s %s is %r, outside %g-%g" % (layer, k, v, rows[k]["lo"], rows[k]["hi"])
    return ""


def lanes_of(c: dict, n: int, lane_rate: float) -> dict:
    """A contact's lanes a sample each over n samples, eased (never a step a lane's jump would make), speed and force
    never below 0."""
    out = {}
    t = np.arange(n) / RATE
    for k in ("x", "y", "z", "speed", "force"):
        v = np.asarray(c["lanes"][k], dtype=float)
        v = np.nan_to_num(v, nan=0.0, posinf=0.0, neginf=0.0)
        tl = np.arange(v.size) / lane_rate
        u = np.interp(t, tl, v)
        # zero-phase easing at a third of the lanes' rate: a lane's corner is never a click
        b, a = signal.butter(2, min(lane_rate / 3.0, RATE * 0.4) / (RATE * 0.5))
        u = signal.filtfilt(b, a, u) if n > 30 else u
        out[k] = u
    out["speed"] = np.clip(out["speed"], 0.0, 4.0)
    out["force"] = np.clip(out["force"], 0.0, 40.0)
    return out


# --- what rings -------------------------------------------------------------------------------------------------------

def modes_of(body: dict | None, rng: np.random.Generator, held: bool = True) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """A body's modes: (Hz, seconds to -60 dB, level), at most 10, those past hearing dropped. Held in a hand, it dies
    away quicker. A seeded detune keeps two of the same thing from being one sound."""
    if not body:
        return np.zeros(0), np.zeros(0), np.zeros(0)
    m = MATERIALS[body["material"]]
    sx, sy, sz = sorted(float(s) for s in body["size"])[::-1]   # longest first
    E, rho, loss = m["E"], m["rho"], m["loss"] * (2.2 if held else 1.0)
    shape = body["shape"]
    f = []
    if shape == "bar":
        beta = [4.730, 7.853, 10.996, 14.137, 17.279]
        for L, h, k in ((sx, sz, 1.0), (sx, sy, 0.55), (sy, sz, 0.4)):
            c = np.sqrt(E * h * h / (12.0 * rho * L ** 4))
            for i, bl in enumerate(beta):
                f.append((bl * bl / (2.0 * np.pi) * c, k / (1.0 + 0.6 * i)))
    elif shape == "shell":
        wall = max(0.0015, min(sz * 0.04, 0.004))
        D = E * wall ** 3 / (12.0 * (1.0 - 0.35 ** 2))
        c = np.pi / 2.0 * np.sqrt(D / (rho * wall))
        for (a, b, k) in ((sx, sy, 1.0), (sx, sz, 0.7), (sy, sz, 0.5)):
            for mm in (1, 2, 3):
                for nn in (1, 2):
                    f.append((c * ((mm / a) ** 2 + (nn / b) ** 2), k / (mm * nn) ** 0.7))
    else:  # tube: ring modes of a thin cylinder of radius half its girth, its wall its material's share of that
        r = max(sy, sz) * 0.5
        wall = max(0.001, r * float(m.get("wall", 0.06)))
        cl = np.sqrt(E / (12.0 * rho * (1.0 - 0.33 ** 2)))
        for nn in range(2, 7):
            f.append((wall / (r * r) * cl * nn * (nn * nn - 1) / np.sqrt(nn * nn + 1) / (2.0 * np.pi), 1.0 / (nn - 1)))
        L = sx
        for i, bl in enumerate([4.730, 7.853]):
            f.append((bl * bl / (2.0 * np.pi) * np.sqrt(E * (r * r / 2.0) / (rho * L ** 4)), 0.5 / (1 + i)))
    # a liquid in it weighs its wall down and damps it: lower, and dying sooner, the fuller it is
    wet = float(np.clip(body.get("wet", 0.0), 0.0, 1.0))
    loss *= 1.0 + WET_LOSS * wet
    f = [(hz * (1.0 + WET_DROP * wet ** 3) ** -0.5 * (1.0 + 0.03 * rng.standard_normal()), g) for hz, g in f]
    f = [(hz, g) for hz, g in f if 40.0 < hz < RATE * 0.42]
    f.sort(key=lambda p: -p[1])
    f = f[:10]
    if not f:
        return np.zeros(0), np.zeros(0), np.zeros(0)
    hz = np.array([p[0] for p in f])
    lv = np.array([p[1] for p in f])
    t60 = np.clip(2.2 / (np.pi * hz * loss), 0.004, 2.5)
    return hz, t60, lv / np.sqrt(np.sum(lv * lv))


def ring(x: np.ndarray, modes: tuple, struck: bool = False) -> np.ndarray:
    """`x` driving a body's modes, each a two-pole resonator. STRUCK, a pulse of unit area rings each mode at its level,
    however long it rings (a strike gives a mode its speed, whatever its damping); else (a rub, a scrape) each is
    driven as noise drives it, its build-up at resonance taken out, so a long-ringing body hums rather than howls."""
    hz, t60, lv = modes
    out = np.zeros_like(x)
    for f, d, g in zip(hz, t60, lv):
        r = np.exp(-6.91 / (d * RATE))
        w = 2.0 * np.pi * f / RATE
        b0 = np.sin(w) if struck else np.sin(w) * np.sqrt(2.0 * (1.0 - r))
        out += g * signal.lfilter([b0], [1.0, -2.0 * r * np.cos(w), r * r], x)
    return out


# --- the excitations --------------------------------------------------------------------------------------------------

def band(x: np.ndarray, lo, hi) -> np.ndarray:
    """`x` between two cutoffs, either of which may move (a sample each)."""
    return dsp.lowpass(x, hi, rate=RATE) - dsp.lowpass(x, lo, rate=RATE)


def clicks(rate_: np.ndarray, rng: np.random.Generator, tail: float = 2.4) -> np.ndarray:
    """Clicks at a rate a sample each (a second), placed at random: a Poisson stream, each click's level heavy-tailed
    (a few loud among many quiet, as fibers and grit are) and either sign."""
    p = np.clip(rate_ / RATE, 0.0, 0.6)
    hit = rng.random(p.size) < p
    out = np.zeros(p.size)
    k = int(np.count_nonzero(hit))
    if k:
        out[hit] = np.minimum(rng.pareto(tail, k) + 1.0, 9.0) * np.where(rng.random(k) < 0.5, -1.0, 1.0)
    return out


def grain_noise(v: np.ndarray, F: np.ndarray, m: dict, soft_by: float, rng: np.random.Generator) -> np.ndarray:
    """A surface's grain read at sliding speed `v` under force `F`: noise between speed / coarse and speed / grain (a
    fractal surface heard as a band that slides up with the speed), louder as it goes faster and presses harder, its top
    cut where a soft tool smooths it (`soft_by`, m: 0 a hard edge)."""
    n = v.size
    lo = np.clip(v / max(m["coarse"], 1e-4), 30.0, 4000.0)
    top = v / max(m["grain"], 1e-6)
    if soft_by > 0.0:
        top = np.minimum(top, 900.0 + v / soft_by * 0.6)
    hi = np.clip(top, lo * 1.5, RATE * 0.42)
    x = band(dsp.noise(n, rng, "pink"), lo, hi)
    lvl = m["rough"] * np.sqrt((v / V0) * (F / F0))   # FoleyAutomatic: as the square root of speed times force
    return x * lvl


def coarse_bumps(travel: np.ndarray, m: dict, rng: np.random.Generator) -> np.ndarray:
    """The coarse bumps along the way slid (a profile a quarter millimeter a step, read where the contact is): the same
    place slid over again sounds again. A share round 1."""
    span = float(travel.max() - travel.min()) + 0.01
    step = 0.00025
    k = int(span / step) + 8
    prof = dsp.onepole(rng.standard_normal(k), 0.12, rate=1)  # smoothed over a few steps
    prof = prof / (np.std(prof) + 1e-9)
    pos = (travel - travel.min()) / step
    return 1.0 + 0.45 * np.interp(pos, np.arange(k), prof)


def fur(lanes: dict, by: str, rng: np.random.Generator, kn: dict | None = None) -> np.ndarray:
    """A tool on the fur windscreen: rumble, drag, swish, crackle and air, as the header says, each as much as its knob of the
    same name says (as made where none does)."""
    kn = kn or {}
    tool = MATERIALS.get(by, {}).get("on_fur") or MATERIALS["skin"]["on_fur"]
    v, F = lanes["speed"], lanes["force"]
    n = v.size
    touching = np.clip(F / 0.05, 0.0, 1.0)
    vr = v / V0
    # the press toward the capsule: its change in force (N/s), and a turbulence the drag makes
    dF = np.gradient(F) * RATE
    turb = dsp.onepole(rng.standard_normal(n), 60.0, RATE) * F * np.sqrt(vr + 0.02)
    rumble = dsp.butter(dsp.butter(0.012 * dF + 0.9 * turb, "lowpass", 150.0, 2, RATE), "highpass", 22.0, 2, RATE)
    # the deep drag: brown-ish noise low under the swish, its band up with the speed
    drag_hi = np.clip(260.0 * (vr + 0.05) ** 0.45, 120.0, 900.0)
    drag = dsp.lowpass(dsp.onepole(rng.standard_normal(n), 200.0, RATE), drag_hi, rate=RATE) * 2.2
    drag *= F ** 0.6 * vr ** 0.8
    # the swish: a band round fc, rising with the speed
    fc = np.clip(700.0 * (vr + 0.02) ** 0.55, 180.0, 7000.0)
    swish = band(dsp.noise(n, rng, "pink"), fc / 1.9, fc * 1.9) * (vr ** 0.95) * (F / F0 + 0.15) ** 0.4
    # the fibers' crackle: rate from the speed, its band brighter faster
    lam = tool["crackle"] * vr * (tool["width"] / 0.016) * np.sqrt(F / F0 + 0.05) * touching
    imp = clicks(lam, rng)
    bright = np.clip(vr / 2.5, 0.0, 1.0)
    lo_band = dsp.butter(imp, "bandpass", (tool["band"][0] * 0.6, tool["band"][0] * 1.6), 2, RATE)
    hi_band = dsp.butter(imp, "bandpass", (tool["band"][1] * 0.55, min(tool["band"][1] * 1.3, RATE * 0.45)), 2, RATE)
    crackle = ((1.0 - bright) * lo_band + bright * hi_band) * (0.6 + 0.4 * vr ** 0.3) * 0.11
    # a brush's tips in the air: high, airy, with the square of the speed
    air = dsp.butter(dsp.noise(n, rng), "bandpass", (2500.0, 11000.0), 2, RATE) * np.minimum(vr * vr, 6.0) * 0.08
    out = (tool["rumble"] * rumble * 1.4 * kn.get("rumble", 1.0) + 0.5 * drag * tool["rumble"] * kn.get("drag", 1.0)
           + tool["swish"] * swish * 0.55 * kn.get("swish", 1.0) + crackle * kn.get("crackle", 1.0)
           + tool["air"] * air * touching * kn.get("air", 1.0))
    # the fur itself takes the very top off: what reaches the capsule through it is soft
    return dsp.butter(out * touching, "lowpass", 10500.0, 2, RATE)


def hard(lanes: dict, kind: str, on: str, by: str, kn: dict, rng: np.random.Generator) -> np.ndarray:
    """A tool on a hard surface (rub, brush, scratch), before the body under it rings, each part as much as its knob says."""
    m = MATERIALS[on]
    v, F = lanes["speed"], lanes["force"]
    n = v.size
    touching = np.clip(F / 0.05, 0.0, 1.0)
    vr = v / V0
    if kind == "rub":
        # a fingertip's pulp smooths the grain; its ridges pass every half millimeter, a low buzz under it
        x = grain_noise(v, F, m, MATERIALS["skin"]["grain"], rng) * 0.6 * kn["grain"]
        ridge_hz = v / MATERIALS["skin"]["grain"]
        ph = np.cumsum(ridge_hz) / RATE
        buzz = dsp.lowpass(dsp.noise(n, rng, "pink"), np.clip(ridge_hz * 4.0 + 300.0, 300.0, 6000.0), rate=RATE)
        x += buzz * (0.55 + 0.45 * np.sin(2.0 * np.pi * ph)) * 0.35 * vr ** 0.8 * (F / F0) ** 0.5 * (1.2 - m["rough"]) * kn["buzz"]
        # a smooth surface squeaks under a slow, firm fingertip
        if m["rough"] < 0.35:
            sq = np.clip((F - 0.8) / 1.5, 0.0, 1.0) * np.clip(1.0 - v / 0.08, 0.0, 1.0)
            x += np.sin(2.0 * np.pi * np.cumsum(500.0 + 9000.0 * v) / RATE) * sq * 0.05 * kn["squeak"]
    elif kind == "brush":
        lam = 3200.0 * vr * np.sqrt(F / F0 + 0.05)
        imp = clicks(lam, rng, 2.8)
        x = dsp.butter(imp, "bandpass", (5000.0, 15000.0), 2, RATE) * 0.07 * (0.5 + 0.5 * vr ** 0.4) * kn["bristles"]
        x += dsp.butter(dsp.noise(n, rng), "bandpass", (3000.0, 12000.0), 2, RATE) * np.minimum(vr * vr, 6.0) * 0.05 * kn["air"]
        x += grain_noise(v, F, m, 0.0, rng) * 0.08 * kn["grain"]
    else:  # scratch: a nail's hard edge reads every bit of the grain, and catches on it
        x = grain_noise(v, F, m, 0.0, rng) * 0.8 * kn["grain"]
        lam = v / max(m["grain"] * 6.0, 1e-5) * 0.25
        imp = clicks(np.minimum(lam, 6000.0), rng)
        x += dsp.butter(imp, "highpass", 2500.0, 2, RATE) * 0.05 * (F / F0) ** 0.5 * kn["catches"]
    return x * touching


def scrape(lanes: dict, on: str, by: str, kn: dict, rng: np.random.Generator) -> np.ndarray:
    """One rigid thing slid on another: grain, coarse bumps along the way slid, stick-slip where it is slow and pressed, each as
    much as its knob says (`grain`, `rasp`, `creak`)."""
    m_on, m_by = MATERIALS[on], MATERIALS[by]
    v, F = lanes["speed"], lanes["force"]
    touching = np.clip(F / 0.05, 0.0, 1.0)
    travel = np.cumsum(v) / RATE
    rough = dict(m_on)
    rough["rough"] = 0.5 * (m_on["rough"] + m_by.get("rough", 0.0))
    x = grain_noise(v, F, rough, 0.0, rng) * coarse_bumps(travel, m_on, rng) * kn["grain"]
    # the rasp: fibers caught one by one, as many a second as are slid over (Conan et al.'s impact series)
    lam = v / RASP_STEP * 0.5 * touching
    x += dsp.butter(clicks(np.minimum(lam, 8000.0), rng), "bandpass", RASP_HZ, 2,
        RATE) * 0.05 * (F / F0) ** 0.5 * rough["rough"] * kn["rasp"]
    # stick-slip: while slow and pressed it sticks (no sliding, so no grain heard) and slips each SLIP_STEP slid (a step
    # jittered as it goes) - a creak, each slip a quick release through the hand, low and woody, ringing the block
    catch = np.clip((F - SLIP_FORCE) / 2.0, 0.0, 1.0) * np.clip(1.0 - v / SLIP_SPEED, 0.0, 1.0) * touching
    if np.any(catch > 0.0):
        x *= 1.0 - 0.95 * catch
        jitter = 1.0 + 0.06 * dsp.onepole(rng.standard_normal(v.size), 4.0, RATE) / 0.017
        phase = np.cumsum(v / (SLIP_STEP * np.clip(jitter, 0.7, 1.3))) / RATE
        slip = np.zeros_like(v)
        slip[1:] = (np.diff(np.floor(phase)) != 0).astype(float)
        kick = slip * catch * F * (0.8 + 0.4 * rng.random(v.size))
        groan = dsp.lowpass(kick, 650.0, q=3.0, rate=RATE) * 4.5
        snap = dsp.butter(kick, "bandpass", (1500.0, 5000.0), 2, RATE) * 0.6
        x += (groan + snap) * kn["creak"]
    return x * touching


# A slosh ([slosh]; its knobs the set's `kinds.slosh.knobs`): the speed at the wall (m/s, past its knob `quiet`) it is written
# against; how quickly its loudness follows it (Hz); how sharp the hollow is; the rise in a second that counts as a full surge;
# the plips' radius (m, drawn evenly in its log, in the reference vessel), how fast a plip's pitch rises as it forms (van den
# Doel's xi) and how long after a surge its drops fall back (s); past what pace the glugs come, how many a second at full, and
# their radius in the reference vessel (m); and how much of the vessel's width is its inside.
SLOSH_REF = 0.006
SLOSH_FOLLOW = 25.0
HOLLOW_Q = 4.0
LAP_RISE = 20.0
BEAD_R = (0.0015, 0.004)
BEAD_RISE = 0.1
PLIP_LAG = 0.07
GLUG_FROM = 1.8
GLUG_RATE = 2.0
GLUG_R = (0.003, 0.007)
INSIDE = 0.9


def vessel_radius(body: dict | None, kn: dict) -> float:
    """The inside radius of a slosh's vessel (m): half the narrower of its body's girths (its size [height, width, depth]),
    the reference vessel's where it has no body."""
    if not body:
        return kn["size_ref"]
    size = [float(v) for v in body["size"]]
    return max(INSIDE * 0.5 * min(size[1], size[2]), 0.005)


def _bubbles(out: np.ndarray, rate_: np.ndarray, radii: tuple, level: float, rise: float, rng: np.random.Generator,
             ring_: float = 1.0) -> None:
    """Bubbles laid into `out` at a rate a sample each (a second): each a sine at its Minnaert pitch, rising as it forms by
    `rise`, dying in a few milliseconds times `ring_`, a bigger one a little louder."""
    if level <= 0.0:
        return
    n = out.size
    lo, hi = np.log(radii[0]), np.log(radii[1])
    for b in np.nonzero(rng.random(n) < np.clip(rate_ / RATE, 0.0, 0.05))[0]:
        r = float(np.exp(rng.uniform(lo, hi)))
        f0 = 3.26 / r
        if f0 > RATE * 0.45:
            continue
        d = (0.13 * f0 + 0.0072 * f0 ** 1.5) / ring_
        k = min(int(6.0 / d * RATE), n - b)
        if k < 8:
            continue
        t = np.arange(k) / RATE
        ph = 2.0 * np.pi * f0 * (t + rise * d * t * t * 0.5)
        # (a bubble's note starts as it closes: eased in over its first cycle, never a click)
        on = np.clip(t * f0, 0.0, 1.0)
        out[b:b + k] += level * (r / radii[1]) ** 0.5 * rng.uniform(0.4, 1.0) * np.sin(ph) * np.exp(-d * t) * on


def slosh(lanes: dict, body: dict | None, kn: dict, rng: np.random.Generator) -> np.ndarray:
    """A liquid moving in its vessel, mono, as much as it moves at the wall (its speed lane past the knob `quiet`, against
    SLOSH_REF) and as much of it as is thrown (its force lane): each time it surges up the wall, bloops - the air it folds over
    ringing as it closes, a bubble's short rising note - the drops it threw plipping a moment later as they fall back, and a
    soft touch at the surge under them; a few bloops as it only moves, between surges; only where it is thrown hard, now and
    then a big low glug. Every note as high and the whole as quiet as its vessel is narrow ([vessel_radius]), the vessel
    ringing under it. The wash along the wall and the hollow over it (noise) are knobs, off as made."""
    r = vessel_radius(body, kn)
    up = (kn["size_ref"] / r) ** kn["size_pitch"]
    loud = (r / kn["size_ref"]) ** kn["size_level"]
    def hz(f):
        return np.clip(np.asarray(f, dtype=float) * up, 20.0, RATE * 0.45)
    v = np.clip((lanes["speed"] - kn["quiet"]) / SLOSH_REF, 0.0, 3.0)
    amount = np.sqrt(np.clip(lanes["force"], 0.0, 4.0))
    n = v.size
    env = np.maximum(dsp.butter(v * amount, "lowpass", SLOSH_FOLLOW, 2, RATE), 0.0)
    pace = np.clip(dsp.butter(v, "lowpass", SLOSH_FOLLOW, 2, RATE) / 3.0, 0.0, 1.0)
    surge = np.clip(np.gradient(env) * RATE / LAP_RISE, 0.0, 2.0)
    out = np.zeros(n)
    # the bloops: at each surge, the air the liquid folds over against the wall ringing as it closes - fewer as it only moves
    _bubbles(out, kn["bloop_rate"] * (surge + kn["bloop_steady"] * np.clip(env, 0.0, 2.0)),
             (kn["bloop_small"] / up, max(kn["bloop_big"], kn["bloop_small"] * 1.01) / up), kn["bloops"], kn["bloop_rise"], rng,
             kn["bloop_ring"])
    # the plips: the drops a surge threw up the wall falling back a moment after it, tiny and high
    lag = min(int(PLIP_LAG * RATE), n)
    late = np.concatenate([np.zeros(lag), surge[:n - lag]])
    _bubbles(out, kn["bead_rate"] * late, (BEAD_R[0] / up, BEAD_R[1] / up), kn["beads"], BEAD_RISE, rng)
    # the lap: the soft touch of each surge under its bloops
    if kn["lap"] > 0.0:
        out += dsp.butter(rng.standard_normal(n), "lowpass", float(hz(kn["lap_hz"])), 2, RATE) * surge * kn["lap"]
    # the wash and the hollow, the liquid running along the wall as noise and the air over it rung by it (off as made)
    if kn["wash"] > 0.0 or kn["hollow"] > 0.0:
        noise = rng.standard_normal(n)
        lo = np.full(n, float(hz(kn["wash_low"])))
        top = np.maximum(hz(kn["wash_top"] + (kn["wash_open"] - kn["wash_top"]) * pace), lo * 1.5)
        out += band(noise, lo, top) * env * kn["wash"]
        h = hz(kn["hollow_hz"] * (1.0 + pace))
        out += (dsp.lowpass(noise, h, q=HOLLOW_Q, rate=RATE) - dsp.lowpass(noise, h * 0.5, rate=RATE)) * env * kn["hollow"]
    # the glugs: a big bubble now and then, only where it is thrown hard, no bigger than its vessel lets it be
    _bubbles(out, GLUG_RATE * np.clip(v - GLUG_FROM, 0.0, None) * amount, (GLUG_R[0] / up, GLUG_R[1] / up), kn["glugs"], 0.0,
             rng)
    out *= loud
    modes = modes_of(body, rng)
    if modes[0].size and kn["ring"] > 0.0:
        out = out + ring(out, modes) * kn["ring"]
    return out


def cup(lanes: dict, kn: dict, rng: np.random.Generator) -> np.ndarray:
    """A hand closed round the fur: mostly the press toward the capsule (its knob `press`), a big soft drag (`drag`), little
    crackle."""
    out = fur(lanes, "skin", rng)
    dF = np.gradient(lanes["force"]) * RATE
    whump = dsp.butter(dsp.butter(0.03 * dF, "lowpass", 110.0, 2, RATE), "highpass", 20.0, 2, RATE)
    return out * 0.8 * kn["drag"] + whump * kn["press"]


def hit_sound(h: dict, rng: np.random.Generator, kn: dict | None = None) -> tuple[np.ndarray, int]:
    """One strike, mono, and the sample it begins at: the contact pulse (shorter the harder its knob `hardness`), the near-field
    thud of the body stopping (`thud`), a hard edge's click (`click`) and what it rings (`ring`, as long as `ring_time` says)."""
    kn = kn or knobs_of("hit", None)
    on, by = MATERIALS[h["on"]], MATERIALS[h["by"]]
    tau = float(np.sqrt(on["pulse"] ** 2 + by["pulse"] ** 2)) / kn["hardness"]
    speed = float(np.clip(h.get("speed", 0.2), 0.0, 4.0))
    amp = (speed / 0.3) ** 1.2   # Hertzian: a quicker strike gives a little more than its speed
    t0 = float(h["t"])
    start = int(np.floor(t0 * RATE))
    frac = t0 * RATE - start
    n_pulse = int(np.ceil(tau * RATE)) + 2
    tt = (np.arange(n_pulse) - frac) / RATE
    # a pulse of unit area (in samples): the same momentum given over a shorter time is a taller, brighter pulse
    pulse = np.where((tt >= 0.0) & (tt <= tau), np.sin(np.pi * np.clip(tt / tau, 0.0, 1.0)), 0.0)
    pulse *= np.pi / (2.0 * tau * RATE)
    modes = modes_of(h.get("body"), rng)
    modes = (modes[0], modes[1] * kn["ring_time"], modes[2])
    ring_s = float(max(modes[1].max() if modes[1].size else 0.0, 0.0))
    n = n_pulse + int((min(ring_s, RING_LONGEST) + 0.06) * RATE)
    x = np.zeros(n)
    x[:n_pulse] = pulse
    out = np.zeros(n)
    # the body stopping, heard close: the pulse itself, its lowest lows taken off (a body that mostly rings, its material's
    # share of it)
    out += dsp.butter(x, "highpass", 45.0, 2, RATE) * THUD * float(on.get("thud", 1.0)) * kn["thud"]
    # a hard edge clicks
    if tau < 0.0012:
        out += dsp.butter(x, "highpass", 3000.0, 2, RATE) * CLICK * kn["click"]
    if modes[0].size:
        out += ring(x, modes, struck=True) * RING * kn["ring"]
    # the striker rings too where it is a body of its own (one block knocked on another)
    if h.get("body2"):
        m2 = modes_of(h["body2"], rng)
        out += ring(x, (m2[0], m2[1] * kn["ring_time"], m2[2]), struck=True) * RING * 0.8 * kn["ring"]
    if h["on"] == "fur":
        # a tap on the fur: a soft thump of air pushed at the capsule, and a few fibers
        thump = dsp.butter(x, "lowpass", 160.0, 2, RATE) * THUD * 2.5
        out = thump + dsp.butter(clicks(np.full(n, 3000.0) * np.exp(-np.arange(n) / (0.02 * RATE)), rng),
                                 "bandpass", (3000.0, 9000.0), 2, RATE) * 0.04
    return out * amp, start


def handling(h: dict) -> np.ndarray:
    """A strike on the microphone's own body heard through it, not the air: the contact pulse's lows, a thump. Mono, from
    the hit's own sample."""
    on, by = MATERIALS[h["on"]], MATERIALS[h["by"]]
    tau = float(np.sqrt(on["pulse"] ** 2 + by["pulse"] ** 2))
    amp = (float(np.clip(h.get("speed", 0.2), 0.0, 4.0)) / 0.3) ** 1.2
    n_pulse = int(np.ceil(tau * RATE)) + 2
    n = n_pulse + int(0.12 * RATE)
    x = np.zeros(n)
    tt = np.arange(n_pulse) / RATE
    x[:n_pulse] = np.where(tt <= tau, np.sin(np.pi * np.clip(tt / tau, 0.0, 1.0)), 0.0) * np.pi / (2.0 * tau * RATE)
    return dsp.butter(dsp.butter(x, "lowpass", 260.0, 2, RATE), "highpass", 30.0, 2, RATE) * HANDLING * amp


# --- where it is heard ------------------------------------------------------------------------------------------------

def _cubic_read(x: np.ndarray, pos: np.ndarray) -> np.ndarray:
    """`x` read at fractional sample positions (Catmull-Rom): a moving delay that keeps its highs."""
    i = np.floor(pos).astype(int)
    f = pos - i
    xp = np.concatenate([np.zeros(2), x, np.zeros(3)])
    i = np.clip(i + 2, 1, xp.size - 3)
    y0, y1, y2, y3 = xp[i - 1], xp[i], xp[i + 1], xp[i + 2]
    return y1 + 0.5 * f * (y2 - y0 + f * (2.0 * y0 - 5.0 * y1 + 4.0 * y2 - y3 + f * (3.0 * (y1 - y2) + y3 - y0)))


def _shadow_lp(x: np.ndarray) -> np.ndarray:
    """The head's one pole, at c / (pi a) (Brown and Duda)."""
    fc = SOUND_SPEED / (np.pi * HEAD)
    return dsp.onepole(x, fc, RATE)


def ears(mono: np.ndarray, x: np.ndarray, y: np.ndarray, z: np.ndarray) -> np.ndarray:
    """A mono sound at a place (a sample each, or one each: a still source) heard by the head at the capsule: [2, n]."""
    n = mono.size
    p = np.stack([np.broadcast_to(x, (n,)), np.broadcast_to(y, (n,)), np.broadcast_to(z, (n,))]).astype(float)
    r = np.sqrt(np.sum(p * p, axis=0))
    # a place inside the head is taken out to its surface
    out_r = np.maximum(r, HEAD * 1.02)
    p = p * (out_r / np.maximum(r, 1e-9))
    r = out_r
    u = p / r
    lp = _shadow_lp(mono)
    hp = mono - lp
    out = np.zeros((2, n))
    for e, side in enumerate((-1.0, 1.0)):
        ear = np.array([side * HEAD, 0.0, 0.0])
        d = np.sqrt(np.sum((p - ear[:, None]) ** 2, axis=0))
        cos_th = u[0] * side
        th = np.degrees(np.arccos(np.clip(cos_th, -1.0, 1.0)))
        alpha = (1.0 + ALPHA_LEAST / 2.0) + (1.0 - ALPHA_LEAST / 2.0) * np.cos(np.radians(np.minimum(th,
            180.0) * 180.0 / THETA_LEAST))
        alpha = np.where(th > THETA_LEAST, ALPHA_LEAST, alpha)
        # the path: straight where the ear is seen from the source, else to the tangent and round the head
        seen = cos_th * r >= HEAD
        gamma = np.arccos(np.clip(cos_th, -1.0, 1.0))
        tangent = np.sqrt(np.maximum(r * r - HEAD * HEAD, 0.0))
        round_ = tangent + HEAD * np.maximum(gamma - np.arccos(np.clip(HEAD / r, -1.0, 1.0)), 0.0)
        path = np.where(seen, d, np.maximum(round_, d))
        shaded = lp + alpha * hp
        delayed = _cubic_read(shaded, np.arange(n) - path / SOUND_SPEED * RATE)
        out[e] = delayed * (EAR_REF / np.maximum(d, EAR_NEAREST))
    # darker from behind (the camera's side: the microphone faces the chair)
    back = np.clip(-u[2], 0.0, 1.0) * BACK_DARK
    if np.any(back > 0.0):
        for e in range(2):
            out[e] -= back * dsp.butter(out[e], "highpass", BACK_HZ, 2, RATE)
    # the pinna's notch, higher as the sound is higher (its mean height: a notch never sweeps audibly)
    el = float(np.clip(np.mean(u[1]), -1.0, 1.0))
    nf = NOTCH_HZ[0] + (NOTCH_HZ[1] - NOTCH_HZ[0]) * (el + 1.0) / 2.0
    for e in range(2):
        out[e] -= NOTCH_DEPTH * dsp.butter(out[e], "bandpass", (nf / 1.15, nf * 1.15), 2, RATE)
    # the capsule's proximity bass: more the nearer
    two_kr = 2.0 * (2.0 * np.pi * PROX_AT / SOUND_SPEED) * r
    g = np.clip(np.sqrt(1.0 + 1.0 / (two_kr * two_kr)), 1.0, PROX_MOST)
    for e in range(2):
        out[e] += (g - 1.0) * dsp.butter(out[e], "lowpass", PROX_HZ, 2, RATE)
    return out


# --- the whole act ----------------------------------------------------------------------------------------------------

def render(spec: dict, layers: dict | None = None) -> np.ndarray:
    """The act's sound, [2, n] at RATE: every contact and hit made, tuned by its layer's knobs ([tuned], the spec's `tune`) and
    placed, the microphone's color, the room, the limiter. Given `layers`, each layer's heard numbers are laid in it
    ([layer_heard]). A WINDOW of a longer act says `skip` (the seconds its lanes and hits run before it: made, to settle the
    filters, the compressor and the room, then dropped) and `fade` (its first and last seconds eased in and out at equal power, to
    be laid over the windows beside it)."""
    secs = float(spec["secs"])
    tail = float(spec.get("tail", 0.6))
    skip = float(spec.get("skip", 0.0))
    n = int(round((skip + secs + tail) * RATE))
    lr = float(spec.get("lane_rate", 300.0))
    seed = int(spec.get("seed", 0))
    mix = np.zeros((2, n))
    tune = spec.get("tune")
    parts = {}
    for i, c in enumerate(spec.get("contacts", [])):
        rng = np.random.default_rng([seed, 1, i])
        lanes = lanes_of(c, n, lr)
        kind, on, by = c["kind"], c["on"], c["by"]
        kn = knobs_of(kind, tune)
        if kind == "slosh":
            mono = slosh(lanes, c.get("body"), kn, rng)
        elif kind == "cup":
            mono = cup(lanes, kn, rng)
        elif on == "fur":
            mono = fur(lanes, by, rng, kn)
        elif kind == "scrape":
            mono = scrape(lanes, on, by, kn, rng)
            modes = modes_of(c.get("body"), rng)
            if modes[0].size:
                mono = mono * 0.55 + ring(mono, modes) * 1.6 * kn["ring"]
            other = c.get("body2")
            if other:
                mono = mono + ring(mono, modes_of(other, rng)) * 1.2 * kn["ring"]
        else:
            mono = hard(lanes, kind, on, by, kn, rng)
            modes = modes_of(c.get("body"), rng)
            if modes[0].size:
                mono = mono + ring(mono, modes) * (0.9 if kind == "scratch" else 0.5) * kn["ring"]
        st = ears(tuned(mono, kn), lanes["x"], lanes["y"], lanes["z"])
        mix += st
        if layers is not None:
            parts[kind] = parts[kind] + st if kind in parts else st
    kn_hit = knobs_of("hit", tune)
    for i, h in enumerate(spec.get("hits", [])):
        rng = np.random.default_rng([seed, 2, i])
        mono, start = hit_sound(h, rng, kn_hit)
        at = h.get("at", [0.0, 0.0, -0.1])
        st = ears(tuned(mono, kn_hit), np.float64(at[0]), np.float64(at[1]), np.float64(at[2]))
        a, b = max(start, 0), min(start + st.shape[1], n)
        if b > a:
            mix[:, a:b] += st[:, a - start:b - start]
            if layers is not None:
                if "hit" not in parts:
                    parts["hit"] = np.zeros((2, n))
                parts["hit"][:, a:b] += st[:, a - start:b - start]
        if h.get("handling"):
            th = handling(h)
            a, b = max(start, 0), min(start + th.size, n)
            if b > a:
                mix[:, a:b] += th[a - start:b - start]
    mix *= GAIN
    if layers is not None:
        k0 = int(round(skip * RATE))
        for name, x in parts.items():
            layers[name] = layer_heard(x[:, k0:] * GAIN)
    mix = dsp.compress(mix, threshold_db=SQUEEZE_DB, ratio=SQUEEZE, window_s=0.015, rate=RATE) if n > 64 else mix
    mix = color(mix)
    mix = room(mix, np.random.default_rng([seed, 3]))
    mix = soft_limit(mix)
    mix = mix[:, int(round(skip * RATE)):]
    m = mix.shape[1]
    fade = spec.get("fade")
    if fade is not None:
        # a window: equal power at each end, so two laid over each other keep their level
        k_in, k_out = min(int(float(fade[0]) * RATE), m // 2), min(int(float(fade[1]) * RATE), m // 2)
        if k_in:
            mix[:, :k_in] *= np.sin(np.linspace(0.0, np.pi / 2.0, k_in))
        if k_out:
            mix[:, -k_out:] *= np.cos(np.linspace(0.0, np.pi / 2.0, k_out))
        return mix
    # eased in and out: an act's edges never click
    k_in, k_out = min(int(0.004 * RATE), m // 4), min(int(0.03 * RATE), m // 4)
    if k_in:
        mix[:, :k_in] *= np.sin(np.linspace(0.0, np.pi / 2.0, k_in)) ** 2
    if k_out:
        mix[:, -k_out:] *= np.cos(np.linspace(0.0, np.pi / 2.0, k_out)) ** 2
    return mix


def color(x: np.ndarray) -> np.ndarray:
    """The microphone's own: below 28 Hz gone, a little presence about 5 kHz, a little air above 11 kHz."""
    y = dsp.butter(x, "highpass", 28.0, 2, RATE)
    y = y + 0.15 * dsp.butter(y, "bandpass", (3800.0, 6800.0), 2, RATE)
    y = y + 0.12 * dsp.butter(y, "highpass", 11000.0, 2, RATE)
    return y


def room(x: np.ndarray, rng: np.random.Generator) -> np.ndarray:
    """A small, treated room: the desk's reflection a few milliseconds on, and a short, quiet tail."""
    n = x.shape[1]
    d = int(0.0034 * RATE)
    y = x.copy()
    y[:, d:] += 0.16 * dsp.butter(x[:, :n - d], "lowpass", 5000.0, 2, RATE)
    ir = dsp.reverb_ir(0.32, rng, damp=0.65, predelay=0.006, rate=RATE)
    wet = np.stack([signal.fftconvolve(y[0], ir[0])[:n], signal.fftconvolve(y[1], ir[1])[:n]])
    return y + 0.045 * wet


def soft_limit(x: np.ndarray) -> np.ndarray:
    """Never past CEILING: what nears it is bent under it smoothly, what is quiet untouched."""
    knee = CEILING * 0.6
    a = np.abs(x)
    over = a > knee
    y = x.copy()
    y[over] = np.sign(x[over]) * (knee + (CEILING - knee) * np.tanh((a[over] - knee) / (CEILING - knee)))
    return y


def layer_heard(x: np.ndarray) -> dict:
    """One layer as heard ([render]'s `layers`): its loudness over the act and in its loudest FRAME (dBFS, both ears' power),
    its brightness (the centroid of its power, Hz) and the band most of it lies in (a tenth of its power under its first edge
    and a tenth over its second, Hz). A layer silent all through (a hand off the fur for a whole window) is SILENT_DB, its
    brightness and band 0."""
    hop = int(FRAME * RATE)
    p = np.mean(x * x, axis=0)
    frames = [float(np.mean(p[s:s + hop])) for s in range(0, p.size - hop // 2, hop)] or [float(np.mean(p))]
    spec = np.abs(np.fft.rfft(x.mean(axis=0))) ** 2
    hz = np.fft.rfftfreq(x.shape[1], 1.0 / RATE)
    total = float(spec.sum())
    db = round(max(10.0 * np.log10(float(np.mean(p)) + 1e-30), SILENT_DB), 1)
    loudest = round(max(10.0 * np.log10(max(frames) + 1e-30), SILENT_DB), 1)
    if total <= 0.0 or not np.isfinite(total):
        return {"db": db, "loudest_db": loudest, "brightness_hz": 0, "band_hz": [0, 0]}
    cum = np.cumsum(spec) / total
    edge = lambda share: round(float(hz[min(int(np.searchsorted(cum, share)), hz.size - 1)]))
    return {"db": db, "loudest_db": loudest, "brightness_hz": round(float(np.sum(spec * hz) / total)),
            "band_hz": [edge(0.1), edge(0.9)]}


def heard(x: np.ndarray) -> dict:
    """What it sounds like as numbers (see the header)."""
    hop = int(FRAME * RATE)
    frames = []
    for s in range(0, x.shape[1], hop):
        seg = x[:, s:s + hop]
        if seg.shape[1] < 64:
            break
        rms = np.sqrt(np.mean(seg * seg, axis=1)) + 1e-9
        mono = seg.mean(axis=0)
        spec = np.abs(np.fft.rfft(mono * np.hanning(mono.size)))
        hz = np.fft.rfftfreq(mono.size, 1.0 / RATE)
        cen = float(np.sum(spec * hz) / (np.sum(spec) + 1e-12))
        db = 20.0 * np.log10(rms)
        frames.append([round(s / RATE, 2), round(float(db[0]), 1), round(float(db[1]), 1),
                       round(float(db[0] - db[1]), 1), round(cen)])
    peak = float(np.abs(x).max()) + 1e-12
    return {"seconds": round(x.shape[1] / RATE, 3), "peak_db": round(20.0 * np.log10(peak), 1),
            "frames": frames, "columns": ["s", "left_db", "right_db", "balance_db", "brightness_hz"]}


def write_wav(path: str, x: np.ndarray, seed: int = 0, part: str = ".part") -> None:
    """16-bit stereo at RATE, dithered (a quiet tail never turns to steps), written beside itself as `part` until whole."""
    rng = np.random.default_rng([seed, 9])
    tpdf = (rng.random(x.shape) - rng.random(x.shape)) / 32768.0
    pcm = (np.clip(x + tpdf, -1.0, 1.0).T * 32767.0).astype("<i2")
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    tmp = path + part
    with wave.open(tmp, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    Path(tmp).replace(path)


def make_one(spec: dict) -> dict:
    """One spec made and written where it says (`out`): what the app is told of it."""
    try:
        why = check(spec)
        if why:
            raise ValueError(why)
        layers = {}
        x = render(spec, layers)
        # (each app that asks says its own: two may make the same sound at once)
        part = str(spec.get("part", ".part"))
        write_wav(str(spec["out"]), x, int(spec.get("seed", 0)), part)
        h = heard(x)
        h["layers"] = layers
        # what it sounds like, beside it: whoever tunes it hears it from there
        side = Path(str(spec["out"])).with_suffix(".heard.json")
        side.with_suffix(part).write_text(json.dumps(h))
        side.with_suffix(part).replace(side)
        return {"ok": True, "wav": str(spec["out"]), "seconds": round(x.shape[1] / RATE, 3), "heard": h}
    except Exception as exc:  # the app shows why
        traceback.print_exc()
        return {"ok": False, "error": str(exc)}


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        print("usage: contact.py <spec.json>", file=sys.stderr)
        return 2
    spec = json.loads(Path(argv[1]).read_text())
    done = str(spec.get("done", ""))
    if isinstance(spec.get("batch"), list):
        # several windows in one process: each made and written, each one's result by where it was written
        made = {str(one.get("out", "")): make_one(one) for one in spec["batch"][:BATCH_MOST]}
        result = {"ok": all(r["ok"] for r in made.values()), "made": made}
    else:
        result = make_one(spec)
    if done:
        Path(done + ".part").write_text(json.dumps(result))
        Path(done + ".part").replace(done)
    else:
        print(json.dumps(result))
    return 0 if result["ok"] else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
