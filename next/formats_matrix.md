# Formats as data - the matrix

**Status.** What the formats-as-data migration (next/formats_as_data.md) has and what remains, one row a thing. ✅ done, 🟡 part
way, ⬜ not begun, — not needed. Sizes are lines left in the code a row would move or empty; they shrink as rows land. The prose,
the order and the why are next/formats_as_data.md's; this is the table to read at a glance.

**Next.** The pop-up book first (its row below), then the rows marked "next" in order. **To judge:** what the pop-up book still
lacks for a video beyond next/reading_formats.md's list, and when the Letter's pen can be watched again (the writing engine's merge moves it).

## The framework

| Primitive | Status | What it is |
|---|---|---|
| A format is a definition | ✅ | `data/formats/*.json` on the plain `Format`; no script extends it (docs.py `check_no_format_scripts`) |
| Parts by key | ✅ | `FormatPart.PARTS` rows, a definition names them by key, never a path (docs/parts.md) |
| A part asks another | ✅ | `Format.answerer` / `asked` (one answer in a definition, `check_framework`); `part_by` reaches one by key |
| A part never names another's class | ✅ | `check_framework`; a book in another hand reaches its parts by `the_pages`, `the_bound_book`, `the_page` |
| The document, once per change | ✅ | `FormatPart.took_document(doc, changed)`: each part told which keys changed |
| A note's settings of its parts | ✅ | `PartRows` on the Format card: a row marked `note`, kept in the block's `parts`, migrated once by `was` (and read by `was` by the format from a document no card has moved yet, `Format._note_of`) |
| The frame's order | ✅ | `before_advance`, `advance`, `after_advance` |
| One act engine, members | ✅ | `Work` with `WorkMember`s (hooks for taking, building, scheduling, posing, solving); members held weakly; a table's work is a plain `Work`, `TableWork` its own part among its members |
| Written acts read by `Work` | ✅ | `_take_acts` / `_resolve`: made safe, found on the set, each member's step a hook; a part's own acts say `found` |
| The spine | ✅ | `SpinePart`: follows the heard words, has a placing part place the acts (`rests`, Dispatch's; `words`, Studio's; `gaps`, Table's), plans in phases (`planned_first`) |
| Script grammars as data | ✅ | `ScriptGrammar` (`formats/`): each part's `MARKS`, `BLOCKS`, `classify`, `FENCES`, and options a reader's grammar sets (`IN_PARA`, `NAMED`, `JOINED`, `RUNS_OVER`, `REGIONS`, `PASSAGES`...), walked by `each_block`; every reader on it |
| Motion laws as data | 🟡 | `VerbLaws` (formula terms: strokes, circles; taps) read by `Work` through a point's `rub` (`WorkLaws.rub_at`), and `Motions.LAWS` (the table's, `rub` among them); Studio's held things posed by `Work` (law `hand`); next: its verbs' motions `Work`'s tracks |
| A format's folder holds no engine | ✅ | docs.py: no laws, verbs, act reader or scheduler outside `world/` (`ENGINE_DEFINES`), and no script extends `Work` anywhere: a format adds members |
| Every show with props audited | ✅ | `ShowAudit` via `audit_things`, held off the registry (`check_framework`) |

## The formats

| Format | Definition | Its own code left | Card | Script reader | Motion | Remains |
|---|---|---|---|---|---|---|
| Auto, Full frame | ✅ | — | — | — | — | — |
| **Pop-up book** | ✅ desk look, world, set, environment, pages, bound book, page drawn, popup, book camera | `PopupPart` 757, popup tools and engineer ~700 (in `desk/`) | ✅ settings on `PartRows`; `PopupRows` its pipeline only | — (the book's layout) | — | its files leave `desk/` with the rest |
| Novel | ✅ world, pages, bound book, page drawn, book camera | — | ✅ generic | — | — | — |
| Notebook | ✅ + notebook | `NotebookPart` 952 | ✅ generic | — | — | — (on the book's primitives, its layout `hand`) |
| Comic | ✅ one part | `ComicPart` 1,120 + its camera and spread | ✅ generic | — | — | onto the book's primitives (pages, framing) |
| Tablet | ✅ world, tablet reading | `TabletReadingPart` 1,587 | ✅ generic | ✅ on `ScriptGrammar` (its markdown its `classify`, its chat a region) | — | its reader onto `ScriptWalk`; onto the book's primitives |
| Likeness | ✅ one part | `LikenessPart` 778 | ✅ generic | — | — | little: a part of its own already |
| Letter | ✅ spine, pen, opening, desk, letter | `DeskPart` 1,972, `LetterPart` 955 | ✅ desk look on `PartRows`; `LetterRows` its agent pick and sketches | ✅ on `ScriptGrammar` (one handler a mark, `before_block`) | 🟡 paces are `PenPart`'s choice (`DeskPace`, `LetterPace`) | the pen's plan generic, into `world/` (the writing merge below) |
| Desk (lesson, episode) | ✅ + episode desk | `EpisodeDeskPart` 567 | ✅ as the Letter | ✅ on `ScriptGrammar` | 🟡 `EpisodePace` | as the Letter |
| Dispatch | ✅ 25 parts, its devices in `world/` | `DispatchPart` 818, `DispatchSet` 1,931, screens 343, sounds 571 | ✅ its seed, makes and parts' rolls on `PartRows` (`DispatchPart`'s rows); `DispatchRows` its pipeline and what the script asks | ✅ `DispatchScript` on `ScriptWalk` | ✅ `Work` | `DispatchSet` into the layout merge; screens' faces as data; sounds as recipes |
| Studio | ✅ all `world/` parts | `HandActs` 463 and its layers (`FurSurface`, `PairSurface`, `BodySurface`, `BrushTool`), `HandsWork` 500 | ✅ its choices on `PartRows` (`SetPart`'s makes and places, `HandsPart`'s act takes, words and levels); `WorldRows` its pipeline | ✅ its marks | ✅ `Work` poses what the hands hold (law `hand`, its member `HandsWork`: `Work.held_at`, the keep-clear push); verbs on `VerbLaws`, laid by the layer of what they are done to | its verbs' motions made by `Work` itself, the layers members drawing in the work's frame; `HandActs` gone |
| Table | 🟡 world, spine, gaps, table, opening | `TablePart` 2,830; `TableWork` a member | ✅ generic | ✅ on `ScriptGrammar` (`PASSAGES`) | 🟡 `Work` reads its acts; members: physics, paint, assembly, game, air, pours, writing | its world `WorldPart`'s (the whole format leaves the tree while a table is built on a worker), its words followed by the spine, its acts placed by `gaps`, its name, intro blur and fades the generic `opening`'s (the table answers `opening_held_at` and colors `opening_title`); next: set and environment parts, the work's beats (`Work.schedule`) a placing part |

## The merges (one engine where there are two)

| Merge | Status | What joins |
|---|---|---|
| One writing engine | 🟡 | ✅ the hand, the ink and the pen in `world/` (`Handwriting`, `Ink`, `Pen`); the nib's way through a page's actions is `PenWay` (reach, write, settle, park, the hand settling through a long wait), the desk's pen on it byte for byte, the table's pen coming down and settling by its pieces (`approach`, `settling`); ⬜ the table's writes placed in time so its pen walks the whole way, the pad a prop with a surface |
| One layout engine | 🟡 | `Layout` (`world/`): a recipe of `data/layouts/` names its primitives and sets them - `scatter`, `pack`, `stand`, `fit`, and what a built thing fills and hides (its solids). ✅ the desk's placing (`desk.json`: `DeskLook`'s scatter and pack), the recipe named by a definition (the set's told `layout`, the desk's own where none is named; Dispatch's generator builds only its desk and keeps its one); ✅ Dispatch's big things stood and small things fitted (`dispatch.json`), its solids, its misfit as the recipe's terms, its phones' rows and fan, the roots (`Roots`), the satellite's arm (`PanelArm`), the cables (`CableLay`), the paper and its heap (`PaperFeed`), the tablet's numbers; ⬜ its camera spots as rows, its device builders |
| One law table | 🟡 | ✅ a table act rubs or taps (`rub`, and an `aim`'s end `at` with a `rub`: `VerbLaws` through `WorkLaws.rub_at`); ✅ what Studio's hands hold posed by `Work` (law `hand`, `HandsWork`); ⬜ Studio's verbs' motions made as `Work`'s tracks (each surface's layer its own: `HandActs.SURFACES`, `surface_of`) |
| Book primitives | 🟡 | ✅ pages (`BookPagesPart`, its layout a row), the bound book (`BoundBookPart`), the page drawn (`BookPagePart`), framing (`BookCameraPart`: its wide, bare-spread and close aims settings a definition sets, the pop-up book's in popup.json); ⬜ the comic and the tablet on them |
| Script readers | ✅ | Dispatch, Studio, the Letter, the lesson (`DeskScript`), the tablet, the table's card reading: each on `ScriptWalk.blocks` with its options, walked by `each_block` |
| Cameras | 🟡 | ✅ one follow (`CameraFollow`), the book's a part; the desk's stays the desk's (it frames the line the plan writes) |

## The folders that empty

| Folder | Files | Lines | Done when |
|---|---|---|---|
| `src/desk/` | 26 | 10,117 | the writing and layout merges land and the pop-up book's files move: little but recipes |
| `src/letter/` | 3 | 806 | its card's sketches a generic "an agent draws a mark's picture" step |
| `src/dispatch/` | 10 | 4,970 | the layout merge lands, its screens and sounds are data |
| `src/table/` | 70 | 57,272 | `TableWork` gone and `TablePart` parts; what stays is the card table itself (the deck, the cloths) |

## Everything else as data (step 7)

| Engine | Status | Its specifics as rows |
|---|---|---|
| Sound effects (`SoundEffects` 331) | ✅ | a synth patch, numbers a designer hears |
| What is heard round a scene (`Soundscape`, `SynthPlace`, `data/sounds/environment.json`) | 🟡 | its kinds recipes, their plays `Synth.PLAYS` rows; `SynthPlace` still renders by its own blocks, its `Band` and bubbles beside `SynthVoices` |
| The air (`Effects` 1,354: fog, motes, bursts) | 🟡 | one engine, its kinds rows an agent writes in (`KINDS`, `MOTES`, `FOG_SHAPES`, `BURSTS`); the shafts (`LightShafts`) and a stage's beams (`StageBeams`) still engines of their own, next onto it |
| The work's and the desk's sounds (`Synth`, `data/sounds/`: the desk, the table's work, the hands' room) | ✅ | recipes on one synthesizer |
| How words are said (`DeliveryBank` 1,169) | 🟡 | the vocabulary is rows (`AXES`, `DEGREES`, `SHAPES`, `ACTS`, `BANK`); the voice host's inflection (a question's rise, emphasis, a drawn word: hosts/voice/inflection.py) still code - next as rows, judged by ear |

## The pop-up book (for the video)

| What | Status |
|---|---|
| Its definition on generic parts, the book's camera a part | ✅ |
| Renders: the cover, the spread opening, pop-ups standing with shadows, the words on both pages | ✅ (book look probe) |
| `popup_check`, `format_parts_check` (its wide view as its desk is dressed), `notebook_check` | ✅ |
| The paper engineer run on a real note | ⬜ (next/reading_formats.md) |
| A whole reading played, then exported | ⬜ |
| A piece placed off the gutter, through a turn | ⬜ |
| The lamp's shadows on the scenery; a candle too near a piece blooming | ⬜ to look at |
| Pull tabs; pieces that turn as the page does | ⬜ new |
| What else it lacks for a video | ? the author's list |
