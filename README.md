# Ghost Notes

_A spectral experience_

---

<p align="center"><img src="./docs/showcase.webp" alt="Ghost Notes: a note playing its storyboard - a blue prism divides, builds a tetrahedron of prisms, and comes apart"></p>

---

<p align="center"><a href="https://github.com/0-5788719150923125/ghost-notes/releases/latest"><img src="https://raw.githubusercontent.com/0-5788719150923125/ghost-notes/worlds/latest.webp" width="300" alt="The latest build's world: a village drawn from the build's own number, with no agent"></a></p>

_Every build draws a world of its own from its number, with no AI, and films it: this is [the latest](https://github.com/0-5788719150923125/ghost-notes/tree/worlds)._

---

**Download:** [the latest Linux, Windows, macOS and Android builds](https://github.com/0-5788719150923125/ghost-notes/releases/latest) ([all releases](https://github.com/0-5788719150923125/ghost-notes/releases)).

<!-- AUTODOC:RESEARCH:BEGIN -->

**Research:** [Progressive generation](research/progressive_generation.md) - a generator whose vocabulary grows each time it fails to say what someone wanted.

<!-- AUTODOC:RESEARCH:END -->

---

## description

Ghost Notes is an app made with [Godot](https://godotengine.org/) 4.7, in which a note becomes whatever is attached to it:

- **With a song**, it is a spectral audio visualizer - procedural and deterministic, so the same song always draws the same show, with no generative model in the render path.
- **With a script**, it is a reading, in a voice synthesized from first principles or a small local neural one (taught a voice from recordings, or blended from several). It is shown on any format: a comic, a novel, a notebook, a tablet, a letter written by hand at a desk, a dispatch desk late at night.
- **With a show's brief**, it is a show at a table made by AI agents, and whatever the brief says is done there. Cards are read (a tarot reading, a box of baseball cards, a card game's deck, flashcards, a tin of recipe cards), things are made and worked on the table, or both.
- **With a clip**, it is a chroma-key effects editor.

What is worth keeping - a prop a set dresser built, a voice tuned on any note - goes into a library every note can use. It is browsed in the Dex, where a prop turns in 3D, plays a part a scene gives it (the desk's mug), or is refined by an agent into new versions.

Any show exports to video and uploads to YouTube or TikTok.

Every save of every note and script is kept by built-in version control: what changed, word by word, any passage put back, and a backup wherever you choose.

On a phone, it is a notes app and nothing more.

<details>

<summary>features</summary>

<!-- AUTODOC:FEATURES:BEGIN -->

Ghost Notes is built from registries. Each page below is generated from one, listing every entry and where it lives; [docs/index.md](docs/index.md) is the whole map.

- [Actor](docs/actor.md) (28 steps) - a person made from video of them, their face and their voice learned on this machine, who then reads a note in their own room.
- [Agents](docs/agents.md) (4 writers, 3 painters, 3 assistants) - the AI command-line tools Ghost Notes hands its words, pictures and fixes to: which does what, how each is run, and how to install one.
- [Cartoon](docs/cartoon.md) (13 drawings a character, 17 keyed properties, 9 faces) - a story told by drawn characters in painted places: each rigged from its maker's drawing, its scenes staged and acted by agents, all of it keys a person can move.
- [Components](docs/components.md) (24 components, 4 workspaces) - what a note can carry, the room each part takes, which panel runs it, and what each part asks of the platform.
- [Delivery](docs/delivery.md) (129 deliveries, 19 acts) - how a script says its words are said: expressions, axes, ramps, shapes and word acts, on words, stretches and paragraphs.
- [Environment](docs/surroundings.md) (42 kinds, 6 lights) - what is round the scene a note is shown in, a list of elements: its light, shafts through its haze, what drifts in its air, what is heard - each with properties a person sets or Roll draws - and how strongly each lit thing shines.
- [Export and upload](docs/export.md) (2 places to upload) - a show rendered to video in the background, its sound and picture checked, then sent to YouTube or TikTok with a title, a description, tags and a thumbnail.
- [Filters](docs/filters.md) (13 filters, 3 tonemappers) - the post-process over the whole picture, and the tonemappers a 3D set's light is shown through.
- [Forces](docs/forces.md) (8 forces) - the physics primitives particles compose.
- [Format parts](docs/parts.md) (68 parts) - what a format's definition is made of, by key, and each part's settings.
- [Formats](docs/formats.md) (17 formats) - what a note is shown in.
- [Laws](docs/laws.md) (12 toolsets) - every check a toolset makes of an agent's work - when it is asked, what breaks it and what it says - and the limits its rules state that nothing is known to hold.
- [Layers](docs/layers.md) (41 layers) - the visual components scenes compose - weather, skies, atmosphere.
- [Making things](docs/making.md) (14 building steps, 7 finishes, 9 ways a tool lays paint, 6 brushes) - what hands can do to the things on a table: build one of many parts, paint its surface, dress a brush, lay out, pile and sort a group.
- [Masking](docs/masking.md) (21 effects) - the video effects editor: its model, its effects and its headless tools.
- [Pipeline](docs/pipeline.md) (13 states, 5 kinds of reference) - everything agents and tools make for a note, one list: each step kept with the versions before it, gone stale when what it was made from changes, locked, edited or made again - and the references a whole show is kept on model by.
- [Props and the library](docs/props.md) (25 shapes, 19 materials, 54 roles) - the library of props and voices, the Dex, the Props card, roles any make can play, refining a prop into versions, and what every prop is made of.
- [Scene catalog](docs/scenes.md) (57 scenes) - the visualizer scenes in the rotation, each from its own doc comment.
- [Sound](docs/sound.md) (40 instruments, 8 parts, 62 patterns, 19 progressions, 9 scales) - what a note is timed by and heard with: a song from a file, or one composed for the note from its choices and its seed, every instrument synthesized and the note's words sung - and the one mixer all of it plays through.
- [Stage](docs/stage.md) (5 actors, 36 verbs) - what a storyboard's `stage` entries are made of.
- [Storyboards](docs/storyboard.md) (6 settings an entry, 11 eases) - a show as data: its entries, how each is timed, the camera over it and what is on its stage - written by a person, drawn from the seed or made by agents, and edited from beside Play.
- [Table](docs/table.md) (18 laws) - a table show's data as rows: what a person may set of an act, a thing and a part, and every law a track may move its thing by.
- [Tools](docs/tools.md) (89 tools) - the tools Ghost Notes serves an agent while it works, each a row: what it is, when it is offered and what it changes.
- [Voices](docs/voices.md) (21 settings a speaker, 5 ways to blend, 7 ways to be heard) - who reads a note: a local neural voice, one blended from several or taught from recordings, or the formant voice synthesized from first principles - each speaker's settings, and the room or the phone they are heard through.
- [Writing a script](docs/script.md) (99 marks) - every mark a script may carry - the script editor's palette.

<!-- AUTODOC:FEATURES:END -->

</details>

<details>

<summary>subsystems</summary>

<!-- AUTODOC:SUBSYSTEMS:BEGIN -->

Documented outside the registry pages.

- [CLI flags](docs/cli.md) - every command-line flag.
- [Core](docs/core.md) - `src/core/` on one page: each script's header and what it offers, and its lines against the aim.
- [Data](docs/data.md) - Every kind of data the one loader reads, each from its schema: where its files are, why it is data, every field.
- [Design](docs/design.md) - the rules Ghost Notes is built by, each with why, the parts that own it and what holds it - a docs.py check or a test (`scripts/check.sh`); one nothing holds yet says so. Then each part's rules, and where each area of the code lives with its traps.
- [Feedback and the Assistant](docs/feedback.md) - a report written on what is playing, with its picture and everything needed to reproduce it, browsed in the app and, where you choose, handed to an agent that fixes it.
- [Setup](docs/setup.md) - what Ghost Notes installs itself, and the few programs that stay the machine's.
- [Structure](docs/structure.md) - `src/` as a stack of folders: what each is, what it names, and what still points up.
- [Version control](docs/history.md) - every save of every note, script and thing kept for good in a git repository of Ghost Notes' own, with no commands to learn: what changed word by word, any passage put back, and a backup to a private repository or a folder that a whole library can be made again from. A git comes with every desktop build.

<!-- AUTODOC:SUBSYSTEMS:END -->

</details>

<details>

<summary>layout</summary>

<!-- AUTODOC:LAYOUT:BEGIN -->

Top-level layout; every script is in [docs/index.md](docs/index.md).

- **`audio/`** - Drop a `song.wav` here to bundle one (runtime, git-ignored); or use `--audio`.
- **[`data/`](data/)** - Data the code reads - formats, sets, figures, sounds and settings as rows, pronunciation (CMUdict, `english.yml`), the LibriTTS speaker table, the README's animation (`showcase.json`, a storyboard) - each license beside its file.
- **`dist/`** - Build artifacts and the tests' logs (runtime, git-ignored).
- **[`docs/`](docs/)** - Generated documentation. Regenerate with `python docs.py`; do not edit by hand.
- **`feedback/`** - Feedback console output: `NNNN.json` + `NNNN.png` per report (runtime, git-ignored).
- **[`fonts/`](fonts/)** - Faces the media draw with: the notebook's handwriting and the card table's lettering.
- **[`hosts/`](hosts/)** - The Python hosts ghost spawns, each in an environment of its own the Provisioner builds (`src/platform/deps.gd`): `voice/` the neural voice, `face/` Masking's face and body pre-passes, `capture/` the tablet's page capture. Kept out of the exported .pck.
- **`masks/`** - Saved Masking sessions, one directory per source video (runtime, git-ignored).
- **[`next/`](next/)** - Where Ghost Notes is going: [roadmap.md](next/roadmap.md), one line a part, and a note for each piece of work still under way.
- **[`rules/`](rules/)** - Every word an agent is told, in Markdown: what each writer, painter and designer is asked, and its tools' words.
- **[`scenes/`](scenes/)** - The Godot entry scene (`main.tscn`). Everything else is code-built.
- **[`scripts/`](scripts/)** - Build and check scripts: `scripts/check.sh` runs every test (`--gpu` adds the ones that need a real renderer), `scripts/build.sh` exports a target into `dist/`.
- **[`shaders/`](shaders/)** - The GPU shaders: the Look, every Masking effect, the card table and a few scenes.
- **[`src/`](src/)** - All GDScript, in one level of folders that are a stack: a script names its own folder and the ones below. [docs/structure.md](docs/structure.md) is the stack; [docs/index.md](docs/index.md) has every script.
- **[`src/format/`](src/format/)** - The formats - what a note is shown in. See [docs/formats.md](docs/formats.md).
- **[`src/layers/`](src/layers/)** - The layer kinds a scene is declared on. See [docs/scenes.md](docs/scenes.md).
- **[`tests/`](tests/)** - The tests (`*_check.gd`) and probes (`*_probe.gd`), in folders that mirror `src/` (a test lives with what it holds), and their runners and fixtures at the top; `scripts/check.sh` runs them all, and `--for` the ones a change can reach.
- **[`docs.py`](docs.py)** - Writes `docs/` and this README's lists from the code; `--check` says what is wrong and writes nothing.
- **[`export_presets.cfg`](export_presets.cfg)** - The builds `scripts/build.sh` makes: Linux, Windows, macOS and Android, and what each carries.
- **[`project.godot`](project.godot)** - Godot 4.7 project; autoloads `Settings`, `Boot`, `Spectrum`, `Director`, `Provisioner`; `scenes/main.tscn` is the entry scene.

<!-- AUTODOC:LAYOUT:END -->

</details>

<details>

<summary>installation and usage</summary>

## running it

Godot 4.7 is the only thing to install; Ghost Notes fetches the rest itself ([Setup](docs/setup.md)). Open `project.godot` and press play, or:

```
godot                          # the notes list
godot -- --note chapter.md     # open one note
godot -- --audio ~/track.wav   # straight into a song
```

Every flag is in [docs/cli.md](docs/cli.md). Keys: `F1` (or the `?` on a note's panel) lists every one; `Space` play/pause, `N` next scene, `F11` full screen, `Ctrl+=` / `Ctrl+-` / `Ctrl+0` the interface's size, `` ` `` feedback, `Esc` quit.

## building and testing

```
scripts/check.sh                       # every test (--gpu adds the ones that need a real renderer)
scripts/build.sh                       # the tests, then every target exported into dist/
scripts/build.sh --release linux       # checked Linux release export and standalone launch check
scripts/build.sh --release android     # the phone build; fetches its own minimal Android SDK (debug-signed)
scripts/build.sh --release macos       # the universal Mac .app, exported from Linux (signed ad hoc)
scripts/build.sh --install android     # the phone build, onto a connected phone
python docs.py                         # regenerate docs/ and this README's lists
```

The Linux build fetches Godot 4.7.2 and matching export templates automatically when they are
missing. Downloads are verified against the official release checksums. Run
`python3 scripts/setup_godot.py --target linux` to prepare them separately. `--no-setup` makes
`scripts/build.sh` use only tools already installed; `--no-check` skips the project tests. The
export embeds the Python hosts and copies them into the app's `user://` directory on first use,
where external Python processes can read them.

What comes next is [next/roadmap.md](next/roadmap.md).

</details>
