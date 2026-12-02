"""sound_sets.py - the sound sets the app's synthesizer reads (data/sounds/KEY.json, `Synth.SETS`), read by the hosts that
make a set's sounds ahead: the designer's patches (sound.py, the `effects` set) and the hands' contacts (contact.py, the
`hands` set). A sound is a RECIPE, `{play, ...}`, its `play` a row of `Synth.PLAYS`; a set's rows (sources, materials,
bodies, ...) are what its plays read. The file is the repository's, or a build's copy beside its hosts
(scripts/package_hosts.py).
"""

from __future__ import annotations

import json
from pathlib import Path


def path_of(key: str) -> Path:
    """data/sounds/KEY.json: the repository's, or a build's beside its hosts."""
    here = Path(__file__).resolve().parent
    for root in (here.parent.parent, here.parent):
        p = root / "data" / "sounds" / (key + ".json")
        if p.exists():
            return p
    raise FileNotFoundError("sound_sets: no data/sounds/%s.json beside the hosts" % key)


def read(key: str) -> dict:
    """Sound set `key`, as written."""
    return json.loads(path_of(key).read_text())


def play_problem(recipe: dict, play: str) -> str:
    """Why `recipe` is not one `play` makes, "" where it is."""
    if not isinstance(recipe, dict):
        return "a sound is a JSON object, a recipe"
    if recipe.get("play") != play:
        return "a sound's play is %r here, not %r" % (play, recipe.get("play"))
    return ""
