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
| A part never names another's class | ✅ | `check_framework`; a book in another hand reaches its parts by `the_pages`, `the_bound_book`, `the_page`, `the_framing` |
| The document, once per change | ✅ | `FormatPart.took_document(doc, changed)`: each part told which keys changed |
| A note's settings of its parts | ✅ | `PartRows` on the Format card: a row marked `note`, kept in the block's `parts`, migrated once by `was` (and read by `was` by the format from a document no card has moved yet, `Format._note_of`) |
| The frame's order | ✅ | `before_advance`, `advance`, `after_advance` |
| One act engine, members | ✅ | `Work` with `WorkMember`s (hooks for taking, building, scheduling, posing, solving); members held weakly; a table's work is a plain `Work` held by its `work` part (`written`), `TableWork` its own part among its members |
| Written acts read by `Work` | ✅ | `_take_acts` / `_resolve`: made safe, found on the set, each member's step a hook; a part's own acts say `found` |
| The spine | ✅ | `SpinePart`: follows the heard words, has a placing part place the acts (`rests`, Dispatch's; `words`, Studio's; `gaps`, Table's), plans in phases (`planned_first`) |
| Script grammars as data | ✅ | `ScriptGrammar` (`formats/`): each part's `MARKS`, `BLOCKS`, `classify`, `FENCES`, and options a reader's grammar sets (`IN_PARA`, `NAMED`, `JOINED`, `RUNS_OVER`, `REGIONS`, `PASSAGES`...), walked by `each_block`; every reader on it |
| Motion laws as data | 🟡 | `VerbLaws` (formula terms: strokes, circles; taps; the verbs' rows) read by `Work` through a point's `rub` (`WorkLaws.rub_at`), and `Motions.LAWS` (the table's, `rub` among them); Studio's held things posed by `Work` (law `hand`), its verbs' motions made by `Work` (`Work.motion`) |
| A format's folder holds no engine | ✅ | docs.py: no laws, verbs, act reader or scheduler outside `world/` (`ENGINE_DEFINES`), and no script extends `Work` anywhere: a format adds members |
| Every show with props audited | ✅ | `ShowAudit` via `audit_things`, held off the registry (`check_framework`) |

## The formats

| Format | Definition | Its own code left | Card | Script reader | Motion | Remains |
|---|---|---|---|---|---|---|
| Auto, Full frame | ✅ | — | — | — | — | — |
| **Pop-up book** | ✅ desk look, world, set, environment, pages, bound book, page drawn, popup, book camera | `PopupPart` 757, popup tools and engineer ~700 (in `desk/`) | ✅ settings on `PartRows`; `PopupRows` its pipeline only | — (the book's layout) | — | its files leave `desk/` with the rest |
| Novel | ✅ world, pages, bound book, page drawn, book camera | — | ✅ generic | — | — | — |
| Notebook | ✅ + notebook | `NotebookPart` 952 | ✅ generic | — | — | — (on the book's primitives, its layout `hand`) |
| Comic | ✅ pages (layout `panels`), panel camera, comic | `ComicPart` 922 (its panels cast and drawn on its canvas), `PanelCameraPart` 1,063 | ✅ generic | — | — | its drawn spread onto the bound book's leaves, once a 3D page holds a live panel |
| Tablet | ✅ world, spine, gaps, tablet reading | `TabletReadingPart` 1,516 (its words followed by the spine, its acts placed by `gaps` at its own lead and tail) | ✅ generic | ✅ on `ScriptGrammar` (its markdown its `classify`, its chat a region) | — | its reader onto `ScriptWalk`; onto the book's primitives |
| Likeness | ✅ one part | `LikenessPart` 778 | ✅ generic | — | — | little: a part of its own already |
| Letter | ✅ spine, pen, opening, desk, letter | `DeskPart` 1,383 (the page, its ink, the pen picked up, the camera), `LetterPart` 963 | ✅ desk look on `PartRows`; `LetterRows` its agent pick and sketches | ✅ on `ScriptGrammar` (one handler a mark, `before_block`) | ✅ the plan `PenPart`'s (`world/`), the desk answering its `page_*` questions; its pace `LetterPace` | the paces' scripts into `world/` with the table's pen (the writing merge below) |
| Desk (lesson, episode) | ✅ + episode desk | `EpisodeDeskPart` 576 | ✅ as the Letter | ✅ on `ScriptGrammar` | ✅ as the Letter; its pace `EpisodePace` (the lesson's `DeskPace`) | as the Letter |
| Dispatch | ✅ 25 parts, its devices in `world/` | `DispatchPart` 818, `DispatchSet` 1,952, screens 343 (its sounds `Synth` recipes) | ✅ its seed, makes and parts' rolls on `PartRows` (`DispatchPart`'s rows); `DispatchRows` its pipeline and what the script asks | ✅ `DispatchScript` on `ScriptWalk` | ✅ `Work` | its devices' builders (place, faces, tint) by recipe; its screens' printed faces (`DispatchScreens`: the chart, the dial, the gain scale, the keypad) agents' ornaments once an ornament prints words (`Ornaments`), never a drawing language of their own |
| Studio | ✅ all `world/` parts | its layers (`HandLayer` 231: `FurSurface`, `PairSurface`, `BodySurface`, `BrushTool`), `HandsWork` 573 | ✅ its choices on `PartRows` (`SetPart`'s makes and places, `HandsPart`'s act takes, words and levels); `WorldRows` its pipeline | ✅ its marks | ✅ `Work` poses what the hands hold (law `hand`, its member `HandsWork`: `Work.held_at`, the keep-clear push); verbs on `VerbLaws`, their motions made by `Work` (`Work.motion`, recorded tracks), laid by the layer of what they are done to, each layer a member drawing in the work's frame | keep-out volumes folded into `value`; the hand-offs `Work`'s channels |
| Table | 🟡 world, spine, gaps, beats, work, environment, table, set, opening | `TablePart` 2,696; `TableWork` a member | ✅ generic | ✅ on `ScriptGrammar` (`PASSAGES`) | 🟡 `Work` reads its acts; members: physics, paint, assembly, game, air, pours, writing | its world `WorldPart`'s (the whole format leaves the tree while a table is built on a worker), its words followed by the spine, its acts placed by `gaps`, its name, intro blur and fades the generic `opening`'s (the table answers `opening_held_at` and colors `opening_title`); its fog and motes the `environment` part's (the table hands its own elements, places for the air, stage and number through `environment_inputs`; its bursts and what the wind carries stay its staging); its work's acts placed in beats under the words by `beats` (`BeatsPart`, the runs handed to `Work.place_runs`); its build its own script (`TableBuild`), its things the `set` part's (`SetPart.stand_now` with the `table` generator, `TableSet`; placed first, then lit and handed to the work; audited as a set's); its work the generic `work` part's (`WorkPart`, `written`: the episode's `acts.json` built by it inside the table's build, placed by `beats` through it, ticked by it where the table's frame asks - after the cards, the eye and the ride, before the waits, the sounds, the light and the air; `TableWork` made by the table as it first asks for the work, its first member); next: the work's waits and sounds (the physics, the bricks' record and the game holding the show, `WorkSounds`) the `work` part's - step 4's Next |

## The merges (one engine where there are two)

| Merge | Status | What joins |
|---|---|---|
| One writing engine | 🟡 | ✅ the hand, the ink and the pen in `world/` (`Handwriting`, `Ink`, `Pen`); when a pen does each thing on a page, against the words, is `PenPart`'s plan (a format naming `pen` gets it; its page answers `page_*`; `PenPlan` the numbers its scripts share), the nib's way through it `PenWay` (reach, write, settle, park, the hand settling through a long wait), the table's pen coming down and settling by its pieces (`approach`, `settling`); ⬜ the table's writes placed in time so its pen walks the whole way, the pad a prop with a surface |
| One layout engine | 🟡 | `Layout` (`world/`): a recipe of `data/layouts/` names its primitives and sets them - `scatter`, `pack`, `stand`, `fit`, and what a built thing fills and hides (its solids). ✅ the desk's placing (`desk.json`: `DeskLook`'s scatter and pack), the recipe named by a definition (the set's told `layout`, the desk's own where none is named; Dispatch's generator builds only its desk and keeps its one); ✅ Dispatch's big things stood and small things fitted (`dispatch.json`), its solids, its misfit as the recipe's terms, its phones' rows and fan, the roots (`Roots`), the satellite's arm (`PanelArm`), the cables (`CableLay`), the paper and its heap (`PaperFeed`), the tablet's numbers, its camera spots' framing (`spots`: each spot's offsets and lens, its rule what it frames); ⬜ its device builders |
| One law table | 🟡 | ✅ a table act rubs or taps (`rub`, and an `aim`'s end `at` with a `rub`: `VerbLaws` through `WorkLaws.rub_at`); ✅ what Studio's hands hold posed by `Work` (law `hand`, `HandsWork`); ✅ Studio's verbs' motions made by `Work` as recorded tracks (`Work.motion`, law `track`), each surface's layer a member (`HandLayer.SURFACES`, `surface_of`) |
| Book primitives | 🟡 | ✅ pages (`BookPagesPart`, its layout a row: typeset from the document, or `panels`, a comic's spreads paged by the show's cuts, `PanelLayout`), the bound book (`BoundBookPart`), the page drawn (`BookPagePart`, or a comic's `ComicPart`), framing (`BookCameraPart`: its wide, bare-spread and close aims settings a definition sets, the pop-up book's in popup.json; or `PanelCameraPart` flown over a spread of panels); ✅ the comic on them; ⬜ the tablet |
| Script readers | ✅ | Dispatch, Studio, the Letter, the lesson (`DeskScript`), the tablet, the table's card reading: each on `ScriptWalk.blocks` with its options, walked by `each_block` |
| Cameras | ✅ | one follow (`CameraFollow`) for every flown camera, the book's and the comic's parts (`BookCameraPart`, `PanelCameraPart`); the desk's its own, framing the line the pen's plan writes (read from `PenPart`) |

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
| What is heard round a scene (`Soundscape`, `SynthPlace`, `data/sounds/environment.json`) | 🟡 | its kinds recipes, their plays `Synth.PLAYS` rows; its voices the generic synthesizer's, `BlockVoices` (audio/) beside `SynthVoices`' sines and bursts - a band, an eddy, a bubble, a call and the space round them, each set by what it is handed; `SynthPlace` its recipes read, its parts' algorithms, the dial and the limiter; next: its parts' algorithms beside `SynthKinds`' as recipes' algorithms |
| The air (`Effects`: fog, motes, bursts, drift, shafts, beams) | ✅ | one engine (`Effects.build`, one `Air` built and ticked), two specs feeding it: the set dresser's effects (its kinds rows an agent writes in: `KINDS`, `MOTES`, `FOG_SHAPES`, `BURSTS`) and the Environment's light in the air (`Surroundings.rays`: its shafts and beams elements, built by `LightShafts` and `StageBeams` as `Drifts` builds the drift, each element's level its own) |
| The work's and the desk's sounds (`Synth`, `data/sounds/`: the desk, the table's work, the hands' room) | ✅ | recipes on one synthesizer |
| How words are said (`DeliveryBank` 1,147) | 🟡 | the vocabulary is rows (`AXES`, `DEGREES`, `SHAPES`, `BANK`); the acts one file, `data/delivery/acts.json` (what the app shows and what the voice host does: `act_mark`); next the question and emphasis rules as rows, judged by ear |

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
