#!/usr/bin/env python3
"""steady_changed.py NEW OLD - what is to be checked of copy NEW, where copy OLD passed (scripts/steady.sh).

A copy that passed is not checked over: only what differs, and what reads it. One word a line:
  all              nothing can be told apart (no OLD, or the project's own settings changed)
  script PATH      a script that changed, or that names one (its class, or its path)
  shader PATH      a shader that changed, or that includes what did
  cities           something a city's file is read by changed
Nothing printed: nothing the app runs is other than it was.

A script two steps away, which names only what names the changed one, is not asked: where it breaks, the fresh app says so as it
comes up and is let go, and the test behind the work (scripts/green.py) loads every one.
"""
import filecmp
import os
import re
import sys

CODE = ("src", "scenes", "shaders", "data", "rules", "hosts")


def files(root: str) -> dict[str, tuple[int, int]]:
    out = {}
    for top in CODE:
        for at, _, names in os.walk(os.path.join(root, top)):
            for n in names:
                if not n.endswith(".uid"):
                    p = os.path.join(at, n)
                    s = os.stat(p)
                    out[os.path.relpath(p, root)] = (s.st_size, s.st_mtime_ns)
    return out


def text(*at: str) -> str:
    try:
        with open(os.path.join(*at), encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return ""


def named(source: str) -> set[str]:
    """The classes a script declares that others may name."""
    return set(re.findall(r"^class_name\s+(\w+)", source, re.M))


def readers(new: str, paths: list[str], words: set[str]) -> set[str]:
    """Those of `paths` that say one of `words`, whole."""
    if not words:
        return set()
    say = re.compile(r"(?<![\w/.])(?:%s)(?![\w])" % "|".join(sorted(map(re.escape, words), key=len, reverse=True)))
    return {p for p in paths if say.search(text(new, p))}


def to_check(new: str, old: str) -> list[str]:
    if not old or not os.path.isfile(os.path.join(old, ".whole")) or text(new, "project.godot") != text(old, "project.godot"):
        return ["all"]
    now, was = files(new), files(old)
    changed = {p for p in now.keys() | was.keys() if now.get(p) != was.get(p)
               and not (p in now and p in was and filecmp.cmp(os.path.join(new, p), os.path.join(old, p), shallow=False))}
    scripts = [p for p in now if p.endswith(".gd")]
    shaders = [p for p in now if p.endswith((".gdshader", ".gdshaderinc"))]
    out: set[str] = set()
    touched = {p for p in changed if p.endswith((".gd", ".tscn"))}
    words = {"res://" + p for p in changed}
    for p in touched:
        words |= named(text(new, p)) | named(text(old, p))
    checked = {p for p in touched if p in now and p.endswith(".gd")} | readers(new, scripts, words)
    out |= {"script res://" + p for p in checked}
    reach = {p for p in changed if p.endswith((".gdshader", ".gdshaderinc"))}
    while True:
        more = readers(new, shaders, {"res://" + p for p in reach} | {os.path.basename(p) for p in reach}) - reach
        if not more:
            break
        reach |= more
    out |= {"shader res://" + p for p in reach if p in now and p.endswith(".gdshader")}
    if any(p.startswith(("data/", "src/world/", "src/core/", "src/geometry/", "src/motion/")) for p in changed):
        out.add("cities")
    return sorted(out) if out or not changed else ["nothing but words"]


if __name__ == "__main__":
    print("\n".join(to_check(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else "")))
