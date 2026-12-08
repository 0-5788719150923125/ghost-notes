# Typed data

**Status.** Under way. Acts, the work's own entries, the solver's, a rigid body's, a prop's parts, the sim's bodies, the
painter's skins and the sticker book's pages are records: `Motions.sanitize_acts` makes each act an `Act` and each track an
`ActTrack` where they enter, says a misspelled field there, and `Work` and every member read fields; the work's things, parts
and groups are `WorkThing`, `WorkPiece` and `WorkGroup`; the solver's solids, liquids and loose parts `Solid`, `Liquid` and
`LoosePart`. What passes between scripts elsewhere is still mostly a bare `Dictionary`: code reads values by string key about
36,000 times, most of them in `world/`. A misspelled key or a changed shape reads as null, silently, wherever it is read, so a
fix can reach one reader and miss the rest. The aim: the shapes passed around most become typed records, checked once where they
enter. Inside, code reads fields.

## Acts (built)

- **The records** (`world/`): `Act` (name, beat, length, under, its tracks and cues, what it takes at a hand's pace), `ActTrack`
  (every law's fields, the work's own - channel, part, thing, group, hand, copies, the pen's ends, what a point found - as
  fields, never keys on the side), `PointWay` (a circle's, a rub's or an aim's end's way; `ActTrack` extends it), `PathKey`,
  `ActCue`. A number that may be a formula is a `Variant` field.
- **Where they enter:** `Motions.sanitize_acts(raw, beats, notes)` returns `Array[Act]`; a field no act or law has is a note
  naming it and the fields there are (`_unknown`). A part's own acts (`WorkPart.looked`) are records made by `ActTrack.of`, which
  fails a key it has no field for. `to_dict` writes one out for a test or an agent's words; the JSON on disk is unchanged.
- **The members** read fields: every `WorkMember` hook takes an `Act` or an `ActTrack`. Studio's hand acts and Dispatch's plan
  acts are other shapes, still dictionaries.
- **Held by** `tests/world/act_records_unit.gd` (a misspelled field said where it enters, its control taken; each law read back
  as written; a copy its own), the tests that reach `Work`, and four kept episodes (painting, writing, building, a crucible)
  baked byte-identical before and after (`episode_bake_probe.gd --series`).
- **What the records caught:** a jitter's rate wrote over a turn's own rate (one key, two meanings); the found acts' copies and
  a path's clearance read a record as a dictionary, failing at run time where the compiler saw a `Variant`.

| | Before | After |
|---|---|---|
| Reads by key (`work.gd`, `motions.gd`, the members, the table's readers: 24 scripts) | 7,094 | 6,526 |
| ...in `work.gd` | 868 | 595 |
| Lines (the same scripts, and the records' 657) | 40,323 | 40,901 |
| A whole bake (theorem, 844 s of show) | 288 s, 290 s | 285 s, 286 s |
| A frame's work at 120 s (joker, CPU) | 2.13 ms, 1.86 ms | 1.99 ms, 1.76 ms |

## The work's entries (built)

- **The records** (`world/`): `WorkThing` (a thing the work moves, its surface and body found once when first asked),
  `WorkPiece` (a part that works), `WorkGroup` (a part's copies worked as one), and `PartWork` - how a part works, made by
  `PartWork.of` from what `Props._worker` hands on (joint, points, states, runs as `ActTrack`s, what it gives off, its box),
  read by the work, every member and `PropRig`. `Work.things`, `works` and `groups` are typed arrays of them.
- **What the records caught:** an empty `emits` read as a plume on every part (a test of the field's type, never of its
  being written); a Studio hand pose reading its track as a dictionary, from the acts' step.
- Held by the tests that reach `Work` (the world, table, Dispatch and Studio checks) and the four kept episodes, baked
  byte-identical. Reads by key in the work, its members, the solver and the table's preview: 4,617 to 4,200.

## The solver's entries (built)

- **The records** (`world/`): `Solid` (a part liquids, grains and bodies meet: what poses it, its field, where it is this frame
  and the two before, whether it moves or is there at all - the world `WorkPhysics` hands `Particles` and `RigidParts`),
  `Liquid` (a vessel's inside and what is drawn in it) and `LoosePart` (a free part lying loose, a body of its own as it falls
  and comes to rest). `Solid.of` makes one from a test's fixture, failing a key it has no field for; `copy` is the work's own
  copy of the solids, which any thread may read.
- **What the records caught:** a dip's plan and a cloud's water read a solid and a liquid as dictionaries, failing only as they
  ran (the crucible's dips planned none); a probe read a loose part's `box_built`, which nothing writes. A solid that never says
  whether it stirs stirs as it moves (`has_stirs`), as the dictionary's missing key did.
- Held by the same tests and four episodes, baked byte-identical with no script error. Reads by key in the physics, `Particles`
  and `RigidParts`: 2,251 to 1,366 (the physics alone 1,594 to 871).

## A rigid body's own (built)

- **The record** (`world/`): `PartBody` - a free part as a rigid body ([RigidParts]): its solids and their poses as built, mass,
  inertia and surface, and as it moves its middle, turn and velocities, the hand that holds it, what it sleeps on, what it is
  welded into, its seat. `RigidParts.bodies` is `Array[PartBody]`; a let-go trial steps a `copy`, and a kept bake's snapshot
  still writes each body's moving fields out by name.
- Held by the same tests and four episodes, baked byte-identical with no script error. Reads by key in `RigidParts`: 256 to 30.

## A prop's parts (built)

- **The record** (`world/`): `PropPart` - a part made safe, or a group of them: every shape's own fields, each read by its
  shape; `size` and `length`, a number for one shape and a pair for another, are `Variant`s, and what is written only where the
  agent wrote it (a flame's height, the lettering's numbers) is null until then. `Props.sanitize` still hands out dictionaries
  (what agents, files and tools work with); `Props.build` makes each part a record as it enters (`PropPart.list`), and every
  builder, `ShapeField`, a built thing's solids and faces (`Solid.part`, `PropRig.face_part`) and `Glass.of_face` read fields.
  Where a part is written out again - the lettering a node keeps, the physics' layout number - it is `to_dict`.
- **What the record caught:** a face's glass read as a dictionary in the browser's screen and the book's faces, failing only as
  they ran.
- Held by `tests/world/prop_part_unit.gd`, the world, table, Dispatch and Studio checks and the four episodes, baked
  byte-identical with no script error. Reads by key in props and the scripts it hands parts to: 1,416 to 1,162 (the rest are
  materials, built records and the made-safe dictionaries).

## The sim's bodies (built)

- **The record** (`world/`): `SphereBody` - a loose thing as `Particles` holds it: its spheres and where each lay as made, its
  middle and turn, whether it is whole and what it broke from, the hand that holds it, and where it bends or shows a surface,
  its links, offsets and surface. What may be there or not is said by a flag (`has_links`, `has_surface`, `has_anchor`) or a
  null, as the dictionary's missing key said it. `Particles.bodies` is `Array[SphereBody]`; a kept bake's snapshot writes each
  out by name (`to_dict`) and reads it back (`of`, which fails a key it has no field for).
- Held by `tests/world/sphere_body_unit.gd`, the world, table, Dispatch and Studio checks and the four episodes, baked
  byte-identical with no script error. Reads by key in `Particles`: 239 to 89.

## The painter's entries (built)

- **The records** (`world/`): `PaintSkin` - a surface the painter works: the part it is of as `Props.build` made it, the thing
  it is on and its frame, its design and what each element made of it, its canvases and stones, where it stands in the set
  (found once), its surface for a tool and what stands over it held clear; `PaintMade` - what an element's design made on it
  for one manner and size of tool: its program as planned and as laid, its rectangle, its cover and when each spot is laid, and
  once laid by the tool's own touches, the foot, built layers and tint, the touches and gaps a look found and what spilled.
  What a look may or may not have found is null until it has. `WorkPaint.skins` is `Array[PaintSkin]`; a made layer is kept by
  its key as before.
- **What the records caught:** a key written once and never read (a skin's `stones_made`).
- Held by the paint, table and world checks and the painted episodes, baked byte-identical with no script error. Reads by key
  in `WorkPaint`: 1,046 to 782.

## The sticker book's pages (built)

- **The records** (`world/`): `StickerPage` - a page as it is laid: its set and backdrop, its cast and things, its effects,
  whom it is close on, the stage's eye level and floor, where its row stands, its frame and subject and a close on each of its
  people; `StickerMember` - one of them made ready and laid: its sticker or its character's painted pose, its size, depth and
  rank, which way it faces, whose voice moves its mouth, whether it walks or moves as it talks, its head and its shadow.
  `StickerBook.layout` hands a page, null for none. The book is built on a worker, so a member's copy is field by field.
- Held by `tests/legacy/bespoke/sticker_book_check.gd` and the game's checks. Reads by key in `StickerBook`: 276 to 103.

## A light's rig (built)

- **The records** (`world/`, beside `Lights.Rig`): `Lights.RigLamp` (a lamp's light, place, energy as asked and fitted, flicker,
  and its look, color, strength and kind of flicker read once as it is built), `Lights.RigCaster` (a shadow out of the shot:
  what it moves about and how) and `Lights.RigScreen` (a screen's caster and whether it stirs) - what `Rig.tick` reads every
  frame, which parsed a lamp's color and looked its kind up anew each frame before.
- Held by the lights, table light, screen and desk light checks. Reads by key in `Lights`: 719 to 677 (the rest are the
  light as agents write it, made safe in `sanitize`, and a screen's pattern, whose keys are its shader's uniforms).

## The painter's tools (built)

- **The record** (`world/`): `PaintTool`, a tool as `WorkPaint.tool_of` finds it on its node - its kind, width, hairs, tip and
  grip, the ways it is held, its points and what of it touches the face, with `has_*` where a tool may lack one. No tool is
  null; the helpers a trip asks of one (`_contact`, `_contact_for`, `rinsed_ml`, `_trip_len`, `_pressed_into`) answer for none
  as they did for an empty one. `ToolView` reads it once per tool, as it read the dictionary.
- Held by the paint and desk checks and parity (joker, theorem). Reads by key in `WorkPaint`: 782 to 612.

## A liquid and its streams as they are baked (built)

- **The record** (`world/`): `LiquidState`, a liquid as `WorkPhysics` steps it (how much, its tilt and swirl, its color, its
  waves, the surface it shares, its last step's answer; `has_c` and `has_lw` once stepped). A checkpoint copies it
  (`copy`); the layout's number hashes it written out (`to_dict`), the same dictionary it was.
- **Its streams** (`world/`): `Parcel`, a little of a stream as it is poured - when and where it left, how fast, how much,
  its color, the liquid it came from, and when and where it landed (`t1`, `into`).
- Held by the physics, mug, liquid and work checks and parity (all four; the parcels by crucible and joker). Reads by key in
  `WorkPhysics`: 775 to 588.

## Next

What is read most by key now is what agents write, read where it enters and once more as it is built: a scene's light
(`Lights.sanitize`, then `build` and `summary` - an episode's file and an agent's words, read once a table), an element's design
(`Skins`: edited by agents' tools, a made layer keyed by its hash), a prop's materials and its parts as written
(`Props._sanitize_part`; built, a part is a `PropPart`), an assembly's steps (`Assembly`: agents' words in, a second process's
JSON out). A record there is worth it only where something reads it each frame or passes it far. Left as they are, measured: a
channel's timeline entries (`Work._chan`: a frame reads them as `Posed`, the plan hashes them to see what changed), Dispatch's
plan acts, Studio's hand acts, an episode's step files, the table's producer and prompts (words for agents).

## Where a frame's time goes

Measured with `scripts/profile.py` (a Studio episode playing live, `tests/legacy/bespoke/episode_bake_probe.gd --live`; an open note
idle in the real app, `tests/app/app_frame_probe.gd`): an open note at rest costs the app's thread about 1 ms of script a
frame; a Studio episode playing about 3 ms (5.4 under the profiler), of which the work's tick is about 1.5 ms (each part asked
whether it is settled, about 47 a frame at 7 us each; the shades; the liquids) and the sound about 0.3 ms. A record changes none
of it: a field reads as fast as a key. What keeps it there:

- the camera's list made safe once it changes, never each frame (`Cameras.InForce`);
- a baked frame read once per show time, never under the bake's lock for every part (`WorkPhysics.frame_at`: the app's thread
  waits on the bake's when the machine is busy), and once per part in its settled check (`_pose_in`, `_whole_in`);
- the shades laid only where they move;
- the sound's beds: a silent one left out of the step, its easing done at once (`Synth._asleep`); a sounding one made whole a
  step from its own noise, its state in locals (`Synth._bed_block`, 3.5 times a sample at a time); a jump's lead filled over a
  few ticks, never in one frame (`SynthPlayer.most`);
- the views a frame reads by part in typed arrays.

Left: the settled check is mostly calls now (`Work._settled`, each member's `work_settled`, the pose read): fewer only by
settling a frame's parts in one pass, its pose reading written a second time - not worth its lines at 0.3 ms. The sound stays
on the app's thread: at 0.3 ms a frame a worker's handover (what a step hears is asked of the live work, `WorkSounds.look`)
costs more than it saves.

Records, judged: a kept prop's handle becomes one (`prop_of` in seven props sources, read by the Props card, the viewer and the
library: made rarely, and a misspelled key there is a blank name or a lost hash, silently), once `prop_viewer.gd` is free. An
agent choice stays a dictionary: it is forwarded whole into each job's words (the edge), made safe once where it is made
(`NoteAgents._choice`). A device's cues stay dictionaries: each is a recipe's item, read by name by the sound set's data
(`Synth._val`'s `@name`).

## The rest, by kind

`src/` declares about 10,300 `Dictionary` and 7,600 `Variant`. Most are not records waiting to be made:

- **The compiler does not check a container's element type at the edge:** an untyped `Array` or `Dictionary` assigned to,
  passed as or returned as a typed one compiles (no warning, `unsafe_call_argument` at error included) and fails only as it
  runs, stopping the function; a wrong-typed append to a typed array is an engine `ERROR` that drops the value and fails no
  test; `for x: int in` an untyped array truncates a float; `map()` returns an untyped array (`filter`, `slice`,
  `duplicate`, a typed dictionary's `keys` and `values` keep the type). So no container is typed by a sweep: one is typed at
  its producer, and whatever reads it is run.
- **A `Variant` is mostly an untyped array's loop variable,** and the untyped arrays are mostly data from JSON or an agent:
  `JSON.parse` hands back untyped containers with every number a float, and what an agent wrote cannot be trusted to have
  its shape. Of 5,273 `for x: Variant` loops, 1,128 read each element `as` a type, 862 cast it, 227 open with an `is`
  guard. The way out is the rule below: a sanitize step that checks what enters hands out typed arrays or records, and its
  readers drop their casts. A loop whose first line was `var y: T = x` is `for y: T in` (the same checks, null and a wrong
  type alike, measured): every such loop outside files other work was changing is.
- **A dictionary used as a map gets its types where it is made and kept** (a cache, a member filled in one script): 11% of the
  dictionary names in functions are read by variable keys or iterated, and none is `Dictionary[K, V]`. Typed, a map reads 1.8x
  faster, and a typed array loops 1.5x faster; both only where a hot loop reads them.
- **Shapes made and read inside one script stay dictionaries:** the 5,651 dictionary literals with three or more keys have 2,514
  different key sets, most built in a single script (several values returned at once, a step's intermediate). An agent
  follows those without leaving the file. An inner class only where a shape crosses many functions in one large script.
- **Registry rows stay data:** 2,063 of those literals are rows (`label`, `blurb`, `default`, `type`, `range`), held by
  docs.py and `Types`.
- **Where agents and files write stays a dictionary, checked where it enters** (the rules below).
- **Shapes passed between scripts become records, as the ones above did.** Built in three or more scripts: an agent choice
  (`agent`, `effort`, `model`: 15 scripts across 10 folders, `NoteAgents.pick` and every maker), a kept prop's handle (`hash`,
  `materials`, `name`, `thing`: the shelves and each format's props, 7 scripts), a device part's cue (`t`, `what`, `at`: 11
  device parts and `TablePreview`) and its spans (`spot`, `t0`, `t1`, the same parts; with `world/`'s devices as kinds,
  next/small_core.md).
- **What a record costs** (Godot 4.7.2, best of three): a field reads as fast as a dictionary's key (0.144 against 0.153 µs
  for two reads), but making a class takes 2 to 2.6 times as long (0.98 µs with fields set, 1.26 µs through `_init`, against
  0.48 µs). A record pays in checks and in references a search can follow, never in speed. A shape made per sample or
  per particle each frame stays a dictionary or becomes typed arrays.

## The rules

- **Checked once, where it enters:** an agent's tool call, a file read, a definition. An unknown field, a wrong type or a
  value out of range is an error that names it. An agent is told it, and a file's fault is a note on the episode.
- **A record is a class of its own** in the folder of the thing it describes, with typed fields and no dictionary bag. Where
  the code duplicated a dictionary (`duplicate(true)`), the record has an explicit copy.
- **Determinism and worker builds hold.** A record built on a worker is never waited for as its owner is freed (CLAUDE.md's
  rule on workers and `NOTIFICATION_PREDELETE`).
- **One shape at a time.** Each step leaves the app working, deletes what it replaces and records the lines gone.
- **What the compiler cannot see:** a record read through an untyped `Array` or a `Variant` as a dictionary fails only when it
  runs. Type the array (`Array[ActTrack]`), and run the tests that reach the code.

## Open

- Records as RefCounted classes, or a typed array per field where a frame reads many of them: classes where a record is made
  once and read often; a class costs twice a dictionary to make ("The rest, by kind") and reads no faster, so a record is for
  its checks and its references, and speed is found by profiling ("Where a frame's time goes").
- An agent tool's argument schema generated from the record, so validation and the tool's words cannot drift apart.
- `Props.sanitize`'s output stays a dictionary beside the record (agents, tools and a set's placing edit it); whether a made-safe
  thing becomes a record of its own, its materials with it, waits on how often it is read.
- `TablePrompts.reader` is handed acts as `to_dict()`: words for an agent, the edge.
