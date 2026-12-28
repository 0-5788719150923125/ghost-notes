"""The curated maps: the judgments a parser cannot make (the stack of src/, the top-level layout, the subsystems), each held
against the code at every run."""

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
# The order is held against the code at every run (`check_structure`).
FOLDERS: List[Tuple[str, str, str]] = [
    ("core", "The core",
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
     "Geometry a live part builds from: a seeded noise field (`Field`), the helpers shapes share (`Geo`), a rope hung "
     "between two points (`Rope`), paper folded back and forth (`Fanfold`), a snow crystal grown branch by branch (`Crystal`), a path that grows and forks "
     "(`Filament`), a branch in space (`Branch3D`), land raised from noise and its shadows (`Terrain`, `ShadowField`), lines of equal height (`Contour`), an invented alphabet "
     "(`GlyphSet`), the plane symmetries (`WallpaperGroup`), and the "
     "two forms a body described in `data/bodies/` is made as (`DiscBall`, `EdgedSolid`)."),
    ("scene", "Scene substrate",
     "What every scene is built on: the `GhostScene` base and its 3D sibling, the camera, framing pools, lighting, the "
     "visual layers scenes compose by key (`Layer`), and `ShowFeed` - what the show hands the parts it mounts."),
    ("layers", "Layer kinds",
     "Layer kinds: the procedures a declared scene composes by key (`Layer.REGISTRY`), each a file of its own told as rows, with what "
     "only they draw with. Adding a scene adds a declaration (`data/scenes/`) and no script."),
    ("stage", "Storyboards & stage",
     "A show written down, as data: the storyboard's spec and its field tables, and the Cast/Actions/Track stack that "
     "renders a described scene. [stage.md](stage.md) is the data spec: how one is written, its fields and the "
     "actor/verb registries."),
    ("note", "Notes",
     "The note as a file: where notes live, a document kept in step with its file, the registry of what a note can "
     "carry (`Components`), the registry of the marks a script may carry (`ScriptMarks`), and where a note's cards "
     "meet without naming each other: what each hands the note's one list of what is made for it (`PipelineSection`, "
     "`PipelineRow`), the episode one card makes (`EpisodeFeed`) and the steps the others make from it (`EpisodeStep`, "
     "`EpisodeSteps`)."),
    ("ui", "The panel kit",
     "What every note's panel is built from, and what it asks of the window it is in: a side panel that cannot outgrow "
     "the window and its \"+\", a component's card in its family's color and the chips over the cards, the "
     "cards a note's components bring (built from the registry's rows, attached and detached), the one list of what is "
     "made for a note (`PipelineCard`), the Episodes card every "
     "note has (its editor window and highlighter), rows drawn from a table of fields, two small controls, and `Shell` "
     "- the bottom-right row, room along the bottom edge, the way back to the notes. Above `note/` because it is a "
     "kit for a note's components."),
    ("voice", "Synthesis (voice)",
     "Text to narrated audio in two paths: ghost's own formant synthesizer (no models, no weights, fully inspectable, "
     "and the only path that can sing), made in-process, and local neural voices run by a subprocess host - both "
     "answered alike to the reading. Shared between them: the text front end and its normalization, the room and the "
     "buffer effects."),
    ("format", "Formats",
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
     "A note that makes its own sound: the theory and the banks a song is composed from (scales, chords, "
     "parts, patterns, instruments, kinds of section, all rows), the lyrics read from a note's words, the composer (a "
     "pure function from the `sound:` block, the words and a reference to a score), the bake that sings each line "
     "through the voice host and renders the parts through the music host (hosts/music/), the score on the one "
     "Timeline, and the Sound card - a file, or a song composed for the note."),
    ("export", "Export",
     "Rendering a session to video (bake + Movie Maker, background processes) and uploading it to YouTube. Under the "
     "workspaces: a reading and a show of cards export a take and fill in an upload, and the exporter names neither."),
    ("book", "Books and papers",
     "A note's chapters as a book: what is printed in each binding and in what order (`Book`), as an ebook (`BookEpub`) and "
     "as typeset pages (`BookTex`), all of it made in the note's folder with its cover (`BookBake`), and the Book card. The note's own words as one document (`Paper`), a Word "
     "file (`PaperWord`) and a PDF (`PaperTex`), in a style of `data/papers/`, and the Paper card."),
    ("reading", "The voice's workspaces",
     "The panels a voice runs in: the reading (script, cast, voice, stream, export), the Voice card and its Lab (who "
     "reads, a blend of readers, and the fishing game that breeds the formant voice)."),
    ("cartoon", "Cartoon",
     "A cartoon made from drawings: the card that lists its characters and sets, the rigger's tools "
     "(a drawing cut, rigged and looked at through `hosts/puppet/`), and the producer whose agents rig each character, "
     "paint each set and write the storyboard the stage plays silent."),
    ("world", "What a world is made of",
     "What any format's 3D world is made of (next/formats_as_data.md): the things in it (Props, PropRig, roles and their "
     "makes, the library), the set that stands them by role (SetPart, Layout), what is round it (the Environment's rig; "
     "its air: Effects, Drifts; its light: Lights, shafts, beams; its wind: Winds; its sound: Soundscape on Synth), the "
     "work done in it (Work, its laws and their vocabulary: WorkLaws, Motions; its members: physics, paint, pours, writing, "
     "the assembly), the screens in it, the figures that act in it, the pen's engine (PenWay) and the spine every scripted "
     "format repeats (SpinePart) - the parts a format's definition names (`FormatPart.PARTS`)."),
    ("likeness", "Likeness",
     "An actor played from their own footage: the library of actors, each built from their videos (a folder, or links "
     "fetched) - surveyed, grouped into sets by camera and look, the agent that audits them, a still of each set and a "
     "model of them from every video (their head's motion, their blinks, their mouths for each sound, their voice) - "
     "the card that makes one and puts them on a note's stage, and the format that plays them reading it: the still, "
     "its head turned and its mouth and eyes drawn from their own, through one mesh over the frame; and a voice alone, "
     "taught their speech from their recordings by the Voice training card."),
    ("masking", "Masking",
     "The video chroma-key masking editor - a second app surface inside ghost. See [masking.md](masking.md)."),
    ("agent", "Agents",
     "Every piece of writing and painting ghost asks an AI for: who writes (TextGen) and who paints (ImageGen), one "
     "queue for both (AgentJobs), the tools ghost serves an agent while it works (AgentTools), which Amazon Bedrock "
     "models an AWS account can call (BedrockCatalog), and how the Assistant's command-line tools are run."),
    ("app", "The shell",
     "The lifecycle around everything, and the one folder that names every other: main, the furniture every mode gets "
     "(Chrome), the notes list and a note's own panel, the phone shell, the authoring loop - the log, the feedback "
     "console and the Assistant - and the recorder of the README's animation, which drives the real app."),
]

# What still points up: (pattern, the fix, [(script, the script above it that it names)]), scripts as
# `folder/name`. `check_structure` holds this list to the code both ways: a script that names one above it
# and is not listed fails the check, and so does a listed pair no longer in the code. Empty: keep it empty,
# and hand a script what it reads instead (a helper moved down, a contract under both sides such as `Shell`,
# `ShowFeed`, `SoundBed`, a registry row naming its script by path).
UPWARD: List[Tuple[str, str, List[Tuple[str, str]]]] = []

# What a mounted part is handed, and never names: {script: the folders whose
# scripts read it only through what they are handed}. A scene, a format and the table are mounted by a show
# and read its seed, dials and clock through their `feed` ([ShowFeed]), never the audio engine, so a preview
# a timeline scrubs or a live show can conduct them.
HANDED: Dict[str, List[str]] = {
    "audio/spectrum": ["scene", "layers", "format", "world"],
    "show/director": ["world"],
}

# The scripts in a HANDED folder that are cards a person works, not parts a show mounts: they read the show as the panel does,
# and so does what they ask it through (`ShowAsked`).
HANDED_CARDS: List[str] = ["world/cast_rows", "reading/episodes_card",
                           "world/set_environment", "world/set_inspector", "world/set_seen", "world/show_asked",
                               "world/hands_heard",
                               "world/written_rows"]

# The functions a frame runs, by the class they are on (and every class extending it): (class, its frame functions, who calls
# them every frame). `check_hot_path` follows each into the functions of its own class it calls. `Node`'s row is every class's
# but a panel's or a window's (their `_process` polls what they show).
FRAME_HOOKS: List[Tuple[str, Tuple[str, ...], str]] = [
    ("Node", ("_process", "_physics_process"), "the engine"),
    ("Format", ("advance", "part_pose"), "Director._process"),
    ("FormatPart", ("before_advance", "advance", "after_advance", "pose"), "Format.advance and Format.part_pose"),
    ("GhostScene", ("update", "tick", "_draw"), "Director._tick_animation; a scene draws again every frame"),
    ("Layer.Base", ("update", "draw"), "GhostScene.update_layers and draw_layers"),
    ("Work", ("tick",), "WorkPart.tick, from EpisodeSetPart.advance and WorkPart.pose"),
    ("WorkMember", ("work_tick", "work_tick_after", "work_pose_part"), "Work.tick"),
    ("WorkPart", ("tick", "waits", "heard"), "EpisodeSetPart.advance"),
    ("DealtPart", ("pose_dealt",), "EpisodeSetPart.advance"),
    ("CameraFollow", ("step",), "AttentionPart and FlatCameraPart as they advance"),
    ("ModBank", ("advance",), "GhostScene.tick, Lighting.update"),
    ("Lighting", ("update",), "a scene's update"),
    ("Flow2D", ("advance",), "the layers' update"),
    ("EnvironmentRig", ("tick",), "EnvironmentPart.advance"),
    ("Effects.Air", ("tick",), "EnvironmentRig.tick, WorkAir.work_tick_after, EpisodeSetPart._tick_air"),
    ("Drifts", ("tick",), "Effects.Air.tick"),
    ("SetLight", ("tick", "tick_props"), "EpisodeSetPart.advance"),
    ("DeskLight", ("tick",), "TopPart"),
    ("Synth", ("tick",), "WorkSounds.tick, SynthPart.after_advance"),
    ("SynthPlayer", ("tick",), "Synth.tick"),
    ("ContactSounds", ("tick",), "HandsPart.advance"),
    ("WorkSounds", ("tick",), "WorkPart.heard"),
    ("SignalScope", ("tick",), "Tuned.drawn, from FacePlaysPart.pose"),
    ("Waterfall", ("tick",), "Tuned.drawn, from FacePlaysPart.pose"),
    ("PropRig", ("pose",), "Format.part_frame (each thing of the set by what the parts feed it), FacePlaysPart.pose"),
    ("Rides", ("posed",), "RidePart.tick"),
    ("Cast.Actor", ("update",), "the stage scene's update"),
    ("Actions.Action", ("apply",), "the stage scene's update"),
    ("Track", ("advance",), "the stage scene's update"),
    ("HarmonicSignature", ("update",), "Spectrum._process"),
    ("ReadingStream", ("tick",), "ReadingPanel._process"),
    ("ReadingAudition", ("tick",), "ReadingPanel._process"),
    ("StageGovernor", ("step",), "main._process"),
    ("StageFit", ("step",), "main._process"),
    ("Subtitles", ("_process",), "the engine: the words follow the show"),
    ("MaskEditor", ("_apply_frame_state", "_apply_main_fade"), "MaskEditor._process, each frame a clip plays"),
]

# What a frame still works out by name (`check_hot_path`): (`folder/script.function`, how many, what it reads), each found by
# the frame functions FRAME_HOOKS names. The list only shrinks - a count only lower, a function typed is deleted, and a new one is
# never added: read a typed field or a packed array built once from the data instead.
HOT_PATH: List[Tuple[str, int, str]] = [
    ('format/format._hand_words', 1, 'advance > "words"'),
    ('music/song_bake._start_host', 1, '_process > "ffmpeg"'),
    ("reading/reading_stream._pump_fx", 1, "tick > func"),
    ('show/subtitles.word_at', 2, '_process > _presence_target > "t0", "t1"'),
    ('stage/actions.Arrive._right', 1, 'apply > num("upright")'),
    ('stage/actions.Blink.apply', 1, ' > num("duration")'),
    ('stage/actions.Emerge.apply', 1, ' > num("rise")'),
    ('stage/actions.Flash.apply', 1, ' > num("hue")'),
    ('stage/actions.Hop.apply', 1, ' > num("height")'),
    ('stage/actions.Move.apply', 2, ' > num("arc"), num("weave")'),
    ('stage/actions.SetParam.apply', 1, ' > num("value")'),
    ('stage/actions.Shake.apply', 1, ' > num("amount")'),
    ('stage/actions.Talk.apply', 1, ' > num("loud")'),
    ('world/work._ray', 3, 'tick > value > _eval > _pose > _press > _surface_under > "position", "normal", "face_index"'),
    ('world/work._surface_under', 2, 'tick > value > _eval > _pose > _press > "face", "position"'),
    ('world/work_assembly._held_up', 1, 'work_tick > tick > _tick_recorded > "id"'),
    ('world/work_assembly._land_next', 1, 'work_tick > tick > _pump > "rest"'),
    ('world/work_assembly._take_stretch', 3, 'work_tick > tick > _pump > "steps", "k", "to"'),
    ('world/work_paint.at_mm', 2,
        'work_tick_after > tick > _tick_tool > _hold_in > _held_in > _surface_hold_pv > _surface_hold_at > _spray_hold > "position", "normal"'),
    ('world/work_physics._draw_drops', 1, 'work_tick > tick > "drops"'),
    ('world/work_physics._draw_liquids', 4, 'work_tick_after > draw_liquids > "surf", "at", "r", ...'),
    ('world/work_physics._draw_particles', 8, 'work_tick > tick > "x", "r", "alive", ...'),
    ('world/work_physics._draw_pieces', 1, 'work_tick > tick > "cut"'),
    ('world/work_physics._draw_streams', 4, 'work_tick > tick > "streams", "color", "pts", ...'),
    ('world/work_physics._frame_rank', 2, 'work_pose_part > pose_of > "wk", "rpn"'),
    ('world/work_physics._outran_ch', 2, 'work_pose_part > _outran > "s1", "s0"'),
    ('world/work_physics.bend_of', 1, 'work_pose_part > "bo"'),
    ('world/work_physics._pose_in', 3, 'work_pose_part > pose_of > "rp", "bp", "bi"'),
    ('world/work_physics._whole_in', 1, 'work_pose_part > whole > "bi"'),
]

# What compiles before anything shows: Godot compiles a script with every script it names by class or preload, so a
# launch compiles the closure of the autoloads and what it builds, and its lines stand for its time. (the launch, the
# scripts it builds besides the autoloads). docs/structure.md reports each launch's size; nothing fails on it.
BOOT: List[Tuple[str, Tuple[str, ...]]] = [
    ("the phone shell", ("app/main", "app/phone_shell")),
    ("the desktop's notes list", ("app/main", "app/chrome", "app/notes_list", "app/showcase", "app/auto_docs")),
]

# (flag, argument placeholder, description, internal). Internal flags are passed between ghost's own
# processes (exporter -> render, editor -> render). Held against the flags the code reads (`flags_read`) both ways.
CLI_FLAGS: List[Tuple[str, str, str, bool]] = [
    ("--audio", "<path>",
     "Load this song (`.wav` / `.mp3` / `.ogg` / `.flac`; FLAC is transcoded via ffmpeg) and start straight on it, "
     "past the notes list.", False),
    ("--successor", "<folder>",
     "Get ready out of sight and take the running app's place, spoken with by files in this folder (`Successor` starts it).",
         False),
    ("--stage", "", "Build, play and draw the show the running app has open, out of sight, and send it the picture "
     "(`StageFront` starts it, `StageMain` is it).", True),
    ("--keeps-nothing", "", "Beside `--stage`: a test started it, so it keeps nothing it makes.", True),
    ("--scene", "<name|N>", "Pin one scene for authoring (by script-name substring or registry index).", False),
    ("--format", "<name>",
     "What the show is carried on for this run: `full` (one scene filling the frame) or `comic` (a comic page). "
     "Overrides the remembered setting; see [formats.md](formats.md).", False),
    ("--filter", "<k=v,...>",
     "The look over the whole picture for this run - `--filter monochrome=1,static=0.3`, or `--filter none`. Overrides "
     "the remembered set; see [filters.md](filters.md).", False),
    ("--world-look", "<k=v,...>",
     "What a 3D world is drawn in for this run - `--world-look contours=0.5,hatching=0.5,ink=#101020,flare=0.4`. Overrides "
     "the remembered one, as `--filter` does.", False),
    ("--camera-profile", "<k=v,...>",
     "The lens a 3D show is seen through for this run - `--camera-profile tilt_shift=0.7,macro=0`. Overrides the "
     "remembered one, as `--world-look` does.", False),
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
    ("--ghost-visit", "",
     "The home screen's ghost drops in on the first show played, a few seconds in: to see a visit without waiting for one.",
         False),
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
    ("--bring-home", "<note or folder>",
     "Copy a note kept outside Ghost Notes' folder, or every listed note of a folder, into it: the note, the briefs beside it, what "
     "was made for it, its place in the list and its history - then exit. The files there were are left as they are. Pairs with "
     "`--headless`; close the app first. Exits non-zero if any was left where it is (src/app/note_home.gd).", False),
    ("--from", "<seconds>",
     "With `--export`: render from this point on the show clock - the take played from there, a storyboard's entry played "
     "up to its moment - so a late fix renders only its stretch; with `--until`, the stretch's end. The exporter's \"A "
     "stretch again\" uses it and puts the stretch back into the earlier export (src/export/stitch.gd).", False),
    ("--episode-check", "<dir>",
     "Print what is wrong with a table show's episode as it stands (a step's data that does not parse, what the acts' "
     "sanitizer says, the faults of its Timeline and every cue naming nothing, each stale step), then exit - non-zero when "
     "anything is. Reads only: for an edit made in a terminal, in seconds. Pairs with `--headless`.", False),
    ("--world", "<code>",
     "Draw a whole world from its code, with no agent, and play it: twelve letters and digits, as a release says it. A "
     "kind of `data/worlds/` here, or `any`, draws one nobody has seen, or the one the words of `--seed` stand for. The same build draws the same world on every machine. It is written to `--out` "
     "(`user://worlds/CODE`), `--seconds` long, in `--frame`, and what was drawn and refused is said. With `--headless` it is "
     "written and not played, and exits non-zero where nothing the number draws holds; scripts/film_world.py films it.", False),
    ("--place", "",
     "With `--world`: its place and what was drawn alone, with no sound and nothing played - what the app asks for, to make a note "
     "of it.", False),
    ("--graphics", "<column or row=value,...>",
     "With `--export`: how finely this one render is drawn, over the Graphics menu's choices - `live` or `export`, a column, "
     "and any of its rows (`supersample=1.0,detail=3`). For a machine with no graphics card.", False),
    ("--cartoon", "<note>",
     "Run a cartoon's agents on the note at that path, as its card's Generate does, each step waited for "
     "and said as it lands, then exit: with `--make` whatever is not made yet, or `--rig NAME`, `--paint NAME`, `--trace NAME`, `--direct`, `--land FILE` (a kept director reply checked, framed and written); "
     "`--writer` and `--model` pick who writes. Writes the puppets and sets on the library's shelves and the storyboard in "
     "the note's folder. Pairs with `--headless`.", False),
    ("--poses", "<name>",
     "Paint a character's key poses (src/world/pose_tool.gd, PoseMaker): a stand-in fitted to its build drawn in each pose on "
     "the graphics card as guides, the note's painter painting the character over them and its head four times, then the "
     "cut into `poses/` in its puppet's folder. A sheet already painted is kept. Runs with a display (xvfb-run), never "
     "`--headless`, save to cut again what is painted.", False),
    ("--poses-again", "<name>",
     "As `--poses`, painting every sheet anew.", False),
    ("--guides-only", "",
     "With `--poses`, draw the guides and stop, painting nothing.", False),
    ("--mouths", "",
     "With `--poses`, the poses the bank has already, cut again with a sheet of its mouths and shut eyes painted on each view's "
     "head where it lacks one (PoseMaker.mouths_lack).", False),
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
     "With `--audit-run`: where the run keeps what the show audit finds, written as it goes and whole at its end "
     "(`src/export/render_audit.gd`). An export audits nothing.", True),
    ("--audit-onto", "<path>",
     "With `--audit-run`: the findings of the audit it goes on from, kept up to `--audit-from` (`src/export/audit_reuse.gd`).",
         True),
    ("--audit-from", "<seconds>",
     "With `--audit-onto`: the moment it goes on from, where everything must stand as that audit had it.", True),
    ("--audit-run", "",
     "With `--export`: an audit run - the render headless with nothing recorded, its clock counted from frames as fast as "
     "they come and the player never started, its show audited into `--audit-file` (`src/export/audit_steps.gd`).", True),
    ("--bake-from", "<path>",
     "With `--use-bake`: the file whose spectrum cache is read or kept, where the render plays a copy of it (an audit run).",
     True),
    ("--virtual-display", "",
     "With `--export`: the exporter put the render on a display of its own (xvfb-run); a render that came up anywhere "
     "but X11 stops itself.", True),
    ("--wide-sides", "",
     "With `--export` of a portrait show into a wide window: the picture stands in the middle, and the ghost of what lies "
     "past its sides fills the black beside it (`src/show/ghost_sides.gd`, `src/show/ghost_eye.gd`).", True),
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
    ("--stills-now", "",
     "Take every picture of the papers in `research/` again now, changed or not, and quit; pairs with `--headless`. A development "
     "launch takes by itself those of new episodes and of shows that changed (`src/app/portfolio_keeper.gd`).", False),
    ("--still", "<work dir>",
     "Marks the process that takes one picture of one episode for a paper (set by `PortfolioKeeper`; `src/app/still_taker.gd`).",
         True),
    ("--write-defaults", "",
     "Write what a note holds where it says nothing (`data/defaults.yaml`) from the code's own defaults, where it differs, and "
     "quit (`src/app/note_defaults.gd`). A development launch runs it by itself (`src/app/auto_docs.gd`).", False),
    ("--rewrite-notes", "[path ...]",
     "Write the notes named, else every note listed, once as a note keeps them now - each thing one entry, "
     "only what differs - what each was kept in its history first, and quit (`src/app/note_rewrite.gd`).",
     False),
    ("--rewrite-props", "",
     "Write every prop file in the library once as a prop is kept now - a folder of its versions - each read back before its "
     "file is moved aside to the library's `rewritten/things/`, and quit (`src/app/prop_rewrite.gd`).", False),
    ("--bake-song", "<path>", "Export subprocess: the song to analyze.", True),
    ("--bake-out", "<path>", "Export subprocess: where to write the bake cache.", True),
]

# Godot's own flags that ghost's code reads too (a test is run with `--script`): not ghost's.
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
    ("src/layers/", "The layer kinds a scene is declared on. See [docs/scenes.md](docs/scenes.md)."),
    ("src/format/", "The formats - what a note is shown in. See [docs/formats.md](docs/formats.md)."),
    ("shaders/", "The GPU shaders: the Look, every Masking effect, the card table and a few scenes."),
    ("data/",
     "Data the code reads - formats, sets, figures, sounds and settings as rows, pronunciation (CMUdict, `english.yml`), the LibriTTS speaker table, the README's "
     "animation (`showcase.json`, a storyboard) - each license beside its file."),
    ("data/fonts/", "The faces words are set and written in, each with its license beside it."),
    ("hosts/",
     "The Python hosts ghost spawns, each in an environment of its own the Provisioner builds "
     "(`src/platform/deps.gd`): `voice/` the neural voice, `face/` Masking's face and body pre-passes, `capture/` the "
     "tablet's page capture. Kept out of the exported .pck."),
    ("scripts/",
     "Build and check scripts: `scripts/check.sh` runs every test (`--gpu` adds the ones that need a real renderer), "
     "`scripts/build.sh` exports a target into `dist/`."),
    ("tests/",
     "The tests (`*_check.gd`) and probes (`*_probe.gd`), in folders that mirror `src/` (a test lives with what it "
     "holds), and their runners and fixtures at the top; `scripts/check.sh` runs them all, and `--for` the ones a "
     "change can reach."),
    ("rules/",
        "Every word an agent is told, in Markdown: what each writer, painter and designer is asked, and its tools' words."),
    ("docs.py", "Writes `docs/` and this README's lists from the code; `--check` says what is wrong and writes nothing."),
    ("export_presets.cfg", "The builds `scripts/build.sh` makes: Linux, Windows, macOS and Android, and what each carries."),
    ("docs/", "Generated documentation. Regenerate with `python docs.py`; do not edit by hand."),
    ("next/",
     "Where Ghost Notes is going: [roadmap.md](next/roadmap.md), one line a part, and a note for each piece of work still "
     "under way."),
    ("masks/", "Saved Masking sessions, one directory per source video (runtime, git-ignored)."),
    ("feedback/", "Feedback console output: `NNNN.json` + `NNNN.png` per report (runtime, git-ignored)."),
    ("dist/", "Build artifacts and the tests' logs (runtime, git-ignored)."),
    ("audio/", "Drop a `song.wav` here to bundle one (runtime, git-ignored); or use `--audio`."),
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
