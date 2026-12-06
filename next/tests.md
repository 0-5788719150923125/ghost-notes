# Faster tests

**Status.** Under way. The suite ran 105 minutes serially: six scenario tests were 46 of them (table_place, paint, dispatch,
physics, soundscape, letter), 48 mid-size tests 33, and 216 small tests 26 - mostly each small test's own process (Godot started
and every script it names compiled). Pure tests run as units now, one process a folder (`tests/<folder>/<folder>_units_check.gd`,
tests/unit_case.gd, tests/run_units.gd); a test that sweeps whole scenarios says `## Tier: scenario` and runs with `--scenario`
(CI) or `--for` its own folder; the visualizer scenes' behavior tests are gone; the long sweeps are shorter. A test's `_ok` and
`_fails` come from its base: `tests/check_case.gd` for a test run as a script, `tests/probe_case.gd` for a boot probe,
`tests/unit_ok_case.gd` for a unit.

## Next

- The long tests made to do less, each by what its time goes to (`paint_check` prints each group's): CI runs four at a time and is
  bound by the whole suite's time (105 minutes in 28), never its longest test - paint 17 minutes, dispatch 6, physics 5, table
  place 4, soundscape 4, table wash 4, letter 3. Each sweep cut to the least that still holds its property and its control.
  Where it goes now: paint's `_held` 141 s (the sponge's every vertex against the face at three moments of each key, stippled and
  blended), `_paints` 98, `_kept_clear` 78 (each pose's planned depth also says which poses are clear), `_picture`, `_paced_ways`
  and `_details` 63 each; dispatch's `_layout` 62 s (forty desks, its thresholds counts over them), then `_roots_clear`;
  physics spread thin over 80 checks, the longest `_carried` 18 s.
- The impure mid-size tests (box_clip, deck_turns, table_light, assembly_bake, cards, doc_sync, notes_list) looked over for what a
  unit could hold instead.
- The 198 tests that still write an `_ok` of their own: 2 count their checks as they go (`head_lane_unit`, `head_plan_check`)
  and keep theirs. Whether the rest take the base's is the author's call, since each log would change: 43 print as the bases
  do but keep their failures in a list printed at the end, 117 print only a failure, and 36 keep the list alone.

## Decided

- No memory-aware parallelism: the machine is short of memory and its processor busy; the time comes back by doing less.
- A unit is pure: no tree, no frame, no Director. A check that needs them is a test of its own.
- A control has only to show the failure: it is looked at sparsely (the deepest of a few places is no deeper than of all) or
  grown until it fails once; the property it guards keeps its whole sweep.
