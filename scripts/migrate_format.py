#!/usr/bin/env python3
"""What a note is shown in is its Format: the data written while it was called the Medium, moved to the new keys, once.

    python3 scripts/migrate_format.py              # say what would change
    python3 scripts/migrate_format.py --write      # change it, every file kept first under dist/format_migration/

What moves:
  - a note's frontmatter block `medium:` -> `format:`, the format it names (its field `format:`) -> `use:`; an older block's
    field `medium: NAME` (a Picture's) -> `format: NAME`. Notes: the app's (user://notes, user://readings), every note a
    workspace keeps a path to in ghost.cfg, the author's rift notes, and the repo's fixtures;
  - JSON the app keeps (an episode's plan, a take's book, a kept reading): a key `medium` -> `format`, and where its value is a
    block, that block's `format` -> `use`;
  - ghost.cfg: `[director] medium=` -> `format=`, and the older `vehicle=` nothing reads dropped (run it with the app closed: the
    app keeps ghost.cfg in memory and writes it back as it quits).
Values are never touched: a model's `medium` effort or Whisper's `medium` model stays as it is.
"""
import json
import pathlib
import re
import shutil
import sys

WRITE = "--write" in sys.argv
REPO = pathlib.Path(__file__).resolve().parent.parent
USER = pathlib.Path.home() / ".local/share/godot/app_userdata/ghost"
BACKUP = REPO / "dist/format_migration"
NOTE_ROOTS = [USER / "notes", USER / "readings", pathlib.Path.home() / "repos/rift", REPO / "tests/fixtures"]
JSON_ROOTS = [USER]


def note(text: str) -> str:
    """A note's frontmatter with its Format block's keys moved; the body untouched."""
    if not text.startswith("---"):
        return text
    end = text.find("\n---", 3)
    if end < 0:
        return text
    head, body = text[:end].split("\n"), text[end:]
    out, block = [], -1
    for line in head:
        m = re.match(r"^(\s*)medium:\s*$", line)
        if m:
            block = len(m.group(1))
            out.append(f"{m.group(1)}format:")
            continue
        if block >= 0:
            ind = len(line) - len(line.lstrip(" "))
            if line.strip() and ind <= block:
                block = -1
            else:
                f = re.match(rf"^( {{{block + 2}}})format:(.*)$", line)
                if f:
                    line = f"{f.group(1)}use:{f.group(2)}"
        s = re.match(r"^(\s+)medium:(\s+\S.*)$", line)
        if s and block < 0:
            line = f"{s.group(1)}format:{s.group(2)}"
        out.append(line)
    return "\n".join(out) + body


def moved(v):
    """JSON with every `medium` key moved to `format`, a block's `format` to `use`."""
    if isinstance(v, dict):
        out = {}
        for k, x in v.items():
            if k == "medium":
                x = moved(x)
                if isinstance(x, dict) and "format" in x:
                    x = {("use" if kk == "format" else kk): vv for kk, vv in x.items()}
                out["format"] = x
            else:
                out[k] = moved(x)
        return out
    if isinstance(v, list):
        return [moved(x) for x in v]
    return v


def keep(path: pathlib.Path) -> None:
    dest = BACKUP / str(path).lstrip("/")
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(path, dest)


def change(path: pathlib.Path, new: str, counts: dict, kind: str) -> None:
    counts[kind] = counts.get(kind, 0) + 1
    if WRITE:
        keep(path)
        tmp = path.with_name(path.name + ".part")
        tmp.write_text(new)
        tmp.replace(path)


def main() -> None:
    counts: dict = {}
    seen = set()
    roots = list(NOTE_ROOTS)
    cfg = USER / "ghost.cfg"
    if cfg.exists():
        for p in re.findall(r'"(/[^"]+\.md)"', cfg.read_text()):
            roots.append(pathlib.Path(p))
    for root in roots:
        paths = [root] if root.is_file() else (root.rglob("*.md") if root.is_dir() else [])
        for p in paths:
            if p in seen or ".godot" in p.parts or "dist" in p.parts or ".git" in p.parts:
                continue
            seen.add(p)
            try:
                s = p.read_text()
            except (UnicodeDecodeError, OSError):
                continue
            t = note(s)
            if t != s:
                change(p, t, counts, "notes")
    for root in JSON_ROOTS:
        for p in root.rglob("*.json"):
            try:
                s = p.read_text()
            except (UnicodeDecodeError, OSError):
                continue
            if '"medium"' not in s:
                continue
            try:
                v = json.loads(s)
            except ValueError:
                continue
            m = moved(v)
            if m != v:
                change(p, json.dumps(m, indent="\t", ensure_ascii=False), counts, "json")
    if cfg.exists():
        s = cfg.read_text()
        t = re.sub(r"(?m)^medium=", "format=", s)
        t = re.sub(r"(?m)^vehicle=.*\n", "", t)
        if t != s:
            change(cfg, t, counts, "ghost.cfg")
    print(("changed" if WRITE else "would change") + ":", counts or "nothing")
    if WRITE:
        print(f"every file changed is kept as it was under {BACKUP}")


main()
