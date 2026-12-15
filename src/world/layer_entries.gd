extends PropSection
class_name LayerEntries

## LayerEntries - the layers of each scene of a note's design, on the Props card ([LayeredRows]'s): an entry for each layer under
## its scene, named by what it is, pictured by its painting and said by its words; its fields where it stands, how large and how
## its folds are turned ([method LayeredDesign.hand_fields]), each change kept in the note's design, and what the note sets on its
## picture ([method Illustrations.fields_of]: its words, style and painter; ‹ and › the version shown), the same values the
## Pictures card and the Pipeline card show.

var card: LayeredRows
var _from: Variant = null   # the design the rows were last made from, as held
var _rows: Array = []
var _groups: Array = []     # ...and their groups, a scene each
var _pictures := {}         # row key -> its layer's picture ({key, prompt, placement})
var _thumbs := StickerThumbs.new()


func _init(c: LayeredRows) -> void:
	card = c


func turns() -> bool:
	return false


func file_kind() -> Dictionary:
	return {}


func groups() -> Array:
	if not (_from is Dictionary and is_same(_from, card._design_held())):
		rows()
	return _groups


func rows() -> Array:
	var design := card._design_held()
	if not (_from is Dictionary and is_same(_from, design)):
		_lay(design)
	# (what a painting and the note's values for it are now: each painting small, as it is read or painted again,
	# [StickerThumbs])
	for r: Variant in _rows:
		_show(r)
	return _rows


func _lay(design: Dictionary) -> void:
	_from = design
	_rows = []
	_pictures = {}
	for d: Dictionary in card.made.layers_of(design):
		var role := String(d["role"])
		var fields := card.made.hand_fields(role)
		var hand: Variant = LayeredDesign.layer_of(design, int(d["scene"]), String(d["layer"])).get("hand")
		for f: Variant in fields:
			fields[f]["default"] = card.made.hand_now(design, int(d["scene"]), String(d["layer"]), String(f))
		var key := "%d:%s" % [int(d["scene"]), String(d["layer"])]
		var im := {"key": String(d["key"]), "prompt": String(d["words"]), "placement": LayeredDesign.placement_of(role)}
		_pictures[key] = im
		fields.merge(Illustrations.fields_of(im))
		_rows.append({"key": key,
			"remove_off": "A spread's paper is its engineer's: the Pipeline card's ⟳ makes the spread again.",
			"name": {"back": "Scenery", "floor": "Floor"}.get(role, "Cut-out %d"
				% (int(String(d["layer"]).get_slice(" ", 1)) + 1)),
			"line": String(d["words"]).left(120), "tip": String(d["words"]), "group": "scene:%d" % int(d["scene"]),
			"fields": fields, "hand": (hand as Dictionary).duplicate() if hand is Dictionary else {}})
	_groups = []
	var seen := {}
	for r: Variant in _rows:
		var g := String(r["group"])
		if not seen.has(g):
			seen[g] = true
			_groups.append({"key": g, "label": "Scene %d's paper" % (int(g.get_slice(":", 1)) + 1),
				"tip": "The layers of this scene's spread: its scenery, its floor and its cut-outs. Open one to move, size and turn it by hand."})


## Row [param r]'s painting, the note's values for its picture and its ‹ and ›, as they stand.
func _show(r: Dictionary) -> void:
	var pic := String((_pictures[r["key"]] as Dictionary)["key"])
	r["picture"] = _thumbs.of(Illustrations.path_for(pic))
	var values: Dictionary = (r["hand"] as Dictionary).duplicate()
	for p: String in ["words", "style", "painter"]:
		var v: Variant = Illustrations.set_of(pic, p)
		if v != null:
			values["%s.%s" % [Illustrations.FACET, p]] = v
	r["values"] = values
	var at := Illustrations.current_index(pic)
	var n := Illustrations.versions(pic).size()
	r["verbs"] = [] if n < 2 else [
		{"key": "previous", "label": "‹", "tip": "Show the version before this one (v%d of %d)." % [at + 1, n],
			"off": at <= 0},
		{"key": "next", "label": "›", "tip": "Show the version after this one (v%d of %d)." % [at + 1, n], "off": at >= n
			- 1}]


func act(key: String, verb: String) -> String:
	var im: Dictionary = _pictures.get(key, {})
	if im.is_empty() or not verb in ["previous", "next"]:
		return "nothing here does that"
	var pic := String(im["key"])
	Illustrations.select_version(pic, Illustrations.current_index(pic) + (-1 if verb == "previous" else 1))
	return ""


func set_field(key: String, field: String, value: Variant) -> String:
	if field.begins_with(Illustrations.FACET + "."):
		var im: Dictionary = _pictures.get(key, {})
		return Illustrations.set_value(String(im.get("key", "")), field.trim_prefix(Illustrations.FACET + "."), value) \
			if not im.is_empty() else "no such layer"
	_from = null
	return card._set_layer(int(key.get_slice(":", 0)), key.get_slice(":", 1), field, value)
