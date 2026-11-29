# Running only the tests whose inputs changed

**Status.** Built: `scripts/check.sh` skips a test while nothing its traced run read has changed since it passed
(`scripts/gate_cache.py`, records in `dist/gate_cache/`, `--full` to run anyway), headless and GPU tests alike. The
author's judgment is awaited on whether a test is ever cached wrongly; a `--full` run now and then, and CI, are the check.

## Next
- `settings_check` writes the author's ghost.cfg and puts it back, so a test beside it under `--jobs` can run on its
  values in between (the cache refuses that pass, but the test ran). Run it alone or give it a scratch config.
- Lower the floor: every script the autoloads name is read by every test, so an edit there reruns the suite.

## Open
- Whether the cache ever keeps a pass it should not (judged from `--full` runs and CI).
