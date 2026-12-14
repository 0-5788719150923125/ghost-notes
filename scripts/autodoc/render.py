"""Pages as data (scripts/autodoc/pages.json): each page a title, its one line and its sections, each section drawn the one way
its kind says - a script's header, a registry's rows as a table, each row an entry, or a named source for what is no registry.

A section is one of:

  {"doc": "Class"}                        the class's header: what it is, then its Use, Why and Traps, and where it is
  {"rows": "Class.CONST", "columns": [[heading, field...]...], "group": field, "groups": "Class.CONST"}
                                          the rows as a table, a column's fields joined ("@key" the row's key, "`a+b`" fields
                                          written together as code); grouped, a table a group, headed by the group's label and blurb;
                                          rows a data file holds are named `path.json#key` (`data/delivery/acts.json#acts`)
  {"entries": "Class.CONST", "fields": field}
                                          a heading a row (its key and label), its blurb, and its fields as a table (a row's own
                                          `fields`, or, where the registry names inner classes, each class's doc and FIELDS)
  {"source": name}                        what a function of SOURCES draws (a folder of definitions, the scene roster, the flags)

and may carry a `title` (a heading over it) and `text` (a sentence under the heading, for what no header says).
"""

from __future__ import annotations

import json
import re
from pathlib import Path
from typing import Any, Callable, Dict, List, Optional

from autodoc.base import ROOT, warn
from autodoc.gd import Class, Script, const, find, md, paragraphs, row_class
from autodoc.kit import Block, field_table, link, page, table
from autodoc.words import worded

PAGES = ROOT / "scripts" / "autodoc" / "pages.json"
LABELS = ("Use", "Why", "Traps", "Gate")
_LABEL = re.compile(r"^(%s):\s*(.*)$" % "|".join(LABELS))


def pages() -> List[Dict[str, Any]]:
    """The pages as pages.json writes them."""
    return json.loads(PAGES.read_text())


def parts_of(doc: List[str]) -> Dict[str, Any]:
    """A header read into its parts: `summary` (its first line, the name taken off), `body` (its other paragraphs) and each
    label's words (`Use`, `Why`, `Traps`, `Gate`), a label's words running on to the next label or the end."""
    out: Dict[str, Any] = {"summary": "", "body": []}
    plain: List[str] = []
    label = ""
    for line in doc:
        m = _LABEL.match(line)
        if m:
            label = m.group(1)
            out[label] = m.group(2)
            continue
        if label and line:
            out[label] += " " + line
            continue
        label = ""
        plain.append(line)
    paras = paragraphs(plain)
    if paras:
        out["summary"] = re.sub(r"^[^:]{1,48}? - ", "", paras[0], count=1)
        out["body"] = paras[1:]
    return out


def summary(doc: List[str]) -> str:
    """A header's first sentence (to its first colon or full stop), notes in parentheses left out: one line for a list."""
    s = parts_of(doc)["summary"]
    s = re.sub(r"\s*\((?:[^()]*(?:next/|\.md)[^()]*)\)", "", s)
    m = re.search(r"(?<=[a-z\)`\]])[.:;] ", s)
    s = s[:m.start()] if m else s.rstrip(".")
    return md(s if len(s) <= 200 else s[:200].rsplit(" ", 1)[0] + " ...")


def doc_blocks(sc: Script, level: int = 0, title: str = "") -> List[Block]:
    """Script [param sc]'s header as a page shows it: what it is, its other paragraphs, how it is used and why, its traps, and
    where it is - under a heading of [param level] where a title is given."""
    p = parts_of(sc.doc)
    out: List[Block] = ["#" * level + " " + title] if level and title else []
    lead = p["summary"][:1].upper() + p["summary"][1:]
    out += [md(x) for x in [lead] + p["body"] if x]
    out += [f"**{k}.** {md(p[k])}" for k in ("Use", "Why", "Traps") if p.get(k)]
    out.append(f"Source: {link(sc.rel)}")
    return out


def cell(v: Any) -> str:
    """A field's value in a table's cell."""
    if v is None or v == "" or v == [] or v == {}:
        return ""
    if isinstance(v, bool):
        return "yes" if v else "no"
    if isinstance(v, float):
        return f"{v:g}"
    if isinstance(v, str):
        return md(v.replace("res://", ""))
    if isinstance(v, list):
        if len(v) == 2 and all(isinstance(x, (int, float)) and not isinstance(x, bool) for x in v):
            return f"{v[0]:g} - {v[1]:g}"
        return ", ".join(f"`{x}`" if isinstance(x, str) else cell(x) for x in v)
    if isinstance(v, dict):
        return "; ".join(f"`{k}` {cell(x)}" for k, x in v.items())
    return str(v)


class _DataFile:
    """A data file a section's rows are read from, standing where a script would: its path, and no inner classes."""

    def __init__(self, rel: str) -> None:
        self.rel = rel
        self.classes: Dict[str, Class] = {}


def _whence(ref: str, sc: Any, n: int) -> str:
    """The line over a section's rows: where they are kept, and how many."""
    if isinstance(sc, _DataFile):
        key = ref.partition("#")[2]
        return f"The `{key}` of {link(sc.rel)}, {n} rows." if key else f"{link(sc.rel)}, {n} rows."
    return f"`{ref}` in {link(sc.rel)}, {n} rows."


class Pages:
    """What every section is drawn from: every script by its class name, and the named sources."""

    def __init__(self, classes: Dict[str, Script], sources: Dict[str, Callable[[], List[Block]]]) -> None:
        self.classes = classes
        self.sources = sources

    def script(self, name: str) -> Optional[Script]:
        # (a script with no class_name by its file's name)
        sc = self.classes.get(name) or (find(name) if name.islower() else None)
        if sc is None:
            warn(f"pages.json names {name}, which no script declares")
        return sc

    def rows(self, ref: str) -> tuple:
        """`Class.CONST` read: (its script, its rows); an unknown class or a constant that is no rows is said. A data file's rows
        are `path.json#key` (its key `key`, from the repository's root; no `#`, the whole file): (the file, as a script with no
        classes, its rows). Rows whose words are in a rules file (a toolset's `TOOLS`, `words.worded`) are read with them."""
        if "#" in ref or ref.endswith(".json"):
            rel, _, key = ref.partition("#")
            path = ROOT / rel
            rows = json.loads(path.read_text()) if path.exists() else None
            rows = rows.get(key) if key and rows else rows
            if not isinstance(rows, dict) or not rows:
                warn(f"pages.json reads {ref}, which holds no rows there")
                return None, {}
            return _DataFile(rel), worded(json.loads(path.read_text()).get("rules"), "TOOLS", rows) if key == "tools" else rows
        name, _, key = ref.partition(".")
        sc = self.script(name)
        if sc is None:
            return None, {}
        rows = sc.const(key, None)
        if not rows:
            warn(f"pages.json reads {ref}, which {sc.rel} does not hold as rows")
            return sc, {}
        return sc, worded(sc.const("RULES"), key, rows)

    def section(self, s: Dict[str, Any], level: int) -> List[Block]:
        out: List[Block] = []
        if s.get("title"):
            out.append("#" * level + " " + s["title"])
            level += 1
        if s.get("text"):
            out.append(md(s["text"]))
        if "doc" in s:
            sc = self.script(s["doc"])
            return out + (doc_blocks(sc) if sc else [])
        if "source" in s:
            return out + self.sources[s["source"]]()
        if "rows" in s:
            return out + self._table(s)
        if "entries" in s:
            return out + self._entries(s, level)
        warn(f"pages.json: a section of no kind ({sorted(s)})")
        return out

    def _table(self, s: Dict[str, Any]) -> List[Block]:
        sc, rows = self.rows(s["rows"])
        if not rows:
            return []
        cols = s.get("columns") or [["Key", "@key"], ["Name", "label"], ["What it is", "blurb"]]

        def one(k: str, r: Dict[str, Any], f: str) -> str:
            if f == "@key":
                return f"`{k}`"
            if f.startswith("`") and f.endswith("`"):
                raw = "".join(str(r.get(x, "")) for x in f[1:-1].split("+")).strip()
                return f"`{raw}`" if raw else ""
            return cell(r.get(f))

        def line(k: str, r: Any) -> List[str]:
            r = r if isinstance(r, dict) else {"value": r}
            return [" ".join(one(k, r, f) for f in c[1:]).strip() for c in cols]

        out: List[Block] = [_whence(s["rows"], sc, len(rows))]
        if not s.get("group"):
            return out + [table([c[0] for c in cols], (line(k, r) for k, r in rows.items()))]
        _gs, groups = self.rows(s["groups"])
        for g, gr in groups.items():
            mine = {k: r for k, r in rows.items() if isinstance(r, dict) and r.get(s["group"]) == g}
            if mine:
                out += [f"**{gr.get('label', g)}.** {md(str(gr.get('blurb', '')))}".rstrip(),
                        table([c[0] for c in cols], (line(k, r) for k, r in mine.items()))]
        for k, r in rows.items():
            if isinstance(r, dict) and r.get(s["group"]) not in groups:
                warn(f"{s['rows']}['{k}'] names the group '{r.get(s['group'])}', which {s['groups']} has no row for")
        return out

    def _entries(self, s: Dict[str, Any], level: int) -> List[Block]:
        sc, rows = self.rows(s["entries"])
        if not rows:
            return []
        out: List[Block] = [_whence(s["entries"], sc, len(rows))]
        common = next((c for c in (const(k.body, "COMMON", {}) for k in sc.classes.values()) if c), {})
        if common:
            out += ["Every one also takes:", field_table(common)]
        for k, r in rows.items():
            if isinstance(r, str):
                # a registry of inner classes: each class's own doc and settings
                c = row_class(sc, r)
                if not c.doc:
                    warn(f"{sc.rel}: class {r} (registry key '{k}') has no doc comment")
                out += ["#" * level + f" `{k}` - {Path(r).stem}", md(c.doc) if c.doc else "", field_table(const(c.body, "FIELDS",
                    {})) or ""]
                continue
            out += ["#" * level + f" `{k}` - {r.get('label', k)}", md(str(r.get("blurb", "")))]
            f = r.get(s.get("fields", "fields"))
            if isinstance(f, dict) and f:
                out.append(field_table(f))
            elif isinstance(f, list) and f and all(isinstance(x, list) and len(x) == 2 for x in f):
                out.append(table(["Field", "What it is"], ([f"`{x[0]}`", md(str(x[1]))] for x in f)))
        return [b for b in out if b]

    def page(self, spec: Dict[str, Any]) -> str:
        blocks: List[Block] = [md(spec["line"][0].upper() + spec["line"][1:])]
        for s in spec.get("sections", []):
            blocks += self.section(s, 2)
        return page(spec["title"], [b for b in blocks if b])

    def counted(self, spec: Dict[str, Any]) -> str:
        """What a page lists, counted as its `counts` say (`[[Class.CONST, noun]...]`): "12 roles, 9 shapes". A count is of one
        registry, of several together (a list of them) or of a folder's files (`data/formats/*.json`). "" for a page of no
        registry; one that lists a registry and counts nothing is said."""
        out = []
        for refs, noun in spec.get("counts", []):
            n = 0
            for ref in refs if isinstance(refs, list) else [refs]:
                n += len(list(ROOT.glob(ref))) if "*" in ref else len(self.rows(ref)[1])
            out.append(f"{n} {noun}")
        if not out and not spec.get("subsystem") and any("rows" in s or "entries" in s or "source" in s for s in spec.get("sections", [])):
            warn(f"pages.json: {spec['page']} lists a registry and has no `counts`, so the README cannot say how many")
        return ", ".join(out)
