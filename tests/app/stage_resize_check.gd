extends "res://tests/probe_case.gd"

## stage_resize_check - an edge dragged sizes the stage once, when it stops ([StageFit], `main._follow_room`).
##
##   tests/run_boot_probe.sh tests/app/stage_resize_check.gd 120
##
## Through the real main scene, its stage up beside an open panel (which makes the show's size follow the window's shape): the
## window is made narrower in steps, several a frame, as a hand drags its edge. Held: the picture shown follows every step, at
## the show's own shape; the stage is given no size while it moves, and one, the room's own, after. The same for the panel's edge
## dragged. The controls: the stage sized at every step, as [method main._sync_stage_size] does it, is sized as many times as
## there are steps; and a resolution chosen sizes it at once.

const App := preload("res://tests/app_reach.gd")
const NOTES := "user://stage_resize_check"
## Wider than the show beside the panel by less than the panel: the room the show has is as wide as the window leaves it.
const WINDOW := Vector2i(1900, 900)
const STEP := 11                 # pixels
const FRAMES := 6
const STEPS := 3                 # steps of the drag a frame

var _sized := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	NoteStore.root = NOTES
	var win := get_tree().root
	win.size = WINDOW
	var main := App.made()
	add_child(main)
	await _frames(20)
	Director.set_frame("landscape")     # the shape this is measured in, whatever the author's settings hold
	main._stage_host()
	Graphics.overrides = {"resolution": 1080}
	App.chrome(main).claim_stage_side(&"drag", 420.0)
	await _still(main)
	var stage := main._stage
	stage.size_changed.connect(func() -> void: _sized += 1)

	var before := stage.size
	_sized = 0
	var followed := 0
	var shape := true
	for f in FRAMES:
		for i in STEPS:
			var was := main._stage_view.size
			win.size -= Vector2i(STEP, 0)
			followed += 0 if main._stage_view.size.is_equal_approx(was) else 1
			shape = shape and absf(main._stage_view.size.aspect() - 16.0 / 9.0) < 0.01
		await get_tree().process_frame
	_ok(followed == FRAMES * STEPS and shape, "the picture follows every step of the window's edge, its shape kept (%d of %d)"
		% [followed, FRAMES * STEPS])
	_ok(_sized == 0 and stage.size == before, "the stage is given no size while the edge moves (%d)" % _sized)
	await _still(main)
	_ok(_sized == 1 and stage.size == _room(main), "stopped, it is sized once, to its room (%d; %s in %s)"
		% [_sized, stage.size, _room(main)])

	_sized = 0
	for f in FRAMES:
		for i in STEPS:
			App.chrome(main).claim_stage_side(&"drag", 420.0 + 9.0 * float(f * STEPS + i + 1))
		await get_tree().process_frame
	var during := _sized
	await _still(main)
	_ok(during == 0 and _sized == 1 and stage.size == _room(main), "a panel's edge dragged: the same (%d, then %d)"
		% [during, _sized])

	_sized = 0
	for i in STEPS:
		win.size -= Vector2i(STEP, 0)
		main._sync_stage_size()
	_ok(_sized == STEPS, "the control: sized at every step, it is given a size at each (%d of %d)" % [_sized, STEPS])
	await _still(main)
	_sized = 0
	Graphics.overrides = {"resolution": 720}
	main._sync_stage_size()
	_ok(_sized == 1 and stage.size == _room(main), "the control: a resolution chosen sizes it at once (%d)" % _sized)
	Graphics.overrides = {}
	Files.remove_tree(NOTES)
	await _warmed()
	print("stage_resize_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


## The size the stage is to be drawn at in the room it has now.
func _room(main: App.Main) -> Vector2i:
	return Graphics.stage_size(main._frame_rect().size * get_window().content_scale_factor)


## Waits until the stage has nothing left to follow, by the app's own frames.
func _still(main: App.Main) -> void:
	await _frames(2)
	for i in 2000:
		if not main._stage_fit.due:
			return
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Waits for the card scripts main has the loader threads compile as the list comes up ([method NoteCards.warm]): quit in the
## middle of one, the engine says errors of every script that names it.
func _warmed() -> void:
	var paths: Array[String] = [App.Main.NOTE_PANEL, App.Main.READING_PANEL]
	for row: Dictionary in Components.REGISTRY.values():
		paths.append(String(row.get("script", "")))
	for path in paths:
		while not path.is_empty() \
				and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
