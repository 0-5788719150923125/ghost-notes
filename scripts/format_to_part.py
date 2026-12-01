"""Turn a format script (a class that extends `Format`) into a part a definition names (a `FormatPart`), so the format it showed
is a definition on the plain `Format` (next/formats_as_data.md, step 6: no script extends Format).

    python scripts/format_to_part.py <script> <NewClass> report    # what it would forward and rewrite
    python scripts/format_to_part.py <script> <NewClass> apply

What it does to the script: `extends Format` becomes `extends FormatPart`, its class is renamed everywhere it is named (scripts
and tests), what it read of `Format` unqualified (the show it is handed, the world, the reading's clock, where things are) is
forwarded to its `format` (a property or a function each, written after its header), the format's contract supers
(`super.mount(st)` and the like) are dropped - the format calls each part itself - and `take_words` takes the part's signature.

What it leaves to a hand: the definition (add the part, drop the registry row's `script`), the part's row in `FormatPart.PARTS`,
a test that makes the format with `.new()` (make it with `Format.make` and ask `.part`), and a `super.` whose value is used.
Check each file it touched with `--check-only` and run the format's tests.
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FORMAT = (ROOT / "src/formats/format.gd").read_text()
PART = (ROOT / "src/formats/format_part.gd").read_text()
CONTRACT = set(re.findall(r"^func ([a-z_]+)\(", PART, re.M))


def members(text: str) -> tuple[dict, dict]:
    """The format's vars `{name: type}` and funcs `{name: (params, ret)}`, public and private."""
    vs = {m.group(1): (m.group(2) or "").strip() for m in re.finditer(r"^var ([a-zA-Z_]+)\s*(?::\s*([A-Za-z0-9_\[\]]+))?", text,
        re.M)}
    fs = {m.group(1): (m.group(2), (m.group(3) or "void").strip())
          for m in re.finditer(r"^func ([a-zA-Z_]+)\((.*?)\)(?:\s*->\s*([^:]+))?:", text, re.M)}
    return vs, fs


def used(text: str, name: str) -> bool:
    code = "\n".join(ln for ln in text.split("\n") if not ln.lstrip().startswith("#"))
    return re.search(r'(?<![\w."\'])' + re.escape(name) + r"\b", code) is not None


def forwarding(text: str) -> tuple[str, list]:
    fvars, ffuncs = members(FORMAT)
    own_vars, own_funcs = members(text)
    out, names = [], []
    for v, ty in fvars.items():
        if v.startswith("_") or v in own_vars or v in own_funcs or not used(text, v):
            continue
        typed = f": {ty}" if ty else ""
        out.append(f"var {v}{typed}:\n\tget:\n\t\treturn format.{v}\n\tset(x):\n\t\tformat.{v} = x\n")
        names.append(v)
    for f, (params, ret) in ffuncs.items():
        if f.startswith("_") or f in own_funcs or f in CONTRACT or not used(text, f):
            continue
        args = ", ".join(p.split(":")[0].split("=")[0].strip() for p in params.split(",") if p.strip())
        body = f"format.{f}({args})"
        out.append(f"func {f}({params}) -> {ret}:\n\t{'' if ret == 'void' else 'return '}{body}\n")
        names.append(f + "()")
    block = ("# What it reads of the format it is a part of ([Format]): asked of it, never held.\n" + "\n\n".join(out)) if out else ""
    return block, names


def main() -> None:
    path, new, mode = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
    text = (ROOT / path).read_text()
    old = re.search(r"^class_name (\w+)", text, re.M).group(1)
    assert re.search(r"^extends Format$", text, re.M), f"{path} does not extend Format"
    block, names = forwarding(text)
    supers = re.findall(r"^\t(?:var \w+ := )?super\.(\w+)\(", text, re.M)
    print(f"{old} -> {new}: forwards {', '.join(names) or 'nothing'}")
    print(f"  supers: {', '.join(supers) or 'none'}")
    if mode != "apply":
        return
    text = re.sub(r"^extends Format$", "extends FormatPart", text, count=1, flags=re.M)
    text = re.sub(r"^\tsuper\.(mount|advance|begin_session|release|bind_captions|on_stage_resized|take_words)\([^\n]*\)\n", "",
                  text, flags=re.M)
    # (a contract function that held only its super is gone with it)
    text = re.sub(r"^func \w+\([^\n]*\) -> void:\n(?=\n\n)", "", text, flags=re.M)
    text = re.sub(r"^func take_words\((\w+): Array\) -> void:", r"func take_words(\1: Array, _again: bool) -> void:", text,
                  flags=re.M)
    if block:
        i = text.index("\n", text.index("class_name ")) + 1
        j = text.index("\n##", i) + 1 if text[i:].lstrip("\n").startswith("##") else i
        k = text.index("\n\n", j) + 2
        text = text[:k] + block + "\n\n" + text[k:]
    (ROOT / path).write_text(text)
    files = subprocess.run(["grep", "-rlw", old, "src", "tests", "--include=*.gd"], capture_output=True, text=True,
                           cwd=ROOT).stdout.split()
    for f in files:
        t = (ROOT / f).read_text()
        (ROOT / f).write_text(re.sub(r"\b" + old + r"\b", new, t))
    print(f"  renamed in {len(files)} files")


if __name__ == "__main__":
    main()
