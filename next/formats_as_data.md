# Formats as data

**Status.** Under way. Every format is a definition in `data/formats/` assembled from parts by key (docs/formats.md, docs/parts.md);
Studio is data alone. Dispatch is parts but for its set's dressing, its sound plan and its document's read (step 1), its script
read on the definition's grammar (`ScriptWalk`); Studio and the desk family follow their words on the spine, Studio's acts placed
by `WordsPart` and its things posed by `WorkPart` as Dispatch's are. What remains is the desk's and Table's plans as placing parts,
Studio's verbs and Table's parts on Work, the reading formats as parts, a generic card of what a note may set, then the rules that
keep it and everything else as data.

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
   Dispatch and Studio (`ScriptWalk` and Studio's `ActMarks`), its card (`DispatchRows`) a generic card of what a note may set -
   which of a part's settings are a note's is the author's call - its synthesizer (`DispatchSounds`) recipes
   (step 7), its screens' faces (`DispatchScreens`: the phones', the chart, the dial) drawn layouts as data - what an agent would
   otherwise need new code to make a desk of its own.
2. **Studio** - its verbs as Work's laws (`strokes`, `taps`, `ring`), keep-out volumes folded into `value`, its things taken into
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
   grow), its plan its `planned()`; the pen's plan and its subclasses' overrides (`_due`, `_paced_end`, ...) are next: each
   override a setting or a hook before the plan can become a placing part (judge it by `episode_desk_look_probe.gd --audit 1`).
4. **Table** - its parts off TableWork onto Work (physics, paint, sheets and ink, liquids, plumes and air, assembly, the game);
   TableWork deleted.
5. **The reading formats** (book, notebook, tablet, comic, full, auto, likeness) - definitions of page and follower parts (the 3D ones,
   the book base and the tablet, already see through the world part).
6. **The rules** in docs.py (held already, `check_framework`: a part never names another part's class; a question asked
   through the format has one answer in a definition): no script extends `Format`; a format's folder defines no laws, verbs, act
   parser or scheduler; the show audit runs on every format with a set, read off the registry.
7. **Everything else as data**: what is heard round a scene (`Soundscape`, the Environment's sound elements: its synthesizer is an
   engine of its own already, `SoundscapeSynth`, for its kinds to become recipes on), what drifts and lights
   the air (`Effects`, fog, shafts), the sound generators (`SoundEffects`, `WorkSounds`, `DispatchSounds`, `ContactSounds`, the music
   host's parts), how words are said (`DeliveryBank`, inflection's rules) - each a generic engine with a schema, its specifics rows
   or JSON; a true algorithm a named primitive the data chooses and sets, never code in data.

Each step leaves every format working and its tests green; the tests it reaches run as it lands, the whole suite once at the end.

## The spine

What every scripted format repeats is one part, the SPINE, and a format is the spine, a placing part and its devices: the spine
follows the heard words (`ReadingFollower`), has the acts placed by the placing part the definition names (`rests`: in the voice's
rests, Dispatch's; `words`: on the voice's words, Studio's; `beats`: under a beat's words, Table's `Work.schedule`, next), then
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
