"""Reading GDScript without Godot: a script's header and classes, any constant as Python data, a script found by its name, and the
formats' definitions and parts."""

from __future__ import annotations

import ast
import json
import re
from functools import cached_property
from pathlib import Path
from typing import Any, Dict, List, NamedTuple, Optional, Tuple

from autodoc.base import ROOT, SCENES_DIR, SCRIPTS, script_paths, warn

# ---------------------------------------------------------------------------
# Reading GDScript: a script's header and inner classes, and any constant as data
# ---------------------------------------------------------------------------


class Expr(str):
    """What a constant holds that is not a literal - a bare name, a call (`Vector3(1, 0, 0)`,
    `preload(...)`), arithmetic - as its source text."""


_TOKEN = re.compile(
    r"(?P<space>[ \t\r]+|\\\n)|(?P<newline>\n)|(?P<comment>#[^\n]*)"
    r'|(?P<str>[&^]?r?(?:"""(?:[^\\]|\\.)*?"""|"(?:[^"\\\n]|\\[\s\S])*"|\'(?:[^\'\\\n]|\\[\s\S])*\'))'
    r"|(?P<num>0x[\da-fA-F_]+|0b[01_]+|(?:\d[\d_]*(?:\.[\d_]*)?|\.\d[\d_]*)(?:[eE][+-]?\d+)?)"
    r"|(?P<name>[A-Za-z_]\w*)"
    r"|(?P<op>\*\*|<<|>>|[<>=!]=|&&|\|\||->|:=|[-+*/%<>=!&|^~.,:;()\[\]{}@$])"
)
_BINARY = {"+", "-", "*", "/", "%", "**", "<<", ">>", "<", ">", "<=", ">=", "==", "!=", "&", "|", "^",
           "&&", "||", "and", "or", "in", "is", "as", "if", "else"}
_CLOSE = {"(": ")", "[": "]"}


class _Literal:
    """Reads one GDScript expression, from [pos] to where it ends, as Python data (see `const`). A
    line's end outside brackets ends it, as it ends a statement."""

    def __init__(self, text: str, pos: int) -> None:
        self.text, self.pos, self.depth = text, pos, 0
        self.advance()

    def advance(self) -> None:
        """Steps past the current token. `end` is where the last one taken ended; `broke`, that a
        line ended before the next, outside brackets."""
        self.end, self.broke = self.pos, False
        while True:
            m = _TOKEN.match(self.text, self.pos)
            if m is None:
                if self.pos < len(self.text):
                    raise ValueError(f"unexpected {self.text[self.pos:self.pos + 20]!r}")
                self.kind, self.tok, self.at = "end", "", self.pos
                return
            self.pos = m.end()
            if m.lastgroup == "newline":
                self.broke = self.broke or self.depth == 0
            elif m.lastgroup not in ("space", "comment"):
                self.kind, self.tok, self.at = m.lastgroup, m.group(), m.start()
                return

    def is_(self, op: str) -> bool:
        return self.kind == "op" and self.tok == op

    def expr(self) -> Any:
        start, parts, ops = self.at, [self.unary()], []
        while self.kind in ("op", "name") and self.tok in _BINARY and not self.broke:
            ops.append(self.tok)
            self.advance()
            parts.append(self.unary())
        if not ops:
            return parts[0]
        if set(ops) == {"+"} and all(type(p) is str for p in parts):
            return "".join(parts)
        return Expr(self.text[start:self.end])

    def unary(self) -> Any:
        start = self.at
        if self.kind in ("op", "name") and self.tok in ("-", "+", "!", "~", "not"):
            sign = self.tok
            self.advance()
            v = self.unary()
            if type(v) in (int, float) and sign in ("-", "+"):
                return -v if sign == "-" else v
            return Expr(self.text[start:self.end])
        start, v = self.at, self.primary()
        while self.kind == "op" and self.tok in ("(", "[", ".") and not self.broke:
            if self.tok == ".":
                self.advance()
                self.advance()
            else:
                self.items(_CLOSE[self.tok])
            v = Expr(self.text[start:self.end])
        return v

    def primary(self) -> Any:
        kind, tok, start = self.kind, self.tok, self.at
        if self.is_("["):
            return self.items("]")
        if self.is_("{"):
            return self.mapping()
        if self.is_("("):
            inner = self.items(")")
            return inner[0] if len(inner) == 1 else Expr(self.text[start:self.end])
        if kind not in ("str", "num", "name"):
            raise ValueError(f"unexpected {tok!r}")
        self.advance()
        if kind == "str":
            return ast.literal_eval(tok.lstrip("&^"))
        if kind == "num":
            t = tok.replace("_", "")
            return int(t, 0) if t[:2] in ("0x", "0b") else float(t) if re.search(r"[.eE]", t) else int(t)
        return {"true": True, "false": False, "null": None}.get(tok, Expr(tok))

    def items(self, close: str) -> List[Any]:
        out = []
        self.depth += 1
        self.advance()
        while not self.is_(close):
            out.append(self.expr())
            if self.is_(","):
                self.advance()
            elif not self.is_(close):
                raise ValueError(f"expected {close!r}, found {self.tok!r}")
        self.depth -= 1
        self.advance()
        return out

    def mapping(self) -> Dict[Any, Any]:
        out: Dict[Any, Any] = {}
        self.depth += 1
        self.advance()
        while not self.is_("}"):
            key = self.expr()
            if self.is_("="):  # Lua style, {name = value}
                key = str(key)
            elif not self.is_(":"):
                raise ValueError(f"expected ':', found {self.tok!r}")
            self.advance()
            out[key] = self.expr()
            if self.is_(","):
                self.advance()
            elif not self.is_("}"):
                raise ValueError(f"expected '}}', found {self.tok!r}")
        self.depth -= 1
        self.advance()
        return out


def _const_at(text: str, name: str) -> Optional[Tuple[Any, str]]:
    m = re.search(rf"^const {name}\b[^=\n]*=\s*", text, re.M)
    if not m:
        return None
    try:
        r = _Literal(text, m.end())
        return r.expr(), text[m.end():r.end]
    except ValueError as e:
        raise SystemExit(f"[ghost-docs] cannot read const {name}: {e}")


def const(text: str, name: str, default: Any = None) -> Any:
    """`const NAME := <value>` at the top level of [text], read as Python data: dictionaries in their
    order, arrays, strings (`&"name"` and `"a" + "b"` among them), numbers, true / false / null, and
    anything else as an `Expr`. [default] when [text] declares no such constant. The one shape ghost's
    registries share is ROWS: `{"key": {"label": ..., "blurb": ...}}`."""
    found = _const_at(text, name)
    return default if found is None else found[0]


def const_source(text: str, name: str) -> str:
    """The constant's value as written, comments and all - for the two tables whose comments are
    data (the roster's group headings, the Masking effects' notes)."""
    found = _const_at(text, name)
    return "" if found is None else found[1]


def text(row: Dict[str, Any], key: str, default: str = "") -> str:
    """A row's field as text: a string, or a name as written; else [default]."""
    v = row.get(key)
    return v if isinstance(v, str) else default


def items(row: Dict[str, Any], key: str) -> List[Any]:
    v = row.get(key)
    return v if isinstance(v, list) else []


def pairs(row: Dict[str, Any], key: str) -> Dict[str, Any]:
    v = row.get(key)
    return v if isinstance(v, dict) else {}


_STRING = r'"(?:[^"\\\n]|\\.)*"|\'(?:[^\'\\\n]|\\.)*\''


def code_of(text: str, mark: str = "#", strings: bool = True) -> str:
    """[text] with its comments taken out - a [mark] outside a string literal, to the line's end - and
    without [strings], its string literals too, so a name in a tooltip is not a reference."""
    return re.sub(f"({_STRING})|{re.escape(mark)}[^\n]*",
                  lambda m: m.group(1) if m.group(1) and strings else "", text)


class Class(NamedTuple):
    doc: str  # the comment block directly over `class Name`, as markdown
    line: int  # 1-based
    body: str  # the lines after it that are indented or blank, one tab of indent taken off


class Script:
    """A GDScript file, read once: its header (`class_name`, `extends`, the leading `##` doc), its
    inner classes, and any of its constants as data."""

    def __init__(self, path: Path) -> None:
        self.path = path
        self.name = path.stem
        self.text = path.read_text()
        self.class_name, self.extends, self.doc = _parse_header(self.text)

    @property
    def rel(self) -> str:
        return self.path.relative_to(ROOT).as_posix()

    def const(self, name: str, default: Any = None) -> Any:
        return const(self.text, name, default)

    @cached_property
    def classes(self) -> Dict[str, Class]:
        out: Dict[str, Class] = {}
        lines = self.text.split("\n")
        for i, line in enumerate(lines):
            m = re.match(r"class (\w+)", line)
            if not m:
                continue
            doc: List[str] = []
            j = i - 1
            while j >= 0 and lines[j].strip().startswith("#"):
                said = lines[j].strip().lstrip("#").strip()
                if not re.fullmatch(r"-{3,}", said):  # a ruler is decoration
                    doc.insert(0, said)
                j -= 1
            body, quoted = [], False  # a line of a multi-line string may start at the margin
            for line_ in lines[i + 1:]:
                if not quoted and line_.strip() and not line_.startswith(("\t", " ")):
                    break
                body.append(line_[1:] if line_.startswith("\t") else line_)
                quoted ^= line_.count('"""') % 2 == 1
            out[m.group(1)] = Class("\n\n".join(md(p) for p in paragraphs(doc)), i + 1, "\n".join(body))
        return out


_SCRIPTS: Dict[Path, Script] = {}


def script_at(path: Path) -> Script:
    if path not in _SCRIPTS:
        _SCRIPTS[path] = Script(path)
    return _SCRIPTS[path]


def folder_scripts(folder: str) -> List[Script]:
    return [script_at(p) for p in sorted((SCRIPTS / folder).glob("*.gd"))]


def autoloads() -> Dict[str, str]:
    """project.godot's autoloads: name -> its script's path from the root."""
    project = (ROOT / "project.godot").read_text()
    return dict(re.findall(r'^(\w+)="\*?res://([^"]+\.gd)"', project, re.M))


def class_index() -> Dict[str, Script]:
    """Every script under src/ by the name the code calls it: its class_name, or its autoload
    name in project.godot (Spectrum and Director have no class_name)."""
    scripts = [script_at(p) for p in sorted(SCRIPTS.rglob("*.gd"))]
    out = {s.class_name: s for s in scripts if s.class_name}
    for name, rel in autoloads().items():
        if (ROOT / rel).exists():
            out.setdefault(name, script_at(ROOT / rel))
    return out


def _parse_header(text: str) -> Tuple[Optional[str], Optional[str], List[str]]:
    """Extract `class_name`, `extends`, and the leading `##` doc block.

    The doc block is the first contiguous run of `##` lines before the first
    declaration (func/var/const/class/signal/enum). Returned with the `##`
    prefix stripped; blank doc lines preserved as paragraph breaks."""
    class_name = None
    extends = None
    doc: List[str] = []
    in_doc = False
    for line in text.splitlines():
        s = line.strip()
        if s.startswith("##"):
            doc.append(s[2:].lstrip())
            in_doc = True
            continue
        if in_doc:
            break
        if s.startswith("extends ") and extends is None:
            extends = s.split()[1]
        elif s.startswith("class_name "):
            class_name = s.split()[1]
        elif s.startswith(("func ", "var ", "const ", "class ", "signal ", "enum ")):
            break
    return class_name, extends, doc


def md(text: str) -> str:
    """GDScript doc markup -> markdown: `[param x]` -> `x`, `[Class]` -> `Class`; every tag kind
    (`[constant X]`, `[method X]`, ...) must be handled, or it shows verbatim."""
    text = re.sub(r"\[code\](.*?)\[/code\]", r"`\1`", text, flags=re.S)
    text = re.sub(r"\[(?:param|constant|method|member|signal|enum|annotation) ([\w.]+)\]", r"`\1`", text)
    return re.sub(r"\[([A-Z]\w*(?:\.\w+)*)\]", r"`\1`", text)


def paragraphs(doc: List[str]) -> List[str]:
    out: List[str] = []
    cur: List[str] = []
    for line in doc + [""]:
        if line:
            cur.append(line)
        elif cur:
            out.append(" ".join(cur))
            cur = []
    return out


def one_liner(doc: List[str], strip_name: str = "") -> str:
    """First doc paragraph as a single line, optional `Name -` prefix stripped."""
    paras = paragraphs(doc)
    if not paras:
        return ""
    line = paras[0]
    if strip_name:
        line = re.sub(rf"^{re.escape(strip_name)}\s+-\s+", "", line, flags=re.IGNORECASE)
    if len(line) > 300:
        line = line[:300].rsplit(" ", 1)[0] + " ..."
    return md(line)


def full_doc(doc: List[str]) -> str:
    return "\n\n".join(md(p) for p in paragraphs(doc))


def _first(text: str, pattern: str) -> Optional[str]:
    m = re.search(pattern, text)
    return m.group(1) if m else None


def format_parts() -> Dict[str, dict]:
    """The parts a definition may name, by key (`FormatPart.PARTS`): each row's label, blurb and script."""
    return const((SCRIPTS / "format" / "format_part.gd").read_text(), "PARTS", {})


def part_rows(key: str) -> Dict[str, dict]:
    """The settings of the part keyed [key] that is only its rows (its row's `rows`, a file of data/parts/): {} for any other."""
    name = format_parts().get(key, {}).get("rows")
    path = ROOT / "data" / "parts" / f"{name}.json"
    return json.loads(path.read_text()) if name and path.exists() else {}


def format_definitions() -> Dict[str, dict]:
    """The formats as data (`data/formats/KEY.json`, read by `Format.REGISTRY`), by key in their `order` - each with the code a
    format not yet made of parts still has laid in (`Format.SCRIPTED`: its `script` and `card`) and its set's parts before its own
    (`set`, data/sets/), as `Format.REGISTRY` lays them."""
    scripted = const((SCRIPTS / "format" / "format.gd").read_text(), "SCRIPTED", {})
    found = []
    for path in sorted((ROOT / "data" / "formats").glob("*.json")):
        try:
            d = json.loads(path.read_text())
        except ValueError:
            warn(f"{path.relative_to(ROOT)} is not JSON")
            continue
        if not isinstance(d, dict) or "label" not in d or "blurb" not in d:
            warn(f"{path.relative_to(ROOT)} is no format's definition (a label and a blurb at least)")
            continue
        if "res://" in path.read_text():
            warn(f"{path.relative_to(ROOT)} names a path: a definition names its parts and code by key (FormatPart.PARTS, "
                 "Format.SCRIPTED), never by where a file is")
        if isinstance(d.get("set"), str):
            place = ROOT / "data" / "sets" / f"{d['set']}.json"
            if place.exists():
                d["parts"] = list(json.loads(place.read_text()).get("parts", [])) + list(d.get("parts", []))
            else:
                warn(f"{path.relative_to(ROOT)} is shown in the set '{d['set']}', which data/sets/ has no file for")
        d.update(scripted.get(path.stem, {}))
        found.append((float(d.get("order", 1000)), path.stem, d))
    for k in scripted:
        if not (ROOT / "data" / "formats" / f"{k}.json").exists():
            warn(f"src/format/format.gd: Format.SCRIPTED names '{k}', which no definition in data/formats/ is")
    return {k: d for _, k, d in sorted(found, key=lambda e: (e[0], e[1]))}


def find(stem: str) -> Script:
    """A script by its file name alone: its folder is looked up, never written here, so a script that
    moves folders needs no edit in this file. The scene catalog is left out - `glyphs` and `terrain`
    are a generator and a scene both - and a scene is read from `SCENES_DIR`."""
    found = [p for p in script_paths() if p.stem == stem and p.parent != SCENES_DIR]
    if len(found) != 1:
        raise SystemExit(f"[ghost-docs] docs.py reads src/*/{stem}.gd and found {len(found)}: "
                         + (", ".join(p.relative_to(ROOT).as_posix() for p in found) or "none"))
    return script_at(found[0])
