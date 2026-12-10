# Procedures and group laws

**Status.** Thought through, not decided; nothing built. A proposal for next/bespoke.md's Acts step (the cards, deck, dice
and hands as `Work` laws, about 14,000 lines in `legacy/bespoke/`) and for which legacy code is debt at all. How much of
that code each idea below would delete is not measured. The author's decisions are awaited (Open).

## Content, closed forms and solvers

Blender ships no desk and no hands; it does ship a cloth solver, a bevel and every geometry node, each written once as
code. `legacy/bespoke/` holds three kinds of code under one name, and only the first becomes rows:

| Kind | What it is | Where it goes |
| --- | --- | --- |
| **Content** | catalogs, sizes, timings, colors, verbs, steps | rows in `data/` (bespoke.md, as it stands) |
| **Closed forms** | a pose worked out from the item, the count, the time and a seed: a cut, an overhand pass, a fan, a spread, a deal, a flip | data on one group law (below) |
| **Solvers** | behavior that must remember: the wash (`DeckShuffle._wash_plan`, 630 lines of palms dragging cards, overlap, lying order and throws, sampled once and posed by lookup), a riffle's clumps drawn from a seeded process | a procedure: typed GDScript, registered by name (below) |

A solver asked to become rows is why a step ends in "a law of its own, so it stays code". It is the framework's code, as
Blender's is, once it names no show and reads only what it is handed.

## What is here already

- `Formula`: arithmetic an agent writes, compiled once, never run as code. Short in a data file (`check_data_language`).
- Named terms: `VerbLaws` runs a law's formulas in order, each reading the names before it - variables with no statement.
- A loop the engine owns: `AssemblyModel` works a `height` and an `if` formula for each cell (`x`, `z`, `y`).
- A law made by a script: a `Motions.LAWS` row's `by` (`assemble`, `write`). The path is in the code's table, never in
  a data file.
- `WorkGroup`: the copies of a part one thing has, worked as one.
- `WorkPhysics`: a world stepped once over show time and played by lookup, which is what the wash does on its own.

## A group law

One `Work` law that poses every member of a `WorkGroup`. The loop over the members is the engine's; a row writes only
formulas, so nothing in data is a loop or a condition, and a pose stays a function of the time (a scrub and an export
agree).

Its shape is what `_cut` and `_overhand` both do:

- **Draws**: a few numbers drawn once for the move from its seed, each with its bounds (where the cut is made, which
  side the packet goes to).
- **Terms**: named formulas, in order, of `i` (the member), `n` (how many), `u`, `t`, `d` (the act's time, as
  `WorkLaws.VARS`), the draws, and a seeded noise of `i`.
- **To**: the slot the member ends in (a whole number: the order after the move).
- **Places**: a member's rest in a slot, plus an offset - where it starts, where it is held, where it lands unsquared,
  where it ends.
- **Phases**: windows of the move's time, each easing a member from one place to the next, with a lift on the way.

A flourish written this way is data: an agent can write one, look at it, and keep it in the Dex by name, as a prop is
kept. It needs a picture tool of the real table to be judged by its writer.

## A procedure

A solver as a script a law names by key. It is handed its arguments and gives tracks (a place and a turn for each member
at a rate) or a pose at a time; it names no show and holds no reference to a part. `DeckShuffle` reads about fifteen
things of `CardsPart` through `format` (the deck's count, a slot's rest, what stands on the cloth, the deck's place, the
seed): that list is its arguments.

- It lives beside the laws in `world/` and is counted as the framework's.
- A check holds it pure: nothing above its folder named, and the same arguments give the same tracks (a unit).
- Agents never write one. They pick it by name and turn its bounded numbers (as `ActTune` does for a sound).

## Why not a language of its own

- `data/scenes/` is one (`let`, `if`, `then`, `else`, `repeat`, `when`): frozen, its words a list that only shrinks
  (`SCENE_WORDS`), and the reason for the contract's "Data describes things; code describes behavior".
- A solver needs arrays, nested loops and state between steps. A language that can say that is a general one, run by an
  interpreter written in GDScript, with no types, debugger or profiler.
- It deletes nothing: the wash is as long in any language, and the interpreter is added.
- What it would buy is safety (nothing an agent writes is run as code). The group law keeps that, on `Formula` alone.

## Next

1. Sort the card family's functions into the three kinds and count the lines of each. This decides whether the group
   law is worth building: it deletes only the closed-form share.
2. The group law on the cut and the overhand pass: a unit on a small fixture, the table's shuffle read from rows, then
   `_cut` and `_overhand` deleted. Similar behavior is the bar, not the same frames.
3. The fan, the spread, the deal and the flip (`CardPose`, `CardPositions`) on the same law, where step 1 says they fit.
4. `DeckShuffle`'s wash and riffle as procedures: arguments in place of `format`, moved to `world/`, `LEGACY_MOST`
   lowered.
5. bespoke.md's "What counts as bespoke" and the contract (`design.json`) say what a procedure is, and a check holds it.
6. Group laws in the Dex, with a picture tool for the agent that writes one.
7. Only once a second pile of flat things wants it: the wash on `WorkPhysics` (sheets that lie on each other, palms as
   pushers), which is a new picture to judge.

## Open

- Does a pure procedure moved out of `legacy/` count as converted? The folder shrinks; the code does not.
- Where procedures live: `world/` beside the laws, or a folder of their own (a row in `FOLDERS`).
- Whether an agent may ever write a procedure (GDScript, run as code) or only a group law.
- Whether the wash's picture may change (on the physics), or is kept exactly as it plays.
- The name a person reads: a law, a procedure, a behavior.
