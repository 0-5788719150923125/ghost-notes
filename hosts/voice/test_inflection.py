#!/usr/bin/env python3
"""Tests for inflection.py: the rules and the curve they are laid on (no model).

    ~/.local/share/godot/app_userdata/ghost/voice_venv/bin/python hosts/voice/test_inflection.py

Held, each with the case that must not change:

  1. a question marks its last word alone (a full stop marks nothing; a trailing token with no words is passed over);
     a wh-question in front falls (no mark), with a conjunction, preposition or adverb before its wh-word, and
     rises at `wh` of the rise where set; an echo, a wh-word in a clause or a relative, and an untagged sentence rise;
  2. emphasis marks each leaned-on word, bold more than italic, an unmarked word nothing; a question keeps its last
     word's length and a sentence's last leaned-on word keeps less of its lengthening (the trail holds it already);
  3. settings: off is nothing, a rule turned off is gone, a field set is used, a rule left out is on;
  4. the curve is 1 outside a marked word, and None where nothing moves the pitch;
  5. a question's curve rises through its stressed vowel ("stress<" to "stress>") and holds into the rest after; a
     lead lays it earlier by that many steps (where the model voices a sound before its plan);
  6. an accent peaks on the stressed vowel, not at the word's middle;
  7. flattening takes a planned fall out of the word (and leaves an unflattened word's alone), never reads what follows
     the word in the call or a step on the edge of voicing, moves no step past FLATTEN_MOST, and the curve has no step a
     decoder would click on;
  8. a word whose vowels the plan whispers is voiced where a mark asks (at its base pitch times the curve's shapes, from
     its stressed vowel on, never the flattening of a fall before it - CONTROL: times the whole curve it overshoots;
     louder to the call's voiced energy), and a voiced word or a mark that does not voice is left to the plan;
  9. the script overrides word by word: "none" unmarks (a question, a leaned-on word), "rise" gives the last word of
     each run a question's rise (a wh-question, a run mid-sentence), by the question rule's fields;
 10. a stretched word (`held`) is marked whatever else marks it, every field of both marks kept; its vowel's pitch settles
     (up, then down past where it began) with a slow drift, its energy stays up and comes back to the plan at its end, and
     nothing outside it moves (CONTROL: the plan it is given dies away); a contour of the word's own is drawn in its place.
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import numpy as np  # noqa: E402

import inflection  # noqa: E402
from inflection import Mark  # noqa: E402

FAILS: list = []


def check(ok: bool, what: str) -> None:
    print(("ok   " if ok else "FAIL ") + what)
    if not ok:
        FAILS.append(what)


def words(line: str) -> list:
    out = []
    for w in line.split():
        level = len(w) - len(w.lstrip("*"))
        body = w.strip("*")
        punct = body[len(body.rstrip(".,?!")):]
        out.append({"text": body.rstrip(".,?!"), "punct": punct, **({"emph": level} if level else {})})
    return out


def tagged(pairs: str) -> list:
    """'where/WRB did/VBD it/PRP go/VB?' as tokens with their `pos`."""
    out = []
    for w in pairs.split():
        punct = "?" if w.endswith("?") else ""
        text, pos = w.rstrip("?").split("/")
        out.append({"text": text, "punct": punct, "pos": pos})
    return out


def wh() -> None:
    falls = ("where/WRB did/VBD you/PRP put/VB them/PRP?", "and/CC how/WRB did/VBD you/PRP know/VB?",
             "in/IN which/WDT room/NN is/VBZ it/PRP?", "so/RB where/WRB are/VBP we/PRP?", "why/WRB not/RB?")
    for line in falls:
        check(inflection.plan(tagged(line), True) == {}, f"a wh-question falls: {line}")
    rises = ("you/PRP did/VBD what/WP?", "do/VB you/PRP know/VB where/WRB he/PRP went/VBD?",
             "the/DT man/NN that/WDT came/VBD is/VBZ here/RB?", "is/VBZ it/PRP raining/VBG?")
    for line in rises:
        check(bool(inflection.plan(tagged(line), True)), f"...and this one rises: {line}")
    check(bool(inflection.plan(words("where did you put them?"), True)), "an untagged sentence rises")
    some = inflection.plan(tagged(falls[0]), {"question": {"wh": 0.5}})
    check(bool(some) and some[4].pitch[-1][1] == 0.5 * inflection.RULES["question"]["fields"]["rise"],
          "a wh-question rises `wh` of the rise where set")


def rules() -> None:
    q = inflection.plan(words("did you see it?"), True)
    check(list(q) == [3], "a question marks its last word alone")
    check(q[3].pitch[-1][1] > 0 and q[3].flatten > 0, "...rising, its own fall flattened")
    check(inflection.plan(words("you saw it."), True) == {}, "a statement marks nothing")
    trailing = words("did you see it") + [{"text": "", "punct": "?"}]
    check(list(inflection.plan(trailing, True)) == [3], "a trailing token with no words is passed over")
    e = inflection.plan(words("I said *she* did **that** today."), True)
    check(sorted(e) == [2, 4], "emphasis marks each leaned-on word")
    peak = lambda m: max(v for _a, v in m.pitch)  # noqa: E731
    check(peak(e[4]) > peak(e[2]) and e[4].slow > e[2].slow > 1.0, "bold is more than italic")
    check(inflection.plan(words("I said she did that."), True) == {}, "an unmarked word nothing")
    check(q[3].slow == 1.0 and q[3].stretch == 1.0, "a question keeps its last word's length")
    end = inflection.plan(words("it was *real*."), True)[2]
    mid = inflection.plan(words("it was *real* enough."), True)[2]
    check(1.0 <= end.slow < mid.slow and 1.0 <= end.stretch < mid.stretch,
          "a sentence's last leaned-on word keeps less of its lengthening")


def settings() -> None:
    line = words("are you *sure*?")
    check(inflection.plan(line, False) == {} and inflection.plan(line, None) == {}, "off is nothing")
    both = inflection.plan(line, True)[2]
    check(len(both.shapes()) == 2, "two rules on one word: both shapes kept")
    only = inflection.plan(line, {"emphasis": False})[2]
    check(len(only.shapes()) == 1 and only.flatten > 0, "a rule turned off is gone")
    set_ = inflection.plan(line, {"question": {"rise": 9.0}, "emphasis": False})[2]
    check(set_.pitch[-1][1] == 9.0, "a field set is used")
    check(len(inflection.plan(line, {"question": {"rise": 9.0}})[2].shapes()) == 2, "a rule left out is on")


# a call: pad, word 0 (3 ids), word 1 (4 ids, its stressed vowel ids 5-6), a mark, pad
OWNERS = [-1, 0, 0, 0, 1, 1, 1, 1, 1, -1]
SOUNDS = [False, True, True, True, True, True, True, True, False, False]
FRAMES = [4, 3, 3, 3, 3, 3, 6, 3, 3, 6]
STRESS = {1: (5, 6)}


def step_of(k: int) -> int:
    return int(sum(FRAMES[:k])) * 2


def curves() -> None:
    check(inflection.curve({}, OWNERS, FRAMES, SOUNDS, STRESS) is None, "nothing marked: no curve")
    check(inflection.curve({1: Mark(slow=1.2)}, OWNERS, FRAMES, SOUNDS, STRESS) is None,
          "a mark with no pitch: no curve")
    q = inflection.plan(words("see it?"), {"question": {"flatten": 0.0}})
    c = inflection.curve(q, OWNERS, FRAMES, SOUNDS, STRESS)
    st = 12.0 * np.log2(c)
    check(np.allclose(st[:step_of(1)], 0.0, atol=1e-6), "1 outside the marked word")
    v0, v1 = step_of(5), step_of(7)
    qf = inflection.RULES["question"]["fields"]
    on_vowel = qf["rise"] * qf["on_vowel"] + qf["dip"]
    check(st[v1] - st[v0] > 0.8 * on_vowel, f"the rise is on the stressed vowel ({st[v0]:+.1f} to {st[v1]:+.1f} st)")
    check(st[-1] > qf["rise"] - 0.5, "...and holds into the rest after")
    check(st[step_of(4) + 1] < 1.0, "...not before the vowel")
    e = {1: Mark(pitch=[("stress<", 0.0), ("stress", 3.0), (1.0, -1.0)])}
    st = 12.0 * np.log2(inflection.curve(e, OWNERS, FRAMES, SOUNDS, STRESS))
    top = int(np.argmax(st))
    check(v0 <= top < v1, f"an accent peaks on the stressed vowel (step {top}, vowel {v0}-{v1})")
    middle = {1: Mark(pitch=[("stress<", 0.0), ("stress", 3.0), (1.0, -1.0)])}
    no_vowel = int(np.argmax(12.0 * np.log2(inflection.curve(middle, OWNERS, FRAMES, SOUNDS, None))))
    check(no_vowel != top, "...where a word with no stressed vowel known peaks at its middle")
    # a planned fall of 6 semitones across word 1, flat on word 0
    steps = int(sum(FRAMES)) * 2
    f0 = np.full(steps, 200.0)
    a, b = step_of(4), step_of(8)
    f0[a:b] = 200.0 * 2.0 ** (-np.linspace(0.0, 6.0, b - a) / 12.0)
    f0[b:] = 0.0
    flat = {1: Mark(flatten=1.0)}
    got = f0 * inflection.curve(flat, OWNERS, FRAMES, SOUNDS, STRESS, f0)
    span = 12.0 * np.log2(got[a + 6:b - 4].max() / got[a + 6:b - 4].min())
    check(span < 1.5, f"flattening takes the planned fall out ({span:.1f} st left of 6)")
    kept = f0 * inflection.curve({0: Mark(flatten=1.0)}, OWNERS, FRAMES, SOUNDS, STRESS, f0)
    check(np.allclose(kept[a + 8:b], f0[a + 8:b], rtol=1e-3), "...and leaves an unflattened word's alone")
    # what follows in the call (the next sentence's words, read on and cut away) and a step on the edge of voicing
    edge = f0.copy()
    edge[b - 2] = 45.0
    edge[b:] = 120.0
    st = 12.0 * np.log2(inflection.curve(flat, OWNERS, FRAMES, SOUNDS, STRESS, edge))
    check(float(np.abs(st).max()) <= inflection.FLATTEN_MOST + 1e-3,
          f"flattening reads neither what follows nor the edge of voicing (largest {np.abs(st).max():.1f} st)")
    plain = 12.0 * np.log2(inflection.curve(flat, OWNERS, FRAMES, SOUNDS, STRESS, f0))
    check(np.allclose(st[:b - 6], plain[:b - 6], atol=0.05), "...the word's own curve unchanged by them")
    on = 12.0 * np.log2(inflection.curve(q, OWNERS, FRAMES, SOUNDS, STRESS))
    early = 12.0 * np.log2(inflection.curve(q, OWNERS, FRAMES, SOUNDS, STRESS, lead=4))
    check(np.allclose(early[:-4], on[4:], atol=1e-5), "a lead lays the shapes that many steps earlier")
    jumps = np.abs(np.diff(12.0 * np.log2(inflection.curve(q, OWNERS, FRAMES, SOUNDS, STRESS))))
    check(float(jumps.max()) < 1.5, f"no step a decoder would click on (largest {jumps.max():.2f} st a step)")


def voicing() -> None:
    steps = int(sum(FRAMES)) * 2
    f0 = np.full(steps, 200.0)
    f0[:step_of(1)] = 0.0
    a, b = step_of(5), step_of(8)
    whisper = f0.copy()
    whisper[a:] = 0.0  # word 1 from its stressed vowel on, and the rest
    vowels = {5, 6}  # STRESS has word 1's stressed vowel as ids 5-6
    q = inflection.plan(words("see it?"), {"question": {"flatten": 0.0}})
    keep = inflection.curve(q, OWNERS, FRAMES, SOUNDS, STRESS, whisper)
    got = inflection.voiced(q, OWNERS, FRAMES, vowels, STRESS, whisper, keep)
    check(got is not None, "a whispered marked vowel is voiced")
    pitch, told, loud = got
    v = step_of(7)  # ids 5-6 the vowels; 7 a consonant, left whispered
    check(bool(told[a:v].all()) and not told[:a].any() and not told[v:].any(), "...on its vowels from the stressed one on")
    by_vowel = inflection.RULES["question"]["fields"]["rise"] * inflection.RULES["question"]["fields"]["on_vowel"]
    check(pitch[v - 1] > 200.0 * 2.0 ** ((by_vowel - 0.5) / 12.0), f"...at the base times the rise ({pitch[v - 1]:.0f} Hz)")
    check(inflection.voiced(q, OWNERS, FRAMES, vowels, STRESS, f0, keep) is None, "a voiced word is left to the plan")
    quiet = {k: Mark(pitch=m.pitch, voice=False) for k, m in q.items()}
    check(inflection.voiced(quiet, OWNERS, FRAMES, vowels, STRESS, whisper, keep) is None,
          "a mark that does not voice leaves it whispered")
    fall = f0.copy()
    fall[a:step_of(6)] = np.linspace(200.0, 120.0, step_of(6) - a)
    fall[step_of(6):] = 0.0  # its stressed vowel falls, then is whispered
    qf = inflection.plan(words("see it?"), {"question": {}})
    keep_f = inflection.curve(qf, OWNERS, FRAMES, SOUNDS, STRESS, fall)
    shaped = inflection.curve(qf, OWNERS, FRAMES, SOUNDS, STRESS, fall, own=False)
    ceiling = 200.0 * 2.0 ** ((inflection.RULES["question"]["fields"]["rise"] + 0.3) / 12.0)
    tail = slice(step_of(6), step_of(7))
    told_s = inflection.voiced(qf, OWNERS, FRAMES, vowels, STRESS, fall, keep_f, shaped=shaped)[0][tail].max()
    told_k = inflection.voiced(qf, OWNERS, FRAMES, vowels, STRESS, fall, keep_f)[0][tail].max()
    check(told_s <= ceiling, f"a fall flattened before it: the voiced tail at the base times the rise ({told_s:.0f} Hz)")
    check(told_k > ceiling, f"CONTROL: times the whole curve, the flattening lifts the tail again ({told_k:.0f} Hz)")
    energy = np.where(whisper > 0, 1.0, -2.0)
    _p, told2, loud2 = inflection.voiced(q, OWNERS, FRAMES, vowels, {1: (5, 5)}, whisper, keep)
    six = step_of(6)
    check(bool(told2[six:step_of(7)].all()) and bool(loud2[a:six].all()) and not loud2[six:].any(),
          "...the stressed vowel made loud, a vowel after it voiced at its own energy")
    up = inflection.lifted(energy, loud, whisper)
    check(float(up[a + 2]) >= 1.0 - inflection.ENERGY_UNDER - 1e-3 and float(up[2]) == -2.0,
          "the voiced steps are raised to the call's voiced energy, the rest kept")


def script() -> None:
    """A script's acts: `none` on every word of its run, a contour on the run's last word, as
    delivery_bank.gd lays them."""
    told = words("am I fired?")
    for t in told:
        t["acts"] = [["none", 1.0]]
    check(inflection.plan(told, True) == {}, "a question the script says to inflect none does not rise")
    check(bool(inflection.plan(words("am I fired?"), True)), "...and unmarked, it does (the control)")
    lean = words("I said *she* did.")
    lean[2]["acts"] = [["none", 1.0]]
    check(inflection.plan(lean, True) == {}, "a leaned-on word the script says to inflect none is not accented")
    wh = tagged("then/RB who/WP did/VBD I/PRP flash/VB?")
    check(inflection.plan(wh, True) == {}, "a wh-question falls (the control)")
    wh[4]["acts"] = [["rise", 1.0]]
    up = inflection.plan(wh, True)
    rise = inflection.RULES["question"]["fields"]["rise"]
    check(list(up) == [4] and up[4].shapes()[0][-1][1] == rise, "...and rises on its last word where the script says rise")
    run = words("he went home and slept.")
    run[2]["acts"] = [["rise", 1.0]]
    check(list(inflection.plan(run, True)) == [2], "a rise run rises on its own last word, mid-sentence")
    some = inflection.plan(wh, {"question": {"rise": 3.0}})
    check(some[4].shapes()[0][-1][1] == 3.0, "...by the question rule's fields as set")


def delivered() -> None:
    """What a word's `x` and acts make of it: a contour replaces the rules' marks (a question told to fall falls), the
    timing acts and the axes ride on the Mark, and a word with neither is left alone (the control)."""
    q = words("am I fired?")
    q[2]["acts"] = [["fall", 1.0]]
    m = inflection.plan(q, True)
    check(list(m) == [2] and m[2].shapes()[0][-1][1] < 0.0, "a question the script says falls does not fall")
    d = words("a frog and five arrows.")
    d[2]["acts"] = [["drawn", 1.0], ["held", 1.0]]
    d[3]["x"] = {"pitch": 2.0, "rate": 1.25, "range": 0.5, "tremor": 0.4, "push": 0.6, "breath": -0.2, "precision": 0.5}
    m = inflection.plan(d, True)
    check(2 in m and abs(m[2].held - inflection.DRAWN_SECONDS) < 1e-9 and m[2].flatten == 1.0 and m[2].shapes(),
          "a drawn, held word is not drawn at a level pitch")
    check(3 in m and m[3].level == 2.0 and abs(m[3].pace - 0.8) < 1e-9 and m[3].range == 0.5 and m[3].tremor == 0.4
          and m[3].push == 0.6 and m[3].breath == -0.2 and m[3].precision == 0.5 and m[3].pitched(),
          "a word's axis values do not ride on its Mark")
    lean = words("a *frog and *five arrows.")
    lean[1]["acts"] = [["drawn", 1.0]]
    m = inflection.plan(lean, True)
    check(not m[1].shapes() and m[1].settles and m[1].fades and m[1].slow > 1.0 and m[1].held_at == inflection.LAST_VOWEL,
          "a word leaned on and drawn out lifts twice, or is not leaned on")
    check(bool(m[3].shapes()) and m[3].held == 0.0, "a word only leaned on has no accent (the control)")
    m = inflection.plan(d, True)
    check(0 not in m and 1 not in m and 4 not in m, "words a script says nothing of are marked (the control)")
    c = words("I came home.")
    c[1]["acts"] = [["cut off", 1.0]]
    c[2]["acts"] = [["clipped", 1.0]]
    m = inflection.plan(c, False)
    check(m[1].cut and m[2].clip and not m[1].pitched(), "cut off and clipped are not said, or move the pitch")
    import numpy as np
    # range scales the model's own swing about the call's mean, and tremor shakes it, where nothing else moves it
    owners, frames, sounds = [-1, 0, 0, 1, 1, -1], [2, 4, 4, 4, 4, 2], [False, True, True, True, True, False]
    steps = sum(frames) * 2
    f0 = 200.0 * 2.0 ** (np.sin(np.arange(steps) / 6.0) * 4.0 / 12.0)
    wide = inflection.curve({0: inflection.Mark(range=2.0), 1: inflection.Mark(range=2.0)}, owners, frames, sounds, None, f0)
    flat = inflection.curve({0: inflection.Mark(range=0.0), 1: inflection.Mark(range=0.0)}, owners, frames, sounds, None, f0)
    swing = lambda k: float(np.ptp(np.log2(f0[4:steps - 4] * k[4:steps - 4])))
    check(wide is not None and flat is not None and swing(wide) > swing(np.ones(steps)) > swing(flat),
          "range does not widen and narrow the model's own swing")
    shaken = inflection.curve({0: inflection.Mark(tremor=1.0), 1: inflection.Mark(tremor=1.0)}, owners, frames, sounds)
    check(shaken is not None and float(np.ptp(12.0 * np.log2(shaken))) > 1.0,
          "a tremor does not shake the pitch")
    check(inflection.curve({0: inflection.Mark(range=2.0)}, owners, frames, sounds) is None,
          "range moves the pitch with no planned pitch to scale (the control)")


def holding() -> None:
    c = words("*so glad.")
    c[0]["held"] = {"sec": 0.2, "vowel": 0}
    c[0]["x"] = {"rate": 1.1, "range": 0.8}
    c[0]["acts"] = [["clipped", 1.0]]
    m = inflection.plan(c, True)[0]
    check(m.held == 0.2 and m.clip and not m.cut and m.range == 0.8 and abs(m.pace - 1 / 1.1) < 1e-9 and m.pitched(),
          "a stretched word keeps its hold and every other mark it has")
    check(0 not in inflection.plan(words("so glad."), False), "a plain word is held (the control)")

    steps, a, b, end = 120, 30, 80, 90
    f0 = np.full(steps, 200.0)
    f0[60:80] = 0.0  # the model lets a long vowel go
    n = np.full(steps, 9.0)
    n[a:b] = np.linspace(9.0, -3.0, b - a)
    pitch, loud = inflection.holding({0: Mark(held=0.4)}, {0: (a, b, end)}, f0, n, f0, lead=4)
    st = 12.0 * np.log2(np.maximum(pitch, 1.0) / 200.0)
    check(float(st[a:a + 12].max()) > 2.0 and -3.6 < float(st[b - 5]) < -2.0, "a held vowel does not settle")
    check(bool((pitch[a:b] > 100.0).all()), "a held vowel is not voiced throughout")
    check(float(loud[a + 2:b - 10].min()) > 10.0 and abs(float(loud[b - 1] - n[b - 1])) < 1.0,
          "a held vowel's energy does not stay up, or is not let down at its end")
    check(float(n[a + 2:b - 10].min()) < 1.0, "the plan does not die away (the control)")
    check(bool(np.allclose(loud[:a - 3], n[:a - 3]) and np.allclose(loud[b:], n[b:]) and np.allclose(pitch[:a - 12],
        f0[:a - 12])),
          "a hold moves what is outside it")
    again = inflection.holding({0: Mark(held=0.4)}, {0: (a, b, end)}, f0, n, f0, lead=4)
    check(bool(np.array_equal(again[0], pitch) and np.array_equal(again[1], loud)), "the same hold twice is not the same")
    up = 2.0 ** (np.linspace(0.0, 4.0, steps) / 12.0)
    own, _ = inflection.holding({0: Mark(held=0.4, pitch=[(0.0, 0.0), (1.0, 4.0)])}, {0: (a, b, end)}, f0, n, f0, shaped=up,
        own={0})
    check(float(own[b - 8]) > float(own[a + 8]), "a word's own contour is not drawn over its hold")
    drawn = inflection.act_mark("drawn", 1.0, {})
    said, fading = inflection.holding({0: drawn}, {0: (a, b, end)}, f0, n, f0, lead=4)
    st = 12.0 * np.log2(np.maximum(said, 1.0) / 200.0)
    check(float(st[a:b].max()) < 1.5 and float(st[b - 6]) < -2.0 and abs(float(st[end - 6] - st[b - 5])) < 0.3
          and float(np.diff(st[a + 4:b - 6]).max()) < 0.12, "a drawn word does not fall to its end")
    check(float(fading[a + 4] - fading[b - 14]) > 2.0 and float(fading[a + 4]) < inflection.HELD_PLAIN_ENERGY - 2.0,
          "a drawn word does not fade, or is as loud as a stretched one")
    check(abs(float(loud[a + 4] - loud[b - 14])) < 1.0, "a stretched word fades with it (the control)")
    lasting = np.full(steps, 9.0)
    check(bool(np.allclose(inflection.holding({0: drawn}, {0: (a, b, end)}, f0, lasting, f0, lead=4)[1], lasting)),
          "a drawn word the model keeps up is told another loudness")
    check(inflection.holding({0: Mark(held=0.4)}, {0: (a, a + 2, a + 2)}, f0, n, f0) is None, "a sliver is held")
    d = inflection.drift(400, 3)
    check(abs(float(d.std()) - 1.0) < 0.01 and float(np.abs(np.diff(d)).mean()) < 0.5, "the drift jitters")


def placed() -> None:
    """A delivery's curves (`curves`): each on its own place of the word."""
    c = words("are you everyone?")
    up = [[0.0, 0.0], [0.4, 4.0], [1.0, 4.0]]
    c[2]["curves"] = [{"at": "last", "points": up, "flatten": 1.0, "hold": 0.2}]
    m = inflection.plan(c, True)[2]
    check(not m.pitch and m.voice and m.held == 0.2 and m.held_at == inflection.LAST_VOWEL and m.pitched() and m.reads_plan(),
          "a curve on a question's last syllable stands in the rule's place, voiced and held")
    c[2]["curves"] = [{"at": "word", "points": [[0, 1.0], [1, 1.0]], "wide": True}]
    check(bool(inflection.plan(c, True)[2].pitch), "a slice of a wide curve leaves the question its rise (the control)")
    c[2]["curves"] = [{"at": "toe", "points": up}]
    check(not inflection.plan(c, False), "a place no word has is passed over")

    # two words: the first of three vowels (ids 1, 3, 5) with its stress on the second
    owners, frames = [0, 0, 0, 0, 0, 0, 1, 1], [4, 8, 4, 8, 4, 20, 4, 8]
    sounds, sylls = [True] * 8, {0: [(1, 1), (3, 3), (5, 5)], 1: [(7, 7)]}
    starts = np.concatenate(([0], np.cumsum(frames))) * 2
    f0 = np.linspace(260.0, 180.0, int(sum(frames)) * 2)

    def drawn(at: str, flatten: float = 0.0, wide: bool = False, points=up) -> np.ndarray:
        mark = Mark(curves=[inflection.Curve(at, [tuple(p) for p in points], flatten, wide)])
        return 12.0 * np.log2(inflection.curve({0: mark}, owners, frames, sounds, {0: (3, 3)}, f0, syllables=sylls))

    last, first, stress = drawn("last"), drawn("first"), drawn("stress")
    check(abs(last[starts[5] - 6]) < 0.01 and abs(last[starts[6] - 6] - 4.0) < 0.05,
        "the last syllable alone rises, and stays up")
    check(abs(first[starts[3] - 6] - 4.0) < 0.05 and abs(first[starts[4]]) < 0.05, "the first rises and is let go by the next")
    check(abs(stress[starts[2] - 4]) < 0.05 and abs(stress[starts[5] - 6] - 4.0) < 0.05 and abs(stress[starts[6]]) < 0.05,
          "the stressed one between them")
    flat = f0 * 2.0 ** (drawn("last", 1.0) / 12.0)
    tail = flat[starts[5] + 20:starts[6] - 4]
    check(12.0 * np.log2(tail.max() / tail.min()) < 0.2, "flattened, it is held level")
    tail = (f0 * 2.0 ** (last / 12.0))[starts[5] + 20:starts[6] - 4]
    check(12.0 * np.log2(tail.max() / tail.min()) > 0.2, "unflattened, it falls as the voice falls (the control)")
    slope = drawn("word", 0.0, True, [[0.0, 0.0], [1.0, 4.0]])
    check(abs(slope[starts[3]] - 4.0 * frames_share(frames, 3, 6)) < 0.2, "a wide curve's slice is straight between its points")
    word, ends = (0.0, 48.0), starts / 2.0
    over = lambda m, i: inflection.drawn_over(m, word, sylls[0], (3, 3), ends, ends[i], ends[i + 1])  # noqa: E731
    m = Mark(curves=[inflection.Curve("last", up)])
    check(over(m, 5) and not over(m, 1), "a curve draws the stretch it reaches into, and no other")


def frames_share(frames: list, k: int, n: int) -> float:
    return sum(frames[:k]) / sum(frames[:n])


if __name__ == "__main__":
    rules()
    wh()
    settings()
    curves()
    voicing()
    script()
    delivered()
    holding()
    placed()
    print(f"\n{len(FAILS)} failed" if FAILS else "\nall passed")
    raise SystemExit(1 if FAILS else 0)
