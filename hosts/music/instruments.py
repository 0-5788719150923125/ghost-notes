"""instruments.py - how each kind of instrument is made, by its `method` (next/music.md, "The instruments").

An instrument is a row of numbers the composer resolves from the Instruments registry (src/music/instruments.gd): its
`method` and that method's settings. A part is that instrument and its notes, each `{t, len, midi, vel}` in seconds
(a drum's note names its `hit` instead of a pitch). `render(part, n, rng)` is the part's sound, [2, n].

The methods:

- `kit` - drums from first principles, the 808's and 909's recipes: a kick is a sine falling fast in pitch with a click,
  a snare two tones and a band of noise, a clap noise bursts a few milliseconds apart, a hat six square waves at
  unrelated pitches through a high band-pass, a tom a pitched fall, a cymbal noise and metal held longer; a hand drum
  (`frame`, `frame_rim`) a round skin's modes struck soft, a rattle a cloud of seeds; a washboard (`scrape`, `scrape_up`,
  `tap`, `knock`) thimbles drawn across a corrugated metal board, each ridge crossed a click ringing it.
- `subtractive` - detuned oscillators through a resonant low-pass with its own envelope: pads, leads, basses, strings.
- `fm` - a sine moving another sine's phase (Chowning's FM): electric pianos, bells, basses.
- `pluck` - Karplus-Strong strings: guitar, harp, a picked bass; with drive and a speaker's tone, an electric guitar.
- `modal` - struck things, as decaying modes: bells, marimba, glass.
- `organ` - drawbars, a sine a harmonic.
- `vox` - a buzz through a vowel's formants: a wordless choir.
- `wind` - a flute voiced by a block or a fipple, a breath at a time: a near-pure tone led by its odd harmonics, breath
  noise around it, a chiff where the tongue starts it. A note marked `slur` is the fingers alone - the pitch moves in
  `fingers` seconds (a note's own `glide` where it names one: a hole shaded open) with no new attack; a breath goes on
  across notes that touch, starting soft (`soft`, a share of its pressure) and swelling in over `swell` seconds, and eases
  out over its last note, now and then (`falls`) sagging in pitch as it dies; a new breath on a line ends the last one's
  tail, as one flute plays one note. Held
  notes swell into breath vibrato. Each breath is drawn from its own number (the part's and where it starts in the
  song), so a breath made in a stream's window is the breath made whole - the part names where its buffer starts in
  the song as `from`, and is handed every note of a breath that touches it ([reach]).

A note's sound runs past its length by its release, and each part's notes are summed where they fall.
"""

from __future__ import annotations

import numpy as np
from scipy import signal

import dsp
from dsp import RATE

# A kit's hits are made once for each of HIT_STEPS velocities and HIT_VARIANTS takes, then laid as played.
HIT_STEPS = 10
HIT_VARIANTS = 3
# 808 hat oscillators (Hz), the metallic cluster.
HAT_TONES = (205.3, 304.4, 369.6, 522.7, 540.0, 800.0)
# A vowel's first three formants (Hz) and their bandwidths, a male voice's.
VOWELS = {
    "a": ((730.0, 1090.0, 2440.0), (90.0, 110.0, 160.0)),
    "o": ((570.0, 840.0, 2410.0), (80.0, 100.0, 150.0)),
    "u": ((300.0, 870.0, 2240.0), (60.0, 90.0, 150.0)),
    "e": ((530.0, 1840.0, 2480.0), (70.0, 110.0, 160.0)),
    "i": ((270.0, 2290.0, 3010.0), (60.0, 120.0, 180.0)),
}


def _p(params: dict, key: str, default):
    v = params.get(key, default)
    return type(default)(v) if isinstance(default, (int, float)) and not isinstance(default, bool) else v


def _place(buf: np.ndarray, at: int, sound: np.ndarray) -> None:
    """`sound` summed into `buf` from sample `at`, cut at either end."""
    n = buf.shape[-1]
    if at >= n or at + sound.shape[-1] <= 0:
        return
    s0 = max(0, -at)
    e = min(sound.shape[-1], n - at)
    buf[..., at + s0:at + e] += sound[..., s0:e]


# --- drums ------------------------------------------------------------------------------------------

def _kick(p: dict, vel: float, rng) -> np.ndarray:
    n = int(_p(p, "decay", 0.45) * 4 * RATE)
    t = dsp.seconds(n)
    lo, hi = _p(p, "pitch", 50.0), _p(p, "pitch", 50.0) * 2.0 ** _p(p, "sweep", 2.0)
    freq = lo + (hi - lo) * np.exp(-t / _p(p, "sweep_time", 0.035))
    ph, _ = dsp.phase(freq, n)
    body = np.sin(2 * np.pi * ph) * dsp.decay(n, _p(p, "decay", 0.45))
    click = dsp.butter(dsp.noise(n, rng), "bandpass", (1500.0, 7000.0)) * dsp.decay(n, 0.003)
    out = body + _p(p, "click", 0.3) * click
    return dsp.drive(out * (0.6 + 0.4 * vel), _p(p, "drive", 0.25))


def _snare(p: dict, vel: float, rng) -> np.ndarray:
    n = int(_p(p, "decay", 0.18) * 5 * RATE)
    t = dsp.seconds(n)
    tone = _p(p, "tone", 185.0)
    body = (np.sin(2 * np.pi * tone * t) + 0.6 * np.sin(2 * np.pi * tone * 1.78 * t)) * dsp.decay(n, _p(p, "body", 0.05))
    hiss = dsp.butter(dsp.noise(n, rng), "bandpass", (_p(p, "low", 1200.0), _p(p, "high", 8000.0)))
    hiss = hiss * dsp.decay(n, _p(p, "decay", 0.18))
    out = _p(p, "tone_mix", 0.5) * body + _p(p, "snap", 1.0) * hiss * 0.7
    return dsp.drive(out * vel, _p(p, "drive", 0.1))


def _hat(p: dict, vel: float, rng, open_: bool) -> np.ndarray:
    tau = _p(p, "open", 0.28) if open_ else _p(p, "decay", 0.04)
    n = int(tau * 6 * RATE)
    t = dsp.seconds(n)
    metal = np.zeros(n)
    tune = _p(p, "tune", 1.0)
    for f in HAT_TONES:
        metal += np.sign(np.sin(2 * np.pi * f * tune * 1.7 * t + rng.uniform(0, 6.28)))
    metal = metal / len(HAT_TONES) * _p(p, "metal", 0.6) + dsp.noise(n, rng) * (1.0 - _p(p, "metal", 0.6)) * 0.5
    out = dsp.butter(metal, "bandpass", (6500.0, 15000.0), 2) * dsp.decay(n, tau)
    return dsp.butter(out, "highpass", 5000.0) * vel * 1.6


def _clap(p: dict, vel: float, rng) -> np.ndarray:
    n = int(0.6 * RATE)
    burst = np.zeros(n)
    w = dsp.noise(n, rng)
    for k in range(4):
        at = int(k * _p(p, "spread", 0.011) * RATE)
        env = np.zeros(n)
        env[at:] = dsp.decay(n - at, 0.006 if k < 3 else _p(p, "decay", 0.16))
        burst += w * env
    return dsp.butter(burst, "bandpass", (_p(p, "tone", 1100.0), _p(p, "tone", 1100.0) * 3.5)) * vel * 1.3


def _tom(p: dict, vel: float, rng, pitch: float) -> np.ndarray:
    n = int(_p(p, "decay", 0.3) * 4 * RATE)
    t = dsp.seconds(n)
    freq = pitch * (1.0 + 0.5 * np.exp(-t / 0.04))
    ph, _ = dsp.phase(freq, n)
    out = np.sin(2 * np.pi * ph) * dsp.decay(n, _p(p, "decay", 0.3))
    out += 0.15 * dsp.butter(dsp.noise(n, rng), "bandpass", (pitch * 2, pitch * 8)) * dsp.decay(n, 0.02)
    return dsp.drive(out * vel, 0.2)


def _cymbal(p: dict, vel: float, rng, tau: float, bright: float) -> np.ndarray:
    n = int(tau * 4 * RATE)
    t = dsp.seconds(n)
    metal = np.zeros(n)
    for f in HAT_TONES:
        metal += np.sign(np.sin(2 * np.pi * f * 2.3 * t + rng.uniform(0, 6.28)))
    out = 0.4 * metal / len(HAT_TONES) + 0.6 * dsp.noise(n, rng)
    out = dsp.butter(out, "highpass", 3000.0 + 3000.0 * bright) * dsp.decay(n, tau, attack=0.002)
    return out * vel * 0.9


def _rim(p: dict, vel: float, rng) -> np.ndarray:
    n = int(0.12 * RATE)
    out = dsp.modal(n, (1700.0, 2400.0, 3500.0), (0.04, 0.03, 0.02), (1.0, 0.6, 0.3))
    return out * vel * 0.6


def _shaker(p: dict, vel: float, rng) -> np.ndarray:
    n = int(0.12 * RATE)
    env = np.clip(dsp.seconds(n) / 0.02, 0, 1) * dsp.decay(n, 0.03, attack=0.02)
    return dsp.butter(dsp.noise(n, rng), "highpass", 6000.0) * env * vel * 0.5


# A round skin's modes over its lowest (a circular membrane's), and how fast each dies beside it.
SKIN_MODES = (1.0, 1.594, 2.136, 2.296, 2.653, 2.918, 3.156)
SKIN_DECAYS = (1.0, 0.55, 0.4, 0.35, 0.28, 0.22, 0.18)


def _frame(p: dict, vel: float, rng, rim: bool) -> np.ndarray:
    """A frame drum struck with a soft beater: its skin's modes, the lowest bent down a little as the skin settles; near
    the rim (`rim`) the low modes barely sound and the stroke is short."""
    tau = _p(p, "decay", 0.55) * (0.35 if rim else 1.0)
    n = int(tau * 5 * RATE)
    t = dsp.seconds(n)
    f0 = _p(p, "pitch", 72.0)
    bend = 1.0 + 0.06 * vel * np.exp(-t / 0.05)
    out = np.zeros(n)
    for i, (r, d) in enumerate(zip(SKIN_MODES, SKIN_DECAYS)):
        lvl = (0.25 if i == 0 else 1.0 / (1.0 + 0.3 * i)) if rim else 1.0 / (1.0 + 0.9 * i)
        ph, _ = dsp.phase(f0 * r * bend, n, start=rng.uniform(0, 1))
        out += lvl * np.sin(2 * np.pi * ph) * dsp.decay(n, tau * d, attack=0.002)
    soft = _p(p, "soft", 0.6)  # how soft the beater is: the thump's top end
    thump = dsp.butter(dsp.noise(n, rng), "lowpass", 900.0 + 4000.0 * (1.0 - soft) + (2500.0 if rim else 0.0))
    out += 0.35 * thump * dsp.decay(n, 0.012)
    return out * vel * (0.5 if rim else 0.9)


def _rattle(p: dict, vel: float, rng) -> np.ndarray:
    """A gourd of seeds shaken once: a cloud of tiny clicks, thickest just after the shake."""
    n = int(0.4 * RATE)
    grains = np.zeros(n)
    tau = _p(p, "decay", 0.09)
    times = rng.exponential(tau, int(60 * vel) + 10)
    for at in (times * RATE).astype(int):
        if at < n:
            grains[at] += rng.uniform(0.3, 1.0) * rng.choice((-1.0, 1.0))
    seeds = dsp.butter(grains, "bandpass", (2500.0, 9000.0), 2)
    return seeds * vel * 0.8


# A corrugated metal board's modes over its lowest (a plate's, dense and inharmonic) and how long each rings beside the
# longest: the low ones die first, damped by the frame and the player's body, so no one pitch is left ringing; a metal
# thimble's own ring (Hz, seconds to -60 dB); a wooden frame's knock (Hz, seconds).
BOARD_MODES = (1.0, 1.43, 1.97, 2.61, 3.12, 3.88, 4.65, 5.71, 6.43, 7.32, 8.61, 9.84)
BOARD_RINGS = (0.3, 0.4, 0.55, 0.75, 0.9, 1.0, 1.0, 0.9, 0.8, 0.7, 0.6, 0.5)
THIMBLE_MODES = ((4100.0, 0.012), (6300.0, 0.008), (8900.0, 0.006))
FRAME_MODES = ((620.0, 0.05), (1180.0, 0.035), (2050.0, 0.022))


def _board_click(p: dict, n: int, ring: float) -> np.ndarray:
    """One thimble's knock on the board, as heard: the board's modes, rung for `ring` seconds (to -60 dB) and damped by
    the frame and the player, and the thimble's own short high ring - more of it the brighter the metal."""
    f0 = _p(p, "tune", 900.0)
    metal = _p(p, "metal", 0.4)
    board = dsp.modal(n, [f0 * r for r in BOARD_MODES], [ring * d for d in BOARD_RINGS],
                      [1.0 / (1.0 + abs(i - 4) * (0.9 - 0.5 * metal)) for i in range(len(BOARD_MODES))])
    thimble = dsp.modal(n, [f for f, _ in THIMBLE_MODES], [d for _, d in THIMBLE_MODES], (0.7, 0.45, 0.3))
    return board + 0.5 * metal * thimble


def _muffled(x: np.ndarray, p: dict) -> np.ndarray:
    """The board's sound as the room hears it: its top rolled off above `tone` Hz (the player's body and the frame
    soaking up the metal's shine), never a hard cut."""
    return dsp.butter(x, "lowpass", _p(p, "tone", 4200.0), 2)


def _scrape(p: dict, vel: float, rng, up: bool) -> np.ndarray:
    """Thimbles drawn across the ridges once: each ridge crossed a click ringing the board, as many a second as the
    hand's speed over the ridges' spacing - so the buzz rises and falls as the stroke speeds and slows - one thimble a
    finger, each a little behind the last and at its own speed, and the grit of metal dragged between ridges. Harder is
    faster as well as louder; an upstroke is lighter, shorter and a little slower."""
    stroke = _p(p, "stroke", 0.07) * (0.8 if up else 1.0)
    ring = _p(p, "ring", 0.08)
    n = int((stroke + 0.012 + ring) * RATE)
    t = dsp.seconds(n)
    spacing = max(_p(p, "spacing", 0.006), 1e-3)
    speed = _p(p, "speed", 1.2) * (0.65 + 0.35 * vel) * (0.85 if up else 1.0)
    clicks = np.zeros(n)
    drag = np.zeros(n)
    fingers = max(1, int(round(_p(p, "thimbles", 3))))
    for _ in range(fingers):
        lag = rng.uniform(0.0, 0.008)
        u = np.clip((t - lag) / stroke, 0.0, 1.0)
        v = speed * rng.uniform(0.93, 1.07) * np.sin(np.pi * u) ** 0.6
        ridges = np.floor(np.cumsum(v / spacing) / RATE + rng.uniform(0.0, 1.0))
        at = np.nonzero(np.diff(ridges) > 0)[0] + 1
        # the hand is never quite steady: each crossing a fraction of a millisecond early or late, and its own strength
        at = np.clip(at + rng.integers(-5, 6, at.size), 0, n - 1)
        np.add.at(clicks, at, rng.uniform(0.55, 1.0, at.size) * v[at] / speed)
        drag += v / speed
    sound = signal.fftconvolve(clicks, _board_click(p, int(ring * RATE), ring))[:n] / np.sqrt(fingers)
    grit = dsp.butter(dsp.noise(n, rng), "bandpass", (1500.0, 6000.0)) * drag / fingers
    out = sound * 0.35 + _p(p, "grit", 0.2) * grit
    return _muffled(out, p) * vel * (0.75 if up else 1.0)


def _tap(p: dict, vel: float, rng) -> np.ndarray:
    """A thimble struck square on the ridges: one click, the board left to ring a little longer than a scrape lets it."""
    ring = _p(p, "ring", 0.08) * 1.6
    n = int((ring + 0.01) * RATE)
    out = _board_click(p, n, ring)
    out += 0.3 * dsp.butter(dsp.noise(n, rng), "highpass", 3000.0) * dsp.decay(n, 0.002)
    return _muffled(out, p) * vel * 0.3


def _knock(p: dict, vel: float, rng) -> np.ndarray:
    """A thimble knocked on the board's wooden frame: a dry knock and the thimble's ring, the metal barely heard."""
    n = int(0.15 * RATE)
    wood = dsp.modal(n, [f for f, _ in FRAME_MODES], [d for _, d in FRAME_MODES], (1.0, 0.6, 0.35))
    thimble = dsp.modal(n, [f for f, _ in THIMBLE_MODES], [d for _, d in THIMBLE_MODES], (0.5, 0.3, 0.2))
    out = wood + 0.4 * thimble + 0.3 * dsp.butter(dsp.noise(n, rng), "bandpass", (1500.0, 6000.0)) * dsp.decay(n, 0.003)
    return out * vel * 0.5


# Each hit: (its sound, where it stands left to right, its level).
def _hit(name: str, params: dict, vel: float, rng) -> tuple[np.ndarray, float]:
    p = params.get(name, {}) if isinstance(params.get(name), dict) else {}
    if name == "kick":
        return _kick(p, vel, rng), 0.0
    if name == "snare":
        return _snare(p, vel, rng), 0.05
    if name == "ghost":  # the soft stroke between the backbeats the app is named for
        return _snare(params.get("snare", {}), vel * 0.3, rng), 0.05
    if name == "hat":
        return _hat(params.get("hat", {}), vel, rng, False), 0.3
    if name == "open_hat":
        return _hat(params.get("hat", {}), vel, rng, True), 0.3
    if name == "clap":
        return _clap(p, vel, rng), -0.05
    if name in ("tom_hi", "tom_mid", "tom_lo"):
        base = {"tom_hi": 220.0, "tom_mid": 160.0, "tom_lo": 110.0}[name]
        return _tom(params.get("tom", {}), vel, rng, base * float(params.get("tom", {}).get("tune", 1.0))), \
            {"tom_hi": -0.3, "tom_mid": 0.1, "tom_lo": 0.4}[name]
    if name == "crash":
        return _cymbal(p, vel, rng, float(p.get("decay", 1.4)), 0.5), -0.4
    if name == "ride":
        return _cymbal(p, vel, rng, float(p.get("decay", 0.9)), 1.0), 0.45
    if name == "rim":
        return _rim(p, vel, rng), 0.1
    if name == "shaker":
        return _shaker(p, vel, rng), 0.5
    if name in ("frame", "frame_rim"):
        return _frame(params.get("frame", {}), vel, rng, name == "frame_rim"), 0.0
    if name == "rattle":
        return _rattle(p, vel, rng), 0.35
    if name in ("scrape", "scrape_up"):
        return _scrape(params.get("board", {}), vel, rng, name == "scrape_up"), -0.05
    if name == "tap":
        return _tap(params.get("board", {}), vel, rng), 0.05
    if name == "knock":
        return _knock(params.get("board", {}), vel, rng), 0.1
    return np.zeros(1), 0.0


def kit(part: dict, n: int, rng) -> np.ndarray:
    """The kit's hits, each kind made once a velocity step and a variant (HIT_VARIANTS of them, taken in turn) and laid
    where it is played - a song's thousands of hits are a few dozen sounds."""
    params = part.get("instrument", {})
    out = np.zeros((2, n))
    made: dict = {}
    turn: dict = {}
    for note in part.get("notes", []):
        name = str(note.get("hit", "kick"))
        vel = round(float(note.get("vel", 0.9)) * HIT_STEPS) / HIT_STEPS
        k = turn.get(name, 0)
        turn[name] = (k + 1) % HIT_VARIANTS
        key = (name, vel, k)
        if key not in made:
            made[key] = _hit(name, params, vel, rng)
        sound, where = made[key]
        lvl = float((params.get(str(note.get("hit")), {}) or {}).get("level",
            1.0)) if isinstance(params.get(str(note.get("hit"))), dict) else 1.0
        _place(out, int(float(note["t"]) * RATE), dsp.pan(sound * lvl, where * float(params.get("width", 1.0))))
    return out


# --- pitched ----------------------------------------------------------------------------------------

def _pitch_curve(note: dict, n: int, params: dict, prev_midi) -> np.ndarray:
    """A note's pitch in Hz a sample: its own, glided to from the note before where the part glides, with vibrato
    once it has held a while."""
    midi = float(note["midi"])
    curve = np.full(n, midi)
    glide = float(params.get("glide", 0.0))
    if glide > 0.0 and prev_midi is not None:
        k = min(n, int(glide * RATE))
        curve[:k] = midi + (prev_midi - midi) * np.exp(-np.arange(k) / max(glide * RATE / 4.0, 1.0))
    vib = float(params.get("vibrato", 0.0))  # semitones deep
    if vib > 0.0:
        t = dsp.seconds(n)
        wait = float(params.get("vibrato_delay", 0.25))
        ramp = np.clip((t - wait) / 0.25, 0.0, 1.0)
        curve = curve + vib * ramp * np.sin(2 * np.pi * float(params.get("vibrato_rate", 5.5)) * t)
    return dsp.midi_hz(curve)


def _sounding(note: dict, release: float) -> tuple[int, int, float]:
    at = int(float(note["t"]) * RATE)
    gate = max(float(note.get("len", 0.25)), 0.01)
    return at, int((gate + release) * RATE), gate


def subtractive(part: dict, n: int, rng) -> np.ndarray:
    p = part.get("instrument", {})
    amp = p.get("amp", {"a": 0.005, "d": 0.3, "s": 0.7, "r": 0.2})
    fenv = p.get("fenv", {"a": 0.005, "d": 0.4, "s": 0.3, "r": 0.3})
    waves = p.get("waves", [{"wave": "saw", "level": 1.0, "detune": 0.0, "octave": 0}])
    voices = max(int(p.get("unison", 1)), 1)
    spread = float(p.get("spread", 12.0))  # cents across the unison
    width = float(p.get("width", 0.6))
    cutoff = float(p.get("cutoff", 1200.0))
    env_oct = float(p.get("env", 2.0))
    key = float(p.get("key", 0.5))
    res = float(p.get("res", 0.8))
    poles = int(p.get("poles", 2))
    out = np.zeros((2, n))
    prev = None
    for note in part.get("notes", []):
        at, m, gate = _sounding(note, float(amp.get("r", 0.2)) * 1.5)
        vel = float(note.get("vel", 0.8))
        hz = _pitch_curve(note, m, p, prev if p.get("glide") else None)
        prev = float(note["midi"])
        sig = np.zeros((2, m))
        for v in range(voices):
            off = 0.0 if voices == 1 else (v / (voices - 1) - 0.5) * spread
            pos = 0.0 if voices == 1 else (v / (voices - 1) - 0.5) * 2.0 * width
            mono = np.zeros(m)
            for w in waves:
                f = hz * 2.0 ** (float(w.get("octave", 0)) + (float(w.get("detune", 0.0)) + off) / 1200.0)
                ph, dt = dsp.phase(f, m, start=rng.uniform(0, 1))
                fn = dsp.WAVES.get(str(w.get("wave", "saw")), dsp.saw)
                mono += float(w.get("level", 1.0)) * (fn(ph, dt, float(w.get("width", 0.5))) if fn is dsp.pulse else fn(ph, dt))
            sig += dsp.pan(mono / np.sqrt(voices), pos)
        if float(p.get("sub", 0.0)) > 0.0:
            ph, dt = dsp.phase(hz / 2.0, m)
            sig += dsp.pan(float(p["sub"]) * dsp.sine(ph), 0.0)
        if float(p.get("noise", 0.0)) > 0.0:
            sig += dsp.pan(float(p["noise"]) * dsp.noise(m, rng, "pink") * 0.3, 0.0)
        fe = dsp.adsr(m, gate, float(fenv["a"]), float(fenv["d"]), float(fenv["s"]), float(fenv["r"]))
        track = (float(hz[0]) / 261.6) ** key
        cut = np.clip(cutoff * track * 2.0 ** (env_oct * fe * (0.5 + 0.5 * vel)), 30.0, RATE * 0.45)
        sig = np.stack([dsp.lowpass(sig[c], cut, res, poles=poles) for c in range(2)])
        env = dsp.adsr(m, gate, float(amp["a"]), float(amp["d"]), float(amp["s"]), float(amp["r"]))
        _place(out, at, sig * env * vel)
    return dsp.drive(out * 0.35, float(p.get("drive", 0.0)))


def fm(part: dict, n: int, rng) -> np.ndarray:
    p = part.get("instrument", {})
    amp = p.get("amp", {"a": 0.002, "d": 1.2, "s": 0.0, "r": 0.4})
    ratio = float(p.get("ratio", 1.0))
    index = float(p.get("index", 2.0))
    index_decay = float(p.get("index_decay", 0.6))
    tine = float(p.get("tine", 0.0))  # the struck bar's bright partial
    out = np.zeros(n)
    for note in part.get("notes", []):
        at, m, gate = _sounding(note, float(amp.get("r", 0.4)) * 1.5)
        vel = float(note.get("vel", 0.8))
        hz = _pitch_curve(note, m, p, None)
        t = dsp.seconds(m)
        cph, _ = dsp.phase(hz, m)
        mph, _ = dsp.phase(hz * ratio, m)
        idx = index * (0.4 + 0.6 * vel) * (0.25 + 0.75 * np.exp(-t / max(index_decay, 1e-3)))
        tone = np.sin(2 * np.pi * cph + idx * np.sin(2 * np.pi * mph))
        if tine > 0.0:
            tph, _ = dsp.phase(hz * float(p.get("tine_ratio", 14.0)), m)
            tone += tine * np.sin(2 * np.pi * tph) * np.exp(-t / 0.08)
        env = dsp.adsr(m, gate, float(amp["a"]), float(amp["d"]), float(amp["s"]), float(amp["r"]))
        _place(out, at, tone * env * vel)
    stereo = dsp.pan(out * 0.4, 0.0)
    if float(p.get("tremolo", 0.0)) > 0.0:  # a suitcase piano's pan
        t = dsp.seconds(n)
        lfo = float(p["tremolo"]) * np.sin(2 * np.pi * float(p.get("tremolo_rate", 4.0)) * t)
        stereo = np.stack([stereo[0] * (1 - lfo), stereo[1] * (1 + lfo)])
    return dsp.drive(stereo, float(p.get("drive", 0.0)))


def pluck(part: dict, n: int, rng) -> np.ndarray:
    p = part.get("instrument", {})
    decay_s = float(p.get("decay", 2.0))
    bright = float(p.get("bright", 0.5))
    pick = float(p.get("pick", 0.12))
    damp = float(p.get("damp", 0.0))  # a palm on the strings: each note stopped at its length
    out = np.zeros(n)
    for note in part.get("notes", []):
        at = int(float(note["t"]) * RATE)
        gate = float(note.get("len", 0.5))
        hold = gate if damp > 0.0 else decay_s * 1.2
        m = int((hold + 0.08) * RATE)
        vel = float(note.get("vel", 0.8))
        s = dsp.karplus(m, float(dsp.midi_hz(float(note["midi"]))), decay_s * (1.0 - 0.8 * damp), bright * (0.6 + 0.4 * vel), rng,
                        pick=pick)
        if damp > 0.0 or gate < decay_s:
            stop = int(gate * RATE)
            if stop < m:
                s[stop:] *= np.exp(-np.arange(m - stop) / (0.02 * RATE))
        _place(out, at, s * vel)
    body = dsp.butter(out, "lowpass", float(p.get("tone", 5000.0)), 2)
    if float(p.get("drive", 0.0)) > 0.0:  # an amp and its speaker: drive, the low end tightened, the fizz rolled off
        body = dsp.drive(dsp.butter(body, "highpass", 90.0) * 2.5, float(p["drive"]))
        body = dsp.butter(body, "lowpass", float(p.get("cab", 4200.0)), 4)
    stereo = dsp.pan(body * 0.5, float(p.get("pan", 0.0)))
    return stereo


def modal_part(part: dict, n: int, rng) -> np.ndarray:
    """Struck things, each pitch's ringing made once (its modes, each a sine dying over its time, summed) and convolved
    with an impulse at every note of that pitch - over just the stretch where it is played. (A note's modes laid one
    by one cost minutes over a song of struck chords.)"""
    from scipy import signal as _sig
    p = part.get("instrument", {})
    ratios = p.get("ratios", [1.0, 2.0, 2.76, 5.4, 8.93])
    decays = p.get("decays", [2.5, 1.6, 1.0, 0.5, 0.3])
    amps = p.get("amps", [1.0, 0.5, 0.35, 0.2, 0.1])
    length = float(p.get("length", 1.0))
    ring = int(max(decays) * length * 1.3 * RATE)
    strike = dsp.butter(dsp.noise(int(0.004 * RATE), rng), "highpass", 2000.0) * float(p.get("hardness", 0.2))
    out = np.zeros(n)
    by_pitch: dict = {}
    for note in part.get("notes", []):
        by_pitch.setdefault(float(note["midi"]), []).append(note)
    for midi, notes in by_pitch.items():
        f0 = float(dsp.midi_hz(midi))
        ir = dsp.modal(ring, [f0 * float(r) for r in ratios], [float(d) * length for d in decays], amps)
        ir[:len(strike)] += strike
        at = [int(float(nt["t"]) * RATE) for nt in notes]
        a = min(at)  # may be before the buffer: a note struck earlier still rings into it
        b = min(max(at) + 1, n)
        if a >= n or b <= a:
            continue
        hits = np.zeros(b - a)
        for t, nt in zip(at, notes):
            if a <= t < b:
                hits[t - a] += float(nt.get("vel", 0.8))
        y = _sig.oaconvolve(hits, ir)
        lo, e = max(a, 0), min(n, a + len(y))
        if e > lo:
            out[lo:e] += y[lo - a:e - a]
    return dsp.pan(out * 0.3, 0.0)


def organ(part: dict, n: int, rng) -> np.ndarray:
    p = part.get("instrument", {})
    bars = p.get("drawbars", [0.8, 0.6, 1.0, 0.0, 0.4, 0.0, 0.0, 0.0, 0.2])
    harmonics = [0.5, 1.5, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 8.0]
    amp = p.get("amp", {"a": 0.01, "d": 0.1, "s": 1.0, "r": 0.08})
    out = np.zeros(n)
    for note in part.get("notes", []):
        at, m, gate = _sounding(note, float(amp["r"]) * 1.5)
        hz = _pitch_curve(note, m, p, None)
        tone = np.zeros(m)
        for h, lvl in zip(harmonics, bars):
            if lvl > 0.0:
                ph, _ = dsp.phase(hz * h, m)
                tone += float(lvl) * dsp.sine(ph)
        click = dsp.butter(dsp.noise(int(0.003 * RATE), rng), "highpass", 1500.0) * float(p.get("click", 0.15))
        tone[:len(click)] += click
        env = dsp.adsr(m, gate, float(amp["a"]), float(amp["d"]), float(amp["s"]), float(amp["r"]))
        _place(out, at, tone * env * float(note.get("vel", 0.8)))
    stereo = dsp.pan(out * 0.18, 0.0)
    return dsp.chorus(stereo, 2.0, float(p.get("leslie", 5.8)), float(p.get("leslie_mix", 0.4)))


def vox(part: dict, n: int, rng) -> np.ndarray:
    p = part.get("instrument", {})
    amp = p.get("amp", {"a": 0.4, "d": 0.5, "s": 0.85, "r": 0.8})
    vowel = VOWELS.get(str(p.get("vowel", "a")), VOWELS["a"])
    out = np.zeros(n)
    for note in part.get("notes", []):
        at, m, gate = _sounding(note, float(amp["r"]) * 1.5)
        hz = _pitch_curve(note, m, {**p, "vibrato": float(p.get("vibrato", 0.15))}, None)
        ph, dt = dsp.phase(hz, m, start=rng.uniform(0, 1))
        buzz = dsp.saw(ph, dt) + 0.1 * dsp.noise(m, rng)
        sung = np.zeros(m)
        for (f, bw), gain in zip(zip(*vowel), (1.0, 0.7, 0.35)):
            sung += gain * dsp.butter(buzz, "bandpass", (max(f - bw, 50.0), f + bw), 2)
        env = dsp.adsr(m, gate, float(amp["a"]), float(amp["d"]), float(amp["s"]), float(amp["r"]))
        _place(out, at, sung * env * float(note.get("vel", 0.8)))
    return dsp.chorus(dsp.pan(out * 0.8, 0.0), 6.0, 0.4, 0.7)


# --- wind -------------------------------------------------------------------------------------------

# A gap shorter than this (seconds) between two notes of a line is no new breath.
BREATH_GAP = 0.08
# A note held at least this long (seconds) swells into vibrato.
HELD = 0.5
# A breath's last note eases to this share of its pressure over its last EASE seconds (at most EASE_SHARE of it).
EASED = 0.38
EASE = 1.4
EASE_SHARE = 0.5
# A breath's tail runs this many of its release times past its last note (about -52 dB), its last TAPER seconds faded
# to silence.
TAIL = 6.0
TAPER = 0.15
# A note the tongue starts inside a breath dips to this share of its pressure and swells back over TONGUE_SWELL seconds.
TONGUED = 0.75
TONGUE_SWELL = 0.12
# Seconds a breath's tail takes to stop where the next breath on its line begins.
CUT = 0.04
# Seconds a fall takes, from where the breath lets go.
FALL = 0.45
# How far a note of a method reaches, in seconds: [past its end, before its start] - what is made over a stretch needs
# every note reaching into it (a wind's whole breath, either way); the rest REACH_DEFAULT (a release, a struck note's
# ring, and nothing ahead).
REACH = {"wind": (16.0, 16.0)}
REACH_DEFAULT = (6.0, 0.0)


def reach(part: dict) -> tuple:
    """How far a note of `part` reaches, in seconds: (past its end, before its start)."""
    return REACH.get(str(part.get("instrument", {}).get("method", "")), REACH_DEFAULT)


def _lines(notes: list) -> list:
    """Notes split into lines one breath plays at a time: each note to the first line whose last note has ended."""
    lines: list = []
    for nt in sorted(notes, key=lambda x: float(x["t"])):
        t = float(nt["t"])
        for line in lines:
            last = line[-1]
            if float(last["t"]) + float(last.get("len", 0.25)) <= t + 1e-3:
                line.append(nt)
                break
        else:
            lines.append([nt])
    return lines


def _breaths(line: list) -> list:
    """A line's notes grouped into breaths: one goes on while each note starts as the one before it ends."""
    out: list = []
    for nt in line:
        if out:
            last = out[-1][-1]
            if float(nt["t"]) - float(last["t"]) - float(last.get("len", 0.25)) < BREATH_GAP:
                out[-1].append(nt)
                continue
        out.append([nt])
    return out


def _breath(notes: list, p: dict, rng) -> tuple[int, np.ndarray]:
    """One breath's sound, mono, and the sample it starts at."""
    attack = float(p.get("attack", 0.05))
    release = float(p.get("release", 0.25))
    fingers = float(p.get("fingers", 0.012))
    t0 = float(notes[0]["t"])
    end = float(notes[-1]["t"]) + float(notes[-1].get("len", 0.25))
    m = int((end - t0 + release * TAIL) * RATE)
    gate = int((end - t0) * RATE)
    t = dsp.seconds(m)
    midi = np.zeros(m)
    press = np.zeros(m)  # breath pressure, 0-1
    vib = np.zeros(m)  # how far into its vibrato each sample is, 0-1
    onsets = []  # samples where the tongue starts a note
    prev = None
    for i, nt in enumerate(notes):
        a = int((float(nt["t"]) - t0) * RATE)
        b = int((float(notes[i + 1]["t"]) - t0) * RATE) if i + 1 < len(notes) else m
        a, b = max(0, min(a, m)), max(0, min(b, m))
        if b <= a:
            continue
        k = np.arange(b - a)
        target = float(nt["midi"])
        if prev is None:
            midi[a:b] = target
        else:
            glide = float(nt.get("glide", fingers))
            midi[a:b] = target + (prev - target) * np.exp(-k / max(glide * RATE / 3.0, 1.0))
        prev = target
        length = float(nt.get("len", 0.25))
        press[a:b] = float(nt.get("vel", 0.8))
        if length >= HELD:  # a held note swells a little, then eases
            x = np.clip(k / (length * RATE), 0.0, 1.0)
            press[a:b] *= 0.9 + 0.12 * np.sin(np.pi * np.minimum(x * 1.3, 1.0))
            vib[a:b] = np.clip((k / RATE - 0.3) / 0.45, 0.0, 1.0)
        if i == 0 or not nt.get("slur"):
            onsets.append(a)
        elif a > 0:  # a finger lifting or landing: a breath of a dip
            press[a:min(b, a + int(0.018 * RATE))] *= 0.88
    # the breath swells in from soft, and a note the tongue starts inside it a little
    sw = min(int(float(p.get("swell", 0.4)) * RATE), m)
    if sw > 0:
        soft = float(p.get("soft", 0.35))
        x = np.linspace(0.0, 1.0, sw)
        press[:sw] *= soft + (1.0 - soft) * x * x * (3.0 - 2.0 * x)
    for o in onsets[1:]:
        d = min(int(TONGUE_SWELL * RATE), m - o)
        x = np.linspace(0.0, 1.0, d)
        press[o:o + d] *= TONGUED + (1.0 - TONGUED) * x * x * (3.0 - 2.0 * x)
    # the last note eases out: the breath letting go, never a cliff
    la = int((float(notes[-1]["t"]) - t0) * RATE)
    ease = min(int(EASE * RATE), int((gate - la) * EASE_SHARE))
    if ease > 0:
        x = np.linspace(0.0, 1.0, ease)
        press[gate - ease:gate] *= 1.0 - (1.0 - EASED) * x * x * (3.0 - 2.0 * x)
    # the breath's own shape: in at its attack, out over its release
    env = np.ones(m)
    ka = max(int(attack * RATE), 1)
    env[:ka] = np.sin(np.linspace(0.0, np.pi / 2.0, ka)) ** 2
    if gate < m:
        env[gate:] = np.exp(-np.arange(m - gate) / max(release * RATE, 1.0))
        press[gate:] = press[gate - 1] if gate > 0 else 0.8
    for o in onsets[1:]:  # the tongue stops the air a moment
        d = min(int(0.03 * RATE), m - o)
        env[o:o + d] *= 1.0 - 0.65 * np.sin(np.linspace(0.0, np.pi, d))
    # now and then a held last note sags in pitch as the breath dies
    fall = float(p.get("fall", 0.0))
    if fall > 0.0 and float(notes[-1].get("len", 0.25)) >= HELD and gate < m and rng.uniform() < float(p.get("falls", 1.0)):
        x = np.clip(np.arange(m - gate) / (FALL * RATE), 0.0, 1.5)
        midi[gate:] -= fall * x * x
    # breath vibrato: the pressure pulses, the pitch follows a little
    rate_hz = float(p.get("vibrato_rate", 5.0)) * (1.0 + 0.04 * float(rng.standard_normal()))
    lfo = np.sin(2 * np.pi * rate_hz * t + rng.uniform(0, 6.28))
    wander = dsp.butter(dsp.noise(m, rng), "lowpass", 2.5) * 6.0
    midi = midi + float(p.get("vibrato", 0.15)) * vib * lfo + 0.05 * wander
    pr = press * (1.0 + float(p.get("pulse", 0.25)) * vib * lfo) * (1.0 + 0.03 * wander)
    ph, _ = dsp.phase(dsp.midi_hz(midi), m, start=rng.uniform(0, 1))
    # the tone: harmonics brighter as the breath presses
    tone = np.zeros(m)
    for h, amp in enumerate(p.get("harmonics", [1.0, 0.1, 0.2, 0.04, 0.06])):
        if float(amp) > 0.0:
            tone += float(amp) * np.clip(pr, 0.0, 1.5) ** (0.6 * h) * np.sin(2 * np.pi * (h + 1) * ph)
    # the chiff: the octave speaking first and a puff of noise where the tongue starts a note
    chiff = float(p.get("chiff", 0.4))
    puff = np.zeros(m)
    for o in onsets:
        d = min(int(0.06 * RATE), m - o)
        k = np.arange(d) / RATE
        hard = chiff * float(press[o])  # a soft breath starts with a soft puff
        tone[o:o + d] += hard * 0.6 * np.exp(-k / 0.025) * np.sin(2 * np.pi * 2.0 * ph[o:o + d])
        puff[o:o + d] += hard * np.exp(-k / 0.018)
    # breath: a band of noise around the first two harmonics, and the hiss of the air at the edge
    air = dsp.noise(m, rng, "pink")
    band = dsp.butter(air, "lowpass", 140.0) * 6.0
    band2 = dsp.butter(dsp.noise(m, rng), "lowpass", 220.0) * 3.0
    hiss = dsp.butter(dsp.noise(m, rng), "bandpass", (1800.0, 7000.0))
    breath = float(p.get("breath", 0.2))
    noise = breath * (band * np.sin(2 * np.pi * ph) + 0.5 * band2 * np.sin(4 * np.pi * ph) + 0.35 * hiss)
    noise += 0.5 * puff * hiss
    out = (tone + noise * (0.7 + 0.5 * np.clip(pr, 0.0, 1.5))) * env * np.clip(pr, 0.0, 1.5)
    k = min(int(TAPER * RATE), m)  # the tail taken to silence, never cut
    out[m - k:] *= np.linspace(1.0, 0.0, k)
    return int(round(t0 * RATE)), out


def wind(part: dict, n: int, rng) -> np.ndarray:
    """A breath at a time on each line the notes make (a drone and its tune are two lines), each drawn from its own
    number: the part's and the millisecond of the song it starts at."""
    p = part.get("instrument", {})
    base = int(rng.integers(0, 2 ** 62))
    origin = float(part.get("from", 0.0))
    out = np.zeros(n)
    for line in _lines(part.get("notes", [])):
        breaths = _breaths(line)
        for i, notes in enumerate(breaths):
            own = np.random.default_rng([base, max(int(round((origin + float(notes[0]["t"])) * 1000.0)), 0)])
            at, sound = _breath(notes, p, own)
            if i + 1 < len(breaths):  # the next breath ends this one's tail
                stop = int(round(float(breaths[i + 1][0]["t"]) * RATE)) - at
                if 0 < stop < sound.shape[-1]:
                    k = min(int(CUT * RATE), stop)
                    sound[stop - k:stop] *= np.cos(np.linspace(0.0, np.pi / 2.0, k)) ** 2
                    sound[stop:] = 0.0
            _place(out, at, sound)
    return dsp.pan(out * 0.3, 0.0)


METHODS = {"kit": kit, "subtractive": subtractive, "fm": fm, "pluck": pluck, "modal": modal_part, "organ": organ,
           "vox": vox, "wind": wind}


def render(part: dict, n: int, rng) -> np.ndarray:
    """A part's sound, [2, n]: its instrument's method over its notes."""
    method = str(part.get("instrument", {}).get("method", "subtractive"))
    if method not in METHODS:
        raise ValueError(f"no instrument is made by '{method}'")
    return METHODS[method](part, n, rng)
