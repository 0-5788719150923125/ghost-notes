#!/usr/bin/env python3
"""Tests for Kokoro's Spanish voices (backends/kokoro.py, `kokoro-es`), and that the English voices read as they did.

Run it directly with the voice venv's python (no pytest; eSpeak is the venv's):

    ~/.local/share/godot/app_userdata/ghost/voice_venv/bin/python \
        hosts/voice/test_spanish.py

Held, each with the case that must fail:

  1. the English readings are as they were: American and British sentences written in Kokoro's symbols exactly as
  ENGLISH has them, and the English rows of the Voice list hash as ROWS (a take kept is keyed by its voice's row) -
  the control reads the same sentence in Spanish, and hashes the Spanish row;
  2. a pack's language is the first letter of its name: an e pack is read by eSpeak's `es`, an a pack American and a
  b pack British, a voice taught here in its own accent; a blend of Spanish readers in Spanish, one that says british
  British;
  3. eSpeak's Spanish is written as misaki's `EspeakG2P` writes it (its tied reading, its table), word for word - the
  control writes the same reading with the English table;
  4. none of the English steps: no homographs, no ARPAbet for a word, the tap and the trill and the jota kept - the
  control is the same words read in English;
  5. a phrase is read whole, as Kokoro's pipeline reads it: "en par" is em pˈaɾ - the control reads it with the
  English path's word breaks;
  6. the Spanish voice is its own row, its three packs its speakers, on the stock checkpoint's files and graph; its
  level is measured on a Spanish passage;
  7. French (`kokoro-fr`) is read the same way, by eSpeak's `fr-fr`.
"""

from __future__ import annotations

import hashlib
import json
import sys
import tempfile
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
    assert cond, f"{what}{(': ' + detail) if detail else ''}"
    print(f"    ok  {what}{('  ' + detail) if detail else ''}")


# Each sentence as the English path writes it (the code before the Spanish voices wrote the same).
ENGLISH = {
    "US|The morning was quiet, and the road ran on past the river.":
        "ðə mˈɔɹnɪŋ wʌz kwˈIət, ænd ðə ɹˈOd ɹˈæn ˌɔn pˈæst ðə ɹˈɪvəɹ.",
    "US|She opened the letter and read it twice before she put it down.":
        "ʃi ˈOpənd ðə lˈɛTəɹ ænd ɹˈɛd ɪt twˈIs bᵻfˌɔɹ ʃi pˌʊt ɪt dˈWn.",
    "US|Cut it out, butter-fingers; I'll read what you read yesterday.":
        "kˈʌt ɪt ˈWt, bˈʌTəɹ fˈɪŋɡəɹz; Il ɹˈid wʌt ju ɹˈɛd jˈɛstəɹdˌA.",
    "US|Okay, so the lead singer led them through Tchaikovsky's waltz.":
        "OkˈA, sˌO ðə lˈid sˈɪŋəɹ lˈɛd ðˌɛm θɹu tˈiʧAkˈɑvskiz wˈɔlts.",
    "US|Hmm. Pizza at nine? It's 1,500 miles to Washington.":
        "həm. pˈitsə æt nˈIn? ɪts wˈʌn θˈWzənd fˈIvhˈʌndɹɪd mˈIlz tu wˈɑʃɪŋtən.",
    "GB|The morning was quiet, and the road ran on past the river.":
        "ðə mˈɔːnɪŋ wɒz kwˈIət, and ðə ɹˈQd ɹˈan ˌɒn pˈast ðə ɹˈɪvə.",
    "GB|She opened the letter and read it twice before she put it down.":
        "ʃiː ˈQpənd ðə lˈɛtə and ɹˈɛd ɪt twˈIs bɪfˌɔː ʃiː pˌʊt ɪt dˈWn.",
    "GB|Cut it out, butter-fingers; I'll read what you read yesterday.":
        "kˈʌt ɪt ˈWt, bˈʌtə fˈɪŋɡəz; Il ɹˈiːd wɒt juː ɹˈɛd jˈɛstədˌA.",
    "GB|Okay, so the lead singer led them through Tchaikovsky's waltz.":
        "QkˈA, sˌQ ðə lˈiːd sˈɪŋə lˈɛd ðˌɛm θɹuː tˈiːʧAkˈɒvskiz wˈɒlts.",
    "GB|Hmm. Pizza at nine? It's 1,500 miles to Washington.":
        "həm. pˈiːtsə at nˈIn? ɪts wˈɒn θˈWzənd fˈIvhˈʌndɹɪd mˈIlz tuː wˈɒʃɪŋtən.",
}
# The Voice list's English rows, hashed (sha256 of the row as JSON, keys sorted) in an empty voices' root.
ROWS = {
    "kokoro": "b9cc91310ded3ba596fd3aaf1b84250767cf8062c9dfc03fd60b7f2fd3684dee",
    "kokoro-1.1": "9fb92e6223f6c0278897dd0a77e637c69927d8b2bb11d8097e74bbd6d7362372",
}
# Words of each kind eSpeak's Spanish has: its diphthongs, ch, the tap and the trill, the jota, ñ, ll, the soft stops,
# the pairs it ties only now and then (pizza's ts, jazz's dʒ) and loanwords.
SPANISH_WORDS = [
    "hay", "aire", "causa", "aula", "peine", "seis", "hoy", "estoy", "deuda", "noche", "chico", "pero", "perro",
    "rosa", "jamón", "gente", "México", "niño", "calle", "yo", "lluvia", "cabeza", "zapato", "ciudad", "abogado",
    "agua", "pizza", "jazz", "tsunami", "show", "sándwich", "whisky", "kiwi", "muy", "ley", "buey", "cuidado",
    "pingüino", "veintiséis", "año", "corazón", "después", "acción", "examen", "taxi", "huevo",
]
# misaki's EspeakG2P table (misaki/espeak.py `e2m`, v1.0): eSpeak's tied pairs as Kokoro's symbols.
MISAKI_E2M = sorted({
    "a^ɪ": "I", "a^ʊ": "W", "d^z": "ʣ", "d^ʒ": "ʤ", "e^ɪ": "A", "o^ʊ": "O", "ə^ʊ": "Q", "s^s": "S", "t^s": "ʦ",
    "t^ʃ": "ʧ", "ɔ^ɪ": "Y",
}.items())


def _misaki(tied: str) -> str:
    for old, new in MISAKI_E2M:
        tied = tied.replace(old, new)
    return tied.replace("^", "").replace("-", "")


def _tokens(sentence: str) -> list:
    import level

    return level.tokens_of(sentence)


def _read(k, sentence: str, espeak: str, british: bool = False, language: str = "") -> str:
    """`sentence` in Kokoro's symbols, as `ids_of` writes it before the ids."""
    from backends.kokoro import english, kokoro_symbols

    toks = _tokens(sentence)
    if english(espeak):
        k._homographs.annotate(toks, espeak)
    return "".join(u for u, _s, _a in kokoro_symbols(k._symbols(toks, "espeak", espeak, ""), british, language))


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


def _offline():
    """A backend whose packs and symbols are faked: no download."""
    import numpy as np
    from backends.kokoro import KokoroBackend

    k = KokoroBackend()
    k._vocabs = {"kokoro": {"a": 1}, "kokoro-1.1": {"a": 2}}
    asked: list = []

    def pack_array(family, name):
        asked.append((family, name))
        return np.full((510, 1, 256), float(len(asked)), np.float32)

    k._pack_array = pack_array
    return k, asked


@check
def test_english_reads_as_it_did():
    from backends.kokoro import KokoroBackend

    k = KokoroBackend()
    for key, want in ENGLISH.items():
        accent, sentence = key.split("|", 1)
        espeak = "en-gb" if accent == "GB" else "en-us"
        eq(_read(k, sentence, espeak, accent == "GB"), want, f"{accent} {sentence[:28]}...")
    with _voices_root():
        rows = {r["id"]: r for r in KokoroBackend().voices()}
    for vid, sha in ROWS.items():
        eq(hashlib.sha256(json.dumps(rows[vid], sort_keys=True).encode()).hexdigest(), sha,
           f"the row of {vid} (what its kept takes are keyed by)")
    sentence = "The morning was quiet, and the road ran on past the river."
    ok(_read(k, sentence, "es", language="es") != ENGLISH["US|" + sentence],
       "CONTROL: the same sentence read in Spanish is not its English reading")
    ok(hashlib.sha256(json.dumps(rows["kokoro-es"], sort_keys=True).encode()).hexdigest() not in ROWS.values(),
       "CONTROL: nor does the Spanish row hash as an English one")


@check
def test_a_pack_reads_in_its_prefix_language():
    import blend
    from backends.kokoro import PACKS, KokoroBackend

    k, asked = _offline()
    dora = k._speaker("kokoro-es", 0)
    eq((dora["espeak"]["voice"], dora["kokoro"]["language"], dora["kokoro"]["british"]), ("es", "es", False),
       "ef_dora is read by eSpeak's Spanish")
    eq([k._speaker("kokoro-es", i)["espeak"]["voice"] for i in range(3)], ["es", "es", "es"], "so are em_alex and em_santa")
    eq(asked[:3], [("kokoro-es", "ef_dora"), ("kokoro-es", "em_alex"), ("kokoro-es", "em_santa")],
       "each from its own pack, by the Spanish row's order")
    emma = [i for i, row in enumerate(PACKS) if row[0] == "bf_emma"][0]
    eq((k._speaker("kokoro", 0)["espeak"]["voice"], k._speaker("kokoro", emma)["espeak"]["voice"]), ("en-us", "en-gb"),
       "CONTROL: an a pack is read American, a b pack British")
    eq((KokoroBackend._accent_of("ef_dora", "US"), KokoroBackend._accent_of("am_puck", "GB"),
        KokoroBackend._accent_of("voice", "GB")), ("ES", "US", "GB"),
       "the prefix decides; a voice taught here keeps its own accent")
    two = k._blended("kokoro-es", "mix: ef_dora 1, em_alex 2")
    eq((two["espeak"]["voice"], two["kokoro"]["language"]), ("es", "es"), "a blend of Spanish readers is read in Spanish")
    eq(blend.accent(blend.parse("mix: af_heart 2, bf_emma 1"), ["US", "GB"]), "US", "an English blend as it was")
    eq(blend.accent(blend.parse("mix british: ef_dora, em_alex"), ["ES", "ES"]), "GB",
       "CONTROL: a line that says british is read British")


@check
def test_spanish_is_written_as_misaki_writes_it():
    from backends.kokoro import KokoroBackend, kokoro_symbols
    from backends.piper import PiperBackend

    k = KokoroBackend()
    tied = PiperBackend._espeak(SPANISH_WORDS, "es", "^", "remove-flags")
    ours = [k._espeak([w], "es")[0] for w in SPANISH_WORDS]
    written = ["".join(u for u, _s, _a in kokoro_symbols([(ch, 0) for ch in r], False, "es")) for r in ours]
    eq(written, [_misaki(t) for t in tied], "every word as misaki writes eSpeak's reading")
    ok(any("^" in t for t in tied) and "ʦ" in written[SPANISH_WORDS.index("pizza")],
       "the words include tied pairs, pizza's ts one symbol")
    english = ["".join(u for u, _s, _a in kokoro_symbols([(ch, 0) for ch in r], False)) for r in ours]
    ok(english != written, "CONTROL: the English table writes them otherwise",
       "%s / %s" % (english[SPANISH_WORDS.index("perro")], written[SPANISH_WORDS.index("perro")]))


@check
def test_none_of_the_english_steps():
    from backends.kokoro import KokoroBackend

    k = KokoroBackend()
    toks = _tokens("Pero el perro de Jorge come jamón.")
    for t in toks:
        t["fallback"] = ["P0", "ER1", "OW0"]
    spanish = "".join(s for s, _src in k._symbols([dict(t) for t in toks], "espeak", "es", ""))
    ok("ɾ" in spanish and "r" in spanish and "x" in spanish, "the tap, the trill and the jota kept", spanish)
    ok("ɝ" not in spanish and "ɚ" not in spanish, "no word read from its ARPAbet", spanish)
    called: list = []
    k._homographs.annotate = lambda tokens, voice: called.append(voice)
    k._vocabs["kokoro"] = {ch: i for i, ch in enumerate(sorted(set(spanish + "ʧʦIAOW")))}
    k.ids_of([dict(t) for t in toks], language="es")
    eq(called, [], "no homographs asked in Spanish")
    k.ids_of([dict(t) for t in toks])
    eq(called, ["en-us"], "CONTROL: English asks them")
    english = _read(KokoroBackend(), "Pero el perro de Jorge come jamón.", "en-us")
    ok("ɹ" in english or "T" in english, "CONTROL: read in English, the same words are anglicized", english)


@check
def test_a_phrase_is_read_whole():
    from backends.kokoro import KokoroBackend

    k = KokoroBackend()
    toks = _tokens("Vino en paz con un gato.")
    whole = k._in_sentence(toks, list(range(len(toks))), "es", " ")
    eq((whole[1][-1], whole[4][-1]), ("m", "ŋ"), "an n is read as the next word makes it (en paz, un gato)")
    eq("".join(s for s, _src in k._foreign_symbols(toks, "es")).split()[1], whole[1], "...which is what Kokoro is sent")
    broken = k._in_sentence(toks, list(range(len(toks))), "es")
    eq((broken[1][-1], broken[4][-1]), ("n", "n"), "CONTROL: read with the word breaks, it is not")


@check
def test_the_spanish_voice_row():
    import level
    from backends.kokoro import ESPEAK, FAMILIES, KokoroBackend

    with _voices_root():
        rows = {r["id"]: r for r in KokoroBackend().voices()}
    es = rows["kokoro-es"]
    eq((es["name"], es["speakers"], [r["reader"] for r in es["readers"]]),
       ("kokoro Spanish", 3, ["ef_dora", "em_alex", "em_santa"]), "its own row, its packs its speakers")
    eq(es["readers"][0], {"reader": "ef_dora", "g": "F", "d": "dora, Spanish, ungraded"}, "Dora described")
    eq(FAMILIES["kokoro-es"]["base"], FAMILIES["kokoro"]["base"], "fetched from the same pinned export")
    k = KokoroBackend()
    eq((k._checkpoint("kokoro-es"), k._home("kokoro-es")), ("kokoro", k._home("kokoro")),
       "the stock checkpoint's files")
    graph = object()
    k._models["kokoro"] = graph
    ok(k._graph("kokoro-es") is graph, "and its graph, opened once for both")
    ok(k._checkpoint("kokoro-1.1") == "kokoro-1.1", "CONTROL: another checkpoint is its own")
    eq(level.passage({"espeak": {"voice": ESPEAK["ES"]}}), level.LEVEL_TEXTS["es"], "its level measured in Spanish")
    eq(level.passage({"espeak": {"voice": "en-gb"}}), level.LEVEL_TEXT, "CONTROL: an English voice's as it was")


@check
def test_french_is_read_likewise():
    import level
    from backends.kokoro import ESPEAK, KokoroBackend

    with _voices_root():
        rows = {r["id"]: r for r in KokoroBackend().voices()}
    eq([r["reader"] for r in rows["kokoro-fr"]["readers"]], ["ff_siwis"], "the French voice is its own row, its one pack")
    k, _asked = _offline()
    siwis = k._speaker("kokoro-fr", 0)
    eq((siwis["espeak"]["voice"], siwis["kokoro"]["language"]), ("fr-fr", "fr-fr"), "an f pack is read by eSpeak's French")
    k = KokoroBackend()
    said = _read(k, "Les enfants ont un bon ami.", "fr-fr", language="fr-fr")
    ok("ez ɑ̃" in said and "bˈɔ̃n" in said, "its words run together and its nasals kept", said)
    ok("ɑ̃" not in _read(k, "Les enfants ont un bon ami.", "es", language="es"), "CONTROL: read in Spanish, they are not")
    eq(level.passage({"espeak": {"voice": ESPEAK["FR"]}}), level.LEVEL_TEXTS["fr"], "its level measured in French")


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
