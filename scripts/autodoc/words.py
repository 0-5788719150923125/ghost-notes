"""The words agents are told, read from rules/ without Godot: a rules file (rules/<group>/<role>.md) read as `Rules`
(src/core/rules.gd) reads it - a part under each `# key` heading, wrapped lines one line, a blank line kept, a list's items a
line each, a fenced block as written, a line of only tags standing alone, `{{! }}` comments left out; anything else is an error,
never read some other way - and the words a registry's rows take from it: a toolset's (`AgentToolset`, a script naming its rules
file by `const RULES`) under `tools`."""

from __future__ import annotations

import re
from typing import Any, Dict, List, Optional, Tuple

from autodoc.base import ROOT, warn

RULES_DIR = ROOT / "rules"
## The constant whose rows take their words from the rules file a script's `RULES` names, and the part they are under.
WORDED = {"TOOLS": "tools"}

_FILES: Dict[str, Optional[Dict[str, Any]]] = {}

_KEY = re.compile(r"[\w:-]+(?:\.[\w:-]+)*")
_FENCE = re.compile(r"(`{3,})[\w-]*")
_OPENS = re.compile(r"(?:\{\{[#^][\w-]+\}\}|\{\{#each [\w-]+\}\})+")
_CLOSES = re.compile(r"(?:\{\{/[\w-]+\}\})+")
_PARTIAL = re.compile(r"\{\{> ?([\w/.:-]+)\}\}")
_ALONE = re.compile(r"\{\{[\w-]+\}\}")
_ITEM = re.compile(r"(?:[-*]|\d+[.)]) ")
_SECTION = re.compile(r"\{\{([#^/])([\w-]+)\}\}")
_BLOCK_ONLY = re.compile(r"\{\{(?:#each |>|!)")


class RulesError(Exception):
    pass


def parse(text: str) -> Dict[str, List[tuple]]:
    """[text] read as `Rules` reads a file: each part's key and its nodes - `("line", words)`, `("blank",)`, `("lit", a fenced
    block's text)`, `("if", name, wanted, nodes)`, `("each", name, nodes)`, `("partial", path)`, a part beginning and ending with
    no blank; a `RulesError` naming the line for what it does not read."""
    parts: Dict[str, List[tuple]] = {}
    nodes: Optional[List[tuple]] = None
    stack: List[Tuple[str, str, bool, List[tuple], int]] = []
    para: List[str] = []
    listed = False
    fence, fenced, lit = 0, 0, []
    depth, opened = 0, 0

    def into() -> List[tuple]:
        return stack[-1][3] if stack else nodes

    def flush(n: int) -> None:
        if para:
            line = " ".join(para)
            _inline(line, n)
            into().append(("line", line))
            para.clear()

    n = 0
    for n, raw in enumerate(text.split("\n"), 1):
        s = raw.strip()
        if depth:
            depth = _comment(s, depth, n)
        elif fence:
            if re.fullmatch("`{%d,}" % fence, s):
                body = "\n".join(lit)
                _inline(body, fenced)
                into().append(("lit", body))
                fence, lit = 0, []
            else:
                lit.append(raw.rstrip())
        elif s.startswith("{{!"):
            flush(n)
            depth, opened = _comment(s, 0, n), n
        elif raw.startswith("# "):
            flush(n)
            if stack:
                raise RulesError(f"line {stack[-1][4]}: `{stack[-1][1]}` is opened and never closed")
            key = raw[2:].strip()
            if not _KEY.fullmatch(key):
                raise RulesError(f"line {n}: a heading names a part (`# key` or `# map.entry`), and \"{key}\" is no name")
            if key in parts:
                raise RulesError(f"line {n}: the part `{key}` is written twice")
            nodes = parts[key] = []
        elif nodes is None:
            if s:
                raise RulesError(f"line {n}: words before the first heading")
        elif not s:
            flush(n)
            into().append(("blank",))
        elif _FENCE.fullmatch(s):
            flush(n)
            fence, fenced = len(_FENCE.fullmatch(s).group(1)), n
        elif _OPENS.fullmatch(s):
            flush(n)
            for kind, name in re.findall(r"\{\{(#each |[#^])([\w-]+)\}\}", s):
                stack.append(("each" if kind == "#each " else "if", name, kind != "^", [], n))
        elif _CLOSES.fullmatch(s):
            flush(n)
            for name in re.findall(r"\{\{/([\w-]+)\}\}", s):
                if not stack:
                    raise RulesError(f"line {n}: `{{{{/{name}}}}}` closes nothing")
                kind, mine, want, kids, at = stack.pop()
                if name != ("each" if kind == "each" else mine):
                    raise RulesError(f"line {n}: `{{{{/{name}}}}}` closes `{mine}`, opened on line {at}")
                into().append(("each", mine, kids) if kind == "each" else ("if", mine, want, kids))
        elif _PARTIAL.fullmatch(s):
            flush(n)
            into().append(("partial", _PARTIAL.fullmatch(s).group(1)))
        elif _ALONE.fullmatch(s):
            flush(n)
            into().append(("line", s))
        elif para and not (listed and _ITEM.match(s)):
            para.append(s)
        else:
            flush(n)
            para.append(s)
            listed = bool(_ITEM.match(s))
    flush(n)
    if depth:
        raise RulesError(f"line {opened}: a comment is never closed")
    if fence:
        raise RulesError(f"line {fenced}: a fenced block is never closed")
    if stack:
        raise RulesError(f"line {stack[-1][4]}: `{stack[-1][1]}` is opened and never closed")
    for mine in parts.values():
        while mine and mine[0] == ("blank",):
            mine.pop(0)
        while mine and mine[-1] == ("blank",):
            mine.pop()
    return parts


def _comment(s: str, depth: int, n: int) -> int:
    """How deep a comment still is after its line [s], entered [depth] deep: each `{{` in it a level, each `}}` one back, so a
    comment may name tags; 0 where it closes, which ends its line."""
    for m in re.finditer(r"\{\{|\}\}", s):
        depth += 1 if m.group(0) == "{{" else -1
        if depth == 0:
            if s[m.end():].strip():
                raise RulesError(f"line {n}: words after a comment's end")
            return 0
    return depth


def _inline(text: str, n: int) -> None:
    """A line's own sections, each closed in it; a `RulesError` for one that is not, and for a tag that stands alone only."""
    if _BLOCK_ONLY.search(text):
        raise RulesError(f"line {n}: `{{{{#each}}}}`, `{{{{>}}}}` and `{{{{!}}}}` stand alone on their lines")
    open_: List[str] = []
    for kind, name in _SECTION.findall(text):
        if kind != "/":
            open_.append(name)
        elif not open_ or open_.pop() != name:
            raise RulesError(f"line {n}: `{{{{/{name}}}}}` closes nothing in its own lines")
    if open_:
        raise RulesError(f"line {n}: `{open_[-1]}` is opened and not closed in its own lines (a section round whole lines has "
                         f"its tags alone on theirs)")


def written(nodes: List[tuple]) -> str:
    """A part's words as written, wrapped lines folded and nothing filled in: its lines, and those inside its sections."""
    out: List[str] = []
    for node in nodes:
        if node[0] in ("line", "lit"):
            out.append(node[1])
        elif node[0] == "blank":
            out.append("")
        elif node[0] in ("if", "each"):
            out.append(written(node[-1]))
    return re.sub(r"\n{3,}", "\n\n", "\n".join(out)).strip("\n")


def load(file: str) -> Optional[Dict[str, Any]]:
    """The rules file [file] ("table/diorama"), read once, as its parts by name - a part its words (`written`), a part named
    `map.entry` an entry of the map `map`, and a tool's `args` its arguments' words by their paths; None (and a warning) where
    it is missing or cannot be read."""
    if file not in _FILES:
        _FILES[file] = None
        path = RULES_DIR / f"{file}.md"
        if not path.exists():
            warn(f"rules/{file}.md is named, and is no file")
        else:
            try:
                _FILES[file] = nested({key: written(nodes) for key, nodes in parse(path.read_text()).items()})
            except RulesError as e:
                warn(f"rules/{file}.md cannot be read: {e}")
    return _FILES[file]


def nested(parts: Dict[str, str]) -> Dict[str, Any]:
    """[parts] (each key a path) as maps within maps, a tool's `args` kept by their own paths (`tools.place.args.places.thing`:
    the argument `places.thing`); a `RulesError` for a name that is both a part and a map."""
    out: Dict[str, Any] = {}
    for key, text in parts.items():
        names = key.split(".")
        if names[0] == "tools" and len(names) > 3 and names[2] == "args":
            names = names[:3] + [".".join(names[3:])]
        node = out
        for name in names[:-1]:
            node = node.setdefault(name, {})
            if not isinstance(node, dict):
                raise RulesError(f"`{key}`: `{name}` is a part, and cannot hold entries too")
        if isinstance(node.get(names[-1]), dict):
            raise RulesError(f"`{key}` is a part, and cannot hold entries too")
        node[names[-1]] = text
    return out


def worded(rules: Any, key: str, rows: Dict[str, Any]) -> Dict[str, Any]:
    """[rows] (a script's constant [key]) with each row's words beside its code, where the script names a rules file ([rules],
    its `RULES`) and [key] is a constant of `WORDED`: a row's `label` and `blurb` are its entry's there."""
    if key not in WORDED or not isinstance(rules, str):
        return rows
    part = (load(rules) or {}).get(WORDED[key])
    words = part if isinstance(part, dict) else {}
    return {k: ({**{w: v for w, v in words[k].items() if w != "args"}, **r}
                if isinstance(r, dict) and isinstance(words.get(k), dict) else r) for k, r in rows.items()}
