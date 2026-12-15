## app_reach - the app's own main and the parts a probe reaches through it, typed: a probe that opens the app (a boot probe;
## main names autoloads, so a `--script` test cannot) names its main `App.Main` and its parts through these, so one that moved
## fails as the probe compiles, never as it runs.
##
## Use: `const App := preload("res://tests/app_reach.gd")`, then `var main := App.made()` (not yet in the tree),
## `App.open(main, path)`, `App.chrome(main)`, `App.panel(main)`, `App.reading(main)`.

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


## A note with nothing attached to it, while one is open.
static func panel(main: Main) -> NotePanel:
	return main._note_panel


## The reading's panel, while a reading or a table show is up.
static func reading(main: Main) -> ReadingPanel:
	return main._generative
