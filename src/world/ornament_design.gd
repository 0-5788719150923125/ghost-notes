extends DesignChat
class_name OrnamentDesign

## OrnamentDesign - one kept ornament or texture being made and refined (next/library.md): the code its designer works on through
## its tools ([OrnamentTools]), in a conversation ([DesignChat], kept in its folder with rules/table/ornament_designer.yaml, told
## which of the two it writes), and what a turn leaves: code that changed, passes [method Ornaments.check] and compiles is a new
## version, used from then on ([method OrnamentLibrary.add_version]) - every prop wearing it by name draws it.
##
## Made and refined in a Refine… window ([TextRefine], [method open]): its first turn is the author saying what the ornament is,
## which becomes its words. One design an ornament, held while the process runs ([method of]).

var name := ""
## What it is: [constant OrnamentLibrary.ORNAMENT] or [constant OrnamentLibrary.TEXTURE].
var kind := OrnamentLibrary.ORNAMENT
var window: TextRefine = null

static var _open := {}            # name -> OrnamentDesign


## The design of the ornament named [param name], made the first time it is asked for.
static func of(ornament: String) -> OrnamentDesign:
	var d: OrnamentDesign = _open.get(ornament)
	if d == null:
		d = OrnamentDesign.new(ornament)
		_open[ornament] = d
	return d


## The design of [param ornament] let go, where it was renamed or removed: its window closed, its conversation's turn left as it
## is. Whether the Refine… of the ornament named [param ornament] stands open: only looked at, nothing made (a list draws its
## button so).
static func open_now(ornament: String) -> bool:
	var d: OrnamentDesign = _open.get(ornament)
	return d != null and d.is_open()


static func forget(ornament: String) -> void:
	var d: OrnamentDesign = _open.get(ornament)
	if d == null:
		return
	if d.window != null and is_instance_valid(d.window):
		d.window.queue_free()
	_open.erase(ornament)


func _init(ornament: String) -> void:
	name = ornament
	kind = String(OrnamentLibrary.find(name).get("kind", OrnamentLibrary.ORNAMENT))
	draft = OrnamentLibrary.code_of(name)
	_bind(OrnamentLibrary.folder(name), "table/ornament_designer", func(t: TextTools) -> Object:
		var tools := OrnamentTools.new()
		tools.text = t
		tools.name = name
		tools.kind = kind
		return tools)


## What the designer is told it works on: the system prompt's names (rules/table/ornament_designer.yaml), `texture` where it
## writes one.
func about() -> Dictionary:
	var texture := kind == OrnamentLibrary.TEXTURE
	return {"what": "the code of a texture" if texture else "the code of an ornament", "name": name,
		"words": String(OrnamentLibrary.find(name).get("words", "")), "language": Ornaments.describe(kind), "texture": texture}


## Its Refine… window opened, beside [param host] where there is one.
func open(from: Node = null) -> void:
	if not _made():
		return
	window.open_beside(from)


## Its Refine… as a toggle: opened docked where [param from] is - or, with none, in the window that has focus ([method
## RefineDock.host_of]: the Dex, or the side panel) - or folded away where it stands open.
func toggle(from: Node = null) -> void:
	if not _made():
		return
	window.toggle(from)


## Whether its Refine… stands open.
func is_open() -> bool:
	return window != null and is_instance_valid(window) and RefineDock.is_open(window)


func _made() -> bool:
	if window == null or not is_instance_valid(window):
		window = TextRefine.new(chat, "the %s \"%s\"" % [kind, name])
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null or tree.root == null:
			return false
		tree.root.add_child(window)
	return true


## The turn that ended landed: what it went wrong with, the words the author first said it is (where it has none yet), and its
## draft kept.
func _land() -> void:
	var last := last_turn()
	error = String(last.get("error", ""))
	var e := OrnamentLibrary.find(name)
	if not e.is_empty() and String(e["words"]).is_empty() and not chat.turns.is_empty():
		OrnamentLibrary.set_words(name, String((chat.turns[0] as Dictionary).get("you", "")))
	keep_draft(String(last.get("reply", "")))


## The draft as a new version, where it changed, passes [method Ornaments.check] and compiles: its index, -1 for none kept
## ([member error] says why, where something was wrong).
func keep_draft(said := "") -> int:
	if draft.strip_edges().is_empty() or draft.strip_edges() == OrnamentLibrary.code_of(name).strip_edges():
		return -1
	var why := Ornaments.compile_errors(draft, kind)
	if not why.is_empty():
		error = "the code the designer left does not compile: " + why
		return -1
	return OrnamentLibrary.add_version(name, draft, said)

