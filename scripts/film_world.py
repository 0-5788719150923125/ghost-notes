#!/usr/bin/env python3
"""A world made from a number and filmed, with no agent and no graphics card: what CI films every run.

  scripts/film_world.py write --world CODE --dir DIR [--seed WORDS] [--seconds 33]  the world in a folder (`--world`, WorldWriter)
  scripts/film_world.py film  --dir DIR [--part I/N] [--soft]                      its frames, or a share of them: DIR/part-I.mp4
  scripts/film_world.py join  --dir DIR                                            the shares and its sound: DIR/world.mp4, .webp
  scripts/film_world.py all   --world CODE --dir DIR [--soft]                      the three, on this machine

CODE is a world's own, or a kind of world, or `any`, drawn from the words of `--seed`: the same world from the same words, one
nobody has seen from none. The same code, by the same commit, writes the same folder on every machine, so each runner of a matrix
writes it for itself, films its share, and hands on one small file. `--soft` draws on the processor (Mesa's lavapipe), whatever
card there is; without it a machine with no card comes to the same by itself. Where a frame is drawn by the processor its
triangles are what it costs, not its pixels: a kind's `triangles` (data/worlds/) says how long this takes.

GODOT names the editor (else `godot`). Needs ffmpeg, and xvfb-run for a display of its own.
"""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import resource
import signal
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", "godot")
SIZES = {"portrait": (1080, 1920), "landscape": (1920, 1080)}
FPS = 24
# The processor pays most for triangles, so far things are at their lightest (`detail`; nothing of it is seen at this size), then
# for the fog's every cell and the shade's every sample. Pixels are cheap: a frame at 1080p takes 1.4 times one at 540p. So it is
# drawn larger and scaled down, as any export is, and thin things stand still.
DRAWN = "live,supersample=1.5,anisotropy=3,shadows=5,fog=64,occlusion=2,subsurface=1,detail=3"
# How many frames a share is begun before its own, drawn and left out: the engine's first few frames are not evenly apart, and
# what reads the frame before it (a buffer, a light's map) has none to read yet.
LEAD = 4
# The moving picture on the release's page: how wide, how many frames a second.
STILL_WIDE, STILL_FPS = 640, 12
# ...and the most it weighs, for whoever opens the page. The first quality that fits.
STILL_MOST, STILL_QUALITIES = 9_000_000, (70, 50, 35, 20, 8)
# How loud every film is (LUFS): a place with nobody speaking, under a song's -14.
LOUD = -20.0
# How long a film that has begun may stand still (s): a shot's first frame may have shaders to compile, a minute or two of them.
STILL_FOR = 300
LAVAPIPE = ("/usr/share/vulkan/icd.d/lvp_icd.json", "/usr/share/vulkan/icd.d/lvp_icd.x86_64.json")


def fail(message: str) -> None:
    sys.exit(f"film_world: {message}")


def ended(args: list[str], log: Path, seconds: float, env: dict[str, str] | None = None, grows: Path | None = None) -> int | str:
    """ARGS run to their end, what they say kept in LOG: how they ended. Where GROWS is given they are done too once that file,
    begun, has not grown for STILL_FOR seconds: a render that crashes in its own teardown may be a long while about it."""
    since, size, grew = time.monotonic(), 0, time.monotonic()
    with log.open("w") as out:
        # (no core of it: a render on the processor is gigabytes, and saving one outlasts the film)
        one = subprocess.Popen(args, stdout=out, stderr=subprocess.STDOUT, cwd=ROOT, env=env, start_new_session=True,
                               preexec_fn=lambda: resource.setrlimit(resource.RLIMIT_CORE, (0, 0)))
        while True:
            try:
                return one.wait(5)
            except (KeyboardInterrupt, SystemExit):
                os.killpg(one.pid, signal.SIGKILL)
                raise
            except subprocess.TimeoutExpired:
                now = time.monotonic()
                have = grows.stat().st_size if grows is not None and grows.is_file() else 0
                if have != size:
                    size, grew = have, now
                late = now - since > seconds
                if late or (size > 0 and now - grew > STILL_FOR):
                    os.killpg(one.pid, signal.SIGKILL)
                    one.wait()
                    return f"nothing after {seconds:.0f} s" if late else "its film whole"


def run(args: list[str], log: Path, seconds: float) -> None:
    code = ended(args, log, seconds)
    if code != 0:
        show(log)
        fail(f"{Path(args[0]).name} ended with {code} ({log})")


def show(log: Path) -> None:
    print("\n".join(log.read_text(errors="replace").splitlines()[-40:]))


def sized_root(folder: Path, wide: int, high: int) -> Path:
    """The project seen from a folder of links, with an override.cfg of its own: how large a film is recorded is read from the
    project's folder as the engine starts (Exporter.override_text), and the tree itself is an app's that may be running."""
    root = folder / "root"
    if root.is_dir():
        for link in root.iterdir():
            link.unlink()
    root.mkdir(exist_ok=True)
    for entry in ROOT.iterdir():
        if entry.name not in ("override.cfg", ".git", "dist", "build"):
            (root / entry.name).symlink_to(entry)
    (root / "override.cfg").write_text(
        f"[display]\n\nwindow/size/viewport_width={wide}\nwindow/size/viewport_height={high}\n"
        f"window/size/window_width_override={wide // 2}\nwindow/size/window_height_override={high // 2}\n"
        'window/stretch/mode="viewport"\nwindow/stretch/aspect="keep"\n\n[editor]\n\nmovie_writer/video_quality=1.0\n')
    return root


def godot(engine: list[str], app: list[str], log: Path, seconds: float, soft: bool = False, root: Path = ROOT,
          grows: Path | None = None) -> None:
    """Godot run. How it ends says nothing - it may crash in its own teardown, all of it done - so whoever asks looks at what it
    left."""
    env = dict(os.environ, PATH=f"{ROOT / 'scripts' / 'no_dialogs'}:{os.environ['PATH']}")
    if soft:
        icd = os.environ.get("LAVAPIPE_ICD") or next((p for p in LAVAPIPE if Path(p).is_file()), "")
        if not icd:
            fail("--soft needs Mesa's lavapipe (mesa-vulkan-drivers)")
        env["VK_DRIVER_FILES"] = env["VK_ICD_FILENAMES"] = icd
    for name in ("WAYLAND_DISPLAY", "WAYLAND_SOCKET"):
        env.pop(name, None)
    display = [] if "--headless" in engine else ["xvfb-run", "-a", "-s", "-screen 0 1280x1024x24"]
    code = ended(["nice", "-n", "19", *display, GODOT, "--path", str(root), "--audio-driver", "Dummy", "--log-file",
        f"{log}.godot",
         *engine, "--", *app], log, seconds, env, grows)
    print(f"film_world: {log.stem} ended with {code}")


def known_scripts() -> None:
    """A tree no editor has seen has no list of its classes: read in once, as a build does (scripts/build.sh)."""
    if (ROOT / ".godot" / "global_script_class_cache.cfg").is_file():
        return
    log = ROOT / "dist" / "film_world_import.log"
    log.parent.mkdir(exist_ok=True)
    godot(["--headless", "--import"], [], log, 900)
    if not (ROOT / ".godot" / "global_script_class_cache.cfg").is_file():
        show(log)
        fail("the project could not be read in")


def world_of(folder: Path) -> dict:
    kept = folder / "world.json"
    if not kept.is_file():
        fail(f"no world is written in {folder}")
    return json.loads(kept.read_text())


def write(folder: Path, code: str, seed: str, seconds: float, frame: str) -> None:
    folder.mkdir(parents=True, exist_ok=True)
    (folder / "world.json").unlink(missing_ok=True)
    known_scripts()
    # The engine with no renderer may crash as its workers build what a world is made of; the same number writes the same world,
    # so one that left none is written again, once. One that was written and does not hold is a fault, and is not.
    for _again in range(2):
        godot(["--headless"], ["--world", code, *(["--seed", seed] if seed else []), "--out", str(folder), "--seconds",
            str(seconds), "--frame", frame],
              folder / "write.log", 600)
        if (folder / "world.json").is_file():
            break
        show(folder / "write.log")
    if not (folder / "world.json").is_file() or not world_of(folder)["holds"]:
        show(folder / "write.log")
        fail(f"{code}: no world was written that holds")
    print(told(world_of(folder)))


def told(world: dict) -> str:
    """The world in a few lines, as a job's page and a release say it."""
    bill = world.get("bill", {})
    cost = (bill.get("triangles", 0) + bill.get("shadows", 0)) / 1e6
    lines = [f"**{world['title']}** - `{world['code']}`, {world['seconds']:.0f} seconds. {world['says']}.",
             f"{world.get('things', 0):,} things, {cost:.1f}M triangles at its dearest moment (at most {bill.get('budget', 0) / 1e6:.1f}M)."]
    if world["refused"]:
        lines.append(f"Drawn {world['draw'] + 1} times; refused before it: " + "; ".join(world["refused"]) + ".")
    return "\n".join(lines)


def film(folder: Path, part: int, parts: int, soft: bool, drawn: str = DRAWN) -> None:
    world = world_of(folder)
    wide, high = SIZES[world["frame"]]
    frames = round(world["seconds"] * FPS)
    first, last = frames * (part - 1) // parts, frames * part // parts
    lead = min(LEAD, first)
    avi = folder / f"part-{part}.avi"
    avi.unlink(missing_ok=True)
    app = ["--export", "--audio", str(folder / "take.wav"), "--show-settings", str(folder / "show.cfg"), "--seed",
        str(world["seed"]),
           "--format", "city", "--frame", world["frame"], "--graphics", drawn]
    if first > 0:
        app += ["--from", f"{(first - lead) / FPS:.6f}"]
    if last < frames:
        app += ["--until", f"{(last + 2) / FPS:.6f}"]
    godot(["--write-movie", str(avi), "--fixed-fps", str(FPS), "--disable-vsync"], app,
          folder / f"film-{part}.log", 5400, soft, sized_root(folder, wide, high), avi)
    if not avi.is_file():
        show(folder / f"film-{part}.log")
        fail(f"no film was written ({folder / f'film-{part}.log'})")
    run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(avi), "-an", "-frames:v", str(last - first), "-vf",
        f"trim=start_frame={lead},setpts=PTS-STARTPTS,scale={wide}:{high}:out_range=tv,format=yuv420p",
         "-c:v", "libx264", "-crf", "19", "-preset", "slow", "-g", str(FPS * 2), str(folder / f"part-{part}.mp4")],
             folder / f"cut-{part}.log", 900)
    avi.unlink()
    got = frames_of(folder / f"part-{part}.mp4")
    if got != last - first:
        fail(f"part {part} has {got} frames of {last - first} ({folder / f'film-{part}.log'})")


def frames_of(film_: Path) -> int:
    asked = json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-count_packets", "-select_streams", "v",
        "-show_entries",
                                                "stream=nb_read_packets", "-of", "json", str(film_)]))
    return int(asked["streams"][0]["nb_read_packets"])


def loudness(sound: Path) -> float:
    """How loud SOUND is as heard (LUFS, EBU R128)."""
    said = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(sound), "-af", "ebur128", "-f", "null", "-"], capture_output=True,
        text=True, check=True)
    heard = [float(line.split()[1]) for line in said.stderr.splitlines() if line.strip().startswith("I:")]
    if not heard or heard[-1] < -65:
        fail(f"nothing is heard in {sound}")
    return heard[-1]


def join(folder: Path) -> None:
    world = world_of(folder)
    parts = sorted(folder.glob("part-*.mp4"), key=lambda p: int(p.stem.split("-")[1]))
    if not parts:
        fail(f"no part of it is filmed in {folder}")
    listed = folder / "parts.txt"
    listed.write_text("".join(f"file '{p.resolve()}'\n" for p in parts))
    film_, still = folder / "world.mp4", folder / "world.webp"
    lift = LOUD - loudness(folder / "take.wav")
    run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", str(listed), "-i", str(folder / "take.wav"),
        "-c:v", "copy",
         "-af", f"volume={lift:.1f}dB,alimiter=limit=0.8:level=false:attack=5:release=120", "-ar", "48000",
         "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", "-metadata", f"title={world['title']}", str(film_)],
             folder / "join.log", 300)
    got, want = frames_of(film_), round(world["seconds"] * FPS)
    if got != want:
        fail(f"{film_} has {got} frames of {want}: a part of it is missing or short")
    for quality in STILL_QUALITIES:
        run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(film_), "-an", "-vf",
            f"fps={STILL_FPS},scale={STILL_WIDE}:-2:flags=lanczos",
             "-c:v", "libwebp", "-quality", str(quality), "-compression_level", "4", "-loop", "0", str(still)],
                 folder / "still.log", 600)
        if still.stat().st_size <= STILL_MOST:
            break
    (folder / "world.md").write_text(told(world) + "\n")
    print(f"film_world: {film_} ({film_.stat().st_size / 1e6:.1f} MB), {still} ({still.stat().st_size / 1e6:.1f} MB)")


def main() -> None:
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument("do", choices=["write", "film", "join", "all"])
    ask.add_argument("--dir", type=Path, required=True)
    ask.add_argument("--world", default="any", metavar="CODE", help="its code, a kind of world, or any")
    ask.add_argument("--seed", default="", metavar="WORDS", help="what one with no code is drawn from")
    ask.add_argument("--seconds", type=float, default=33.0)
    ask.add_argument("--frame", choices=list(SIZES), default="landscape")
    ask.add_argument("--part", default="1/1")
    ask.add_argument("--drawn", default=DRAWN, help="how finely (the app's --graphics)")
    ask.add_argument("--soft", action="store_true")
    said = ask.parse_args()
    # (stopped, it takes the engine it started with it)
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
    folder = said.dir.resolve()
    part, parts = (int(n) for n in said.part.split("/"))
    if said.do in ("write", "all"):
        write(folder, said.world, said.seed, said.seconds, said.frame)
    if said.do in ("film", "all"):
        film(folder, part, parts, said.soft, said.drawn)
    if said.do in ("join", "all"):
        join(folder)


if __name__ == "__main__":
    main()
