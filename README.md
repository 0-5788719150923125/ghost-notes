# Ghost Notes

_A spectral experience_

---

<p align="center"><img src="./docs/showcase.webp" alt="Ghost Notes: a note playing its storyboard - a blue prism divides, builds a tetrahedron of prisms, and comes apart"></p>

---

**Download:** [the latest Linux, Windows, macOS and Android builds](https://github.com/0-5788719150923125/ghost-notes/releases/latest) ([all releases](https://github.com/0-5788719150923125/ghost-notes/releases)).

Portable Linux and Windows release builds check for newer builds automatically. The Setup panel (⚙) shows the running commit and update status. A verified update replaces the executable in its current folder when you close the app; use **restart** there to install and reopen immediately. Source and debug runs do not update themselves.

The macOS build is not notarized, so macOS refuses it the first time: open it from System Settings > Privacy & Security > **Open Anyway**. A Mac gets new builds from the releases page.

---

## description

Ghost Notes is an app made with [Godot](https://godotengine.org/) 4.7, in which a note becomes whatever is attached to it. With a song it is a spectral audio visualizer - procedural and deterministic, so the same song always draws the same show, with no generative model in the render path. With a script it is a reading, in a voice synthesized from first principles or a small local neural one (taught a voice from recordings, or blended from several), shown on any format - a comic, a novel, a notebook, a tablet, a letter written by hand at a desk, a dispatch desk late at night; with a show's brief, a show at a table made by AI agents, whatever the brief says is done there - cards read (a tarot reading, a box of baseball cards, a card game's deck, flashcards, a tin of recipe cards), or things made and worked on the table, or both; with a clip, a chroma-key effects editor. What is worth keeping - a prop a set dresser built, a voice tuned on any note - goes into a library every note can use, browsed in the Dex, where a prop turns in 3D, plays a part a scene gives it (the desk's mug), or is refined by an agent into new versions. Any show exports to video and uploads to YouTube. On a phone, it is a notes app and nothing more.

<details>

<summary>features</summary>

<!-- AUTODOC:FEATURES:BEGIN -->

Ghost Notes is built from registries. Each page below is generated from one, listing every entry and where it lives; [docs/index.md](docs/index.md) is the whole map.

- [Components](docs/components.md) (20 components, 4 workspaces) - what a note can carry, the room each part takes, which panel runs it, and what each part asks of the platform.
- [Scene catalog](docs/scenes.md) (71 entries) - the visualizer scenes in the rotation, each from its own doc comment.
- [Formats](docs/formats.md) () - what a note is shown in.
- [Format parts](docs/parts.md) (58 parts) - what a format's definition is made of, by key, and each part's settings.
- [Filters](docs/filters.md) (9 filters, 3 tonemappers) - the post-process over the whole picture, and the tonemappers a 3D set's light is shown through.
- [Layers](docs/layers.md) (23 layers) - the visual components scenes compose - weather, skies, atmosphere.
- [Forces](docs/forces.md) (8 forces) - the physics primitives particles compose.
- [Stage](docs/stage.md) (5 actors, 36 verbs) - what a storyboard's `stage` entries are made of.
- [Table](docs/table.md) (18 laws) - a table show's data as rows: what a person may set of an act, a thing and a part, and every law a track may move its thing by.
- [Props and the library](docs/props.md) (22 shapes, 18 materials, 47 roles) - the library of props and voices, the Dex, the Props card, roles any make can play, refining a prop into versions, and what every prop is made of.
- [The Environment](docs/surroundings.md) (23 kinds, 6 lights) - what is round the scene a note is shown in, a list of elements: its light, shafts through its haze, what drifts in its air, what is heard - each with properties a person sets or Roll draws - and how strongly each lit thing shines.
- [Masking](docs/masking.md) (21 effects) - the video effects editor: its model, its effects and its headless tools.
- [Writing a script](docs/script.md) (97 marks) - every mark a script may carry - the script editor's palette.
- [Delivery](docs/delivery.md) (128 deliveries, 17 acts) - how a script says its words are said: expressions, axes, ramps, shapes and word acts, on words, stretches and paragraphs.
- [Agents](docs/agents.md) (4 writers, 3 painters, 3 assistants) - the AI command-line tools Ghost Notes hands its words, pictures and fixes to: which does what, how each is run, and how to install one.
- [Tools](docs/tools.md) () - the tools Ghost Notes serves an agent while it works, each a row: what it is, when it is offered and what it changes.

<!-- AUTODOC:FEATURES:END -->

</details>

<details>

<summary>subsystems</summary>

<!-- AUTODOC:SUBSYSTEMS:BEGIN -->

Documented outside the registry pages.

- [Design](docs/design.md) - the rules Ghost Notes is built by, each with why, the parts that own it and what holds it - a docs.py check or a test (`scripts/check.sh`); one nothing holds yet says so. Then each part's rules, and where each area of the code lives with its traps.
- [The environment](docs/environment.md) - what Ghost Notes installs itself, and the few programs that stay the machine's.
- [The structure](docs/structure.md) - `src/` as a stack of folders: what each is, what it names, and what still points up.
- [The data](docs/data.md) - Every kind of data the one loader reads, each from its schema: where its files are, why it is data, every field.
- [The core](docs/core.md) - `src/core/` on one page: each script's header and what it offers, and its lines against the aim.
- [CLI flags](docs/cli.md) - every command-line flag.

<!-- AUTODOC:SUBSYSTEMS:END -->

</details>

<details>

<summary>layout</summary>

<!-- AUTODOC:LAYOUT:BEGIN -->

Top-level layout; every script is in [docs/index.md](docs/index.md).

- **[`project.godot`](project.godot)** - Godot 4.7 project; autoloads `Settings`, `Boot`, `Spectrum`, `Director`, `Provisioner`; `scenes/main.tscn` is the entry scene.
- **[`scenes/`](scenes/)** - The Godot entry scene (`main.tscn`). Everything else is code-built.
- **[`src/`](src/)** - All GDScript, in one level of folders that are a stack: a script names its own folder and the ones below. [docs/structure.md](docs/structure.md) is the stack; [docs/index.md](docs/index.md) has every script.
- **[`src/legacy/scenes/`](src/legacy/scenes/)** - The visualizer scene catalog - one class per scene. See [docs/scenes.md](docs/scenes.md).
- **[`src/format/`](src/format/)** - The formats - what a note is shown in. See [docs/formats.md](docs/formats.md).
- **[`shaders/`](shaders/)** - The GPU shaders: the Look, every Masking effect, the card table and a few scenes.
- **[`data/`](data/)** - Data the code reads - pronunciation (CMUdict, `english.yml`), the LibriTTS speaker table, the README's animation (`showcase.json`, a storyboard) - each license beside its file.
- **[`fonts/`](fonts/)** - Faces the media draw with: the notebook's handwriting and the card table's lettering.
- **[`hosts/`](hosts/)** - The Python hosts ghost spawns, each in an environment of its own the Provisioner builds (`src/platform/deps.gd`): `voice/` the neural voice, `face/` Masking's face and body pre-passes, `capture/` the tablet's page capture. Kept out of the exported .pck.
- **[`scripts/`](scripts/)** - Build and check scripts: `scripts/check.sh` runs every test (`--gpu` adds the ones that need a real renderer), `scripts/build.sh` exports a target into `dist/`.
- **[`tests/`](tests/)** - The tests (`*_check.gd`) and probes (`*_probe.gd`), in folders that mirror `src/` (a test lives with what it holds), and their runners and fixtures at the top; `scripts/check.sh` runs them all, and `--for` the ones a change can reach.
- **[`docs/`](docs/)** - Generated documentation. Regenerate with `python docs.py`; do not edit by hand.
- **[`next/`](next/)** - Where Ghost Notes is going: [roadmap.md](next/roadmap.md), one line a part, and a note for each piece of work still under way.
- **`masks/`** - Saved Masking sessions, one directory per source video (runtime, git-ignored).
- **`feedback/`** - Feedback console output: `NNNN.json` + `NNNN.png` per report (runtime, git-ignored).
- **`dist/`** - Build artifacts and the tests' logs (runtime, git-ignored).
- **`audio/`** - Drop a `song.wav` here to bundle one (runtime, git-ignored); or use `--audio`.

<!-- AUTODOC:LAYOUT:END -->

</details>

<details>

<summary>installation and usage</summary>

## running it

Godot 4.7 is the only thing to install; Ghost Notes fetches the rest itself ([the environment](docs/environment.md)). Open `project.godot` and press play, or:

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
