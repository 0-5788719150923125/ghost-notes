# Computing faster

**Status.** Thought through, not decided; nothing built. The scenes and a playing table are measured
(`tests/legacy/scenes/scene_cost_probe.gd`, `tests/world/table_render_probe.gd`): the slow scenes are GDScript arithmetic,
the worst four all `Terrain`; a playing table is not script-bound. An export's split is not measured. The author's
decisions on a compiled language, a saved bake and a picture judged again are awaited.

## Next
1. Measure an export's frame on a pinned span: our GDScript, the render's CPU side, the GPU, readback, MJPEG, Xvfb,
   x264 (`tests/work_clock.gd`, `viewport_get_measured_render_time_cpu/gpu`). Try `thread_model` 2 once. This decides which
   steps below are worth anything (it is also next/shipping.md's first step).
2. `Terrain` on the GPU: a static mesh, projection, light, fog and water in a vertex shader with show time as a
   uniform, a depth buffer in place of the painter's sort. Four scenes at once, the worst four; the author judges the
   picture again. Then any other pure function of show time the CPU writes per vertex each frame.
3. Islands for the physics bake on worker threads (`WorkerThreadPool.add_group_task`, a task per island over several
   substeps), deterministic by construction. A test bakes threaded and on one thread and compares them bit for bit.
4. `Particles` as a compute shader (`RenderingDevice`), in Jacobi form or by coloring, never Gauss-Seidel split across
   threads (live must equal export); drawn straight from the buffer it writes, its record made once and saved.
5. A compiled kernel, only if the author accepts the dependency: a C# spike on `Particles`' step behind one static call,
   the GDScript kept as its oracle and fallback. Done when four things are numbers: its real speed, the build step's
   cost in the tests, two runs building in one tree, and whether the phone exports without it. If clean, the solver
   (`WorkPhysics`, `Particles`, `RigidParts`, `Vessel`) next, then table builders if they prove to be script, then the
   simulation scenes; a table standing and a bake are the waits a person editing feels (next/editing.md). If not, the
   language question is closed.
6. One tiny-network experiment, only on a measured expensive shader function a baked texture cannot hold: fit it,
   compare milliseconds and the worst error against the exact function, with a shuffled-weights control that must fail.
7. Parareal with a learned coarse step, only if the bake is still the wait after 3 to 5.

## Decided
- Move the exact function to the GPU before approximating it with a network; never a learned simulator in place of the
  solver.
- Never most of the code in another language: only a few kernels behind a narrow door (scene geometry and the bake's
  solver), each with its GDScript beside it until a test holds them equal.

## Open
- Which slowness matters most to the author: the export, the live picture, the bake, or the agents.
- A compiled language for a few kernels (Godot's .NET build, a .NET SDK, a build step in every test, or a GDExtension):
  acceptable? And if a C# project cannot export for Android from the standard build, does C# stop there?
- A bake made once and saved, the one record live and export both read, instead of each process baking its own: what a
  GPU or parallel solver needs for live to equal export.
- `Terrain` on the GPU means a new picture to judge: welcome, or is the same picture made faster worth more?
