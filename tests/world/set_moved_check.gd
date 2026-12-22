extends "res://tests/probe_case.gd"

## set_moved_check - a studio note keeps each thing's place once ([SetRows], [Things], the `moved` facet): a note whose Format
## block holds its set's `places` (`{role: {x, y, z, turn, tilt, roll, scale}}`, centimeters) opens on its panel to one entry a
## thing under `things:`, and a set block holding only what plays each thing.
##
##   tests/run_boot_probe.sh tests/world/set_moved_check.gd 120
##
## - Opened, the set block keeps its makes and no places; each role it placed has its `moved` in its one entry, beside its light
##   (a place past its bounds held to them); a thing that set its own keeps it; a name the set has no role for keeps nothing. A
##   note older still, its places on the Format block itself, opens the same. The control: the note as it was written is told
##   apart.
## - The playing show's document has them by name as the block had them (the set's `places`), and the set stands from it as from
##   the block: every thing where it stood, and the geometry measured of it the same. The control: the entries not laid, the
##   camera stands elsewhere.
## - A thing placed by hand is its own entry, the show handed it by name and the block keeping none; put back where the set
##   stands it, its entry goes (the control: placed, it had one).
##
## Each episode keeps its things' places ([EpisodeOwn], [method PartRows.things_for]; the episodes are
## tests/fixtures/episode_own's, read only, what is kept held in memory):
##
## - An episode's places are its own: kept in its own, the first looked at taking the note's, the note's store and block keeping
##   none and the show handed them by name. The control: with no episode up, the same place is the note's.
## - A second episode begun from it carries them; a thing unlocked there and given another make lets its place go with the make it
##   replaces. The control: the one locked by a hand given another make keeps its place, and the episode before keeps both.
## - An older episode's `set.places` among its rows (tests/fixtures/episode_own/studio/1) is taken into its entries as it is read,
##   and only once: one let go stays gone. The control: an episode kept in the new shape is read as it is.
##
## The library is the test's own, of tests/fixtures/studio's props.

const ROOT := "user://set_moved_check"
const PAIRS := [["camera", "vlog_camera"], ["tripod", "tripod"], ["microphone", "microphone"], ["ring_light", "ring_light"],
	["block", "wood_block"], ["brush", "powder_brush"], ["room", "room"]]
## A studio note's places as an older build wrote them: a thing's place by its role, one past its bounds, one of no role.
const PLACES := {"camera": {"y": 4.0}, "tripod": {"x": 3.5, "turn": 20.0},
	"microphone": {"z": -5.0, "scale": 1.2, "tilt": 10.0}, "brush": {"x": 50000.0}, "lamp": {"y": 1.0}}
## Its things as the note keeps them: the tripod's own turn, the ring light's light.
const THINGS := {"tripod": {"moved": {"turn": 45.0}}, "ring_light": {"light": {"strength": 0.6}}}
## What it opens to.
const OPENED := {"camera": {"moved": {"y": 4.0}}, "tripod": {"moved": {"turn": 45.0, "x": 3.5}},
	"microphone": {"moved": {"z": -5.0, "scale": 1.2, "tilt": 10.0}}, "brush": {"moved": {"x": 20000.0}},
	"ring_light": {"light": {"strength": 0.6}}}
const SHOWS := "res://tests/fixtures/episode_own/shows"
const OLD := "res://tests/fixtures/episode_own/studio/1"
const KEEPS := "res://tests/fixtures/episode_own/7"

var _made: Array = []            # what the test built, freed as it ends
var _makes := {}                 # each role's make, of the test's library


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var was_library := Library.root
	var was_root := Episode.root
	Files.remove_tree(ROOT)
	Library.root = ROOT.path_join("library")
	Episode.root = ROOT.path_join("table")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT.path_join("table")))
	for pair: Array in PAIRS:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/studio/%s.prop.json" % pair[1]))
		ThingLibrary.keep(d["thing"], d["materials"], String(d.get("line", "")))
		_makes[pair[0]] = {"kept": String((d["thing"] as Dictionary)["name"])}
	await _opened()
	await _shown()
	await _by_hand()
	await _episodes()
	for n: Node in _made:
		n.free()
	get_node("/root/Director").call("reset_show")
	Library.root = was_library
	Episode.root = was_root
	Files.remove_tree(ROOT)
	print("set_moved_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## Whether a note's Format block [param format] and its things [param things] keep each place once: no places in the block, each
## placed thing's in its entry.
static func _one_entry_each(format: Dictionary, things: Dictionary) -> bool:
	var set_block: Dictionary = (format.get("parts", {}) as Dictionary).get("set", {})
	return not format.has("places") and not set_block.has("places") and set_block.has("makes") \
		and things.values().any(func(e: Dictionary) -> bool: return e.has("moved"))


func _note(places_on_block := false, places := PLACES) -> Dictionary:
	var fmt := {"use": "studio", "parts": {"set": {"makes": _makes.duplicate(true)}}}
	if places_on_block:
		fmt["places"] = places.duplicate(true)
	elif not places.is_empty():
		fmt["parts"]["set"]["places"] = places.duplicate(true)
	return fmt


func _opened() -> void:
	var at := _studio({"format": _note(), "things": THINGS}, "")
	await get_tree().process_frame
	var block: Dictionary = at.card.call("capture")
	print("  before: format places %s\n          things %s" % [MiniYaml.emit(PLACES), MiniYaml.emit(THINGS)])
	print("  after:  format %s\n          things %s" % [MiniYaml.emit(block), MiniYaml.emit(at.store.capture())])
	_ok(_one_entry_each(block, at.store.capture()) and block["parts"]["set"]["makes"] == _makes,
		"opened, the set block keeps what plays each thing and no places")
	_ok(at.store.capture() == OPENED, "each placed role keeps its place in its one entry, beside its light; the brush held to "
		+ "its bounds, the tripod's own turn kept, the lamp (no role) keeps nothing (%s)" % str(at.store.capture()))
	_ok(not _one_entry_each(_note(), THINGS), "control: the note as it was written is told apart")
	var older := _studio({"format": _note(true), "things": THINGS}, "")
	await get_tree().process_frame
	var older_block: Dictionary = older.card.call("capture")
	_ok(_one_entry_each(older_block, older.store.capture()) and older.store.capture() == OPENED,
		"a note older still, its places on the Format block itself, opens the same (%s)" % str(older.store.capture()))


## The places [param doc] (a document's `parts`, or a Format block) gives the studio's things, as its set reads them.
static func _places_in(parts: Dictionary) -> Dictionary:
	return SetPlaces.places_of(parts.get("set", {}) as Dictionary, SetPlaces.place_names(Format.part_settings("studio", "set")))


## Each thing of the studio stood with [param places]: name -> its transform; and its geometry's `listener`.
func _stood(places: Dictionary) -> Dictionary:
	var built := SetPart.build_of("studio", _makes, places)
	var out := {}
	for k: Variant in built["rigs"]:
		out[k] = ((built["rigs"] as Dictionary)[k] as PropRig).node.transform
	out["listener"] = (built["geo"] as Dictionary).get("listener")
	(built["root"] as Node).free()
	return out


func _shown() -> void:
	var at := _studio({"format": _note(), "things": {}}, "")
	await get_tree().process_frame
	var doc: Dictionary = at.store.laid(at.rows.shown())
	var laid := _places_in(doc.get("parts", {}) as Dictionary)
	var was := _places_in(_note()["parts"] as Dictionary)
	_ok(laid == was and laid.has("camera") and not laid.has("lamp"),
		"the playing show's document has them by name, as the block had them (%s)" % str(laid))
	var now := _stood(laid)
	var before := _stood(was)
	_ok(now == before and now.has("camera") and now.has("tripod"),
		"the set stands from the document as from the block: every thing where it stood, its geometry the same")
	var unlaid := _stood(_places_in(at.rows.get("_set") as Dictionary))
	_ok(not (unlaid["camera"] as Transform3D).is_equal_approx(before["camera"]),
		"control: the entries not laid (the rows' own settings alone), the camera stands elsewhere")


func _by_hand() -> void:
	var at := _studio({"format": _note(false, {}), "things": {}}, "")
	await get_tree().process_frame
	_ok(at.world.moves.set_place("camera", {"y": 4.0, "x": 2.0}).is_empty(), "the camera placed by hand")
	await get_tree().process_frame
	var shown := _shown_places(at)
	var block: Dictionary = at.card.call("capture")
	_ok(at.store.capture() == {"camera": {"moved": {"y": 4.0, "x": 2.0}}} and shown.get("camera") == {"x": 2.0, "y": 4.0}
		and not (((block.get("parts", {}) as Dictionary).get("set", {}) as Dictionary).has("places")),
		"a thing placed by hand is its own entry, the show handed it by name, the block keeping none (%s, %s)"
			% [str(at.store.capture()), str(shown)])
	_ok(at.world.moves.place_of("camera") == {"x": 2.0, "y": 4.0}, "control: placed, it has one")
	at.world.moves.set_place("camera", {})
	await get_tree().process_frame
	_ok(at.store.capture().is_empty() and not _shown_places(at).has("camera") and at.world.moves.place_of("camera").is_empty(),
		"put back where the set stands it, its entry goes (%s)" % str(at.store.capture()))


## The set's places as the playing show was last handed them.
func _shown_places(at: AtStudio) -> Dictionary:
	at.panel.call("_publish_things")
	var parts: Dictionary = at.live.document.get("parts", {}) if at.live.document.get("parts") is Dictionary else {}
	var set_block: Dictionary = parts.get("set", {}) if parts.get("set") is Dictionary else {}
	return set_block.get("places", {}) if set_block.get("places") is Dictionary else {}


func _episodes() -> void:
	var e1 := SHOWS.path_join("1")
	var mine := {"camera": {"moved": {"y": 4.0}}}
	var at := _studio({"format": _note(false, {}), "things": mine}, e1)
	at.world.moves.set_place("tripod", {"x": 3.5})
	await get_tree().process_frame
	var own := EpisodeOwn.things_of(EpisodeOwn.read(e1))
	var shown := _shown_places(at)
	var kept: Dictionary = ((at.card.call("capture") as Dictionary).get("parts", {}) as Dictionary).get("set", {})
	_ok(own == {"camera": {"moved": {"y": 4.0}}, "tripod": {"moved": {"x": 3.5}}} and at.store.capture().is_empty()
		and not kept.has("places") and shown == {"camera": {"y": 4.0}, "tripod": {"x": 3.5}},
		"an episode's places are its own, the first looked at taking the note's; the note keeps none, the show has them (%s)"
			% str(own))
	var none := _studio({"format": _note(false, {}), "things": mine}, "")
	none.world.moves.set_place("tripod", {"x": 3.5})
	await get_tree().process_frame
	_ok(none.store.value("tripod", "moved", "x") == 3.5 and none.store.value("camera", "moved", "y") == 4.0,
		"control: with no episode up, the same place is the note's (%s)" % str(none.store.capture()))
	# a second episode, begun from it
	at.rows.set_locked("tripod", false)
	at.rows.set_locked("camera", true)
	var e2 := SHOWS.path_join("21")
	at.up.dir = e2
	at.up.number = 222
	at.rows.shown()
	var carried := EpisodeOwn.things_of(EpisodeOwn.read(e2))
	_ok(carried == own and at.world.moves.place_of("tripod") == {"x": 3.5} and at.rows.carried_from() == "episode #1"
		and at.rows.to_replace("tripod") and not at.rows.to_replace("camera"),
		"a second episode begun from it carries their places, the unlocked tripod's with them (%s)" % str(carried))
	at.world.makes.choose("tripod", _makes["tripod"])
	at.world.makes.choose("camera", _makes["camera"])
	await get_tree().process_frame
	carried = EpisodeOwn.things_of(EpisodeOwn.read(e2))
	_ok(not carried.has("tripod") and at.world.moves.place_of("tripod").is_empty() and not _shown_places(at).has("tripod"),
		"the unlocked tripod given another make lets its place go with the make it replaces (%s)" % str(carried))
	_ok(carried.get("camera") == {"moved": {"y": 4.0}} and at.world.moves.place_of("camera") == {"y": 4.0}
		and EpisodeOwn.things_of(EpisodeOwn.read(e1)) == own,
		"control: the locked camera given another make keeps its place, and the episode before keeps both")
	# an older episode's places among its rows
	at.up.dir = OLD
	at.rows.shown()
	var old := EpisodeOwn.read(OLD)
	_ok(EpisodeOwn.things_of(old) == {"camera": {"moved": {"y": 4.0}}, "tripod": {"moved": {"x": 3.5, "turn": 20.0}},
		"microphone": {"moved": {"z": -5.0, "scale": 1.2}}} and not (old["rows"] as Dictionary).has("set.places")
		and at.world.moves.place_of("tripod") == {"x": 3.5, "turn": 20.0},
		"an older episode's places are taken into its entries as it is read (%s)" % str(old))
	at.world.moves.set_place("camera", {})
	await get_tree().process_frame
	old = EpisodeOwn.read(OLD)
	_ok(not EpisodeOwn.things_of(old).has("camera") and EpisodeOwn.things_of(old).has("tripod")
		and at.world.moves.place_of("camera").is_empty(), "...and only once: its camera's place let go stays gone (%s)"
			% str(old))
	_ok(EpisodeOwn.read(KEEPS) == {"rows": {"set.makes": {"camera": {"kept": "box camera"}}}, "unlocked": ["camera"]},
		"control: an episode kept in the new shape is read as it is")


## What a playing show reads its document from ([LiveDocument]'s holder).
class Words extends Node:
	var document := {}
	var doc_version := 0


## A studio note's [param blocks] (its `format` and `things`) opened on a panel of its own, as a panel opens a note (the things
## first), the episode up [param folder] ("" none).
func _studio(blocks: Dictionary, folder: String) -> AtStudio:
	var at := AtStudio.new()
	at.panel = (load("res://src/reading/reading_panel.gd") as GDScript).new()
	at.live = Words.new()
	at.panel.set("subtitles", at.live)
	at.up.dir = folder
	at.up.number = 111
	# (a table show's way out, its episode the one up)
	var shows := GDScript.new()
	shows.source_code = "extends \"res://src/reading/reading_publish.gd\"\nvar up: EpisodeFeed\n" \
		+ "func feed() -> EpisodeFeed:\n\treturn up\n"
	shows.reload()
	var publish: RefCounted = shows.new()
	publish.set("up", at.up)
	at.panel.set("publish", publish)
	at.store = at.panel.get("things")
	at.store.apply(blocks["things"])
	var ctx := {"reading": true, "blocks": blocks, "provides": ["episode"], "workspace": at.panel}
	at.card = (load("res://src/show/format_card.gd") as GDScript).new(ctx)
	at.card.call("apply", (blocks["format"] as Dictionary).duplicate(true))
	at.rows = at.card.get("_parts")
	at.world = at.card.call("own")
	_made.append_array([at.card, at.panel, at.live])
	return at


## A studio note opened on a panel of its own: the panel, the episode up, its Format card, its rows and the studio's own.
class AtStudio extends RefCounted:
	var panel: Node
	var live: Words
	var up := Up.new()
	var store: Things
	var card: Control
	var rows: PartRows
	var world: SetRows


## The episode up, as a table show's card says it: its folder and its number.
class Up extends EpisodeFeed:
	var dir := ""
	var number := 0

	func folder() -> String:
		return dir

	func seed() -> int:
		return number
