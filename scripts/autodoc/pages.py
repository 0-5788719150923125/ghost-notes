"""The generated pages, each built from the registries and headers it names."""

from __future__ import annotations

import json
import re
from typing import Any, Callable, Dict, List, Tuple, Optional

from autodoc import types
from autodoc.render import summary
from autodoc.base import ROOT, SCENES_DIR, SCRIPTS, _write_if_changed, control, folder_lines, folder_of, scene_scripts, script_paths, warn
from autodoc.maps import BOOT, CAPABILITY_WHERE, CLI_FLAGS, FOLDERS, GODOT_FLAGS, MACHINES, PLATFORMS, TOP_LEVEL, UPWARD
from autodoc.gd import (
    Class, Expr, Script, _first, code_of, const, const_source, folder_scripts, format_definitions, format_parts, full_doc, items,
        part_rows,
    md, one_liner, pairs, script_at, text,
)
from autodoc.kit import Block, entry, field_table, link, page, schema_table, table

# ---------------------------------------------------------------------------
# Scene catalog
# ---------------------------------------------------------------------------

SCENE_BASES = {"GhostScene", "Scene3D"}
# Where a scene written as data is declared, by its name (GhostScene.DECLARED): the declaration alone is the scene.
DECLARED_DIR = ROOT / "data" / "scenes"


def declaration_of(name: str) -> Dict[str, Any]:
    """The declaration of the scene [name] (`data/scenes/<name>.json`), {} for a coded scene."""
    path = DECLARED_DIR / f"{name}.json"
    if not path.exists():
        return {}
    try:
        got = json.loads(path.read_text())
    except ValueError as e:
        warn(f"{path.relative_to(ROOT)} does not parse: {e}")
        return {}
    return got if isinstance(got, dict) else {}


def declared_options(decl: Dict[str, Any], name: str) -> List[Any]:
    """A declaration's table [name] as the options an entry may tell it: a map's names, a list's plain items."""
    t = decl.get("tables", {}).get(name)
    rows = t.get("rows") if isinstance(t, dict) else None
    if isinstance(rows, dict):
        return list(rows)
    return [o for o in rows if type(o) in (str, int, float)] if isinstance(rows, list) else []


class Scene:
    """A scene: a script that extends a scene base, or a declaration with no script ([script] None)."""

    def __init__(self, script: Optional[Script], name: str = "") -> None:
        t = script.text if script else ""
        self.script = script
        self.behaviors: List[str] = []
        self.group = ""
        self.declaration = declaration_of(name) if name else {}
        kind = re.search(r'render_kind\s*=\s*"(\w+)"', t)
        self.render_kind = kind.group(1) if kind else ("scene3d" if script and script.extends == "Scene3D" else "canvas")
        self.oneshot = 'lifecycle = "oneshot"' in t
        self.morph_in = _first(t, r'morph_in\s*=\s*"(\w+)"')
        self.morph_out = _first(t, r'morph_out\s*=\s*"(\w+)"')
        steps = self.declaration.get("steps", [])
        self.layers = sorted(set(re.findall(r'add_layer\(\s*"(\w+)"', t))
                             | {str(st["layer"]) for st in steps if isinstance(st, dict) and "layer" in st})


def collect_scenes() -> Tuple[Dict[str, Scene], List[str]]:
    """All scenes on disk, annotated with their Director registration: (name -> Scene, the roster's
    group headings in order). A scene is a script that extends a scene base; the roster beside them
    is a registry, not one. Its groups are the comments over its entries."""
    scenes = {p.stem: Scene(s, p.stem) for p in scene_scripts()
              for s in [script_at(p)] if s.extends in SCENE_BASES}
    for p in sorted(DECLARED_DIR.glob("*.json")):
        if p.stem in scenes:
            warn(f"src/legacy/scenes/{p.stem}.gd stands in for data/scenes/{p.stem}.json: a declared scene has no file")
        else:
            scenes[p.stem] = Scene(None, p.stem)
    roster = const_source((SCENES_DIR / "roster.gd").read_text(), "SCENES")
    if not roster:
        warn("could not parse SceneRoster.SCENES")
    groups: List[str] = []
    group = ""
    for line in roster.splitlines():
        s = line.strip()
        if s.startswith("#"):
            group = s.lstrip("# ").strip()
            continue
        m = re.search(r'"path":\s*"res://(?:src/legacy/scenes/(\w+)\.gd|data/scenes/(\w+)\.json)".*?"behavior":\s*"(\w+)"', s)
        if not m:
            continue
        name, behavior = m.group(1) or m.group(2), m.group(3)
        if name not in scenes:
            warn(f"SceneRoster.SCENES registers {name}, which has no scene file or declaration")
            continue
        scenes[name].behaviors.append(behavior)
        scenes[name].group = group
        if group not in groups:
            groups.append(group)
    return scenes, groups


def _split_group(group: str) -> Tuple[str, str]:
    """A roster group comment -> (short section header, optional intro line).
    The comment's lead (before ' - ' or a parenthetical) is the header; the
    full comment becomes the intro when it says more than the header."""
    if not group:
        return "Core catalog", ""
    head = re.split(r" - |\(", group, maxsplit=1)[0]
    head = head.replace('"', "").strip().rstrip(".")
    head = head[0].upper() + head[1:]
    return head, md(group) if group.rstrip(".") != head else ""


def options(text_: str, name: str) -> List[Any]:
    """A scene's table [name] as the options an entry may tell it: a dictionary's string keys, or an
    array's plain items (a string or a number), in order."""
    v = const(text_, name, [])
    if isinstance(v, dict):
        return [k for k in v if type(k) is str]
    return [o for o in v if type(o) in (str, int, float)] if isinstance(v, list) else []


def scene_entry(name: str, info: Scene) -> List[Block]:
    s = info.script
    flags = ", ".join([info.render_kind] + sorted(set(info.behaviors)) + (["oneshot seeds"] if info.oneshot else []))
    facts = ([f"morph in: `{info.morph_in}`"] if info.morph_in else []) + (
        [f"morph out: `{info.morph_out}`"] if info.morph_out else []) + (
        ["layers: " + ", ".join(f"`{k}`" for k in info.layers)] if info.layers else [])
    told: List[Block] = []
    decl = info.declaration
    fields = decl.get("fields", {}) if decl else const(s.text, "FIELDS", {}) if s else {}

    def listed(table_: str) -> List[Any]:
        return declared_options(decl, table_) if decl else options(s.text, table_)

    if fields:
        # What an entry can tell it (GhostScene.choice, number): its settings, each the seed's until told
        rows = []
        for k, row in fields.items():
            if row.get("type") != "choice":
                lo, hi = (row.get("range") or [None, None])[:2]
                said = f"`{lo}` to `{hi}`"
            else:
                names = listed(str(row.get("names", ""))) if row.get("names") else []
                shown: List[str] = []
                for o in listed(str(row.get("options", ""))):
                    o = str(names[o]) if names and type(o) is int and o < len(names) else str(o)
                    if o not in shown:
                        shown.append(o)
                said = ", ".join(f"`{o}`" for o in shown)
            rows.append([f"`{k}` {row.get('label', '')}", said, md(str(row.get("blurb", "")))])
        told = ["An entry can tell it, under `set` (unset, the seed draws one; a number may be told as a "
                "narrower range, `[lo, hi]`):", table(["Setting", "Options", "What it sets"], rows)]
    source = (f"Source: {link(s.rel)} (extends `{s.extends}`)" if s else
              f"Declared in {link(f'data/scenes/{name}.json')}, played by `ScenePlay` on a plain `GhostScene`")
    doc = full_doc(s.doc) if s else f"{decl.get('label', name)}."
    return entry(f"`{name}` ({flags})", None, doc, md(str(decl.get("blurb", ""))) if decl else None,
                 " · ".join(facts), *told, source, level=3, missing=f"scenes/{name}.gd has no doc comment")


def scenes_source(scenes: Dict[str, Scene], groups: List[str]) -> List[Block]:
    blocks: List[Block] = [
        f"{len(scenes)} scenes: under `src/legacy/scenes/`, one class per file, "
        "each documented by its own leading doc comment (reproduced here), and under `data/scenes/`, a declaration each. "
        "A scene is a seeded **definition** (`build_params(rng)`) modulated "
        "by audio (`update`) and drawn through a view; registration in "
        "`SceneRoster.SCENES` pairs it with one or more **behaviors** "
        "(`static` / `drift` / `fluid`).",
        "Legend per entry: render kind, registered behaviors, lifecycle. "
        "`morph in/out` are the typed geometries a scene can continuously "
        "hand over across a cut; `layers` are the [Layer](layers.md) "
        "components it composes.",
        "A scene **written as data** is declared in `data/scenes/<its name>.json` and played by `ScenePlay`: "
        "its file is only its name, the pick key, and its description (its settings, tables and layers are the "
        "declaration's; the grammar is `src/scene/scene_play.gd`'s header).",
        "## Adding a scene",
        ADD_A_SCENE.rstrip(),
    ]
    for group in groups:
        names = [n for n in sorted(scenes) if scenes[n].behaviors and scenes[n].group == group]
        if names:
            header, intro = _split_group(group)
            blocks += [f"## {header}"] + ([intro] if intro else [])
            blocks += [b for n in names for b in scene_entry(n, scenes[n])]
    unregistered = [n for n in sorted(scenes) if not scenes[n].behaviors]
    if unregistered:
        blocks += ["## On disk but not in the auto rotation",
                   "Written as a scene but not registered in "
                   "`SceneRoster.SCENES` - reachable only by storyboard (`stage`), "
                   "`--scene` pin, or not reachable at all. If one of these "
                   "should be in the rotation, register it; if it is retired, "
                   "delete it."]
        blocks += [b for n in unregistered for b in scene_entry(n, scenes[n])]
    return blocks


# ---------------------------------------------------------------------------
# Registry pages
# ---------------------------------------------------------------------------


def parts_source() -> List[Block]:
    """docs/parts.md: every part a format's definition may name (`FormatPart.PARTS`), each from its script's doc comment, with the
    settings its `FIELDS` rows take."""
    rows = format_parts()
    blocks: List[Block] = [
        "What a format is made of: a definition in `data/formats/` names its parts by these keys (`{\"part\": KEY, \"settings\": "
        "{...}}`), each told the settings below over their defaults (next/formats_as_data.md).",
        f"Registry: `FormatPart.PARTS` in [src/format/format_part.gd](../src/format/format_part.gd) ({len(rows)} parts)",
    ]
    for key, row in rows.items():
        rel = str(row.get("script", "")).replace("res://", "", 1)
        used = [k for k, d in format_definitions().items()
                if any(isinstance(p, dict) and p.get("part") == key for p in d.get("parts", []))]
        if row.get("rows"):
            blocks += entry(f"`{key}` - {row.get('label', key)}", f"_{row.get('blurb', '')}_", field_table(part_rows(key)),
                            "Named by: " + (", ".join(f"`{k}`" for k in used) or "no format yet") + ".",
                            f"Source: [data/parts/{row['rows']}.json](../data/parts/{row['rows']}.json)")
            continue
        if not rel or not (ROOT / rel).exists():
            continue
        sc = script_at(ROOT / rel)
        blocks += entry(f"`{key}` - {row.get('label', key)}", f"_{row.get('blurb', '')}_", full_doc(sc.doc),
                        field_table(const(sc.text, "FIELDS", {})),
                        *_generator_tables(sc),
                        "Named by: " + (", ".join(f"`{k}`" for k in used) or "no format yet") + ".",
                        f"Source: {link(sc.rel)}", missing=f"{sc.rel}: part '{key}' has no doc comment")
    return blocks


def _generator_tables(sc: Script) -> List[Block]:
    """A part's generators (its `GENERATORS` rows, each a script by path): what each may be told (its script's `FIELDS`), a
    default that names one of its constants shown as that constant is written."""
    out: List[Block] = []
    for gk, g in const(sc.text, "GENERATORS", {}).items():
        rel = str(g.get("script", "")).replace("res://", "", 1)
        if not (ROOT / rel).exists():
            continue
        gs = script_at(ROOT / rel)
        fields = const(gs.text, "FIELDS", {})
        if not fields:
            continue
        shown = {}
        for k, r in fields.items():
            d = r.get("default")
            if isinstance(d, Expr) and re.fullmatch(r"[A-Z_][A-Z0-9_]*", str(d)) and const_source(gs.text, str(d)):
                r = {**r, "default": Expr(re.sub(r"\s+", " ", const_source(gs.text, str(d))).strip())}
            shown[k] = r
        out += [f"What the `{gk}` generator ({g.get('label', gk)}) may be told, its `generated` ({link(gs.rel)}):",
                field_table(shown)]
    return out


def formats_source(base: Script) -> List[Block]:
    """docs/formats.md, from the formats' definitions (`data/formats/`) and the header of each script one still names. A format is
    data: its definition names the parts it is made of (next/formats_as_data.md); one not yet made of parts names its script, so a
    format a feature brings lives with the feature (the card table, in `table/`)."""
    rows = format_definitions()
    if not rows:
        warn("no format is defined in data/formats/")
    blocks: List[Block] = [
        "The presentation axis - what the show is drawn ON, as opposed to what "
        "drives it. Independent of the modes, so every mode gets every format.",
        full_doc(base.doc),
        f"Defined in `data/formats/` ({len(rows)} formats, read by `Format.REGISTRY` in {link(base.rel)}). Select with "
        "`--format NAME`, or the Format card's picker (persisted to `user://ghost.cfg`, `[director] format`).",
    ]
    registered = []
    for key, row in rows.items():
        blurb = row.get("blurb", "")
        parts = [str(p.get("part", "")) for p in row.get("parts", []) if isinstance(p, dict)]
        known = format_parts()
        for pr in parts:
            if pr not in known:
                warn(f"data/formats/{key}.json names the part '{pr}', which FormatPart.PARTS has no row for")
        made_of = "Made of: " + (", ".join(f"[`{pr}`](parts.md)" for pr in parts) or "the plain `Format`") + "."
        if "script" not in row:
            blocks += entry(f"`{key}` - {row.get('label', key)}", blurb and f"_{blurb}_", made_of,
                            f"Definition: [data/formats/{key}.json](../data/formats/{key}.json)")
            continue
        rel = str(row["script"]).replace("res://", "", 1)
        registered.append(rel)
        if not (ROOT / rel).exists():
            warn(f"data/formats/{key}.json names {rel}, which does not exist")
            continue
        sc = script_at(ROOT / rel)
        blocks += entry(f"`{key}` - {row.get('label', key)}", blurb and f"_{blurb}_", full_doc(sc.doc),
                        *([made_of] if parts else []), f"Source: {link(sc.rel)}",
                        f"Definition: [data/formats/{key}.json](../data/formats/{key}.json)",
                        missing=f"{sc.rel}: format '{key}' has no doc comment")
    # The folder also holds what the media set and show (layouts, films, pictures): only a script that is a
    # format - one extending Format or a registered format - must be a row, unless a registered format extends
    # it: then it is that format's base (DeskFormat, the desk a Letter is written at)
    kinds = {"Format"} | {script_at(ROOT / rel).class_name for rel in registered if (ROOT / rel).exists()}
    bases = {script_at(ROOT / rel).extends for rel in registered if (ROOT / rel).exists()}
    for path in script_paths():
        rel = path.relative_to(ROOT).as_posix()
        if rel not in registered and path.stem != "format" and path.parent != SCENES_DIR \
                and script_at(path).extends in kinds and script_at(path).class_name not in bases:
            warn(f"{rel} is a format no definition in data/formats/ names - it can never be selected")
    # how a flown camera follows: the Camera card's rows, and each format's own (a row's `follow`)
    follow = script_at(SCRIPTS / "motion" / "camera_follow.gd")
    fields = follow.const("FIELDS", {})
    if not fields:
        warn("could not parse CameraFollow.FIELDS")
    owns = [(k, r.get("follow")) for k, r in rows.items() if isinstance(r.get("follow"), dict)]
    for k, f in owns:
        for name in f:
            if name not in fields:
                warn(f"data/formats/{k}.json follows by '{name}', which CameraFollow.FIELDS has no row for")
    blocks += ["## How a flown camera follows", full_doc(follow.doc),
               "The Camera card's rows (`CameraFollow.FIELDS`), each at its default where a format says none:",
               field_table(fields),
               "Each format's own (its row's `follow`), which the card's rows stand at until set:",
               table(["Format", "Its own"], ([f"`{k}`", ", ".join(f"`{n}` {v}" for n, v in f.items())] for k, f in owns))]
    return blocks


def stage_source(cast: Script, actions: Script, track: Script, board: Script) -> List[Block]:
    blocks: List[Block] = [
        "A storyboard is a show written down: an ordered list of entries, each naming a scene, how long it stays "
        "and how it leaves. The Director walks whatever list it is handed, and where it is handed none it writes one "
        "as it goes from the seed, so the seeded show is a storyboard nobody wrote down. A note's is kept in its own "
        "folder as JSON and written in its timeline beside Play (`NoteStoryboard`); `--storyboard <path>` plays a "
        "file, YAML or JSON.",
        "## How one is written",
        "- **Sampled ranges.** Anywhere a number is expected, `[lo, hi]` is a range, sampled once per instance from "
        "the seed: the same song plays the same show, and another seed rolls a fresh variation of everything left as "
        "a range. A two-number list is always a range; positions are `[x, y, z]`.\n"
        "- **defs / use.** `defs:` is a top-level map of named fragments; `use: <name>` inside any map deep-merges "
        "the fragment under the map's own keys (its own keys win), and a map that is only `{use: name}` becomes the "
        "fragment. Fragments may use fragments (a cycle is refused).\n"
        "- **How long an entry stays.** A fixed `hold` in seconds, or `exit` on a musical cue (`beat`, `movement`, "
        "`lull`, bounded by `min_hold` / `max_hold`), or neither: the scene's own lifecycle. `sensitivity` is the "
        "tempo: every hold and every stage track compresses with it, so each event still lands.\n"
        "- **A loop or the song.** `loop: true` starts again from the first entry. Off, the show follows the song: it "
        "cycles the `tail` after the sequence and rolls back to the top when the song does.\n"
        "- **The stage.** `scene: stage` is the one made of data: its `cast` (actors from the Cast registry, each with "
        "a unique `id` and a `kind`; one that appears mid-entry is declared `hidden: true`) and its `track` (spans of "
        "verbs from the Actions registry, timed in the track's `nominal` seconds and scaled to the entry's length). "
        "Consecutive stage entries carry their live actors across the cut where ids match - the same body, pose and "
        "latched verbs - unless an entry says `carry: false`.",
        "## Fields",
        "What a storyboard can say, read from the tables its editor builds its rows from "
        f"(`Storyboard.BOARD` and its siblings in {link(board.rel)}): a field in a "
        "table is a control in the editor. A `sampled` field is a number or a `[lo, hi]` "
        "range drawn from; a key left out is its default.",
    ]
    for title, name in (("The storyboard", "BOARD"), ("An entry", "ENTRY"), ("How long an entry stays", "TIMING_FIELDS"),
                        ("A stage entry", "STAGE"), ("Its camera", "CAMERA"), ("An actor", "ACTOR"), ("A span", "SPAN")):
        fields = board.const(name, {})
        if not fields:
            warn(f"could not parse Storyboard.{name}")
        blocks += [f"### {title}", schema_table(fields)]
    params, args = cast.const("PARAMS", {}), actions.const("ARGS", {})
    if not params or not args:
        warn("could not parse Cast.PARAMS or Actions.ARGS")
    for s, title, what, verbs, classes in (
        (cast, "Cast (actor registry)", "kinds", params, {k: f"{_cast_as(k, v).capitalize()}Actor" for k,
            v in cast.const("REGISTRY", {}).items()}),
        (actions, "Actions (verb registry)", "verbs", args, actions.const("REGISTRY", {})),
    ):
        blocks += [f"## {title}", full_doc(s.doc),
                   f"Registry: `{s.class_name}.REGISTRY` in {link(s.rel)} ({len(classes)} {what})"]
        for key, cls in classes.items():
            c = s.classes.get(cls, Class("", 0, ""))
            blocks += entry(f"`{key}` - {cls}", None, c.doc, verbs.get(key) and schema_table(verbs[key]),
                            f"Source: {link(s.rel, c.line)}", level=3)
    blocks += ["## Track (the timeline runner)", full_doc(track.doc), f"Source: {link(track.rel)}"]
    return blocks


def _cast_as(kind: str, made: str) -> str:
    """What plays actor [kind], which Cast.REGISTRY says is [made]: for a body, the form its file of data/bodies/ names."""
    return json.loads((ROOT / "data" / "bodies" / f"{kind}.json").read_text())["form"] if made == "body" else made


def surroundings_source(card: Script, sur: Script) -> List[Block]:
    """docs/surroundings.md: the Environment card (`EnvironmentCard`) and what can be round a scene (`Surroundings`' KINDS, the
    light presets, the looks of shafts, beams and fog) with every property each kind can be told and the bounds Roll draws it
    in."""
    kinds, lights, looks = sur.const("KINDS", {}), sur.const("LIGHTS", {}), sur.const("SHAFT_LOOKS", {})
    beam_looks, fog_looks = sur.const("BEAM_LOOKS", {}), sur.const("FOG_LOOKS", {})
    for name, reg in (("KINDS", kinds), ("LIGHTS", lights), ("SHAFT_LOOKS", looks), ("BEAM_LOOKS", beam_looks), ("FOG_LOOKS",
            fog_looks)):
        if not reg:
            warn(f"could not parse Surroundings.{name}")

    def looks_table(rows: Dict[str, Any]) -> List[str]:
        return table(["Look", "What it is", "Set"],
                     ([f"`{k}` {text(r, 'label')}", md(text(r, "blurb")),
                       ", ".join(f"`{a}` {b:g}" if type(b) in (int, float) else f"`{a}` {b}" for a, b in pairs(r, "set").items())]
                      for k, r in rows.items()))

    def bound(x: Any) -> str:
        return f"`{x}`" if isinstance(x, Expr) else f"{x:g}"

    def bounds(f: Dict[str, Any]) -> str:
        if "options" in f and isinstance(f["options"], list):
            return ", ".join(f"`{o}`" for o in f["options"])
        if "min" in f and "max" in f:
            return f"{bound(f['min'])} to {bound(f['max'])}"
        return ""

    def roll(f: Dict[str, Any]) -> str:
        r = f.get("roll")
        if isinstance(r, list) and len(r) in (2, 3) and all(type(x) in (int, float) for x in r):
            return f"{r[0]:g} to {r[1]:g}" + (f", on a grid of {r[2]:g}" if len(r) == 3 else "")
        if isinstance(r, list):
            return ", ".join(f"`{o}`" for o in r)
        return "never: its default until set"

    def fields_table(fields: Dict[str, Any]) -> List[str]:
        return table(["Property", "What it is", "Type", "Bounds", "Rolled in"],
                     ([f"`{k}` {text(f, 'label')}", md(text(f, "blurb")), f"`{text(f, 'type')}`", bounds(types.resolve(f)),
                       roll(f)] for k, f in fields.items() if isinstance(f, dict)))

    sounds = sur.const("SOUND_FIELDS", {})
    blocks: List[Block] = [
        "What is round the scene a note is shown in, a list of elements on its Environment card.",
        "## The card", f"{full_doc(card.doc)}\n\nSource: {link(card.rel)}",
        "## What can be round a scene", f"{full_doc(sur.doc)}\n\nSource: {link(sur.rel)}",
        f"### Kinds ({len(kinds)})",
        "Each kind of element (`Surroundings.KINDS`): the Dex's shelf it stands on, and whether a scene has at most one.",
        table(["Kind", "Shelf", "One", "What it is"],
              ([f"`{k}` {text(r, 'label')}", f"`{text(r, 'group')}`", "yes" if r.get("one") else "", md(text(r, "blurb"))]
               for k, r in kinds.items())),
        f"### Light presets ({len(lights)})",
        "Each preset (`Surroundings.LIGHTS`) a light element chooses: how often a desk's number draws it (0: only ever chosen), "
        "and what it is. The Dex offers each as an element of its own.",
        table(["Light", "Drawn", "What it is"],
              ([f"`{k}` {text(r, 'label')}", f"{float(r.get('weight', 0)):g}", md(text(r, "blurb"))] for k, r in lights.items())),
        f"### Looks of light shafts ({len(looks)})",
        "Shafts offered on the Dex beside the kind as it rolls (`Surroundings.SHAFT_LOOKS`), each with some properties set.",
        looks_table(looks),
        f"### Looks of colored beams ({len(beam_looks)})",
        "Beams offered on the Dex beside the kind as it rolls (`Surroundings.BEAM_LOOKS`), each with some properties set.",
        looks_table(beam_looks),
        f"### Looks of fog ({len(fog_looks)})",
        "Fog offered on the Dex beside the kind as it rolls (`Surroundings.FOG_LOOKS`), each with some properties set.",
        looks_table(fog_looks),
        "## What each can be told",
        "A property set stays; one left unset is drawn from the element's own number inside the bounds it is rolled in (`Roll`), "
        "so Roll gives another of the same thing.",
        "### A light (`LIGHT_FIELDS`)", fields_table(sur.const("LIGHT_FIELDS", {})),
        "### Light shafts (`SHAFT_FIELDS`)", fields_table(sur.const("SHAFT_FIELDS", {})),
        "### Colored beams (`BEAM_FIELDS`)",
        "Its Colors' choices are the beams' palettes (`StageBeams.PALETTES`).",
        fields_table(sur.const("BEAM_FIELDS", {})),
        "### Haze (`HAZE_FIELDS`)", fields_table(sur.const("HAZE_FIELDS", {})),
        "### Fog (`FOG_FIELDS`)",
        "Its Activation's choices are the fog's curves (`Effects.FOG_SHAPES`).",
        fields_table(sur.const("FOG_FIELDS", {})),
        "### What drifts (`MOTE_FIELDS`)",
        "Size, glow, speed and color default to each kind's own (the table's `Effects.MOTES`), and are rolled near them.",
        fields_table(sur.const("MOTE_FIELDS", {})),
    ]
    for part, fields in sounds.items():
        blocks += [f"### Heard: `{part}` (`SOUND_FIELDS`)", fields_table(fields)]
    every = {"volume": sur.const("VOLUME_FIELD", {}), "tone": sur.const("TONE_FIELD", {})}
    words = sur.const("HEARD_WORDS", {})
    if not all(every.values()) or not words:
        warn("could not parse Surroundings.VOLUME_FIELD, TONE_FIELD or HEARD_WORDS")
    blocks += ["### Every sound (`VOLUME_FIELD`, `TONE_FIELD`)",
               "Beside its own properties, every sound has these: never drawn, as it is made until set.",
               fields_table(every),
               "### A sound's own words (`HEARD_WORDS`)",
               "What a sound keeps of its host's own words beside its properties (`Surroundings.OWN`), as its designer is told them "
               "when it is refined (`EnvironmentSoundDesign`).",
               table(["Word", "What it says"], ([f"`{k}` {text(r, 'label')}", md(text(r, "blurb"))] for k, r in words.items()))]
    return [b for b in blocks if b]


def masking_source(session: Script, editor: Script) -> List[Block]:
    """docs/masking.md: the session's model, the editor, and the effects - each effect's control
    groups from `EFFECT_CONTROLS`, and its note from that table's comments."""
    effects = session.const("MASK_EFFECTS", [])
    controls = session.const("EFFECT_CONTROLS", {})
    notes = {int(i): n.strip() for i, n in
             re.findall(r"^\s*(\d+):.*?#\s*(.*)$", const_source(session.text, "EFFECT_CONTROLS"), re.M)}
    rows = []
    for i, name in enumerate(effects):
        note = re.sub(rf"^{re.escape(name)}\s*", "", notes.get(i, "")).lstrip("(").rstrip(")")
        rows.append([i, f"`{name}`", ", ".join(f"`{g}`" for g in controls.get(i, [])) or "-", note])
    return [
        "The video chroma-key masking editor - a second app surface inside "
        "ghost, separate from the audio visualizer. Open it on a session (or "
        "straight on a video file) with:",
        ["```", "godot --path . -- --mask-edit masks/<video>/session.json", "```"],
        "## The data model", full_doc(session.doc), f"Source: {link(session.rel)}",
        "## The editor", full_doc(editor.doc), f"Source: {link(editor.rel)}",
        "## Effects",
        f"{len(effects)} effects (`MaskSession.MASK_EFFECTS`). The actual "
        "implementations live in "
        "[shaders/mask_split.gdshader](../shaders/mask_split.gdshader) - "
        "each marker becomes a shader layer, and `apply_layer()` dispatches "
        "per effect. Control groups: `keying` (threshold / feather / "
        "colorfulness steer the volumetric mask), `reach` (how wide around "
        "the key color a restore acts), `pattern` (field placement / "
        "coverage / contrast / resonance), plus per-effect groups (`echo`, "
        "`snow`, `fur`). An effect with no groups exposes only the universal "
        "color + intensity controls.",
        table(["#", "Effect", "Control groups", "Notes"], rows),
        "## Headless marker insertion",
        "`src/masking/mask_marker_tool.gd` inserts one marker into a saved "
        "session from the command line (no editor boot): ",
        ["```", "godot --headless --path . --script src/masking/mask_marker_tool.gd \\",
         "    -- masks/<video>/session.json <time> [field=value ...]", "```"],
        "The marker seeds from whatever was governing at `<time>`; each "
        "`field=value` then overrides one session field (e.g. "
        "`effect_a=14 fx_contrast=0.6 duration=0.5`). Note: a live "
        "editor autosaving the same session will clobber markers "
        "inserted this way - reload the session first.",
    ]


def components_source(comp: Script, caps: Script) -> List[Block]:
    """docs/components.md, from Components.FAMILIES / SLOTS / WORKSPACES / REGISTRY and
    Capabilities.TABLE: what a note can carry, the room each part takes, which panel runs
    a note, and what each part asks of the platform."""
    families, entries = comp.const("FAMILIES", {}), comp.const("REGISTRY", {})
    slots, workspaces, asks = comp.const("SLOTS", {}), comp.const("WORKSPACES", {}), caps.const("TABLE", {})
    if not (families and entries and slots and workspaces and asks):
        warn("could not parse Components.FAMILIES / SLOTS / WORKSPACES / REGISTRY or Capabilities.TABLE")
    label = {k: text(e, "label") for k, e in entries.items()}

    def component(key: str, e: Dict[str, Any]) -> List[str]:
        facts = []
        for field, word in (("needs", "needs"), ("provides", "gives"), ("requires", "brings"),
                            ("comes_with", "comes with")):
            vals = [label.get(v, v) if field in ("requires", "comes_with") else v for v in items(e, field)]
            if vals:
                facts.append(f"{word} {', '.join(vals)}")
        if items(e, "slots"):
            facts.append("takes the " + " and the ".join(items(e, "slots")))
        if items(e, "capabilities"):
            facts.append("asks for " + ", ".join(f"`{c}`" for c in items(e, "capabilities")))
        if text(e, "block"):
            facts.append(f"kept in `{text(e, 'block')}:`")
        return [f"- **{label[key]}** (`{key}`) - {md(text(e, 'blurb'))}"] + ([f"  - {'; '.join(facts)}"] if facts else [])

    blocks: List[Block] = [
        "What a note can carry. A note is a markdown file, and each block under `ghost:` in "
        "its frontmatter is a component attached to it. **New** in the notes list makes a "
        "note with nothing attached, **+** attaches a component and the × on its card takes "
        "it off again, and what a note does is read off what it has attached.",
        full_doc(comp.doc),
        f"Registry: `Components.REGISTRY` in {link(comp.rel)} "
        f"({len(entries)} components, {len(slots)} slots, {len(workspaces)} workspaces).",
        "## Slots",
        "Where a note has room for exactly one. Components that take the same slot are "
        "alternatives: **+** grays the second, and says which to detach.",
        table(["Slot", "What it is", "Taken by"],
              ([f"`{k}`", md(text(s, "blurb")), ", ".join(label[c] for c, e in entries.items() if k in items(e, "slots"))]
               for k, s in slots.items())),
        "## Workspaces",
        "The panels that run a note. Most components are a card on whichever panel is "
        "up; a few are an editor of their own and name the workspace that is. Where two "
        "attached components name one, a component another brings gives way to the one "
        "that brings it.",
        table(["Workspace", "Named by", "What it is"],
              ([f"**{text(w, 'label')}** (`{k}`)",
                ", ".join(label[c] for c, e in entries.items() if text(e, "workspace") == k) or "no component: the default",
                md(text(w, "blurb"))] for k, w in workspaces.items())),
        "## Components",
        "By family - the color a component's card, chip and marks are drawn in.",
    ]
    for fam, f in families.items():
        mine = [line for k, e in entries.items() if text(e, "family") == fam for line in component(k, e)]
        if mine:
            blocks += [f"### {text(f, 'label')}", mine]
    for k, e in entries.items():
        if text(e, "family") not in families:
            warn(f"Components.REGISTRY['{k}'] names a family FAMILIES does not have")
    blocks += [
        "## Capabilities",
        "What a component may ask of the platform. Each is possible somewhere or not at "
        "all, and **+** leaves out what is impossible here and grays what is not ready "
        "yet, with the reason; the same table is checked wherever a program is started. "
        "On a phone, a note is its text and nothing else.",
        table(["Capability", "What it is", "Possible on"],
              ([f"`{k}`", text(c, "label"), CAPABILITY_WHERE.get(text(c, "where"), text(c, "where"))]
               for k, c in asks.items())),
        f"Source: `Capabilities.TABLE` in {link(caps.rel)}",
    ]
    return blocks


def install_lines(row: Dict[str, Any]) -> List[str]:
    return [f"  - {PLATFORMS.get(p, p)}: `{hint}`" for p, hint in pairs(row, "install").items()]


def setup_source(deps: Script) -> List[Block]:
    """docs/setup.md, from Deps.FETCHED / MANAGED / TOOLS - the rows the Setup panel
    and `--deps` render: what each is for, its size, the machines it cannot be built on and why,
    and the install hints for what stays the machine's."""
    tables = {t: deps.const(t, []) for t in ("FETCHED", "MANAGED", "TOOLS")}
    for t, rows in tables.items():
        if not rows:
            warn(f"could not parse Deps.{t}")

    def rows_of(*names: str) -> List[str]:
        out = []
        for row in (r for t in names for r in tables[t]):
            name, used = text(row, "name"), text(row, "used_for")
            if not name or not used:
                warn(f"a Deps row has no name or used_for: {str(row)[:60]}")
            tags = [text(row, "size"), ", ".join(PLATFORMS.get(p, p) for p in items(row, "platforms"))]
            out.append(f"- {', '.join([f'**{name}**'] + [t for t in tags if t])} - {md(used)}")
            out += [f"  - Not on {MACHINES.get(m, m)}: {why}." for m, why in pairs(row, "unsupported").items()]
            out += install_lines(row)
        return out

    return [
        "Godot 4.7 is the only thing to install. Everything else Ghost Notes runs, it installs "
        "and keeps current itself, under its own data directory - never system-wide, and never "
        "into your own environments. uv, FFmpeg and Python download in the background the "
        "first time it opens; a feature's environment is built the first time that feature is "
        "used. While anything installs, a notice at the top of the screen says what and how far "
        "along, and the Setup panel (the ⚙ in the bottom-right row) lists every piece with "
        "its version, what it is for and, if it failed, why. With **keep up to date** ticked "
        "there, Ghost Notes looks for newer releases once a day.",
        "The same report, and an install, from a terminal:",
        ["```",
         "godot --headless --path . -- --deps             # what is installed, and where",
         "godot --headless --path . -- --provision        # install uv, FFmpeg and Python now",
         "godot --headless --path . -- --provision all    # ...and every feature's environment",
         "godot --headless --path . -- --provision update # bring everything up to date",
         "godot --headless --path . -- --provision mathlib # Lean and Mathlib, for a table show's proofs (~8 GB)",
         "```"],
        "## What Ghost Notes installs itself",
        rows_of("FETCHED", "MANAGED"),
        "## What stays the machine's",
        "A few programs are part of the system or keep their own logins, so they stay yours "
        "to install; the Setup panel shows the command for each.",
        rows_of("TOOLS"),
        "## Platforms",
        "Linux, macOS and Windows are all meant to work, and nothing needs a Unix shell: "
        "background programs are started directly, and where output has to be redirected "
        "Ghost Notes does it itself (through PowerShell on Windows). It is developed on Linux, "
        "so Windows and macOS are the least exercised - where something fails, the "
        "Setup panel is the first place to look. The machines an environment cannot "
        "be built on are named under it above. On a phone Ghost Notes downloads nothing.",
        f"Source: `Deps.FETCHED`, `Deps.MANAGED` and `Deps.TOOLS` in {link(deps.rel)}, "
        "installed by [src/platform/provisioner.gd](../src/platform/provisioner.gd). The panel and every program "
        "Ghost Notes starts ask the same resolver, so the panel cannot report a program "
        "present while a launch fails to find it.",
    ]


def agent_backends(script: Script, kind: str) -> List[Dict[str, Any]]:
    """A TextGen / ImageGen registry as one record per backend, in registry order: its key, label,
    blurb and class doc, the Deps row its CLI resolves through (the `Deps.has` in its class), and
    whether it takes Ghost Notes' own tools (`takes_tools` returning true)."""
    out = []
    for key, row in script.const("REGISTRY", {}).items():
        cls = text(row, "backend")
        c = script.classes.get(cls, Class("", 0, ""))
        dep = _first(c.body, r'Deps\.has\("(\w+)"\)') or ""
        if not dep:
            warn(f"{script.rel}: {cls} names no Deps row (Deps.has) - docs/agents.md cannot say what to install")
        if "label" not in row or "blurb" not in row:
            warn(f"{script.rel}: the row '{key}' has no label or blurb")
        out.append({"key": key, "label": text(row, "label", key), "blurb": text(row, "blurb"), "doc": c.doc,
                    "line": c.line, "dep": dep, "script": script, "kind": kind,
                    "tools": bool(re.search(r"func takes_tools\(\) -> bool:\s*\n\s*return true", c.body))})
    return out


def agents_source(text_gen: Script, image_gen: Script, assistant: Script, deps: Script) -> List[Block]:
    """docs/agents.md, from TextGen.REGISTRY, ImageGen.REGISTRY and AssistantBackends.REGISTRY - each
    backend's label, blurb and class doc - and the Deps.TOOLS row of every CLI they run, for the
    install lines. Nothing here names an agent: the table is whatever the registries hold."""
    writers, painters = agent_backends(text_gen, "writer"), agent_backends(image_gen, "painter")
    helpers = [{"key": k, "label": text(r, "label"), "dep": text(r, "dep")}
               for k, r in assistant.const("REGISTRY", {}).items()]
    tools = {text(r, "key"): r for r in deps.const("TOOLS", [])}
    clis = list(dict.fromkeys(a["dep"] for a in writers + painters + helpers if a["dep"]))
    for dep in clis:
        if dep not in tools:
            warn(f"an agent runs '{dep}', which no Deps.TOOLS row describes")

    def cli_name(dep: str) -> str:
        return text(tools.get(dep, {}), "name") or dep

    def role(group: List[Dict[str, Any]], dep: str) -> str:
        return ", ".join(a["label"] for a in group if a["dep"] == dep) or "-"

    def site(dep: str) -> str:
        return text(tools.get(dep, {}), "site")

    def backends(title: str, group: List[Dict[str, Any]], s: Script) -> List[Block]:
        out: List[Block] = [f"## {title} ({len(group)})",
                            f"`{s.class_name}.REGISTRY` in {link(s.rel)}. {_sentence(one_liner(s.doc, s.class_name))}"]
        for a in group:
            out += entry(f"`{a['key']}` - {a['label']}", a["blurb"] and f"_{md(a['blurb'])}_", a["doc"],
                         f"Runs the {cli_name(a['dep'])}. Source: {link(s.rel, a['line'])}", level=3,
                         missing=f"{s.rel}: the {a['kind']} '{a['key']}' has no doc comment")
        return out

    return [
        "Ghost Notes hands work to AI agents by role (`NoteAgents.ROLES`): a **writer** writes the "
        "words a show is made of, a **painter** paints its pictures, a **designer** designs the things "
        "it sets down, a **sound designer** designs what is heard and a **rigger** rigs a puppet - the "
        "writer also talks a note's words over in their Refine… - and the **assistant** takes a note "
        "left in the feedback console (the backtick key) and makes the fix in the copy of Ghost Notes "
        "it runs from.",
        "Every agent is a command-line tool you install yourself, and each keeps its own sign-in, "
        "which Ghost Notes never handles: it finds the tool, runs it only when you ask, and keeps "
        "what each run was sent and what it said beside the result. Install one or several. Until "
        "one is installed, a component that needs a writer or a painter is grayed in a note's **+**, "
        "its tooltip naming every agent that would do; the Setup panel (the ⚙ in the bottom-right "
        "row) lists each tool with the command that installs it.",
        "## Which tool does what",
        table(["Command-line tool", "Writer", "Painter", "Assistant", "Ghost Notes' own tools"],
              ([f"[{cli_name(d)}]({site(d)})" if site(d) else cli_name(d), role(writers, d), role(painters, d),
                role(helpers, d), "yes" if any(w["dep"] == d and w["tools"] for w in writers) else "-"]
               for d in clis), rule="|---|---|---|---|---|"),
        "A writer that takes **Ghost Notes' own tools** works in a loop: it calls a tool Ghost "
        "Notes serves while the app runs (build a thing, stand it on the table, photograph it), "
        "looks at what comes back and goes on (`AgentTools`). The card table's set dresser works "
        "that way when its writer can; any other writer is asked once and answers once.",
        "Where each is chosen: a note's **Agents** card, a row a role with its agent, model and "
        "reasoning effort, kept in the note's `agents:` block. It stands beside every component that "
        "hands a role work, or is added with **+**; a role a note never sets is its default. The "
        "assistant's row is every note's, kept for the app. What every agent is told is in "
        "[rules/](../rules), one Markdown file per job.",
        *backends("Writers", writers, text_gen),
        *backends("Painters", painters, image_gen),
        f"## The assistant ({len(helpers)})",
        f"`AssistantBackends.REGISTRY` in {link(assistant.rel)}. "
        f"{_sentence(one_liner(assistant.doc, 'AssistantBackends'))} It runs in the folder Ghost Notes "
        "runs from and edits it, so it is for working on Ghost Notes itself.",
        [f"- **{a['label']}** (`{a['key']}`)" for a in helpers],
        "## Installing one",
        [line for d in clis for line in [f"- **{cli_name(d)}**" + (f" - {site(d)}" if site(d) else "")]
         + install_lines(tools.get(d, {}))],
        f"Source: the registries above, and `Deps.TOOLS` in {link(deps.rel)}, which the "
        "Setup panel and every launch resolve through - see [setup.md](setup.md).",
    ]


def _sentence(text_: str) -> str:
    """[text_] with its first letter capitalized: a class one-liner begins lower case once its
    name is stripped ("TextGen - who writes the words")."""
    return text_[:1].upper() + text_[1:]


# ---------------------------------------------------------------------------
# The CLI page, and the flags the code reads
# ---------------------------------------------------------------------------

_FLAG_READ = r'(?:\.has\(|\.find\(|begins_with\(|_arg_value\([^,()]*,|==|!=)\s*"(--[a-z][a-z-]*)"'


def flags_read(code: str) -> set:
    """The flags [code] reads off a command line: a `"--flag"` handed to `.has(`, `.find(`,
    `begins_with(` or `_arg_value(args, ...)`, or compared with `==` / `!=`. A flag a script hands to
    another program sits in an array or an `append` and is not one - which is why no list of other
    programs' flags is kept here."""
    return set(re.findall(_FLAG_READ, code))


def scan_flags() -> Dict[str, List[str]]:
    """Every flag the GDScript reads, mapped to the scripts that read it. THE CONTROL, run first:
    each way of reading one must be found, and a flag passed on must not."""
    control("flags_read", flags_read('args.has("--a"); _arg_value(args, "--b"); a == "--c"; x.find("--d")\n'
                                     'args.append("--e"); var argv := ["--f", path]') == {"--a", "--b", "--c", "--d"})
    found: Dict[str, List[str]] = {}
    for path in sorted(SCRIPTS.rglob("*.gd")):
        for flag in flags_read(code_of(script_at(path).text)):
            found.setdefault(flag, []).append(path.relative_to(ROOT).as_posix())
    return found


def cli_source(found: Dict[str, List[str]]) -> List[Block]:
    documented = {f for f, _, _, _ in CLI_FLAGS}
    undocumented = sorted(set(found) - documented - GODOT_FLAGS)
    for flag in undocumented:
        warn(f"CLI flag {flag} ({', '.join(found[flag])}) missing from CLI_FLAGS in docs.py")
    for flag in sorted(documented - set(found)):
        warn(f"CLI_FLAGS documents {flag} but nothing in the source reads it")
    blocks: List[Block] = [
        "Ghost's own flags follow the Godot separator: "
        "`godot --path . -- <ghost flags>`. Any of "
        "`--audio` / `--scene` / `--storyboard` boots straight into a song, and "
        "`--note` into a note, past the notes list. Flags marked _internal_ are passed "
        "between ghost's own processes (exporter, bake runner, mask render); "
        "you rarely type them.",
        table("| Flag | Argument | Description | |",
              ([f"`{flag}`", f"`{arg}`" if arg else "", desc, "_internal_" if internal else ""]
               for flag, arg, desc, internal in CLI_FLAGS if flag in found)),
    ]
    if undocumented:
        blocks.append("**Undocumented flags found in the source** (add them to `CLI_FLAGS` in `docs.py`): "
                      + ", ".join(f"`{f}`" for f in undocumented))
    return blocks


# ---------------------------------------------------------------------------
# How the show is made
# ---------------------------------------------------------------------------

ADD_A_SCENE = """\
```gdscript
extends GhostScene

func build_params(rng: RandomNumberGenerator) -> Dictionary:
    return {"count": rng.randi_range(6, 24), "hue": rng.randf()}

func update(f: AudioFeatures, delta: float) -> void:
    tick(f, delta)            # advance organic motion (speed-scaled by behavior)
    drift_view(f)             # optional whole-scene camera drift (gated by behavior)
    queue_redraw()

func _draw() -> void:
    begin_draw()              # push the view transform; draw around (0, 0) = center
    for i in int(params.count):
        var p := Vector2(0, -200 + i * 20)
        p += Vector2(wobble("dot", i), 0) * 40   # per-element drift (fluid only)
        draw_circle(p, 6, Color.from_hsv(params.hue, 0.7, 1.0))
```

Register it in `SceneRoster.SCENES` - `{"path": "res://src/legacy/scenes/my_scene.gd",
"behavior": "fluid"}`, by path and never a preload - more than once with different behaviors to keep several looks. A oneshot
sets `lifecycle = "oneshot"` in `build_params` and returns `true` from `finished()`. Weather and
atmosphere are layers, composed the way forces are:

```gdscript
func build_params(rng):
    framing = "field"
    add_layer("bed", rng, {"hue": 0.6})      # a color wash behind everything
    add_layer("snow", rng, {"count": 100})   # falling flakes over it
    return {}

func update(f, delta):
    tick(f, delta); update_layers(f, delta); queue_redraw()

func _draw():
    begin_draw(); draw_layers()               # or draw_layers("back") ... geometry ... draw_layers("front")
```

Set `render_kind` in `build_params` so the scene is typed (`canvas` is the default). For real 3D,
extend `Scene3D` instead: a `lens`, `add_body(...)` / `add_plane(...)` and a depth-sorted
`render_world()`. The scene's own leading `##` doc comment is its entry in
[scenes.md](scenes.md) - run `python docs.py`.
"""


# ---------------------------------------------------------------------------
# The index, the structure page and the README's blocks
# ---------------------------------------------------------------------------


def _counted(count: str) -> str:
    return f" ({count})" if count else ""


def index_page(scenes: Dict[str, Scene], features: List[Tuple[str, str, str, str]], subsystems: List[Tuple[str, str,
        str]]) -> str:
    blocks: List[Block] = [
        "Generated from the source of record (doc comments, registries, the scene roster) by [docs.py](../docs.py). The "
        "[README](../README.md) says what Ghost Notes is and how to run it, [design.md](design.md) the rules it is built by, and "
        "the [roadmap](../next/roadmap.md) where each part stands and what comes next. Regenerate with `python docs.py`.",
        "## Feature registries",
        [f"- [{title}]({slug}.md){_counted(count)} - {desc}" for slug, title, count, desc in features],
        "## Subsystems",
        [f"- [{title}]({_docs_relative(path)}) - {desc}" for title, path, desc in subsystems],
        "## Directory layout",
        layout_block("../"),
        "## Script map",
        "One folder under `src/` a group, bottom first: a script names scripts in its own folder and in the folders above its own "
        "in this list. Each line is the script's header's first sentence; [structure.md](structure.md) is the same stack with what "
        "each folder names and what still points up.",
    ]
    for folder, title, desc in FOLDERS:
        blocks += [f"### `{folder}/` - {title}", desc]
        if folder != "legacy/scenes":
            blocks.append([f"- [`{s.name}.gd`](../{s.rel}) **{s.class_name or s.name}** - {summary(s.doc)}"
                           for s in sorted(folder_scripts(folder), key=lambda s: s.name)])
    blocks.append(f"Scene scripts ({len(scenes)}) are cataloged separately in [scenes.md](scenes.md).")
    return page("Ghost Notes docs index", blocks)


def structure_source(edges: Dict[str, set], boot: Dict[str, Tuple[int, int]]) -> List[Block]:
    """docs/structure.md: the stack, what each folder names, what still points up, and what a launch compiles."""
    rank = {folder: i for i, (folder, _t, _d) in enumerate(FOLDERS)}
    names: Dict[str, set] = {folder: set() for folder in rank}
    inside = down = 0
    for a, bs in edges.items():
        for b in bs:
            fa, fb = a.rsplit("/", 1)[0], b.rsplit("/", 1)[0]
            if fa == fb:
                inside += 1
            elif rank[fb] < rank[fa]:
                down += 1
                names[fa].add(fb)
    up = sum(len(pairs_) for _p, _f, pairs_ in UPWARD)
    blocks: List[Block] = [
        "`src/` is one level of folders, and the folders are a STACK. A script names "
        "scripts in its own folder and in the folders below it, and nothing above: what a "
        "part reads from higher up is handed to it. So the folders a change can reach are "
        "the ones above the folder it is in, and a folder near the bottom can be read "
        "without knowing anything over it.",
        "Written from `FOLDERS` and `UPWARD` in [docs.py](../docs.py), which holds the code "
        "to both at every `python docs.py --check`: a new reference that points up fails, "
        "and so does a listed one that is gone.",
        f"Between scripts today: {inside} references inside a folder, {down} down the "
        f"stack, {up} up it.",
        "Where the code is: " + ", ".join(f"`{f}/` {folder_lines(f)[1]:,} lines" for f in ("legacy/scenes", "world"))
        + f", `data/` {sum(p.read_text().count(chr(10)) for p in (ROOT / 'data').rglob('*.json')):,} lines of JSON.",
        "## The stack, top first",
        table(["folder", "what it is", "scripts", "names"],
              ([f"`{folder}/`", title, len(folder_scripts(folder)),
                ", ".join(f"`{n}`" for n in sorted(names[folder], key=lambda n: -rank[n])) or "nothing"]
               for folder, title, _desc in reversed(FOLDERS))),
        "## The folders, bottom first",
    ]
    for folder, title, desc in FOLDERS:
        blocks += [f"### `{folder}/` - {title}", desc]
        if folder != "legacy/scenes":
            blocks.append(", ".join(f"[`{s.name}`](../{s.rel})" for s in folder_scripts(folder)))
    blocks.append("## What still points up")
    if not UPWARD:
        blocks.append("Nothing. Every reference between scripts stays in its folder or points down, "
                      "and `python docs.py --check` fails the first one that does not.")
    else:
        blocks.append(f"{up} references, in {len(UPWARD)} patterns. Each row is a script naming one "
                      "above it; a pattern's rows go when its fix lands.")
    for pattern, fix, pairs_ in UPWARD:
        blocks += [f"### {pattern} ({len(pairs_)})", f"The fix: {fix}.", [f"- `{a}` names `{b}`" for a, b in pairs_]]
    blocks += [
        "## What a launch compiles",
        "Godot compiles a script with every script it names by class or preload, wherever in it that is, so before "
        "anything shows a launch compiles the autoloads and what it builds, and all they name. What is opened later "
        "is loaded by path when it opens (the launches: `BOOT` in [docs.py](../docs.py)).",
        table(["launch", "builds", "scripts", "lines"],
              ([launch, ", ".join(f"`{k}`" for k in start), boot[launch][0], f"{boot[launch][1]:,}"]
               for launch, start in BOOT)),
    ]
    return blocks


def _shape_rows(shape: Any, path: str, out: List[List[str]], named: Callable[[str], Any] = lambda _: None) -> None:
    """The rows of [param shape]'s table on docs/data.md, each `[field, type, required, what it is]`, nested fields by their path
    (`filters.*.label`: each row of the map `filters`). A shape or its fields written as another constant's name is that constant
    ([named])."""
    shape = named(shape) if isinstance(shape, str) else shape
    if not isinstance(shape, dict):
        return
    t = str(shape.get("type", ""))
    if t in ("record", "one_of"):
        variants = shape.get("shapes", {}) if t == "one_of" else {"": shape}
        for name, variant in variants.items():
            variant = named(variant) if isinstance(variant, str) else variant
            if not isinstance(variant, dict):
                continue
            fields = variant.get("fields")
            fields = named(fields) if isinstance(fields, str) else fields
            for k, row in (fields or {}).items():
                row = named(row) if isinstance(row, str) else row
                if not isinstance(row, dict):
                    continue
                at = f"{path}.{k}" if path else k
                kind = str(row.get("type", "any"))
                if row.get("to"):
                    kind += f" of {row['to']}"
                if isinstance(row.get("options"), list):
                    kind += ": " + ", ".join(str(o) for o in row["options"])
                of = named(row["of"]) if isinstance(row.get("of"), str) else row.get("of")
                if isinstance(of, dict):
                    kind += f" of {of.get('type', 'any')}"
                out.append([f"`{at}`" + (f" ({shape.get('by')} `{name}`)" if name else ""), kind,
                            "yes" if row.get("required") else "", str(row.get("blurb", ""))])
                _shape_rows(row, at, out, named)
    elif shape.get("of"):
        _shape_rows(shape["of"], (path + ".*") if t == "map" else (path + "[]"), out, named)


def _constant(name: str, script: Any) -> Any:
    """The constant [param name] is, as [param script] writes it: its own (`NAME`) or another class's (`Class.NAME`); else
    None."""
    from autodoc.gd import class_index
    m = re.fullmatch(r"(?:(\w+)\.)?([A-Z_][A-Z0-9_]*)", name)
    owner = None if m is None else class_index().get(m.group(1)) if m.group(1) else script
    return owner.const(m.group(2), None) if owner is not None else None


def data_source() -> List[Block]:
    """docs/data.md: every kind of data the one loader reads (`Data.KINDS`, src/core/data.gd), each from its schema: where its
    files are, why it is data, and every field."""
    from autodoc.gd import script_at
    data = script_at(SCRIPTS / "core" / "data.gd")
    kinds = data.const("KINDS", {}) or {}
    blocks: List[Block] = [
        "Every file under `data/` is of a kind, and each kind has one schema: the `SCHEMA` constant of the script beside the engine "
        "that reads it. `Data.read` parses a file once, drops every `//` note, checks it, lays in its defaults and hands it back "
        "read-only; `Data.problems()` says what is wrong with every file (tests/core/data_unit.gd). The rules every data file "
        "follows are on [design.md](design.md) (the contract, \"Data describes things; code describes behavior\" and those after "
        "it).",
        table(["kind", "where", "why", "schema"],
              ([f"[`{k}`](#{k})", f"`{(v.get('dir') or v.get('file', '')).replace('res://', '')}`", v.get("why", ""),
                link(str(v.get("schema", "")).replace("res://", ""))] for k, v in kinds.items())),
    ]
    for kind, v in kinds.items():
        rel = str(v.get("schema", "")).replace("res://", "")
        name = str(v.get("constant", "SCHEMA"))
        script = script_at(ROOT / rel) if (ROOT / rel).exists() else None
        shape = script.const(name, None) if script is not None else None
        if not isinstance(shape, dict):
            warn(f"src/core/data.gd: kind {kind} names {rel}, which holds no {name} docs.py can read")
            continue
        rows: List[List[str]] = []
        _shape_rows(shape, "", rows, lambda n, s=script: _constant(n, s))
        blocks += [f"## {kind}", f"`{(v.get('dir') or v.get('file', '')).replace('res://', '')}`, {v.get('why', '')}; its "
                   f"schema is {link(rel)}'s `{name}`.", table(["field", "type", "required", "what it is"], rows)]
    return blocks


# The most lines the core holds: read whole in an afternoon (next/small_core.md, "Readable").
CORE_LINES = 5000


def core_source() -> List[Block]:
    """docs/core.md: the core on one page - each script of `src/core/` with its header and the functions it offers, and its
    lines against CORE_LINES."""
    scripts = folder_scripts("core")
    counts = {s.name: s.text.count("\n") for s in scripts}
    total = sum(counts.values())
    blocks: List[Block] = [
        "`src/core/` is the bottom of the stack: it names nothing above it, so it is read without knowing anything else. "
        "Everything else is data, a facet's one implementation, or a named primitive built on it "
        "([next/small_core.md](../next/small_core.md)).",
        f"{len(scripts)} scripts, {total:,} lines; the aim is under {CORE_LINES:,}"
        + ("." if total <= CORE_LINES else f", {total - CORE_LINES:,} over it."),
        table(["script", "lines", "what it is"],
              ([f"[`{s.class_name or s.name}`](#{(s.class_name or s.name).lower()})", counts[s.name],
                one_liner(s.doc, s.class_name or "")] for s in scripts)),
    ]
    for s in scripts:
        offered = [m.group(1) for m in re.finditer(r"^(?:static )?func ([a-z]\w*)\(", s.text, re.M)]
        blocks += [f"## {s.class_name or s.name}", f"[`{s.rel}`](../{s.rel}), {counts[s.name]} lines.", full_doc(s.doc)]
        if offered:
            blocks.append("Offers " + ", ".join(f"`{n}`" for n in offered) + ".")
    return blocks


def _reprefix(desc: str) -> str:
    """Rebase repo-root-relative markdown links for use inside docs/."""
    return re.sub(r"\]\((?!https?:|/|#|\.\.?/)([^)]+)\)", lambda m: f"](../{m.group(1)})", desc)


def _docs_relative(path: str) -> str:
    """A repo-relative path as docs/index.md links it."""
    return path[len("docs/"):] if path.startswith("docs/") else f"../{path}"


def layout_block(link_prefix: str = "") -> List[str]:
    """The top-level layout as a list, each entry linked where it is in the repository (a
    git-ignored runtime folder is not, since it is not there to link to). `link_prefix` rebases
    the links for a page outside the root (`../` from docs/). Folders first, then files, each by name."""
    out = []
    for name, desc in sorted(TOP_LEVEL, key=lambda t: (not t[0].endswith("/"), t[0].lower())):
        label = f"`{name}`" if "git-ignored" in desc else f"[`{name}`]({link_prefix}{name})"
        out.append(f"- **{label}** - {_reprefix(desc) if link_prefix else desc}")
    return out


def readme_blocks(features: List[Tuple[str, str, str, str]], subsystems: List[Tuple[str, str, str]]) -> Dict[str, str]:
    """The README's AUTODOC blocks: the registry pages, the standalone ones, the top-level layout."""
    return {
        "FEATURES": "\n".join(
            ["Ghost Notes is built from registries. Each page below is generated from one, listing "
             "every entry and where it lives; [docs/index.md](docs/index.md) is the whole map.", ""]
            + [f"- [{title}](docs/{slug}.md){_counted(count)} - {desc}" for slug, title, count, desc in features]),
        "SUBSYSTEMS": "\n".join(["Documented outside the registry pages.", ""]
                                + [f"- [{title}]({path}) - {desc}" for title, path, desc in subsystems]),
        "LAYOUT": "Top-level layout; every script is in [docs/index.md](docs/index.md).\n\n"
                  + "\n".join(layout_block()),
    }


def _sort_roadmap() -> None:
    """Keep next/roadmap.md's open items above its closed ones, as praxis/docs.py keeps its own:
    each group sorted by length, open shortest first, closed longest first. Stable, so items of
    equal length keep their order; idempotent."""
    path = ROOT / "next" / "roadmap.md"
    if not path.exists():
        return
    text_ = path.read_text()
    first = re.search(r"^- \[[ xX]\] ", text_, re.M)
    if not first:
        return
    preamble, body = text_[:first.start()], text_[first.start():]
    starts = [m.start() for m in re.finditer(r"^- \[[ xX]\] ", body, re.M)] + [len(body)]
    blocks = [body[s:e].rstrip("\n") for s, e in zip(starts, starts[1:])]
    opens = sorted((b for b in blocks if b.startswith("- [ ] ")), key=len)
    closed = sorted((b for b in blocks if re.match(r"- \[[xX]\] ", b)), key=len, reverse=True)
    _write_if_changed(path, preamble.rstrip("\n") + "\n\n" + "\n\n".join(opens + closed) + "\n")


def shelves_source(classes: Dict[str, Script]) -> List[Block]:
    """Every shelf a section puts on the Dex: each `ShelfSection` (found by what it extends) with a `SHELVES`."""

    def derives(sc: Script, base: str) -> bool:
        seen = set()
        while sc is not None and sc.extends and sc.extends not in seen:
            if sc.extends == base:
                return True
            seen.add(sc.extends)
            sc = classes.get(sc.extends)
        return False

    rows = []
    for name, sc in sorted(classes.items(), key=lambda kv: kv[1].rel):
        if derives(sc, "ShelfSection"):
            for row in sc.const("SHELVES", []) or []:
                rows.append([f"[{name}](../{sc.rel})", text(row, "label"), md(text(row, "tip"))])
    if not rows:
        warn("no ShelfSection puts a shelf on the Dex (SHELVES)")
    return [table(["Section", "Shelf", "What it holds"], rows)]


DESIGN = ROOT / "scripts" / "autodoc" / "design.json"


def held_by(h: str) -> str:
    """What holds a rule, as the design page names it: a docs.py check or rule, or a test."""
    if h.startswith("rule:"):
        return f"docs.py's `{h[5:]}` rule"
    if "/" in h:
        return f"[{h.rsplit('/', 1)[-1]}](../{h})"
    return f"docs.py's `{h}`"


def design_source(classes: Dict[str, Script]) -> List[Block]:
    """docs/design.md: the principles and the contract (scripts/autodoc/design.json), each rule with why, its detail, the parts
    that own it and what holds it (one nothing holds yet says so); then each part's rules and where each area of the code lives,
    with its traps, by name."""
    d = json.loads(DESIGN.read_text())
    out: List[Block] = []
    for title, key, numbered in (("Principles", "principles", True), ("The contract", "contract", True),
                                 ("Rules by part", "parts", False), ("Where things live", "areas", False)):
        out.append(f"## {title}")
        for i, r in enumerate(d.get(key, []), start=1):
            owners = ", ".join(f"[`{o}`](../{classes[o].rel})" for o in r.get("owners", []) if o in classes)
            held = ", ".join(held_by(h) for h in r.get("held", []))
            out += [f"### {i}. {r['rule']}" if numbered else f"### {r['rule']}", md(r["why"])]
            if r.get("detail"):
                out.append(md(r["detail"]))
            if numbered:
                out.append((f"Owned by {owners}. " if owners else "")
                           + (f"Held by {held}." if held else "Held by nothing yet: review keeps it."))
            elif owners or held:
                out.append((f"Owned by {owners}. " if owners else "") + (f"Held by {held}." if held else ""))
    return out
