# Formats as data

**Status.** Under way; at a glance in next/formats_matrix.md. Every format is a definition in `data/formats/` on the plain `Format` (docs.py `check_no_format_scripts`),
assembled from parts by key (docs/formats.md, docs/parts.md): what one shows differently is a part answering another's question
(`Format.answerer`), one part reaching another by its key (`Format.part_by`), the document told to every part once per change
(`took_document`), the note's own settings of its parts on the Format card (`PartRows`). What remains, by size: the script readers
still in a format's folder onto `ScriptWalk` (the letter's `LetterScript` 1,303 lines, the tablet's `TabletScript` 1,062, the
lesson's `DeskScript` 567, the table's `CardReading` 456); the act engines onto `Work` (its acts reader is `Work`'s - `_take_acts`, `_resolve`, a drink -
each table-only step a member's hook: `work_track_taken`, `work_resolve`, `work_resolved`, `work_keeps_still`, `work_more_tracks`,
`work_acts_read`; `TableWork` keeps the table's hand, pen and placing; Studio's verbs move by laws as data, `VerbLaws`, and what lays
them on a surface is `HandActs`' 1,119 and `ActPlan`'s 361); the format cards into `PartRows` (the desk formats'
desk is: `DeskLookPart`'s rows - its number with a Roll, its cards' words, and the things and makes the Props card ticks, kept on
the generic rows and not drawn - a note's old `format:` keys taken into its `parts` once, by the row's `was`; `DeskRows` is what
the Props card asks of them. Left: `WorldRows` 779, `LetterRows` 413, `DispatchRows` 390, `PopupRows` 179 - a format's pipeline
rows, its seed, its makes); the big parts cut into primitives (`TablePart` 2,905, `DeskPart` 1,972, `BookPart` 1,538: pages, leaves,
the page drawn - its framing is `BookCameraPart`'s, a part of every book's definition); then step 6's other rules and step 7.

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
   roots, the props) a generic layout engine with the desk a recipe (as `DeskLook`'s numbers are settings), one script reader for
   Dispatch and Studio (`ScriptWalk` and Studio's `ActMarks`), its card (`DispatchRows`) folded into the generic card of what a note
   may set (`PartRows` on the Format card: each part's FIELDS row marked `note`, a num with its `range`, a bool or a choice, kept in
   the block's `parts` and laid over the definition's settings live by `Format.take_note`; the camera's pacing and the light's
   exposure are marked) - its seed `DispatchPart`'s row, its makes and its document still the Dispatch card's - its synthesizer (`DispatchSounds`) recipes
   (step 7), its screens' faces (`DispatchScreens`: the phones', the chart, the dial) drawn layouts as data - what an agent would
   otherwise need new code to make a desk of its own.
2. **Studio** - its verbs move by closed-form laws as data (`VerbLaws`: a law a row of named formula terms over the act's time -
   `strokes`, `circles`; taps a schedule each roll drawn from its own number; each verb's row names its law and sets its numbers,
   `HandActs.VERBS`), worked out at 60 a second and drawn between; what lays a law on a surface is a layer its row names, or the
   surface's own (`HandActs.SURFACES`: the windscreen, the pair, a body; a verb done its own way names its own, `lays`). `Work` reads the laws itself: a point worked over its place (`rub`: the table law, or an `aim`'s end `at` with a `rub`,
   `WorkLaws.rub_at`), so a table's act rubs or taps. Then: those surfaces as rows, Studio's verbs `Work`'s tracks, keep-out volumes folded into `value`, its things taken into
   Work; `HandActs` and `ActPlan` deleted. Studio follows its words on the spine, its acts placed on them by `WordsPart` (the spine
   tells each part what was placed, its `planned()`); a thing handed from act to act over show time is Work's pure lookup
   (`Work.handed`, `Work.thing_in`, its rules the hands' way of handing things on, `ActPlan.handing`), and its things are posed by
   `WorkPart` as Dispatch's are (the hands' `work_things`, `work_acts`, `work_paths`: each kept thing along a `follow` way; a
   format's parts are posed each frame, `Format.poses_parts`). What is left of `ActPlan` is the take's plan for the card (`of_take`, `made_of`), the head, what
   keeps the held things clear (`stretches`, `cleared`, `push_of`) and how an act is heard where it is drawn (`heard`); of
   `HandActs`, the verbs' motions.
3. **The desk family** (desk, Letter, the episode desk, pop-up) - marks as `write`, `point` and `taps` with a progress curve; ink,
   the pad, page turns and spreads its parts (its set generator's numbers are its definition's already: `DeskLook.FIELDS`). The
   desk follows its words on the spine (captions off, never holding a plan back; told `hold_past` and `forget_past` as the words
   grow), its plan its `planned()`. What the pen keeps to is its `pen` part's (`PenPart`: the desk seen first, a drawing done
   with its words, and its `pace` - which of `DeskKit.PACES` paces the plan: `DeskPace`, `LetterPace`, `EpisodePace`, each
   answering `due`, `paced_end`, `share`, `parks`, `early`, `replanned_end`, `written`, `ink_time_now`). Next: the plan made generic
   enough to live below the desk (`world/`, where `PenPart` is: no pad, no `DeskPart`), so it can move into the pen part (judge it
   by `episode_desk_look_probe.gd --audit 1` and the pen plan byte for byte). The camera stays the desk's: it frames the line the
   plan is writing, and the Letter's answers read its aim and its end. The blank page (`_blank`), the reach (`_travel`) and
   the words written ahead (`_ahead`) stay the scripts' constants: the scripts' rests are sized by the same numbers.
4. **Table** - its parts off TableWork onto Work (physics, paint, sheets and ink, liquids, plumes and air, assembly, the game);
   TableWork deleted. A part of a format's work is a member of the engine (`WorkMember`, `Work.join`): told after each of the
   work's own hooks (things taken, built, fitted, planned, scheduled, bound again, each frame, let go) in the order it joined, posing
   and coloring the laws it names (`Work.member_of`), dropped with the set unless it says it is kept (`work_kept`). The painter
   (`TablePaint`: `paint`, `cloud`; made the first time a track asks, `Work._member_made_for`), the physics, the assembly, the
   game and what rises and bursts over the work (`TableAir`: plumes, the cues' bursts, the creatures' huffs) are members (the
   physics joins at the first thing taken, so it lays loose things out before the assembly stands; the air joins as the work is
   built, after the painter, whose spans its bursts are placed by) the pourer (`TablePours`: `pour`, `dip`) and the writer (`TableWriting`: each sheet's writes laid out, `pen`, `point`; what is
   written stays the work's `_writing`, which the twin's copy table, `PLAN_FIELDS`, hands on) are members, and every table law is
   posed by one (`TableWork` overrides no `_pose_own`). A member holds its work weakly. What a solver answers while the work poses
   is its members' (`work_moves`, `work_solved_thing`, `work_solved_part`, `work_fill`, `work_token`, `work_settled`, `work_swing`,
   `work_pose_part`: the physics' own, which bends the sheets), as are what is built over (`work_over_built`, the assembly's) and
   what changes all the time (`work_restless`, the writer's). Written acts are read by `Work` itself (`_take_acts`,
   `_resolve`: made safe, found on the set, each member's own step a hook - `work_track_taken`, `work_resolve`, `work_resolved`,
   `work_keeps_still`, `work_more_tracks`, `work_acts_read`; acts a part already found say `found` and are taken as they are). `TableWork`
   overrides nothing: the table's own part of the work is a member that joins first (`TableSetup`: the work's node and the set as
   the work takes it, the members it makes as they are needed - `work_set_taken`, `work_took_first`, `work_made_for` - each
   action's beat, the hand's rest, the work's spot, a thing held up where it touches nothing, the cloths' shades). What the agents are told
   is `Work`'s (`check`, `parts_report`), each member saying its own (`work_said_of`, `work_said_moves`, `work_said_after`,
   `work_said_still`, `work_part_said`, `work_thing_said`, `work_report`; what a tool meets, `work_meets`; the ground,
   `work_through_ground`). What `TableWork` still holds is fields (the members it made, the tuning, the skin, the ink), the copy
   table its bake's twin is handed (`PLAN_FIELDS`), the work's spot and what was drawn off where it stood - next those fields its
   members' (the table's state `TableSetup`'s), the twin's copy a member's, until the table's work is a `Work` with its members:
   about 550 reads of its fields go through it (`physics` 212), most typed.
5. **The reading formats** (book, notebook, tablet, comic, full, auto, likeness) - definitions of page and follower parts (the 3D ones,
   the book base and the tablet, already see through the world part). The book family is definitions on the plain `Format`: the
   book is a part (`BookPart`), and the notebook's and the pop-up book's are parts beside it that answer its questions (`book_*`:
   its layout, paper, ink, leaf, views, turn; `BookPart._answer`, each asked once), reaching what it has built through the format
   (`the_book`), never its class; what they share is `BookKit`. A document is read by the format, once per change, and each part
   told which of its keys changed (`FormatPart.took_document`). Next: the book cut into the primitives every reading format needs -
   pages typeset from the document (a layout chosen by a row), the bound book (stacks, leaves, the turn), the page drawn (paper,
   ink, the lit word) and the framing (wide and close views as rows) - then the tablet and the comic onto them. The comic, the
   tablet and the likeness are definitions too, each one part (`ComicPart`, drawn on a canvas of its own in its format's;
   `TabletReadingPart`; `LikenessPart`), made by `scripts/format_to_part.py`: what a format script read of `Format` forwarded to its
   part's `format`, its contract supers dropped. Dispatch (`DispatchPart`, last in its definition: its own work before the parts'
   frame in `before_advance`, its posing after in `after_advance`, its devices reached by key, `Format.part_by`) and the desk
   family (`DeskPart`, with the letter's and the episode's parts answering its `desk_*` questions, its paces theirs, what they share
   `DeskKit`; the pen's plan byte-identical before and after) are definitions too. What holds a show's plan answers the spine's
   `planned_first`, and a desk's opening its own `opening_held_at`. A test swaps its own part in with `Format.use_part`. Table
   (`TablePart`) too: every format is a definition on the plain `Format`.
6. **The rules** in docs.py, held: `check_framework` (a part never names another part's class, a question asked through the
   format has one answer in a definition, the show audit answered by every format whose things are props, read off the registry);
   `check_no_format_scripts` (no script extends `Format`, and a format's folder - where a part of `FormatPart.PARTS` lives, but
   `world/` - defines no laws, verbs, act reader or scheduler, `ENGINE_DEFINES`). Next as each lands: no act engine (`extends
   Work`) in a format's folder once `TableWork` is members.
7. **Everything else as data**: what is heard round a scene (`Soundscape`, the Environment's sound elements: its synthesizer is an
   engine of its own already, `SoundscapeSynth`, for its kinds to become recipes on), what drifts and lights
   the air (`Effects`, fog, shafts), the sound generators (`SoundEffects`, `WorkSounds`, `DispatchSounds`, `ContactSounds`, the music
   host's parts), how words are said (`DeliveryBank`, inflection's rules) - each a generic engine with a schema, its specifics rows
   or JSON; a true algorithm a named primitive the data chooses and sets, never code in data.

Each step leaves every format working and its tests green; the tests it reaches run as it lands, the whole suite once at the end.

## The spine

What every scripted format repeats is one part, the SPINE, and a format is the spine, a placing part and its devices: the spine
follows the heard words (`ReadingFollower`), has the acts placed by the placing part the definition names (`rests`: in the voice's
rests, Dispatch's; `words`: on the voice's words, Studio's; `gaps`: a group at a time in the gaps the voice leaves, Table's cards;
`beats`: under a beat's words, Table's work, `Work.schedule`, next), then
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
