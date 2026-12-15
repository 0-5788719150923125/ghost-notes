extends RefCounted
class_name SceneRoster

## SceneRoster - the scenes in the rotation, read off their declarations: each names the behaviors it is drawn with (`rotation`;
## one that names none is reached only by a storyboard), and whether it reads well washed over another scene (`washes`). No scene
## is named here: one is in the rotation as soon as its file is in a folder scenes are declared in ([method
## GhostScene.declare_in]).
##
## The Director walks it ([method Director._pick]), a storyboard names its scenes from it, the storyboard's editor lists it. Its
## rows are read once, and again when a scene has landed ([method refresh]); whoever is walking them keeps the list it took. The
## Director picks by each row's own key, its scene's name and behavior and nothing else, so one more scene moves only the cuts it
## wins, and renaming a file re-rolls every seeded show that drew it.
##
## Test: tests/scene/roster_unit.gd, tests/scene/scene_mix_check.gd.


## A scene in the rotation on one of its behaviors (see [GhostScene]), and what it is picked by.
class Row extends RefCounted:
	var name := ""
	var behavior := ""
	var key := 0

	func _init(of_name: String, of_behavior: String) -> void:
		name = of_name
		behavior = of_behavior
		key = hash(name + "|" + behavior)


static var _rows: Array[Row] = []
static var _reading := Mutex.new()
## The scenes a script plays, by name ([method register]).
static var _scripts := {}


## Every row, by name and then behavior.
static func rows() -> Array[Row]:
	_reading.lock()
	if _rows.is_empty():
		_rows = _read()
	var out := _rows
	_reading.unlock()
	return out


static func _read() -> Array[Row]:
	var out: Array[Row] = []
	for name in GhostScene.declared_names():
		var behaviors := PackedStringArray(GhostScene.declaration_named(name).get("rotation", []))
		behaviors.sort()
		for behavior in behaviors:
			out.append(Row.new(name, behavior))
	return out


## Read again, by the next that asks: a scene has landed where scenes are declared, or gone.
static func refresh() -> void:
	GhostScene.forget_declared()
	_reading.lock()
	_rows = []
	_reading.unlock()


## Whether scene [param name] reads well washed over another: an atmosphere, or a soft-edged full frame with no silhouette to
## collide with.
static func washes(name: String) -> bool:
	return bool(GhostScene.declaration_named(name).get("washes", false))


## Scene [param name] is played by the script at [param path]: one that is no declaration, whose own code says so as it loads.
static func register(name: String, path: String) -> void:
	_scripts[name] = path


## The file of the scene named [param name]: its script, else its declaration; "" for neither.
static func path_of(name: String) -> String:
	return String(_scripts[name]) if _scripts.has(name) else GhostScene.declared_at(name)


## A new scene named [param name], its [member GhostScene.scene_name] that name: its script's, compiled the first time it is
## asked for, or a GhostScene playing its declaration ([method GhostScene.declared]); null for neither.
static func make(name: String) -> GhostScene:
	var path := path_of(name)
	if path.ends_with(".json"):
		return GhostScene.declared(name)
	if path.is_empty():
		return null
	var scene := (load(path) as GDScript).new() as GhostScene
	scene.scene_name = name
	return scene


## The script that plays the scene named [param name] ([method register]), or null (a declared scene has none).
static func script_of(name: String) -> Script:
	return load(String(_scripts[name])) as Script if _scripts.has(name) else null


## What the scene [param name] can be told, as rows a form builds from ([SchemaForm]): each of its
## settings ([method GhostScene.fields_of]) a `choice` among its options by name, the first ("")
## leaving it to the seed, or, for a rolled number (any setting not a choice), a `sampled` number or
## narrower range with its own range shown while unset. Shown under a storyboard entry, written into its `set`.
static func fields_of(name: String) -> Dictionary:
	var d := GhostScene.declaration_named(name)
	var script := script_of(name)
	if d.is_empty() and script == null:
		return {}
	var table := func(t: String) -> Array: return GhostScene.table_in(d, t) if not d.is_empty() else GhostScene.table_of(script, t)
	var out := {}
	var fields := GhostScene.fields_in(d) if not d.is_empty() else GhostScene.fields_of(script)
	for key: Variant in fields:
		var row: Dictionary = fields[key]
		if String(row.get("type", "")) != "choice":
			var r: Array = row.get("range", [])
			out[key] = {"label": row["label"], "type": "sampled", "default": {"roll": r},
				"blurb": String(row["blurb"]) + " A number or a narrower range (lo..hi); unset, the seed draws one from %s..%s."
					% [str(r[0]), str(r[1])]}
			continue
		var shown: Array = [""]
		for o: Variant in table.call(String(row.get("options", ""))):
			if not shown.has(str(o)):
				shown.append(str(o))
		out[key] = {"label": row["label"], "type": "choice", "options": shown, "default": "",
			"blurb": String(row["blurb"]) + " Unset, the seed draws one."}
	return out
