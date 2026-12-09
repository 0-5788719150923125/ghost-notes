# A small core

**Status.** Mostly built. The layer above the formats (the cards, the settings and the things they set) is now a small core:
**things**, the **facets** they carry, the **types** their properties inherit, and **cards that are views** of them, over one
store, one library and one mixer, typed folder by folder. What each step did is below in a line or two, and what is left is
under "Left". Git history holds the full audit and the plan as it was written.

## The aim

- **Efficient code.** Every step deletes the code it replaces. No folder has a line cap.
- **One implementation per behavior.** A fix lands in one place and reaches every card, format and agent that uses it.
- **Typed.** A misspelled property is a compile error or a load error that names it, never a silent default.
- **Fast.** Values are resolved once into typed fields; a frame reads fields, never keys; a card hears a change.
- **Readable.** The core reads whole in an afternoon, with a one-page map (`docs/core.md`, from its headers).
- **Made by agents.** What a person can set on a card, an agent can set through the same operation.

## What was done

1. **Types and one form.** `data/types.json` and `Types`: a row names a type and writes only its own values. One form,
   `SchemaForm`, draws every setting on every card and the Masking editor. docs.py fails a slider built anywhere else
   (`check_one_form`), a row repeating its type (`check_row_repeats`), a row naming no type, and a layer or force number with
   no bounds (`check_layer_bounds`).
2. **The store and the first facets.** `Things` holds one entry per thing in a note's `things:` block, each value checked
   against its facet (`data/facets/`) and announced. `light`, `heard`, `picture`, `placed` and `moved` are facets; the share
   rows and parallel maps are gone. Undo and redo walk everything a note keeps, `ghost.cfg` included. Every note was
   rewritten once to one entry per thing, keeping only what differs from the defaults snapshot it names (`data/defaults/`,
   `Defaults`).
3. **Cards as views.** Copy code and Paste code on every card; a typed `Entry` and one list builder (`EntryCard.of`); Intro &
   outro, Look and Camera declared in `data/cards/` (`FacetCard`); Pipeline on `StepPlan` (each show lists its steps in code); the Format card's rows as parts'
   rows (`PartRows`). Most cards now follow a signal (`Settings.watch`, `WorkWatch`, `Things.changed`) instead of polling.
4. **One library.** One version keeper (`KeptVersions`) and one `Library` over props, ornaments, voices, deliveries, the
   environment and sounds. **One Shelf and one designer**: `KeptShelf` serves the shelves, and `DesignChat` the delivery,
   environment sound, sound effect, ornament and prop designers. Every prop sits on one Dex shelf. Upload profiles and
   picture styles are kept once and named by version.
5. **One toolset.** `ThingsTools` (`things`, `describe`, `set`, through the card's own `Things.set_field`), and what every
   role repeated is now in `AgentToolset` once.
6. **Sound and voice.** One mixer (`Mixer`) under the Voice, Sound and Environment cards. The Sound card is a list of songs.
7. **Typed questions and warnings.** Godot's typing warnings are errors on every folder of `src/` and `tests/`. The
   single-asker format questions became typed calls on the parts' shared state. `HOT_PATH` is down from 554 functions to 33.
8. **`legacy/` and `world/`.** The table and its cards are separate parts (`TablePart`, `CardsPart`). All 14 Group A scenes,
   and orbits and voxel_blocks from Group B, are declarations in `data/scenes/`, byte-identical to their code. Groups C, D, F
   and G stay code, because a port of each adds lines.

**Motion.** `Ease` is the one library of curves, and `Channel` holds one property's keys.

**Throughout.** Every deletion goes through `Files` (`check_removals`). One controls kit (`Controls`), and one way to await a
worker (`Workers.away`). Every word an agent reads is in `rules/` (`check_words`, `check_tools`).

## Left

- Environment, Props and Pictures as views of things, declared in `data/cards/` like the rest.
- `DocSource`'s autosave and the Props card's sections on `Things.changed`, once each control's value is an entry.
- `TableRows` onto `PartRows`.
- The props' section served by `KeptShelf` (`LibraryProps` is still a `PropSection` of its own).
- The toolset's `kinds`, `add`, `remove`, `keep` and `version`, and the drafting tools (the set dresser's `put`, the
  modeler's `shape`) on the store.
- `unsafe_call_argument` and `unsafe_cast` as errors, once the data is typed; `tests/cartoon`, `tests/stage` and
  `tests/world` held to the typing rules once the animation session's tests settle.
- The store reading a facet's as-made values from the note's snapshot, and "update to current defaults" on a note: both
  are needed the first time a pinned default changes (`note_defaults_check` fails until that default is snapshotted).
- Group E and the-point's bodies on the cartoon's keys; planes and wire_solid on Group B's elements under a lens.
- `world/`'s subject code as kinds: a device is a prop with a face program, never a part script.
- A cartoon as channels, with one character system for stickers and puppets and the keys shown on the timeline.

## The model

Six words: **type**, **property**, **facet**, **kind**, **thing**, **view**. One store holds the values.

### Type

`data/types.json` is a small tree. Each type names its parent in `is` and writes only what differs (`control`, `min`, `max`,
`step`, `suffix`, `whole`, `between`). A row names a type and writes only its own values. A row's default is its own, and a
roll's grid is its own, so changing a type's step never changes what a seed draws.

### Property and facet

A facet is a named bundle of properties with exactly one implementation in code (`data/facets/<key>.json`, `Facets`). The
light facet makes a light wherever the light is: a candle, a lamp at the table, the Environment's daylight.

### Kind and thing

A kind says which facets a kind of thing has, and its own defaults. A thing is one of them in a note, storing only what
differs. The note itself is a thing, and its facets are its text, bookends, look, camera and upload.

### View: every card

A card is a view, declared in `data/cards/` and drawn by one `Card`. A value shown on two cards is one value. A verb (Roll,
Keep, Refine, Test) belongs to a facet, not to a card. What is not a list of things stays a named panel: the Body's editor,
the timeline and Masking's editor.

### The store

`Things` is the one owner. `set_value` checks a value against its property, writes it and announces it, and cards, the
playing show and agents all go through it. History and undo belong to the store.

### What a note stores

1. Only what differs, one entry per thing.
2. A reference by name and content hash for whatever is big or shared (a kept voice, an upload profile, a picture style).
3. A code for copying, never for storing: the note stays readable.
4. A seed for what is drawn, plus what was set by hand.
5. Defaults pinned by version (`defaults: <hash>`). A changed default never changes a note made before it. What changes the
   show is pinned; what changes only the control (step, label, suffix) follows the current data.

### Agent tools: the card's operations

One toolset over the store: `kinds`, `things`, `describe`, `set`, `add`, `remove`, `keep`, `version`. An agent and a person
change things through the same code. A role's own toolset keeps only true algorithms (a paint stroke, a physics solve, a
look at the scene).
