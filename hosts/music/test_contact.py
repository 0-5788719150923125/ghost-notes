#!/usr/bin/env python3
"""contact.py held to what the motion says.

    <music_venv>/bin/python test_contact.py [--demo DIR]

Held, each against a control that must differ:
- a pure function: the same lanes and seed are the same samples (another seed, other samples);
- faster is brighter and louder: fur rubbed at 0.3 m/s against 0.05 m/s, a block scraped quick against slow;
- harder is louder: the same scrape at 3 N against 0.5 N;
- the side heard: a rub on the left of the windscreen is louder in the left ear and reaches it first (the right side the
  other way round); one at the back (the camera's side) is darker than one at the front (the chair's) at the same distance;
- a window of a longer act is its own length once the run before it is dropped, eased in at equal power; a batch makes every
  window in one process, saying each one's result; a window that runs too long before itself is refused;
- near is louder: a tap on the camera across the room is quieter than one on the microphone's body;
- a hit's softness: a fingertip's tap is darker than a nail's on the same body;
- glass rings when struck: a nail's tap on a glass tumbler is high and bright, most of it over 1.5 kHz (control: the same tap
  on a plastic tumbler is darker), and a liquid in it lowers its ring;
- a slosh is heard as its liquid moves, more as it moves faster (control: a liquid barely stirred, as a tap stirs it, is
  silent), and it is as wide as its vessel: in a tumbler higher and much quieter than in a pail (the control); it comes in
  bloops, most of it in a few short moments at its surges (control: its wash turned up and its bloops off spreads it evenly,
  as a sea's noise is);
- a layer is tuned alone: a slosh's level knob turned down lowers the slosh and leaves the act's hits as they were (control:
  the same act untuned), its tilt brightens it, and a tune naming no layer, no knob, or a number outside its row is refused,
  saying why; each layer's heard numbers are written beside the WAV;
- stick-slip: a slow, hard scrape has the creak's regular slips (its envelope periodic at speed / SLIP_STEP), a quick one
  does not;
- nothing clips (the limiter's ceiling), the edges never click (the first and last samples near silence);
- a spec past its bounds is refused, saying why, and one with no play or another's; contact.py writes the WAV and the
  done file;
- the app and the host read one set, data/sounds/hands.json: its materials, bodies and kinds are contact.py's (it holds none
  of its own), each a row, and every tool the studio's acts name is one of its materials.

`--demo DIR` also writes each sound held here to DIR, for the ear.
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import numpy as np  # noqa: E402

import contact  # noqa: E402

FAILS = 0
LR = 300.0
R = 0.088   # the windscreen's radius


def ok(cond: bool, msg: str) -> None:
    global FAILS
    print(("ok    " if cond else "FAIL  ") + msg)
    if not cond:
        FAILS += 1


def lanes(secs: float, at, speed, force) -> dict:
    """Lanes for `secs` seconds: `at` a point or a function of time (s) to a point, speed and force numbers or functions."""
    t = np.arange(int(secs * LR)) / LR
    sp = speed(t) if callable(speed) else np.full_like(t, float(speed))
    fo = force(t) if callable(force) else np.full_like(t, float(force))
    if callable(at):
        p = np.array([at(tt) for tt in t])
    else:
        p = np.tile(np.asarray(at, dtype=float), (t.size, 1))
    return {"x": p[:, 0].tolist(), "y": p[:, 1].tolist(), "z": p[:, 2].tolist(), "speed": sp.tolist(), "force": fo.tolist()}


def envelope(t: np.ndarray, secs: float) -> np.ndarray:
    """Pressed in over a quarter second and let go over the last quarter (a hand lands and lifts)."""
    return np.clip(t / 0.25, 0.0, 1.0) * np.clip((secs - t) / 0.25, 0.0, 1.0)


def rub(secs: float, at, speed: float, force: float, kind="rub", on="fur", by="skin", body=None, seed=1, wobble=0.1) -> dict:
    c = {"kind": kind, "on": on, "by": by,
         "lanes": lanes(secs, at, lambda t: speed * envelope(t, secs) * (1.0 + wobble * np.sin(2 * np.pi * 2.3 * t)),
                        lambda t: force * envelope(t, secs))}
    if body:
        c["body"] = body
    return {"play": "contact", "secs": secs, "tail": 0.4, "seed": seed, "lane_rate": LR, "contacts": [c], "hits": []}


def mid(x: np.ndarray, secs: float) -> np.ndarray:
    a, b = int(0.4 * contact.RATE), int((secs - 0.4) * contact.RATE)
    return x[:, a:b]


def db(x: np.ndarray) -> float:
    return float(20.0 * np.log10(np.sqrt(np.mean(x * x)) + 1e-12))


def centroid(x: np.ndarray) -> float:
    mono = x.mean(axis=0) if x.ndim == 2 else x
    spec = np.abs(np.fft.rfft(mono * np.hanning(mono.size)))
    hz = np.fft.rfftfreq(mono.size, 1.0 / contact.RATE)
    return float(np.sum(spec * hz) / (np.sum(spec) + 1e-12))


def onset_lag(x: np.ndarray) -> int:
    """Samples by which the left ear's onset leads the right's (positive: left first)."""
    def first(ch):
        a = np.abs(ch)
        return int(np.argmax(a > a.max() * 0.2))
    return first(x[1]) - first(x[0])


def main(argv: list[str]) -> int:
    demo = Path(argv[argv.index("--demo") + 1]) if "--demo" in argv else None
    made = {}

    def make(name: str, spec: dict) -> np.ndarray:
        why = contact.check(spec)
        if why:
            raise ValueError(name + ": " + why)
        x = contact.render(spec)
        made[name] = x
        return x

    secs = 3.0
    left = [-R, 0.0, 0.0]
    right = [R, 0.0, 0.0]
    back = [0.0, 0.0, R]
    front = [0.0, 0.0, -R]

    # a pure function
    a = make("fur_rub", rub(secs, back, 0.12, 1.0))
    b = contact.render(rub(secs, back, 0.12, 1.0))
    c = contact.render(rub(secs, back, 0.12, 1.0, seed=2))
    ok(np.array_equal(a, b), "the same lanes and seed are the same samples")
    ok(not np.allclose(a, c), "another seed is other samples (the control)")

    # faster: brighter and louder
    slow = make("fur_slow", rub(secs, back, 0.05, 1.0))
    quick = make("fur_quick", rub(secs, back, 0.3, 1.0))
    ok(db(mid(quick, secs)) > db(mid(slow, secs)) + 4.0,
       "fur rubbed at 0.3 m/s is louder than at 0.05 (%.1f against %.1f dB)" % (db(mid(quick, secs)), db(mid(slow, secs))))
    ok(centroid(mid(quick, secs)) > centroid(mid(slow, secs)) * 1.3,
       "...and brighter (%.0f against %.0f Hz)" % (centroid(mid(quick, secs)), centroid(mid(slow, secs))))
    block = {"shape": "bar", "size": [0.1, 0.06, 0.025], "material": "wood"}
    sc_slow = make("scrape_slow", rub(secs, [0.0, -0.05, 0.12], 0.04, 1.0, "scrape", "wood", "wood", block))
    sc_quick = make("scrape_quick", rub(secs, [0.0, -0.05, 0.12], 0.25, 1.0, "scrape", "wood", "wood", block))
    ok(centroid(mid(sc_quick, secs)) > centroid(mid(sc_slow, secs)) * 1.2,
       "a block scraped quick is brighter than slow (%.0f against %.0f Hz)" % (centroid(mid(sc_quick, secs)),
           centroid(mid(sc_slow, secs))))
    ok(db(mid(sc_quick, secs)) > db(mid(sc_slow, secs)) + 3.0, "...and louder")
    # harder: louder
    soft = make("scrape_soft", rub(secs, [0.0, -0.05, 0.12], 0.12, 0.5, "scrape", "wood", "wood", block))
    firm = make("scrape_firm", rub(secs, [0.0, -0.05, 0.12], 0.12, 3.0, "scrape", "wood", "wood", block))
    ok(db(mid(firm, secs)) > db(mid(soft, secs)) + 3.0,
       "the same scrape at 3 N is louder than at 0.5 N (%.1f against %.1f dB)" % (db(mid(firm, secs)), db(mid(soft, secs))))

    # the side heard
    lft = make("fur_left", rub(secs, left, 0.12, 1.0))
    rgt = make("fur_right", rub(secs, right, 0.12, 1.0))
    ml, mr = mid(lft, secs), mid(rgt, secs)
    ok(db(ml[0:1]) > db(ml[1:2]) + 6.0, "a rub on the left is louder in the left ear (%.1f against %.1f dB)" % (db(ml[0:1]),
        db(ml[1:2])))
    ok(db(mr[1:2]) > db(mr[0:1]) + 6.0, "...and one on the right in the right ear (the control)")
    tap_l = make("tap_left", {"play": "contact", "secs": 0.6, "tail": 0.2, "seed": 1, "lane_rate": LR, "contacts": [],
                              "hits": [{"t": 0.1, "speed": 0.4, "on": "fur", "by": "skin", "at": left}]})
    ok(onset_lag(tap_l) > 5, "a tap on the left reaches the left ear first (by %d samples)" % onset_lag(tap_l))
    bk = make("fur_back", rub(secs, front, 0.12, 1.0))
    fr = make("fur_front", rub(secs, back, 0.12, 1.0))
    ok(centroid(mid(bk, secs)) < centroid(mid(fr, secs)) * 0.95,
       "behind (the camera's side) is darker than in front (the chair's: %.0f against %.0f Hz)" % (centroid(mid(bk, secs)),
           centroid(mid(fr, secs))))

    # near is louder, a fingertip darker than a nail
    shell = {"shape": "shell", "size": [0.13, 0.09, 0.08], "material": "plastic"}
    tube = {"shape": "tube", "size": [0.12, 0.06, 0.06], "material": "metal"}
    hit = lambda at, by, body: {"play": "contact", "secs": 0.8, "tail": 0.6, "seed": 1, "lane_rate": LR, "contacts": [],
                               "hits": [{"t": 0.05, "speed": 0.35, "on": body["material"], "by": by, "at": at, "body": body}]}
    far_tap = make("tap_camera_far", hit([0.0, 0.16, -0.85], "nail", shell))
    near_tap = make("tap_mic_body", hit([0.0, -0.14, 0.03], "nail", tube))
    ok(db(near_tap) > db(far_tap) + 6.0, "a tap on the microphone's body is louder than one on the camera across the room "
       "(%.1f against %.1f dB)" % (db(near_tap), db(far_tap)))
    finger = make("tap_shell_finger", hit([0.0, 0.0, -0.2], "skin", shell))
    nail = make("tap_shell_nail", hit([0.0, 0.0, -0.2], "nail", shell))
    ok(centroid(finger) < centroid(nail) * 0.8,
        "a fingertip's tap is darker than a nail's (%.0f against %.0f Hz)" % (centroid(finger), centroid(nail)))

    # stick-slip: the creak's slips, periodic at speed / SLIP_STEP
    def periodic_at(x: np.ndarray, hz: float) -> float:
        """How far the envelope's power round `hz` (within a tenth: a creak's slips jitter) stands over the bands either
        side of it (between its harmonics)."""
        env = np.abs(x.mean(axis=0)).reshape(-1, 44).mean(axis=1)   # a 1 kHz envelope
        env = env - env.mean()
        spec = np.abs(np.fft.rfft(env * np.hanning(env.size))) ** 2
        f = np.fft.rfftfreq(env.size, 44 / contact.RATE)
        at = spec[np.abs(f - hz) < 0.1 * hz].mean()
        beside = spec[((f > 0.55 * hz) & (f < 0.75 * hz)) | ((f > 1.3 * hz) & (f < 1.5 * hz))].mean()
        return float(at / (beside + 1e-18))
    v_slow = 0.012
    creak = make("scrape_creak", rub(4.0, [0.0, -0.05, 0.12], v_slow, 3.5, "scrape", "wood", "wood", block, wobble=0.0))
    hz = v_slow / contact.SLIP_STEP
    cm = mid(creak, 4.0)
    cm = cm[:, : cm.shape[1] // 44 * 44]
    qm = mid(sc_quick, secs)
    qm = qm[:, : qm.shape[1] // 44 * 44]
    ok(periodic_at(cm, hz) > 3.0, "a slow, hard scrape creaks: slips every %.2f mm, %.0f a second (peak %.1f over the floor)"
       % (contact.SLIP_STEP * 1000, hz, periodic_at(cm, hz)))
    ok(periodic_at(qm, hz) < periodic_at(cm, hz) * 0.5, "...a quick one does not (the control)")

    # nothing clips, the edges never click
    loud = make("fur_hard", rub(secs, left, 0.6, 6.0))
    ok(float(np.abs(loud).max()) <= contact.CEILING + 1e-6,
        "a hard, quick rub stays under the ceiling (%.3f)" % float(np.abs(loud).max()))
    ok(all(float(np.abs(x[:, :3]).max()) < 1e-3 and float(np.abs(x[:, -3:]).max()) < 1e-3 for x in made.values()),
       "every sound begins and ends at silence")

    # the app and the host read one set (data/sounds/hands.json): its materials, bodies and kinds are contact.py's, the host
    # holds no list of its own, and every tool the studio's acts name is a material of it (VerbLaws.ACTS `tool`)
    import re
    root = HERE.parent.parent
    hands = json.loads((root / "data" / "sounds" / "hands.json").read_text())
    py = (HERE / "contact.py").read_text()
    ok(contact.MATERIALS == hands["materials"] and contact.BODIES == hands["bodies"] and contact.KINDS == tuple(hands["kinds"])
       and contact.RATE == hands["rate"] and not re.search(r"^(MATERIALS|BODIES|FUR_TOOLS) = \{", py, re.M),
       "contact.py's materials, bodies, kinds and rate are the hands set's, and it holds none of its own")
    acts_gd = (root / "src" / "motion" / "verb_laws.gd").read_text()
    tools = set(re.findall(r'"tool": "([a-z]+)"', acts_gd))
    ok(tools and tools <= set(hands["materials"]),
       "every tool the studio's acts name is a material of the hands set (%s)" % ", ".join(sorted(tools)))
    ok(all(isinstance(m.get("label"), str) and isinstance(m.get("blurb"), str)
           for rows in (hands["materials"], hands["bodies"], hands["kinds"]) for m in rows.values()),
       "every material, body and kind is a row with a label and a blurb")
    knob_rows = [r for layer in contact.LAYERS for r in contact.knob_rows(layer).values()]
    ok(knob_rows and all(isinstance(r.get("label"), str) and isinstance(r.get("blurb"), str) and isinstance(r.get("unit"), str)
           and r["lo"] <= r["value"] <= r["hi"] for r in knob_rows),
       "every knob is a row with a label, a blurb and a unit, its value within its bounds (%d)" % len(knob_rows))

    # refused, and written
    ok("secs" in contact.check({"play": "contact", "secs": 0.0}), "no seconds is refused, saying so")
    good = rub(1.0, back, 0.1, 1.0)
    ok(contact.check(good) == "" and "play" in contact.check({k: v for k, v in good.items() if k != "play"})
       and "play" in contact.check(dict(good, play="patch")),
       "a contact is a recipe of play contact: one with no play, or another's, is refused (the control: its own is made)")
    bad = rub(1.0, back, 0.1, 1.0)
    bad["contacts"][0]["on"] = "cheese"
    ok("cheese" in contact.check(bad), "an unknown material is refused, naming it")
    with tempfile.TemporaryDirectory() as d:
        spec = rub(1.0, back, 0.1, 1.0)
        spec["out"] = str(Path(d) / "a.wav")
        spec["done"] = str(Path(d) / "a.done.json")
        sp = Path(d) / "a.spec.json"
        sp.write_text(json.dumps(spec))
        subprocess.run([sys.executable, "-I", str(HERE / "contact.py"), str(sp)], check=False, capture_output=True)
        res = json.loads(Path(spec["done"]).read_text()) if Path(spec["done"]).exists() else {}
        ok(bool(res.get("ok")) and Path(spec["out"]).exists() and res.get("heard", {}).get("frames"),
           "contact.py writes the WAV and the done file, its heard numbers in it")

    # a window of a longer act: its own length once the run before it is dropped, eased in and out at equal power
    win = rub(3.0, back, 0.12, 1.0)
    win.update({"secs": 2.0, "tail": 0.0, "skip": 0.5, "fade": [0.25, 0.25]})
    wx = contact.render(win)
    edge = np.abs(wx[:, :20]).max()
    middle = np.abs(wx[:, int(0.8 * contact.RATE):int(1.2 * contact.RATE)]).max()
    ok(wx.shape[1] == int(round(2.0 * contact.RATE)) and edge < middle * 0.05,
       "a window is its own length, the run before it dropped, eased in (%.4f at its edge, %.4f in it)" % (edge, middle))
    ok("skip" in contact.check(dict(win, skip=9.0)) and "fade" in contact.check(dict(win, fade=[0.2])),
       "a window that runs too long before itself, or fades oddly, is refused, saying so")
    with tempfile.TemporaryDirectory() as d:
        batch = {"batch": [], "done": str(Path(d) / "b.done.json")}
        for k in range(2):
            one = dict(win)
            one["out"] = str(Path(d) / ("w%d.wav" % k))
            batch["batch"].append(one)
        sp = Path(d) / "b.spec.json"
        sp.write_text(json.dumps(batch))
        subprocess.run([sys.executable, "-I", str(HERE / "contact.py"), str(sp)], check=False, capture_output=True)
        res = json.loads(Path(batch["done"]).read_text()) if Path(batch["done"]).exists() else {}
        ok(bool(res.get("ok")) and all(Path(one["out"]).exists() for one in batch["batch"]) and len(res.get("made", {})) == 2,
           "a batch makes every window in one process, saying each one's result")
        side = Path(batch["batch"][0]["out"]).with_suffix(".heard.json")
        told = json.loads(side.read_text()) if side.exists() else {}
        ok(set(told.get("layers", {})) == {c["kind"] for c in win["contacts"]},
           "what each window sounds like is written beside it, by layer (%s)" % ", ".join(told.get("layers", {})))

    # a tap on a glass tumbler: high and bright, against the same tap on plastic; a liquid in it rings lower
    def tumbler(material: str, wet: float = 0.0) -> dict:
        body = {"shape": "tube", "size": [0.09, 0.08, 0.08], "material": material, "wet": wet}
        return {"play": "contact", "secs": 1.0, "tail": 0.6, "seed": 3, "lane_rate": LR, "contacts": [],
                "hits": [{"t": 0.2, "speed": 0.28, "on": material, "by": "nail", "at": [-0.13, 0.0, 0.2], "body": body}]}
    def over(x: np.ndarray, hz: float) -> float:
        m = x.mean(axis=0) if x.ndim == 2 else x
        sp = np.abs(np.fft.rfft(m)) ** 2
        f = np.fft.rfftfreq(m.size, 1.0 / contact.RATE)
        return float(sp[f > hz].sum() / sp.sum())
    def ring_hz(body: dict) -> float:
        return float(contact.modes_of(body, np.random.default_rng(0))[0].min())
    glass_tap = contact.render(tumbler("glass"))
    plastic_tap = contact.render(tumbler("plastic"))
    made["tap_glass"] = glass_tap
    ok(over(glass_tap, 1500.0) > 0.7 and centroid(glass_tap) > centroid(plastic_tap) * 1.5,
       "a nail's tap on glass is bright: %.0f%% over 1.5 kHz, %.0f Hz (control: on plastic, %.0f%%, %.0f Hz)"
       % (100 * over(glass_tap, 1500.0), centroid(glass_tap), 100 * over(plastic_tap, 1500.0), centroid(plastic_tap)))
    dry = ring_hz(tumbler("glass")["hits"][0]["body"])
    full = ring_hz(tumbler("glass", 0.9)["hits"][0]["body"])
    ok(dry > 1500.0 and full < dry * 0.85, "a glass rings high (%.0f Hz), lower full of a liquid (%.0f Hz)" % (dry, full))

    # a liquid moving in a glass: heard as it moves, more as it moves faster; still, near silent
    glass = {"shape": "tube", "size": [0.09, 0.08, 0.08], "material": "glass"}
    side = [-0.15, 0.0, 0.2]
    def sloshing(speed: float) -> dict:
        return rub(secs, side, speed, 1.0, kind="slosh", on="glass", by="liquid", body=glass, wobble=0.6)
    quiet = contact.HANDS["kinds"]["slosh"]["knobs"]["quiet"]["value"]
    still = contact.render(sloshing(quiet * 0.8))
    slow = contact.render(sloshing(quiet + 0.004))
    quick = contact.render(sloshing(quiet + 0.012))
    made["slosh"] = slow
    ok(db(mid(slow, secs)) > db(mid(still, secs)) + 20.0,
       "a liquid sloshing is heard (%.1f dB; control: barely stirred, %.1f dB)" % (db(mid(slow, secs)), db(mid(still, secs))))
    ok(db(mid(quick, secs)) > db(mid(slow, secs)) + 3.0,
       "a quicker slosh is louder (%.1f dB against %.1f dB)" % (db(mid(quick, secs)), db(mid(slow, secs))))
    # as wide as its vessel: a tumbler's higher and quieter than a pail's
    pail = {"shape": "tube", "size": [0.3, 0.3, 0.3], "material": "metal"}
    in_pail = contact.render(rub(secs, side, quiet + 0.012, 1.0, kind="slosh", on="metal", by="liquid", body=pail, wobble=0.6))
    ok(centroid(quick) > centroid(in_pail) * 2.0 and db(mid(quick, secs)) < db(mid(in_pail, secs)) - 8.0,
       "a slosh in a tumbler is high and faint: %.0f Hz, %.1f dB (control: in a pail, %.0f Hz, %.1f dB)"
       % (centroid(quick), db(mid(quick, secs)), centroid(in_pail), db(mid(in_pail, secs))))

    # bloops, never a wash: most of a slosh in a few short moments (its surges), where a wash of noise is spread evenly
    def gathered(x: np.ndarray) -> float:
        m = mid(x, secs).mean(axis=0)
        k = int(0.01 * contact.RATE)
        frames = np.sort((m[: m.size // k * k].reshape(-1, k) ** 2).sum(axis=1))[::-1]
        return float(frames[: max(frames.size // 10, 1)].sum() / (frames.sum() + 1e-30))
    washed = sloshing(quiet + 0.012)
    washed["tune"] = {"slosh": {"wash": 1.0, "bloops": 0.0, "beads": 0.0, "lap": 0.0}}
    sea = contact.render(washed)
    ok(gathered(quick) > 0.5 and gathered(sea) < 0.3,
       "a slosh comes in bloops: %.0f%% of it in its loudest tenth (control: a wash, %.0f%%)"
       % (100 * gathered(quick), 100 * gathered(sea)))

    # a layer tuned alone: the slosh turned down and brightened, the hits as they were
    def tapped(tune=None) -> dict:
        sp = sloshing(quiet + 0.012)
        sp["hits"] = tumbler("glass", 0.3)["hits"]
        if tune:
            sp["tune"] = tune
        return sp
    plain, down, lit, sea_plain = {}, {}, {}, {}
    contact.render(tapped(), plain)
    contact.render(tapped({"slosh": {"level": -12.0}}), down)
    # (tilt measured on a broadband slosh, its wash up: its bloops are notes, which a tilt lifts nearly alike)
    contact.render(tapped({"slosh": {"wash": 1.0}}), sea_plain)
    contact.render(tapped({"slosh": {"wash": 1.0, "tilt": 9.0}}), lit)
    ok(abs(down["slosh"]["db"] - (plain["slosh"]["db"] - 12.0)) < 0.6 and down["hit"] == plain["hit"],
       "a slosh's level knob lowers the slosh alone: %.1f dB from %.1f dB, its hits %.1f dB (control: untuned, %.1f dB)"
       % (down["slosh"]["db"], plain["slosh"]["db"], down["hit"]["db"], plain["hit"]["db"]))
    hush = {}
    contact.render(rub(1.0, side, 0.12, 0.0, body=glass), hush)
    ok(hush.get("rub", {}).get("db") == contact.SILENT_DB and hush["rub"]["band_hz"] == [0, 0],
       "a layer silent all through is heard as silent, never a failure (%s)" % hush.get("rub"))
    ok(lit["slosh"]["brightness_hz"] > sea_plain["slosh"]["brightness_hz"] * 1.15,
       "its tilt brightens it: %d Hz (control: %d Hz)" % (lit["slosh"]["brightness_hz"], sea_plain["slosh"]["brightness_hz"]))
    ok(contact.check(tapped({"slosh": {"level": -6.0}, "hit": {"ring": 2.0}})) == ""
       and "slush" in contact.check(tapped({"slush": {"level": -6.0}}))
       and "fizz" in contact.check(tapped({"slosh": {"fizz": 1.0}}))
       and "outside" in contact.check(tapped({"slosh": {"wash": 9.0}})),
       "a tune is refused naming a layer or knob there is not, or a number outside its row (the control: a good one is made)")

    # the levels, for the ear and the voice beside them (it speaks at about -24 dB)
    for name, x in made.items():
        print("      %-18s rms %6.1f dB  peak %6.1f dB  bright %5.0f Hz" % (name, db(x), 20 * np.log10(np.abs(x).max() + 1e-12),
            centroid(x)))
    if demo:
        demo.mkdir(parents=True, exist_ok=True)
        for name, x in made.items():
            contact.write_wav(str(demo / (name + ".wav")), x)
        print("wrote %d sounds to %s" % (len(made), demo))
    print("FAILED %d" % FAILS if FAILS else "all held")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
