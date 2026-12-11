# Migration: `legacy/bespoke/` into artifacts

**Status.** Ready to start; nothing below is ticked. `src/legacy/bespoke/` holds 147 scripts and about 82,500 lines. This
note is the whole procedure for emptying it: the rules, one loop every conversion follows, the gates, when to stop, and
the queue in order. next/procedures.md says what an artifact may be written in (rows, a law, a hook, a primitive's key);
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
| `hook` | how a sheet bends | a `bend` hook on one sheet | Track E builds `Sheet` |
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
than its first user mounts it. Then it moves on disk with its `.gd.uid` and its tests to the folder of what it is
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

- [ ] **A1 - rows on the Format card**, smallest first, a script a run: `format_desk` (24), `book_hand_rows` (30),
  `desk_look_part` (47), `episode_pacing` (52), `table_rows` (120), `episode_desk_rows` (124), `letter_rows` (173),
  `popup_rows` (327), `dispatch_rows` (350), `animation_rows` (422), `desk_rows` (549), `world_rows` (1,334).
- [ ] **A2 - sections, shelves and windows**, a script a run: `sound_class_shelf` (37), `desk_things` (68),
  `sticker_shelf` (77), `design_window` (148), `table_plan_view` (166), `episode_script` (250), `world_props` (289),
  `episode_environment` (328), `book_props` (360), `dispatch_props` (523), `desk_props` (546), `episode_props` (786).

### Track B - things and where they stand (`node`, `prop`, `rows`; no new engine; mechanical)

- [ ] **B1 - layout primitives** (`node`): `paper_feed` (152), `panel_arm` (258), `cable_lay` (599), `roots` (973). Each
  says in its header it is "a primitive a layout recipe sets". Take them through the node gate; a recipe names each by a
  key of `Layout`'s registry.
- [ ] **B2 - things built in code** (`prop`), a script a run: `desk_kit` (23), `cover_plate` (71), `dispatch_desk` (138),
  `book_make` (216), `desk_make` (250), `table_prop` (264), `dice` (510), `deck_box` (635). The thing becomes a
  `data/props/NAME.prop.json` on `Props.SHAPES`; what a person tunes of it stays rows on its card. A shape `Props` lacks
  is a primitive (a die needs a solid given by its vertices): add it to `Props.SHAPES` with a unit, and make a second
  solid with it.
- [ ] **B3 - sets and catalogs** (`rows`), a script a run: `table_set` (78), `fixed_table` (141), `desk_dress` (155),
  `table_build` (219), `table_things` (295), `game_board` (310), `desk_light` (336), `card_positions` (619),
  `table_look` (918), `desk_look` (1,632), `dispatch_set` (1,953). What may stand in a place goes to `data/sets/` (the
  desk's is there: `data/sets/desk.json`, its schema `Sets`); how it is laid out goes to `data/layouts/` as primitives a
  recipe names (`Layout`); a number drawn from a range is `{"roll": [lo, hi]}` (contract 28), its seed's salt unchanged.
  Words an agent reads of a catalog go to `rules/`.

### Track C - laws for many things (`law`; builds `Terms` and `GroupLaws`)

- [ ] **C0 - `Terms`** (engine; mechanical; about 100 lines in, 30 out). `src/core/terms.gd`, `class_name Terms`, static
  and pure, beside `Formula`.
  - `compile(terms: Array, names: PackedStringArray) -> Dictionary`: `{ok, code, error}` for a list of `[name, formula]`.
    It is the body of `VerbLaws.compiled`, and it also refuses, naming the term: a name used twice; a name that is one of
    `names`, `Formula.CONSTANTS` or `Formula.FUNCS`; more than 64 terms.
  - `work(code: Array, vars: Dictionary) -> void`: each term in order into `vars` (the inner loop of `VerbLaws.strokes`).
  - `VerbLaws.compiled` and `VerbLaws.strokes` call them; their own copies go.
  - Before editing, add to the motion units a check that hashes the four tables of `VerbLaws.strokes(7, 4.0)` and of
    `VerbLaws.strokes(7, 4.0, {"law": "circles"})`, and run it to read the two hashes; pin them. After the edit the same
    hashes must hold. Keep the pins.
  - `VerbLaws.LAWS` `circles` names a term `e`, and `Formula` reads `e` as its constant (2.718), so `cw` never reads the
    term: a turn is about 3.5 times as wide across as the term says. The new refusal catches it. KEEP WHAT PLAYS TODAY:
    write the constant where `cw` reads it and delete the unread term, so the pin holds. Whether circles should be as the
    term had them is the author's (below).
  - Unit `tests/core/terms_unit.gd`: three terms give numbers worked by hand; control: a term naming a later one must not
    compile.
- [ ] **C1 - `GroupLaws`** (engine; design; about 350 lines). Needs C0. `src/world/group_laws.gd`, static and pure.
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
- [ ] **C2 - the deck's closed moves** (mechanical). Needs C1. In `deck_shuffle.gd`: `_cut` and `_overhand` become
  `data/laws/cut.json` and `overhand.json`, played through `GroupLaws` where `shuffle_xf` asks; `_cut`, `_cut_split`,
  `_overhand` and `_overhand_to` are deleted. `_overhand_to`'s packets are arithmetic of `i` and `many` (`floor`, `ceil`,
  `min`). The second thing is C1's fan, played on the table by `tests/legacy/bespoke/episode_bake_probe.gd`.
- [ ] **C3 - an order** (design). Needs C2. `GroupLaws.ORDERS`, a registry: each row a key, its label and blurb, the
  names it hands, and a pure function `(many, seed) -> its tables`. First row `interleave`, from `_riffle_plan`: `to`,
  `clump`, `nth`, `at`. Then `data/laws/riffle.json`, and `riffle`, `_riffle_of` and `_riffle_plan` are deleted. Second
  thing: a fixture law on `interleave` that is not a riffle (two rows of tiles pushed into one).
- [ ] **C4 - a law an agent writes** (design). Needs C2. A shelf `laws/` in the Dex (`Library`, `KeptVersions`,
  `KeptShelf`); a tool that writes one (checked by `GroupLaws.why_not`, the refusal told back as it is) and one that
  shows it played on the real set, a few moments side by side; their words in `rules/` (`check_tools`, `check_words`).
  The second thing is a law an agent wrote through the tool in a test with a stub agent.
- [ ] **C5 - stepped laws and a pile** (design). Needs C3. `Terms.work` hands `was_NAME`; `GroupLaws.baked` works a
  stepped law a step after a step and refuses one past its most (members times steps times terms), saying how much
  shorter it must be. `Pile`, a primitive in `world/`: flat things by their places, turns and sizes in, how high each
  lies and how it tilts out, pure. Second thing: a fixture of tiles pushed across a surface by one moving point.
- [ ] **C6 - the wash** (design; the author judges it before it replaces anything). Needs C5. The wash as a stepped law
  on `Pile`. This is the one package where the legacy code stays until the author has watched the law: Rule 4 waits on
  that verdict here and nowhere else. If the law passes 60 terms or needs a second primitive, stop and report.
- [ ] **C7 - the rest of the deck**, a script a run: `card_deck` (173), `card_actions` (268), `card_reading` (448),
  `card_pose` (913), `cards_part` (1,624), what is left of `deck_shuffle`. A card drawn, shown and laid is an act of
  `Motions`' laws on a thing; what deals a group of flat things is a part in `world/` that names no card.
- [ ] **C8 - hands and what they work**, a script a run: `body_surface` (153), `fur_surface` (219), `hand_layer` (237),
  `pen_gestures_part` (300), `held_piece` (359), `pair_surface` (363), `work_acts` (402), `brush_tool` (522),
  `hands_work` (907), `hands_part` (1,604). The verbs are laws already (`VerbLaws.LAWS`): what is left is which thing
  takes which verb (rows) and the layers (`node`, by the node gate).
- [ ] **C9 - sounds made from motion** (`rows`): `sound_classes` (212), `contact_sounds` (699), onto `Synth`'s recipes in
  `data/sounds/`.
- [ ] **C10 - dice thrown** (`node`): `dice_notation` (261), `dice_bake` (344): a throw is bodies stepped and recorded,
  for any solid.
- [ ] **C11 - a game at the table**: `sticker_poses` (230), `game_ledger` (568), `game_diorama` (802), `sticker_book`
  (1,376), `work_game` (2,012). Last in the track, and only once next/tabletop.md's own work has settled.

### Track D - faces and devices (`face`; builds `Faces`)

- [ ] **D0 - the `face` hook and `Faces`** (engine; design; about 400 lines). A row `face` of `Ornaments.HOOKS`, its mark
  in a canvas shader of its own. `src/world/faces.gd`: a face is rows - its `size`, its `layers` (each `words`,
  `picture` or `grid`: what, where, in which type face), the `states` it reads by name (eight at most) and `drawn` (the
  hook's body) - drawn on `Glass.canvas`, the hook composing the layers through `layer(k, uv)`. Show time is handed as
  `t`. A body that does not compile is told back as an ornament's is (`Ornaments.compile_errors`). Its test needs a real
  renderer: it is named in check.sh's `GPU` list and judged on pinned frames.
- [ ] **D1 - the flip clock** (design; the pilot). Needs D0. `clock_part.gd` (389): its face as layers and a hook; its
  time a state. `_draw_face`, `_card_half`, `_draw_digits` and `flap_angle` are deleted. Second thing: a fixture face
  that is not a clock (a counter that rolls). IF THE CLOCK'S ROWS AND HOOK TOGETHER ARE LONGER THAN HALF THE LINES THEY
  DELETE, STOP AND REPORT: the face engine is wrong, and no other device is converted on it.
- [ ] **D2 - a number from an act into a state** (mechanical). Needs D1. `StatesPart`: a state may take its value from a
  field of its act (a bearing, a time), not only from a word of `values`. Unit in `tests/world/states_unit.gd`.
- [ ] **D3 - `TextGrid`** (design). Needs D1. From `terminal_program.gd` (1,125; pure already): a grid of letters played
  from a list of events (print, type at a pace, clear, swap a region), its regions rows. It names no terminal. Second
  thing: a fixture screen that is not a terminal (a pager's two lines).
- [ ] **D4 - the screens**, smallest first, a script a run. Needs D2 and D3: `screen_plays` (250), `printer_part` (313),
  `oscilloscope` (326), `dispatch_screens` (336), `sdr_waterfall` (468), `receiver_part` (505), `terminal_part` (966),
  `radar_part` (1,162), `phones_part` (1,319). Each device becomes its prop (there already, `data/props/`), its states
  (`StatesPart`), its face (`Faces`) and its sounds (`data/sounds/`); its part script goes. A picture made from the
  heard sound (a scope, a waterfall) is a layer the engine fills, never a hook reading a texture.
- [ ] **D5 - printed faces**: `card_faces` (1,439). A card's face, back and booklet page as faces with no `drawn`.
- [ ] **D6 - the tablet**: `browsing_part` (1,236), `tablet_part` (1,498), onto `ScreenBrowsing` (built, in `world/`).
- [ ] **D7 - Dispatch's own part and script** (`rows`): `dispatch_walk` (34), `dispatch_script` (294), `dispatch` (855),
  onto `ScriptGrammar` and the definition (`data/formats/dispatch.json`).

### Track E - sheets, pages and writing (`hook`, `node`; builds `Sheet`)

- [ ] **E0 - the `bend` hook and `Sheet`** (engine; design; about 300 lines). A row `bend` of `Ornaments.HOOKS`.
  `src/world/sheet.gd`: one sheet of paper or card, its size, its sides' pictures, how it is lit (`PaperLight`), and the
  bend it names, turned from 0 to 1. `LeafLine` is its first bend.
- [ ] **E1 - the legal pad's turn** (design; the pilot). Needs E0. `legal_pad.gd` (620): its `SHEET_SHADER` becomes a
  bend. Second thing: a fixture bend that is not a page turn (a card flexed between two fingers). The same stop rule as
  D1: longer than half of what it deletes, stop.
- [ ] **E2 - the other sheets**, a script a run. Needs E1: `book_surface` (95), `popup_layout` (402), `popup_design`
  (516), `clipped_photos_part` (757), `popup_part` (1,066), `bound_book` (1,559).
- [ ] **E3 - pages and their camera** (`node`), by the node gate, as one group once none names a script outside it:
  `page_drawing` (66), `page_drift` (68), `typeset_pages` (98), `book_desk_part` (100), `book_pictures` (176),
  `page_camera` (218), `book_pages` (290), `page_part` (500), `book_hand_part` (576), `page_state` (655), `book_page`
  (702), `book_framing` (1,031).
- [ ] **E4 - writing at a desk** (`node` and `rows`): `desk_state` (32), `pen_state` (46), `desk_script` (420),
  `episode_desk_part` (454), `letter_part` (612), `desk_part` (652), `pen_part` (839), `letter_script` (1,276). What is
  generic goes through the node gate; a format's own marks and grammar go to its definition (`ScriptGrammar`).

### Track F - the table show's makers and the agents' tools (`pipeline`; NOT STARTED, NOT TO BE STARTED)

`table_producer`, `table_episode`, `table_prompts`, `table_plan`, `table_part`, `table_refine`, `table_state`,
`step_graph`, `episode_card`, `episode_part`, `episode_walk`, `episode_rename`, `head_design`, `popup_engineer`, and
every `*_tools`, `table_blueprint`, `table_preview`, `set_scene`, `model_studio`, `popup_studio`: 31 scripts, about 20,400
lines. A step's gathering (a card's siblings, the pictures painted before it) is behavior none of the four notations
says, and a step table in data was tried and returned to code. This track waits for the author's decision
(next/procedures.md, Open). Until then these scripts take fixes only.

## For the author to watch

Each conversion adds a line here: what looks, sounds or times differently, and where to see it. Nothing yet.

## What the author still has to judge

- Track F: a step graph in code, or one agent working from `rules/` with shared tools.
- The schemas of the three `design` engines (C1, D0, E0) before conversions land on them.
- D1 and E1 by eye: they decide whether faces and sheets are worth the rest of their tracks.
- C6, the wash as a law, by eye.
- Where graduated parts go if `world/` splits (next/legibility.md).
- The hands' circles: as wide across as they play today, or as their law's unread term had them (C0).
