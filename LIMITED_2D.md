# Limited 2D: a brief for the proof of concept

You are picking up Ghost Notes' series "Mistakes Were Made" at a change of direction. Read this whole file before you touch
anything, then `CLAUDE.md`, then the files under "Read first". This brief names exact files, functions and numbers. Where it
says "verify", check the code before you act on it; where it says "decided", do not reopen it. If something here turns out
to be wrong about the code, say what you found, take the nearest path that keeps everything under "Decided", and carry on.
Do not redesign.

## What we are making

A proof of concept: one short demo episode of Mistakes Were Made, shown on a phone held upright, told the way The Banner
Saga tells its conversations. Painted people held still from the waist up, a painted place behind them, and life from small
things only: mouths on the voices, blinks, eyes that look, a face that changes on a word, hair and cloth drifting in the wind,
and a camera that cuts and travels between two speakers with the place sliding behind them in depth.

Two characters: Juno and Karma. One place. About a minute and a half.

## Why (so you do not undo it)

Every way of moving a body has been tried and judged by the author: a rigged drawing warped, paper dolls read as puppetry,
a 3D cel figure read as wooden, and a modeled 3D figure came out far from its sheet. What has worked every time is the
painter's still drawing: Juno is the same woman across views, a walk's four drawings and 24 faces. So the show is built from
what works. A body never moves between two drawings. Do not add body motion of any kind, however small it seems: no bob, no
breathing scale, no head tilt, no arm swing, no squash. The author has rejected each of these already.

The second constraint is cost. Each painting is a paid call to a painter. The whole-kit approach (about eighteen sheets a
character, painted up front) is over. A character is painted only as far as an episode needs.

## Decided - do not reopen

The author's decisions:

1. **Held paintings.** Bodies hold. What moves: the mouth, the eyes (blinks, looks), the face's expression on a beat, hair
   and cloth in wind, the camera, and the place behind in parallax.
2. **Waist up is the normal shot.** Talk is covered in singles from the waist up, nearer for a reaction. A whole figure is
   seen rarely: one wide picture to open a scene, a far shot, a transition.
3. **Portrait frame.** One speaker fills it, so the camera changes speaker often, by cut and by travelling.
4. **The place matters.** The background behind a single is painted for that framing, never a small crop of a wide picture
   blown up.
5. **Parallax,** most of all as the camera travels from one speaker to the next.
6. **Few paintings.** No kit painted up front. A drawing is painted when an episode first needs it, from the character's
   earlier drawings and what the moment is, and then kept for every later episode.
7. **Nothing built is deleted.** The 3D figure tools, the paper dolls, the rigged puppet and the Animation format stay as
   code. Only their entry points in the UI are hidden where they do not suit a 2D show.
8. **The demo is two characters,** Juno and Karma.

The design decisions made for you:

9. **It runs in the Table format,** on the note `~/repos/rift/animations/mistakes-were-made.md` (`format: use: table`,
   `frame: portrait`). The story's pictures are the sticker book (`StickerBook`), which already covers talk by code
   (`Coverage`), puts mouths on voices (`Speech`), blinks, lays expression and look stickers (`PoseBank.FACES`, `LOOKS`),
   takes the writer's acting beats (`Acting`) and swaps a body for its close drawing when the camera is close
   (`PoseBank.close_of`). You extend that. Do not build this in the Animation format (`AnimationPart`) and do not start a
   new format, part or pipeline.
10. **New code lives outside `src/legacy/`.** See "The legacy cap" below. This is the trap most likely to cost you a day.
11. **A waist-up scene is a camera angle,** a data row (`waist`) beside `wide`, `far` and the rest in
    `data/figures/sticker_book.json`. Its stage stands a person so tall that the waist-up frame is the whole painting, so the
    place is seen at full resolution behind a single.
12. **Wind is a mask and a shader on the held drawing,** the mask computed from files the bank already has. No painting, no
    agent and no new model is involved.
13. **Parallax needs no new painting.** The place's painting is the far plane; people and things already stand at depths.
14. **`Coverage` decides whom the camera is on and whether it cuts or travels there.** The book only draws what it says.

## The rules that bite here

`CLAUDE.md` has all of them. These are the ones this work will run into.

- **You never spend the author's money or press their buttons.** Never press Generate, never run a painter or a text agent,
  never run `--poses` without `--guides-only`, never write or paint a Reference card entry, never write the note's file.
  Everything in this brief is built and checked with what is already on disk. The author paints and generates.
- **Git writes are the author's.** Never stage, commit, `git mv` or `git rm`. Move a file with a plain `mv` and tell them.
- **The tree holds someone else's unstaged work.** These files are modified and are not yours: `rules/figures/designer.yaml`,
  `shaders/figure_cel.gdshader`, `src/world/figure_build.gd`, `src/world/figure_face.gd`, `src/world/figure_parts.gd`,
  `tests/world/figure_face_unit.gd`, `tests/world/head_wrap_unit.gd`. Do not edit, format or revert them. Run
  `git status --short` before you start: whatever it lists besides this file is not yours either. `python docs.py --check`
  reports `docs/structure.md` stale before you begin; `python docs.py` rewrites it.
- **The author runs the app from this tree while you edit.** Run `compile_check` right after every GDScript edit and never
  leave a file broken. `parse` (the editor scan) after adding or moving a `class_name`.
- **Every test is read-only,** and a probe never writes the author's library. Juno's kept bank
  (`user://library/puppets/Juno/poses/`) is read, never written, by anything you run. Work on a copy under `dist/` (a real
  disk; `/tmp` is a RAM disk).
- **Every word an agent reads lives in `rules/`,** never inline in code (`docs.py` fails one in code). A prompt never asks an
  agent for its reasoning, never names a game, a show or a living person, and says HOST, EPISODE and BEATS.
- **Data describes things; code describes behavior.** Every number below that is a taste (how far hair moves, how long a pan
  takes, how many new drawings an episode may ask for) is a field in a `data/` file or a documented constant, never a bare
  literal in the middle of a function.
- **Nothing heavy on the app's thread.** A picture is read on the worker that builds the book (`StickerBook.build`), never
  in a per-frame call. A material is made once, and a uniform is set only when its value changed.
- **The show is a pure function of show time.** No `TIME` in a shader, no stepping state, no random draw at draw time. A
  scrub, an export and the live show must draw the same frame.
- **Comments say what the thing is,** in present tense, short. No history, no dates, no quotes from this brief.
- **A test is two-sided:** its control must fail. When you change a rule a test holds, change the test to hold the new rule
  with a new control. Never delete a test to get a pass.
- **Do the edits yourself.** No subagents, no workflows.
- **No long renders and no full suite** while the author is at this machine, unless they say so. Run the tests that cover
  what you touched (`python3 scripts/tests_for.py PATH`), and `python docs.py --check` at the end.

### The legacy cap

`src/legacy/bespoke/` may only shrink. `scripts/autodoc/maps.py` holds `LEGACY_MOST = {"legacy/bespoke": (148, 82223)}`
(scripts, lines), and the folder is at exactly that today. `python docs.py --check` fails if the folder holds one line more,
and also if it holds fewer and the number was not lowered to match. `StickerBook`, `StickerPoses`, `TableEpisode`,
`TableProducer`, `GameTools`, `TablePrompts`, `PageLookTools` and `StepGraph` are all in that folder.

So:

- Put every new behavior in a script outside legacy (`src/stage/` for what a page draws and how a camera covers it,
  `src/world/` for what paints and what blows) and call it from the legacy script in as few lines as you can.
- Stage 1 moves two plain records out of the folder first, which buys you about a hundred lines. If you need more, move
  more code out (a whole inner class, a pure static), never squeeze lines.
- A script in `src/stage/` cannot name anything above it in the stack (`world`, `cartoon`, `legacy/bespoke`). `docs.py`
  checks this. Hand it plain values or typed records of its own folder.
- At the very end, set `LEGACY_MOST` to the exact counts `docs.py --check` reports.

## Read first

In this order. Do not skim the headers: they hold the traps.

1. `CLAUDE.md`, whole.
2. `next/animation_study.md`, whole: what was studied, what each technique is, and "Limited animation from a kit", which this
   work replaces in part.
3. `next/tabletop.md`, the Status paragraph: the table show's game and its sticker book as built.
4. `docs/design.md`: the rules of "A game at the table" and "Animation", and these contracts by their titles (CLAUDE.md's
   numbers for them are one off): "Nothing is worked out again per frame unless it changed", "Nothing heavy runs on the
   app's thread", "Play never waits on what could be made before it", "src/ is a stack of folders", "Every test is
   read-only", and the data rules from "Data describes things; code describes behavior" to "A file earns its place in data".
5. Headers, whole: `src/legacy/bespoke/sticker_book.gd`, `src/stage/coverage.gd`, `src/stage/cel_puppet.gd`,
   `src/stage/pose_bank.gd`, `src/world/pose_maker.gd`, `src/cartoon/acting.gd`, `src/world/winds.gd`,
   `src/legacy/bespoke/sticker_poses.gd`.
6. Data: `data/figures/sticker_book.json` (its `angles` and `shots`), `data/figures/kit.json`, `data/figures/poses.json`
   (the rows `bust` and `bust_talk`: `"frame": "waist", "of": "<pose>"`).
7. `python docs.py --who StickerBook`, and the same for `Coverage`, `CelPuppet`, `PoseBank`, `PoseMaker`, `Acting`: each
   lists its tests and the rules it owns.
8. Look at the real drawings with your own eyes before you write a line (the Read tool shows a PNG):
   `~/.local/share/godot/app_userdata/ghost/library/puppets/Juno/poses/sheets/sheet_0.png`, `guide_0.png`,
   `sheet_mouths_0.png`, and `bank.json` and `sheets/guides.json` beside them.

## What is on disk today (verified)

- Juno's bank has 8 cut drawings (`stand`, `recoil`, `recoil@low`, `stand@back`, `walk_1..4@profile`) and mouths and shut
  eyes for three views. It has NO close (`bust`), so today a close on her is a whole figure enlarged.
- Each cut drawing has, in `bank.json`: `image`, `scale`, `ground`, `head: {at, up, size}` (pixels in the drawing) and its
  `face` with fitted stickers. `sheets/guides.json` has, for each painted sheet, the guide it was painted over
  (`guide_K.png`: the construction figure and what it carries, on magenta) and each cell's `rect`, `pose`, `head`, `ground`.
  A guide's cell and its painted cell share coordinates.
- Karma has no Reference card entry, no model and no bank.
- The episode's references hold the look, Juno, her poleaxe, the place (the road out of Cobblewick at dawn), the wayside
  lamp and beats.
- 3D figure entry points in the UI: the Reference card's "3D figure…" button (`ReferenceCard._carries_buttons`), the Dex
  shelf "Figures, poses and actions" (`FigureShelf`), and the Animation format's Format card options Cast `figures` and Set
  `props` (`AnimationPart.FIELDS`).

## The work, in order

Seven stages. Finish and check each before the next. Stages 1 to 5 paint nothing and run no agent.

### Stage 1 - Make room, and put the 3D tools away

**1a. Move two records out of legacy.** `src/legacy/bespoke/sticker_page.gd` (`StickerPage`, 24 lines) and
`sticker_member.gd` (`StickerMember`, 80 lines) are plain records that name only each other and `FigureBody` (stage). Move
both, each with its `.gd.uid` file, to `src/stage/` with a plain `mv`. Change nothing in them but a header path if one is
wrong. Then `parse`, `compile_check`, `python docs.py`, and `scripts/check.sh --only sticker_book_check`. This is a pure
move: the check must pass exactly as before. Tell the author the two moves (they do the git side) and that the running app
must be restarted.

**1b. Hide the 3D figure entry points.** One answer, `FigureLibrary.offered()` in `src/world/figure_library.gd`: whether
the app offers 3D figures. It reads one key of `ghost.cfg` (`Settings.read("figures", "offered", false)`). No control is
added for it anywhere. Then:

- `ReferenceCard._carries_buttons` leaves out "3D figure…" where it is false. "Read again" and "Stand-in" stay: the stand-in
  is what a 2D drawing is painted over.
- The Dex leaves out the `FigureShelf` section where it is false. Find where the Dex gathers its `KeptShelf` sections and
  filter there, not inside the shelf.
- The Animation format's Cast `figures` and Set `props`: hide them only if `SchemaForm` already has a way to leave out an
  option or a field by a condition (look for one in other `FIELDS` rows). If it has none, leave these two alone and say so.
- Nothing else changes. A note already set to `figures` plays as it did. No figure script, data, rule, test or kept file
  is edited or removed, beyond that one function.

**Check:** `reference_card_check`, and whichever test covers the Dex's shelves (`python3 scripts/tests_for.py
src/world/figure_shelf.gd`). Add to `reference_card_check`: the button is absent where not offered (control: present where
offered).

### Stage 2 - Wind in the hair and the cloth

What blows is whatever of a drawing lies outside the body it was painted over: hair, a hem, a cloak's edge, a sleeve's
drape. What never moves: the face, the torso, the limbs, the hands, anything carried (Juno's poleaxe), and the stickers.

**2a. The mask, in the puppet host.** `hosts/puppet/rig.py`, in `poses(spec)`, writes for each cut drawing a gray picture
the drawing's size, `cels/<pose>.sway.png`, and names it in the drawing's entry of `bank.json` as `sway`. For each pixel:

- 0 where the drawing is clear.
- 0 on the body: wherever the guide's cell is not the key color (the construction figure and every carried shape), grown by
  4% of the figure's height.
- 0 inside the head: a disc at the drawing's `head.at`, of radius 0.62 of `head.size`. Check that radius against the
  pictures: it must cover Juno's whole face and leave her hair outside.
- 0 above the head: everything past the top of that disc along the head's `up`. A halo, a hat, a horn or a raised blade is
  never on the guide, lies far from the body and would otherwise blow hardest. Juno's halo is the case to look at.
- From there it rises smoothly with distance from the body, reaching 1 at 14% of the figure's height.
- Blurred a little (about 1% of the figure's height), so there is no edge to see.

Each share is a named constant at the top of that section of `rig.py`. What a character carries (Juno's poleaxe, a belt,
a bird on a shoulder) is drawn on the guide in gray, so it counts as body already.

Add to `hosts/puppet/test_poses.py`: on a small made fixture (a guide cell with a body, a painted cell with a body and a
long strand to one side), the mask is 0 on the body and in the head disc and above 0.8 at the strand's tip. Control: with the
guide left out, the strand's root is no longer 0.

**2b. The drawing, in the puppet.** A canvas shader, `shaders/cel_sway.gdshader`, on `CelPuppet`'s drawing (`_cel`) only,
never on its face stickers:

- It reads the drawing's sway mask and shifts where each pixel is sampled from, along the wind, by mask times a small
  travelling wave. Uniforms: the mask, the wind (signed, along the picture), the show time, the reach.
- The reach at mask 1 in the strongest gust is 1.2% of the drawing's height, a field of a data row (see 2c), not a literal.
- A sample outside the drawing is clear, never a clamped edge pixel. The quad grows by the reach so a tip can pass the
  drawing's edge. Read how the drawing is cut (tight or with a margin) before you choose how.
- With no wind the picture is exactly the drawing.
- A drawing mirrored to face left (`flip_h`) must still blow the same way on screen as one facing right. Test this case.
- Time is a uniform the puppet is handed. Never `TIME`.

`PoseBank` reads each drawing's mask where it reads the drawing (on the worker). A drawing with no mask is drawn as it
always was. `CelPuppet` gains two members beside `shadowed` and `shade_t`: `wind` and `wind_t`. `CelPuppet` is in
`src/stage/` and cannot name `Winds`: it is handed numbers.

Before you write the material, read how the ink look is applied (`StickerBook.INK_SHADER`, about line 325 of
`sticker_book.gd`). A canvas item has one material. If the ink look is a material on each drawing, the sway must live in
the same pass or the ink look must be told apart; say which you chose.

**2c. The air of a place.** `data/figures/sticker_book.json` gains `airs`: rows `calm`, `breeze`, `windy`, each a wind as
`Winds.sanitize` reads one (`from`, `strength`, `gusts`, `every`) plus `reach`, with a `label` and a `blurb` for the host.
The schema for that file is in `StickerPoses`. A set may say its `air` when it is first named (beside `looks`); unsaid, it
is `breeze`. The book plans the wind once per set from the episode's seed (`Winds.plan`) and hands each puppet
`Winds.strength_at` signed by the wind's side, and the show time, as it poses the page.

**Check:** `cel_puppet_check` (a mask is handed to the material; no mask, no material; control: a drawing with a mask and
no wind has its reach at 0), `test_poses.py`, `sticker_book_check`.

**Look:** write a probe, `tests/stage/cel_sway_probe.gd`, modeled on `tests/stage/doll_pose_probe.gd`. It takes a bank's
folder and writes one sheet: the drawing, the drawing with its mask laid over it in red, and four frames across a gust. Run
it on a COPY of Juno's bank under `dist/`, cut again there so it has masks: the host is run as `python rig.py poses
SPEC.json`, the spec `{"layout": "<copy>/sheets/guides.json", "dir": "<copy>"}` (the layout names the kept bank's sheets and
guides by their full paths, which are only read), on the interpreter `RiggerTools` uses. Open the sheet and look. You are
done when her face, arms, poleaxe, halo and boots are still in all four frames, her hair and hem have moved a little, and no
edge of the drawing is clipped or smeared. Keep the sheet's path for your report.

### Stage 3 - The waist angle, the travelling camera, the place in depth

**3a. The angle.** A new row `waist` in `data/figures/sticker_book.json` `angles`:

- `person`, `horizon`, `feet`: start from `person: 1.8`, `horizon: 0.2`, `feet: 1.88`. They follow from the book's own
  numbers: a waist-up frame is 0.55 of a standing height (`shots.medium.tall`), so a person 1.8 set-heights tall is framed
  by about the whole painting. The feet are below the painting on purpose. Verify with the probe that `_member` and
  `_frame_on` behave with feet below 1, and adjust until a 175 cm person's waist-up single shows the painting from top to
  bottom with a little room over the head.
- `apart: true` (new): its cast stands a frame apart, so each is alone in a single.
- `parallax: 0.5` (new): how fast the place passes, as a share of how fast the cast passes.
- `ask`, for the painter of the place's picture at this angle. Say: the same place at eye level from a few steps away, as
  it is seen behind two people talking, waist up; a wide stretch of it, what stands behind heads and shoulders; no ground,
  no floor and no people; nothing bold in the middle where a head will be; a little softer and paler than a person would be
  drawn; the same light as the first view.
- `blurb`, for the host: the place behind people talking, each seen alone from the waist up; what a scene of talk is put up
  from.

Add `apart` and `parallax` to the file's schema in `StickerPoses`.

**3b. Standing apart.** In `StickerBook._lay_out` (and `_ranked`, which packs a row into the frame and steps it back),
a page at an angle that says `apart` stands its cast left to right across the painting's width, evenly, their middles at
least one frame's width apart where the width allows, all at the middle depth, the left ones facing right and the right
ones facing left. Nobody steps back and nobody overlaps. With more than three, spread them evenly and let them overlap:
that case is not this proof's, and you note it.

At an `apart` angle:

- There is no home shot. When the page comes up the camera is on whoever speaks first on it (the first listed where nobody
  does). A line by a voice the page does not show (the host) holds the single that is up: we watch someone hear it.
- Nobody turns round. `flip_of` turns everyone to whoever spoke last; at this angle each keeps the way they face.
- EVERYONE on the page is drawn by their close, the whole time. Today `close_cel` gives the close drawing only to the one
  the camera is on (`_on == d.key`) and the whole figure to everyone else. During a travel both people are in the frame, so
  that would show one of them change drawings in mid-move. At an `apart` angle `close_cel` answers the close for every
  member, whoever the camera is on.

**3c. Cut or travel.** In `src/stage/coverage.gd`, each shot `Coverage.shots` returns gains `pan`: whether the camera
travels to it from the shot before, or cuts. It travels when all of these hold, and cuts otherwise:

- the shot before is on someone else of the same page, standing next to this one;
- the pause before this line is at least `PAN_ROOM` (0.35 s), so the camera has silence to move in;
- the change before this one was a cut (never two travels running).

A travel takes `PAN_TAKES` (0.7 s), starts in the pause and lands within a tenth of a second of the voice. A cut keeps the
timing `Coverage` already gives it. Both are documented constants in `Coverage`. Add cases to `tests/stage/coverage_unit.gd`,
each with its control: a quick answer cuts; an answer after a rest travels; the change after a travel cuts.

In the book, `pose_at` already eases a frame from one to another for a page that says `glide` (`_lerp_rect`,
`Hands.smooth`). A shot that says `pan` moves its frame the same way from the frame of the shot before.

**3d. Closes without noise.** `StickerBook.sizes_of` picks an extreme close for the first very short turn on a page and
turns it off level, and makes every third close a head-and-shoulders. At an `apart` angle: waist up by default, head and
shoulders for a short turn as now, and never an extreme or a tilt unless the page asks (`shot`, `tilt`). An extreme close
on a waist-up drawing is enlarged four times and is soft.

**3e. Parallax.** Where a page's angle has `parallax`, the place's painting is drawn shifted by
`(frame's middle - page's middle) * (1 - parallax)`, so it lags the cast as the camera moves. A person or thing standing
nearer or farther than the middle depth shifts by its own size against the middle depth's, the same way: nearer passes
faster. Work through one case by hand and write it in the function's comment: with the camera 0.3 right of the page's
middle and `parallax` 0.5, the painting is drawn 0.15 to the right, and its edges stay outside the frame as long as the
frame stays on the set (`_inside` keeps it there). An angle without `parallax` is drawn exactly as today, so a wide page's
feet never slide on its ground.

Put the arithmetic in a static outside legacy (`src/stage/`), with a unit test of its own: at the page's middle the shift
is zero; at `parallax` 1 it is zero everywhere; control: at 0.5, off the middle, it is not.

**Check:** `coverage_unit`, `sticker_book_check` (add: at an `apart` angle two people's singles do not show each other;
control: at `wide` both are in the frame), `page_look_check`, `game_tools_check`.

**Look:** make an episode folder by hand under `dist/` as `tests/legacy/bespoke/sticker_look_probe.gd` reads one (its
header says what it holds): a `game.json` with one set and two pages (one `wide`, one `waist`) and two cast. Use Juno's
bank read-only for one, and for the other whatever seam the tests already use to give a character a bank (read
`sticker_book_check`'s BANK section). Use any painted place as the set and the same picture as its `waist` angle. Give the
probe a way to hear lines (who, from, to) so coverage runs: `sticker_book_check`'s TALK section shows how a `Speech` is
made from words. Then, with `tests/run_quiet.sh` and `--portrait`, write frames at: the wide page; a single on the first
speaker; the middle of a travel; the single on the second speaker; a cut back. Look at every frame. Juno has no close yet,
so she will be an enlarged whole figure and soft: that is expected here. You are done when each single holds one person
with the place behind, the mid-travel frame shows the place displaced against the people, and nothing shows an edge of the
painting.

### Stage 4 - The bank grows by need

**4a. The starter.** `data/figures/kit.json` becomes what every character is painted with before its first episode:
`bodies: [{"pose": "stand"}]` and `busts: [{"pose": "bust"}]`, and a new field `asked_most: 1`, the most new drawings one
character may gain in one episode beyond what its pages stand it in. Rewrite its `label` and `blurb` to say that. Its
schema is `PoseMaker.SCHEMA`. `PoseMaker.kit_of` returns the starter alone: it no longer adds
`CartoonMotion.doll_poses` (the resting habits). Leave `CartoonMotion` itself alone: the Animation format uses it.

**4b. What an episode needs.** `TableProducer._make_poses` sets `wanted` from `PoseMaker.kit_of(name)` today. It becomes,
in this order, each once:

1. the starter;
2. what the episode's pages stand the character in, in the view each is seen from: `TableEpisode.poses_for(k)` computes
   exactly this already (`poses_in`). Take out its last part, which adds every gesture a talking figure might move through
   (`moves`, `CartoonMotion.doll_poses`): bodies do not gesture by themselves anymore;
3. for a page at an `apart` angle, the close of the pose the page gives them, where there is one (4c), else `bust`;
4. what the acting asked for (4d).

Compute this list in one static outside legacy (in `PoseMaker`), taking the book and the bank's folder and returning what
would be painted, so a unit test can hold it without a painter. Add to `tests/world/pose_maker_check.gd`, on made fixtures:
a character with a bank like Juno's (a `stand`, no `bust`), in an episode of one wide page and one waist page, lacks `bust`
and that view's faces and nothing else; a character with no bank lacks the starter and its faces; control: the same episode
with a page that stands the first character in `sit` lacks `sit` too.

**4c. A close for a gesture.** `poses.json` has `bust` (the close of `stand`) and `bust_talk` (of `explain`), and
`PoseBank.close_of` maps the gesturing poses in `PoseBank.TALKING` to `bust_talk` and everything else to `bust`. Add rows
`bust_<pose>` with `"frame": "waist", "of": "<pose>"` for `crossed`, `chin`, `hips`, `point`, `shrug`, `recoil`, `clasp`,
`look_away` and `lean_in`, each with a `label` and a `blurb` in the style of the two that exist. Make `close_of` return
`bust_<pose>` where that row exists and the bank has it, and what it returns today otherwise. Update the unit that holds
`close_of`.

Add one new body pose for the demo, `swear`, and its close `bust_swear`: the right hand raised beside the shoulder, open,
palm forward, the other arm down, the body upright. Read how a row writes its turns and reaches (`chin`, `wave` and
`explain` are the nearest), then draw its guide and LOOK at it before you keep it: `pose_tool` with `--guides-only` draws
guides and paints nothing (its header has the line; it needs a display, `--log-file` and `nice`). Point `--guides-only`
runs at a copy of the bank under `dist/`, never the kept one: read how `PoseMaker.where` is set and whether the tool can be
told where; if it cannot, add `--where` to `src/world/pose_tool.gd`.

**4d. Who may ask for a new drawing.** Only two things may:

- The host's `picture` tool, for a page that stands someone whole. `GameTools._picture` refuses any pose outside
  `PoseMaker.kit_poses(who)` today. It becomes: any pose the bank holds is free; a pose that is a row of the vocabulary but
  not in the bank is taken while the character has asked for fewer than `asked_most` new drawings this episode, and refused
  after that with the list of what its bank holds (the reply's words go in `rules/table/` beside `no_pose`).
- The acting step, for a beat that turns the scene. It runs after the poses are painted (`TableEpisode.steps` order:
  `poses:K`, then `page_look`, then `acting`). The page look can already ask for a pose that nothing has painted, and it is
  painted after: read how (`TableEpisode.needs` for `poses:K` and `page_look`, about lines 769 to 780 of
  `table_episode.gd`) and let an acting beat's new drawing be painted the same way, under the same cap. Do not invent a
  second mechanism. A beat on a page at an `apart` angle that names pose P asks for P's close (`bust_P`), never the whole
  figure: nobody's legs are seen there.

Faces and looks are never counted: a face sheet is one painting for eight faces.

**4e. What the painter is handed for an asked drawing.** Read `PoseMaker._paint`. It hands the painter the character's
model and its first sheet. For a drawing asked for after the starter, also hand it the bank's nearest drawing (the same
view; for a close, the `bust`), and tell it in `rules/cartoon/poses.yaml` what that picture is: the same person in the same
clothes at the same size, to be drawn again with only the pose changed. Where the ask came from an acting beat, the beat's
one line of what is happening is passed along and told to the painter as the moment. Every sheet is still looked at by the
writer before it is cut (`PoseMaker.looker`): keep that exactly as it is.

**4f. Reuse before paint.** Verify what `image:set:K` does when the set names a place whose Reference entry already has a
painted wide picture (`TableProducer`'s sticker picture step; `TableEpisode.sheet_of` does this for a character's sheet).
If it paints the place again, make it take the Reference picture as the set's first painting where one exists, and say what
you found. A character's model (`image:model:K`) stays as it is.

**Check:** `pose_maker_check`, `game_tools_check`, `acting_unit`, `sticker_book_check`, `reference_card_check`. Several
controls in these hold the old rule ("only the kit can be named"): rewrite each to hold the new one.

**Report the count:** with the list from 4b, say how many paintings Generate would ask for in the demo episode for Juno
(expected: her close, and that view's face sheets) and for a new character (expected: one body sheet, the heads, the close,
the face sheets), and for the place. If the total for the whole demo is over 16, say where it goes before going on.

### Stage 5 - Bodies hold, faces act

In the book, a figure standing "as itself" is moved through gesture and rest drawings as the words go ("ITS PEOPLE MOVE AS
THEY TALK" in the header: `StickerPoses.moving`, the keys `CartoonMotion` writes, `cel_at`). That stops. A body shows the
drawing its page gives it until an acting beat names another (`Acting.over` already takes precedence where a beat is held).
What `CartoonMotion` still gives the book: blinks, lips, where a listener's eyes go, the look up before a slow answer.
Change what the book asks of it, not `CartoonMotion`.

Keep, and make sure each still works at the waist angle, by looking at frames:

- the mouth on the voice by shape (`shape_of`, the `<view>/mouth_<shape>` stickers), which leads the sound a little;
- blinks (`blink_of`);
- the expression and the look an acting beat names, on the word;
- the slow push while a shot is up (`PUSH`), and `still` for a silence held dead.

Rewrite the header's paragraphs that say otherwise, as what is.

**Check:** `sticker_book_check` (the section that holds "people move as they talk" becomes: a body keeps its drawing through
a line with no beat; control: with a beat naming another drawing the bank has, it changes on that word).

### Stage 6 - The words: rules, design, plans

Nothing an agent reads may still ask for motion. Keep every `{{placeholder}}`, every tool's argument names and every reply
key exactly as they are; change what is said. Read each file whole before you edit it, and read `rules/table/show.yaml`
for the vocabulary.

- `rules/table/game_master.yaml`, the `pictures` section and the `picture` tool's blurb. Today it tells the host that
  something changes on screen every few lines, that nobody stands in one place facing one way for a whole scene, that
  people walk between places on a `travel` page, and that a picture seldom holds a quarter of a minute. Say instead:
  - a scene is one place and whoever is in it; it may open on one wide picture so we know where everyone stands, and is
    then put up from the `waist` angle with its cast left to right, and held;
  - while it is up the show covers the talk by itself: whoever speaks is seen from the waist up, the camera cuts or
    travels to whoever answers, and whoever a line is said to is seen hearing it;
  - a new picture is for a change in who is there or where they are, never to keep the screen busy;
  - people hold still: how someone stands is chosen once for a scene; what changes is their faces, which the acting
    writes;
  - going somewhere is the next scene, already there; `travel` is for a journey that is itself the scene, and is rare;
  - every drawing a character does not already have costs a painting, the host is told what each character's bank holds,
    and a character may gain at most `asked_most` new ones in an episode;
  - a place indoors says `air: calm`.
  The strong shots stay as a vocabulary, with the same rule as now: plain most of the time, so they land.
- `rules/table/acting.yaml`: the writer acts with faces and eyes first, on the word. A beat may name any drawing the bank
  holds. It may ask for a new drawing only for a beat the scene turns on, within the cap, as a pose of the vocabulary and
  one line of what is happening.
- `rules/table/page_look.yaml`: the art director judges a scene of talk by who is on screen, who faces whom and whether the
  place reads behind them. It never restages to add movement, and never asks for a pose to vary a held scene.
- `rules/cartoon/poses.yaml`: the words for 4e.
- `scripts/autodoc/design.json`, the rule "A game at the table". Replace "A CHARACTER IS ITS KIT: every drawing of it
  painted once into its bank ... and nothing outside it shown" with: A CHARACTER'S BANK GROWS BY NEED: a starter before its
  first episode, then only what a page or a beat asks for, within the episode's cap, each painted from its model and its
  nearest drawing, looked at before use and kept for every episode after. Replace "NOBODY STANDS STILL A WHOLE EPISODE ..."
  with: BODIES HOLD AND FACES ACT: a scene of talk is singles from the waist up at an angle of its own, the camera cutting or
  travelling between them, the place passing behind in depth, hair and cloth in the place's air; a body changes its drawing
  only on a beat. Name the owners and the checks that hold each, as the other rules there do. Then `python docs.py`.
- `next/animation_study.md`: rewrite "Limited animation from a kit", "Next" and "Open" as what is and what is next. A
  `next/` note has a Status, a Next and what the author still has to judge; no history. `next/tabletop.md`: the Status
  lines about the kit and about the demo. `next/roadmap.md`: the lines "Animation" and "3D characters" (put away, kept).
  `next/figures_3d.md` and `next/figure_modeling.md`: one Status line each, that the tools are kept and their entry points
  hidden behind `FigureLibrary.offered()`.
- `CLAUDE.md`, "Status and goals": its last paragraph, "UNDER WAY", names this brief. Rewrite that paragraph as what is
  built (two lines at most, naming `FigureLibrary.offered()` as what hides the 3D figure tools), and leave the sentence about
  3D figures above it as it is. `CLAUDE.md` is not in the repository: edit it in place.

**Check:** `rules_unit`, `python docs.py --check`.

### Stage 7 - Close out

- Set `LEGACY_MOST` to the exact counts and run `python docs.py --check` until it is clean.
- Run every test named in this brief once more, together, with `scripts/check.sh --only "a,b,..."`.
- Do not run the full suite. Offer it to the author.
- Write your report (below).

## What only the author does

Put this list, as it stands at the end, in your report. None of it is yours to do.

1. Restart the app (two classes moved).
2. The git side of the two moves.
3. Replace three paragraphs of the note's guide, under "The pictures", and its Direction (texts below).
4. Add Karma on the Reference card and paint her turnaround alone, from its own Paint. "Paint the missing" would also paint
   her Faces and Mouths sheets and a panel for every beat; the show's bank paints its own faces.
5. Generate.
6. Judge: the singles, the travel between them, the place behind, the wind, the faces.

### The guide, "The pictures": replace three paragraphs

Replace "The story is told in pictures that move with it", "People never stand like boards" and "The camera is a
director's". Keep "Their hands are free" as it is.

> **The story is told in held pictures.** A scene is one place and whoever is in it. It opens on one wide picture, so we
> know where everyone stands, and after that it is told in singles: whoever is talking, from the waist up, the place soft
> behind them, the camera going to whoever answers. Whoever a line is said to is seen hearing it. When they go somewhere,
> the next scene is there. A picture shows the world of the game as the characters would see it, never the table or the
> people at it.
>
> **People hold still, and their faces do the work.** Each person holds one drawing through a scene: how they stand is who
> they are. A face changes on the word that changes it: the brows, the mouth, where the eyes go. A look away says what the
> words do not, and a look held too long is a joke of its own. A body changes its drawing only when the story turns on it:
> a hand raised to swear, arms crossed for good, a recoil. When nothing else moves, the air does: hair, a hem, a cloak's
> edge.
>
> **The camera is plain, so the strong shots land.** Singles from the waist up, nearer for a reaction or a line that lands,
> the camera travelling between two people in the pause before an answer. Now and then something stronger where the moment
> earns it: a face so close an eye is cut off by the frame, a shot from very far away with tiny figures in it, a frame
> tilted when something is wrong.

### The Direction for the demo episode

It keeps the oath from the one-character test, because its best moment is a person who cannot move, and gives Juno someone
to be caught in front of. It asks for nothing the pictures cannot do: nobody walks, nobody holds anything, and only one new
drawing is asked for.

> A short demo, not the pilot: 80 to 100 seconds from the first word to the last, about 210 words in all. Whatever the brief
> says of an episode's length, this one is that long, and nothing is cut short to get there: one small scene, whole.
>
> **What this demo is for.** Whether two people talking can carry a scene in held pictures: one at a time from the waist
> up, the camera going from one to the other, and everything that happens happening in their faces.
>
> **Who.** Tonight only Juno's and Karma's players could make it. They are the only two in the scene and the only two at
> the table besides Spencer; nobody mentions who is missing. Spencer is heard and never seen in a picture.
>
> **Where.** The road out of Cobblewick at dawn, beside a wayside lamp of the Lamplighter's: a lit lamp on a post, a mossy
> milestone, a hedge, the road. A light wind. One place for the whole scene, and nobody leaves it.
>
> **The situation.** Juno swears an oath over the lamp, as oaths are sworn, and the god of promises kept takes her at her
> word. Karma, who has never let a thing go, was standing right there and heard every word of it.
>
> **The shape.**
>
> - Spencer's one sentence puts the two of them on the road at dawn. Juno is already mid-speech: the hall of the Ashvanes,
>   the fire, the name. Karma has heard it before and says so, exactly, with the count.
> - Juno, stung, swears a new oath, here, over the lit lamp: she will not take one step from this place until the name of
>   Ashvane is cleared. Her hand raised. The flame in her eyes brightens.
> - Spencer, flatly, one short sentence: the Lamplighter has heard her.
> - Juno means to walk on. Nothing happens. Karma looks down at Juno's boots, then up at her face. A held look between
>   them, nothing said.
> - Karma says the oath back to her word for word, and stops on "this place". She asks Spencer how big a place is. Spencer
>   answers with one small exact fact about the flagstone Juno is standing on, and waits.
> - Karma works out what that allows, aloud, like a sum. It is correct, and it is worse. She rolls to be sure of one point
>   of the wording, and the die is seen.
> - Whatever the die says, Karma enters the oath in her ledger as a debt, says to whom it is owed, and wishes Juno a good
>   morning. Juno's face, held.
> - Spencer closes with one question, beginning "Will our heroes", and then, word for word: "Join us next time on Mistakes
>   Were Made."
>
> **Show it in their faces.** One wide picture first, the two of them small on the road with the lamp, so we know where
> they stand. After that the scene is put up once, from the waist up, and held: the camera finds whoever is talking, and
> stays on whoever is listening when Spencer speaks. Each of them stands one way for the whole scene. One new drawing is
> asked for tonight and no more: Juno with her hand raised for the oath. Everything else is a face: Karma's eyes down as she
> recites and up as she counts, Juno's look away when she hears her own words back, one flat stare held longer than is
> comfortable. Nobody walks, sits or picks anything up.
>
> **The talk.** Juno is sincere and a little grand, and stays sincere while it goes wrong. Karma is exact, unhurried, and
> not unkind: she is not mocking the oath, she is auditing it. Spencer is dry and leaves room after every line he says. The
> pauses are part of the length.
>
> No portal, no other characters, nothing set up for a later episode.

## Your report

When you stop, say, in this order and plainly:

1. What is built, stage by stage, and what is not, with the reason for each thing left.
2. Every place where this brief was wrong about the code, and what you did there.
3. The tests you ran and their results, word for word where one failed.
4. The paths of the pictures you looked at (the sway sheet, the probe's frames), and what you saw in each that is not right
   yet.
5. The count of paintings the demo's Generate would ask for.
6. The author's list, as it stands.
7. Every number you chose that the author should judge by eye, each with the file it is in.

## Left out on purpose

Do none of these. If one seems needed, say so in the report and stop there.

- Any motion of a body, a head or a limb, including breathing, bobbing, a head on its own layer, and walk cycles at full
  size.
- Generative video, image-to-3D, or any new model or dependency.
- The Animation format: wiring the waist angle, the wind or the travelling camera into `AnimationPart`.
- A Character card, a kit sheet on the Pipeline card, sending one drawing back from the UI.
- A painted foreground layer for a place, light from a flame falling on a drawing, soft focus.
- More than three people in a waist-up scene; a landscape frame.
- Inserts painted as pictures of their own.
- Which Reference card pictures "Paint the missing" paints.
- The 3D table itself: the dice, the room, the set dresser, the opening camera.
- Anything in the 3D figure code.
