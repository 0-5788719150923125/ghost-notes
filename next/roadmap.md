# Ghost Notes Roadmap

Tracked work for Ghost Notes, from the notes refactor's next steps to the long arc. `python docs.py` keeps the open items above the closed ones.

---

- [ ] **Presets per song**
      Definition, behavior and lifecycle presets per song, config-driven.

- [ ] **One queue for every agent job**
      `Illustrations` still pumps its own jobs beside `AgentJobs`.

- [ ] **Photoreal stone**
      Texture, roughness and height relief for `rocks`, to pair with the wireframe reveal.

- [ ] **More procedural geometry**
      Extend `warp` and `facet` toward terrain, trees and crystals for the 3D world.

- [ ] **Better beat tracking**
      Stronger beat, onset and tempo tracking, and exits that snap to bars rather than beats.

- [ ] **More Swarm rules**
      Pheromone trails, reaction-diffusion, predator-prey, and abstract many-item scenes beyond the city.

- [ ] **Diff notes**
      A copy of a note that stores only its differences from its base. Decided with the notes refactor; not built.

- [ ] **Light crossing terrain**
      A moving light sweeping a landscape and casting traveling shadows - true occlusion under `Lens3D`.

- [ ] **Surroundings round a table**
      A place painted round the whole table, window by window from a layout, cast back onto its blockout (next/surroundings.md).

- [ ] **A new playlist from the YouTube card**
      The card picks one of the channel's playlists; making one there (`playlists.insert`, 50 units of quota) is not built.

- [ ] **Formats as data**
      One act engine, one set, a format a definition of shared parts plus its own (next/formats_as_data.md); "Format" in every word a person reads.

- [ ] **The tablet on ReadingFollower**
      The tablet carries its own copy of the reading follower the tarot table shares; port it, gated by tablet_check and tablet_camera_check.

- [ ] **One renderer**
      Move the remaining 2D scenes onto `Scene3D` and drive every scene through one modulation surface, so any scene renders under one set of camera and light controls.

- [ ] **A description and tags for every note's upload**
      Only Cards gives its uploads a description and tags (the show's, on the YouTube card); a reading or a song goes up with its title alone.

- [ ] **The tablet, continued**
      Switching between open tabs and a forward button, a visible finger instead of a touch dot, and the keyboard's number and shift layers. See [tablet.md](tablet.md).

- [ ] **Delete the episodes' one-time move**
      `main._adopt_old_episodes` moves `user://tarot/` to `user://table/` at the first launch after the rename. Once it has run on the author's machine, it goes.

- [ ] **The comic book, later**
      Ink and halftone looks over the panels, speech balloons carrying the narration, and a page that bends as it turns. Deferred on purpose; see [media.md](media.md), "Deferred".

- [ ] **The dispatch desk, watched and heard**
      Built (next/dispatch.md); the author's eye and ear, a real voice and an export, the pictures painted, and agents dressing the desk from a note's `desk:` block.

- [ ] **Windows and macOS, for real**
      Ghost Notes is developed on Linux. Nothing needs a Unix shell, and the Windows launcher was checked under PowerShell 7 on Linux, but neither Windows nor macOS has run it.

- [ ] **Spectral determinism, phase 2**
      A perceptual fingerprint that survives a re-encode, so like-sounding audio maps to the same imagery. The seed is the exact file's today; `Echo` already keeps a manual session aligned to its content.

- [ ] **Terrain and city specs**
      Texture as modulation everywhere (`Field` beyond terrain), erosion and rivers, vegetation by slope and mask, roads and districts along low-curvature contours, Gouraud shading under a moving sun, and weather composed onto terrain.

- [ ] **A game played at the table**
      First build: a fantasy roleplaying show, no code naming any game; a game master agent who must ask player agents, real dice, voices over each other, a map and paper figures. To judge by ear and eye: see [tabletop.md](tabletop.md).

- [ ] **The APK on a phone**
      The phone shell runs on the desktop under `--handheld` and the APK builds; no device has run it yet. `scripts/build.sh --install android` puts it on a connected phone: the list, a note made, edited and kept across restarts, and nothing downloaded.

- [ ] **The synthesized voice: the room, landmarks, the actor**
      Voice.md's open rungs: room acoustics, a murmuring crowd and the air between voice and listener, all carried in the genome; landmark labels within a reading; and the voice as a Cast kind, so a storyboard speaks. See [voice.md](voice.md).

- [ ] **Sound effects from their words**
      Built: a `sound:` mark's description written as a synth patch by a sound designer agent who renders and hears it, an entry on the Sound card with Refine… and versions, kept in the Library, played by the desk. Open: the first sounds judged by ear (next/sound_effects.md).

- [ ] **Rendering in the cloud**
      An export takes about 9x the video's length on this PC (6.5 fps at 2880x1620). Cut into time spans rendered at once on spot GPU instances and stitched, a 30-minute video could take about 20 minutes on ten machines for about $1.50. Asked 2026-10-30; nothing built. See [cloud_render.md](cloud_render.md).

- [ ] **A week behind the edge, and helpers in a sandbox**
      Take nothing from upstream until it is seven days old (no pins), and run every helper program in a sandbox that is on by default, asked about once if it fails, with a checkbox on the Setup panel - not Docker. Decided 2026-10-26, waiting. See [supply_chain.md](supply_chain.md).

- [ ] **Portrait beyond full frame**
      Full frame shows and exports at 9:16 (step 10). Open: `cloth` and `two_eyes` tuned for the tall frame (cloth leaves most of it empty, two_eyes sits against its edges), the tablet's distances, the tarot's 16:9 values, and single-page comic, book and notebook layouts and a portrait tarot table - each design work of its own.

- [ ] **A desktop build that runs everything**
      An exported build cannot yet run the Python hosts, relaunch itself to render, or write into `res://`, and the Steam list is open: URL import left out of a store build, the export's excludes, a GPL FFmpeg on Linux, the Assistant stripped, third-party notices. See [binary_export_and_steam.md](binary_export_and_steam.md).

- [ ] **A game's pictures as a sticker book**
      Built 2026-11-24: each set painted once, each character once and then in poses, cut off a flat ground and stuck on; the camera framing the cast on the set, gliding between pages on one set and wiping to another; kept in the library and the Dex. Open: the first episode painted this way, judged ([sticker_book.md](sticker_book.md)).

- [ ] **A table show in portrait**
      Built 2026-11-23: a game at 9:16 for TikTok, its lens the frame's short side, each shot keeping a landscape frame's top edge, pages painted 2:3 (a landscape page goes stale and is painted again), the table still dressed for 16:9. Open: the first portrait episode exported and judged on a phone, and a card reading at 9:16 ([portrait.md](portrait.md)).

- [ ] **A composed Sound, by ear, then a chorus**
      Built: Song became Sound - a file, or a song composed from seeded parts with the note's words sung by Kokoro on a reference's tune or one made for them (next/music.md). Open: ERROR ME FOUND judged by ear; a chorus of voices; lyrics aligned to the reference by Whisper; notes edited on the Timeline; MIDI and stems out; a Sound played from another note.

- [ ] **Bounce light, by eye**
      The Graphics panel's Bounce light (screen-space indirect light, `Graphics.dress`) is off until judged (true-tarot 279427: subtle at strength 1, 2.5 ms a frame). The tonemapper is a choice on the Look card since 2026-11-06 (`Tonemaps`: Filmic the default, AgX and ACES at the presets the user was shown, three adjustments kept for each); the user preferred AgX there, and its preset may want tuning per set once watched.

- [ ] **Delivery at every scope**
      Built, waiting on the author's ear: one vocabulary of ways to say words - 126 deliveries, 17 word acts, shapes and ramps, any with a degree - written on words (`[words]{terms}`) or over a stretch (`<!-- delivery: -->`), changing inside a sentence through Kokoro's per-token durations, pitch curve and style rows. Open: sounds between words (`{sigh}`), the editor's palette, tuning by ear. See [delivery.md](delivery.md).

- [ ] **Cards, generalized**
      Built: the rename (Cards), the table's verbs as one registry, positions as data, a dealer's tools and the reader's guard (step 9). Open: card state over show time; decks and faces read from the show's guide (the rules are every show's since 2026-10-08 - a tarot show is its brief; the card's size and face are still the tarot's); a dealer run by a real agent (the tools exist, and no episode step calls them yet); pick-a-pile episodes.

- [ ] **The Environment: what is round a scene**
      Built: one card for a scene's light (six presets, moonlight and no light among them), brightness, drawn light shafts, what drifts in the air, what is heard and each lit thing's share; the desk and the Dispatch desk read it, the desk's mood is its light. Open: the user's eye and ear on each; a table show's set and the seeded show reading it; an agent choosing one from the brief. See [environment.md](environment.md).

- [ ] **One desk, continued**
      Built: one pen, one ink and one hand for the desk and the table; a table show's episode played at the Letter's desk (`EpisodeDesk`), its rows the Letter's (`DeskRows`). Open: the producer choosing an episode's format among the formats the note allows; telling the producer and the puppeteer that a desk shows only writes, points and strikes; one way to draw ink for the Letter's page and a table's sheet; the GPU gates run over it. See [desk.md](desk.md), "Open".

- [ ] **A show edited by hand, and by agents**
      Planned and built, waiting on the author's eye. Every step kept, never deleted; one Timeline for every show, docked with one inspector (acts, tracks, cues, a thing on the table and its parts, the table from above) and Undo; a click on the stage picks; the voice's take kept and played as a file; a layer of a painting laid again alone (run on 732687). Open: a change on the set seen without a stand, and smaller items. See [editing.md](editing.md).

- [ ] **The storyboard's editor, continued**
      Built: a note keeps its own storyboard and edits it in a dock under the show - a strip of entries, a stage entry's lanes, rows built from the fields' tables, undo, a YAML source view, and the seeded show written down as a first draft. Open: the author's own pass over it; a `layers` scene so a scene's look is data too; a storyboard that conducts itself with no sound; keyframed property lanes; a transition as a timeline item. See [storyboard.md](storyboard.md).

- [ ] **The scene-spec pipeline**
      The north star, "cattle, not pets": a declarative spec that samples a configuration of geometry families, modifiers, materials, motion and lighting and composes them, so lifelike scenes come from integrating many sampled domains rather than from code written per scene. `rocks` and `bloom` sample small specs already, and the storyboard `stage` spec is the same idea for choreography; next is pushing the spec down into the bodies' own geometry and material numbers, the `eye`'s hand-tuned constants first. Every tunable constant is a candidate for sampling.

- [ ] **The card table's light, in real episodes**
      Built: the set dresser lights its table (`Lights`) - a sky, a sun or the moon and what it falls through (a window, blinds, a lattice, leaves, an awning, a parasol...), clouds passing over the sun, birds' shadows, lamps out of the shot - and watches what moves in it. Open: the first real set dresser run with it (how it reads the plan's light and the room's painting, and how many of its 40 pictures the light takes); a screen for a lamp at night (a street lamp through a window's bars); rain on a window; water's caustics. See [cards.md](cards.md), "THE LIGHT".

- [ ] **Verbs over geometry at the table**
      Audited ([framework_audit.md](framework_audit.md)): the bugs were the framework's, not the agent's, and the world is the table's now (dormant bodies, one table a puppeteer session, holds only across a pause, reports by part, a live frame posing only what changes, the viewer buffering while paused). Open: verbs that find their own geometry (`stir`, `grind`, `put`, `snap`) as `pour` and `dip` do; each verb's intent judged against the bake, as a pour's is; `check`'s plan poses folded into the physics' report; the bake's own cost (islands, a coarser step for settling).

- [ ] **Working props: one kind of prop**
      Built: faces, lights and the `follow` law in the prop language, `PropRig` playing any make, every thing the Dispatch desk works a role whose own make is shipped in `data/props/` (swappable, kept, refined), the refiner told the working parts, a Letter desk's things refined into versions. Open: the user's eye on the desk drawn by Props and a first real Refine of the terminal; face programs any face can name (a terminal kept and set on a table running); a Letter desk's card words and the dog tag's name as faces; the chair, the desk and the satellite's arm as props. See [working_props.md](working_props.md).

- [ ] **A lesson at the table (Proof, as a table show)**
      Built as the Proof component; since 2026-11-11 a brief the Table plays (`~/repos/rift/animations/theorem-grooving.md`), on primitives any show can use: work a computer checks (a plan's `problem`, the `solve` step with Lean and sandboxed Python), math on a page (`write`'s `tex` and `draw`, a sheet filled a line at a time), a pen seen writing it (`with`) and pointing at what is talked about (`point`); two voices, Pen teaching and Ink asking. Its format is the desk. Open: a first lesson made and watched at the desk; the instruments (a calculator, a tablet with real pages); live. See [proof.md](proof.md).

- [ ] **A table's slow frames: what they wait for**
      A table costs the graphics card 6 ms a frame at the viewer's 1920 x 1080 and the app's thread 5, yet the log has its frames 25 ms apart, and the stage governor made hitching of that (185 changes of level in a session). Done 2026-11-11: the governor reads the app's thread alone (`StageGovernor`) and says once when frames are slow for another reason; the Graphics menu has a Resolution (1080p as it always drew). Open: what was waited for - the card shared with a training run or an export, or the processor with the live voice; the log's `ghost: frames are ... apart` line says which next time. See [table_playback_investigation.md](table_playback_investigation.md).

- [ ] **Tools for every agent**
      Only Claude takes Ghost Notes' tools (`AgentTools`), and only the set dresser uses them. Proposed: a painter checked by a vision pass and repainted with notes, a reader's `check_passage`, a producer that can read any earlier episode whole, and Bedrock as a tool-taking writer. Grok and Codex take them since 2026-10-09 (Codex with its token in its environment, sent as a bearer) (`TextGen.Grok`; a real set dresser run built, looked at and fixed a seven-thing table over 32 calls and 27 pictures, stopped by the machine's memory before `submit`): what is open is a whole run to `submit`, and its pace - at Grok's default high effort it thought ~11 minutes before its first call. See [cards.md](cards.md), "Not built yet".

- [ ] **Computing faster**
      Threads, the GPU and tiny networks. A show is a pure function of seed and time, so only simulation is truly sequential; first measure where a frame goes, then move exact functions to shaders, bake by islands, and run the particle solver in its paper's parallel form. Tiny networks last, for one expensive shader function; parareal with a learned coarse step for the bake. Asked 2026-11-06; nothing built. See [compute.md](compute.md). C# asked 2026-11-10 and measured ([csharp.md](csharp.md)): 13 of 55 scenes cost more than a 60 fps frame in script alone, one loop compiled runs about a hundred times faster, and it is a few kernels, never most of the code - `Terrain` on the GPU first, then a C# spike on one simulation kernel.

- [ ] **Let the note own the show**
      Built: one kind of note, the panel that runs it derived from its components, slots for what a note has one of, a derived "+" and a detach on every panel, and one path that puts a song's show and a reading's up. Built: the Voice is a card `NoteCards` makes from the `voice` row (`VoiceCard`). Built: Synthesis is no workspace of its own - the formant voice is one the Voice card picks, its fishing game the Lab's. Open: Masking is still a panel of its own, a song and a voice on one note, the note holding the clock, the feeds between its components, its moments, places and seed; one window - the note's text while writing, its stage while playing - and a card of the note's own. See [notes.md](notes.md), "Composition, not templates", and [storyboard.md](storyboard.md).

- [ ] **Model the physical sciences**
      The long arc: grow the primitive kit until the catalog spans the natural world, alone or in combination. Open, by domain: weather (wind streaks, hail, heat shimmer, a lightning storm); light (a moving light casting real shadows, day and night, god rays, caustics, refraction); crystals (mineral lattices, accretion); geology (erosion, rivers, plate motion, volcanoes); structures (bridges, lattices, ruins, roads); botany (vines, flowers, undergrowth); fluids (smoke, whirlpools); the sky (n-body systems, rings, galaxies, comets); mechanics (springs and chains, harmonographs, explosions); biology (cells, reaction-diffusion, predator-prey, ant trails, slime molds); fields (EM and gravitational, interference); chemistry (molecules, crystallization, phase changes, combustion).

- [ ] **The neural voice steered through its duration plan**
      Begun: `dur_scale` patched in beside `rest_floor`, `*italic*` and `**bold**` spoken as stress, the clipped opening vowel floored, and both pitch moves band-limited and played back in the host. Open: rests rendered instead of spliced, final lengthening on the last words, `dur_cap`, a pitch accent on a stressed word, then a Kokoro-82M prototype whose decoder takes an F0 curve - its inference trial built 2026-10-25 (`hosts/voice/backends/kokoro.py`, every voice card can pick it; F0 not yet an input, no fine-tuning); its readers blended into new voices 2026-11-11 (the Voice card's Lab…: ticks, Test at its top), heard: Max the favorite; shaped across each paragraph in the Lab (shares, breath, push, noise), moving word by word through a graph made to take a style a token, 2026-11-12. See [voice_engines.md](voice_engines.md), "Kokoro" and "Blending Kokoro voices".

- [ ] **Likeness: an actor's face and voice**
      Built, for an ASMR creator (Ephemeral Rift) who asked for his likeness to read his book's chapters; generative video and a splat avatar's five-project stack were ruled out ("dependency hell"). A suite, after the book's pattern: an `Actors` library (`user://actors/<id>/`), an Actor card that makes and manages one (sources from a folder or YouTube links, playlists and channels, captions only too; steps with ▶, ⟳ and Generate - survey, shots, sets, an agent's audit, track, rig, mouths, visemes, takes and joins, an agent's gestures), and a Likeness card and format that present it: the actor's real takes as the base, real mouths warped in through one mesh over the frame by one canvas shader, the mouth driven by Piper's phones (now handed back on the reading's token path), gestures placed by a director agent as marks. No new dependency, no new file. M4 and M5 looked right on 3 minutes of his footage. His YouTube videos have no automatic captions, so visemes come from his own range. Open: the agents' steps and a full Generate in the app, live playback and an export, his capture session. See [likeness.md](likeness.md).

- [ ] **Work at the table: things that move**
      Planned, not built: other desk activity than cards (alchemy first, then building with unbranded bricks, jigsaws and baking) from generic primitives an agent writes per episode - no mode per activity. Joints, points and states on the set dresser's things; a registry of motion laws (turn, swing, circle, path, aim, press, roll, carry...) in closed form of show time; acts written by a new role, the puppeteer, through tools that check and show them, cued by the reading's marks; the work heard by its contacts, creatures heard; positions that work instead of drawing; an instanced assembly of many parts on a lattice, built in order with exact checks (bricks, then a jigsaw). First: the clock that never moved (true-tarot 274854). Built: the parts, the laws, the acts, the puppeteer, the creatures - the alchemy show runs; briefs written for bricks (built 2026-11-02 as a free-form show, Brick by Brick - [assembly.md](assembly.md)), a jigsaw, baking and Joker Motivation (clown makeup on a standard mask, the genre played straight), each needing more of the engine (section 10); a show that draws no cards (a draw of none, planned in beats) is built, for Joker Motivation. See [table_work.md](table_work.md).

- [ ] **Folders that say what names what**
      Built: `src/` is 22 folders, one level deep, stacked bottom to top, held by `python docs.py --check`; the 48 references that pointed up are turned; the tests mirror the folders and `scripts/check.sh --for` runs what a change can reach; a gate that passes over a runtime error fails; the scene roster is `scenes/roster.gd`; the table's shuffle and three of Masking's subsystems are scripts of their own. Built (the second round, for a live mode): the show's clock is handed to what it mounts (`ShowFeed.show_time()`...); nothing extends `ReadingPanel` - Cards is a card (`EpisodeCard`) that hands the reading its walk, its bed and its publish; the reading's pure rules are `Splice` and `Delivery`; `table.gd` has its plan, card poses, light and box as parts (2,841 lines, from 6,797); Masking's audio effect and undo are parts; every layer and force setting is a row in its class's `FIELDS`, held to the code both ways. Built (the third round): a reading's plan is a pure function (`ReadingPlan`; a piece of text that arrives later is planned as a continuation), and every take - live, exported, auditioned - is joined by one `ReadingJoin` (the three copies had parted); the cast, the sliding window and Test are parts of their own (`ReadingCast`, `ReadingStream`, `ReadingAudition`) and `reading_panel.gd` is 1,101 lines, from 3,765; Masking's banners are true (`scripts/sort_banners.py`) and its prep, waveform, region box and export are parts (5,631 lines). Built (the fourth round): the card table's plan is a function of the episode (`TablePlan.make`, checked to decide what the format decided over 84 episodes) and what stands on it is a part (`TableThings`); Masking's tracks are a part (`MaskTracks`), the shared transport conducts its clip, and one timeline kit and one clock serve every timeline; the Voice is a card `NoteCards` makes; every scene's named choices are rows an entry's `set` can tell (59 settings in 48 scenes, a told setting moving nothing else the seed draws). Built (the fifth round): a scene's rolled numbers are rows too (170 in 48 scenes, `GhostScene.number` - told a number or a narrower `[lo, hi]`); the shuffle owns its chain of moves; the comic's camera is a part (`ComicCamera`, `comic.gd` 1,349 lines from 2,849) and Synthesis' party math a library (`VoiceParty`), each cut finding bugs it fixed; `props.gd`, `layer.gd` and `lights.gd` were read and are libraries already. Open: a reading that stays open while text arrives; the findings round five left for the user to decide. See [structure.md](structure.md).

- [x] **YouTube uploads from every template**
      A YouTube component: "+" on every note's panel attaches it, and its card holds the upload - after export or not, a title template, the visibility, a playlist - with the Google client and the sign-in. Masking's own export does not upload. MANY CHANNELS: a sign-in per channel, named by its handle, each keeping the client it signed in with; the card picks the note's channel with a toggle per channel, and "+" signs in to another. EACH EPISODE'S OWN TAGS: "Write each episode's tags" on the card adds a Tags step to the card that makes the episodes (Cards, Proof) - an `EpisodeStep` the panel hands over, so neither card names the other - written by the show's writer from the episode's words, with ✓ and ⟳ on its row; ONE LIST: what it writes replaces the note's `tags:` line, the only list the card shows and every upload takes. Next steps another card could add the same way: a thumbnail painted for the episode, a description, a short cut.

- [x] **One transport for Masking too**
      The shared transport conducts Masking's clip (the editor hands its shell its play, pause, stop, position and seek, `Shell.conduct_transport`): ▶ ■, the rail, Space, the arrows and Home are every mode's, its own Space key is gone, and its marker strip, lanes and video stand above the rail. The marker timeline stays the editor it is, on the one timeline kit (`TimelineView`) the storyboard's strip and lanes use too. Gate: mask_tracks_check.

- [x] **Notes, not modes**
      Ghost Notes opens on a notes list. A note is a markdown file with components attached; the six modes are templates over one registry; every panel section is a colored card; one transport plays every timed show; one bottom-right row; one frontmatter block per component; every mode is left and entered again through one teardown; and every component declares what it asks of the platform. Steps 0-8 of [notes.md](notes.md).

- [x] **Run only the gates whose inputs changed**
      Built: check.sh traces every gate under strace and skips one while nothing it read has changed since it passed (`scripts/gate_cache.py`, `dist/gate_cache/`, `--full`); ghost.cfg counts by the keys a gate reads. A one-script edit reruns 44% of the gates' time (57% under `--for`); an edit under the autoloads reruns all of it. See [test_cache.md](test_cache.md).

- [x] **One kind of note**
      New has no options: it makes a note with nothing attached, and "+" makes it what it becomes. The template table is gone; a component declares the room it takes and the workspace it needs, and the rest is derived. Every component detaches. A note keeps its own storyboard and edits it in the app. See [storyboard.md](storyboard.md).

- [x] **After the first review**
      A clean notes list (New only; delete with ×, or a note's "⋯"), every note starting from nothing, a song as a note's component with Auto as a format, Manual's storyboards as a card, Tarot renamed Cards, Masking's panel in the framework, and "Edit". See [notes.md](notes.md), "After the first review".

- [x] **Synthesis**
      `Phonemes`, `Voice` and a threaded `VoiceStream`, the fishing game that breeds voices, and the sampler that mints a seed from a living voice. The formant voice is one of the Voice card's (`FormantVoice`, made in-process by `VoiceHost`), and its game is the Lab's (`VoiceFishing`): next/voice.md.

- [x] **Tarot, now Cards (2026-10-04 to 10-06)**
      An automatic tarot reading: agents plan, paint and write each episode one card at a time, the table shuffles, deals and lights itself, a set dresser builds the reader's table through Ghost Notes' own tools, and an export can go straight to YouTube.

- [x] **Pronunciation as data**
      A `names:` block, homographs decided by part of speech and clause tense (eSpeak asked again, no word lists), `pronounce_audit.gd` before a render, and a probe that asks each voice checkpoint whether it says `read` right.

- [x] **Two frames**
      Landscape and portrait: the preview is the frame, subtitles keep the platforms' safe area, portrait presets and a frame-shaped thumbnail, and Movie Maker's crop in a mis-shaped window measured and avoided.

- [x] **The phone shell, on the desktop**
      On a phone (or under `--handheld`), a notes app: the list, a full-screen editor written as you type, Import and Export through the system picker, portrait, nothing downloaded.

- [x] **Ghost Notes installs its own dependencies**
      FFmpeg, uv, Python and one environment per feature, fetched, checked and kept current by the Provisioner, with progress on screen; Godot is the only install.

- [x] **The framework**
      A live analyzer feeding `AudioFeatures` to scenes, with behaviors, lifecycles, spectral exit triggers, render kinds and typed morphs; the force and layer registries; the nonlinear kit.

- [x] **The Generative voice**
      A small local neural voice: named speakers, hesitations, delivery marks, pictures, a script editor with a palette of marks, and the document as the source of truth.

- [x] **The gates**
      `scripts/check.sh` runs every gate, from a whole-catalog scene smoke to the pixel gates on a virtual display, two-sided wherever a pass could come from a broken instrument.

- [x] **Staying interactive**
      `TriBatch` batched drawing, `FrameForge` geometry built off the main thread, and `SimClock`, the fixed-rate tick every running system advances on.

- [x] **Real 3D**
      `Mesh3D` bodies, `Geo` fracture and the `Lens3D` / `Scene3D` / `Plane3D` path; `Field`, `Palette` and `Terrain`, and a city that grows across real terrain.

- [x] **Masking**
      The marker and layer model, its effects keyed off the footage's own color, multi-track lanes, URL import, face and body tracking, and headless renders.

- [x] **Video export**
      An offline spectrum bake and a Movie Maker render on a virtual display, encoded while it renders, and the shared furniture every mode inherits.

- [x] **A repository of its own**
      Moved out of Praxis (`axis/ghost`): the GDScript in `src/`, build and check scripts in `scripts/`, the Python hosts in `hosts/`.

- [x] **The media**
      A comic book, a novel, a notebook and a tablet beside full frame: the same Director cutting the same scenes, carried on something else.

- [x] **The bookend**
      Held silence before the first sound and after the last, on one session clock, with picture and sound fading together.

- [x] **Manual mode**
      The storyboard data spec, the Workspace, and `Echo` keeping an endless session aligned to its content.

- [x] **The Look**
      Combinable post-process filters over the whole picture, owned by the Director and inherited by a render.
