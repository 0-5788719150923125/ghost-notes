# Formats as data

**Status.** Formats as data is done; the phase now is things as data (step 7), at a glance in next/formats_matrix.md. Every
format is a definition in `data/formats/` on the plain `Format` (docs.py `check_no_format_scripts`), assembled from parts by key
(docs/formats.md, docs/parts.md): what one shows differently is a part answering another's question (`Format.QUESTIONS`,
`Format.answerer`), one part reaching another by its key (`Format.part_by`), the document told to every part once per change
(`took_document`), the note's own settings of its parts on the Format card (`PartRows`). Every script reader reads on
`ScriptWalk`; acts are `Work`'s, a format adding members; the steps below say how each family got there and what each has
next.

## Next

1. **Dispatch** - its devices are parts in `world/` (the terminal, `TerminalProgram`; radar; receiver, `ReceiverSound`,
   `Oscilloscope`, `SdrWaterfall`; flip clock; censor, `Redaction`; printer; power; lamp; switch; films and nested shows; screens;
   pictures over the frame, `FramePictures` shared with Letter; tablet; phones; a thing lifted to the mouth; the live view), and
   each does its own: binds to the set it is handed (`stood`, the generator's extras by key in `generated`), takes its piece of
   the read script (`took`), plans in the spine's phases (`planned`, `looked`), poses (`pose`, handing back what it feeds), says
   what it is heard doing, where it turns the eye (`looks_for`, `look_key`), what it hides on a glass (`censored`) and shows
   (`shown_words`), and what a hand carries of it (`work_things`, `work_acts`, `work_paths`, `work_places`, moved by `WorkPart`).
   The spine (`SpinePart`) follows the words, `RestsPart` places the acts. A script is read by `ScriptWalk.read` on the
   definition's grammar: the mark verbs are the parts' `MARKS`, a line a part reads its `classify`, a fence its `FENCES`; each part
   sets out (`walk_begin`), has its say after (`walked`) and adds what it read (`read_out`). A thing's ways over a set are
   `CarryWays`. What is left in `DispatchFormat`: the document's read (`load_note`, its seed and makes), building and dressing the
   set (the hollow's own lights - next as rows of `Lights`, the rig the card table hosts, which changes how the hollow looks and
   wants the author's eye), the sound plan (a jet, a made sound, handed to its synth), and the frame's loop applying the feeds.
   No script but its registry row names it: the note's document helpers are `DispatchScript`'s (`makes_of`, `wants_of`,
   `works_of`, `whole`), the camera's spots the set's (`DispatchSet.SPOTS`).
   DISPATCH IS DONE WHEN `src/dispatch/` IS NEARLY EMPTY, not when `DispatchFormat` goes: its set generator (`DispatchSet`, the
   roots, the props) on the generic layout engine with the desk a recipe (`Layout`, `data/layouts/dispatch.json`: its big things
   stood, its small things fitted by the recipe's misfit terms, the phones' rows and fan, the roots (`Roots`), the satellite's arm
   (`PanelArm`), the cables (`CableLay`), the paper and its heap (`PaperFeed`) and the tablet's ways' numbers already; next the
   camera's spots as rows, then the device builders - as the writing desk's placing is `desk.json`), one script reader for
   Dispatch and Studio (`ScriptWalk` and Studio's `ActMarks`), its card (`DispatchRows`) folded into the generic card of what a note
   may set (`PartRows` on the Format card: each part's FIELDS row marked `note`, a num with its `range`, a bool or a choice, kept in
   the block's `parts` and laid over the definition's settings live by `Format.take_note`; the camera's pacing and the light's
   exposure are marked) - its seed `DispatchPart`'s row, its makes and its document still the Dispatch card's - its screens' faces (`DispatchScreens`: the phones', the chart, the dial) drawn layouts as data - what an agent would
   otherwise need new code to make a desk of its own.
2. **Studio** - its verbs move by closed-form laws as data (`VerbLaws`: a law a row of named formula terms over the act's time -
   `strokes`, `circles`; taps a schedule each roll drawn from its own number; each verb's row names its law and sets its numbers,
   `VerbLaws.VERBS`, with every word a mark may say of it), worked out at 60 a second and drawn between; what lays a law on a
   surface is the layer of the kind of thing it is done to (`HandLayer.SURFACES`, `surface_of`: the windscreen's `FurSurface`, the
   pair's `PairSurface`, a body's `BodySurface`; the brush a hand brings, `BrushTool`), by its own way where the verb's row names
   one (`lays`), else the layer's `on`. AN ACT'S MOTION IS MADE BY THE WORK (`Work.motion`, asked by `HandsWork.made` on a worker
   as its sound is): each thing it moves a recorded track (law `track`), what its layers draw (`touches`, `shake`) and its
   sound's lanes. `Work` reads the laws itself: a point worked over its place (`rub`: the table law, or an `aim`'s end `at` with a `rub`,
   `WorkLaws.rub_at`), so a table's act rubs or taps. Studio follows its words on the spine, its acts placed on them by
   `WordsPart` (the spine tells each part what was placed, its `planned()`). WHAT THE HANDS HOLD IS POSED BY `Work`: each kept
   thing is one track of law `hand` the whole show long (`HandsPart.work_acts`), posed by the work's member `HandsWork` (brought
   by `HandsPart.work_members`, joined by `WorkPart`) from the hands' acts as they stand - handed from act to act, waiting,
   carried back (`Work.held_at`, `Work.act_reaches`, `Work.thing_in`; the hands' way of handing things on, `HandsWork.handing`),
   pushed clear as was worked out ahead (`HandsWork.stretches`, `cleared`, `push_of`), at its size. The surfaces the acts touch
   are drawn by their layers, members of the work beside `HandsWork` (`HandsWork.layers`, each a `HandLayer`), in the work's own
   frame as it begins (`work_tick`: the fur pressed, a body swayed, the brush's hairs bent, from `HandsWork.hold_at`); the flip
   screen is placed as the parts are posed, after the work (`ScreenPart.pose`). The take is planned one way for the card and the scene
   (`HandsWork.of_take`, `made_of`, `heard`); the head is `HeadPart.head_of`. Next: keep-out volumes
   folded into `value`; each act's recorded tracks posed through `Work`'s own channels, its hand-offs (`Work.thing_in`) a
   channel's.
3. **The desk family** (desk, Letter, the episode desk, pop-up) - marks as `write`, `point` and `taps` with a progress curve; ink,
   the pad, page turns and spreads its parts (its set generator's numbers are its definition's already: `DeskLook.FIELDS`). The
   desk follows its words on the spine (captions off, never holding a plan back; told `hold_past` and `forget_past` as the words
   grow). When a pen does each thing on a page, against the words, is its `pen` part's plan (`PenPart`, `world/`): any format
   naming `pen` gets it, its `page` part (`PagePart`, `world/`) handing it the actions as they are laid out (`plan_actions`) and
   answering what it asks on its typed state (`PageState`: `now`, `action_point`, `target_box`, `pen_during`, `rest_near`,
   `park`, `head`, `length_of`, `in_hand_by`; `page_opening` through the format). The page is the pad on the set, its ink laid as
   the plan says, the pen picked up and set down and the pages turned; a letter or an episode changes it by answering its
   `writing_*` questions, and it asks the show `opening_held_at` and `camera_lead`. The desk (`DeskPart`) keeps its own: the
   lesson laid out on the page when the page asks (`writing_lay_out`), its lamp and light, and its camera on the written line. It keeps to the desk
   seen first, a drawing done with its words, and its `pace` - which of `PenPart.PACES` paces the plan: `DeskPace`,
   `LetterPace`, `EpisodePace` (by path, in `desk/`), each answering `due`, `paced_end`, `share`, `parks`, `early`,
   `replanned_end`, `written`, `ink_time_now`, `travel`, `ahead`, `blank`, `quickest`. The numbers the plan shares with the
   scripts whose rests are sized by them (which kinds write, a page's turn, the hand's quickest and slowest pace, a word's
   length) and its elastic clock are `PenPlan`'s. The nib's way through the actions is `PenWay` (`world/`, with `Pen`, `Ink` and
   `Handwriting`), the pen part answering its `way_*` questions; the table's pen walks it too, through each sheet's writes a hand
   keeps holding (step 4). The desk's
   camera and the Letter's answers read the plan through the pen part, and what is written through the page part. The Letter and
   the episode desk are definitions of these parts: a tap, a point at the lens and a pen changed for another are the pen's
   gestures (`PenGesturesPart`, `world/`, handed the points at the lens and the inks, asking the format `camera_aim`); a letter's
   pictures over the frame the generic `pictures` part's, its captions the spine's (`shown_words`); the desk's framings its
   `wide` and `close` settings; a script's sketches drawn by an agent and laid out by TeX in a generic step (`Sketches`,
   `SketchStep`, `format/`). The desk, the two grammars a pen writes by (`DeskScript`, `LetterScript`) and the letter's part are
   in `world/`; what is left of the Letter is its marks laid out and its camera's arc (`LetterPart`, its answer to the desk's
   framing, which the page camera moves by: `PageCameraPart`, each format's feel a row of `Cameras`); of the episode desk, its acts
   made the desk's actions (`EpisodeDeskPart`, in `table/`: it reads the table's episode). The pop-up's part and design are in
   `world/`, its engineer, tools, studio, walk and rows in `row/`.
4. **Table** - its parts are `Work`'s members (physics, paint, sheets and ink, liquids, plumes and air, assembly, the game),
   no subclass of the engine. A part of a format's work is a member of the engine (`WorkMember`, `Work.join`): told after each of the
   work's own hooks (things taken, built, fitted, planned, scheduled, bound again, each frame, let go) in the order it joined, posing
   and coloring the laws it names (`Work.member_of`), dropped with the set unless it says it is kept (`work_kept`). The painter
   (`WorkPaint`: `paint`, `cloud`; made the first time a track asks, `Work._member_made_for`), the physics, the assembly, the
   game and what rises and bursts over the work (`WorkAir`: plumes, the cues' bursts, the creatures' huffs) are members (the
   physics joins at the first thing taken, so it lays loose things out before the assembly stands; the air joins as the work is
   built, after the painter, whose spans its bursts are placed by) the pourer (`WorkPours`: `pour`, `dip`) and the writer (`WorkWriting`: each sheet's writes laid out, `pen`, `point`; what is
   written is the writer's `_writing`, which its own `PLAN_FIELDS` hands the twin) are members, all in `world/`, and every table law is
   posed by one (`WorkActs` overrides no `_pose_own`). A member holds its work weakly. What a solver answers while the work poses
   is its members' (`work_moves`, `work_solved_thing`, `work_solved_part`, `work_fill`, `work_token`, `work_settled`, `work_swing`,
   `work_pose_part`: the physics' own, which bends the sheets), as are what is built over (`work_over_built`, the assembly's) and
   what changes all the time (`work_restless`, the writer's). Written acts are read by `Work` itself (`_take_acts`,
   `_resolve`: made safe, found on the set, each member's own step a hook - `work_track_taken`, `work_resolve`, `work_resolved`,
   `work_keeps_still`, `work_more_tracks`, `work_acts_read`; acts a part already found say `found` and are taken as they are). The table's work is a plain `Work`: what the table adds is its
   members, `WorkActs` the table's own part among them (it joins first and holds what the table built and works by - the
   members it makes as needed, the tuning, the skin, the ink, the work's spot, what of its own the bake's twin is handed,
   its `PLAN_FIELDS` beside the engine's - and answers the engine's questions for the table: `work_set_taken`, `work_took_first`,
   `work_made_for`, `work_twin`, `work_solves_here`, each action's beat, the hand's rest, a named spot, the table's top, the
   cloths' shades). A member reaches it as its
   `tw`; anything else by `WorkActs.of(work)`. Its acts are placed in beats under the words by the `beats` part (`BeatsPart`,
   the runs handed to `Work.place_runs`); its fog and motes are the `environment` part's (the table hands its own elements, its
   places for the air, its stage and its number, `environment_inputs`); its name, intro blur and fades the `opening` part's.
   The build is its own script (`TableBuild`), and its things are placed first and dressed after (`TableThings.put` places;
   `dress_placed` lights each, lays its shades and hands it to the work, in the order they stood), and the placing reads only what
   the build hands it (`TableThings.plan`, `top`, `fov`, `box_stood`, `heat` and the rest). ITS THINGS ARE A SET GENERATOR'S:
   `TableSet`, the `table` row of `SetPart.GENERATORS`, builds the set dresser's things and stands them round the cards off the
   tree from what it is handed (the spec, the plan, the top, the lens, the cloth's heat; the deck box stood first by the card
   table's own `stand_first`), STOOD BY THE TABLE'S `set` PART (`SetPart.stand_now`, inside the table's build on its worker, under
   the table's own root): its things rigs as any set's, the format's `world_rigs`, audited as a set's (`audit_things`, the table
   answering `holds(key)` from its work's runs). ITS WORK IS THE GENERIC `work` PART'S (`WorkPart`, `written`: a format's written
   acts beside the parts' own acts placed in time): built by it inside the table's build (`build_written`, `rebind_written`),
   placed by `beats` through it (`place_written`) and ticked by it where the table's frame asks (`tick`, after the cards, the
   eye and the ride); the table makes `WorkActs` as it first asks for the work. RIGHT AFTER, THE PART HOLDS THE SHOW
   (`waits`): every member asked whether it is behind (`work_behind`: the physics' bake, the bricks' record, the game's), each
   told how far it may bake on while the show is paused (`work_reach`, to the show's end, `WorkPart.PAUSED_AHEAD` at most), the
   feed told how far ahead the least of them is ready (`work_ready_to`), all under the part's `waits_as` (`table physics` in
   the table's definition); a build away holds it too (`hold_show`), the stage left lets it go (`let_go`). Then the work is
   heard (`heard`: what a member brings, `work_heard` - `WorkSounds`, made by the table's member - on the host the table hands it), before the
   light and the air. THE WRITER'S PEN WALKS THE DESK PEN'S WAY (`PenWay`) through each sheet's writes a hand keeps holding - one
   write after another on its channel, nothing else taking it - answered from their entries' times and strokes (`WorkWriting`'s
   `SheetWay`): it settles beside each, settles further through a long wait, parks off the sheet's edge before the sheet moves and
   reaches the next write's first stroke as its ink begins. The work asks its members where a channel goes between two moves
   (`work_between`) and whether a tool is there already, so no hand brings it (`work_held_on`); the physics holds the pen by the
   first however long the wait. The writes stay placed by `beats` with the rest of their acts: `PenPart` places each action on
   its own dictation's words and holds the past as they come, so a plan of its own would be a second engine deciding a write's
   moment. The pad it writes on and the pen are props in roles (`legal_pad`, `pen`): a desk episode's table is the makes
   `PropMakes` chooses, written in as it is landed (`DeskTable`), so the episode keeps the make its acts name. Their ink is the
   desk's hand (`Ink`, `Handwriting`), drawn as a timed picture on the sheet (`WorkInk`, `SheetWriting`): a table is built on a
   worker and posed on the bake's twin, where the desk's page canvases, drawn on the app's thread, cannot go. The desk's own
   pad is that role's make too: the desk's set stands it (`DeskLook.generate`'s `pad`, named by `PagePart`'s `role`) and
   `LegalPad` is the surface over its pages (`place`, `take`: the top page drawn, the pages turned over its head). Next: one
   drawing of ink for both.
5. **The reading formats** (book, notebook, tablet, comic, full, auto, likeness) - definitions of page and follower parts (the 3D ones,
   the book base and the tablet, already see through the world part). The book family is definitions on the plain `Format`, each
   the book's primitives: its pages typeset from the document (`BookPagesPart`, `book_pages`: the layout its row `layout` names -
   print, hand, popup - and the voice followed across them), the book bound (`BoundBookPart`, `bound_book`: desk, the book a prop in a role - its case and blocks,
   `PropMakes` `bound_book` or `composition_book` - leaves, the turn and the opening), the page drawn (`BookPagePart`, `book_page`: paper, ink, the lit word, pictures and
   sketches, the page targets) and its framing (`BookFramingPart`, `book_framing`), seen by the page camera (`PageCameraPart`).
   The parts a notebook adds (the hand, `book_hand`; clipped photos, `clipped_photos`) and the pop-up book's stand beside them
   and answer their questions (`book_*`: a layout's hand, paper, ink, leaf, turn, a bare spread; each primitive's `_answer`, each
   asked once), reaching them through the
   format (`the_pages`, `the_bound_book`, `the_page`), never by class; what they share
   is `BookKit` (a session's paper, ink and cloth, `BookKit.roll`). A document is read by the format, once per change, and each
   part told which of its keys changed (`FormatPart.took_document`). The comic is a definition of them too: its pages laid out by a
   recipe (`data/layouts/panels.json`, `Layout.grid`, `PanelsLayout`) and handed to the book's pages by the part that casts the
   show's scenes into their frames (`FramedScenesPart`, `framed_scenes`, `world/`: a cut the next frame read, a spread read the leaf
   turned, a clip of the library a `FilmPanel`), the leaves the bound book's, the frames drawn on the page drawn's targets, its eye
   the book's framing on the frame read by the comic's `panels` row of `Cameras`, moved by the page camera. The tablet is generic
   parts on the desk family's desk (its prop on the drawn desk, `BrowsingPart`, `WebScript` as its grammar part `web`), its browsing and
   Dispatch's tablet one engine (`ScreenBrowsing`). The likeness is a definition too, one part (`LikenessPart`), made by
   `scripts/format_to_part.py`: what a format script read of `Format` forwarded to its part's
   `format`, its contract supers dropped. Dispatch (`DispatchPart`, last in its definition: its own work before the parts'
   frame in `before_advance`, its posing after in `after_advance`, its devices reached by key, `Format.part_by`) and the desk
   family (`DeskPart`, with the letter's and the episode's parts answering its `desk_*` questions, its paces theirs, what they share
   `DeskKit`; the pen's plan byte-identical before and after) are definitions too. What holds a show's plan answers the spine's
   `planned_first`, and a desk's opening its own `opening_held_at`. A test swaps its own part in with `Format.use_part`. Table
   (`TablePart` and its `CardsPart`, beside the generic `light`, `room`, `tripod`, `ride` and `air`) too: every format is a definition on the plain `Format`.
6. **The rules** in docs.py, held: `check_framework` (a part never names another part's class, a question asked through the
   format has one answer in a definition, the show audit answered by every format whose things are props, read off the registry);
   `check_no_format_scripts` (no script extends `Format`, and a format's folder - where a part of `FormatPart.PARTS` lives, but
   `world/` - defines no laws, verbs, act reader or scheduler, `ENGINE_DEFINES`). Next as each lands: no act engine (`extends
   Work`) in a format's folder once `WorkActs` is members.
7. **Everything else as data**: what is heard as a show plays is ONE real-time synthesizer, `Synth` (world/), its sounds recipes in
   `data/sounds/` (a set a file: the desk's, the table's work, the hands'; a recipe's `play` a row of `Synth.PLAYS` - voices,
   tones, a Doppler pass, a Jovian storm, a printer, a scrape, a set-down, a hit...). The Environment's sound kinds are recipes too
   (`data/sounds/environment.json`: wind and what it blows through, water, rain, fire, a stream, the ride, insects, the creatures'
   calls - each part a recipe, its variant a row of `each`, its play a `place` row of `Synth.PLAYS`), played by `SynthPlace` (its
   recipes read, its parts' algorithms, the dial and the limiter) on the generic voices `BlockVoices` (a band, an eddy, a bubble, a
   call, the space). What the music host makes ahead is recipes of the same schema, their plays `when` `made`: a designer's
   patch (`patch`, its rows `data/sounds/effects.json`) and an act of the hands (`contact`, its materials, bodies and kinds
   `data/sounds/hands.json`), each set read by the app and the host alike (`sound_sets.py`); where the offline and the
   real-time make the same kind of sound (a moving source, a scrape, a hit) they are different methods, each its own play.
   What drifts and lights the air (`Effects`, fog, shafts), the music host's parts, how words are said (`DeliveryBank`,
   inflection's rules) - each a generic engine with a schema, its specifics rows or JSON; a true algorithm a named primitive the
   data chooses and sets, never code in data.

Each step leaves every format working and its tests green; the tests it reaches run as it lands, the whole suite once at the end.

## The spine

What every scripted format repeats is one part, the SPINE, and a format is the spine, a placing part and its devices: the spine
follows the heard words (`ReadingFollower`), has the acts placed by the placing part the definition names (`rests`: in the voice's
rests, Dispatch's; `words`: on the voice's words, Studio's; `gaps`: a group at a time in the gaps the voice leaves, Table's cards;
`beats`: a work's acts under a beat's words, Table's work, `BeatsPart` handing its runs to `Work.place_runs`), then
asks what follows from where they fell, in phases (`SpinePart.plan_after`: the format's `planned()`, each part's `planned()`, the
eye's looks, each part's `looked()` - what times its moves by where the eye is - then the format's `all_planned()`), and answers
the fades and the black (`fade` acts), the opening's moment and the close, and which words are shown elsewhere and so not
captioned (a part's `shown_words()`). What is left of a format is its set's dressing (a set generator as a recipe) and, for the
desk family and Table, a plan of its own still to become a placing part.

## Decided

- One act engine, `Work`, assuming no table; what only one format has is a part it names, generic in what it takes.
- A definition names everything by key, never a path: agents will write definitions and keep them in the Dex.
- Generic parts live in `world/`, never under a format's name.
- Determinism, worker builds, frame cost and sound made ahead are held by the table, studio, dispatch and desk tests as each moves.

## Open

- The Table component's name: "Table" is both the component whose agents make episodes and one of its formats.
