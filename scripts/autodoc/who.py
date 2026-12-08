"""who - one class, or one method, as the code and the data reach it: the imports GDScript does not write down.

    python docs.py --who Work               # its file, header, base and subclasses, what it names and what names it, the
                                            # rows and definitions that reach it by path or key, its format questions, the
                                            # rules it owns (docs/design.md) and its tests, narrowest first
    python docs.py --who Format.asked       # where a method is defined, other scripts defining one of that name, and its
                                            # calls: on the class or in it, through a variable where the class is named, and
                                            # through a variable elsewhere
    python docs.py --who src/world/boil.gd  # a script by path or file name, for one with no class_name

Use: ask before searching. A class is named by its class_name or autoload name; a reference is what docs.py's stack check reads
(a class name in code, a `load`/`preload` of a path). A call through a variable cannot be resolved without types, so it is ranked
by where it is: a script that names the class, or one that does not (maybe another class's method of the same name). A call on
another class by name (`SetPart.asked(`) is left out.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path
from typing import Dict, List, Optional

from autodoc.base import ROOT, SCRIPTS, folder_of, script_paths
from autodoc.checks import _references
from autodoc.gd import Script, class_index, code_of, find, format_definitions, format_parts, one_liner, script_at

## The most lines one list prints before it says how many more.
MOST = 40


def _key(p: Path) -> str:
    return f"{folder_of(p)}/{p.stem}"


def _resolve(query: str) -> Optional[Script]:
    """A script by class or autoload name, by path, or by file name."""
    classes = class_index()
    if query in classes:
        return classes[query]
    p = (ROOT / query)
    if p.is_file():
        return script_at(p.resolve())
    stem = Path(query).stem
    found = [q for q in script_paths() if q.stem == stem]
    return script_at(found[0]) if len(found) == 1 else None


def _names(s: Script) -> str:
    return s.class_name or s.path.stem


def _listed(title: str, items: List[str]) -> List[str]:
    if not items:
        return []
    shown = items[:MOST]
    more = f" (and {len(items) - MOST} more)" if len(items) > MOST else ""
    return [f"{title} ({len(items)}){more}:"] + [f"  {i}" for i in shown]


def _code_lines(path: Path) -> List[str]:
    """A script's lines with comments blanked (strings kept), so a line number still points at the file."""
    return code_of(path.read_text(errors="replace"), strings=True).split("\n")


def class_report(s: Script, called: str = "") -> str:
    classes = class_index()
    by_key = {_key(sc.path): n for n, sc in classes.items()}
    edges = _references()
    me = _key(s.path)
    lines_n = s.text.count("\n") + 1
    out = [f"{called or _names(s)} - {s.rel} ({folder_of(s.path)}/, {lines_n:,} lines)"]
    said = one_liner(s.doc, _names(s))
    if said:
        out.append(f"  {said}")
    if s.extends:
        out.append(f"  extends {s.extends}")
    subs = sorted(_names(script_at(p)) for p in script_paths()
                  if s.class_name and script_at(p).extends == s.class_name)
    out += _listed("Extended by", subs)
    out += _listed("Names", sorted(f"{by_key.get(k, k)} ({k.rsplit('/', 1)[0]})" for k in edges.get(me, ())))
    out += _listed("Named by", sorted(f"{by_key.get(k, k)} ({k.rsplit('/', 1)[0]})" for k, to in edges.items() if me in to))

    res = f"res://{s.rel}"
    by_path = []
    for p in sorted(list(ROOT.joinpath("src").rglob("*.gd")) + list(ROOT.joinpath("data").rglob("*.json"))
                    + list(ROOT.joinpath("rules").rglob("*.yaml"))):
        if p == s.path:
            continue
        for i, line in enumerate(p.read_text(errors="replace").split("\n"), 1):
            if res in line:
                by_path.append(f"{p.relative_to(ROOT).as_posix()}:{i}  {line.strip()[:110]}")
    out += _listed("Reached by its path (a load, a registry row)", by_path)

    part_keys = [k for k, row in format_parts().items() if str(row.get("script", "")) == res]
    for k in part_keys:
        used = [f for f, d in format_definitions().items()
                if any(isinstance(e, dict) and e.get("part") == k for e in d.get("parts", []))]
        out.append(f"Format part `{k}`, in the definitions: {', '.join(used) or 'none'}")

    questions = find("format").const("QUESTIONS", {}) or {}
    code = code_of(s.text, strings=False)
    answers = sorted(q for q in questions if re.search(r"^(static )?func %s\(" % re.escape(q), code, re.M))
    asks = sorted(set(re.findall(r'\basked\(\s*"(\w+)"', s.text)))
    if answers:
        out.append("Answers the format's questions: " + ", ".join(answers))
    if asks:
        out.append("Asks the format: " + ", ".join(asks))

    design = json.loads((ROOT / "scripts" / "autodoc" / "design.json").read_text())
    titles = {"principles": "Principle", "contract": "Contract", "parts": "Rules of", "areas": "Where things live:"}
    owned = [f"{titles.get(g, g)} {r['rule']}" for g, rows in design.items() for r in rows
             if (called or s.class_name) in r.get("owners", [])]
    out += _listed("Rules it owns (docs/design.md: read them before changing it)", owned)

    sys.path.insert(0, str(ROOT / "scripts"))
    import tests_for  # scripts/tests_for.py, beside this tool
    rows = tests_for.find([str(s.path)])
    out += _listed("Tests, narrowest first", [f"{n}  ({c} scripts, {how})" if c >= 0 else f"{n}  ({how})"
                                              for n, c, how in rows[:12]])
    return "\n".join(out)


def method_report(cls: str, method: str) -> str:
    s = _resolve(cls)
    if s is None:
        return f"who: no class or script called '{cls}'"
    defn = re.compile(r"^\s*(static )?func %s\(" % re.escape(method))
    here = [i for i, line in enumerate(_code_lines(s.path), 1) if defn.match(line)]
    out = [f"{cls}.{method}"]
    if here:
        out.append(f"  defined at {s.rel}:{here[0]}")
    else:
        out.append(f"  not defined in {s.rel} (inherited, or no such method)")
    others = []
    for p in script_paths():
        if p == s.path:
            continue
        for i, line in enumerate(_code_lines(p), 1):
            if defn.match(line):
                sc = script_at(p)
                kin = " (a subclass)" if s.class_name and sc.extends == s.class_name else ""
                others.append(f"{p.relative_to(ROOT).as_posix()}:{i}{kin}")
    out += _listed(f"Other scripts defining `{method}`", others)

    edges = _references()
    me = _key(s.path)
    naming = {k for k, to in edges.items() if me in to}
    classes = class_index()
    kin = {cls} | ({_names(script_at(p)) for p in script_paths() if s.class_name and script_at(p).extends == s.class_name})
    if s.extends:
        kin.add(s.extends)
    subs = {_key(p) for p in script_paths() if s.class_name and script_at(p).extends == s.class_name}
    dotted = re.compile(r"(\w+)?\s*\.%s\(" % re.escape(method))
    named = re.compile(r'\b(?:call|callv|call_deferred|has_method|Callable|asked|_hook|connect)\b[^"\n]*"%s"' % re.escape(method))
    bare = re.compile(r"(?<![\w.])%s\(" % re.escape(method))
    sure, likely, maybe = [], [], []
    for p in script_paths():
        k = _key(p)
        own = k == me or k in subs
        for i, line in enumerate(_code_lines(p), 1):
            if defn.match(line):
                continue
            row = f"{p.relative_to(ROOT).as_posix()}:{i}  {line.strip()[:100]}"
            m = dotted.search(line)
            if m:
                recv = m.group(1) or ""
                if recv in kin or (own and recv == "self"):
                    sure.append(row)
                elif recv in classes:
                    continue  # another class's method of the same name
                elif k in naming or own:
                    likely.append(row)
                else:
                    maybe.append(row)
            elif named.search(line) and (own or k in naming):
                sure.append(row + "  [by name]")
            elif own and bare.search(line):
                sure.append(row)
    out += _listed("Calls on the class or in it", sure)
    out += _listed("Calls through a variable, in scripts that name the class", likely)
    out += _listed("Calls through a variable elsewhere (maybe another class's method of the same name)", maybe)
    return "\n".join(out)


def who(query: str) -> str:
    """The report for one query: `Class`, `Class.method`, a path or a file name."""
    if "." in query and not query.endswith(".gd"):
        cls, method = query.rsplit(".", 1)
        return method_report(cls, method)
    s = _resolve(query)
    if s is None:
        return f"who: no class or script called '{query}' (a class_name, an autoload, a path or a file name)"
    return class_report(s, query if query in class_index() else "")


def check_who() -> List[str]:
    """What is wrong with the tool on a real class: its own control, a made-up name, must say so."""
    problems = []
    if not who("NoSuchClassAnywhere").startswith("who: no class"):
        problems.append("check_who: a made-up name was not refused - the tool proves nothing")
    report = who("Files")
    if "src/core/files.gd" not in report or "Named by" not in report:
        problems.append("check_who: `--who Files` did not name its file and what names it")
    return problems
