extends DesignChat
class_name PropDesign

## PropDesign - one kept prop refined with its designer: the prop's text - its name, line,
## parts and materials as one JSON object ([method text_of]) - that the designer works on through its tools ([PropTools]: render
## it, and standing in a scene, look at the scene and place things there), in a conversation kept in the prop's folder beside its
## versions ([DesignChat], [KeptVersions], rules/table/prop_refiner.yaml). A turn that leaves the prop changed is a new version,
## used only when a person chooses it ([method ThingLibrary.add_version]); what is under way and what came of it is told to
## [PropRefining], so its 3D view and its Props card row say it.
##
## Opened on the version its 3D view shows ([method open_on]: where the next turn begins) in a Refine… docked into that view
## ([TextRefine], [method toggle]). One design a prop, held while the process runs ([method of]); a prop renamed or removed lets
## its design go ([method forget]).

const RULES := "table/prop_refiner"

var name := ""
## The version the next turn begins from: its index in [method ThingLibrary.versions].
var from := -1
## The scene the prop stands in, as the view that opened it hands it ([method PropSection.scene_of]); {} for none.
var scene := {}
var window: TextRefine = null
## What came of the last turn: `{index, name}` a version made, `{moved}` things placed by name, both, or `{error}`; {} for
## nothing ([method _land]).
var came := {}

var _moved := {}                  # what the turn under way placed, by name
var _started := ""                # the text the turn began from

static var _open := {}            # name -> PropDesign


## The design of the prop kept as [param prop], made the first time it is asked for.
static func of(prop: String) -> PropDesign:
	var d: PropDesign = _open.get(prop)
	if d == null:
		d = PropDesign.new(prop)
		_open[prop] = d
	return d


## Whether a designer is at work on the prop kept as [param prop] now.
static func busy_on(prop: String) -> bool:
	var d: PropDesign = _open.get(prop)
	return d != null and d.busy()


## Whether the Refine… of the prop kept as [param prop] stands open: only looked at, nothing made.
static func open_now(prop: String) -> bool:
	var d: PropDesign = _open.get(prop)
	return d != null and d.is_open()


## The design of [param prop] let go, where it was renamed or removed: its window closed and its conversation let go.
static func forget(prop: String) -> void:
	var d: PropDesign = _open.get(prop)
	if d == null:
		return
	if d.window != null and is_instance_valid(d.window):
		d.window.queue_free()
	d.let_go()
	_open.erase(prop)


func _init(prop: String) -> void:
	name = prop
	from = ThingLibrary.used_of(ThingLibrary.read(prop))
	_bind(ThingLibrary.shelf.path_of(prop), RULES, func(t: TextTools) -> Object:
		var tools := PropTools.new()
		tools.text = t
		tools.name = name
		tools.dir = dir
		tools.scene = func() -> Dictionary: return scene
		tools.was = func() -> Dictionary: return _version(from).get("thing", {})
		tools.placed = func(moved: Dictionary) -> void: _moved.merge(moved, true)
		tools.drafted = show_draft
		return tools)
	changed.connect(_followed)


## The prop's version [param i], as [method ThingLibrary.versions] gives it; {} for none.
func _version(i: int) -> Dictionary:
	var vs := ThingLibrary.versions(name)
	return vs[i] if i >= 0 and i < vs.size() else {}


## Version [param v] of the prop kept as entry [param e], as its designer reads it: `{name, line, thing, materials}`, the thing
## without its name.
static func text_of(e: Dictionary, v: Dictionary) -> String:
	var t: Dictionary = (v["thing"] as Dictionary).duplicate(true)
	t.erase("name")
	var line := String(v.get("line", ""))
	if line.is_empty():
		line = String(e.get("line", ""))
	return JSON.stringify({"name": ThingLibrary.name_of_version(e, v), "line": line, "thing": t,
		"materials": v["materials"]}, "  ")


## The next turn begun from version [param i], the prop standing in [param in_scene] ([member scene]). The version is left as it
## is while a turn is under way.
func open_on(i: int, in_scene: Dictionary) -> void:
	scene = in_scene
	if not busy():
		from = i


## The text the designer sees: the draft while a turn is under way, else the version it begins from.
func _read() -> String:
	if busy():
		return draft
	var e := ThingLibrary.read(name)
	if from < 0 or from >= ThingLibrary.versions_of(e).size():
		from = ThingLibrary.used_of(e)
	var v := _version(from)
	draft = text_of(e, v) if not v.is_empty() else ""
	_started = draft
	return draft


## What the designer is told it works on: rules/table/prop_refiner.yaml's names, the prop language filled.
func about() -> Dictionary:
	var thing: Dictionary = _version(from).get("thing", {})
	var working := Props.played(thing.get("parts", []) if thing.get("parts") is Array else [])
	var language := Rules.say("table/set_dresser.thing_language", {"props": Props.describe(working), "max_parts": Props.MAX_PARTS,
		"cardless": true, "tools": false, "ornaments": OrnamentLibrary.listing(),
		"textures": OrnamentLibrary.listing(OrnamentLibrary.TEXTURE)})
	return {"what": "a prop", "name": name, "language": language, "working": working,
		"in_scene": PropTools._live(scene, "place")}


## A turn begun or under way told to [PropRefining], what the designer is doing with it.
func _followed() -> void:
	if not busy():
		return
	if not PropRefining.busy(name):
		came = {}
		_moved = {}
		PropRefining.start(name)
	PropRefining.say(name, doing)


## The turn that ended landed: its draft, where it changed the prop, kept as a new version (never one stopped); what it placed and
## what came of it told to [PropRefining].
func _land() -> void:
	var last := last_turn()
	error = String(last.get("error", ""))
	# a turn given up adds nothing, whatever it had changed
	# (what asked for it as a person reads it: a turn the app sent says so in a person's words, [method DesignChat.ask])
	came = _made(String(last.get("noted", last.get("you", ""))), DesignChat.by_of(last)) if error != "stopped" else {}
	if not _moved.is_empty():
		came["moved"] = _moved.duplicate()
		came.erase("error")
	_moved = {}
	if came.is_empty() and not error.is_empty():
		came = {"error": error}
	if came.is_empty():
		PropRefining.done(name)
	else:
		PropRefining.finish(name, came)
	var c := talking()
	c.seen = _read() if int(came.get("index", -1)) >= 0 else draft
	c.save()


## The draft as a new version, where it changed and builds: `{index, name}` - the version and what it is called - `{error}`
## where it is no prop or keeps nothing ([member error] says why), {} where nothing changed.
func _made(you: String, by: String) -> Dictionary:
	if draft.strip_edges().is_empty() or draft.strip_edges() == _started.strip_edges():
		return {}
	var e := ThingLibrary.read(name)
	var was := _version(from)
	if e.is_empty() or was.is_empty():
		error = "it is no longer in your library"
		return {"error": error}
	var a := LibraryVersions.answered(draft, was["thing"])
	if a.has("error"):
		error = "the prop the designer left is no prop: " + String(a["error"])
		return {"error": error}
	var was_name := ThingLibrary.name_of_version(e, was)
	var was_line := String(was["line"]) if not String(was["line"]).is_empty() else String(e.get("line", ""))
	var called := String(a["name"]) if String(a["name"]) != was_name else ""
	var said := String(a["line"]) if String(a["line"]) != was_line else ""
	if ThingLibrary.hash_of(a["thing"], a["materials"]) == String(was["hash"]) and called.is_empty() and said.is_empty():
		return {}
	var why: Array = []
	var i := ThingLibrary.add_version(name, a["thing"], a["materials"], you, by, why, from, called, said)
	if i < 0:
		error = "; ".join(PackedStringArray(why))
		return {"error": error}
	from = i
	var now := ThingLibrary.read(name)
	return {"index": i, "name": ThingLibrary.name_of_version(now, ThingLibrary.versions_of(now)[i])}


## Its Refine… as a toggle: opened docked where [param host] is, or folded away where it stands open; [param button] shown
## pressed while it is open. Whether it is open now.
func toggle(host: Node, button: BaseButton = null) -> bool:
	return window.toggle(host, button) if _made_window() else false


## Whether its Refine… stands open.
func is_open() -> bool:
	return window != null and is_instance_valid(window) and RefineDock.is_open(window)


func _made_window() -> bool:
	if window == null or not is_instance_valid(window):
		window = TextRefine.new(chat, "the prop \"%s\"" % name)
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null or tree.root == null:
			return false
		tree.root.add_child(window)
	return true
