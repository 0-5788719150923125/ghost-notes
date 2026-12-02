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
| Pop-up book | the novel's + desk look, set, environment, popup | `PopupPart` 760, its engineer and tools in `desk/` |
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
| The Letter and the episode desk as definitions | 🟡 | each a definition of generic parts (`page`, `pen_gestures`, `pictures`, the sketch step); next `LetterPart`'s camera arc a generic part |
| What stays specific | - | the two script grammars, an episode's acts made the desk's actions, and the pop-up book's engineer and tools (`src/desk/`, 13 files) |
| Sound round a scene | ✅ | its kinds recipes (`data/sounds/environment.json`), each choosing a named primitive (`Synth.PLAYS` `place` rows) played on `BlockVoices` |
| One sound recipe | ⬜ | the designer's offline patches (`SoundEffects`) and the hands' contact sounds (`contact.py`, its materials `VerbLaws.SOUND_MATERIALS`) on `Synth`'s recipe schema |
| Music | ✅ | instruments, parts, patterns, progressions and sections rows (`Instruments.ROWS`, `SongParts`), the music host's synthesis named primitives they choose |
| How words are said | 🟡 | the acts are `data/delivery/acts.json`; next inflection's question and emphasis rules as rows, judged by ear |
| A table's waits and sounds | ✅ | the `work` part's (`WorkPart.waits`, `heard`): members say they are behind (`work_behind`), how far they are ready (`work_ready_to`) and bake on while paused (`work_reach`) - the physics, the bricks' record, the game; `WorkSounds` what the table's member brings (`work_heard`); the transport's key the part's `waits_as` |
| Writing at the table | ⬜ | the table's pen on `PenPart`'s plan, walking the whole way; the pad a prop |
| Dispatch's devices | ⬜ | their builders (place, faces, tint) by recipe; printed faces agents' ornaments once an ornament prints words |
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
