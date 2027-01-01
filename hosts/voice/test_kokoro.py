#!/usr/bin/env python3
"""Tests for the Kokoro backend (backends/kokoro.py): Piper's path on another model.

Run it directly with the voice venv's python (no pytest):

    ~/.local/share/godot/app_userdata/ghost/voice_venv/bin/python \
        hosts/voice/test_kokoro.py

Held, each with the case that must not change:

  1. eSpeak's reading is written in misaki's symbols (A for eɪ, T for the flap, ᵊ for a syllabic consonant,
  ː dropped in American and kept in British); a pair is merged only inside one word;
  2. the ids are one a symbol with a pad at each end, no blanks and nothing before the sentence; the style
  is the pack's row for its tokens; the first pad keeps its own length at every pace (a graph that takes no
  scale is the control);
  3. no rest is floored; the word before a rest has its last vowel held at HOLD_LEAST, less at a weaker
  boundary, none without the trail; a rest is cut in its window after a stop's release, never in its
  closure; the trail fades a vowel held into the next word and comes back up without a step; above speed 1.0
  every vowel keeps its frames at speed 1.0 up to VOWEL_LEAST, a consonant and a vowel one frame long at speed
  1.0 keep the pace, and at speed 1.0 no plan is made beside the call (a graph that takes no floor is the control);
  4. a leaned-on word scales its stressed syllable alone, and an unmarked one feeds no scale;
  5. spans and phones are the plan's frames of 600 samples at 24 kHz (phones in eSpeak's symbols), the take
  is handed back at 22,050 with its seconds kept, its head trimmed to SEAM_LEAD before the first sound;
  6. a sentence over 510 tokens is read in pieces cut after a mark, each with its own pads;
  7. the length a pitch move is measured against is the rounded plan's, exact at ratio 1;
  8. the graph patch: unfed, the stock graph's output; the scale before the Round, the floor after, the plan
  handed back whole; a graph of another shape is left alone;
  9. a voice taught here (trained/<id>/) is listed beside the checkpoints, one speaker, never fetched, read
  in its own accent, and the ids it is taught on (`ids_of`) are the ones the graph is sent;
 10. the happy vowel: where the dictionary reading has an unstressed "ee" and eSpeak a lax ɪ, after a stress
 or before a vowel, Kokoro is sent i; an unstressed prefix before a consonant, vowels that do not line up, a
 word no dictionary holds and every word Piper reads are left as eSpeak read them; a secondary stress the
 dictionary has before the main one is written where eSpeak leaves it out ("okay"), and a first word alone before
 a comma keeps the frames of its onset (LONE_ONSET);
 11. a blend of readers (blend.py): its line as src/voice/voice_blend.gd writes it; mix, spherical and split
 made row by row; its accent its heaviest reader's unless it says one, its level its readers'; a request's
 `blend` made of the checkpoint's packs once and fed to the graph (a reader it does not hold left out, fewer
 than two the speaker's own pack, a voice taught here never blended);
 12. a sentence's end is not the call's: one ending on a full stop is sent with its own first word after it,
 in the style of its own count and told its own plan up to its last sound (made alone first: a model that
 hurries what is followed is the fake here; the last sound and the stop are the call's; a hold it has only alone
 is cut to HOLD_OVER past its plan followed, save before a mark), and the take cut
 SEAM_TAIL after its last sound - its times the ones it has read alone; a model that reads on at the stop is
 asked again for the sentence alone, and a sentence of one word, one ending on no full stop, or a graph that
 cannot be told a plan, is never followed; the cut is in the rest, never in a stop's closure or a faint last
 sound; the plan alone is the graph cut to its second output, kept beside it;
 13. what the request says was said before the sentence (`before`) is read first in its call and cut away in the
 last rest after it, the sentence told what it is told without it (its plan alone, read alone): every word as long
 and as far apart, the head SEAM_LEAD before its first sound; words the model reads on from leave the take as it is
 without them, and words before ending on a comma, a graph that takes no plan, a rest too short or one among the
 words before, are no cut.

Synthesis runs against a fake session, as in test_expression.py: no model download, no eSpeak.
"""

from __future__ import annotations

import sys
import tempfile
import wave
from pathlib import Path

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

CHECKS: list = []


def check(fn):
    CHECKS.append(fn)
    return fn


def eq(got, want, what: str):
    assert got == want, f"{what}: got {got!r}, want {want!r}"
    print(f"    ok  {what} == {want!r}")


def ok(cond, what: str, detail: str = ""):
    assert cond, f"FAILED: {what}" + (f" ({detail})" if detail else "")
    print(f"    ok  {what}" + (f"  {detail}" if detail else ""))


# -- fake voice ------------------------------------------------------------

# A vocab in the shape of Kokoro's: the pad first, the marks, the word-space, misaki's symbols.
VOCAB = "$;:,.!?—… " + "AIOQTWYᵊᵻabdefhijklmnopstuvwzæðŋɑɒɔəɛɜɡɪɹʃʊʌʒʤʧθˈˌː"
SPACE = VOCAB.index(" ")


class _Session:
    """The patched graph, faked: a plan of 2-4 frames a symbol (one for a pad or a word-space), over
    `speed`, times `dur_scale`, rounded, floored by `rest_floor`, at least one - in the order `_patch`
    puts them. 600 samples a frame. Records what it was fed. Without the two inputs it hands back
    the plan before the Round, as the stock export does."""

    def __init__(self, takes=("rest_floor", "dur_scale"), lead=1.0, tail=1.0, quiet_marks=False, stop=0.0,
                 hurry=False, held=None) -> None:
        self.takes = tuple(takes)
        self.fed: list = []
        # Kokoro's own ends: its first pad's frames, and whether a mark, a word-space and a pad are
        # silent - the plain fake sounds through everything, so nothing is trimmed from it
        self.lead = lead
        self.tail = tail
        # ...and the frames it rests on a full stop (its plan's own where 0)
        self.stop = stop
        # ...and whether it hurries a sentence that is followed in its call, as Kokoro does: every id before its
        # last sound planned a frame shorter (never under two), the stop's own rest half as long again
        self.hurry = hurry
        # ...and the sounds it holds mid-sentence read alone ({symbol: frames}), as Kokoro does
        self.held = dict(held or {})
        self.quiet = {0} | ({VOCAB.index(c) for c in ".,; "} if quiet_marks else set())

    def get_overridable_initializers(self):
        import types

        return [types.SimpleNamespace(name=n) for n in self.takes]

    def run(self, _outputs, feeds):
        import numpy as np

        ids = [int(i) for i in feeds["input_ids"][0]]
        speed = float(feeds["speed"][0])
        scale = feeds.get("dur_scale")
        floor = feeds.get("rest_floor")
        self.fed.append(
            {
                "ids": ids,
                "speed": speed,
                "style": np.array(feeds["style"]),
                "scale": None if scale is None else np.array(scale),
                "floor": None if floor is None else np.array(floor),
            }
        )
        plan = np.array([1.0 if i in (0, SPACE) else 2.0 + (i % 3) for i in ids]) / speed
        stops = [k for k, i in enumerate(ids) if i == VOCAB.index(".")]
        if self.stop:
            plan[stops] = self.stop
        followed = bool(stops) and any(i not in self.quiet for i in ids[stops[0] + 1 :])
        if self.hurry and followed:
            end = stops[0] - 1
            plan[:end] = np.maximum(plan[:end] - 1.0, np.minimum(plan[:end], 2.0))
            plan[stops[0]] *= 1.5
        if not followed:
            for k, i in enumerate(ids):
                if VOCAB[i] in self.held:
                    plan[k] = self.held[VOCAB[i]] / speed
        plan[0] = self.lead / speed
        plan[-1] = self.tail / speed
        if "dur_scale" not in self.takes:
            frames = plan
        else:
            if scale is not None:
                plan = plan * scale
            frames = np.round(plan)
            if floor is not None:
                frames = np.maximum(frames, floor)
            frames = np.maximum(frames, 1.0)
        whole = np.maximum(np.round(frames), 1.0).astype(int)
        self.fed[-1]["frames"] = whole
        t = np.arange(int(whole.sum()) * 600, dtype=np.float64)
        audio = 0.5 * np.sin(2.0 * np.pi * t / 96.0)
        at = 0
        for i, f in zip(ids, whole):
            if i in self.quiet:
                audio[at : at + f * 600] = 0.0
            at += f * 600
        return [audio.astype(np.float32).reshape(1, -1), frames.astype(np.float32).reshape(1, -1)]


def _backend(british: bool = False):
    import numpy as np
    from backends.kokoro import STYLE, KokoroBackend

    k = KokoroBackend()
    # row r of the pack is all r, so the style fed says which row it was
    pack = np.repeat(np.arange(510, dtype=np.float32)[:, None, None], STYLE, axis=2)
    cfg = {
        "audio": {"sample_rate": 24000},
        "phoneme_id_map": {ch: [i] for i, ch in enumerate(VOCAB)},
        "espeak": {"voice": "en-gb" if british else "en-us"},
        "inference": {"length_scale": 1.0},
        "num_speakers": 1,
        "kokoro": {"pack": pack, "british": british, "vocab": {ch: i for i, ch in enumerate(VOCAB)}},
    }
    return k, cfg


def _tok(text, ipa, punct="", emph=0):
    t = {"text": text, "ipa": ipa, "punct": punct}
    if emph:
        t["emph"] = emph
    return t


SENTENCE = [
    _tok("it", "ˈɪt", ","),
    _tok("was", "wʌz"),
    _tok("never", "nˈɛvɚ"),
    _tok("so", "sˈoʊ", "."),
]


def _render(tokens, params=None, sess=None, british=False):
    """`_synth_tokens` on the fake voice: (result, session, wav rate, wav samples). The sentence alone
    (`after` 0) unless `params` says otherwise: what is said after it is section 12's."""
    k, cfg = _backend(british)
    sess = sess or _Session()
    with tempfile.TemporaryDirectory() as td:
        out = Path(td) / "a.wav"
        res = k._synth_tokens(
            list(tokens),
            "kokoro",
            str(out),
            {"phonemizer": "ghost", "pause_scale": 0.0, "trail": 0.0, "after": 0, **(params or {})},
            cfg,
            sess,
        )
        with wave.open(str(out)) as w:
            rate, n = w.getframerate(), w.getnframes()
    return res, sess, rate, n


def _syms(text: str, src: int = 0):
    return [(ch, src) for ch in text]


def _read_at(sess, pace: float) -> list:
    """What `sess` was fed for the reading's own calls at `pace`: never the plan at speed 1.0 a faster pace is
    floored by (the backend's header, "The pace never squashes a vowel")."""
    return [f for f in sess.fed if abs(float(f["speed"]) - pace) < 1e-4]


# -- 1. the symbols -----------------------------------------------------------


@check
def test_american_symbols():
    """misaki's American spelling of eSpeak's reading."""
    from backends.kokoro import kokoro_symbols

    def said(ipa):
        return "".join(s for s, _, _ in kokoro_symbols(_syms(ipa), False))

    eq(said("hˈeɪ"), "hˈA", "eɪ is A")
    eq(said("bˈʌɾɚ"), "bˈʌTəɹ", "the flap is T, ɚ is əɹ")
    eq(said("bˈɑːɾl̩"), "bˈɑTᵊl", "no length mark in American; a syllabic l is ᵊl")
    eq(said("ɡˈoʊ"), "ɡˈO", "oʊ is O")
    eq(said("dʒˈʌmp tʃˈɪp"), "ʤˈʌmp ʧˈɪp", "the affricates are one symbol each")
    eq(said("hɜː"), "hɜɹ", "the NURSE vowel takes its r")
    eq(said("bˈɔɪ"), "bˈY", "ɔɪ is Y")
    eq(said("ɪɾ ˈaʊt"), "ɪt ˈWt", "a flap that ends its word is a t")
    eq(said("kˈʌɾ ɪɾ."), "kˈʌt ɪt.", "...before a word or a mark")
    pair = kokoro_symbols([("ɔ", 0), ("ɪ", 1)], False)
    eq([s for s, _, _ in pair], ["ɔ", "ɪ"], "two words' symbols are never merged into one")


@check
def test_british_symbols():
    from backends.kokoro import kokoro_symbols

    def said(ipa):
        return "".join(s for s, _, _ in kokoro_symbols(_syms(ipa), True))

    eq(said("hˈeə"), "hˈɛː", "the SQUARE vowel is ɛː, not A then ə")
    eq(said("ɡˈəʊ"), "ɡˈQ", "əʊ is Q")
    eq(said("kˈɑːt"), "kˈɑːt", "British keeps its length marks")


@check
def test_units_keep_their_places():
    """Each symbol written says which of eSpeak's it came from."""
    from backends.kokoro import kokoro_symbols

    got = kokoro_symbols(_syms("sˈeɪ", 3), False)
    eq([(s, src, at) for s, src, at in got], [("s", 3, (0,)), ("ˈ", 3, (1,)), ("A", 3, (2, 3))],
       "A was written from places 2 and 3")


@check
def test_a_held_diphthong_opens():
    """A stretched word's diphthong is said as its open vowel and then itself, most of the hold on the first; another word's
    (the control), a plain vowel's and another of the word's own vowels are as they were."""
    from backends.kokoro import _opened, kokoro_symbols

    syms = _syms("soʊ", 0) + _syms("soʊ", 1)
    units, shares = _opened(kokoro_symbols(syms, False), syms, {0: 0})
    eq("".join(s for s, _, _ in units), "sʌOsO", "the stretched word's diphthong opens, the other's does not")
    eq({k: v[0] for k, v in shares.items()}, {1: 0, 2: 0}, "both its units are held")
    ok(abs(sum(v[1] for v in shares.values()) - 1.0) < 1e-9 and shares[1][1] > shares[2][1], "most of it on the open vowel")
    syms = _syms("əmˈeɪzɪŋ", 0)
    units, shares = _opened(kokoro_symbols(syms, False), syms, {0: 1})
    eq("".join(s for s, _, _ in units).replace("ˈ", ""), "əmɛAzɪŋ", "the vowel named is the one held")
    syms = _syms("lʌv", 0)
    units, shares = _opened(kokoro_symbols(syms, False), syms, {0: 4})
    eq(("".join(s for s, _, _ in units), shares), ("lʌv", {1: (0, 1.0)}), "a plain vowel is held whole, the last past the end")
    import inflection

    syms = _syms("əmˈeɪzɪŋ", 0)
    for which, want in ((inflection.STRESSED_VOWEL, "A"), (inflection.LAST_VOWEL, "ɪ"), (0, "ə")):
        units, shares = _opened(kokoro_symbols(syms, False), syms, {0: which})
        eq(units[max(shares)][0], want, "held_at %d names its vowel" % which)


@check
def test_the_happy_vowel():
    """eSpeak's readings, as measured, against the words' dictionary readings (ghost's CMUdict ARPAbet)."""
    from backends.kokoro import KokoroBackend, happy_vowels
    from backends.piper import PiperBackend

    def arpa(s):
        return [p if p[-1].isdigit() else p + "0" for p in s.split()]

    sitter = arpa("B EY1 B IY0 S IH2 T ER0")
    eq(happy_vowels("bˈeɪbɪsˌɪɾɚ", sitter), "bˈeɪbisˌɪɾɚ", "babysitter: the y after the stress is 'ee'")
    eq(happy_vowels("ˈɛvɹɪθˌɪŋ", arpa("EH1 V R IY0 TH IH2 NG")), "ˈɛvɹiθˌɪŋ", "everything")
    eq(happy_vowels("vˈɪdɪoʊ", arpa("V IH1 D IY0 OW0")), "vˈɪdioʊ", "video: before a vowel")
    eq(happy_vowels("ɹɪˈækʃən", arpa("R IY0 AE1 K SH AH0 N")), "ɹiˈækʃən", "reaction: before a vowel, ahead of the stress")
    eq(happy_vowels("pɹɪtˈɛnd", arpa("P R IY0 T EH1 N D")), "pɹɪtˈɛnd",
       "CONTROL: pretend - an unstressed prefix before a consonant is said as eSpeak reads it")
    eq(happy_vowels("bˈeɪbsˌɪɾɚ", sitter), "bˈeɪbsˌɪɾɚ", "CONTROL: vowels that do not line up are left alone")
    eq(happy_vowels("bˈeɪbi", arpa("B EY1 B IY0")), "bˈeɪbi", "CONTROL: a happy vowel eSpeak already reads is as it was")
    tok = {"text": "babysitter", "fallback": sitter}
    k = KokoroBackend()
    eq(k._dictionary_reading("bˈeɪbɪsˌɪɾɚ", tok), "bˈeɪbisˌɪɾɚ", "Kokoro is sent the dictionary's vowel")
    eq(k._dictionary_reading("bˈeɪbɪsˌɪɾɚ", {**tok, "rare": True}), "bˈeɪbɪsˌɪɾɚ",
       "CONTROL: a word no dictionary holds (its ARPAbet a guess), as eSpeak read it")
    eq(PiperBackend()._dictionary_reading("bˈeɪbɪsˌɪɾɚ", tok), "bˈeɪbɪsˌɪɾɚ",
       "CONTROL: Piper, taught on eSpeak's own readings, is sent them")


@check
def test_the_stress_before_the_main_one():
    """A secondary stress the dictionary has before the main one, and eSpeak leaves out, is written."""
    from backends.kokoro import KokoroBackend, opening_stress

    okay = ["OW2", "K0", "EY1"]
    eq(opening_stress("oʊkˈeɪ", okay), "ˌoʊkˈeɪ", "okay: its o is said")
    eq(opening_stress("kɑːnvɚsˈeɪʃən", "K0 AA2 N0 V0 ER0 S0 EY1 SH0 AH0 N0".split()), "kˌɑːnvɚsˈeɪʃən", "conversation")
    eq(opening_stress("hoʊtˈɛl", "HH0 OW0 T0 EH1 L0".split()), "hoʊtˈɛl",
       "CONTROL: hotel - the dictionary leaves it unstressed too")
    eq(opening_stress("dᵻsˈaɪd", "D0 IH2 S0 AY1 D0".split()), "dᵻsˈaɪd", "CONTROL: a reduced vowel stays reduced")
    eq(opening_stress("ˌoʊkˈeɪ", okay), "ˌoʊkˈeɪ", "CONTROL: one eSpeak marks is as it was")
    eq(opening_stress("kˈeɪ", okay), "kˈeɪ", "CONTROL: vowels that do not line up are left alone")
    tok = {"text": "okay", "fallback": okay}
    eq(KokoroBackend()._dictionary_reading("oʊkˈeɪ", tok), "ˌoʊkˈeɪ", "Kokoro is sent it")


@check
def test_a_first_word_alone_keeps_its_onset():
    """No consonant a first word opens on is planned under LONE_ONSET where a comma follows it; the rest of it, and of
    the sentence, is planned as it was."""
    import backends.kokoro as K

    def frames(mark):
        toks = [_tok("like", "lˈaɪk", mark), _tok("he", "hiː"), _tok("was", "wʌz", ".")]
        _res, sess, _rate, _n = _render(toks)
        fed = sess.fed[-1]
        return [(VOCAB[i], int(f)) for i, f in zip(fed["ids"], fed["frames"])]

    was = K.LONE_ONSET
    try:
        K.LONE_ONSET = 0.0
        bare, running = frames(","), frames("")
        K.LONE_ONSET = 0.15  # past anything the fake plans, so the floor is what is seen
        alone, run_on = frames(","), frames("")
    finally:
        K.LONE_ONSET = was
    ok(dict(bare)["l"] < 6 <= dict(alone)["l"], "the l of 'Like,' is held to its least", str(alone))
    eq([f for f in alone if f[0] != "l"], [f for f in bare if f[0] != "l"], "nothing else is: not its k, nor the words after")
    eq(run_on, running, "CONTROL: with no comma after it, the word is planned as it was")


# -- 2. the ids ----------------------------------------------------------------


@check
def test_ids_one_a_symbol():
    import numpy as np

    _res, sess, _rate, _n = _render(SENTENCE)
    fed = sess.fed[0]
    ids = fed["ids"]
    eq((ids[0], ids[-1]), (0, 0), "a pad at each end")
    ok(0 not in ids[1:-1], "no pads between the symbols")
    body = "".join(VOCAB[i] for i in ids[1:-1])
    eq(body, "ˈɪt, wʌz nˈɛvəɹ sˈO.", "the sentence as Kokoro reads it, nothing before it, ending on its mark")
    eq(float(np.asarray(fed["style"]).ravel()[0]), float(len(ids) - 3),
       "the style is the pack's row for the sentence's own token count")


@check
def test_first_pad_keeps_its_length_at_every_pace():
    """Kokoro is silent for a fixed stretch from the start of the sequence and voices what follows, and its pad's own
    plan at speed 1.0 lands the first word there (the backend's header, THE OPENING). So at any pace the pad is that
    plan, and only the words follow the pace. The control is a graph that takes no scale: the speed divides its pad."""
    import numpy as np

    words = {}
    for pace in (0.85, 1.0, 1.6):
        _res, sess, _rate, _n = _render(SENTENCE, {"length_scale": 1.0 / pace}, sess=_Session(lead=14.0))
        fed = _read_at(sess, pace)[0]
        eq(int(fed["frames"][0]), 14, f"at Pace {pace} the first pad is its own 14 frames")
        words[pace] = int(np.sum(fed["frames"][1:-1]))
    ok(words[1.6] < words[1.0] < words[0.85], "and the words follow the pace", str(words))
    long = [_tok("word%d" % i, "wˈɜːd", "," if i % 9 == 8 else "") for i in range(120)]
    long[-1]["punct"] = "."
    _res, sess, _rate, _n = _render(long, {"length_scale": 1.0 / 1.6}, sess=_Session(lead=14.0))
    ok(len(sess.fed) > 1 and all(int(fed["frames"][0]) == 14 for fed in sess.fed), "and so does each piece's",
       "%d pieces" % len(sess.fed))
    _res, sess, _rate, _n = _render(SENTENCE, {"length_scale": 1.0}, sess=_Session(lead=14.0))
    eq(sess.fed[0]["scale"], None, "at speed 1.0 nothing is fed: the stock graph's plan, sample for sample")
    _res, sess, _rate, _n = _render(SENTENCE, {"length_scale": 1.0 / 1.6}, sess=_Session(takes=(), lead=14.0))
    eq(int(sess.fed[0]["frames"][0]), 9, "the control: where no scale is taken, Pace 1.6 divides the pad")


# -- 3. the comma's floor ------------------------------------------------------


@check
def test_no_rest_is_floored():
    """Kokoro holds a word through frames floored on its word-space (it does not rest in them), so no
    rest is floored: with a comma and a pause asked, only the opening vowel's floor is fed."""
    params = {"pause_scale": 1.0}
    _res, sess, _rate, _n = _render(SENTENCE, params)
    fed = sess.fed[0]
    floored = [VOCAB[fed["ids"][i]] for i, f in enumerate(fed["floor"]) if f > 0.0]
    eq(floored, ["ɪ"], "a comma floors nothing; the opening vowel alone is held up")
    toks = [dict(t) for t in SENTENCE]
    toks[1]["rest_after"] = 1.0
    _res, sess, _rate, _n = _render(toks, params)
    floored = [VOCAB[sess.fed[0]["ids"][i]] for i, f in enumerate(sess.fed[0]["floor"]) if f > 0.0]
    eq(floored, ["ɪ"], "nor does a hesitation after a word")


@check
def test_a_rest_is_cut_where_its_gap_is():
    """The window a rest is cut in runs from GAP_BACK before the (corrected) end of the word to GAP_REACH
    past the next word's start, never past either word; Piper's runs from the word's end to a frame into
    the next."""
    from backends.kokoro import GAP_BACK, GAP_REACH, KokoroBackend
    from backends.piper import PiperBackend

    edges = {0: (0.0, 0.4), 1: (0.45, 0.9)}
    lo, hi = KokoroBackend._gap(edges, 0, 0.025)
    ok(abs(lo - (0.4 - GAP_BACK)) < 1e-9 and abs(hi - (0.45 + GAP_REACH)) < 1e-9,
       "Kokoro's window: %.3f to %.3f s" % (lo, hi))
    ok(hi < 0.675, "never as far as the middle of the next word (its closures are silences too)")
    short = {0: (0.0, 0.4), 1: (0.45, 0.47)}
    eq(KokoroBackend._gap(short, 0, 0.025)[1], 0.47, "never past the end of the next word")
    plo, phi = PiperBackend._gap(edges, 0, 0.025)
    ok(abs(plo - 0.4) < 1e-9 and abs(phi - 0.475) < 1e-9, "Piper's is unchanged: %.3f to %.3f s" % (plo, phi))
    eq(KokoroBackend._gap(edges, 1, 0.025), None, "after the last word, none")


@check
def test_a_stops_release_stays_its_word():
    """'it,' before 'haven't': the vowel, the silence of the t's closure, its release, the next word's
    breath. Cut in Kokoro's window, the rest goes in after the release; reaching GAP_REACH back into the
    word (the window as it was) found the closure and put the release after the rest (the control)."""
    import numpy as np
    from backends.kokoro import GAP_REACH, KokoroBackend
    from backends.piper import SPLICE_QUIET, _trough

    sr = 24000
    rng = np.random.default_rng(3)
    t = np.arange(int(0.8 * sr)) / sr
    vowel = (0.5 * np.sin(2 * np.pi * 180.0 * t)).astype(np.float32)
    a = np.zeros(t.size, np.float32)

    def lay(t0, t1, x):
        a[int(t0 * sr) : int(t1 * sr)] = x[int(t0 * sr) : int(t1 * sr)]

    lay(0.10, 0.34, vowel)  # "i"; then the closure, silent, to 0.375
    lay(0.375, 0.39, (0.3 * rng.uniform(-1.0, 1.0, t.size)).astype(np.float32))  # the t's release
    lay(0.39, 0.47, (0.05 * rng.uniform(-1.0, 1.0, t.size)).astype(np.float32))  # "h"
    lay(0.47, 0.80, vowel)  # "aven't"
    edges = {0: (0.10, 0.40), 1: (0.45, 0.80)}
    quiet = float(np.abs(a).max()) * SPLICE_QUIET
    lo, hi = KokoroBackend._gap(edges, 0, 0.025)
    cut = _trough(a, int(lo * sr), int(hi * sr), sr, quiet) / sr
    ok(cut >= 0.39, "the rest goes in after the release", "%.3f s" % cut)
    old = _trough(a, int((0.40 - GAP_REACH) * sr), int(hi * sr), sr, quiet) / sr
    ok(0.34 <= old < 0.375, "control: reaching GAP_REACH back, the cut is in the closure", "%.3f s" % old)


@check
def test_a_held_vowel_fades_whole_without_a_step():
    """At a comma it reads straight through, Kokoro holds the word's vowel up to the next word. The trail,
    as Kokoro makes it, fades it right up to the next word's start, and the way back up runs on into that
    word. Controls: walked back over sound (Piper's), the voice is at full level again before the next
    word - the dip half way through the vowel, where the cut went; not run on, the way back is a step."""
    import numpy as np
    import backends.piper as P
    from backends.kokoro import KokoroBackend

    sr = 24000
    t = np.arange(int(1.0 * sr)) / sr
    a = (0.5 * np.sin(2 * np.pi * 180.0 * t)).astype(np.float32)  # one voice, sounding throughout
    edges = {0: (0.10, 0.40), 1: (0.45, 0.90)}
    group = [{"text": "you", "punct": ","}, {"text": "my", "punct": ""}, {"text": "love", "punct": ""},
             {"text": "again", "punct": ""}]  # a comma's whole rest: cut short, neither opening nor tail is a short one
    params = {"pause_scale": 6.5}

    def gain(out, t0, t1):
        """The trail's gain in dB over [t0, t1), where the input is not near a zero crossing."""
        x = a[int(t0 * sr) : int(t1 * sr)].astype(np.float64)
        y = out[int(t0 * sr) : int(t1 * sr)].astype(np.float64)
        keep = np.abs(x) > 0.1
        return 20.0 * np.log10(np.abs(y[keep]) / np.abs(x[keep]))

    def steepest(out):
        return float(np.max(np.abs(np.diff(gain(out, 0.3, 0.6)))))

    real = P.TRAIL_SAG
    P.TRAIL_SAG = 0.0  # no pitch sag: what comes out is the input times the trail's gain
    try:
        made = P._trail(a, edges, group, params, sr, walk_back=KokoroBackend.trail_early,
                        through=KokoroBackend.trail_through)
        walked = P._trail(a, edges, group, params, sr)
        stepped = P._trail(a, edges, group, params, sr, walk_back=KokoroBackend.trail_early, through=False)
    finally:
        P.TRAIL_SAG = real
    late = float(np.median(gain(made, 0.425, 0.435)))
    ok(late < -10.0, "the vowel is still fading 15 ms before the next word starts", "%+.1f dB" % late)
    ok(steepest(made) < 1.0, "and comes back up without a step", "%.2f dB a sample at most" % steepest(made))
    back = float(np.median(gain(walked, 0.425, 0.435)))
    ok(back > -1.0, "control: walked back over the vowel, it is at full level there again", "%+.1f dB" % back)
    ok(steepest(stepped) > 10.0, "control: not run on, it comes back in one step",
       "%.1f dB" % steepest(stepped))


@check
def test_a_short_last_vowel_is_held():
    """Before a rest, the word's last vowel is floored at HOLD_LEAST in all - "uː" sharing it between its
    two symbols, "eɪ" (A) taking it alone - and a weaker boundary (Pause 1, half the trail) holds less; a
    sentence's last word has no trail and is not held. Without the trail, the opening vowel alone (the
    control)."""
    import numpy as np
    from backends.kokoro import HOLD_LEAST

    toks = [_tok("so", "sˈəʊ"), _tok("you", "jˈuː", ","), _tok("say", "sˈeɪ", ","), _tok("it", "ˈɪt", ".")]

    def floored(params):
        _res, sess, _rate, _n = _render(toks, params, british=True)
        fed = sess.fed[0]
        return [(VOCAB[fed["ids"][i]], float(f)) for i, f in enumerate(fed["floor"]) if f > 0.0]

    whole = float(np.ceil(HOLD_LEAST / 0.025 - 1e-9))  # at length scale 1, a full boundary: 4 frames
    eq(floored({"pause_scale": 6.5, "trail": 1.0}),
       [("Q", 2.0), ("u", whole / 2), ("ː", whole / 2), ("A", whole)],
       "the opening vowel, then each held vowel at HOLD_LEAST: 'you''s shared, 'say''s alone, 'it.' none")
    weak = dict(floored({"pause_scale": 1.0, "trail": 1.0}))
    ok(weak["A"] < whole, "a weaker boundary holds less", "%d frames" % weak["A"])
    eq(floored({"pause_scale": 6.5, "trail": 0.0}), [("Q", 2.0)], "control: no trail, no hold")


@check
def test_the_pace_never_squashes_a_vowel():
    """Above speed 1.0 the piece is planned at speed 1.0 first and every vowel floored at its frames there, up to
    VOWEL_LEAST: past about 1.3x the Round leaves a vowel one frame and its syllable is not heard. A consonant keeps
    the pace, a vowel Kokoro plans one frame at speed 1.0 stays one, and at speed 1.0 no plan is made beside the
    call. The control is a graph that takes no floor: at Pace 1.6 its vowels round to a frame."""
    from backends.kokoro import VOWEL_LEAST

    vowels = set("AIOQWYᵻaeiouæɑɒɔəɛɜɪʊʌ")
    sounds = set(VOCAB) - set("$;:,.!?—… ˈˌː")

    def said(pace, sess):
        _res, sess, _rate, _n = _render(SENTENCE, {"length_scale": 1.0 / pace}, sess=sess)
        fed = _read_at(sess, pace)[-1]
        return [(VOCAB[i], int(f)) for i, f in zip(fed["ids"], fed["frames"])], sess

    fast, sess = said(1.6, _Session(held={"ʌ": 1.0}))
    ok(all(f >= VOWEL_LEAST for s, f in fast if s in vowels and s != "ʌ"),
       "at Pace 1.6 every vowel keeps VOWEL_LEAST frames", str(fast))
    eq([f for s, f in fast if s == "ʌ"], [1], "a vowel planned one frame at speed 1.0 stays one")
    ok(any(f == 1 for s, f in fast if s in sounds - vowels), "a consonant keeps the pace", str(fast))
    eq(len(_read_at(sess, 1.0)), 1, "one plan at speed 1.0 beside the call")
    _slow, sess = said(1.0, _Session(held={"ʌ": 1.0}))
    eq(len(sess.fed), 1, "at speed 1.0 the call alone")
    squashed, _sess = said(1.6, _Session(takes=()))
    ok(any(f == 1 for s, f in squashed if s in vowels),
       "control: a graph that takes no floor rounds a vowel to one frame at Pace 1.6", str(squashed))


@check
def test_the_trail_but_no_lead():
    """No rest is floored on Kokoro, and a floored rest is what made the next word's lead long: the lead is
    not quieted; the trail (the word before a rest let go of) is made, on the corrected plan. On Piper both
    are made (the control)."""
    import backends.piper as P
    from backends.piper import PiperBackend

    called: list = []
    real = (P._trail, P._quiet_lead)

    def trail(audio, *a, **k):
        called.append("trail")
        return audio

    def lead(audio, *a, **k):
        called.append("lead")
        return audio

    P._trail, P._quiet_lead = trail, lead
    try:
        _render(SENTENCE, {"pause_scale": 1.0, "trail": 1.0})
        eq(called, ["trail"], "Kokoro: the trail is made, the lead is not")
        called.clear()
        from test_expression import _Session as PiperSession, _cfg as piper_cfg

        with tempfile.TemporaryDirectory() as td:
            PiperBackend()._synth_tokens([dict(t, fallback=["AH0"]) for t in SENTENCE], "fake", str(Path(td) / "p.wav"),
                                         {"phonemizer": "ghost", "pause_scale": 1.0, "trail": 1.0}, piper_cfg(), PiperSession())
        eq(called, ["lead", "trail"], "Piper, the same sentence: both are made (the control)")
    finally:
        P._trail, P._quiet_lead = real


# -- 4. stress -----------------------------------------------------------------


@check
def test_stress_scales_its_syllable():
    toks = [dict(t) for t in SENTENCE]
    toks[2]["emph"] = 1
    _res, sess, _rate, _n = _render(toks)
    fed = sess.fed[0]
    ok(fed["scale"] is not None, "a leaned-on word feeds the duration scale")
    scaled = [VOCAB[fed["ids"][i]] for i, m in enumerate(fed["scale"]) if m != 1.0]
    eq(scaled, ["ˈ", "ɛ"], "only 'never''s stressed syllable: its mark and its vowel")
    _res, sess, _rate, _n = _render(SENTENCE)
    eq(sess.fed[0]["scale"], None, "an unmarked sentence feeds no scale")


# -- 5. the times, the phones, the rate ----------------------------------------


@check
def test_times_phones_and_rate():
    import numpy as np
    from backends.kokoro import HOP, OUT_RATE, PLAN_LEAD, SR

    toks = [_tok("say", "sˈeɪ"), _tok("it", "ˈɪt", ".")]
    res, sess, rate, n = _render(toks)
    fed = sess.fed[0]
    plan = np.array([1.0 if i in (0, SPACE) else 2.0 + (i % 3) for i in fed["ids"]])
    want = float(plan.sum()) * HOP / SR
    ok(abs(res["duration"] - want) < 1e-3, "the take is the plan's frames of 600 samples at 24 kHz",
       "%.4f s" % res["duration"])
    eq(rate, OUT_RATE, "handed back at 22,050")
    ok(abs(n - want * OUT_RATE) <= 1, "with its seconds kept", "%d samples" % n)
    eq(res["sample_rate"], OUT_RATE, "and says so")
    ids = fed["ids"]
    # every time is the plan's told PLAN_LEAD earlier (Kokoro's audio runs that far ahead of its plan)
    t = np.maximum(np.concatenate([[0.0], np.cumsum(plan)]) * HOP / SR - PLAN_LEAD, 0.0)
    s_at = ids.index(VOCAB.index("s"))
    a_at = ids.index(VOCAB.index("A"))
    phones = res["phones"]
    eq([p["p"] for p in phones], ["s", "e", "ɪ", "ɪ", "t"], "the phones in eSpeak's symbols")
    ok(abs(phones[0]["t0"] - t[s_at]) < 1e-3, "s starts where its frames do, PLAN_LEAD earlier")
    mid = (t[a_at] + t[a_at + 1]) / 2.0
    ok(abs(phones[1]["t1"] - mid) < 1e-3 and abs(phones[2]["t0"] - mid) < 1e-3,
       "A's time is shared by e and ɪ")
    spans = {row["index"]: (row["t0"], row["t1"]) for row in res["tokens"]}
    ok(abs(spans[0][0] - t[1]) < 1e-3, "the first word starts after the pad's frames, PLAN_LEAD earlier")


@check
def test_ends_trimmed_to_the_seam():
    """Kokoro's 14-frame first pad and its silent marks at the end are cut to the silence the
    seam was measured on; the plain fake, which sounds through its pad, is the control (nothing cut above).
    The fake's audio does not run ahead of its plan, so the head keeps SEAM_LEAD before where the plan, told
    PLAN_LEAD early, puts the first sound - never nearer it - and the first word is told SEAM_LEAD in."""
    import numpy as np
    from backends.kokoro import OUT_RATE, PLAN_LEAD, SEAM_LEAD, SEAM_TAIL

    sess = _Session(lead=14.0, tail=10.0, quiet_marks=True)
    res, sess, rate, n = _render([_tok("say", "sˈeɪ"), _tok("so", "sˈoʊ", ".")], sess=sess)
    spans = {row["index"]: (row["t0"], row["t1"]) for row in res["tokens"]}
    first = SEAM_LEAD
    ok(abs(spans[0][0] - first) < 2e-3, "the first word starts SEAM_LEAD in, not 350 ms (the pad)",
       "%.3f s" % spans[0][0])
    ok(abs(res["phones"][0]["t0"] - first) < 2e-3, "and its first phone with it")
    fed = sess.fed[0]
    ids = fed["ids"]
    plan = np.array([14.0] + [1.0 if i in (0, SPACE) else 2.0 + (i % 3) for i in ids[1:-1]] + [10.0])
    ok(float(plan[max(k for k, i in enumerate(ids) if i not in sess.quiet) + 1 :].sum()) * 0.025 > SEAM_TAIL,
       "the fake's ends hold more silence than the seam allows")
    last = max(k for k, i in enumerate(ids) if i not in sess.quiet)
    said_to = float(plan[: last + 1].sum()) * 0.025 - (14.0 * 0.025 - PLAN_LEAD - SEAM_LEAD)
    ok(abs(res["duration"] - (said_to + SEAM_TAIL)) < 2e-3, "SEAM_TAIL kept after the last sound",
       "%.3f s" % (res["duration"] - said_to))
    ok(abs(n - res["duration"] * OUT_RATE) <= 1, "the take is as long as its times say")


@check
def test_no_hiss_after_a_voiced_end():
    """A take whose plan ends voiced loses what hisses after its last voiced moment; one whose last sound
    is a hiss keeps every sample (the control)."""
    import numpy as np
    from backends.kokoro import SR, _quiet_tail

    rng = np.random.default_rng(7)
    t = np.arange(int(0.3 * SR)) / SR
    voice = (0.5 * np.sin(2 * np.pi * 180.0 * t)).astype(np.float32)
    noise = rng.standard_normal(int(0.12 * SR)).astype(np.float32)
    hiss = np.diff(np.concatenate([[0.0], noise])).astype(np.float32) * 0.08  # mostly above 4 kHz
    thump = (0.02 * np.sin(2 * np.pi * 60.0 * np.arange(int(0.01 * SR)) / SR)).astype(np.float32)
    # ...a lone low frame at the very end (a thump in the last pad) is not the voice going on
    take = np.concatenate([voice, hiss, np.zeros(int(0.05 * SR), np.float32), thump])
    quiet = _quiet_tail(take, "ʊ")
    tail = quiet[voice.size + int(0.04 * SR):]
    ok(float(np.sqrt(np.mean(_quiet_tail(take[: -thump.size], "ʊ")[voice.size + int(0.04 * SR):] ** 2))) < 1e-6,
       "and without the thump, the same")
    ok(float(np.sqrt(np.mean(tail ** 2))) < 1e-6, "after 'oh', the hiss is let go of",
       "%.1g" % float(np.sqrt(np.mean(tail ** 2))))
    ok(np.array_equal(quiet[: voice.size - int(0.01 * SR)], take[: voice.size - int(0.01 * SR)]), "the voice itself untouched")
    eq(np.array_equal(_quiet_tail(take, "s"), take), True, "after a final s, the hiss is the word: untouched")


# -- 6. a long sentence -----------------------------------------------------------


@check
def test_long_sentence_in_pieces():
    from backends.kokoro import MAX_TOKENS

    toks = []
    for i in range(120):
        toks.append(_tok("word%d" % i, "wˈɜːd", "," if i % 9 == 8 else ""))
    toks[-1]["punct"] = "."
    res, sess, _rate, _n = _render(toks)
    ok(len(sess.fed) > 1, "read in pieces", "%d" % len(sess.fed))
    for fed in sess.fed:
        ok(len(fed["ids"]) - 2 <= MAX_TOKENS and fed["ids"][0] == 0 and fed["ids"][-1] == 0,
           "a piece of at most 510 tokens, a pad at each end")
    first = sess.fed[0]["ids"]
    eq("".join(VOCAB[i] for i in first[-3:-1]), ", ", "the first piece ends after a mark")
    starts = [row["t0"] for row in sorted(res["tokens"], key=lambda r: r["index"])]
    eq(len(starts), len(toks), "every word placed")
    ok(all(b >= a for a, b in zip(starts, starts[1:])), "in order")
    _res, sess, _rate, _n = _render(SENTENCE)
    eq(len(sess.fed), 1, "a short sentence is one piece")


# -- 7. the rounded plan ---------------------------------------------------------


@check
def test_nominal_is_the_rounded_plans():
    import numpy as np
    from backends.kokoro import HOP, SR, KokoroBackend
    from backends.piper import PiperBackend

    from backends.kokoro import HELD

    m = np.array([1.0, 2.0, 3.0, 5.0, 8.0, 13.0])
    eq(KokoroBackend._nominal(m, 1.0, SR), float(m.sum()) * HOP / SR, "exact at ratio 1")
    # a take's ends, trimmed to slivers of a frame: seconds, not plan (the control: unmarked, each is a frame)
    cut = np.array([0.2, 0.0, 0.4, 3.0, 5.0, 0.6])
    ends = np.array([HELD, HELD, HELD, 0.0, 0.0, HELD])
    eq(KokoroBackend._nominal(cut, 1.0, SR, ends), float(cut.sum()) * HOP / SR, "trimmed ends counted as they stand")
    eq(KokoroBackend._nominal(cut, 1.25, SR, ends) - KokoroBackend._nominal(cut[3:5], 1.25, SR),
       1.2 * HOP / SR, "...the same at any scale")
    eq(round(KokoroBackend._nominal(cut, 1.0, SR) * SR / HOP, 6), 12.0,
       "control: unmarked, each sliver counts a whole frame (12 frames where the take holds 9.2)")

    def brute(ratio):
        total = 0.0
        for mm in m:
            if mm <= 1.0:
                total += 1.0
                continue
            x = np.linspace((mm - 0.5) / ratio, (mm + 0.5) / ratio, 200001)[:-1]
            total += float(np.maximum(np.floor(x + 0.5), 1.0).mean())
        return total * HOP / SR

    for r in (0.8, 1.25):
        got = KokoroBackend._nominal(m, r, SR)
        ok(abs(got - brute(r)) < 1e-4, "the mean Round over the interval at ratio %.2f" % r, "%.5f" % got)
    ceiled = PiperBackend._nominal(m, 1.25, SR) * HOP / 256.0
    ok(abs(ceiled - brute(1.25)) > 1e-3, "Piper's ceiled estimate is not it",
       "%.4f against %.4f" % (ceiled, brute(1.25)))


# -- 8. the patch ----------------------------------------------------------------


def _toy_graph(path: Path, rounds: int = 1, after_clip: bool = False) -> None:
    """The export's plan in miniature: durations = x / speed (an output), Round, Clip at 1, Cast,
    and a 'waveform' of the whole frames times 600."""
    import numpy as np
    import onnx
    from onnx import TensorProto, helper, numpy_helper

    plan = "planned" if after_clip else "durations"
    nodes = [helper.make_node("Div", ["x", "speed"], [plan], name="plan")]
    last = plan
    for k in range(rounds):
        nodes.append(helper.make_node("Round", [last], ["r%d" % k], name="round%d" % k))
        last = "r%d" % k
    nodes += [
        helper.make_node("Clip", [last, "one"], ["clipped"], name="clip"),
        helper.make_node("Cast", ["clipped"], ["whole"], to=TensorProto.INT64, name="cast"),
        helper.make_node("Cast", ["whole"], ["wholef"], to=TensorProto.FLOAT, name="back"),
        helper.make_node("Mul", ["wholef", "hop"], ["waveform"], name="wave"),
    ]
    if after_clip:  # v1.1's export: `duration` is the clip, cast to whole numbers
        nodes.append(helper.make_node("Cast", ["whole"], ["durations"], to=TensorProto.FLOAT, name="out"))
    graph = helper.make_graph(
        nodes,
        "toy",
        [
            helper.make_tensor_value_info("x", TensorProto.FLOAT, [None]),
            helper.make_tensor_value_info("speed", TensorProto.FLOAT, [1]),
        ],
        [
            helper.make_tensor_value_info("waveform", TensorProto.FLOAT, [None]),
            helper.make_tensor_value_info("durations", TensorProto.FLOAT, [None]),
        ],
        [
            numpy_helper.from_array(np.array(1.0, np.float32), "one"),
            numpy_helper.from_array(np.array([600.0], np.float32), "hop"),
        ],
    )
    model = helper.make_model(graph, opset_imports=[helper.make_opsetid("", 20)])
    model.ir_version = 10
    onnx.save(model, str(path))


@check
def test_patch():
    import numpy as np
    import onnxruntime as ort
    from backends.kokoro import KokoroBackend

    x = np.array([1.4, 0.3, 2.6], np.float32)
    speed = np.ones(1, np.float32)
    with tempfile.TemporaryDirectory() as td:
        path = Path(td) / "toy.onnx"
        _toy_graph(path)
        stock = ort.InferenceSession(str(path), providers=["CPUExecutionProvider"])
        w0, d0 = stock.run(None, {"x": x, "speed": speed})
        ok(not np.allclose(d0, np.round(d0)), "the stock graph hands back the plan before its Round")
        del stock
        ok(KokoroBackend._patch(path), "patched")
        s = ort.InferenceSession(str(path), providers=["CPUExecutionProvider"])
        eq(sorted(i.name for i in s.get_overridable_initializers()), ["dur_scale", "rest_floor"], "both inputs")
        w1, d1 = s.run(None, {"x": x, "speed": speed})
        eq(w1.tolist(), w0.tolist(), "unfed, the stock graph's output")
        eq(d1.tolist(), [1.0, 1.0, 3.0], "the plan handed back as the whole frames used")
        w2, d2 = s.run(
            None,
            {
                "x": x,
                "speed": speed,
                "dur_scale": np.array([1.5, 1.0, 1.0], np.float32),
                "rest_floor": np.array([0.0, 4.0, 0.0], np.float32),
            },
        )
        eq(d2.tolist(), [2.0, 4.0, 3.0], "scaled before the Round (1.4 x 1.5 = 2.1 -> 2), floored after")
        eq(w2.tolist(), [1200.0, 2400.0, 1800.0], "and the audio is made of that plan")
        before = path.read_bytes()
        eq(KokoroBackend._patch(path), False, "a patched graph is not patched twice")
        eq(path.read_bytes() == before, True, "and is left as it was")
        v11 = Path(td) / "v11.onnx"
        _toy_graph(v11, after_clip=True)
        ok(KokoroBackend._patch(v11), "a graph handing back its clipped plan is patched (v1.1's export)")
        s = ort.InferenceSession(str(v11), providers=["CPUExecutionProvider"])
        _w, d3 = s.run(None, {"x": x, "speed": speed, "dur_scale": np.array([1.5, 1.0, 1.0], np.float32),
                               "rest_floor": np.array([0.0, 4.0, 0.0], np.float32)})
        eq(d3.tolist(), [2.0, 4.0, 3.0], "its own output now says the scaled, floored plan")
        odd = Path(td) / "odd.onnx"
        _toy_graph(odd, rounds=2)
        before = odd.read_bytes()
        eq(KokoroBackend._patch(odd), False, "a graph of another shape is refused")
        eq(odd.read_bytes() == before, True, "and left as it was")


@check
def test_owns_its_voices_only():
    from backends.kokoro import KokoroBackend
    from backends.piper import PiperBackend

    eq(KokoroBackend.owns("kokoro"), True, "the Kokoro voice is Kokoro's")
    eq(KokoroBackend.owns("kokoro-1.1"), True, "and so is its second checkpoint")
    eq(PiperBackend.owns("kokoro"), False, "...and never Piper's")
    eq(KokoroBackend.owns("en_US-libritts-high"), False, "a Piper voice is not Kokoro's")
    eq(KokoroBackend.owns("kokoro-af_heart"), False, "a pack is a speaker, never a voice of its own")


@check
def test_one_voice_its_packs_the_speakers():
    """The Voice list names the model once; the Speaker row picks the pack, each described. (In a voices'
    root of its own: the author's may hold voices taught here.)"""
    from backends.kokoro import PACKS, KokoroBackend

    with _voices_root():
        rows = KokoroBackend().voices()
    eq([r["id"] for r in rows], ["kokoro", "kokoro-1.1", "kokoro-es", "kokoro-fr"],
        "one voice a checkpoint, and the Spanish and French packs")
    v = rows[0]
    eq((v["id"], v["speakers"]), ("kokoro", len(PACKS)), "its packs are its speakers")
    eq(len(v["readers"]), len(PACKS), "each speaker described")
    eq(v["readers"][0], {"reader": "af_heart", "g": "F", "d": "heart, American, grade A"},
       "speaker 0 is af_heart, the one graded A")
    eq(v["readers"][20]["reader"], "bf_emma", "the numbers are the table's order")
    eq(rows[1]["readers"][2], {"reader": "bf_vale", "g": "F", "d": "vale, British, older, ungraded"},
       "v1.1's Vale, described as its card has her")


class _voices_root:
    """XDG_DATA_HOME moved to a folder of its own for the block: the voices' root, emptied."""

    def __enter__(self):
        import os

        self.td = tempfile.TemporaryDirectory()
        self.old = os.environ.get("XDG_DATA_HOME")
        os.environ["XDG_DATA_HOME"] = self.td.name
        return Path(self.td.name) / "ghost" / "voices"

    def __exit__(self, *exc):
        import os

        if self.old is None:
            os.environ.pop("XDG_DATA_HOME", None)
        else:
            os.environ["XDG_DATA_HOME"] = self.old
        self.td.cleanup()


@check
def test_a_voice_taught_here():
    """A VOICE TAUGHT HERE (trained/<id>/: its graph, tokenizer, one pack and voice.json) is listed beside the
    checkpoints - one speaker, its own, under its name - owned, never fetched, and read in its own accent. THE
    CONTROLS: a folder without its description is no voice, nor is a name with a path in it, nor a checkpoint's."""
    import json

    import numpy as np
    from backends.kokoro import READS, KokoroBackend
    from backends.piper import PiperBackend

    with _voices_root() as root:
        d = root / "kokoro" / "trained" / "kokoro-someone"
        (d / "voices").mkdir(parents=True)
        (d / "model.onnx").write_bytes(b"not a graph")
        (d / "tokenizer.json").write_text("{}")
        np.zeros((510, 1, 256), np.float32).tofile(d / "voices" / "voice.bin")
        (d / "voice.json").write_text(json.dumps({"name": "Someone (their own voice)", "british": True,
                                                  "license": "theirs", "chain": "Kokoro, taught"}))
        half = root / "kokoro" / "trained" / "kokoro-half"
        half.mkdir(parents=True)
        (half / "model.onnx").write_bytes(b"not a graph")
        k = KokoroBackend()
        rows = {r["id"]: r for r in k.voices()}
        ok("kokoro-someone" in rows and rows["kokoro-someone"]["speakers"] == 1
           and rows["kokoro-someone"]["name"] == "Someone (their own voice)" and rows["kokoro-someone"]["installed"],
           "a voice taught here is listed under its name, one speaker, installed")
        eq([r for r in rows][:2], ["kokoro", "kokoro-1.1"], "the checkpoints first, as they were")
        eq((KokoroBackend.owns("kokoro-someone"), k._download("kokoro-someone")), (True, 0), "owned, and never fetched")
        k._vocabs["kokoro-someone"] = {"a": 1}
        sp = k._speaker("kokoro-someone", 0)
        eq((sp["espeak"]["voice"], sp["kokoro"]["pack"].shape), ("en-gb", (510, 1, 256)),
           "read in its own accent, from its own pack")
        eq(("blend" in rows["kokoro"], KokoroBackend.describe().get("blend"), PiperBackend.describe().get("blend")),
           (False, True, None), "the backend says its readers blend, never a voice's row - whose fields key its kept takes")
        eq({r["reads"] for r in rows.values()}, {READS}, "every row says how the backend reads (READS), which does key them")
        ok("kokoro-half" not in rows and not KokoroBackend.owns("kokoro-half"), "CONTROL: without its description, no voice")
        ok(not KokoroBackend.owns("../trained/kokoro-someone"), "CONTROL: a name with a path in it is not")
        eq(KokoroBackend._trained("kokoro"), None, "CONTROL: a checkpoint's name is never a voice taught here")


@check
def test_ids_of_are_what_the_graph_is_sent():
    """What a voice is taught on is what it is sent (`ids_of`, utterances.py): the same ids `_render_symbols` fed the
    graph for the same words - pads at both ends, no word-space after the last word."""
    k, cfg = _backend()
    k._vocabs["kokoro"] = cfg["kokoro"]["vocab"]
    _res, sess, _rate, _n = _render(SENTENCE)
    fed = sess.fed[0]["ids"]
    eq(k.ids_of([dict(t) for t in SENTENCE], phonemizer="ghost"), fed, "taught on what it is sent")


@check
def test_a_speaker_is_its_pack_and_accent():
    """The request's speaker number picks the pack and the accent eSpeak reads in; out of range is
    clamped, never an error mid-reading."""
    import numpy as np
    from backends.kokoro import PACKS, KokoroBackend

    k = KokoroBackend()
    k._vocabs = {"kokoro": {ch: i for i, ch in enumerate(VOCAB)}, "kokoro-1.1": {"a": 1}}
    asked: list = []

    def pack_array(family, name):
        asked.append((family, name))
        return np.zeros((510, 1, 256), np.float32)

    k._pack_array = pack_array
    eq(k._speaker("kokoro", 0)["espeak"]["voice"], "en-us", "an American pack is read American")
    emma = [i for i, row in enumerate(PACKS) if row[0] == "bf_emma"][0]
    eq((k._speaker("kokoro", emma)["espeak"]["voice"], k._speaker("kokoro", emma)["kokoro"]["british"]),
       ("en-gb", True), "a British pack is read British")
    k._speaker("kokoro", 999)
    vale = k._speaker("kokoro-1.1", 2)
    eq((vale["espeak"]["voice"], vale["kokoro"]["vocab"]), ("en-gb", {"a": 1}),
       "a speaker of the second checkpoint reads in that checkpoint's symbols")
    eq(asked, [("kokoro", "af_heart"), ("kokoro", "bf_emma"), ("kokoro", PACKS[-1][0]), ("kokoro-1.1", "bf_vale")],
       "each pack loaded once; past the end is the last")


# -- 11. blends ------------------------------------------------------------

# The lines src/voice/voice_blend.gd is held to read the same (tests/voice/voice_blend_unit.gd):
# line -> (method, accent, voices, breath, push, noise)
BLEND_LINES = {
    "mix: af_heart 2, bf_emma 1": (
        "mix", "", [("af_heart", (2.0,), "both"), ("bf_emma", (1.0,), "both")], (0.0,), (0.0,), None),
    "split british: af_heart sound, bf_emma 0.5 delivery": (
        "split", "british", [("af_heart", (1.0,), "sound"), ("bf_emma", (0.5,), "delivery")], (0.0,), (0.0,), None),
    "Swirl welsh: af_heart 999, bf_emma -3, am_puck": (
        "mix", "", [("af_heart", (100.0,), "both"), ("bf_emma", (0.0,), "both"), ("am_puck", (1.0,), "both")],
        (0.0,), (0.0,), None),
    "max: am_santa 60/50/30, af_nicole 40/50/70; breath 0.2/0.6; noise wander 0.3 17": (
        "max", "", [("am_santa", (60.0, 50.0, 30.0), "both"), ("af_nicole", (40.0, 50.0, 70.0), "both")],
        (0.2, 0.6), (0.0,), ("wander", 0.3, 17)),
    "mix: bf_emma; breath 0.7; push -2; noise fixed 0.5": (
        "mix", "", [("bf_emma", (1.0,), "both")], (0.7,), (-1.0,), ("fixed", 0.5, 0)),
    "mix: af_heart, bf_emma; breath x/1; noise hiss 0.4; tremble 3": (
        "mix", "", [("af_heart", (1.0,), "both"), ("bf_emma", (1.0,), "both")], (0.0,), (0.0,), None),
}
# points -> {u: value}: the same curve read in voice_blend.gd's `curve_at`
CURVE_POINTS = {
    (0.0, 1.0): {0.25: 0.25},
    (0.0, 1.0, 0.0): {0.25: 0.625, 0.5: 1.0, 0.75: 0.625},
    (60.0, 50.0, 30.0, 35.0, 30.0): {0.1: 56.48, 0.3: 46.0, 0.6: 31.76, 0.9: 32.48},
    (0.0, 0.0, 1.0, 1.0): {0.4: 0.104, 0.5: 0.5, 0.6: 0.896},
    (0.7,): {0.4: 0.7},
}


def _axes_table():
    """A made-up kokoro_axes.json: breath along the first number, push along the last, a spread of two."""
    breath = [0.0] * 256
    breath[0] = 1.0
    push = [0.0] * 256
    push[255] = 1.0
    spread = [[0.0] * 256, [0.0] * 256]
    spread[0][1], spread[1][2] = 1.0, 1.0
    return {"breath": {"axis": breath, "sigma": 0.5}, "push": {"axis": push, "sigma": 0.25},
            "spread": {"axes": spread, "sd": [2.0, 1.0]}}


@check
def test_a_blend_line_is_read():
    """The line voice_blend.gd writes, read as it reads it: the method, an accent, each reader's weights (one, or
    points across a paragraph) and part, the lanes and the noise - an unknown method a mix, an unknown accent, clause
    or number unsaid, a number clamped. One reader shaped is a voice. THE CONTROLS: one reader unshaped, no colon,
    noise of nothing and nothing are no voice."""
    import blend

    for line, (method, accent, voices, breath, push, noise) in BLEND_LINES.items():
        eq(blend.parse(line), {"method": method, "accent": accent, "voices": voices, "breath": breath, "push": push,
                               "noise": noise}, repr(line))
    for line in ("mix: af_heart", "af_heart, bf_emma", "mix: af_heart; noise fixed 0", "", None):
        eq(blend.parse(line), None, f"CONTROL: {line!r} is no voice")


@check
def test_a_curve_is_read_across_a_paragraph():
    """Points evenly across a paragraph, read by a monotone cubic: through every point, never past two neighbors,
    one point flat. THE CONTROL: a straight line between two points is a straight line."""
    import blend

    for points, want in CURVE_POINTS.items():
        for u, v in want.items():
            eq(round(blend.curve_at(points, u), 6), v, f"{points} at {u}")
    pts = (60.0, 50.0, 30.0, 35.0, 30.0)
    ok(all(abs(blend.curve_at(pts, k / 4) - pts[k]) < 1e-9 for k in range(5)), "through every point")
    lows = [blend.curve_at((0.0, 0.0, 1.0, 1.0), u / 100) for u in range(101)]
    ok(min(lows) >= 0.0 and max(lows) <= 1.0, "never past its points (a share never under nothing)")
    b = blend.parse("mix: af_heart 100/0, bf_emma 0/100")
    eq([round(w, 6) for _r, w, _p in blend.at(b, 0.25)["voices"]], [75.0, 25.0], "a reader's weight at its place")
    eq([w for _r, w, _p in blend.at(b, None)["voices"]], [50.0, 50.0], "...or across the paragraph, its mean")
    eq([w for _r, w, _p in blend.at(blend.parse("mix: af_heart 0, bf_emma 0"), 0.5)["voices"]], [1.0, 1.0],
       "every weight nothing: each counts once")
    ok(blend.moving(b) and not blend.moving(blend.parse("mix: af_heart 2, bf_emma")), "a curve moves; a weight does not")


@check
def test_the_methods_make_a_pack():
    """mix: the weighted average, number by number; spherical: each half's length the readers' own (weighted) where
    the plain mix's is shorter; split: the sound side's timbre with the delivery side's prosody, a side nobody is on
    everyone's; max and min: equal weights each number the largest and the smallest, a weight leaning it toward its
    reader. A reader mixed with itself is itself, by any method."""
    import numpy as np

    import blend

    rng = np.random.default_rng(1)
    a = rng.normal(size=(510, 1, 256)).astype(np.float32)
    b = rng.normal(size=(510, 1, 256)).astype(np.float32)
    both = ["both", "both"]
    ok(np.allclose(blend.make("mix", [a, b], [3, 1], both), 0.75 * a + 0.25 * b, atol=1e-6),
       "a 3:1 mix is three quarters of one and a quarter of the other")
    sph = blend.make("spherical", [a, b], [1, 1], both)
    mix = blend.make("mix", [a, b], [1, 1], both)
    for name, half in (("timbre", slice(0, 128)), ("prosody", slice(128, None))):
        want = (np.linalg.norm(a[..., half], axis=-1) + np.linalg.norm(b[..., half], axis=-1)) / 2
        ok(np.allclose(np.linalg.norm(sph[..., half], axis=-1), want, rtol=1e-4),
           f"spherical keeps the {name}'s length the readers' own")
        ok(float(np.linalg.norm(mix[..., half], axis=-1).mean()) < 0.8 * float(want.mean()),
           f"CONTROL: the plain mix's {name} is shorter")
    sp = blend.make("split", [a, b], [1, 1], ["sound", "delivery"])
    ok(np.array_equal(sp[..., :128], a[..., :128]) and np.array_equal(sp[..., 128:], b[..., 128:]),
       "split: the one's sound with the other's delivery")
    sp = blend.make("split", [a, b], [1, 1], ["sound", "sound"])
    ok(np.allclose(sp[..., 128:], (a[..., 128:] + b[..., 128:]) / 2, atol=1e-6), "a side nobody is on takes everyone")
    ok(np.allclose(blend.make("max", [a, b], [1, 1], both), np.maximum(a, b), atol=1e-6)
       and np.allclose(blend.make("min", [a, b], [2, 2], both), np.minimum(a, b), atol=1e-6),
       "max and min at equal weights: each number the largest and the smallest")
    lean = blend.make("max", [a, b], [5, 1], both)
    ok(np.allclose(lean, np.maximum(a, b) + (5 * a + b) / 6 - (a + b) / 2, atol=1e-5),
       "...a weight leans it toward its reader")
    ok(not np.allclose(lean, np.maximum(a, b), atol=1e-3), "CONTROL: an unequal max is not the plain max")
    for method in blend.METHODS:
        ok(np.allclose(blend.make(method, [a, a], [2, 1], both), a, atol=1e-5), f"{method}: a reader with itself is itself")


@check
def test_a_voice_is_shaped():
    """breath and push move the style along their axes by their sigmas (BREATH_SIGMAS, PUSH_SIGMAS) at their place
    across the paragraph; noise is a draw over the spread, the same everywhere when fixed, easing between paragraphs
    when it wanders, another for another seed. THE CONTROLS: nothing shaped moves nothing, and no axes move nothing."""
    import numpy as np

    import blend

    table = _axes_table()
    b = blend.parse("mix: bf_emma; breath 0/1; push -1")
    off = blend.offset(b, 0.5, 0.0, table)
    ok(abs(off[0] - 0.5 * blend.BREATH_SIGMAS * 0.5) < 1e-9 and abs(off[255] + blend.PUSH_SIGMAS * 0.25) < 1e-9,
       "breath at its place, push all the way down", f"{off[0]:.4f} {off[255]:.4f}")
    ok(not np.any(blend.offset(blend.parse("mix: af_heart, bf_emma"), 0.5, 0.0, table)), "CONTROL: nothing shaped")
    ok(not np.any(blend.offset(b, 0.5, 0.0, {})), "CONTROL: no axes, nothing moved")
    fixed = blend.parse("mix: bf_emma; noise fixed 1 4")
    one, two = blend.offset(fixed, 0.0, 0.0, table), blend.offset(fixed, 1.0, 7.5, table)
    ok(np.allclose(one, two) and np.any(one[1:3]) and not np.any(one[3:]), "fixed noise: one draw, within the spread")
    ok(not np.allclose(one, blend.offset(blend.parse("mix: bf_emma; noise fixed 1 5"), 0.0, 0.0, table)),
       "another seed, another draw")
    wander = blend.parse("mix: bf_emma; noise wander 1 4")
    near = [blend.offset(wander, 0.0, p, table) for p in (2.999, 3.0, 3.001)]
    ok(np.allclose(near[0], near[1], atol=1e-3) and np.allclose(near[1], near[2], atol=1e-3),
       "wandering noise eases on through a paragraph's end")
    ok(not np.allclose(blend.offset(wander, 0.0, 3.0, table), blend.offset(wander, 0.0, 4.0, table)),
       "...and is somewhere else a paragraph on")
    half = blend.offset(blend.parse("mix: bf_emma; noise fixed 0.5 4"), 0.0, 0.0, table)
    ok(np.allclose(half, one / 2), "half the noise is half as far")


@check
def test_a_blends_accent_and_level():
    """Read in its heaviest reader's accent across the paragraph (a split's heaviest delivery's; a tie the first)
    unless it says one; played at its readers' weighted geometric mean gain where it stands, a split's sound side's
    alone."""
    import blend

    us_gb = ["US", "GB"]
    eq(blend.british(blend.parse("mix: af_heart 2, bf_emma"), us_gb), False, "the heaviest reader's accent")
    eq(blend.british(blend.parse("mix: af_heart, bf_emma 2"), us_gb), True, "...whichever it is")
    eq(blend.british(blend.parse("mix: af_heart, bf_emma"), us_gb), False, "a tie, the first")
    eq(blend.british(blend.parse("mix: af_heart 30/30, bf_emma 10/45"), us_gb), False,
       "heaviest across the paragraph, never where it ends")
    eq(blend.british(blend.parse("mix british: af_heart 5, bf_emma"), us_gb), True, "an accent said is the accent")
    eq(blend.british(blend.parse("split: bf_emma 5 sound, af_heart delivery"), ["GB", "US"]), False,
       "in a split, the delivery's")
    eq(round(blend.gain(blend.parse("mix: af_heart, bf_emma"), [1.0, 4.0]), 6), 2.0, "the geometric mean of the gains")
    eq(round(blend.gain(blend.parse("mix: af_heart 3, bf_emma"), [1.0, 16.0]), 6), 2.0, "...by weight")
    moving = blend.parse("mix: af_heart 100/0, bf_emma 0/100")
    eq([round(blend.gain(moving, [1.0, 4.0], u), 6) for u in (0.0, 0.5, 1.0)], [1.0, 2.0, 4.0], "...where it stands")
    eq(round(blend.gain(blend.parse("split: af_heart sound, bf_emma delivery"), [1.0, 4.0]), 6), 1.0,
       "a split's level is its sound's")
    eq(round(blend.gain(blend.parse("max: af_heart 3, bf_emma"), [1.0, 16.0]), 6), 2.0, "max by weight too")


@check
def test_a_request_reads_in_its_blend():
    """A request's `blend` reads in a pack made of the checkpoint's own (`_cfg_of`), once for each place it stands
    across a paragraph (`plan_u`), at its readers' level there, and that pack's row is the style the graph is fed; a
    reader it does not hold is left out; one reader shaped is that reader moved. Given where its sentence stands
    (`plan_span`), a blend that moves is fed a row a token through the graph that moves. THE CONTROLS: no blend, a
    blend naming one reader it holds and shaping nothing, and a voice taught here read the speaker's own pack; a blend
    that never moves, or no span, or no graph to move in, reads a sentence at a time."""
    import numpy as np

    import blend
    from backends.kokoro import BLENDS_KEPT, PACKS, KokoroBackend

    at = {row[0]: i for i, row in enumerate(PACKS)}
    value = {"af_heart": 1.0, "bf_emma": 3.0, "am_puck": 5.0}
    k = KokoroBackend()
    k._vocabs = {"kokoro": {ch: i for i, ch in enumerate(VOCAB)}}
    k._pack_array = lambda family, name: np.full((510, 1, 256), value.get(name, 9.0), np.float32)

    class Levels:
        def gain(self, backend, voice, speaker, cfg, sess):
            return {at["af_heart"]: 1.0, at["bf_emma"]: 4.0}.get(speaker, 1.0)

    k._levels = Levels()
    cfg = k._cfg_of("kokoro", {"speaker": 0, "blend": "mix: af_heart 3, bf_emma 1"})
    ok(np.allclose(cfg["kokoro"]["pack"], 1.5), "a 3:1 mix of packs of 1 and 3 is 1.5")
    eq((cfg["espeak"]["voice"], cfg["kokoro"]["british"]), ("en-us", False), "read in its heaviest reader's accent")
    ok(k._cfg_of("kokoro", {"blend": "mix: af_heart 3, bf_emma 1", "plan_u": 0.9}) is cfg,
       "made once, wherever it is read")
    gain = k._leveled("kokoro", {}, k._cfg_of("kokoro", {"blend": "mix: af_heart, bf_emma"}), None)["level_gain"]
    eq(round(gain, 6), 2.0, "played at its readers' level")
    moving = "mix: af_heart 100/0, bf_emma 0/100"
    ends = [k._cfg_of("kokoro", {"blend": moving, "plan_u": u}) for u in (0.0, 1.0)]
    ok(np.allclose(ends[0]["kokoro"]["pack"], 1.0) and np.allclose(ends[1]["kokoro"]["pack"], 3.0),
       "a blend that moves reads where its sentence stands in the paragraph")
    eq([round(k._leveled("kokoro", {}, c, None)["level_gain"], 6) for c in ends], [1.0, 4.0], "...at the level there")
    blend._axes = _axes_table()
    try:
        shaped = k._cfg_of("kokoro", {"speaker": 0, "blend": "mix: bf_emma; breath 1"})
        pack = shaped["kokoro"]["pack"]
        ok(abs(float(pack[0, 0, 0]) - (3.0 + blend.BREATH_SIGMAS * 0.5)) < 1e-5 and np.allclose(pack[..., 1:], 3.0),
           "one reader shaped is that reader moved along the axis")
        eq(round(k._leveled("kokoro", {}, shaped, None)["level_gain"], 6), 4.0, "...at that reader's level")
    finally:
        blend._axes = None
    ok(np.allclose(k._cfg_of("kokoro", {"blend": "mix: af_heart, bf_emma, af_nobody"})["kokoro"]["pack"], 2.0),
       "a reader the checkpoint does not hold is left out")
    emma = at["bf_emma"]
    ok(k._cfg_of("kokoro", {"speaker": emma}) is k._speaker("kokoro", emma), "CONTROL: no blend is the speaker's pack")
    ok(k._cfg_of("kokoro", {"speaker": emma, "blend": "mix: bf_emma, af_nobody"}) is k._speaker("kokoro", emma),
       "CONTROL: one reader it holds, shaped by nothing, is no blend")
    ok(k._blended("kokoro-someone", "mix: voice, voice") is None, "CONTROL: a voice taught here is never blended")
    for n in range(BLENDS_KEPT + 3):
        k._cfg_of("kokoro", {"blend": f"mix: af_heart {1 + n}, bf_emma"})
    eq(len(k._blends), BLENDS_KEPT, "only the latest blends are kept made")
    # ...and the graph is fed the blend's row
    sess = _Session()
    k._graph = lambda family: sess
    with tempfile.TemporaryDirectory() as td:
        k.synthesize("", "kokoro", str(Path(td) / "a.wav"),
                     {"tokens": [dict(t) for t in SENTENCE], "blend": "mix: af_heart, am_puck", "phonemizer": "ghost",
                      "pause_scale": 0.0, "trail": 0.0})
    ok(np.allclose(sess.fed[0]["style"], 3.0), "the graph is fed the blend's style",
       f"{float(sess.fed[0]['style'].mean()):.2f}")
    # a blend that moves, given where its sentence stands, is fed a row a token through the graph that moves
    moved = _Session()
    k._moving_graph = lambda family: moved
    with tempfile.TemporaryDirectory() as td:
        k.synthesize("", "kokoro", str(Path(td) / "a.wav"),
                     {"tokens": [dict(t) for t in SENTENCE], "blend": "mix: af_heart 100/0, am_puck 0/100",
                      "plan_span": [0.0, 1.0], "phonemizer": "ghost", "pause_scale": 0.0, "trail": 0.0})
    rows = moved.fed[0]["style"] if moved.fed else np.zeros((1, 256))
    ok(rows.shape == (len(moved.fed[0]["ids"]), 256) if moved.fed else False,
       "a blend that moves is fed a row a token, through the graph that moves", str(rows.shape))
    ok(abs(float(rows[0].mean()) - 1.0) < 0.05 and abs(float(rows[-1].mean()) - 5.0) < 0.05
       and np.all(np.diff(rows.mean(axis=1)) >= -1e-6),
       "...each token where it stands: heart at the first word, puck at the last, never back",
       f"{float(rows[0].mean()):.2f} .. {float(rows[-1].mean()):.2f}")
    cfg = k._cfg_of("kokoro", {"blend": "mix: af_heart 100/0, am_puck 0/100", "plan_span": [0.5, 0.75]})
    eq(cfg["kokoro"]["moving"]["span"], (0.5, 0.75), "the span it is read across")
    ok("moving" not in k._cfg_of("kokoro", {"blend": "mix: af_heart 3, am_puck"
                                             , "plan_span": [0.0, 1.0]})["kokoro"],
       "CONTROL: a blend that never moves is read a sentence at a time")
    ok("moving" not in k._cfg_of("kokoro", {"blend": "mix: af_heart 100/0, am_puck 0/100"})["kokoro"],
       "CONTROL: without a span, a sentence at a time")
    k._moving_graph = lambda family: None
    sess.fed.clear()
    with tempfile.TemporaryDirectory() as td:
        k.synthesize("", "kokoro", str(Path(td) / "a.wav"),
                     {"tokens": [dict(t) for t in SENTENCE], "blend": "mix: af_heart 100/0, am_puck 0/100",
                      "plan_span": [0.0, 1.0], "phonemizer": "ghost", "pause_scale": 0.0, "trail": 0.0})
    ok(sess.fed and sess.fed[0]["style"].shape == (1, 256), "CONTROL: with no graph to move in, the stock graph and "
       "one style a sentence")
    rows = blend.rows_along(blend.parse("mix: af_heart 2, am_puck"), [np.full(256, 1.0), np.full(256, 4.0)],
                            [0.0, 0.5, 1.0])
    ok(np.allclose(rows, 2.0), "rows along a blend that never moves are its one style")
    ok(Path(blend.AXES).is_file() and len(blend.axes()["breath"]["axis"]) == 256
       and len(blend.axes()["spread"]["axes"]) == len(blend.axes()["spread"]["sd"]),
       "the axes measured off the readers are beside blend.py, whole")


# -- 12. words after the sentence ---------------------------------------------


@check
def test_a_whispered_word_is_told_no_pitch():
    """A word whispered UNVOICED or more is read by the graph that sings, told no pitch where it is heard (its sounds,
    PLAN_LEAD early) and its source fed its breath; the rest of the sentence keeps its pitch. THE CONTROLS: a word
    whispered less, and a sentence whispering nothing, read by the stock graph; a graph that sings without the breath
    input is still told no pitch, and fed no breath."""
    import types

    import numpy as np
    from backends.kokoro import PLAN_LEAD, UNVOICED

    class _Sung(_Session):
        def __init__(self, breath=True, **kw):
            super().__init__(**kw)
            self.names = ["f0_keep", "f0_set", "n_keep", "n_set"] + (["breath"] if breath else [])
            self.sung: list = []

        def get_inputs(self):
            return []

        def get_overridable_initializers(self):
            return [types.SimpleNamespace(name=n) for n in (*self.takes, *self.names)]

        def run(self, outputs, feeds):
            self.sung.append({k: np.asarray(feeds[k]).ravel() for k in ("f0_keep", "f0_set", "breath") if k in feeds})
            return super().run(outputs, feeds)

    def read(whisper, breath=True):
        k, cfg = _backend()
        cfg["kokoro"]["family"] = "kokoro"
        sess, sung = _Session(), _Sung(breath)
        k._models = {"kokoro": sess}
        k._sung_graphs = lambda family, moving=False: (sung, None)
        toks = [dict(t) for t in SENTENCE]
        if whisper:
            toks[2]["x"] = {"whisper": whisper}
        with tempfile.TemporaryDirectory() as td:
            k._synth_tokens(toks, "kokoro", str(Path(td) / "a.wav"),
                            {"phonemizer": "ghost", "pause_scale": 0.0, "trail": 0.0, "after": 0}, cfg, sess)
        return sess, sung

    sess, sung = read(1.0)
    ok(len(sung.sung) == 1 and "f0_keep" in sung.sung[0], "a whispered word's sentence is read by the graph that sings")
    keep, call = sung.sung[0]["f0_keep"], sung.fed[0]
    body = "".join(VOCAB[i] for i in call["ids"])
    at = body.index("nˈɛvəɹ")
    starts = np.concatenate(([0], np.cumsum(call["frames"]))) * 2
    lead = int(round(PLAN_LEAD / (600 / 24000 / 2)))
    zero = np.nonzero(keep == 0.0)[0]
    first, last = int(starts[at]) - lead, int(starts[at + len("nˈɛvəɹ")]) - lead
    ok(keep.size == int(starts[-1]) and zero.size and np.all(np.diff(zero) == 1)
       and zero[0] == first and last <= zero[-1] + 1 <= int(starts[at + len("nˈɛvəɹ") + 1]) - lead,
       "told no pitch over the word's own sounds, PLAN_LEAD early", "steps %d-%d, the word %d-%d" % (zero[0], zero[-1] + 1, first,
           last))
    ok(float(keep[:first].min()) == 1.0 and float(keep[zero[-1] + 1:].min()) == 1.0, "...and the words round it keep theirs")
    eq(sung.sung[0].get("breath", np.zeros(1)).tolist(), [1.0], "its source fed its breath")
    sess, sung = read(UNVOICED * 0.6)
    ok(not sung.sung and sess.fed, "CONTROL: a word whispered less is read by the stock graph")
    sess, sung = read(0.0)
    ok(not sung.sung and sess.fed, "CONTROL: a sentence whispering nothing is read by the stock graph")
    sess, sung = read(1.0, breath=False)
    ok(sung.sung and float(sung.sung[0]["f0_keep"].min()) == 0.0 and "breath" not in sung.sung[0],
       "CONTROL: a graph that sings without breath is still told no pitch, and fed none")


@check
def test_a_sentence_is_followed_in_its_call():
    """A sentence ending on a full stop is planned alone, then sent with a word-space and its own first word after
    it, in the style of its own count and told that plan up to its last sound: every id before it its frames, the
    last sound and the stop the call's own. Where the model rests at the stop the take is the sentence's: cut
    SEAM_TAIL after its last sound, every time what it is read alone - on a model that hurries what is followed.
    THE CONTROLS: the fake does hurry a followed sentence left to its own plan; a model that reads on at the stop
    (the plain fake, which sounds through its marks) is asked again for the sentence alone; a sentence of one word,
    one ending on no full stop, a graph that takes no plan, and `after` 0, are sent alone."""
    import numpy as np
    from backends.kokoro import AFTER_WORDS, HOLD_OVER

    def body(fed):
        return "".join(VOCAB[i] for i in fed["ids"][1:-1])

    rests = dict(lead=14.0, tail=10.0, quiet_marks=True, stop=12.0, hurry=True)
    said = "ˈɪt, wʌz nˈɛvəɹ sˈO."
    alone, a_sess, _rate, a_n = _render(SENTENCE, sess=_Session(**rests))
    res, sess, _rate, n = _render(SENTENCE, {"after": AFTER_WORDS}, sess=_Session(**rests))
    eq([body(f) for f in sess.fed], [said, said + " ˈɪt", said + " ˈɪt"],
       "the sentence planned alone and followed, then one call: the sentence, a word-space and its own first word")
    plan, followed, call = sess.fed
    eq(float(np.asarray(call["style"]).ravel()[0]), float(len(a_sess.fed[0]["ids"]) - 3),
       "in the style of the sentence's own token count")
    last = len(said) - 1  # the place in a call (a pad first) of the sentence's last sound, the stop after it
    eq(plan["frames"].tolist(), a_sess.fed[0]["frames"].tolist(), "the plan is the one it has read alone")
    eq((call["scale"][:last].tolist(), call["floor"][:last].tolist()),
       ([0.0] * last, [float(f) for f in plan["frames"][:last]]),
       "every id before its last sound is told its frames: its own plan scaled away, floored at them")
    eq((call["scale"][last:].tolist(), call["floor"][last:].tolist()),
       ([1.0] * (len(call["ids"]) - last), [0.0] * (len(call["ids"]) - last)),
       "the last sound, the stop, the word after and the pad are the call's own")
    hurried = _Session(**rests)
    hurried.run(None, {"input_ids": np.array([call["ids"]]), "style": call["style"], "speed": np.ones(1, np.float32)})
    ok(int(hurried.fed[0]["frames"][1:last].sum()) < int(plan["frames"][1:last].sum())
       and int(hurried.fed[0]["frames"][last + 1]) > int(plan["frames"][last + 1]),
       "CONTROL: left to its own plan the followed sentence is hurried, and rests longer at its stop",
       "%d frames against %d" % (hurried.fed[0]["frames"][1:last].sum(), plan["frames"][1:last].sum()))
    eq(call["frames"][: last + 2].tolist(), [*plan["frames"][: last + 1].tolist(), 18],
       "told, it is read in its own frames, the stop's rest the call's")
    ok(abs(n - a_n) <= 1 and abs(res["duration"] - alone["duration"]) < 1e-3,
       "the take is cut SEAM_TAIL after the sentence's last sound, as it is trimmed read alone",
       "%.3f s against %.3f" % (res["duration"], alone["duration"]))
    eq([(r["index"], r["t0"], r["t1"]) for r in res["tokens"]], [(r["index"], r["t0"], r["t1"]) for r in alone["tokens"]],
       "every word where it is read alone")
    eq([(p["p"], p["t0"], p["t1"]) for p in res["phones"]], [(p["p"], p["t0"], p["t1"]) for p in alone["phones"]],
       "and every phone")
    _res, sess, _rate, _n = _render(SENTENCE, {"after": 3}, sess=_Session(**rests))
    eq(body(sess.fed[-1]), said + " ˈɪt, wʌz nˈɛvəɹ", "asked for three, its first three, the mark between them kept")
    two = [_tok("was", "wʌz"), _tok("so", "sˈoʊ", ".")]
    _res, sess, _rate, _n = _render(two, {"after": 3}, sess=_Session(**rests))
    eq(body(sess.fed[-1]), "wʌz sˈO. wʌz sˈO", "a sentence of fewer words is followed by them all, never its stop")
    res, sess, _rate, n = _render(SENTENCE, {"after": AFTER_WORDS})
    eq([body(f) for f in sess.fed], [said, said + " ˈɪt", said + " ˈɪt", said],
       "CONTROL: a model that reads on at the stop is asked again for the sentence alone")
    eq(sess.fed[-1]["scale"], None, "...in its own plan, told nothing")
    plain, _sess, _rate, p_n = _render(SENTENCE)
    ok(n == p_n and res["tokens"] == plain["tokens"], "...and that is the take")
    _res, sess, _rate, _n = _render(SENTENCE, {"after": AFTER_WORDS}, sess=_Session(**rests, held={"z": 9, "t": 9}))
    plan, followed, call = sess.fed
    z, t = call["ids"].index(VOCAB.index("z")), call["ids"].index(VOCAB.index("t"))
    eq((int(plan["frames"][z]), int(plan["frames"][t])), (9, 9), "read alone, the fake holds a sound mid-sentence")
    eq(float(call["floor"][z]), float(followed["frames"][z] + HOLD_OVER),
       "a hold the sentence has only alone is told HOLD_OVER past its plan followed")
    eq(float(call["floor"][t]), 9.0, "CONTROL: a sound before a mark keeps its hold: the rest there is the sentence's")
    _res, sess, _rate, _n = _render([_tok("so", "sˈoʊ", ".")], {"after": 3}, sess=_Session(**rests))
    eq([body(f) for f in sess.fed], ["sˈO."], "CONTROL: a sentence of one word is sent alone")
    open_end = [dict(t) for t in SENTENCE]
    open_end[-1]["punct"] = ","
    _res, sess, _rate, _n = _render(open_end, {"after": AFTER_WORDS}, sess=_Session(**rests))
    eq([body(f) for f in sess.fed], [said[:-1] + ","], "CONTROL: a sentence ending on no full stop is sent alone")
    _res, sess, _rate, _n = _render(SENTENCE, {"after": AFTER_WORDS}, sess=_Session(takes=(), **rests))
    eq([body(f) for f in sess.fed], [said], "CONTROL: a graph that cannot be told a plan is sent the sentence alone")
    _res, sess, _rate, _n = _render(SENTENCE, {"after": 0}, sess=_Session(**rests))
    eq([body(f) for f in sess.fed], [said], "CONTROL: asked for no words after, the sentence alone")


@check
def test_the_words_before_are_cut_away():
    """What the request says was said before the sentence (`before`) is read first in its call, a word-space after
    it, untold; the sentence is told what it is told without it (its plan alone up to its last sound) and the take
    cut SEAM_LEAD before its first sound, in the rest after the words before, faded in from the cut - every word as
    long and as far apart as without them, on a model that hurries what is followed. Read alone (no full stop), it is
    told its plan alone. THE CONTROLS: words before that the model reads on from (no rest after "!" on this fake)
    leave the take as it is without them; words before ending on a comma, and a graph that takes no plan, are never
    sent."""
    import numpy as np
    from backends.kokoro import AFTER_WORDS, BEFORE_FADE, SEAM_LEAD

    def body(fed):
        return "".join(VOCAB[i] for i in fed["ids"][1:-1])

    def render(params, sess):
        k, cfg = _backend()
        with tempfile.TemporaryDirectory() as td:
            out = Path(td) / "a.wav"
            res = k._synth_tokens(list(SENTENCE), "kokoro", str(out),
                                  {"phonemizer": "ghost", "pause_scale": 0.0, "trail": 0.0, **params}, cfg, sess)
            with wave.open(str(out)) as w:
                x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float64) / 32768.0
                rate = w.getframerate()
        return res, x, rate

    def shape(res):
        """Every word's start and end from the first word's start, and the take's end."""
        at = res["tokens"][0]["t0"]
        return [round(v - at, 4) for r in res["tokens"] for v in (r["t0"], r["t1"])] + [round(res["duration"] - at, 3)]

    rests = dict(lead=14.0, tail=10.0, quiet_marks=True, stop=12.0, hurry=True)
    said = "ˈɪt, wʌz nˈɛvəɹ sˈO."
    before = [_tok("we", "wˈi"), _tok("waited", "wˈeɪtɪd", ".")]
    built, x0, rate = render({"after": AFTER_WORDS}, _Session(**rests))
    b_sess = _Session(**rests)
    render({"after": AFTER_WORDS}, b_sess)
    sess = _Session(**rests)
    res, x, _rate = render({"after": AFTER_WORDS, "before": before}, sess)
    eq([body(f) for f in sess.fed], [said, said + " ˈɪt", "wˈi wˈAtɪd. " + said + " ˈɪt"],
       "planned alone and followed without them, then one call: the words before, a word-space, the sentence, its word after")
    call, as_built = sess.fed[-1], b_sess.fed[-1]
    n = len("wˈi wˈAtɪd. ")
    eq((call["scale"][1 : n + 1].tolist(), call["floor"][1 : n + 1].tolist()), ([1.0] * n, [0.0] * n),
       "the words before are the call's own")
    eq((call["scale"][n + 1 :].tolist(), call["floor"][n + 1 :].tolist()),
       (as_built["scale"][1:].tolist(), as_built["floor"][1:].tolist()), "the sentence is told what it is told without them")
    eq(float(call["style"].ravel()[0]), float(as_built["style"].ravel()[0]), "in the style of its own token count")
    eq(shape(res), shape(built), "every word as long and as far apart as without them, the take ending where it does")
    # Kokoro's voice runs PLAN_LEAD ahead of its plan and this fake's on it: a take read alone is trimmed to SEAM_LEAD
    # before its first sound by the plan, the cut by the waveform
    head, built_head = (float(np.flatnonzero(np.abs(v) > 0.05)[0]) / rate for v in (x, x0))
    ok(SEAM_LEAD - 0.003 <= head <= built_head + 0.003,
       "the take starts SEAM_LEAD before its first sound, never later than read without them",
       "%.3f s, %.3f s without them" % (head, built_head))
    ok(float(np.max(np.abs(x[: int(BEFORE_FADE * rate)]))) < 1e-3, "nothing before it but the fade's silence")
    alone_ = [dict(t) for t in SENTENCE]
    alone_[-1]["punct"] = ","
    k, cfg = _backend()
    sess = _Session(**rests)
    with tempfile.TemporaryDirectory() as td:
        k._synth_tokens(alone_, "kokoro", str(Path(td) / "a.wav"),
                        {"phonemizer": "ghost", "pause_scale": 0.0, "trail": 0.0, "before": before}, cfg, sess)
    plan, call = sess.fed
    last = len(said) - 1
    eq((body(plan), body(call)), (said[:-1] + ",", "wˈi wˈAtɪd. " + said[:-1] + ","),
       "read alone (no full stop), planned alone, then read after the words before")
    eq((call["scale"][n + 1 : n + last].tolist(), call["floor"][n + 1 : n + last].tolist()),
       ([0.0] * (last - 1), [float(f) for f in plan["frames"][1:last]]),
       "...told its plan alone up to its last sound")
    eq(float(call["scale"][n + last]), 1.0, "...the last sound the call's")
    sess = _Session(**rests)
    on, _x, _rate = render({"after": AFTER_WORDS, "before": [*before[:-1], _tok("waited", "wˈeɪtɪd", "!")]}, sess)
    eq([body(f) for f in sess.fed][-1], said + " ˈɪt",
       "CONTROL: where the model reads on from the words before, the call is made again without them")
    eq(on["tokens"], built["tokens"], "...and that is the take")
    sess = _Session(**rests)
    render({"after": AFTER_WORDS, "before": [*before[:-1], _tok("waited", "wˈeɪtɪd", ",")]}, sess)
    eq([body(f) for f in sess.fed], [said, said + " ˈɪt", said + " ˈɪt"], "CONTROL: words before ending on a comma are not sent")
    sess = _Session(takes=(), **rests)
    render({"after": AFTER_WORDS, "before": before}, sess)
    eq([body(f) for f in sess.fed], [said], "CONTROL: nor to a graph that cannot be told a plan")


@check
def test_the_plan_alone():
    """`_plan_graph` cuts a graph to its second output, the plan: the same frames for the same feeds and no audio,
    kept beside the graph and made again only when the graph is newer; `_planner` opens it for a graph whose file
    it knows. THE CONTROLS: a file that is no graph has none, and a graph with none plans by itself."""
    import os

    import numpy as np
    import onnxruntime as ort
    from backends.kokoro import PLAN, KokoroBackend

    feeds = {"x": np.array([1.4, 0.3, 2.6], np.float32), "speed": np.ones(1, np.float32),
             "dur_scale": np.array([1.5, 0.0, 1.0], np.float32), "rest_floor": np.array([0.0, 4.0, 0.0], np.float32)}
    with tempfile.TemporaryDirectory() as td:
        path = Path(td) / "toy.onnx"
        _toy_graph(path)
        ok(KokoroBackend._patch(path), "a patched graph")
        full = ort.InferenceSession(str(path), providers=["CPUExecutionProvider"])
        plan = KokoroBackend._plan_graph(path, KokoroBackend._options())
        kept = path.with_name("toy" + PLAN)
        ok(plan is not None and kept.is_file(), "cut to its plan, kept beside it", kept.name)
        eq([o.name for o in plan.get_outputs()], ["durations"], "the plan is all it makes")
        eq(plan.run(None, feeds)[-1].tolist(), full.run(None, feeds)[1].tolist(), "the same frames for the same feeds")
        eq(plan.run(None, feeds)[-1].tolist(), [2.0, 4.0, 3.0], "scaled, and an id scaled away floored at what it is told")
        made = kept.stat().st_mtime_ns
        KokoroBackend._plan_graph(path, KokoroBackend._options())
        eq(kept.stat().st_mtime_ns, made, "made once")
        os.utime(path, ns=(made + 10**9, made + 10**9))
        KokoroBackend._plan_graph(path, KokoroBackend._options())
        ok(kept.stat().st_mtime_ns > made, "and again when the graph is newer")
        k = KokoroBackend()
        k._paths[id(full)] = path
        eq([o.name for o in k._planner(full).get_outputs()], ["durations"], "a graph whose file is known plans by its cut")
        junk = Path(td) / "junk.onnx"
        junk.write_bytes(b"not a graph")
        eq(KokoroBackend._plan_graph(junk, KokoroBackend._options()), None, "CONTROL: a file that is no graph has none")
        other = _Session()
        ok(k._planner(other) is other, "CONTROL: a graph with no cut plans by itself")


@check
def test_the_cut_is_in_the_rest():
    """`_cut_after` cuts SEAM_TAIL after the last moment over SEAM_QUIET, in the longest rest between the
    sentence's last sound and the words after: past a stop's closure and release, and past a faint last sound
    (never before the rest starts). THE CONTROL: a rest too short to hold the seam's ends is no cut. `_plan_to`
    takes what the plan holds past the cut off its end, or gives the pad what the take holds past the plan."""
    import numpy as np
    from backends.kokoro import BEFORE_REST, HOP, SEAM_LEAD, SEAM_TAIL, SR, _cut_after, _cut_before, _plan_to

    frame_s = HOP / float(SR)

    def call(parts):
        """[(seconds, level)] as audio."""
        out = []
        for seconds, level in parts:
            t = np.arange(int(round(seconds * SR)), dtype=np.float64)
            out.append(level * np.sin(2.0 * np.pi * t / 96.0))
        return np.concatenate(out).astype(np.float32)

    # a vowel, a stop's closure and release, the rest, the words after: the plan gives the rest to the stop
    frames = np.array([4.0, 12.0, 22.0, 2.0, 1.0, 12.0, 4.0])  # pad, vowel, stop (with the rest), mark, space, word, pad
    audio = call([(0.1, 0.0), (0.3, 0.5), (0.06, 0.0), (0.03, 0.3), (0.4, 0.0), (0.3, 0.5), (0.1, 0.0)])
    cut = _cut_after(audio, frames, 2, 5, frame_s)
    ok(cut is not None and abs(cut / SR - (0.49 + SEAM_TAIL)) < 0.006,
       "cut SEAM_TAIL after the stop's release, not in its closure", "%s" % (None if cut is None else round(cut / SR, 3)))
    faint = call([(0.1, 0.0), (0.3, 0.5), (0.25, 0.008), (0.3, 0.0), (0.3, 0.5), (0.1, 0.0)])
    cut = _cut_after(faint, np.array([4.0, 12.0, 22.0, 2.0, 1.0, 12.0, 4.0]), 2, 5, frame_s)
    ok(cut is not None and abs(cut / SR - 0.65) < 0.006, "a faint last sound is whole: the cut is where the rest starts",
       "%s" % (None if cut is None else round(cut / SR, 3)))
    short = call([(0.1, 0.0), (0.3, 0.5), (SEAM_TAIL + SEAM_LEAD - 0.03, 0.0), (0.3, 0.5), (0.1, 0.0)])
    eq(_cut_after(short, np.array([4.0, 12.0, 6.0, 1.0, 12.0, 4.0]), 1, 4, frame_s), None,
       "CONTROL: a rest shorter than the seam's ends is no cut")
    eq(_cut_after(call([(1.2, 0.5)]), np.array([4.0, 12.0, 6.0, 1.0, 12.0, 4.0]), 1, 4, frame_s), None,
       "CONTROL: nor is a voice that never rests")
    # the words before, the rest after their stop, the sentence - its voice PLAN_LEAD ahead of its plan, as Kokoro's
    frames = np.array([4.0, 12.0, 16.0, 1.0, 12.0, 4.0])  # pad, word (its rest on it), mark, space, sentence, pad
    led = call([(0.1, 0.0), (0.3, 0.5), (0.375, 0.0), (0.3, 0.5), (0.1, 0.0)])
    cut = _cut_before(led, frames, 1, 4, frame_s)
    ok(cut is not None and abs(cut / SR - (0.775 - SEAM_LEAD)) < 0.006, "the words before cut SEAM_LEAD before the sentence",
       "%s" % (None if cut is None else round(cut / SR, 3)))
    breath = call([(0.1, 0.0), (0.3, 0.5), (0.15, 0.0), (0.06, 0.02), (0.165, 0.0), (0.3, 0.5), (0.1, 0.0)])
    cut = _cut_before(breath, frames, 1, 4, frame_s)
    ok(cut is not None and abs(cut / SR - (0.775 - SEAM_LEAD)) < 0.006, "...after a breath in the rest, not before it",
       "%s" % (None if cut is None else round(cut / SR, 3)))
    eq(_cut_before(call([(0.1, 0.0), (0.3, 0.5), (BEFORE_REST - 0.03, 0.0), (0.7, 0.5)]), frames, 1, 4, frame_s), None,
       "CONTROL: a rest shorter than BEFORE_REST is no cut")
    eq(_cut_before(call([(1.2, 0.5)]), frames, 1, 4, frame_s), None, "CONTROL: nor is a voice that never rests")
    # pad, a word, a comma's rest, the last word before, a stop too short to rest at, the sentence, pad
    inner = call([(0.1, 0.0), (0.3, 0.5), (0.2, 0.0), (0.3, 0.5), (0.05, 0.0), (0.3, 0.5), (0.1, 0.0)])
    eq(_cut_before(inner, np.array([4.0, 12.0, 8.0, 12.0, 2.0, 12.0, 4.0]), 3, 5, frame_s), None,
       "CONTROL: a rest among the words before is no cut: the last of them would be left before the sentence")
    got = _plan_to(np.array([4.0, 12.0, 22.0, 2.0]), 30.5)
    eq([float(f) for f in got], [4.0, 12.0, 14.5, 0.0, 0.0], "past the cut, the plan is taken off its end")
    got = _plan_to(np.array([4.0, 12.0, 6.0, 2.0]), 27.25)
    eq([float(f) for f in got], [4.0, 12.0, 6.0, 2.0, 3.25], "past the plan, the take is the pad's")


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
