# Faster tests

**Status.** Under way. The suite ran 105 minutes serially: six scenario tests were 46 of them (table_place, paint, dispatch,
physics, soundscape, letter), 48 mid-size tests 33, and 216 small tests 26 - mostly each small test's own process (Godot started
and every script it names compiled). Pure tests run as units now, one process a folder (`tests/<folder>/<folder>_units_check.gd`,
tests/unit_case.gd, tests/run_units.gd); the visualizer scenes' behavior tests are gone; the long sweeps are shorter.

## Next

- Tiers: a test's header says `## Tier: scenario` where it sweeps whole scenarios; `scripts/check.sh` runs scenario tests only when
  asked (`--scenario`) or when `--for` touched their own folder, every other test as now.
- Each scenario test's sweep cut to the least that still holds its property and its control: paint by group (`--only`), physics
  by check (`--only`), dispatch and letter by desk; the full sweep kept for `--scenario`.
- The remaining pure tests as units (those the suite had not reached when the first were moved: take_length, tablet, word_match,
  strict_names, weather, table_prop, table_surroundings, timeline_kit, voice_blend, voice_party, voice_readers).
- New tests on the data-driven cores as units: a ten-line fixture handed to a pure function (`Format.assemble`, `SetPart.stand`,
  `AttentionPart.settle`, `PropMakes.spec`, `DeskLook.of`, `PenPace`, `ShowAudit`, `CameraFollow`, `WordMatch`, `Roll`) and its
  answer checked - no format mounted, no Director, no bake; each feature keeps one scenario test as the net.
- The impure mid-size tests (box_clip, deck_turns, table_light, assembly_bake, cards, doc_sync, notes_list) looked over for what a
  unit could hold instead.

## Decided

- No memory-aware parallelism: the machine is short of memory and its processor busy; the time comes back by doing less.
- A unit is pure: no tree, no frame, no Director. A check that needs them is a test of its own.
