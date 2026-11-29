# Plan: a stricter framework

**Status.** Done, 2026-11-28, except what "Open" lists. Decisions taken: one word-matching rule (one letter at the cursor), Piper's
pause dial clamped at 10, agents in this tree under file ownership, Medium renamed Format throughout (code `Format`, formats
`XFormat`, their card rows `XRows`, `src/formats/`, the note block `format:` with its field `use:`), the data migrated once by
`scripts/migrate_format.py` (1,385 notes, 112 JSON files, ghost.cfg; every file kept under `dist/format_migration/`).

Built:
- A: `ShowAudit` (`motion/`), `RigSamples` (`table/`), the studio audit probe and gates. The real episode and the fixture audit clean.
- B: Studio's motion from measured geometry; shared `ThingTrack`, `KeepOut`, `Gesture.held_of` (per-thing sway); the clearing push
  worked out on a worker and looked up per frame (frame cost 1.4 ms -> 0.6 ms); one plan for card and scene (`ActPlan`).
- C: `ViewReady` (`scene_kit/`): a screen bound again holds the show until it has drawn; studio_live_check holds the flip screen
  across a stop and a play.
- D: `EnvironmentRig` under Desk, Letter, Episode desk, Pop-up, Dispatch and Studio; gate over every format and every kind.
- E, H: strict names (`Cameras.value`, `Format.uses`, `ShowSounds`), one camera registration (the episode card), one picture loop
  (`ShelfSection.pictured`), one role choice (`PropMakes.choose_kept`).
- F: `LiveDocument`, `Subtitles.doc_version`, `ReadingPanel.publish_live`; every format's `_ensure_doc` gated by `doc_changed`; every
  card publishes; `FileWatch` the one watcher.
- G: dropped in favor of formats as data (next/formats_as_data.md).
- I: `WordMatch` under Book, Tablet and `ReadingFollower`.
- J, K: `SynthVoices`; one pause cases file; `TableWork.PLAN_FIELDS` (the stale `_still_of` shown and fixed).
- L: `docs.py check_framework` (no copies, one environment, one picture loop, one way to a playing show, nothing per frame);
  `Files`, `BottomDock`, `DesignChat`, `ActorPick`, `ComicPage.point_in`.
- M: the dispatch prompt (fix the class, check on the real thing); CLAUDE.md's framework contract and naming rule.
- Next: next/formats_as_data.md (one act engine, a format a definition; the Table component's name is the author's call).

Gates: the full headless suite ran once after the rename; every failure it found from tonight is fixed. Two fail exactly as they
did on the tree before tonight (`paint_check`: a sponge's corner 6.69 mm off its face; `dispatch_check`: a cable plugged in at the
radar's side). The GPU gates have not been run.

Open:
- An exported Studio video checked pixel by pixel (the flip screen); a GPU gate that renders a Studio episode.
- Studio's eye push is seen but not heard (knocks heard where the blocks were, about half the held frames on the real episode);
  the camera, microphone and lens sound bodies are still constants.
- `paint_check` and `dispatch_check` (above); `table_thread_check` as at HEAD.
- `TableWork._still` looks for `:angle`/`:offset` channels `_moved` never holds (a turned part counts as still; fixing it changes
  the bake).
- Table loads a landed picture on the app's thread and polls its files once a second; actor_card polls its build files 4 times a
  second; about 30 hand-rolled atomic writes could use `Files`.
- Director still reads the old `[director] vehicle` key as a fallback.

**The goal.** Make the right way the easy way and the wrong way loud. A feature should be built once and reach every room
that uses it. Its card and its scene should come from one declaration. When something is left out, a check should fail before
an export does. The user should not be the framework's test suite.

---

## 1. Is the audit right?

Mostly yes. Every concrete claim checks out against the code, and several understate the problem. Two helpers did the
duplication checks on their own; I traced the card and scene contracts myself.

| Audit claim | Verdict | What the code shows (and what the audit missed) |
| --- | --- | --- |
| Camera: an unknown, unset field reads as zero, and the card gate supplies the registration itself | TRUE | `Cameras.value` falls back to `0.0` for any key a sort does not declare (`src/motion/cameras.gd`). `camera_card_check` calls `Director.see_cameras(TableMedium.cameras_seen(true))` itself, so it passes even if production stops registering. Registration also happens in two places: `table.gd` through its feed, and `episode_card.gd` through the Director. |
| Show sounds: the provider is installed apart from playback, and the base returns `[]` | TRUE | the studio's definition installs `Heard` on the panel. Playback gets levels only because `_redress_live` writes them into the live document and `StudioMedium._ensure_doc` reads them back each frame. |
| Environment: Studio dresses fog, rays and air in its own method | TRUE, understated | Dressing is written **four times**: `DeskMedium._dress`, `PopupMedium._dress_desk` (a copy of the desk's), `DispatchMedium._dress_environment` and `StudioMedium._dress_environment`. Each has its own constants and lifecycle. Table has a fifth path of its own. |
| Studio placement is a working model of agent/author parity | TRUE | `StudioSet.PLACE_FIELDS` and `StudioFormat.set_place` serve both the card and the refine agent. This is the pattern to copy. |
| The flip screen was missing in the export, and no gate can see it | TRUE | Studio's gates check script parsing, act lanes and lens geometry. Nothing compares a live frame to an exported one. Last night's remount (`_mount_screen` from `advance`) is unverified against an export. |
| Medium variants: Auto adds nothing, and `Medium.make` loads a script that can do anything | TRUE | That freedom is what lets each format re-solve shared problems. |
| Table: `_make_twin` copies 20+ fields, and `rebind` refreshes a subset | TRUE | 21 fields, 9 of them private. `_solids_ref` and `_liquids_ref` are set in two other places. **Missed: a live stale-cache risk.** The twin's `_still_of` is never cleared on rebind, so a table with no rigid parts keeps stillness worked out under the old acts. |
| Props: five copies of the thumbnail loop | TRUE, understated | **Six** identical `_asked` bodies (`desk_recipes.gd` too), plus duplicated `want_pictures`, `prepare_pictures`, `picture` and spec caches. Role choice is copied **three** times (Desk skips the fit check), and `choices()` is near-identical. |
| Three word matchers can disagree | TRUE, with gaps | Only `ReadingFollower` takes a one-letter word at the cursor. **Missed:** Book's 12-word window counts layout words, so it reaches less far than Tablet's. Notebook and Pop-up inherit Book's matcher. `ReadingFollower`'s restart drops its estimate. Dispatch's `_page_follow` is a fourth matcher of a different kind. |
| Table and Dispatch share synthesis bodies | TRUE, understated | `_sine`, `_burst`, `_drop_voice` and `_drop_burst` match, and so do `_rand`, `_noise`, the voice and burst arrays, and the mixing loops. |
| Godot and Piper share the pause curve | PARTLY | The formula and constants match up to a dial of 10. Godot clamps there and Piper does not. Nothing compares the two numerically. |
| Studio sanitizes and serializes settings on every frame | TRUE, and it is everywhere | **Seven** media have an `_ensure_doc` that re-reads the untyped document each frame and compares JSON or hash keys: studio, dispatch, desk, letter, episode desk, tablet and table. |
| A single layout controller would buy little | Agree | Choosing a prop for a role is the repeated operation, not layout. |

## 2. What the audit missed

These are the findings closest to last night.

1. **Every one of last night's fifteen reports is a generic motion invariant, and only Table checks for those.** Things
   passed through each other or the eye (0008, 0011, 0013). Things moved too fast, arrived at once, or whipped back and forth
   (0010, 0012, 0015). A held thing was frozen (0009). Two instances moved identically (0001 the steam, 0014 the blocks). Things
   popped in and out in view (0010, 0013). Table has `episode_bake_probe --audit` for this class. Studio has nothing, so each
   report was fixed by hand in `studio.gd`, and each fix made the next report.
2. **Studio's corrections break "the same motion is seen and heard."** The eye push (up to 25 cm), the fur clearance and the
   hand sway are all applied in `_pose` at frame time. The act's sound was already made from the motion before them
   (`ContactSounds.make_all` knows nothing of them). A knock you see moved is heard where it was. The correction also runs on the
   app's thread: `_clear_of_eye` samples 13 moments, and each one walks every act for both blocks, every frame.
3. **The unison bug has a structural cause.** `_hands_sway` drives both blocks from one seed (`HELD_SEED`, "the pair as one").
   `Gesture` already has seeded held motion (`idle`, `tremor`, `wave`), but nothing makes two things' seeds differ.
4. **Polling against a standing rule.** the studio's definition reads the script's and take's modified times every 0.5 s. `StudioMedium`
   polls `table.json` every second. The Environment card polls its own state every second.
5. **Controls built by hand.** The Environment card's new Level row is a hand-built slider, not a schema row. Studio's
   `LEVEL_LEAST`/`LEVEL_MOST` repeat `Surroundings`'s.
6. **One feature, four copies of its state.** These are the note's block, the card's knobs, the live document and the take's
   book. They are joined by hand: `capture`/`apply`, `_redress_live` (copied in the studio, pop-up and desk formats),
   `document_parts`, `freshen_document` (added last night for exactly this class) and seven `_ensure_doc`s.
7. **The unattended fix prompt asks for the narrow fix and no proof.** `Assistant._build_prompt` says "scope the fix to what's
   actually reported" and asks for no verification. That is the opposite of "a reported instance is a class."
8. **Silent fallbacks go beyond Cameras.** `Medium.uses` answers true for an unknown medium. `ShowSounds` answers `[]` by
   default. A `Filters` key with no uniform is a silent no-op that CLAUDE.md documents as a trap instead of failing.
9. **CLAUDE.md is 483 lines and 7,900 words, mostly status,** while saying it stays short. A dispatched run with a narrow task
   cannot hold that many rules, so the ones that matter get lost.
10. **A duplicate scan found nine groups of identical function bodies of 8+ lines** across files. Among them: versions
    `_write` (environment and delivery), designer `_on_chat` (environment and delivery), library `entries`, `_redress_live`, and
    `_size_of` (YouTube and TikTok).

## 3. Why these problems exist

1. **Shared helpers share computation, not responsibility.** `Surroundings.rays`, `fog_for`, `effects_of`, `Gesture.idle` and
   `Cameras.sway_at` are good static helpers. But each medium still decides which ones to call, in what order, when to call
   them again, and what to release. That orchestration is where omissions live. Adding a fog kind to the registry reaches only
   the rooms whose code happens to call the right helpers.
2. **The Medium contract never grew.** It was designed as four vetoes so the Director could cut scenes. Formats are now whole
   worlds (sets, props, cameras, environment, sounds, acts), but the only channel into them is `bind_captions(subs)` and an
   untyped `subs.document`. So every medium re-derives everything, every frame, with its own change detection.
3. **Rules that are checked hold, and rules in prose drift.** `docs.py --check` enforces the folder stack, and `UPWARD` is still
   empty. That rule has never slipped because a machine holds it. "No polling", "a field is a row, never a control" and "fix the
   class" are prose, and all three slipped last night.
4. **Gates share the blind spots of the change they test.** A feature's gate is written in the same session that wrote the
   feature, so it encodes that session's model (the camera gate registers the cameras itself). Nothing checks the composed
   output generically, independent of how a feature was built. So each export is the first full test.
5. **The unattended loop optimizes locally.** The prompt asks for the narrow fix and gives the run no audit to check against.
   Each run makes its report go away and moves the problem: repulsion led to blocks too close, then through the fur, then
   arriving together, then through the head, then moving in unison, then whiplash.

## 4. Principles

- **P1. A feature is one part that owns its whole life:** fields, defaults, sanitizing, applying, ticking and releasing.
  A scene hands it inputs (its world, bounds, light, camera) and never calls its pieces.
- **P2. Card, scene and agent tools come from one declaration,** and the saved block is the only data between them. Exports run
  in a second process, so "the same instance" means the same part definition over the same data.
- **P3. An unknown name is an error.** A misspelled field, an unregistered sort or an unknown medium fails loudly: at runtime
  with `push_error`, and before that in `docs.py` wherever the name is a literal.
- **P4. Generic checks look at the output:** a motion audit over show time, live against export, and card round-trips. Each
  iterates the registries, so a new kind or format is covered without being listed. A second list of features to remember
  would repeat the oversight.
- **P5. A rule that matters is a check.** Each line of the framework contract (workstream M) names the check that holds it.
- **P6. Nothing is worked out again per frame unless it changed.** A version number marks a change. The disk is read when it
  changes, by whoever owns the file.
- **P7. A fix lands in the part that owns the class,** never only in the instance reported.

Together these ask less of agents and authors. An agent has fewer things to remember, because a part does the remembering and a
check catches the miss. An author has fewer controls to hunt for, because a card is derived from the same declaration the scene
uses.

---

## 5. Workstreams

Each workstream has a goal, the change, the files it owns, and what proves it.

### A. The show audit (the net for last night's class)

- **Goal.** One audit, run before anyone is asked to watch, that checks the composed show over time in any format with a set.
- **Change.**
  - `ShowAudit` holds pure checks over frames of samples, in `motion/`. Each kind of wrong is a registry row with a threshold
    and a blurb:
    - `through`: two things inside each other past an allowance. A pair touching as the set was built is said apart, as Table's
      audit does.
    - `eye`: a thing's nearest surface closer to the eye than its clearance, or crossing the near plane.
    - `speed` and `accel`: a thing in shot over its caps.
    - `reverse`: whiplash, a high speed reversing within a short window.
    - `pop`: a thing appearing or vanishing while inside the frustum.
    - `still`: a held thing perfectly still for over a second and a half.
    - `unison`: two things of one kind whose motion correlates above 0.97 over a few seconds while both move. This catches
      matching onsets too.
  - A sampler beside `PropRig` (in `table/`) reads every `PropRig` and the current camera of a mounted medium. It works for any
    medium, because every thing a scene works is a prop. `PropRig` gains one flag, `held`, which a medium's pose sets.
  - A probe drives a real format over show time headless with a driven feed, no GPU, and prints each wrong once per stretch
    with its worst value and when. The episode is copied read-only to `dist/`, like `episode_bake_probe`.
- **Gates.**
  - `tests/motion/show_audit_check.gd`: each rule on synthetic streams, with a planted violation that must fail and a clean
    stream that passes.
  - `tests/studio/studio_audit_check.gd`: a fixture studio show passes. Controls that must fail: a block driven through the
    eye, and both blocks given one seed.
  - Every format whose row has a set (`own_set` or `mode`) must answer the audit, or carry an `audit_skip` row field saying why.
    The gate fails a format that does neither, so a new format is covered without being listed.
- **Order.** Studio first, then Dispatch (phones to the ear, the mug). Table keeps its deeper audit; its samples feed the
  generic rules later.

### B. Studio motion: one corrected track, made off the app's thread, seen and heard

- **Goal.** Close last night's class at its source. Studio's things move by one deterministic track per thing, and both the
  picture and the sound read that track.
- **Change.**
  - Move hand-offs, rests, bring-ins, keep-outs and sway out of `StudioMedium._pose` and into the worker that makes the acts.
  - Add a shared `KeepOut` primitive in `motion/`. It corrects a sampled track against moving volumes (the eye's path from
    `HeadPlan`, the windscreen's ball, another thing). The push is smooth, low-passed over a window either side, and
    speed-limited. Studio's current logic is the first case, generalized.
  - Add a speed and acceleration limiter beside it.
  - Make it impossible to share seeds by accident: held motion takes the thing's key (`Gesture.held_of(key, seed, t)`), so each
    hand sways on its own.
  - Contact lanes are made from the corrected track. Each sound window is corrected with the head plan known when it is made.
    A window whose correction changes gets a new key and is made again; in an export everything is known up front.
- **Fallback.** If remaking live windows proves too costly, keep the corrections at pose time but compute them on the worker
  into a ready-ahead track. That still fixes the frame cost. The gap between seen and heard is then listed as open.
- **Files.** `studio.gd`, `studio_acts.gd`, `studio_sounds.gd`, `studio_format.gd`, `gesture.gd`, new `motion/keep_out.gd`.
  This agent also moves Studio onto D's environment part and removes Studio's disk polling (F).
- **Proof.**
  - The studio audit (A) is clean on the reference episode, the one exported four times.
  - A gate checks that the position each contact lane was made from equals the drawn position within 1 cm at sampled times.
  - `advance` costs no more than a lookup per thing, measured with `tests/work_clock.gd`.

### C. Live equals export (the flip screen and every secondary view)

- **Goal.** A picture sampled from a second viewport is a required input to the frame, in the live show and in the export.
- **Change.**
  - First reproduce the blank screen with the production exporter on a short, low-resolution studio fixture, and find the
    cause. Do not assume last night's remount fixed it.
  - Then add a small contract in `scene_kit/`. A medium that puts a viewport's picture on a visible surface registers it. The
    show holds (`ShowFeed.wait_for`) until each newly bound view has drawn. The export reports a render error if a required
    binding fails.
- **Gate.** `tests/export/screen_export_check.gd`, on the GPU list. A moving target visible only to the lens is exported and
  decoded at two times, and the screen face is checked for the target in both places, with a local tolerance. Controls that
  must fail: the lens feed blanked with REC and the meters still drawn, and the first frame frozen. It is run again after a
  stop and a play. The Dispatch `behind` camera's screen follows the same contract second.

### D. One environment part (`EnvironmentRig`)

- **Goal.** A new fog look, shaft or air kind reaches every room by default.
- **Change.**
  - `EnvironmentRig`, in `table/` beside `Surroundings`, owns the whole lifecycle: brightness, shafts and beams with their
    ticking, fog, air, each lit thing's share, the heard levels, applying a change, and releasing.
  - A host hands it inputs once: `env`, `root`, air regions, shaft geometry (toward, onto, reach, default color), the air's
    camera, fog length, and a hook for a light of its own (Dispatch's crack).
  - The episode's elements are handed in through the panel or episode feed when `table.json` changes, never polled.
  - Desk, Pop-up, Dispatch and Studio each keep only their constants as inputs. Table stays behind its own interface.
- **Gate.** `tests/table/environment_rig_check.gd` covers every format that mounts a rig, times every registered element kind.
  Each kind is added through the card's real operation, saved and reopened, and the mounted rig must show a non-default field.
  Control that must fail: a rig whose apply skips fog. A new kind or room is covered without being listed.
- **Files.** New `world/environment_rig.gd`; `desk.gd`, `popup.gd`, `dispatch.gd`. Studio moves over in B.

### E. Strict names, and one camera registration

- **Goal.** Unknown names fail loudly (P3).
- **Change.**
  - `Cameras.value` reports a key its sort does not declare.
  - Field groups are declared once: a sort with `sway` has `sway_speed` too, held by `docs.py`.
  - `Medium.uses` reports an unknown medium or an unknown feature group.
  - The `ShowSounds` base reports `sounds()` not overridden.
  - A `Filters` key with no `u_<key>` uniform fails `docs.py`, replacing the trap note in CLAUDE.md.
  - Camera registration has one source. The card reads the format's own static answer (`TableMedium.cameras_seen`), and
    `camera_card_check` opens a real note whose episode wants a game, never calling `see_cameras` itself.
  - Extend `docs.py check_fields` to nested `fields` (Cameras sorts, Surroundings kinds), so a literal key passed to `value`
    must exist.
- **Files.** `cameras.gd`, `medium.gd`, `show_sounds.gd`, `episode_card.gd`, `camera_card_check.gd`, `docs.py`
  (`check_fields` only).

### F. One live document: versions, one publish path, no polling

- **Goal.** No medium re-derives an unchanged document. No card hand-copies its block into the live document.
- **Change.**
  - The live document carries a version per block, bumped by its one writer.
  - `ReadingPanel.publish_live(key, data)` replaces every `_redress_live` (studio, pop-up, desk and dispatch formats).
  - Each `_ensure_doc` returns early on unchanged versions and re-applies only the blocks that changed.
  - Remove the polls: the studio's definition hears the script and take from `EpisodeFeed` when they change, the Environment card works
    out `_hears` when its spec or the bed changes, and Studio's `table.json` poll goes away with D.
- **Order.** I land the small API myself first (about 15 minutes), then each medium's owner adopts it.

### G. Block schemas for formats (Studio first)

- **Goal.** One declaration of a format's block feeds `capture`, `apply` and sanitizing on the card, and the medium's reading
  of it.
- **Change.** Studio's `takes`, `makes`, `places`, `marks` and `levels` become one rows table (`StudioBlock`), with the
  existing `levels_of`, `makes_of` and `marks_of` as its readers. Card controls for ordinary fields come from `SchemaForm`.
  The Environment Level becomes a schema row, not a hand-built slider.
- **Order.** Studio and Environment tonight. The other formats follow once the shape has proved itself.

### H. Props: one picture loop, one role choice

- **Change.**
  - The picture plumbing (`_asked`, `want_pictures`, `prepare_pictures`, `picture`, the spec cache) moves into `PropSection`,
    or `ShelfSection` where a shelf extends that instead.
  - Role choice becomes one operation, `PropMakes.choose_kept(role, name, current)`, returning the choice, whether it changed,
    and why not. It is used by Dispatch, Studio and Desk. Its misfit message comes from `PropMakes.missing`, which names both
    faces and needs.
  - `choices()` becomes one helper.
- **Gate.** A refined make missing a required feature keeps the old choice and names what is missing, for a studio role and a
  dispatch role.
- **Files.** `prop_section.gd`, `shelf_section.gd`, `desk_props.gd`, `dispatch_props.gd`, `studio_props.gd`,
  `library_props.gd`, `make_shelf.gd`, `desk_recipes.gd`, `prop_makes.gd`.

### I. One word matcher

- **Change.**
  - Characterize first. A gate records today's behavior of all three matchers on one-letter fragments, a repeated word after a
    seek, a take that restarts, split words, and Book's layout-word window.
  - Then extract the cursor, window and split-word rules beneath Book, Tablet and `ReadingFollower`. Each keeps its own index
    mapping and seek. Apply one rule (see decision 1).
  - Fix `ReadingFollower`'s restart dropping its estimate.
- **Files.** `reading_follower.gd`, `book.gd`, `tablet.gd`. Notebook and Pop-up inherit the change.

### J. One synth kit, one pause table

- **Change.**
  - `SynthVoices`, in `audio/`, holds the voices, the bursts, their arrays and mixing loops, `_rand` and `_noise`. It is
    parameterized by its caps (40/12 against 48/32), the pan function and the seed. Table and Dispatch use it.
  - The pause curve's cases (dial, dwell, expected rest) go in one shared data file that both the Godot and the Python suites
    read. Piper clamps the dial at 10 (see decision 2).
- **Gate.** Fixed-seed sample hashes for both renderers, captured before the change, must match after it.

### K. Table plan handoff

- **Change.**
  - `TableWork` declares its node-free plan data once (`PLAN_FIELDS`, `plan_state()`, `adopt_plan()`), including
    `_solids_ref` and `_liquids_ref`.
  - `_make_twin` and `rebind` both use that declaration.
  - Caches derived from the plan (`_still_of`, `_laid_of`) are cleared in `adopt_plan`, which fixes the stale `_still_of`.
- **Gate.** `tests/table/rebind_parity_check.gd`: a changed act gives the same poses in a fresh bake and in an incremental
  rebake, including a prop at rest between spoken cues. Control that must fail: skipping the cache clear, on a table with no
  rigid parts.
- **Files.** `table_work.gd`, `table_physics.gd`.

### L. Static checks, and the duplicates removed

- **New `docs.py --check` rules.**
  - One environment: `Surroundings`' dressing functions are called only from `EnvironmentRig`.
  - One picture loop: no `_asked` outside the shelf base.
  - One live publish: no `_redress_live`.
  - No polling: no `FileAccess.get_modified_time` in `_process`, `advance` or `_ensure_doc` bodies.
  - No serializing in the frame: no `JSON.stringify` in those bodies.
  - Camera field literals and field groups (from E).
  - **No copies:** an identical function body of 8+ normalized lines in two files fails. The nine groups found today are
    removed: one versions store under environment and delivery, one designer chat base, one library `entries`, one
    `_size_of`, and so on. This is the generic guard against an agent copying one medium into another.
- **Files.** `docs.py`, plus the small files holding the nine duplicate groups.

### M. Agent instructions

- **The dispatch prompt (`Assistant._build_prompt`).** The run should:
  - find the class of the problem and every place it shows (every bowl's steam, every pair of things);
  - fix it in the part that owns it, or make that part;
  - verify on the real thing: the format's show audit at the reported moment, and `check.sh --for`;
  - say what was verified, how, and what was not.

  Keep "no unrelated refactoring."
- **CLAUDE.md.** Add a framework contract of about eight lines (P1 to P7, each naming its check), and remove the trap notes
  that checks now hold. Trimming the status list into `next/roadmap.md` is decision 5.
- **Notes.** Update `next/shared_primitives.md`'s Status block with what was built, and `next/studio.md` for the motion change.

### N. Measure

After B and F, measure Studio's frame cost cold and warm on the same passage: p95 and p99 frame intervals, and buffer remaining
at each hitch, as the audit asks. Extend the ready-ahead mechanism only where those numbers say so.

---

## 6. Order and parallel agents

All agents work in this one tree with **file ownership**: no two agents edit a file at the same time, and nothing touches git.
I coordinate, brief each agent from this plan, review every diff, and run gates between waves.

| Wave | Agent | Workstreams | Owns |
| --- | --- | --- | --- |
| 0 | me | Baseline | `check.sh --list`, the gates for studio, table, desk, dispatch, media and show; a read-only copy of the reference episode |
| 1 | 1 | A | `motion/show_audit.gd`, the sampler, `PropRig`'s `held` flag, audit probe and gates, Studio's `held` tags only |
| 1 | 2 | D | `world/environment_rig.gd`, `desk.gd`, `popup.gd`, `dispatch.gd`, the rig gate |
| 1 | 3 | E, H | `cameras.gd`, `medium.gd`, `show_sounds.gd`, `episode_card.gd`, the camera card gate, the props files |
| 1 | 4 | K, J | `table_work.gd`, `table_physics.gd`, `work_sounds.gd`, `dispatch_sounds.gd`, `audio/synth_voices.gd`, the pause files |
| 2 | me | F core | The document version and `publish_live` |
| 2 | 5 | B, Studio's D and F, G (Studio) | Every `src/studio/` file, `gesture.gd`, `motion/keep_out.gd` |
| 2 | 6 | I | `reading_follower.gd`, `book.gd`, `tablet.gd` |
| 2 | 7 | F (adoption) | `_ensure_doc` early returns and `publish_live` in dispatch, desk, letter, episode desk, tablet, table and the formats |
| 3 | me or 8 | C | The export contract and GPU gate (needs decision 4) |
| 3 | me | L, M, N | `docs.py` rules, the duplicate removals, the prompt, CLAUDE.md, the notes, measurement |
| end | me | | `python docs.py`, the full suite once, `--gpu` once, and a summary of what changed and what is still open |

**Resource rules.**
- At most four agents at once.
- Every hand-run Godot uses `nice -n 19` and `--log-file <scratch>`. Each agent runs only its own gates, with `--jobs 1`, and
  never the full suite.
- No GPU or xvfb work before wave 3.
- A new `class_name` is reported to me. I run the editor scan centrally, because two scans at once can drop a class from the
  cache.

## 7. Rules every agent brief carries

- Read CLAUDE.md and the header of every file before changing it. Leave the files you do not own alone.
- No git writes: no staging, committing, `git mv`, `git rm` or checkout. Never overwrite a file you have not read.
- Parse-check right after each GDScript edit (the `parse` gate), and never leave a file broken.
- Comments say what the thing is, in present tense, in the repo's voice: no history, dates or quotes. American English,
  " - " for a dash, never an em dash.
- Every new behavior gets a two-sided gate with a control that must fail. Gates are read-only (`Settings.is_probe_launch`, the
  seams).
- Nothing heavy on the app's thread. No polling the disk. No JSON in a frame.
- Large scratch goes on a real disk, never `/tmp`. Kill by exact pid. No shell polling loops.
- Report what was verified and how, what failed and why, and any file outside your list you needed to touch.

## 8. Not tonight

- **Medium definitions as data** (`Medium.make` assembling parts). D and G prove the parts first. Assembling a third room from a
  definition is a feature, not a fix, so it waits for a decision once those parts exist.
- **A general parity check between agent tools and card controls,** where every agent tool that writes the note declares an
  operation with both bindings. Studio placement already works this way. Once D and G exist, I would pilot it on Environment
  element fields.
- **Table's simulation behind a composed interface.** It stays behind its current one, as the audit says.

## 9. Decisions for you

1. **Word matching.** Should every matcher take a one-letter word at the cursor, as `ReadingFollower` (five media) already does?
   *I recommend yes.*
2. **Pause dial.** Should Piper clamp the pause dial at 10, as Godot does, so the two curves are the same everywhere?
   *I recommend yes.*
3. **Parallel agents.** Can they work in this one tree under file ownership, with no worktrees and no git writes?
   *I recommend yes.*
4. **GPU work tonight.** C needs short, low-resolution exports under xvfb, and the end of the night needs one full suite with
   `--gpu`. Is that all right while you are away from the machine?
5. **CLAUDE.md.** Add the eight-line framework contract? *I recommend yes.* Should the status list (about 300 lines) also move
   into `next/roadmap.md` and the `next/` notes it already cites? That one is your call.
6. **The reference episode.** Is it the studio episode you exported four times? I will find it from the latest take unless you
   name it. I will work only on a read-only copy.
7. **Quiet tree.** Please keep the app closed, with no feedback runs dispatched, while the agents work.

## 10. Done means

- The studio audit is clean on the reference episode. Any wrong that remains is listed with the reason it stays.
- The flip screen shows in an export, and the GPU gate holds it, including after a stop and a play.
- One environment part serves Desk, Pop-up, Dispatch and Studio, and the rig gate covers every format times every kind.
- Seen equals heard in Studio, and `advance` does lookups.
- No `_ensure_doc` serializes per frame, and nothing polls the disk in a frame or process path. `docs.py` holds both.
- Unknown camera fields, media and feature groups fail. Camera registration has one source, and its gate uses production
  registration.
- Props have one picture loop and one role choice. Synthesis has one kit. The pause curve has one table. Word matching has one
  matcher, with its behavior characterized.
- Table's plan handoff is declared once, `_still_of` no longer goes stale, and the rebind parity gate holds.
- `docs.py --check` passes with the new rules, including the duplicate-body rule, and the full suite is green.
- The dispatch prompt asks for the class, the owning part and verification. CLAUDE.md carries the contract, and the
  `next/` notes say what was built.

---

# Round two: the defenses

**Status.** Built, 2026-11-28; the user's eye and ear on Dispatch's slower phones still to come.

- **1, CI.** `paint_check`: rays fired exactly along a box's edge slipped through the gaps `Props.NUDGE` leaves, so `_surface_points`
  insets them (`POINTS_INSET`). `dispatch_check`'s cable line measured the wrong part (the gate, fixed there). `TableWork._fit_acts`
  records the angle and offset channels `_still` reads (`_hinged_not_still`). `table_thread_check` is a GPU gate, not CI's.
- **2, Studio heard.** The pure placing and pushing moved to `ActPlan` (`head_of`, `held_of`, `heard`, `made_of`); the windows
  `_keep_clear` makes are a worker's; what is heard is made from the pushed track the eye sees (`studio_track_check`).
- **3, the audit.** `audit_things` on Dispatch (every role and every phone, held as last posed). `docs.py` fails a format whose folder
  works props and that answers no audit (`OWN_AUDIT` lets Table's be `episode_bake_probe.gd --audit`) - a rule, not a Format row.
  `ShowAudit.least_secs` is the one number a move's time and the `speed` rule share. Dispatch's 21 findings on its real note are
  gone at the cause: phone moves timed from their ways (LIFT 1.9, HANG_UP 1.9, READ_LIFT/DOWN 1.8, PICK_UP/LAY_DOWN 1.6) with a
  floor per desk, one phone's moves never overlapping (`_wait_home`), a phone rising off the desk before it crosses the others
  (`DESK_RISE`), the tablet slid out from under the radar's panel before it is lifted (`slab_clear`'s `let_off`), every held thing
  swaying by `Gesture.held_of`, the mug coming up to the mouth from under the frame. Gate: `dispatch_audit_check` (`--note`).
- **4, exports.** `RenderAudit` samples each frame the render draws and keeps `--audit-file`; the exporter watches it (`FileWatch`)
  and says the worst findings under the progress line and in the Saved line, amber when any were found (`render_audit_check`;
  `portrait_render_check` reads the file from a real Movie Maker render).
- **5, the flip screen.** `studio_screen_check` (GPU): the lens's picture varies 0.162 once let go on, 0.000 the instant it is bound
  again with the show held (the control), 0.162 when the hold lets go.
- **6, open items.** Table's pictures are read on a worker and land on the frame (`_take_pictures`), and the episode's files are
  watched by `FileWatch` instead of a poll each second (`table_pictures_check`). The `[director] vehicle` fallback is gone. Left:
  actor_card's builder still polls the runs it starts (moving it is a builder redesign); about 30 hand-written atomic writes still
  skip `Files`; `RenderWatch.write_fault` stays hand-written (the export probe copies that file whole).
- **7, the map.** `docs.py`'s `check_map` fails a name CLAUDE.md cites that is no class, autoload, script or folder; the stale
  medium words in CLAUDE.md and `next/formats_as_data.md` are fixed.
- **Gates.** Every headless gate of motion, export, show, dispatch, studio and app, with parse, compile_check and the table gates
  the changes reach: 56 passed and 9 cached (21 minutes, one at a time). The table gates that play a format passed earlier this
  round, as did the GPU gates `portrait_render_check` and `studio_screen_check`. `docs.py --check`: 0 warnings. Editing
  `scripts/check.sh` voids every cached pass, so CI's next run is the whole suite.
- **After review.** No wait for a yes; instead an export that found something says so where it will be seen: its findings ride
  every line the export says after its render (an upload's too), amber, each finding is logged (`StatusLog`), the window asks for
  attention, and a line saying how an export ended stays until the window is looked at (`RowStatus.window_seen`;
  `export_notice_check`). The actor and voice training cards read nothing off the disk while nothing moves: `ActorFolder.version`
  (every write through the folder, every forget) is what they and the Pipeline rows redraw by, the builder looks for work only once
  something moved, and a running step's progress and log come from `FileWatch` (`actor_watch_check`). EVERY FILE WRITTEN GOES
  THROUGH `Files` (whole through a part unique to the process and the write, or a stream or patch; `write_private` for
  credentials, `save_image`, `save_wav`, `save_config`, `copy`, `put_in_place`): about 140 writes in 80 scripts moved onto it,
  `TextGen.put` and the three WAV writers gone, `ghost.cfg` now kept whole, and `docs.py` fails a write anywhere else
  (`files_check`). `scripts/migrate_format.py --write`, run with the app closed, drops the dead `[director] vehicle` key.

Round one built the shared parts and the static rules. What still lets a wrong reach an export: CI stops at two old red gates, so
it says nothing about a new one; only Studio answers the show audit, and only when someone remembers to run the probe; the flip
screen's hold is proved headless, never in pixels; Studio's push is seen and not heard; the map agents read first still names
`media/`.

| # | Workstream | Who | Owns |
| --- | --- | --- | --- |
| 1 | CI is a signal: `paint_check` and `dispatch_check` pass, at the cause; `TableWork._still` reads the channels `_moved` holds | agent 1 | `src/table/table_paint.gd`, `table_work.gd`, paint and sponge files, `src/dispatch/dispatch_set.gd`, `src/stage/rope.gd`, their gates |
| 2 | Seen equals heard in Studio: what is heard made from the track the eye sees | agent 2 | `src/studio/`, `motion/gesture.gd`, `keep_out.gd`, `thing_track.gd`, `hosts/music/contact.py`, `tests/studio/` (not `studio_screen_check.gd`) |
| 3 | Every format with a set answers the audit (`audit_things`), named on its Format row; a gate over every such row | me | `formats/format.gd`, `dispatch/dispatch.gd`, `table/table.gd`, `tests/formats/` |
| 4 | Every export audited: the render samples the show each frame, the findings kept beside the video and said in its status | me | `src/export/` |
| 5 | The flip screen in pixels: a GPU gate | me | `tests/studio/studio_screen_check.gd` |
| 6 | Open items: Table's landed pictures off the app's thread and off its once-a-second poll; actor_card's poll on `FileWatch`; the `[director] vehicle` fallback gone | me | `table/table.gd`, `likeness/actor_card.gd`, `show/director.gd` |
| 7 | The map stays true: `docs.py` checks that every name CLAUDE.md cites is a class, a script or a folder; stale words fixed | me | `docs.py`, CLAUDE.md, `next/formats_as_data.md` |

Done means: CI green; every format with a set audited clean on its fixture, by a gate that reads the rows; an export's findings in its
status; the flip screen's pixels held by a gate; `docs.py --check` holding CLAUDE.md's names.

---

# Round three: formats as data

**Status.** Under way, 2026-11-28. Phase 0 built (`FormatPart`, `Format.assemble`, `format_parts_check`). Phase 1 steps 1-2 built;
step 3 lifted in four slices by `scripts/lift_base.py` (each gated by the table work gates, all green): `Work` (world/work.gd) holds
the engine's state, the world chain, `value`/`_eval`/the generic pose laws (carry, path, drink, circle, aim, the blend-in), the
schedule and rehearsal, the tick and part posing, set-down and pressing, and building (`clear`, `take`, `build`, `rebind`,
`_fit_acts`); it takes the set as inputs (`set_root`, `set_origin`, `eye`, `eye_fov`, `seed`) and asks a format's work through
hooks for what only it has (its laws, solver, cues, schedule beats, the hand that works alone). `TableWork` (2,530 lines, from
5,353) extends it and answers the hooks with the table's physics, paint, liquids, sheets, plumes, assembly and game. Phase 2 under
way (Studio onto Work and parts): Studio is data alone.

**The goal.** A new kind of scene is a definition, never a system: one `Format` class assembled from parts a definition names, and ONE
GENERIC ENGINE PER JOB, driven by data - acts played by `Work`, which assumes no table (no table top, no reader's seat, no cards).
What only one format has (the table's physics, cards, paint, liquids, the game; Studio's fur and flip screen; Dispatch's terminal and
scope; the desk's ink and page turns) is a part that format names. Agent/author parity waits (it needs design work).

**What Work takes as data instead of a table** (from the survey of TableWork, Motions, HandActs/ActPlan, Dispatch's moves and the
desk's pen):

| A table assumption today | In Work |
| --- | --- |
| centimeters from the middle of the reading, z toward the reader | the set's frame: origin, axes, unit |
| the table top at y = 0 (`THROUGH_TOP`, `_aloft`, `_lay`) | each thing's support (`on`) and the set's ground |
| the work spot toward the reader, clear of cards | named spots the format hands in |
| one fixed lens (`_plan.cam_base`) | the eye as a function of show time (Studio's head, Dispatch's attention camera) |
| one unseen hand (and `PAINT_HAND`) | hands as things, each a busy channel |
| beats from cards (intro, close, K) | spans the format hands in |
| `format._root3`, seed, air, wind, furniture | inputs: a root, a seed and salt, parts |

New laws the other formats need: `strokes` (a fingertip or tool along a surface: the contact lane, touches), `taps` (hits, with a
`ring` response on what is struck), `buzz`; places in the eye's frame (`eye.ear`, `eye.read`); a slide-out on `carry`; a progress
curve handed to `write` (PenPace, or elastic to the voice).

## Phases (each step leaves every format working and its gates green)

1. **Work, in table/** - the set's folder (CLAUDE.md: "src/table/ is the set"), beside the primitives every format already builds its
   things from (`Props`, `PropRig`, `ShapeField`, `EnvironmentRig`); generic in what it assumes, not in where it sits (`table/`
   might be renamed `set/` once formats are data). The pure curves and formulas (`Hands`, `Formula`) are below it, in motion/.
   1. Done: one minimum-jerk curve (`Hands.smooth`; `Gesture.min_jerk`, Dispatch's `_jerkless` and the sticker book's gone) and the
      built-in `smoothstep` for three copies. The held sway is still two (`Hands.drift`, `Gesture.held_of`): Work holds one, and the
      format that changes is said so (seeds and Studio's sound keys are hashes).
   2. Done: `Formula` and `Hands` (with the curves `hermite`, `slopes`, `through`, `ease_by`) in motion/; the laws' evaluation
      (`scalar`, `tint`, `point_at`, `jitter_of`) in `WorkLaws`; Motions keeps its rows, sanitizers and agent text.
   3. `Work` (world/work.gd, the laws world/work_laws.gd) holds TableWork's generic half - channels and timelines, the schedule
      against plain word-timing arrays, carry/path/circle/aim/blend-in, held sway, clearance, settle and lay on a support, the tick, the
      sound taps (`set_down`, `pressed`), the checker, the twin contract (`PLAN_FIELDS`) - taking the set as data (above). `TableWork`
      extends it while Table's parts move off it; TablePhysics' references keep resolving.
2. **Studio onto Work and onto a definition.** In steps, each keeping Studio's motion bit for bit where a hash depends on it (its
   sounds are kept by the hash of their lanes):
   1. Done: Work plays recorded motion - a `track` law (`Work.sampled`, `Work.track_at`: positions and turns at a rate, made once,
      looked up at show time); Studio's tracks are read through it (its own copies gone); `work_track_check` plays one in a set that
      is no table.
   2. Surfaces in the set's data (a part's ball, box or face, measured from its make) and the human laws on them, made with
      `Gesture`: `strokes` (a tip or tool along a surface: its contact lane and its touches), `taps` (hits, with a `ring` response
      on what is struck); Work's contact output (lanes and hits, contact.py's shape) - gated against what HandActs makes now.
   3. Keep-out volumes as an input (the eye, a windscreen): the push worked out ahead, folded into `value`.
   4. Studio's things taken into Work from its rigs, its verbs made as Work acts, placed by Work's schedule, heard from Work's
      lanes; Studio's frame `Work.tick` plus its own (fingertips on the fur, bristles, the camera's and mic's shake, the screen).
      HandActs and ActPlan deleted.
   5. Its definition (`data/formats/studio.json`): roles and places, environment inputs, cameras and head, card fields; its own
      parts the flip screen, the head camera, the fur.

   HOW IT IS TAKEN APART (decided 2026-11-28, so the formats become data as they go, not at the end): every format is a definition
   in `data/formats/KEY.json` already (Full frame and Auto are only that); one not yet made of parts names its script AND the parts
   peeled off it so far (`Format.make` mounts them under the script, which hands them the show with `super`), each part taking its
   constants out of the code into the definition as settings. Done: `EnvironmentPart` (table/; Studio's air, shafts and fog as
   studio.json settings; `environment_rig_check` finds a format by its part); Studio's SET AS DATA - its things, their makes' salts,
   where each stands and by which point, what lies out of shot, its lights, in studio.json `set`, stood by `SetPart.stand` (desk/,
   beside `PropMakes`: things by role placed `at` a point or another's anchor `by` one of their own points, `turn`, `lies`, `layer`,
   `light_round`, copies, the note's places moving each alone, `PLACE_FIELDS`, `box_of`); `StudioSet` now only measures the studio's
   geometry from where its things stand, and reads its lens, capsule, rests and roles from the definition (the flip screen's pixels
   unchanged, 0.162). THE SET IS A MOUNTED PART: `SetPart` reads the note's Format block (`makes`, `places`), stands the set on a
   worker with its definition's `seed`, measures it by the script its `measured_by` names (`StudioSet.measure`), lands it in the
   format's world and publishes it (`Format.world_rigs`, `world_set`); Studio only answers `set_stood`. `EnvironmentPart` also takes
   a format's look as inputs (`environment_inputs()`: offset, own preset, the window's sun, camera, lens; `environment_tune()`;
   `redress()`) - built for the desk family, whose move is next and needs: the desk's gates (desk_light_check and others build the
   bare `DeskFormat.new()`) made from a definition by key, and a desk's `set_environment` dressing at once (the gate reads it the same
   frame). Done since: every 3D format's environment is its `environment` part (Letter, the episode desk, pop-up and Dispatch, their
   constants as settings; a format's look handed in by `environment_inputs(doc)`, its own lights by `environment_tune()`, flickering
   levels by `environment_levels(t)`). A FORMAT BUILT FROM ITS SCRIPT ALONE TAKES ITS DEFINITION'S PARTS as it mounts.

   A DEFINITION NAMES EVERYTHING BY KEY, NEVER A PATH (agents will one day write definitions and keep them in the Dex): parts are rows
   of `FormatPart.PARTS` (key, label, blurb, script) - docs.py holds both ways and docs/parts.md lists each part's settings, the
   catalog an agent will be shown; a format's transitional script and card rows are `Format.SCRIPTED`, by key, in code; the set is
   measured by the format's `measure_set` answer; docs.py fails a `res://` in a definition. GENERIC PARTS LIVE IN `world/` (under
   `table/`): what any format's world is made of - props, roles and makes, the set, the environment, the air, lights, wind and sound,
   Work and its laws - assuming no table; a law only one format plays names the script that reads its own fields by path (`by`).
   A FORMAT MADE OF PARTS ALONE STANDS AND IS SEEN: the `world` part (`WorldPart`: its root, background, ambient, exposure, the eye
   and the stage's shadow settings, `WorldPart.STAGE` the one copy every 3D format sets) with a `set` and an `environment` - the
   fixture room in format_parts_check; Studio's world is its `world` part, the environment's air laid out for the world's eye where its
   definition names none, a set standing as its definition says while no note is bound.
   THE ACTS ARE DATA AND THE HANDS ARE A PART (world/): `HandActs` makes an act's motion and sound by the KIND of surface it works
   (ball, body, pair) from the definition's `hands` rows (things, which each verb takes, tools - never a thing's name); `ActMarks`
   reads a script's marks with a set's hands (an instance per set); `ActPlan` places, hands on and keeps clear (the kept groups the
   set's); `ContactSounds` hears them; `HandsPart` plays them - the script read, placed on the words the format hands it
   (`Format._hand_words` -> each part's `take_words(words, again)`), made on a worker, kept clear of the format's `eye_plan()`.
   The hands part plays itself each frame: its own document (counted), the steps, the pose of what it holds, the ball's fur pressed
   (`rig`), each rig a stroke or tap sways (`shakes` names the rig, `roll`), a tool's bristles; a format reads `last_sound()`,
   `peak_at(t)`, `loaded_n`. THE HEAD IS A PART (`HeadPart`, `head`: the Camera card row it performs and the role it performs round
   as settings; the world's eye posed each frame with the paused look-over; `Format.eye_plan()` / `can_look()` / `look_over()` ask the
   parts, and a moved head tells each part answering `eye_moved()`). THE FLIP SCREEN IS A PART (`ScreenPart`, `screen`: a role's
   thing's point seen, mirrored, on its face - `FlipScreen`; meters the format's `screen_levels(t)`, else the hands'); the hands part
   ends its own session and remakes its motions on a new set. THE OPENING IS A PART (`OpeningPart`, `opening`: the name over the world
   out of focus, the focus pulled, up from black and down to it, the whole-show fade owned; faces by key, `Fonts`) and the world part
   owns the cast (the Director's scenes a hidden placeholder); ShowOpening, IntroBlur and TitleCard are in world/, the title screen's
   layout TitleCard's, colors `Colors` and type faces `Fonts` in render/. When the words come is asked of the format
   (`Format.words_followed()`, the hands part's `followed()`). The world part cuts its room away for an eye outside it (`room`, in the
   base's `after_advance` pass), the screen part's meters take the take's voice at the capsule, the set part answers the show audit
   (each thing by its role; RigSamples asks a format's parts), and WHAT A SHOW'S READER IS TOLD OF ITS MARKS IS ITS PARTS' (`Format.answer`:
   the hands part's `voiced`, `reader_marks`, `reader_rules`, `reader_check`, `sound_seconds`, its rules file and sound shares as
   settings; the head's marks where a head is named), the episode's own air and sound is the `episode` part's (table_show/), and THE
   HANDS MEASURE WHAT THEY WORK (`HandsPart.measure`: the listener, a ball, a body's point, a pair, a tool's tip, the looks, what lies
   until used - all from its rows; the set part asks whichever part measures). STUDIO IS DATA ALONE: src/studio/ is gone - its
   definition (world, set, environment, head, hands, screen, opening, episode, and its card's `about`) played by the parts in world/,
   its card the set part's rows (`WorldRows` in rows/, keyed by the format: its things' makes, designs and places, the hands' acts and
   their sounds, the head's phrases; `WorldProps` on the Props card, `SetScene` for an agent placing a thing, `HeadDesign`), read off
   the definition by key (`SetPart.roles_of`/`seed_of`/`build_of`/`at_of`/`lies_of`/`shelf_of`, `WorldPart.eye_of`, `HandsPart.of`).
   DISPATCH IS ON THE WORLD, ENVIRONMENT AND OPENING PARTS: its world (the dark, the glow, the fog: the world part's `glow` and `fog`,
   no exposure of its own), its stage and stand-in, its title and fades - the opening part asking what only it knows (`opening_at`,
   `close_from`, `pull_at`, `brightness_scale`; `followed()`, the base's `words_followed` asking a format that follows its own words;
   its title tinted through `title()`). Next: Dispatch's set (its packer a set generator), its attention camera (a follow camera part),
   its moves as Work acts. THE DESK BASE (desk, Letter, the episode desk) IS ON THE WORLD AND OPENING PARTS too: its world, stage and
   stand-in its world part's, its name and fades its opening part's (`opening_at`, `followed()`; the name in the pad's ink through
   `title()`), its lamp and fill its own. Next: pop-up (on the book base), the desk's set (DeskLook as a set generator), Dispatch's set.

   In short: its verbs as laws (`strokes`, `taps`, `ring`), `ActPlan`'s placing, handing and
   clearing as Work's; its set, environment inputs, cameras and card rows as `data/formats/studio.json`; its own parts the flip screen,
   the head camera and the fur. the studio's definition, `WorldRows` and `HandActs` deleted.
3. **Dispatch.** Its moves as Work acts (places in the eye's frame, `buzz`, the slide-out); its packer a set part; its terminal, radar,
   receiver, scope, SDR, censor and nested show its own parts. `DispatchFormat` and `DispatchRows` deleted.
4. **The desk family** (desk, Letter, episode desk, pop-up): marks as `write`/`point`/`taps` with a progress curve; ink, pad, page turns
   and spreads its parts.
5. **Table.** Its parts off TableWork (physics, paint, sheets and ink, liquids, plumes and air, assembly, the game); TableWork deleted.
6. **The reading formats** (book, notebook, tablet, comic, full, auto, likeness) as definitions of page and follower parts.
7. **The rules** (docs.py): no script extends `Format`; a format's folder defines no laws, verbs, act parser or scheduler; the show
   audit runs on every format with a set, read off the registry.

**Risks the gates hold.** Determinism (twins pose on the bake's thread; hashed seeds), worker builds (`table_thread_check`), frame cost
(Studio a lookup, `studio_track_check`), sound made ahead. Pinned by: table_work_check, table_work_live_check, physics_check,
work_sounds_check, box_clip_check, paint_check, assembly_bake_check, dice_bake_check, work_steps_check, puppeteer_tools_check,
studio_track_check, studio_audit_check, studio_script_check, studio_live_check, gesture_check, keep_out_check, show_audit_check,
dispatch_audit_check, dispatch_check, dispatch_seek_check, dispatch_sounds_check, episode_desk_check, letter_check, pen_pace_check,
`episode_bake_probe.gd --audit`, `work_arrival_probe.gd`.

**Testing.** Each step runs the gates it reaches; the full suite runs once at the end, its failures watched as they land.

---

# Round four: everything else as data (after formats)

(Done on the way: the voice host is one tree - `hosts/voice/train/` the training scripts in their own environment, sharing the host's
`reports.py`. The desk's things are shipped props: each `DeskLook.THINGS` kind a `PropMakes` role whose own make is
`data/props/<kind>.prop.json`, the code recipes gone; the index cards' words and the dog tag's name stay the desk's (the tag's prop
says where a name goes, `engraving`); a desk thing's Choose… opens the Dex on every prop that may play it. Open: many props in one
role at once - several pens a scene sets out, each playing "pen".)

**Status.** Decided, not begun (2026-11-28): the user's direction - "<thing>-as-data is going to be the correct approach here, long
term". Each system's mechanism becomes a generic engine with a schema; its specifics move to data (rows checked by docs.py, or JSON
in `data/`); a true algorithm is a named primitive the data chooses and sets, never code in JSON. To survey and move, once formats are
data: the default environmental sounds and what is heard round a scene (`Soundscape`, `Surroundings`' sound elements), volumetric
effects and what drifts in the air (`Effects`, fog and shafts), the sound generators (`SoundEffects` patches, `WorkSounds`,
`DispatchSounds`, `ContactSounds`' contact lanes, the music host's parts), and how words are said (`DeliveryBank`, inflection's rules).
Already part data: the Environment's elements, the delivery vocabulary, inflection's rule rows, the laws `Work` plays.
