"""The repository's checks, each run after its control: the pattern rules, the stack, the boot budgets, the fields, the user
folder and the framework contract."""

from __future__ import annotations

import ast
import json
import re
from fnmatch import fnmatch
from pathlib import Path
from typing import Any, Callable, Dict, Iterable, List, NamedTuple, Optional, Tuple

from autodoc.base import LEGACY, ROOT, SCENES_DIR, SCRIPTS, control, folder_of, script_paths, stack_folders, warn
from autodoc.maps import BOOT, FOLDERS, HANDED, UPWARD
from autodoc.gd import autoloads, code_of, const, find, format_definitions, format_parts, pairs, script_at, text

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
         skip=("side_panel.gd", "text_field.gd", "script_writer.gd", "reading_cast.gd", "reader_browser.gd", "voice_fishing.gd",
             "mask_editor.gd",
               "storyboard_editor.gd", "timeline_dock.gd", "source_window.gd", "episode_script.gd", "design_window.gd",
                   "note_kept.gd", "note_grid.gd", "assistant.gd", "dex_window.gd", "prop_refine.gd", "text_refine.gd",
                       "delivery_lab.gd")),
    # `Films.pump()` is called from main's `_process`: a window cut is an ffmpeg child, and something with a
    # frame must notice it exit and promote its output out of the `.part` name. A probe replaces the main scene,
    # so no test sees this.
    Rule("films pumped", ("src/*/main.gd",), r"Films\.pump\(\)",
         "{file} never calls Films.pump() - a finished window cut will never be promoted, and film will "
         "appear once per session at most",
         (("main.gd", "func _process(d):\n\tpass", 1), ("main.gd", "func _process(d):\n\tFilms.pump()", 0)),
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
            except UnicodeDecodeError:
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
           "and the ones below. Hand it what it reads (next/structure.md, \"The rules\") - do not add a row to UPWARD"
           for a, b in up if (a, b) not in listed]
    out += [f"docs.py UPWARD lists {a} -> {b}, which is no longer in the code: delete its row (the list only shrinks)"
            for a, b in listed if (a, b) not in up]
    if len(set(listed)) != len(listed):
        out.append("docs.py UPWARD lists a pair twice")
    return out


def _handed_problems(edges: Dict[str, set], handed: Dict[str, List[str]]) -> List[str]:
    """The scripts a show mounts that name what they are handed (HANDED). Pure, for the control."""
    return [f"src/{a}.gd names src/{b}.gd: a part a show mounts reads the show through its `feed` ([ShowFeed]) "
            "- hand it what it needs there (docs.py HANDED)"
            for a in sorted(edges) for b in sorted(edges[a]) if a.rsplit("/", 1)[0] in handed.get(b, [])]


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
    for p in sorted(LEGACY.glob("*.gd")):
        warn(f"{p.relative_to(ROOT).as_posix()} is in no folder: legacy code lives in src/legacy/<folder>/")
    for p in sorted(q for q in SCRIPTS.glob("*/*/*.gd") if q.parent.parent != LEGACY):
        warn(f"{p.relative_to(ROOT).as_posix()}: one level of folders under src/, no deeper")
    edges = _references()
    listed = [pair for _p, _f, pairs_ in UPWARD for pair in pairs_]
    for problem in _structure_problems(edges, order, listed) + _handed_problems(edges, HANDED):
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


def _boot_problems(edges: Dict[str, set], lines: Dict[str, int], launch: str, start: Tuple[str, ...],
                   budget: int) -> List[str]:
    """What is wrong with one launch of BOOT: past its budget, with the references whose loss would shed the most.
    Pure, so its control can be run on a made-up graph: see `check_boot`."""
    reached = _closure(edges, start)
    size = sum(lines.get(k, 0) for k in reached)
    if size <= budget:
        return []
    # only a reference to a script that alone reaches a tenth of the budget can shed much
    heavy = {b for b in reached if sum(lines.get(k, 0) for k in _closure(edges, [b])) * 10 >= budget}
    shed = sorted(((size - sum(lines.get(k, 0) for k in _closure(edges, start, (a, b))), a, b)
                   for a in reached for b in edges.get(a, ()) if b in heavy and b not in start), reverse=True)
    worst = "; ".join(f"src/{a}.gd names src/{b}.gd (+{n:,})" for n, a, b in shed[:3] if n > 0)
    return [f"{launch} compiles {size:,} lines of script before anything shows, past its {budget:,} (docs.py BOOT): "
            f"{worst or 'no one reference brings much in'}. A class name or a preload compiles all it names: load "
            "what is opened by path when it opens"]


def check_boot() -> Dict[str, Tuple[int, int]]:
    """Each launch in BOOT compiles no more than its budget before anything shows: {launch: (scripts, lines)}.

    The control, run first: on a made-up graph, a start that names a heavy script must be reported with that
    reference, and the same start without it must not.
    """
    lines_ = {"app/main": 10, "app/light": 10, "app/heavy": 10, "table/big": 1000}
    named = {"app/main": {"app/light", "app/heavy"}, "app/heavy": {"table/big"}}
    caught = _boot_problems(named, lines_, "a launch", ("app/main",), 100)
    passed = _boot_problems({"app/main": {"app/light"}, "app/heavy": {"table/big"}}, lines_, "a launch", ("app/main",), 100)
    control("check_boot", len(caught) == 1 and "src/app/main.gd names src/app/heavy.gd" in caught[0] and not passed)
    edges = _references(loads=False)
    lines = {f"{folder_of(p)}/{p.stem}": script_at(p).text.count("\n") for p in script_paths()}
    loaded = tuple(f"{folder_of(ROOT / rel)}/{Path(rel).stem}" for rel in autoloads().values() if rel.startswith("src/"))
    out: Dict[str, Tuple[int, int]] = {}
    for launch, start, budget in BOOT:
        for k in start:
            if k not in lines:
                warn(f"docs.py BOOT: {launch} builds src/{k}.gd, which does not exist")
        for problem in _boot_problems(edges, lines, launch, loaded + start, budget):
            warn(problem)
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
    return out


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
            if kind != "get" and row.get("type") != kind:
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


def _scene_field_problems(text_: str, name: str) -> List[str]:
    """What is wrong between a scene's FIELDS and the settings it takes from an entry
    ([method GhostScene.choice] and [method GhostScene.number], steps 27 and 28): a setting chosen or numbered
    with no row of its type, a row nothing reads, a choice whose `options` (or `names`) names no table
    of the scene, a number whose `range` is not two numbers low to high, and a default (a setting is
    the seed's until it is told). Pure, so its control runs on a made-up scene."""
    out = []
    code = code_of(text_)
    reads = {"choice": set(re.findall(r'\bchoice\("(\w+)"', code)),
             "num": set(re.findall(r'(?<![\w.])number\("(\w+)"', code))}
    fields = const(text_, "FIELDS", {})
    tables = set(re.findall(r"^const (\w+)\b", text_, re.M))
    for kind, verb in (("choice", "chooses"), ("num", "numbers")):
        for k in sorted(reads[kind]):
            if k not in fields:
                out.append(f"{name} {verb} `{k}` and its FIELDS has no row for it")
            elif fields[k].get("type") != kind:
                out.append(f"{name}.FIELDS `{k}` is a {fields[k].get('type')}, and the code reads a {kind}")
    for k, row in fields.items():
        kind = row.get("type")
        if kind not in reads:
            out.append(f"{name}.FIELDS `{k}` is a {kind!r}: a scene's setting is a choice or a num")
            continue
        if k not in reads[kind]:
            out.append(f"{name}.FIELDS has `{k}`, which its code never reads")
        if kind == "choice":
            for part in ("options", "names"):
                v = row.get(part)
                if (part == "options" or v is not None) and (not isinstance(v, str) or v not in tables):
                    out.append(f"{name}.FIELDS `{k}`: its {part} name `{v}`, which is no table of the scene")
        else:
            r = row.get("range")
            if not (isinstance(r, list) and len(r) == 2 and all(type(x) in (int, float) for x in r) and r[0] < r[1]):
                out.append(f"{name}.FIELDS `{k}`: its range {r!r} is not two numbers, low to high")
        if row.get("default") is not None:
            out.append(f"{name}.FIELDS `{k}` defaults to {row.get('default')!r} - a setting is the seed's until told")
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
    """Every setting a composable thing reads is a row (next/structure.md, steps 16 and 27). A layer and a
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
               "B": 'const FIELDS := {"count": {"type": "num", "default": 4}}\nfunc _init():\n\tvar n := num("count", 3)\n'}
    control("check_fields", len(_field_problems(planted, {"a": "A", "b": "B"}, "Base")) == 2)
    scene_a = 'const KINDS := ["a", "b"]\nfunc build_params(rng):\n\tvar k = choice("kind", rng)\n'
    scene_b = ('const FIELDS := {"kind": {"label": "Kind", "type": "choice", "options": "SORTS", "default": null, '
               '"blurb": "x"}}\nconst KINDS := ["a"]\nfunc build_params(rng):\n\tvar k = choice("kind", rng)\n')
    scene_c = ('const FIELDS := {"size": {"label": "Size", "type": "num", "range": [2.0, 1.0], "default": null, '
               '"blurb": "x"}}\nfunc build_params(rng):\n\tvar s = number("size", rng)\n\tvar r = number("rim", rng)\n')
    control("check_fields' scenes", [len(_scene_field_problems(t, n)) for t, n in
                                     ((scene_a, "a"), (scene_b, "b"), (scene_c, "c"))] == [1, 1, 2])
    for stem, base in (("layer", "Base"), ("primitives", "Force")):
        s = find(stem)
        for problem in _field_problems({k: c.body for k, c in s.classes.items()}, s.const("REGISTRY", {}), base):
            warn(f"{s.rel}: {problem}")
    for path in sorted(SCENES_DIR.glob("*.gd")):
        for problem in _scene_field_problems(script_at(path).text, path.stem):
            warn(f"{path.relative_to(ROOT)}: {problem}")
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
    """What is wrong with each row of a part's FIELDS that says a note may set it: the card can show only a `num` with its
    `range` low to high, a `bool`, a `choice` with its `options`, a `seed`, `text`, or a `list` or `map` another card sets."""
    out = []
    for key, row in (rows or {}).items():
        if not isinstance(row, dict) or row.get("note") is not True:
            continue
        kind = row.get("type")
        rng = row.get("range")
        if kind == "num":
            if not (isinstance(rng, list) and len(rng) == 2 and all(isinstance(x, (int, float)) for x in rng)
                    and rng[0] < rng[1]):
                out.append(f"`{key}` is marked `note` but has no `range` low to high for its slider")
        elif kind == "choice":
            if not (isinstance(row.get("options"), list) and row["options"]):
                out.append(f"`{key}` is marked `note` but names no `options` for its picker")
        elif kind not in ("bool", "seed", "text", "list", "map"):
            out.append(f"`{key}` is marked `note` but is a `{kind}`: a note sets a num, a bool, a choice, a seed or words (a list or a "
                       "map another card sets)")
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
    planted = {"a": {"type": "num", "note": True}, "b": {"type": "choice", "note": True}, "c": {"type": "box", "note": True},
               "d": {"type": "num", "note": True, "range": [0, 1]}, "e": {"type": "box"}}
    control("check_note_rows", len(_note_row_problems(planted)) == 3)
    for path in script_paths():
        rows = script_at(path).const("FIELDS", None)
        if isinstance(rows, dict):
            for problem in _note_row_problems(rows):
                warn(f"{path.relative_to(ROOT).as_posix()}: {problem}")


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
    part_rows = {str(r.get("script", "")).replace("res://", "", 1): k for k, r in format_parts().items()}
    for rel, text in scripts.items():
        if re.search(r"^extends FormatPart", text, re.M) and rel not in part_rows:
            warn(f"{rel}: a part is a row of FormatPart.PARTS (src/format/format_part.gd), keyed as a definition names it")
    for rel, k in part_rows.items():
        if not re.search(r"^extends FormatPart", scripts.get(rel, ""), re.M):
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
    for rel in part_rows:
        m = re.search(r"^class_name (\w+)", scripts.get(rel, ""), re.M)
        if m:
            part_classes[m.group(1)] = rel
    for rel in part_rows:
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
OWN_AUDIT = {"src/table/cards_part.gd": "tests/table/episode_bake_probe.gd --audit"}


def _unaudited(scripts: Dict[str, str]) -> List[str]:
    """The format scripts (extending Format or a format's class) in a folder whose scripts place props (`PropRig`) that do not
    answer the show audit (`func audit_things`)."""
    formats = {"Format"}
    grew = True
    while grew:
        grew = False
        for text in scripts.values():
            m = re.search(r"^extends (\w+)", text, re.M)
            c = re.search(r"^class_name (\w+)", text, re.M)
            if m and c and m.group(1) in formats and c.group(1) not in formats:
                formats.add(c.group(1))
                grew = True
    # (a part is counted by the definitions that name it, never by the folder it sits in)
    props = {rel.rsplit("/", 1)[0] for rel, text in scripts.items()
             if not re.search(r"^extends FormatPart", text, re.M)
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
    with a `label`, a `blurb`, what it `writes` (a `AgentToolset.WRITES` key), the method that answers it (`by`) and, where it is
    offered only at some point, the method saying when (`when`), both in that script; what it requires is among its `args`. No
    script but `AgentToolset` lists tools in code (`func list_tools`).

    The control, run first: a made-up toolset with a row that writes what no row of WRITES names, one whose method is not
    there, and one that requires an argument it does not take, must each be reported, and its clean twin must not.
    """
    writes = {"nothing": {}, "draft": {}}
    clean = {"a": {"label": "A", "blurb": "b", "writes": "draft", "by": "_a", "args": {"x": {}}, "required": ["x"]}}
    wrong = {"a": {"label": "A", "blurb": "b", "writes": "the moon", "by": "_gone", "args": {}, "required": ["x"]}}
    control("check_tools", len(_tool_problems(wrong, "func _a():\n\tpass\n", writes)) == 3
            and not _tool_problems(clean, "func _a(args):\n\tpass\n", writes))
    base = find("agent_toolset")
    writes = base.const("WRITES", {})
    if not writes:
        warn(f"{base.rel}: no WRITES - what a tool changes is named nowhere")
    for path in sorted(SCRIPTS.glob("*/*.gd")):
        sc = script_at(path)
        if path == base.path:
            continue
        if sc.extends == "AgentToolset":
            rows = sc.const("TOOLS", None)
            if not isinstance(rows, dict) or not rows:
                warn(f"{sc.rel}: a AgentToolset with no TOOLS - its tools are rows")
                continue
            for problem in _tool_problems(rows, sc.text, writes):
                warn(f"{sc.rel}: {problem}")
        elif re.search(r"^func list_tools\(", sc.text, re.M):
            warn(f"{sc.rel}: lists tools in code - a toolset extends AgentToolset and declares its TOOLS as rows")


def _tool_problems(rows: Dict[str, Any], code: str, writes: Dict[str, Any]) -> List[str]:
    """What is wrong with a toolset's rows [param rows], its script's text [param code] beside them."""
    out = []
    for key, row in rows.items():
        if not isinstance(row, dict):
            out.append(f"TOOLS['{key}'] is no row")
            continue
        for name in ("label", "blurb"):
            if not isinstance(row.get(name), str) or not row.get(name):
                out.append(f"TOOLS['{key}'] has no {name}")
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
    return out


def check_registries() -> None:
    """What a registry's rows must agree with outside them, checked as the pages draw the rows: each Look filter's uniform
    declared by the shader that renders it and every uniform there driven by a filter (an unknown name is a silent no-op in
    `set_shader_parameter`); every script mark labeled, grouped and said; an act's longest as long as `Motions.MAX_LENGTH` keeps
    it.

    Each one's control, run first: a planted wrong must be caught and its clean twin must not.
    """
    control("check_registries uniforms", _filter_wrongs({"a": {"uniform": "u_a"}}, "uniform float u_b;")
            and not _filter_wrongs({"a": {"uniform": "u_a", "label": "A", "blurb": "b", "default": 0.5}}, "uniform float u_a;"))
    filters = find("filters")
    shader = ROOT / "shaders" / "stage_filter.gdshader"
    for w in _filter_wrongs(filters.const("REGISTRY", {}), shader.read_text() if shader.exists() else ""):
        warn(w)
    for key, f in (find("script_marks").const("REGISTRY", {}) or {}).items():
        for name in ("label", "group", "blurb"):
            if not isinstance(f.get(name), str):
                warn(f"ScriptMarks.REGISTRY['{key}'] has no {name}")
    length = (find("table_rows").const("ACT", {}) or {}).get("length", {})
    most = find("motions").const("MAX_LENGTH", None)
    if most is None or not length or float(length.get("max", -1)) != float(most):
        warn(f"TableRows.ACT length's max ({length.get('max') if length else None}) is not Motions.MAX_LENGTH ({most})")


def _filter_wrongs(rows: Dict[str, Any], shader: str) -> List[str]:
    """What is wrong between the Look's filters [param rows] and the shader [param shader] that renders them."""
    out = []
    uniforms = {k: str(r.get("uniform", "")) for k, r in rows.items()}
    for k, r in rows.items():
        if f"uniform float {uniforms[k]}" not in shader:
            out.append(f"Filters.REGISTRY maps '{k}' to {uniforms[k]}, which shaders/stage_filter.gdshader does not declare - the control is a no-op")
        for field in ("label", "blurb", "default"):
            if field not in r:
                out.append(f"Filters.REGISTRY's row '{k}' has no `{field}`")
    for m in re.finditer(r"uniform float (u_\w+)", shader):
        if m.group(1) not in uniforms.values():
            out.append(f"shaders/stage_filter.gdshader declares {m.group(1)}, which no Filters.REGISTRY row drives - it can never be set")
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
