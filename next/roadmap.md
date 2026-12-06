# Ghost Notes Roadmap

Where Ghost Notes is going: each part's next steps, one line each (its note has the rest), then what crosses parts. What is built is
the auto-docs' (docs/). `python docs.py` keeps the open items above the closed ones.

## By part

- **A small core** (small_core.md) - the audit of cards, settings and things; one form on `data/types.json` done; next, things
  with facets in one store, every card a view of them hearing each change (the Upload, Episode, Pipeline and Props cards still poll), one library
  and one toolset.
- **Legacy scenes as data** (legacy_as_data.md) - the layer compositions declared, each played by `GhostScene` from its JSON;
  all of Group A and two of Group B declared; next, Group E on the cartoon's keys (C, D, F and G stay code: a port adds lines).
- **Formats as data** (formats_as_data.md, formats_matrix.md) - done; now things as data: the place sound's algorithms as
  primitives, the hands' sounds and music on the same recipes, inflection's rules as rows, the table's waits and pen, Dispatch's
  devices by recipe.
- **The docs** (docs.md) - the remaining pages as data, the line width check and formatter, guides, every header to its full shape.
- **The framework** (framework.md) - a GPU test over a whole Studio episode, Studio's sound bodies, a tool-and-card parity check;
  data checked as code (an unanswered question an error, every question a row, order written, the hot path typed).
- **Table** (cards.md, table_work.md, table_physics.md) - verbs that find their own geometry; one model of where a thing is; card
  state over show time; a portrait episode judged on a phone.
- **What is built** (assembly.md) - the first real model judged.
- **A game at the table** (tabletop.md) - the walking test episode judged by eye (motion, views, closes, travel, ink); running and knocked flat; inserts painted as their own pictures.
- **What is painted** (painted_surface.md) - the author's eye; work longer than its reading; the decorator naming operations.
- **The desk, the Letter and a lesson** (desk.md, letter.md) - a lesson watched; a real agent's sketches, voice and export; the set
  dresser's desk.
- **Dispatch** (dispatch.md) - the author's eye and ear on a real night; agents dressing the desk from a note.
- **Studio** (studio.md) - its next episode, by ear and eye: the slow brush, loudness against the voice, a piece, the head's path.
- **The reading formats** (reading_formats.md) - the pop-up's engineer on a real note; its case, gutter and hand-moved paper
  judged by eye (formats_matrix.md); the tablet's tabs and keyboard layers; the comic's inks, halftones and balloons (deferred).
- **Environment and camera** (environment.md) - the author's eye and ear on each element; on the Dispatch desk's long looks, a
  Sway at the table and the dice camera cut in.
- **Props, surfaces and the library** (library.md) - many props in one role at once; the setting's home; face programs; a first
  real Refine; whole materials and painted tiles; books standing on a shelf, their spines' words; one kept desk for Dispatch and the
  table show (a desk format plays one now); a first real "New prop…" and "New desk…" on a desk (an agent's design kept and set
  out), and a library prop's place on a desk judged by eye.
- **The note and its cards** (notes.md, refine.md, editing.md, storyboard.md) - the Pipeline and Pictures cards judged in the app
  (Stop and Generate on the title bar, where a long Generate scrolls, Flip, a first real Refine); the reading and Masking
  in the note's own panel; a song and a voice on one note; a show with no sound; a scene's look as data; keyframed property lanes;
  the note owning the clock, feeds and seed.
- **Sound** (music.md) - the chorus by ear; a song and a Voice card on one note; lyrics aligned by Whisper; notes on the Timeline;
  sound effects judged by ear.
- **Voices** (voice_engines.md, voice.md, delivery.md) - Manzanita by ear; delivery tuned by ear; the formant voice by ear.
- **The actor** (likeness.md) - the splat head's fit.
- **Cartoon** (cartoon.md) - the author's eye.
- **Animation** (animation_study.md) - paper dolls made on Generate and the rigged drawing retired; a doll's views and depth; a
  Pose Lab; shots as data (a shot mark); mouths by phoneme; eyes that look; more intents (at someone, at a thing, a look); a
  sleeve the hand comes out of; heads and bodies turned; scenes without the cast, other bodies; business an agent writes;
  stakes in the scene; things held in a hand as stand-in shapes, beside what is worn.
- **Upload** (upload.md) - TikTok on a real account; a playlist made from the card.
- **Shipping** (shipping.md) - a desktop build that runs everything; Steam; nothing from upstream until a week old; helpers in a
  sandbox; rendering in the cloud.
- **Computing faster** (compute.md) - measure a frame first.
- **Faster tests** (tests.md) - tiers, scenario sweeps cut to the least that holds, the rest of the pure tests as units, units on
  the data-driven cores.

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

- [ ] **Portrait beyond full frame**
      Single-page comic, book and notebook layouts, a portrait card table, and the scenes tuned for the tall frame.

- [ ] **The APK on a phone**
      The APK builds and the phone shell runs under `--handheld`; no device has run it (`scripts/build.sh --install android`).

- [ ] **The tablet on ReadingFollower**
      The tablet keeps its own copy of the reading follower; port it, gated by tablet_unit and tablet_camera_check.

- [ ] **Bedrock taking tools** (bedrock_tools.md)
      The writer's tool loop is built; next, whether Nova reads the pictures it is sent, then tools on the painter.

- [ ] **Delete the episodes' one-time move**
      `main._adopt_old_episodes` moves `user://tarot/` to `user://table/`; once it has run on the author's machine, it goes.

- [ ] **A description and tags for every note's upload**
      Only a table show gives its upload a description and tags; a reading or a song goes up with its title alone.

- [ ] **The same show in another key**
      Whether a song moved to another key should play the same show: a key shift rotates the chroma, and only a shift-invariant
      `HarmonicSignature` would hold it.

- [ ] **Things rest on what is under them** (resting.md)
      One rest holds for every placement (`Resting`): piles on the table, a thing moved onto another climbing it, nothing
      moved or carried through a surface. Left: a floor round the chair to pile things on, and the card table in the show audit.
