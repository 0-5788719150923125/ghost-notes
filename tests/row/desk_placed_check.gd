extends SceneTree

## desk_placed_check - a desk's note keeps each thing once ([DeskRows], [Things], the `placed` facet): a letter's note whose desk
## block holds all five maps (`things`, `makes`, `turns`, `places`, `sizes`) opens on its panel to one entry a thing under
## `things:`, its turn, place and size beside its light, and a desk block holding only what is on it and what plays it.
##
##   godot --headless --path . --script tests/row/desk_placed_check.gd
##
## - Opened, the desk block keeps `things` and `makes` and none of the maps; each thing on the desk has its `placed` (turn, place
##   with where it was held, size) in its one entry, a candle's beside its light; a thing that set its own turn keeps it; one in
##   the maps that is not on the desk keeps nothing. The control: the note as it was written is told apart, and opened with no
##   store handed its desk keeps them in a plain store of its own.
## - The desk reads them back from the store, and the playing show's document has them by name, as the desk's rows had them
##   (`parts.desk_look`'s `turns`, `places` and `sizes`), whether its rows or a thing changed.
## - A thing taken off the desk loses its place and keeps its light (the control: before, it had both).
## - An old desk's code pastes to the same desk.
## - The facet's sizes are the desk's ([constant DeskLook.SIZED]); the control: its turns are not.
##
## At a table show's desk each episode keeps its things' entries ([EpisodeOwn], [method PartRows.things_for]; the episodes are
## tests/fixtures/episode_own's, read only, what is kept held in memory):
##
## - An episode's entries are its own: kept in its own, the first looked at taking the note's, the note's store and block keeping
##   none and the show handed them by name; a note's entry read again under `things:` is let go, never laid over them. The
##   control: with no episode up, the same turn is the note's.
## - A second episode begun from it carries them, an unlocked thing's still there to be seen; made again on Generate it lets its
##   entry go with the make it replaces. The control: the locked one given another make keeps its entry, and the episode before
##   keeps both.
## - An older episode's maps among its rows (tests/fixtures/episode_own/desk/1) are taken into its entries as it is read, a thing
##   off its desk dropped, and only once: one let go stays gone. The controls: the same rows with nothing held on the desk keep
##   every thing, and an episode kept in the new shape is read as it is.
##
## The library and the sketches are the test's own.

const ROOT := "user://desk_placed_check"
## A letter's note as an older build wrote it: its desk's maps keyed by each thing's name.
const BLOCKS := {
	"format": {"use": "letter", "parts": {"desk_look": {"seed": 42, "things": ["mug", "pencil", "taper"],
		"makes": {"mug": {"kept": "test mug", "v": "f661b9742965fc4c"}},
		"turns": {"mug": 35.0, "pencil": 120.0, "ruler": 10.0},
		"places": {"mug": [0.1, -0.2], "taper": [0.3, 0.1, 0.25, 0.1], "ruler": [0.0, 0.2]},
		"sizes": {"mug": 1.5, "ruler": 2.0}}}},
	"things": {"taper": {"light": {"strength": 0.6}}, "pencil": {"placed": {"turn": 200.0}}},
}
## What it opens to.
const OPENED := {
	"mug": {"placed": {"turn": 35.0, "at": [0.1, -0.2], "size": 1.5}},
	"pencil": {"placed": {"turn": 200.0}},
	"taper": {"light": {"strength": 0.6}, "placed": {"at": [0.3, 0.1, 0.25, 0.1]}},
}
const MAPS := ["turns", "places", "sizes"]
## The episodes made before (each with a plan), and an episode an older build kept, its desk's maps among its rows.
const SHOWS := "res://tests/fixtures/episode_own/shows"
const OLD := "res://tests/fixtures/episode_own/desk/1"
const KEEPS := "res://tests/fixtures/episode_own/7"
## A note shown at the desk: what is on it and the pencil's turn the note's.
const AT_DESK := {
	"format": {"use": "desk", "parts": {"desk_look": {"seed": 42, "things": ["mug", "pencil", "taper"]}}},
	"things": {"taper": {"light": {"strength": 0.6}}, "pencil": {"placed": {"turn": 200.0}}},
}

var _fails := 0
var _made: Array = []            # what the test built, freed as it ends


func _init() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


## Whether a note's Format block [param format] and its things [param things] keep each thing once: no map of the desk's in its
## block, each thing's place in its entry.
static func _one_entry_each(format: Dictionary, things: Dictionary) -> bool:
	var desk: Dictionary = ((format.get("parts", {}) as Dictionary).get("desk_look", {}) as Dictionary)
	return MAPS.all(func(k: String) -> bool: return not desk.has(k)) and desk.has("things") and desk.has("makes") \
		and things.values().any(func(e: Dictionary) -> bool: return e.has("placed"))


## A Format card opened on [param blocks] as a panel opens a note (the things first), on [param panel] (null: none); a table
## show's where [param episodic].
func _opened(blocks: Dictionary, panel: Node, episodic := false) -> Control:
	var ctx := {"reading": true, "blocks": blocks, "provides": ["episode"] if episodic else []}
	if panel != null:
		ctx["workspace"] = panel
		(panel.get("things") as Things).apply(blocks["things"])
	var card: Control = (load("res://src/show/format_card.gd") as GDScript).new(ctx)
	card.call("apply", blocks["format"])
	return card


func _run() -> void:
	var director: Node = root.get_node("Director")
	var scratch := ProjectSettings.globalize_path(ROOT)
	var was_library := Library.root
	Library.root = scratch.path_join("library")
	Sketches.root = scratch.path_join("sketches")
	var panel: Node = (load("res://src/reading/reading_panel.gd") as GDScript).new()
	var live := Words.new()
	panel.set("subtitles", live)
	var store: Things = panel.get("things")
	var card := _opened(BLOCKS.duplicate(true), panel)
	var block: Dictionary = card.call("capture")
	var desk_block: Dictionary = block["parts"]["desk_look"]
	print("  before: format %s\n          things %s" % [MiniYaml.emit(BLOCKS["format"]), MiniYaml.emit(BLOCKS["things"])])
	print("  after:  format %s\n          things %s" % [MiniYaml.emit(block), MiniYaml.emit(store.capture())])
	_ok(_one_entry_each(block, store.capture()) and desk_block["things"] == BLOCKS["format"]["parts"]["desk_look"]["things"]
		and desk_block["makes"] == BLOCKS["format"]["parts"]["desk_look"]["makes"],
		"opened, the desk block keeps what is on it and what plays it, and none of the maps")
	_ok(store.capture() == OPENED, "each thing on the desk keeps its place in its one entry, a candle's beside its light; the "
		+ "pencil's own turn kept; the ruler, off the desk, keeps nothing (%s)" % str(store.capture()))
	var plain := _opened(BLOCKS.duplicate(true), null)
	var plain_desk: DeskRows = (plain.call("own") as Object).get("_desk")
	_ok(not _one_entry_each(BLOCKS["format"], BLOCKS["things"]) and plain_desk.thing_turns() == {"mug": 35.0, "pencil": 120.0},
		"control: the note as it was written is told apart; opened with no store handed, its desk keeps them in one of its own")
	plain.free()
	# what the desk reads, and what the playing show reads by name
	var desk: DeskRows = (card.call("own") as Object).get("_desk")
	_ok(desk.thing_turns() == {"mug": 35.0, "pencil": 200.0} and desk.thing_sizes() == {"mug": 1.5}
		and desk.placed_by_hand("taper") == Vector2i(1, 0) and desk.placed_by_hand("mug") == Vector2i.ONE,
		"the desk reads them back from the store, the taper placed by hand across alone")
	var rows: PartRows = card.get("_parts")
	rows.put("desk_look", "card_text", "Hello")
	var shown: Dictionary = (live.document.get("parts", {}) as Dictionary).get("desk_look", {})
	_ok(String(shown.get("card_text", "")) == "Hello" and shown.get("turns") == {"mug": 35.0, "pencil": 200.0}
		and shown.get("places") == {"mug": [0.1, -0.2], "taper": [0.3, 0.1, 0.25, 0.1]} and shown.get("sizes") == {"mug": 1.5},
		"the playing show's document has them by name, as the rows had them, its rows changed (%s)" % str(shown))
	desk.set_thing_size("mug", 0.8)
	panel.call("_publish_things")
	shown = (live.document.get("parts", {}) as Dictionary).get("desk_look", {})
	_ok(shown.get("sizes") == {"mug": 0.8} and String(shown.get("card_text", "")) == "Hello"
		and not ((card.call("capture") as Dictionary)["parts"]["desk_look"] as Dictionary).has("sizes"),
		"a thing changed, the show has it by name and the block still keeps none (%s)" % str(shown))
	# taken off the desk: its place goes, its light stays
	var taper: Dictionary = store.capture()["taper"]
	_ok(taper.has("placed") and taper.has("light"), "control: on the desk, the taper has both")
	desk.set_thing("taper", false)
	_ok(store.capture()["taper"] == {"light": {"strength": 0.6}} and not desk.thing_places().has("taper"),
		"taken off the desk, it loses its place and keeps its light")
	# an old desk's code
	var old := {"seed": 42, "things": ["mug", "pencil"], "turns": {"pencil": 90.0, "mug": 15.0},
		"places": {"pencil": [0.05, 0.1, 0.02, 0.1]}, "sizes": {"pencil": 2.0}}
	var why := desk.set_code(BlockCode.encode(old, DeskRows.CODE_WORDS))
	var picks := desk.picks()
	_ok(why.is_empty() and picks["things"] == old["things"] and picks["turns"] == old["turns"] and picks["places"]
		== old["places"]
		and picks["sizes"] == old["sizes"] and not (store.capture()["mug"]["placed"] as Dictionary).has("at"),
		"an old desk's code pastes to the same desk, every thing it does not place as the desk lays it (%s)" % why)
	var size := Types.resolve(Facets.properties("placed")["size"])
	var turn := Types.resolve(Facets.properties("placed")["turn"])
	_ok(Vector2(float(size["min"]), float(size["max"])) == DeskLook.SIZED
		and Vector2(float(turn["min"]), float(turn["max"])) != DeskLook.SIZED,
		"the facet's sizes are the desk's (the control: its turns are not)")
	card.free()
	panel.free()
	live.free()
	await _episodes()
	for n: Node in _made:
		n.free()
	director.call("reset_show")
	Library.root = was_library
	Sketches.root = Sketches.ROOT
	print("desk_placed_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## What a playing show reads its document from ([LiveDocument]'s holder).
class Words extends Node:
	var document := {}
	var doc_version := 0


## A note's [constant AT_DESK] opened at the desk on a panel of its own whose episode up is [param folder] ("" none).
func _at_desk(folder: String) -> AtDesk:
	var at := AtDesk.new()
	at.panel = (load("res://src/reading/reading_panel.gd") as GDScript).new()
	at.live = Words.new()
	at.panel.set("subtitles", at.live)
	at.up.dir = folder
	at.up.number = 111
	# (a table show's way out, its episode the one up: made from the script by path, which names what needs the app)
	var shows := GDScript.new()
	shows.source_code = "extends \"res://src/reading/reading_publish.gd\"\nvar up: EpisodeFeed\nfunc feed() -> EpisodeFeed:\n\treturn up\n"
	shows.reload()
	var publish: RefCounted = shows.new()
	publish.set("up", at.up)
	at.panel.set("publish", publish)
	at.store = at.panel.get("things")
	at.card = _opened(AT_DESK.duplicate(true), at.panel, true)
	at.rows = at.card.get("_parts")
	at.desk = (at.card.call("own") as Object).get("_desk")
	_made.append_array([at.card, at.panel, at.live])
	return at


## The desk's maps as the playing show was last handed them.
func _shown(at: AtDesk) -> Dictionary:
	at.panel.call("_publish_things")
	return ((at.live.document.get("parts", {}) as Dictionary).get("desk_look", {}) as Dictionary)


func _episodes() -> void:
	var e1 := SHOWS.path_join("1")
	var at := _at_desk(e1)
	at.desk.set_turn("mug", 35.0)
	at.desk.set_thing_size("pencil", 1.5)
	await process_frame
	var own := EpisodeOwn.things_of(EpisodeOwn.read(e1))
	var shown := _shown(at)
	var kept: Dictionary = ((at.card.call("capture") as Dictionary).get("parts", {}) as Dictionary).get("desk_look", {})
	_ok(own == {"mug": {"placed": {"turn": 35.0}}, "pencil": {"placed": {"turn": 200.0, "size": 1.5}}}
		and at.store.capture() == {"taper": {"light": {"strength": 0.6}}} and MAPS.all(func(k: String) -> bool:
			return not kept.has(k))
		and shown.get("turns") == {"mug": 35.0, "pencil": 200.0} and shown.get("sizes") == {"pencil": 1.5},
		"an episode's entries are its own, the first looked at taking the note's; the note keeps none, the show has them (%s)"
			% str(own))
	var none := _at_desk("")
	none.desk.set_turn("mug", 35.0)
	await process_frame
	_ok(none.store.value("mug", "placed", "turn") == 35.0 and none.store.value("pencil", "placed", "turn") == 200.0,
		"control: with no episode up, the same turn is the note's (%s)" % str(none.store.capture()))
	at.store.apply({"taper": {"light": {"strength": 0.6}}, "mug": {"placed": {"turn": 90.0}}})
	at.card.call("apply", AT_DESK["format"])
	shown = _shown(at)
	_ok(shown.get("turns") == {"mug": 35.0, "pencil": 200.0} and at.store.capture() == {"taper": {"light": {"strength": 0.6}}},
		"a note's entry read again under things: is let go, never laid over the episode's (%s)" % str(shown.get("turns")))
	# a second episode, begun from it
	at.rows.set_locked("pencil", false)
	var e2 := SHOWS.path_join("21")
	at.up.dir = e2
	at.up.number = 222
	at.rows.shown()
	var carried := EpisodeOwn.things_of(EpisodeOwn.read(e2))
	_ok(carried == own and at.desk.thing_turns() == {"mug": 35.0, "pencil": 200.0} and at.rows.carried_from() == "1"
		and at.rows.to_replace("pencil") and not at.rows.to_replace("mug"),
		"a second episode begun from it carries its entries, the unlocked pencil's still there to be seen (%s)" % str(carried))
	at.desk.set_make("pencil", {"kept": "test pencil", "v": "f00"})
	at.desk.set_make("mug", {"kept": "test mug", "v": "f00"})
	await process_frame
	carried = EpisodeOwn.things_of(EpisodeOwn.read(e2))
	_ok(not carried.has("pencil") and at.desk.thing_sizes().is_empty() and (_shown(at).get("sizes", {}) as Dictionary).is_empty(),
		"the unlocked pencil made again on Generate lets its entry go with the make it replaces (%s)" % str(carried))
	_ok(carried.get("mug") == {"placed": {"turn": 35.0}} and at.desk.thing_turns() == {"mug": 35.0}
		and EpisodeOwn.things_of(EpisodeOwn.read(e1)) == own,
		"control: the locked mug given another make keeps its entry, and the episode before keeps both")
	# an older episode's maps
	at.up.dir = OLD
	at.rows.shown()
	var old := EpisodeOwn.read(OLD)
	_ok(EpisodeOwn.things_of(old) == {"mug": {"placed": {"turn": 35.0, "at": [0.1, -0.2]}}, "pencil": {"placed": {"size": 1.5}}}
		and MAPS.all(func(k: String) -> bool: return not (old["rows"] as Dictionary).has("desk_look." + k))
		and at.desk.thing_turns() == {"mug": 35.0} and at.desk.thing_sizes() == {"pencil": 1.5},
		"an older episode's maps are taken into its entries as it is read, the ruler off its desk dropped (%s)" % str(old))
	at.desk.set_turn("mug", null)
	await process_frame
	old = EpisodeOwn.read(OLD)
	_ok(EpisodeOwn.things_of(old) == {"mug": {"placed": {"at": [0.1, -0.2]}}, "pencil": {"placed": {"size": 1.5}}}
		and at.desk.thing_turns().is_empty(), "...and only once: its mug's turn let go stays gone (%s)" % str(old))
	var unheld := EpisodeOwn._taken({"rows": {"desk_look.sizes": {"pencil": 1.5, "ruler": 2.0}}})
	_ok(EpisodeOwn.things_of(unheld) == {"pencil": {"placed": {"size": 1.5}}, "ruler": {"placed": {"size": 2.0}}}
		and EpisodeOwn.read(KEEPS) == {"rows": {"set.makes": {"camera": {"kept": "box camera"}}}, "unlocked": ["camera"]},
		"control: the same rows with nothing held on the desk keep every thing; one kept in the new shape is read as it is")


## A desk's note opened on a panel of its own: the panel, the episode up, its Format card's rows and its desk.
class AtDesk extends RefCounted:
	var panel: Node
	var live: Words
	var up := Up.new()
	var store: Things
	var card: Control
	var rows: PartRows
	var desk: DeskRows


## The episode up, as a table show's card says it: its folder and its number.
class Up extends EpisodeFeed:
	var dir := ""
	var number := 0

	func folder() -> String:
		return dir

	func seed() -> int:
		return number
