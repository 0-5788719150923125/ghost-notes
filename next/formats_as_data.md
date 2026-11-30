# Formats as data

**Status.** Under way. Every format is a definition in `data/formats/` assembled from parts by key (docs/formats.md, docs/parts.md);
Studio is data alone; the book base, the tablet, the desk family and Dispatch see through the world part (the desk family and
Dispatch on the set, environment and opening parts too), Dispatch's
chair on the attention part. What remains is each format's own motion and its truly-own pieces, then the rules that keep it.

## Next

1. **Dispatch** - its moves as Work acts: places in the eye's frame (`eye.ear`, `eye.read`), a `buzz` law, a slide-out on `carry`
   (the phones, the mug, the tablet); its terminal, radar, receiver, scope, SDR, censor and nested show its own parts; `DispatchFormat`
   and `DispatchRows` deleted.
2. **Studio** - its verbs as Work's laws (`strokes`, `taps`, `ring`), keep-out volumes folded into `value`, its things taken into
   Work; `HandActs` and `ActPlan` deleted.
3. **The desk family** (desk, Letter, the episode desk, pop-up) - marks as `write`, `point` and `taps` with a progress curve; ink,
   the pad, page turns and spreads its parts; a desk set generator's numbers as its settings.
4. **Table** - its parts off TableWork onto Work (physics, paint, sheets and ink, liquids, plumes and air, assembly, the game);
   TableWork deleted.
5. **The reading formats** (book, notebook, tablet, comic, full, auto, likeness) - definitions of page and follower parts (the 3D ones,
   the book base and the tablet, already see through the world part).
6. **The rules** in docs.py: no script extends `Format`; a format's folder defines no laws, verbs, act parser or scheduler; the show
   audit runs on every format with a set, read off the registry.
7. **Everything else as data**: what is heard round a scene (`Soundscape`, the Environment's sound elements), what drifts and lights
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
