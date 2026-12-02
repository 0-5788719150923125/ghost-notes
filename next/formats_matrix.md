# Formats and things as data - the matrix

**Status.** Formats as data is done: every format is a definition of generic parts on the plain `Format`, its engines one each
(the prose and the why: next/formats_as_data.md). Now: things as data - every other place where a mechanism is bespoke code,
moved onto a generic engine fed rows (the second table). ✅ done, 🟡 part way, ⬜ not begun.

**Next.** The open rows of "Things as data", top to bottom. **To judge:** what the pop-up book still lacks for a video (its
table, last).

## Built

- **A format** - a definition in `data/formats/`, its parts `FormatPart.PARTS` rows by key; a part asks another through the format
  (`Format.QUESTIONS`, every question a row, an unanswered one an error) and never names its class.
- **The spine** - the heard words followed (`SpinePart`), the acts placed by a placing part: `rests`, `words`, `gaps`, `beats`.
- **One engine each** - acts (`Work` and its members), writing (`PenPart`, `PenWay`), layout (`Layout`, `data/layouts/`), the
  book (pages, bound book, page drawn, framing), script grammar (`ScriptGrammar`), sound (`Synth`, `BlockVoices`, `SynthVoices`),
  the air (`Effects`), the camera's follow (`CameraFollow`), a set (`SetPart` and its generators), the environment
  (`EnvironmentPart`), the opening (`OpeningPart`).

## The formats

| Format | Its parts | Its own code |
|---|---|---|
| Auto, Full frame | scenes | - |
| Novel | world, book pages, bound book, page drawn, book camera | - |
| Notebook | the novel's + notebook | `NotebookPart` 974 |
| Pop-up book | the novel's + desk look, set, environment, popup | `PopupPart` 760 and `PopupDesign` in `world/`; its paper engineer, tools, studio, walk and rows in `row/` |
| Comic | book pages (`panels`), panel camera, comic | `ComicPart` 952, `PanelCameraPart` 1,063 |
| Tablet | world, spine, gaps, tablet reading | `TabletReadingPart` 1,516 |
| Likeness | likeness | `LikenessPart` 778 |
| Letter | desk look, world, set, environment, spine, pen (`letter`), opening, page, pen gestures, pictures, desk, letter | `DeskPart` 658, `LetterPart` 556 (its marks laid out, the camera's arc) |
| Desk | desk look, world, set, environment, spine, pen (`episode`), opening, page, desk, episode desk | `EpisodeDeskPart` 449 (an episode's acts made the desk's actions, the voice's rests) |
| Dispatch | 25 parts, its devices in `world/` | `DispatchPart` 835, `DispatchSet` 1,952 |
| Studio | world, set, environment, spine, words, head, hands, work, screen, opening, episode | `HandsWork` 573, `HandLayer` 231 |
| Table | world, spine, gaps, beats, work, environment, table, set, opening | `TablePart` 2,696 (the card table: deck, cards, cloths, camera) |

## Things as data

| Thing | Status | Next |
|---|---|---|
| The desk family's generic code | ✅ | in `world/`: the desk's set generator and cards, the prop library, `LegalPad`, `PagePart`, the paces, `DeskLight`, `Flame`; `src/letter/` gone |
| A writing page | ✅ | `PagePart` (`page`): the pad, its ink, the pen picked up and set down, the pages turned |
| The Letter and the episode desk as definitions | ✅ | each a definition of generic parts (`page`, `pen_gestures`, `pictures`, the sketch step); `LetterPart` keeps the letter's own - its document read, its opening and end, the camera's arc over its own turns |
| What stays specific | - | the letter's own part (`LetterPart`: its document read, its opening and end, the camera's arc over its own turns - next a generic page camera); an episode's acts made the desk's actions (`EpisodeDeskPart`, in `table_show/` as it reads the table's episode); the pop-up book's paper engineer, its tools and studio (`row/`, with its rows and walk) |
| The table's work's members | ✅ | in `world/`, members any format's work joins as the table's does, reading only the work and its members' answers: the physics (`WorkPhysics` and its parts), the painter (`WorkPaint`, `PaintLayers`, `Skins`), the assembly (`WorkAssembly` and its model, bake, world, meshes and heap), the pours (`WorkPours`), the sheets' writing (`WorkWriting`, `SheetWriting` with the hands words are written in, `WorkInk`), the air (`WorkAir`) and the work heard (`WorkSounds`); what only the card table knows its member answers through the work (`Work.ink`, `air_stage`, `wind`, `ground_box`, as `tuned` and `painting`) |
| The table's set | ✅ | in `world/`: the furniture and its prop (`Tables`, `TableProp`); its things placed by the one layout engine (`LayoutPlacer`, Layout's primitives that remember what stands: `drape`, `written`, `zones`, `rest`) by the recipe `data/layouts/table.json`, the card table handing its own inputs as the recipe's names (`TableThings`: where the cards go, each zone's aim, its top, its lens, the cloth's heat) and dressing each as it stood; its light a rig any set uses (`SetLight`: the flames, their glow and heat, the key, the room's lamp and glows, the contact shadows, the light on a face held up), handed what it reads (`TablePart._hand_light`), its candle light `Flame.light` as the desk's is |
| A game at the table | ✅ | in `world/`, naming no game: the member `WorkGame`, made and joined by the table's as the assembly is, reading only the work (its root, eye, things, `on_stage`, `breathe`; which event an action names, `Work.event_of`, and the `intro` beat that opens the show, both the table's member's answers) and its format (the feed's cameras, the `aspect` question); the board, dice and their bake, diorama, ledger and the sticker book with its poses, library, shelf and thumbs (`GameBoard`, `Dice`, `DiceBake`, `DiceNotation`, `GameDiorama`, `GameLedger`, `StickerBook`, `Sticker*`) |
| The notebook | ⬜ | handwriting in a ruled book on the desk family's pen and page (`PenWay`, `PagePart`, the hand); `NotebookPart`, `NotebookLayout` dissolve |
| The tablet | ⬜ | a device prop showing pages: its page laid out by the shared typesetting, its script read by `ScriptGrammar`, its screen furniture a prop's surface; `TabletReadingPart`, `TabletScript`, `TabletPage`, `TabletChrome`, `PageCapture` dissolve |
| The comic | ⬜ | panels a layout recipe on the book primitives, its camera rows on the one follow; `ComicPart`, `ComicSpread`, `ComicPage`, `PanelLayout`, `PanelCameraPart`, `FilmScene` dissolve |
| Generic parts out of `format/` | ⬜ | the book parts, the picture and film libraries (`Illustrations`, `Films`), the sketches to `world/`; `format/` keeps the format's machinery (`Format`, `FormatPart`, `ScriptGrammar`, the follower) |
| What stays the card table's | - | the deck, the cards and their faces, the shuffle, the box, the card reading and the plan (`src/table/`, about 10,700 lines) |
| A show's pipeline | ✅ | the step graph is rows (`StepGraph.STEPS`, one walk for `TableEpisode.steps`/`needs`): each kind of step its shapes (a game, a format's own work or set, beats, cards), its conditions, what its `K` takes, what it is made from as `K` templates and named lists, the `TableProducer._make_*` that makes it, who that is (`by`), whether it is made here with no agent (`local`), the tools a draft of it resumes with (`resumes`) and the `rules/` file its maker is told by (`rules`, `rules_when`); what is real logic small episode methods the rows name, all checked by `StepGraph.problems`. One loop makes any episode kept a step at a time (`ShowProducer`, `notes/`, over `KeptSteps`): it starts each step whose needs exist within the queue's limits, lands what ended, stops, resumes a draft and keeps the busy and running state, calling a step's maker by name; `TableProducer` is the table's makers handed to it - its `_make_*`, prompts and tools, and how a job's output is checked (`_land`, a match on the step's kind) |
| The agents' tools | 🟡 | every toolset an `AgentToolset` (`src/agent/agent_toolset.gd`): its tools `TOOLS` rows - label, blurb, args, required, what it `writes` (an `AgentToolset.WRITES` key), the method that answers it, and `when` it is offered - and one list and one dispatch for all eighteen (`docs.py`'s `check_tools`, docs/tools.md). Next: the card's binding, read from `writes` (next/framework.md's tool-and-card parity) |
| An episode | ⬜ | `TableEpisode` a generic episode: one file per step, kept, a hand's edit a version - any show made in steps |
| Sound round a scene | ✅ | its kinds recipes (`data/sounds/environment.json`), each choosing a named primitive (`Synth.PLAYS` `place` rows) played on `BlockVoices` |
| One sound recipe | ✅ | a sound is a recipe `{play, ...}`, its play a `Synth.PLAYS` row; made ahead on the music host is `when` `made`: a designer's patch (`patch`, the `effects` set - sources, filters, fields, bounds - read by `SoundEffects` and `sound.py`) and an act of the hands (`contact`, the `hands` set - materials, bodies, kinds - read by `ContactSounds`, `contact.py` and the studio's checks), both hosts through `sound_sets.py`; kept patches migrated once to name their play; the offline and real-time moving source, scrape and hit stay different methods, each its own play |
| Music | ✅ | instruments, parts, patterns, progressions and sections rows (`Instruments.ROWS`, `SongParts`), the music host's synthesis named primitives they choose |
| How words are said | ✅ | the acts `data/delivery/acts.json`, read by the app and the voice host; inflection's rules rows naming their function and setting its fields (tuned by ear) |
| A table's waits and sounds | ✅ | the `work` part's (`WorkPart.waits`, `heard`): members say they are behind (`work_behind`), how far they are ready (`work_ready_to`) and bake on while paused (`work_reach`) - the physics, the bricks' record, the game; `WorkSounds` what the table's member brings (`work_heard`); the transport's key the part's `waits_as` |
| Writing at the table | 🟡 | the table's pen walks `PenWay` through each sheet's writes a hand keeps holding (`WorkWriting`'s `SheetWay`; the work's `work_between` and `work_held_on`, the physics holding it by them), its writes placed by `beats` with their acts, never by `PenPart`; next the pad a prop |
| Dispatch's devices | ✅ | each a make in a role, placed by its layout recipe (`data/layouts/dispatch.json`); a builder's few lines of its own (faces handed to its part, its tint) stay code - data earns its keep; printed faces become agents' ornaments once an ornament prints words |
| Motion laws | ✅ | named primitives the data chooses and sets (`Motions.LAWS`), formula rows where an agent writes a new one (`VerbLaws`) |
| The air | ✅ | one `Effects`, two specs: the set dresser's effects and the Environment's light in the air |

## The pop-up book (for the video)

| What | Status |
|---|---|
| Its definition, renders and tests | ✅ |
| The paper engineer run on a real note; a whole reading played and exported | ⬜ (next/reading_formats.md) |
| A piece off the gutter through a turn; pull tabs; pieces that turn with the page | ⬜ |
| The lamp's shadows on the scenery; a candle blooming near a piece | ⬜ to look at |
| What else it lacks | ? the author's list |
