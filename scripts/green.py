#!/usr/bin/env python3
"""green - runs the stale tests behind the work, on a frozen copy of the checkout, so nobody waits for them.

    python3 scripts/green.py                    # where it stands: what failed, what is left, what it is doing
    python3 scripts/green.py watch              # keep the checkout green until stopped (Ctrl+C, or `stop` from elsewhere)
    python3 scripts/green.py run                # one copy worked through whole; exits 1 if a test failed
    python3 scripts/green.py watch -- --gpu     # what follows `--` is handed to check.sh (its own options choose the tests)
    python3 scripts/green.py stop
    python3 scripts/green.py --selftest         # the control: a toy checkout

It decides when a test runs, and nothing else: which tests there are, how each runs, its verdict and its receipt
(dist/test_cache/) are check.sh's, run unchanged. Each round it waits for the checkout to be still, copies it to
dist/green/tree, asks check.sh what is stale, and runs that in short batches: what has waited longest first, then the quickest, so
a checkout edited all day still has every test run in turn. A pass here is a pass there: the
copy is bound over the checkout's own path in a mount namespace (bwrap), so a test sees the paths it always sees, and its receipt
holds in the checkout while the files it read are the same. An edit made meanwhile never reaches a running test.

It gives way: at nice 19, on the cores and memory that are free as each batch starts (`room`: one test beside other work as
patient as itself, none where the app wants every core), and not at all while a show plays, an export runs or memory is short
(`must_stop`, asked through a batch too: its unfinished tests go back to wait).

`parse` and `compile_check` run first, and where one fails nothing else does until the checkout changes. Any other test that fails
is run once more by itself, and only then told of (a desktop notice, and the list this prints; logs in dist/check_green/). A test
is tried once a copy, so one that fails or can keep no receipt waits for a change.

Traps: user:// is the live one, not a copy, as it is for check.sh. dist/, build/, .git/, feedback/ and masks/ are the checkout's
own inside the copy too. `parse` renews the copy's class list and not the checkout's: after a new class_name the receipts hold
once the checkout has been parsed.
"""

import fcntl
import hashlib
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(os.environ.get("GHOST_GREEN_ROOT") or Path(__file__).resolve().parents[1])
HOME = ROOT / "dist/green"
TREE = HOME / "tree"
STATE = HOME / "state.json"
OUT = "dist/check_green"
## The checkout's own inside the copy, never copied.
LIVE = ("dist", "build", ".git", ".claude", "feedback", "masks")
## Copied, but no change to the checkout: Godot's caches, rewritten by any run.
CACHES = (".godot", "__pycache__")
PASSING = re.compile(r"^_probe_|\.part$|^override\.cfg$")
GATE = ("parse", "compile_check")

TOY = "GHOST_GREEN_ROOT" in os.environ   # the self-test's checkout: no wait, and always room
STILL = 0.3 if TOY else 15.0  # seconds without an edit before a copy is made
PATIENCE = 45               # seconds after which a gap of one look is still enough: a checkout several people work in
LOOK = min(5.0, STILL)      # seconds between looks at the checkout and the machine
BATCH = 120                 # seconds of tests handed to each job at a time
ROUND = 1500                # seconds a copy is worked through before a changed checkout replaces it
JOBS = 3                    # the most tests at once
UNTIMED = 60                # what a test with no time yet is taken to need
GB = 1 << 20                # in /proc/meminfo's kB


# -- the machine ----------------------------------------------------------------

def free_memory() -> int:
    return int(re.search(r"MemAvailable:\s+(\d+)", Path("/proc/meminfo").read_text()).group(1))


def free_cores(over: float = 2.0) -> tuple:
    """(the cores idle, those and the ones doing work at a lower priority) over the next seconds."""
    def read():
        v = [int(x) for x in Path("/proc/stat").read_text().split("\n", 1)[0].split()[1:]]
        return v[3] + v[4], v[1], sum(v[:8])
    a = read()
    time.sleep(over)
    idle, nice, all_ = (y - x for x, y in zip(a, read()))
    each = (os.cpu_count() or 1) / max(all_, 1)
    return idle * each, (idle + nice) * each


def exporting() -> bool:
    for p in Path("/proc").glob("[0-9]*/cmdline"):
        try:
            if b"\0--write-movie\0" in p.read_bytes():
                return True
        except OSError:
            pass
    return False


def playing() -> bool:
    """Whether a show plays in the app for someone to watch (CardShare says so twice a second)."""
    said = Path(os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir()) / "ghost-notes-card/playing"
    try:
        return time.time() - said.stat().st_mtime < 4
    except OSError:
        return False


def must_stop() -> str:
    """Why nothing may run now, or ''."""
    if TOY:
        return ""
    if exporting():
        return "an export is running"
    if playing():
        return "a show is playing"
    return "memory is short" if free_memory() < 2 * GB else ""


def room() -> int:
    """How many tests at once there is room for."""
    if TOY:
        return 2
    idle, yielding = free_cores()
    return min(JOBS, max(round(idle), int(yielding >= 1)), (free_memory() - 2 * GB) // (2 * GB))


# -- the copy -------------------------------------------------------------------

def stamp() -> str:
    """The checkout's files as one digest: path, size and time."""
    h = hashlib.sha1()
    for d, folders, files in os.walk(ROOT):
        folders[:] = sorted(f for f in folders if f not in CACHES and not (d == str(ROOT) and f in LIVE))
        for f in sorted(files):
            if PASSING.search(f):
                continue
            try:
                s = os.lstat(os.path.join(d, f))
            except OSError:
                continue
            h.update(f"{d}/{f} {s.st_size} {s.st_mtime_ns}\n".encode("utf-8", "surrogateescape"))
    return h.hexdigest()


def sync() -> None:
    """The copy as the checkout is. (Times are compared to the nanosecond: two edits of one size within a second are two
    edits.)"""
    TREE.mkdir(parents=True, exist_ok=True)
    leave = [f"--exclude=/{d}" for d in LIVE] + ["--exclude=_probe_*", "--exclude=*.part", "--exclude=/override.cfg"]
    done = subprocess.run(["nice", "-n", "19", "rsync", "-a", "--modify-window=-1", "--delete", *leave, f"{ROOT}/", f"{TREE}/"])
    if done.returncode not in (0, 23, 24):  # (23 and 24: a file went as it was copied)
        sys.exit(f"green: the copy failed (rsync {done.returncode})")


def freeze() -> str:
    """Copy the checkout once it is still; its stamp. What is new is copied as it stands first, so the copy that counts takes a
    moment, and one edited even then is copied again."""
    sync()
    was = stamp()
    since = began = time.time()
    while True:
        while time.time() - since < (STILL if time.time() - began < PATIENCE else LOOK):
            time.sleep(LOOK)
            now = stamp()
            if now != was:
                was, since = now, time.time()
        sync()
        now = stamp()
        if now == was:
            return was
        was, since = now, time.time()


def inside(command: list) -> list:
    """[command] run in the checkout's path with the copy there."""
    binds = ["--dev-bind", "/", "/", "--bind", str(TREE), str(ROOT)]
    for d in LIVE:
        if (ROOT / d).is_dir():
            (TREE / d).mkdir(exist_ok=True)
            binds += ["--bind", str(ROOT / d), str(ROOT / d)]
    return ["bwrap", *binds, "--chdir", str(ROOT), *command]


# -- check.sh -------------------------------------------------------------------

SETTLED = re.compile(r"^  (ok\*?|FAIL) +(\w+) +\d+s")


def stale(listing: str, tried: dict) -> dict:
    """{test: the seconds it took last} of check.sh --list's tests with no receipt, the ones whose last round ([tried]) is the
    oldest first, the quickest of those first."""
    out = {}
    for line in listing.splitlines():
        name = re.match(r"    (\w+) ", line)
        if name and not line.rstrip().endswith(" cached"):
            took = re.search(r" last (\d+)s ", line)
            out[name[1]] = int(took[1]) if took else UNTIMED
    return dict(sorted(out.items(), key=lambda x: (tried.get(x[0], 0), x[1])))


def check(args: list, **kw) -> subprocess.Popen:
    return subprocess.Popen(inside(["scripts/check.sh", *args]), env={**os.environ, "GHOST_CHECK_OUT": OUT}, text=True,
                            stdin=subprocess.DEVNULL, stderr=subprocess.STDOUT, start_new_session=True, **kw)


def run_batch(tests: list, jobs: int, options: list) -> dict:
    """{test: passed} of those that finished."""
    with tempfile.TemporaryFile("w+") as said:
        p = check(["--jobs", str(jobs), *options, "--only", ",".join(tests)], stdout=said)
        try:
            while p.poll() is None:
                try:
                    p.wait(LOOK)
                except subprocess.TimeoutExpired:
                    if must_stop():
                        os.killpg(p.pid, signal.SIGTERM)
                        p.wait()
        except BaseException:
            os.killpg(p.pid, signal.SIGTERM)
            p.wait()
            raise
        said.seek(0)
        return {m[2]: m[1] != "FAIL" for m in map(SETTLED.match, said) if m and m[2] in tests}


def next_batch(left: dict, jobs: int) -> list:
    out, work = [], 0
    for g, s in left.items():
        if len(out) >= jobs and work + s > BATCH * jobs:
            break
        out.append(g)
        work += s
    return out


# -- the rounds -----------------------------------------------------------------

class Green:
    def __init__(self, options: list):
        self.options = options
        self.failed = read_state().get("failed", {})   # {test: when}
        self.tried = read_state().get("tried", {})     # {test: when the last round it was run in began}
        self.left = {}
        self.began = 0.0
        self.forever = False

    def say(self, doing: str) -> None:
        new = STATE.with_suffix(".new")
        new.write_text(json.dumps({"pid": os.getpid(), "doing": doing, "at": time.time(), "left": len(self.left),
                                   "seconds": sum(self.left.values()), "failed": self.failed, "tried": self.tried,
                                   "waiting": list(self.left)}, indent=1))
        new.replace(STATE)
        print(time.strftime("%H:%M:%S"), doing, flush=True)

    def tell(self, tests: list) -> None:
        """Say what is newly failing."""
        new = [g for g in tests if g not in self.failed]
        for g in new:
            self.failed[g] = time.time()
            print(f"green: FAIL {g} - {OUT}/{g}.log", flush=True)
        if new and shutil.which("notify-send") and not TOY:
            subprocess.run(["notify-send", "-a", "Ghost Notes", "Tests failing", ", ".join(new)], check=False)

    def wait_for_room(self) -> int:
        while True:
            why = must_stop()
            jobs = 0 if why else room()
            if jobs >= 1:
                return jobs
            self.say(f"waiting: {why or 'the machine is busy'}")
            time.sleep(LOOK * 4)

    def attempt(self, tests: list, jobs: int) -> dict:
        self.say("running " + ", ".join(tests))
        got = run_batch(tests, jobs, self.options)
        for g, passed in got.items():
            self.left.pop(g, None)
            self.tried[g] = self.began
            if passed:
                self.failed.pop(g, None)
        return got

    def round(self) -> str:
        """One copy worked through; the checkout's stamp as it was copied."""
        self.say("waiting for the checkout to be still")
        was = freeze()
        self.say("asking what is stale")
        listing = check(["--list", *self.options], stdout=subprocess.PIPE).communicate()[0]
        self.began = time.time()
        self.left = stale(listing, self.tried)
        self.failed = {g: t for g, t in self.failed.items() if g in self.left}
        for g in GATE:
            while g in self.left:
                if self.attempt([g], self.wait_for_room()).get(g) is False:
                    self.tell([g])
                    return was
        again = []
        while self.left or again:
            if self.forever and time.time() - self.began > ROUND and stamp() != was:
                break
            jobs = self.wait_for_room()
            if self.left:
                got = self.attempt(next_batch(self.left, jobs), jobs)
                again += [g for g, passed in got.items() if not passed]
            else:
                got = self.attempt(again[:1], 1)
                if got:
                    again.pop(0)
                self.tell([g for g, passed in got.items() if not passed])
        return was

    def work(self, forever: bool) -> int:
        self.forever = forever
        while True:
            was = self.round()
            if not forever:
                break
            if stamp() == was:
                self.say("still")
            while stamp() == was:
                time.sleep(LOOK)
        self.say("finished")
        return 1 if self.failed else 0


# -- the commands ---------------------------------------------------------------

def read_state() -> dict:
    try:
        return json.loads(STATE.read_text())
    except (OSError, ValueError):
        return {}


def lock():
    """The one runner's lock, held while the handle lives; None where another has it."""
    HOME.mkdir(parents=True, exist_ok=True)
    fh = open(HOME / ".lock", "w")
    try:
        fcntl.flock(fh, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return None
    return fh


def show() -> int:
    s = read_state()
    running = lock() is None
    if not s:
        print("green: never run (python3 scripts/green.py watch)")
        return 0
    print(f"green: {s['doing'] if running else 'not running'}")
    print(f"  {s['left']} left, {round(s['seconds'] / 60)} min of tests, as of {time.strftime('%H:%M', time.localtime(s['at']))}")
    old = [s["tried"][g] for g in s["waiting"] if g in s["tried"] and g not in s["failed"]]
    if old:
        print(f"  {len(old)} of them passed on an earlier copy (the oldest at {time.strftime('%H:%M', time.localtime(min(old)))}), "
              f"before an edit to something they read; {len(s['waiting']) - len(old)} still wait for a first turn")
    for g, t in s["failed"].items():
        print(f"  FAIL {g}, since {time.strftime('%H:%M', time.localtime(t))} - {OUT}/{g}.log")
    return 1 if s["failed"] else 0


def stop() -> int:
    if lock() is not None:
        print("green: not running")
        return 0
    os.kill(read_state()["pid"], signal.SIGTERM)
    print("green: stopping")
    return 0


def main(argv: list) -> int:
    if argv and argv[0] == "--selftest":
        return selftest()
    if not argv:
        return show()
    if argv[0] == "stop":
        return stop()
    if argv[0] not in ("watch", "run"):
        print(__doc__)
        return 2
    for tool in ("bwrap", "rsync", "strace"):
        if not shutil.which(tool):
            sys.exit(f"green: needs {tool}")
    held = lock()
    if held is None:
        sys.exit("green: one is running already")
    times = ROOT / OUT / ".times"
    if not times.exists() and (ROOT / "dist/check/.times").exists():
        times.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(ROOT / "dist/check/.times", times)
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
    options = argv[argv.index("--") + 1:] if "--" in argv else []
    try:
        return Green(options).work(argv[0] == "watch")
    except KeyboardInterrupt:
        return 130


# -- the control ----------------------------------------------------------------

## A check.sh whose tests are files: tests/<name> holds what to do. A test passes while its file says ok; its receipt is the
## file's bytes, as the real one's are.
TOY_CHECK = r"""#!/usr/bin/env bash
cd "$(dirname "$0")/.."; mkdir -p dist/got "$GHOST_CHECK_OUT"
held() { cmp -s "tests/$1" "dist/got/$1"; }
if [[ " $* " == *" --list "* ]]; then
	for f in tests/*; do g=$(basename "$f"); printf '    %-28s how        last 1s    %s\n' "$g" "$(held "$g" && echo cached || echo changed)"; done; exit; fi
for g in $(sed 's/.*--only //; s/,/ /g' <<<"$*"); do
	echo "$g" >>dist/ran
	[ "$g" = slow ] && echo edited >tests/quick
	if grep -q ok "tests/$g"; then cp "tests/$g" "dist/got/$g"; echo "  ok     $g    1s"; else echo "  FAIL   $g    1s   exit 1"; fi
done
"""


def selftest() -> int:
    wrong = []

    def expect(what, got, want):
        if got != want:
            wrong.append(f"{what}: got {got!r}, want {want!r}")

    expect("what has waited longest, then the quickest",
           list(stale("    a  x last 1s  y\n    b  x last 9s  y\n    c  x last 5s  y\n    d  x last 2s  cached\n", {"a": 5})),
               ["c", "b", "a"])
    expect("a batch is filled to its time", next_batch({"a": 100, "b": 100, "c": 100}, 1), ["a"])
    expect("a long test has its batch", next_batch({"a": 900}, 1), ["a"])
    expect("each job has one at least", next_batch({"a": 900, "b": 900, "c": 900}, 2), ["a", "b"])
    with tempfile.TemporaryDirectory(dir=ROOT / "dist") as tmp:
        root = Path(tmp)
        for d in ("scripts", "tests", "dist"):
            (root / d).mkdir()
        (root / "scripts/check.sh").write_text(TOY_CHECK)
        (root / "scripts/check.sh").chmod(0o755)
        for g in ("parse", "compile_check", "quick", "slow"):
            (root / "tests" / g).write_text("ok")
        (root / "tests/bad").write_text("no")
        env = {**os.environ, "GHOST_GREEN_ROOT": tmp}

        def run() -> tuple:
            (root / "dist/ran").unlink(missing_ok=True)
            p = subprocess.run([sys.executable, __file__, "run"], env=env, capture_output=True, text=True, timeout=60)
            ran = root / "dist/ran"
            return p.returncode, ran.read_text().split() if ran.exists() else [], p.stdout

        code, ran, said = run()
        expect("the gate is first", ran[:2], ["parse", "compile_check"])
        expect("every stale test runs, a failure twice", sorted(ran[2:]), ["bad", "bad", "quick", "slow"])
        expect("a failure is told once", (code, said.count("FAIL bad")), (1, 1))
        (root / "tests/bad").write_text("ok now")
        expect("the one test changed, and green", run()[:2], (0, ["bad"]))
        expect("nothing stale, nothing run", run()[:2], (0, []))
        (root / "tests/compile_check").write_text("no")
        (root / "tests/quick").write_text("ok 2")
        expect("nothing runs past a broken gate", run()[:2], (1, ["compile_check"]))
        (root / "tests/compile_check").write_text("ok")
        expect("green again", run()[:2], (0, ["quick"]))
        expect("what a test writes into the checkout stays in the copy", (root / "tests/quick").read_text(), "ok 2")
    for w in wrong:
        print(f"green: FAIL {w}")
    print("green: " + ("ALL OK" if not wrong else f"{len(wrong)} FAILED"))
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
