extends RefCounted
class_name ViewReady

## ViewReady - a picture a scene shows from a second viewport (a camera's flip screen, a screen showing another camera's view) is
## part of the frame: once one is bound or bound again, the show holds ([method ShowFeed.wait_for]) until it has drawn, so a
## render never records the surface blank. A scene binds its views and says so ([method bound]); it lets go with the session
## ([method let_go]).
##
## Test: tests/studio/studio_live_check.gd.

## How many frames a bound view is drawn before the show goes on: a view another view samples (a picture mirrored with marks over
## it) takes a pass of its own. Counted as the main loop begins each frame, after the one before was drawn - so it holds alike
## under a real renderer, headless and in a render.
const FRAMES := 2

var _feed: ShowFeed
var _who := ""
var _left := 0
var _held := false


## Held for [param who] (as [method ShowFeed.wait_for] names it) on [param feed].
func _init(feed: ShowFeed, who: String) -> void:
	_feed = feed
	_who = who


## The views bound now: the show held until they have drawn [constant FRAMES] frames.
func bound() -> void:
	if _feed == null:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if not _held:
		_held = true
		_feed.wait_for(_who, true)
		tree.process_frame.connect(_drawn)
	_left = FRAMES


## Whether the show is held for views not yet drawn.
func holding() -> bool:
	return _held


## The hold let go at once (the session ending, or the views freed).
func let_go() -> void:
	if not _held:
		return
	_held = false
	_left = 0
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.process_frame.is_connected(_drawn):
		tree.process_frame.disconnect(_drawn)
	_feed.wait_for(_who, false)


func _drawn() -> void:
	_left -= 1
	if _left <= 0:
		let_go()
