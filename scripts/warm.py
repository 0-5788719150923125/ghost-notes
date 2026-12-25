#!/usr/bin/env python3
"""warm - units run in a Godot kept open, so an edit is checked in about a unit's own time.

    python3 scripts/warm.py tiered_props_unit winds_unit    # these units
    python3 scripts/warm.py --for src/world/winds.gd        # the units for these scripts (no path: what git status lists)
    python3 scripts/warm.py --cold NAME                     # in a process begun anew
    python3 scripts/warm.py --stop                          # end it (it ends by itself once nobody has asked for a while)
    python3 scripts/warm.py --selftest                      # the control: planted breaks it must see

It exits 0 when every unit passed. The first run in a while starts the process (tests/warm.gd) and compiles what the units name;
each one after compiles only what was edited. An edit inside a function is taken in place; any other (a constant changed, a
signature, a variable, a new class) and any edit of data, rules or a shader begins the process again by itself, and says why.

A WARM PASS IS FOR WORKING BY, NEVER THE VERDICT: it leaves no receipt in the test cache, and scripts/green.py, check.sh and CI
run every test in a process of its own. One process a tree, on this machine alone; two who ask take turns. It is a test
([Settings.is_probe_launch]), so it writes nothing of the author's.
"""

from __future__ import annotations

import argparse
import fcntl
import hashlib
import json
import os
import re
import signal
import socket
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
## What a process reads once and keeps: an edit under these begins it again.
READ_ONCE = ("data", "rules", "shaders", "project.godot", ".godot/global_script_class_cache.cfg", "tests/warm.gd",
    "tests/run_units.gd",
             "tests/unit_case.gd", "tests/unit_ok_case.gd")
## The longest a run may say nothing before the process is ended as hung, and the longest one may take to begin (seconds).
SILENT = 180
BEGIN = 60


def kept(root: Path) -> Path:
    """Where a tree's process is written down, by the tree's path."""
    base = Path(os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir()) / "ghost-warm"
    base.mkdir(mode=0o700, exist_ok=True)
    return base / hashlib.sha256(str(root).encode()).hexdigest()[:16]


def stamps(root: Path, under: tuple[str, ...], ends: tuple[str, ...] = ()) -> dict[str, int]:
    """When each file under these was last written (ns)."""
    out: dict[str, int] = {}
    for u in under:
        top = root / u
        if top.is_file():
            out[u] = top.stat().st_mtime_ns
        for d, _, files in os.walk(top):
            for f in files:
                if f.startswith("_probe_") or ends and not f.endswith(ends):
                    continue
                p = os.path.join(d, f)
                try:
                    out[os.path.relpath(p, root)] = os.stat(p).st_mtime_ns
                except FileNotFoundError:
                    pass
    return out


def differs(a: dict[str, int], b: dict[str, int]) -> list[str]:
    return sorted(k for k in a.keys() | b.keys() if a.get(k) != b.get(k))


class Warm:
    """A tree's process: begun, asked and ended."""

    def __init__(self, root: Path) -> None:
        self.root = root
        self.file = kept(root)
        self.lock = open(str(self.file) + ".lock", "w")
        fcntl.flock(self.lock, fcntl.LOCK_EX)
        try:
            self.state = json.loads(self.file.read_text())
        except (OSError, ValueError):
            self.state = {}

    def alive(self) -> bool:
        pid = self.state.get("pid")
        try:
            return bool(pid) and b"tests/warm.gd" in Path(f"/proc/{pid}/cmdline").read_bytes()
        except OSError:
            return False

    def stop(self) -> None:
        if self.alive():
            pid = self.state["pid"]
            os.kill(pid, signal.SIGKILL)
            for _ in range(100):
                if not self.alive():
                    break
                time.sleep(0.05)
        self.state = {}
        self.file.unlink(missing_ok=True)

    def begin(self) -> None:
        self.stop()
        once, scripts = stamps(self.root, READ_ONCE), stamps(self.root, ("src", "tests"), (".gd",))
        log = str(self.file) + ".log"
        env = dict(os.environ, PATH=f"{self.root}/scripts/no_dialogs:" + os.environ["PATH"])
        with open(str(self.file) + ".out", "w") as out:
            p = subprocess.Popen(["nice", "-n", "19", os.environ.get("GODOT", "godot"), "--headless", "--path", str(self.root),
                                  "--audio-driver", "Dummy", "--log-file", log, "--script", "res://tests/warm.gd"],
                                 stdout=out, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, env=env, start_new_session=True)
        until = time.time() + BEGIN
        while time.time() < until and p.poll() is None:
            m = re.search(r"warm: listening on (\d+)", Path(str(self.file) + ".out").read_text(errors="replace"))
            if m:
                self.state = {"pid": p.pid, "port": int(m.group(1)), "once": once, "scripts": scripts}
                self.file.write_text(json.dumps(self.state))
                return
            time.sleep(0.05)
        if p.poll() is None:
            p.kill()
        raise SystemExit("warm: Godot did not begin; " + str(self.file) + ".out says why")

    def ask(self, units: list[str], quiet: bool = False) -> dict:
        """The answer for these units, the process begun again where it must be."""
        for turn in range(2):
            why = ""
            if not self.alive():
                self.begin()
            else:
                once = differs(self.state["once"], stamps(self.root, READ_ONCE))
                if once:
                    why = f"{once[0]} changed"
                    self.begin()
            if why and not quiet:
                print(f"warm: begun again ({why})")
            now = stamps(self.root, ("src", "tests"), (".gd",))
            changed = ["res://" + k for k in differs(self.state["scripts"], now)]
            got = self._say({"units": units, "changed": changed, "scripts": ["res://" + k for k in now],
                             "allowed": {u: allowed(self.root / u.removeprefix("res://")) for u in units}}, quiet)
            if got.get("restart") and turn == 0:
                if not quiet:
                    print(f"warm: begun again ({got['restart']})")
                self.stop()
                continue
            self.state["scripts"] = now
            if self.alive():
                self.file.write_text(json.dumps(self.state))
            return got
        return got

    def _say(self, asked: dict, quiet: bool) -> dict:
        try:
            with socket.create_connection(("127.0.0.1", self.state["port"]), timeout=SILENT) as s:
                s.sendall((json.dumps(asked) + "\n").encode())
                for line in s.makefile(encoding="utf-8", errors="replace"):
                    d = json.loads(line)
                    if d.get("done"):
                        return d
                    if not quiet and d.get("line"):
                        print("  " + d["line"])
        except (OSError, ValueError) as e:
            hung = isinstance(e, TimeoutError)
            self.stop()
            return {"units": [], "died": f"said nothing for {SILENT} s" if hung else str(e)}
        self.stop()
        return {"units": [], "died": "the process ended as it ran (a crash)"}


def allowed(path: Path) -> int:
    """The script errors a unit makes on purpose (`## script errors: N`)."""
    m = re.search(r"^## script errors: (\d+)", path.read_text(errors="replace"), re.M)
    return int(m.group(1)) if m else 0


def judge(root: Path, units: list[str], got: dict, quiet: bool = False) -> bool:
    """Whether every unit asked for passed, each said."""
    said = {u["unit"]: u for u in got.get("units", [])}
    ok = True
    for b in got.get("broken", []):
        ok = False
        print(f"FAIL {b.removeprefix('res://')} does not compile")
    if got.get("died"):
        print("FAIL warm: " + got["died"])
    for path in units:
        name = Path(path).stem
        u = said.get(name)
        if u is None:
            ok = False
            if not quiet:
                print(f"FAIL {name}: not run")
            continue
        errors = u["errors"] - allowed(root / path.removeprefix("res://"))
        good = u["code"] == 0 and errors <= 0
        ok = ok and good
        if not quiet:
            why = "" if good else " (hung)" if u["code"] < 0 else f" ({errors} script errors)" if u["code"] == 0 else ""
            print(f"{'ok  ' if good else 'FAIL'} {name} {u['ms'] / 1000:.1f}s{why}")
    return ok


def paths_of(root: Path, names: list[str]) -> list[str]:
    every = {p.stem: p for p in (root / "tests").rglob("*_unit.gd")}
    out = []
    for n in names:
        p = every.get(Path(n).stem)
        if p is None:
            raise SystemExit(f"warm: there is no unit {n}")
        out.append("res://" + str(p.relative_to(root)))
    return list(dict.fromkeys(out))


def units_for(paths: list[str], most: int) -> list[str]:
    """The units written for these scripts, then those naming their classes."""
    sys.path.insert(0, str(ROOT / "scripts"))
    import tests_for
    out: list[str] = []
    for p in paths:
        if p.endswith("_unit.gd"):
            out.append(Path(p).stem)
        elif p.startswith("src/") and p.endswith(".gd") and (ROOT / p).exists():
            out += [name for name, _, _ in tests_for.find([p]) if name.endswith("_unit")][:most]
    return list(dict.fromkeys(out))


def selftest() -> int:
    """A small project of its own: a pass, a break of each kind seen, and the pass come back."""
    fails = 0

    def held(what: str, good: bool) -> None:
        nonlocal fails
        fails += not good
        print(("ok   " if good else "FAIL ") + what, flush=True)

    with tempfile.TemporaryDirectory() as d:
        root = Path(d)
        (root / "tests" / "a").mkdir(parents=True)
        (root / "src").mkdir()
        (root / "scripts").mkdir()
        (root / "data").mkdir()
        for f in ("warm.gd", "run_units.gd", "unit_case.gd"):
            (root / "tests" / f).write_text((ROOT / "tests" / f).read_text())
        (root / "project.godot").write_text('config_version=5\n[application]\nconfig/name="warm"\n'
                                            + (ROOT / "project.godot").read_text().partition("[debug]")[1]
                                            + (ROOT / "project.godot").read_text().partition("[debug]")[2].partition("\n[")[0] + "\n")
        thing, row = root / "src" / "thing.gd", root / "data" / "row.json"
        good = "extends RefCounted\n\nconst N := 2\n\n\nstatic func twice(x: int) -> int:\n\treturn x * N\n"
        thing.write_text(good)
        row.write_text("4")
        (root / "tests" / "a" / "thing_unit.gd").write_text(
            'extends "res://tests/unit_case.gd"\n\nconst Thing := preload("res://src/' + thing.name + '")\nstatic var row := ""\n\n\n'
            'func _init() -> void:\n\tif row.is_empty():\n\t\trow = FileAccess.get_file_as_string("res://data/row.json")\n'
            '\tquit(0 if Thing.twice(Thing.N) == int(row) else 1)\n')
        w = Warm(root)
        units = paths_of(root, ["thing_unit"])

        def run() -> tuple[bool, int]:
            got = w.ask(units, True)
            return judge(root, units, got, True), w.state.get("pid", 0)

        def put(f: Path, text: str) -> None:
            f.write_text(text)
            os.utime(f, ns=(time.time_ns(), time.time_ns()))
        try:
            a = run()
            held("a unit passes in a process begun for it", a[0])
            held("...and again in the same one", run() == a)
            put(thing, good.replace("x * N", "x + N + 1"))
            b = run()
            held("a function broken is seen, in the same process", not b[0] and b[1] == a[1])
            put(thing, good.replace("x * N", "(null as Object).get_class().length() + x * N"))
            b = run()
            held("an error as it runs fails it", not b[0])
            put(thing, good.replace("return x * N", "return nothing_of_that_name"))
            b = run()
            held("a script that does not compile fails it", not b[0])
            held("...and still does, asked again with nothing edited", not run()[0])
            put(thing, good)
            c = run()
            held("put back, it passes", c[0])
            put(thing, good + "\n\nstatic func thrice(x: int) -> int:\n\treturn x * 3\n")
            e = run()
            held("a new function is taken in place", e == c)
            put(thing, good.replace("N := 2", "N := 3"))
            f = run()
            held("a constant changed is seen (9 is not 4), by a new process", not f[0] and f[1] != e[1])
            put(row, "9")
            g = run()
            held("data edited is read, by a new process", g[0] and g[1] != f[1])
        finally:
            w.stop()
    print("warm selftest: " + ("ALL OK" if fails == 0 else f"{fails} FAILED"))
    return 1 if fails else 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Units run in a Godot kept open.")
    ap.add_argument("units", nargs="*")
    ap.add_argument("--for", dest="scripts", nargs="*", metavar="PATH")
    ap.add_argument("--most", type=int, default=6, help="with --for, at most this many units a script")
    ap.add_argument("--cold", action="store_true")
    ap.add_argument("--stop", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    a = ap.parse_args()
    if a.selftest:
        return selftest()
    names = list(a.units)
    if a.scripts is not None:
        paths = a.scripts
        if not paths:
            said = subprocess.run(["git", "status", "--short", "--untracked-files=all"], cwd=ROOT, capture_output=True,
                text=True).stdout
            paths = [ln[3:].split(" -> ")[-1] for ln in said.splitlines() if ln[:2].strip() != "D"]
        names += units_for([os.path.relpath((Path.cwd() / p).resolve(), ROOT) if a.scripts else p for p in paths], a.most)
        if not names:
            print("warm: no unit covers these; scripts/tests_for.py says which tests do")
            return 1
    if not names and not a.stop:
        ap.print_usage()
        return 2
    units = paths_of(ROOT, names)
    w = Warm(ROOT)
    if a.stop or a.cold:
        w.stop()
    if not units:
        return 0
    t0 = time.time()
    ok = judge(ROOT, units, w.ask(units))
    print(f"warm: {len(units)} units, {'ALL OK' if ok else 'FAILED'}, {time.time() - t0:.1f}s")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
