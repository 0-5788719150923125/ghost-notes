## app_reach - the app's own main and the parts a probe reaches through it, typed: a probe that opens the app (a boot probe;
## main names autoloads, so a `--script` test cannot) names its main `App.Main` and its parts through these, so one that moved
## fails as the probe compiles, never as it runs.
##
## Use: `const App := preload("res://tests/app_reach.gd")`, then `var main := App.made()` (not yet in the tree),
## `App.open(main, path)`, `App.chrome(main)`, `App.panel(main)`, `App.reading(main)`, `await App.probed(main)`.

## main.gd has no class_name: the autoloads and the notes list name what they open by path ([constant Main.CHROME]).
const Main := preload("res://src/app/main.gd")


## The app as it boots, made from its scene, not yet in the tree.
static func made() -> Main:
	return preload("res://scenes/main.tscn").instantiate()


## The notes list, while no note is open (null once one is).
static func notes(main: Main) -> NotesList:
	return main._list if is_instance_valid(main._list) else null


## A note opened from the notes list, as a click on its tile opens it.
static func open(main: Main, path: String) -> void:
	notes(main)._open(path)


## The furniture every mode gets, as the desktop builds it.
static func chrome(main: Main) -> Chrome:
	return main._chrome


## Until the Setup panel's look at the machine is in (at most 30 s, measured). What it finds missing opens that panel, and one
## panel stands above the row at a time: a test that opens another (the Agents, the Graphics) waits for this first.
static func probed(main: Main) -> void:
	var setup: DepsPanel = chrome(main).environment
	var t0 := Time.get_ticks_msec()
	while setup._rows.is_empty() and Time.get_ticks_msec() - t0 < 30000:
		await main.get_tree().process_frame


## A note with nothing attached to it, while one is open.
static func panel(main: Main) -> NotePanel:
	return main._note_panel


## The reading's panel, while a reading or a table show is up.
static func reading(main: Main) -> ReadingPanel:
	return main._generative
