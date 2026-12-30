# A live picture that stays smooth

**Status.** Thought through, not built. No learned 2D plane stands in for a 3D place here. What holds smoothness now is counted cost and paced drawing: `WorldBill` counts triangles and draws at the dearest moment, `WorldTiers` draws each copy by how tall it stands in the frame, `Thinned` keeps the least torn small drawing, `DetailGovernor` gives up detail before frames, and `SteadyPace` holds the most frames a second the machine keeps evenly. A playing table is not script-bound; the slow scenes are GDScript arithmetic, the worst four all `Terrain` (next/compute.md).

## Why no low-rank 2D stand-in

- A 2D plane cannot carry arbitrary 3D over a long run. Occlusion, cuts, reflections, transparence and view-dependent shade change faster than any hundreds-of-frames average learns them, so the average lags, smears and shows the hand-over.
- A direction is two angles plus a distance, and a spiral over the sphere samples every way of looking. Sampling is not compression: what each sampled way hits stays arbitrary, so occlusion, cuts and view-dependent shade survive any number of turns. What the spiral buys is an order to probe or to bake in, never a plane the scene fits on.
- An EMA over frames is memory without a model. It drifts on a pan, ghosts on a cut, and fails where it matters most: the first second in a new place, which is what a person judges.
- Diffusion caching reuses work across similar denoising steps. A live viewport has no such steps. Its frames differ by camera, clock and input, so a cache hit is rare and a near hit is a wrong picture held too long.
- Per-region techniques are the real part of the idea, and they are already data here: near, far and small each have their own drawing (`WorldTiers.draws`), each with its own shadows, thinning and hand-over band. What is new in the radial reading is eccentricity: sharp in the middle, approximated at the rim.
- Eccentricity fools the eye only within limits. The rim sees motion and flicker first, so a rim that pops or shimmers breaks the feel a steady rate was bought for. The middle of the frame is also not where the eye rests; without eye tracking it is only where the camera looks. A fixed center is a bet, not a gaze.

## Next

1. Measure the live frame first (`scripts/profile.py`, `tests/scene/scene_cost_probe.gd`, `tests/world/table_render_probe.gd`, `tests/work_clock.gd`). This decides which step below is worth anything.
2. Cull on the CPU before touching the GPU: footprints not bounds, a square behind the camera costing nothing, far squares drawn chunked (`Tiles.chunk`, `Tiles.kept`), what the shot is of never thinned (`kept`, `EyeTrail`).
3. Keep coarse-to-fine as rows, not as learning: weight is faces times copies, the heavier gives way sooner (`WorldTiers.eases`, `crowd_of`), each drawing cut down from the finest until its outline moves half a pixel (`Rounded`, `Heaved`, `TieredProps.near_ways`), far things whole with no holes (`Thinned.torn`).
4. Reuse exact work, never approximate geometry: `KeptStages` keys a stage by how those it reads were written, `ShowState` writes the moment once a frame, movers work from the clock in the shader (`Movers`, `Traffic`, `Cycled`).
5. Pace, then lighten: `SteadyPace` steps down fast and up slow, `DetailGovernor` steps lighter after a heavy second and back only after long light ones, an export draws all of it.
6. One eccentricity experiment, after 1 to 5 hold: the tiers' ranges drawn in further at the rim than the middle, under `DetailGovernor`, with nothing built again (`EyeTrail`, `WorldTiers.eased`). It passes only where a blind look finds no pop, no shimmer and no tunnel: motion at the rim is the control that must fail first.
7. One small learning experiment, only on a measured costly shader function no baked texture can hold: fit it, compare milliseconds and worst error against the exact function, with a shuffled-weights control that must fail (next/compute.md step 6).

## Decided

- Move the exact function to the GPU before approximating it with a network; never a learned stand-in in place of the solver or the scene.
- Cost is counted, never timed: triangles and draws at the dearest moment, the same on any machine (`WorldBill`, the tiers `budget`).
- Live, detail goes before frames do; an export or a still has all of it.
- A look hit that shows is a frame hit: a rim that pops or shimmers spends the feel the steady rate buys.

## Open

- Which slowness matters most: the export, the live picture, the bake, or the agents.
- `Terrain` on the GPU means a new picture to judge: welcome, or is the same picture made faster worth more.
- A compiled kernel behind a narrow door, with the GDScript beside it as oracle and fallback: acceptable, and does it stop where the phone cannot build it.
- Where the floor sits: `SteadyPace.LEAST`, `DetailGovernor.HEAVY_MS` and `LIGHT_MS`, and how far the lightest tier may go before the picture is judged broken rather than smooth.

## To judge, by eye in the app

- Whether a lighter tier reads as smooth or as missing.
- Whether a hand-over shows as a line or as nothing (`band`, `crowd`).
- Whether a thinned far thing opens or vanishes as it recedes (`torn`).
- Whether a rate change is seen (`SteadyPace.DOWN_S`, `UP_S`).
