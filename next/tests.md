# Faster tests

**Status.** Under way. Pure tests run as units, one process a folder (`tests/<folder>/<folder>_units_check.gd`,
`tests/unit_case.gd`, `tests/run_units.gd`). A test that sweeps whole scenarios says `## Tier: scenario` and runs with
`--scenario` (CI) or `--for` its own folder. A test's `_ok` and `_fails` come from its base (`tests/check_case.gd`,
`tests/probe_case.gd`, `tests/unit_ok_case.gd`). `scripts/check.sh` skips a test while nothing its traced run read has
changed since it passed (`scripts/test_cache.py`, `dist/test_cache/`, `--full` to run anyway). `scripts/green.py watch` runs the
stale ones behind the work, on a frozen copy of the checkout, and says only what fails.

`scripts/warm.py` runs units in a Godot kept open, with what changed loaded again: seconds, for the loop; the verdict is a cold run's.
A folder's units may be split into groups (`## Group: NAME`), and `tests_for.py` weighs a test's time with its reach. The scripts of the
largest loop are counted by `tests/core/loops_check.gd`: loading one loads them all. CI runs the suite in four shares
(`check.sh --part K/N`).

## Next

- The warm process in the running stage: a number of a tier or a law changed and seen in place. Never in the window, which one bad loop
  would hang.
- The long tests made to do less, each sweep cut to the least that still holds its property and its control. CI runs four
  at a time and is bound by the whole suite's time, not its longest test. The longest: paint (17 minutes; `paint_check`
  prints each group's time), dispatch 6, physics 5, table place 4, soundscape 4, table wash 4, letter 3.
- The impure mid-size tests (box_clip, deck_turns, table_light, assembly_bake, cards, doc_sync, notes_list) looked over for
  what a unit could hold instead.
- `settings_check` writes the author's ghost.cfg and puts it back, so a test beside it under `--jobs` can run on its values
  in between: give it a scratch config.
- A lower floor for the cache: every script the autoloads name is read by every test, so an edit there reruns the suite.

## Decided

- No memory-aware parallelism: the machine is short of memory and its processor is busy, so the time comes back by doing less.
- A unit is pure: no tree, no frame, no Director. A check that needs them is a test of its own.
- A control has only to show the failure; the property it guards keeps its whole sweep.

## Open

- The 198 tests that still write an `_ok` of their own: whether they take the base's, since each log would change.
- Whether the cache ever keeps a pass it should not (judged from `--full` runs and CI).
