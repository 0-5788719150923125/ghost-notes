# Formats as data

**Status.** Under way. Every format is a definition in `data/formats/` assembled from parts by key (docs/formats.md, docs/parts.md);
Studio is data alone; the book base, the tablet, the desk family and Dispatch see through the world part (the desk family and
Dispatch on the set, environment and opening parts too), Dispatch's
chair on the attention part and its devices parts of their own (next, step 1). What remains is each format's own motion and its truly-own pieces, then the rules that keep it.

## Next

1. **Dispatch** - its devices are parts in `world/` (the terminal, `TerminalProgram`; radar; receiver, `ReceiverSound`,
   `Oscilloscope`, `SdrWaterfall`; flip clock; censor, `Redaction`; printer; power; lamp; switch; films and nested shows; screens;
   tablet; phones), each drawing its own screen and binding its own glass (`Glass`); the spine (`SpinePart`: the words followed, the
   plan made again, the fades, the black, the opening and the close, the looks gathered) with `RestsPart` placing; its moves are
   Work acts. `Format` gathers from its parts: `part_sounds`, `part_looks`, `part_feeds`, `part_keys`, `part_work`, `where`,
   `asked`, `grid`. What is left in `DispatchFormat`: the set's dressing (its lights, the phones' faces and the screens' glass that
   films share, the printer's paper), the Work binding's places and the mug's and the tablet's ways, the pose loop's applying of
   feeds, the captions, the pictures over the frame, the audit's things, and the document's load.
   DISPATCH IS DONE WHEN `src/dispatch/` IS NEARLY EMPTY, not when `DispatchFormat` goes: its set generator (`DispatchSet`, the
   roots, the props) a generic layout engine with the desk a recipe (as `DeskLook`'s numbers are settings), its mark grammar
   (`DispatchScript`) rows of one shared act-mark grammar (as Studio's `ActMarks`), its synthesizer (`DispatchSounds`) recipes
   (step 7), its screens' faces (`DispatchScreens`: the phones', the chart, the dial) drawn layouts as data - what an agent would
   otherwise need new code to make a desk of its own.
2. **Studio** - its verbs as Work's laws (`strokes`, `taps`, `ring`), keep-out volumes folded into `value`, its things taken into
   Work; `HandActs` and `ActPlan` deleted. Its things are posed by Work already, each along a `follow` way that plays where
   `ActPlan.thing_in` has it (its motions are Work's recorded tracks, `Work.track_at`). What is left is what `ActPlan.thing_in` does
   between acts (a thing brought from where the last act left it, waiting in a hand, handed on by two hands, carried back), which
   the sound and the keep-clear push read on workers - Work needs a pure lookup of a thing over show time before it owns it.
3. **The desk family** (desk, Letter, the episode desk, pop-up) - marks as `write`, `point` and `taps` with a progress curve; ink,
   the pad, page turns and spreads its parts (its set generator's numbers are its definition's already: `DeskLook.FIELDS`).
4. **Table** - its parts off TableWork onto Work (physics, paint, sheets and ink, liquids, plumes and air, assembly, the game);
   TableWork deleted.
5. **The reading formats** (book, notebook, tablet, comic, full, auto, likeness) - definitions of page and follower parts (the 3D ones,
   the book base and the tablet, already see through the world part).
6. **The rules** in docs.py (held already: a part never names another part's class, `check_framework`): no script extends `Format`; a format's folder defines no laws, verbs, act parser or scheduler; the show
   audit runs on every format with a set, read off the registry.
7. **Everything else as data**: what is heard round a scene (`Soundscape`, the Environment's sound elements: its synthesizer is an
   engine of its own already, `SoundscapeSynth`, for its kinds to become recipes on), what drifts and lights
   the air (`Effects`, fog, shafts), the sound generators (`SoundEffects`, `WorkSounds`, `DispatchSounds`, `ContactSounds`, the music
   host's parts), how words are said (`DeliveryBank`, inflection's rules) - each a generic engine with a schema, its specifics rows
   or JSON; a true algorithm a named primitive the data chooses and sets, never code in data.

Each step leaves every format working and its tests green; the tests it reaches run as it lands, the whole suite once at the end.

## The spine

What every scripted format repeats is one part, the SPINE, and a format is the spine, a placing part and its devices: the spine
follows the heard words (`ReadingFollower`), holds the acts its document reader handed it, has them placed by the placing part the
definition names (`rests`: in the voice's rests, Dispatch's; `words`: on the voice's words, Studio's `ActPlan.placed`; `beats`:
under a beat's words, Table's `Work.schedule`), then asks every part what follows from where they fell - `planned()` - and gathers
what the format's glue is made of from them (looks, sounds, keys, Work acts, feeds), the fades and the black (`fade` acts), the
opening's moment and the close, and which words are shown elsewhere and so not captioned (a part's `shown_words()`). What is left
of a format is its document reader (a mark grammar as rows) and its set's dressing (a set generator as a recipe).

## Decided

- One act engine, `Work`, assuming no table; what only one format has is a part it names, generic in what it takes.
- A definition names everything by key, never a path: agents will write definitions and keep them in the Dex.
- Generic parts live in `world/`, never under a format's name.
- Determinism, worker builds, frame cost and sound made ahead are held by the table, studio, dispatch and desk tests as each moves.

## Open

- The Table component's name: "Table" is both the component whose agents make episodes and one of its formats.
