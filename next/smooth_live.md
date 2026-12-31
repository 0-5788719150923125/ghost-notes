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
- Half-built: middle-vs-rim exists only as apparent size and `kept`, never as eccentricity on the frame; stale pictures exist only as whole-stage periods (`StageGovernor.PERIODS`), never as a per-region hold-or-mutate rule; the margin exists as bands, but duplicate CPU asks in one frame both run (`KeptStages`: two that want one stage at once both make it).
- Unmeasured: the live frame split the order depends on (compute.md step 1); the renderer-side processor time `StageGovernor` does not see; GPU-bound throttling, absent.

## Next

1. Measure the live frame first (`scripts/profile.py`, `tests/scene/scene_cost_probe.gd`, `tests/world/table_render_probe.gd`, `tests/work_clock.gd`). This decides which step below is worth anything.
2. Cull on the CPU before touching the GPU: footprints not bounds, a square behind the camera costing nothing, far squares drawn chunked (`Tiles.chunk`, `Tiles.kept`), what the shot is of never thinned (`kept`, `EyeTrail`).
3. Keep coarse-to-fine as rows, not as learning: weight is faces times copies, the heavier gives way sooner (`WorldTiers.eases`, `crowd_of`), each drawing cut down from the finest until its outline moves half a pixel (`Rounded`, `Heaved`, `TieredProps.near_ways`), far things whole with no holes (`Thinned.torn`).
4. Reuse exact work, never approximate geometry: `KeptStages` keys a stage by how those it reads were written, `ShowState` writes the moment once a frame, movers work from the clock in the shader (`Movers`, `Traffic`, `Cycled`).
5. Pace, then lighten: `SteadyPace` steps down fast and up slow, `DetailGovernor` steps lighter after a heavy second and back only after long light ones, an export draws all of it.
6. One eccentricity experiment, after 1 to 5 hold: the tiers' ranges drawn in further at the rim than the middle, under `DetailGovernor`, with nothing built again (`EyeTrail`, `WorldTiers.eased`). It passes only where a blind look finds no pop, no shimmer and no tunnel: motion at the rim is the control that must fail first.
7. One small learning experiment, only on a measured costly shader function no baked texture can hold: fit it, compare milliseconds and worst error against the exact function, with a shuffled-weights control that must fail (next/compute.md step 6).

## How the contract holds

- The app's thread never does heavy work and never waits for it: loops over samples, words and files are a worker's (`Workers.away`), the thread takes only what comes back, and a worker is never waited for as its owner is freed (`Workers.release`). Nothing lists or builds on that thread that could be made before Play (`TextWalk.memo`, `PropBuilds`, `MeshFaces.held`, `Resting.shape_of`, `ShadowCasters.cut_of`).
- The show runs in a process of its own and the window never waits for it (`StageFront`, `StageMain`, `ShowAway`): what is asked of the `Director` is answered from what was last heard. Panels go up over frames (`Spread`, `NoteCards.build_over`) and a press shows as done at once.
- A frame gives way in this order, never by stalling: shadows shorten and go (`SunReach.of`, `FarShade`), far drawings step down and thin out (`WorldTiers.eased`, `TieredProps`, `Tiles.kept`, `Tiles.chunk`), the rim eases before the middle, motion runs from the clock in the shader (`Movers`, `Traffic`, `Cycled`), a region holds its last good picture rather than holding the frame, and the stage draws less often while a scene is heavy on the app's thread (`StageGovernor`), never the whole frame's time.
- Cost is counted, never timed: triangles and draws at the dearest moment, the same on any machine (`WorldBill`, the tiers `budget`). `SteadyPace` steps down fast after a heavy second and back only after long light ones; `DetailGovernor` does the same for lightness. An export draws all of it.
- CPU pays only at the margin: what was already worked out for the same inputs is served from what is kept (`KeptStages`, `TextWalk.memo`, `PropBuilds`, `MeshFaces.held`, `ShowAway`), and costs near nothing. Only what moved past its margin recomputes: a changed row, a tile newly in range, an eye past its widened range (`EyeTrail`), a frame cost past its band. The bands are the margin (`SteadyPace.DOWN_S`, `UP_S`, `LATE`, `DetailGovernor.HEAVY_FOR`, `LIGHT_FOR`): inside them nothing is rewritten, outside them the dearest change goes first and duplicates coalesce into one worker task per frame.
- A gate is a scalar where the blend is the picture, a conditional where work must be skipped: fades and eased tiers blend by a number (`EyeTrail`, `WorldTiers.eased`), while a skipped recompute skips whole (`KeptStages`, memos). A branchless blend runs both sides, so it hides a seam but never buys CPU back.
- A stale region is allowed; a late frame is not. What the eye is of is never given up (`kept`): degradation starts where attention is not, and freezing or mutating there is preferred to dropping pace everywhere.

## What adding this takes

1. Measure (small): the live frame split, pinned spans, cold and warm (`scripts/profile.py`, `scene_cost_probe`, `table_render_probe`, `work_clock`). This decides every step after it.
2. CPU margin layer (one small module plus wiring): one in-memory ask per key per frame, duplicates joined, dearest first, room capped as `KeptStages.room` caps it, heard-as-made first. Touches `Workers`, `KeptStages`, `WorkWatch`. Held by units plus a two-sided probe: a repeated ask costs once, a changed ask remakes its readers alone.
3. Eccentric tiers (the largest look risk): the tiers' ranges drawn in further at the rim than the middle, under `DetailGovernor`, plumbed as `EyeTrail` plumbs `eased`, set in `data/tiers/`, shown grayed on the card (`ShapedBy`). Passes only by blind look: no pop, no shimmer, no tunnel, rim motion as the failing control.
4. Stale-region rule (medium): each region holds its last good picture past its margin rather than holding the frame; what the shot is of never does (`kept`). Needs the per-region hold, its age cap, and the probe that watches a pan, a cut and a first second in a new place.
5. Keep the two experiments behind the above: the eccentric one first, the tiny-network one only on a measured costly shader function no baked texture can hold.

## Effort and keeping

- Order and size: measure first (days), margin layer next (a focused build with units), eccentric tiers and stale regions after (each needs the author's eye, so each takes as long as judging takes). Nothing here needs the compiler question or the GPU move in compute.md; those stay separate.
- Keeping is rows, not code: tiers, bands and floors live in `data/tiers/`, `data/shaping/` and constants on cards, grayed where a person cannot set them. A new number arrives with its card row, its grayed display and its unit, never as a tuned constant in a body.
- What rots: bands tuned by hand for one machine, rim numbers judged once and never again, renderer-side cost unseen. Against that: budgets measured (`WorldBill`), floors explicit (`SteadyPace.LEAST`, `DetailGovernor` bands, `StageGovernor.PERIODS`), and probes that pin a span cold and warm.

## Decided

- Move the exact function to the GPU before approximating it with a network; never a learned stand-in in place of the solver or the scene.
- Live, detail goes before frames do; an export or a still has all of it.
- A look hit that shows is a frame hit: a rim that pops or shimmers spends the feel the steady rate buys.
- The contract is pace and order, not sixty everywhere: input answers, the picture degrades in the order above, and a machine that cannot hold sixty holds the most even rate under it (`SteadyPace.rate`).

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
