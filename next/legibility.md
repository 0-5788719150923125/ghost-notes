# Legible code

**Status.** Under way. Why an agent can guess its way round praxis but has to search its way round Ghost Notes is measured
below, with what Godot's own tooling can answer here and what `match` statements and state machines are worth. Built: the
tests for a script (`scripts/tests_for.py`, from the test cache's traces, narrowest first, `--selftest` its control); a
query for each class or method, the imports GDScript does not write down (`python docs.py --who`, `scripts/autodoc/who.py`,
its control under `--check`); CLAUDE.md as a map, the rules on docs/design.md (the contract with each rule's detail, the
rules by part and where things live, all in `scripts/autodoc/design.json`, their owners checked), `--who` naming the rules
a class owns; where a run's time goes, function by function (`scripts/profile.py`, Godot's script profiler driven headless over
the remote debugger, `--selftest` its control), and an open note's frames in the real app (`tests/app/app_frame_probe.gd`). The
steps left are ordered by return for cost; the author still has to judge the folder split (Open).

## What makes the code slow to read

| | praxis | Ghost Notes (`src/`) |
| --- | --- | --- |
| Scripts, lines | 518, 123k | 800, 348k |
| Lines a script | 238 | 435 |
| Top-level folders | 53 | 27 |
| Largest folder | `encoders/`, 8% of the lines | `world/`, 273 scripts, 148k lines: 43% |
| Scripts over 4,000 lines | 0 | 4 (`work_paint`, `work_physics`, `props`, `work`) |
| Scripts with a test named after them | 50% | 27% |
| Instructions an agent reads first | none | CLAUDE.md, 6,000 words |

praxis needs no instructions because its paths can be guessed: a concept has a standard name (`attention/`, `routers/`),
and that name is a folder holding a module for each variant. Five things stop that here:

1. **A path cannot be guessed.** `world/` holds props, physics, paint, liquids, figures, the desk's parts, the book's parts,
   the sticker book, lighting, the Environment and sound synthesis. Its prefix families (`Work*`, `Desk*`, `Paint*`,
   `Figure*`, `Sticker*`, `Environment*`, `Book*`, `Assembly*`, `Prop*`, `Pen*`, `Ornament*`, `Table*`) are folders in all
   but name. Many names are metaphors that only the header explains: `Drifts` is a wind-borne particle system, `Rides` is
   vehicle motion, `Roots` is a layout primitive.
2. **No imports.** A `class_name` is a global, so a script's head never lists what it depends on. In Python, the import
   block at the top of each file is the dependency graph, so one read answers what a file uses.
3. **Behavior is named by strings.** The types annotate the container, not its shape: 66,918 typed variables and every
   function's return typed, but 10,245 declarations typed `Dictionary`, none typed `Dictionary[K, V]`, 8,019 `Variant`,
   and 7,484 untyped `Array` against 234 `Array[T]`. The code has 11,180 `.get("key")` reads, 17,638 `["key"]` reads and
   2,061 `== "literal"` comparisons (`kind` alone 300). There are 1,484 `call`/`callv`/`call_deferred` and 888 calls
   through a `Callable` passed in. `Format.asked` sends a method name to the first part that `has_method` it (77 call
   sites). 160 method names are defined in five or more scripts (`update` 52, `build_params` 44, `release` 39, `apply` 35,
   `tick` 34). For none of these is "who calls this" in the source: it has to be searched for and reasoned out.
4. **Every test compiles much of the app.** A class name compiles everything it names. Going by the test cache's traces,
   the median test reads 115 scripts (75th percentile 279, max 1,550). `world/pen_way.gd` is read by 99 tests, and the
   narrowest of them reads 208 scripts; `format.gd` and `files.gd` are read by over 270 tests each. So an edit reruns
   much of the suite, and no test of a small piece is small. A bare boot of the app takes 13 s. `core_units_check` takes
   26 s, 23 s of it `rules_unit`.
5. **Rules are prose to learn.** CLAUDE.md teaches a house vocabulary every session; praxis keeps its conventions in its
   code and paths, so an agent needs none.

## What tooling answers

- **Godot's language server** (the editor's, `--lsp-port`) answers definitions, references and diagnostics. Claude Code takes
  a language server through a plugin (`.lsp.json`: `command`, `args`, `extensionToLanguage`; stdio only, so Godot's TCP
  port needs a bridge such as `nc localhost 6005`; loaded with `--plugin-dir` or from a marketplace). It gives an `LSP`
  navigation tool and the diagnostics after every edit, which would replace the `compile_check` run by hand after each
  GDScript edit. Community plugins exist (purplejelly's gdscript-lsp, bognari's and minami110's gdscript-lsp,
  GodotLens-MCP); a local plugin is a few lines.
- **On this tree as it stands it fails:** a headless editor with the language server parses every `.gd` under `res://`,
  including 5,302 scratch copies under `dist/` (2,224 of them fail to parse). It grew past 7.7 GB and the kernel's
  out-of-memory killer stopped it before it answered `initialize`. `dist/` has a `.gdignore` in some of its folders, never
  at its root.
- **Even working, it answers only what the types say:** a `Variant`, a dictionary key, a `has_method` question or a
  `Callable` resolves to nothing. Its worth grows with step 4.
- **Editor bridges over MCP** (scene tree, debugger, running the game: godot-mcp and its many forks, GDAI, Beckett) are
  built for scenes made in the editor. Ghost Notes builds nearly everything in code from one `.tscn`, so the editor shows
  little; a running app's tree is what helps with a bug, and `AgentTools` (an MCP server already inside the app) is where a
  tool for that would go.
- **Godot's script profiler** (the editor's Debugger tab) runs headless: `--remote-debug` to a client that switches it on
  (`scripts/profile.py`). Its figures need reading: a caller's self time holds whatever it reaches through `call()`; every
  thread's GDScript is summed (a worker planning shows beside the frame); a call running as it is switched on is timed from
  the engine's start (the first frame is left out); profiling engine methods costs each many times its own time and crashes
  Godot 4.7 on `free()`.
- **A vector index of the code** finds files by meaning, which the docs' one-liners already give, and is no help with what
  costs the most: who calls what, and what data reaches a branch.

## `match` and state machines

- **`match` is slower here, not faster.** Godot 4.7.2, eight cases, best of three, all called the same way: on strings,
  `if`/`elif` 0.29 µs, `match` 0.67 µs; on enum ints, `if`/`elif` 0.29 µs, `match` 1.44 µs, an array lookup 0.15 µs.
  `match` checks each pattern's type as well as its value. Use it where it reads better (many literal cases,
  destructuring), never in a hot loop. A table looked up by kind beats both.
- **The show stays a pure function of show time.** A render, a scrub and a tool's picture agree because nothing in it is
  stepped; a state machine there would undo that.
- **Lifecycles are where state belongs, and they are clusters of booleans now:** `Spectrum` (`paused`, `_held`, `_tailing`,
  `_baked`, `_streaming`, `_has_audio`), `Exporter` (14 flags: `_prepping`, `_live_encode`, `_unlinked`, `_released`,
  `_space_asked`), `ReadingStream` (`_planning`, `take_done`, `_stream_open`, `_outro_queued`, `_fade_done`), `MaskEditor`
  (19). `VoiceHost` already keeps one string state (`idle | provisioning | starting | up | dead`). One enum for each
  lifecycle, changed only through `_go(to, why)`, with its allowed moves in a table and each move logged. That makes the
  combinations no state allows impossible, gives a debug session a log line that tells the story, and leaves one place to
  break. This means an enum, not a node for each state.

## Next

1. **`dist/` out of the scan, then the language server again.** A `.gdignore` at `dist/`'s root, or scratch moved out of
   `res://` (first find which tests load a script from `dist/`: `written_card_check`, the assembly checks and a few
   probes write there). Then measure a headless editor's memory, and judge a local plugin (`.lsp.json` and a stdio bridge)
   on five real lookups against `--who` and grep.
2. **Shapes typed at their producer** (next/typed_data.md, "The rest, by kind", has the order and the compiler's gap). Each
   `kind` a constant or enum of its registry, with a docs.py check that every comparison names a value the registry has;
   a duck method (`update`, `apply`, `tick`) declared on the base its callers type (`FormatPart`, `WorkMember`), so a
   lookup lands on the base and its overrides; `Format.QUESTIONS` rows naming the parts that answer them, checked.
3. **Paths a concept can be guessed from.** `world/` split along its families into folders of the stack (`docs.py`
   `FOLDERS`); the four scripts over 4,000 lines cut along their banners (`scripts/cut_part.py`). Each header's first line
   names its engineering role in standard words (particle system, solver, cache, registry, scheduler) beside the house
   word.
4. **Lifecycles as states.** One small helper in `core/` (states, allowed moves, each move logged to `StatusLog`), then
   `Spectrum`'s transport, `Exporter`, `ReadingStream`, `AgentJobs`, each with a unit that tries a move its table refuses.
5. **The tools wired in.** `tests_for.py --selftest` run by check.sh beside `test_cache` (any edit to check.sh reruns every
   cached test, so with its next change); `--who` taught a part's data reach beyond format definitions (registry rows
   naming a script by key).

## Open

- Whether `world/` splits: guessable paths against moving 273 scripts and their references (the stack keeps them
  checkable).
- Whether an editor process beside the running app is worth its memory, once measured without `dist/`.
