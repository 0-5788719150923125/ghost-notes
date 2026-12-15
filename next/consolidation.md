# Legacy emptied: a framework that names no show

**Status.** Every step is done (0 to 24, reports in dist/migration_reports/): `src/legacy/` is gone; the shows are definitions, rows and pipelines; every scene is a declaration on the layer kinds of `src/layers/`; and everything that is an agent's is in `src/agent/`, asked through `Asking`, so the app is whole with nobody to ask. `src/world/` holds 359 scripts and about 168,000 lines. This note is the whole procedure: what is so and the code it rests on, the primitives, a gate to pass before any script or data kind is created, how to work in bulk, the steps in order, and what is decided.

**Next.** Nothing: the leftovers are each report's "Left" and "For the author to watch".

**How to use it.** A worker takes the first unticked step of section 7, does it by the batch loop of section 6, writes its report, ticks it, and takes the next step without asking. Sections 1, 5 and 6 are read before every step. The step's own text is the scope: nothing outside it is changed. NOTHING HERE WAITS FOR AN ANSWER: every check says what to do whichever way it comes out, and every open call has a default the worker takes and writes down (section 13 has those already made). A RUN DOES NOT END BECAUSE THE STEPS ARE TICKED: it ends when `find src/legacy -name '*.gd'` prints nothing, step 23's list is empty and step 24's two checks pass. Until then the last step sends the worker back to what is left.

## 1. The job, and what is not the job

THE JOB ENDS WITH `src/legacy/` GONE AND A FRAMEWORK IN ITS PLACE THAT NAMES NO SHOW AND NO MADE THING. Upstream keeps engines and primitives; a table, a deck, a step of an episode, an agent's tool, a scene of the visualizer are artifacts, said in next/procedures.md's four notations (rows, a law, a hook, a primitive's key) and kept in `data/`, `rules/` and the Dex. Making two scripts that do the same thing into one is a means to that, and was stage one.

THE FRAMEWORK RUNS WITH NO AGENT. Ghost Notes is an app and a framework; agents are a dependency plugged in at one seam, never logic inside an engine. Everything that is an agent's (asking a model, what it is told and shown, its tools, its reply read as a reply, who does a job, a chat with one) lives in `src/agent/` and nowhere else, and nothing that plays, edits or exports needs one. Step 24 lands this; from now on no new script of a framework folder names an agent's class, and no step puts an agent where a person or the app did the thing before.

Every legacy script ends one way: DELETED, with what it did in two places.

- **Its arrangement** (which, how many, where, how big, in what order, who is told what, which tool does what) is rows in `data/` or words in `rules/`, read by an engine that is there already or by one this step grows.
- **Its procedure** (what no row, law or hook can say) is a method on the primitive that already owns that subject, or a new primitive that passes section 5's gate, in the folder of what it is (never `world/` by default: a maker of steps is `note/`'s, a tool's run is `agent/`'s, a form is `ui/`'s or `format/`'s, generative form is `geometry/`'s).

A step is done when its listed scripts are deleted, every shipped thing it names runs on what replaced them, the second thing of the gate is made, and its tests pass. Not the job, and counting for nothing: a script moved or renamed with its nouns still in it; a header reworded; numbers put in JSON while the code that reads them still knows what they are for; a show's own engine (new scripts only that show's part reaches, driven by a kind whose rows are that thing's anatomy); a script left because only one show uses it, because no duplicate would end, or because its question differs from a neighbor's. WHERE THE ONLY USER IS ONE SHOW, THAT SHOW BECOMES DATA AND THE ENGINE UNDER IT BECOMES GENERAL: that is the work, not a reason to leave it.

During a step, never:

- Create a script in `src/` or a row of `Data.KINDS` without passing the gate of section 5. The step's text names every script and kind it creates; anything else is a gate question.
- Write a class with fields like `t0`, `dur`, `at`, `when`, `secs`, or a `pose(t)` that blends two transforms, inside an engine. Section 4 says where each of those lives.
- Fix, tidy, rename or re-document something the step does not list. Write it under "Seen, not touched" in the report.
- Begin a step before the one before it has passed its tests and has its report, or make a "small improvement while here".
- Write a plan, an analysis or a notes file. Thinking goes in the reply; the report goes in `dist/migration_reports/S<N>-<name>.md` at the step's end.
- Touch `scripts/check.sh` or `scripts/test_cache.py` (every test would run again), change a declaration already in `data/scenes/` or rename any scene's file, touch `CLAUDE.md` but for the line a step's end allows, or take a legacy script before its step (section 11).
- Run a test after one edit, the full suite, a GPU test or a render (section 6 says what runs when).
- Stage, commit or `git checkout` anything. The author commits when they choose; no step waits for a commit, and each report lists its files so the steps can be committed apart.

NEVER STOP TO ASK, AND NEVER END A RUN ON A QUESTION. The author is asked nothing. What to do instead:

- **A "Confirm first" check comes out the other way.** Its step says what to do then. Take that path and write which under "Decided" in the report.
- **A choice this note does not settle** (a name, a default, a row's shape, which of two primitives a behavior lands on). Make it, by section 3's rows and section 5's gate, and write it under "Decided" with one sentence of why. Where two shapes are both large and the choice shapes later steps, put both to one read-only run of the strongest model (`claude -p --model claude-fable-5-2`, handed the two shapes and the files they touch), take its answer, and go on.
- **One user cannot be switched** (it will not compile after three rounds of fixes, or it would stop something a person made from playing). Put that one user back on its old code by hand, whole, leave that old code undeleted for it, finish the step for every other user, and name it under "Left" with what it needs. The tree compiles before the report is written.
- **A whole step cannot land.** Leave what the add pass added (it breaks nothing), write under "Left" what blocks the rest, tick nothing, and take the next step that does not need it (section 7's "Needs" lines say which).
- **A look, a place, a timing or a sound changed.** It is not a problem to solve. Finish, and add a line to "For the author to watch".

## 2. What is so, and the code it rests on

1. **The app has one schedule for acts, and six parts each index it again.** A script-walked show's acts are `Format.ActPlan` (`src/format/format.gd`: `acts`, `t0`, `sp`, `chars`), held by `format.held_plan()`. `HandsetPart._p`, `BrowsedPart._p` are the same twelve lines; `_acts_changed` is written six times (`browsed_part`, `handset_part`, `pictures_part`, `printer_part`, `program_part`, `screens_part`); `_word_t0`, `_word_t1`, `_on_reading` and `_heard_as` twice or three times each.
2. **Each engine keeps a private record of when.** `Dealt.Event` (`way`, `t0`, `s`, `off`, `wait`, with `at(u)` and `now(t)`), `Counted.Set`, `LinePrinter.Print`, `Swept.Leg` and `Swept.Turn`, `Handled.Move`, `HandThrows.Throw`, `StoodPieces.Step`, `FilmedTop.Want`, `Browsed.Moments`, and a `when: Callable` in `StoodPieces`, `ShownFlat` and `PlayedTop`. All say: act i begins at a time, at a speed, and its own phases follow.
3. **A thing going from one place to another is solved about ten times.** `Work`'s `carry` law (`src/world/work.gd`, with `Work.places`: named transforms over show time) is the shared one. `HandsetPart.work_acts`, `BrowsedPart.work_acts` and `LiftPart.work_acts` each build its acts by hand (the same `{"_ch": "t%d:pose", "_ti", "law", ...}` literal), and each writes the same `work_places()` round the same desk-root inverse. Beside it: `Dealt._drawn`, `_swept_to`, `_picked_up`, `_laid_down`, `_turned`, `_up_from`; `DrawnOut.raised`, `out_of`, `into`; `StickPoses.lifted`; `StoodPieces.pose`; `ShownFlat.tick`; `HandThrows._at`; `TakenUp.route` on `CarryWays`. Every one is "hold at a pose until a moment, then ease to the next pose, rising by a sine on the way".
4. **A device part is one protocol written seven times.** `CountPart`, `PrinterPart`, `SweepPart`, `ReceiverPart`, `ProgramPart`, `HandsetPart` and `BrowsedPart` each do: make an engine from a data row (`mount`), read the acts into the engine's events, hand a face its states (`pose`), answer `sounds()`, `feeds(t)`, `look_timed(i, look)`, `stood(on)`, and a script's marks (`mark_*`, `walk_state`). `CountPart` (194 lines) and `PrinterPart` (133) are almost nothing else. Dispatch's definition (`data/formats/dispatch.json`) tells `count` and `printer` everything by rows, and tells `phones`, `tablet`, `terminal`, `radar` nothing: those are code.
5. **A top is set out by three builders and four packers.** `DressedTop` (desk formats, `SetDown.lay` on `Layout.pack`), `LaidTop` (Dispatch, `Layout.stand` and `StoodOn.pack`), the table (`legacy/bespoke/table_things.gd` on `LayoutPlacer.place`), and `Spread.spot` (`SetPart`). All read a recipe of `data/layouts/` through `Layout`. Their Props-card sections (`TopProps`, `LaidTopProps`, `BoundBookProps`) and Format-card rows (`TopRows`, `LaidTopRows`, `EpisodeTopRows`) repeat each other on `RoleProps`.
6. **The eye is scheduled three ways.** `AttentionPart` settles looks (`{t0, t1, spot, hold, linger, sticky}`); `FilmedTop` plans `Want`s (a camera, a rank, a stretch) and paces them itself; `PageCameraPart` is handed a `PageShot` by `BookFramingPart` (861 lines), `PageFramingPart` on `PageWatch`, and `PageSight`.
7. **A script with marks is walked by four walkers.** `ScriptWalk` (`src/world/script_walk.gd`, marks answered by parts), `MarkedScript` with `Moves` (`src/format/`), `WrittenScript.parse`, `WebScript`. `ScriptGrammar` is shared by all four; the walk is not.
8. **Thirty data kinds hold one file.** Thirteen of them are one device each (`counts`, `printers`, `sweeps`, `bands`, `programs`, `grids`, `typists`, `handsets`, `screens`, `keypads`, `browsed`, `scopes`, `waterfalls`): the engine's schema is the device's settings.

## 3. The primitives

Twelve behaviors cover `world/` and what is left of the deck and the table. Each grows from code that is there. "Lands here" names what merges in; section 8 has every script.

| # | Behavior | Primitive | Takes | Gives | Grows from | Lands here |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | When each act happens | `Format.ActPlan`, read through `PlanPart` | the script's acts, the words heard | act i's start, speed, span; a word's times | `Format.ActPlan`, `SpineState` | every engine's event class; six parts' indexing |
| 2 | A thing through places over time | `Handled` (who is where, one move at a time), ways as rows on `CarryWays`, `Work`'s `carry` for a set's things | moves `{thing, from, to, t0, dur, way}`, places as transforms over time | a pose at any time; whether it is held; the acts `Work` plays | `Handled`, `CarryWays`, `Work.places` | `Dealt`, `DrawnOut`, `TakenUp`, `StickPoses`, `StoodPieces`, `ShownFlat`, `LensPages`, `LiftPart`, the carries of `HandsetPart` and `BrowsedPart` |
| 3 | Many members moved by one law | `GroupLaws` | a law (`data/laws/`), members' rests, a seed | each member's pose at any time | `GroupLaws`, `Terms` | the deck's moves; a run of things each a beat behind the last; `LeafLeap`'s heap and fan (confirm) |
| 4 | A number or a color over time | `Channel` | keys `{t, v, ease}` and a type | the value at any time | `Channel`, `Ease` | `StatesPart.value_in`'s easing |
| 5 | What a face shows over time | `Faces` drawn, a `FacePlay` saying what | a row of `data/plays/`, the acts that concern it | states and fills for a face, what is heard, what a prop's parts follow | `Faces`, `TextGrid`, `Counted`, `LinePrinter`, `Swept`, `RadioBand`, `SmallScreen`, `Scrolled` | the seven device parts |
| 6 | Characters landing ahead of a voice | `PenPace` (`taut`), `Typist` | text, the words' times, a hand's numbers | each character's moment | `PenPace`, `Typist` | `Keypad`, `Browsed.box_typing` |
| 7 | A set laid from a recipe | `LaidTop` over `Layout`, `StoodOn` and one packer | a recipe of `data/layouts/`, a number, what the note chose | things stood, their spots, what the Props card lists | `LaidTop`, `Layout`, `LayoutPlacer`, `StoodOn` | `DressedTop`, `TopDress`, `SetDown`, `Spread`, the table's `table_things` and `table_look` |
| 8 | Flat things lying | `FlatLay`, `Pile`, `Filed`, `LaidFlat` | sizes, counts, a shape's formulas | where each lies, how high, what overlaps | themselves | `DealtPile`, `Stocked` |
| 9 | Where the eye is | `AttentionPart`'s looks; `PageCameraPart` with one `PageWatch` | looks `{t0, t1, spot}`; a page's reading position | the camera each frame | `AttentionPart`, `CameraFollow`, `PageShot` | `FilmedTop`, `PageSight`, `BookFramingPart` |
| 10 | A script with marks, read aloud | `ScriptWalk` on `ScriptGrammar`, marks as rows | the note's words, the definition's marks | the acts, the voice's text, the rests | `ScriptWalk`, `Moves` | `MarkedScript`'s walk, `WrittenScript.parse`, the parts' `mark_*` handlers |
| 11 | Paper | `Sheet` (bends), `Folded`, `Creased`, `HingedCase` | a sheet, a bend, a turn | where each point is | themselves | nothing more |
| 12 | A thing built from its description, and acts on a set's things | `Props`, `PropRig`, `PropMakes`, `Described`, `PropTakes`; `Work` and its members | a description; acts and laws | a built thing; its parts' poses | themselves | `DescribedDesk`, `RoomShell` |

Three families are kept as they are, each one feature several formats name: the bound book (five formats), a page written by a pen (three), hands nobody sees (the Studio's members of `Work`). One family is a single show under general names, a session played on a top (`PlayedTop` and what it hands to): it takes no new work until a second kind of session ships, and its members that pose things or plan cameras leave by steps 4 and 7.

## 4. Time and motion: one form

There is one form for "this thing does this, from here to there, over this time", in three records. Every engine uses these and defines none of its own.

**An act placed** is `Format.ActPlan`'s row i: `acts[i]` (its `kind` and fields), `t0[i]`, `sp[i]`. A phase inside it is seconds at speed 1: show time is `t0[i] + secs / sp[i]`. A table show's schedule (`[{a, t0, s}]`, `ReadingFollower.place`) is the same record and is read the same way. An engine is handed the acts that concern it; it never keeps a `when` callable or an event class.

**A move** is `Handled.Move`: `{thing, from, to, t0, dur, slot, way}`. `from` and `to` are names of places. A place is a transform over show time, answered by whoever has the set (`Work.places` is this already: `{name: Callable(T) -> Transform3D}`). `Handled.lay` keeps a thing's moves one after another. One thing is in one move at a time; between moves it is at the place it went to.

**A way** is how a move goes between its two places: a row of `data/ways/`, keys in order, each measured from a place.

```json
{"label": "Drawn off a pile",
 "blurb": "Slid off the top, turned over as it rises, then brought to where it is held.",
 "keys": [
  {"at": 0.45, "on": "from"},
  {"at": 1.0, "on": "from", "by": [0.0, 0.004, 0.05]},
  {"at": 1.9, "on": "from", "by": [0.0, 0.089, 0.085], "turn": [0.0, 0.0, 180.0]},
  {"at": 2.8, "on": "to", "ease": "smooth"}]}
```

- `at`: seconds into the move at speed 1. The last key's `at` is the way's own length; a move of another length scales them.
- `on`: the place the key is measured from: `from`, `to`, or a name the mover hands for this move (`clear`: slid out from under what lies on it; `over`: above a rim).
- `by`: meters from that place's origin, the set's space. `turn`: degrees about the place's own x, y, z, laid on its turn. Between two keys on one place, `turn` goes as degrees (so 540 is a turn and a half); between two places, the short way round.
- `ease`: an `Ease` kind, as a `Channel` key's. `arc`: meters the stretch into this key rises at its middle. `turn_from`: the share of the stretch after which it turns.
- A row may name a primitive in place of keys (`"by_way": "carry"`, `"arc"`: `CarryWays`' searched ways, which ask the set what is clear).

The evaluator is one function, `CarryWays.keyed(way, anchors, secs) -> Transform3D`: find the stretch, resolve its two keys from `anchors` (`{name: Transform3D}`, resolved by the caller at this moment, so a place that moves with the eye moves the thing), ease, blend, add the arc. `Handled.pose(thing, t, anchor)` calls it for the move under way. A set's thing is played by `Work` instead, which keeps it clear of what stands in its way: `Handled.work_acts(thing_of)` gives the acts.

A way's keys are not a `Channel`, because their values move with their places; they use `Channel`'s eases. A number over time whose keys are fixed (a state, a level, a color) is a `Channel`.

What stays outside this form, and why: many members moved together and reordered (a law, `GroupLaws`); bodies that collide (`ThrownBake`, `WorkPhysics`: stepped once, read by lookup); a hand's working motion on a surface (`VerbLaws`, a law at each moment); a sheet's bend (`Sheet`). Those four and the form above are every way a thing moves.

## 5. The gate: before any new script or data kind

Before creating a file under `src/` or a row of `Data.KINDS`, whether or not a step names it, answer these five in the reply. All five must pass. A NEW SCRIPT IS THE EXCEPTION: what comes out of legacy is composed from mechanisms other things already use (a thing moved between places is `Handled` and a way; a thing with a lid is props and moves; a face is `Faces`; a group mixed is `GroupLaws`; what is kept in what is `Stocked`), each grown by a method or a row option where it lacks something. One legacy script becoming one new script is the sign that it was renamed, not taken apart.

1. **No noun.** Say what it does in one sentence with no name of a made thing: card, deck, box, phone, tablet, terminal, radar, receiver, clock, printer, book, page, pen, pad, desk, table, die, piece, map. If the sentence needs one, it is that thing's rows, not a primitive.
2. **No twin.** Find the row of section 3 whose "Takes" and "Gives" fit it. Run `python3 docs.py --who` on that row's primitives and read their methods. If one takes the same and gives the same, the work is a method or a row option on it.
3. **A second thing, in this step.** next/procedures.md's test: an artifact unlike the first, made on it WITH NO CODE CHANGE. Where the app ships two things that would run on it, both are converted in this step. Where it ships one (a deck, a table, a step graph), the second is made in this step as data alone: a definition unlike the first in every row that can differ (other counts, other sizes, other order, other names), kept under `tests/fixtures/`, run by the primitive's unit and stood once in the real part by its check. The second thing is written AFTER the code is finished; if it needs a line of code, the code is not finished. A copy of the first with numbers changed is not a second thing.
4. **No private clock.** It has no field or class for when something begins, how long it takes or how fast it goes, and no function that blends two poses over a share of time. Those are section 4's.
5. **Reached alone, by another kind of thing.** A format's definition can name it by itself, without the scripts that came out of legacy beside it, and a thing of ANOTHER KIND runs on it when the step ends: a lidded tin nothing is dealt from, a face printed on a prop, a fan of leaves mixed by a law. Two decks are one thing; so are two tables. A script only one part can reach, read through a schema that is one thing's anatomy (its pile, its box, its lid, its page), is that thing under another name, however its header is worded. A sentence that needs "the hollow thing they are kept in" has a noun in it.

A data kind needs two files when the step ends, the second by test 3. With one file and no second thing to make, its rows go in a file that exists: the thing's `data/props/NAME.prop.json`, the definition's `settings`, the recipe in `data/layouts/`, or the row of the primitive it feeds (`data/plays/`, `data/ways/`).

When the gate fails, in this order: (a) add the method or the row option to the primitive of test 2; (b) split it: what failed test 1 is the thing's rows, and what is left is tried again; (c) what still cannot be said in rows, a law or a hook is a primitive earned the other way procedures.md allows (the first thing cannot be said without it): it takes arguments and gives a result, reads no format and no part, is named by a registry key in the thing's rows, and has its second thing by test 3. Never create it under a more general name with the thing still inside. For a script of `world/` that fails, (d) leave it, write under "Missing" what is needed, and go on. FOR A SCRIPT OF `src/legacy/`, LEAVING IT IS NOT ONE OF THE PATHS: it is taken apart by (a) to (c) in its step, or, where that breaks something a person made, put back whole and taken up again in step 18 or 21.

## 6. Working in bulk

A step is three passes and five runs. Never one edit, one test.

**What each run costs on this machine** (seconds, from `dist/check/.times`):

| Run | Cost | Holds |
| --- | --- | --- |
| `scripts/check_scripts.sh [paths]` (step 0 makes it) | 0.3 to 5 a script | the scripts given load with the typing rules; not their callers |
| `scripts/check.sh --only parse` | 16 | a `class_name` added, moved or removed is registered |
| `scripts/check.sh --only compile_check` | 58 | every script compiles, callers too |
| units by name: `godot --headless --path . --log-file <scratch> --script res://tests/world/world_units_check.gd -- --only=a_unit,b_unit` | a few each | the units named, in one process |
| `world_units_check` whole | 428 | all 143 world units: once a step at most, in the background |
| `dispatch_check` 212, `letter_check` 119, `dispatch_audit_check` 80, `popup_check` 52, `tablet_camera_check` 45, `table_work_check` 40, `cards_check` 29, `dispatch_seek_check` 28 | as said | the shows |
| `table_place_check`, `paint_check` | 642 each | never, unless the step lists them |

**The loop.**

1. **Read pass, no edits.** Read every file the step touches, the headers of its tests, and the design.md sections `--who` names. Write in the reply the list of edits, file by file. Run the step's "Confirm first" checks; each says which path to take either way.
2. **Record before** (where the step has a "Record" line): start it in the background and go on.
3. **Add pass.** Write everything new: the primitive's methods, the data rows, the unit that holds old and new to the same answers (below). Change nothing that exists, so nothing can break. Then `scripts/check_scripts.sh` on the new and changed files, and the step's units by name, in one process.
4. **Switch pass.** Point every user at the primitive and delete what it replaces, all files, one after another, running nothing between them. Then, in this order, each once: `scripts/check_scripts.sh` (no paths: every script changed since the last commit); fix everything it lists in one pass; `--only parse` if a `class_name` changed; `--only compile_check`.
5. **Prove.** One `scripts/check.sh --only "<the step's list>"` in the background, its output to a log watched by Monitor. Fix every failure it lists in one pass, then run only the failed ones again. Record after and diff, where the step records.
6. **Close.** `python docs.py`, then `python docs.py --check`. Tick the step. Write the report.

Rules that keep it fast:

- A run's failures are a list. Fix the whole list before any run is repeated.
- The same change in three or more files is one script, not three edits: a Python file in the session's scratch folder that takes the paths, prints each hit with `--dry`, and rewrites with word-boundary patterns. Read `git diff --stat` after it. Step 1 is done this way.
- The tree is the one the author runs the app from. The add pass cannot break it. The switch pass can: do it in one sitting, and do not begin it with less than the whole of it read and listed.
- A WAIT IS WORKED THROUGH. While a background run is going, do the next batch's read pass and write its edits as a script in scratch, unapplied; apply it when the run ends. Do not edit the tree during a run: the test cache records what a test read, and a test can fail for a change that is not in the batch. A turn does not end on a run while a batch is left to prepare.
- A STEP TAKEN IN BATCHES IS PROVED ONCE. Between batches, in the foreground: `scripts/check_scripts.sh` on what changed and on the scripts that call it, the units by name, and at most three tests (`python3 scripts/tests_for.py --names --most 3 PATH`). The step's whole list, the unit folders whole, the records and the docs run once, after the last batch. A batch is as much as can be read and listed whole (a script and its users), never a function.
- `compile_check` is run at most twice a step unless it fails. `parse` only for a `class_name`.
- A list of more than six tests runs with `--jobs 2` while `free -g` shows 8 GB available; otherwise one at a time. Never more than two: other sessions run their own tests in this tree.
- A test that fails because a look, a place or a timing changed within "similar behavior" is restated to hold what is seen; it is not a reason to stop, and the change goes on the author's list.
- Every hand-run `godot` takes `--log-file` into scratch, runs under `nice -n 19`, with `scripts/no_dialogs` first on `PATH`.

**Old and new held together.** The engines merged here are pure functions of show time, so parity needs no show: in the add pass the engine's own unit gains a case that asks the old function and the new one the same questions (every thing, every tenth of a second over a fixture's length, three seeds) and fails where they differ by more than the step's tolerance. It runs in seconds, by name. In the switch pass, as the old function is deleted, the case is restated as a property of the new one alone (where it ends, what order, how fast, nothing through anything) with its control.

**A show recorded before and after.** For a step that changes a part, `tests/show/pose_record_probe.gd` (step 0) writes where every thing and the eye stand through a fixture show; `scripts/pose_diff.py` says the largest gap for each thing and when. One run before, one after. It informs: the step says what gap is expected.

**More hands than one.** Stage three (steps 19 to 21) shares no source file with stages two and four, so it is taken by agents the worker starts while the worker itself goes on with its own step. The worker is the lead: it starts them, reads the head of each report as it lands, and never waits for one.

- **Who takes what.** One agent takes step 19. After its sort, step 20 goes two agents at a time, each a group of the sort that shares no form and no layer kind with the other's. Step 21 is the lead's, with its full suite, once stages two and three are both through. Steps 16 to 18, 22 and 23 stay with the lead: their files overlap.
- **An agent's files.** Only `src/legacy/scenes/`, `src/legacy/geometry/`, `src/scene/`, `src/geometry/`, `src/stage/`, `data/scenes/`, `tests/legacy/scenes/`, `tests/scene/`, and its own report. In the roster and the layer registry it changes only its own scenes' rows, one row an edit. The lead alone edits this note, CLAUDE.md and `scripts/autodoc/maps.py`, and runs `docs.py`.
- **An agent's brief.** Its step's text here, sections 1, 5 and 6, its list of scenes, the files above, and the rules that hold for everyone: the live tree, no git writes, no job that reaches a model, a painter or a host, no polling, a `godot` run as section 6 says. A brief asks for the work and its report, never for an account of how it was thought out.
- **Tests beside each other.** Each agent runs with a `GHOST_CHECK_OUT=dist/check_<name>` of its own, one test at a time; the lead keeps `--jobs 2`. No more than three workers run `godot` at once.
- **A failure that is another's.** `compile_check` reads the whole tree: where it fails in a file outside a worker's own, that worker changes nothing there, goes on, and runs it again after its next batch; where it still fails, it tells the lead in its report.

## 7. The steps

In order, one after another without asking. The app works after each. `mechanical` follows its text; `design` has a pilot and a fallback, and its shapes may be put to one read-only run of the strongest model before the add pass. From step 11 on, a fallback is another way to say the thing as data on a general engine, never a way to leave it as it is: "Left" in a report of stages two to four holds only what would not compile after three rounds or would stop something a person made from playing, and each such script is taken up again in step 18, 21 or 23. A step's "Needs" names the steps that must be ticked first; a step with none can be taken whenever the one before it could not land.

### [x] Step 0 - the two tools (no change under `src/`)

- **`scripts/check_scripts.sh`**: for each path given (none: every `.gd` under `src` and `tests` that `git status --short` lists, deleted ones left out), run `nice -n 19 timeout 120 godot --headless --path . --log-file <its log>.godot --check-only --script res://PATH > <its log> 2>&1` with `scripts/no_dialogs` first on `PATH`, and say `FAIL PATH` with the lines after each `SCRIPT ERROR` where the log has one or says `Failed to load`, else `ok PATH`; last line `check_scripts: N scripts, M failed`; exit 1 where M is not 0. Logs under `${GHOST_CHECK_OUT:-dist/check}/check_scripts/`. The command itself is tried: a call of a method that is not there is said in 0.3 s. Godot's exit code is 0 either way, so the verdict is read from the log. Control: a scratch script outside `res://` (no `class_name`) with a wrong call must say FAIL.
- **`tests/show/pose_record_probe.gd`** and **`scripts/pose_diff.py`**: the probe mounts a fixture note as `tests/world/dispatch_audit_check.gd` does (its kit, `tests/world/dispatch_kit.gd`, its steady voice, a pinned `--seed`), drives it headless at `--every=0.2` seconds, and writes one line a thing a sample to `--out` (under `dist/pose_records/`): the time, the thing's key, its origin and its turn as a quaternion, from `RigSamples.frame` (every format with a `set` part answers `audit_things()`, `SetPart.audit_things`), and one line for the eye. It reads nodes only. `pose_diff.py A B` prints, for each key, the largest gap in meters and degrees and when, or `SAME`. Dispatch first (`tests/fixtures/dispatch_note.md`); another format is added by the step that first needs it. Control: two records of one tree must say `SAME`; where they do not, find what is unseeded, and leave those keys out by name with the reason in the probe's header.
- **Needs.** Nothing.
- Keep both small (about 40 and 150 lines). If the probe is not working after one batch, leave it out, say so, and go on: the steps' own checks still hold them, and every "Record" line below is then skipped.
- **Tests.** The two controls above. Nothing under `src/` changed, so no gate beyond `scripts/check_scripts.sh tests/show/pose_record_probe.gd`.

### [x] Step 1 - `PlanPart`: the acts read once (mechanical)

- **Touches.** New `src/world/plan_part.gd`. Every part that reads the plan itself: `grep -ln "held_plan()" src/world/*_part.gd`; the six that write `_acts_changed` are `browsed_part`, `handset_part`, `pictures_part`, `printer_part`, `program_part`, `screens_part`.
- **Lands on.** `class_name PlanPart extends FormatPart`:

```gdscript
var acts: Array = []
var t0 := PackedFloat32Array()
var sp := PackedFloat32Array()
var chars := {}
var said0 := PackedFloat32Array()
var said1 := PackedFloat32Array()
var spoken_n := 0

## The acts and the words as they stand now; `_index()` where the acts are another list. First in every method that reads them.
func read_plan() -> void
## The part's own typed index of `acts`, made again only when they change. Empty here.
func _index() -> void
## When spoken word `si` begins and ends; INF where it is not heard yet.
func word_t0(si: int) -> float
func word_t1(si: int) -> float
## Show time `x` of act `i` as the reading has it (`on_reading`).
func on_reading(i: int, x: float) -> float
## The moment `secs` (at speed 1) into act `i`.
func into(i: int, secs: float) -> float
## `told` merged with `table[doing]` and appended to `out`, where the table has `doing`.
static func heard_as(out: Array, table: Dictionary, doing: String, told: Dictionary) -> void
```

- **Deleted.** Each part's `_p`, `_acts_changed`, `_word_t0`, `_word_t1`, `_on_reading`, `_heard_as`, and its `_acts`, `_t0`, `_sp`, `_chars`, `_said0`, `_said1`, `_ix_of`, `_ix_n`. A part's own `_ix_*` arrays stay, filled by its `_index()`.
- **How.** One scratch script renames the fields and calls in every part at once (word-boundary patterns; `--dry` first). `_index(acts)` with an argument (`program_part`, `screens_part`) becomes `_index()` reading `acts`.
- **Needs.** Nothing.
- **Confirm first.** The copies are the same: `diff <(sed -n '/^func _p()/,/^$/p' src/world/handset_part.gd) <(sed -n '/^func _p()/,/^$/p' src/world/browsed_part.gd)` shows one line (`_spoken_n`). A part whose copy differs in what it reads (`pen_part`'s `_word_t0` may) keeps its own and is left out of the step.
- **Must still run.** Dispatch, the tablet format, Letter (its `pictures`).
- **Record.** `pose_record_probe` on Dispatch before and after: `SAME`.
- **Tests.** Units by name: `script_part_unit,states_unit`. Then `--only "compile_check,dispatch_check,dispatch_seek_check,dispatch_audit_check,tablet_camera_check,format_parts_check"`.
- **For the author to watch.** Nothing changes.

### [x] Step 2 - `FacePlay`: the clock and the printer on one part (design; the pilot)

- **Touches.** New `src/world/face_play.gd`, `src/world/face_plays_part.gd`. `counted.gd`, `line_printer.gd`. `data/formats/dispatch.json`, `src/format/format_part.gd` (`PARTS`), `src/core/data.gd` (`KINDS`), `data/counts/`, `data/printers/` (moved to `data/plays/`).
- **Lands on.** A play is what one face shows over show time, worked from the acts that concern it:

```gdscript
class_name FacePlay extends RefCounted
## The plays by key: a row of data/plays/ names one in its `play`.
const PLAYS := {"count": "res://src/world/counted.gd", "lines": "res://src/world/line_printer.gd"}
static func of(key: String) -> FacePlay                    # data/plays/KEY, read once

var row := {}
## The acts that concern it, placed: called when the plan changes. `at[k]` is act k's start and `sp[k]` its speed.
func take(acts: Array, at: PackedFloat32Array, sp: PackedFloat32Array, told: Dictionary) -> void
## What its face is told at `t`: `states` (numbers by name), `fill` (a layer's lines, grid or picture by name), `feeds` (numbers its prop's parts follow).
func shown(t: float) -> Shown
## Each thing it is heard doing up to `until`: `{t, what}` and whatever its sound's recipe reads.
func heard(until: float) -> Array
## How long an act takes, at speed 1 (what the voice rests for).
func secs(act: Dictionary) -> float
```

`Counted` and `LinePrinter` extend it; `Counted.Set` and `LinePrinter.Print` go (the acts and their times are what `take` is handed). `FacePlaysPart extends PlanPart`, key `face_plays`, one setting `things`, a map of rows as `StatesPart`'s `states` is:

```json
{"part": "face_plays", "settings": {"things": {
  "clock": {"role": "clock", "plays": "flip_clock", "face": "flip_clock", "on": "cards",
            "act": "fade", "reads": {"to": "clock", "after": "secs"}, "said_by": "type"},
  "printer": {"role": "printer", "plays": "dot_matrix", "face": "continuous_paper", "act": "print"}}}}
```

The part does, once for every row: make the play, hand it its acts (`take`), bind its face (`Glass.bind`), tell the face each frame, place its sounds at `format.where(role)`, feed its role, and answer `look_key`. A mark that makes one of its acts is a row beside it (`"marks": {"print": {"asks": "to_print"}}`), read as `StatesPart.marks_named` reads a state's.
- **Data.** `data/plays/flip_clock.json` and `data/plays/dot_matrix.json`: today's rows with `"play": "count"` and `"play": "lines"`. `Data.KINDS` gains `plays` (schema a `one_of` by `play`, each play's own `SCHEMA`: `Schema` has `one_of`); `counts` and `printers` leave it.
- **Deleted.** `count_part.gd`, `printer_part.gd`, their rows of `PARTS`, the kinds `counts` and `printers`.
- **Needs.** Step 1.
- **Confirm first.** (1) No `FIELDS` row of `CountPart` or `PrinterPart` is a `note` row (`grep -n '"note"' src/world/count_part.gd src/world/printer_part.gd`): if one is, a note keeps it by the old part's key, and the step adds the one-time move. (2) What `CountPart.walked`, `count_turn`, `wants` and `PrinterPart.mark_print` do in a script's walk fits `secs(act)` and a mark row; what does not fit stays a static handler on the play, named by its row, and is listed under "Decided". (3) The printer's paper (`feed_paper`, `sheet`, `wear_print`, handed by the set in `stood`) is a thing only the printer asks: it stays a callable the set hands the part by role, named in the row (`"fed_by": "feed_paper"`).
- **If it comes out long.** `face_play.gd` and `face_plays_part.gd` together should be shorter than the two parts they delete (327 lines). If they are not, look once for what the part does that only one of the two needs, move that onto its play, and go on either way: step 5 pays the part back seven times over. The count goes in the report.
- **Must still run.** The Dispatch desk's flip clock and its printer.
- **Record.** Dispatch before and after: `SAME` for every thing; the faces are held by `dispatch_check`.
- **Tests.** Units: `counted_unit,line_printer_unit,states_unit,script_part_unit`, and a new case in each engine's unit for `take` and `shown`. Then `--only "parse,compile_check,dispatch_check,dispatch_seek_check,dispatch_props_check,format_parts_check"`.
- **For the author to watch.** Nothing should look or sound different. One line on the list.

### [x] Step 3 - `Handled` carries a set's things: the phones, the tablet, the mug (mechanical)

- **Touches.** `handled.gd`, `handset_part.gd`, `browsed_part.gd`, `lift_part.gd`.
- **Lands on.** `Handled` grows what the three write by hand:
 
```gdscript
class Move:   # gains
	var way := ""            # a row of data/ways/ (step 4); "" is Work's carry
	var lift := 0.0          # meters a carry rises on the way
	var rests := false       # set down and let go where it goes
	var slide := Vector3.ZERO  # slid this far first, or last (meters), for `slide_share` of the move
	var slide_share := 0.0

## Each move as the act Work plays: a `carry` between its places, a `path` for its slide.
func work_acts(thing_of: Callable) -> Array
## The places by name in the set's space, from `at` (`{name: Callable(T) -> Transform3D}` in the world) and the set's root.
static func places(root: Node3D, at: Dictionary) -> Dictionary
## Whether a hand has `thing` at `t`: in a move, or at a place marked held.
func holds(thing: String, t: float) -> bool
```

`HandsetPart.work_acts` keeps only its buzzes; `BrowsedPart`'s `tablet` acts become moves (`home`, `tablet drawn`, `tablet`) laid by a `Handled`; both `work_places()` use `Handled.places`.
- **The mug.** `LiftPart` draws its own way to the mouth (`drunk`, on `CarryWays.arc`) and plays it by a `follow` act; `Work` has a `drink` law for the same thing (`work.gd`, the `"drink"` branch of its pose). **Confirm first**: read both and say whether `drink` can play the Dispatch mug (the eye moves there; a table's does not). If it can, the mug is a `drink` act and `LiftPart` keeps its mark and its sounds only. If it cannot, say what `drink` lacks under "Missing", leave `LiftPart` as it is, and go on: the phones and the tablet are the step.
- **Needs.** Step 1.
- **Deleted.** The act literals in `handset_part.work_acts` and `browsed_part.work_acts`, both `work_places` bodies' shared half, `BrowsedPart`'s `_home`, `_drawn`, `_route` bookkeeping that a move now holds.
- **Must still run.** Dispatch: a phone to the ear, read, laid on the desk, home; the tablet slid out, picked up, laid down; the mug.
- **Record.** Dispatch before and after; expected gap under 2 mm and 1 degree for every thing.
- **Tests.** Units: `handled_unit,handset_unit,carry_ways_unit,browsed_unit`. Then `--only "compile_check,dispatch_check,dispatch_audit_check,dispatch_seek_check,mug_check,tablet_camera_check"`.
- **For the author to watch.** A line only where the record shows a gap past the one expected, with the thing and the moment.

### [x] Step 4 - ways as rows (design; the pilot of the motion form)

- **Touches.** `carry_ways.gd`, `handled.gd`; `dealt.gd`, `drawn_out.gd`, `stick_poses.gd`, `stood_pieces.gd`; their users `legacy/bespoke/cards_part.gd`, `legacy/bespoke/deck_box.gd`, `pen_gestures_part.gd`, `played_top.gd`; `data/dealt/cards.json`, `data/ways/` (new kind, section 4's schema); `src/core/data.gd`.
- **Lands on.** `CarryWays.way(key) -> Way` (a row read once into packed arrays) and `CarryWays.keyed(way, anchors, secs) -> Transform3D`; `Handled.pose(thing, t, anchor: Callable) -> Variant` (`anchor`: `func(place, thing, t) -> Transform3D`).
- **The pilot, in this step, three shipped things.** (1) The cards: `Dealt`'s `drawn`, `dealt`, `swept`, `shown`, `laid`, `sideways`, `upright`, `over` become ways (`data/ways/drawn.json` ...), their numbers moved out of `data/dealt/cards.json`'s `drawn`, `swept`, `shown`, `laid`, `turned` sections; `Dealt.read` writes `Handled.Move`s between the places `pile`, `held`, `lay K`, `hollow K`, and `Dealt.pose` asks `Handled.pose`. (2) The pen: `StickPoses.lifted` is a way between `lying` and `held`. (3) The pieces: `StoodPieces`' let down, hop, fall, rise and lift away are ways between a square's place and the hand's.
- **What stays in `Dealt` after it**: which thing an act names and what order they come in, the places themselves (`lies`, `on_pile`, `waits`, `held`), `_risen` and `_slid_out` (answers of `FlatLay`, handed as the anchor `clear`). `flown` and a mixing's thrown card stay code in this step: say under "Missing" what keys cannot say of them.
- **Deleted.** `Dealt.Event`'s timing (`at`, `now`), `_drawn`, `_swept_to`, `_picked_up`, `_laid_down`, `_turned`, `_taken`, `_up_from`; `StickPoses.lifted`, `into`; `StoodPieces.Step` and its pose; `DrawnOut.raised`, `out_of`, `into` where a way with the anchor `over` says them.
- **Needs.** Step 3.
- **Order inside it, so a hard way never holds up an easy one.** The cards' `shown`, `laid` and the three turns first (two places, one arc each), then `dealt` and `drawn`, then `swept`, then the pen, then the pieces. Each way is switched only when its parity case passes.
- **A way that does not fit.** One whose rows come out longer than the function it replaces, or that cannot meet parity after one honest try at its keys, stays code, is named under "Left" with what keys could not say, and the step goes on with the next way. The form is judged by how many of the ways it took: that count goes in the report, and nothing waits on it.
- **Parity.** In `dealt_unit`, `stick_poses_unit` and `stood_pieces_unit`, the old function against `Handled.pose` for the unit's fixture, every thing, every tenth of a second, three seeds: 1 mm and 1 degree.
- **Must still run.** A table show with cards from a deck and from a box; a Letter's pen taken up and put down; a tabletop session's pieces.
- **Tests.** Units: `dealt_unit,drawn_out_unit,held_up_unit,stick_poses_unit,stood_pieces_unit,handled_unit,carry_ways_unit,flat_lay_unit,played_top_unit`. Then `--only "parse,compile_check,cards_check,deck_turns_check,table_work_check,table_game_check,letter_check,legacy_bespoke_units_check"`.
- **For the author to watch.** Cards drawn, swept, shown, laid and turned; the pen lifted; a piece hopped. Step 5 begins straight after.

### [x] Step 5 - the other faces (a device a run, mechanical once step 2 holds)

In this order, each its own batch and its own report: the radar (`SweepPart`, play `sweep`), the receiver (`ReceiverPart`, plays `band` with its scope and waterfall), the terminal (`ProgramPart`, play `program` on `TextGrid`), the screens (`ScreensPart`), then the phones and the tablet, which are now a `Handled` (step 3), plays (`modes`, `pages`) and `Typist`.

- **For each.** Its engine extends `FacePlay`; its row moves to `data/plays/` with its `play` key and its kind leaves `Data.KINDS`; its part becomes a row of `face_plays.things`; its `mark_*` handlers become mark rows where a mark only sets fields, and stay a static handler on the play (named by the row) where it reads a block of lines (`ProgramPart.on_run`, `on_type`); its part script and its row of `PARTS` are deleted.
- **What `FacePlay` may grow, once, when the first device needs it**: `look(i, look)` (what `look_timed` does), `censored(t)`, `keys(was)`. Each is added with the device that needs it and used by the next.
- **`Keypad` into `Typist`** with the phones: a pad is a typist's row whose keys take several presses. **`PagesScrolled` into `Scrolled`**, **`ReadingClock` into `BrowsingPart`**, with the tablet.
- **Needs.** Step 2; the phones and the tablet also step 3.
- **Confirm first, each.** A `note` row of the part's `FIELDS` (kept by a one-time move). What other parts ask it through `Format.asked` (`--who` lists them): each question stays answered, by `FacePlaysPart` for the row.
- **A device that does not fit.** What of it no row and no `FacePlay` method says stays a static handler on its play, named by its row. A device that still cannot be switched keeps its part, is named under "Left", and the next device is taken.
- **Must still run.** Dispatch whole; the tablet format.
- **Record.** Dispatch before and after each: `SAME`.
- **Tests.** The device's engine unit by name, then `--only "parse,compile_check,dispatch_check,dispatch_seek_check,dispatch_audit_check,dispatch_redact_check,dispatch_props_check,tablet_camera_check"`.
- **For the author to watch.** Nothing should look, time or sound different.

### [x] Step 6 - one top laid from a recipe (design)

- **Needs.** Nothing: it touches no file of steps 1 to 5.
- **Confirm first.** For `DressedTop`, `LaidTop`, `TopDress`, `SetDown`, `Spread` and `legacy/bespoke/table_things.gd`, list in the reply every function under one of: reads the recipe; builds a thing; decides where a thing stands; draws from the number; keeps what a hand chose; particular to one show. Then take the widest of these three that the list allows, and go on:
  - **The whole merge**, where under a third of `DressedTop` is "particular to one show": as "Lands on" says.
  - **The packer alone**, where more of it is particular: `StoodOn` becomes the one record of what stands where and `StoodOn.pack` the one packer, with `SetDown`, `Spread` and `Layout.pack`'s callers on it; `DressedTop` stays the desk's builder and is named under "Left" with the rows its look would need.
  - **The cards alone**, where the packers do not answer the same question (a footprint, what is taken, what must stay seen, a preference): only the Props-card sections and the Format-card rows below.
- **Lands on.** `LaidTop` builds every top from its recipe; `StoodOn` is the one record of what stands where and owns the one packer (`StoodOn.pack`, taking a rule's preference: nearest a point, farthest from the rest, in a row); `TopPart` is the one part. The desk's recipe (`data/layouts/desk.json`, `data/sets/desk.json`) gains the rows `LaidTop` reads.
- **Then, each its own batch.** The Props-card sections (`TopProps`, `LaidTopProps`, `BoundBookProps`) as one section over any set on `RoleProps`; the Format-card rows (`TopRows`, `LaidTopRows`, `EpisodeTopRows`, `WrittenRows`) as `note` rows `PartRows` draws.
- **Must still run.** Letter, Proof, Study, the pop-up book, the tablet, Dispatch. What a note chose for its top (places, turns, sizes, what is on it) is read as it is.
- **Tests.** Units: `dressed_top_unit,laid_top_unit,stood_on_unit,spread_unit,set_unit,set_spots_unit`. Then `--only "parse,compile_check,letter_check,desk_placed_check,desk_props_check,desk_light_check,popup_check,tablet_camera_check,dispatch_check,dispatch_props_check,top_rows_check,laid_top_rows_check"`.
- **For the author to watch.** Where things stand on every desk. Step 7 begins straight after.

### [x] Step 7 - one schedule for the eye (design)

- **Needs.** Nothing.
- `FilmedTop`'s `Want`s become looks handed to `AttentionPart` (`look_at`), settled and followed there; `FilmedTop` keeps only what it wants of a session (rests, turns, walks, lulls) as rows that make looks. **Confirm first**: `FilmedTop._pace` and `AttentionPart.settle` answer the same question (which of two looks has a moment, how long each is held). Where they do, `_pace` goes. Where they do not, `FilmedTop` keeps its pacing and hands `AttentionPart` looks it marks as settled already, so the follow and the camera are still one: say which under "Decided".
- `PageSight` and `BookFramingPart`'s closing in go into `PageWatch` (one answer to `page_shot`: wide, close and how close, from the reading's position and a row); `PageFramingPart` is the one part. What of a book's framing `PageWatch` cannot answer from a row stays in `BookFramingPart`, cut to that, and is named under "Left".
- **Tests.** Units: `filmed_top_unit,page_watch_unit,page_camera_unit`. Then `--only "compile_check,table_game_check,sticker_book_check,letter_check,popup_camera_check,comic_camera_check,tablet_camera_check,notebook_check"`.
- **For the author to watch.** The camera at a tabletop session and over a book.

### [x] Step 8 - the deck and the table from legacy

- **Batch 1, the wash alone.** Touches `deck_shuffle`, `cards_part`, `table_plan`, `table_part` (`word_times`), `group_laws` (`most_secs`). The wash is played by `data/laws/wash.json` as the riffle, the overhand and the cut are by theirs. It is planned to the room the words' times leave it (`TablePlan.mixing_room`), and one the first card still comes in on hurries through its one set of tables: it is never worked again while a show plays. A jumper always comes out of its own riffle.
- **Batch 2, what that orphans.** `Dealt.Thrown`, `DealtPile.gone`, `Hull`.
- **Deleted.** `hull.gd`, `hull_unit`, `table_wash_check`, `wash_deck_check`, and 2,230 lines of `deck_shuffle`.
- **Tests.** `--only "compile_check,wash_law_check,wash_drift_check,deck_turns_check,cards_check,table_staging_check,box_clip_check,table_plan_check,table_work_check,table_game_check,table_place_check,drifts_check,legacy_bespoke_units_check,world_units_check"`.
- **Left**, each with what it lacks in the report: `cards_part`, the shuffle's chain, `table_things` and `table_look`, `work_acts`, `table_plan`, `table_part`.

### [x] Step 9 - one walker of a marked script (design)

- **What was so.** `MarkedScript`, `WrittenScript` and `WebScript` read and walk on `ScriptGrammar` (`blocks`, `each_block`). `ScriptWalk` read on it and kept a walk and a table of its own.
- **Batch 1.** `ScriptWalk` walks by `ScriptGrammar.each_block`, what is made in the black hushed in its `before_block`. Every handler, a mark's as a block's, is `(walk, block, index)`: the mark's `verb` and `arg` are in its block. `ScriptGrammar.grammar` says where two parts answer one mark.
- **Batch 2.** `Manuscript.action_hold` writes every rest the voice takes (`web_script`'s two decimals stay its own); `WordMatch.words` is the spoken words of a text.
- **Deleted.** `ScriptWalk.walk`, `words_of`, its tables; `WrittenWords.rest_mark`.
- **Tests.** Every script read the same before and after. `--only "compile_check,core_units_check,format_units_check,note_units_check,reading_units_check,legacy_bespoke_units_check,world_units_check,dispatch_check,dispatch_seek_check,letter_check,cards_check,studio_script_check"`.
- **Left.** `MarkedScript` and `WrittenScript` on `ScriptWalk.read`; `reading/act_marks.gd`.

### [x] Step 10 - the agents' tools as rows

- **What was so.** The row exists: `AgentToolset.TOOLS`, its words in `rules/`, held by docs.py. No second registry is made. What was written again in each toolset was the run round its rows.
- **Lands on.** `AgentToolset`: `dir`, `submitted`, `closes_on_hand_in`, `begin_run`, `looks_spent`, `look_taken`, `hand_in`.
- **Deleted.** Those lines in `model`, `decorator`, `diorama`, `game_prep`, `game`, `puppeteer`, `set_dresser`, `page_look` and `painter`; the overrides equal to the base in `game_prep`, `game`, `rigger` and `surveyor`.
- **Tests.** Every test that names a toolset, and `python docs.py --check`.
- **Left.** Each toolset's own operations; `table_prompts` (its words are in `rules/` already); C4's law tool, which waits for who writes a law.

## Stage two: `src/legacy/bespoke/` emptied (steps 11 to 18)

What a show at a table is made of is said four times in this folder: how it plays (the table, the deck), how it is made (the steps, their prompts, their landings), what its agents work with (the tools and what they look through) and how it is shown on the panel (the cards). Each has an engine below it already: `Format` and its parts in `world/`; `ShowProducer`, `Episode`, `KeptSteps` and `StepPlan` in `note/`; `AgentToolset`, `SceneTools`, `SceneLook` and `PropStudio`; `PartRows`, `RoleProps`, `PropSection`, `EnvironmentSection` and `SchemaForm.bound`. The legacy scripts are the table's own use of each, written as code. Every step below turns one of them into data on that engine and deletes the scripts.

Rules for every step of stages two and three, beside sections 1, 5 and 6:

- **Read before changing.** The script's header, and its part's section of docs/design.md (`python docs.py --who Name` names it). A step that says "read whole" means every function is sorted in the reply under the step's landings before any edit.
- **No job is ever started.** A run that reaches a model, a painter or a host spends the author's quota. Prompts are compared as text through the seam the tests use; a painting, a cut and a voice are never made to check a step.
- **What people made still plays.** An episode's files, a note's `ghost: table:` block, the settings section `[cards]`, the hash salts `tarot-` and `cards-`, the plan's `reader` keys and every key a note keeps rows under keep their spelling, or are migrated once as they are read (through `Files`, the file before kept as a version). Class names are free to change; keys on disk are not.
- **A file moves by `mv`**, with its `.gd.uid`, never `git mv`. A test moves with the behavior it holds to the folder that mirrors where that went, its run line updated; a test of something deleted keeps its property and its control, restated on what replaced it.
- **`scripts/autodoc/maps.py`**: `LEGACY_MOST`'s script count is lowered as docs.py asks. **CLAUDE.md**: one line where a name its map gives is gone or new, at a step's end.
- **A script that would break something a person made** when taken apart is put back whole and taken up again in step 18. Nothing else leaves a script in the folder.

### [x] Step 11 - what is left, and a record of what is made (no change under `src/`)

- **Needs.** Nothing.
- **`scripts/legacy_left.sh`.** Prints, for each folder of `src/legacy/`, its scripts and lines; under it each script with its lines and every script outside `src/legacy/` that names it (its class or its path). It is the worklist of stages two and three and the first lines of every report. Information: nothing fails on it.
- **`tests/note/made_record_probe.gd`** (a probe, read-only). For each episode folder it is handed: the steps it has, in order; what each needs; each step's row (label, who makes it, its rules file); and for every step an agent makes, the prompt as it would be sent (its text, the pictures it would show by path, the tools it would offer by name), taken through the seam `tests/world/cards_check.gd` builds prompts by, so nothing is sent. One JSON line a step, under `dist/records/`. `scripts/pose_diff.py` compares two: `SAME` where the steps, the needs and the prompts' words agree (blank lines and indentation folded; a word differing is a failure, the wording of a prompt never changes).
- **Record now, and keep.** The made record of every episode under `tests/fixtures/` and of every episode in the app's notes folder (read only). The pose record of step 0 for three episodes of fixtures: one that deals cards, one that plays a game, one that works with no cards. Where the fixtures lack one of the three, the nearest is used and the report says so.
- **Tests.** The probe runs on two fixtures; a record against itself is `SAME`; one with a word of a prompt changed by hand is not.

### [x] Step 12 - flat things dealt: the deck as rows (design; the pilot of stage two)

- **Needs.** Step 11.
- **Touches.** `cards_part` (1,116), `deck_shuffle` (508), `deck_box` (348), `card_deck` (173): 2,145 lines.
- **Lands on.** One part in `world/`, key `dealt`: flat things drawn, shown, laid, turned and mixed, from a row of `data/dealt/`. It is `Dealt`, `DealtPile`, `Stocked`, `DrawnOut`, `PrintedCard`, `Faces` and `GroupLaws` put to work, and it names none of what it deals.
  - **Rows the deck's file gains** (`data/dealt/cards.json`): `mixes` (the chain between readings: each a law of `data/laws/`, how likely, how long, the rest after it; drawn by `Draws`), `kept_in` (the box: a row `Stocked` reads), `prints` (its faces, a row of `data/prints/`), `beside` (what opens beside a shown one), `flown` (the one that leaves a mix on its own), `squared` and `pushed` (where the pile waits). What is drawn in which order stays the seeded draw it is, salts unchanged.
  - **What the parts beside it ask** goes through `Format.asked`, in words that name no card: what lies on the top at a point (the air's question), the moments something lands (the air's bursts), what is shown now and where (the eye's). Each question `cards_part` answers by a method call from `table_part` is one of these or is gone.
- **Its shape: composed, never a deck's engine.** No script is made for the pile's mixes, for what the things are kept in, for their prints or for what a show hands over. Each lands on a mechanism other things use, grown where it lacks something, and each can be named by a definition with nothing dealt:

| What | Lands on | A thing of another kind on it |
| --- | --- | --- |
| a chain of mixes in the rests: runs, tempo, a rest after each, cut short, worked ahead on a worker | `GroupLaws`, as a chain of laws for any group; the rows are the group's | a fan of leaves, or pieces, mixed by a law |
| what they are kept in: stood first, brought in, opened, its lid set beside it | props of `data/props/` sized by the props framework (never built from numbers in code), moved by `Handled` on ways of `data/ways/` as the phones are; what lies in it by `Stocked` and `DrawnOut` | a lidded tin on a desk that nothing is dealt from |
| faces printed once, redrawn as a picture lands, one standing in for one nobody drew | `Faces` (the one engine of printed faces), `FramePictures` (pictures as they land), `PrintedCard` | a face printed on a prop that is not dealt |
| what a show hands over to be dealt | rows of the plan (`Draws`) and `Dealt.Thing`; no record of its own | - |
| the part | what is left: it hands `Dealt` its acts and answers the format's questions. Small |  |

- **The second thing.** `tests/fixtures/dealt/slips.json`: square slips, no box, nothing beside them, three shown at once in a row, mixed by cuts alone, never flown. That is a second deck: it holds the rows. The table above names the things of another kind, each a fixture stood in a definition with no `dealt` part. Written after the part is finished. `tests/world/dealt_part_unit.gd` plays both files; `dealt_part_check` stands the fixture in a definition of two parts.
- **Deleted.** The four scripts; the `cards` row of `FormatPart.PARTS`. `data/formats/table.json` names `dealt`; rows a note keeps under `cards` are read under `dealt` by a one-time move.
- **Must still run.** Every table episode that deals cards; the other formats that need an episode (`desk`, `studio`, `study`).
- **Record.** Pose record of the cards episode before and after: `SAME` within 1 mm and 1 degree, but where a chain of mixes is drawn in another order (then: the same mixes by count, and the report says so).
- **Tests.** Units by name, then `--only "parse,compile_check,cards_check,deck_turns_check,wash_drift_check,table_plan_check,table_staging_check,table_work_check,format_parts_check"`.
- **For the author to watch.** The deck between readings, a draw, a lay.

### [x] Step 13 - a show stood from an episode: the table as a definition (design)

- **Needs.** Step 12.
- **Touches.** `table_part` (1,285), `table_look` (631), `work_acts` (402), `table_plan` (362), `table_things` (295), `table_build` (219), `fixed_table` (141), `table_set` (78), `table_state` (47): 3,460 lines. Read `table_part` whole.
- **Lands on**, by what each function is about:

| About | Lands on |
| --- | --- |
| what the number decides (the eye, the lamp, where the pile sits, the spread) | rows of `data/draws/` worked by `Draws`, in the order the stream draws them now, so a seed decides what it decided |
| what a look may name, and making it safe to draw | rows of the kinds its names belong to (`data/sets/`, the Environment's elements, `data/layouts/`), checked by `Schema` |
| which things stand, and where | a recipe (`data/layouts/table.json`, `data/sets/table.json`) on `SetPart`, `Layout` and `LayoutPlacer` as they are; a described document an agent wrote is read by `Described` |
| the table's own answers to the work | `Work.places` and rows of the `work` part |
| what the parts beside it read | `Format.asked` and `ShowFeed`; no record of one show's state |
| the order the parts are ticked in | the definition's order of parts |
| built on a worker and put back | the part that stands a set (`SetPart`), for every format |
| pictures taken up as they land | the part that already takes a format's pictures (`FramePictures`) |
| a thing moved on the Props card | `RoleProps` and the set's placed things |

- **What is left over** when those are landed is one generic part: a show whose things are an episode's files, stood as they land. It has shipped second users, the other formats whose definitions need an episode (`desk`, `studio`, `study`): where they stand an episode's things by code of their own, they run on it in this step. If nothing is left over, no part is made.
- **Not this step.** One builder for every top and one packer are step 22's. Here the table keeps the builder and the packer it has; only what is table's own becomes rows.
- **The second thing.** `tests/fixtures/sets/bench.json` and its layout: a long narrow top, no cloth, other things, another eye. Stood by `table_place_check`'s own sweep beside the table.
- **Deleted.** The nine scripts; the `table` rows of `FormatPart.PARTS` and `SetPart`'s generators.
- **Record.** Pose record of the three episodes: `SAME`. The plan's record (what the number decided) is the same to the value.
- **Tests.** `--only "parse,compile_check,cards_check,table_plan_check,table_staging_check,table_work_check,format_parts_check,top_rows_check"`, then `table_place_check` once, in the background, at the step's end.
- **For the author to watch.** A table show from its first frame: where things stand, the light, the eye.

### [x] Step 14 - a show made in steps, as data (design; the pilot of the makers)

- **Needs.** Step 11. It touches no file of steps 12 and 13 but `table_producer`'s calls into them, which follow the names.
- **What is so.** `ShowProducer` already makes whatever an episode is missing, in the order the steps' needs give. `StepGraph.STEPS` is rows already. What is code is: which steps an episode has (`TableEpisode.steps`), what each needs (`TableEpisode.needs`), what each maker is told (`TablePrompts`, its words already in `rules/table/` with `{{slots}}` that `Rules.say` fills), and what is done with its reply (`TableProducer._land_*`).
- **Lands on.** A kind `data/pipelines/`, one file a show, worked by `ShowProducer` itself (or one script beside it in `note/`). A pipeline is:
  - **`reads`**: names it hands its law, each a number from a made step's file or the note: `{"name": "cards", "of": "plan", "field": "draw"}` (a count or a number), `{"name": "game", "of": "plan", "field": "shape", "is": "game"}` (1 where the word is that).
  - **`terms`**: a law in next/procedures.md's sense, `Formula` terms over those names: `{"name": "painted", "formula": "max(step(1, cards), beats)"}`. Which steps there are is arithmetic, never a condition written as keys.
  - **`steps`**, a row each, keyed as `StepGraph` keys them (`design:K`): its `label`, `blurb`, `by`, `rules`, `again`, `shown` as now, and
    - `has`: a term; the step is there where it is above 0. `each`: a term (how many) or a `reads` list (one a member).
    - `needs`: steps by key; one the episode has not is passed over. `follows`: each waits for the one before it.
    - `makes`: how it is made, a key of one registry of makers upstream keeps, each named for what it does: an agent told by a rules file (the default), a picture painted, a picture judged, a host run, a seeded draw, parts joined into one text, the author's own words taken. `_make_*` bodies that do the same become one maker with rows.
    - `told`: what fills its rules' slots, a row a slot: a made step's file or a field of it (`{"slot": "plan", "of": "plan"}`), the ones before it of an `each` (`"upto": "before"`), the note's body, or a named gatherer (a primitive's key: what earlier episodes made, cut to a length). `shows`: the pictures it looks at.
    - `tools`: a toolset by key. `lands`: the shape its reply is checked against (`Schema`) and the named checks code keeps.
- **Who knows what is then data.** A unit holds it for every pipeline: a step is told nothing but the note and steps it needs, directly or through them. A voice that speaks of a drawn thing before it is drawn fails there, in the file, with no prompt built.
- **The two users, both in this step.** The table's first steps (`direction`, `references`, `plan`, `draw`) and the smallest other thing made in steps (`python3 docs.py --who StepPlan` and `--who KeptSteps` list them: `ActorFolder.steps`, a card's `made_steps`): its steps become a second file and its own `steps` and `needs` code goes.
- **Record.** The made record of every recorded episode, for those steps: `SAME`.
- **Tests.** `tests/note/made_steps_unit.gd`, a new `pipeline_unit`, then `--only "parse,compile_check,cards_check,format_parts_check"` and each test `scripts/tests_for.py` gives for `show_producer.gd`.
- **If a step's gathering will not go in `told` rows**, it is a named gatherer: a pure function of the episode's files that gives text, in the registry, named for what it gathers. That is the fourth notation, and the only code a step keeps.

### [x] Step 15 - every step of the table in its pipeline

- **Needs.** Step 14.
- **Touches.** `table_producer` (4,050), `table_episode` (1,794), `table_prompts` (1,641), `step_graph` (230), `episode_rename` (107), `head_design` (90), `table_refine` (146), `popup_engineer` (85): 8,143 lines.
- **In batches by maker, each with its own made record and report**: the writers (every step an agent makes from a rules file), the pictures painted (in the order their `needs` already say: a sheet after its first, a scene after who and where it shows), the pictures judged, the host runs, the joined script, the draws. In each batch every `_make_*`, `_land_*` and `TablePrompts` function of that maker is replaced at once; `compile_check` runs once a batch.
- **Lands on.** `data/pipelines/table.json`; `Episode` and `KeptSteps` for what an episode keeps; the makers' registry; gatherers; `rules/table/` unchanged in its words. What `TableEpisode` answers for the Upload card (a title, chapters, notes) is rows of that card's reads. A person renamed in everything made is one method on `Episode` (a word replaced in each step's file, each a version). A refine and a design run by an agent (`table_refine`, `head_design`, `popup_engineer`) are jobs of `rules/` (`Rules.job`) with a toolset, no script each.
- **Its shape: what a step is told is rows, never the show's own gatherers.** A function that builds a slot from the plan's cards, the deck, the box or a position is the table's arrangement, whatever script it sits in and whatever that script is called: the producer's and `TablePrompts`' functions moved whole into a script of `world/` are the producer relocated. Each comes apart into:

  | What it does | Becomes |
  | --- | --- |
  | puts a field of a made file in a slot | a `told` row: `of`, `field` |
  | sets a flag from a row's word, the row before it or how many rows on share it | a `reads` (`is`; `"of": "before"`; `run`) and a `terms` entry, arithmetic over flags (`(1 - jumper) * dealt`), which the wanted pieces of the rules file read |
  | says one line a row of a list | `each` over the list with a line of the rules file, the row's fields its slots, with `k`, `n`, `first`, `last` |
  | lists a registry's choices | one gatherer, `offered`: a registry's keys joined, or each with its words |
  | tells earlier episodes | one gatherer, `past`: each by a line of the rules file, so many in full and so many in a line, the numbers in the pipeline's file |
  | draws from the seed for a prompt | a row of `data/draws/`, drawn in the order kept |
  | holds a number (words a passage, minutes, the most beats) | a number of the pipeline's file or of a form |
  | makes a reply safe | a form of `data/forms/` read by `Described.safe`, and `lands` checks named for what they check |

  The gatherers upstream keeps are those few, in `note/` beside the pipeline's reader: each named for what it gathers from any show, its arguments from the rows, naming no card, deck, box, position or game. The made record is the proof: every prompt the same to the letter. `two_voices.json` is said with the same reads, terms and gatherers, and no function of its own. A function that does not come apart this way in two tries stays whole where it is, listed under "Left" with its lines for step 18, and the step goes on.
- **The second thing.** `tests/fixtures/pipelines/two_voices.json`: a show of four steps unlike the table's (two writers who each read the other's last, a draw between them, one joined text), made by `ShowProducer` in a unit with the seam's canned replies.
- **Deleted.** The eight scripts. `src/app/main.gd` and `src/app/chrome.gd` name `Episode` and the pipeline's file, not `table_episode.gd`.
- **Record.** The made record of every recorded episode: `SAME`, every step.
- **Tests.** Every test `scripts/tests_for.py` gives for the eight, by `check.sh --only`, once a batch.
- **For the author to watch.** One Generate of a new episode, one redo of a step, one padlocked step carried.

### [x] Step 16 - what an agent works with: tools and looks as rows (design)

- **Needs.** Steps 13 and 15.
- **Touches.** The twelve toolsets (`set_dresser_tools` 1,791, `game_tools` 678, `painter_tools` 501, `popup_tools` 467, `page_look_tools` 435, `solver_tools` 412, `puppeteer_tools` 307, `diorama_tools` 276, `decorator_tools` 228, `model_tools` 140, `act_sound_tools` 100, `game_prep_tools` 93) and what they look through (`table_preview` 1,095, `table_blueprint` 445, `set_scene` 250, `popup_studio` 137, `model_studio` 118): 7,473 lines.
- **Confirm first, in the reply.** Every operation of the twelve (each `by` method of each `TOOLS`), sorted under: changes a described document (puts, moves, sets, takes off, lists); takes a look (a render of the real medium, a sheet, a plan from above); measures; keeps a record of what is so (`Ledger`); turns bounded knobs (`ActTune`); runs or checks code; hands in. Operations under one heading that take the same and give the same are one.
- **Lands on.**
  - **One toolset over a described document**, in `world/` beside `SceneTools` and `PropTools` (or on them, where the subject is theirs): the document's shape (`Schema`, `Described`) says what may be put, set and taken off, and its troubles are told back from the shape's checks. A role's toolset is a file of `data/toolsets/`: which operations it has, each tool's name and limits, its words in `rules/` as now.
  - **One look at a set stood aside**: `SceneLook` and `PropStudio` take what `table_preview`, `set_scene`, `popup_studio` and `model_studio` do (a format stood on a worker out of the tree, photographed from the show's own eye, a thing from four sides). A top drawn as a plan from above (`table_blueprint`) is a primitive in `world/` over `TopView`: outlines, what the eye sees, heights seen whole, zones and things from rows.
  - **What is generic as it stands** (a notebook and checked runs of code; bounded knobs and a measure) moves to `agent/` or beside its engine, with its nouns out.
- **The second thing.** A toolset file for a document unlike a table's (the desk's recipe, or a fixture's shape), served by `AgentTools` in the unit with no code beside it.
- **Deleted.** The seventeen scripts.
- **Tests.** Every test that names a toolset; `python docs.py --check` (tool and card parity, `check_words`); `scene_tools` and `prop_tools`' tests.
- **For the author to watch.** A set dresser's run on a new episode, as its pictures show it.

### [x] Step 17 - the cards on the panel

- **Needs.** Step 15; step 16 for the Refine each card docks.
- **Touches.** `episode_card` (2,768), `world_rows` (1,524), `episode_props` (860), `animation_rows` (422), `episode_environment` (328), `popup_rows` (319), `episode_script` (282), `world_props` (250), `table_plan_view` (166), `episode_walk` (86): 7,005 lines.
- **Lands on.**
  - **A card for any show made in episodes**, in `reading/` (the `table` row of `Components` names it; the key and the block `ghost: table:` stay): its rows are the pipeline's steps, drawn by the Pipeline card as now (Generate, a row's redo, a group's, padlocks). What it hands the reading (what is read, where it is heard, how it goes out) is rows of the pipeline: which step's text is read, which format stands it, which steps give a title and chapters.
  - **A format's own rows on the Format card** (`world_rows`, `popup_rows`, `animation_rows`): `note` rows on `PartRows` and the one form (`SchemaForm.bound`). The Studio's sounds and things, each a row with its own redo and padlock, are steps of a pipeline (`data/pipelines/studio.json`, `each` a sound, `each` a thing): the same card draws them.
  - **Props and Environment sections** (`episode_props`, `world_props`, `episode_environment`): one section of each over any set, on `RoleProps`, `PropSection` and `EnvironmentSection`. Stored keys (a thing's kind, its placed facets, locks, lights) are read as they are.
  - **A made text read and edited, each save a version** (`episode_script`), and **a top seen from above with things to drag** (`table_plan_view`): each one generic control, in the folder of what it is.
- **The second thing.** The fixture pipeline of step 15 on the same card; the fixture set of step 13 in the same sections.
- **Deleted.** The ten scripts; the `card` paths into legacy in `Format` and `FormatPart.PARTS`; `Components`' path.
- **Tests.** Every test `scripts/tests_for.py` gives for the ten; `format_parts_check`; the panel's checks.
- **For the author to watch.** A table note opened on main: its cards, a row's redo, the Props card, the Environment card.

### [x] Step 18 - `bespoke/` gone

- **Needs.** Steps 12 to 17, each ticked or with scripts put back.
- `scripts/legacy_left.sh`. Every script it still lists under `bespoke/` is taken apart now by section 5's (a) to (c), largest first, each a batch with its record. This step is ticked only when the folder holds no script.
- **What the reports left for this step** is taken up here too, an empty folder or not: every function a report of steps 12 to 17 lists under "Left" (`grep -n "step 18" dist/migration_reports/S1*.md`), and every function of `EpisodePlan`, `EpisodeSetPart`, `WrittenWork`, `Dealt`, `Skins` and `PlayedKind` that names a card, a deck, a box, a position or a game. Each comes apart as step 15's "Its shape" says (rows, a form, a law, a line of the rules, one of the few generic gatherers), largest first, a batch with its made record `SAME`. What does not come apart in two tries is written into step 22's list by name and lines, and the step goes on.
- Then: the folder and `tests/legacy/bespoke/` are removed (what is left in the tests' folder moves to where its behavior went), `legacy/bespoke` leaves `FOLDERS` and `LEGACY_MOST` in `scripts/autodoc/maps.py`, `python docs.py` is run, and CLAUDE.md's map loses the folder's lines.
- **Tests.** The full suite, once, in the background, its log watched; failures fixed as they land.

## Stage three: the visualizer as data (steps 19 to 21)

`src/legacy/scenes/` is 42 scenes written as code and their roster; `src/legacy/geometry/` is what ten of them are built of. Sixteen scenes are declarations already (`data/scenes/*.json`, built by `GhostScene.declared` from `Layer`'s registry). A scene's pick key is its file's name without its extension, with its behavior (`SceneRoster.name_at`, `Director._scene_key`): `cloth.gd` made `data/scenes/cloth.json` is picked exactly as before.

- **No scene is ever deleted without its declaration playing in its place under the same name.** The roster keeps every row, in order, with its behavior.
- **The declarations' notation is frozen**: no new key. What a scene needs beyond it is a `Layer` kind: code upstream keeps, named for the form it makes (a sheet in wind, a flock, grains that fall, a plate's standing waves, lines of equal height), its numbers fields the declaration samples.
- **Similar is the bar.** A seed picks the same scenes in the same order; inside a scene its draws may fall otherwise. That goes on "For the author to watch", once, for the stage.

### [x] Step 19 - a record of a scene, and the sort (no change under `src/`)

- **Needs.** Nothing; it can be taken at any time after step 11.
- **`tests/scene/scene_record_probe.gd`** (headless, read-only): each roster row built at seeds 1, 2 and 3 and moments 0, 5 and 20 s; written down: its nodes by class and how many, its bounds, its meshes' surfaces, its materials' parameters by name. `scripts/pose_diff.py` compares two loosely: the same classes, counts and bounds within a quarter.
- **The sort, in the report.** Every scene under one of: said today by layers that exist; needs one new layer kind over a form in `legacy/geometry/`; a simulation of its own. Scenes that would share a layer kind are grouped.
- **Record now.** Every row.

### [x] Step 20 - each scene a declaration

- **Needs.** Step 19.
- **In batches, one a group of the sort**, the groups that share a form first (two scenes on one new layer kind are each other's second thing; a layer kind with one scene has its second thing by section 5's test 3, a declaration unlike the first). In a batch: the layer kind is added, every scene of the group is written as `data/scenes/NAME.json`, the roster's rows name the declarations, the `.gd` files are deleted, and the form it stands on moves from `legacy/geometry/` to `geometry/`.
- **A body that is a thing** (`EyeBody`, `PrismBody`, which `stage/` also casts): described as data the makers that exist build; what of its form is a procedure is a `geometry/` primitive named for the form.
- **`stage.gd`** is the storyboard's own scene, not one of the catalog: it moves to `src/stage/` under the same file name.
- **Record.** The scene record of each converted row: `SAME` by its loose measure. Once a batch, where `nvidia-smi` shows the card free, one small picture of each converted scene before and after, side by side, under `dist/records/scenes/` for the author; where the card is busy the pictures are skipped and the report says so.
- **Tests.** `tests/legacy/scenes/` by `check.sh --only`, each moved to `tests/scene/` as its scenes go.

### [x] Step 21 - `scenes/` and `geometry/` gone

- **Needs.** Step 20.
- As step 18: `scripts/legacy_left.sh`; what is left is converted now; the roster moves to `src/scene/` (its `script_of` goes with the last coded scene); both folders and `src/legacy/` itself are removed, with their rows in `scripts/autodoc/maps.py` and CLAUDE.md's map; `python docs.py`.
- **The rotation is read, never written in code.** `SceneRoster.SCENES` and `ATMOSPHERIC` are lists of data files and of scene names kept in a script: a scene made tomorrow, by a person or an agent, would need a line of code to be played. They go:
  - A declaration says its own place: `"rotation": ["drift", "static"]` (the behaviors it is drawn with; none, and only a storyboard reaches it, as `wallpaper`) and the property the layered cut asks of it (a flag named for what it is: it reads well washed over another scene). `docs.py` and the scene's schema hold both.
  - `SceneRoster` is a reader: its rows are every declaration of its sources that names a rotation, a row a behavior, in the order of name then behavior. A source is a place declarations are kept: the shipped kind (`Data.keys("scenes")`) is the first, and the Dex's shelf is another when it has one, added with no change to the Director. It reads once, off the app's thread where the files are many, and again when a source says one landed (`refresh`). No path to a scene is written in any script; `Director`, the storyboard's editor, `scripts/autodoc/pages.py` and the tests ask it for rows.
  - The pick does not move: `_scene_key` is the scene's name and behavior, and a key depends on nothing else. Proof, before and after: `Director.forecast(60)` for seeds 1 to 200 written to `dist/records/`, `SAME`. Where one differs (the all-suppressed fallback counts rows), it is said in the report with how many of the 12,000 cuts.
  - `stage`'s script is the storyboard's own and is named by `stage/`, registered with the roster as the app starts, not kept in it.
  - The second thing: a unit hands the roster a fixture source (`tests/fixtures/scenes/`) and its scene is in the rotation and is picked for some seed, with no code named.
- **The framework and the kinds apart.** `src/scene/` keeps what every scene is built on (`GhostScene`, `Layer` and its registry, `ScenePlay`, the camera, `ShowFeed`). Every layer kind that is a file of its own moves to `src/layers/`, a row of `FOLDERS` just above `scene` ("Layer kinds: the procedures a declared scene composes by key"), with its `.gd.uid`, its registry row naming the new path; `cast_layer.gd` stays in `stage/`. A scene is then a file of `data/scenes/` and nothing else, and adding one adds no script.
- **Every kind accounted for, in the report**, one row each: its lines, the scenes on it, its second thing, and for a kind with one scene what of it an existing kind already does. Its second thing is a declaration in a file, `tests/fixtures/scenes/NAME.json`, played by its unit: one written inside a unit as a constant moves there. A kind that holds its one scene's arrangement (a palette, a count, a place, which sound moves what, written in the script and not told by its rows) gives that to the declaration; a kind whose second thing needed a change of code is grown until it does not.
- **Tests.** The full suite, once, in the background.

## Stage four: `world/` names what it does (steps 22 and 23)

### [x] Step 22 - what stage one left, decided

- **Needs.** Step 18.
- Each of these is taken as its own batch, by the "Lands on" of the step it came from. What that step called a reason to leave it is answered here.

| Left by | Decided |
| --- | --- |
| Step 3: the mug | `drink` takes what it lacks as numbers a row sets (how far it tips, the shares up and down, the mouth as a place, the height that clears); `LiftPart` goes |
| Step 4: a piece let down, hopping, falling, rising, lifted away; a flown thing's tumble; a mixing's throw | a way's key may give a number as a `Formula` term of the distance (`dist`), may turn whole turns, and a way may ride on another (`on`); the five and the tumble are rows |
| Step 5: the receiver, the screens, the phones, the tablet | each a thing of `FacePlaysPart`. `FacePlay` grows a picture in place of a drawn face (a still, a film's frame, the world seen) and a play fed by what the bus heard this frame; what a held thing's screen says is read off `Handled`'s moves. Their six one-file kinds fold into `data/plays/` |
| Step 6: three builders of a top, four packers | one packer, `StoodOn.pack`: where a thing may stand (its outline; solids, outlines and lines of sight to keep clear, each asked for by the rule), and which place it prefers (a row: the first clear, the farthest from the rest, the best by a score). `Layout.pack`, `Spread.spot`, `SetDown.lay` and `LayoutPlacer.place` are rules of `data/layouts/`. One builder, `LaidTop`, which grows things drawn from a stock and a note's places, turns and sizes; one part for a top, following the document or the script by a row. What a hand placed stays where it is; what the number draws may stand elsewhere |
| Step 7: the eye at a session; a book's framing | `AttentionPart` grows spots that move, weights, and a follow that is a pure function of the moment (a row; no spring), so `FilmedTop`'s wants are looks and a seek, a render and the live show agree. `PageWatch` takes one record of where a reading is (seconds, or a share of its words), and `PageSight` and `BookFramingPart` hand it that |
| Step 8: the chain of mixes | done in step 12 |
| Step 9: `MarkedScript` and `WrittenScript`'s own readers | each a row of marks on `ScriptWalk`, as step 5's devices are |
| Step 18: a session's script written back, in `played_kind.gd`: `play_back` 52, `_stretches_back` 31, `readable` 16, `mark_line` 7 | open: which marks a hand may change (a picture's) is said in code; it becomes a row of the mark, and the rest one reader with step 9's |
| Step 18: a session as it is kept, in `played_kind.gd`: `gather` 47, `paged` 32, `in_the_way` 29, `heard_over` 28, `restaged` 25, `figures_before` 19, `page_story` 13, `events_before` 10, `session` 5, `story_round` 3 | open: an engine over `data/played/` that says "game" and "board" for what is played and what it is played on |
| Step 18: `prep_lacks` 20 and `prep_kept` 4, in `played_kind.gd` | open: what a preparation must have is asked by a toolset and by a pipeline's row; a form of `data/forms/` both read |
| Step 18: `EpisodePlan.beat_seconds` 14 | stays an engine: as rows its step would have to need the script, which changes what is stale (tried) |
| Step 18: `Skins.acts_done` 14 | stays an engine: it names acts and a skin, and no kind of show |
| Step 18: the keys of a show's document (`cards`, `deck`, `game`, `position`) in `EpisodePlan.make`, `tried`, `beats`, `beats_of`, `plays`, `over`, `timeline`; `EpisodeSetPart.told_aside`, `_build_set`, `hide_idle`, `advance`; `Dealt.moments` | the keys are on disk and stay; the members and parameters named for them (`WrittenWork.game`, `game_spec`, `game_dir`, `game_seed`) are step 23's |

- **Tests.** Each batch by the tests of the step it came from.
- **For the author to watch.** Where things stand on every desk; the eye at a session and over a book; the phones and the tablet.

### [x] Step 23 - every script named for what it does

- **Needs.** Step 22.
- **The list.** `scripts/named_things.sh` (made here): every script of `src/` whose class name, file name or header's first sentence has a word of section 5's test 1, or names a show. Printed with lines, largest first. Information, and this step's worklist.
- **Each one**, largest first, in batches by family (a book and its leaves; a pen and what it writes; hands; a session played on a top; a desk): by section 5. Its arrangement becomes rows on the primitive under it (`Sheet`, `Folded`, `Stacked`, `PenWay`, `Handled`, `LaidTop`, `FacePlay`); its procedure stays, named for what it does. A script that is generic already and only named for its first thing is renamed and its header says what it does; a class a note or a registry names by key keeps that key.
- **Ticked** when the list is empty, or holds only scripts whose report gives the row of procedures.md's table that says why they are a primitive.

## Stage five: agents apart (step 24)

### [x] Step 24 - the framework runs with no agent

- **Needs.** Step 23.
- **What is so.** `agent/` sits low in the stack, so every folder above may name it, and they do: `python3 docs.py --who TextGen`, `--who AgentJobs`, `--who AgentToolset`, `--who ImageGen` and `--who NoteAgents` list them (about 40 scripts of `world/`, 19 of `note/`, 10 of `ui/`). Engines read an agent's reply in their own bodies (`TextGen.extract_json` in `skins.gd`, `tables.gd`, `set_part.gd`, `motions.gd`). Toolsets (`*_tools.gd`) live beside the engines they work. Functions that only say what an agent is told sit on `Dealt`, `Skins`, `PlayedKind` and `EpisodePlan`.
- **What is an agent's.** Asking a model for words or a picture (`TextGen`, `ImageGen`, `AgentJobs`, the backends); what it is told and shown (a gatherer whose only reader is a step's `told` or `shows`, a prompt's slots); the tools it works with (`AgentToolset`, every toolset, `AgentTools`); its reply read and checked as a reply (`lands`); who does a job (`NoteAgents`); a chat with one (a Refine). Not an agent's: a file read; a written thing made safe whoever wrote it (`Described.safe`); a step's rows listed; a program or a host run on this machine (the voice, a bake); anything that plays, edits or exports.
- **Lands on.**
  1. ONE FOLDER. Everything that is an agent's is in `src/agent/`, and `agent` moves in `FOLDERS` to just under `app`: it may name every folder, and none but `app` names it. `docs.py --check` then holds the rule for good, and its first run after the move is this step's worklist.
  2. ONE SEAM, low in the stack (`core/` or `platform/`): a small script named for what it does, what can be asked for here and the asking of it. The framework asks it by key and is answered that nobody here does that where nothing is registered; `agent/` registers what it does as the app starts, wired by `app/`. A maker of steps (`agent`, `painter`), a card's Refine, a toolset served are each a row registered through it by path, never a class named from below.
  3. NOTHING BELOW ASKS AN AGENT IN ITS OWN BODY. An engine that reads a reply splits: what makes a written thing safe stays (it serves a file a person wrote as well), the asking and the reply's reading go to `agent/`. A toolset moves whole. A gatherer whose only reader is what an agent is told moves; one a card also reads stays, named for what it gathers.
  4. WITH NO AGENT THE APP IS WHOLE. Every note opens, plays, is edited and exported. Generate makes every step a `worked`, `run` or `host` maker makes, and leaves a step an agent makes waiting, said in a line on its row and filled by a file a person writes there (passed by Generate as a hand edit is). A control with nothing behind it is not shown. Nothing a person could do before this plan needs an agent after it.
- **In batches**: the seam and the folder's move (which prints the worklist); the toolsets; the makers and `ShowProducer`'s asking; the engines that read replies, by family; the cards and each Refine; then design.md's contract gains the rule (`scripts/autodoc/design.json`) and CLAUDE.md's map its line.
- **The second thing.** `tests/agent/no_agent_check.gd`: with nothing registered at the seam, a fixture note opens and plays, and `tests/fixtures/pipelines/two_voices.json` is generated as far as its `worked` step, its agent steps waiting and no error; one is then filled by a file and Generate goes on. Its control: with the canned replier registered, the same show is made whole.
- **Record.** The made record, `SAME`: a prompt's words do not change with where the code that fills them lives.
- **Tests.** `docs.py --check`, `no_agent_check`, and what `scripts/tests_for.py` gives for the scripts moved, once a batch; the full suite once at the end.
- **A script that does not split in two tries** stays whole, takes a row in `UPWARD` with one line of why, and is listed under "Left" in the report for the author.
- **Ticked** when `docs.py --check` passes with `agent` under `app`, `no_agent_check` passes, and `UPWARD` holds only rows the report lists.

## 8. Every script's fate

The 159 scripts `world/` gained. "delete" and "merge" name where the behavior goes; "data" what rows it becomes; "keep" is a primitive, a seam several formats share, or a family kept whole. By lines: 13 are deleted (6,000), 27 merged (6,700), 7 become data (1,700), 1 is cut, and 111 are kept (35,400, of which the three families and the session played on a top are 50 scripts). These are what the plan expects, not a target: no step is held to a count.

**Merge into the act plan and one face part (steps 1, 2, 5).**

| Script | Lines | Fate |
| --- | --- | --- |
| `count_part` | 194 | delete: a row of the `face_plays` part |
| `printer_part` | 133 | delete: a row of the `face_plays` part |
| `sweep_part` | 456 | delete: a row of `face_plays`; its marks become mark rows |
| `receiver_part` | 359 | delete: a row of `face_plays` |
| `program_part` | 800 | delete: a row of `face_plays`; its blocks stay `ScriptWalk` handlers on the play |
| `handset_part` | 1000 | delete: its carries to `Handled` (step 3), its screens to `face_plays`, its marks to mark rows |
| `browsed_part` | 1098 | delete: the same split; its pages are `BrowsingPart`'s |
| `counted` | 224 | keep as the play `count` |
| `line_printer` | 131 | keep as the play `lines` |
| `swept` | 612 | keep as the play `sweep` |
| `radio_band` | 342 | keep as the play `band` |
| `small_screen` | 183 | keep as the play `modes` |
| `menu_program` | 1038 | keep as the play `program`, cut to what `TextGrid` lacks: its panel layout is rows of its file |
| `text_grid` | 297 | keep: the grid every lettered play draws on |
| `faces` | 312 | keep |
| `face_shapes` | 422 | keep: part of `Faces` |
| `face_laid` | 50 | keep |
| `story_time` | 49 | merge into `StatesPart` (a state read `from` an act's field) |
| `handset` | 168 | data: its timings are ways (step 4), its screens and sounds rows of its play |
| `keypad` | 65 | merge into `Typist` (a pad is a typist whose keys take several presses) |
| `typist` | 178 | keep: characters landing ahead of a voice |
| `browsed` | 354 | merge: its moments into the play `pages`, its typing into `Typist` |
| `scrolled` | 140 | keep as the play `pages` |
| `pages_scrolled` | 197 | merge into `Scrolled` (one scroll over one or many pages) |
| `browse_acts` | 209 | data: mark rows |
| `browsing_part` | 485 | keep: the one part that browses pages, on a desk or alone |
| `reading_clock` | 38 | merge into `BrowsingPart`, its one user |
| `screen_plays` | 250 | data: its lookup is rows of the `films` part |
| `script_part` | 304 | keep: the script seam |
| `acts_walk` | 33 | keep |
| `synth_part` | 168 | keep |
| `own_lights_part` | 109 | keep: rows |
| `brought_part` | 17 | keep |
| `steady_voice` | 71 | keep |

**Merge into `Handled` and ways (steps 3, 4).**

| Script | Lines | Fate |
| --- | --- | --- |
| `handled` | 112 | keep: it grows the pose and the Work acts |
| `dealt` | 817 | delete: its ways are rows of `data/ways/`, its order `Handled`'s |
| `dealt_pile` | 76 | merge into `FlatLay` (a squared pile's slots) |
| `drawn_out` | 257 | merge: its ways are rows, its rim a clearance `CarryWays` asks |
| `taken_up` | 106 | merge into `CarryWays` with `StoodOn` answering what is clear |
| `held_up` | 274 | keep, cut: a held place that sways; its turns and twirls are ways |
| `stick_poses` | 114 | delete: ways |
| `stood_pieces` | 265 | delete: ways; its pieces are props |
| `shown_flat` | 121 | delete: ways |
| `hand_throws` | 461 | keep, cut: the record's playback; its rise and its way home are ways |
| `lens_pages` | 170 | delete: a held place and ways |
| `pen_gestures_part` | 300 | merge: the gestures are ways on the pen |
| `stocked` | 281 | merge into `Filed`; which is taken and put back is `Handled`'s |
| `thrown_bake` | 310 | keep; share one bake runner with `AssemblyBake` (confirm) |
| `group_laws` | 660 | keep: many members by one law |
| `pile` | 103 | keep |
| `filed` | 200 | keep |
| `flat_lay` | 145 | keep |
| `laid_flat` | 485 | keep |

**Merge into one top laid from a recipe (step 6).**

| Script | Lines | Fate |
| --- | --- | --- |
| `laid_top` | 783 | keep: it becomes the one builder |
| `dressed_top` | 625 | merge into `LaidTop`: a desk is a recipe |
| `top_dress` | 107 | merge into the `top` part |
| `top_part` | 112 | keep: the one part |
| `laid_top_part` | 139 | merge into the `top` part |
| `described_desk` | 111 | data: a prop that takes properties (`PropTakes`) |
| `stood_on` | 330 | keep: the one model of what stands where; it owns the one packer |
| `spread` | 108 | merge into `StoodOn.pack` |
| `set_down` | 130 | merge into `StoodOn.pack` |
| `set_stock` | 217 | keep |
| `set_things` | 57 | keep |
| `set_spots` | 197 | keep: a recipe's spots, read by `AttentionPart` |
| `set_flames` | 373 | keep |
| `room_drawn` | 87 | keep |
| `room_shell` | 91 | data: a room is a described prop (confirm) |
| `lit_row` | 58 | keep |
| `make_dress` | 135 | keep |
| `wires` | 160 | merge into `CordLay` (a cord whose way is written) |
| `fed_paper` | 87 | merge into `CordLay`'s `fold` |
| `cord_lay` | 823 | keep |
| `growth` | 1272 | keep |
| `sight_fit` | 302 | keep |
| `top_view` | 110 | keep |
| `named_places` | 87 | keep |
| `dried_ring` | 83 | data: an ornament hook (confirm) |
| `top_props` | 523 | merge into one section over any set, on `RoleProps` |
| `laid_top_props` | 465 | merge into the same section |
| `bound_book_props` | 273 | merge into the same section |
| `role_props` | 160 | keep: the section they stand on |
| `top_rows` | 602 | merge: `note` rows of the `top` part, drawn by `PartRows` |
| `laid_top_rows` | 359 | merge: the same |
| `episode_top_rows` | 126 | merge: the same |
| `written_rows` | 176 | merge: `note` rows of `written` |
| `scene_look` | 423 | keep |
| `scene_tools` | 198 | keep |

**Merge into the looks (step 7).**

| Script | Lines | Fate |
| --- | --- | --- |
| `filmed_top` | 515 | delete: its wants are looks `AttentionPart` settles |
| `page_watch` | 449 | keep: it becomes the one close-in over a page |
| `page_sight` | 158 | merge into `PageWatch` |
| `page_framing_part` | 113 | keep: the one part that answers `page_shot` |
| `book_framing_part` | 861 | merge into `PageFramingPart` on `PageWatch` |
| `page_camera_part` | 218 | keep |
| `miniature_sheet` | 48 | keep |

**Kept as they are: props and paper.**

| Script | Lines | Fate |
| --- | --- | --- |
| `sheet` | 596 | keep |
| `pad` | 508 | keep |
| `open_leaves` | 116 | merge into `Pad` (one surface a pen writes on; the binding a row) |
| `creased` | 244 | keep |
| `upright_cards` | 154 | keep |
| `layered_design` | 533 | keep |
| `folded` | 122 | keep |
| `stacked` | 103 | keep |
| `hinged_case` | 133 | keep |
| `mounted` | 205 | keep |
| `cut_solid` | 220 | keep |
| `prop_takes` | 113 | keep |
| `substances` | 48 | keep |
| `printed_card` | 763 | data: a face on `Trim` and `TypeColumn` (with the deck, step 8) |

**Kept as a family: the bound book (five formats name it).**

| Script | Lines | Fate |
| --- | --- | --- |
| `bound_book_part` | 1019 | keep |
| `book_page_part` | 625 | keep |
| `book_pages_part` | 284 | keep |
| `book_hand_part` | 305 | keep |
| `book_opens_part` | 144 | keep |
| `clipped_photos_part` | 433 | keep |
| `laid_book_part` | 37 | keep |
| `spread_layers_part` | 471 | keep |
| `between_leaves` | 62 | keep |
| `leaf_turns` | 146 | keep |
| `leaf_leap` | 207 | keep; its heap and fan are a `GroupLaws` law (confirm) |
| `page_block` | 192 | keep |
| `open_make` | 117 | keep |
| `page_tabs` | 193 | keep |

**Kept as a family: a page written by a pen (three formats name it).**

| Script | Lines | Fate |
| --- | --- | --- |
| `page_part` | 507 | keep |
| `page_state` | 668 | keep |
| `pen_part` | 875 | keep |
| `pen_state` | 52 | keep |
| `pen_lines` | 190 | keep |
| `hand_lines` | 125 | keep |
| `ruled_fill` | 186 | keep |
| `pen_waits` | 240 | keep |
| `written_part` | 232 | keep |
| `written_script` | 646 | keep; its marks move to the one walker (step 9) |
| `written_words` | 243 | keep |
| `written_acts` | 298 | keep |
| `written_acts_part` | 162 | keep |

**Kept as a family: hands nobody sees (the Studio's, on `Work`).**

| Script | Lines | Fate |
| --- | --- | --- |
| `hands_part` | 1595 | keep |
| `hands_work` | 897 | keep |
| `hand_layer` | 332 | keep |
| `held_piece` | 359 | keep; what it carries goes by `Handled` |
| `swept_tool` | 534 | keep |
| `ball_surface` | 205 | keep |
| `body_surface` | 127 | keep |
| `pair_surface` | 362 | keep |
| `contact_sounds` | 699 | keep |
| `sound_classes` | 212 | keep |
| `sound_class_shelf` | 37 | keep |

**One show under general names: a session played on a top (no new work here until a second kind of session ships).**

| Script | Lines | Fate |
| --- | --- | --- |
| `played_top` | 453 | keep, cut as its members leave (steps 4, 7) |
| `played_kind` | 211 | keep |
| `sat_round` | 183 | keep |
| `land_kind` | 308 | keep |
| `modeled_land` | 582 | keep |
| `ledger` | 347 | keep |
| `cutout_book` | 1008 | keep |
| `cutout_pages` | 181 | keep |
| `cutout_words` | 182 | keep |
| `page_staging` | 415 | keep |
| `sticker_shelf` | 75 | keep |
| `roll_notation` | 310 | cut: a roll is rows; its notation is read at the tool's edge |

## 9. The one-file data kinds

A kind is kept where two shipped things write a file of it. The rest fold, each with the step that converts its reader.

| Kinds (each one file) | Fold into | With |
| --- | --- | --- |
| `counts`, `printers`, `sweeps`, `bands`, `programs`, `typists`, `handsets`, `screens`, `keypads`, `browsed`, `scopes`, `waterfalls` | one kind `plays`: a file a device, its `play` naming the engine, the schema a `one_of` by it | steps 2, 5 |
| `grids` | stays while `TextGrid` is its own schema; a second grid ships with the phones' screens or it becomes a section of its play | step 5 |
| `dealt`, `stocks` and the timing sections of `holds` | `ways` (a file a way) and the rows of the part that deals them | steps 4, 8 |
| `holds` (two files) | kept: a held place | - |
| `lays`, `prints`, `moves`, `places` | kept until step 8 says what of the table is one artifact: likely one file of the table's own | step 8 |
| `pads`, `leaves` | one kind `pads`: a surface a pen writes on, its binding a row | with `OpenLeaves` into `Pad` |
| `spreads`, `layered` | one kind `layered`: the spread a section of its file | when the pop-up book is next touched |
| `mounts` | a row of the prop it mounts (`data/props/`) | when `Mounted` is next touched |
| `rounds`, `films`, `stagings` | sections of `played/board.json`, read through `PlayedKind` | step 7 for `films`; the others when a second session kind ships or the family is next touched |
| `lands`, `ledgers` | kept: each is read apart from a session | - |

## 10. Parts, and where things live

**A device needs no part script.** After step 5 a format puts a device on stage with rows alone: a prop with a named face (`data/props/`), a face (`data/faces/`), a play (`data/plays/`), a row of `face_plays.things` naming its role, face, play and the acts that feed it, mark rows for what a script says to it, a row of `attention.acts` for where the eye goes, sounds by name (`data/sounds/`), and where a hand carries it a row of moves and ways.

**Parts that remain** (a part stays where several formats name it or it is a seam every show needs): `world`, `set`, `environment`, `spine`, `opening`, `page_camera`, `top`, `work`, `script`, `synth`, `rests`, `attention`, `states`, `face_plays`, `films`, `pictures`, `censor`, `live`, `own_lights`, `brought`, `words`, `gaps`, `beats`; the book's (`book_pages`, `bound_book`, `book_page`, `page_framing`, `book_hand`, `clipped_photos`, `book_opens`, `spread_layers`, `laid_book`, `passages`, `framed_scenes`); the written page's (`page`, `pen`, `written`, `written_acts`); the Studio's (`hands`, `head`, `screen`); `web` and `browsing`; `likeness`, `animation`. Parts that go: `count`, `printer`, `radar`, `receiver`, `terminal`, `phones`, `tablet`, `screens`, `lift` (if `drink` plays the mug), `laid_top`, `book_framing`, `pen_gestures`, and with step 8 `table`, `cards`.

**`world/` is not split by this note.** A split before the merges is a re-sort. After step 7 the families are plain in the code that is left: things made from descriptions; sets and what stands on them; acts and motion; faces and what plays on them; pages, books and pens. No step here moves a script for its folder's sake. Should a split be asked for later, `python3 docs.py --folders` and a dry run of each script's names say whether the five stack with none naming upward.

## 11. Every script of `src/legacy/`, and the step that deletes it

| Step | Scripts |
| --- | --- |
| 12 | `cards_part`, `deck_shuffle`, `deck_box`, `card_deck` |
| 13 | `table_part`, `table_look`, `work_acts`, `table_plan`, `table_things`, `table_build`, `fixed_table`, `table_set`, `table_state` |
| 15 | `table_producer`, `table_episode`, `table_prompts`, `step_graph`, `episode_rename`, `head_design`, `table_refine`, `popup_engineer` |
| 16 | `set_dresser_tools`, `game_tools`, `painter_tools`, `popup_tools`, `page_look_tools`, `solver_tools`, `puppeteer_tools`, `diorama_tools`, `decorator_tools`, `model_tools`, `act_sound_tools`, `game_prep_tools`, `table_preview`, `table_blueprint`, `set_scene`, `popup_studio`, `model_studio` |
| 17 | `episode_card`, `world_rows`, `episode_props`, `animation_rows`, `episode_environment`, `popup_rows`, `episode_script`, `world_props`, `table_plan_view`, `episode_walk` |
| 20 | the 42 scenes of `legacy/scenes/` and the ten scripts of `legacy/geometry/` |
| 21 | `legacy/scenes/roster.gd` (moved to `scene/`) |

That is all 48 of `bespoke/`, 43 of `scenes/` and 10 of `geometry/`. What next/migration.md's queue still shows open is in these steps: its Track F is steps 14 to 17, C6 and C7 are step 12, A1 and A2's unfinished scripts are step 17, and C4 (a law an agent writes) is a tool of step 16's file for the role that blocks a show's moves.

## 12. What of next/migration.md is replaced

| Its rule | What it let happen | In its place |
| --- | --- | --- |
| The unit of work is a script ("one package", "a script a run") | one script in, one engine out, shaped like the script | the unit of work is a behavior of section 3: a step converts every user of it together |
| Rule 3, a script "named for what it does" that "takes arguments" passes | a general name over one show's behavior | the gate of section 5: no noun, no twin, two shipped users, no private clock |
| Loop step 7 and the node gate: a second thing in `tests/fixtures/` proves an engine | thirty kinds with one file, engines one show uses | a fixture is never a user: two shipped things in the same step |
| Loop step 5: a new kind "with its `SCHEMA` beside the engine that reads it" | one kind an engine, the schema the show's settings | no kind without two files from shipped things; else rows in a file that exists |
| The exits table sorts a script's functions by notation (rows, law, face, hook, node) | nothing asked whether another script already did the same | the read pass looks for the twin first (`--who` on section 3's row) |
| Five tracks side by side, each its own files | the phones (D), the cards (C) and the pen (E) each solved carrying alone | one order; a step crosses tracks |
| The gates "`src/` is smaller" and "lower the cap", and "stop where `src/` would grow" | lines moved out of legacy to pass | no size gate; the three counts are reported as information |
| The loop's order: write, switch, gates, per script | one edit, one test | the batch loop of section 6 |

What stays: its rules 1, 2, 4, 5, 6 and 7 (nothing new in legacy; four notations; delete what is replaced in the same change; what a person made still plays; similar behavior; the look is the author's, after), its "For the author to watch" list, which each step adds to, and next/procedures.md whole.

## 13. What is decided, and what the author may look at after

Nothing here waits for an answer. Each call is made; the author may look afterwards and say otherwise, and a step is then taken back or redone.

| Call | Decided |
| --- | --- |
| Whether code leaves legacy where only one show uses it | it does: the gate's test is a second thing made as data with no code change (section 5, test 3), never a second shipped user |
| Whether the makers and the step graph stay code | they do not: a show's steps are a pipeline in `data/pipelines/`, and a step's gathering is `told` rows and named gatherers (step 14) |
| Who writes a law | the role that blocks a show's moves (the table's puppeteer), by a tool of its toolset's file; no role is added |
| The visualizer's scenes and what they are built of | made declarations in `data/scenes/` under the same names, never deleted unplayed; forms move to `geometry/` (stage three) |
| Whether a scene's draws inside it are held | no: the same seed picks the same scenes in order; a scene may fall otherwise inside |
| How far a desk's look may move under one builder and one packer | what a hand placed stays; what the number draws may stand elsewhere (step 22) |
| Whether the wash gets back knocks, thrown things and going round what stands | no: the law's wash is the wash |
| Whether episodes already made may be migrated | once, as they are read, the file before kept as a version; a key on disk, a salt and a scene's file name never change spelling |
| Whether a prompt's words may change | never: a made record that differs by a word is a failure |
| How cards, the pen and a piece move by ways | as parity holds them, within 1 mm and 1 degree |
| The eye at a session and over a book | one schedule, a pure function of the moment (step 22) |
| Whether `world/` splits into folders | not by this note: a script goes to the folder of what it is as it is made, and no step re-sorts `world/` |

To look at afterwards, in the order it lands: next/migration.md's "For the author to watch", which every report adds to.

## 14. Unsure, and the check that settles each

| Unsure | The check |
| --- | --- |
| The groups of section 3 were compared by headers, method lists and the bodies named in section 2; rows 7, 9 and 10 by headers and call sites only | each step's "Confirm first" |
| Whether `flown` and a tumble can be said in keys | step 4 keeps them as code and reports what is missing |
| Whether `Work`'s `drink` can play the Dispatch mug | step 3's check: both bodies read side by side |
| Whether `LeafLeap`'s heap and fan are a group law | write the law for a fixture of twelve leaves against `LeafLeap.lies`; if its terms pass 40, it stays code |
| Whether `ThrownBake` and `AssemblyBake` share a runner | `diff` of the two scripts' process handling; merge only what is the same line for line |
| Whether `RoomShell` and `DriedRing` are data | each written as a prop description and an ornament hook in a fixture: built the same to the eye in `PropViewer`, or kept |
| Whether a `note` row is kept under a part's key that a step deletes | `grep -n '"note"'` over the part's `FIELDS` before the step; a one-time move where one is |
| The expected totals of section 8 | counted again in each report: `find src -name '*.gd' -print0 \| xargs -0 cat \| wc -l`, the same for `src/world` and `src/legacy/bespoke`, and the script counts |
| Whether `told` rows can say every step's gathering | step 14's pilot: the four first steps' prompts are `SAME`; what will not go in rows is a named gatherer |
| Whether a second thing made in steps exists outside the table | `python3 docs.py --who StepPlan` and `--who KeptSteps`; where none can be converted, the second is step 15's fixture pipeline, made in step 14 |
| Whether anything is left of `table_part` once its functions are landed | step 13 sorts every function first; a part is made only for what is left |
| Whether a simulation scene can be a layer kind without being that scene renamed | section 5's test 1 on the layer's header, and a second declaration unlike the first |
| Whether the made record's seam builds every prompt without starting a job | step 11's own test; a step with no seam is recorded by its inputs (the files it is told and its rules file) and the report says so |

## The report

At a step's end, in `dist/migration_reports/S<N>-<name>.md` and in the reply, in plain sentences, then on to the next step: the step and how much of it landed; "New scripts" (each file created under `src/`, with the primitives it was checked against and what besides the step's own show reaches it; most steps have none); "Decided" (each choice made and each "Confirm first" path taken, a sentence of why); what was deleted and added, each file with its lines, so the step can be committed alone; the three line counts and the script counts, before and after, as information; the runs made and how each ended, with how many times each was run; "For the author to watch"; "Left" (each user or way still on its old code, and what it needs); "Missing" (what a primitive lacks, with the two users that need it); "Seen, not touched". Each "For the author to watch" line is also added to next/migration.md's list of that name.
