"""profile - where a run's GDScript time goes, function by function: Godot's script profiler, headless.

    python3 scripts/profile.py -- tests/run_boot_probe.sh tests/show/perf_probe.gd 600 -- --format comic --frames 90
    python3 scripts/profile.py -- godot --headless --path . --script tests/world/work_track_check.gd
    python3 scripts/profile.py --most 60 --by total -- <command>   # the 60 costliest by time inside (callees counted)
    python3 scripts/profile.py --from 30 -- <command>               # switched on 30 s in, past loading
    python3 scripts/profile.py --long 16.7 -- <command>             # and each frame whose own step took a 60 Hz frame or more
    python3 scripts/profile.py --selftest                           # the control: a planted hot loop must lead

Use: the command is any run of godot - a boot probe, a `--script` test, the app - given after `--`. Its godot (the word
`godot`, or what `$GODOT` names, as the runners read it) is started with `--remote-debug` pointed here, and the profiler the
editor's Debugger tab shows is switched on from the first frame. Each function's calls, self time (its own lines) and total time
(with what it calls) are summed over the run and printed costliest first, with the share of all script time; `--from S` switches
the profiler on S seconds into the run (after loading and building).
Traps: A FUNCTION'S SELF TIME HOLDS EVERY FUNCTION IT REACHES THROUGH `call()` (an engine method, not profiled): read a caller
through `call(&"...")` by total time less its callees'. `--native` profiles engine methods as rows of their own, and so splits
those out, but costs each engine call many times its own time (a small function full of them looks costly) and crashes
Godot 4.7 on `free()` (it reads the freed object's class): use it to see which engine methods a function calls, after what frees
(`--from`). EVERY THREAD'S GDSCRIPT IS COUNTED, a worker's beside the app's thread (script time can pass the wall clock's):
read a function that runs on a worker - a plan, a bake - as that, not as the frame's cost; `--long` frames by the app's own
step (its process time), though the functions it lists in them are every thread's. The first frame profiled is left
out (a call running as it was switched on is timed from the engine's start). A SCRIPT ERROR makes the debugger break: it is
answered at once, and counted.
Test: `--selftest` (a toy project with one hot function and one idle one: the hot one must lead, the idle one must not).
"""

from __future__ import annotations

import argparse
import os
import shutil
import socket
import stat
import struct
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
F64 = 1 << 16
## The most functions one frame reports (the editor's default is 64: a frame's cheaper calls would be left out).
MAX_FUNCS = 4096
## The most long frames `--long` lists.
MOST_LONG = 30


def _enc(v) -> bytes:
    """A Godot 4 Variant, encoded (only what a debugger message sends: null, bool, int, string, array)."""
    if v is None:
        return struct.pack("<I", 0)
    if isinstance(v, bool):
        return struct.pack("<II", 1, int(v))
    if isinstance(v, int):
        return struct.pack("<Ii", 2, v)
    if isinstance(v, str):
        b = v.encode()
        return struct.pack("<II", 4, len(b)) + b + b"\0" * ((4 - len(b) % 4) % 4)
    if isinstance(v, (list, tuple)):
        return struct.pack("<II", 28, len(v)) + b"".join(_enc(x) for x in v)
    raise TypeError(type(v))


class _Dec:
    """A Godot 4 Variant, decoded: every type a debugger message carries (the engine's `encode_variant`)."""

    SIZES = {5: 2, 6: -2, 7: 4, 8: -4, 9: 3, 10: -3, 11: 6, 12: 4, 13: -4, 14: 4, 15: 4, 16: 6, 17: 9, 18: 12, 19: 16}

    def __init__(self, b: bytes):
        self.b, self.i = b, 0

    def _take(self, fmt: str):
        v = struct.unpack_from("<" + fmt, self.b, self.i)
        self.i += struct.calcsize("<" + fmt)
        return v

    def _u32(self) -> int:
        return self._take("I")[0]

    def _s(self) -> str:
        n = self._u32()
        v = self.b[self.i:self.i + n].decode("utf-8", "replace")
        self.i += n + (4 - n % 4) % 4
        return v

    def _typed(self, bits: int) -> None:
        if bits & 3 == 1:
            self._u32()
        elif bits & 3:
            self._s()

    def v(self):
        h = self._u32()
        t, wide = h & 0xFF, h & F64
        fl = "d" if wide else "f"
        if t == 0:
            return None
        if t == 1:
            return bool(self._u32())
        if t == 2:
            return self._take("q" if wide else "i")[0]
        if t == 3:
            return self._take(fl)[0]
        if t in (4, 21):
            return self._s()
        if t == 20:
            return self._take("4f")
        if t in self.SIZES:
            n = self.SIZES[t]
            return self._take(f"{abs(n)}{'i' if n < 0 else fl}")
        if t == 22:
            names, subs, _flags = self._u32() & 0x7FFFFFFF, self._u32(), self._u32()
            return "/".join(self._s() for _ in range(names + subs))
        if t == 23:
            return ("RID", self._take("Q")[0])
        if t == 24:
            if h & F64:
                return ("Object", self._take("Q")[0])
            cls = self._s()
            return ("Object", cls, {self._s(): self.v() for _ in range(self._u32())} if cls else None)
        if t in (25, 26):
            return (t,)
        if t == 27:
            self._typed(h >> 16)
            self._typed(h >> 18)
            return {self.v(): self.v() for _ in range(self._u32() & 0x7FFFFFFF)}
        if t == 28:
            self._typed(h >> 16)
            return [self.v() for _ in range(self._u32() & 0x7FFFFFFF)]
        if t == 29:
            n = self._u32()
            v = self.b[self.i:self.i + n]
            self.i += n + (4 - n % 4) % 4
            return v
        if t in (30, 31, 32, 33):
            n = self._u32()
            return list(self._take(f"{n}{ {30: 'i', 31: 'q', 32: 'f', 33: 'd'}[t] }"))
        if t == 34:
            return [self._s() for _ in range(self._u32())]
        if t in (35, 36, 37, 38):
            n = self._u32()
            w = {35: 2, 36: 3, 37: 4, 38: 4}[t]
            return list(self._take(f"{n * w}{'f' if t == 37 else fl}"))
        raise ValueError(f"variant type {t}")


class Profile:
    """The sums over a run: per function signature, [calls, self seconds, total seconds]."""

    def __init__(self):
        self.names: dict[int, str] = {}
        self.sums: dict[int, list] = {}
        self.frames = 0
        self.script_s = 0.0
        self.breaks = 0
        self._first = True
        self.long_ms = 0.0
        self.longs: list[tuple[int, float, list]] = []  # each long frame: its number, its process step (s), [(self s, signature)]

    def frame(self, d: list) -> None:
        """One `servers:profile_frame`: frame, frame_time, process, physics, physics_frame, script_time, then each server's
        named times, then the script functions as runs of five (signature, calls, self, total, internal)."""
        # (the first frame is left out: a call running as the profiler was switched on is timed from the engine's start)
        if self._first:
            self._first = False
            return
        self.frames += 1
        self.script_s += float(d[5])
        i = 7
        for _ in range(int(d[6])):
            i += 2 + int(d[i + 1])
        n = int(d[i])
        i += 1
        if self.long_ms and float(d[2]) * 1000.0 >= self.long_ms:
            top = sorted(((float(d[j + 2]), int(d[j])) for j in range(i, i + n, 5)), reverse=True)[:6]
            self.longs.append((self.frames, float(d[2]), top))
        for j in range(i, i + n, 5):
            s = self.sums.setdefault(int(d[j]), [0, 0.0, 0.0])
            s[0] += int(d[j + 1])
            s[1] += float(d[j + 2])
            s[2] += float(d[j + 3])

    def rows(self, by: str = "self") -> list[tuple[str, int, float, float]]:
        k = 1 if by == "self" else 2
        out = [(self.names.get(sig, f"#{sig}"), c, st, tt) for sig, (c, st, tt) in self.sums.items()]
        out.sort(key=lambda r: -r[1 + k])
        return out

    def report(self, most: int, by: str) -> str:
        rows = self.rows(by)
        all_self = sum(r[2] for r in rows) or 1e-9
        lines = [f"{self.frames} frames profiled, {self.script_s:.2f} s of script, {len(rows)} functions"
                 + (f", {self.breaks} script error break(s) answered" if self.breaks else ""),
                 f"{'self s':>8} {'self %':>6} {'total s':>8} {'calls':>9} {'us/call':>8}  function (file:line)"]
        for name, c, st, tt in rows[:most]:
            where, _, fn = name.rpartition("::")
            path, _, line = where.rpartition("::")
            at = f" ({path.removeprefix('res://')}:{line})" if path else ""
            lines.append(f"{st:8.3f} {100 * st / all_self:5.1f}% {tt:8.3f} {c:9d} {1e6 * st / max(c, 1):8.1f}  {fn}{at}")
        if self.long_ms:
            lines.append(f"{len(self.longs)} frame(s) whose process step took {self.long_ms:g} ms or more"
                         + (f" (the first {MOST_LONG})" if len(self.longs) > MOST_LONG else "") + ":")
            for k, s, top in self.longs[:MOST_LONG]:
                fns = ", ".join(f"{self.names.get(sig, sig).rpartition('::')[2]} {1e3 * st:.1f}" for st, sig in top)
                lines.append(f"  frame {k}: {1e3 * s:.1f} ms - {fns}")
        return "\n".join(lines)


def _serve(srv: socket.socket, prof: Profile, done: threading.Event, start_s: float, native: bool) -> None:
    srv.settimeout(1.0)
    conn = None
    while not done.is_set() and conn is None:
        try:
            conn, _ = srv.accept()
        except socket.timeout:
            continue
    if conn is None:
        return

    def send(msg: str, data: list) -> None:
        b = _enc([msg, 1, data])
        conn.sendall(struct.pack("<I", len(b)) + b)

    start = time.monotonic() + start_s
    on = False
    buf = b""
    conn.settimeout(0.2)
    while True:
        if not on and time.monotonic() >= start:
            send("profiler:servers", [True, [MAX_FUNCS, native]])
            on = True
        try:
            r = conn.recv(1 << 20)
        except socket.timeout:
            if done.is_set():
                break
            continue
        except OSError:
            break
        if not r:
            break
        buf += r
        while len(buf) >= 4:
            n = struct.unpack_from("<I", buf)[0]
            if len(buf) < 4 + n:
                break
            try:
                m = _Dec(buf[4:4 + n]).v()
            except (ValueError, struct.error):
                m = None
            buf = buf[4 + n:]
            if not isinstance(m, list) or len(m) < 3:
                continue
            if m[0] == "servers:function_signature":
                for j in range(0, len(m[2]) - 1, 2):
                    prof.names[int(m[2][j + 1])] = str(m[2][j])
            elif m[0] == "servers:profile_frame":
                prof.frame(m[2])
            elif m[0] == "debug_enter":
                prof.breaks += 1
                send("continue", [])


def run(command: list[str], start_s: float = 0.0, native: bool = False, cwd: Path = ROOT, long_ms: float = 0.0) \
        -> tuple[int, Profile]:
    """Run `command` with its godot under the profiler, switched on `start_s` seconds after it connects; its exit code and
    the sums."""
    srv = socket.socket()
    srv.bind(("127.0.0.1", 0))
    srv.listen(1)
    port = srv.getsockname()[1]
    real = os.environ.get("GODOT") or shutil.which("godot") or "godot"
    prof = Profile()
    prof.long_ms = long_ms
    done = threading.Event()
    with tempfile.TemporaryDirectory() as d:
        wrap = Path(d) / "godot"
        wrap.write_text(f'#!/bin/sh\nexec "{real}" --remote-debug tcp://127.0.0.1:{port} "$@"\n')
        wrap.chmod(wrap.stat().st_mode | stat.S_IEXEC)
        cmd = [str(wrap) if a in ("godot", real) else a for a in command]
        env = dict(os.environ, GODOT=str(wrap))
        t = threading.Thread(target=_serve, args=(srv, prof, done, start_s, native), daemon=True)
        t.start()
        rc = subprocess.call(cmd, cwd=cwd, env=env)
        done.set()
        t.join(timeout=5)
    srv.close()
    return rc, prof


def selftest() -> int:
    with tempfile.TemporaryDirectory() as d:
        p = Path(d)
        (p / "project.godot").write_text("config_version=5\n")
        (p / "toy.gd").write_text(
            "extends SceneTree\nvar n := 0\n"
            "func hot(a: Array) -> float:\n\tvar s := 0.0\n\tfor x: Variant in a:\n\t\ts += float(x)\n\treturn s\n"
            "func idle() -> int:\n\treturn 1\n"
            "func _process(_d: float) -> bool:\n\thot(range(20000))\n\tidle()\n\tn += 1\n\treturn n > 60\n")
        rc, prof = run(["godot", "--headless", "--log-file", str(p / "toy.log"), "--path", str(p), "--script", "toy.gd"], cwd=p)
    rows = prof.rows()
    top = rows[0][0] if rows else ""
    ok = rc == 0 and top.endswith("::hot") and prof.frames >= 30
    print(("ok  " if ok else "FAIL") + f"  the hot loop leads ({top or 'nothing profiled'}, {prof.frames} frames)")
    idle = [r for r in rows if r[0].endswith("::idle")]
    ok_control = bool(idle) and idle[0][2] < rows[0][2] / 10
    print(("ok  " if ok_control else "FAIL") + "  the control: a function doing nothing is profiled, far below it")
    print("profile selftest: " + ("ALL OK" if ok and ok_control else "FAILED"))
    return 0 if ok and ok_control else 1


def main() -> int:
    if "--selftest" in sys.argv:
        return selftest()
    argv = sys.argv[1:]
    if "--" not in argv:
        print(__doc__)
        return 2
    cut = argv.index("--")
    ap = argparse.ArgumentParser(description="Where a run's GDScript time goes.")
    ap.add_argument("--most", type=int, default=40)
    ap.add_argument("--by", choices=["self", "total"], default="self")
    ap.add_argument("--from", dest="start", type=float, default=0.0, help="switch the profiler on S seconds into the run")
    ap.add_argument("--native", action="store_true", help="engine methods profiled too (see Traps)")
    ap.add_argument("--long", type=float, default=0.0, help="list each frame whose process step took this many ms or more")
    a = ap.parse_args(argv[:cut])
    rc, prof = run(argv[cut + 1:], a.start, a.native, long_ms=a.long)
    print(prof.report(a.most, a.by))
    return rc


if __name__ == "__main__":
    sys.exit(main())
