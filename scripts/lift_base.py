"""Lift declarations out of a GDScript class into a base class it then extends - the other way round from cut_part.py, which cuts
a part out beside its owner. A call or member read between the two needs no rewriting: the owner inherits what moved.

    python scripts/lift_base.py <spec.json> report     # what would move, and what stops it
    python scripts/lift_base.py <spec.json> apply

What stops a declaration (report lists each; apply refuses while any stands):
- a lifted function calling one of the owner's that stays (lift it too, or give the base a hook the owner overrides - name it in
  `hooks` once the base declares it);
- a lifted declaration reading one of the owner's members that stays (lift it too);
- a lifted declaration naming a class from a folder above the base's (src/ is a stack: next/structure.md) - pass it in as data.

THE TRAPS:
- A doc comment (`##` lines) goes with the declaration under it; a plain `#` block touching a declaration goes with it too.
- A banner (`# --- x ---`) stays in the owner; the base gets its own sections from `banners` in the spec.
- The owner's `extends` becomes the base's class_name; the base extends what the owner did.

spec.json:
  file        the owner script                 base_file   where the base goes (made, or added to)
  base_class  the base's class_name            header      a text file: the base's doc comment (only when it is made)
  move        [names] to lift                  hooks       [names] the base declares that the owner overrides
  repo        the repository root
"""

import json
import re
import sys
from pathlib import Path

spec = json.loads(Path(sys.argv[1]).read_text())
mode = sys.argv[2] if len(sys.argv) > 2 else "report"
repo = Path(spec["repo"])
path = repo / spec["file"]
base_path = repo / spec["base_file"]
BASE = spec["base_class"]
MOVE = list(dict.fromkeys(spec["move"]))
HOOKS = set(spec.get("hooks", []))
lines = path.read_text().split("\n")

DECL = re.compile(r"^(?:@\w+(?:\([^)]*\))?\s+)*(static func|func|static var|var|const|signal|enum|class)\s+(\w+)")
STACK_RE = re.compile(r"Bottom first: ((?:`\w+`,?\s*)+)")


def code_of(text: str) -> str:
    """The text with comments and string literals blanked, so names in them are not taken for code."""
    out = []
    for line in text.split("\n"):
        res, q, i = [], None, 0
        while i < len(line):
            c = line[i]
            if q:
                if c == "\\":
                    i += 2
                    continue
                if c == q:
                    q = None
                res.append(" ")
            elif c in "\"'":
                q = c
                res.append(" ")
            elif c == "#":
                break
            else:
                res.append(c)
            i += 1
        out.append("".join(res))
    return "\n".join(out)


# --- declarations: [start, end) with their comments ------------------------------------------------------------------------------

decls = {}      # name -> {kind, start, end}
order = []
i = 0
heads = [(k, DECL.match(l)) for k, l in enumerate(lines) if DECL.match(l)]
for idx, (k, m) in enumerate(heads):
    kind, name = m.group(1), m.group(2)
    # its body: to the next top-level line (not indented, not blank, not a comment that belongs to the next declaration)
    end = k + 1
    while end < len(lines) and (lines[end] == "" or lines[end][0] in "\t "):
        end += 1
    while end > k + 1 and lines[end - 1] == "":
        end -= 1
    # its comment: the `##` and `#` lines touching it from above (a banner stays)
    start = k
    while start > 0 and lines[start - 1].startswith("#") and not lines[start - 1].startswith("# ---"):
        start -= 1
    decls[name] = {"kind": kind, "start": start, "end": end}
    order.append(name)

missing = [n for n in MOVE if n not in decls]
owner_names = set(decls)
moving = set(MOVE)
staying = owner_names - moving


def body(name: str) -> str:
    d = decls[name]
    return "\n".join(lines[d["start"]:d["end"]])


# --- what stops it ---------------------------------------------------------------------------------------------------------------

stack = STACK_RE.search((repo / "CLAUDE.md").read_text()).group(1)
folders = re.findall(r"`(\w+)`", stack)
base_folder = base_path.parent.name
allowed = set(folders[: folders.index(base_folder) + 1])
folder_of = {}
for p in (repo / "src").rglob("*.gd"):
    m = re.search(r"^class_name (\w+)", p.read_text(errors="ignore"), re.M)
    if m:
        folder_of[m.group(1)] = p.parent.name

problems = []
for n in MOVE:
    if n not in decls:
        continue
    code = code_of(body(n))
    for c in sorted(set(re.findall(r"(?<![\w.])(\w+)\(", code)) & staying - HOOKS):
        if decls[c]["kind"] in ("func", "static func"):
            problems.append(f"{n} calls {c}, which stays")
    for c in sorted(set(re.findall(r"(?<![\w.$])(\w+)\b(?!\s*\()", code)) & staying):
        if decls[c]["kind"] in ("var", "static var", "const", "signal", "enum", "class"):
            problems.append(f"{n} reads {c}, which stays")
    for c in sorted(set(re.findall(r"\b([A-Z]\w+)\b", code))):
        if c in folder_of and folder_of[c] not in allowed and c != BASE:
            problems.append(f"{n} names {c} ({folder_of[c]}/, above {base_folder}/)")

print(f"{len(MOVE)} to lift into {BASE} ({spec['base_file']}), {sum(decls[n]['end'] - decls[n]['start'] for n in MOVE if n in decls)} lines")
for n in missing:
    print(f"  NOT FOUND  {n}")
for p in problems:
    print(f"  STOPS      {p}")
if mode != "apply":
    sys.exit(1 if problems or missing else 0)
if problems or missing:
    sys.exit("refused: lift what it names too, or hook it")

# --- apply -----------------------------------------------------------------------------------------------------------------------

lifted = [n for n in order if n in moving]
consts = [n for n in lifted if decls[n]["kind"] in ("const", "enum", "signal")]
vars_ = [n for n in lifted if decls[n]["kind"] in ("var", "static var")]
funcs = [n for n in lifted if decls[n]["kind"] in ("func", "static func")]


def block(names, gap):
    return gap.join(body(n) for n in names)


ext = re.search(r"^extends (\S+)", "\n".join(lines), re.M).group(1)
if base_path.exists():
    base = base_path.read_text().rstrip("\n")
    base += "\n\n\n" + "\n".join(filter(None, [block(consts, "\n"), block(vars_, "\n")]))
    base += ("\n\n\n" + block(funcs, "\n\n\n")) if funcs else ""
else:
    header = (repo / spec["header"]).read_text().rstrip("\n")
    parts = [f"extends {ext}\nclass_name {BASE}\n\n{header}"]
    if consts:
        parts.append(block(consts, "\n"))
    if vars_:
        parts.append(block(vars_, "\n"))
    if funcs:
        parts.append(block(funcs, "\n\n\n"))
    base = "\n\n".join(parts[:1]) + "\n\n" + "\n\n".join(parts[1:]) if len(parts) > 1 else parts[0]
base_path.write_text(base.rstrip("\n") + "\n")

drop = set()
for n in lifted:
    d = decls[n]
    drop.update(range(d["start"], d["end"]))
kept = [l for k, l in enumerate(lines) if k not in drop]
text = "\n".join(kept)
text = re.sub(r"^extends \S+", f"extends {BASE}", text, count=1, flags=re.M)
text = re.sub(r"\n{4,}", "\n\n\n", text)
path.write_text(text.rstrip("\n") + "\n")
print(f"lifted {len(lifted)}: {len(consts)} constants, {len(vars_)} members, {len(funcs)} functions")
