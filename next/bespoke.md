# Bespoke code into artifacts

**Status.** Under way, and slow so far: `src/legacy/bespoke/` holds 147 scripts and about 82,500 lines, as many lines as
when it was collected. Its steps are next/migration.md's, in order; what an artifact may be written in is
next/procedures.md's.

**The goal.** Ghost Notes is a framework that makes things, as Blender is: Blender has no desk or hands in its code, only
the tools to make them. UPSTREAM KEEPS ENGINES AND PRIMITIVES, AND NOTHING ELSE. A table, a deck, a desk, a radar, a
terminal, a book are ARTIFACTS: written by an agent or a person with the framework's tools, as data, kept in the Dex
(`user://library/`) or shipped in `data/` as examples. When one is wrong it is made again; nobody edits code.

**Where it is held.** Every script that writes a particular thing or show as code is collected in `src/legacy/bespoke/`
(a stack folder above `world/`, its tests in `tests/legacy/bespoke/`). docs.py holds the folder to shrinking
(`LEGACY_MOST`, its scripts and its lines: past either fails, under it asks for the number lowered; docs/structure.md
reports the lines in `legacy/bespoke/`, `world/` and `data/`).

**Made from data so far.** The lamp, the switch and the grid (`StatesPart`, Dispatch's rows); the desk's table (the
`episode_desk` part's `table`); the pen's travel (a `travel` setting, not a pace); the pen's paces (one pen part, its
`pace` `way` or `ahead`); the voice's rests for every pen (`PenPace.voice_rests`, on one voice, `Manuscript.VOICE_WORD`);
the pop-up book's rests (its part's `voiced`, read through `FormatWalk`); one camera arc (`PageShot.arc`); one sentence
end (`Manuscript.SENTENCE_END`); the desk's catalog of things (`data/sets/desk.json`); the game's poses, effects, angles
and shots (`data/figures/sticker_book.json`).

## What is in the folder

The folder was collected by name: code that names a thing a person could make (a desk, a pen, a card, a die, a phone, a
terminal) or one show's world. The 3D figures (`FigureBuild` builds any figure from data) and the Environment card are not
bespoke. By what the code is, it is eight kinds, each with its own way out (next/migration.md,
"Where each kind of code goes"; the first sort, from each script's header):

| Exit | What the code is | It becomes | Scripts | Lines |
| --- | --- | --- | --- | --- |
| `pipeline` | agents making an episode a step at a time, and their tools | not decided | 31 | 20,400 |
| `law` | where things are over time: a shuffle, a deal, a hand's carry | a law: ordered terms of `Formula` | 21 | 16,400 |
| `node` | a part or primitive generic already, kept here by its family | itself, moved out once it names nothing particular | 26 | 11,400 |
| `face` | what a screen or a printed face shows | layers as rows and one shader hook | 14 | 11,300 |
| `rows` | catalogs, sizes, timings, recipes | files of a kind under `data/` | 16 | 8,800 |
| `card` | settings, lists and sections drawn on the panel | `note` rows and `data/cards/` on the one form | 24 | 7,100 |
| `hook` | how a sheet bends | a `bend` hook on one sheet | 7 | 5,000 |
| `prop` | a thing built by code | a prop's description | 8 | 2,100 |

Rows, cards and props need no new engine. Laws, faces and hooks each need one, built on what is here (`Formula` and
`VerbLaws`' terms; `Ornaments`' checked shader bodies). The pipeline has no way out yet.

## Why it stood still

Content is a thin layer of this code: its literal tables are about 3,000 lines. The rest is behavior, and data that only
describes things (which, how many, where) cannot hold behavior, so a step ended in "a law of its own, so it stays code":
the screens' programs, a sheet's bend, the wash, the pipeline's steps. A script made pure and moved to `world/` is still
code upstream keeps. What gets the folder moving is the two notations an agent already writes behavior in, taken to the
places that need them (next/procedures.md): a law, and a hook.

## The framework's categories

Every family in `legacy/bespoke/` is a particular use of a few mechanisms, written again each time. Those mechanisms are
the framework; each is one engine driven by rows, laws and hooks, and a family is converted by moving what it hardcodes
into them.

| Category | The engine | What of the legacy is a use of it |
| --- | --- | --- |
| **Things** - what is in a world | `Props` (shapes, parts, materials), `PropRig` (fed by role), `PropMakes` (roles, makes) | dice (a solid by its vertices), cards, the deck's box, the desk's base, the chair, room boxes, the book, the legal pad |
| **Sheets** - paper that bends, curls and turns | to build: `Sheet` and the `bend` hook (`PaperLight` and `LeafLine` are its pieces) | the legal pad's turn, the bound book's leaf, a clipped photo's peel, a pop-up's piece |
| **Sets** - where things stand | `SetPart`, `Sets`, `Layout` and its recipes in `data/layouts/` | the desk's, Dispatch's and the table's generators, the card spreads, a game's seats, the fixed table |
| **States** - a value switched by acts over show time | `StatesPart` | the lamp, the switch, the grid (done); a knob, a time set, a target's bearing |
| **Acts** - things moved over show time | `Work`, its laws and members (`WorkLaws`, `Motions`, `ActTrack`); to build: `GroupLaws` | card poses, the deck's shuffles, the dice's playback, the hands' carries, taps and holds, pen gestures |
| **Writing** - marks made on a sheet in time with the voice | the pen's engine (`PenWay`, `PenPlan`, `PenPace`), `WorkWriting`, `SheetWriting` | the pen part, the desk's and the letter's grammars, the episode at the desk |
| **Faces** - a picture on a thing's face, printed or played | `Glass`, `ScreensPart`, `ScreenBrowsing`, `FaceWords`; to build: `Faces`, the `face` hook, `TextGrid` | the terminal, radar, receiver scope and waterfall, clock, phone screens, printer paper, a card's face |
| **The eye** - where the camera looks | `AttentionPart`, `HeadPart`, `TripodPart`, `PageShot`, `CameraFollow` | the page camera, the book's framing |
| **The spine** - the words heard and the rests the voice takes | `SpinePart`, `SpineState`, `ScriptWalk`, `ScriptGrammar` | every device's mark handler, each format's script |
| **Sound** - what is heard | `Synth` and its recipes in `data/sounds/`, `WorkSounds` | the hands' contact sounds, each part's one-shots |
| **Cards** - a format's settings and lists on the panel | `PartRows`, `SchemaForm`, `FacetCard`, `PropSection`, `MadeSteps` | each format's own rows, Props sections and shelves |
| **Pipelines** - agents making an episode a step at a time | `StepPlan`, `ShowProducer`, `KeptSteps`, `AgentToolset`, `NoteAgents` | the table's producer and its tool sets (undecided) |

## What a conversion is held to

next/migration.md has the loop and the gates. In short:

- GENERIC FIRST, DATA SECOND: the engine is made generic in code; when no row needs a method of its own, its table has
  earned a file (contract 27).
- It deletes what it replaces in the same change, and `src/` is smaller after it.
- A SECOND THING proves the engine: an artifact unlike the first, made on it with no code change.
- Similar behavior is the bar, not the same frames; what changed is listed for the author to watch.
- The code it leaves is typed and fast: rows compiled once into records (`StatesPart.State`), a law worked once into
  tables, nothing looked up by name in a frame.

## Next

The first package of each track in next/migration.md: the panel's rows (A1), the layout primitives through the node gate
(B1), `Terms` (C0), the `face` hook (D0), the `bend` hook (E0).

## What the author still has to judge

- How the table show's makers are made (next/procedures.md, Open): the quarter of the folder with no way out.
- The pilots by eye: the flip clock as a face, the legal pad's turn as a bend, the wash as a law.
