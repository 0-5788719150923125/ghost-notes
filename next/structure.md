# The structure of `src/`

**Status.** Built: `src/` is a stack of folders one level deep, each script naming only its own folder and those below
(`FOLDERS` in `docs.py`, held by `docs.py --check`; docs/structure.md is the layout). The three big files that made
every fix risky are cut into parts; what stays big is mostly libraries of pure functions. What remains is the live
show's foundation and a handful of behaviors found in the code that are the author's to decide.

## Next
- A reading that stays open while its text arrives: `ReadingStream` takes its last planned chunk as the reading's end,
  so an open one pads silence while it waits (a stream that runs dry stops the session clock) and queues its outro only
  when it is closed. `ReadingPlan.make` with `from_sentence` and `ReadingJoin` already continue a take.
- The note owns the clock, the feeds and the seed, and hands them; then `ShowFeed.playing()`, the default a part reads
  when nobody handed it a feed, goes.
- A storyboard's third source beside the written and the seeded: a live queue that agents' rounds land on as data
  (an entry, a moment, a page, a line), the show playing on between rounds.
- Big files that hold state are read whole and cut along their banners where a part holds its own state
  (`mask_editor.gd`, and files grown since, such as `dispatch.gd`, `table_paint.gd`, `table_physics.gd`). A library
  of pure functions (`props.gd`, `layer.gd`, `lights.gd`) stays whole.
- One scheduler giving work a priority and a budget per frame, where `FrameForge`, the landscapes' repaint,
  `SimClock`'s tick and `AgentJobs` each do it their own way. A direction to cut toward: each part made a pure
  function of what it is handed and the time is one it could later run.

## Open
- Whether shaders move beside their scripts (a second, smaller move); they stay flat in `shaders/`, named by feature.

Each of these was found in the code and left because fixing it changes what a seeded show does:
- The fishing game: a throw's traits are tempered with the old genome and the new lineage (fixing it changes 15-26%
  of seeded throws).
- The wash: a jumper is never the card a hard blow struck last, so it is picked by speed alone.
- The comic: `LIVE_MAX` is `POOL`, though its doc says three, so the live-panel budget never binds.
- Layers: Volumetric's clouds drift without wrapping (a fog bank's edge slides into view after a minute or two);
  Cosmos never rolls its planet, Petals never uses its curl breeze, the bed's pools never read their band.
- Lights: a flock at the cap can come out one bird over it, and the seventeenth is never drawn.
- Props: a lathe with lobes is built with at least eight facets a lobe, so its `sides` are lost.
