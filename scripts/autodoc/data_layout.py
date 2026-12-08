"""One layout for every JSON file under data/, as the consts in code are written: a value on one line where the line fits WIDTH
columns (a tab counted as four); else its members packed onto lines of WIDTH, the first on its opening line and the rest a tab
deeper, an object or a list of containers starting a line of its own, and a member too wide for a line broken the same way. Keys
in their order (order is meaning); every number written as it was; text as UTF-8, never escaped to ASCII.

A file is rewritten only when its parsed value is unchanged by the layout. A file with a license beside it
(`<name>.LICENSE`) is someone else's and kept as shipped.
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any, List, Tuple

from autodoc.base import ROOT, _write_if_changed, control, warn

WIDTH = 130
DATA = ROOT / "data"


class _Raw(str):
    """A number as the file wrote it."""


class _Pairs(list):
    """An object's members, in order, duplicates kept."""


def _parse(text: str) -> Any:
    return json.loads(text, parse_float=_Raw, parse_int=_Raw, parse_constant=_Raw, object_pairs_hook=_Pairs)


def _flat(v: Any) -> str:
    if isinstance(v, _Raw):
        return str(v)
    if isinstance(v, _Pairs):
        return "{" + ", ".join(f"{json.dumps(k, ensure_ascii=False)}: {_flat(x)}" for k, x in v) + "}"
    if isinstance(v, list):
        return "[" + ", ".join(_flat(x) for x in v) + "]"
    return json.dumps(v, ensure_ascii=False)


def _big(v: Any) -> bool:
    """Whether [param v] starts its own line in a container broken over lines: an object, or a list holding a container."""
    return isinstance(v, _Pairs) and len(v) > 0 or isinstance(v, list) and any(isinstance(e, list) and e for e in v)


def _width(line: str) -> int:
    return len(line.expandtabs(4))


def _lines(v: Any, depth: int, head: str, tail: str) -> List[str]:
    """[param v] at [param depth] tabs, after [param head] (its key) and before [param tail] (a comma or nothing)."""
    pad = "\t" * depth
    one = pad + head + _flat(v) + tail
    if _width(one) <= WIDTH or not isinstance(v, list) or not v:
        return [one]
    obj = isinstance(v, _Pairs)
    items: List[Tuple[str, Any]] = ([(json.dumps(k, ensure_ascii=False) + ": ", x) for k, x in v] if obj
                                    else [("", x) for x in v])
    close = ("}" if obj else "]") + tail
    out: List[str] = []
    cur, fresh = pad + head + ("{" if obj else "["), True
    for i, (h, x) in enumerate(items):
        token, end = h + _flat(x), close if i == len(items) - 1 else ","
        if not (_big(x) and not fresh) and _width(cur + ("" if fresh else ", ") + token + end) <= WIDTH:
            cur, fresh = cur + ("" if fresh else ", ") + token, False
            continue
        out.append(cur if fresh else cur + ",")
        if _width("\t" * (depth + 1) + token + end) <= WIDTH:
            cur = "\t" * (depth + 1) + token
        else:
            block = _lines(x, depth + 1, h, "")
            out, cur = out + block[:-1], block[-1]
        fresh = False
    return out + [cur + close]


def layout(text: str) -> str:
    """[param text], a JSON document, in the layout."""
    return "\n".join(_lines(_parse(text), 0, "", "")) + "\n"


def files() -> List[Path]:
    """Every JSON file under data/ that is the project's own."""
    return [p for p in sorted(DATA.rglob("*.json")) if not p.with_suffix(".LICENSE").exists()]


def format_data() -> None:
    """Every data file in the layout: written where it is not (under --check, reported stale), a file the layout would change
    the meaning of said and left.

    The control, run first: a planted document is laid out as the rules say (an object on a line of its own, a list packed and
    broken at WIDTH), laid out again it is unchanged, and its numbers keep their spelling.
    """
    planted = '{"a": [1.0, 1e9, "é"], "b": {"c": 1},\n"d": [%s]}' % ", ".join(['"%s"' % ("x" * 20)] * 6)
    x = '"%s"' % ("x" * 20)
    want = '{"a": [1.0, 1e9, "é"],\n\t"b": {"c": 1},\n\t"d": [%s,\n\t\t%s]}\n' % (", ".join([x] * 5), x)
    control("format_data", layout(planted) == want and layout(want) == want)
    for p in files():
        text = p.read_text()
        try:
            out = layout(text)
        except ValueError as e:
            warn(f"{p.relative_to(ROOT).as_posix()}: not JSON ({e})")
            continue
        if json.loads(out) != json.loads(text):
            warn(f"{p.relative_to(ROOT).as_posix()}: the layout would change what it says - left as it is")
            continue
        _write_if_changed(p, out)
