extends RefCounted

## unit_case - a unit: a test's checks run in one process beside its folder's other units (tests/run_units.gd), never a process
## of its own, so the scripts they name are compiled once for all of them.
##
## Use: a unit is written as a test is - its checks in `_init` (or called from it deferred), each reported as it is checked, ending
## in `quit(code)` - and extends this script instead of SceneTree. It is pure: it names no tree, no frame, no Director; a check that
## needs them stays a test of its own.
## Why: most of a small test's time was its own process - Godot started and every script it names compiled - not its checks.

## What the unit ended with (`quit`'s code), -1 while it runs.
var exit_code := -1


func quit(code := 0) -> void:
	exit_code = code
