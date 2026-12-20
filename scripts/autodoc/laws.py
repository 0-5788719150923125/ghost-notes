"""The laws of the toolsets: what turns an agent's call away, each a row of a file of data/toolsets/ (a tool's `guards`, `checks`
and `holds`, `DraftTools`) - its name, when it is broken (`where`, a formula over what it reads) and what it says then (a reply
of its rules file). And which passage of a rules file is held by what.

A RULES FILE SAYS WHAT HOLDS A PASSAGE in a comment over it, which no agent reads:

    {{! HELD BY: idle, LayoutPlacer.rest_on }}

Each name is a law of a toolset whose words the file has, or what in a script does the holding (a class, `Class.member`). It
stands over the passage it is said of, to the next blank line, or the next tag alone on its line. A sentence that sets a limit
(`HARD`) in a file that says so anywhere, under no such comment, is listed on the page: taste, or a limit nothing is known to
hold."""

from __future__ import annotations

import json
import re
from typing import Any, Dict, List, Tuple

from autodoc.base import ROOT, control, warn
from autodoc.gd import Script
from autodoc.kit import Block, link, table
from autodoc.words import RULES_DIR, load

HELD = re.compile(r"^\{\{! HELD BY: (.+?) \}\}$")
HARD = re.compile(r"\b(must|never|at most|at least|no more than|cannot)\b", re.I)
KINDS = {"guards": "before anything is done", "checks": "once it is done", "holds": "by what was found"}


def laws_of(doc: Dict[str, Any]) -> List[Tuple[str, str, Dict[str, Any]]]:
    """(the tool, the kind, the law's row) of each law of a toolset's file, in the order they are asked."""
    out = [("every tool", "guards", r) for r in doc.get("guards", [])]
    for tool, row in doc.get("tools", {}).items():
        out += [(tool, kind, r) for kind in KINDS for r in row.get(kind, [])]
    return out


def _toolsets() -> Dict[str, Dict[str, Any]]:
    return {p.relative_to(ROOT).as_posix(): json.loads(p.read_text(encoding="utf-8"))
            for p in sorted((ROOT / "data" / "toolsets").glob("*.json"))}


def passages(text: str) -> List[Tuple[int, str, List[str]]]:
    """(the first line's number, the words, what holds it) of each passage of a rules file's prompt parts: its tools' words and
    its replies are said by the laws themselves, and are left out."""
    out: List[Tuple[int, str, List[str]]] = []
    held: List[str] = []
    para: List[str] = []
    depth, at, part = 0, 0, ""

    def end() -> None:
        nonlocal para, held
        if para:
            out.append((at, " ".join(para), held))
            para, held = [], []

    for n, raw in enumerate(text.split("\n"), 1):
        s = raw.strip()
        if depth or s.startswith("{{!"):
            if not depth:
                end()
                m = HELD.match(s)
                if m:
                    held = [x.strip() for x in m.group(1).split(",")]
            depth += s.count("{{") - s.count("}}")
        elif raw.startswith("# "):
            end()
            held, part = [], raw[2:].split(".")[0].strip()
        elif not s or re.fullmatch(r"(\{\{[#^/>][^}]*\}\})+", s):
            end()
        elif part not in ("tools", "replies"):
            if not para:
                at = n
            para.append(s)
    end()
    return out


def _plain(words: str) -> str:
    """Words without their sections' tags, two sections side by side (one or the other is said) parted by a `/`."""
    return re.sub(r"\{\{[#^/][^}]*\}\}", "", re.sub(r"(\S)\{\{/[^}]*\}\}\{\{[#^][^}]*\}\}(?=\S)", r"\1 / ", words))


def _unheld(text: str) -> List[Tuple[int, str]]:
    """(the line its passage begins on, the sentence) of each that sets a limit and has nothing said to hold it."""
    out = []
    for n, words, held in passages(text):
        if not held:
            plain = _plain(words)
            out += [(n, s) for s in re.split(r"(?<=[.!?]) +(?=[A-Z])", plain) if HARD.search(s)]
    return out


def _unknown(names: List[str], laws: set, classes: Dict[str, str]) -> List[str]:
    """The names of [names] that are no law and nothing a script declares."""
    out = []
    for name in names:
        owner, _, member = name.partition(".")
        if name in laws or (not member and owner in classes):
            continue
        if not (owner in classes and re.search(rf"^(?:static )?(?:func|const|var|class|enum) {re.escape(member)}\b",
                classes[owner], re.M)):
            out.append(name)
    return out


def check_laws(classes: Dict[str, Script]) -> None:
    """Whatever a rules file says holds a passage is there: a law of a toolset of its, or a class or a member of one.

    The control, run first: a passage held by a law and by a method that are there must pass, and one held by a law that is gone
    and by a constant that is gone must each be reported; a limit under no such comment is found, and the one held is not."""
    planted = "# prompt\n\n{{! HELD BY: near, Placer.put }}\nNothing may ever stand there, never.\n\nIt must be red. It is nice.\n"
    code = {"Placer": "static func put() -> void:\n\tpass\n"}
    control("check_laws", passages(planted)[0][2] == ["near", "Placer.put"] and not _unknown(["near", "Placer.put", "Placer"],
        {"near"}, code)
            and _unknown(["far", "Placer.HALF"], {"near"}, code) == ["far", "Placer.HALF"]
            and [s for _n,
                s in _unheld(planted)] == ["It must be red."] and _plain("{{^a}}one{{/a}}{{#a}}two{{/a}}.") == "one / two.")
    laws: Dict[str, set] = {}
    for doc in _toolsets().values():
        laws.setdefault(str(doc["rules"]), set()).update(str(r.get("says")) for _t, _k, r in laws_of(doc))
    text = {name: sc.text for name, sc in classes.items()}
    for path in sorted(RULES_DIR.rglob("*.md")):
        rel = path.relative_to(RULES_DIR).as_posix()[:-3]
        for n, line in enumerate(path.read_text(encoding="utf-8").split("\n"), 1):
            m = HELD.match(line.strip())
            for name in _unknown([x.strip() for x in m.group(1).split(",")], laws.get(rel, set()), text) if m else []:
                warn(f"rules/{rel}.md:{n}: held by `{name}`, which is no law of its toolset's and nothing a script declares")


def laws_source() -> List[Block]:
    """The page: each toolset's laws, and what its rules file asks that nothing is known to hold."""
    out: List[Block] = []
    for rel, doc in _toolsets().items():
        rows = laws_of(doc)
        if not rows:
            continue
        rules = str(doc["rules"])
        text = (RULES_DIR / f"{rules}.md").read_text(encoding="utf-8")
        said = {x for _n, _w, held in passages(text) for x in held}
        replies = (load(rules) or {}).get("replies", {})

        def words(r: Dict[str, Any]) -> str:
            s = _plain(str(replies.get(r.get("says"), "")))
            s = " ".join(re.sub(r"\{\{(\w+)\}\}", r"*\1*", s).split())
            return s if len(s) <= 220 else s[:220].rsplit(" ", 1)[0] + " ..."

        out += [f"## {doc['label']}", f"{doc['blurb']} Its laws are in {link(rel)}, its words in {link(f'rules/{rules}.md')}.",
                table(["Tool", "Law", "Asked", "Broken where", "What it says", "Held for a passage"],
                      ([f"`{t}`", f"`{r.get('says')}`", KINDS[k] + (", once" if r.get("once") else ""), f"`{r.get('where', '')}`",
                        words(r), "yes" if r.get("says") in said else ""] for t, k, r in rows))]
        if said:
            left = _unheld(text)
            out += [f"**Asked, with nothing said to hold it** ({len(left)} sentences): taste, or a limit nothing checks.",
                    table(["Line", "Sentence"], ([str(n), s] for n, s in left))]
    return out
