# Formats as data

**Status.** Designed, not built. Looked at: every format's own machinery (src/table, src/table_show, src/studio, src/dispatch,
src/desk, src/letter) and the shared parts they already use. For the author to judge: the Table component's name (below), the act
engine, and the order formats move in.

**The decision this proposes.** A format is a definition - data a registry row or file holds - assembled from shared parts, plus
the few parts that are truly its own. No format carries its own act engine, its own set builder or its own way of placing acts on
the words. A fix to motion, contact, rest or clearance is made once and reaches every format.

## One word: Format

What a note is shown in is its **Format**: a row of `Format.REGISTRY`, picked on the Format card, the word in everything a person
reads; the code keeps `Format` and the note block keeps `format:`, so no note's settings move (as the code stays `ghost` and the
workspace keeps `[cards]`).

For the author: "Table" is still two things - the component whose agents make episodes, and one of that component's formats
(Table, Desk, Studio). The component taking a name of its own ("Show" or "Episode") leaves "Table" naming only the format; its
code (`TableEpisode`, `TableProducer`, `ghost: table:`) need not change.

## What each format builds for itself

| Format | Its set | Its acts | Their motion | Their sound | Truly its own |
| --- | --- | --- | --- | --- | --- |
| Table | `Tables`, `TableThings` (`on`, `rest_on`), the set dresser | `Motions` laws, the puppeteer's `acts.json` | `TableWork`, `TablePhysics` | `WorkSounds` | liquids, grains, paint, cards, assembly, the diorama |
| Studio | `StudioSet` (roles and places) | `StudioActs` verbs in the script's marks (`own_work`) | `Gesture`, `KeepOut`, `ThingTrack` | `StudioSounds` (contact.py) | the flip screen, the head camera, fur |
| Dispatch | `DispatchSet` (packed by outlines) | `DispatchScript` actions | its own, thing by thing (phones, the mug) | `DispatchSounds` | the terminal, radar, receiver, scope, SDR, censor, a nested show |
| Desk, Letter, Pop-up | `DeskLook`, `DeskRows` | `DeskScript`, `LetterScript`, an episode's writes | `Pen`, `Handwriting`, `PenPace` | - | ink, the pad, pop-up spreads |

Shared already: `Props`, `PropMakes` and `PropRig` (roles and makes), `Cameras` and `CameraFollow`, `EnvironmentRig`, `WordMatch`
and `ReadingFollower` (the words heard), `LiveDocument` (a card's change to a playing show), `SoundBed`, `SynthVoices`, `ShowAudit`.

Four columns repeat: every format builds a set, a vocabulary of acts, a way to move things and a way to hear them. Studio's acts
re-solve what Table's work engine already does as data (`Motions`: "an act is a few laws on a few parts, cued by the reading").

## The design

1. **A set** is things by role (`PropMakes` roles), each standing by its measured make, resting on or in another (`TableThings`'
   `on`), placed by data: a place per role, or a packing part where a format packs (`DispatchSet`'s packer, as a part).
2. **One act engine.** `Motions`' laws are the vocabulary: closed forms of time, written by agents, sanitized here. The human
   motions `Gesture` makes (reach, rub, taps, a held thing's drift) become laws; a law's contact is heard (contact.py's lanes from
   the same track). An act is a few laws on a few things, cued by the words (`WordMatch`), played into one track per thing
   (`ThingTrack`), kept clear of the eye and of one another (`KeepOut`), checked by `ShowAudit`. `TableWork` becomes this engine,
   moved out of the table's own code; `TablePhysics` stays the table's part.
3. **A format is a definition**: its roles and places; the laws its agents may write, with their words; its cameras (`Cameras`
   rows) and follow; frames and `uses`; the Environment's inputs (regions, shafts); its card's rows (`SchemaForm` fields); and the
   parts it mounts, by path.
4. **What is truly a format's own stays a part** it names: the flip screen (a secondary view, registered so a render waits for it),
   the terminal, the scope, the pen's ink, liquids, paint.

## The end state in code

One class, `Format`, built by `Format.make` from a definition - never a subclass per format. Each format is today a script that
extends it (`StudioFormat`, `DispatchFormat`, `TableFormat`, `BookFormat`...) and a class of rows for its card (`StudioRows`,
`DispatchRows`, `LetterRows`...); both are what a format is until it moves. A format has moved when its `XFormat` and its `XRows`
are deleted: what was truly its own is a part its definition names (`StudioScreen`, the head camera, `DispatchTerminal`, the scope,
the pen's ink, `TablePhysics`), and its card's rows are its definition's fields, drawn by `SchemaForm`. Once the last has moved, no
script extends `Format` (a `docs.py` rule) and the Format card draws every format the same way.

## Order

1. **Studio**: its verbs onto laws, its set onto a definition; its flip screen and head camera parts; `StudioFormat` and
   `StudioRows` deleted. Proved by the show audit and the studio gates.
2. **Dispatch**: its actions onto the engine, its packer a part.
3. **The desk family**: the pen's acts as laws (`write` and `point` are laws already).
4. **Table**: the engine is its own work engine, so the table moves least - it keeps physics, paint, cards and the game as parts.

## What keeps it

- A format's folder defines no laws, verbs, act parser or act scheduler (a `docs.py` rule, like `check_framework`'s).
- No script extends `Format` once the last format has moved; until then, a format's script holds only what is truly its own.
- The show audit runs on every format with a set, read off the registry, never a list.
