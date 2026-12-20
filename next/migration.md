# Migration: bespoke scripts into artifacts

**Status.** Done: `src/legacy/bespoke/` (147 scripts and 82,500 lines at the start) is gone. What its engines still say of a made
thing is next/consolidation.md's, steps 22 and 23. The engines it built (`Terms`, `GroupLaws`, `Pile`, `Filed`, `Faces` with `FaceShapes`, `Sheet`, `TextGrid`, `Growth`, `CordLay`, `Reach`,
`SightFit`, `PropTakes`, `Draws`, `Described`, `Convex` with `CutSolid`, `Folded` with `Stacked`, `Outlines` with `Trim`, `TypeColumn`,
`SignalScope`, `Waterfall`, `Creased`, `Counted`, `PrintedLines`, `Swept`, `Mounted`, `Handled`, `Keypad`, `Scrolled`, `Quoted`, `Pad`, `RadioBand`, `MenuProgram`, `Typist`, `StoodFolds` with `LayeredDesign`, `OpensShuts`, `SceneRests`, `PrintedAcross`, and the books' own: `OpenLeaves`, `BoundBlock`, `HingedCase`, `OpenMake`,
`LeafTurns`, `BetweenLeaves`, `RolledPrint`, `WireClip`, `LiftedAside`, `WordsRead`, `PicturesRead`, `LookOver`, `CloseSpell`, `PenLines`, `VoiceRests`, `StickPoses`, the hands' `HandLayer` and `HeldOut`, `Moves` with `MarkedScript`, `Legible`, `TopView`, `NamedPlaces`, `LaidFlat`, `PrintedFace`, `WrittenActs`, `Stocked`, `HeldUp`, `DrawnOut`, `ThrownBake`, `SatRound`, `LandKind` with `ModeledLand`, `CutoutWords` with `CutoutStills`, `StillStaging` and `CutoutShow`, `Ledger`, `Dealt` with `DealtPile`, `FoilPrint`, `RoundedSlab`, `PlayedTop` over `HandThrows`, `StoodByHand`, `ShownFlat`, `OverFrame` and `FilmedTop`). Of Fable's order (dist/migration_reports/FABLE-judgments.md, section 8) P1 to P9 are done,
`desk_look` mostly. This note is the whole procedure for emptying it: the rules, one loop every conversion
follows, the gates, when to stop, and the queue in order. next/procedures.md says what an artifact may be written in (rows, a law, a hook, a primitive's key);
next/bespoke.md says why and where the folder stands.

**How to use it.** One run does ONE package of the queue (one script, for a package marked "a script a run"), start to
finish, then reports. Take the first unticked package of your track whose `Needs` are ticked. A package marked `design`
wants the strongest model there is and the author's look at its schema before anything is converted on it; one marked
`mechanical` follows the loop as written.

## The goal, in one line

Upstream keeps engines and primitives. A table, a deck, a desk, a radar, a terminal, a book are ARTIFACTS: data an agent
or a person writes, kept in the Dex or shipped in `data/` as examples. Nobody edits code to change one.

## Rules

These hold in every step. CLAUDE.md's rules hold too (no git writes, tests read-only, nothing heavy on the app's thread,
every word an agent reads in `rules/`).

1. NOTHING NEW IS WRITTEN IN `src/legacy/`. A fix to legacy code is fine; a feature is built on the engine.
2. AN ARTIFACT IS WRITTEN IN FOUR NOTATIONS AND NO OTHER (next/procedures.md): rows, a law (`Formula` terms), a hook (a
   checked shader body, `Ornaments`), a primitive's key. Never GDScript or `Expression` from an agent's text. Never a
   condition, loop or call as JSON keys. Never a grammar inside a string (contract 23). `data/scenes/` is not touched.
3. FRAMEWORK CODE NAMES NO THING AND NO SHOW. A new script in `world/` or below is named for what it does (a sheet, a
   grid of letters, a pile), takes arguments, and reads no format and no part.
4. EVERY CONVERSION DELETES WHAT IT REPLACES, IN THE SAME CHANGE. No second reader kept beside the first, no flag that
   picks the old path, no copy kept "for reference" (git has it).
5. WHAT A PERSON ALREADY MADE STILL PLAYS. A note, an episode's files and a kept prop are read as they are, or moved once
   to the new shape by a one-time migration (as `main._adopt_old_episodes` does). A key that reaches the disk or seeds a
   draw keeps its spelling (contract 30).
6. SIMILAR BEHAVIOR IS THE BAR, NOT THE SAME FRAMES. A test that held frames or a script's insides is rewritten to hold
   what is seen (where things end, what order, how fast, nothing through anything). A property is restated, never dropped.
7. THE LOOK IS THE AUTHOR'S TO JUDGE, AFTER. A change of look or timing is not a reason to stop and not yours to rule on:
   finish, and add a line to "For the author to watch".
8. ONE PACKAGE, ONE CHANGE. The author commits between packages, so each can be taken back alone. Touch only the
   package's scripts, their tests, the data they become and the engine they land on.

## Where each kind of code goes

Every function in a legacy script is one of these. The queue gives each script its main exit; the loop's step 3 sorts its
functions.

| Exit | What the code is | It becomes | Engine (all built unless a track says) |
| --- | --- | --- | --- |
| `rows` | a catalog, sizes, timings, colors, a recipe | a file of an existing kind under `data/` (`Data.KINDS`) | `Data`, `Schema`, `Layout`, `Sets`, `Synth`, `StatesPart` |
| `prop` | a thing built by code | a prop's description (`data/props/NAME.prop.json`) | `Props`, `PropRig`, `PropMakes` |
| `card` | a setting, a list or a section drawn on the panel | a `note` row of the part's `FIELDS`, or a card in `data/cards/` | `PartRows`, `SchemaForm`, `FacetCard`, `EntryCard`, `KeptShelf` |
| `law` | where things are over time | a law (`data/laws/`) | Track C builds `Terms`, `GroupLaws` |
| `face` | what a screen or a printed face shows | a face: layers as rows and one hook | Track D builds `Faces` |
| `hook` | how a sheet bends | a bend: a law of terms and arcs on one sheet (`data/bends/`) | Track E builds `Sheet` |
| `node` | a part or primitive that is generic already, kept in legacy by its family | itself, moved out after the node gate (below) | - |
| `pipeline` | agents making an episode a step at a time, and their tools | not decided (Track F): LEFT ALONE | - |

By the first sort (from each script's header; step 3 confirms it script by script):

| Exit | Scripts | Lines | Share |
| --- | --- | --- | --- |
| `pipeline` | 31 | 20,400 | 25% |
| `law` | 21 | 16,400 | 20% |
| `node` | 26 | 11,400 | 14% |
| `face` | 14 | 11,300 | 14% |
| `rows` | 16 | 8,800 | 11% |
| `card` | 24 | 7,100 | 9% |
| `hook` | 7 | 5,000 | 6% |
| `prop` | 8 | 2,100 | 3% |

## The loop

Every conversion, in this order. Do not skip a step; where a step cannot be done, stop and report (below).

1. **Take a package.** The first unticked one of your track whose `Needs` are ticked. Run `git status --short`: if a file
   of your package shows a change you did not make, another run has it - take the next package.
2. **Read.** The script's header. `python docs.py --who ClassName` (what it names, what names it, the registry rows that
   reach it, the design.md sections it owns - read those sections). `python3 scripts/tests_for.py --names --most 5 PATH`
   (its tests; read each one's header).
3. **Sort it.** List every function of the script under one exit of the table above, with its lines. This list goes in
   your report, not in a file. If more than a third of the script belongs to an exit the package does not name, stop and
   report: the first sort was wrong.
4. **Measure before.** Run the tests of step 2 and see them pass. Note three numbers:
   `find src -name '*.gd' -print0 | xargs -0 cat | wc -l`, the same for `src/legacy/bespoke`, and
   `find data -name '*.json' -print0 | xargs -0 cat | wc -l`.
5. **Write the artifact.** The data file under its kind's folder, checked by its kind's schema (a new kind is a row of
   `Data.KINDS` with its `SCHEMA` beside the engine that reads it, contract 25). Where the engine lacks something every
   artifact of this sort would need, add it to the engine as a primitive with a unit and its control - and say so in the
   report.
6. **Switch and delete.** Point what read the legacy code at the artifact. Delete the legacy functions; a script left
   empty is deleted from disk with its `.gd.uid` (never `git rm`). Remove its rows from the registries that named it
   (`--who` listed them) and from `HANDED_CARDS` in `scripts/autodoc/maps.py`.
7. **Make a second thing.** A small artifact unlike the first, in `tests/fixtures/`, made with no code change, and a unit
   that plays it (`tests/<folder>/NAME_unit.gd`, extends `tests/unit_case.gd`). Its control must fail once. For a `card`
   package the second thing is the card itself drawn by the one form: no fixture.
8. **Run the gates** (next section). Fix what they find.
9. **Lower the cap.** In `scripts/autodoc/maps.py`, `LEGACY_MOST["legacy/bespoke"]`: scripts to the folder's count now,
   lines to its count now rounded up to the next thousand. Run `python docs.py`, then `python docs.py --check`.
10. **Record and report.** Tick the package here. Add a line to "For the author to watch" for each thing that looks,
    sounds or times differently. Then report (below).

## The gates

A package is done when all of these hold.

| Gate | How it is checked |
| --- | --- |
| It compiles | `scripts/check.sh --only compile_check` after every GDScript edit; `--only parse` too when a `class_name` is added, moved or removed |
| Its tests pass | `scripts/check.sh --only "$(python3 scripts/tests_for.py --names --most 5 PATH)"` for each script touched; a second run in the same tree sets `GHOST_CHECK_OUT=dist/check_NAME` |
| The docs agree | `python docs.py` then `python docs.py --check` |
| `src/` is smaller | step 4's first number is lower than before. An engine step is the one exception, and says its lines |
| The legacy code is gone | `grep -rn "OldClassName" src tests data scripts` finds nothing but what you meant to keep |
| A second thing plays | step 7's unit passes and its control fails |
| An old note still plays | for a package that changes what a note or an episode keeps: the test that loads one (its `tests_for` list has it) passes on a fixture written in the old shape |

**The node gate** (a `node` package, instead of steps 5 to 7): `--who` shows it naming no class left in `legacy/bespoke/`
but those leaving with it; its name says what it does, not a thing a person could make; a definition or fixture other
than its first user mounts it. AND IT IS A PROCEDURE, NOT AN ARRANGEMENT: every place, count, order, preference and choice
of what goes where is a row it reads, and its rows make at least two things unlike each other - another kind of thing, not
the first re-measured (a workbench with roots, paper, an arm and cables is the Dispatch desk re-measured). A header
reworded ("a surface" for "the desk") changes nothing. Moved code counts as legacy's in the track's running total until it
is cut down to the procedure: a move that deletes nothing has migrated nothing. A script that fails is not moved: its
arrangement goes to rows on a smaller procedure first, a `design` step where that procedure is not built. Then it moves on disk with its `.gd.uid` and its tests to the folder of what it is
(`world/` unless it names nothing of `world/`), and each `res://src/legacy/bespoke/NAME.gd` in `src`, `tests`, `data` and
`scripts` is rewritten. A part's key in `FormatPart.PARTS` never changes. A script that fails the gate is not moved: what
makes it particular is converted first.

## Stop and report

Stop the package, leave the tree compiling, and report, when:

- The artifact needs a condition, a loop, an array or memory that rows, a law and a hook cannot say. Name the primitive
  that is missing (what it takes, what it gives) and stop: a primitive is added by a `design` step, never invented inside
  a `mechanical` one.
- `src/` would grow.
- A test can only pass by dropping what it holds.
- An engine step has grown past twice the lines its row estimates.
- What a person already made would stop playing and no one-time migration is plain.
- The package's files are being changed by another run.

Do not stop for: a look that changed, a choice of name, a default, a design choice inside the package. Make it, and say
which you made.

## The report

At the end of a run, in this shape, in plain sentences:

- **Package** and whether it is done or stopped (and at which rule).
- **Deleted**: each file or function, with lines. **Added**: each file, with lines, under framework or data.
- **The three numbers** of step 4, before and after, and the track's running total (legacy lines deleted minus framework
  lines added, over every package of the track so far).
- **The second thing**: its file and its unit.
- **Tests run** and how each ended.
- **For the author to watch**: what looks, sounds or times differently.
- **Left**: what of the script is still in legacy, and the exit it waits for.

## The queue

Five tracks touch different files and can run side by side; inside a track, in order. Lines are each script's at the sort.
Two files are every run's: this note (its ticks and the author's list) and `LEGACY_MOST`. Edit them last, reading each
again first, and change only your own line.

### Track A - what is drawn on the panel (`card`; no new engine; mechanical)

A rows script holds three kinds of function. One that DRAWS A SETTING becomes a `note` row of its part's `FIELDS`, which
`PartRows` draws through `SchemaForm` (docs.py's `check_one_form` already fails a slider built anywhere else); a setting
that is a thing's becomes a facet card in `data/cards/` (`FacetCard`). One that LISTS ENTRIES goes on `EntryCard.of`,
`KeptShelf` or `PropSection`. One that MAKES SOMETHING or follows an episode is not panel code: it moves to the part or
member that owns what it makes, or stays and is named in the report's Left.

- [ ] **A1 - rows on the Format card**, smallest first, a script a run: `format_desk` (24, done), `book_hand_rows` (30, done),
  `desk_look_part` (47, done), `episode_pacing` (52, done), `table_rows` (120, done), `episode_desk_rows` (124, done: `EpisodeTopRows`),
  `letter_rows` (173, done: `WrittenRows`), `popup_rows` (327, stopped), `dispatch_rows` (350, done: `LaidTopRows`, dist/migration_reports/A2-laid_top_props.md), `animation_rows` (422, stopped),
  `desk_rows` (549, done: `TopRows`, dist/migration_reports/A1-top_rows.md). `world_rows` (1,524) is the Studio's pipeline - designing its things, making its sounds, keeping its
  plans - with no setting drawn in it: it goes to Track F. Each stop's why is in dist/migration_reports/A1-*.md.
- [ ] **A2 - sections, shelves and windows**, a script a run: `sound_class_shelf` (37, done: with C8), `desk_things` (68, done),
  `sticker_shelf` (77, moved to `world/` by the old gate, still the sticker book's), `design_window` (148, done),
  `table_plan_view` (166, stopped), `episode_script` (250, stopped),
  `world_props` (289), `episode_environment` (328, stopped), `book_props` (360, done: `BoundBookProps`), `dispatch_props` (523, done: `LaidTopProps`, with it),
  `desk_props` (546, done: `TopProps`), `episode_props` (786, stopped). The first four of the things that play roles stand on one
  section, `RoleProps` (dist/migration_reports/A2-role_props.md); what each still has is its own. Each stop's why is in dist/migration_reports/A2-*.md: each
  names a script of Track B, C, D or F still in legacy, and its list is on `PropSection`, `KeptShelf` or `EnvironmentSection`
  already.

RE-SORTED (dist/migration_reports/FABLE-judgments.md, R2), whatever list below still names them: `popup_rows`,
`animation_rows`, `table_plan_view`, `episode_script`, `fixed_table`, `table_build`, `table_things`, `table_set` to Track F;
`card_positions`, `deck_box` to C7; `game_board` to C11; `book_surface`, `clipped_photos_part` (done) to E3;
`popup_layout`, `popup_design` done (`SpreadLayout`, `LayeredDesign`).

### Track B - things and where they stand (`node`, `prop`, `rows`; no new engine; mechanical)

- [x] **B1 - layout primitives** (`node`): `paper_feed` (152), `panel_arm` (258), `cable_lay` (599), `roots` (973). MOVED
  TO `world/` BY THE OLD GATE, NOT MIGRATED (net one line): each is the Dispatch desk's arrangement in code. Steps, by
  dist/migration_reports/FABLE-procedures.md:
  - [x] `roots`: `Growth` (`src/world/growth.gd`, ways `fall`, `trace`, `cross`) and `SurfaceWay`
    (`src/geometry/surface_way.gd`); the roots are four systems of `data/layouts/dispatch.json`'s `roots` row, the second
    thing ivy on a wall round a window (`tests/fixtures/layouts/ivy_wall.json`, `growth_unit`). 973 lines out, 1,334 in:
    the schema and the general surface (any plane, any edge) are most of the difference.
  - [x] `cable_lay`, `paper_feed`: one `CordLay` (`src/world/cord_lay.gd`, ways `route` on `SurfaceWay`, `span` a catenary
    between pins, `fold` on `Fanfold`); the cables and the paper are rows of `data/layouts/dispatch.json`, the second thing a
    garland on four hooks (`tests/fixtures/layouts/garland.json`, `cord_lay_unit`).
  - [x] `panel_arm`: `Reach` (`src/geometry/reach.gd`) and `SightFit` (`src/world/sight_fit.gd`), the arm a prop of seven
    joints (`data/props/monitor_arm.prop.json`), the second thing a lamp over a page (`sight_fit_unit`).
- [ ] **B2 - things built in code** (`prop`), a script a run: `desk_kit` (23, done), `cover_plate` (71, done: `Mounted`, dist/migration_reports/B2-cover_plate.md),
  `dispatch_desk` (138, done: `DescribedTop`, with B3), `book_make` (216, done: `Folded`, `Stacked`, dist/migration_reports/P8-book_make.md), `desk_make` (250, done: `Described`), `table_prop` (264, done: `Described`),
  `dice` (510, done: `CutSolid`, dist/migration_reports/P9-dice.md), `deck_box` (to C7). The thing becomes a `data/props/NAME.prop.json` on `Props.SHAPES`; what
  a person tunes of it stays rows on its card. A shape `Props` lacks is a primitive (a die needs a solid given by its
  vertices): add it to `Props.SHAPES` with a unit, and make a second solid with it.
- [ ] **B3 - sets and catalogs** (`rows`), a script a run: `table_set` (78, stopped), `fixed_table` (141, stopped),
  `desk_dress` (155, done: `TopDress`), `table_build` (219, stopped), `table_things` (295, stopped), `game_board` (done: `PlayedKind`, with C11),
  `desk_light` (336, done: `SetFlames.fit` and the rig, dist/migration_reports/P5-desk_lights.md), `card_positions` (done, with C7), `table_look` (918, to about 630: its general parts are engines, dist/migration_reports/B3-table_look.md), `desk_look` (1,632, done: `DressedTop`, `SetStock`, `SetDown`, `RoomDrawn`, dist/migration_reports/B3-dressed_top.md),
  `dispatch_set` (done: `LaidTop` over `StoodOn`, `SetSpots`, `TakenUp`, `Wires`, `FedPaper`, `RoomShell`, dist/migration_reports/B3-laid_top.md). What may stand in a place goes to `data/sets/` (the
  desk's is there: `data/sets/desk.json`, its schema `Sets`); how it is laid out goes to `data/layouts/` as primitives a
  recipe names (`Layout`); a number drawn from a range is `{"roll": [lo, hi]}` (contract 28), its seed's salt unchanged.
  Words an agent reads of a catalog go to `rules/`.

### Track C - laws for many things (`law`; builds `Terms` and `GroupLaws`)

- [x] **C0 - `Terms`, and the circles put right** (engine; mechanical; about 110 lines in, 30 out). `src/core/terms.gd`,
  `class_name Terms`, static and pure, beside `Formula`. Three steps in this order, each run and passing before the next.
  - THE FAULT. `VerbLaws.LAWS` `circles` names a term `e`: how wide a turn is across, 0.70 to 0.86 of its length.
    `Formula.compile` asks `CONSTANTS` before the names it was handed, so in `cw`, `sin(th) * a * e`, the `e` is the
    constant 2.718 and the term is never read. A turn is 2.718 times as wide across as along, about 3.5 times what the law
    says, and the term's own wander from turn to turn is lost. Nothing refuses it: the law compiles. It plays wherever an
    act's `pattern` is `circles` (`VerbLaws.stroke_opts`) and wherever a prop's `rub` has the `law` `circles`
    (`WorkLaws.rub_at`).
  - **Step 1, what plays today.** In `tests/motion/gesture_unit.gd`, print for `VerbLaws.strokes(7, 8.0)` and for
    `VerbLaws.strokes(7, 8.0, {"law": "circles"})` the `hash()` of what each returns, and its widest `abs(w)` over its
    widest `abs(u)`. Run the unit as its header says and write the four numbers down. The circles' width over length is
    between 1.7 and 2.8.
  - **Step 2, the circles.** In `circles` the term `e` is named `oval`, and `cw` is `sin(th) * a * oval`. Nothing else
    changes. Run: the hash of `strokes` is the one written down, and the hash of `circles` IS ANOTHER - if it is the same,
    the edit did nothing: stop. The circles' width over length is now between 0.6 and 1.05; if it is not, stop. Write the
    circles' new hash down. Add the check that holds the shape, and its line in the unit's header: over
    `VerbLaws.strokes(n, 8.0, {"law": "circles"})` for `n` from 1 to 20, the widest `abs(w)` is under 1.3 times the widest
    `abs(u)`; control: the same tables with `w` times 3.5 are over it.
  - **Step 3, `Terms`.** Both hashes are the ones written down after it.
    - `compile(terms: Array, names: PackedStringArray) -> Dictionary`: `{ok, code, error}` for a list of
      `[name, formula]`. It is the body of `VerbLaws.compiled`, and it also refuses, naming the term: a name used twice; a
      name that is one of `names`, `Formula.CONSTANTS` or `Formula.FUNCS`; more than 64 terms.
    - `work(code: Array, vars: Dictionary) -> void`: each term in order into `vars` (the inner loop of
      `VerbLaws.strokes`).
    - `VerbLaws.compiled` and `VerbLaws.strokes` call them; their own copies go.
    - `Formula.compile` refuses a handed name that is one of its `CONSTANTS`, saying which: the same fault, closed for
      every other caller. No script in `src/` and no row in `data/` hands one. A case in `tests/core/formula_unit.gd`;
      control: the same formula with that name changed compiles.
    - Unit `tests/core/terms_unit.gd`: three terms give numbers worked by hand, and a term named `e` is refused by its
      name; controls: a term naming a later one must not compile, and the refused term under another name compiles.
  - Then take the printing of step 1 out: a law's numbers are tuned by ear, so no test pins them. The shape check and the
    refusals stay.
  - Add to "For the author to watch" the circles' width over length before and after, and where a circle plays.
- [x] **C1 - `GroupLaws`** (engine; design; about 350 lines). Needs C0. `src/world/group_laws.gd`, static and pure.
  - A kind of data: a row `laws` in `Data.KINDS` (`dir` `res://data/laws`, `why` `authored`), its `SCHEMA` here: `label`,
    `blurb`, `takes` (a map of rows with a type, a default and bounds), `terms` (a list of `{name, formula}`), `order` and
    `settle` (each a key, empty for none), `starts` (a map of numbers).
  - `why_not(law: Dictionary) -> String`: "" or why it is refused - every refusal next/procedures.md lists, the `to` check
    worked for 2, 7 and 52 members and three seeds, at `t = 0` and at `t = d`.
  - `baked(law, many: int, d: float, seed: int, takes: Dictionary) -> GroupLaws.Tracks`: a typed record, one
    `PackedFloat32Array` a read-back name a member, 60 a second, and `to` as a `PackedInt32Array`. It is called on a
    worker by whoever plays it (contract 9).
  - `pose(tracks, i: int, t: float, rests: Array[Transform3D]) -> Transform3D`: a lookup and a blend, nothing by name.
  - The names handed and read back are next/procedures.md's, to the letter.
  - First law: `data/laws/cut.json`, as written there. Second thing: `tests/fixtures/laws/fan.json` (members fanned in
    an arc and gathered: no reordering).
  - Unit `tests/world/group_laws_unit.gd` holds, for both: every member at its rest at `t = 0` and at slot `to`'s rest at
    `t = d` (to 0.1 mm); the same seed gives the same tables twice; no member moves more than 5 cm between two moments a
    sixtieth apart. Control: a law sending two members to one slot is refused.
- [x] **C2 - the deck's closed moves** (mechanical). Needs C1. In `deck_shuffle.gd`: `_cut` and `_overhand` become
  `data/laws/cut.json` and `overhand.json`, played through `GroupLaws` where `shuffle_xf` asks; `_cut`, `_cut_split`,
  `_overhand` and `_overhand_to` are deleted. `_overhand_to`'s packets are arithmetic of `i` and `many` (`floor`, `ceil`,
  `min`). The second thing is C1's fan, played on the table by `tests/world/episode_bake_probe.gd`.
- [x] **C3 - an order** (design). Needs C2. `GroupLaws.ORDERS`, a registry: each row a key, its label and blurb, the
  names it hands, and a pure function `(many, seed) -> its tables`. First row `interleave`, from `_riffle_plan`: `to`,
  `clump`, `nth`, `at`. Then `data/laws/riffle.json`, and `riffle`, `_riffle_of` and `_riffle_plan` are deleted. Second
  thing: a fixture law on `interleave` that is not a riffle (two rows of tiles pushed into one).
- [ ] **C4 - a law an agent writes** (design). Needs C2. A shelf `laws/` in the Dex (`Library`, `KeptVersions`,
  `KeptShelf`); a tool that writes one (checked by `GroupLaws.why_not`, the refusal told back as it is) and one that
  shows it played on the real set, a few moments side by side; their words in `rules/` (`check_tools`, `check_words`).
  The second thing is a law an agent wrote through the tool in a test with a stub agent. STOPPED: which job writes a law
  is the author's to say; every toolset with the real set is Track F's (dist/migration_reports/C4-law_tools.md).
- [x] **C5 - stepped laws and a pile** (design). Needs C3. `Terms.work` hands `was_NAME`; `GroupLaws.baked` works a
  stepped law a step after a step and refuses one past its most (members times steps times terms), saying how much
  shorter it must be. `Pile`, a primitive in `world/`: flat things by their places, turns and sizes in, how high each
  lies and how it tilts out, pure. Second thing: a fixture of tiles pushed across a surface by one moving point.
- [ ] **C6 - the wash** (design; the author judges it before it replaces anything). Needs C5. The wash as a stepped law
  on `Pile`. This is the one package where the legacy code stays until the author has watched the law: Rule 4 waits on
  that verdict here and nowhere else. If the law passes 60 terms or needs a second primitive, stop and report. PHASE 1
  DONE (dist/migration_reports/C6-wash_law.md): `data/laws/wash.json` (41 terms, Fable's design), played in place of the
  legacy wash only with the probe's `--law=wash:res://data/laws/wash.json`; unit `wash_law_unit`, second thing
  `tests/fixtures/laws/stir.json`, cost `wash_law_check`. Phase 2 (the switch and the deletions) waits for the author's eye.
- [ ] **C7 - the rest of the deck**, a script a run: `deck_box` (635, to 328: `Filed`, `Stocked`, `DrawnOut`, dist/migration_reports/C7-deck_box.md, C7-stocked.md), `card_deck` (173), `card_actions` and `card_reading` (done: `Moves`, `MarkedScript`, dist/migration_reports/C7-marks_as_moves.md),
  `card_positions` (done: `LaidFlat`, dist/migration_reports/C7-laid_flat.md), `card_faces` (done: `PrintedFace`, dist/migration_reports/C7-printed_card.md),
  `card_pose` (done: `HeldUp`, `DrawnOut`, `Dealt`, dist/migration_reports/C7-dealt.md), `cards_part` (1,614, to 1,166), what is left of `deck_shuffle`. A card drawn, shown and laid is an act of
  `Motions`' laws on a thing; what deals a group of flat things is a part in `world/` that names no card. STOPPED at
  `card_deck` (the sort rule: a brief's deck and the episode's draw, read only by Track F).
- [x] **C8 - hands and what they work**: DONE (dist/migration_reports/C8-hands_set.md). `HandLayer` (its kinds rows, each its
  script), `BallSurface`, `BodySurface`, `PairSurface`, `HeldOut`, `SweptTool` (any tool a verb is done with), `HandsWork`,
  `HandsPart`, in `world/`. `work_acts` (402) is the table's: C7.
- [x] **C9 - sounds made from motion**: DONE, with C8. `ContactSounds`, `SoundClasses`, `SoundClassShelf`, in `world/`: the
  sounds are the hands' set's rows (`data/sounds/hands.json`) made by the music host.
- [ ] **C10 - dice thrown** (`node`): `dice_notation` (261; moved to `world/` as `RollNotation` by the old gate, NOT
  MIGRATED: a grammar in a string - a roll is rows, its notation read at the tool's edge), `dice_bake` (done:
  `ThrownBake`, dist/migration_reports/C11-dice_cutouts_seats_land.md): a throw is bodies stepped and recorded, for any solid.
- [x] **C11 - a game at the table**: DONE: `sticker_poses` (done: `CutoutWords`), `game_diorama` (done: `LandKind`, `ModeledLand`), `game_board` (done:
  `SatRound`, `PlayedKind`), all in dist/migration_reports/C11-dice_cutouts_seats_land.md; `game_ledger` (done: `Ledger`, `CutoutStills`), `sticker_book`
  (done: `StillStaging`, `CutoutShow`), `work_game` (done: `PlayedTop` over its engines).

### Track D - faces and devices (`face`; builds `Faces`)

- [x] **D0 - the `face` hook and `Faces`** (engine; design; about 400 lines). A row `face` of `Ornaments.HOOKS`, its mark
  in a canvas shader of its own. `src/world/faces.gd`: a face is rows - its `size`, its `layers` (each `words`,
  `picture` or `grid`: what, where, in which type face), the `states` it reads by name (eight at most) and `drawn` (the
  hook's body) - drawn on `Glass.canvas`, the hook composing the layers through `layer(k, uv)`. Show time is handed as
  `t`. A body that does not compile is told back as an ornament's is (`Ornaments.compile_errors`). Its test needs a real
  renderer: it is named in check.sh's `GPU` list and judged on pinned frames.
- [x] **D1 - the flip clock** (design; the pilot). Needs D0. `clock_part.gd` (389; gone since, `CountPart` in `world/`): its face as layers and a hook; its
  time a state. `_draw_face`, `_card_half`, `_draw_digits` and `flap_angle` are deleted. Second thing: a fixture face
  that is not a clock (a counter that rolls). IF THE CLOCK'S ROWS AND HOOK TOGETHER ARE LONGER THAN HALF THE LINES THEY
  DELETE, STOP AND REPORT: the face engine is wrong, and no other device is converted on it.
- [x] **D2 - a number from an act into a state** (mechanical). Needs D1. `StatesPart`: a state may take its value from a
  field of its act (a bearing, a time), not only from a word of `values`. Unit in `tests/world/states_unit.gd`.
- [x] **D3 - `TextGrid`** (design). Needs D1. From `terminal_program.gd` (1,125; pure already): a grid of letters played
  from a list of events (print, type at a pace, clear, swap a region), its regions rows. It names no terminal. Second
  thing: a fixture screen that is not a terminal (a pager's two lines).
- [x] **D3b - a face's body in its own file** (mechanical). A face's hook body is `data/faces/NAME.hook` beside its rows
  (`Faces.SCHEMA`'s `drawn` says `"beside": "hook"`; `Data` fills the field from the file, `Data.parsed` a fixture, and a file
  holding both is a problem), never one string in the JSON. Inside an artifact the app
  writes (a prop's `code`, a kept ornament) a body stays a field (dist/migration_reports/FABLE-bends.md, part 2).
- [ ] **D4 - the screens**, smallest first, a script a run. Needs D2 and D3. Each device becomes its prop (there already,
  `data/props/`), its states (`StatesPart`), its face (`Faces`), its sounds (`data/sounds/`) and, where it does something over show time, a
  general engine on a row; its part script goes or keeps only the marks and the acts. A picture made from the heard sound is a layer an
  engine fills, never a hook reading a texture.
  DONE: every device's drawing is a face (dist/migration_reports/P1-P3-parts-and-faces-as-rows.md); where each act turns the eye is rows
  of `AttentionPart`'s `acts` (D4-looks.md); the scope and the waterfall (`SignalScope`, `Waterfall`, D4-scope_and_waterfall.md); the clock
  and the printer (`Counted` and `CountPart`, `PrintedLines`, both parts in `world/`, D4-clock_and_printer.md); the radar
  (`Swept`, `Callout`, its part `SweepPart` in `world/`, D4-radar.md, D4-radar_part.md); the receiver (`RadioBand`, its part in `world/`, D4-receiver.md); the terminal (`MenuProgram`, `Typist`, `Redacted`, its part `ProgramPart` in `world/`, D4-terminal_program.md, D4-terminal_part.md).
  The phones (`Handled`, `Keypad`, `SmallScreen`, `StoryTime`, `CalledOn`, its part `HandsetPart` in `world/`, D4-phones.md, D4-phone_screens.md,
  D4-handset_part.md). LEFT: `screen_plays` (in `world/`, its notes alone now, a video's file being `FilmFiles`'; to be cut down to `NestedShow`).
- [x] **D5 - printed faces**: `card_faces` (1,439, to 718). Its frames and ornaments are rows on `Trim` along `Outlines`, its type rows on
  `TypeColumn` (dist/migration_reports/D5-card_faces.md). What is left is the card itself, with C7.
- [x] **D6 - the tablet**: `tablet_part` (1,498; gone: `Browsed`, its part `BrowsedPart` in `world/`, dist/migration_reports/D6-browsed_part.md);
  how a page scrolls under a reader and what is read off it (`Scrolled`, `Quoted`, dist/migration_reports/D6-scroll_and_quote.md).
  `browsing_part` done: dist/migration_reports/D6-browsing_part.md.
- [x] **D7 - Dispatch's own part and script**: `dispatch_walk` (34), `dispatch_script` (294) and `dispatch` (855) gone: any show walked from
  its script and heard from its sounds (`ScriptPart`, `SynthPart`, `ActsWalk`, dist/migration_reports/D7-script_and_synth.md). The desk
  stands by `LaidTopPart`, its own lights are rows of `OwnLightsPart` (dist/migration_reports/B3-laid_top.md).

### Track E - sheets, pages and writing (`hook`, `node`; builds `Sheet`)

- [x] **E0 - bends and `Sheet`** (engine; design). `src/world/sheet.gd`: one sheet of paper or card, its size, its sides'
  pictures, how it is lit (`PaperLight`), and the bend it names, turned from 0 to 1. A bend is a law worked at each point of
  the sheet: terms and a line of arcs the engine walks (`Terms.glsl` in the shader, `Sheet.at` on the processor;
  dist/migration_reports/FABLE-bends.md), never a shader body. `leaf` is its first bend; a letter folded in thirds
  (`tests/fixtures/bends/thirds.json`) a second thing.
- [x] **E1 - the legal pad's turn** (design; the pilot). Needs E0. `legal_pad.gd` (620): its `SHEET_SHADER` becomes a
  bend. Second thing: a fixture bend that is not a page turn (a card flexed between two fingers). The same stop rule as
  D1: longer than half of what it deletes, stop.
- [x] **E2 - the other sheets**. What was no sheet is cards standing on two leaves and what is made of them: `StoodFolds` (where a
  folded card may stand, and how tall), `LayeredDesign` (`data/layered/`: scenes made in layers, a hand's changes laid over them),
  its part `SpreadLayersPart`; `OpensShuts` and `SceneRests`, their part `BookOpensPart`; `PrintedAcross`
  (dist/migration_reports/E2-popup.md). LEFT in legacy: `popup_rows`, `popup_tools`, `popup_engineer`, `popup_studio` (Track F's kind).
- [x] **E3 - pages and their camera**: every book's pages, hands, camera, binding and photos are parts in `world/` on engines of their
  own (dist/migration_reports/E3-pages_and_book.md).
- [x] **E4 - writing at a desk**: what a camera over a page watches is `WritingWatch` (part `page_framing`); a script written as it is
  read is `WrittenScript` (part `written`) on `WrittenWords`, `HandLines`, `RuledFill` (what goes down a ruled page, the desk
  episode's too), `PenWaits` (the voice held for the pen) and `SteadyVoice`; the letter's numbers are its definition's
  (dist/migration_reports/E4-writing_at_a_desk.md). An episode's acts written on a page
  are `WrittenActs` (part `written_acts`, dist/migration_reports/E4-written_acts.md).

### Track F - the table show's makers and the agents' tools (`pipeline`; NOT STARTED, NOT TO BE STARTED)

`table_producer`, `table_episode`, `table_prompts`, `table_plan`, `table_part`, `table_refine`, `table_state`,
`step_graph`, `episode_card`, `episode_walk`, `episode_rename`, `head_design`, `popup_engineer`, and
every `*_tools`, `table_blueprint`, `table_preview`, `set_scene`, `model_studio`, `popup_studio`: 31 scripts, about 20,400
lines. A step's gathering (a card's siblings, the pictures painted before it) is behavior none of the four notations
says, and a step table in data was tried and returned to code. This track waits for the author's decision
(next/procedures.md, Open). Until then these scripts take fixes only.

## For the author to watch

Each conversion adds a line here: what looks, sounds or times differently, and where to see it.

- Pipelines as rows (consolidation, step 18): one Generate of a card show and one of a game; a plan sent back by hand; a
  game's script window and its pictures' marks; the set dresser's first message.
- Agents apart (consolidation, step 24): one Generate of any show, one Resume, and one Refine each of the note's words, a prop,
  a set's table, a sound and a picture: each should go as before.

- Bends as laws: nothing in a legal pad's page turn (the Letter's pad) or a book's leaf should look or time differently;
  the page's foot tucks under the pad as before.
- C0: a circling turn is about as wide across as along: width over length 2.38 before, 0.85 after (seed 7, 8 s), and
  its shape now wanders from turn to turn. Heard and seen wherever an act's `pattern` is `circles` and wherever a prop's
  `rub` names the law `circles` (ASMR for Influencers' rubs).
- C2: the deck's cut and overhand are played from `data/laws/cut.json` and `overhand.json`: where a cut splits, which way
  it goes and how an overhand's packets fall are drawn differently from the same seed, and an overhand's lifted cards now
  turn from their own rests. Seen in any table show with a deck, at its shuffle (True Tarot).
- D1: the Dispatch desk's flip clock is drawn by `data/faces/flip_clock.json` on the GPU: the same cards, colon, fall and
  bounce, its digits set in the face's grid in the same type face (sized by the grid's cell, so a little narrower than
  before). Seen at each fade up on a time in a Dispatch episode.
- C3: the riffle is played from `data/laws/riffle.json` on the order `interleave`: its cut, clumps and beats are drawn
  from another stream of the same seed, a half's cards lean and turn from their own rests (no longer to one angle), and a
  clump's slip as it lands is a little different. Seen at every riffle, and a jumper's.
- A book's page turn: the end of it, where the leaf comes to lie on the page before, no longer tears or shows another leaf's
  picture. Seen at every turn in Study and in a read book.
- P2: the Dispatch desk's screens and printed faces are data (`data/faces/`): the same pictures, but the Jupiter chart's dots
  fall elsewhere, and the receiver's trace fades a little differently. Every face's soft edges are a shade bolder, the flip
  clock's digits among them.
- B1: the Dispatch desk's satellite monitor hangs on a monitor arm made as a prop: a post, two beams folding behind the panel,
  a gas spring. The monitor itself stands where it did or a few centimeters off. Seen in any Dispatch episode, at the phones' end.
- B2: what holds the Dispatch desk up is a prop: the same pedestals, legs, drawers and handles, painted as props are. Seen only
  where the camera is low, and on the desk's 3D view.
- A2: an entry on a Props card that another make plays reads as before; nothing should look different there.
- E1: a legal pad's page turns by `data/bends/pad_turn.json` on the GPU: the same lift, swing, curl and tuck, each column
  of the page now bent at its own share of the turn (its right corner ahead), where it was blended between its two edges'
  shapes - early in the swing the page fans a little rounder; the writing on a page's face shows faintly through its back
  where light comes from the face's side. Seen at every page turn in a Letter or Proof episode.
- D3: nothing should look or time differently: the terminal's glass is the grid `data/grids/terminal.json` and what is
  drawn on its body is played by `TextGrid` (the same events, renamed `print`, `type`, `retype`).
- The desk's lights (P5): candlelight, lamplight and daylight look as they did; on a note whose Environment was never set up, a
  candle's flicker, when a cloud passes and where the window's patch of sun lies are drawn from another number.
- A desk whose things its number draws (nothing chosen on the Props card) lays them by the packer a chosen one does: beside the pad and
  in the shot, none lost under an open book. A desk lit by candles sets them down first. The lamp stands elsewhere in its band. Seen in
  Letter, Proof, Study, the pop-up book and the tablet.
- What is written on the index cards lies where it did: near the card's top, its lines a pad's rule apart. Seen in a Letter's wide shot.
- A tablet note's desk stands on its Props card as a letter's does: what is on it, taken off, added, turned, refined, and the desk itself.
- The Dispatch desk is laid from rows (`data/layouts/dispatch.json`): everything stands, hangs and runs where it did. Its chair is a prop,
  its back leaning the right way (seen on the little TV). The Props card lists its things in the recipe's order. What the note's Environment
  lights is the same. Seen in any Dispatch episode.
- A flip clock's card is heard slapping down (`leaf`, data/sounds/dispatch.json). Seen on the Dispatch desk as a minute turns.
- The table's and the desk's lines on the Props card are said another way ("a rect top of wood, 190 x 85 cm, eased edge - on legs"), and
  the desk shows Inlay color and Boards run only where it has an inlay or boards.
- Dice (P9): the same dice, their numbers cut finer in the same face. Seen in any tabletop session.
- P8: the desk's stacked books, and a book shut or standing open on it, should look as they did.
- P6: a book's page turns by `data/bends/bound_leaf.json`: the same turn, lit the same. Seen in Study and in a read book.
- D5: a deck's frames look as they did; a vine, a serpent or a cord round a card's edge falls slightly elsewhere and meets itself with
  no seam; a booklet page's lines sit a few pixels elsewhere. Seen in any table show with cards.
- P7: a pop-up book's pieces stand, lean and fold away as they did.
- D4: the receiver's scope and the software radio's waterfall should look as they did. Seen on the Dispatch desk.
- D4: the Dispatch clock, printer, radar, phones, receiver and terminal should look, time and sound as they did.
- E3: the camera over a book, a pad or the tablet should move as it did; a book's cover, blocks, leaves and leaps, and a notebook's
  clipped photos as they lift and curl, should look as they did.
- E4: a letter writes, breaks its lines, turns its pages and is followed by its camera as it did, with two differences: the closing
  fade waits for the pen's last stroke again, and in Proof a drawing that begins a page sits a rule lower, as one on the first page
  does.
- E2: the pop-up book's scenes, floors, cover, opening and close should look and time as they did.
- E1: the Letter's and Proof's pad should lie, take the pen and turn its pages as it did.
- B3: a desk's top, its things, where they lie, its lamp, candles and light, the index cards' words and the pen's rest should be as
  they were: in Letter, Proof, Study, the pop-up book and the tablet.
- D7: a Dispatch episode is read, sought through, rolled again and heard as it was.
- D6: the tablet format's pages and the Dispatch tablet's should scroll and light their words as they did.
- B2: the pop-up book's painted cover should lie on its board as it did.
- C7: cards lie in their box exactly as they did; its lid, and a coin, a button, a marble or a ticket lying with them, are props now (the
  button has its four holes, the marble is glass). Seen in a table show whose cards come from a box.
- C6 (only with the probe's `--law=wash:res://data/laws/wash.json`): the wash as a law - cards move only under a hand, none
  is knocked or thrown, the room is as wide as the table's things leave it, a sweep slides its cards into the pile at their
  slots' height; a deck of 78 bakes in about 4.9 s of a worker (the legacy plan 1.9 s).
- The table's marks, spreads and cards are read, laid and printed as they were, with one mend: a card held sideways with a border has its
  name in the middle (it sat to the left). Seen in a table show with index or recipe cards whose frame is not a written one.
- Cards are pulled from their box, held up, twirled, righted and put back as they were.
- A tabletop session's dice are thrown again, once: the numbers are the session's, where they land is new. Its land, seats and figures
  are as they were. At the picture angle "Waist up" a painted character stands and acts; they walked in place with a still face.
- ASMR for Influencers looks and sounds as it did. Proof writes as it did.
- A2: the design window's buttons (an Episode card's painted design, ✎) no longer take keyboard focus, as no button made by
  `Controls` does. A set file in `data/sets/` with `things` now adds a shelf of its things to the Dex (`SetThings`).
- S2: the Dispatch desk's flip clock and its printer are two rows of one part (`FacePlaysPart`, `data/plays/`): nothing should
  look, sound or time differently. Seen at any fade up on a time and any print.
- S4: cards drawn, swept, shown, laid and turned over on the table, and the pen taken up and put down: the same, but a card laid settles
  its last 2 mm softly.
- S5: the boxes over hidden words on the Dispatch terminal as the lights flicker and go, and the sound of a reply keyed on a phone (each key
  lands up to 0.2 s elsewhere). Nothing else there should look, time or sound different.
- S8, first of all: the deck's wash is the law's. Cards move only under a hand or as they slide on from one; none is knocked away, none is
  thrown out of the spread, and the spread is smaller where things stand close rather than going round them. A show whose first card is a
  jumper no longer washes the deck into it: it springs out of a riffle. A wash the first card comes early on hurries at its end.
- S12: the deck between readings, a card drawn, shown and laid, all as they did; and a lidded box, which now comes in from the side with its cards before it opens.

## Decided

- D1 and E1, judged by eye: mostly okay. Faces and sheets go on.

The open design calls were put to a read-only Fable run; its answers, with the designs to build from, are in
dist/migration_reports/FABLE-judgments.md (C4, bends, `Terms.fast`, the order and settle schemas, the wash, Track F, the
order to unblock A, B, D and E) and FABLE-procedures.md (the old-gate scripts as procedures, and the engines by the gate).

- Bends take numbers as a law does (`takes`: default and range, held to it; `Sheet.state` clamps). DONE.
- `Terms.fast` stays; `Terms.closed` holds its source to numbers, slots and the fixed functions. DONE.
- Orders and settles: `clump` is `half`; what they hand and read are rows with blurbs (`whole` for one value a group); their
  numbers have ranges and NO DEFAULT A THING WOULD RECOGNIZE (a number left out is its range's middle: the riffle's feel and
  a card's size are rows of `data/laws/riffle.json`); a law taking a handed name, or past a primitive's range, is refused; a
  settle is worked once before the first step. DONE.
- `TextGrid`'s typing of a run of dots is the grid's `fill` row (the terminal's in `data/grids/terminal.json`). DONE.
- C4: the Designer writes a law, on a Laws shelf in the Dex that also shows `data/laws/`; buildable without Track F.
- Track F: the step graph stays in code; one agent with tools is the rule for a step's inside (a recommendation; F is not
  started).
- Primitives to queue, in Fable's order: a part whose rows are data (P1), a face layer its owner fills (P2), a layer filled
  from the heard sound (P3), a prop that takes properties (P4), a set's lights as Environment elements (P5), a bend's print
  with a cut-away and a glowing second picture (P6), a sheet's list of points (P7), a hinge that carries its group (P8),
  worker-built printing (P9); the old-gate procedures (`CordLay`, `Reach` with `SightFit`, `Rolls`, the films' records).
- The cards of a show made in episodes (consolidation, step 17): a table note opened on main, a row's redo, the Props and
  Environment cards; the studio's things and sounds; the pop-up's layers under each scene; the cartoon's cast; a script's
  window, and a thing dragged on the set seen from above.

## What the author still has to judge

- C6, the wash as a law, by eye: it gives up knocks, thrown cards and going round standing things (a primitive of flat
  things pushed by moving points, with contact, if they are wanted back).
- Where graduated parts go if `world/` splits (next/legibility.md).
- Circling acts by eye and ear once C0 lands: a turn is about 3.5 times narrower across than it plays today, so the
  sound made from it changes and a circling act's `reach` may want raising.
- The cupped hands (`BallSurface.cup`) stroke unless their act's pattern says circles: whether they should circle.
