# Laws, hooks and primitives

**Status.** Decided; the first engines are the next work. This note says what an artifact may be written in, so that a
table, a deck, a radar or a terminal is something an agent or a person makes with Ghost Notes and nobody upstream keeps as
code. TO DO THE WORK, FOLLOW next/migration.md: it has every step in order, and this note is what its steps build.

## Framework and artifact

| | Framework | Artifact |
| --- | --- | --- |
| What | engines and primitives: a solver, a layout, a synth, a sheet that bends, a grid of letters | a thing, a set, a move, a screen, a show |
| Written by | upstream, as typed GDScript | an agent or a person, with the tools every agent has |
| Names | what it does, never a thing or a show | whatever it is |
| Kept | `src/`, under the stack | the Dex (`user://library/`); those shipped as examples, `data/` |
| When it is wrong | upstream fixes the engine, once, for every artifact | it is made again with the tools; no code is edited |

THE TEST OF A FRAMEWORK PIECE IS A SECOND THING: an artifact unlike the first, made on it with no code change. A piece
that only its first artifact can use is that artifact, renamed.

## What an artifact is written in

Four notations, each an engine that is here already. Nothing else is ever run for an artifact.

| Notation | What it says | Its engine | Built |
| --- | --- | --- | --- |
| **Rows** | which, how many, how big, where, what color, which primitive and its numbers | `Data`, `Schema`, a part's `FIELDS` | yes |
| **A law** | how numbers go: ordered named terms, each a `Formula` | `Formula`, `Terms`; `VerbLaws`, `GroupLaws`, `Sheet` work them | for one thing, a group, stepped, and each point of a sheet |
| **A hook** | what is drawn at each point: the checked body of one shader function | `Ornaments` (its check, its compile, the renderer's errors told back) | a surface's relief and texture, a face |
| **A primitive's key** | an algorithm no law or hook can say | a registry row beside its code | one at a time, each earned (below) |

An agent's text is never run as GDScript and never handed to Godot's `Expression`. A law is parsed into `Formula`'s own
steps; a caller that works them many times may compile the steps (`Terms.fast`: numbers, slot indices and the fixed
functions), and `Terms.closed` holds that source to those. A hook is checked word by word, then compiled by the renderer,
which can touch nothing but the pixels it draws.

## A law

A law is terms in order: each a name and a formula, which may read the names before it and the names its context hands it.
It has no statement. What is looped over is the engine's, and that is the only difference between its contexts:

| Context | The engine works the terms | It hands | It reads back |
| --- | --- | --- | --- |
| One thing over an act (built: `VerbLaws`) | at each moment, 60 a second, kept as tables | `t`, `d`, `s`, what the verb sets | the law's last terms (`u`, `w`, `press`, `on`) |
| Each member of a group (to build: `GroupLaws`) | at each moment, for each member | the names below | a pose (below) |
| Stepped (to build, on the same) | a step after a step, once, on a worker, kept as tables | the same, and `was_NAME` | the same |

**A group law's names.** `t` (seconds into the move), `d` (its length), `u` (`t / d`), `i` (the member, from 0), `many` (how
many members), `r1` to `r4` (the move's own draws, 0 to 1, from its seed), `m1` and `m2` (the member's own draws, 0 to 1,
from the seed and `i`), and each number the law `takes` (a row with a default and bounds: what whoever uses the law may
set, and what an agent's Refine turns).

**What is read back.** `to` (the slot the member ends in: a whole number, the same at every moment, the members' `to`s a
reordering of 0 to `many - 1`), `mix` (0 its own rest, 1 the rest of slot `to`), `x`, `y`, `z` (meters, the group's own
space: x right, y up, z toward the viewer) and `yaw`, `pitch`, `roll` (degrees). A member's pose is its rest blended toward
slot `to`'s rest by `mix`, then moved and turned by the rest. A name a law leaves out is 0 (`to`: `i`).

**A law is refused, with why,** where a term does not compile, names a term after it, is named as a handed name, a function
or a constant is, or runs past 60 characters (it is a term waiting for a name); where its `to`s are no reordering; where it
has more than 64 terms.

**A cut, as a law** (`data/laws/cut.json`, as the deck plays it):

```json
{"label": "Cut", "blurb": "The top packet is lifted off and set down beside the rest, the rest is put on it, and all of it is drawn back to its place.",
 "terms": [
  {"name": "cut", "formula": "floor(many * (0.3 + 0.4 * r1))"},
  {"name": "side", "formula": "2 * step(0.5, r2) - 1"},
  {"name": "top", "formula": "step(cut, i)"},
  {"name": "to", "formula": "i - cut + many * (1 - top)"},
  {"name": "t0", "formula": "0.4 * d * (1 - top)"},
  {"name": "t1", "formula": "lerp(0.74, 0.36, top) * d"},
  {"name": "go", "formula": "smoothstep(0, 1, clamp((t - t0) / (t1 - t0), 0, 1))"},
  {"name": "back", "formula": "smoothstep(0, 1, clamp((t - 0.8 * d) / (0.2 * d), 0, 1))"},
  {"name": "mix", "formula": "go"},
  {"name": "x", "formula": "side * (0.08 + 0.015 * r3) * go * (1 - back)"},
  {"name": "y", "formula": "sin(pi * go) * lerp(0.028, 0.022, top)"},
  {"name": "z", "formula": "(0.03 * r4 - 0.012) * go * (1 - back)"}]}
```

A choice is arithmetic (`step`, `lerp`, `clamp`); a phase is a window of `t` eased by `smoothstep`; a draw is `r1`.

**An order.** A reordering no formula of `i` can say (a riffle's clumps, drawn one after another) is a primitive the law
names in `order`: it hands the law `to` and its own names (`interleave`'s: `half`, `nth`, `at`, `cut`, `longest`), and
the terms pose from them. An order's and a settle's numbers have ranges; a law may set one inside it, and never takes a
name either hands.

**Stepped.** A term that reads `was_NAME` (any term's value a step before; at the first step its `starts` value, else 0)
makes the law stepped: it is worked once at 60 steps a second on a worker, as `WorkPhysics` steps a world, and posed by
lookup, so a scrub and an export still agree. It may name one primitive in `settle`, worked on every member after each
step (a `pile`: what lies on what, and so how high), and once before the first, so the first step reads what lies
under each member; every later step reads the settle of the step before. Members times steps times terms has a most; a law past it is refused
saying how much shorter it must be.

## A hook

A hook is the body of one shader function, written as an ornament's is and checked the same way (`Ornaments.check`: no
`while`, no texture, no clock, no uniform; at most two loops of sixteen turns; nothing past its length). Each context is a
row of `Ornaments.HOOKS`:

| Context | Its function is asked | It reads | Built |
| --- | --- | --- | --- |
| `ornament`, `texture` | at each point of a surface | the point, its cell, a seed | yes |
| `face` | at each point of a screen's or a printed face's picture | `uv`, `t` (show time, handed: never the renderer's clock), the thing's states by name, `layer(k, uv)` | to build |

A sheet's bend is no hook: it says where the paper is, not what it looks like, so it is a law worked at each point of the
sheet (`data/bends/`, `Sheet`): its terms and a line of arcs the engine walks, so paper keeps its length. The renderer works
it (`Terms.glsl` writes the terms into the shader) and `Sheet.at` works the same on the processor.

A face's letters, pictures and grids are layers the engine draws (rows: which words, where, in which face); the hook
composes them and draws what moves (a sweep, a fold, a glow). It never reads a texture itself: `layer` does.

## A primitive

Code upstream keeps, for what a law or a hook cannot say: bodies that collide, what lies on what, a rope's hang, type set
in lines, a grid of letters played from a script, a page fetched and drawn.

- It is named for what it does and names no thing and no show.
- It takes arguments and gives a result; it reads no format and no part.
- A row names it by a registry key (contract 26), with its numbers.
- It is earned: a second artifact uses it, or the first cannot be said without it. Its test is that second artifact.

## What is never built

This is the line between a notation and a language, and every step in next/migration.md is held to it.

- No statement, loop, array, function definition or recursion written by an agent, but in a hook: the one place statements
  are written, and it says only what a point of a surface looks like.
- No GDScript and no `Expression` from an agent's text.
- No condition, loop or call written as JSON keys. `data/scenes/` shows where that goes: it has `let`, `if`, `repeat` and
  `when`, and is frozen.
- No third notation. What rows, a law and a hook cannot say is a primitive.

The notations grow in four ways only: a function in `Formula.FUNCS` (pure, total, a fixed count of arguments), a helper in
`Ornaments.HELPERS`, a name a context hands, a primitive.

## What it costs, and what holds each cost

| Cost | Held by |
| --- | --- |
| A law is slow worked every frame for every member | worked into tables once, as `VerbLaws.strokes` is; a frame looks up |
| A law of thirty terms is hard to read | nobody upstream reads it: its writer is given a picture of what it does, and its test holds what is seen |
| A law cannot say everything | a primitive, earned; never a new statement |
| An artifact looks unlike the code it replaces | similar behavior is the bar; each conversion lists what changed for the author to watch |
| The engines are new code | each is paid back by the conversion after it: `src/` is smaller after every package (next/migration.md, the gates) |

## Decided

- Agents write laws and hooks, never code.
- A pure script moved out of `legacy/` counts only as a primitive that passes the second-thing test.
- Primitives live in `world/` (and below it where they name nothing of it) until `world/` splits (next/legibility.md).
- A move's picture may change where it becomes a law: the wash too.
- What a person reads on a card is a LAW.

## Open

- The table show's makers and the agents' tools (a quarter of `legacy/bespoke/`): a step's gathering is behavior none of
  the four notations says. Whether a show is made by a step graph in code, as now, or by one agent working from `rules/`
  with tools every show shares, is the author's to decide before that code is touched (next/migration.md, Track F).
- Whether a person edits a law's terms on a card, or only turns the numbers it `takes`.
- A picture tool for the agent that writes a law (the move played on a real set, a few moments side by side) and one for a
  face: which role holds each.
