# Formats as data

**Status.** Under way. Every format is a definition in `data/formats/` assembled from parts by key (docs/formats.md, docs/parts.md);
Studio is data alone; the book base, the tablet, the desk family and Dispatch see through the world part (the desk family and
Dispatch on the set, environment and opening parts too), Dispatch's
chair on the attention part and its devices parts of their own (next, step 1). What remains is each format's own motion and its truly-own pieces, then the rules that keep it.

## Next

1. **Dispatch** - its devices are parts in `world/` reading the format's acts (`Format.act_plan`) and words
   (`Format.words_followed`): the terminal (`TerminalProgram`), radar, receiver (`ReceiverSound`, `Oscilloscope`, `SdrWaterfall`),
   flip clock, censor (`Redaction`), printer, power, films and nested shows, tablet and phones; the acts are placed in the voice's
   rests by `RestsPart`; its moves are Work acts. What is left in `DispatchFormat` is glue: the set's materials and lights, the
   attention's looks, the sound plan's assembly, the Work binding and the pose loop, the typed keys' moments, the black and the
   opening, the document's load. Next: the format gathers from its parts what every format's glue is made of - each part's
   looks for its own acts (the attention's), its sounds (heard from where its role's thing stands, `ears` from `at`), what it feeds
   its thing to pose - so the glue goes into `Format` once, for every format; a device's typing its own (the terminal's keys typed
   ahead want `PenPace` moved down out of `desk/`); `DispatchRows` a card of the parts' settings; then `DispatchFormat` deleted.
2. **Studio** - its verbs as Work's laws (`strokes`, `taps`, `ring`), keep-out volumes folded into `value`, its things taken into
   Work; `HandActs` and `ActPlan` deleted. Its motions are Work's recorded tracks already (`Work.track_at`); what is left is what
   `ActPlan.thing_in` does between acts (a thing brought from where the last act left it, waiting in a hand, handed on by two
   hands, carried back), which the sound and the keep-clear push read on workers - Work needs a pure lookup of a thing over
   show time for them before it can own it.
3. **The desk family** (desk, Letter, the episode desk, pop-up) - marks as `write`, `point` and `taps` with a progress curve; ink,
   the pad, page turns and spreads its parts (its set generator's numbers are its definition's already: `DeskLook.FIELDS`).
4. **Table** - its parts off TableWork onto Work (physics, paint, sheets and ink, liquids, plumes and air, assembly, the game);
   TableWork deleted.
5. **The reading formats** (book, notebook, tablet, comic, full, auto, likeness) - definitions of page and follower parts (the 3D ones,
   the book base and the tablet, already see through the world part).
6. **The rules** in docs.py: no script extends `Format`; a format's folder defines no laws, verbs, act parser or scheduler; the show
   audit runs on every format with a set, read off the registry.
7. **Everything else as data**: what is heard round a scene (`Soundscape`, the Environment's sound elements: its synthesizer is an
   engine of its own already, `SoundscapeSynth`, for its kinds to become recipes on), what drifts and lights
   the air (`Effects`, fog, shafts), the sound generators (`SoundEffects`, `WorkSounds`, `DispatchSounds`, `ContactSounds`, the music
   host's parts), how words are said (`DeliveryBank`, inflection's rules) - each a generic engine with a schema, its specifics rows
   or JSON; a true algorithm a named primitive the data chooses and sets, never code in data.

Each step leaves every format working and its tests green; the tests it reaches run as it lands, the whole suite once at the end.

## Decided

- One act engine, `Work`, assuming no table; what only one format has is a part it names, generic in what it takes.
- A definition names everything by key, never a path: agents will write definitions and keep them in the Dex.
- Generic parts live in `world/`, never under a format's name.
- Determinism, worker builds, frame cost and sound made ahead are held by the table, studio, dispatch and desk tests as each moves.

## Open

- The Table component's name: "Table" is both the component whose agents make episodes and one of its formats.
