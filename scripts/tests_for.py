"""tests_for - the tests that cover a script, narrowest first.

    python3 scripts/tests_for.py src/world/pen_way.gd [more paths]   # each test, how many scripts it reads, how it was found
    scripts/check.sh --only "$(python3 scripts/tests_for.py --names --most 5 src/world/pen_way.gd)"   # run the five narrowest
    python3 scripts/tests_for.py --selftest                          # the control: a planted cache and tests it must sort

Use: a test READS a script when its last passing run opened it (the test cache's strace record in dist/test_cache/, so a
class it names and everything that compiles with it counts). Narrowest first: the fewer scripts under src/ a test reads,
the less else it holds and the sooner it says. A test with no record (never passed under check.sh, or failed since) is
found by its name (`<script>_unit`, `<script>_check`) or by naming the script's class; a found-by-name test is listed
first, being written for the script. A folder given stands for every script in it. A unit is named for check.sh by its folder's
runner (`--names` gives `motion_units_check` for `cameras_unit`).
Traps: the records are as fresh as the last check.sh run; a test that reaches a script only through data (a format's
definition naming a part by key) reads it all the same, since its run opened it.
Test: `--selftest` (a fixture tree; a test that reads nothing given must not be listed).
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / "dist" / "test_cache"


def _scripts_of(arg: str) -> list[Path]:
    """The scripts a path names: itself, or every script in a folder."""
    p = (ROOT / arg).resolve() if not Path(arg).is_absolute() else Path(arg)
    if p.is_dir():
        return sorted(p.rglob("*.gd"))
    if not p.exists():
        raise SystemExit(f"tests_for: no such file: {arg}")
    return [p]


def _records() -> dict[str, set[str]]:
    """Each recorded test's read files (absolute paths) from the test cache."""
    out: dict[str, set[str]] = {}
    if not CACHE.is_dir():
        return out
    for rec in CACHE.iterdir():
        if not rec.is_file():
            continue
        reads = set()
        for line in rec.read_text(errors="replace").splitlines():
            if line.startswith("f\t"):
                parts = line.split("\t")
                if len(parts) >= 3:
                    reads.add(parts[2])
        out[rec.name] = reads
    return out


def _test_paths() -> dict[str, Path]:
    """Every test on disk by name (check.sh's names: the file's stem)."""
    return {p.stem: p for p in (ROOT / "tests").rglob("*.gd")
            if p.stem.endswith(("_check", "_unit", "_probe")) and ".gdignore" not in {q.name for q in p.parent.iterdir()}}


def runner_of(name: str, tests: dict[str, Path]) -> str:
    """What check.sh runs a test as: a unit (`X_unit`) runs inside its folder's `<folder>_units_check`."""
    if name.endswith("_unit") and name in tests:
        r = tests[name].parent.name + "_units_check"
        return r if r in tests else name
    return name


def _class_of(script: Path) -> str:
    m = re.search(r"^class_name\s+(\w+)", script.read_text(errors="replace"), re.M)
    return m.group(1) if m else ""


def find(args: list[str]) -> list[tuple[str, int, str]]:
    """(test, scripts it reads or -1 unknown, how it was found), narrowest first, written-for-it tests first."""
    scripts = [s for a in args for s in _scripts_of(a)]
    targets = {str(s) for s in scripts}
    records = _records()
    tests = _test_paths()
    src = str(ROOT / "src") + "/"
    found: dict[str, tuple[int, str]] = {}
    for name, reads in records.items():
        if name in tests and reads & targets:
            found[name] = (sum(1 for r in reads if r.startswith(src)), "read it")
    for s in scripts:
        cls = _class_of(s)
        for suffix in ("_unit", "_check"):
            name = s.stem + suffix
            if name in tests:
                n = found.get(name, (-1, ""))[0]
                found[name] = (n, "named for it")
        if not cls:
            continue
        pat = re.compile(r"\b%s\b" % re.escape(cls))
        for name, path in tests.items():
            if name not in found and pat.search(path.read_text(errors="replace")):
                found[name] = (-1, f"names {cls}")
    rank = {"named for it": 0, "read it": 1}
    rows = [(n, c, how) for n, (c, how) in found.items()]
    rows.sort(key=lambda r: (rank.get(r[2], 2), r[1] if r[1] >= 0 else 10**6, r[0]))
    return rows


def selftest() -> int:
    """A fixture tree: a test that read the script, one named for it, one naming its class, and one that read another script
    only (the control, never listed)."""
    import tempfile
    global ROOT, CACHE
    with tempfile.TemporaryDirectory() as d:
        ROOT = Path(d)
        CACHE = ROOT / "dist" / "test_cache"
        src, tst = ROOT / "src" / "a", ROOT / "tests" / "a"
        files = {src / "pen": "class_name Pen\n", src / "other": "class_name Other\n", src / "x": "",
                 tst / "pen_unit": "", tst / "wide_check": "", tst / "narrow_check": "",
                 tst / "mentions_check": "var p := Pen.new()\n", tst / "control_check": ""}
        for stem, text in files.items():
            stem.parent.mkdir(parents=True, exist_ok=True)
            stem.with_suffix(".gd").write_text(text)
        CACHE.mkdir(parents=True)
        gd = lambda stem: stem.with_suffix(".gd")  # noqa: E731
        rec = {"wide_check": [gd(src / "pen"), gd(src / "other"), gd(src / "x")], "narrow_check": [gd(src / "pen")],
               "control_check": [gd(src / "other")]}
        for name, reads in rec.items():
            (CACHE / name).write_text("".join(f"f\th\t{r}\n" for r in reads))
        got = [r[0] for r in find([str(gd(src / "pen"))])]
    want = ["pen_unit", "narrow_check", "wide_check", "mentions_check"]
    ok = got == want
    print(("ok  " if ok else "FAIL") + f"  found {got}, want {want}")
    ok_control = "control_check" not in got
    print(("ok  " if ok_control else "FAIL") + "  the control (a test that read another script only) is not listed")
    print("tests_for selftest: " + ("ALL OK" if ok and ok_control else "FAILED"))
    return 0 if ok and ok_control else 1


def main() -> int:
    if "--selftest" in sys.argv:
        return selftest()
    ap = argparse.ArgumentParser(description="The tests that cover a script, narrowest first.")
    ap.add_argument("paths", nargs="+")
    ap.add_argument("--most", type=int, default=0, help="at most this many")
    ap.add_argument("--names", action="store_true", help="names only, comma-joined")
    a = ap.parse_args()
    rows = find(a.paths)
    if a.most:
        rows = rows[:a.most]
    if a.names:
        tests = _test_paths()
        names = list(dict.fromkeys(runner_of(r[0], tests) for r in rows))
        print(",".join(names))
        return 0 if rows else 1
    if not rows:
        print("tests_for: no test reads, is named for or names " + " ".join(a.paths))
        return 1
    print(f"{len(rows)} tests for {' '.join(a.paths)}, narrowest first:")
    tests = _test_paths()
    for name, n, how in rows:
        size = f"{n} scripts" if n >= 0 else "no record"
        run = runner_of(name, tests)
        print(f"  {name:44s} {size:>12s}  {how}" + (f" (run by {run})" if run != name else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
