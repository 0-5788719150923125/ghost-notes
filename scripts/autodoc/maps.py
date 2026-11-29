"""The curated maps: the judgments a parser cannot make (the stack of src/, the top-level layout, the subsystems), each held against the code at every run."""

from __future__ import annotations

from typing import Dict, List, Tuple


# ---------------------------------------------------------------------------
# Curated maps: the judgments a parser can't make (how scripts group into subsystems, what each CLI flag
# means). Both are verified against the source at every run: a script or flag in the code but not here is
# reported.
# ---------------------------------------------------------------------------

# The stack: every folder under src/, bottom first: (folder, title, description). A script may name
# scripts in its own folder and in the folders listed above its own here, never one below it. A script's
# group is its folder, so a new script is in the docs by being in a folder, and a new folder is a row here.
# The order is held against the code at every run (`check_structure`); next/structure.md is why.
FOLDERS: List[Tuple[str, str, str]] = [
    ("data", "Plain data",
     "Plain data in and out, at the bottom because it needs nothing: the YAML-subset parser, a document's frontmatter "
     "(re-read, one key edited, verified), pure edits of nested data, reading any registry's rows (`Registry`), what "
     "an agent is told (`rules/`), and a script read into cues, hesitations and pictures."),
    ("platform", "The machine",
     "The machine under Ghost Notes: the one owner of its settings file, the earliest hook of a launch, the icon drawn "
     "for the machine (and for a build's package), every child program in one place, what ghost installs for itself "
     "and keeps current, the app's own update, and what this platform can do."),
    ("audio", "Audio & analysis",
     "From a song file to the typed per-frame `AudioFeatures` every scene consumes - live analyzer, offline bake, and "
     "the content descriptors that make sessions deterministic per song."),
    ("render", "Drawing",
     "How things get drawn and how a heavy scene stays interactive: thousands of shapes in one draw call, geometry "
     "built off the main thread, the lens, planes and meshes of the software 3D path, color, and how soft a light's "
     "shadow is."),
    ("motion", "Motion & simulation",
     "How things move: seeded oscillators, sparse response gating, the nonlinear kit and flow fields, the forces "
     "particles compose by key (`Primitives`), the fixed-rate tick, and running systems whose STATE is the picture - a "
     "granular automaton, a flock with a spatial hash, a plate's standing waves, a water surface."),
    ("geometry", "Generative form",
     "Self-contained generators a scene composes rather than hand-models - each one samples a space of shapes from a "
     "seed and hands back plain geometry - with the procedural fields, terrain heightfields and shadowing of the 3D "
     "world, and the composed bodies. The `cattle, not pets` discipline, made into parts."),
    ("scene_kit", "Scene substrate",
     "What every scene is built on: the `GhostScene` base and its 3D sibling, the camera, framing pools, lighting, the "
     "visual layers scenes compose by key (`Layer`), and `ShowFeed` - what the show hands the parts it mounts."),
    ("stage", "Storyboards & stage",
     "A show written down, as data: the storyboard's spec and its field tables, and the Cast/Actions/Track stack that "
     "renders a described scene. [stage.md](stage.md) is the data spec: how one is written, its fields and the "
     "actor/verb registries."),
    ("scenes", "Scenes",
     "The catalog, one scene a file. Cataloged in [scenes.md](scenes.md), each from its own doc comment."),
    ("agents", "Agents",
     "Every piece of writing and painting ghost asks an AI for: who writes (TextGen) and who paints (ImageGen), one "
     "queue for both (AgentJobs), the tools ghost serves an agent while it works (AgentTools), which Amazon Bedrock "
     "models an AWS account can call (BedrockCatalog), and how the Assistant's command-line tools are run."),
    ("notes", "Notes",
     "The note as a file: where notes live, a document kept in step with its file, the registry of what a note can "
     "carry (`Components`), the registry of the marks a script may carry (`ScriptMarks`), and where a note's cards "
     "meet without naming each other: what each hands the note's one list of what is made for it (`PipelineSection`, "
     "`PipelineRow`), the episode one card makes (`EpisodeFeed`) and the steps the others make from it (`EpisodeStep`, "
     "`EpisodeSteps`)."),
    ("ui", "The panel kit",
     "What every note's panel is built from, and what it asks of the window it is in: a side panel that cannot outgrow "
     "the window and its \"+\", a component's card in its family's color and the chips over the cards, the "
     "cards a note's components bring (built from the registry's rows, attached and detached), the one list of what is "
     "made for a note (`PipelineCard`), the Script card every "
     "note has (its editor window and highlighter), rows drawn from a table of fields, two small controls, and `Shell` "
     "- the bottom-right row, room along the bottom edge, the way back to the notes. Above `notes/` because it is a "
     "kit for a note's components."),
    ("voice", "Synthesis (voice)",
     "Text to narrated audio in two paths: ghost's own formant synthesizer (no models, no weights, fully inspectable, "
     "and the only path that can sing), made in-process, and local neural voices run by a subprocess host - both "
     "answered alike to the reading. Shared between them: the text front end and its normalization, the room and the "
     "buffer effects. Design: next/voice.md."),
    ("formats", "Formats",
     "What the show is carried on: the `Format` base and its registry, each format ([formats.md](formats.md)), the layouts "
     "they set (comic pages, a novel, a notebook, a tablet's pages), the films and pictures they show, and where a "
     "reading is in its document."),
    ("show", "The show",
     "The player: the Director's schedule and transitions, the one transport, karaoke subtitles, the Look over the "
     "whole picture, and the cards of the show's own settings."),
    ("timeline", "The storyboard's editor",
     "What keeps a note's storyboard in its folder and the dock it opens beside Play: a strip of entries, a stage "
     "entry's lanes, and the ruler."),
    ("music", "Music",
     "A note that makes its own sound (next/music.md): the theory and the banks a song is composed from (scales, chords, "
     "parts, patterns, instruments, kinds of section, all rows), the lyrics read from a note's words, the composer (a "
     "pure function from the `sound:` block, the words and a reference to a score), the bake that sings each line "
     "through the voice host and renders the parts through the music host (hosts/music/), the score on the one "
     "Timeline, and the Sound card - a file, or a song composed for the note."),
    ("export", "Export",
     "Rendering a session to video (bake + Movie Maker, background processes) and uploading it to YouTube. Under the "
     "workspaces: a reading and a show of cards export a take and fill in an upload, and the exporter names neither."),
    ("reading", "The voice's workspaces",
     "The panels a voice runs in: the reading (script, cast, voice, stream, export), the Voice card and its Lab (who "
     "reads, a blend of readers, and the fishing game that breeds the formant voice)."),
    ("cartoon", "Cartoon",
     "A cartoon made from drawings (next/cartoon.md): the card that lists its characters and sets, the rigger's tools "
     "(a drawing cut, rigged and looked at through `hosts/puppet/`), and the producer whose agents rig each character, "
     "paint each set and write the storyboard the stage plays silent."),
    ("world", "What a world is made of",
     "What any format's 3D world is made of, assuming no table, desk or studio (next/formats_as_data.md): the things in it "
     "(Props, PropRig, roles and their makes, the library), the set that stands them by role (SetPart), what is round it "
     "(the Environment's rig, its air: Effects, Drifts; its light: Lights, shafts, beams; its wind: Winds; its sound: "
     "Soundscape) and the work done in it (Work, its laws and their vocabulary: WorkLaws, Motions) - the parts a format's "
     "definition names (`FormatPart.PARTS`)."),
    ("table", "The table",
     "The card table, built from a written description: the table itself (Tables), where cards go on it, what can be done "
     "with them and how a reading says so, the faces printed on them, the table's own work (physics, paint, liquids, "
     "assembly, the game: TableWork on Work), what a pen writes on a page (words, and formulas and drawings TeX lays out, "
     "written stroke by stroke in a seeded hand from the Hershey stroke fonts) - and the format that puts it all on the "
     "stage (`table.gd`)."),
    ("table_show", "The table's show",
     "A show at a table nobody writes: a show's brief, its episodes - each planned, dealt, painted and written by "
     "agents a card or a beat of work at a time, kept on disk step by step - the set dresser that builds the table and "
     "the puppeteer that works what stands on it, and the solver that works a problem the plan fixes with work a "
     "computer checks (a Lean proof, a sandboxed computation). The rules are every show's; the brief says what is done "
     "there - cards read (tarot, baseball or trading cards, a card game's deck, flashcards, recipe cards, listed or "
     "left to each episode's producer), things made, a problem worked, or any of them. Design: next/cards.md, "
     "next/table_work.md, next/desk.md."),
    ("desk", "The desk",
     "A desk a letter is written at, seen and heard: the legal pad, the pen that moves by itself and writes what the "
     "voice says as it says it, the letter's own hand (journal fonts, no TeX), what it says and writes, and the format "
     "that puts them on the stage. Its room is built from the table's parts. Design: next/letter.md, next/desk.md."),
    ("rows", "Parts' rows",
     "What a format's parts show on its cards, keyed by the format: its things to choose, design and place (the set's), its acts and "
     "their sounds (the hands'), its head's phrases - and the agents that design for them. Above the desk, whose make shelf and role "
     "designer they use."),
    ("letter", "Letter",
     "A note read as a letter written by hand at a desk, one of the Format card's formats: its own rows there, which "
     "draw its sketches (an agent's SVG, laid out by ghost's own TeX) and hand the reading the letter with the "
     "pen's rests in it. Design: next/letter.md."),
    ("dispatch", "Dispatch desk",
     "A note played at a desk late at night in a hollow under the ground, seen from the chair: the script's marks read "
     "into the desk's actions and the voice's rests (calls, rings, texts, pings, the terminal's typed and shown blocks, "
     "the printer, the static), the desk and everything on it built by code (a beige terminal, a dozen labeled flip "
     "phones, a radar, a shortwave receiver, a printer, small screens), the roots grown over and across it, every sound "
     "synthesized, the format that turns its camera to whatever is active - one of the Format card's formats - and its "
     "own rows there. Design: next/dispatch.md."),
    ("likeness", "Likeness",
     "An actor played from their own footage: the library of actors, each built from their videos (a folder, or links "
     "fetched) - surveyed, grouped into sets by camera and look, the agent that audits them, a still of each set and a "
     "model of them from every video (their head's motion, their blinks, their mouths for each sound, their voice) - "
     "the card that makes one and puts them on a note's stage, and the format that plays them reading it: the still, "
     "its head turned and its mouth and eyes drawn from their own, through one mesh over the frame; and a voice alone, "
     "taught their speech from their recordings by the Voice training card. Design: next/likeness.md."),
    ("masking", "Masking",
     "The video chroma-key masking editor - a second app surface inside ghost. See [masking.md](masking.md)."),
    ("app", "The shell",
     "The lifecycle around everything, and the one folder that names every other: main, the furniture every mode gets "
     "(Chrome), the notes list and a note's own panel, the phone shell, the authoring loop - the log, the feedback "
     "console and the Assistant - and the recorder of the README's animation, which drives the real app."),
]

# What still points up: (pattern, the fix, [(script, the script above it that it names)]), scripts as
# `folder/name`. `check_structure` holds this list to the code both ways: a script that names one above it
# and is not listed fails the check, and so does a listed pair no longer in the code. Empty: keep it empty,
# and hand a script what it reads instead (a helper moved down, a contract under both sides such as `Shell`,
# `ShowFeed`, `SoundBed`, a registry row naming its script by path; next/structure.md).
UPWARD: List[Tuple[str, str, List[Tuple[str, str]]]] = []

# What a mounted part is handed, and never names (next/structure.md, step 11): {script: the folders whose
# scripts read it only through what they are handed}. A scene, a format and the table are mounted by a show
# and read its seed, dials and clock through their `feed` ([ShowFeed]), never the audio engine, so a preview
# a timeline scrubs or a live show can conduct them.
HANDED: Dict[str, List[str]] = {
    "audio/spectrum": ["scene_kit", "scenes", "formats", "table", "desk"],
    "show/director": ["table", "desk"],
}

# What compiles before anything shows: Godot compiles a script with every script it names by class or preload, so a
# launch compiles the closure of the autoloads and what it builds, and its lines stand for its time. (the launch, the
# scripts it builds besides the autoloads, its budget in lines). `check_boot` fails a launch past its budget and names
# the references that bring the most in: what is opened is loaded by path when it opens.
BOOT: List[Tuple[str, Tuple[str, ...], int]] = [
    ("the phone shell", ("app/main", "app/phone_shell"), 40000),
    ("the desktop's notes list", ("app/main", "app/chrome", "app/notes_list", "app/showcase", "app/auto_docs"), 65000),
]

# (flag, argument placeholder, description, internal). Internal flags are passed between ghost's own
# processes (exporter -> render, editor -> render). Held against the flags the code reads (`flags_read`) both ways.
CLI_FLAGS: List[Tuple[str, str, str, bool]] = [
    ("--audio", "<path>",
     "Load this song (`.wav` / `.mp3` / `.ogg` / `.flac`; FLAC is transcoded via ffmpeg) and start straight on it, "
     "past the notes list.", False),
    ("--scene", "<name|N>", "Pin one scene for authoring (by script-name substring or registry index).", False),
    ("--format", "<name>",
     "What the show is carried on for this run: `full` (one scene filling the frame) or `comic` (a comic page). "
     "Overrides the remembered setting; see [formats.md](formats.md).", False),
    ("--filter", "<k=v,...>",
     "The look over the whole picture for this run - `--filter monochrome=1,static=0.3`, or `--filter none`. Overrides "
     "the remembered set; see [filters.md](filters.md).", False),
    ("--tonemap", "<key[=exposure,contrast,saturation]>",
     "The tonemapper for this run and its adjustments - `--tonemap agx=0.75,0.95,0.9`. Overrides the remembered one, as "
     "`--filter` does the filters: a stretch rendered again in the look it was first made in.", False),
    ("--show-settings", "<path>",
     "The show settings for this run (the format, frame, look, subtitles, tonemapper, camera, bookends, pacing, hand), from a "
     "file the exporter writes as Export is pressed (`Director.write_show_settings`), in place of `user://ghost.cfg`'s, which "
     "hold whatever note was opened last.", False),
    ("--live-tap", "",
     "Record what the mixer actually plays - the Master bus, the last two minutes - to user://synth/live_tap.wav when "
     "ghost quits. For when what you hear and what a measurement says disagree.", False),
    ("--clock-watch", "",
     "Report when the show's clock stops advancing while frames keep being written - the shape a frozen recording "
     "takes. On automatically in every render; useful on a plain session because that runs at the speed of the audio "
     "rather than the encoder.", False),
    ("--until", "<seconds>",
     "Stop at this point on the show clock. Renders a slice instead of the whole thing, which is how a defect deep in "
     "a long export is reproduced without paying for the whole export.", False),
    ("--storyboard", "<path>", "Play the storyboard file at this path (`.json` or `.yaml`), as a render of a note's does.",
     False),
    ("--frame", "landscape|standard|portrait",
     "The show's frame for this run - 16:9, 4:3 or 9:16 - over the remembered one, as `--format` overrides the format. "
     "A format without that frame plays landscape. Passed to an export's render, so it renders the frame the session "
     "showed.", False),
    ("--handheld", "",
     "Run the phone shell on the desktop: the notes list and the editor, full screen in a phone's shape, no stage, no "
     "transport, nothing downloaded (`GHOST_HANDHELD=1` does the same). A phone runs it always.", False),
    ("--note", "<path>",
     "Open one note, in the workspace its components name (a voice's reading, a show of cards, the note's own panel "
     "for its words or a song) - past the notes list.", False),
    ("--deps", "",
     "Print the environment report - what ghost has installed for itself (FFmpeg, uv, Python, each feature's "
     "environment), what it uses from the machine, versions and resolved paths, and an install hint for anything of "
     "the machine's that is missing - then exit. Exits non-zero if something a feature needs is absent. Pairs with "
     "`--headless`; the same report is the Setup panel, behind the ⚙ in the bottom-right row.", False),
    ("--provision", "[all|update|KEY]",
     "Install ghost's own dependencies now, printing each step, then exit: uv, FFmpeg and Python by default, every "
     "feature's environment too with `all`, one row by its key with what it needs (`mathlib` brings Lean), or bring "
     "everything installed to its newest release with `update`. The same jobs an ordinary launch runs in the "
     "background. Exits non-zero if anything asked for could not be had. Pairs with `--headless`.", False),
    ("--from", "<seconds>",
     "With `--export`: render from this point on the show clock - the take played from there, a storyboard's entry played "
     "up to its moment - so a late fix renders only its stretch; with `--until`, the stretch's end. The exporter's \"A "
     "stretch again\" uses it and puts the stretch back into the earlier export (src/export/stitch.gd).", False),
    ("--episode-check", "<dir>",
     "Print what is wrong with a table show's episode as it stands (a step's data that does not parse, what the acts' "
     "sanitizer says, the faults of its Timeline and every cue naming nothing, each stale step), then exit - non-zero when "
     "anything is. Reads only: for an edit made in a terminal, in seconds. Pairs with `--headless`.", False),
    ("--cartoon", "<note>",
     "Run a cartoon's agents on the note at that path (next/cartoon.md), as its card's Generate does, each step waited for "
     "and said as it lands, then exit: with `--make` whatever is not made yet, or `--rig NAME`, `--paint NAME`, `--trace NAME`, `--direct`, `--land FILE` (a kept director reply checked, framed and written); "
     "`--writer` and `--model` pick who writes. Writes the puppets and sets on the library's shelves and the storyboard in "
     "the note's folder. Pairs with `--headless`.", False),
    ("--seed", "<N>",
     "Override the session seed (default derives from the audio's own content fingerprint, so the same song replays "
     "the same show).", False),
    ("--table", "",
     "Open the Table mode: a show's brief, its episodes (planned, dealt, painted and written by agents a card or a "
     "beat at a time) and the Generative voice that reads them at the table.", False),
    ("--mask-edit", "<session.json>",
     "Open the Masking editor on a session (also creates one from a video path).", False),
    ("--mask-render", "<session.json>", "Render a Masking session to video (used with `--write-movie`).", True),
    ("--export", "",
     "Marks a Movie Maker render process (set by the exporter; `Boot` shrinks the window early).", True),
    ("--export-smoke", "",
     "Check that an exported desktop app starts and can unpack its bundled Python hosts, then exit. Used by "
     "`scripts/smoke-export.sh`.", True),
    ("--export-smoke-note", "PATH",
     "With `--export-smoke`: also check that this note is recognized as a Table note.", True),
    ("--app-version", "", "Print the embedded app build version as JSON, then exit (release diagnostics).", True),
    ("--apply-update", "<target> <parent PID> <staged path> <sha256> <restart>",
     "Internal helper: after the parent exits, replace the portable executable with a verified update.", True),
    ("--update-smoke-hold", "",
     "Keep the exported app running briefly while the updater's replacement path is tested.", True),
    ("--fault-file", "<path>",
     "With `--export`: where the render says why it stopped itself - its frames no longer being drawn (a window hidden or "
     "a screen locked, on a desktop), or it came up off its virtual display - for the exporter to show instead of saving "
     "stills (`src/export/render_watch.gd`).", True),
    ("--audit-file", "<path>",
     "With `--export`: where the render keeps what the show audit finds in what it records, written as findings come and whole "
     "at its end, for the exporter's progress line and its last word (`src/export/render_audit.gd`).", True),
    ("--virtual-display", "",
     "With `--export`: the exporter put the render on a display of its own (xvfb-run); a render that came up anywhere "
     "but X11 stops itself.", True),
    ("--display-check", "",
     "With `--export`: say which display driver came up and what graphics card draws it, then exit. Run on the render's "
     "virtual display by Setup's xvfb-run row (`Exporter.display_check`).", True),
    ("--use-bake", "", "Drive `Spectrum` from the song's cached bake instead of the live analyzer.", True),
    ("--bake-file", "<path>", "Explicit spectrum-bake cache for a render (implies `--use-bake`).", True),
    ("--showcase-now", "",
     "Record the README's animation (`docs/showcase.webp`) now, stale or not, and quit; pairs with `--headless`. A "
     "development launch records it by itself when what it shows has changed (`src/app/showcase.gd`).", False),
    ("--showcase", "<work dir>",
     "Marks the README animation's Movie Maker recording (set by `Showcase`): plays the showcase note read-only and "
     "quits.", True),
    ("--bake-song", "<path>", "Export subprocess: the song to analyze.", True),
    ("--bake-out", "<path>", "Export subprocess: where to write the bake cache.", True),
]

# Godot's own flags that ghost's code reads too (a gate is run with `--script`): not ghost's.
GODOT_FLAGS = {"--script"}

# Top-level entries for the README LAYOUT block and docs/index.md, in that order.
# (name, description). A runtime folder (git-ignored, so absent from a clone) says so in its description
# and is listed without a link.
TOP_LEVEL: List[Tuple[str, str]] = [
    ("project.godot",
     "Godot 4.7 project; autoloads `Settings`, `Boot`, `Spectrum`, `Director`, `Provisioner`; `scenes/main.tscn` is "
     "the entry scene."),
    ("scenes/", "The Godot entry scene (`main.tscn`). Everything else is code-built."),
    ("src/",
     "All GDScript, in one level of folders that are a stack: a script names its own folder and the ones below. "
     "[docs/structure.md](docs/structure.md) is the stack; [docs/index.md](docs/index.md) has every script."),
    ("src/scenes/", "The visualizer scene catalog - one class per scene. See [docs/scenes.md](docs/scenes.md)."),
    ("src/formats/", "The formats - what a note is shown in. See [docs/formats.md](docs/formats.md)."),
    ("shaders/", "The GPU shaders: the Look, every Masking effect, the card table and a few scenes."),
    ("data/",
     "Data the code reads - pronunciation (CMUdict, `english.yml`), the LibriTTS speaker table, the README's "
     "animation (`showcase.json`, a storyboard) - each license beside its file."),
    ("fonts/", "Faces the media draw with: the notebook's handwriting and the card table's lettering."),
    ("hosts/",
     "The Python hosts ghost spawns, each in an environment of its own the Provisioner builds "
     "(`src/platform/deps.gd`): `voice/` the neural voice, `face/` Masking's face and body pre-passes, `capture/` the "
     "tablet's page capture. Kept out of the exported .pck."),
    ("scripts/",
     "Build and check scripts: `scripts/check.sh` runs every gate (`--gpu` adds the ones that need a real renderer), "
     "`scripts/build.sh` exports a target into `dist/`."),
    ("tests/",
     "The gates (`*_check.gd`) and probes (`*_probe.gd`), in folders that mirror `src/` (a gate lives with what it "
     "holds), and their runners and fixtures at the top; `scripts/check.sh` runs them all, and `--for` the ones a "
     "change can reach."),
    ("docs/", "Generated documentation. Regenerate with `python docs.py`; do not edit by hand."),
    ("next/",
     "Design notes and plans, one per subsystem: [notes.md](next/notes.md) is the notes refactor, step by step, and "
     "[roadmap.md](next/roadmap.md) is what comes next."),
    ("masks/", "Saved Masking sessions, one directory per source video (runtime, git-ignored)."),
    ("feedback/", "Feedback console output: `NNNN.json` + `NNNN.png` per report (runtime, git-ignored)."),
    ("dist/", "Build artifacts and the gates' logs (runtime, git-ignored)."),
    ("audio/", "Drop a `song.wav` here to bundle one (runtime, git-ignored); or use `--audio`."),
]

# Standalone pages, documented outside the registry pages: (title, repo-relative path, one
# line). One source for docs/index.md and the README's SUBSYSTEMS block.
SUBSYSTEMS: List[Tuple[str, str, str]] = [
    ("Design", "docs/design.md",
     "the rules Ghost Notes is built by: each with why, the parts that own it and what holds it."),
    ("The environment", "docs/environment.md",
     "what Ghost Notes installs itself, and the few programs that stay the machine's."),
    ("The structure", "docs/structure.md",
     "`src/` as a stack of folders: what each is, what it names, and what still points up."),
    ("CLI flags", "docs/cli.md", "every command-line flag."),
]

CAPABILITY_WHERE = {"desktop": "the desktop", "checkout": "a checkout of the repository"}
MACHINES = {
    "linux-x86_64": "Linux (x86-64)",
    "linux-arm64": "Linux (ARM)",
    "macos-arm64": "Apple silicon Macs",
    "macos-x86_64": "Intel Macs",
    "windows-x86_64": "Windows (x86-64)",
    "windows-arm64": "Windows on ARM",
}
PLATFORMS = {"linux": "Linux", "macos": "macOS", "windows": "Windows"}

AUTOGEN_HEADER = "<!-- AUTOGENERATED by docs.py - do not edit by hand -->"
