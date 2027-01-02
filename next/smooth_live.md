# A live picture that stays smooth

**Status.** Thought through, not built. No learned 2D plane stands in for a 3D place here. What holds smoothness now is counted cost and paced drawing: `WorldBill` counts triangles and draws at the dearest moment, `WorldTiers` draws each copy by how tall it stands in the frame, `Thinned` keeps the least torn small drawing, `DetailGovernor` gives up detail before frames, and `SteadyPace` holds the most frames a second the machine keeps evenly. A playing table is not script-bound; the slow scenes are GDScript arithmetic, the worst four all `Terrain` (next/compute.md). Sixty is a degradation order, not a promise on any machine: the panels stay snappy and the picture gives way in a fixed order before a frame is late.

## Why no low-rank 2D stand-in

- A 2D plane cannot carry arbitrary 3D over a long run. Occlusion, cuts, reflections, transparence and view-dependent shade change faster than any hundreds-of-frames average learns them, so the average lags, smears and shows the hand-over.
- A direction is two angles plus a distance, and a spiral over the sphere samples every way of looking. Sampling is not compression: what each sampled way hits stays arbitrary, so occlusion, cuts and view-dependent shade survive any number of turns. What the spiral buys is an order to probe or to bake in, never a plane the scene fits on.
- An EMA over frames is memory without a model. It drifts on a pan, ghosts on a cut, and fails where it matters most: the first second in a new place, which is what a person judges.
- Diffusion caching reuses work across similar denoising steps. A live viewport has no such steps. Its frames differ by camera, clock and input, so a cache hit is rare and a near hit is a wrong picture held too long.
- Per-region techniques are the real part of the idea, and they are already data here: near, far and small each have their own drawing (`WorldTiers.draws`), each with its own shadows, thinning and hand-over band. What is new in the radial reading is eccentricity: sharp in the middle, approximated at the rim.
- Eccentricity fools the eye only within limits. The rim sees motion and flicker first, so a rim that pops or shimmers breaks the feel a steady rate was bought for. The middle of the frame is also not where the eye rests; without eye tracking it is only where the camera looks. A fixed center is a bet, not a gaze.

## Standing

- Built: paced drawing (`SteadyPace`, `StageGovernor`, `DetailGovernor`), counted cost (`WorldBill`, the tiers `budget`), coarse-to-fine rows (`WorldTiers.draws`, `Thinned`, `Rounded`, `Heaved`, `Tiles.kept`, `Tiles.chunk`, `EyeTrail`), kept work (`KeptStages`, `TextWalk.memo`, `PropBuilds`, `MeshFaces.held`, `ShowAway`), threaded work (`Workers.away`, `Workers.release`), the show in a process of its own (`StageFront`, `StageMain`), motion from the clock in the shader (`Movers`, `Traffic`, `Cycled`).
- Half-built: middle-vs-rim exists only as apparent size and `kept`, never as eccentricity on the frame; stale pictures exist only as whole-stage periods (`StageGovernor.PERIODS`), never as a per-region hold-or-mutate rule; duplicate slow asks in one bake both run (`KeptStages`: two that want one stage at once both make it).
- Built since: scene builders sample (`ForgePace`, in `FrameForge`): a build slower than two frames earns a hundred milliseconds of quiet, during which kicks only store the newest; light builders never notice, the first packet stays prompt, exports never ask.
- Unmeasured: the engagement of the governors on a machine that cannot keep up (this card can); the renderer-side processor time `StageGovernor` does not see; GPU-bound throttling, absent.
- Measured: light canvas scenes cost 2 to 3 ms of script a frame, terrain ones 51 to 91, all off the app's thread (`FrameForge`). The Props card's set_roles rows cost 154 ms a look on the app's thread, re-looked about once a second while something is being made or touched (`PropsCard.is_due`, `POLL`); one watching a show feels each look. Slow looks now wait while their rows' number is unchanged and something is being made (`PropsCard.look_paced`, `SetRoles.version`, ten seconds): touched, rested and first looks are as ever. The user's heaviest episode renders a quiet moment in 5.5 ms on the card, and its live script costs 2.5 ms a frame with no stalls here. A seeded town stands 1361 things at 2.5M triangles; at 1920x1080 the card draws it in 6.8 ms and the renderer spends 0.7, the window's own frame 0.2 to 0.4 at 4K, script 1.5 while playing. A painting episode played live runs 2.8 ms a frame on the thread, the worst 19, none over 50, no wait on its bake. The open note's app thread spends 0.3 ms of script a frame; its 29 frames a second under xvfb is the virtual display's copy, not the app. The two-process picture path costs a millisecond a shown picture on the window's thread (`StageFront._show`); the link reader's seconds are its own wait, on its own thread, not a block. The author's heaviest episode is drawn 17 times a second on the stage, usually 60 ms apart, the card 14 ms a picture, held to 15; about 45 ms a stage frame is unaccounted for and unmeasured. A newer episode heavy with creatures and crowds plays clean here: 2.1 ms a frame, nothing over 50, no wait on its bake.

## Next

1. Measure the live frame first (`scripts/profile.py`, `tests/scene/scene_cost_probe.gd`, `tests/world/table_render_probe.gd`, `tests/work_clock.gd`). This decides which step below is worth anything.
2. Cull on the CPU before touching the GPU: footprints not bounds, a square behind the camera costing nothing, far squares drawn chunked (`Tiles.chunk`, `Tiles.kept`), what the shot is of never thinned (`kept`, `EyeTrail`).
3. Keep coarse-to-fine as rows, not as learning: weight is faces times copies, the heavier gives way sooner (`WorldTiers.eases`, `crowd_of`), each drawing cut down from the finest until its outline moves half a pixel (`Rounded`, `Heaved`, `TieredProps.near_ways`), far things whole with no holes (`Thinned.torn`).
4. Reuse exact work, never approximate geometry: `KeptStages` keys a stage by how those it reads were written, `ShowState` writes the moment once a frame, movers work from the clock in the shader (`Movers`, `Traffic`, `Cycled`).
5. Pace, then lighten: `SteadyPace` steps down fast and up slow, `DetailGovernor` steps lighter after a heavy second and back only after long light ones, an export draws all of it.
6. One eccentricity experiment, after 1 to 5 hold: the tiers' ranges drawn in further at the rim than the middle, under `DetailGovernor`, with nothing built again (`EyeTrail`, `WorldTiers.eased`). It passes only where a blind look finds no pop, no shimmer and no tunnel: motion at the rim is the control that must fail first.
7. One small learning experiment, only on a measured costly shader function no baked texture can hold: fit it, compare milliseconds and worst error against the exact function, with a shuffled-weights control that must fail (next/compute.md step 6).
8. Slow card rows off the app's thread: a slow section's rows computed on a worker and shown when they land, the first paint staying synchronous. The rows ask for pictures only where they are taken, never taking one from the worker (`PropPictures.image`, not `of`; the pump touches the renderer). Held by the card's units (a look gate and a version matrix, no frames needed). A worker was judged and set aside: the picture pump and the held caches the rows read were written for one thread. A change no bump site names shows stale until a touch or a rest: new bump sites go beside the mutator that changes what rows read.

## How the contract holds

- The app's thread never does heavy work and never waits for it: loops over samples, words and files are a worker's (`Workers.away`), the thread takes only what comes back, and a worker is never waited for as its owner is freed (`Workers.release`). Nothing lists or builds on that thread that could be made before Play (`TextWalk.memo`, `PropBuilds`, `MeshFaces.held`, `Resting.shape_of`, `ShadowCasters.cut_of`).
- The show runs in a process of its own and the window never waits for it (`StageFront`, `StageMain`, `ShowAway`): what is asked of the `Director` is answered from what was last heard. Panels go up over frames (`Spread`, `NoteCards.build_over`) and a press shows as done at once.
- A frame gives way in this order, never by stalling: shadows shorten and go (`SunReach.of`, `FarShade`), far drawings step down and thin out (`WorldTiers.eased`, `TieredProps`, `Tiles.kept`, `Tiles.chunk`), the rim eases before the middle, motion runs from the clock in the shader (`Movers`, `Traffic`, `Cycled`), a region holds its last good picture rather than holding the frame, and the stage draws less often while a scene is heavy on the app's thread (`StageGovernor`), never the whole frame's time.
- Cost is counted, never timed: triangles and draws at the dearest moment, the same on any machine (`WorldBill`, the tiers `budget`). `SteadyPace` steps down fast after a heavy second and back only after long light ones; `DetailGovernor` does the same for lightness. An export draws all of it.
- CPU pays only at the margin: what was already worked out for the same inputs is served from what is kept (`KeptStages`, `TextWalk.memo`, `PropBuilds`, `MeshFaces.held`, `ShowAway`), and costs near nothing. Only what moved past its margin recomputes: a changed row, a tile newly in range, an eye past its widened range (`EyeTrail`), a frame cost past its band. The bands are the margin (`SteadyPace.DOWN_S`, `UP_S`, `LATE`, `DetailGovernor.HEAVY_FOR`, `LIGHT_FOR`): inside them nothing is rewritten, outside them the dearest change goes first and duplicates coalesce into one worker task per frame.
- A gate is a scalar where the blend is the picture, a conditional where work must be skipped: fades and eased tiers blend by a number (`EyeTrail`, `WorldTiers.eased`), while a skipped recompute skips whole (`KeptStages`, memos). A branchless blend runs both sides, so it hides a seam but never buys CPU back.
- A stale region is allowed; a late frame is not. What the eye is of is never given up (`kept`): degradation starts where attention is not, and freezing or mutating there is preferred to dropping pace everywhere.

## What adding this takes

1. Measure (small, done for this card): the live frame split, pinned spans, cold and warm (`scripts/profile.py`, `scene_cost_probe`, `table_render_probe`, `work_clock`, `app_frame_probe`, `episode_bake_probe --live`). What is left is a weak card's figures, and the engagement of the governors there.
2. CPU margin layer, scene builders done (`ForgePace`): what is left is the bake's (`KeptStages`): one in-memory ask per key while it runs, duplicates joined, dearest first, room capped as `KeptStages.room` caps it. Held by units plus a two-sided probe: a repeated ask costs once, a changed ask remakes its readers alone.
3. Eccentric tiers (the largest look risk): the tiers' ranges drawn in further at the rim than the middle, under `DetailGovernor`, plumbed as `EyeTrail` plumbs `eased`, set in `data/tiers/`, shown grayed on the card (`ShapedBy`). Passes only by blind look: no pop, no shimmer, no tunnel, rim motion as the failing control.
4. Stale-region rule (medium): each region holds its last good picture past its margin rather than holding the frame; what the shot is of never does (`kept`). Needs the per-region hold, its age cap, and the probe that watches a pan, a cut and a first second in a new place.
5. Keep the two experiments behind the above: the eccentric one first, the tiny-network one only on a measured costly shader function no baked texture can hold.

## Effort and keeping

- Order and size: measure first (days; scene draw measured: light scenes 2 to 3 ms, terrain ones 51 to 91 ms, all off the app's thread through `FrameForge`), margin layer next (scene builders done with units; the bake's left), eccentric tiers and stale regions after (each needs the author's eye, so each takes as long as judging takes). Nothing here needs the compiler question or the GPU move in compute.md; those stay separate.
- Keeping is rows, not code: tiers, bands and floors live in `data/tiers/`, `data/shaping/` and constants on cards, grayed where a person cannot set them. A new number arrives with its card row, its grayed display and its unit, never as a tuned constant in a body.
- What rots: bands tuned by hand for one machine, rim numbers judged once and never again, renderer-side cost unseen. Against that: budgets measured (`WorldBill`), floors explicit (`SteadyPace.LEAST`, `DetailGovernor` bands, `StageGovernor.PERIODS`), and probes that pin a span cold and warm.

## Decided

- Move the exact function to the GPU before approximating it with a network; never a learned stand-in in place of the solver or the scene.
- Live, detail goes before frames do; an export or a still has all of it.
- A look hit that shows is a frame hit: a rim that pops or shimmers spends the feel the steady rate buys.
- The contract is pace and order, not sixty everywhere: input answers, the picture degrades in the order above, and a machine that cannot hold sixty holds the most even rate under it (`SteadyPace.rate`).
- Concurrent bakes that want one stage both make it, and the last write stands: a stage is pure in its key, so the bytes agree, and joining would trade a rare recompute for waits.

## Open

- Which slowness matters most: the export, the live picture, the bake, or the agents.
- `Terrain` on the GPU means a new picture to judge: welcome, or is the same picture made faster worth more.
- A compiled kernel behind a narrow door, with the GDScript beside it as oracle and fallback: acceptable, and does it stop where the phone cannot build it.
- Where the floor sits: `SteadyPace.LEAST`, `DetailGovernor.HEAVY_MS` and `LIGHT_MS`, and how far the lightest tier may go before the picture is judged broken rather than smooth.
- How stale a region may sit and how strangely it may change while the middle stays live: a held picture, a stepped drawing, a frozen crowd, and which of those reads as broken first.
- Whether a learned gate ever beats a measured one: a scalar from cost and eccentricity against a row in `data/tiers/`, with a shuffled-weights control that must fail, and the skipped-work probe counting actual CPU saved, not branches avoided.

## To judge, by eye in the app

- Whether a lighter tier reads as smooth or as missing.
- Whether a hand-over shows as a line or as nothing (`band`, `crowd`).
- Whether a thinned far thing opens or vanishes as it recedes (`torn`).
- Whether a rate change is seen (`SteadyPace.DOWN_S`, `UP_S`).
- Whether a slow section's rows may rest seconds while worked on, showing stale progress, to never hitch the picture; or stay immediate, hitching it once a second.
