# A small core

**Status.** Formats are data, and the frame's string reads are down to 33 functions (`HOT_PATH`). What remains is the layer
above the formats: the cards, the settings and the things they set. That layer is where most bespoke code still grows. One
object is set from two cards and stored in two places. Every kind of thing has its own library, shelf, versions and refine.
A slider's range, step and default are written by hand in fourteen dialects. This note is the audit of that layer, with
numbers, and a plan to collapse it into a small core: **things**, the **facets** they carry, the **types** their properties
inherit from, and **cards that are views** of them. The aim is efficient code, typed, fast, and a core small enough for a person
to read without an agent.

## Checklist

What is done and what is left, step by step ([The order](#the-order) has the why of each). Ticked as each lands.

**1. Types and one form**
- [x] `data/types.json` and its resolver (`Types`); `Roll`, `Registry.field` and docs.py read through it
- [x] The Environment's, the desk's, the roots' and Dispatch's rows name a type and write only their own values
- [x] One form: every slider, number box, toggle and seed on 18 cards drawn by `SchemaForm`; `Card.slider_row` gone
- [x] The Masking editor's 51 hand-built sliders on the form: one row per marker field (`MaskSession.KNOBS`, relabeled per
  effect by `knobs_for`), written live as a hand drags (`SchemaForm`'s `live`)
- [x] The cameras', layers', forces', storyboard's and legacy scenes' rows name their types (`degrees`, `fraction`, `whole`,
  ...; the storyboard's ranges `sampled`), each keeping only what differs from its type
- [x] Every other dialect on types: 167 rows of the radar, book framing, table props, the desk's look, the pop-up, the
  parts and the Actor name their types, each keeping only bounds of its own (a default is always its own: unset reads null)
- [x] Every numeric row of the layers and forces has bounds, its type's or its own, holding what the code takes; docs.py
  fails one with none (`check_layer_bounds`)
- [x] docs.py fails an `HSlider.new()`, `VSlider.new()` or `SpinBox.new()` outside the form (`check_one_form`)
- [x] docs.py fails a row repeating its type's bounds (`check_row_repeats`)
- [x] No type aliases: every name in `data/types.json` is one type's own. A `choice` lists its `options` (an owner fills in
  another's table as it shows the rows: `Surroundings.fields_of`, `TableRows.part_fields`), `SchemaForm.normalize` types an
  untyped row onto real types, and docs.py reads a type's control, never its name; JSON Schema's `string`, `integer` and
  `boolean` in tool arguments are another vocabulary and stay
- [x] Every row names a type there is: a place in a part is `vec3`, and `rect`, `points` and `weights` are types; docs.py
  (`_unknown_types` in check_row_repeats) fails a row naming none

**2. The store and the first facets**
- [x] `Things`: one store, a note's block `things:`, `set_value` checked against the facet (`Facets`, `data/facets/`) and
  announced; a value the thing is made with is no value
- [x] Undo and redo over everything a note keeps: Ctrl+Z, and Ctrl+Y or Ctrl+Shift+Z, walk its saves (the store's blocks
  among them), its storyboard's states, its episode's own things (`EpisodeOwn`'s history) and step versions a change at a time
  (`NoteKept`, `UndoCursor`; the keys the `Shell`'s, taken after a box being typed in and a workspace's own undo)
- [x] `ghost.cfg`'s settings among the steps: `Settings` announces each change (`changed`) and what is bound follows it, a
  control and its effect (`Settings.bind`'s `then`, `Settings.watch`); a person's change is marked by who writes it (a bound
  control, `write_by_hand`), the app's bookkeeping never; one timeline with the note's, by time, kept by the `Shell`
- [x] The store's own history: a step for each `set_value` or by-hand `take_facet`, undone in the store with no file written
  and read back, said by its place ("Undid: bookends.outro 4.0 → 7.0"); an autosave that changed only what the store holds is
  `quiet`, skipped by Ctrl+Z and listed by Restore
- [x] `light` and `heard` on Props and Environment as one value; the share rows and the environment block's `lights`,
  `flicker` and `heard` maps gone (handed to each thing as a note opens)
- [x] `picture` on Pictures, Pipeline and the pop-up's Props entries (`data/facets/picture.json`: words, style, painter,
  file; written through `Illustrations.set_value`, which refuses a style or painter there is not; the version shown the note's
  choice by file, a newly landed one clearing it)
- [x] `placed` (`data/facets/placed.json`): a desk's turns, places and sizes are one entry per thing in the store, laid
  into the show's document by name (`Things.MAPS`, one table for every block a facet maps onto); an old note's maps
  handed over once as it opens, things off the desk dropped; an episode keeps its own entries (`episode_own` naming
  `things.placed`, `PartRows.things_for`, carried with its locks by `EpisodeOwn`)
- [x] `moved` (`data/facets/moved.json`): the studio's places (`{role: {x, y, z, turn, tilt, roll, scale}}`, centimeters)
  are one entry per thing, laid as the set's `places` by a map of whole blocks (`Things.MAPS` `[facet]`); the fields a hand
  and a refine place by are the facet's (`SetPlaces.fields`); an old note's map handed over once as it opens, an old
  episode's `set.places` taken into its entries; each episode keeps its own (`episode_own` naming `things.moved`)
- [x] Each note rewritten once to one entry per thing, stamped with the first defaults snapshot (`data/defaults/`): a note
  names its snapshot (`defaults: <hash>`, `Defaults`); `FrontMatter` lays it under each block as the note is read and drops
  each value it holds as the note is written, a block written where there was none taking the current one, a snapshot this
  build lacks an error, never read with today's. A snapshot holds what each card always writes and falls back on (each card's
  `note_defaults`, gathered by `NoteDefaults`, written by `--defaults-snapshot`) and each facet's properties as made;
  `--rewrite-notes` moved every note's maps onto its things, cleaned its own facets and stamped it (`NoteRewrite`, what it was
  kept in its history). Left: the store reading a facet's as-made values from the note's snapshot, and "update to current
  defaults" on a note, both wanted once a pinned default first changes (`note_defaults_check` fails until it is snapshotted)

**3. Cards as views**
- [x] Copy code and Paste code on every component card (`NoteCards`: the card's block as a `BlockCode` keyed by the card,
  pasted back on any note and saved as any change on the card is)
- [x] A typed `Entry` and one builder for every card's list (`EntryCard.of`); the Props card's rows `Entry`s too once a
  section answers with them
- [ ] `data/cards/` and the one `Card`: declared so far are Intro & outro, Look and Camera (`FacetCard`); each other card
  follows as its things become entries (step 2), the lists first (Environment, Props, Pictures)
- [x] A card as a view of the note's own facet: declared in `data/cards/` (`FacetCard`), its values the store's (`Things.NOTE`),
  written in its own block, only what differs, and played by the Director as they change (`Director.take_facet`); Intro &
  outro the first
- [x] Look the same way (`data/facets/look.json`): a filter off is as made (`unset`), a tonemapper's adjustments shown while
  it is chosen (a `when` naming a sibling's value), an old block spread once as it is read (`spread`), and a block a card
  reshapes on open written as the panel's, never taken for an outside edit (`DocSource`)
- [x] Camera the same way: its follow rows the format's own until set (`Director.made_of`), its cameras a panel the view
  holds (`CameraList`), the card standing away while nothing is to steer
- [ ] Environment, Props and Pictures as views of things (waits on one entry per thing, step 2)
- [x] The look facet takes its filters and each tonemapper's adjustments from the rows `Filters` and `Tonemaps` read
  (`data/filters.json`, `data/tonemaps.json`), named in its `properties_of` (`Facets.laid`), never copies held equal by a test
- [x] Pipeline as the `made` view, on `StepRows` (`MadeSteps`: a card's steps as rows, answering `step_row`, `step_redo`
  and where it needs them `step_make`, `step_edit`, `made_*`; the Pictures, pop-up, sketch, desk, Studio, Sound, episode,
  actor and voice-training sections on it). The cartoon and animation rows keep `PipelineSection` until their session is done
- [x] The Format card's own rows as parts' facets: every setting is its part's row on `PartRows` (`DeskLookPart`,
  `DispatchPart`, `SetPart`, `HandsPart`), set by `put` and taken back on `value_changed`; own rows keep no store (built alone,
  their own `PartRows`, `PartRows.or_own`); the desk family's wiring is one helper (`FormatDesk`); the Dispatch desk reads its
  script as the reading hands its words (`set_script_text`), the studio watches an episode's files as `episode_taken` says
  another is up. Left: `TableRows` (not the Format card's)
- [ ] Change signals in place of the cards' polling (`ghost.cfg`'s settings are announced and followed, `Settings.watch`; work
  begun or ended is told by `WorkWatch`: a child started or found ended, a `Workers.away` task, an agent's job asked for or
  cancelled, an upload's or an export's phase). Following a signal now: the chips (`CardRow`, a card's `visibility_changed`), a
  component's × (`SidePanel.follow_detach`, Masking's as its export starts and ends), the Pictures card
  (`Director.resolved_format_changed`, `ReadingPanel.episode_changed`) and its list (`Illustrations.follow`, told from its pump
  as a picture's state or the look moves), the Reference card (the same), the Pipeline card (at rest: `WorkWatch`, the pictures
  and films, the note's file and things, a setting, the episode; four times a second only while something is made), the
  Episode card (the same, its producer ticked while it makes), the Upload card (`WorkWatch`, its accounts' folders watched, a
  title screen caught, the card used; twice a second only while it uploads, signs in, loads playlists or paints), the made
  sounds (`ShowSounds.changed`, `WorkWatch`), the Environment card's Level, the Episode card's frame and Pacing rows (each
  step's file watched), the upload's tags (the note's file and words), the Format card's rows (an episode moved,
  `episode_changed`; a dragged setting handed on by a timer once it rests) and its films line (`Films.follow`), the timeline
  lists (`TimelineList.tell`), the storyboard strip (its size), the save mark (`DocSource.save_changed`), the Voice lab's Play
  (`ReadingPanel.testing_changed`), the Body card's handed fields (`hand_field`'s `told`), the notes grid (`FileWatch`, which
  watches folders too). Per frame by nature: a playhead (`FlagStrip`, `TrackLane`, `VoiceShape`), a meter, the fishing game,
  the deck's piling, a key held or a touch, a knob's ambient light, the graphics cost line, a live agent's line (the Direction
  card, the Body card's chat, Refine, the prop viewer, a picture being painted), a recording's clock, an install's clock, a
  worker's box (the Dispatch, world and animation rows' reads, the actor's builders, the Dex window's shelves and pictures
  while it is open). Left: `DocSource`'s autosave and the Props card's sections, which follow `Things.changed` once each
  control's value is an entry in the store (step 2's rewrite)

**4. One library**
- [x] One version keeper (`KeptVersions`) for a delivery's tunings and an environment's elements
- [x] A sound effect's versions on the same keeper (`SoundEffects.KEPT`; a sound kept in `sound.json` read once and kept
  again)
- [x] One Library over every kind: props, ornaments, voices, deliveries, environment and sounds each a `Library` kind (list,
  find by name or a former one, write, rename, remove); stickers stay the sticker book's
- [ ] One Shelf and one designer over every kind: `KeptShelf` serves the Sounds, Deliveries, Voices, Singers, Ornaments and
  Environment shelves (the Environment card's kept elements, `EnvironmentSection.Kept`), and `DesignChat` the delivery,
  environment sound, sound effect, ornament and prop designers (`PropDesign`, its tools `PropTools`). The Dex lists every prop
  on one shelf, kept, seen or a scene's own (`PropSection.SHELF`; the app's Dex joins the library's, a desk's and Dispatch's
  with a `ShelfUnion`). A prop is a folder of its versions as every kind keeps them (`KeptVersions`; `--rewrite-props` moved
  the old prop files). Left: the props' section served by `KeptShelf` (`LibraryProps` is a `PropSection` of its own)
- [x] An upload profile and a picture style kept once and named by version in a note (`profile: {kept, v}`,
  `style: {kept, v}`, in `user://library/uploads/` and `styles/pictures/`, `Library.refer`): kept once a value holds still a
  second; a version this library lacks still named until the person changes it

**5. One toolset**
- [ ] One toolset over the store (`kinds`, `things`, `describe`, `set`, `add`, `remove`, `keep`, `version`); the role
  toolsets keep only their algorithms. Built: `ThingsTools` (`things`, `describe`, `set` through the card's own
  `Things.set_field`, so Ctrl+Z takes it back), served on the Body card's Refine; what every role repeated (release, looks,
  instructions, refuse, no tool) once in `AgentToolset`. Left: `kinds`, `add`, `remove`, `keep` and `version` wait on kinds
  and the one library (step 4); the drafting tools (the set dresser's `put`, the modeler's `shape`) wait on each thing being
  one entry (step 2)

**6. Sound and voice on `heard` and `voice`**
- [x] One mixer under the Voice, Sound and Environment cards (`Mixer`: one bus graph built once - `master` with the
  analyzer and the limiter, `show`, `made`, `alone` with one shared muffle, `input` - and every player, generator, follow and
  meter reading made there; docs.py "one mixer" fails one made anywhere else, Masking's editor keeping its own)
- [x] The Sound card a list of songs with "+ Add", never a source picker (`sound: {songs: [{kind, path | note, start,
  loop, level}]}`, `SoundCard.listed`; an old block read into the list and written so at the next save): a note nothing else
  times plays its first; beside a reading each file or note song is laid under it (`SongUnder`)

**7. Typed questions and warnings**
- [x] Godot's typing warnings as errors (`untyped_declaration`, `unsafe_property_access`, `unsafe_method_access`) on
  every folder, held by `compile_check` with a control in each folder: the words heard read through
  `FormatPart.heard_now`, `heard_words` and `heard_phones`, an answerer or a stand-in through `call`
- [x] What parts share as typed state under both (a part never names another's class, and a frame reads no field by name):
  the book's `TypesetPages`, `BookPictures`, `OpenBook` and `PageDrawing`, the desk's `PageState`, `PenState`, `SpineState`
  and `DeskState`
- [x] One way for a reader to take a state once: `FormatPart.took_parts`, told once every part is made and again when one is
  swapped, in place of a getter in each reader
- [x] The owners' forwarding properties gone (`_now`, `_seed`, `_book`, `_layout`, ...): tests, probes and the pop-up studio
  read the state; what stays answers a question or adds an argument
- [x] `stage` held: the actions and the cast reach the stage through a typed `StageActs` under both
- [x] `tests/` held to the same rules as `src/`: a test reading a field that moved fails as it compiles, never as it runs. One
  rule holds every folder (`directory_rules`: `res://` at 1); a `--script` test types what reaches the autoloads by its engine
  class, since it compiles before they exist. Left: `tests/cartoon`, `tests/stage` and `tests/world`, rows at 0 while they hold
  the animation session's tests
- [x] `HOT_PATH` follows a call through a state's Callable to every method or lambda set on it, by the holder's type (control:
  a read behind one caught, its typed twin passed); what it found typed: the reading a `TypesetPages.Reading` and a page's
  printed words a span (`page_span`), the clipped photos' stacks and covers, the bound book's `opens` taken once, the pen's
  gestures a `Pose`, the letter's framing on `PageState`'s action columns and a `Caught`
- [x] `PenWay.at` typed: a `PenWay.Nib` (`p`, `lift`, `still`, `sheet`) read by the page, the pen, the gestures and the writing at
  the table (`SheetWay`, `_pen_nib`, `_point_nib`, `_held_by_tip`); `page_part._held_xf` gone from `HOT_PATH`
- [x] The heard words typed: `FormatPart.Heard` (`t0`, `t1`, read on as they grow) held by `TypesetPages.heard()`, read by the
  book's framing and turn, the clipped photos and the pop-up's close
- [x] `HOT_FIRST` tells a memo's fill from a fallback (`_hot_fallback`: a local its block gives another value and never stores is
  followed); what it found typed (the gestures' taps and points at the lens as packed arrays)
- [ ] `unsafe_call_argument` and `unsafe_cast` (26,000 and 9,000 sites, values read out of untyped dictionaries): once
  data is typed (steps 2 and 3)
- [x] The spine's and the page's 27 questions as typed calls on `SpineState` and `PageState` (`QUESTIONS` 119 rows to 89,
  three no format answered gone)
- [x] The desk's, the writing's, the hand's, the clipped photos' and the pop-up book's 32 hooks as typed overrides on their
  state (`DeskState`, `PageState`, `PageDrawing`, `OpenBook`, `TypesetPages`: the answerer setting its Callable in
  `took_parts`, the owner's own the default; `QUESTIONS` 89 rows to 57)
- [x] The tablet's (`sent_at`, `arrival_at`, `minutes_at`, `live_texture`), the camera's (`camera_aim`), the ride's
  (`ride_give`) and the opening's (`opening_title`) stay format questions, each with one asker and one answerer held by
  `Format.QUESTIONS`: a small state for each would cost more lines than the question it replaces. `camera_lead` stays the
  desk's alone, so the notebook's pen leads by 0

**8. `legacy/` and `world/`**
- [x] The table and its cards apart: `TablePart` (`table`: the plan, the table built from `table.json`, its things, the eye,
  the air, when each act falls) and `CardsPart` (`cards`: the deck, its shuffle, the faces, the box, the spread, the page), the
  cards reading the table through `TableState`; a show at a table that draws no cards deals none
- [x] Group A: all 14 scenes are declarations in `data/scenes/` played by `ScenePlay`, their scripts gone; vapors's `live`
  members set on its layer each frame from a `ShowValue`, the music's key a signal eased as a vector, byte-identical to its code
- [ ] Group E on keys, with the cartoon
- [x] Group B on an elements layer: orbits and voxel_blocks declared (`Layer.Elements`), proven byte-identical; the other
  seven stay code, since they need what a mapping cannot say (a 3D eye, a terrain, a beat-kicked swirl) and the two ported
  cost more lines than they removed
- [x] Groups C, D, F and G stay code: a port of each adds 12 to 42 lines, since it drops only a scene's 6 to 11 lines of glue
  (next/legacy_as_data.md, "Why C, D, F and G stay code"); one is ported once a primitive two of them would play appears
- [x] The 3D scenes surveyed (next/legacy_as_data.md, "The 3D scenes"): the-point bodies go with Group E onto the cartoon's
  keys, planes and wire_solid wait on Group B's elements under a lens, the rest stay code
- [ ] `world/`'s subject code as kinds (a device a prop with a face program, never a part script)

**Motion**
- [x] `Ease`, one library of curves; `Channel`, one property's keys
- [ ] A cartoon as channels; one character system for stickers and puppets; the timeline shows the keys

**Throughout**
- [x] Deleting goes through `Files` as writing does (`remove`, `remove_tree`, `trash`; `Files.unremovable` refuses a root, a
  folder in `user://` and, in a test, all but the test's own), the toolsets' run scratch cleared by one helper
  (`AgentToolset.clear_run`); docs.py `check_removals` fails a deletion anywhere else
- [x] The voice, delivery and sound libraries list their folders by `Files.entries` (the deliveries held), as the props library does
- [x] One kit for the controls the cards, windows and bars build (`Controls`: a button that never takes the keyboard's focus, a
  label, wrapping words, a row, a column, a box) and one walk from a control up to its card (`Card.holding`)
- [x] One way to await a worker (`Workers.away`: its answer handed back, waited for by `Workers.settle` should the app quit
  first, the rendering server's queue flushed while the app's thread waits)
- [x] No function body in two scripts: a frame's cost by section is one (`Work.spent`), a site's sign-in stopped one
  (`OAuth.Waiting.stopped`)
- [x] Every word an agent reads (prompts, each tool's blurb, argument words and replies) and every description of an agent's
  job (a Pipeline row's `again`) in its role's file in `rules/`, so one generic engine serves several features by its rules
  alone; docs.py fails a sentence of them written in code (`check_words`) and a toolset naming no rules file (`check_tools`)
- [x] The words a designer's tool replies carry from validation (`assembly.gd`, `assembly_model.gd`, `skins.gd`, `work.gd`) in
  `rules/table/assembly.yaml`, `skins.yaml` and `work.yaml`
- [x] The words the other `Work` members reply with (`work_writing`, `work_paint`, `work_assembly`, `work_physics`) and the
  table seen (`table_preview`) in `rules/table/`, a file each
- [x] The person-facing Generate tooltips as one class: each ▶ one sentence from the step rows (who makes them, "spending
  their quota" where an agent works, how long the long ones take, a row's `lasts`), each ✎ its row's `edit` words
- [x] `docs/core.md`, the core's one-page map from its headers (`core_source`: each script's header, what it offers, its lines
  against the 5,000 aim)

## The aim

- **Efficient code.** Every step deletes the code it replaces. A line added is fine where it earns its place: no folder
  holds a cap on its lines.
- **One implementation per behavior.** A fix lands in one place and reaches every card, format and agent that uses it.
  When the same thing is built twice, a fix reaches one copy and misses the other. That is why many problems take more
  than one attempt today.
- **Typed.** A misspelled property is a compile error or a load error that names it. It is never a silent default.
- **Fast.** Values are resolved once into typed fields. A frame reads fields and never keys. A card hears a change instead
  of polling for one.
- **Readable.** The core is under 5,000 lines with a one-page map (`docs/core.md`, generated from its headers). Everything
  else is data, a facet's one implementation, or a named primitive (physics, paint, DSP, mesh building).
- **Made by agents.** Anything a person can set on a card, an agent can set through the same operation. Anything kept in the
  Dex is data an agent can write.

## What the audit found

Measured across `src/`: 321,353 lines of GDScript in 698 files (233k code, 53k comments, 35k blank), plus 134,559 lines of tests.

### 1. One object, several stores

- **A prop's light.** A candle's light is written in its prop description (`light.strength`). The Environment card lists the
  candle again as a "share" row. `EnvironmentSection.rows` builds that row from each section's `lit()`, with an inline
  `float 0..1 step 0.05` field, and stores the value in the environment block's `lights` map by the prop's name, with flicker
  in `flicker`. The show multiplies the two. That is two editors and two stores for one light, joined by a name string.
- **A pop-up layer.** One layer of the pop-up design has three row builders and three keys. The Props card builds it as
  `PopupRows.Pieces` (key `scene:layer`). The Pictures card builds it as an illustration (its picture key). The Pipeline card
  builds it as a step of the paper engineer. Each list keeps its own thumbnails and its own idea of when the layer changed.
- **Every picture** is a row on the Pictures card (`IllustrationPanel`) and again on the Pipeline card, each built by
  different code (14 cards answer `pipeline()`, through 9 `PipelineSection` subclasses).
- **A voice.** A reading's speakers are picked and shaped on the Voice card (`ReadingCast`, 1,866 lines). A song's singers are
  picked and shaped on the Sound card's voice entries (`SoundCard`, 1,736 lines). Each has its own level dial, so a feature
  added to one (more tracks, a room, an effect) does not reach the other.

### 2. Fourteen ways to declare a setting

| Where | How a number is declared | What draws it |
|---|---|---|
| A part's `FIELDS` | `type: num`, `range`, `step` optional | `PartRows` (step defaults to a hundredth of the range) |
| A layer's and a scene's `FIELDS` | `type: num`, `range` | the storyboard |
| `Surroundings.KINDS` | `type: float`, `min`, `max`, `step`, `roll` | `SchemaForm` through `EnvironmentSection` |
| `Cameras` | `type: float`, `min`, `max`, `step` | `FacetCard` (the `camera` facet) and `CameraList` |
| `Tonemaps.ADJUSTMENTS` | `min`, `max`, `step` in `data/tonemaps.json`, taken by the `look` facet | `FacetCard` through `SchemaForm` |
| `Director` constants | `PACING_MIN`, `INTRO_MAX`, ... | `Card.slider_row`, step a literal at the call |
| `Storyboard.ENTRY`, `Actions.ARGS`, `Cast.PARAMS` | `float`/`int`, `min`, `max` | `SchemaForm` |
| `DeskMake.FIELDS`, `PopupDesign.hand_fields` | `float`, `min`/`max` set in code | `SchemaForm` through a Props entry |
| `DeliveryBank` | `lo`, `hi` | `DeliveryLab`'s own `HSlider` |
| `SongParts`, `Instruments`, `Composer` | per row | `SoundCard`'s own rows |
| `ReadingCast` | literals in code | six hand-built `HSlider`s |
| `ActorSteps`, voice training | `step` | a `SpinBox` built in the card |
| `MaskSession.EFFECT_CONTROLS` | lists by index | `MaskEditor`'s own sliders |
| Environment share rows | inline `float 0..1 step 0.05` | `SchemaForm` |

- About 780 numeric setting rows. 287 write their own `step`, and 118 of those write `0.05`. 85 restate `0..1`. 86 are in
  degrees and 81 in seconds, each with its own bounds.
- 291 `num` rows have no range at all, so they cannot be drawn as a slider. That is one reason some cards build their own.
- Nothing inherits. Changing "every fraction steps by 0.01" means editing about a hundred rows in about thirty files.
- The type names drift: `num` and `float`, `choice` and `enum`, `text` and `string`, `bool` and `boolean`.
- 25 sliders and number boxes are built by hand in 13 files. There are three shared builders, and each one behaves
  differently. `SchemaForm` shows an unset value at its default, a set one with its ↺, and writes once a drag ends.
  `Card.slider_row` does neither. `PartRows` guesses a step.

### 3. Every kind of thing has its own stack

| Kind | Library | Shelf | Versions | Refine | Card section |
|---|---|---|---|---|---|
| Props | `ThingLibrary`, `LibraryProps` | `MakeShelf` | `LibraryVersions`, `PropVersions` | `PropRefine`, `RoleDesign` | 8 `PropSection`s |
| Ornaments, textures | `OrnamentLibrary` | `OrnamentShelf` | - | `OrnamentDesign` | - |
| Stickers | `StickerLibrary` | `StickerShelf` | - | - | - |
| Voices | `VoiceLibrary`, `LibraryVoices` | - | `VoiceKeep` | - | `ReadingCast` |
| Deliveries | `DeliveryLibrary` | `DeliveryShelf` | `DeliveryVersions` | `DeliveryDesign` | `DeliverySection` |
| Environment | `EnvironmentLibrary` | - | `ElementVersions` | `EnvironmentSoundDesign` | `EnvironmentSection` |
| Sounds | `SoundLibrary` | `SoundShelf`, `SingerShelf` | - | `SoundDesign` | `SoundCard` |

These are 5,800 lines of libraries, shelves, versions and designers, plus 3,600 lines of card sections. All of them do the
same five things for a different kind: list, keep, version, refine, show. A feature built in one (Roll, a Test toggle, Keep, a
version picker, "seen as built before it is kept") has to be built again in each of the others.

### 4. Cards are code, not views

- About 16k lines of card, section and row scripts. The largest cards each hold a whole subsystem: `EpisodeCard` (2,715
  lines: the episode's document, its pipeline steps, an inspector, the upload fields), `SoundCard` (1,736) and `YoutubeCard`
  (1,555).
- The Format card's own rows keep no store of their own: each setting is a row on its part, drawn and stored by `PartRows`
  (`WorldRows` 855 lines, `DeskRows` 549, `DispatchRows` 350, `PopupRows` 292, `LetterRows` 179, `EpisodeDeskRows` 146,
  `BookHandRows` 30, `FormatDesk` 24; `TableRows`, 124, is the timeline inspector's).
- Each card writes its own `capture` and `apply` (26 and 33 of them). Each has its own way of telling the show: 13 callers of
  `publish_live`, 28 of `touch()`. It reaches its panel through an untyped context bag of 37 keys, its `workspace` called by
  duck typing.
- Cards may not name each other, and there is no shared store that announces a change, so cards poll. 33 Control scripts
  define `_process`. The Pipeline card asks every section for its rows four times a second while something is
  being made.

### 5. Strings where types belong

- 24,000 reads of `d["key"]`, 12,000 of `d.get("key")`, 5,300 `as Dictionary` casts.
- 1,970 functions return a `Dictionary`, 1,110 return an untyped `Array`, 4 return a typed array. 1,935 parameters and
  returns are `Variant`. There are 1,700 dynamic calls (`has_method`, `call("...")`).
- GDScript's own checks are off. `project.godot` sets none of `untyped_declaration`, `unsafe_property_access`,
  `unsafe_method_access`, `unsafe_call_argument` or `unsafe_cast`.
- The format question bus has 117 questions. 80 of them are asked from one place and answered by one script, so each is a
  typed method call routed through a string.
- A card entry is a dictionary of about fifteen optional keys (`key`, `name`, `line`, `group`, `picture`, `on`, `on_tip`,
  `remove_tip`, `remove_off`, `verbs`, `fields`, `values`, `open`, `tip`, ...).
- In each of these, a misspelled name compiles. Most of `docs.py`'s 4,459 lines of checks exist to win back what typed data
  would give for free.

### 6. Generic by folder, specific by content

`world/` holds 137k lines in 221 files. By subject: the act engine and its members about 27k, light, air and the place's
sound about 18k, Dispatch's devices about 14k, cards about 13k, book, page and pop-up about 12k, desk, letter and pen about
11k, props and library about 11k, physics about 9k, paint about 8k. Formats as data moved the *composition* into data, but
each of the 57 parts is still a bespoke script (radar 1,187 lines, phones 1,343, browsing 1,240), and about 50 of them
declare their own `FIELDS`. A new format still needs new parts, and a new device needs a new script.

### 7. Sound is five systems

Voice takes (`ReadingStream`, `VoiceStream`), the song (`SongStream`, `Composer`), sound effects (`SoundEffects`), the place's
sound (`BlockVoices`, `Synth`, `SynthPlace`) and what a show makes (`MadeSounds`, `ContactSounds`, `WorkSounds`). 13 scripts
make their own `AudioStreamPlayer`, and 5 make their own generator. Each has its own level and its own entry, so there is no
one mixer where every heard thing is a track.

### 8. Rules standing in for structure

`CLAUDE.md` carries about forty rules by part, and `docs.py` runs fourteen checks. Many rules restate a structure that would
hold itself: one owner for each thing, cards never naming each other, "everything that throws light is on its list", "one
dial says how loud", "a sound's kind is `sort`, never `kind`", "every camera on the Camera card", "a report is a class, fixed
everywhere it shows". An agent reads all of them before every change. That is part of why gathering context costs so much.

### 9. Agents and people use different interfaces

20 toolsets, 6,952 lines, 86 tools, each written for one role (the set dresser's 10 tools take 1,906 lines). A card and a
tool reach the same data through different code. That is why `framework.md` still lists tool-and-card parity as a check to
write.

### 10. Performance

The frame is in good shape and improving: `HOT_PATH` lists 33 functions with 63 reads by name, most of them the physics
bake's records. What remains is mostly structural: the polling cards, five sound paths, values read by key, and how much code
a launch compiles (the notes list's budget is 65,000 lines).

### What is already right, and is built on

`Registry` rows (a `label` and a `blurb`). `SchemaForm`'s behavior (unset shown at its default with no ↺, one edit per drag, log scale).
`EntryCard` (one look for an entry). `ShelfSection`, `PropSection` and `EnvironmentSection` (already one list base, the
Environment card already a Props card). `Format.take_note` (a note stores only what differs from the definition). `KeptSteps`
(history). `StepRows` and `StepGraph` (steps as data). `AgentToolset` (tools as rows that say what they write). `docs.py`'s
gates. The plan below generalizes these. It does not start over.

## The model

Six words: **type**, **property**, **facet**, **kind**, **thing**, **view**. One store holds the values.

### Type: where defaults, ranges and steps live

`data/types.json` is a small tree (`Types`, `src/core/types.gd`; docs.py reads it the same way, `scripts/autodoc/types.py`).
Each type names its parent in `is` and writes only what differs: its `control`, `min`, `max`, `step`, `suffix`, `whole`, and
`between`, how a value goes from one key to the next (`smooth`, `arc` the short way round, `step`, `mix` for colors).

```json
"fraction": {"is": "number", "min": 0.0, "max": 1.0},
"angle":    {"is": "degrees", "min": -180.0, "max": 180.0},
"level":    {"is": "number", "min": -60.0, "max": 12.0, "step": 0.5, "suffix": " dB"}
```

A row names a type and writes only what is its own: `{"type": "fraction", "default": 0.5, "roll": [0.3, 0.7]}`. Change
`fraction`'s step once and every fraction slider in the app moves by it. Raise `seconds`' max once and every duration can
reach it. One property that needs more writes only its own `max`. The types are read once, and an unknown type is an error
that names it.

- **A row's default is its own.** Where a row writes none, the value is unset (drawn by its roll, or left alone), as it
  always was; a type's default is only where the form starts an unset slider. Types reach a note's values once defaults are
  pinned ("What a note stores", point 5); until then nothing a type says changes what a note plays.
- **A roll's grid is its own.** A rolled number snaps to `roll`'s third number, else the row's own `step`, never its type's:
  a step changed on a type moves how a slider steps and never what a seed draws. A row whose old step differed from its
  type's keeps it as that grid.
- **A sweep is proved by draws.** Moving a table onto types compares every seeded draw, clean and own value against a
  snapshot taken before (the Environment's 60 tables: none differ).

**Kept types.** An agent or a person can declare a type of their own, for a feature the app does not ship. It is kept in the
library (`user://library/types/`, a shelf on the Dex) and resolved in the same tree as the shipped ones:

- A kept type takes a new name. It may extend a shipped type (`"is": "fraction"`) but never redefine one, so a machine
  never quietly changes what a shipped type means to every note.
- It is versioned like any kept thing, so a note that uses it names the version it was made with.
- A kept thing, kind or facet that names a kept type carries that type with it when it is exported, so it resolves on
  another machine.

### Property and facet: the one implementation

A **facet** is a named bundle of properties with exactly one implementation in code. `data/facets/light.json`:

```json
{
  "label": "Light",
  "blurb": "Throws light into the scene.",
  "properties": {
    "color":    {"type": "color", "default": "#ffd9a8"},
    "strength": {"type": "share"},
    "flicker":  {"type": "fraction", "label": "Flicker"},
    "shadow":   {"type": "toggle", "default": true}
  }
}
```

`LightFacet` in code turns those values into a light, wherever the light is: a candle on a desk, a lamp at the table, a screen
in Dispatch, the Environment's daylight. Facets to start with: `placed` (role, where, turn, size), `make` (the prop's
description), `light`, `heard` (level, pan, mute, room, tracks), `air`, `picture` (words, style, painter, file), `voice`
(speaker, delivery, room), `made` (the steps that make it, on `StepRows`), and `kept` (its name and versions in the library).

### Kind and thing: what a note holds

A **kind** says which facets a kind of thing has, and its own defaults. `data/kinds/taper.json`:

```json
{"label": "Taper", "facets": {"placed": {}, "make": {"prop": "taper"}, "light": {"strength": 0.8}, "kept": {}}}
```

A **thing** is one of them in a note, storing only what differs from its kind:

```json
{"id": "taper_1", "kind": "taper", "set": {"light": {"strength": 0.6}}}
```

The note itself is a thing too. Its facets are its text, bookends, look, camera and upload. Agents write kinds, and the Dex
keeps them.

### View: every card

A **card** is a view, declared in `data/cards/`, drawn by the one `Card`:

```json
{"title": "Environment", "family": "environment",
 "shows": [{"facet": "light"}, {"facet": "air"}, {"facet": "heard", "only": ["level"]}],
 "adds": ["light", "air", "heard"], "verbs": ["roll", "keep", "refine", "test"]}
```

```json
{"title": "Props", "family": "format",
 "shows": [{"facet": "placed"}, {"facet": "make"}, {"facet": "light", "only": ["strength"]}],
 "verbs": ["choose", "refine", "keep"]}
```

`taper_1`'s strength shows on both cards. It is one value: a change on either card is seen on the other and in the show at
once. The overlaps from part 1 become intended:

- **Props**: things with `placed`.
- **Environment**: things with `light`, `air` or `heard`.
- **Pictures**: things with `picture`. A pop-up layer, a mark in the words, a made picture and a book's cover are all here.
- **Pipeline**: things with `made`. Their status and ⟳ come from the steps, and Generate walks them all.
- **Voice, Sound and Environment**: three views of the one `heard` facet, kept as separate cards for clarity. Voice shows
  the speakers, Sound the songs and sound effects, Environment the place's sounds (beside its light and air). All three are
  tracks on one mixer underneath, so more tracks, a room or an effect added to `heard` reaches every one of them, whichever
  card it is set on. A reading's speakers and a song's singers are the same kind of thing (`voice`).
- **The Sound card is a list, not a picker.** Each song is an entry of its own kind: a song from a file, a composed song,
  another note's song. "+ Add" offers those kinds, as the Environment's "+ Add" opens the Dex. "None" is an empty list. Which
  sound times the note is worked out from what is attached, as a component's clock is now, never chosen from a mode list.
- **Bookends, Look, Camera, Upload**: one facet each of the note.

What is not a list of things stays a named panel that a view may hold, and there are few of them: the Body's text editor,
the timeline and Masking's editor.

A verb belongs to a facet, not a card. Roll, Keep, Refine, Test and a version picker work on every thing that has the facet.
A facet can also be looked at on its own (Test for `heard`, the 3D view for `make`, a swatch for `picture`), so judging one
change does not need a whole show played or exported.

### The store: one owner, change by signal

```gdscript
class_name Things
signal changed(thing: Thing, facet: StringName, property: StringName)
func value(thing: Thing, facet: StringName, property: StringName) -> Variant
func set_value(thing: Thing, facet: StringName, property: StringName, value: Variant) -> String   # "" done, else why not
func of_view(view: View) -> Array[Thing]
```

`set_value` checks the value against its property, writes it and announces it. Cards and the playing show listen. This
replaces `publish_live`, `document_parts`, the shares maps, each card's `capture`/`apply` and the polling. History and undo are
the store's (as `KeptSteps` keeps steps). Agents call the same `set_value`.

### The library: one of each

A kept thing is a thing saved under `user://library/<kind>/`. Versions, refine, the shelf and Keep are each written once,
over any kind. A designer is shown the thing's resolved properties and values and answers with new values (or, for `make`,
a new description), and it sees the result before it is kept, as a prop's refine does now. This replaces the stacks in part 3.

### What a note stores: small, readable, exact

Across the author's notes, the `ghost:` blocks are 2,162 lines over 4,853 lines of words. Three things make them that big:

- **Defaults written out.** 16% of those lines hold a zero, an empty string, `false` or `{}`, and more hold a nonzero
  default.
- **One thing split across parallel maps.** A kept candle on a desk is written in six places, each keyed by its name:
  `things`, `turns`, `places`, `sizes`, `environment.lights`, `environment.flicker`. Props no longer in `things` still keep
  entries in the other five.
- **The same settings copied into every note.** 17 of the upload block's 27 fields hold one value in every note that has
  them (the channel, the playlist, TikTok's switches). The picture style and its long prompts are copied in the same way.

What a note keeps, so that it stays small, stays readable, and replays exactly:

1. **Only what differs, one entry per thing.** A thing writes only the values that differ from its kind and its types, as
   they stood in the defaults version the note names (point 5).
   The candle is one entry, `{kind, set: {placed: {...}, light: {...}}}`. Set aside, it is a flag on that entry, not
   values left in five maps.
2. **A reference by content hash for whatever is big or shared.** A kept voice, an upload profile, a picture style: the
   note writes the kept thing's name and the hash of its version (`kept: a mug, v: f661b9742965fc4c`, as kept makes are
   written now). The library holds the content, and a version never changes once kept, so the reference replays exactly
   and is one line long.
3. **A code for copying, never for storing.** Every card has Copy code and Paste code (`BlockCode`, as the song code and the
   desk code are now): its settings as one line, back to the same settings on any note. A code holds every value, so it is
   shorter in letters but not in what it holds, and nobody can read it, edit it by hand, diff it or merge it. The note stays
   readable, by people and by agents.
4. **A seed for what is drawn, plus what was set by hand.** Where a roll draws values, the thing writes its seed and only
   the values a person set (the Environment's elements and the desk do this now). The draw replays exactly because its
   bounds come from the note's defaults version (point 5).
5. **Defaults pinned by version.** A changed default never changes a note made before it. Every time the shipped types,
   facets or kinds change, `docs.py` writes the defaults they resolve to as a snapshot named by its hash
   (`data/defaults/<hash>.json`). Snapshots are only ever added, never edited or removed, as the song code's word list only
   grows. A note names the snapshot it was made with in one line (`defaults: <hash>`), and a new note takes the current one.
   A note opened later reads its own snapshot, so its values, and the bounds its seeds draw within, are exactly what they
   were. Update to current defaults is something a person asks for on the note: it lists every value that would change, and
   only then rewrites the note's line. A snapshot a build does not have is an error that names it, never a fallback to the
   current defaults.
   - **Pinned:** whatever changes the show - a default, a kind's own default, a roll's bounds.
   - **Not pinned:** whatever changes only the control - its step, label, suffix and blurb. These follow the current data,
     so a better step reaches every note at once. A value outside a later range is shown with the slider widened to reach
     it, and never clamped.
   - A kept type is pinned the same way, by the version the note names (point 2).
   - Pinning holds the data, not the code. A changed facet or roll algorithm is held as it is now: salts are never
     renamed, word lists only grow, and a scene's file is never renamed.

The note's things stay in its front matter, so a note is still one file a person can read.

### Agent tools: the card's operations

One toolset over the store: `kinds`, `things(view)`, `describe(thing)`, `set(thing, facet, property, value)`, `add(kind)`,
`remove`, `keep`, `version`. An agent and a person change things through the same code, so they cannot drift apart. A role's
own toolset keeps only true algorithms (a paint stroke, a physics solve, a look at the scene).

## Type safety

- Data is checked once, where it enters: at launch, an agent's write, a person's edit. An unknown property, a wrong type or a
  value out of range is an error that names it.
- A facet's code reads typed fields. `docs.py` generates one small class per facet from its JSON (`LightValues` with `var
  strength: float`, ...), filled once from the resolved values, and `--check` fails a stale one. A misspelled property is then
  a compile error, and the frame reads a field instead of a key.
- A typed `Entry` replaces the entry dictionary. A typed `CardContext` replaces the 37-key bag. Lists of things are
  `Array[Thing]`.
- Godot's type warnings are turned on as errors (`untyped_declaration`, `unsafe_property_access`, `unsafe_method_access`,
  `unsafe_call_argument`), for the core first and then for each folder as it moves onto the core.
- A format question with one asker and one answerer becomes a typed call on an interface the part implements. The bus keeps
  only the questions several parts answer (`framework.md`'s "data earns its keep").

## Performance

- Values are resolved into typed fields once, and a facet updates only the property that changed. That finishes `HOT_PATH`
  for everything on the core.
- Change signals replace the cards' polling.
- One mixer for every heard thing: fewer players, one bus graph, one place to measure.
- Fewer scripts, so less to compile at launch.
- A cost budget per facet on `tests/work_clock.gd` (`framework.md` already wants one per part).

## What stays code

Algorithms stay code: physics, paint, the mesh builder, voice synthesis and DSP, the act engine, the reading pipeline,
shaders. They are primitives that the data chooses and sets, never contains. A facet is the bridge: its properties are data,
and its behavior is one implementation. Data is never a programming language. A facet, kind or property earns its row when
more than one thing reads it or an agent writes it.

## The order

Each step leaves a working app, deletes what it replaces and records the lines gone. The line counts are estimates.

1. **Types and one form.** `data/types.json`, the resolver and one property form, `SchemaForm`'s behavior made the only one.
   Every dialect in part 2 says `type:` and keeps only its overrides. `Card.slider_row`, `PartRows`' controls and the 25
   hand-built sliders go. `docs.py` fails an `HSlider.new()` or `SpinBox.new()` outside the form, and a row repeating its
   type's value. A step, max or default is then changed in one file. This is the smallest step, and it pays off at once.
2. **The store and the first facets**, where things overlap today: `light` (Props and Environment), `picture` (Pictures,
   Pipeline and the pop-up's Props entries) and `placed`. A one-time rewrite of each note moves it to one entry per thing:
   the desk's `things`, `turns`, `places` and `sizes` and the environment block's `lights`, `heard` and `flicker` maps become
   values on each thing, and defaults written out are dropped. Each note is stamped with the first defaults snapshot,
   which matches what the code does today, so every note plays as it did before the rewrite. The share rows go.
3. **Cards as views.** `data/cards/`, the one `Card`, a typed `Entry`, Copy code and Paste code on every view. Environment,
   Props, Pictures, Camera and Look move first, since they are lists already. Then Pipeline as the `made` view (on
   `StepRows`). Then the Format card's own rows (2,491 lines) as parts' facets. Target: the 16k lines of cards, sections and
   rows down to about 5k.
4. **One library.** One Library, Versions, Refine and Shelf over every kind, kept types among them. An upload profile and a
   picture style become kept things that notes reference by version, instead of copies in every note. Target: 9,400 lines
   down to about 2k. The keepers of versions are one (`KeptVersions`: a kind says the key a version's value is stored under,
   what is kept of it and the words for one made by hand).
5. **One toolset** over the store. The role toolsets shrink to their algorithms. Target: 7k lines down to about 3k.
6. **Sound and voice on `heard` and `voice`.** One mixer under the Voice, Sound and Environment cards, which stay separate
   views. The Sound card's source picker becomes a list of songs. This is the biggest move of the layer, so it comes after
   the core has proved itself on lists.
7. **Typed questions and warnings.** The 80 single-asker questions become typed calls, and warnings go on folder by folder.
8. **`legacy/`** (22k lines) goes as its scenes become data. `world/`'s subject code (cards, desk, book, Dispatch's devices,
   about 50k) shrinks as their things become kinds: a device becomes a prop with a face program and facets, not a part script.

## Motion: values over time

A thing's motion is its properties' values over time, the same for a camera, a hand, a page and a cartoon's limb. `Ease`
(`src/motion/ease.gd`) is the one library of curves, named rows; `Channel` (`src/motion/channel.gd`) is one property's keys
`{t, v, ease}`, read at any time, moving between keys as the property's type says (`between`). An edit from the timeline
and an edit from an agent are the same edit: a key.

Next, on it:

- **A cartoon is channels.** A character is a set of drawings and a rig; a scene is keys on its parts (a pose a step
  channel that swaps drawings, a limb's turn an `arc` channel, a mouth a step channel from `Speech`). The 37 hand-written
  motion verbs become key generators that write keys, never motion code of their own.
- **One character system** for stickers and puppets: the sticker book's drawings per pose and the cartoon's skeleton rig are
  one character with drawings and bones.
- **The first test is small:** one rigged character in a twenty-second exchange, judged by eye before anything grows.
- **The timeline shows the keys** (`TimelineView`): a dope sheet over the channels, the same rows an agent writes.

## Measures

The numbers this work moves, as they are now. `docs.py` can report each one and hold it to only shrink.

| Measure | Now |
|---|---|
| GDScript in `src/` | 329,402 lines, 729 files |
| Card, section and row scripts | about 16,000 lines |
| Libraries, shelves, versions and designers, by kind | 5,800 lines, plus 3,600 in card sections |
| Ways to declare a setting | 14 |
| Numeric rows writing their own step | 287 (118 of them `0.05`) |
| `num` rows with no range | 291 |
| Sliders and number boxes built by hand | 25, in 13 files |
| Control scripts with `_process` | 33 |
| Reads by string key | about 36,000 |
| Functions returning `Dictionary` / untyped `Array` / typed `Array` | 1,970 / 1,110 / 4 |
| Format questions, and those with one asker and one answerer | 117, 80 |
| Agent toolsets | 20 files, 6,952 lines, 86 tools |
| Frame functions reading by name (`HOT_PATH`) | 33, 63 reads |
| `legacy/` | 22,333 lines |
| `ghost:` front matter across the author's notes | 2,162 lines, over 4,853 lines of words |

## Open

- Typed values by generated classes (compile-time checks) or by slot tables (no generated files).
- What a view shows at once and what waits behind its entry's opening, card by card.
- Which rules in `CLAUDE.md` go once the core holds them by structure.
