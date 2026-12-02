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
# The order is held against the code at every run (`check_structure`); next/structure.md is why.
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
     "between two points (`Rope`) and paper folded back and forth (`Fanfold`)."),
    ("legacy/geometry", "Generative form (legacy)",
     "The early scenes' own generators, kept until replaced by geometric parts styled as data: crystals, contours, "
     "branches, glyphs, wallpaper groups, terrain and its shadows, and the storyboard's eye and prism bodies."),
    ("scene", "Scene substrate",
     "What every scene is built on: the `GhostScene` base and its 3D sibling, the camera, framing pools, lighting, the "
     "visual layers scenes compose by key (`Layer`), and `ShowFeed` - what the show hands the parts it mounts."),
    ("stage", "Storyboards & stage",
     "A show written down, as data: the storyboard's spec and its field tables, and the Cast/Actions/Track stack that "
     "renders a described scene. [stage.md](stage.md) is the data spec: how one is written, its fields and the "
     "actor/verb registries."),
    ("legacy/scenes", "Scenes (legacy)",
     "The visualizer's scenes, bespoke code to be replaced by data: the catalog, one scene a file. Cataloged in [scenes.md](scenes.md), each from its own doc comment."),
    ("agent", "Agents",
     "Every piece of writing and painting ghost asks an AI for: who writes (TextGen) and who paints (ImageGen), one "
     "queue for both (AgentJobs), the tools ghost serves an agent while it works (AgentTools), which Amazon Bedrock "
     "models an AWS account can call (BedrockCatalog), and how the Assistant's command-line tools are run."),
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
     "made for a note (`PipelineCard`), the Script card every "
     "note has (its editor window and highlighter), rows drawn from a table of fields, two small controls, and `Shell` "
     "- the bottom-right row, room along the bottom edge, the way back to the notes. Above `note/` because it is a "
     "kit for a note's components."),
    ("voice", "Synthesis (voice)",
     "Text to narrated audio in two paths: ghost's own formant synthesizer (no models, no weights, fully inspectable, "
     "and the only path that can sing), made in-process, and local neural voices run by a subprocess host - both "
     "answered alike to the reading. Shared between them: the text front end and its normalization, the room and the "
     "buffer effects. Design: next/voice.md."),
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
     "What any format's 3D world is made of (next/formats_as_data.md): the things in it "
     "(Props, PropRig, roles and their makes, the library), the set that stands them by role (SetPart), a desk and the page a "
     "pen writes on it (DeskPart, PagePart, PenPart; the grammars a pen writes by, a lesson's and a letter's), a pop-up book's "
     "pieces (PopupPart), what is round it "
     "(the Environment's rig, its air: Effects, Drifts; its light: Lights, shafts, beams; its wind: Winds; its sound: "
     "Soundscape), the work done in it (Work, its laws and their vocabulary: WorkLaws, Motions; its members: physics, paint, "
     "pours, writing, the assembly, a game), and cards dealt on a table (CardsPart: the deck and its shuffle, the faces, the "
     "spread's places, the box) - the parts a format's "
     "definition names (`FormatPart.PARTS`)."),
    ("table_show", "The table's show",
     "A show at a table nobody writes: a show's brief, its episodes - each planned, dealt, painted and written by "
     "agents a card or a beat of work at a time, kept on disk step by step - the set dresser that builds the table and "
     "the puppeteer that works what stands on it, and the solver that works a problem the plan fixes with work a "
     "computer checks (a Lean proof, a sandboxed computation). The rules are every show's; the brief says what is done "
     "there - cards read (tarot, baseball or trading cards, a card game's deck, flashcards, recipe cards, listed or "
     "left to each episode's producer), things made, a problem worked, or any of them - and an episode written at the desk, "
     "its acts the desk's pen's (EpisodeDeskPart). Design: next/cards.md, next/table_work.md, next/desk.md."),
    ("row", "Parts' rows",
     "What a format's parts show on its cards, keyed by the format: its things to choose, design and place (the set's), its acts and "
     "their sounds (the hands'), its head's phrases, the Letter's own rows (its sketches, the letter as the voice says it), the "
     "desk's and the pop-up book's - and the agents that design for them (the pop-up book's paper engineer, its tools and the "
     "studio that photographs a spread for it). Above the table's show, whose episodes the desk's rows look at."),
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
    "audio/spectrum": ["scene", "legacy/scenes", "format", "world"],
    "show/director": ["world"],
}

# The functions a frame runs, by the class they are on (and every class extending it): (class, its frame functions, who calls
# them every frame). `check_hot_path` follows each into the functions of its own class it calls. `Node`'s row is every class's
# but a panel's or a window's (their `_process` polls what they show).
FRAME_HOOKS: List[Tuple[str, Tuple[str, ...], str]] = [
    ("Node", ("_process", "_physics_process"), "the engine"),
    ("Format", ("advance", "part_pose"), "Director._process"),
    ("FormatPart", ("before_advance", "advance", "after_advance", "pose"), "Format.advance and Format.part_pose"),
    ("GhostScene", ("update", "tick", "_draw"), "Director._tick_animation; a scene draws again every frame"),
    ("Layer.Base", ("update", "draw"), "GhostScene.update_layers and draw_layers"),
    ("Work", ("tick",), "WorkPart.tick, from CardsPart.advance and WorkPart.pose"),
    ("WorkMember", ("work_tick", "work_tick_after", "work_pose_part"), "Work.tick"),
    ("WorkPart", ("tick", "waits", "heard"), "CardsPart.advance"),
    ("CameraFollow", ("step",), "AttentionPart and PageCameraPart as they advance"),
    ("ModBank", ("advance",), "GhostScene.tick, Lighting.update"),
    ("Lighting", ("update",), "a scene's update"),
    ("Flow2D", ("advance",), "the layers' update"),
    ("EnvironmentRig", ("tick",), "EnvironmentPart.advance"),
    ("Effects.Air", ("tick",), "EnvironmentRig.tick, WorkAir.work_tick_after, CardsPart._tick_air"),
    ("Drifts", ("tick",), "Effects.Air.tick"),
    ("SetLight", ("tick", "tick_props"), "CardsPart.advance"),
    ("DeskLight", ("tick",), "DeskPart.after_advance, BrowsingPart, PopupPart"),
    ("Synth", ("tick",), "WorkSounds.tick, DispatchPart.after_advance"),
    ("SynthPlayer", ("tick",), "Synth.tick"),
    ("ContactSounds", ("tick",), "HandsPart.advance"),
    ("WorkSounds", ("tick",), "WorkPart.heard"),
    ("Oscilloscope", ("tick",), "ReceiverPart.tick, from its pose"),
    ("SdrWaterfall", ("tick",), "ReceiverPart.tick, from its pose"),
    ("PropRig", ("pose",), "DispatchSet.pose, PhonesPart.pose"),
    ("DispatchSet", ("pose",), "DispatchPart"),
    ("Rides", ("posed",), "RidePart.tick"),
    ("Cast.Actor", ("update",), "the stage scene's update"),
    ("Actions.Action", ("apply",), "the stage scene's update"),
    ("Track", ("advance",), "the stage scene's update"),
    ("HarmonicSignature", ("update",), "Spectrum._process"),
    ("ReadingStream", ("tick",), "ReadingPanel._process"),
    ("ReadingAudition", ("tick",), "ReadingPanel._process"),
    ("StageGovernor", ("step",), "main._process"),
    ("Subtitles", ("_process",), "the engine: the words follow the show"),
    ("MaskEditor", ("_apply_frame_state", "_apply_main_fade"), "MaskEditor._process, each frame a clip plays"),
]

# What a frame still works out by name (`check_hot_path`): (`folder/script.function`, how many, what it reads), each found by
# the frame functions FRAME_HOOKS names. The list only shrinks - a count only lower, a function typed is deleted, and a new one is
# never added: read a typed field or a packed array built once from the data instead.
HOT_PATH: List[Tuple[str, int, str]] = [
    ('audio/spectrum._fill_bands', 5, '_process > _smooth_named("bass"), _smooth_named("low_mid"), _smooth_named("mid"), ...'),
    ("audio/spectrum._hear", 1, "_process > bind"),
    ('audio/spectrum._known_frame', 4, '_process > "beats", "bar", "beat", ...'),
    ("export/title_screen._catch", 1, "_process > bind"),
    ('export/title_screen._landed', 2, '_process > "task", "task"'),
    ('format/format._hand_words', 1, 'advance > "words"'),
    ('format/format._take_document', 3, 'advance > "document", "parts", "format"'),
    ('format/format.now', 2, 'advance > "now", "now"'),
    ('likeness/likeness._take_voice', 2, 'advance > "phones", "phones"'),
    ('masking/mask_editor._apply_frame_state', 57, ' > "main_fx", "inset_show", "inset_fx", ...'),
    ('masking/mask_editor._apply_main_fade', 5, ' > "offset", "clip_out", "clip_in", ...'),
    ('masking/mask_editor._umb_read_layer', 14, '_apply_frame_state > "fx_scale", "fx_x", "fx_y", ...'),
    ('motion/camera_follow._advance', 4, 'step > "settle", "long", "ease_in", ...'),
    ('motion/camera_follow._pace_by', 1, 'step > _advance > "top_speed"'),
    ('motion/camera_follow.quicken', 3, 'step > _advance > _pace_by > "long_from", "long_full", "long"'),
    ("motion/camera_follow.step", 1, " > func"),
    ('music/song_bake._process', 4, ' > "pid", "dest", "log", ...'),
    ('music/song_bake._start_host', 4, '_process > "size", "phase", "phase", ...'),
    ('music/song_stream._ask', 2, '_process > "length", "at"'),
    ('music/song_stream._buffer', 2, '_process > "frames", "length"'),
    ('music/song_stream._landed', 4, '_process > "task", "seq", "seq", ...'),
    ('music/song_stream._phrase_length', 4, '_process > _sing > "words", "notes", "t", ...'),
    ('music/song_stream._process', 2, ' > "length", "length"'),
    ('music/song_stream._push', 6, '_process > "at", "frames", "started", ...'),
    ('music/song_stream._say_waiting', 1, '_process > _buffer > "text"'),
    ('music/song_stream._segment', 1, '_process > position > "at"'),
    ('music/song_stream._sing', 20, '_process > "phrase", "at", "phrase", ...'),
    ('music/song_stream._start_host', 4, '_process > "size", "pid", "stdio", ...'),
    ('music/song_stream._unready', 5, '_process > _buffer > _say_waiting > "phrase", "at", "id", ...'),
    ('music/song_stream.position', 2, '_process > "t0", "at"'),
    ('platform/provisioner._process', 1, ' > "beat"'),
    ('reading/reading_audition._ask_ahead', 1, 'tick > "out"'),
    ('reading/reading_stream._buffered_seconds', 1, 'tick > _pump > "n"'),
    ('reading/reading_stream._drain_ready', 6, 'tick > _landed > "index", "index", "pcm", ...'),
    ('reading/reading_stream._fx_admit', 7, 'tick > _pump_fx > "at", "speaker", "speaker", ...'),
    ('reading/reading_stream._landed', 1, 'tick > "task"'),
    ('reading/reading_stream._open_environment', 3, 'tick > _tick_environment > "key", "make", "make"'),
    ('reading/reading_stream._pump', 5, 'tick > "speaker", "out", "sample_rate", ...'),
    ("reading/reading_stream._pump_fx", 1, "tick > func"),
    ('reading/reading_stream._ready_seconds', 1, 'tick > _pump > "pcm"'),
    ('reading/reading_stream._tick_environment', 1, 'tick > "key"'),
    ('scene/layer.Aurora.draw', 2, ' > num("hue"), num("sat")'),
    ('scene/layer.Bed.draw', 2, ' > num("sat"), num("val")'),
    ('scene/layer.Bubbles._spawn', 1, 'update > num("rise")'),
    ('scene/layer.Bubbles.draw', 1, ' > num("hue")'),
    ('scene/layer.Clouds.draw', 4, ' > num("hue"), num("sat"), num("val"), ...'),
    ('scene/layer.Dust.draw', 4, ' > flag("shaft"), num("shaft_x"), num("hue"), ...'),
    ('scene/layer.Dust.update', 3, ' > num("speed"), num("jitter"), num("drift")'),
    ('scene/layer.Embers.update', 3, ' > num("speed"), num("jitter"), num("lift")'),
    ('scene/layer.Fireflies.draw', 2, ' > num("hue"), flag("real_light")'),
    ('scene/layer.Fireflies.update', 2, ' > num("speed"), num("jitter")'),
    ('scene/layer.Flare.draw', 2, ' > num("hue"), num("fisheye")'),
    ('scene/layer.Fog.draw', 3, ' > num("hue"), num("sat"), num("alpha")'),
    ('scene/layer.Fog.update', 1, ' > flag("swirl")'),
    ('scene/layer.Petals.draw', 2, ' > num("hue"), num("sat")'),
    ('scene/layer.Petals.update', 1, ' > num("fall")'),
    ('scene/layer.Rain.draw', 3, ' > num("hue"), num("sat"), num("width")'),
    ('scene/layer.Rain.update', 4, ' > num("slant"), num("density_floor"), num("density_gain"), ...'),
    ('scene/layer.Rays.draw', 1, ' > num("hue")'),
    ('scene/layer.Snow.draw', 2, ' > num("hue"), num("sat")'),
    ('scene/layer.Snow.update', 3, ' > num("density_floor"), num("density_gain"), num("fall")'),
    ('scene/layer.Vapor._push_uniforms', 3, 'update > num("sat"), num("val"), num("sat")'),
    ('scene/layer.Veil.draw', 6, ' > num("floor"), num("gain"), num("max"), ...'),
    ("scene/layer.Volumetric._relight", 1, "update > func"),
    ('scene/layer.Volumetric.draw', 2, ' > num("hue"), func'),
    ('show/director._drive_stinger', 1, '_process > _tick_schedule > "view"'),
    ('show/director._should_change', 2, '_process > _tick_schedule > "hold", "hold"'),
    ('show/director._trigger_fires', 1, '_process > _tick_schedule > _should_change > "trigger"'),
    ('show/subtitles._process', 1, ' > "current"'),
    ('show/subtitles.word_at', 2, '_process > _presence_target > "t0", "t1"'),
    ('show/subtitles.word_captioned', 1, '_process > _presence_target > "sentence"'),
    ('stage/actions.Arrive._right', 1, 'apply > num("upright")'),
    ('stage/actions.Blink.apply', 1, ' > num("duration")'),
    ('stage/actions.Burst.apply', 1, ' > "replaces"'),
    ('stage/actions.Crystallize.apply', 4, ' > "into", "focus", "focus_age", ...'),
    ('stage/actions.Emerge.apply', 1, ' > num("rise")'),
    ('stage/actions.Flash.apply', 1, ' > num("hue")'),
    ('stage/actions.Fly.apply', 2, ' > "travel", "travel"'),
    ('stage/actions.Form.apply', 3, ' > "form", "e", "rate"'),
    ('stage/actions.Gather.apply', 1, ' > "gather"'),
    ('stage/actions.HelixSplit.apply', 1, ' > "split_k"'),
    ('stage/actions.HoldStill.apply', 1, ' > "still"'),
    ('stage/actions.Hop.apply', 1, ' > num("height")'),
    ('stage/actions.LaneJump.apply', 1, ' > "lane"'),
    ('stage/actions.Lock.apply', 2, ' > "lock_to", "to"'),
    ('stage/actions.Look.apply', 3, ' > "focus", "focus_age", "div"'),
    ('stage/actions.Move.apply', 2, ' > num("arc"), num("weave")'),
    ('stage/actions.Pose.apply', 1, ' > "pose"'),
    ('stage/actions.Pulse.apply', 1, ' > "pulse"'),
    ('stage/actions.Ramp.apply', 1, ' > "param"'),
    ('stage/actions.SetParam.apply', 2, ' > num("value"), "param"'),
    ('stage/actions.Shake.apply', 2, ' > num("amount"), "shake"'),
    ('stage/actions.Specialize.apply', 5, ' > "pulse", "pulse", "pulse", ...'),
    ('stage/actions.Split._apply_clone', 5, 'apply > "into", "tremble", "tremble", ...'),
    ('stage/actions.Split.apply', 13, ' > "into", "tremble", "tremble", ...'),
    ('stage/actions.Sprout.apply', 3, ' > "vine", "focus", "focus_age"'),
    ('stage/actions.Strike.apply', 1, ' > "at"'),
    ('stage/actions.Talk.apply', 1, ' > num("loud")'),
    ('stage/actions.Tremble.apply', 1, ' > "tremble"'),
    ('stage/cast.EyeActor.update', 8, ' > "tremble", "focus", "focus", ...'),
    ('stage/cast.PrismActor.update', 2, ' > "tremble", "still"'),
    ('stage/cast.PuppetActor._body', 2, 'update > "facing", "faces"'),
    ('stage/cast.PuppetActor.update', 6, ' > "tremble", "shake", "depth", ...'),
    ('stage/cast.SwarmActor.update', 1, ' > "split_k"'),
    ('timeline/note_storyboard._process', 2, ' > "entry", "elapsed"'),
    ('timeline/note_storyboard._take_to_show', 1, '_process > "board"'),
    ('timeline/note_storyboard.plan', 1, '_process > _take_to_show > "sequence"'),
    ('timeline/note_storyboard.write', 1, '_process > _save > "sequence"'),
    ('voice/voice_host._pump_here', 1, '_process > "task"'),
    ('voice/voice_host._spawn_host', 3, '_process > _wait_for_env > "pid", "stdio", "stderr"'),
    ('voice/voice_host._wait_for_env', 3, '_process > "running", "error", "error"'),
    ('world/attention_part.at', 9, 'advance > tick > setting("home_after"), "t0", "t1", ...'),
    ('world/attention_part.tick', 4, 'advance > "aim", "eye", "fov", ...'),
    ('world/body_surface._roll_of', 2, 'work_tick > sway > "shakes", "roll"'),
    ('world/body_surface.bases', 2, 'work_tick > sway > "rigs", "shakes"'),
    ('world/body_surface.sway', 1, 'work_tick > "rigs"'),
    ('world/body_surface.work_tick', 3, ' > "geo", "things", "shake"'),
    ('world/book_framing._arc', 3, 'advance > _frame > "words", "layout", "frac"'),
    ('world/book_framing._camera_word', 3, 'advance > _frame > "layout", "sub", "t0"'),
    ('world/book_framing._frame', 2, 'advance > "rect", "page"'),
    ('world/book_page._highlight_for', 4, 'advance > _refresh_pages > _refresh_pages_own > "words", "layout", "frac", ...'),
    ('world/book_page._page_pad', 1, 'advance > _refresh_pages > _refresh_pages_own > _answer("book_page_pad")'),
    ('world/book_page._page_pad_top', 1, 'advance > _refresh_pages > _refresh_pages_own > _answer("book_page_pad_top")'),
    ('world/book_page._page_state', 1, 'advance > _refresh_pages > _refresh_pages_own > _answer("book_page_state")'),
    ('world/book_page._refresh_pages', 1, 'advance > _answer("book_refresh_pages")'),
    ('world/book_pages._extend_map', 3, 'advance > "norm", "text", "t1"'),
    ('world/bound_book._fade_out', 1, 'advance > _answer("book_fade_out")'),
    ('world/bound_book._leaf_bend', 1, 'advance > _place_leaves > _place_leaves_own > _answer("book_leaf_bend")'),
    ('world/bound_book._leaf_bend_own', 1, 'advance > _place_leaves > _place_leaves_own > _leaf_bend > setting("boards")'),
    ('world/bound_book._open_now', 1, 'advance > _place_leaves > _place_leaves_own > _answer("book_open_now")'),
    ('world/bound_book._open_now_own', 1, 'advance > _place_leaves > _place_leaves_own > _open_now > setting("opens")'),
    ('world/bound_book._place_leaves', 1, 'advance > _answer("book_place_leaves")'),
    ('world/bound_book._refresh_cover', 1, 'advance > "key"'),
    ('world/bound_book._spread_of_word', 1, 'advance > _tick_turn > "page"'),
    ('world/bound_book._spread_wanted', 1, 'advance > _tick_turn > _answer("book_spread_wanted")'),
    ('world/bound_book._tick_turn', 3, 'advance > "layout", "sub", "t0"'),
    ('world/bound_book._turn_lead', 1, 'advance > _tick_turn > _answer("book_turn_lead")'),
    ('world/bound_book._turn_ready', 1, 'advance > _tick_turn > _answer("book_turn_ready")'),
    ('world/browsing_part._arc', 2, 'advance > _frame_camera > "si", "frac"'),
    ('world/browsing_part._arrived_at', 5, 'advance > _frame_camera > "a", "page", "t0", ...'),
    ('world/browsing_part._chapter_t', 2, 'advance > _state_at > "si", "frac"'),
    ('world/browsing_part._current_page', 1, 'advance > _frame_camera > "page"'),
    ('world/browsing_part._fade_at', 8, 'advance > _state_at > "ph", "u", "fade0", ...'),
    ('world/browsing_part._frame_camera', 7, 'advance > "turn", "orient", "busy", ...'),
    ('world/browsing_part._lit', 6, 'advance > _state_at > "spoken", "si", "words", ...'),
    ('world/browsing_part._note_at', 4, 'advance > _state_at > "notes", "after", "note", ...'),
    ('world/browsing_part._orient_at', 6, 'advance > _state_at > "ph", "to", "u", ...'),
    ('world/browsing_part._ph', 5, 'advance > _state_at > "kind", "text", "n", ...'),
    ('world/browsing_part._reading', 1, 'advance > _state_at > _chapter_t > "spoken"'),
    ('world/browsing_part._rotations', 7, 'advance > _state_at > _orient_at > "a", "t0", "kind", ...'),
    ('world/browsing_part._show', 1, 'advance > "fade"'),
    ('world/browsing_part._shown_at', 5, 'advance > _state_at > scroll_of > "a", "page", "t0", ...'),
    ('world/browsing_part._stable01', 3, 'advance > _state_at > "pages", "url", "pages"'),
    ('world/browsing_part._state_at', 16, 'advance > func, "turn", "fade", ...'),
    ('world/browsing_part._steps', 17, 'advance > _state_at > "a", "t0", "s", ...'),
    ('world/browsing_part._turn_at', 5, 'advance > _state_at > "u", "ph", "cam1", ...'),
    ('world/browsing_part._turned', 4, 'advance > _show > "orient", "page", "scroll", ...'),
    ('world/browsing_part._world_of', 1, 'advance > _frame_camera > "orient"'),
    ('world/browsing_part.advance', 1, ' > "on"'),
    ('world/browsing_part.scroll_of', 2, 'advance > _state_at > "t", "o"'),
    ('world/brush_tool._tufts_of', 3, 'work_tick > bend > "axis", "len", "kind"'),
    ('world/brush_tool.bend', 16, 'work_tick > "tracks", "brush", "press", ...'),
    ('world/brush_tool.work_tick', 7, ' > "geo", "rigs", "brushing", ...'),
    ('world/cards_part._pose_page', 1, 'advance > _pose > "cards"'),
    ('world/cards_part._take_pictures', 1, 'advance > "task"'),
    ('world/cards_part._unseen_kinds', 2, 'advance > _pose > _pose_rummage > _show_searched > _unseen_all > "fronts", "mat"'),
    ('world/cards_part._unseen_mats', 3,
        'advance > _pose > _pose_rummage > _show_searched > _unseen_all > _unseen_kinds > "blank", "mat", func'),
    ('world/contact_sounds.render', 4, 'tick > "key", "t0", "end", ...'),
    ("world/contact_sounds.tick", 3, " > func, func, func"),
    ('world/desk_part._camera_pace', 1, 'after_advance > _frame_page > _answer("desk_camera_pace")'),
    ('world/desk_part._ended', 1, 'after_advance > _frame_page > _framing > _framing_own > _answer("desk_ended")'),
    ('world/desk_part._frame_page', 4, 'after_advance > "line", "k", "turn", ...'),
    ('world/desk_part._framing', 1, 'after_advance > _frame_page > _answer("desk_framing")'),
    ('world/desk_part._framing_own', 11, 'after_advance > _frame_page > _framing > "start", "turn_at", "kind", ...'),
    ('world/desk_part._opening', 1, 'after_advance > _frame_page > _framing > _framing_own > _answer("desk_opening")'),
    ('world/desk_part._wander_time', 1, 'after_advance > _frame_page > _answer("desk_wander_time")'),
    ('world/drifts.tick', 1, ' > "state"'),
    ('world/effects.Air.tick', 3, '"pos", "bright"'),
    ('world/environment_part._shine', 2, 'advance > setting("shares"), func'),
    ('world/environment_part.advance', 2, ' > setting("reads_document"), setting("reads_document")'),
    ('world/environment_part.levels_at', 6, 'advance > "acts", "t0", "kind", ...'),
    ('world/films_part._land', 5, 'pose > tick > "task", "box", "note", ...'),
    ('world/films_part.film_at', 17, 'pose > tick > "acts", "t0", setting("wake"), ...'),
    ('world/films_part.hear', 5, 'pose > "playing", "note", "what", ...'),
    ('world/films_part.tick', 5, 'pose > "note", "snow", "what", ...'),
    ('world/framed_scenes_part._export', 1, 'advance > _run > "--export"'),
    ('world/framed_scenes_part._on_screen', 1, 'advance > _run > "rect"'),
    ('world/framed_scenes_part._px_for', 1, 'advance > _run > "rect"'),
    ('world/fur_surface.fingers', 6, 'work_tick > press > "track", "u", "fade", ...'),
    ('world/fur_surface.work_tick', 9, ' > "rigs", "geo", "listener", ...'),
    ('world/hands_part._heard_sig', 1, 'advance > keep_clear > "geo"'),
    ('world/hands_part._read_document', 13, 'advance > "document", "document", "source", ...'),
    ('world/hands_part.advance', 2, ' > "words", "words"'),
    ('world/hands_part.hold_for_sounds', 2, 'advance > "timed", "secs"'),
    ('world/hands_part.keep_clear', 14, 'advance > "geo", "sig", "sig", ...'),
    ('world/hands_part.last_sound', 2, 'advance > "follower", "spoken_n"'),
    ('world/hands_part.levels_of', 8, 'advance > _read_document > "levels", "levels", "db", ...'),
    ('world/hands_part.load_script', 3, 'advance > _read_document > "parsed", "acts", "spoken"'),
    ('world/hands_part.marks_of', 2, 'advance > _read_document > "marks", "marks"'),
    ('world/hands_part.place_sounds', 2, 'advance > _read_document > "gain", "muffle"'),
    ('world/hands_part.take_made', 9, 'advance > "i", "timed", "geo", ...'),
    ('world/hands_part.tone_of', 9, 'advance > _read_document > place_sounds > "own", "seed", "all", ...'),
    ('world/hands_work.hold_at', 15, 'work_tick > "rigs", "geo", "things", ...'),
    ('world/hands_work.kept_of', 1, 'work_tick > "tools"'),
    ('world/hands_work.push_of', 4, 'work_tick > hold_at > "from", "to", "roles", ...'),
    ('world/hands_work.scene', 2, 'work_tick > hold_at > "geo", "rests"'),
    ('world/hands_work.work_tick', 3, ' > "rigs", "held", "geo"'),
    ('world/head_part._feel', 2, 'advance > setting("around"), setting("camera")'),
    ('world/head_part._place', 1, 'advance > "geo"'),
    ('world/head_part._read_document', 7, 'advance > "document", "document", "source", ...'),
    ('world/head_part.advance', 7, ' > "eye", "look", "geo", ...'),
    ('world/head_part.head_of', 5, 'advance > _place > "listener", "listener", "lens", ...'),
    ('world/lift_part._placed', 3, 'pose > "acts", "t0", "kind"'),
    ('world/lift_part.end_of', 1, 'pose > "t0"'),
    ('world/lift_part.pose', 1, ' > "t0"'),
    ('world/lift_part.secs_of', 1, 'pose > end_of > "sp"'),
    ('world/lift_part.ways_of', 1, 'pose > end_of > secs_of > "sp"'),
    ('world/live_view_part._place', 2, 'pose > setting("camera"), vec3("aim")'),
    ('world/opening_part._read_document', 4, 'advance > "document", "document", "title", ...'),
    ('world/opening_part.brightness_at', 1, 'advance > setting("fade_up")'),
    ('world/opening_part.focus_at', 2, 'advance > "midway", "heard_n"'),
    ('world/opening_part.last_word', 2, 'advance > brightness_at > "follower", "spoken_n"'),
    ('world/opening_part.opening', 1, 'advance > focus_at > opening_from > "follower"'),
    ('world/opening_part.show_now', 1, 'advance > "follower"'),
    ('world/opening_part.title_alpha_at', 2, 'advance > "midway", "heard_n"'),
    ('world/oscilloscope._land', 7, 'tick > "out", "figure", "figure", ...'),
    ('world/page_part._held_xf', 7,
        'after_advance > _place_pen > _place_pen_own > _pen_xf > _pen_xf_own > "p", "lift", "still", ...'),
    ('world/page_part._lying', 2,
        'after_advance > _place_pen > _place_pen_own > _pen_xf > _pen_xf_own > _pick_up_pose > _lift > "nib", "top"'),
    ('world/page_part._pages', 4, 'after_advance > _show_pages > "turn_at", "start", "page", ...'),
    ('world/page_part._pen_xf', 1, 'after_advance > _place_pen > _place_pen_own > _answer("writing_pen_xf")'),
    ('world/page_part._pen_xf_own', 2, 'after_advance > _place_pen > _place_pen_own > _pen_xf > "xf", "f"'),
    ('world/page_part._pick_up', 1,
        'after_advance > _place_pen > _place_pen_own > _pen_xf > _pen_xf_own > _pick_up_pose > "start"'),
    ('world/page_part._place_pen', 1, 'after_advance > _answer("writing_place_pen")'),
    ('world/page_part._show_pages', 2, 'after_advance > "turn_at", "turn_at"'),
    ('world/page_part.before_advance', 1, ' > _answer("writing_lay_out")'),
    ('world/phones_part._night_at', 4, 'pose > screens_at > call_secs > "kind", "clock", "clock", ...'),
    ('world/phones_part._p', 5, 'pose > screens_at > "acts", "t0", "sp", ...'),
    ('world/phones_part._sp_of', 1, 'pose > screens_at > "sp"'),
    ('world/phones_part.call_began', 6, 'pose > screens_at > call_secs > "t0", "label", "from", ...'),
    ('world/phones_part.pose', 8, ' > "label", "screens", "rig", ...'),
    ('world/phones_part.reading', 9, 'pose > screens_at > "label", "to", "t0", ...'),
    ('world/phones_part.screens_at', 6, 'pose > "label", "t0", "label", ...'),
    ('world/phones_part.sent_at', 1, 'pose > screens_at > reading > "to"'),
    ('world/power_part.breaker_at', 3, 'pose > power_at > "t0", "sp", setting("at")'),
    ('world/power_part.pose', 1, ' > setting("battery")'),
    ('world/power_part.power_at', 3, 'pose > "acts", setting("fade"), "on"'),
    ('world/printer_part.pose', 2, ' > "lines", "feed"'),
    ('world/printer_part.show', 3, 'pose > "lines", "partial", "feed"'),
    ('world/printer_part.state_at', 5, 'pose > _state > "acts", "t0", "sp", ...'),
    ('world/prop_rig._apply', 5, 'pose > "node", "mats", "lights", ...'),
    ('world/prop_rig._channel', 3, 'pose > "state", "state", "kind"'),
    ('world/prop_rig._joint', 9, 'pose > _apply > "w", "joint", "w", ...'),
    ('world/prop_rig._rest', 4, 'pose > "w", "start", "w", ...'),
    ('world/prop_rig._scale', 2, 'pose > _apply > "w", "base"'),
    ('world/prop_rig.pose', 2, ' > "w", "runs"'),
    ('world/radar_part.clutter_at', 11, 'pose > radar_at > setting("chair_gain"), "kind", "from", ...'),
    ('world/radar_part.clutter_n', 4,
        'pose > radar_at > clutter_at > setting("gain_rest"), setting("gain_most"), setting("clutter_most"), ...'),
    ('world/radar_part.plane_of', 3, 'pose > radar_at > setting("plane_off"), setting("plane_in"), setting("plane_pass")'),
    ('world/radar_part.radar_at', 12, 'pose > setting("sweep"), setting("trail"), setting("paint_jitter"), ...'),
    ('world/radar_part.sweep_at', 1, 'pose > radar_at > setting("sweep")'),
    ('world/radar_part.target_at', 5, 'pose > radar_at > "t0", "t1", "to", ...'),
    ('world/receiver_part.pose', 3, ' > "voice", "level", setting("role")'),
    ('world/receiver_part.storm_at', 4, 'pose > "t", "t1", "t", ...'),
    ('world/screen_part._lens', 3, 'pose > "rigs", setting("role"), setting("point")'),
    ("world/screen_part._levels", 1, "advance > func"),
    ('world/screen_part._read_document', 3, 'advance > _levels > "document", "document", "mic_voice"'),
    ('world/screens_part.clip_frame', 6, 'pose > "frames", "fps", "frames", ...'),
    ('world/screens_part.pose', 2, ' > "shown", "since"'),
    ('world/screens_part.shown_at', 6, 'pose > "acts", "t0", "screen", ...'),
    ('world/sdr_waterfall._land', 1, 'tick > "image"'),
    ('world/sdr_waterfall._start', 6, 'tick > _land > "to", "to", "open", ...'),
    ('world/sdr_waterfall.carrier_key', 1, 'tick > row_at > "under"'),
    ('world/sdr_waterfall.heard_at', 3, 'tick > "t", "t1", "t"'),
    ('world/sdr_waterfall.pop_in', 1, 'tick > row_at > "seed"'),
    ('world/sdr_waterfall.row_at', 6, 'tick > "t", "t1", "if", ...'),
    ('world/sdr_waterfall.voice_gate', 1, 'tick > heard_at > "words"'),
    ('world/set_part.advance', 1, ' > setting("generator")'),
    ('world/set_part.pose', 2, ' > "generated", "over_time"'),
    ('world/tablet_part._p', 6, 'pose > tablet_at > "acts", "t0", "sp", ...'),
    ('world/tablet_part._page_after', 1, 'pose > tablet_at > _page_scroll > "kind"'),
    ('world/tablet_part._page_base', 2, 'pose > tablet_at > _page_scroll > "how", "resume"'),
    ('world/tablet_part._page_before', 1, 'pose > tablet_at > _page_scroll > _page_base > "kind"'),
    ('world/tablet_part._page_end', 3, 'pose > tablet_at > _page_scroll > "kind", "kind", "up"'),
    ('world/tablet_part._page_lit', 1, 'pose > tablet_at > "lit"'),
    ('world/tablet_part._page_scroll', 7, 'pose > tablet_at > "page", "page", "how", ...'),
    ('world/tablet_part._page_step', 24, 'pose > tablet_at > _steps > "page", "tab", "behind", ...'),
    ('world/tablet_part._post_step', 3, 'pose > tablet_at > _steps > "page", "page", "text"'),
    ('world/tablet_part._reach_rect', 5, 'pose > tablet_at > _page_scroll > _reach_scroll > "page", "how", "page", ...'),
    ('world/tablet_part._reach_scroll', 3, 'pose > tablet_at > _page_scroll > "page", "page", "how"'),
    ('world/tablet_part._reach_word', 3, 'pose > tablet_at > _steps > _page_step > "page", "links", "url"'),
    ('world/tablet_part._sound_steps', 5, 'pose > tablet_at > _steps > "page", "page", "band", ...'),
    ('world/tablet_part._steps', 10, 'pose > tablet_at > "kind", "up", "n", ...'),
    ('world/tablet_part._tablet_seen', 3, 'pose > tablet_at > _page_scroll > "kind", "up", setting("role")'),
    ('world/tablet_part._up_at', 2, 'pose > tablet_at > "kind", "shown"'),
    ('world/tablet_part.lift', 2, 'pose > "kind", "up"'),
    ('world/tablet_part.live_at', 4, 'pose > "kind", "screen", "kind", ...'),
    ('world/tablet_part.page_times', 3, 'pose > tablet_at > _up_at > "how", "text", "bar"'),
    ('world/tablet_part.pose', 2, ' > "face", "on"'),
    ('world/tablet_part.tablet_at', 5, 'pose > func, "on", "minutes", ...'),
    ('world/tablet_part.time_of', 1, 'pose > lift > "up"'),
    ('world/terminal_part.pose', 1, ' > setting("screen")'),
    ('world/terminal_part.terminal_at', 19, 'pose > "acts", "t0", "sp", ...'),
    ('world/work._clearance', 7, 'tick > value > _eval > _pose > "_ti", "box", "_wi", ...'),
    ('world/work._color_own', 1, 'tick > value > _eval > "from"'),
    ('world/work._end_at', 7, 'tick > value > _eval > _pose > "around", "around", "at", ...'),
    ('world/work._is_soft', 1, 'tick > value > _eval > _pose > _settle > _meshes_at > _mesh_of > "node"'),
    ('world/work._mesh_of', 14, 'tick > value > _eval > _pose > _settle > _meshes_at > "mesh", "meshless", "mesh", ...'),
    ('world/work._meshes_at', 4, 'tick > value > _eval > _pose > _settle > "mesh_box", "mesh", "thing", ...'),
    ('world/work._named', 1, 'tick > value > _eval > _pose > place_of > "name"'),
    ('world/work._part_mesh_of', 1, 'tick > value > _eval > _pose > _press > _surface_under > "mesh"'),
    ('world/work._part_names', 2, 'tick > value > _eval > _pose > place_of > _named > "works", "name"'),
    ('world/work._part_of', 5, 'tick > value > _eval > _pose > place_of > _named > _work_of > "works", "name", "members", ...'),
    ('world/work._path_at', 2, 'tick > value > _eval > _pose > "at", "by"'),
    ('world/work._path_clearance', 13, 'tick > value > _eval > _pose > "_ti", "box", "_wi", ...'),
    ('world/work._point_local', 3, 'tick > value > _eval > _pose > "w", "points", "middle"'),
    ("world/work._pose", 2, "tick > value > _eval > func, func"),
    ('world/work._ray', 3, 'tick > value > _eval > _pose > _settle > "position", "normal", "face_index"'),
    ('world/work._ridden', 8, 'tick > _pose_work > _work_world > "thing", "s0", "s1", ...'),
    ('world/work._rise_among', 6, 'tick > value > _eval > _pose > "_ti", "box", "_wi", ...'),
    ('world/work._same_inside', 7, 'tick > value > _eval > _pose > "solid", "wi", "oi", ...'),
    ('world/work._surface_under', 8, 'tick > value > _eval > _pose > _press > "why", "ti", "wi", ...'),
    ('world/work._thing_named', 2, 'tick > value > _eval > _pose > place_of > _named > "name", "name"'),
    ('world/work._to_the_mouth', 7, 'tick > value > _eval > _pose > _drink_at > "_ti", "_ti", "_ti", ...'),
    ('world/work._top_under', 1, 'tick > value > _eval > _pose > _clearance > "position"'),
    ('world/work._work_of', 1, 'tick > value > _eval > _pose > place_of > _named > "wi"'),
    ('world/work._world_rest_thing', 4, 'tick > _pose_work > _work_world > _ridden > "rest_world", "rest_world", "node", ...'),
    ('world/work.place_of', 9, 'tick > value > _eval > _pose > "why", "ti", "wi", ...'),
    ('world/work.tick', 1, ' > "node"'),
    ('world/work.track_at', 3, 'tick > value > _eval > _pose > "pos", "rot", "rate"'),
    ('world/work_assembly._held_up', 1, 'work_tick > tick > _tick_recorded > "id"'),
    ('world/work_assembly._land_next', 1, 'work_tick > tick > _pump > "rest"'),
    ("world/work_assembly._pump", 1, "work_tick > tick > bind"),
    ('world/work_assembly._take_stretch', 3, 'work_tick > tick > _pump > "steps", "k", "to"'),
    ('world/work_assembly._tick_recorded', 1, 'work_tick > tick > "yaw"'),
    ('world/work_game._below_horizon', 4,
        'work_tick > tick > _tick_tilt > _shot > _claim_shot > _claim_frame > "eye", "at", "fov", ...'),
    ('world/work_game._claim_frame', 15, 'work_tick > tick > _tick_tilt > _shot > _claim_shot > "entry", "sort", "at", ...'),
    ('world/work_game._claim_shot', 3, 'work_tick > tick > _tick_tilt > _shot > "sort", "mini", "entry"'),
    ('world/work_game._ended', 2, 'work_tick > tick > _tick_figures > "ends", "id"'),
    ('world/work_game._home_of', 1, 'work_tick > tick > _tick_rolls > "home"'),
    ('world/work_game._in_hand', 2, 'work_tick > tick > _tick_rolls > "dice", "keys"'),
    ('world/work_game._kept_top', 4, 'work_tick > tick > _tick_tilt > _shot > "fov", "eye", "at", ...'),
    ('world/work_game._life_at', 2, 'work_tick > tick > _tick_tilt > _shot > _claim_shot > _claim_frame > "name", "placed"'),
    ('world/work_game._opening_shot', 3, 'work_tick > tick > _tick_tilt > _shot > _claim_shot > "eye", "eye", "at"'),
    ('world/work_game._page_at', 1, 'work_tick > tick > _tick_pages > "event"'),
    ('world/work_game._page_end', 5, 'work_tick > tick > _tick_pages > "events", "kind", "id", ...'),
    ('world/work_game._pose', 7, 'work_tick > tick > _tick_figures > "map", "model", "from", ...'),
    ('world/work_game._shot', 4, 'work_tick > tick > _tick_tilt > "ease", "t0", "t1", ...'),
    ('world/work_game._tick_book', 19, 'work_tick > tick > _tick_pages > "_going", "_at", "event", ...'),
    ('world/work_game._tick_figures', 9, 'work_tick > tick > "node", "placed", "fall", ...'),
    ('world/work_game._tick_homes', 9, 'work_tick > tick > "id", "_gone", "event", ...'),
    ('world/work_game._tick_maps', 5, 'work_tick > tick > "event", "node", "event", ...'),
    ('world/work_game._tick_pages', 9, 'work_tick > tick > "node", "_going", "_at", ...'),
    ('world/work_game._tick_reveals', 3, 'work_tick > tick > "node", "event", "event"'),
    ('world/work_game._tick_rolls', 10, 'work_tick > tick > "nodes", "id", "id", ...'),
    ('world/work_game._tick_tilt', 3, 'work_tick > tick > "mini", "fov", "at"'),
    ('world/work_game._watched', 4, 'work_tick > tick > _tick_pages > _page_end > "watch", "watch", "kind", ...'),
    ('world/work_game.fov_at', 1, 'work_tick > tick > _tick_reveals > "fov"'),
    ('world/work_paint._arm_of', 2,
        'work_tick_after > tick > _tick_tool > _plan_entry > plan_of > _paced > _way_length > "grip", "tip"'),
    ('world/work_paint._bend_to_surface', 8, 'work_tick_after > tick > _tick_tool > "hair_root", "to_part", "x0", ...'),
    ('world/work_paint._bent_tip', 3, 'work_tick_after > tick > _tick_tool > _bend_to_surface > "hair_root", "hair_axis", "len"'),
    ('world/work_paint._between', 2, 'work_tick_after > tick > _tick_tool > _held_at > "x0", "center"'),
    ('world/work_paint._brush_load', 1, 'work_tick_after > tick > _tick_tool > _held_at > _trip > "give"'),
    ('world/work_paint._contact', 5, 'work_tick_after > tick > _tick_tool > "contacts", "contact", "contact", ...'),
    ('world/work_paint._contact_for', 3,
        'work_tick_after > tick > _tick_tool > _held_at > _surface_hold > "kind", "kind", "contact"'),
    ('world/work_paint._cream_near', 2,
        'work_tick_after > tick > _tick_tool > _plan_entry > plan_of > _paced > _source_of > "powder", "color"'),
    ('world/work_paint._drape_on', 1, 'work_tick_after > tick > _tick_tool > "points"'),
    ('world/work_paint._flat_on', 1, 'work_tick_after > tick > _tick_tool > "points"'),
    ('world/work_paint._front_z', 4, 'work_tick_after > tick > _tick_tool > _bend_to_surface > "at", "n", "z", ...'),
    ('world/work_paint._held_axis', 5,
        'work_tick_after > tick > _tick_tool > _plan_entry > plan_of > _paced > "mm", "frame", "xform", ...'),
    ('world/work_paint._held_key', 1, 'work_tick_after > tick > _tick_tool > _held_at > _surface_hold > "id"'),
    ('world/work_paint._hold_of', 3, 'work_tick_after > tick > _tick_tool > "tip", "grip", "tip"'),
    ('world/work_paint._home_of', 6, 'work_tick_after > tick > _tick_tool > "track", "_loaded", "_ch", ...'),
    ('world/work_paint._laid_hold', 11,
        'work_tick_after > tick > _tick_tool > _held_at > _trip_hold > _pot_hold > "kind", "hair_root", "bends", ...'),
    ('world/work_paint._laid_inside', 4,
        'work_tick_after > tick > _tick_tool > _held_at > _trip_hold > _pot_hold > _laid_hold > "x0", "at", "r", ...'),
    ('world/work_paint._lay_on_plane', 6, 'work_tick_after > tick > _tick_tool > "hair_root", "x0", "hair_axis", ...'),
    ('world/work_paint._node_at', 4, 'work_tick_after > tick > _tick_tool > _held_at > "tip", "grip", "across", ...'),
    ('world/work_paint._normal_mm', 5,
        'work_tick_after > tick > _tick_tool > _plan_entry > plan_of > _paced > _held_axis > "surface", "nx", "ny", ...'),
    ('world/work_paint._obstacles', 9, 'work_tick_after > tick > _tick_tool > _bend_to_surface > "clear", "top", "_rest", ...'),
    ('world/work_paint._plan_entry', 2, 'work_tick_after > tick > _tick_tool > "_paint", "d"'),
    ('world/work_paint._pot_clear', 1, 'work_tick_after > tick > _tick_tool > _held_at > _trip_hold > _pot_hold > "ch"'),
    ('world/work_paint._pot_hold', 10,
        'work_tick_after > tick > _tick_tool > _held_at > _trip_hold > "contacts", "contacts", "face", ...'),
    ('world/work_paint._press_field', 1, 'work_tick_after > tick > _tick_tool > _press_on > "press_field"'),
    ('world/work_paint._press_of', 4, 'work_tick_after > tick > _tick_tool > _press_on > "tip", "grip", "give", ...'),
    ('world/work_paint._press_on', 10, 'work_tick_after > tick > _tick_tool > "holder", "xform", "node", ...'),
    ('world/work_paint._pressed_into', 4, 'work_tick_after > tick > _tick_tool > "kind", "kind", "flat", ...'),
    ('world/work_paint._reach_of', 1, 'work_tick_after > tick > _tick_tool > _held_at > "mm"'),
    ('world/work_paint._roll_toward', 3,
        'work_tick_after > tick > _tick_tool > _held_at > _trip > _brush_laid > "across", "x0", "across"'),
    ('world/work_paint._side_after', 2, 'work_tick_after > tick > _tick_tool > _plan_entry > plan_of > "way_at", "keys"'),
    ('world/work_paint._skin_hold', 3,
        'work_tick_after > tick > _tick_tool > _held_at > _surface_hold > "give", "kind", "xform"'),
    ('world/work_paint._source_of', 3, 'work_tick_after > tick > _tick_tool > _plan_entry > plan_of > _paced > "at", "r", "at"'),
    ('world/work_paint._sponge_trip', 1, 'work_tick_after > tick > _tick_tool > _held_at > _trip > "give"'),
    ('world/work_paint._spray_hold', 1, 'work_tick_after > tick > _tick_tool > _held_at > _surface_hold > "xform"'),
    ('world/work_paint._squeeze_of', 1, 'work_tick_after > tick > _tick_tool > "box"'),
    ('world/work_paint._squeeze_reach', 1, 'work_tick_after > tick > _tick_tool > "box"'),
    ('world/work_paint._surface_hold', 15, 'work_tick_after > tick > _tick_tool > _held_at > "keys", "manner", "held", ...'),
    ('world/work_paint._tick_stone', 6, 'work_tick_after > tick > "node", "t", "seat", ...'),
    ('world/work_paint._tick_tool', 10, 'work_tick_after > tick > func, func, "on", ...'),
    ('world/work_paint._tool_or_none', 1, 'work_tick_after > tick > _tick_tool > _held_at > _end_of > "_ch"'),
    ('world/work_paint._trip', 8, 'work_tick_after > tick > _tick_tool > _held_at > "kind", "kind", "kind", ...'),
    ('world/work_paint._trip_hold', 4, 'work_tick_after > tick > _tick_tool > _held_at > "kind", "from", "paint", ...'),
    ('world/work_paint._way', 1, 'work_tick_after > tick > _tick_tool > _held_at > _between > "contact"'),
    ('world/work_paint._way_from', 4, 'work_tick_after > tick > _tick_tool > _held_at > _trip > "across", "x0", "x0", ...'),
    ('world/work_paint._wider_than', 3,
        'work_tick_after > tick > _tick_tool > _held_at > _trip_hold > _pot_hold > "tip", "grip", "points"'),
    ('world/work_paint.at_mm', 14,
        'work_tick_after > tick > _tick_tool > _plan_entry > plan_of > _paced > "surface", "nx", "ny", ...'),
    ('world/work_paint.holder_world', 3,
        'work_tick_after > tick > _tick_tool > _held_at > _surface_hold > _spray_hold > "ti", "_rest"'),
    ('world/work_paint.tick', 4, 'work_tick_after > "items", "items", "mats", ...'),
    ("world/work_paint.work_tick_after", 1, " > func"),
    ('world/work_part.pose', 1, ' > setting("written")'),
    ('world/work_part.waits', 2, ' > setting("waits_as"), setting("waits_as")'),
    ('world/work_physics._draw_drops', 1, 'work_tick > tick > "drops"'),
    ('world/work_physics._draw_liquids', 4, 'work_tick_after > draw_liquids > "surf", "at", "r", ...'),
    ('world/work_physics._draw_particles', 8, 'work_tick > tick > "x", "r", "alive", ...'),
    ('world/work_physics._draw_pieces', 1, 'work_tick > tick > "cut"'),
    ('world/work_physics._draw_streams', 4, 'work_tick > tick > "streams", "color", "pts", ...'),
    ('world/work_physics._frame_rank', 2, 'work_pose_part > pose_of > "wk", "rpn"'),
    ('world/work_physics._outran_ch', 2, 'work_pose_part > _outran > "s1", "s0"'),
    ('world/work_physics._wave_texture', 1, 'work_tick_after > draw_liquids > _draw_liquids > "waves"'),
    ('world/work_physics.bend_of', 3, 'work_pose_part > "bo_at", "bo", "spheres"'),
    ('world/work_physics.bends', 1, 'work_pose_part > "soft"'),
    ('world/work_physics.pose_of', 3, 'work_pose_part > "rp", "bp", "bi"'),
    ('world/work_physics.whole', 1, 'work_pose_part > "bi"'),
    ('world/work_physics.work_pose_part', 4, ' > "w", "node", "loose", ...'),
    ('world/world_part.after_advance', 3, ' > setting("room"), "rigs", setting("room_wall")'),
]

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
    ("src/legacy/scenes/", "The visualizer scene catalog - one class per scene. See [docs/scenes.md](docs/scenes.md)."),
    ("src/format/", "The formats - what a note is shown in. See [docs/formats.md](docs/formats.md)."),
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
     "Build and check scripts: `scripts/check.sh` runs every test (`--gpu` adds the ones that need a real renderer), "
     "`scripts/build.sh` exports a target into `dist/`."),
    ("tests/",
     "The tests (`*_check.gd`) and probes (`*_probe.gd`), in folders that mirror `src/` (a test lives with what it "
     "holds), and their runners and fixtures at the top; `scripts/check.sh` runs them all, and `--for` the ones a "
     "change can reach."),
    ("docs/", "Generated documentation. Regenerate with `python docs.py`; do not edit by hand."),
    ("next/",
     "Design notes and plans, one per subsystem: [notes.md](next/notes.md) is the notes refactor, step by step, and "
     "[roadmap.md](next/roadmap.md) is what comes next."),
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
