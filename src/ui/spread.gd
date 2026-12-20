extends RefCounted
class_name Spread

## Spread - a panel's building spread over frames, so the window never holds still for it: `await spread.breath()` between its
## parts goes on at once, or on the next frame once this one has had [constant MS] of it. Only where the show plays in a process
## of its own ([StageFront]); anywhere else a panel stands as it enters the tree.
##
## A panel built so says when it stands whole (`up`, `came_up`), and writes nothing of itself before that.
##
## Test: tests/reading/panel_spread_check.gd.

## How long a panel is built for in one frame.
const MS := 8
## A test's: spread as the app spreads it.
static var in_tests := false

var on := false
var _since := 0


func _init(apart: bool) -> void:
	on = apart and (in_tests or not ShowFeed.render_waits())
	_since = Time.get_ticks_msec()


func breath() -> void:
	if on and Time.get_ticks_msec() - _since >= MS:
		await (Engine.get_main_loop() as SceneTree).process_frame
		_since = Time.get_ticks_msec()
