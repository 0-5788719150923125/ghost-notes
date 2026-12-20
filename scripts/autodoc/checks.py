"""The repository's checks, each run after its control: the pattern rules, the stack, the launches' sizes, the fields, the user
folder and the framework contract."""

from __future__ import annotations

import ast
import json
import re
from fnmatch import fnmatch
from pathlib import Path
from typing import Any, Callable, Dict, Iterable, List, NamedTuple, Optional, Tuple

from autodoc import types
from autodoc.base import (CHECK, ROOT, SCRIPTS, _write_if_changed, control, folder_of,
                           scene_scripts, script_paths, stack_folders, warn)
from autodoc.maps import BOOT, FOLDERS, FRAME_HOOKS, HANDED, HANDED_CARDS, HOT_PATH, UPWARD
from autodoc.gd import autoloads, code_of, const, find, format_definitions, format_parts, pairs, part_rows, row_class, script_at, text
from autodoc import words

class Rule(NamedTuple):
    """A pattern the code must never hold, or with [require], one it must. [say] is the warning,
    formatted with `{file}`, `{line}`, `{hit}` (the pattern's group, else its match) and `{text}`
    (the line); a warning said twice is said once."""

    name: str
    files: Tuple[str, ...]  # globs from the root
    pattern: str
    say: str
    planted: Tuple[Tuple[str, str, int], ...]  # (a file's name, its text, how many warnings it must give)
    kinds: Tuple[str, ...] = (".gd",)  # the file suffixes looked in
    skip: Tuple[str, ...] = ()  # file names or paths (globs) left out
    require: bool = False  # the pattern must be found in each file, over its whole text
    comments: bool = False  # look in comments too (a path a doc comment names must be real)
    allow: str = ""  # a line matching this is never a hit
    when: Optional[Callable[[re.Match, str], bool]] = None  # (match, the file's code): a hit only if true


# A comment, by file kind: a resource's or a config file's is a whole line from `;`.
COMMENT_MARKS = {".gd": "#", ".gdshader": "//", ".gdshaderinc": "//"}

# A file is named by its `res://` path, never a `uid://`.
UID_OVERRIDE = "text_editor/behavior/files/drop_preload_resources_as_uid=false"

RULES: List[Rule] = [
    # Nothing but settings.gd touches the config file: one owner, `Settings`, so a control is persistent by
    # binding and two processes (an export renders in a second one) never clobber each other. Mask sessions are
    # per-video files under masks/, not the app's settings.
    Rule("settings owner", ("src/**/*",), r'ConfigFile\.new\(\)|"user://ghost\.cfg"',
         "{file}: writes user://ghost.cfg directly - settings belong to Settings (src/platform/settings.gd), "
         "which owns the file, the debounce and the flushing",
         (("a.gd", "var c := ConfigFile.new()", 1), ("a.gd", "# ConfigFile.new() was here\nSettings.bind(x)", 0)),
         skip=("settings.gd", "*mask*")),
    # One list of what is made for a note: a card hands the Pipeline card a section and draws
    # no ⟳ of its own. A source's ⟳ on the Actor card lists a link again and makes nothing.
    Rule("one pipeline", ("src/**/*",), r'\.text\s*=\s*"⟳"',
         "{file}: draws a ⟳ of its own ({text}) - what is made for a note is a row of its Pipeline card: a card answers "
         "pipeline() with a PipelineSection (src/note/pipeline_section.gd)",
         (("a.gd", '\tredo.text = "⟳"', 1), ("a.gd", '\t## redo.text = "⟳"\n\tback.text = "‹"', 0)),
         skip=("pipeline_card.gd", "actor_source_list.gd")),
    # Nothing on a card scrolls of its own: it would take the wheel from the panel as the pointer crosses it. What
    # is left out is the panel's one scroll, what stands in a window of its own, and what is on no card;
    # Masking's Markers are pinned under the scroll, so nothing else would scroll them.
    Rule("one scroll", ("src/**/*",), r"\b(?:ScrollContainer|TextEdit|CodeEdit|ItemList|Tree)\.new\(\)",
         "{file}: makes a {hit} - nothing on a side panel's card scrolls of its own: a list grows with its rows in the "
         "panel's one scroll, and words too long for a line are a TextField (src/ui/text_field.gd), their first lines and "
         "a click from a window. In a window of its own, or on no card, add it to this rule's skip",
         (("a.gd", "\tvar box := TextEdit.new()", 1), ("a.gd", "\tvar list := ScrollContainer.new()", 1),
          ("a.gd", "\tvar t := SceneTree.new()\n\tvar f := TextField.new()", 0)),
         skip=("side_panel.gd", "text_field.gd", "script_writer.gd", "copy_editor.gd", "reading_cast.gd", "reader_browser.gd",
             "voice_fishing.gd",
             "mask_editor.gd",
               "storyboard_editor.gd", "timeline_dock.gd", "source_window.gd", "made_text.gd",
                   "mark_palette.gd", "design_window.gd",
                   "history_window.gd", "backup_window.gd", "note_grid.gd", "assistant.gd", "dex_window.gd", "prop_refine.gd",
                       "text_refine.gd",
                       "delivery_lab.gd", "picture_window.gd", "reference_editor.gd", "console.gd",
                           "figure_viewer.gd", "phone_inside.gd", "phone_link.gd")),
    # Films hooks its pump to the frame as a cut starts: a window cut is an ffmpeg child, and something with a frame must
    # notice it exit and promote its output out of the `.part` name (tests/format/film_clock_check.gd sees one land unpumped).
    Rule("films pumped", ("src/format/films.gd",), r"_jobs\[\w+\] = pid\s+_hook\(true\)",
         "{file} never hooks its pump to the frame as a cut starts - a finished window cut will never be promoted, and film "
         "will appear once per session at most",
         (("films.gd", "\t_jobs[dest] = pid\n\t_tell()", 1), ("films.gd", "\t_jobs[dest] = pid\n\t_hook(true)", 0)),
         require=True),
    # Every panel control the mask editor syncs is built. Its panel is three lists that must agree: a member,
    # the line in _build_panel that makes it, the line in _refresh_panel_inner that writes it back. A build line
    # dropped leaves the member null and every refresh throws; a runtime error only prints, so only this sees it.
    Rule("panel controls", ("src/*/mask_editor.gd",), r"\b(_\w+)\.set_(?:value|pressed)_no_signal\(",
         "{file}: {hit} is written by _refresh_panel_inner but never built - the panel will throw on every refresh",
         (("e.gd", "var _a\nfunc r():\n\t_a.set_value_no_signal(1)", 1),
          ("e.gd", "func b():\n\t_a = HSlider.new()\nfunc r():\n\t_a.set_value_no_signal(1)", 0)),
         when=lambda m, code: not re.search(rf"^\s*{re.escape(m.group(1))} = ", code, re.M)),
    # A script path written anywhere names a script that exists. A class name is global, so a moved script breaks
    # nothing the compiler sees, but a `load("res://src/...")` from a string, a `--script` argument, a registry
    # row naming its script by path, or a test reading a source as text breaks when it runs. Doc comments
    # count; next/'s notes are allowed to remember a file that is gone. The test cache's self-test and this tool's own controls
    # name paths no checkout has.
    Rule("paths", ("project.godot", "README.md", "src/**/*", "tests/**/*", "rules/**/*",
                   "shaders/**/*", "scenes/**/*", "hosts/**/*", "scripts/**/*"),
         r"(?<![\w/])(?:res://)?((?:src|tests)/[a-z_0-9]+(?:/[a-z_0-9]+)*\.gd)\b",
         "{file} names {hit}, which does not exist",
         (("a.gd", 'load("res://src/platform/no_such_script.gd")', 1),
          ("a.gd", "src/platform/settings.gd and res://src/show/director.gd", 0)),
         kinds=(".gd", ".tscn", ".godot", ".cfg", ".py", ".sh", ".md", ".yaml", ".yml", ".gdshader", ".gdshaderinc"),
         skip=("*__pycache__*", "scripts/test_cache.py", "scripts/autodoc/*"), comments=True, when=lambda m,
             _code: not (ROOT / m.group(1)).exists()),
    # A file is named by its `res://` path, never a `uid://`. The `.uid` files are gitignored (each checkout mints
    # its own), so a `uid://` naming another file resolves only in the checkout that wrote it. The editor
    # writes one when a file is dropped into the script editor (unless UID_OVERRIDE is kept) and when it saves
    # a scene that references another file. A scene's own header names itself.
    Rule("no uids", ("project.godot", "export_presets.cfg", "src/**/*", "tests/**/*", "scenes/**/*", "shaders/**/*",
                     "fonts/**/*", "data/**/*"), r"uid://\w*",
         "{file}:{line} names a file by {hit}: name it by its res:// path (the .uid files are gitignored, so a "
         "UID holds in one checkout only)",
         (("a.gd", 'const A := preload("uid://b1x")', 1),
          ("a.tscn", '[ext_resource type="Script" uid="uid://b1x" path="res://a.gd" id="1"]', 1),
          ("a.tscn", '[gd_scene format=3 uid="uid://b1x"]', 0), ("a.gd", '# never preload("uid://b1x")', 0)),
         kinds=(".gd", ".tscn", ".tres", ".godot", ".cfg", ".gdshader", ".gdshaderinc"),
         allow=r"^\[gd_(?:scene|resource)\b"),
    Rule("uid override", ("project.godot",),
         r"^\[editor_overrides\]\n(?:[^\[\n].*\n|\n)*?" + re.escape(UID_OVERRIDE) + "$",
         f"{{file}}: [editor_overrides] must keep {UID_OVERRIDE}, or a file dropped into the script editor is "
         "preloaded by a UID only this checkout knows",
         (("project.godot", "[editor_overrides]\n\n" + UID_OVERRIDE + "\n", 0),
          ("project.godot", "[editor_overrides]\n\n[x]\n" + UID_OVERRIDE + "\n", 1)),
         kinds=(".godot",), require=True, comments=True),
    # Every heard thing is a track on the one mixer (next/small_core.md, step 6): a player of the show's sound, of what it makes
    # as it plays or of what a card plays alone is made by Mixer on its track's bus, and every bus and bus effect is the mixer's
    # graph. Masking's editor plays its clip on players of its own.
    Rule("one mixer", ("src/**/*",),
         r"\b(AudioStreamPlayer(?:2D|3D)?\.new|AudioStreamGenerator\.new|AudioServer\.(?:add_bus|set_bus_name|add_bus_effect))\(",
         "{file}: calls {hit}() - every heard thing is a track on the one mixer: Mixer.player, Mixer.generator, and its graph "
         "(src/audio/mixer.gd)",
         (("a.gd", "\tvar p := AudioStreamPlayer.new()", 1), ("a.gd", "\tAudioServer.add_bus_effect(0, fx)", 1),
          ("a.gd", "\tvar p := Mixer.player(&\"alone\", self)\n\t# AudioStreamPlayer.new() was here", 0)),
         skip=("mixer.gd", "mask_*.gd")),
]


def rule_hits(rule: Rule, name: str, text_: str) -> List[str]:
    """What [rule] says of one file, [name] standing for its kind and its place in a warning."""
    suffix = Path(name).suffix
    if rule.comments:
        code = text_
    elif suffix in COMMENT_MARKS:
        code = code_of(text_, COMMENT_MARKS[suffix])
    else:
        code = re.sub(r"(?m)^[ \t]*;.*$", "", text_)
    if rule.require:
        return [] if re.search(rule.pattern, code, re.M) else [rule.say.format(file=name, line=0, hit="", text="")]
    out: List[str] = []
    for m in re.finditer(rule.pattern, code, re.M):
        start, end = code.rfind("\n", 0, m.start()) + 1, code.find("\n", m.start())
        line = code[start:end if end >= 0 else len(code)]
        if (rule.allow and re.search(rule.allow, line)) or (rule.when and not rule.when(m, code)):
            continue
        said = rule.say.format(file=name, line=code.count("\n", 0, start) + 1, hit=m.group(m.lastindex or 0),
                               text=line.strip())
        if said not in out:
            out.append(said)
    return out


def check_rules() -> None:
    """Every rule of `RULES` over the files it reads, after its control."""
    for rule in RULES:
        control(f"rule '{rule.name}'", all(len(rule_hits(rule, n, t)) == k for n, t, k in rule.planted))
        files = sorted({p for g in rule.files for p in ROOT.glob(g) if p.is_file() and p.suffix in rule.kinds
                        and not any(fnmatch(p.name, s) or fnmatch(p.relative_to(ROOT).as_posix(), s)
                                    for s in rule.skip)})
        if not files:
            warn(f"rule '{rule.name}' reads {', '.join(rule.files)}, which name no file")
        for p in files:
            try:
                text_ = p.read_text()
            except (UnicodeDecodeError, FileNotFoundError):
                # (a boot probe's private copy, tests/_probe_<pid>.tscn, goes as its run ends)
                continue
            for said in rule_hits(rule, p.relative_to(ROOT).as_posix(), text_):
                warn(said)


def _references(loads: bool = True) -> Dict[str, set]:
    """{script: the scripts it names}, each as `folder/name`: a class name or an autoload's
    name in its code, or a `preload` / `load` of a script's path. Without [loads], only what
    compiles with it: a `load` runs when it is reached."""
    paths = script_paths()
    key = lambda p: f"{folder_of(p)}/{p.stem}"  # noqa: E731
    text_ = {key(p): script_at(p).text for p in paths}
    by_res = {p.relative_to(ROOT).as_posix(): key(p) for p in paths}
    named = {name: by_res[rel] for name, rel in autoloads().items() if rel in by_res}
    for k, t in text_.items():
        m = re.search(r"^class_name\s+(\w+)", t, re.M)
        if m:
            named[m.group(1)] = k
    edges: Dict[str, set] = {k: set() for k in text_}
    for k, t in text_.items():
        for m in re.finditer(r"\b[A-Z][A-Za-z0-9_]*\b", code_of(t, strings=False)):
            edges[k].add(named.get(m.group(0), k))
        for m in re.finditer(r'(?:pre)?load\(\s*"res://(src/[\w/]+\.gd)"' if loads else
                             r'\bpreload\(\s*"res://(src/[\w/]+\.gd)"', t):
            edges[k].add(by_res.get(m.group(1), k))
        edges[k].discard(k)
    return edges


def _upward(edges: Dict[str, set], order: List[str]) -> List[Tuple[str, str]]:
    """The references that point up the stack: (script, the script above it that it names)."""
    rank = {folder: i for i, folder in enumerate(order)}
    return [(a, b) for a in sorted(edges) for b in sorted(edges[a])
            if a.rsplit("/", 1)[0] in rank and b.rsplit("/", 1)[0] in rank and rank[b.rsplit("/", 1)[0]] > rank[a.rsplit("/",
                    1)[0]]]


def _structure_problems(edges: Dict[str, set], order: List[str], listed: List[Tuple[str, str]]) -> List[str]:
    """What is wrong between the code and the stack. Pure, so its control can be run on a
    made-up graph: see `check_structure`."""
    up = _upward(edges, order)
    out = [f"src/{a}.gd names src/{b}.gd, which is ABOVE it: src/ is a stack, and a script names its own folder "
           "and the ones below. Hand it what it reads - do not add a row to UPWARD"
           for a, b in up if (a, b) not in listed]
    out += [f"docs.py UPWARD lists {a} -> {b}, which is no longer in the code: delete its row (the list only shrinks)"
            for a, b in listed if (a, b) not in up]
    if len(set(listed)) != len(listed):
        out.append("docs.py UPWARD lists a pair twice")
    return out


def _handed_problems(edges: Dict[str, set], handed: Dict[str, List[str]], cards: Iterable[str] = ()) -> List[str]:
    """The scripts a show mounts that name what they are handed (HANDED), but for [param cards]. Pure, for the control."""
    return [f"src/{a}.gd names src/{b}.gd: a part a show mounts reads the show through its `feed` ([ShowFeed]) "
            "- hand it what it needs there (docs.py HANDED)"
            for a in sorted(edges) if a not in cards for b in sorted(edges[a]) if a.rsplit("/", 1)[0] in handed.get(b, [])]


def check_structure() -> Dict[str, set]:
    """src/ is a stack (FOLDERS, bottom first), and the code is held to it.

    Every script sits in exactly one folder that FOLDERS names, and every reference between scripts points
    down or stays in its folder - except the pairs UPWARD lists, which may only get shorter.

    The control, run first: a made-up graph with one reference planted upward must be reported, and one
    listed pair that is gone must be reported too.
    """
    order = [folder for folder, _t, _d in FOLDERS]
    control("check_structure", len(_structure_problems({"platform/a": {"app/b"}, "app/b": {"platform/a"}}, order, []))
            == 1 == len(_structure_problems({"platform/a": set()}, order, [("platform/a", "app/b")])))
    control("check_structure's HANDED",
            len(_handed_problems({"formats/a": {"audio/b"}, "audio/c": {"audio/b"}}, {"audio/b": ["formats"]})) == 1)
    on_disk = stack_folders()
    for folder in on_disk:
        if folder not in order:
            warn(f"src/{folder}/ is not in docs.py FOLDERS: say where it sits in the stack")
    for folder in order:
        if folder not in on_disk:
            warn(f"docs.py FOLDERS lists src/{folder}/, which does not exist")
    for p in sorted(SCRIPTS.glob("*.gd")):
        warn(f"src/{p.name} is in no folder: every script lives in src/<folder>/")
    for p in sorted(SCRIPTS.glob("*/*/**/*.gd")):
        warn(f"{p.relative_to(ROOT).as_posix()}: one level of folders under src/, no deeper")
    edges = _references()
    listed = [pair for _p, _f, pairs_ in UPWARD for pair in pairs_]
    for problem in _structure_problems(edges, order, listed) + _handed_problems(edges, HANDED, HANDED_CARDS):
        warn(problem)
    return edges


def _closure(edges: Dict[str, set], start: Iterable[str], cut: Optional[Tuple[str, str]] = None) -> set:
    """Every script [start] reaches through [edges], leaving out the one reference [cut]."""
    seen: set = set()
    todo = list(start)
    while todo:
        a = todo.pop()
        if a in seen:
            continue
        seen.add(a)
        todo += [b for b in edges.get(a, ()) if (a, b) != cut and b not in seen]
    return seen


def check_boot() -> Dict[str, Tuple[int, int]]:
    """What each launch in BOOT compiles before anything shows, for docs/structure.md: {launch: (scripts, lines)}."""
    edges = _references(loads=False)
    lines = {f"{folder_of(p)}/{p.stem}": script_at(p).text.count("\n") for p in script_paths()}
    loaded = tuple(f"{folder_of(ROOT / rel)}/{Path(rel).stem}" for rel in autoloads().values() if rel.startswith("src/"))
    out: Dict[str, Tuple[int, int]] = {}
    for launch, start in BOOT:
        for k in start:
            if k not in lines:
                warn(f"docs.py BOOT: {launch} builds src/{k}.gd, which does not exist")
        reached = _closure(edges, loaded + start)
        out[launch] = (len(reached), sum(lines.get(k, 0) for k in reached))
    return out


def _reads(body: str) -> Dict[str, Tuple[str, str]]:
    """The settings a class reads off its config: key -> (num / flag / txt, the default as written),
    the first read of each. Comments and strings aside from the key itself are not looked in."""
    out: Dict[str, Tuple[str, str]] = {}
    code = code_of(body)
    for m in re.finditer(r'(?<![\w.])(num|flag|txt|cfg\.get)\("(\w+)",\s*', code):
        i, depth = m.end(), 1
        while depth and i < len(code):
            depth += {"(": 1, ")": -1}.get(code[i], 0)
            i += 1
        out.setdefault(m.group(2), (m.group(1).replace("cfg.get", "get"), code[m.end():i - 1].strip()))
    for m in re.finditer(r'(?<![\w.])listen\("(\w+)"\)', code):
        out.setdefault(m.group(1), ("listen", ""))
    return out


# The control each config reader of a layer or a force reads (`Layer`'s `num`, `flag` and `txt`; what it `listen`s to is a row
# that moves).
READER_CONTROL = {"num": "number", "flag": "toggle", "txt": "text"}


def _field_problems(bodies: Dict[str, str], registry: Dict[str, str], base: str) -> List[str]:
    """What is wrong between each registered class's FIELDS and the settings its code reads: a read
    with no row, a row nothing reads, a row's type or literal default that is not the code's. The
    base class's own reads are its `COMMON` rows, every class's. Pure, so its control can run on a
    made-up script (see `check_fields`)."""
    out = []
    for cls in [base] + list(registry.values()):
        body = bodies.get(cls, "")
        own = _reads(body)
        name = "COMMON" if cls == base else "FIELDS"
        fields = const(body, name, {})
        if cls == base and not own and not fields:
            continue
        for k, (kind, default) in own.items():
            if k not in fields:
                out.append(f"{cls} reads `{k}` and its {name} has no row for it")
                continue
            row = fields[k]
            if kind == "listen":
                if row.get("moves") is not True:
                    out.append(f"{cls} listens to `{k}` and its row does not say it moves")
                continue
            if kind != "get" and types.control(row.get("type")) != READER_CONTROL.get(kind, ""):
                out.append(f"{cls}.{name} `{k}` is a {row.get('type')}, and the code reads a {kind}")
            want = row.get("default")
            try:
                lit = ast.literal_eval(default.replace("true", "True").replace("false", "False"))
            except (ValueError, SyntaxError):
                lit = None  # drawn from the seed, or worked out: the row says so in words
            if lit is not None and want != lit:
                out.append(f"{cls}.{name} `{k}` defaults to {want!r}, and the code to {lit!r}")
            if lit is None and want is not None:
                out.append(f"{cls}.{name} `{k}` defaults to {want!r}, and the code draws it ({default})")
        out += [f"{cls}.{name} has `{k}`, which its code never reads" for k in fields if k not in own]
    return out


def _declared_reads(v: Any, into: set) -> set:
    """Every setting a declaration's values read (`{"field": k}`), anywhere in [v]."""
    if isinstance(v, dict):
        if isinstance(v.get("field"), str):
            into.add(v["field"])
        for x in v.values():
            _declared_reads(x, into)
    elif isinstance(v, list):
        for x in v:
            _declared_reads(x, into)
    return into


def _scene_field_problems(text_: str, name: str, declaration: Optional[Dict[str, Any]] = None) -> List[str]:
    """What is wrong between a scene's FIELDS and the settings it takes from an entry
    ([method GhostScene.choice] and [method GhostScene.number], steps 27 and 28): a setting chosen or numbered
    with no row of its type, a row nothing reads, a choice whose `options` (or `names`) names no table
    of the scene, a number whose `range` is not two numbers low to high, and a default (a setting is
    the seed's until it is told). A scene written as data is held on its [declaration] instead: its `fields`
    against the `{"field": k}` its steps and params read, a number's `type` a [Types] name, its tables its own.
    Pure, so its control runs on a made-up scene."""
    out = []
    where = "declaration's fields" if declaration is not None else "FIELDS"
    rows = declaration.get("fields", {}) if declaration is not None else const(text_, "FIELDS", {})
    # a choice is read as a choice, a row of any number type ([Types]) as a number
    fields = {k: dict(row, type="choice" if row.get("type") == "choice" else "number") if isinstance(row, dict) else {}
              for k, row in rows.items()}
    for k, row in rows.items():
        if isinstance(row, dict) and row.get("type") != "choice" and types.control(row.get("type")) != "number":
            out.append(f"{name}'s {where} `{k}` is a {row.get('type')!r}: a scene's setting is a choice or a number type")
    if declaration is not None:
        read = _declared_reads([declaration.get("steps", []), declaration.get("params", {})], set())
        reads = {"choice": {k for k in read if fields.get(k, {}).get("type") == "choice"},
                 "number": {k for k in read if fields.get(k, {}).get("type") != "choice"}}
        tables = set(declaration.get("tables", {}))
    else:
        code = code_of(text_)
        reads = {"choice": set(re.findall(r'\bchoice\("(\w+)"', code)),
                 "number": set(re.findall(r'(?<![\w.])number\("(\w+)"', code))}
        tables = set(re.findall(r"^const (\w+)\b", text_, re.M))
    for kind, verb in (("choice", "chooses"), ("number", "numbers")):
        for k in sorted(reads[kind]):
            if k not in fields:
                out.append(f"{name} {verb} `{k}` and its {where} has no row for it")
            elif fields[k].get("type") != kind:
                out.append(f"{name}'s {where} `{k}` is a {fields[k].get('type')}, and the code reads a {kind}")
    for k, row in fields.items():
        kind = row.get("type")
        if kind not in reads:
            out.append(f"{name}'s {where} `{k}` is a {kind!r}: a scene's setting is a choice or a number")
            continue
        if k not in reads[kind]:
            out.append(f"{name}'s {where} has `{k}`, which its code never reads")
        if kind == "choice":
            for part in ("options", "names"):
                v = row.get(part)
                if (part == "options" or v is not None) and (not isinstance(v, str) or v not in tables):
                    out.append(f"{name}'s {where} `{k}`: its {part} name `{v}`, which is no table of the scene")
        else:
            r = row.get("range")
            if not (isinstance(r, list) and len(r) == 2 and all(type(x) in (int, float) for x in r) and r[0] < r[1]):
                out.append(f"{name}'s {where} `{k}`: its range {r!r} is not two numbers, low to high")
        if row.get("default") is not None:
            out.append(f"{name}'s {where} `{k}` defaults to {row.get('default')!r} - a setting is the seed's until told")
    return out


def _value_reads(code: str, call: str) -> List[str]:
    """The literal keys [code] reads through [call] (a pattern ending in the call's open paren): each call's
    last argument, where it is a string literal. A key worked out in code is not seen."""
    out = []
    for m in re.finditer(call, code):
        i, depth = m.end(), 1
        while depth and i < len(code):
            depth += {"(": 1, ")": -1}.get(code[i], 0)
            i += 1
        k = re.search(r',\s*"(\w+)"\s*$', code[m.end():i - 1])
        if k:
            out.append(k.group(1))
    return out


def _camera_field_problems(sorts: Dict[str, Any], held: List[str], reads: Dict[str, List[str]]) -> List[str]:
    """What is wrong between the cameras' sorts (`Cameras.REGISTRY`) and the keys read of them ([reads]: a
    file -> the literal keys it reads through `Cameras.value`): a key no sort's `fields` declares, and a field
    group declared in part - a sort is `held` exactly where it declares every field of [held] (`Cameras.HELD`,
    what `Cameras.sway_at` reads). Pure, so its control runs on made-up sorts."""
    out = []
    declared = {k for row in sorts.values() for k in pairs(row, "fields")}
    for f, keys in reads.items():
        for k in sorted(set(keys)):
            if k not in declared:
                out.append(f"{f} reads the camera field `{k}`, which no sort of Cameras.REGISTRY declares")
    for sort, row in sorts.items():
        fields = pairs(row, "fields")
        lacks = [k for k in held if k not in fields]
        if row.get("held") is True and lacks:
            out.append(f"Cameras.REGISTRY `{sort}` is held and lacks {', '.join(lacks)}")
        if row.get("held") is not True and held and not lacks:
            out.append(f"Cameras.REGISTRY `{sort}` declares {', '.join(held)} and is not held: Cameras.sway_at never reads it")
    return out


def check_fields() -> None:
    """Every setting a composable thing reads is a row. A layer and a
    force read their config through `num` / `flag` / `txt`, a scene takes an entry's `set` through `choice`;
    each class declares those settings in its own `FIELDS` - what a timeline's inspector builds its rows from
    ([SchemaForm]) and what an agent choosing a part is shown - and this holds the two together: a setting
    read with no row, a row nothing reads, and a default the row and the code disagree on (a scene's row:
    the table its options are must be the scene's). A camera's fields are rows of its sort's (`Cameras.REGISTRY`):
    every literal key read through `Cameras.value` is declared by some sort, and a hand-held sort declares the
    whole of `Cameras.HELD` ([_camera_field_problems]). An Environment kind's fields are not held here: they are
    read off a values Dictionary built per kind (`Surroundings.values_of`), never through one literal call.

    The control, run first: a made-up class that reads a setting its FIELDS lacks, and one whose row has the
    wrong default, must each be reported; and a made-up scene that chooses a setting with no row, one whose
    row names no table of it, and one that numbers a setting with no row and has a range high to low; and
    made-up cameras: a key no sort declares, a held sort lacking its Sway speed, a sort with both not held.
    """
    planted = {"A": 'func _init():\n\tvar n := num("count", 3)\n',
               "B": 'const FIELDS := {"count": {"type": "number", "default": 4}}\nfunc _init():\n\tvar n := num("count", 3)\n'}
    control("check_fields", len(_field_problems(planted, {"a": "A", "b": "B"}, "Base")) == 2)
    scene_a = 'const KINDS := ["a", "b"]\nfunc build_params(rng):\n\tvar k = choice("kind", rng)\n'
    scene_b = ('const FIELDS := {"kind": {"label": "Kind", "type": "choice", "options": "SORTS", "default": null, '
               '"blurb": "x"}}\nconst KINDS := ["a"]\nfunc build_params(rng):\n\tvar k = choice("kind", rng)\n')
    scene_c = ('const FIELDS := {"size": {"label": "Size", "type": "number", "range": [2.0, 1.0], "default": null, '
               '"blurb": "x"}}\nfunc build_params(rng):\n\tvar s = number("size", rng)\n\tvar r = number("rim", rng)\n')
    scene_d = {"fields": {"kind": {"label": "Kind", "type": "choice", "options": "sorts", "blurb": "x"},
                          "size": {"label": "Size", "type": "fathoms", "range": [1, 2], "blurb": "x"}},
               "tables": {"kinds": {"rows": {"a": {}}}}, "steps": [{"let": "k", "field": "kind"}, {"let": "r", "field": "rim"}]}
    control("check_fields' scenes", [len(_scene_field_problems(t, n)) for t, n in
                                     ((scene_a, "a"), (scene_b, "b"), (scene_c, "c"))] == [1, 1, 2]
            and len(_scene_field_problems("", "d", scene_d)) == 4)
    for stem, base in (("layer", "Base"), ("primitives", "Force")):
        s = find(stem)
        rows = {k: v for k, v in s.const("REGISTRY", {}).items() if isinstance(v, str)}
        bodies = {k: c.body for k, c in s.classes.items()} | {v: row_class(s, v).body for v in rows.values()}
        for problem in _field_problems(bodies, rows, base):
            warn(f"{s.rel}: {problem}")
    declared = ROOT / "data" / "scenes"
    for path in scene_scripts():
        decl = declared / f"{path.stem}.json"
        held = json.loads(decl.read_text()) if decl.exists() else None
        for problem in _scene_field_problems(script_at(path).text, path.stem, held):
            warn(f"{(decl if held is not None else path).relative_to(ROOT)}: {problem}")
    for decl in sorted(declared.glob("*.json")):
        for problem in _scene_field_problems("", decl.stem, json.loads(decl.read_text())):
            warn(f"{decl.relative_to(ROOT)}: {problem}")
    planted_sorts = {"a": {"held": True, "fields": {"x": {}}}, "b": {"fields": {"sway": {}, "sway_speed": {}}},
                     "c": {"held": True, "fields": {"sway": {}, "sway_speed": {}}}, "d": {"fields": {"sway": {}}}}
    planted_code = 'var a := Cameras.value(e["k"], "x")\nvar b := Cameras.value(e, "y")\nvar c := Cameras.value(e, k)\n'
    planted_reads = {"f.gd": _value_reads(planted_code, r"\bCameras\.value\(")}
    control("check_fields' cameras", planted_reads["f.gd"] == ["x", "y"]
            and len(_camera_field_problems(planted_sorts, ["sway", "sway_speed"], planted_reads)) == 3
            and not _camera_field_problems({"c": planted_sorts["c"], "d": planted_sorts["d"]}, ["sway", "sway_speed"], {}))
    cams = find("cameras")
    held = cams.const("HELD", [])
    if not held:
        warn(f"{cams.rel}: no HELD - the fields a hand-held camera declares are named nowhere")
    reads = {}
    for path in script_paths():
        code = code_of(script_at(path).text)
        keys = _value_reads(code, r"\bCameras\.value\(")
        if path.stem == "cameras":
            keys += _value_reads(code, r"(?<![\w.])value\(")
        if keys:
            reads[path.relative_to(ROOT).as_posix()] = keys
    for problem in _camera_field_problems(cams.const("REGISTRY", {}), held, reads):
        warn(f"{cams.rel}: {problem}")


def _note_row_problems(rows: Dict[str, Any]) -> List[str]:
    """What is wrong with each row of a part's FIELDS that says a note may set it, read by its type's control: the card can show
    only a number with its `range` low to high, a toggle, a choice with its `options`, a seed, text, or a `list` or `map` another
    card sets."""
    out = []
    for key, row in (rows or {}).items():
        if not isinstance(row, dict) or row.get("note") is not True:
            continue
        kind = row.get("type")
        drawn = types.resolve(row)
        rng = [drawn.get("min"), drawn.get("max")]
        drawn_as = types.control(kind)
        if drawn_as == "number":
            if not (all(isinstance(x, (int, float)) for x in rng) and rng[0] < rng[1]):
                out.append(f"`{key}` is marked `note` but has no bounds low to high for its slider (its `range` or its type's)")
        elif drawn_as == "choice":
            if not (isinstance(row.get("options"), list) and row["options"]):
                out.append(f"`{key}` is marked `note` but names no `options` for its picker")
        elif drawn_as not in ("toggle", "seed", "text") and kind not in ("list", "map"):
            out.append(f"`{key}` is marked `note` but is a `{kind}`: a note sets a number, a toggle, a choice, a seed or words "
                       "(a list or a map another card sets)")
    return out


def _subclassed_formats(texts: Dict[str, str]) -> List[str]:
    """The scripts in [texts] (path -> source) that extend `Format`: a format is a definition on the plain one."""
    return [p for p, t in texts.items() if re.search(r"^extends Format\s*$", t, re.M)]


# What only a generic engine defines (`Work`, `Motions`, `VerbLaws`): its laws and verbs, the reader of written acts
# and what schedules them. A format's folder (where a part of `FormatPart.PARTS` lives, but the generic parts' `world/`) defines
# none.
ENGINE_DEFINES = re.compile(r"^(?:const (?:LAWS|VERBS)\b|(?:static )?func (?:sanitize_acts|parse_acts|schedule_acts|_take_acts)\()",
                            re.M)
# Folders of generic parts and engines, never a format's own.
GENERIC_FOLDERS = {"world", "motion"}


def _engines_in_formats(texts: Dict[str, str], folders: Iterable[str]) -> List[str]:
    """The scripts in [texts] (path -> source) under one of [folders] that define an engine's laws, verbs, act reader or
    scheduler."""
    inside = {f"src/{f}/" for f in folders}
    return [p for p, t in texts.items() if any(p.startswith(f) for f in inside) and ENGINE_DEFINES.search(t)]


def check_no_format_scripts() -> None:
    """NO SCRIPT EXTENDS FORMAT (next/formats_as_data.md, step 6): a format is a definition (data/formats/) on the plain `Format`,
    what one shows differently a part answering another's question; NO SCRIPT EXTENDS Work, the one act engine (what a format
    adds is a member). And a format's folder defines no laws, verbs, act reader or
    scheduler (ENGINE_DEFINES): those are the generic engines', a format sets them as data. The controls: a planted script that
    extends it is reported, and a planted table of laws in a format's folder is, the same in `world/` is not."""
    control("check_no_format_scripts", _subclassed_formats({"a.gd": "extends Format\nclass_name A\n",
                                                           "b.gd": "extends FormatPart\n"}) == ["a.gd"])
    control("check_no_format_scripts works", bool(re.search(r"^extends Work\s*$", "extends Work\nclass_name A\n", re.M))
            and not re.search(r"^extends Work\s*$", "extends WorkMember\n", re.M))
    control("check_no_format_scripts engines", _engines_in_formats(
        {"src/dispatch/a.gd": "extends FormatPart\nconst LAWS := {}\n",
         "src/world/b.gd": "extends RefCounted\nconst LAWS := {}\n",
         "src/dispatch/c.gd": "extends FormatPart\nconst LAWS_SEEN := 1\n"}, ["dispatch"]) == ["src/dispatch/a.gd"])
    texts = {path.relative_to(ROOT).as_posix(): script_at(path).text for path in script_paths()}
    for rel in _subclassed_formats(texts):
        warn(f"{rel}: extends Format - a format is a definition on the plain Format, its own ways parts")
    for rel in [p for p, t in texts.items() if re.search(r"^extends Work\s*$", t, re.M)]:
        warn(f"{rel}: extends Work - the act engine is one and plain: what a format adds is a member (WorkMember)")
    folders = {str(row.get("script", "")).replace("res://src/", "").rsplit("/", 1)[0] for row in format_parts().values()}
    for rel in _engines_in_formats(texts, sorted(folders - GENERIC_FOLDERS - {""})):
        warn(f"{rel}: a format's folder defines an engine's laws, verbs, act reader or scheduler - a generic engine's (Work, "
             "Motions, VerbLaws), set by the format as data")


def check_note_rows() -> None:
    """A part's settings row a note may set (`note`, [PartRows] on the Format card) is one the card can show. The control: a
    num with no range, a choice with no options and a box, each marked, are each reported."""
    planted = {"a": {"type": "number", "note": True}, "b": {"type": "choice", "note": True}, "c": {"type": "box", "note": True},
               "d": {"type": "number", "note": True, "range": [0, 1]}, "e": {"type": "box"}}
    control("check_note_rows", len(_note_row_problems(planted)) == 3)
    for path in script_paths():
        rows = script_at(path).const("FIELDS", None)
        if isinstance(rows, dict):
            for problem in _note_row_problems(rows):
                warn(f"{path.relative_to(ROOT).as_posix()}: {problem}")
    for key in format_parts():
        for problem in _note_row_problems(part_rows(key)):
            warn(f"data/parts/{format_parts()[key]['rows']}.json: {problem}")


# The one form, and what only it makes: a slider or a number box.
FORM = "src/ui/schema_form.gd"
FORM_MADE = re.compile(r"\b(HSlider|VSlider|SpinBox)\.new\(\)")


def _hand_built(rel: str, text_: str) -> List[str]:
    """What script [rel] (its source [text_]) makes that only the form makes: each slider or number box, comments aside."""
    return [] if rel == FORM else FORM_MADE.findall(code_of(text_))


def check_one_form() -> None:
    """ONE FORM DRAWS EVERY SETTING (next/small_core.md, step 1): no script under src/ but [SchemaForm] makes an `HSlider`, a
    `VSlider` or a `SpinBox`. A setting is a row naming its type in `data/types.json`, drawn by the form (`SchemaForm.bound`).

    The control, run first: a planted `HSlider.new()` outside the form must be caught, the same inside it must not, and one in
    a comment must not.
    """
    planted = "func f() -> void:\n\tvar s := HSlider.new()\n"
    control("check_one_form", _hand_built("src/a/a.gd", planted) == ["HSlider"] and not _hand_built(FORM, planted)
            and not _hand_built("src/a/a.gd", "# var s := SpinBox.new()\n"))
    for path in script_paths():
        rel = path.relative_to(ROOT).as_posix()
        for made in _hand_built(rel, script_at(path).text):
            warn(f"{rel}: makes a {made} by hand - every setting is a row the one form draws (SchemaForm.bound, {FORM})")


# What a row may leave to its type and so never repeats.
TYPE_HELD = ("min", "max", "step")


def _same_value(a: Any, b: Any) -> bool:
    """Whether [a] and [b] are one value: numbers by amount (an int and a float alike), a bool only as itself."""
    if isinstance(a, bool) or isinstance(b, bool):
        return a is b
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        return a == b
    return type(a) is type(b) and a == b


def _row_repeats(v: Any, of: Callable[[Any], Dict[str, Any]], path: str = "") -> List[str]:
    """Each row anywhere in [v] (a constant read as data) that writes a value its type holds ([of]: a type's name -> its chain
    merged, {} for none), its `range` read as its `min` and `max`: `path` and what it repeats. A rolled row is left out."""
    out: List[str] = []
    if isinstance(v, dict):
        kind = v.get("type")
        base = of(kind) if isinstance(kind, str) and "roll" not in v else {}
        if base:
            own = dict(v)
            rng = v.get("range")
            if isinstance(rng, list) and len(rng) == 2:
                own.setdefault("min", rng[0])
                own.setdefault("max", rng[1])
            out += [f"`{path}` repeats its type's {k} ({kind}: {base[k]!r})" for k in TYPE_HELD
                    if k in own and k in base and _same_value(own[k], base[k])]
        for k, x in v.items():
            out += _row_repeats(x, of, f"{path}.{k}" if path else str(k))
    elif isinstance(v, list):
        for i, x in enumerate(v):
            out += _row_repeats(x, of, f"{path}[{i}]")
    return out


def _unknown_types(v: Any, known: Callable[[Any], bool], path: str = "") -> List[str]:
    """Each row anywhere in [v] (a dict with a `label` and a `type`) whose type is none of `data/types.json`'s ([known]):
    `path` and the name. An agent tool's argument schema has no `label` and is left out."""
    out: List[str] = []
    if isinstance(v, dict):
        kind = v.get("type")
        if isinstance(kind, str) and "label" in v and not known(kind):
            out.append(f"`{path}` names the type \"{kind}\", which data/types.json has not")
        for k, x in v.items():
            out += _unknown_types(x, known, f"{path}.{k}" if path else str(k))
    elif isinstance(v, list):
        for i, x in enumerate(v):
            out += _unknown_types(x, known, f"{path}[{i}]")
    return out


def check_row_repeats() -> None:
    """A ROW WRITES ONLY WHAT DIFFERS FROM ITS TYPE (next/small_core.md, step 1): no row in a constant under src/ that names a
    type of `data/types.json` repeats the type's own `min`, `max` or `step` (TYPE_HELD), so a bound or a step
    changed on a type reaches every row that leaves it to the type. A row's `default` is its own (where it writes none the value
    is unset, [Registry.field]) and a rolled row's step is the grid it draws on: neither is held here.

    The control, run first: on planted types, a row repeating its min, one repeating its step and one whose `range` repeats its
    max must each be caught; a row with bounds of its own, a rolled row and a row of no known type must not. A ROW NAMES A TYPE
    THERE IS: a row naming none of the types must be caught, and an agent tool's argument schema must not.
    """
    planted_types = {"fraction": {"min": 0.0, "max": 1.0, "step": 0.01}, "number": {"step": 0.01}}
    planted = {"a": {"type": "fraction", "min": 0.0}, "b": {"type": "number", "step": 0.01},
               "c": {"type": "fraction", "range": [0.2, 1.0]}, "d": {"type": "fraction", "min": 0.2, "step": 0.05},
               "e": {"type": "fraction", "step": 0.01, "roll": [0.0, 1.0]}, "f": {"type": "fathoms", "min": 0.0}}
    found = _row_repeats({"ROWS": planted}, lambda name: planted_types.get(name, {}))
    control("check_row_repeats", [p.split("`")[1] for p in found] == ["ROWS.a", "ROWS.b", "ROWS.c"])
    unknown = _unknown_types({"ROWS": {"a": {"label": "A", "type": "fraction"}, "b": {"label": "B", "type": "fathoms"},
                                       "c": {"type": "string"}}}, lambda name: name in planted_types)
    control("check_row_repeats (unknown types)", [p.split("`")[1] for p in unknown] == ["ROWS.b"])
    for path in script_paths():
        text_ = script_at(path).text
        for name in re.findall(r"^const (\w+)\b", text_, re.M):
            try:
                v = const(text_, name)
            except SystemExit:
                continue  # a constant the reader cannot take as data holds no row it can read
            for problem in _row_repeats(v, types.of, name):
                warn(f"{path.relative_to(ROOT).as_posix()}: {problem} - a row writes only what differs from its type")
            for problem in _unknown_types(v, types.known, name):
                warn(f"{path.relative_to(ROOT).as_posix()}: {problem} - add the type to data/types.json or name one it has")


## The data folders whose strings still carry a grammar or a path, until their conversion (a list that only shrinks).
FROZEN_DATA = ["data/scenes/"]
## The characters a key may not hold (data rule 2): a string with none of its words spaced apart is a key, a ref or a color.
KEY_GRAMMAR = "@*|${}<>="
## Keys that hold one of them and stay, each frozen by data rule 9: the delivery contours' anchors on the stressed vowel are in
## every voice take's key (hosts/voice/inflection.py's ANCHORS, [method ReadingPanel.take_key]).
FROZEN_KEYS = {"stress<", "stress>"}


# The longest formula data writes before it is a primitive waiting for a name ([code]Formula[/code], data rule 7).
FORMULA_MOST = 60


def _language_problems(v: Any, path: str = "") -> List[str]:
    """Each string anywhere in [v] that breaks data rules 2, 5 or 7: one naming code by path (`res://`, `.gd`), a key (a string
    with no space in it) holding grammar - one of KEY_GRAMMAR, `..` or a leading `-` -, or a formula (`{"formula": ...}`,
    arithmetic, whatever its characters) over FORMULA_MOST characters: `path` and the string. A `text` is words a thing shows,
    any characters there are, but one that is only a name in braces."""
    out: List[str] = []
    if isinstance(v, dict):
        for k, x in v.items():
            at = f"{path}.{k}" if path else str(k)
            if k == "formula" and isinstance(x, str):
                if len(x) > FORMULA_MOST:
                    out.append(f"`{at}` is a formula of {len(x)} characters: a primitive waiting for a name (data rule 7)")
                continue
            if k == "text" and not any(re.fullmatch(r"\{\w+\}", str(w)) for w in (x if isinstance(x, list) else [x])):
                continue
            out += _language_problems(x, at)
    elif isinstance(v, list):
        for i, x in enumerate(v):
            out += _language_problems(x, f"{path}[{i}]")
    elif isinstance(v, str):
        if "res://" in v or re.search(r"\.gd\b", v):
            out.append(f"`{path}` names code by path ({v!r}): name it by a registry's key (data rule 5)")
        elif " " not in v and v not in FROZEN_KEYS and (any(c in v for c in KEY_GRAMMAR) or ".." in v or v.startswith("-")):
            out.append(f"`{path}` is a key with a grammar in it ({v!r}): two facts are two fields (data rule 2)")
    return out


def _twice(text: str) -> List[str]:
    """The keys of JSON [text] a map in it gives twice: a reader keeps the last and says nothing."""
    out: List[str] = []

    def pairs(of: List[Tuple[str, Any]]) -> Dict[str, Any]:
        keys = [k for k, _v in of]
        out.extend(sorted({k for k in keys if keys.count(k) > 1}))
        return dict(of)

    json.loads(text, object_pairs_hook=pairs)
    return out


def _lines_unfound(text: str, has: Callable[[str, str], bool]) -> List[str]:
    """Each line of rules/ data [text] names by its whole path (`table/show.context`) that is not written there, by [has]."""
    named = sorted(set(re.findall(r'"([a-z_]+(?:/[a-z_]+)+)\.(\w+(?:\.\w+)*)"', text)))
    return [f"{file}.{part}" for file, part in named if (ROOT / "rules" / file.split("/")[0]).is_dir() and not has(file, part)]


def check_data_lines() -> None:
    """A LINE A DATA FILE NAMES IS WRITTEN, AND A KEY IT GIVES IS GIVEN ONCE: a `says` with no line answers an agent nothing, and
    of a key given twice the first is lost, neither with an error.

    The control, run first: a line that is not in its file and a key given twice are caught, and their clean twins are not.
    """
    def has(file: str, part: str) -> bool:
        node: Any = words.load(file) or {}
        for name in part.split("."):
            node = node.get(name) if isinstance(node, dict) else None
        return node is not None

    control("check_data_lines",
        _twice('{"a": {"b": 1, "b": 2}, "c": {"b": 1}}') == ["b"] and not _twice('{"a": {"b": 1}, "c": {"b": 1}}')
            and _lines_unfound('{"says": "table/show.nothing_here"}', has) == ["table/show.nothing_here"]
            and not _lines_unfound('{"says": "table/show.context"}', has))
    for path in sorted((ROOT / "data").rglob("*.json")):
        rel = path.relative_to(ROOT).as_posix()
        text = path.read_text(encoding="utf-8")
        for key in _twice(text):
            warn(f"{rel}: gives `{key}` twice in one map - only the last is read")
        for line in _lines_unfound(text, has):
            warn(f"{rel}: names rules/{line}, which is not written there")


def check_data_language() -> None:
    """DATA SAYS WHAT A THING IS, NEVER HOW TO WORK IT OUT (docs/design.md, the data rules 2 and 5): no string in a data file
    outside FROZEN_DATA names code by path, and no key in one holds a grammar a reader must split.

    The control, run first: a planted file with a path, a key with a range, one with a mark, one with a leading minus and a
    formula too long and a name alone in a text must each be caught; a text's printed marks, words with those characters among
    them, a color, a plain key, a key FROZEN_KEYS holds and a short formula with no spaces must not.
    """
    planted = {"panel": "res://src/x.gd", "span": "0.2..0.5", "pose": "stand@front", "drop": "-dog", "said": "a <b> = c",
               "color": "#a0b0c0", "role": "lamp", "at": "stress<", "half": {"formula": "w*0.5"},
               "long": {"formula": "+".join(["w"] * 40)}, "key": {"text": ["1", "*"]}, "named": {"text": "{said}"}}
    control("check_data_language", [p.split("`")[1] for p in _language_problems(planted)]
            == ["panel", "span", "pose", "drop", "long.formula", "named.text"])
    for path in sorted((ROOT / "data").rglob("*.json")):
        rel = path.relative_to(ROOT).as_posix()
        if any(rel.startswith(f) for f in FROZEN_DATA):
            continue
        for problem in _language_problems(json.loads(path.read_text(encoding="utf-8"))):
            warn(f"{rel}: {problem}")


# The words a scene declaration (`data/scenes/`) is written in: its steps' keys, its values' sources, mappings and moving
# rows, and what its primitives take. The language as it stands, frozen (data rule 9): a list that only shrinks.
SCENE_WORDS = {
    "layer", "let", "tell", "set", "live", "as", "when", "chance", "repeat", "blurb",
    "of", "roll", "field", "pick", "scheme", "vary", "hue_at", "if", "then", "else", "is", "make", "v",
    "times", "over", "plus", "wrap", "min", "max", "type",
    "signal", "mix", "keys", "channel", "band", "unit", "at", "smooth", "sum", "period", "gate", "follow",
    "figure", "count", "alpha",
}


def _scene_words(decl: Any) -> List[str]:
    """The words [decl] (a scene declaration) writes outside SCENE_WORDS: in its steps (a layer's setting and live member names
    are the layer's, checked as it builds), its params and its view."""
    out: List[str] = []

    def walk(v: Any) -> None:
        if isinstance(v, dict):
            for k, x in v.items():
                if k not in SCENE_WORDS:
                    out.append(str(k))
                walk(x)
        elif isinstance(v, list):
            for x in v:
                walk(x)

    if not isinstance(decl, dict):
        return out
    for step in decl.get("steps", []) if isinstance(decl.get("steps"), list) else []:
        for k, x in (step.items() if isinstance(step, dict) else []):
            if k not in SCENE_WORDS:
                out.append(str(k))
            for v in (x.values() if k in ("set", "live") and isinstance(x, dict) else [x]):
                walk(v)
    for part in ("params", "view"):
        for v in (decl.get(part).values() if isinstance(decl.get(part), dict) else []):
            walk(v)
    return out


def check_scene_language() -> None:
    """THE SCENES' LANGUAGE IS FROZEN (docs/design.md, data rule 9): a scene declaration writes no word outside SCENE_WORDS,
    and ScenePlay's SOURCES name none; what a scene needs that the words cannot say is a primitive a `make` names.

    The control, run first: a planted declaration with a new source in a step, a new mapping in a param and a new key in a
    layer's setting value must each be caught; its setting names and the words as they stand must not.
    """
    planted = {"steps": [{"let": "n", "loop": 3}, {"layer": "fog", "set": {"glow": {"roll": [0, 1], "squash": 2}}}],
               "params": {"n": {"of": "n", "times": 2, "pow": 2}}}
    control("check_scene_language", sorted(_scene_words(planted)) == ["loop", "pow", "squash"])
    for path in sorted((ROOT / "data" / "scenes").glob("*.json")):
        for word in sorted(set(_scene_words(json.loads(path.read_text(encoding="utf-8"))))):
            warn(f"{path.relative_to(ROOT).as_posix()}: `{word}` is no word of a scene (SCENE_WORDS, data rule 9): what the words"
                 " cannot say is a primitive a `make` names")
    play = (ROOT / "src" / "scene" / "scene_play.gd").read_text(encoding="utf-8")
    m = re.search(r"^const SOURCES := \[([^\]]*)\]", play, re.M)
    for word in (re.findall(r'"([^"]+)"', m.group(1)) if m else []):
        if word not in SCENE_WORDS:
            warn(f"src/scene/scene_play.gd: SOURCES names `{word}`, no word of a scene (SCENE_WORDS, data rule 9)")
    if not m:
        warn("src/scene/scene_play.gd: no `const SOURCES` for check_scene_language to read")


def _unbounded_numbers(fields: Any, of: Callable[[Any], Dict[str, Any]]) -> List[str]:
    """The keys of [fields] (a class's FIELDS read as data) whose row is drawn as a number and has no bounds low to high: its
    type's control is a number ([of]: a type's name -> its chain merged; a row with no type is read as a number), and its
    bounds are its own `min` and `max`, else its `range`, else its type's."""
    out: List[str] = []
    for key, row in (fields if isinstance(fields, dict) else {}).items():
        if not isinstance(row, dict):
            continue
        kind = row.get("type")
        base = of(kind) if isinstance(kind, str) else {"control": "number"}
        if base.get("control") != "number":
            continue
        rng = row.get("range") if isinstance(row.get("range"), list) and len(row["range"]) == 2 else [None, None]
        lo = row.get("min", rng[0] if rng[0] is not None else base.get("min"))
        hi = row.get("max", rng[1] if rng[1] is not None else base.get("max"))
        if not (isinstance(lo, (int, float)) and isinstance(hi, (int, float)) and lo < hi):
            out.append(str(key))
    return out


def check_layer_bounds() -> None:
    """A NUMBER A LAYER OR A FORCE CAN BE TOLD HAS BOUNDS (next/small_core.md, step 1): each row of a layer's or a force's
    `FIELDS` drawn as a number has a `min` below its `max`, its own or its type's, so its slider spans what the code takes.

    The control, run first: on planted types, a number row with no bounds and a row with no type must each be caught; a row
    bounded by its type, one with bounds of its own, one with a `range` and a toggle must not.
    """
    planted_types = {"number": {"control": "number"}, "fraction": {"control": "number", "min": 0.0, "max": 1.0},
                     "toggle": {"control": "toggle"}}
    planted = {"a": {"type": "number"}, "b": {"default": 0.5}, "c": {"type": "fraction"},
               "d": {"type": "number", "min": 0.0, "max": 4.0}, "e": {"type": "number", "range": [1, 8]},
               "f": {"type": "toggle"}}
    control("check_layer_bounds", _unbounded_numbers(planted, lambda name: planted_types.get(name, {})) == ["a", "b"])
    for stem in ("layer", "primitives"):
        s = find(stem)
        for name, c in s.classes.items():
            for key in _unbounded_numbers(const(c.body, "FIELDS", {}), types.of):
                warn(f"{s.rel}: {name}.FIELDS `{key}` is a number with no bounds - name a type that has them, or give it a "
                     "`min` and `max` that hold what the code takes")


# Where the user's data is, under the OS's data path.
USER_DIR = "godot/app_userdata/ghost"


def _user_dir(project: str) -> str:
    """The folder under the OS's data path that Godot makes user:// from [application], as
    `OS::get_user_data_dir` (core/os/os.cpp) does: `custom_user_dir_name` when `use_custom_user_dir`
    is on, else `godot/app_userdata/<config/name>`."""
    app = re.search(r"^\[application\]\n((?:[^\[\n].*\n|\n)*)", project, re.M)
    body = app.group(1) if app else ""

    def get(key: str) -> str:
        m = re.search(r"^" + re.escape(key) + r"=(.*)$", body, re.M)
        return m.group(1).strip().strip('"') if m else ""

    if get("config/use_custom_user_dir") == "true" and get("config/custom_user_dir_name"):
        return get("config/custom_user_dir_name")
    return f"godot/app_userdata/{get('config/name')}"


def check_user_dir() -> None:
    """The user's data stays where it is, whatever the project is called.

    Godot makes user:// from the project's name unless the project names the folder itself, so renaming the
    project would leave every note, setting, voice, episode and fetched tool behind in the old folder. The
    project is called "Ghost Notes" and names its folder outright: `use_custom_user_dir` and
    `custom_user_dir_name` = USER_DIR (Android ignores both and keeps the app's own files folder).

    The control, run first: a project renamed without naming its folder must be caught, and one that names
    it must not.
    """
    renamed = '[application]\n\nconfig/name="Ghost Notes"\n'
    named = renamed + f'config/use_custom_user_dir=true\nconfig/custom_user_dir_name="{USER_DIR}"\n'
    control("check_user_dir", _user_dir(renamed) != USER_DIR and _user_dir(named) == USER_DIR)
    got = _user_dir((ROOT / "project.godot").read_text())
    if got != USER_DIR:
        warn(f"project.godot: user:// would be <data>/{got}, but the user's data is in <data>/{USER_DIR}: "
             f'name the folder - config/use_custom_user_dir=true, config/custom_user_dir_name="{USER_DIR}"')


# ---------------------------------------------------------------------------
# The framework contract: one part owns each thing, and the frame does no work it need not
# ---------------------------------------------------------------------------

# The fewest lines (comments and blank lines aside) a function body has before a second copy of it in another file fails.
COPY_LEAST = 8
# What dresses the Environment into a scene: called only from the one part that owns it.
ENVIRONMENT_OWNER = "src/world/environment_rig.gd"
ENVIRONMENT_CALLS = re.compile(r"\bSurroundings\.(rays|fog_for|effects_of|tick_rays)\(")
# A function the frame runs, and what it must never do there.
FRAME_FUNCS = ("_process", "_physics_process", "advance")
FRAME_WORK = re.compile(r"JSON\.stringify|FileAccess\.get_modified_time")


def _funcs(text: str):
    """Each function of a script: (name, first line, body lines without comments)."""
    lines = text.splitlines()
    i = 0
    while i < len(lines):
        m = re.match(r"^(\t*)(?:static )?func (\w+)", lines[i])
        if not m:
            i += 1
            continue
        ind, name, start, body = len(m.group(1)), m.group(2), i + 1, []
        i += 1
        while i < len(lines):
            line = lines[i]
            if line.strip() and len(line) - len(line.lstrip("\t")) <= ind and not line.lstrip().startswith("#"):
                break
            code = "" if line.strip().startswith("#") else re.sub(r"\s+", " ", line.split("#")[0]).strip()
            if code:
                body.append(code)
            i += 1
        yield name, start, body


def _copies(scripts: Dict[str, str]) -> List[str]:
    """Function bodies of COPY_LEAST lines or more found in two scripts or more."""
    seen: Dict[str, List[str]] = {}
    for rel, text in scripts.items():
        for name, line, body in _funcs(text):
            if len(body) >= COPY_LEAST:
                seen.setdefault("\n".join(body), []).append(f"{rel}:{line} {name}")
    return [", ".join(where) for where in seen.values() if len({w.split(":")[0] for w in where}) > 1]


def _live_writes(rel: str, text: str) -> List[str]:
    """Places a script writes into a reading's live document itself, rather than through LiveDocument."""
    out = []
    for name, line, body in _funcs(text):
        holders = set()
        for code in body:
            m = re.match(r"var (\w+)(?:\s*:\s*\w+)?\s*:?=\s*.*(?:get\(\"document\"\)|\b(?:subs|_subs|subtitles)\.document\b)",
                code)
            if m:
                holders.add(m.group(1))
        for code in body:
            for h in holders:
                if re.search(rf"\b{h}\[[^\]]+\]\s*=[^=]|\({h}\[[^\]]+\] as Dictionary\)(\[[^\]]+\]\s*=[^=]|\.merge\()", code):
                    out.append(f"{rel}:{line} {name}")
            if re.search(r"\.document\[[^\]]+\]\s*=[^=]|get\(\"document\"\) as Dictionary\)\[[^\]]+\]\s*=[^=]", code):
                out.append(f"{rel}:{line} {name}")
    return sorted(set(out))


def _frame_work(rel: str, text: str) -> List[str]:
    """Serializing or asking the disk directly in a function the frame runs."""
    return [f"{rel}:{line} {name}" for name, line, body in _funcs(text)
            if name in FRAME_FUNCS and any(FRAME_WORK.search(c) for c in body)]


def _ungated_docs(rel: str, text: str) -> List[str]:
    """A format's `_ensure_doc` that works its document out without first asking whether it changed."""
    return [f"{rel}:{line}" for name, line, body in _funcs(text)
            if name == "_ensure_doc" and not any("doc_changed(" in c for c in body)]


def _waiting_funcs(text: str) -> set:
    """The functions of a script that wait for a worker: themselves (`wait_for_task_completion`), or through another of its
    own."""
    bodies = {name: body for name, _, body in _funcs(text)}
    waits = {n for n, b in bodies.items() if any("wait_for_task_completion(" in c for c in b)}
    grew = True
    while grew:
        grew = False
        for n, b in bodies.items():
            if n not in waits and any(re.search(rf"\b{re.escape(w)}\(", c) for w in waits for c in b):
                waits.add(n)
                grew = True
    return waits


def _predelete_waits(rel: str, text: str) -> List[str]:
    """A `_notification` that handles NOTIFICATION_PREDELETE and waits for a worker there (itself or through its own script's
    functions): `rel:line`. Asked of a RefCounted alone - one can be freed under GDScript's own lock."""
    for name, line, body in _funcs(text):
        if name == "_notification" and any("NOTIFICATION_PREDELETE" in c for c in body):
            if "_notification" in _waiting_funcs(text):
                return [f"{rel}:{line} _notification"]
    return []


def _refcounted(scripts: Dict[str, str]) -> set:
    """The scripts whose class is a RefCounted: extending RefCounted or Resource (or nothing), or a script that does."""
    by_name = {}
    for rel, text in scripts.items():
        m = re.search(r"^class_name (\w+)", text, re.M)
        if m:
            by_name[m.group(1)] = rel

    def base_of(rel: str) -> str:
        m = re.search(r"^extends\s+(\S+)", scripts.get(rel, ""), re.M)
        if not m:
            return "RefCounted"
        b = m.group(1).strip('"')
        if b.startswith("res://"):
            return b
        return b

    out = set()
    for rel in scripts:
        seen, cur = set(), rel
        while cur and cur not in seen:
            seen.add(cur)
            b = base_of(cur)
            if b in ("RefCounted", "Resource"):
                out.add(rel)
                break
            if b.startswith("res://"):
                cur = b.replace("res://", "", 1)
            else:
                cur = by_name.get(b, "")
    return out


def check_framework() -> None:
    """The framework contract, held where it can be read off the scripts (docs/design.md).

        - No copies: a function body of COPY_LEAST lines or more in two scripts is one helper, in the lowest folder both can name.
    - One environment: only EnvironmentRig dresses the Environment into a scene (ENVIRONMENT_CALLS).
    - One picture loop: a shelf asks for its pictures through ShelfSection (`pictured`), never a loop of its own (`_asked`).
    - One way to a playing show: a card hands the live document its part through LiveDocument (`publish_live`), never by
      writing into it.
    - Nothing worked out again per frame: a function the frame runs never serializes or asks the disk (FRAME_WORK), and a
      format's `_ensure_doc` asks `doc_changed` before it reads the document.
    - The show is audited: a format whose things are props answers the show audit (`audit_things`), unless OWN_AUDIT names how it
      is.
    - Files kept whole: a file is opened for writing, a picture, a sound or a config saved, a file copied, or a part moved into
      place in FILES_OWNER alone (`Files`: whole through a part, or a stream); a move of a whole file or folder is anyone's.
    - A worker is never waited for as its owner is freed: a RefCounted's `_notification` waits for no task under
      NOTIFICATION_PREDELETE, itself or through its own functions (it hands the task to `Workers.release`).

    Each rule's control, run first: a planted case must be caught and its clean twin must not.
    """
    body = "\n".join(f"\tvar a{i} := {i}" for i in range(COPY_LEAST))
    control("check_framework copies", len(_copies({"a.gd": f"func f():\n{body}\n", "b.gd": f"func g():\n{body}\n"})) == 1
            and not _copies({"a.gd": f"func f():\n{body}\n", "b.gd": "func g():\n\tpass\n"}))
    control("check_framework live writes",
            bool(_live_writes("x", 'func f():\n\tvar doc: Dictionary = subs.get("document")\n\tdoc["format"] = {}\n'))
            and not _live_writes("x", 'func f():\n\tvar d: Dictionary = _subs.document\n\tvar m = d.get("format")\n'))
    control("check_framework frame work", bool(_frame_work("x", "func _process(d):\n\tvar k := JSON.stringify(a)\n"))
            and not _frame_work("x", "func _ready():\n\tvar k := JSON.stringify(a)\n"))
    control("check_framework audited", _unaudited({"src/x/x.gd": "class_name XFormat\nextends Format\n",
        "src/x/y.gd": "var r: PropRig\n"})
            == ["src/x/x.gd"] and not _unaudited({"src/x/x.gd": "class_name XFormat\nextends Format\nfunc audit_things():\n\tpass\n",
                                                  "src/x/y.gd": "var r: PropRig\n"}))
    control("check_framework files kept whole",
            len(_hand_writes("x", 'func f():\n\tvar o := FileAccess.open(p + ".part", FileAccess.WRITE)\n\timg.save_png(p)\n'
                                  '\tDirAccess.rename_absolute(tmp, p)\n')) == 3
            and not _hand_writes("x", 'func f():\n\tFiles.write_text(p, t)\n\tDirAccess.rename_absolute(was, now)\n'
                                      '\tvar r := FileAccess.open(p, FileAccess.READ)\n'))
    control("check_framework gated docs", bool(_ungated_docs("x", "func _ensure_doc():\n\tvar d = _subs.document\n"))
            and not _ungated_docs("x", "func _ensure_doc():\n\tif not doc_changed(_subs):\n\t\treturn\n"))
    waits = "extends RefCounted\nfunc _notification(what):\n\tif what == NOTIFICATION_PREDELETE:\n\t\t_collect()\n" \
        "func _collect():\n\tWorkerThreadPool.wait_for_task_completion(_t)\n"
    control("check_framework predelete waits", bool(_predelete_waits("x", waits))
            and not _predelete_waits("x", "extends RefCounted\nfunc _notification(what):\n\tif what == NOTIFICATION_PREDELETE:\n"
                                          "\t\tWorkers.release(_t)\nfunc _collect():\n\tWorkerThreadPool.wait_for_task_completion(_t)\n")
            and _refcounted({"a.gd": "class_name A\nextends RefCounted\n", "b.gd": "extends A\n", "c.gd": "extends Node\n"})
            == {"a.gd", "b.gd"})
    scripts = {p.relative_to(ROOT).as_posix(): p.read_text() for p in sorted(SCRIPTS.rglob("*.gd"))}
    for rel in sorted(_refcounted(scripts)):
        for where in _predelete_waits(rel, scripts[rel]):
            warn(f"{where}: waits for a worker as it is freed (a RefCounted can go under GDScript's own lock, and a worker making "
                 "any script object then deadlocks it): hand the task to Workers.release, the task writing into a box")
    for where in _copies(scripts):
        warn(f"the same function body is in more than one script ({where}): make it one helper, in the lowest folder both can name")
    for rel, text in scripts.items():
        if rel not in (ENVIRONMENT_OWNER, "src/world/surroundings.gd"):
            for m in ENVIRONMENT_CALLS.finditer(text):
                warn(f"{rel}: dresses the Environment itself (Surroundings.{m.group(1)}): hand EnvironmentRig its inputs instead")
        if rel not in ("src/ui/shelf_section.gd",) and re.search(r"^func _asked\(", text, re.M):
            warn(f"{rel}: asks for its pictures in a loop of its own (_asked): ShelfSection.pictured asks for every shelf")
        if rel != "src/scene/live_document.gd":
            for where in _live_writes(rel, text):
                warn(f"{where}: writes into the live document itself: publish through LiveDocument (ReadingPanel.publish_live)")
        for where in _frame_work(rel, text):
            warn(f"{where}: serializes or asks the disk on every frame: work it out when it changes (a version, FileWatch)")
        for where in _ungated_docs(rel, text):
            warn(f"{where}: _ensure_doc reads the document without asking doc_changed first: it is worked out every frame")
    # a format's script that has parts hands them the show: each contract method it overrides calls its own `super` (else its
    # parts never mount, never see a frame, never let go)
    for key, row in format_definitions().items():
        rel = str(row.get("script", "")).replace("res://", "", 1)
        if not rel or not row.get("parts"):
            continue
        chain = [rel]
        text = scripts.get(rel, "")
        base = re.search(r"^extends (\w+)", text, re.M)
        while base and base.group(1) != "Format":
            nxt = next((r for r, t in scripts.items() if re.search(rf"^class_name {base.group(1)}\b", t, re.M)), "")
            if not nxt:
                break
            chain.append(nxt)
            base = re.search(r"^extends (\w+)", scripts.get(nxt, ""), re.M)
        for r in chain:
            for m in re.finditer(r"^func (mount|advance|bind_captions|begin_session|release|on_stage_resized)\(", scripts.get(r,
                    ""), re.M):
                body = scripts[r][m.end():]
                nxt_def = re.search(r"^(?:static )?func |^var |^const |^class ", body, re.M)
                body = body[:nxt_def.start()] if nxt_def else body
                if f"super.{m.group(1)}(" not in body:
                    warn(f"{r}: {m.group(1)}() never calls super.{m.group(1)}(): format '{key}' has parts, which it would leave out")
    # (a format's script whose definition names a part that answers the audit is answered by that part - the rule below holds it)
    answered = set()
    for key, row in format_definitions().items():
        names = [str(p.get("part", "")) for p in row.get("parts", []) if isinstance(p, dict)]
        if any(re.search(r"^func audit_things\(", scripts.get(str(format_parts().get(n, {}).get("script", "")).replace("res://",
                "", 1), ""),
                         re.M) for n in names):
            answered.add(str(row.get("script", "")).replace("res://", "", 1))
    for rel in _unaudited(scripts):
        if rel not in answered:
            warn(f"{rel}: a format whose things are props (PropRig in its folder) answers the show audit: add audit_things() (RigSamples)")
    row_of = {str(r["script"]).replace("res://", "", 1): k for k, r in format_parts().items() if "script" in r}
    parts = _extending(scripts, "FormatPart")
    bases = {m.group(1) for t in scripts.values() if (m := re.search(r"^extends (\w+)", t, re.M))}
    for rel, name in parts.items():
        if rel not in row_of and name not in bases:
            warn(f"{rel}: a part is a row of FormatPart.PARTS (src/format/format_part.gd), keyed as a definition names it")
    for rel, k in row_of.items():
        if rel not in parts:
            warn(f"src/format/format_part.gd: FormatPart.PARTS '{k}' names {rel}, which is no FormatPart")
    # A QUESTION ASKED THROUGH THE FORMAT HAS ONE ANSWER IN A DEFINITION: `Format.asked` takes the first part that answers, so two
    # parts of one definition answering what is asked is a wrong answer waiting (name the question for what it asks)
    every = "\n".join(scripts.values())
    asked = set(re.findall(r'\.asked\("(\w+)"', every))
    for key, row in format_definitions().items():
        names = [str(p.get("part", "")) for p in row.get("parts", []) if isinstance(p, dict)]
        for q in sorted(asked):
            who = [n for n in names if re.search(r"^(?:static )?func %s\(" % q,
                scripts.get(str(format_parts().get(n, {}).get("script", "")).replace("res://", "", 1), ""), re.M)]
            if len(who) > 1:
                warn(f"data/formats/{key}.json: parts {', '.join(who)} each answer `{q}`, which a part asks through the format: "
                    "one answers it, or the question is named for what it asks")
    # EVERY QUESTION IS A ROW (Format.QUESTIONS): a format's ask of a question with no row fails here, as it reports at run time;
    # a required one (`optional: false`) a part of a definition asks is answered by a part of that definition
    fmt = scripts.get("src/format/format.gd", "")
    qm = re.search(r"^const QUESTIONS := \{\n(.*?)^\}", fmt, re.M | re.S)
    rows_q = dict(re.findall(r'^\t"(\w+)": \{[^\n]*?"optional": (true|false)', qm.group(1), re.M)) if qm else {}
    for rel, text in scripts.items():
        for q in sorted(set(re.findall(r'(?:format\.asked|answerer)\("(\w+)"', text))):
            if rows_q and q not in rows_q:
                warn(f"{rel}: asks `{q}` through the format, which Format.QUESTIONS has no row for")
    for key, row in format_definitions().items():
        names = [str(p.get("part", "")) for p in row.get("parts", []) if isinstance(p, dict)]
        texts = {n: scripts.get(str(format_parts().get(n, {}).get("script", "")).replace("res://", "", 1), "") for n in names}
        for q, optional in rows_q.items():
            if optional == "true" or not any(re.search(r'format\.asked\("%s"' % q, t) for t in texts.values()):
                continue
            if not any(re.search(r"^(?:static )?func %s\(" % q, t, re.M) for t in texts.values()):
                warn(f"data/formats/{key}.json: a part asks `{q}`, which is required (Format.QUESTIONS), and no part of it answers it")
    # A PART NEVER NAMES ANOTHER PART'S CLASS: what parts share goes through the format (`Format.where`, `part_settings`, a duck
    # question) or a library under both (SetPlaces)
    part_classes = {}
    for rel in row_of:
        m = re.search(r"^class_name (\w+)", scripts.get(rel, ""), re.M)
        if m:
            part_classes[m.group(1)] = rel
    for rel in row_of:
        text = scripts.get(rel, "")
        own = re.search(r"^class_name (\w+)", text, re.M)
        for n, line in enumerate(text.splitlines(), 1):
            code = re.sub(r'"(?:\\.|[^"\\])*"', '""', line).split("#")[0]
            for cls in re.findall(r"\b(\w+Part)\b", code):
                if cls in part_classes and (own is None or cls != own.group(1)):
                    warn(f"{rel}:{n}: a part names another part's class ({cls}): ask the format, or a library under both")
    for key, row in format_definitions().items():
        names = [str(p.get("part", "")) for p in row.get("parts", []) if isinstance(p, dict)]
        part_scripts = [str(format_parts().get(n, {}).get("script", "")).replace("res://", "", 1) for n in names]
        if "set" in names:
            own = scripts.get(str(row.get("script", "")).replace("res://", "", 1), "")
            if not re.search(r"^func audit_things\(", own, re.M) and not any(
                    re.search(r"^func audit_things\(", scripts.get(n, ""), re.M) for n in part_scripts):
                warn(f"data/formats/{key}.json: a format that sets things out (a SetPart) answers the show audit: its script or a part")
    for rel, text in scripts.items():
        if rel != FILES_OWNER:
            for where in _hand_writes(rel, text):
                warn(f"{where}: writes a file itself: keep it through Files (write_text, write_json, write_bytes, write_with, "
                     "save_image, save_wav, copy, put_in_place; stream or patch for one written as it goes)")


# The one script that writes a file.
FILES_OWNER = "src/core/files.gd"
HAND_WRITE = re.compile(r"FileAccess\.open\(.*FileAccess\.(?:WRITE|READ_WRITE|WRITE_READ)|\.save_(?:png|jpg|webp|exr)\(|save_to_wav\("
                        r"|copy_absolute\(|\b\w*cfg\.save\(")
PART_MOVE = re.compile(r"rename_absolute\(\s*([^,]+),|copy_absolute\([^,]+,\s*([^)]+)\)")


def _hand_writes(rel: str, text: str) -> List[str]:
    """Each line of [text] (code, not its comment) that opens a file for writing, saves a picture or a sound, or moves or copies a
    part (a name with `part` or `tmp` in it) into place: `rel:line`."""
    code = "\n".join(line.split("#")[0] for line in text.splitlines())
    hits = {i for i, line in enumerate(code.splitlines(), 1) if HAND_WRITE.search(line)}
    for m in PART_MOVE.finditer(code):
        if any(re.search(r"part|tmp", g, re.I) for g in m.groups() if g):
            hits.add(code.count("\n", 0, m.start()) + 1)
    return [f"{rel}:{i}" for i in sorted(hits)]


# A format audited its own way, and how.
OWN_AUDIT = {"src/world/episode_set_part.gd": "tests/world/episode_bake_probe.gd --audit"}


def _extending(scripts: Dict[str, str], base: str) -> Dict[str, str]:
    """Each script extending class [base], or one that does, however far up: its path -> its class's name ("" for none)."""
    out: Dict[str, str] = {}
    known = {base}
    grew = True
    while grew:
        grew = False
        for rel, text in scripts.items():
            m = re.search(r"^extends (\w+)", text, re.M)
            if rel in out or not m or m.group(1) not in known:
                continue
            c = re.search(r"^class_name (\w+)", text, re.M)
            out[rel] = c.group(1) if c else ""
            known.add(out[rel])
            grew = True
    return out


def _unaudited(scripts: Dict[str, str]) -> List[str]:
    """The format scripts (extending Format or a format's class) in a folder whose scripts place props (`PropRig`) that do not
    answer the show audit (`func audit_things`)."""
    formats = {"Format"} | set(_extending(scripts, "Format").values())
    parts = _extending(scripts, "FormatPart")
    # (a part is counted by the definitions that name it, never by the folder it sits in)
    props = {rel.rsplit("/", 1)[0] for rel, text in scripts.items()
             if rel not in parts
             and any("PropRig" in line.split("#")[0] for line in text.splitlines())}
    out = []
    for rel, text in scripts.items():
        m = re.search(r"^extends (\w+)", text, re.M)
        if m and m.group(1) in formats and rel.rsplit("/", 1)[0] in props and rel not in OWN_AUDIT \
                and not re.search(r"^func audit_things\(", text, re.M):
            out.append(rel)
    return out


def check_tools() -> None:
    """Every tool an agent calls is a row (`AgentToolset`): each script that extends `AgentToolset` declares its `TOOLS`, each row
    with what it `writes` (a `AgentToolset.WRITES` key), the method that answers it (`by`) and, where it is offered only at some
    point, the method saying when (`when`), both in that script; what it requires is among its `args`. No script but
    `AgentToolset` lists tools in code (`func list_tools`).

    A ROW THAT WRITES WHAT A CARD SETS ANSWERS THROUGH THE CARD'S BINDING: the binding
    is read from the row's `writes` - its WRITES row's `binds`, the store's operation a card's control calls (`set_field` for the
    note's things) - and the method that answers the row must call it; a binding no card's script (`*_card.gd`,
    `*_section.gd`) calls fails too.

    A row's words are in the rules file its script names (`const RULES`, `words`): under `tools`, its `label` and its `blurb`,
    and each argument's words at an argument it takes (`places.thing`), every entry there a row's; under `replies`, every reply
    its code asks for (`reply("name")`), each one asked for (a reply `AgentToolset` asks for any toolset - `closed`, `no_tool` -
    is asked for where its rules write it); and every other part it says (`say("instructions")`). Its row writes none of them. A
    toolset naming no rules file fails.

    The control, run first: a made-up toolset with a row that writes what no row of WRITES names, one whose method is not
    there, and one that requires an argument it does not take, must each be reported, and its clean twin must not; and a toolset
    naming its rules, with a row of no words there, words for an argument it does not take, a reply asked for and not written
    and one written and never asked for, must each be reported, and its clean twin must not; and a row writing what a card sets
    whose method does not call the card's binding, and a binding no card calls, must each be reported, and their twins must not.
    """
    writes = {"nothing": {}, "draft": {}}
    clean = {"a": {"label": "A", "blurb": "b", "writes": "draft", "by": "_a", "args": {"x": {}}, "required": ["x"]}}
    wrong = {"a": {"label": "A", "blurb": "b", "writes": "the moon", "by": "_gone", "args": {}, "required": ["x"]}}
    rows = {"a": {"writes": "draft", "by": "_a", "args": {"x": {"type": "array", "items": {"properties": {"y": {}}}}}},
            "b": {"writes": "draft", "by": "_a"}}
    said = {"tools": {"a": {"label": "A", "blurb": "b", "args": {"x.y": "w"}}, "b": {"label": "B", "blurb": "b"}},
            "replies": {"ok": "Done."}}
    unsaid = {"tools": {"a": {"label": "A", "blurb": "b", "args": {"x.z": "w"}}}, "replies": {"ok": "Done.", "stray": "x"}}
    bound = dict(writes, things={"binds": "set_field"})
    sets = {"a": {"writes": "things", "by": "_a", "args": {"x": {}}}}
    control("check_tools", len(_tool_problems(wrong, "func _a():\n\tpass\n", writes)) == 3
            and not _tool_problems(clean, "func _a(args):\n\tpass\n", writes)
            and len(_tool_problems(rows, 'func _a(args):\n\treply("ok")\n\treply("gone")\n', writes, unsaid, "x/y")) == 4
            and not _tool_problems(rows, 'func _a(args):\n\treturn {"text": reply("ok")}\n', writes, said, "x/y")
            and len(_tool_problems(sets, "func _a(args):\n\t_block[args.x] = 1\nfunc _b():\n\tstore.set_field(k, f, v)\n",
                                   bound)) == 1
            and not _tool_problems(sets, "func _a(args):\n\treturn store.set_field(k, f, v)\n", bound)
            and _unbound(bound, {"src/a/a_card.gd": "func _b():\n\tthings.set_value(k, f, p, v)\n"}) == ["set_field"]
            and not _unbound(bound, {"src/a/a_card.gd": "func _b():\n\tthings.set_field(k, f, v)\n"}))
    base = find("agent_toolset")
    writes = base.const("WRITES", {})
    if not writes:
        warn(f"{base.rel}: no WRITES - what a tool changes is named nowhere")
    # (what the base asks of every toolset's rules: asked wherever they write it, never required)
    base_asks = "\n".join(re.findall(r'\breply\("\w+"', base.text))
    cards = {p.relative_to(ROOT).as_posix(): script_at(p).text for p in sorted(SCRIPTS.glob("*/*.gd"))
             if p.name.endswith(("_card.gd", "_section.gd"))}
    for binding in _unbound(writes, cards):
        warn(f"{base.rel}: WRITES binds `{binding}`, which no card's script calls - a tool and a card set it by one operation")
    for path in sorted(SCRIPTS.glob("*/*.gd")):
        sc = script_at(path)
        if path == base.path:
            continue
        if sc.extends == "AgentToolset":
            rows = sc.const("TOOLS", None)
            if sc.class_name == "DraftTools":
                continue  # its tools are the files of data/toolsets/, below
            if not isinstance(rows, dict) or not rows:
                warn(f"{sc.rel}: a AgentToolset with no TOOLS - its tools are rows")
                continue
            rules = sc.const("RULES", None)
            if not isinstance(rules, str):
                warn(f"{sc.rel}: names no rules file - a toolset's words are its role's (`const RULES := \"<group>/<role>\"`)")
                continue
            told = words.load(rules)
            if told is None:
                continue  # words.load said why
            for problem in _tool_problems(rows, sc.text + "\n" + base_asks, writes, told, rules, base_asks):
                warn(f"{sc.rel}: {problem}")
        elif re.search(r"^func list_tools\(", sc.text, re.M):
            warn(f"{sc.rel}: lists tools in code - a toolset extends AgentToolset and declares its TOOLS as rows")
    for path in sorted((ROOT / "data" / "toolsets").glob("*.json")):
        doc = json.loads(path.read_text(encoding="utf-8"))
        told = words.load(str(doc.get("rules", "")))
        if told is None:
            continue  # words.load said why
        # (a file served with another's rules has no words of its own to miss)
        for problem in _tool_problems(*_drafted(doc, base_asks), writes, told, str(doc["rules"]), base_asks):
            warn(f"{path.relative_to(ROOT).as_posix()}: {problem}")


def _drafted(doc: Dict[str, Any], base_asks: str) -> Tuple[Dict[str, Any], str]:
    """A file of data/toolsets/ [param doc] as `_tool_problems` reads a toolset: its tools as rows one method answers, and the
    replies it asks for as that method's text - those its rows name (`says`), and what looking and handing in say."""
    tools = {k: {**{n: v for n, v in row.items() if n != "when"}, "by": "_answered"} for k, row in doc.get("tools", {}).items()}
    asked: List[str] = []

    def walk(v: Any) -> None:
        if isinstance(v, dict):
            if isinstance(v.get("says"), str):
                asked.append(v["says"].split(".replies.")[-1] if ".replies." in v["says"] else v["says"] if "." not in v["says"] else "")
            for x in v.values():
                walk(x)
        elif isinstance(v, list):
            for x in v:
                walk(x)

    walk(doc)
    for row in doc.get("tools", {}).values():
        own = row.get("replies", {})
        if "looks" in row and not row.get("free"):
            asked += ["no_looks"] if "sight" in row else ["no_looks", own.get("unshown", "unshown")]
            asked += [] if "answers" in row else [own.get("looked", "looked")]
        if "fails" in row:
            asked.append(row["fails"])
        if "hands" in row:
            asked += ["handed_in", "unwritten"]
    # ...and what an engine says in its place: a reply its `settles` refuses with, one said by its path
    asked += doc.get("refuses", [])
    said = "\n".join(script_at(p).text for p in script_paths())
    asked += re.findall(rf'"{re.escape(str(doc["rules"]))}\.replies\.(\w+)"', said)
    # ...one a gatherer's script says of the rules file its own row names (where its `_say` says replies), and one
    # another reply is made of
    gathers = dict(re.findall(r'"(\w+)": \["res://([^"]+)", "\w+"\]',
        (ROOT / "src" / "note" / "pipeline.gd").read_text(encoding="utf-8")))
    for name in sorted(set(re.findall(r'"asks": "(\w+)"', json.dumps(doc))) & set(gathers)):
        path = gathers[name]
        text = (ROOT / path).read_text(encoding="utf-8")
        if re.search(r"^(?:static )?func _say\(.*\n.*\.replies\.", text, re.M):
            asked += re.findall(r'\b_say\("(\w+)"', text)
    words_of = ROOT / "rules" / (str(doc["rules"]) + ".md")
    asked += re.findall(r"\{\{> replies\.(\w+)\}\}", words_of.read_text(encoding="utf-8")) if words_of.exists() else []
    return tools, "func _answered(args):\n" + "\n".join(f'\treply("{a}")' for a in asked if a) + "\n" + base_asks


def _tool_problems(rows: Dict[str, Any], code: str, writes: Dict[str, Any], told: Optional[Dict[str, Any]] = None,
                   rules: str = "", optional: str = "") -> List[str]:
    """What is wrong with a toolset's rows [param rows], its script's text [param code] beside them, and, where it names its
    rules file [param rules], that file's words [param told]."""
    out = []
    for key, row in rows.items():
        if not isinstance(row, dict):
            out.append(f"TOOLS['{key}'] is no row")
            continue
        if row.get("writes") not in writes:
            out.append(f"TOOLS['{key}'] writes '{row.get('writes')}', which no row of AgentToolset.WRITES names")
        for name in ("by", "when"):
            method = row.get(name)
            if name == "when" and method is None:
                continue
            if not isinstance(method, str) or not re.search(rf"^func {re.escape(method)}\(", code, re.M):
                out.append(f"TOOLS['{key}'] names `{name}: {method}`, which is no method of its script")
        args = row.get("args", {})
        for need in row.get("required", []) or []:
            if isinstance(args, dict) and need not in args:
                out.append(f"TOOLS['{key}'] requires `{need}`, which is none of its args")
        bound = writes.get(row.get("writes"))
        binds = bound.get("binds") if isinstance(bound, dict) else None
        body = _func_body(code, str(row.get("by", "")))
        if binds and body is not None and not re.search(rf"\.{re.escape(binds)}\(", body):
            out.append(f"TOOLS['{key}'] writes '{row.get('writes')}' but `{row.get('by')}` never calls `{binds}`, the operation a "
                       f"card's control sets it by")
    if told is not None:
        out += _tool_word_problems(rows, code, told, f"rules/{rules}.md", optional)
    return out


def _func_body(code: str, name: str) -> Optional[str]:
    """The body of function [param name] in script text [param code], None where it has none."""
    m = re.search(rf"^(?:static )?func {re.escape(name)}\(.*?(?=^(?:static )?func |\Z)", code, re.M | re.S)
    return m.group(0) if m else None


def _unbound(writes: Dict[str, Any], cards: Dict[str, str]) -> List[str]:
    """Each binding a row of [param writes] names (`binds`) that none of [param cards] (path -> a card's script text) calls."""
    out = []
    for row in writes.values():
        binds = row.get("binds") if isinstance(row, dict) else None
        if binds and not any(re.search(rf"\.{re.escape(binds)}\(", text) for text in cards.values()):
            out.append(binds)
    return out


def _tool_word_problems(rows: Dict[str, Any], code: str, told: Dict[str, Any], file: str, optional: str = "") -> List[str]:
    """What a toolset's words in its rules file [param told] (named [param file]) lack or hold too many of, for its rows
    [param rows] and its script's text [param code] - the replies [param optional] asks for (the base's) asked for where the
    file writes them, never required."""
    out = []
    tools = told.get("tools") if isinstance(told.get("tools"), dict) else {}
    for key, row in rows.items():
        if not isinstance(row, dict):
            continue
        for name in ("label", "blurb"):
            if name in row:
                out.append(f"TOOLS['{key}'] writes its own {name} - its words are {file}'s")
        mine = tools.get(key)
        if not isinstance(mine, dict) or not all(isinstance(mine.get(n), str) and mine.get(n) for n in ("label", "blurb")):
            out.append(f"TOOLS['{key}'] has no words in {file}: its `tools.{key}.label` and `tools.{key}.blurb`")
            continue
        for path in mine.get("args") or {}:
            if not _argument_at(row.get("args", {}), path):
                out.append(f"{file}: `tools.{key}.args.{path}` names an argument, which is none of TOOLS['{key}']'s arguments")
    for key in tools:
        if key not in rows:
            out.append(f"{file}: `tools.{key}` is the words of no row of TOOLS")
    replies = told.get("replies") if isinstance(told.get("replies"), dict) else {}
    asked = set(re.findall(r'\breply\("(\w+)"', code))
    for name in sorted(asked - set(replies) - set(re.findall(r'\breply\("(\w+)"', optional))):
        out.append(f"asks for the reply `{name}`, which {file} does not write (`replies.{name}`)")
    for name in sorted(set(replies) - asked):
        out.append(f"{file}: the reply `{name}` is asked for by nothing (`reply(\"{name}\")`)")
    for path in sorted(set(re.findall(r'\bsay\("([\w.]+)"', code))):
        node: Any = told
        for part in path.split("."):
            node = node.get(part) if isinstance(node, dict) else None
        if node is None:
            out.append(f"says `{path}`, which {file} does not write")
    return out


def _argument_at(args: Any, path: str) -> bool:
    """Whether [param path] ("places.thing": `thing` in each item of `places`) names an argument of [param args] (a row's)."""
    node: Any = {"properties": args}
    for name in path.split("."):
        while isinstance(node, dict) and isinstance(node.get("items"), dict):
            node = node["items"]
        props = node.get("properties") if isinstance(node, dict) else None
        if not isinstance(props, dict) or name not in props:
            return False
        node = props[name]
    return True


# A string literal of this many words or more is a sentence.
SENTENCE_WORDS = 3
_STRING_LITERAL = r'"(?:[^"\\\n]|\\.)*"'
_LOGGED = re.compile(r"\b(?:push_warning|push_error|printerr|print|print_debug|assert|missing\.append)\(")
_PROMPT_KEY = re.compile(r'"(?:prompt|system)"\s*:\s*')
_PROMPT_VAR = re.compile(r"^[ \t]*(?:var\s+)?\w*(?:prompt|system)\b\s*(?::\s*\w+\s*)?(?::=|\+=|=)(?!=)\s*", re.M)


def _sentence(literal: str) -> bool:
    """Whether a string literal's words (its quotes off, its `%s` and `{{name}}` marks not counted) make a sentence."""
    said = re.sub(r"%[-+ 0#]*\d*(?:\.\d+)?[sdifxXc%]|\{\{?[#^/]?\w+\}?\}", " ", literal[1:-1])
    return len([w for w in said.split() if re.search(r"[A-Za-z]{2}", w)]) >= SENTENCE_WORDS


def _sentences(code: str) -> List[str]:
    """Every sentence literal in [code] (comments out), a line that writes to the log (or to `Rules.missing`) left out."""
    return [m.group(0) for line in code.split("\n") if not _LOGGED.search(line)
            for m in re.finditer(_STRING_LITERAL, line) if _sentence(m.group(0))]


def _expression(code: str, at: int) -> str:
    """The expression of [code] from [at] to a comma or a closing bracket outside brackets, or its line's end."""
    depth, i = 0, at
    while i < len(code):
        m = re.match(_STRING_LITERAL, code[i:])
        if m:
            i += len(m.group(0))
            continue
        c = code[i]
        if c in "([{":
            depth += 1
        elif c in ")]}":
            if depth == 0:
                break
            depth -= 1
        elif depth == 0 and (c == "," or (c == "\n" and not code[:i].rstrip(" \t").endswith("\\"))):
            break
        i += 1
    return code[at:i]


def _words_in_code(rel: str, text_: str) -> Dict[str, List[str]]:
    """The sentences [text_] (the script at [rel]) writes where an agent reads them or where they say an agent's job, by kind:
    `tools` (any in a toolset's script, or in a method of AgentToolset), `again` (a Pipeline row's `.again` written as a
    literal), `prompt` (a literal in a `"prompt"` or `"system"` handed to a job, or in a variable named so)."""
    code = code_of(text_)
    out: Dict[str, List[str]] = {}
    if rel.endswith("_tools.gd"):
        out["tools"] = _sentences(re.sub(r"^const SCHEMA := .*?(?=^\S)", "", code,
            flags=re.M | re.S))  # a file's shape is for who writes one
    elif rel.endswith("/agent_toolset.gd"):
        out["tools"] = _sentences(code[code.find("\nfunc "):])  # its WRITES are a registry's rows, for the docs
    out["again"] = re.findall(r"\.again\s*=\s*\"[^\"\n]*", code)
    prompts: List[str] = []
    for rx in (_PROMPT_KEY, _PROMPT_VAR):
        for m in rx.finditer(code):
            value = _expression(code, m.end())
            if not value.lstrip().startswith("{"):
                prompts += [x.group(0) for x in re.finditer(_STRING_LITERAL, value) if _sentence(x.group(0))]
    out["prompt"] = prompts
    return {k: v for k, v in out.items() if v}


def _job_problems(text_: str) -> List[str]:
    """Each job's words [text_] reads (`Rules.job("role", "name")`) that its role's rules file does not write."""
    out = []
    for role, name in re.findall(r'\bRules\.job\("([\w/]+)"(?:\s*,\s*"(\w+)")?', text_):
        told = words.load(role) or {}
        job = told.get("job") if isinstance(told.get("job"), dict) else {}
        if (name or "again") not in job:
            out.append(f"reads the job's words `{name or 'again'}` of {role}, which rules/{role}.md does not write "
                       f"(`job.{name or 'again'}`)")
    return out


def _rules_unfound(text_: str, held: set) -> List[str]:
    """The rules files [text_]'s `const RULES` and `const WORDS` name (`group/role`, a trailing `.` a prefix of its keys) that
    are not among [held] (each `group/role`)."""
    out = []
    for m in re.finditer(r'^const (?:RULES|WORDS) := "([^"]+)"', text_, re.M):
        key = m.group(1).rstrip(".")
        if key not in held:
            out.append(key)
    return out


def check_words() -> None:
    """WHAT AN AGENT IS TOLD IS IN rules/, and so is what an agent's job is said to be: no sentence is written in code where an
    agent reads it - in a toolset's script (its rows' words, its replies; `AgentToolset`, `words`), or as a prompt handed to a job
    (`"prompt"` and `"system"`, or a variable named so) - or where it says to the person what an agent's job does (a Pipeline
    row's `.again`, read by `Rules.job`). A sentence is a string literal of SENTENCE_WORDS words or more; a line that writes to
    the log (or to `Rules.missing`) is not read. Every job's words read by name are written in their role's rules file.

    The control, run first: the reader reads planted rules as `Rules` does, and refuses a section never closed; a toolset
    with one sentence in a row and one in a reply, a row's `.again` written out, a prompt written out in a job and in a
    variable, must each be found, and their twins reading rules (and a registry row keyed `system`, and a sentence written
    to the log) must not.
    """
    planted = ("{{! why, naming {{n}} }}\n# a\n\none\n  two\n\n# tools.b.args.c.d\n\nx\n{{#each c}}\n- {{n}}\n{{/each}}\n"
               "```\n  e\n```\n")
    unread = False
    try:
        words.parse("# a\n\n{{#on}}\nx\n")
    except words.RulesError:
        unread = True
    control("check_words reader", unread and words.nested({k: words.written(v) for k, v in words.parse(planted).items()})
            == {"a": "one two", "tools": {"b": {"args": {"c.d": "x\n- {{n}}\n  e"}}}})
    wrong = ('const TOOLS := {"a": {"blurb": "Look at one thing closely.", "by": "_a"}}\n'
             'func _a():\n\treturn {"text": "Nothing called %s is here." % n}\n')
    right = ('const TOOLS := {"a": {"by": "_a"}}\nfunc _a():\n\tpush_warning("could not write the file here")\n'
             '\treturn {"text": reply("none", {"name": n})}\n')
    found = _words_in_code("src/a/a_tools.gd", wrong)
    jobs = _words_in_code("src/a/a.gd", 'func r():\n\tr.again = "Make it again from its words."\n'
                          '\tAgentJobs.submit({"kind": "text", "prompt": "Write the whole thing now, " + x})\n'
                          '\tvar prompt := "Pick up where you left off."\n')
    fine = _words_in_code("src/a/a.gd", 'func r():\n\tr.again = Rules.job("a/b")\n'
                          '\tAgentJobs.submit({"prompt": Rules.say("a/b.prompt", v)})\n'
                          'const FONTS := {"system": {"label": "A font of the machine"}}\n')
    control("check_words", len(found.get("tools", [])) == 2 and not _words_in_code("src/a/a_tools.gd", right)
            and len(jobs.get("again", [])) == 1 and len(jobs.get("prompt", [])) == 2 and not fine)
    control("check_words rules named", _rules_unfound('const RULES := "a/b"\nconst WORDS := "a/c."\n', {"a/b"}) == ["a/c"]
            and not _rules_unfound('const WORDS := "a/b."\n', {"a/b"}))
    held = {f.relative_to(ROOT / "rules").with_suffix("").as_posix() for f in (ROOT / "rules").rglob("*.md")}
    for path in script_paths():
        rel = path.relative_to(ROOT).as_posix()
        text_ = script_at(path).text
        for problem in _job_problems(text_):
            warn(f"{rel}: {problem}")
        for key in _rules_unfound(text_, held):
            warn(f"{rel}: names rules/{key}.md (`RULES` or `WORDS`), which is not there - the words it reads are missing")
        found = _words_in_code(rel, text_)
        if not found:
            continue
        counts = ", ".join(f"{k} {len(v)}" for k, v in found.items())
        rules = const(text_, "RULES", None) if rel.endswith("_tools.gd") else None
        first = next(iter(found.values()))[0]
        warn(f"{rel}: sentences an agent reads, or that say an agent's job, are written in code ({counts}; {first[:60]}...) - "
             f"they are rules/{rules or '<role>'}.md's (Rules, AgentToolset.reply, Rules.job)")


def check_registries() -> None:
    """What a registry's rows must agree with outside them, checked as the pages draw the rows: each Look filter's uniform
    declared by the shader that renders it and every uniform there driven by a filter (an unknown name is a silent no-op in
    `set_shader_parameter`); every script mark labeled, grouped and said; an act's longest as long as `Motions.MAX_LENGTH` keeps
    it.

    Each one's control, run first: a planted wrong must be caught and its clean twin must not.
    """
    control("check_registries uniforms", _filter_wrongs({"a": {"uniform": "u_a"}}, "uniform float u_b;")
            and not _filter_wrongs({"a": {"uniform": "u_a", "label": "A", "blurb": "b", "default": 0.5}}, "uniform float u_a;"))
    filters = ROOT / "data" / "filters.json"
    shader = ROOT / "shaders" / "stage_filter.gdshader"
    rows = json.loads(filters.read_text()).get("filters", {}) if filters.exists() else {}
    for w in _filter_wrongs(rows if isinstance(rows, dict) else {}, shader.read_text() if shader.exists() else ""):
        warn(w)
    for key, f in (find("script_marks").const("REGISTRY", {}) or {}).items():
        for name in ("label", "group", "blurb"):
            if not isinstance(f.get(name), str):
                warn(f"ScriptMarks.REGISTRY['{key}'] has no {name}")
    length = json.loads((ROOT / "data" / "forms" / "act.json").read_text()).get("length", {})
    most = find("motions").const("MAX_LENGTH", None)
    if most is None or not length or float(length.get("max", -1)) != float(most):
        warn(f"data/forms/act.json's length has a max ({length.get('max') if length else None}) is not Motions.MAX_LENGTH ({most})")


# The stage filter's floats that are no filter's amount: how lit the picture is (`Filters.light`).
NOT_FILTERS = ("u_light",)


def _filter_wrongs(rows: Dict[str, Any], shader: str) -> List[str]:
    """What is wrong between the Look's filters [param rows] (data/filters.json, `Filters.REGISTRY`) and the shader [param shader]
    that renders them."""
    out = []
    uniforms = {k: str(r.get("uniform", "")) for k, r in rows.items()}
    for k, r in rows.items():
        if f"uniform float {uniforms[k]}" not in shader:
            out.append(f"data/filters.json maps '{k}' to {uniforms[k]}, which shaders/stage_filter.gdshader does not declare - the control is a no-op")
        for field in ("label", "blurb", "default"):
            if field not in r:
                out.append(f"data/filters.json's row '{k}' has no `{field}`")
    for m in re.finditer(r"uniform float (u_\w+)", shader):
        if m.group(1) not in uniforms.values() and m.group(1) not in NOT_FILTERS:
            out.append(f"shaders/stage_filter.gdshader declares {m.group(1)}, which no row of data/filters.json drives - it can never be set")
    return out


def check_design() -> None:
    """The design page's rules name only what is there (scripts/autodoc/design.json): each owner a class, each thing that holds a
    rule a check or reader of this tool, one of its pattern rules (`rule:NAME`), or a test in the repository.

    The control, run first: an owner no script declares and a check that is not here must be caught, and their clean twins must
    not.
    """
    here = {n for n, v in globals().items() if callable(v)} | {"format_definitions"}
    rules = {r.name for r in RULES}
    control("check_design", len(_design_wrongs({"r": [{"rule": "x", "owners": ["Gone"], "held": ["check_gone"]}]}, {"Shell"},
        here, rules)) == 2
            and not _design_wrongs({"r": [{"rule": "x", "owners": ["Shell"], "held": ["check_framework", "rule:paths"]}]},
                {"Shell"}, here, rules))
    path = ROOT / "scripts" / "autodoc" / "design.json"
    from autodoc.gd import class_index
    for w in _design_wrongs(json.loads(path.read_text()), set(class_index()), here, rules):
        warn(f"scripts/autodoc/design.json: {w}")


def _design_wrongs(d: Dict[str, Any], classes: set, here: set, rules: set) -> List[str]:
    out = []
    for group in d.values():
        for r in group:
            for o in r.get("owners", []):
                if o not in classes:
                    out.append(f"'{r['rule']}' is owned by {o}, which no script declares")
            for h in r.get("held", []):
                ok = (h[5:] in rules) if h.startswith("rule:") else (ROOT / h).exists() if "/" in h else h in here
                if not ok:
                    out.append(f"'{r['rule']}' is held by {h}, which is no check, rule or test here")
    return out


def check_headers() -> None:
    """Every script under src/ opens with its header, and the header with its summary line: `## Name - what it is` (the name at
    most 48 characters, no colon), the line a list of scripts shows (docs/index.md).

    The control, run first: a header that opens with a sentence, one that opens `Name:` and a script with none must each be
    caught, and a header that opens `Name - ` must not.
    """
    control("check_headers", all(_header_wrong(t) for t in ("## Repaints a picture.", "## Props: things", ""))
            and not _header_wrong("## Props - things built from a description."))
    for p in sorted(SCRIPTS.rglob("*.gd")):
        sc = script_at(p)
        w = _header_wrong(f"## {sc.doc[0]}" if sc.doc else "")
        if w:
            warn(f"{sc.rel}: {w}")


def _header_wrong(first: str) -> str:
    """What is wrong with a header whose first line is [param first] ("" for none): "" where nothing is."""
    if not first:
        return "no header: a script opens with `## Name - what it is` under its extends and class_name"
    if not re.match(r"^## [^:]{1,48}? - \S", first):
        return f"its header opens \"{first[:60]}\": a header opens `## Name - what it is`"
    return ""


# ---------------------------------------------------------------------------
# The hot path is typed: what a frame works out reads typed objects, never rows by name
# ---------------------------------------------------------------------------

# A string literal, and what a frame must never do with one or make: a read by name (`d["k"]`, `.get("k")`, `.has("k")`,
# `"k" in d`), a Callable (`.bind(`, `Callable(`, a lambda) and a parse (`Expression`, `Formula.compile`, `JSON.parse_string`,
# `str_to_var`).
_HOT_STR = r'"(?:[^"\\\n]|\\.)*"|\'(?:[^\'\\\n]|\\.)*\''
_HOT_TRIPLE = re.compile(r'"""(?:[^\\]|\\.)*?"""', re.S)
_HOT_COMMENT = re.compile(f"({_HOT_STR})|#[^\n]*")
_HOT_AT = re.compile(r"\n\t*(?:class|extends|static|func) ")
_HOT_HEADER = re.compile(r"(\t*)(?:(class)\s+(\w+)(?:\s+extends\s+([\w.]+|\"[^\"]+\"))?\s*:|(extends)\s+([\w.]+|\"[^\"]+\")"
                         r"|(?:static\s+)?func\s+(\w+)\s*\(([^)\n]*))")
_HOT_READ = re.compile(r'(?<=[\w)\]])\[\s*&?"(?P<k1>[^"\\]+)"\s*\]|\.(?:get|has)\(\s*&?"(?P<k2>[^"\\]+)"(?=\s*[,)])'
                       r'|&?"(?P<k3>[^"\\]+)"\s+(?:not\s+)?in\s+(?P<into>\w+)')
_HOT_CALLABLE = re.compile(r"\.bind\(|\bCallable\(|\bfunc\s*\(")
_HOT_PARSE = re.compile(r"\bExpression\.new\(|\bFormula\.compile\(|\bJSON\.parse_string\(|\bstr_to_var\(")
_HOT_NAMED_CALL = re.compile(r'(?<![\w.])(?:self\.)?(\w+)\(\s*&?"([^"\\]+)"')
_HOT_CALL = re.compile(r"(?<![\w.])(?:self\.)?(\w+)\(")
# A Callable a class holds (`var open_now: Callable`, `var fade_out := func(...)`), what is set on one (`book.open_now = _own`,
# `= self._own`, `= obj.method`, `= _own.bind(...)`, a lambda) and a call of one (`state.pen_xf.call(`, `page_pad.call(`).
_HOT_HOLDS = re.compile(r"var\s+(?P<f>\w+)\s*(?::\s*Callable\b\s*(?:=\s*(?P<v>.+))?|:=\s*(?P<l>func\b.*))$")
_HOT_SET = re.compile(r"(?:(?:self\.)?(?:[\w.]*\.)?(?P<o>\w+)\.)?(?P<f>\w+)\s*=(?!=)\s*(?P<v>.+)$")
_HOT_METHOD = re.compile(r"(?:(?P<o>\w+)\.)?(?P<m>\w+)(?:\.bind\(.*\))?")
_HOT_LAMBDA = re.compile(r"func\b\s*\w*\s*\([^()]*\)\s*(?:->\s*[\w.\[\]]+\s*)?:\s*(?P<body>.*)$")
_HOT_HELD_CALL = re.compile(r"(?:\b(?P<o>\w+)\.)?\b(?P<f>\w+)\.callv?\(")
# What a receiver is, for a held Callable's call or set: a function's parameters and return type, a `var`'s type.
_HOT_FUNC_TYPES = re.compile(r"(?:static\s+)?func\s+(\w+)\s*\(([^)]*)(?:\)\s*(?:->\s*([\w.]+))?)?")
_HOT_PARAM = re.compile(r"(\w+)\s*:\s*([\w.]+)")
_HOT_ANNOTATION = re.compile(r"^(?:@\w+(?:\([^)]*\))?\s+)+")
_HOT_TYPED = re.compile(r"var\s+(?P<x>\w+)\s*(?::\s*(?P<t>[\w.]+)\s*(?:=.*)?|:?=\s*(?:(?P<n>[\w.]+)\.new\(.*|(?:self\.)?"
                        r"(?P<f>\w+)\(.*|.*\bas\s+(?P<a>[\w.]+)))")
_HOT_CLASS_LINE = re.compile(r"(\t*)class\s+(\w+)")
_HOT_IF =re.compile(r"(?:if|elif)\s+(.+?):\s*(.*)$")
_HOT_BUILT = re.compile(r"var\s+(\w+)\s*(?::\s*[\w\[\]]+\s*)?:?=\s*[{\[]")
_HOT_RECEIVER = re.compile(r"(\w+)(?:\.\w+|\[[^\]]*\]|\([^()]*\))*$")
# An `if` that asks whether something changed, landed, is building or finished (or a profile is kept): what is under it runs when
# that happens, not every frame. A first build (`== null`, a bare `.is_empty()`, `not _built`) is one too - of a member, held
# across frames; asked of a parameter or a local its block gives another value (HOT_ON what it asks of, _HOT_LOCAL a local), it
# is a fallback, run whenever the first answer is missing ([_hot_fallback]).
HOT_GATE = re.compile(r"change|dirty|stale|version|stamp|landed|fresh|\b_?built\b|_seen|profil|task|complete|\bdone\b|finished"
                      r"|alive\(|_pid\b", re.I)
HOT_FIRST = re.compile(r"==\s*null|(?<!not )(?<![\w.])[\w.]+\.is_empty\(\)|^not\s+(?:self\.)?_\w+$")
HOT_ON = re.compile(r"([\w.]+)\s*==\s*null|(?<!not )(?<![\w.])([\w.]+)\.is_empty\(\)")
_HOT_LOCAL = re.compile(r"var\s+(\w+)|for\s+(\w+)")
# An `if` that returns (or continues) where nothing changed or landed (a revision held from before, `_plan_rev`, the same): what
# follows it runs only when something did.
HOT_SAME = re.compile(r"\bnot\s+[\w.]*(?:change|landed|done|finished|dirty|stale|is_task_completed|profil)|==\s*_seen\b"
                      r"|\b_seen\s*==|(?<!not )\b(?:\w+\.)?alive\(|==\s*(?:self\.)?_\w*rev\b|\b_\w*rev\s*==", re.I)
# What runs only when data arrives, by its shape: a memo returning its hit (`if m.has(k): return m[k]`), filled on a miss (`if not
# m.has(k): m[k] = ...`, `if not p.has_room: p.keep_room(...)`); a value held from before returned when it is still good (`var got
# = e.get(k)`, then `if got is Dictionary and ...: return got`); a slot taken and emptied (`var job = _pending`, `_pending =
# null`, then `if job == null: return`, or `if _sought >= 0.0:` whose block sets `_sought = -1.0`); a `for` over what is pending
# that the function then empties (a drain, as a `while` is).
HOT_MEMO = re.compile(r"(?P<m>[\w.]+)\.has\((?P<k>[^()]*)\)")
HOT_FILL = re.compile(r"not\s+(?P<m>[\w.]+)\.has\((?P<k>[^()]*)\)")
HOT_KEEP = re.compile(r"not\s+(?P<o>\w+)\.has_(?P<f>\w+)")
HOT_HIT = re.compile(r"(?:(?P<a>\w+)\s+is\s+[\w.]+|(?P<b>\w+)\s*!=\s*null|not\s+(?P<c>\w+)\.is_empty\(\))(?:\s+and\s|$)")
HOT_HELD = re.compile(r"(?P<x>[\w.]+)\.get\((?P<k>[^(),]+)(?:,.*)?\)|(?P<y>[\w.]+)\[(?P<j>[^\[\]]+)\]|(?:self\.)?(?P<m>_\w+)")
HOT_EMPTY = re.compile(r"(?:self\.)?(?P<m>_\w+)\s*=\s*(?:null|false|-1(?:\.0)?|\{\}|\[\]|\"\")")
HOT_TOOK = re.compile(r"(?P<a>\w+)\s*==\s*null|not\s+(?P<b>\w+)|(?P<c>\w+)\.is_empty\(\)")
HOT_DRAIN = re.compile(r"for\s+\w+(?:\s*:\s*[\w.\[\]]+)?\s+in\s+(?:[\w.]*\.)?(?P<q>\w*(?:pending|queue|arrived|due)\w*)\s*:")
# A cut, a seek or a restart, by the function's name (or the held Callable's): the show jumps there, and what it builds is not a
# frame's.
HOT_CUT = re.compile(r"_?(?:begin|finish)_transition|_?goto_\w+|_?seek_\w+|_?restart")
_HOT_DECL = re.compile(r"var\s+(\w+)\s*(?::\s*[\w\[\]]+\s*)?:?=\s*(.+)$")
# The classes whose `_process` polls what a panel or a window shows: the engine's frame there is no show's.
HOT_PANELS = re.compile(r"Control|Window|CanvasLayer|Popup\w*|\w*(?:Container|Dialog|Button|Edit|Label|Rect|Panel|Slider|List|Tree"
                        r"|Box)")


class _HotFn:
    """A function of a script: its name, its header's line, the name of its first parameter where that is a String (else ""), and
    its body, read when first asked."""

    __slots__ = ("name", "line", "first", "_lines", "_ind", "_body", "_hot", "_params")

    def __init__(self, name: str, line: int, first: str, lines: List[str], ind: int) -> None:
        self.name, self.line, self.first, self._lines, self._ind = name, line, first, lines, ind
        self._body: Optional[List[Tuple[int, int, str]]] = None
        self._hot: Optional[List[Tuple[int, str, bool]]] = None
        self._params: Optional[set] = None

    @property
    def params(self) -> set:
        """The names of the function's parameters, as far as its header's line says them."""
        if self._params is None:
            head = _HOT_FUNC_TYPES.match(self._lines[self.line - 1].strip()) if self.line > 0 else None
            self._params = {q.split(":")[0].split("=")[0].strip() for q in head.group(2).split(",")} - {""} if head else set()
        return self._params

    @property
    def body(self) -> List[Tuple[int, int, str]]:
        """Each statement: (line, indent, its code without comments), one carried over lines (a `\\` or an open bracket)
        joined."""
        if self._body is None:
            out: List[Tuple[int, int, str]] = []
            carried, lines, i = False, self._lines, self.line
            while i < len(lines):
                raw = lines[i]
                i += 1
                s = raw.strip()
                if not s or s[0] == "#":
                    continue
                ind = len(raw) - len(raw.lstrip("\t"))
                if ind <= self._ind and not carried:
                    break
                code = _HOT_COMMENT.sub(lambda m: m.group(1) or "", s).rstrip() if "#" in s else s
                if carried:
                    code = out[-1][2].rstrip("\\").rstrip() + " " + code
                    out[-1] = (out[-1][0], out[-1][1], code)
                else:
                    out.append((i, ind, code))
                if code.endswith("\\"):
                    carried = True
                elif "(" in code or "[" in code or "{" in code:
                    bare = re.sub(_HOT_STR, '""', code) if '"' in code or "'" in code else code
                    carried = sum(map(bare.count, "([{")) > sum(map(bare.count, ")]}"))
                else:
                    carried = False
            self._body = out
        return self._body

    @property
    def hot(self) -> List[Tuple[int, str, bool]]:
        """The statements that run whenever the function does, each (line, code, inside a `while` or a drain): none under an
        `if` HOT_GATE or HOT_FIRST asks (but a fallback, [_hot_fallback]), a slot's take or a memo's fill, none after an `if`
        that returns (or continues) where HOT_SAME asks, a memo or a held value hits or nothing was taken."""
        if self._hot is None:
            out: List[Tuple[int, str, bool]] = []
            stack: List[Tuple[float, bool, bool]] = []  # (indent, gated, a while's)
            body = self.body
            decl: Dict[str, str] = {}  # a local: what it was set to
            emptied: set = set()  # the members this function has emptied so far
            for j, (ln, ind, code) in enumerate(body):
                while stack and stack[-1][0] >= ind:
                    stack.pop()
                if any(g for _i, g, _w in stack):
                    continue
                out.append((ln, code, any(w for _i, _g, w in stack)))
                if code.startswith("var "):
                    d = _HOT_DECL.match(code)
                    if d:
                        decl[d.group(1)] = d.group(2).strip()
                    continue
                if code[0] == "_" or code.startswith("self."):
                    e = HOT_EMPTY.fullmatch(code)
                    if e:
                        emptied.add(e.group("m"))
                    continue
                if code.startswith("while ") or (code.startswith("for ") and self._drains(code, j)):
                    stack.append((ind, False, True))
                    continue
                m = _HOT_IF.match(code)
                if not m:
                    continue
                cond, rest = m.group(1), m.group(2)
                ret = rest
                k = j + 1
                if not rest:
                    while k < len(body) and body[k][1] > ind:
                        k += 1
                    ret = body[k - 1][2] if k > j + 1 and body[k - 1][1] == ind + 1 else ""
                returns = ret.startswith(("return", "continue"))
                if returns and (HOT_SAME.search(cond) or _hot_hit(cond, ret, decl, body, k)
                                or _hot_took(cond, decl, emptied)):
                    stack.append((ind - 0.5, True, False))  # what follows in this block runs only when it changed
                elif not rest and (HOT_GATE.search(cond) or _hot_takes(cond, body, j, k)
                                   or HOT_FIRST.search(cond) and not _hot_fallback(cond, body, j, k, self.params)):
                    stack.append((ind, True, False))
            self._hot = out
        return self._hot

    def _drains(self, code: str, j: int) -> bool:
        """Whether the `for` at statement [j] runs over what is pending and the function empties that after it (a drain)."""
        m = HOT_DRAIN.match(code)
        if not m:
            return False
        rx = re.compile(rf"(?:[\w.]*\.)?{m.group('q')}\s*=[^=]|{m.group('q')}\.clear\(\)")
        return any(rx.match(c) for _l, _i, c in self.body[j + 1:])


def _hot_fallback(cond: str, body: List[Tuple[int, int, str]], j: int, k: int, params: set) -> bool:
    """Whether the `if [cond]` at statement [j] of [body] (its block to [k]), a first build by HOT_FIRST, is a fallback: it asks
    only of parameters or locals (a loop's among them) and its block gives each another value, never stored anywhere after - so
    it runs whenever the first answer is missing (`var pose = _pick_up_pose(base)`, then `if pose == null: pose =
    _set_down_pose(base)`). Asked of a member (`_x`, `self._x`, `x.y`), it is a memo's fill; so is a block that builds without
    giving the local a value, and a local stored after (`if got == null: got = _make(k)` and `_made[k] = got`)."""
    ons = [a or b for a, b in HOT_ON.findall(cond)]
    local = set(params)
    for _l, _i, c in body[:j]:
        m = _HOT_LOCAL.match(c)
        if m:
            local.add(m.group(1) or m.group(2))
    for on in ons:
        if on not in local:
            return False
        w = re.escape(on)
        if not any(re.match(rf"{w}\s*=[^=]", c) for _l, _i, c in body[j + 1:k]):
            return False  # (the block builds something else: a first build)
        kept = re.compile(rf"(?:self\.)?([\w.]+)(?:\[[^\]]*\])*\s*=\s*{w}(?:\s+as\s+[\w.]+)?"
                          rf"|.*\.(?:append|push_back)\(\s*{w}\s*\)")
        if any((m := kept.fullmatch(c)) and m.group(1) not in local for _l, _i, c in body[j + 1:]):
            return False  # (the value is kept: a memo's fill)
    return bool(ons)


def _hot_hit(cond: str, ret: str, decl: Dict[str, str], body: List[Tuple[int, int, str]], k: int) -> bool:
    """Whether an `if [cond]` that returns [ret] returns a memo's hit (`if m.has(k): return m[k]`) or a value held from before
    still good (`var got = e.get(k)`, then `if got is Dictionary and ...: return got`), the function storing it there after (from
    statement [k] of [body]) on a miss: a branch on a value never stored is no memo."""
    m = HOT_MEMO.fullmatch(cond)
    if m and re.fullmatch(rf"return\s+{re.escape(m.group('m'))}\[{re.escape(m.group('k'))}\](?:\s+as\s+\w+)?", ret):
        return _hot_stores(m.group("m"), m.group("k"), body, k)
    m = HOT_HIT.match(cond)
    if not m:
        return False
    v = m.group("a") or m.group("b") or m.group("c")
    h = HOT_HELD.fullmatch(decl.get(v, ""))
    if not h or not re.fullmatch(rf"return\s+{v}(?:\s+as\s+\w+)?", ret):
        return False
    return _hot_stores(h.group("m") or h.group("x") or h.group("y"), h.group("k") or h.group("j"), body, k)


def _hot_stores(into: str, key: Optional[str], body: List[Tuple[int, int, str]], k: int) -> bool:
    """Whether a statement of [body] from [k] stores into [into] at [key] (`into[key] = ...`), or into the member [into] where
    [key] is None."""
    at = rf"\[\s*{re.escape(key.strip())}\s*\]" if key is not None else ""
    rx = re.compile(rf"(?:self\.)?{re.escape(into)}{at}\s*=[^=]")
    return any(rx.match(body[i][2]) for i in range(k, len(body)))


def _hot_took(cond: str, decl: Dict[str, str], emptied: set) -> bool:
    """Whether an `if [cond]` that returns asks whether a slot taken and emptied was empty (`var job = _pending`,
    `_pending = null`, then `if job == null: return`)."""
    m = HOT_TOOK.fullmatch(cond)
    if not m:
        return False
    v = decl.get(m.group("a") or m.group("b") or m.group("c"), "")
    return bool(v) and v.removeprefix("self.") in emptied


def _hot_takes(cond: str, body: List[Tuple[int, int, str]], j: int, k: int) -> bool:
    """Whether the block of the `if [cond]` at statement [j] (to [k]) takes a slot it asks of and empties it (`if _sought >= 0.0:`
    with `_sought = -1.0` in it), or fills a memo it missed (`if not m.has(key):` with `m[key] = ...` in it, `if not p.has_room:`
    with `p.keep_room(...)`)."""
    ind = body[j][1] + 1
    kids = [c for _l, i, c in body[j + 1:k] if i == ind]
    f = HOT_FILL.fullmatch(cond)
    if f:
        rx = re.compile(rf"{re.escape(f.group('m'))}\[{re.escape(f.group('k'))}\]\s*=[^=]")
        return any(rx.match(c) for c in kids)
    f = HOT_KEEP.fullmatch(cond)
    if f:
        return any(c.startswith(f"{f.group('o')}.keep_{f.group('f')}(") for c in kids)
    if re.search(r"\bor\b", cond):
        return False  # (what else it asks may hold every frame)
    members = set(re.findall(r"(?<![\w.])_\w+", cond))
    return any(e.group("m") in members for c in kids for e in [HOT_EMPTY.fullmatch(c)] if e)


def _hot_classes(text: str, top: str) -> Dict[str, Tuple[str, Dict[str, _HotFn]]]:
    """{class: (what it extends, {function: _HotFn})} of a script: its own class keyed [top], each inner class by its name."""
    if '"""' in text:
        text = _HOT_TRIPLE.sub(lambda m: '""' + "\n" * m.group(0).count("\n"), text)
    lines = text.split("\n")
    text = "\n" + text
    out: Dict[str, list] = {top: ["RefCounted", {}]}
    stack: List[Tuple[int, str]] = [(-1, top)]
    pos, line = 0, 0
    for at in _HOT_AT.finditer(text):
        m = _HOT_HEADER.match(text, at.start() + 1)
        if m is None:
            continue
        line += text.count("\n", pos, m.start())
        pos = m.start()
        ind = len(m.group(1))
        while ind <= stack[-1][0]:
            stack.pop()
        if m.group(2):
            out[m.group(3)] = [(m.group(4) or "RefCounted").strip('"'), {}]
            stack.append((ind, m.group(3)))
        elif m.group(5):
            if ind == stack[-1][0] + 1:
                out[stack[-1][1]][0] = m.group(6).strip('"')
        else:
            p = m.group(8).split(",")[0]
            first = p.split(":")[0].strip() if re.search(r":\s*(?:String|StringName)\b", p) else ""
            out[stack[-1][1]][1][m.group(7)] = _HotFn(m.group(7), line, first, lines, ind)
    return {k: (v[0], v[1]) for k, v in out.items()}


class _HotSets:
    """What a script holds and sets of Callables, read line by line: its lines (as [_hot_classes] reads them); each line that may
    hold or set one, (the class it is in, its line, its indent, the member, what is set on it, whether the line declares the
    member a Callable - `var f: Callable`, `var f := func` - and what the member is on: `self`, a type, `fn()` for what a
    function gives, `member:x` for the class's member x); and, by class, each member's type and each function's return type,
    for a receiver. A set (`x.f = v`, `f = v`) is any member's: which are Callables is known once every script is read."""

    __slots__ = ("lines", "sets", "members", "returns")

    def __init__(self, text: str, top: str) -> None:
        if '"""' in text:
            text = _HOT_TRIPLE.sub(lambda m: '""' + "\n" * m.group(0).count("\n"), text)
        self.lines = text.split("\n")
        self.sets: List[Tuple[str, int, int, str, str, bool, str]] = []
        self.members: Dict[str, Dict[str, str]] = {}
        self.returns: Dict[str, Dict[str, str]] = {}
        stack: List[Tuple[int, str]] = [(-1, top)]
        local: Dict[str, str] = {}  # the function's own: each parameter's and local's type
        for i, raw in enumerate(self.lines, 1):
            s = raw.strip()
            if not s or s[0] == "#":
                continue
            ind = len(raw) - len(raw.lstrip("\t"))
            while ind <= stack[-1][0]:
                stack.pop()
            m = _HOT_CLASS_LINE.match(raw)
            if m:
                stack.append((ind, m.group(2)))
                continue
            c, member = stack[-1][1], ind == stack[-1][0] + 1
            code = _HOT_COMMENT.sub(lambda m: m.group(1) or "", s).rstrip() if "#" in s else s
            code = _HOT_ANNOTATION.sub("", code) if code[0] == "@" else code
            if member and (m := _HOT_FUNC_TYPES.match(code)):
                local = {p: t for p, t in _HOT_PARAM.findall(m.group(2))}
                if m.group(3):
                    self.returns.setdefault(c, {})[m.group(1)] = m.group(3)
                continue
            if code.startswith("var "):
                d = _hot_typed(code)
                if d:
                    (self.members.setdefault(c, {}) if member else local)[d[0]] = d[1]
                h = _HOT_HOLDS.fullmatch(code)
                if h and member:
                    self.sets.append((c, i, ind, h.group("f"), (h.group("v") or h.group("l") or "").strip(), True, "self"))
                continue
            h = _HOT_SET.fullmatch(code) if "=" in code else None
            if h:
                on = h.group("o") or "self"
                self.sets.append((c, i, ind, h.group("f"), h.group("v").strip(), False,
                                  "self" if on == "self" else local.get(on, f"member:{on}")))


def _hot_typed(code: str) -> Optional[Tuple[str, str]]:
    """A `var` statement's name and type, where it says one: `var x: T`, `var x := T.new()`, `var x := y as T`, or `fn()` for
    `var x := fn(...)` (what that function of the class gives)."""
    m = _HOT_TYPED.fullmatch(code)
    if not m:
        return None
    return m.group("x"), m.group("t") or m.group("n") or m.group("a") or f"{m.group('f')}()"


def _hot_accessor(fn: _HotFn, known: set) -> bool:
    """Whether [fn] reads a dictionary by its String parameter in its first statements, or hands it to one of [known] that does
    (`setting(key)`, `num(k, d)`): a call of it with a literal is a read by name."""
    p = re.escape(fn.first)
    rx = re.compile(rf"\.(?:get|has)\(\s*{p}\b|\[\s*{p}\s*\]|\b{p}\s+in\s+\w|(?<![\w.])(\w+)\(\s*{p}\b")
    return any(m.group(1) is None or m.group(1) in known for _l, c, _w in fn.hot[:6] for m in rx.finditer(c))


def _hot_finds(fn: _HotFn, accessors: set) -> List[Tuple[int, str]]:
    """What [fn] does on its hot statements that a frame must not: (line, what) - a read by name (`"key"`, `setting("key")`), a
    Callable made, a parse. A read of a dictionary or array the function builds itself (`var d := {...}`) is its own value."""
    built = {m.group(1) for _l, _i, c in fn.body for m in [_HOT_BUILT.match(c)] if m}
    out: List[Tuple[int, str]] = []
    for ln, code, _w in fn.hot:
        if '"' in code:
            for m in _HOT_READ.finditer(code):
                into = m.group("into")
                if into is None:
                    r = _HOT_RECEIVER.search(code, 0, m.start())
                    into = r.group(1) if r else ""
                if into not in built:
                    out.append((ln, f'"{m.group("k1") or m.group("k2") or m.group("k3")}"'))
            if accessors:
                out += [(ln, f'{m.group(1)}("{m.group(2)}")') for m in _HOT_NAMED_CALL.finditer(code) if m.group(1) in accessors]
        if "func" in code or "bind(" in code or "Callable(" in code:
            out += [(ln,
                "func" if m.group(0).startswith("func") else m.group(0).strip(".(")) for m in _HOT_CALLABLE.finditer(code)]
        if "Expression" in code or "Formula" in code or "JSON" in code or "str_to_var" in code:
            out += [(ln, m.group(0).rstrip("(")) for m in _HOT_PARSE.finditer(code)]
    return out


def _hot_path(scripts: Dict[str, str], hooks: List[Tuple[str, Tuple[str, ...], str]]) -> Dict[str, Tuple[str, List[Tuple[int,
        str]]]]:
    """What the frame works out by name, in [scripts] ({`folder/name`: its text}): {`folder/name.function` (an inner class's
    `folder/name.Inner.function`): (the frame functions that reach it, `tick > value`; its finds)}. Pure, for the control.

    A class's frame functions are the [hooks] rows naming it or a class it extends (`Node`'s are every class's but a panel's,
    HOT_PANELS); the functions of the same class they call on a hot statement (not inside a `while` or a drain, which take what
    arrived, and never a cut or a seek, HOT_CUT), and the ones those call, are on the frame too. So is what a hot statement calls
    through a Callable a class holds (`state.open_now.call()`, `page_pad.call()`): every method set on that member anywhere
    (`book.open_now = _open_now_own` in its owner, `= writing_pen_xf` in a part answering in its place, its declaration's
    default), and every lambda set on it."""
    parsed: Dict[str, Dict[str, Tuple[str, Dict[str, _HotFn]]]] = {}
    names: Dict[str, Tuple[str, str]] = {}
    for rel, text in scripts.items():
        m = re.search(r"^class_name\s+(\w+)", text, re.M)
        top = m.group(1) if m else rel
        parsed[rel] = _hot_classes(text, top)
        for c in parsed[rel]:
            names.setdefault(c if c == top else f"{top}.{c}", (rel, c))
        names[f"res://src/{rel}.gd"] = (rel, top)

    def chain(rel: str, c: str) -> List[Tuple[str, str]]:
        """The class and each it extends among [scripts], nearest first."""
        out: List[Tuple[str, str]] = []
        cur: Optional[Tuple[str, str]] = (rel, c)
        while cur and cur not in out:
            out.append(cur)
            ext = parsed[cur[0]][cur[1]][0]
            cur = (cur[0], ext) if ext in parsed[cur[0]] and ext != cur[1] else names.get(ext)
        return out

    def ancestry(rel: str, c: str) -> List[str]:
        out = [k if k == next(iter(parsed[r])) else f"{next(iter(parsed[r]))}.{k}" for r, k in chain(rel, c)]
        r, k = chain(rel, c)[-1]
        ext = parsed[r][k][0]
        return out if (r, ext) in parsed and ext in parsed[r] or ext in names else out + [ext]

    accessors_at: Dict[Tuple[str, str], set] = {}

    def accessors(at: Tuple[str, str]) -> set:
        if at not in accessors_at:
            got: set = set()
            grew = True
            while grew:
                grew = False
                for n, fn in parsed[at[0]][at[1]][1].items():
                    if fn.first and n not in got and _hot_accessor(fn, got):
                        got.add(n)
                        grew = True
            accessors_at[at] = got
        return accessors_at[at]

    # What a member's type is, by class: from every script's lines, with what each holds and sets of Callables.
    read = {rel: _HotSets(text, next(iter(parsed[rel]))) for rel, text in scripts.items()}

    def resolve(rel: str, c: str, on: str, depth: int = 0) -> Optional[Tuple[str, str]]:
        """The class [on] names in class [c] of [rel] (`self`, a type, `fn()`, `member:x`), None where it says none."""
        if on == "self":
            return (rel, c)
        if depth > 4:
            return None
        if on.startswith("member:") or on.endswith("()"):
            by, name = ("members", on[7:]) if on.startswith("member:") else ("returns", on[:-2])
            for r, k in chain(rel, c):
                said = getattr(read[r], by).get(k, {}).get(name)
                if said:
                    return resolve(r, k, said, depth + 1)
            return None
        return names.get(on) or names.get(f"{next(iter(parsed[rel]))}.{on}")

    def akin(a: Optional[Tuple[str, str]], b: Optional[Tuple[str, str]]) -> bool:
        """Whether a Callable held on [a] may be the one set on [b]: either unknown, or one extends the other."""
        return a is None or b is None or a in chain(*b) or b in chain(*a)

    # What each held Callable may run: {member: [(the class it is set on, (script, class, function))]}, a lambda set on one made
    # a function of its class.
    held: set = {f for r in read.values() for _c, _l, _i, f, _v, declares, _o in r.sets if declares}
    runs: Dict[str, List[Tuple[Optional[Tuple[str, str]], Tuple[str, str, str]]]] = {}
    for rel, r in read.items():
        for c, ln, ind, f, v, _declares, on in r.sets:
            if f not in held or not v:
                continue
            lam = _HOT_LAMBDA.match(v)
            m = None if lam else _HOT_METHOD.fullmatch(v)
            if lam:
                fns = parsed[rel][c][1]
                fn, by = f"{f}:func" if f"{f}:func" not in fns else f"{f}:func{ln}", "self"
                fns[fn] = _HotFn(fn, ln, "", r.lines, ind)
                if lam.group("body"):
                    fns[fn]._body = [(ln, ind + 1, lam.group("body"))]
            elif m:
                fn, by = m.group("m"), m.group("o") or "self"
            else:
                continue
            if by == "self":
                at = next(([k] for k in chain(rel, c) if fn in parsed[k[0]][k[1]][1]), [])
            elif by in names:
                at = [names[by]] if fn in parsed[names[by][0]][names[by][1]][1] else []
            else:
                at = [(r2, k) for r2, classes in parsed.items() for k, (_e, fns) in classes.items() if fn in fns]
            runs.setdefault(f, []).extend((resolve(rel, c, on), (r2, k, fn)) for r2, k in at)

    def run_by(node: Tuple[str, str, str], code: str) -> List[Tuple[str, str, str]]:
        """What [code], a statement of function [node], runs through a held Callable."""
        rel, c, f = node
        out: List[Tuple[str, str, str]] = []
        for m in _HOT_HELD_CALL.finditer(code):
            if m.group("f") not in runs or HOT_CUT.fullmatch(m.group("f")):
                continue
            on = m.group("o") or "self"
            if on != "self":
                fn = parsed[rel][c][1][f]
                head = _HOT_FUNC_TYPES.match(fn._lines[fn.line - 1].strip()) if fn.line > 0 else None
                local = {p: t for p, t in _HOT_PARAM.findall(head.group(2))} if head else {}
                local.update(d for _l, _i, s in fn.body if s.startswith("var ") for d in [_hot_typed(s)] if d)
                on = local.get(on, f"member:{on}")
            holder = resolve(rel, c, on)
            out += [t for by, t in runs[m.group("f")] if akin(holder, by)]
        return out

    hook_of: Dict[str, set] = {}
    for base, funcs, _who in hooks:
        hook_of.setdefault(base, set()).update(funcs)
    parent: Dict[Tuple[str, str, str], Optional[Tuple[str, str, str]]] = {}
    todo: List[Tuple[str, str, str]] = []
    for rel, classes in parsed.items():
        for c, (_e, fns) in classes.items():
            line = ancestry(rel, c)
            panel = bool(HOT_PANELS.fullmatch(line[-1]))  # the engine's class it comes down from
            roots = set().union(*(hook_of.get(a, set()) for a in line + ([] if panel else ["Node"]))) & set(fns)
            for r in sorted(roots):
                parent[(rel, c, r)] = None
                todo.append((rel, c, r))
    at_todo = 0
    while at_todo < len(todo):
        node = todo[at_todo]
        at_todo += 1
        rel, c, f = node
        fns = parsed[rel][c][1]
        for _l, code, drains in fns[f].hot:
            if drains:
                continue
            reached = [(rel, c, m.group(1)) for m in _HOT_CALL.finditer(code) if m.group(1) in fns]
            if ".call" in code:
                reached += run_by(node, code)
            for t in reached:
                if t not in parent and not HOT_CUT.fullmatch(t[2]):
                    parent[t] = node
                    todo.append(t)
    out: Dict[str, Tuple[str, List[Tuple[int, str]]]] = {}
    for node in todo:
        rel, c, f = node
        found = _hot_finds(parsed[rel][c][1][f], set().union(*(accessors(k) for k in chain(rel, c))))
        if found:
            top = next(iter(parsed[rel]))
            via, p = [], parent[node]
            while p:
                via.insert(0, p[2] if p[:2] == node[:2] else f"{p[1]}.{p[2]}")
                p = parent[p]
            out[f"{rel}." + (f if c == top else f"{c}.{f}")] = (" > ".join(via), found)
    return out


def _hot_problems(found: Dict[str, Tuple[str, List[Tuple[int, str]]]], listed: List[Tuple[str, int, str]]) -> List[str]:
    """What is wrong between the frame's finds and HOT_PATH. Pure, for the control."""
    out: List[str] = []
    rows = {key: n for key, n, _what in listed}
    if len(rows) != len(listed):
        out.append("docs.py HOT_PATH lists a function twice")
    for key in sorted(found):
        via, finds = found[key]
        script, func = key.split(".", 1)
        where = f"src/{script}.gd:{finds[0][0]} {func}" + (f" (a frame's: {via} > {func.rsplit('.', 1)[-1]})" if via else "")
        said = ", ".join(dict.fromkeys(w for _l, w in finds))
        if key not in rows:
            out.append(f"{where} works out by name what a frame runs ({said}): read a typed field or a packed array built once from "
                       "the data, never a row by its key, a Callable made or a formula parsed in a frame - do not add a row to "
                       "HOT_PATH")
        elif len(finds) > rows[key]:
            out.append(f"{where} works out {len(finds)} things by name a frame runs where HOT_PATH holds {rows[key]} ({said}): "
                       "the list only shrinks - type what was added")
        elif len(finds) < rows[key]:
            out.append(f"docs.py HOT_PATH holds {rows[key]} for {key}, which works out {len(finds)} by name now: lower it to "
                       f"{len(finds)} (the list only shrinks)")
    out += [f"docs.py HOT_PATH lists {key}, which no frame works out by name now: delete its row (the list only shrinks)"
            for key in rows if key not in found]
    return out


def check_hot_path() -> None:
    """THE HOT PATH IS TYPED: what a frame works out reads typed objects and packed arrays built once from the data - rows say
    what to build, never what runs each frame.

    The frame's functions are FRAME_HOOKS' (by the class they are on, and every class extending it; `_process` and
    `_physics_process` on every class but one coming down from a panel or a window, HOT_PANELS), and every function of the same
    class they call, to any depth, on a statement that runs whenever they do - and every method or lambda set anywhere on a
    Callable a class holds that such a statement calls (`state.open_now.call()`, `page_pad.call()`: its owner's own, a part's
    beside it, its declaration's default; never one set on a member of the same name of an unrelated class, where both
    receivers' types are known). A statement runs whenever its function does when it is not under an `if` asking whether
    something changed, landed, is building or finished (HOT_GATE) or a first build (HOT_FIRST) - but a fallback, asked of a
    parameter or a local its block gives another value never stored after (`var pose = _pick_up_pose(base)`, `if pose == null:
    pose = _set_down_pose(base)`), runs whenever the first answer is missing and is followed - not after an `if` that returns
    or continues where nothing changed or landed (HOT_SAME, a revision held from before among it; a guard such as
    `if _rig == null: return` hides nothing), and not inside a `while` (a drain of what arrived). What runs only as data
    arrives is known by its shape too: not after a memo's hit or a held value's returned (`if m.has(k): return m[k]`,
    `if got is BookKit.Standing: return got` from `var got = e.get(k)`, each stored there on a miss), not under a memo's fill
    (`if not m.has(k): m[k] = ...`, `if not p.has_room:` keeping it with `p.keep_room(...)`), not after a slot taken and
    emptied found empty (`var job = _pending`, `_pending = null`, `if job == null: return`), not under an `if` whose block
    empties the slot it asks of (`if _sought >= 0.0:` setting `_sought = -1.0`), not inside a `for` over what is pending that
    the function empties after (HOT_DRAIN), and no call of a cut, a seek or a restart (HOT_CUT). On those statements it
    reports:

    - a read by a string literal - `d["key"]`, `d.get("key", ...)`, `d.has("key")`, `"key" in d` - of anything but a dictionary
      or array the function builds itself (`var d := {...}`), and a call with a literal of a function of the class's that reads
      by its String parameter (`setting("key")`, `num("hue", 0.5)`);
    - a Callable made: `.bind(`, `Callable(`, a lambda (`func(`);
    - a parse: `Expression.new(`, `Formula.compile(`, `JSON.parse_string(`, `str_to_var(`.

    What the frame works out by name today is HOT_PATH, each
    function with its count, and the list only shrinks: a function not on it fails, so does one past its count, one under it
    (lower the count) and one listed that is typed now (delete its row).

    The control, run first: a planted part whose frame reads a row by name through a function it calls (past a guard), makes a
    lambda and parses a formula must be reported; its twin that reads the row where the document changes, a dictionary it built,
    under a change test, after a return where the document is the same and in a panel's `_process` must not; each arrival
    guard's read behind it must not, and the same read beside a look-alike that guards nothing must (a memo never stored, a
    fill that fills nothing, a value made fresh, a slot never emptied, a `for` over what is shown, a revision never held, a call
    that is no cut, a local's fallback beside a member's first build, a local's memo never stored); a frame calling a state's
    held Callables must reach the reads of what its owner, a part beside it and a lambda set on them, by way of the state's own
    default, and not what is set on a member of the same name of another class, and its twin reading typed members must not be
    reported; and a listed function gone, one past its count and one under it must be reported.
    """
    hooks = [("FormatPart", ("advance",), "Format.advance")]
    base = {"format/format_part": "extends Node\nclass_name FormatPart\n"}
    planted = dict(base, **{"x/a": 'extends FormatPart\nvar _rows := {}\nfunc advance(f, d, b):\n\t_aim()\n'
                                    '\tvar k := func(x): return x\n\tFormula.compile(s, n)\n'
                                    'func _aim():\n\tif _rig == null:\n\t\treturn\n\tvar v = _rows["speed"]\n'})
    hoisted = dict(base, **{"x/a": 'extends FormatPart\nvar _speed := 0.0\nvar _dirty := false\n'
                                   'func took_document(doc, changed):\n\t_speed = float(doc.get("speed", 0.0))\n'
                                   'func advance(f, d, b):\n\tvar own := {"at": 1.0}\n\tvar at = own["at"] * _speed\n'
                                   '\tif _dirty:\n\t\t_rebuild()\n\t_ensure()\n'
                                   'func _rebuild():\n\tvar v = _rows["speed"]\n'
                                   'func _ensure():\n\tif not doc_changed(_subs):\n\t\treturn\n\tvar v = _rows["speed"]\n',
                            "x/b": 'extends VBoxContainer\nfunc _process(d):\n\tvar v = _rows["speed"]\n'})
    # Each guard of what runs on data's arrival, behind it (its twin) and beside a look-alike that guards nothing (planted).
    guards = {"memo": ('\tif _tools.has(k):\n\t\treturn _tools[k]\n\tvar v = _rows["memo"]\n\t_tools[k] = v\n',
                       '\tif _tools.has(k):\n\t\treturn _tools[k]\n\tvar v = _rows["memo"]\n'),
              "fill": ('\tif not _tools.has(k):\n\t\t_tools[k] = _rows["fill"]\n',
                       '\tif not _tools.has(k):\n\t\tvar v = _rows["fill"]\n'),
              "keep": ('\tif not k.has_room:\n\t\tk.keep_room(_rows["keep"])\n',
                       '\tif not k.has_room:\n\t\tk.keep_lay(_rows["keep"])\n'),
              "held": ('\tvar got = _plans.get(k)\n\tif got is Dictionary and got.size() > 0:\n\t\treturn got\n'
                       '\tvar v = _rows["held"]\n\t_plans[k] = v\n',
                       '\tvar got = _make(k)\n\tif got != null:\n\t\treturn got\n\tvar v = _rows["held"]\n\t_plans[k] = v\n'),
              "took": ('\tvar job = _pending\n\t_pending = null\n\tif job == null:\n\t\treturn\n\tvar v = _rows["took"]\n',
                       '\tvar job = _pending\n\tif job == null:\n\t\treturn\n\tvar v = _rows["took"]\n'),
              "taken": ('\tif _sought >= 0.0:\n\t\t_sought = -1.0\n\t\tvar v = _rows["taken"]\n',
                        '\tif _sought >= 0.0:\n\t\tvar v = _rows["taken"]\n'),
              "drain": ('\tfor e in _pending:\n\t\t_fall(e)\n\t_pending = []\n',
                  '\tfor e in _shown:\n\t\t_fall(e)\n\t_shown = []\n'),
              "typed_drain": ('\tfor e: Variant in _pending:\n\t\t_sink(e)\n\t_pending = []\n',
                        '\tfor e: Variant in _shown:\n\t\t_sink(e)\n\t_shown = []\n'),
              "kept": ('\tvar got = _plans.get(k)\n\tif got is Kit.Plan:\n\t\treturn got\n\tvar v = _rows["kept"]\n\t_plans[k] = v\n',
                       '\tvar got = _make(k)\n\tif got is Kit.Plan:\n\t\treturn got\n\tvar v = _rows["kept"]\n\t_plans[k] = v\n'),
              "rev": ('\tif rev == _plan_rev:\n\t\treturn\n\tvar v = _rows["rev"]\n',
                      '\tif rev == plan_rev:\n\t\treturn\n\tvar v = _rows["rev"]\n'),
              "cut": ('\tif _heard():\n\t\t_begin_transition()\n', '\tif _heard():\n\t\t_begin_motion()\n'),
              "again": ('\tif _heard():\n\t\t_restart(k)\n', '\tif _heard():\n\t\t_restore(k)\n'),
              "fallback": ('\tif _pose == null:\n\t\t_pose = _otherwise(k)\n',
                           '\tvar pose = _ask(k)\n\tif pose == null:\n\t\tpose = _otherwise(k)\n'),
              "refill": ('\tvar got = _poses.get(k)\n\tif got == null:\n\t\tgot = _remake(k)\n\t\t_poses[k] = got\n',
                         '\tvar got = _poses.get(k)\n\tif got == null:\n\t\tgot = _remake(k)\n')}
    callee = {"drain": "_fall", "typed_drain": "_sink", "cut": "_begin_transition", "again": "_restart", "fallback": "_otherwise",
              "refill": "_remake"}

    def guarded(i: int) -> Dict[str, str]:
        calls = "".join(f"\t_{g}(k)\n" for g in guards)
        fns = "".join(f"func _{g}(k):\n{pair[i]}" for g, pair in guards.items())
        reads = "".join(f'func {f}(e):\n\tvar v = _rows["{g}"]\n' for g, f in callee.items())
        moved = 'func _begin_motion(e):\n\tvar v = _rows["cut"]\nfunc _restore(e):\n\tvar v = _rows["again"]\n'
        return dict(base, **{"x/c": f"extends FormatPart\nfunc advance(f, d, b):\n{calls}{fns}{reads}{moved}"})

    unguarded = _hot_path(guarded(1), hooks)
    held = {k.split(".", 1)[1].lstrip("_").replace("begin_motion", "cut").replace("fall", "drain").replace("sink", "typed_drain")
            .replace("restore", "again").replace("otherwise", "fallback").replace("remake", "refill") for k in unguarded}
    caught = _hot_path(planted, hooks)

    # A state's held Callables called by a frame: what its owner and a part beside it set on them, a lambda among it, and its
    # own default; a member of the same name of another class beside them (`read` %s each read's name).
    def holding(read: str) -> Dict[str, str]:
        return dict(base, **{
            "x/st": 'class_name St\nextends RefCounted\nvar aim: Callable\nvar pad: Callable = _pad\n'
                    'var look := func() -> float: return 0.0\nfunc _pad():\n\treturn look.call()\n',
            "x/other": 'class_name Other\nextends RefCounted\nvar aim: Callable\n',
            "x/own": 'extends FormatPart\nvar st := St.new()\nvar o := Other.new()\nfunc _init():\n\tst.aim = _aim_own\n'
                     f'\to.aim = _far\nfunc advance(f, d, b):\n\tst.aim.call()\n\tst.pad.call()\n'
                     f'func _aim_own():\n\tvar v = {read % "own"}\nfunc _far():\n\tvar v = {read % "far"}\n',
            "x/beside": 'extends FormatPart\nvar st: St\nfunc took_parts():\n\tst.aim = _aim_beside\n'
                        f'\tst.look = func() -> float: return {read % "look"}\n'
                        f'func _aim_beside():\n\tvar v = {read % "beside"}\n'})

    follows = _hot_path(holding('_rows["%s"]'), hooks)
    control("check_hot_path", not _hot_path(guarded(0), hooks) and held == set(guards)
            and set(follows) == {"x/own._aim_own", "x/beside._aim_beside", "x/beside.look:func"}
            and follows["x/beside._aim_beside"][0] == "x/own.advance" and not _hot_path(holding("_%s"), hooks)
            and set(caught) == {"x/a.advance", "x/a._aim"} and [w for _l, w in caught["x/a._aim"][1]] == ['"speed"']
            and [w for _l, w in caught["x/a.advance"][1]] == ["func", "Formula.compile"] and caught["x/a._aim"][0] == "advance"
            and not _hot_path(hoisted, hooks + [("Node", ("_process",), "the engine")])
            and len(_hot_problems({}, [("x/a.advance", 1, "")])) == 1
            and len(_hot_problems(caught, [("x/a.advance", 1, ""), ("x/a._aim", 1, "")])) == 1
            and len(_hot_problems(caught, [("x/a.advance", 2, ""), ("x/a._aim", 2, "")])) == 1
            and not _hot_problems(caught, [("x/a.advance", 2, ""), ("x/a._aim", 1, "")]))
    scripts = {f"{folder_of(p)}/{p.stem}": script_at(p).text for p in script_paths()}
    for problem in _hot_problems(_hot_path(scripts, FRAME_HOOKS), HOT_PATH):
        warn(problem)


# A file taken away by hand: FILES_OWNER alone takes one away, behind its guard.
HAND_REMOVAL = re.compile(r"\bDirAccess\.remove_absolute\(|\bOS\.move_to_trash\(|\bOS\.execute\(\s*\"rm\"")


def _hand_removals(rel: str, text: str) -> List[str]:
    """Each line of [text] (code, not its comment) that takes a file or folder away itself: `rel:line`."""
    return [f"{rel}:{i}" for i, line in enumerate(text.splitlines(), 1) if HAND_REMOVAL.search(line.split("#")[0])]


def check_removals() -> None:
    """Every file is taken away through FILES_OWNER (`Files.remove`, `remove_tree`, `trash`), whose guard never takes away the
    root of anything and, in a test's launch, only the test's own: `DirAccess.remove_absolute`, `OS.move_to_trash` or a shell's
    `rm` in any other script of src/ or tests/ is reported.

    The control, run first: a planted call of each must be reported, and its twin through Files, with a comment naming the call,
    must not."""
    control("check_removals",
            len(_hand_removals("x", "func f():\n\tDirAccess.remove_absolute(p)\n\tvar e := OS.move_to_trash(p)\n"
                                    "\tOS.execute(\"rm\", [p])\n")) == 3
            and not _hand_removals("x", "func f():\n\tFiles.remove(p)  # never DirAccess.remove_absolute(p)\n\tFiles.trash(p)\n"))
    for path in sorted(list(SCRIPTS.rglob("*.gd")) + list((ROOT / "tests").rglob("*.gd"))):
        rel = path.relative_to(ROOT).as_posix()
        if rel != FILES_OWNER:
            for where in _hand_removals(rel, path.read_text()):
                warn(f"{where}: takes a file away itself: through Files (remove, remove_tree, trash), whose guard keeps the "
                     "roots and, in a test, everything not the test's own")
