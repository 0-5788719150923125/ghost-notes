# Formats as data

**Status.** Being built (PLAN.md, "Round three"): every format is a definition in `data/formats/KEY.json`, assembled by
`Format.assemble` from the parts it names BY KEY (`FormatPart.PARTS`, docs/parts.md; `tests/formats/format_parts_check.gd`); Full
frame and Auto are definitions alone, and a format made of parts alone (a world, a set, an environment) stands and is seen - the
gate's fixture room; the rest still have a script (`Format.SCRIPTED`, by key in code, never in the definition) until they come apart.
Every 3D format's environment is its `environment` part; Studio's world and set are its `world` and `set` parts. Generic parts and
`Work` live in `world/`. Decided: the act engine is a generic `Work` that assumes no table, driven by data; table-only things are
Table's parts; agents will one day write definitions and keep them in the Dex, so a definition holds no path and every part's settings
are self-describing rows. For the author to judge: the Table component's name (below).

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
| Studio | its `set` part (roles and places, data) | `HandActs` verbs in the script's marks (`own_work`) | `Gesture`, `KeepOut`, `ThingTrack` | `ContactSounds` (contact.py) | the flip screen, the head camera, fur |
| Dispatch | `DispatchSet` (packed by outlines) | `DispatchScript` actions | its own, thing by thing (phones, the mug) | `DispatchSounds` | the terminal, radar, receiver, scope, SDR, censor, a nested show |
| Desk, Letter, Pop-up | `DeskLook`, `DeskRows` | `DeskScript`, `LetterScript`, an episode's writes | `Pen`, `Handwriting`, `PenPace` | - | ink, the pad, pop-up spreads |

Shared already: `Props`, `PropMakes` and `PropRig` (roles and makes), `Cameras` and `CameraFollow`, `EnvironmentRig`, `WordMatch`
and `ReadingFollower` (the words heard), `LiveDocument` (a card's change to a playing show), `SoundBed`, `SynthVoices`, `ShowAudit`.

Four columns repeat: every format builds a set, a vocabulary of acts, a way to move things and a way to hear them. Studio's acts
re-solve what Table's work engine already does as data (`Motions`: "an act is a few laws on a few parts, cued by the reading").

## The design

1. **A set** is things by role (`PropMakes` roles), each standing by its measured make, resting on or in another (`TableThings`'
   `on`), placed by data: a place per role, or a packing part where a format packs (`DispatchSet`'s packer, as a part).
2. **One act engine, `Work`** (`world/`), named for no format and assuming no table: the set's frame, each thing's support, named
   spots, the eye as a function of show time, hands as things and the spans acts fall in are all handed in as data. `Motions`' laws
   are the vocabulary: closed forms of time, written by agents, sanitized here. The human motions `Gesture` makes (reach, rub, taps,
   a held thing's drift) become laws (`strokes`, `taps`, `ring`); a law's contact is heard (contact.py's lanes from the same track).
   An act is a few laws on a few things, cued by the words, played into one track per thing (`ThingTrack`), kept clear of the eye and
   of one another (`KeepOut`), checked by `ShowAudit`. TableWork's generic half moves into Work; what only the table has
   (`TablePhysics`, paint, sheets, liquids, plumes, assembly, the game) are parts Table names, plugged into Work.
3. **A format is a definition**: its roles and places; the laws its agents may write, with their words; its cameras (`Cameras`
   rows) and follow; frames and `uses`; the Environment's inputs (regions, shafts); its card's rows (`SchemaForm` fields); and the
   parts it mounts, by key - never a path, so a part moves without touching a definition.
4. **What is truly a format's own stays a part** it names: the flip screen (a secondary view, registered so a render waits for it),
   the terminal, the scope, the pen's ink, liquids, paint.

## A format is a definition; the renderer is the parts

Every format is a JSON file, `data/formats/KEY.json` (`Format.REGISTRY` reads them): its label, blurb, frames, uses, follow and card
fields, and the parts it is made of, each with its settings. `Format.assemble` is the renderer: it builds the one `Format` and mounts
the parts, which read the show from it and answer the Director. A NEW FORMAT IS NEW VALUES - another set of roles and places, other
cameras, another act vocabulary, another page - and new behavior is a new GENERIC part, never a format's own code. Full frame and Auto
are already definitions made of nothing more than the plain `Format`.

The parts the formats come apart into (each named for what it does, none for a format):

| Part | What it is, as data | Who is made of it now |
| --- | --- | --- |
| a world (`world`) | the 3D world it is seen in: its root, background, ambient light, exposure and the eye (`WorldPart`), the stage's shadow settings | Studio, the fixture room |
| a set (`set`) | things by role (`PropMakes`), each a make, placed (a place each, or packed by outline), resting on one another (`SetPart.stand`: Studio's set is data) | Studio, Dispatch, the desk family, Table |
| work | `Work` playing acts written as laws over show time, cued by the words, kept clear of the eye | Table, Studio (moving), Dispatch, the desk's pen |
| cameras | `Cameras` rows and `CameraFollow`; a performed head (`HeadPlan`); attention to what is active | every room |
| the environment (`environment`) | `EnvironmentRig` with the set's regions and shafts as settings, a format's look handed in (`EnvironmentPart`) | Studio, Dispatch, the desk family |
| contact sound | what a motion's contact sounds like (`contact.py` lanes from Work's tracks) | Studio, Table's work sounds |
| a page | the words on a surface as they are said: typeset, handwritten, a web page, a pop-up spread; turned when full | book, notebook, tablet, Letter, the desk, pop-up |
| a screen | a second view shown on a thing's face (a lens, a terminal's text, a scope's trace), held until drawn (`ViewReady`) | Studio's flip screen, Dispatch's screens |
| scene panels | the Director's scenes drawn into panels of a page | comic |
| an actor | a person's footage played to the words | Likeness |

So a notebook on the Dispatch desk, or a studio round a different set of things, is a definition: the parts already exist. What only
one format has today (Dispatch's terminal, radar, scope; Studio's fur; Table's physics, paint and cards) becomes a part generic in
what it takes (a terminal is a screen of text panels fed by marks; fur is strands pressed by what touches them), so the next format
can name it too.

## The end state in code

One class, `Format`, built by `Format.make` from a definition - never a subclass per format. Each format is today a script that
extends it (the studio's definition, `DispatchFormat`, `TableFormat`, `BookFormat`...) and a class of rows for its card (`WorldRows`,
`DispatchRows`, `LetterRows`...); both are what a format is until it moves. A format has moved when its `XFormat` and its `XRows`
are deleted: what was truly its own is a part its definition names (`FlipScreen`, the head camera, `DispatchTerminal`, the scope,
the pen's ink, `TablePhysics`), and its card's rows are its definition's fields, drawn by `SchemaForm`. Once the last has moved, no
script extends `Format` (a `docs.py` rule) and the Format card draws every format the same way.

## Order

1. **Studio**: its verbs onto laws, its set onto a definition; its flip screen and head camera parts; the studio's definition and
   `WorldRows` deleted. Proved by the show audit and the studio gates.
2. **Dispatch**: its actions onto the engine, its packer a part.
3. **The desk family**: the pen's acts as laws (`write` and `point` are laws already).
4. **Table**: its parts come off TableWork onto Work - physics, paint, sheets, liquids, cards and the game - and TableWork goes.
5. **The reading formats** (book, notebook, tablet, comic, full, auto, likeness): definitions of page and follower parts.

## What keeps it

- A format's folder defines no laws, verbs, act parser or act scheduler (a `docs.py` rule, like `check_framework`'s).
- No script extends `Format` once the last format has moved; until then, a format's script holds only what is truly its own.
- The show audit runs on every format with a set, read off the registry, never a list.
