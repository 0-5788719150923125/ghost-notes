# Ghost Notes Roadmap

Where Ghost Notes is going: each part's next steps, one line each (where a part's work is under way, its note has the rest),
then what crosses parts. What is built is the auto-docs' (docs/). `python docs.py` keeps the open items above the closed ones.

## By part

- **A small core** (small_core.md) - mostly built; left: Environment, Props and Pictures as views of things; the autosave and
  the Props card on `Things.changed`; the props on `KeptShelf`; the toolset's `kinds`, `add`, `remove`, `keep` and `version`;
  `world/`'s devices as kinds; a cartoon as channels.
- **Bespoke code into artifacts** (bespoke.md, by migration.md's steps) - upstream keeps engines and primitives; a table, a
  deck, a desk, a radar is an artifact an agent or a person writes, kept in the Dex or shipped in `data/`.
  `src/legacy/` is gone, `world/` is named for what it does, and agents are apart from the framework (consolidation.md, done:
  its reports' "Left").
- **Laws, hooks and primitives** (procedures.md) - decided: an artifact is rows, a law (ordered named terms of `Formula`),
  a hook (a checked shader body, `Ornaments`) and a primitive's key, and nothing else is run for one; to build: laws for
  a group and stepped, hooks for a face and a sheet's bend; open: how the table show's makers are made.
- **Typed data** (typed_data.md) - the shapes passed around most as typed records, checked once where they enter: acts, the
  work's and the solver's entries, a rigid body, a prop's parts, the sim's bodies, the painter's skins and tools, the sticker
  book's pages, a light's rig and a liquid and its streams are records; next: a kept prop's handle as a record (a record
  reads no faster than a key: a frame's time is in its calls, `scripts/profile.py`).
- **Formats as data** (formats_as_data.md) - done; left: the hot path's last 33 functions, Dispatch's camera spots and device
  builders as data, Studio's keep-out volumes and tracks on `Work`'s channels, one drawing of ink for the table and the desk.
- **The docs** (docs.md) - the remaining pages as data, guides, every header to its full shape.
- **Reflections and contact shade** - every world mirrors a room or a sky and shades where things meet (`WorldPart`'s `mirrored` and
  `contact`); to judge by eye: each format's `least` and `depth`; open: a lens's depth of field over Dispatch and Studio, focused
  where the camera looks; screen-space reflections, untried.
- **The framework** - a GPU test over a whole Studio episode and the whole `--gpu` suite run again; Studio's sound bodies as
  data; its frame intervals measured, cold and warm.
- **Table** - verbs that find their own geometry (the `roll` and `present` laws, the puppeteer's `trace`); one model of where a
  thing is, the physics its only answer; a faster bake (islands); `flip` in the plan and pick-a-pile episodes; a card reading
  judged at 9:16; a rigid body that floats.
- **What is built** - the first real model judged; the set dresser told how much a tub holds; a chunk joined until it lands;
  the jigsaw on the assembly.
- **A game at the table** (tabletop.md) - the walking test episode judged by eye (motion, views, closes, travel, ink); running
  and knocked flat; inserts painted as their own pictures.
- **What is painted** - the author's eye on the painter (`hosts/paint/painter.py`) in a new episode: its streaks, stones, glitter
  and gloss; the finest hairs of a crack, lips modeled in more than one amber; a mist in a layered episode; work no longer than its
  words; one plan and one canvas everywhere; the host's sponge matching the table's.
- **The desk, the Letter and a lesson** - a lesson watched; the producer choosing the format among those a note allows; the set
  dresser dressing the desk (`DressedTop.dress`); the Letter's sketches paced by `PenPace`; instruments beside the pad.
- **Dispatch** - the author's eye and ear on a real night; agents dressing the desk from a note's `desk:` block; an imported
  clip's sound heard from its screen.
- **Studio** (studio.md) - its next episode, by ear and eye: the slow brush, loudness against the voice, a piece, the head's
  path, things the plan adds to the room.
- **Look** - its options are entries, shared by every episode or overriding one (`FacetList`). To judge: which looks belong
  together as one entry.
- **Camera profiles** - tilt-shift and macro (`CameraProfile`). To judge: how soft each is at the most, and how wide its sharp
  band. Next: other lenses, each rows in `data/facets/profile.json` and its numbers.
- **Copies** (copies.md) - a note's words are its copies: its own and the markdown files beside it, each read as a script, a
  brief, a corpus or notes; a corpus said by a crowd, a distribution of voices drawn for each episode (`Crowd`, `Chorus`,
  `ChorusBank`, `ChorusBed`), a city's episode writing its own crowd (the step Crowd), heard as the
  Distributions card sets it (`DistributionsCard`, `CrowdCard`, `CrowdMix`: Level, Spread, Duck, a level per tier, which crowd, Roll), some of it walking by or coming and going
  (`CrowdMoves`), a corpus said by the episode's crowd among its lines; next, the crowd by ear, heard from where it stands,
  chapters.
- **True size** (true_size.md) - places and what is in the air are stored as they truly are, a prop says how much one of its centimeters is, and all are shown in the unit that suits them; left: agents' words for tabletops, a tabletop's own lengths, and places within places.
- **City** (distributions.md) - many of a few props placed by layouts and laws, drawn by instancing, circled from above
  (`data/formats/city.json`, `DistributedPart`, `CirclingPart`), heard in a field of sounds (`SoundField`), seen through its air
  and standing on its land (`AirField`, `Landform`, fog in layers `FogLayers`), seen in turns (overhead, a district, a street:
  `Cameras.turns_at`, the overhead easing in and coming down), lit as the Environment says (`CityLights`: each member's glow,
  flicker, windows, beams); its second episode a village in a
  world of tiles (`Tiles`, `TieredProps`, `SkyField`, `ColorSets`), both judged by eye and ear; its third, "Learning Fields Hypothesis", a world on a
  ribbon with another seen through its back (`Ribbon`, `ThroughPart`), its stretches each with a weather (`Climes`: rain, wind and storms next, as weather is where the shows are going); what goes on in a place over and over is its Routines
  card's (`Routines`, data/routines/); six more places drawn and unjudged, one of them in another's place (`SharedPlace`); then `path`, light that spills,
  windows of a member's own, and a place through time - broken, held still, run back, grown again (place_through_time.md).
- **One Day** (one_day.md) - an idea: a series rolled from the date by rules alone, rendered and published by the build, and the same
  rolls played live as a game everyone is in together; first, whether a build machine can draw a place at all.
- **Study** - a reference work read by reference, its book on the Letter's desk (`data/formats/study.json`, `PassagesPart`,
  `TopPart`, `LaidBookPart`): an episode judged by eye (the things a plan brings standing round the book, the wide and close framings,
  the block's thickness and its section - the gutter, a thick book open near an end (`BoundSection`) - the leaves going over
  to a passage far off and the tabs on the pages opened (`LeafLeap`, `LeafTabs`), an underline landing,
  the desk under each light); a sentence
  past some length said in pieces, so a reading whose first sentence is long starts as soon as any other (`ReadingPlan.cut`);
  the whole-scene Refine (the Props card's top, `SceneTools`) run by a real designer and judged: a desk of dozens of things
  placed, added and taken off by asking, and the things lit where they stand (the lamp's pool is the book's);
  the designer's look through the show's camera at a moment it jumps the paused video to (`SetSeen._eyes`) run in the app:
  with a finished take, and with a reading still streamed (it speaks again from that sentence);
  a spread thing's place kept as where it stands, never as a move from its drawn spot (an earlier thing refined to another
  size redraws the spots after it, and each place moves with its spot);
  the desk's lamp stood on the desk (`DressedTop.lamp_stand` stands its base past the edge on some desks, out of the shot);
  a thing the plan's words place stood there at Generate (things find clear spots by size, `StoodOn.spread`; only a refine reads
  where words put one); what a format tells its producer of
  planning its work (a study's references by book: a show's own brief says it now);
  a section typeset off the app's thread and a riffle of leaves between two far passages (the pages
  change at once now); the closed cover's spine as thick as the block; the source as a note's own setting; an agent tool
  that looks a passage up; a center column of cross-references, margin notes and tabs.
- **Seeded worlds** (seeded_worlds.md) - a whole world from a number and no agent, and a new one filmed by every CI run: the
  safe ranges (`data/safe/`) set by looking at many towns and gardens, more parts to make them of, music from the same number; a code that carries what a hand changed; two worlds blended, a city on a table first ("Worlds blended");
  the whole episode from the number - its shots, cuts and music - and what is missing drawn in its place ("Whole episodes from a number"); every
  value a card holds shown, grayed where it is not a person's to set, and what an agent was told one click away.
- **The reading formats** - the pop-up's engineer on a real note, a whole reading exported, and what it built judged by eye
  (formats_as_data.md); the tablet's tabs, forward button and keyboard layers; the comic's inks, halftones and balloons
  (deferred).
- **Environment and camera** - the author's eye and ear on each element; a roll held to a range a person sets; an agent
  choosing the environment from the brief; Export and Import of a kept element; a table's flames as a desk's; a Sway at the
  table and the dice camera cut in.
- **Props, surfaces and the library** - many props in one role at once; books standing on a shelf; face programs for the
  Dispatch screens; Dispatch's chair and monitor arm as props; one kept desk for every desk; a first real "New prop…" and "New
  desk…" judged by eye.
- **The note and its cards** - the note owning the clock, feeds and seed; the reading and Masking as cards on the note's own
  panel; a song and a voice on one note; a show with no sound; keyframed property lanes; a numeric control modulated by a
  feed; the other agents reading the Direction too (the sketcher, the painter, the upload); a change on the set seen without
  the table standing again (a move is; the table's own properties and a thing an act names are not), and a table built aside
  while the last one still shows; the frame a video is made in picked where it is exported, the Format card's
  Frame gone (what it is watched in is the View card's).
- **What a note makes** (pipeline_home.md) - listed by role on the Agents panel, Generate at its foot, the Builder's made with
  no press; left: the Script's lock on the Contents card, and agent steps made by themselves under a budget.
- **History and backup** (history.md) - built: every save kept in a git repository of the app's own, its diff, put back and
  backed up; left: old history thinned by age, a thing's history in the window, what an agent was asked beside what it changed.
- **Writing and print** (books.md) - built: a book of the chapters beside a note, its covers, pages and ebook, and a paper of
  the note's own words, a Word file and a PDF in a style of its own; next: the writer reading across chapters, a book heard,
  footnotes, tables and pictures in a paper.
- **Sound** - a stream heard in the crowd by ear (`MediaFeed`, `PlacedSound`: its level, its place, its duck), its words heard by
  Whisper for the voices reveal (`MediaFeed.hear`, `Subtitles` `voices`), judged in a video; the chorus by
  ear, as a cast of singers; lyrics aligned by Whisper; a piano roll on the Timeline; a key's mode;
  the band by ear; sound effects judged by ear; a song composed for the episode (`SongDesign`) untried with a real Composer, and
  heard only as its settings worked out, never its mix.
- **Video** - the Video card and a web address on a desk's screen (`FilmOver`, `FilmFiles`, `ScreenFilm`) judged by eye in a real
  episode; a video's words heard as a stream's are (`MediaFeed.hear`); one placed in a part of the frame rather than all of it.
- **Voices** - Manzanita by ear; delivery tuned by ear, with `{breath}`, `{sigh}` and `{um}` between words and the `energy`,
  `creak` and `smile` axes; varied sentence ends; the whisper revisited; the formant voice by ear; an actor's voice given to a line they never
  said (`VoiceConvert`), judged by ear in a finished video.
- **The actor** - the splat head's fit; more of their videos; a likeness exported and watched; a disclosure line on the title
  card.
- **Cartoon** - the author's eye; more drawings on a model sheet; puppets kept in the Dex; one drawing of a character for the
  puppets and the sticker book.
- **Animation** (animation_study.md) - held paintings, built: waist-up singles a frame apart, the camera cutting and
  travelling, the place in parallax, hair and cloth in the set's air, a bank that grows by need; next: the demo judged, which
  way a drawing faces, one scene of the pilot, the head apart, two sets of mouths, the same in the Animation format.
- **Small agents** (small_agents.md) - built, unjudged: low-poly agents on the Agents card like Props, rolled and refined,
  flying chained routines (`Flights`); the City's dragons are the first; walking and a second maker next.
- **Knowing the camera** - a row turns its front to a way's eye (`faces`) and a figure its head to an eye come near (`notices`); open:
  a face that changes as it is looked at (a glance, a held look, a look away), each character's own, in the cartoon as in a city.
- **3D characters** (figures_3d.md, figure_modeling.md) - put away and kept: the tools stay, their entry points hidden behind
  `FigureLibrary.offered()`; no new work until held paintings are judged.
- **Upload** - TikTok's own page filled for the author (`tiktok_page.gd`), tried on a stand-in and its login alone: to be tried on the real upload page, signed in; a playlist made from the card; YouTube by its own pages as TikTok is, if a dub and its subtitles are to go up by themselves (its API takes no second audio track). The steps that make a Google client (`GoogleSetup`) to be tried against Google's real
  pages, above all whether Personal mode lets YouTube's scopes through.
- **Pages of the story** - an idea: made-up sites under made-up endings, opened in ghost's browser as part of a show. A small server
  on this machine answers for them, on a profile of its own with no sign-in in it; each site an invention, never a likeness of a real one.
- **Streaming and V-tubing** (streaming.md) - ideas: the stage out to OBS, a camera keyed over a scene, scenes as loopable
  backgrounds, a tracked avatar, an AI avatar talking with a chat.
- **Shipping** (shipping.md) - a desktop build that runs everything; Steam; nothing from upstream until a week old; helpers in a
  sandbox; rendering in the cloud.
- **A window that never stops** (two_processes.md) - the show, its sound and its building in a process of their own, the panels in
  the window's, speaking by events and pictures: built (`StageFront`, `StageMain`); next what still holds the window up, then the switch off.
- **Computing faster** (compute.md) - measure a frame first; a kept stage whose result comes out the same leaves what reads it as it
  stands (`KeptStages` keys a stage by how those it reads were written, so a row said another way remakes all laid round it; next what draws the copies, most of
  a city's making, `Heaved` and `Rounded` first; what a frame costs the graphics card at the far end of a long pull out).
- **A recording as a speaker** - a Sound cut into clips, each with its place in the script and its words shown, one episode's own;
  the Voice card lists such recordings (`SoundCard.voices`).
- **Faster tests** (tests.md) - the long sweeps cut to the least that holds, the impure mid-size tests as units, a lower floor
  for the test cache.
- **Symbolic rules, and tests nobody waits for** (symbolic.md) - a report: a rule's limits as laws, taste kept as prose; stale tests run in the
  background on a frozen copy, passes kept by content.
- **Legible code** (legibility.md) - tests for a script, `docs.py --who`, a headless profiler and CLAUDE.md as a map built;
  next: `dist/` out of the editor's scan and Godot's language server tried, shapes typed at their producer, `world/` split,
  lifecycles as states.

## Across parts

- [ ] **Windows and macOS, for real**
      Neither has run Ghost Notes yet.

- [ ] **Diff notes**
      A copy of a note that stores only its differences from its base.

- [ ] **One queue for every agent job**
      `Illustrations` still pumps its own jobs beside `AgentJobs`.

- [ ] **One renderer**
      The remaining 2D scenes onto `Scene3D`, every scene under one set of camera and light controls.

- [ ] **Bounce light, by eye**
      The Graphics menu's Bounce light stays off until judged; the AgX tonemapper's preset may want tuning.

- [ ] **Tools for every agent**
      A painter checked by a vision pass, a reader's `check_passage`, a producer reading any earlier episode.

- [ ] **Bedrock taking tools**
      The writer's tool loop is built; next, whether Nova reads the pictures it is sent, then tools on the painter.

- [ ] **Portrait beyond full frame**
      Single-page comic, book and notebook layouts, a portrait card table, and the scenes tuned for the tall frame.

- [ ] **The APK on a phone**
      The APK builds and the phone shell runs under `--handheld`; no device has run it (`scripts/build.sh --install android`).

- [ ] **The tablet on ReadingFollower**
      The tablet keeps its own copy of the reading follower; port it, gated by tablet_unit and tablet_camera_check.

- [ ] **Delete the episodes' one-time move**
      `main._adopt_old_episodes` moves `user://tarot/` to `user://table/`; once it has run on the author's machine, it goes.

- [ ] **A description and tags for every note's upload**
      Only a table show gives its upload a description and tags; a reading or a song goes up with its title alone.

- [ ] **One repository, every platform**
      A phone is joined to the desktop's repository; to try on a device, then a second desktop and a browser ([sync.md](sync.md)).

- [ ] **The same show in another key**
      Whether a song moved to another key should play the same show: a key shift rotates the chroma, and only a shift-invariant
      `HarmonicSignature` would hold it.

- [ ] **Things rest on what is under them**
      One rest holds for every placement (`Resting`): piles on the table, a thing moved onto another climbing it, nothing
      moved or carried through a surface. Left: a floor round the chair to pile things on, and the card table in the show audit.

- [ ] **Marks offered by what a note has, never by a mode**
      `ScriptMarks` `modes` still lists each mark by panel mode: a tablet's, a letter's, a desk's and a picture's marks are
      offered by what the note's format is made of, and each works wherever its part is. Every pronunciation mark is offered
      wherever words are spoken; a song's inline one (`[K AE T]`) is not read by `Lyrics` yet.
