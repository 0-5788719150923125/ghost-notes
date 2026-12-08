extends KeptShelf
class_name FigureShelf

## FigureShelf - the 3D figures kept in the library on the Dex's shelves ([KeptShelf], [FigureLibrary]), and beside them the poses
## and the actions kept for every figure of the class ([FigurePoses], [FigureActions]), under Characters. A figure's Open… opens
## its view ([FigureViewer]: posed, acted, refined with its designer); ‹ and › use the version before or after; Remove takes it to
## the trash with its versions. A pose or an action kept is listed with what it is, and Remove takes it away.

const SHELVES := [{"key": "kept", "label": "Figures",
	"tip": "A character's 3D figure, kept with its versions: open it to pose, act and refine it."},
	{"key": "poses", "label": "Poses",
		"tip": "A pose kept for every figure: chosen in a figure's view, named by an action's keys."},
	{"key": "actions", "label": "Actions",
		"tip": "An action kept for every figure: played in a figure's view as takes, never the same twice."}]
const POSE := "pose:"
const ACTION := "action:"

static var _viewer: FigureViewer = null


func _init() -> void:
	super(FigureLibrary.shelf)


func title() -> String:
	return "Figures, poses and actions"


func category() -> String:
	return "Characters"


func shelves() -> Array:
	return SHELVES


func version() -> int:
	return FigureLibrary.shelf.version + FigurePoses.shelf.version + FigureActions.shelf.version


func offers() -> Array:
	var out := super.offers()
	for n: Variant in FigurePoses.names():
		var row := FigurePoses.row_of(String(n))
		out.append({"key": POSE + String(n), "name": String(n), "shelf": "poses", "line": String(row.get("blurb", "")),
			"tip": "Kept for every figure of the class: choose it in a figure's view.",
			"verbs": [{"key": "forget", "label": "Remove",
				"tip": "Take it out of your library, to the trash. An action naming it can no longer play it."}]})
	for n: Variant in FigureActions.names():
		if FigureActions.shipped(String(n)):
			continue
		var row := FigureActions.row_of(String(n))
		var keys: Array = row.get("keys", []) if row.get("keys") is Array else []
		out.append({"key": ACTION + String(n), "name": String(n), "shelf": "actions",
			"line": "%d keys  ·  %s" % [keys.size(), String(row.get("blurb", ""))],
			"tip": "Kept for every figure of the class: play it in a figure's view.",
			"verbs": [{"key": "forget", "label": "Remove", "tip": "Take it out of your library, to the trash."}]})
	return out


func offer(e: Dictionary) -> Dictionary:
	var name := String(e["name"])
	var n := KeptVersions.versions(FigureLibrary.folder_of(name)).size()
	var used := FigureLibrary.used_of(name)
	return {"line": "version %d of %d" % [used + 1, n] if n > 0 else "nothing kept yet",
		"tip": "A 3D figure: open it to pose it, act it and refine it with its designer.",
		"verbs": [{"key": "open", "label": "Open…",
			"tip": "Open its view: pose it by its joints, give it a face, play actions on it."},
			{"key": "older", "label": "‹", "tip": "Use the version before this one.", "off": used <= 0},
			{"key": "newer", "label": "›", "tip": "Use the version after this one.", "off": used >= n - 1}]}


func forget_tip(_e: Dictionary) -> String:
	return "Take it out of your library, to the trash, with every version of it."


func act(key: String, verb: String) -> String:
	if key.begins_with(POSE):
		return FigurePoses.forget(key.substr(POSE.length())) if verb == "forget" else "nothing here does that"
	if key.begins_with(ACTION):
		return FigureActions.forget(key.substr(ACTION.length())) if verb == "forget" else "nothing here does that"
	return super.act(key, verb)


func act_on(name: String, verb: String) -> String:
	match verb:
		"open":
			return open(name)
		"older", "newer":
			var got := FigureLibrary.use(name, FigureLibrary.used_of(name) + (-1 if verb == "older" else 1))
			return "" if not got.is_empty() else "there is no version there"
	return "nothing here does that"


func forget(name: String) -> String:
	FigureDesign.forget(name)
	return super.forget(name)


## Figure [param name]'s view opened: "" done, else why not.
static func open(name: String) -> String:
	var spec := FigureLibrary.spec_of(name)
	if spec.is_empty():
		return "%s is not in the library" % name
	view().open_spec(name, spec, true)
	return ""


## The one figure view, made in the tree's root the first time it is asked for.
static func view() -> FigureViewer:
	if _viewer == null or not is_instance_valid(_viewer):
		_viewer = FigureViewer.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(_viewer)
	return _viewer
