"""inflection.py - how a sentence's words are inflected from what its text says: a question rises at its end, a word
leaned on is drawn out and accented. Pure: rules read a sentence's tokens and say what each word does; `curve` lays
what they say on a frame plan as a pitch multiplier any graph with an F0 input reads (Kokoro's sung graph,
kokoro_sung.py: `f0_keep` fed a curve multiplies the pitch it plans, so the decoder makes the inflection itself).

    marks = plan(group, settings)     # {token: Mark}, `group` a sentence's tokens, `settings` the request's `inflect`
    keep = curve(marks, owners, frames, sounds, stress, planned)   # [2 x frames] multipliers, 1 where no rule speaks
    marks = reached(marks, owners, frames, sounds, stress, planned)   # before `curve`: a sunken word raised
    f0, told, loud = voiced(marks, owners, frames, vowels, stress, planned, keep)   # the pitch, where a mark voices
    energy = lifted(energy_planned, loud, planned)   # ...its stressed vowel as loud as the call's voiced steps

A RULE IS A ROW of RULES (`label`, `blurb`, `fields` with each default, `fn`): `fn(group, fields) -> {token: Mark}`.
A new heuristic is a row and a function; nothing else changes. Marks from every rule on one word are combined: the
pitch shapes each read and added, the stretches multiplied, the most flattening kept.

A Mark is what one word does:
- `pitch`: keyframes [(at, semitones)] across the word's sounds: `at` 0 its first sound's start, 1 its last sound's
  end, or an ANCHOR on its stressed vowel - "stress<" its start, "stress" its middle, "stress>" its end (the vowel is
  where a pitch move is heard: on a stop or in the rest after, it is not). Between keyframes the value eases
  (smoothstep); before the first it holds to the word's start; after the last it holds to the next word's first sound
  (the rest after it, or the end of the take).
- `flatten`: how much of the model's own pitch movement on the word is taken out (0 none, 1 all), pulled to what it
  plans before the stressed vowel, so the shape is the word's contour rather than a bend of the model's (a sentence's
  last word falls as a statement's: a question's rise on top of it is heard flat). Needs the planned pitch.
- `reach`: its shape ends as high as the sentence's high words, where the word is planned lower (`reached`), its vowels
  kept loud from the stressed one on (`rising`): a sentence's last word sinks until it creaks, and a creak has no pitch to move.
- `voice`: where the model plans the word's vowels unvoiced from its stressed one on (a breathy voice whispers a
  sentence's last word), they are voiced at the pitch the shapes ask for, from the word's own pitch before its
  stressed vowel or the sentence's just before the word (`voiced`): a whispered vowel has no pitch to move.
- `slow`: every sound of the word held this much longer (its pace).
- `stretch`: its stressed vowel held this much longer, on top. With inflection on, the rules' stretches are all a word
  has: the backend's own emphasis stretch is not added.

A SCRIPT SAYS HOW ITS WORDS ARE SAID: a token's `acts` (`[name, degree]`)
are what the word does, each a row of ACTS (data/delivery/acts.json, the file DeliveryBank reads too) and its Mark built
from the row alone (`act_mark`): an act of kind "contour" replaces what the rules gave the word (`none` with nothing of its
own), and `rise` is the question rule's rise (its row's `rule`). Its `x` is how a stretch moves it: `pitch` (semitones, a
`level` held over the word), `range` (the swing of the pitch about the call's mean, the word's shapes scaled with it),
`tremor`, `rate` (its `pace`), `precision`, `push` and `breath` (the style lanes it is read in). `delivered` makes them.

A CURVE is a pitch drawn on a place a delivery names (delivery_curves.gd lays them): a token's `curves` are `{at, points, flatten,
hold, wide}`, `at` the whole "word" or its "first", "stress" or "last" syllable, from that vowel to the next one or the word's
end, `points` [(0..1 along it, semitones)] eased between. One on a word or a syllable is the accent there: the question rule gives
way to it, its vowel is voiced and its own melody flattened as it says. A `wide` one is this word's slice of a curve over a clause
or more, straight between its points, and lies under whatever the word does itself. Its `axis` is what it draws: "pitch" where it
says none, or one of the voice's qualities in that axis's own units (delivery_bank.gd AXES, `placed`), which the word's accent
stands beside: a tremor is laid on the pitch here, and every one on the finished sound (piper.py `_said_curve`). `push` and
`breath` are none of them: the decoder reads a word in a style of its own louder than those beside it.

A STRETCHED WORD ("sooo", stretched.gd) comes as its plain word with `held` ({sec, vowel}): that vowel held `sec` longer as it
is heard, its pitch and loudness told outright (`holding`), for a model given more frames alone lets the vowel die away. The
pitch is HELD_SHAPE - a quick lift, a long slow fall, a drop at its end - or the word's own contour where it has one, over a
slow drift: a held vowel with no fluctuation buzzes, one that jitters every period is rough, and one that drifts as 1/f is a
voice (Aoki and Ifukube 1999). A HUM ("hmm") is held so too, `to` its length in all, and said `as` a faint "uh" closed on an m
(`hummed`): held there the model hums through the nose, where an m alone it cuts short.

Outside a marked word the curve is 1 (the model's own pitch), and the whole is eased over SMOOTH steps so no rule
makes a step the decoder would click on. `settings` is True (every rule at its defaults), False/None (none), or
{rule: True, False or {field: value}}: a rule left out is on.
"""

from __future__ import annotations

import json
import math
from dataclasses import dataclass, field, replace
from pathlib import Path

# Curve steps (12.5 ms each, two a duration frame) the pitch curve is eased over: a Hann window of about 90 ms.
SMOOTH = 7
STEP = 0.0125
# Hz under which a planned pitch is unvoiced (singing.py's VOICED), and the share of a word's median pitch a step must
# reach to be read as voiced by flattening (a step on the edge of voicing reads a few tens of Hz).
VOICED = 40.0
VOICED_SHARE = 0.5
# The steps a word is planned voiced from its stressed vowel on where it has a voice of its own.
HAS_VOICE = 6
# The most flattening moves a step, in semitones either way.
FLATTEN_MOST = 6.0
# A voiced step's energy is raised to the call's median voiced energy less this (the curve's own log units).
ENERGY_UNDER = 0.5
# ...and a word raised to where its shape starts (`Mark.reach`), to that plus this: any fainter and the decoder creaks on it.
REACH_OVER = 1.5
# ...let down by REACH_FADE over its last REACH_LET steps.
REACH_LET = 4
REACH_FADE = 2.0
# The share of a call's voiced steps its high words are over: where a raised word's shape ends.
REACH_HIGH = 0.9
# A stretched word's held vowel (`holding`): its pitch [(0..1 along it, semitones over the word's own)], the drift laid over that
# (sd, semitones: 0.8% of a period, a speaker's own) and over its loudness (sd, the energy curve's log units), nothing in
# either quicker than DRIFT_FASTEST or slower than DRIFT_SLOWEST (Hz).
HELD_SHAPE = ((0.0, 0.0), (0.15, 2.5), (0.7, 0.0), (1.0, -3.0))
HELD_DRIFT = 0.14
HELD_SWELL = 0.15
DRIFT_SLOWEST = 0.6
DRIFT_FASTEST = 12.0
# The share of the held vowel, at its end, its loudness is let back down to the model's plan over.
HELD_RELEASE = 0.16
# The least a held vowel's energy is told (the curve's log units): under it the decoder breathes a long vowel instead of
# voicing it, as it plans a sentence's last word.
HELD_ENERGY = 14.0
# ...and one held on a single symbol, which it lets go mid-hold sooner than the two a diphthong is opened into.
HELD_PLAIN_ENERGY = 17.0
# One held as the model says it (`drawn_out`) is held on its end: the share of what is voiced that is drawn out, its last. It is
# told to last HELD_OWN_OVER over its own peak, and once HELD_FADE under it its pitch no longer rises but falls HELD_FALL
# semitones more to the end. A step under HELD_CREAK of its median pitch is creak, not a pitch. HELD_LET is the share of it, its
# last, let down.
HELD_TAIL = 0.4
HELD_OWN_OVER = 1.5
HELD_FADE = 1.0
HELD_FALL = 3.0
HELD_CREAK = 0.8
HELD_LET = 0.5
# A word drawn out (`Mark.fades`) keeps the loudness the model gives it while that is never more than FADED_UNDER under the call's
# typical voiced one: told louder, a short vowel splits in two ("him him"). One the model whispers or lets die is told at least
# FADED_ENERGY, falling FADED_BY.
FADED_UNDER = 2.0
FADED_ENERGY = 13.0
FADED_BY = 4.0
# One held on its way to the next word (`Mark.carries`) is told one level throughout, at least this: at the model's own the
# decoder sags mid-hold once it is held long, and over about 11 the word stands out of its sentence.
CARRIED_ENERGY = 10.0
ANCHORS = ("stress<", "stress", "stress>")
# A pitch curve that takes out less than this of the model's own melody lies over it, and its hold draws that melody out.
OWN_UNDER = 0.5
# What a curve may be on (`Curve.at`), and which of a word's vowels one on a syllable holds (`Mark.held_at`: from 0, or these).
LAST_VOWEL = -1
STRESSED_VOWEL = -2
# ...and which an act that holds a vowel does (a row's `on`).
HELD_ON = {"last": LAST_VOWEL, "stress": STRESSED_VOWEL}
CURVE_AT = {"word": STRESSED_VOWEL, "first": 0, "stress": STRESSED_VOWEL, "last": LAST_VOWEL}


@dataclass
class Curve:
    """What is drawn on one place of a word: its pitch, or one of its qualities (`axis`)."""
    at: str = "word"        # a key of CURVE_AT
    points: list = field(default_factory=list)  # [(0..1 along it, semitones)]
    flatten: float = 0.0    # how much of the model's own movement there is taken out
    wide: bool = False      # a slice of a longer curve
    axis: str = "pitch"     # what it draws; another axis's points are in that axis's units

    def value(self, x: float) -> float:
        """What it draws at `x` along its place: eased between its points, a slice straight."""
        if not self.wide:
            return shape_at(self.points, x)
        for (a, sa), (b, sb) in zip(self.points, self.points[1:]):
            if x <= b:
                return sa + (sb - sa) * min(max((x - a) / (b - a), 0.0), 1.0) if b > a else sb
        return self.points[-1][1]

    def accents(self) -> bool:
        """Whether it is the pitch of its place, which the question rule and a held vowel's own shape give way to."""
        return self.axis == "pitch" and not self.wide

    def voices(self) -> bool:
        """Whether its place must be voiced to be heard."""
        return self.axis == "fry" or (self.axis in ("pitch", "tremor") and not self.wide and self.at != "first")


@dataclass
class Mark:
    pitch: list = field(default_factory=list)  # [(at, semitones)], at in 0..1 or an anchor
    slow: float = 1.0
    stretch: float = 1.0
    flatten: float = 0.0
    more: list = field(default_factory=list)  # other rules' shapes on the same word, each read alone and added
    voice: bool = False
    level: float = 0.0      # semitones the whole word is moved, held to the next word's first sound (a delivery's pitch)
    range: float = 1.0      # the swing of the model's pitch about the call's mean, and of the word's shapes
    tremor: float = 0.0     # 0..1: TREMOR_SEMIS of shaking at about TREMOR_HZ
    pace: float = 1.0       # every sound's frames times this (a delivery's rate is 1 / it): shorter as well as longer
    clip: bool = False      # its last sound cut short, no trail
    cut: bool = False       # it stops at its first vowel's end
    push: float = 0.0       # the style lanes it is read in (blend.py: push 1 = PUSH_SIGMAS, breath 1 = BREATH_SIGMAS)
    breath: float = 0.0
    precision: float = 0.0  # consonants' frames times 1 + PRECISION of it
    held: float = 0.0       # seconds, as heard, the vowel `held_at` (from 0, or CURVE_AT's) is held longer (`holding`)
    held_at: int = 0
    held_own: bool = False  # ...the model's own pitch and loudness drawn out over it (`drawn_out`), none told in their place
    curves: list = field(default_factory=list)  # [Curve], each on its own place of the word
    held_to: float = 0.0    # ...or as long as makes the word this many seconds in all, where that is more
    fades: bool = False     # ...as loud as the model has it, or fading where that dies
    settles: list = field(default_factory=list)  # ...and its pitch, [(0..1 along it, semitones)], in HELD_SHAPE's place
    carries: bool = False   # ...level to its end, going on into the next word
    reach: tuple = ()       # (the least semitones over the call's typical pitch its shape starts at, the most the word is raised)

    def add(self, other: "Mark") -> "Mark":
        return Mark(self.pitch, self.slow * other.slow, self.stretch * other.stretch,
                    max(self.flatten, other.flatten), self.more + ([other.pitch] if other.pitch else []) + other.more,
                    self.voice or other.voice, self.level + other.level, self.range * other.range,
                    max(self.tremor, other.tremor), self.pace * other.pace,
                    self.clip or other.clip, self.cut or other.cut, self.push + other.push, self.breath + other.breath,
                    self.precision + other.precision, max(self.held, other.held),
                    self.held_at if self.held >= other.held else other.held_at,
                    self.held_own if self.held >= other.held else other.held_own, self.curves + other.curves,
                    max(self.held_to, other.held_to), self.fades or other.fades,
                    self.settles or other.settles, self.carries or other.carries, self.reach or other.reach)

    def pitched(self) -> bool:
        """Whether the word asks anything of the pitch curve (a lane does too: its own pull on the pitch is taken out)."""
        return (bool(self.shapes()) or self.flatten > 0.0 or self.level != 0.0 or self.range != 1.0 or self.tremor > 0.0
                or self.push != 0.0 or self.breath != 0.0 or self.voice or self.held > 0.0 or self.held_to > 0.0
                or bool(self.curves))

    def reads_plan(self) -> bool:
        """Whether what it asks is read off the model's own planned pitch."""
        return (self.flatten > 0.0 or self.voice or self.range != 1.0 or self.held > 0.0 or self.held_to > 0.0
                or any(c.flatten > 0.0 for c in self.curves) or bool(self.reach))

    def shapes(self) -> list:
        return [sh for sh in [self.pitch, *self.more] if sh]


def _last_word(group: list) -> int:
    """The last token of `group` with words in it, -1 if none."""
    for ti in range(len(group) - 1, -1, -1):
        if str(group[ti].get("text", "")).strip():
            return ti
    return -1


def _end_mark(group: list) -> str:
    for t in reversed(group):
        p = str(t.get("punct", ""))
        if p:
            return p
    return ""


def _rise(f: dict) -> Mark:
    """A question's rise on a word, by the question rule's fields `f`: ending as high as the sentence's own high words, the word
    raised to it (`reached`: at least to `base` over the call's typical pitch, by `most` semitones at the most)."""
    rise = float(f["rise"])
    return Mark(pitch=[(0.0, 0.0), ("stress<", -float(f["dip"])), ("stress>", rise * float(f["on_vowel"])), (1.0, rise)],
                slow=float(f["slow"]), stretch=float(f["stretch"]), flatten=float(f["flatten"]),
                voice=float(f["voice"]) > 0.0, reach=(float(f["base"]), float(f["most"])))


def question(group: list, f: dict) -> dict:
    """A sentence that ends on "?" rises on its last word (a low rise): its own fall flattened, a small dip at the start
    of its stressed vowel, `on_vowel` of `rise` semitones by that vowel's end and the rest by the word's, held into
    the rest. The word keeps its length: the trail already holds a sentence's last word (`slow`, `stretch` 1), and
    its vowels are voiced where the model would whisper them (`voice`). One asked with a wh-word rises as any other: a script has
    one fall with the act `fall`."""
    if "?" not in _end_mark(group):
        return {}
    ti = _last_word(group)
    if ti < 0:
        return {}
    return {ti: _rise(f)}


def emphasis(group: list, f: dict) -> dict:
    """A word leaned on (`emph`: `*italic*` 1, `**bold**` 2, both 3) is accented: its pitch up to `accent` semitones
    at its stressed vowel and back under where it was by its end, every sound `slow` times longer and the stressed
    vowel `stretch` on top (all the lengthening it has: with inflection on, the backend's own `EMPHASIS` stretch is
    not added). Bold is `bold` times all of it. A sentence's last word keeps `final` of the lengthening: the trail
    already holds it."""
    out = {}
    last = _last_word(group)
    for ti, t in enumerate(group):
        level = int(t.get("emph", 0) or 0)
        if level <= 0:
            continue
        k = 1.0 if level == 1 else float(f["bold"])
        held = k * (float(f["final"]) if ti == last else 1.0)
        out[ti] = Mark(pitch=[("stress<", 0.0), ("stress", float(f["accent"]) * k), (1.0, -float(f["fall"]) * k)],
                       slow=1.0 + (float(f["slow"]) - 1.0) * held, stretch=1.0 + (float(f["stretch"]) - 1.0) * held)
    return out


RULES: dict = {
    "question": {
        "label": "Question",
        "blurb": "A sentence ending in a question mark rises on its last word.",
        # a low rise, gentle: past four semitones, or the whole of it on the stressed vowel, a question sounds astonished
        "fields": {"rise": 2.0, "dip": 0.5, "on_vowel": 0.6, "flatten": 1.0, "slow": 1.0, "stretch": 1.0, "voice": 1.0,
                   "base": 1.0, "most": 10.0},
        "fn": question,
    },
    "emphasis": {
        "label": "Emphasis",
        "blurb": "An italic or bold word is accented at its stressed vowel and drawn out.",
        "fields": {"accent": 3.0, "fall": 1.0, "slow": 1.12, "stretch": 1.5, "bold": 1.5, "final": 0.3},
        "fn": emphasis,
    },
}


# A delivery's tremor at 1: semitones either way, its rate (Hz) and how far the rate wanders either way.
TREMOR_SEMIS = 0.8
TREMOR_HZ = 5.8
TREMOR_WANDER = 1.2
# What precision 1 does to a consonant's frames.
PRECISION = 0.3


def _acts_file() -> Path:
    """data/delivery/acts.json: the repository's, or a build's copy beside its hosts (scripts/package_hosts.py)."""
    here = Path(__file__).resolve().parent
    for root in (here.parent.parent, here.parent):
        path = root / "data" / "delivery" / "acts.json"
        if path.exists():
            return path
    raise FileNotFoundError("inflection: no data/delivery/acts.json beside the hosts")


# Every act a script may put on a word, by name (DeliveryBank.ACTS). What a row asks of the host, each optional: `contour` [[at,
# semitones]] at degree 1, times the degree (its square root where `grows` is "sqrt"); `rule` "question" for the question rule's
# rise in its place; `flatten`; `voice`; `slow`, `stretch` and `precision` the share each degree adds; `drawn` the seconds a
# degree its last vowel is held longer (`holding`; its stressed one where `on` is "stress"), a contour with no anchor then the
# pitch of what is held (`Mark.settles`); `carries` (`Mark.carries`); `clip`; `cut`. A row of kind "contour" replaces the rules'
# marks on its word.
ACTS: dict = json.loads(_acts_file().read_text())["acts"]
# What a row may ask of the host.
MARKED = ("contour", "rule", "flatten", "voice", "slow", "stretch", "drawn", "precision", "clip", "cut")
# The seconds `drawn` holds at degree 1 (DeliveryBank.DRAWN_SECONDS).
DRAWN_SECONDS = float(ACTS["drawn"]["drawn"])


def acts_of(t: dict) -> dict:
    """{act: degree} a token's `acts` say, the last of each kept."""
    out: dict = {}
    for a in t.get("acts") or []:
        try:
            out[str(a[0])] = float(a[1])
        except (TypeError, ValueError, IndexError):
            continue
    return out


def contours_of(t: dict) -> dict:
    """{act: [(at, semitones)]} the pitch a token's acts draw their own way (an act's third element: a delivery tuned in its
    Lab, delivery_bank.gd `from_spec`), at degree 1; `at` 0..1 or an anchor."""
    out: dict = {}
    for a in t.get("acts") or []:
        if not isinstance(a, (list, tuple)) or len(a) < 3 or not isinstance(a[2], list):
            continue
        keys = []
        for p in a[2]:
            try:
                at = p[0] if p[0] in ANCHORS else min(max(float(p[0]), 0.0), 1.0)
                keys.append((at, float(p[1])))
            except (TypeError, ValueError, IndexError):
                continue
        if keys:
            out[str(a[0])] = keys
    return out


def curves_of(t: dict) -> tuple:
    """A token's `curves` as ([Curve], {held_at: (seconds its vowel is held longer, whether as the model says it)}): one held by a
    quality, or by a pitch that takes out less than OWN_UNDER of the model's own, keeps the model's melody and loudness there."""
    out: list = []
    holds: dict = {}
    for c in t.get("curves") or []:
        at = c.get("at", "word")
        if at not in CURVE_AT:
            continue
        points = sorted((min(max(float(x), 0.0), 1.0), float(st)) for x, st in c.get("points") or [])
        if points:
            out.append(Curve(at, points, float(c.get("flatten", 0.0)), bool(c.get("wide", False)), str(c.get("axis", "pitch"))))
        if float(c.get("hold", 0.0)) > 0.0:
            own = c.get("axis", "pitch") != "pitch" or float(c.get("flatten", 0.0)) < OWN_UNDER
            # a word that keeps its own melody trails off: it is held on its last vowel
            vowel = LAST_VOWEL if own and at == "word" else CURVE_AT[at]
            holds[vowel] = max(holds.get(vowel, (0.0, own)), (float(c["hold"]), own))
    return out, holds


def _scaled(keys: list, k: float) -> list:
    return [(at, st * k) for at, st in keys]


def act_mark(name: str, d: float, q_fields: dict, own: list | None = None):
    """The Mark act `name` (a row of ACTS) makes at degree `d`, drawing `own` (`contours_of`) in place of its row's pitch,
    grown as the row's is; None for an act that asks nothing of the host (`none`, `hit`) or one no row names. A row whose
    `rule` is "question" is the question rule's rise by `q_fields`, its `rise` times the degree."""
    row = ACTS.get(name)
    if row is None or not any(f in row for f in MARKED):
        return None
    k = max(d, 0.0) ** 0.5 if row.get("grows") == "sqrt" else d
    if "rule" in row:
        if row["rule"] != "question":
            raise ValueError("inflection: act '%s' names the rule '%s', which draws no act" % (name, row["rule"]))
        m = _rise({**q_fields, "rise": float(q_fields["rise"]) * d})
    else:
        keys = [(at if isinstance(at, str) else float(at), float(st)) for at, st in row.get("contour", [])]
        m = Mark(pitch=_scaled(keys, k), flatten=float(row.get("flatten", 0.0)), voice=bool(row.get("voice", False)),
                 slow=1.0 + float(row["slow"]) * d if "slow" in row else 1.0,
                 stretch=1.0 + float(row["stretch"]) * d if "stretch" in row else 1.0,
                 precision=float(row["precision"]) * d if "precision" in row else 0.0,
                 clip=bool(row.get("clip", False)), cut=bool(row.get("cut", False)))
    if own is not None and m.pitch:
        m.pitch = _scaled(own, k)
    if "drawn" in row:
        m.held, m.held_at, m.fades = float(row["drawn"]) * d, HELD_ON[row.get("on", "last")], True
        m.carries = bool(row.get("carries", False))
        if not any(isinstance(at, str) for at, _st in m.pitch):
            m.settles, m.pitch, m.flatten = m.pitch, [], 0.0
    return m


def delivered(group: list, q_fields: dict) -> tuple:
    """What a script says of each word of `group` ({token: Mark} its acts and `x` make), and the words whose rule marks its
    acts take away (an act of kind "contour": `none`, or a contour that replaces what the rules gave): (marks, replaced)."""
    out: dict = {}
    replaced: set = set()
    for ti, t in enumerate(group):
        acts = acts_of(t)
        own = contours_of(t)
        x = t.get("x") or {}
        m = Mark()
        for name, d in acts.items():
            if ACTS.get(name, {}).get("kind") == "contour":
                replaced.add(ti)
            c = act_mark(name, d, q_fields, own.get(name))
            if c is not None:
                m = m.add(c)
        if x:
            m = m.add(Mark(level=float(x.get("pitch", 0.0) or 0.0), range=float(x.get("range", 1.0) or 1.0),
                           tremor=float(x.get("tremor", 0.0) or 0.0),
                           pace=1.0 / max(float(x.get("rate", 1.0) or 1.0), 0.25),
                           push=float(x.get("push", 0.0) or 0.0), breath=float(x.get("breath", 0.0) or 0.0),
                           precision=float(x.get("precision", 0.0) or 0.0), voice=float(x.get("fry", 0.0) or 0.0) > 0.0))
        curves, curve_holds = curves_of(t)
        if curves or curve_holds:
            m = m.add(Mark(curves=curves, voice=any(c.voices() for c in curves)))
            for at, (secs, own) in curve_holds.items():
                m = m.add(Mark(held=secs, held_at=at, held_own=own))
        if m != Mark():
            out[ti] = m
    return out, replaced


def hummed(group: list) -> list:
    """`group` with each hum said as its `held` gives it (`as`, ARPAbet) in place of its own phones: for a model that holds it."""
    return [{**t, "arpa": t["held"]["as"], "fallback": t["held"]["as"]}
            if isinstance(t.get("held"), dict) and t["held"].get("as") else t for t in group]


def yielded(group: list, settings) -> list:
    """`group` with the fry a delivery's curves lay on a word the question rule raises taken off, its hold with it: fry is the
    bottom of a voice and a question its top, and a word told both is heard as breath. What is fried outright (`x`) stays so."""
    rule = settings.get("question", True) if isinstance(settings, dict) else bool(settings)
    if rule is False:
        return group
    fields = {**RULES["question"]["fields"], **(rule if isinstance(rule, dict) else {})}
    out = list(group)
    for ti in question(group, fields):
        curves = group[ti].get("curves") or []
        rest = [c for c in curves if c.get("axis", "pitch") != "fry"]
        if len(rest) < len(curves) and ti not in delivered(group, fields)[1]:
            out[ti] = {**group[ti], "curves": rest}
    return out


def plan(group: list, settings) -> dict:
    """{token index: Mark} for one sentence: every rule `settings` leaves on combined (none when it is falsy), then what
    the script says word by word (`delivered`): a word whose acts say `none` or give it a contour loses the rules' marks,
    and what its acts and `x` make is added."""
    told = settings if isinstance(settings, dict) else {}
    q = told.get("question")
    q_fields = {**RULES["question"]["fields"], **(q if isinstance(q, dict) else {})}
    out: dict = {}
    if settings:
        for key, row in RULES.items():
            own = told.get(key, True)
            if own is False:
                continue
            fields = {**row["fields"], **(own if isinstance(own, dict) else {})}
            for ti, m in row["fn"](group, fields).items():
                if key == "question" and any(c.accents() and c.at != "first" for c in curves_of(group[ti])[0]):
                    continue
                if key == "emphasis" and any(ACTS.get(a, {}).get("kind") == "timing" and "drawn" in ACTS[a]
                                             for a in acts_of(group[ti])):
                    m.pitch = []  # (leaned on and drawn out: the lift is the hold's own)
                out[ti] = out[ti].add(m) if ti in out else m
    said, replaced = delivered(group, q_fields)
    for ti in replaced:
        out.pop(ti, None)
    for ti, m in said.items():
        out[ti] = out[ti].add(m) if ti in out else m
    for ti, t in enumerate(group):
        h = t.get("held")
        if isinstance(h, dict):
            m = Mark(held=float(h.get("sec", 0.0)), held_at=int(h.get("vowel", 0)), held_to=float(h.get("to", 0.0)))
            if m.held <= 0.0 and m.held_to <= 0.0:
                continue
            out[ti] = out[ti].add(m) if ti in out else m
    return out


def _ease(x: float) -> float:
    x = min(max(x, 0.0), 1.0)
    return x * x * (3.0 - 2.0 * x)


def shape_at(keys: list, u: float) -> float:
    """A word's keyframes (`at` resolved to 0..1) read at `u`: eased between, held past the ends."""
    if not keys:
        return 0.0
    if u <= keys[0][0]:
        return keys[0][1]
    for (a, sa), (b, sb) in zip(keys, keys[1:]):
        if u <= b:
            return sa + (sb - sa) * (_ease((u - a) / (b - a)) if b > a else 1.0)
    return keys[-1][1]


def places(m: Mark, word: tuple, reach: float, syllables: list, stressed, starts) -> list:
    """Where each of a word's curves lies, in frames: [(the Curve, its start, its end, how far its last value holds)]. `word` is
    the word's (start, end), `reach` the next word's start, `syllables` the (first id, last id) of each of its vowels,
    `stressed` the stressed one's."""
    out = []
    for c in m.curves:
        if c.at == "word" or not syllables:
            out.append((c, word[0], word[1], reach))
            continue
        k = 0 if c.at == "first" else len(syllables) - 1
        if c.at == "stress" and stressed is not None:
            k = min(range(len(syllables)), key=lambda i: abs(syllables[i][1] - stressed[1]))
        last = k == len(syllables) - 1
        end = word[1] if last else starts[syllables[k + 1][0]]
        out.append((c, starts[syllables[k][0]], end, reach if last else end))
    return out


def curve(marks: dict, owners: list, frames: list, sounds: list, stress: dict | None = None, planned=None,
          lead: int = 0, own: bool = True, syllables: dict | None = None):
    """The pitch multiplier for one call, two steps a frame: `owners` the token each id is of (-1 a pad or what is not the
    sentence's), `frames` each id's planned frames, `sounds` whether each id is heard, `stress` {token: (first id, last id) of its
    stressed vowel}, `planned` the model's pitch a step (Hz; None: nothing is flattened), `lead` the steps a sound is heard before
    its plan says (Kokoro voices a sound about 50 ms early, while the pitch it is fed is heard where it is fed): the shapes are
    laid that much earlier, the flattening where the plan has it. `syllables` {token: [(first id, last id) of each of its
    vowels]}, what a word's curves are laid on (`places`). `own` False: the shapes alone, the model's pitch neither flattened nor
    ranged (what a pitch told outright is moved by, `voiced`). 1 everywhere no mark moves the pitch; None where nothing is marked
    to."""
    import numpy as np

    if not own:
        planned = None

    if not any(m.shapes() or m.curves or m.level != 0.0 or m.tremor > 0.0 or m.voice
               or ((m.flatten > 0.0 or m.range != 1.0) and planned is not None) for m in marks.values()):
        return None
    starts = np.concatenate(([0.0], np.cumsum(np.asarray(frames, dtype=np.float64))))
    steps = int(round(starts[-1])) * 2
    semis = np.zeros(steps)
    shaped = np.zeros(steps)  # the shapes, laid `lead` steps early after
    ranged = np.ones(steps)   # each step's range, where a word's reaches
    shakes = np.zeros(steps)  # each step's tremor
    f0 = None
    if planned is not None:
        f0 = np.asarray(planned, dtype=np.float64).ravel()
        f0 = f0[:steps] if f0.size >= steps else np.pad(f0, (0, steps - f0.size))
    heard = [k for k, s in enumerate(sounds) if s]
    for ti, m in marks.items():
        mine = [k for k in heard if owners[k] == ti]
        if not mine:
            continue
        a, b = starts[mine[0]], starts[mine[-1] + 1]
        nxt = next((k for k in heard if k > mine[-1] and owners[k] != ti), None)
        reach = starts[nxt] if nxt is not None else starts[-1]
        if b <= a:
            continue
        at_of = {"stress<": 0.5, "stress": 0.5, "stress>": 0.5}
        if stress and ti in stress:
            v0, v1 = stress[ti]
            at_of = {"stress<": (starts[v0] - a) / (b - a), "stress": ((starts[v0] + starts[v1 + 1]) / 2.0 - a) / (b - a),
                     "stress>": (starts[v1 + 1] - a) / (b - a)}
        lo, hi = int(math.floor(a * 2)), min(steps, int(math.ceil(reach * 2)))
        u = ((np.arange(lo, hi) + 0.5) / 2.0 - a) / (b - a)
        for sh in m.shapes():
            keys = sorted((min(max(at_of[at] if at in at_of else float(at), 0.0), 1.0), float(v)) for at, v in sh)
            shaped[lo:hi] += np.asarray([shape_at(keys, x) for x in u]) * m.range
        for c, c0, c1, c2 in places(m, (a, b), reach, (syllables or {}).get(ti, []), (stress or {}).get(ti), starts):
            i0, i1, i2 = int(math.floor(c0 * 2)), int(math.ceil(c1 * 2)), min(steps, int(math.ceil(c2 * 2)))
            i1 = max(i0 + 1, min(i1, i2))
            along = ((np.arange(i0, i2) + 0.5) / 2.0 - c0) / max(c1 - c0, 1e-6)
            if c.axis == "tremor":
                shakes[i0:i2] = np.maximum(shakes[i0:i2], [c.value(x) for x in along])
            if c.axis != "pitch":
                continue
            semi = np.asarray([c.value(x) for x in along])
            shaped[i0:i2] += semi * m.range
            if c.flatten > 0.0 and f0 is not None:
                flat = _flattened(f0[i0:i1], along[:i1 - i0], at_of["stress<"] if c.at == "word" else 0.0, c.flatten)
                semis[i0:i1] += flat
                semis[i1:i2] += flat[-1]
        if m.level != 0.0:
            shaped[lo:hi] += m.level
        if m.range != 1.0:
            ranged[lo:hi] = m.range
        if m.tremor > 0.0:
            shakes[lo:hi] = np.maximum(shakes[lo:hi], m.tremor)
        if m.flatten > 0.0 and f0 is not None:
            # read on the word's own sounds alone (what follows in the call may be another sentence's), held after
            end = max(lo + 1, min(hi, int(math.ceil(b * 2))))
            flat = _flattened(f0[lo:end], u[:end - lo], at_of["stress<"], float(m.flatten))
            semis[lo:end] += flat
            semis[end:hi] += flat[-1]
    if lead > 0:
        shaped = np.concatenate((shaped[lead:], np.full(min(lead, steps), shaped[-1] if steps else 0.0)))[:steps]
    semis += shaped
    if f0 is not None and np.any(ranged != 1.0):
        semis += _ranged(f0, ranged)
    if SMOOTH > 1:
        w = np.hanning(SMOOTH + 2)[1:-1]
        w /= w.sum()
        pad = SMOOTH // 2
        semis = np.convolve(np.pad(semis, pad, mode="edge"), w, mode="valid")[:steps]
    if np.any(shakes > 0.0):
        semis += _tremor(shakes, lead)
    return (2.0 ** (semis / 12.0)).astype(np.float32)


def _ranged(f0, ranged):
    """Semitones a step that scale the model's voiced pitch about the call's mean (its log-mean) by each step's range,
    unvoiced steps carried over from the voiced ones beside them, held within FLATTEN_MOST either way."""
    import numpy as np

    over = f0[f0 > VOICED]
    if over.size < 2:
        return np.zeros(f0.size)
    voiced = np.nonzero(f0 > max(VOICED, VOICED_SHARE * float(np.median(over))))[0]
    if voiced.size < 2:
        return np.zeros(f0.size)
    ref = float(np.exp(np.mean(np.log(f0[voiced]))))
    st = np.clip((ranged[voiced] - 1.0) * 12.0 * np.log2(f0[voiced] / ref), -FLATTEN_MOST, FLATTEN_MOST)
    return np.interp(np.arange(f0.size), voiced, st)


def _tremor(shakes, lead: int):
    """Semitones a step of a shaking voice: TREMOR_SEMIS at a tremor of 1, at TREMOR_HZ wandering TREMOR_WANDER either way
    (never a steady vibrato), its depth eased in and out, laid `lead` steps early as the shapes are."""
    import numpy as np

    n = shakes.size
    dt = 0.0125
    t = np.arange(n) * dt
    hz = TREMOR_HZ + TREMOR_WANDER * np.sin(2.0 * np.pi * 0.37 * t) * np.sin(2.0 * np.pi * 0.11 * t + 1.3)
    phase = np.cumsum(2.0 * np.pi * hz * dt)
    depth = shakes.astype(np.float64)
    k = 9
    w = np.hanning(k + 2)[1:-1]
    w /= w.sum()
    depth = np.convolve(np.pad(depth, k // 2, mode="edge"), w, mode="valid")[:n]
    if lead > 0:
        depth = np.concatenate((depth[lead:], np.full(min(lead, n), depth[-1] if n else 0.0)))[:n]
    return TREMOR_SEMIS * depth * np.sin(phase)


def _flattened(f0, u, onset: float, amount: float):
    """Semitones a step that pull a word's voiced pitch `amount` of the way to what it is planned before its stressed
    vowel (`onset`, in the word's 0..1; its first voiced steps where none are before it), unvoiced steps carried over
    from the voiced ones beside them. Zeros where it has under two voiced steps."""
    import numpy as np

    over = f0[f0 > VOICED]
    if over.size < 2:
        return np.zeros(f0.size)
    voiced = np.nonzero(f0 > max(VOICED, VOICED_SHARE * float(np.median(over))))[0]
    if voiced.size < 2:
        return np.zeros(f0.size)
    before = voiced[u[voiced] < onset]
    ref = float(np.median(f0[before])) if before.size >= 2 else float(np.median(f0[voiced[:3]]))
    st = np.clip(amount * 12.0 * np.log2(ref / f0[voiced]), -FLATTEN_MOST, FLATTEN_MOST)
    return np.interp(np.arange(f0.size), voiced, st)


def reached(marks: dict, owners: list, frames: list, sounds: list, stress: dict | None, planned) -> dict:
    """`marks` with each that says so (`Mark.reach`) raised to end as high as the words before it go (REACH_HIGH of their steps
    are under it), so a lively voice asks high and a level one a little over its own level. A sentence's last word is planned
    semitones under the rest, where a small rise is heard as none and the decoder creaks an octave down. The word's own pitch is
    what it is planned before its stressed vowel, its first voiced steps, or the last voiced before it."""
    import numpy as np

    if planned is None or not any(m.reach for m in marks.values()):
        return marks
    f0 = np.asarray(planned, dtype=np.float64).ravel()
    over = f0[f0 > VOICED]
    if over.size < 8:
        return marks
    typical = float(np.median(over))
    starts = np.concatenate(([0.0], np.cumsum(np.asarray(frames, dtype=np.float64)))) * 2.0
    out = dict(marks)
    for ti, m in marks.items():
        mine = [k for k in range(len(owners)) if owners[k] == ti and sounds[k]]
        if not m.reach or not m.pitch or not mine or m.held > 0.0 or m.held_to > 0.0:
            continue  # (a held vowel starts from the call's typical pitch already, `holding`)
        a, b = int(starts[mine[0]]), int(math.ceil(starts[mine[-1] + 1]))
        cut = int(starts[stress[ti][0]]) if stress and ti in stress else a
        floor = max(VOICED, VOICED_SHARE * typical)
        base = [x for x in f0[a:cut] if x > floor]
        if len(base) < 2:
            base = [x for x in f0[cut:b] if x > floor][:3]
        if len(base) < 2:
            base = [x for x in f0[:a] if x > floor][-6:]
        if len(base) < 2:
            continue
        least, most = m.reach
        said = [x for x in f0[:a] if x > floor]
        if len(said) >= 16:
            least = max(least, 12.0 * math.log2(float(np.quantile(said, REACH_HIGH)) / typical) - m.pitch[-1][1])
        up = min(max(least - 12.0 * math.log2(float(np.median(base)) / typical), 0.0), most)
        out[ti] = replace(m, pitch=[(at, st + up) for at, st in m.pitch])
    return out


def voiced(marks: dict, owners: list, frames: list, vowels, stress: dict | None, planned, keep, lead: int = 0,
           shaped=None, sounds: list | None = None):
    """The pitch a step (Hz) to feed in place of `planned` times `keep`, where a mark that `voice`s finds its word's
    vowels from its stressed one on planned unvoiced: those steps (laid `lead` early, as the shapes are) at the base
    pitch times `shaped` (`curve(..., own=False)`; `keep` where None) - never the flattening, which lifts the model's
    falling pitch and would lift the base a second time - the base the word's voiced pitch before its stressed vowel or
    the last voiced before the word;
    the joins eased (singing.seam_pitch). `vowels` the ids that are vowels. (the pitch, the steps voiced, the steps of
    the stressed vowel among them - what `lifted` makes loud: a vowel after it keeps its planned energy, so a word's
    tail that dies away still does), or None where nothing is voiced. What a word closes on is left closed: a held word's
    (`drawn_out`), a last vowel's after its planned voice, and all of a word's that has a voice and moves no pitch - silence told
    loud is a hiss."""
    import numpy as np

    import singing

    if planned is None or keep is None or not any(m.voice for m in marks.values()):
        return None
    f0 = np.asarray(planned, dtype=np.float64).ravel()
    steps = len(keep)
    f0 = f0[:steps] if f0.size >= steps else np.pad(f0, (0, steps - f0.size))
    keep = np.asarray(keep, dtype=np.float64)
    fill = keep if shaped is None else np.asarray(shaped, dtype=np.float64)
    starts = np.concatenate(([0.0], np.cumsum(np.asarray(frames, dtype=np.float64))))
    out = f0 * keep
    told = np.zeros(steps, dtype=bool)
    loud = np.zeros(steps, dtype=bool)
    for ti, m in marks.items():
        if not m.voice or (m.held > 0.0 and m.held_own):
            continue
        mine = [k for k in range(len(owners)) if owners[k] == ti and (sounds is None or sounds[k])]
        if not mine:
            continue
        first = stress[ti][0] if stress and ti in stress else mine[0]
        last = stress[ti][1] if stress and ti in stress else first
        if any(c.voices() and c.at in ("word", "last") for c in m.curves):
            last = mine[-1]
        at = [k for k in mine if k >= first and k in vowels]
        rime = f0[int(math.floor(starts[first] * 2)):int(math.ceil(starts[mine[-1] + 1] * 2))]
        if not m.pitch and not any(c.accents() for c in m.curves) and int((rime > VOICED).sum()) >= HAS_VOICE:
            continue
        lo_word = int(math.floor(starts[mine[0]] * 2))
        cut = int(math.floor(starts[first] * 2))
        before = f0[lo_word:cut]
        before = before[before > VOICED]
        if before.size < 2:
            earlier = f0[:lo_word]
            before = earlier[earlier > VOICED][-6:]
        if before.size < 2:
            continue
        base = float(np.median(before))
        for k in at:
            lo, hi = int(math.floor(starts[k] * 2)), min(steps, int(math.ceil(starts[k + 1] * 2)))
            on = np.nonzero(f0[lo:hi] > VOICED)[0]
            if k == mine[-1] and on.size:
                hi = lo + int(on[-1]) + 1
            for j in range(lo, hi):
                j_heard = max(0, j - lead)
                if f0[j] < VOICED:
                    told[j_heard] = True
                    loud[j_heard] = k <= last
                    out[j_heard] = base * fill[j_heard]
    if not told.any():
        return None
    return singing.seam_pitch(out, told, f0).astype(np.float32), told, loud


def drift(n: int, seed: int):
    """`n` curve steps of 1/f fluctuation, sd 1, the same for the same `seed`."""
    import numpy as np

    size = max(4096, 2 * n)
    hz = np.fft.rfftfreq(size, STEP)
    amp = np.where((hz >= DRIFT_SLOWEST) & (hz <= DRIFT_FASTEST), 1.0 / np.sqrt(np.maximum(hz, DRIFT_SLOWEST)), 0.0)
    turn = np.exp(2j * np.pi * np.random.default_rng(seed).random(hz.size))
    x = np.fft.irfft(amp * turn, size)[:n]
    return (x - x.mean()) / (x.std() + 1e-9)


def drawn_over(m: Mark, word: tuple, syllables: list, stressed, starts, a: float, b: float) -> bool:
    """Whether a word draws the pitch of its stretch from `a` to `b` (frames) itself: an act's contour, or a curve on a place
    that reaches into it."""
    return bool(m.shapes()) or any(c.accents() and c0 < b - 0.5 and c1 > a + 0.5
                                   for c, c0, c1, _ in places(m, word, word[1], syllables, stressed, starts))


def drawn_out(f0, energy, short, long, runs: list, lead: int = 0):
    """The pitch (Hz) and energy a call was planned with over the frames `short` of its ids, two steps a frame, laid over the
    frames `long` of the same ids, where `runs` [(the first id of a held vowel, its last, the last voiced after it in the word)]
    are longer. A run starts at its vowel's stress mark, which Kokoro plans most of the vowel on: what is drawn out is the end of
    the part of it planned voiced (HELD_TAIL), the start and the closing after keeping their length. A run's pitch passes over a
    plunge to creak, and once the vowel fades it does not rise again: the model plans a dying vowel's pitch back up, too faint to
    be heard until it is held. It is let down by `lead` steps before the run's end, where what comes after it is already heard:
    silence told loud is a hiss."""
    import numpy as np

    import singing

    f, n = (np.asarray(v, dtype=np.float64).ravel() for v in (f0, energy))
    size = min(f.size, n.size)
    f, n = f[:size], n[:size]
    ends = [np.concatenate(([0.0], np.cumsum(np.asarray(x, dtype=np.float64)))) * 2.0 for x in (short, long)]
    anchors = {k: (ends[0][k], ends[1][k]) for k in range(len(ends[0]))}
    spans = []
    for first, last, after in runs:
        a, b = int(ends[0][first]), int(ends[0][last + 1])
        on = np.nonzero(f[a:b] > VOICED)[0]
        if on.size == 0:
            continue
        stop = a + int(on[-1]) + 1
        for k in range(first + 1, last + 1):
            anchors.pop(k, None)
        to = ends[1][last + 1] - (b - stop)
        if stop < b:
            anchors[last + 0.5] = (float(stop), to)
        # what is said before its end keeps its pace
        turn = stop - max(2, int(round(HELD_TAIL * (stop - a))))
        if turn > a:
            anchors[first + 0.25] = (float(turn), ends[1][first] + turn - a)
        spans.append((int(ends[1][first]), int(min(to, ends[1][last + 1] - lead)),
            int(ends[1][after + 1]) if stop == b else int(to)))
    was, now = (np.array([anchors[k][i] for k in sorted(anchors)]) for i in (0, 1))
    at = np.clip(np.interp(np.arange(int(round(now[-1]))) + 0.5, now, was) - 0.5, 0.0, size - 1.0)
    lo, hi = np.floor(at).astype(int), np.ceil(at).astype(int)
    # a pitch goes from voiced to unvoiced at once, never through those between
    pitch = np.where((f[lo] > VOICED) == (f[hi] > VOICED), np.interp(at, np.arange(size), f), f[np.rint(at).astype(int)])
    loud = np.interp(at, np.arange(size), n)
    told = loud.copy()
    for a, b, end in spans:
        mine = pitch[a:end]
        real = np.nonzero(mine > HELD_CREAK * float(np.median(mine[mine > VOICED])))[0]
        semis = 12.0 * np.log2(np.interp(np.arange(mine.size), real, mine[real]) / 100.0)
        peak = float(loud[a:b].max())
        faint = np.nonzero(loud[a:end] < peak - HELD_FADE)[0]
        if faint.size:
            k = int(faint[0])
            semis[k:] = np.minimum.accumulate(semis[k:]) - HELD_FALL * np.linspace(0.0, 1.0, semis.size - k)
        pitch[a:end] = 100.0 * 2.0 ** (semis / 12.0)
        want = np.maximum(loud[a:b], peak + HELD_OWN_OVER - HELD_FADE * np.linspace(0.0, 1.0, b - a) ** 1.5)
        down = min(b - a, max(4, int(HELD_LET * (b - a))))
        want[-down:] = loud[b - down:b] + (want[-down:] - loud[b - down:b]) * np.linspace(1.0, 0.0, down)
        told[a:b] = want
    return pitch.astype(np.float32), singing.seam_energy(told, loud).astype(np.float32)


def holding(marks: dict, spans: dict, planned, energy, pitch, lead: int = 0, shaped=None, plain=(), own=()):
    """The pitch (Hz) and energy a step to feed where words hold a vowel (`Mark.held`): `pitch` and `energy` as they are but over
    `spans` {token: (its held vowel's first step, its end, the end of what is voiced after it in the word)}, where both are told
    outright. The pitch starts from the vowel's own planned one, never under the call's typical one, and moves by a drift, by
    `shaped` (`curve(..., own=False)`, laid early already), and by its shape (`Mark.settles`, else HELD_SHAPE) but for the tokens
    `own`, which draw it themselves (`drawn_over`) - laid `lead` steps early as every shape is, that shape's last value kept
    through the voiced sounds after it. The energy is the vowel's own peak, at least HELD_ENERGY (HELD_PLAIN_ENERGY for the tokens
    `plain`, CARRIED_ENERGY for one that `carries`; for a mark that `fades`, the model's own, or where that dies FADED_ENERGY
    falling FADED_BY), let down to the plan at its end. `planned` is the model's pitch."""
    import numpy as np

    import singing

    f0 = np.asarray(planned, dtype=np.float64).ravel()
    plan_n = np.asarray(energy, dtype=np.float64).ravel()
    out, loud = np.array(pitch, dtype=np.float64).ravel(), plan_n.copy()
    steps = out.size
    told = np.zeros(steps, dtype=bool)
    over = f0[f0 > VOICED]
    for ti, (a, b, end) in spans.items():
        n = b - a
        if n < 4 or over.size == 0:
            continue
        head = f0[a:a + max(10, n // 3)]
        head = head[head > VOICED]
        base = max(float(np.median(head)) if head.size else 0.0, float(np.median(over)))
        lo = max(0, a - lead)
        stop = min(steps, max(b, end - lead))
        ramp = np.minimum(1.0, np.minimum(np.arange(n), n - np.arange(n)) / 8.0)
        semis = HELD_DRIFT * drift(n, ti + a) * ramp
        if shaped is not None:
            semis = semis + 12.0 * np.log2(np.asarray(shaped, dtype=np.float64)[lo:lo + n])
        if ti not in own:
            keys = marks[ti].settles or list(HELD_SHAPE)
            semis = semis + np.asarray([shape_at(keys, (i + 0.5) / n) for i in range(n)])
        semis = np.convolve(np.pad(semis, 2, mode="edge"), np.array([1.0, 2.0, 3.0, 2.0, 1.0]) / 9.0, mode="valid")
        after = np.full(max(0, stop - lo - n), semis[-1])
        if shaped is not None and after.size:
            laid = 12.0 * np.log2(np.asarray(shaped, dtype=np.float64)[lo + n - 1:stop])
            after = after + laid[1:] - laid[0]
        semis = np.concatenate((semis, after))[:stop - lo]
        out[lo:stop] = base * 2.0 ** (semis / 12.0)
        told[lo:stop] = True
        carries = marks[ti].carries
        fades = marks[ti].fades and not carries
        if fades and float(np.min(plan_n[a:b])) > float(np.median(plan_n[f0 > VOICED])) - FADED_UNDER:
            continue  # (its own loudness lasts as long as it does)
        least = CARRIED_ENERGY if carries else FADED_ENERGY if fades else HELD_PLAIN_ENERGY if ti in plain else HELD_ENERGY
        want = max(float(np.max(plan_n[a:a + 10])), least) + (0.0 if carries else HELD_SWELL) * drift(n, ti + a + 1)
        if fades:
            want = want - FADED_BY * (np.arange(n) / n) ** 1.5
        down = max(4, int(HELD_RELEASE * n))
        want[n - down:] = plan_n[b - down:b] + np.maximum(want[n - down:] - plan_n[b - down:b], 0.0) * np.linspace(1.0, 0.0,
            down) ** 0.7
        loud[a:b] = np.maximum(plan_n[a:b], want)
        # the onset eased into, over the last steps of what is before the vowel
        loud[max(0, a - 3):a] += (loud[a] - loud[max(0, a - 3):a]).clip(min=0.0) * np.linspace(0.25, 0.75, a - max(0, a - 3))
    if not told.any():
        return None
    return singing.seam_pitch(out, told, f0).astype(np.float32), loud.astype(np.float32)


def rising(marks: dict, owners: list, frames: list, sounds: list, vowels, hummed, stress: dict | None, planned, steps: int,
           lead: int = 0) -> list:
    """Where a word raised to where its shape starts (`Mark.reach`) is heard to rise: [(first step, end)], each of its vowels from
    the stressed one's mark on, which Kokoro plans most of the vowel on. One the word closes ends `lead` steps early, where what
    closes it is heard, but for a sound `hummed`; one that ends its word ends with its planned voice (`planned`, the model's
    pitch)."""
    import numpy as np

    starts = np.concatenate(([0.0], np.cumsum(np.asarray(frames, dtype=np.float64)))) * 2.0
    f0 = np.asarray(planned, dtype=np.float64).ravel() if planned is not None else np.zeros(0)
    out = []
    for ti, m in marks.items():
        if not m.reach:
            continue
        mine = [k for k in range(len(owners)) if owners[k] == ti and sounds[k]]
        first = stress[ti][0] if stress and ti in stress else (mine[0] if mine else 0)
        runs: list = []
        for k in mine:
            if k < first or not (k == first or k in vowels):
                continue
            if runs and runs[-1][1] == k - 1:
                runs[-1][1] = k
            else:
                runs.append([k, k])
        for a, b in runs:
            closed = b + 1 in mine and b + 1 not in hummed
            end = int(math.ceil(starts[b + 1])) - (lead if closed else 0)
            on = np.nonzero(f0[int(starts[a]):end] > VOICED)[0]
            if b == mine[-1] and on.size:
                end = int(starts[a]) + int(on[-1]) + 1
            if end - int(starts[a]) >= 4:
                out.append((int(starts[a]), min(steps, end)))
    return out


def asked(pitch, energy, spans: list, shaped, planned):
    """The pitch (Hz) and energy a step with the rises `spans` (`rising`) voiced to their ends and kept up: a sentence's last word
    is planned faint and its end with no pitch, and one told loud there alone is heard as breath. A step with no pitch of its own
    goes on from the last that has one, moved by `shaped`; the energy is the call's typical voiced one plus REACH_OVER, let down
    at the end."""
    import numpy as np

    import singing

    p, n = (np.array(v, dtype=np.float64).ravel() for v in (pitch, energy))
    s = np.asarray(shaped, dtype=np.float64).ravel()
    f0 = np.asarray(planned, dtype=np.float64).ravel()[:n.size]
    voiced_n = n[:f0.size][f0 > VOICED]
    if voiced_n.size < 4:
        return p.astype(np.float32), n.astype(np.float32)
    told = n.copy()
    for a, b in spans:
        mine = p[a:b]
        real = mine[mine > VOICED]
        if real.size < 2:
            continue
        good = mine > HELD_CREAK * float(np.median(real))
        at = int(np.argmax(good))
        for i in range(at + 1, b - a):
            if good[i]:
                at = i
            else:
                p[a + i] = p[a + at] * s[a + i] / max(float(s[a + at]), 1e-6)
        want = np.full(b - a, float(np.median(voiced_n)) + REACH_OVER)
        down = min(b - a, REACH_LET)
        want[-down:] -= REACH_FADE * np.linspace(0.0, 1.0, down)
        told[a:b] = np.maximum(n[a:b], want)
    return p.astype(np.float32), singing.seam_energy(told, n).astype(np.float32)


def lifted(energy, told, planned, over: float = -ENERGY_UNDER):
    """The model's energy curve with the steps `told` (`voiced`'s stressed vowel) raised to the call's typical voiced energy plus
    `over`, eased in and out (singing.seam_energy): the decoder voices a vowel only while it is told it is loud, and a whispered
    one is planned quiet."""
    import numpy as np

    import singing

    n = np.asarray(energy, dtype=np.float64).ravel()
    f0 = np.asarray(planned, dtype=np.float64).ravel()[:n.size]
    told = np.asarray(told, dtype=bool)[:n.size]
    loud = n[:f0.size][f0 > VOICED]
    if loud.size < 4:
        return n.astype(np.float32)
    target = float(np.median(loud)) + over
    out = n.copy()
    out[:told.size][told] = np.maximum(n[:told.size][told], target)
    return singing.seam_energy(out, n).astype(np.float32)
