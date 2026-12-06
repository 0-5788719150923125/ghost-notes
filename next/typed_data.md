# Typed data

**Status.** Proposed, not begun. Every declaration is typed (small_core.md), but what passes between scripts is still mostly a
bare `Dictionary`. 2,149 functions return a `Dictionary`, 1,178 an untyped `Array` and 6 a typed one, and code reads values
by string key 36,847 times, 21,487 of them in `world/`. A misspelled key or a changed shape reads as null, silently, wherever
it is read, so a fix can reach one reader and miss the rest. The aim: the shapes passed around most become typed records,
checked once where they enter. Inside, code reads fields.

## Next

The pilot is acts in `Work`. It goes on to props only if its measures hold.

1. **`Act` and `Track` records** beside `Work` (`world/`). `Motions.sanitize_acts` returns them in place of `{acts, notes}`
   dictionaries, and `Work._take_acts` keeps them. What the work adds to a track (`_ch`, `_wi`, `_ti`, `_copies`, `_open`) is a
   field of the record, never a key added on the side.
2. **Work's reads on fields**, then each member's hooks typed (`work_track_taken(act: Act, track: Track)` and the rest), one
   member at a time: `WorkActs`, `HandsWork`, `WorkWriting`, `WorkAssembly`, `WorkGame`, `WorkPaint`, `WorkPhysics`. Each
   step deletes the dictionary code it replaces, and `work.gd` comes apart along its banners as it moves.
3. **The edge.** A record is written out only where it leaves: an episode's file, an agent's reply, a test's fixture. The
   JSON on disk does not change, so every kept episode reads as before.
4. **Held by:**
   - The tests that reach `Work`, run as the pilot lands: Table, Studio, the desk and the Dispatch audit, and the show audit.
   - A bake of kept episodes that comes out byte-identical (`tests/world/episode_bake_probe.gd`).
   - A new unit: an act with a misspelled field fails where it enters, naming the field. Its control, spelled right, is
     taken.
5. **Measured, before and after:** key reads and lines in `work.gd` and its members, a frame's cost and the bake's time
   (`tests/work_clock.gd`), and every mismatch the records catch on the way.

**Go on to props if** key reads fall, the lines do not grow much, the frame and the bake are no slower, and the records
caught something real. The prop is `Props.sanitize`'s output: its thing, parts and materials, read by `PropRig`,
`PropStudio`, the physics, the painter and the set.

## The rules

- **Checked once, where it enters:** an agent's tool call, a file read, a definition. An unknown field, a wrong type or a
  value out of range is an error that names it. An agent is told it, and a file's fault is a note on the episode.
- **A record is a class of its own** in the folder of the thing it describes, with typed fields and no dictionary bag. Where
  the code duplicated a dictionary (`duplicate(true)`), the record has an explicit copy.
- **Determinism and worker builds hold.** A record built on a worker is never waited for as its owner is freed (CLAUDE.md's
  rule on workers and `NOTIFICATION_PREDELETE`): the pilot includes a table built away from the tree.
- **One shape at a time.** Each step leaves the app working, deletes what it replaces and records the lines gone.

## Measures

| Script | Lines | Reads by key | Functions returning `Dictionary` |
|---|---|---|---|
| `work.gd` | 5,058 | 867 | 22 |
| `motions.gd` | 923 | 335 | 5 |
| `work_physics.gd` | 6,195 | 1,641 | 12 |
| `work_paint.gd` | 6,712 | 1,213 | 19 |
| `work_game.gd` | 2,023 | 251 | 3 |
| `work_writing.gd` | 743 | 215 | 7 |
| `hands_work.gd` | 738 | 124 | 14 |
| `work_assembly.gd` | 1,013 | 109 | 3 |
| `work_acts.gd` | 402 | 27 | 2 |
| `props.gd` | 6,170 | 1,181 | 30 |

The most-read keys in `src/` are `kind`, `name`, `at`, `key`, `size`, `t0`, `thing`, `id`, `t1`, `from`, `to`, `parts` and
`materials`: the act's and the prop's fields. `work.gd` changed in 23 of the last 60 commits, more than any other script.

## Open

- Records as RefCounted classes, or a typed array per field where a frame reads many of them: classes first, measured.
- An agent tool's argument schema generated from the record, so validation and the tool's words cannot drift apart.
- Whether `Props.sanitize`'s output, which is not JSON-safe, becomes the prop record or stays beside it.
- After props, by measure: a table's plan (`TablePlan`), an episode step's files, the sticker book's pages.
