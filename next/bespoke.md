# Bespoke code into data

**Status.** Under way. Ghost Notes is a framework that makes things, as Blender is: Blender has no desk or hands in its code,
only the tools to make them, driven by data. Every script that writes a particular thing or show as code is collected in
`src/legacy/bespoke/` (a stack folder above `world/`, its tests in `tests/legacy/bespoke/`), and each is made from data on a
generic engine and deleted. docs.py holds the folder to shrinking (`LEGACY_MOST`, its scripts and its lines: past either fails, under it asks for
the number lowered; docs/structure.md reports the lines in `legacy/bespoke/`, `world/` and `data/`). Made from data so far: the lamp, the switch and the grid (`StatesPart`, Dispatch's rows); the desk's table
(the `episode_desk` part's `table`); every Pipeline card's steps (`data/steps/`; the table's rows hold what its
Episode card shows, `again` and `shown`); the pen's travel (a `travel` setting, not a pace); the pop-up book's rests (its part's
`voiced`, read through `FormatWalk`); one camera arc (`PageShot.arc`); one sentence end (`Manuscript.SENTENCE_END`); the
desk's catalog of things (`data/sets/desk.json`); the game's poses, effects, angles and shots (`data/figures/sticker_book.json`).

**What counts as bespoke.** Code that names a thing a person could make with the framework (a desk, a pen, a card, a die, a
phone, a terminal) or one show's world, where a mechanism belongs (a solver, a layout, a synth, a pose, a camera). The 3D
figures (`FigureBuild` builds any figure from data) and the Environment card are not bespoke; a show's agent pipeline named
after its first show is (made generic, it is named for what it does, never for the show).

## The framework's categories

Every family in `legacy/bespoke/` is a particular use of a few mechanisms, written again each time. Those mechanisms are the
framework; each is one engine in `world/` (or `note/`, `agent/`) driven by rows in `data/`, and a family is converted by
moving what it hardcodes into rows of the engines it uses.

| Category | The engine | What of the legacy is a use of it |
| --- | --- | --- |
| **Things** - what is in a world | `Props` (shapes, parts, materials), `PropRig` (fed by role), `PropMakes` (roles, makes) | dice (needs a `poly` shape), cards, the deck's box (a container that files things), the desk's base, the chair, room boxes, the pen built from cylinders, the book, the legal pad |
| **Sheets** - paper that bends, curls and turns | to build: one sheet shape with a bend law (`SheetBend`, `PaperLight`, `LeafLine` are its pieces) | the legal pad's turn, the bound book's leaf, a clipped photo's peel (three shaders, one curl) |
| **Sets** - where things stand | `SetPart`, `Layout` and its recipes in `data/layouts/` | the desk's, Dispatch's and the table's generators (catalogs, palettes and light recipes in code), the card spreads, a game's seats, the fixed table |
| **States** - a value switched by acts over show time | `StatesPart` | the lamp, the switch, the grid (done); the radar's gain |
| **Acts** - things moved over show time | `Work`, its laws and members (`WorkLaws`, `Motions`, `ActTrack`) | card poses, the deck's shuffles, the dice's playback, the hands' carries, taps and holds, pen gestures, the phones' and tablet's carries |
| **Writing** - marks made on a sheet in time with the voice | the pen's engine (`PenWay`, `PenPlan`, `PenPace`), `WorkWriting`, `SheetWriting` | the pen part and its four paces, the desk's and the letter's grammars, the episode at the desk |
| **Screens** - a picture drawn on a thing's face by a program | `Glass`, `ScreensPart`, `ScreenBrowsing` | the terminal, radar, receiver scope and waterfall, clock, phone screens, printer paper, the tablet's browser |
| **The eye** - where the camera looks | `AttentionPart`, `HeadPart`, `TripodPart`, `PageShot`, `CameraFollow` | the page camera, the book's framing (the browsing and letter arcs are one, `PageShot.arc`) |
| **The spine** - the words heard and the rests the voice takes | `SpinePart`, `SpineState`, `ScriptWalk`, `ScriptGrammar` (a part's marks may be its settings', `marks_named`) | the voice's rests for the pen (written three times), every device's mark handler |
| **Sound** - what is heard | `Synth` and its recipes in `data/sounds/`, `WorkSounds` | the hands' contact sounds (an offline host beside `Synth`'s own hit and scrape), each part's one-shots |
| **Pipelines** - agents making an episode a step at a time | `StepRows`, `ShowProducer`, `KeptSteps`, `AgentToolset`, `NoteAgents` | the table's producer (its steps are rows, `data/steps/table.json`), eight tool sets |
| **Cards** - a format's settings and lists on the panel | `PartRows`, `SchemaForm`, `PropSection`, `MadeSteps` | each format's own rows, Props sections and Pipeline steps |

## How a family is converted

GENERIC FIRST, DATA SECOND: the engine is made generic in code; when no row needs a method of its own, its table has earned
a file. The test for a table in `data/` is one question: could a new row be added, and work, with no code change? If each
new row needs a new method, the table is the code's index and stays beside the code as a typed `const`. The rules every
data file follows are in docs/design.md (the contract, "Data describes things; code describes behavior" and those after
it).

1. Name the engine of each mechanism it uses (the table above), or build the missing generic one (a sheet, a polyhedron, a
   screen program) in `world/`, named for what it does.
2. Move what the family hardcodes - catalogs, sizes, timings, colors, verbs, steps, tools - into rows: a format definition's
   part settings, `data/layouts/`, `data/sounds/`, a thing's description. A row is checked where it enters (an unknown field is
   said, never a silent default).
3. Make the family from the rows. Similar behavior is the bar, not the same frames: what is done better or collapsed into one
   idea is better, and the tests are changed to hold the generic version's behavior.
4. Delete the legacy scripts and lower `LEGACY_MOST`. Each conversion deletes more than it adds: `legacy/bespoke/` falls
   by more than `world/` and `data/` rise.

The code it leaves is typed and fast: rows compiled once into records (`StatesPart.State`), acts indexed once when the script is
read, nothing looked up by name in a frame.

## Next

In order: small generic wins first, each one deleting legacy code, then the families by size.

1. **The pen's paces as one pace**: its numbers rows of the pen part (`ahead`, `blank`, `gate`...), `DeskPace`, `EpisodePace`
   and `LetterPace` gone.
2. **The voice's rests** for the pen as one rule of the spine. The desk's and the book's hand's `voiced` each owe a rest per
   page turn and hand their writes to `PenPace.rests`, but model the nib's travel differently (the book's hand times each way
   between writes, the desk does not) and read the voice at different speeds (`VOICE_WORD` 0.38 and 0.32): one rule means
   choosing one model, judged by their tests' timings.
3. **Sheets**: one bending sheet for the pad, the leaf and the photo.
4. **Screens**: a screen program from data (text grid, scope, flaps), the devices' pictures made by it. Every screen's
   canvas is already one (`Glass.canvas`); what each draws on it is still its own.
5. **The pipeline**: the producer generic. The tool sets' tables stay code (schemas and methods; their words are in
   `rules/`).
6. **Sets**: the desk's, Dispatch's and the table's generators as layout recipes and catalogs in `data/sets/`. The deck's
   catalogs (`TableLook`: frames, rulings, windows, corners, ornaments, pages, reversals, texts) are mostly words an agent
   reads: `data/sets/` or `rules/table/` is still to be decided.
7. **Acts**: the cards, deck, dice and hands as `Work` laws.
