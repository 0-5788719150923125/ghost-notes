"""The words agents are told, read from rules/ without Godot: a rules file (rules/<group>/<role>.yaml) parsed as `MiniYaml`
(src/core/yaml.gd) parses it - block maps and lists by indentation, one-line flow collections, quoted and plain scalars, block
scalars (`|`, `>`, and `-` after either) and `#` comments; anything else is an error, never read some other way - and the words
a registry's rows take from it: a toolset's (`AgentToolset`, a script naming its rules file by `const RULES`) under `tools`."""

from __future__ import annotations

import re
from typing import Any, Dict, List, Optional, Tuple

from autodoc.base import ROOT, warn

RULES_DIR = ROOT / "rules"
## The constant whose rows take their words from the rules file a script's `RULES` names, and the part they are under.
WORDED = {"TOOLS": "tools"}

_FILES: Dict[str, Optional[Dict[str, Any]]] = {}


class YamlError(Exception):
    pass


def parse(text: str) -> Any:
    """[text] read as MiniYaml reads it; a `YamlError` naming the line for what it does not read."""
    return _Parser(text).document()


def load(file: str) -> Optional[Dict[str, Any]]:
    """The rules file [file] ("table/diorama"), parsed once; None (and a warning) where it is missing or does not parse."""
    if file not in _FILES:
        path = RULES_DIR / f"{file}.yaml"
        data: Optional[Dict[str, Any]] = None
        if not path.exists():
            warn(f"rules/{file}.yaml is named, and is no file")
        else:
            try:
                got = parse(path.read_text())
                data = got if isinstance(got, dict) else None
                if data is None:
                    warn(f"rules/{file}.yaml is not a map of parts")
            except YamlError as e:
                warn(f"rules/{file}.yaml does not parse: {e}")
        _FILES[file] = data
    return _FILES[file]


def worded(rules: Any, key: str, rows: Dict[str, Any]) -> Dict[str, Any]:
    """[rows] (a script's constant [key]) with each row's words beside its code, where the script names a rules file ([rules],
    its `RULES`) and [key] is a constant of `WORDED`: a row's `label` and `blurb` are its entry's there."""
    if key not in WORDED or not isinstance(rules, str):
        return rows
    part = (load(rules) or {}).get(WORDED[key])
    words = part if isinstance(part, dict) else {}
    return {k: ({**{w: v for w, v in words[k].items() if w != "args"}, **r}
                if isinstance(r, dict) and isinstance(words.get(k), dict) else r) for k, r in rows.items()}


class _Parser:
    """MiniYaml's grammar, line for line where it can be: the lines that are not blank, each its number, indent and text."""

    def __init__(self, text: str) -> None:
        self.raw = text.split("\n")
        self.lines: List[Tuple[int, int, str]] = []
        self.i = 0
        for k, line in enumerate(self.raw):
            line = _strip_comment(line)
            j = len(line) - len(line.lstrip(" "))
            if j < len(line) and line[j] == "\t":
                raise YamlError(f"line {k + 1}: tab in indentation (use spaces)")
            body = line[j:].rstrip()
            if not body:
                continue
            if j == 0 and (body.startswith("---") or body.startswith("...") or body.startswith("%")):
                raise YamlError(f"line {k + 1}: documents and directives are not supported")
            self.lines.append((k + 1, j, body))

    def document(self) -> Any:
        if not self.lines:
            return {}
        root = self.block(self.lines[0][1])
        if self.i < len(self.lines):
            raise YamlError(f"line {self.lines[self.i][0]}: unexpected content (indentation mismatch?)")
        return root

    def block(self, indent: int) -> Any:
        t = self.lines[self.i][2]
        return self.list_(indent) if t == "-" or t.startswith("- ") else self.map_(indent)

    def list_(self, indent: int) -> List[Any]:
        out: List[Any] = []
        while self.i < len(self.lines):
            n, ind, t = self.lines[self.i]
            if ind < indent:
                break
            if ind > indent:
                raise YamlError(f"line {n}: bad indentation")
            if not (t == "-" or t.startswith("- ")):
                break
            if t == "-":
                self.i += 1
                out.append(self.block(self.lines[self.i][1]) if self.i < len(self.lines) and self.lines[self.i][1] > indent
                           else None)
                continue
            after = t[1:]
            content = after.lstrip(" ")
            content_indent = indent + 1 + len(after) - len(content)
            if content in ("|", ">", "|-", ">-"):
                self.i += 1
                out.append(self.scalar_block(content, indent, n))
            elif content.startswith("- ") or content == "-" or _key_colon(content) >= 0:
                self.lines[self.i] = (n, content_indent, content)
                out.append(self.block(content_indent))
            else:
                out.append(_value(content, n))
                self.i += 1
        return out

    def map_(self, indent: int) -> Dict[str, Any]:
        out: Dict[str, Any] = {}
        while self.i < len(self.lines):
            n, ind, t = self.lines[self.i]
            if ind < indent:
                break
            if ind > indent:
                raise YamlError(f"line {n}: bad indentation")
            if t == "-" or t.startswith("- "):
                raise YamlError(f"line {n}: unexpected list item inside a map")
            ci = _key_colon(t)
            if ci < 0:
                raise YamlError(f"line {n}: expected 'key: value'")
            key = t[:ci].strip()
            if key[:1] in ("'", '"'):
                key = str(_Flow(key, n).quoted())
            if key in out:
                raise YamlError(f"line {n}: duplicate key '{key}'")
            rest = t[ci + 1:].strip()
            self.i += 1
            if rest in ("|", ">", "|-", ">-"):
                out[key] = self.scalar_block(rest, indent, n)
            elif rest:
                out[key] = _value(rest, n)
            elif self.i < len(self.lines) and self.lines[self.i][1] > indent:
                out[key] = self.block(self.lines[self.i][1])
            elif self.i < len(self.lines) and self.lines[self.i][1] == indent and (
                    self.lines[self.i][2] == "-" or self.lines[self.i][2].startswith("- ")):
                out[key] = self.list_(indent)
            else:
                out[key] = None
        return out

    def scalar_block(self, head: str, parent: int, n: int) -> str:
        """The block scalar whose header [head] ends line [n]: the raw lines after it that are blank or indented past [parent],
        their common indentation cut, kept (`|`) or folded (`>`), with one final line break unless `-`."""
        body: List[str] = []
        ind, last, k = -1, n, n
        while k < len(self.raw):
            line = self.raw[k].rstrip()
            if not line.strip():
                body.append("")
                k += 1
                continue
            j = len(line) - len(line.lstrip(" "))
            if j <= parent:
                break
            if ind < 0:
                ind = j
            elif j < ind:
                raise YamlError(f"line {k + 1}: a block scalar's line is indented less than its first")
            body.append(line[ind:])
            last = k + 1
            k += 1
        while body and body[-1] == "":
            body.pop()
        while self.i < len(self.lines) and self.lines[self.i][0] <= last:
            self.i += 1
        if head.startswith(">"):
            text = ""
            for ln in body:
                if not ln:
                    text += "\n"
                else:
                    if text and not text.endswith("\n"):
                        text += " "
                    text += ln
        else:
            text = "\n".join(body)
        return text if head.endswith("-") or not text else text + "\n"


def _strip_comment(line: str) -> str:
    """[line] without a trailing `#` comment: one starts at the line's start or after whitespace, outside quotes."""
    q, k = "", 0
    while k < len(line):
        c = line[k]
        if not q:
            if c in ("'", '"'):
                q = c
            elif c == "#" and (k == 0 or line[k - 1] in " \t"):
                return line[:k]
        elif q == "'":
            if c == "'":
                q = ""
        else:
            if c == "\\":
                k += 1
            elif c == '"':
                q = ""
        k += 1
    return line


def _key_colon(s: str) -> int:
    """The colon parting a block map's key from its value: outside brackets and quotes, before a space or the end; -1 for none."""
    q, depth, k = "", 0, 0
    while k < len(s):
        c = s[k]
        if not q:
            if c in ("'", '"'):
                q = c
            elif c in "[{":
                depth += 1
            elif c in "]}":
                depth -= 1
            elif c == ":" and depth == 0 and (k + 1 >= len(s) or s[k + 1] == " "):
                return k
        elif q == "'":
            if c == "'":
                q = ""
        else:
            if c == "\\":
                k += 1
            elif c == '"':
                q = ""
        k += 1
    return -1


def _value(s: str, n: int) -> Any:
    """A value on one line: a flow collection, a quoted string, or a scalar."""
    if s[:1] in ("[", "{", "'", '"'):
        f = _Flow(s, n)
        v = f.value()
        f.ws()
        if f.pos < len(s):
            raise YamlError(f"line {n}: trailing characters after a value (flow must fit on one line)")
        return v
    return _scalar(s, n)


def _scalar(t: str, n: int) -> Any:
    if not t:
        return None
    if t[0] in "&*!|>":
        raise YamlError(f"line {n}: anchors, aliases, tags and this block scalar's header are not supported")
    if t in ("true", "True"):
        return True
    if t in ("false", "False"):
        return False
    if t in ("null", "Null", "~"):
        return None
    if re.fullmatch(r"[+-]?\d+", t):
        return int(t)
    if re.fullmatch(r"[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?", t):
        return float(t)
    return t


class _Flow:
    """A one-line flow value read from [s] at [pos]."""

    def __init__(self, s: str, n: int) -> None:
        self.s, self.n, self.pos = s, n, 0

    def ws(self) -> None:
        while self.pos < len(self.s) and self.s[self.pos] in " \t":
            self.pos += 1

    def value(self) -> Any:
        self.ws()
        if self.pos >= len(self.s):
            raise YamlError(f"line {self.n}: unterminated flow value (flow must fit on one line)")
        c = self.s[self.pos]
        if c == "[":
            return self.collection("]")
        if c == "{":
            return self.collection("}")
        if c in ("'", '"'):
            return self.quoted()
        start = self.pos
        while self.pos < len(self.s) and self.s[self.pos] not in ",]}":
            self.pos += 1
        return _scalar(self.s[start:self.pos].strip(), self.n)

    def collection(self, close: str) -> Any:
        self.pos += 1
        out: Any = [] if close == "]" else {}
        self.ws()
        if self.pos < len(self.s) and self.s[self.pos] == close:
            self.pos += 1
            return out
        while True:
            if close == "]":
                out.append(self.value())
            else:
                self.ws()
                if self.pos < len(self.s) and self.s[self.pos] in ("'", '"'):
                    key = str(self.quoted())
                else:
                    start = self.pos
                    while self.pos < len(self.s) and self.s[self.pos] not in ":},":
                        self.pos += 1
                    key = self.s[start:self.pos].strip()
                self.ws()
                if self.pos >= len(self.s) or self.s[self.pos] != ":":
                    raise YamlError(f"line {self.n}: expected ':' in a flow map")
                self.pos += 1
                if key in out:
                    raise YamlError(f"line {self.n}: duplicate key '{key}'")
                out[key] = self.value()
            self.ws()
            if self.pos >= len(self.s):
                raise YamlError(f"line {self.n}: unterminated '{'[' if close == ']' else '{'}' (flow must fit on one line)")
            if self.s[self.pos] == ",":
                self.pos += 1
                continue
            if self.s[self.pos] == close:
                self.pos += 1
                return out
            raise YamlError(f"line {self.n}: expected ',' or '{close}'")

    def quoted(self) -> str:
        q = self.s[self.pos]
        self.pos += 1
        out = ""
        escapes = {"n": "\n", "r": "\r", "t": "\t", '"': '"', "\\": "\\"}
        while self.pos < len(self.s):
            c = self.s[self.pos]
            if q == "'":
                if c == "'":
                    if self.pos + 1 < len(self.s) and self.s[self.pos + 1] == "'":
                        out += "'"
                        self.pos += 2
                        continue
                    self.pos += 1
                    return out
                out += c
            elif c == "\\":
                self.pos += 1
                if self.pos >= len(self.s):
                    break
                out += escapes.get(self.s[self.pos], self.s[self.pos])
            elif c == '"':
                self.pos += 1
                return out
            else:
                out += c
            self.pos += 1
        raise YamlError(f"line {self.n}: unterminated quoted string")
