"""The page kit: a page is a list of blocks (paragraphs, lists, tables)."""

from __future__ import annotations

from typing import Any, Dict, Iterable, List, Optional, Sequence, Union

from autodoc.base import warn
from autodoc.maps import AUTOGEN_HEADER
from autodoc.gd import items, md, text

# ---------------------------------------------------------------------------
# The page kit: a page is a list of blocks
# ---------------------------------------------------------------------------

Block = Union[str, List[str]]


def page(title: str, blocks: Iterable[Block]) -> str:
    """A generated page: its header and title, then each block - a paragraph, or a list of lines (a
    table, a list) - with a blank line between."""
    parts = [f"{AUTOGEN_HEADER}\n# {title}"] + [b if isinstance(b, str) else "\n".join(b) for b in blocks]
    return "\n\n".join(parts).rstrip() + "\n"


def entry(head: str, lead: Optional[str], doc: Optional[str], *body: Optional[Block], level: int = 2,
          missing: str = "") -> List[Block]:
    """One entry of a registry: its heading, a lead line, its doc - or, when [missing] says what to
    warn, a warning that it has none - then the rest, each block left out when empty."""
    if not doc and missing:
        warn(missing)
    return ["#" * level + " " + head] + [b for b in (lead, doc, *body) if b]


def table(head: Union[Sequence[str], str], rows: Iterable[Sequence[Any]], rule: str = "") -> List[str]:
    """A markdown table, a `|` in a cell escaped. [head] is the heading's cells, or its line as written;
    [rule] the line under it, when not `| --- |` under each heading."""

    def line(cells: Iterable[str]) -> str:
        return "| " + " | ".join(cells) + " |"

    heading = head if isinstance(head, str) else line(head)
    return [heading, rule or line("---" for _ in range(heading.count("|") - 1))] + [
        line(str(c).replace("|", "\\|") for c in row) for row in rows
    ]


def link(rel: str, line: Optional[int] = None) -> str:
    """Markdown source link from docs/ to a repo file (with #L anchor)."""
    return f"[{rel}:{line}](../{rel}#L{line})" if line else f"[{rel}](../{rel})"


def field_table(fields: Dict[str, Dict[str, Any]]) -> Optional[List[str]]:
    """A class's FIELDS as a table: the setting, its default (unset: drawn or worked out, as it
    says), and what it does."""

    def shown(d: Any) -> str:
        return "unset" if d is None else "on" if d is True else "off" if d is False else f"`{d}`"

    if not fields:
        return None
    return table(["Setting", "Default", "What it does"],
                 ([f"`{k}` {r.get('label', '')}", shown(r.get("default")), md(str(r.get("blurb", "")))]
                  for k, r in fields.items()))


def schema_table(fields: Dict[str, Dict[str, Any]]) -> List[str]:
    """A table of fields an editor builds its rows from: the key, what the editor calls it, its type
    (and options), and its sentence."""

    def kind(r: Dict[str, Any]) -> str:
        opts = [o for o in items(r, "options") if o]
        return text(r, "type") + (": " + ", ".join(f"`{o}`" for o in opts) if opts else "")

    return table(["Key", "In the editor", "Type", "What it is"],
                 ([f"`{k}`", text(r, "label"), kind(r), md(text(r, "blurb"))] for k, r in fields.items()))
