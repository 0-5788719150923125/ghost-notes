"""tests_for - the tests that cover a script, narrowest first.

    python3 scripts/tests_for.py src/world/pen_way.gd [more paths]   # each test, how many scripts it reads, how it was found
    scripts/check.sh --only "$(python3 scripts/tests_for.py --names src/world/pen_way.gd)"   # run the narrowest, minutes at most
    python3 scripts/tests_for.py --selftest                          # the control: a planted cache and tests it must sort

Use: a test READS a script when its last passing run opened it (the test cache's strace record in dist/test_cache/, so a class it
names and everything that compiles with it counts). Narrowest first: the fewer scripts under src/ a test reads, the less else it
holds and the sooner it says. A test with no record (never passed under check.sh, or failed since) is found by its name
(`<script>_unit`, `<script>_check`) or by naming the script's class; a found-by-name test is listed first, being written for the
script. A folder given stands for every script in it. UNITS ARE scripts/warm.py's (`--for PATH`), one by one in a Godot kept open:
`--names` leaves out the runners that hold a folder's or a group's units all together (`--runners` keeps them), and the tests
check.sh runs only with --gpu. It gives at most `--most` tests, and stops before their last times add up past `--within` seconds,
a test written for the script always among them. Traps: the records are as fresh as the last check.sh run; a test that reaches a
script only through data (a format's definition naming a part by key) reads it all the same, since its run opened it. Test:
`--selftest` (a fixture tree; a test that reads nothing given must not be listed).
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


def times() -> dict[str, int]:
    """How long each test took when it last passed (seconds), by check.sh's own runs and green.py's."""
    out: dict[str, int] = {}
    for f in ("check_green", "check"):
        p = ROOT / "dist" / f / ".times"
        for line in p.read_text().splitlines() if p.exists() else []:
            name, _, secs = line.partition(" ")
            if secs.isdigit():
                out[name] = int(secs)
    return out


def on_the_card() -> set[str]:
    """The tests that need a real renderer, by check.sh's own list: it runs them only with --gpu."""
    m = re.search(r"^GPU=\((.*?)\)", (ROOT / "scripts" / "check.sh").read_text(), re.M | re.S)
    return set(m.group(1).split()) if m else set()


def within(rows: list[tuple[str, int, str]], most: int, seconds: int, took: dict[str, int]) -> list[tuple[str, int, str]]:
    """The narrowest of the tests found that fit: at most so many, their times added up; one written for the script is always in,
    and one never timed is taken for a minute."""
    out, spent = [], 0
    for r in rows:
        if len(out) >= most:
            break
        t = took.get(r[0], 60)
        if r[2] == "named for it" or spent + t <= seconds:
            out.append(r)
            spent += t
    return out


def runner_of(name: str, tests: dict[str, Path]) -> str:
    """What check.sh runs a test as: a unit (`X_unit`) runs inside its group's `<group>_units_check`, or its folder's."""
    if name.endswith("_unit") and name in tests:
        m = re.search(r"^## Group: (\w+)", tests[name].read_text(errors="replace"), re.M)
        r = (m.group(1) if m else tests[name].parent.name) + "_units_check"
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
    rows = [("own_check", 9, "named for it"), ("quick_check", 3, "read it"), ("slow_check", 4, "read it"), ("next_check", 5,
        "read it")]
    fit = [r[0] for r in within(rows, 5, 200, {"own_check": 100, "quick_check": 50, "slow_check": 900, "next_check": 50})]
    ok_fit = fit == ["own_check", "quick_check", "next_check"]
    print(("ok  " if ok_fit else "FAIL") + f"  what fits in the time leaves the slow one out: {fit}")
    good = ok and ok_control and ok_fit
    print("tests_for selftest: " + ("ALL OK" if good else "FAILED"))
    return 0 if good else 1


def main() -> int:
    if "--selftest" in sys.argv:
        return selftest()
    ap = argparse.ArgumentParser(description="The tests that cover a script, narrowest first.")
    ap.add_argument("paths", nargs="+")
    ap.add_argument("--most", type=int, default=0, help="at most this many (5 with --names)")
    ap.add_argument("--within", type=int, default=180, help="with --names, seconds they may take in all")
    ap.add_argument("--names", action="store_true", help="names only, comma-joined, for check.sh")
    ap.add_argument("--runners", action="store_true", help="with --names, the units' runners too")
    a = ap.parse_args()
    rows = find(a.paths)
    if a.names:
        tests = _test_paths()
        if not a.runners:
            rows = [r for r in rows if not r[0].endswith(("_unit", "_units_check", "_probe")) and r[0] not in on_the_card()]
        rows = within(rows, a.most or 5, a.within, times())
        names = list(dict.fromkeys(runner_of(r[0], tests) for r in rows))
        print(",".join(names))
        return 0 if rows else 1
    if a.most:
        rows = rows[:a.most]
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
