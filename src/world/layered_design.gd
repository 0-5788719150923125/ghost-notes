extends RefCounted
class_name LayeredDesign

## LayeredDesign - scenes made in layers of folded card, one a spread: a pop-up book's, a paper theater's, a card's inside. It is
## the note's own, kept in its folder as JSON (the row's `file`, [method folder_of]) and carried to what shows it in the reading's
## document (`block`). An agent writes it (its tools a file of data/toolsets/, told of it in the words of the row's `rules`), each
## layer a picture of its own words (painted as [method pictures_of] says) standing as a card does ([UprightCards]).
##
##     {"cover": {"picture": "...",                 the cover's own painting, in place of the script's (`<!-- image (cover): -->`)
##                "scale": 0.8,                     its size, a share of the largest it may stand
##                "x": 0.0, "y": 0.0},              where it sits in what its room leaves round it, -1 to 1 each way (0 centered)
##      "sizes": {"person": 1.8, ...},              each kind of thing's real height in meters, named once for the whole
##      "spreads": [                                one a scene, in order
##         {"back": LAYER,                          the scenery, standing whole behind everything (a theater's flat)
##          "floor": {"picture": "..."},            printed flat under the pieces, seen from above
##          "scale": 0.25,                          how tall a meter stands at the hinge's middle (the leaves' units)
##          "pieces": [LAYER, ...]}]}               cut-outs, farthest back first (at most the row's `most`)
##
##     LAYER  {"picture": "a crowd, seen ...",      what is painted for it: a cut-out on magenta, the scenery whole
##             "z": -0.2, "x": 0.0,                 where it stands along the hinge (+ toward the reader) and across from it
##             "kind": "person",                    a cut-out: what it shows, its height the design's `sizes` say ...
##             "size": 1.8,                         ...or its own (meters): the tallest thing in its picture
##             "height": 0.45, "aspect": 2.4, the scenery: how tall it stands at most, and the shape its picture is cropped to
##             "folds": [0.5], "turns": [-18, 18], how it is folded, and the crease that stands on its place ([UprightCards])
##             "at": 1, "hand": {"x": 0.2, "turn": 10}} what a person set of it by hand, laid over the rest (the row's `hand`)
##
## A LAYER IS MOVED AND SIZED BY HAND ([method set_by_hand]): what is set is kept in its `hand` beside what was written - unset,
## what was written holds again - and it stands as the two laid together ([method by_hand]). A value is clamped as it is set so
## the piece still rests on its page, standing at least [member least_tall]. A piece set by hand stands by itself ([method
## UprightCards.shared_ask]). A floor is printed, so its place is which part of its picture shows.
##
## A CUT-OUT STANDS AS TALL AS WHAT IT SHOWS ([method asked_height]): its real height (its `size`, else its `kind`'s in `sizes`)
## times its spread's `scale`, smaller the farther back it stands ([method depth_of]); a whole spread is made smaller together
## where one would not stand ([method UprightCards.together]), so a person is never taller than a house. A design whose cut-outs
## were given heights is read as one of sizes ([method migrated]).
##
## What it may be is a row ([constant SCHEMA], `data/layered/`), one made for each ([method of]). Test:
## tests/world/layered_design_unit.gd, tests/world/popup_hand_unit.gd, tests/format/popup_check.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is."},
	"blurb": {"type": "text", "required": true, "blurb": "What its scenes are, in a sentence."},
	"file": {"type": "text", "required": true, "blurb": "The file it is kept in, in the note's folder."},
	"block": {"type": "key", "required": true, "blurb": "The reading document's block it is carried in."},
	"rules": {"type": "key", "default": "",
		"blurb": "The file of rules/ whose words tell an agent of it; none for one no agent works."},
	"spread": {"type": "ref", "to": "spreads", "default": "",
		"blurb": "The spread its pieces stand on: none stands on the words printed there. None: as far as `stands` says."},
	"words_gap": {"type": "number", "default": 0.02, "blurb": "How far off those words a foot stays."},
	"most": {"type": "whole", "default": 10, "blurb": "The most cut-outs one scene stands."},
	"scale": {"type": "number", "default": 0.25,
		"blurb": "How tall a meter stands at the hinge's middle where a scene does not say."},
	"depth_fall": {"type": "number", "default": 0.4, "blurb": "How much smaller a thing stands for each unit farther back."},
	"shape": {"type": "number", "default": 0.8, "blurb": "A cut-out's width over its height where its painting's is not known."},
	"least_tall": {"type": "number", "default": 0.06, "blurb": "The least a piece moved or sized by hand stands."},
	"hand_edge": {"type": "number", "default": 0.04,
		"blurb": "Room a hand keeps between a crease and the edge of where it may stand."},
	"hand_step": {"type": "number", "default": 0.08, "blurb": "How far a piece is tried moved to find where it has more room."},
	"behind_x": {"type": "number", "default": 0.5, "blurb": "How far across a hand may move the scenery, either way."},
	"stands": {"type": "map", "fields": UprightCards.SCHEMA["fields"], "default": {},
		"blurb": "Where a piece may stand, and how tall."},
	"hand": {"type": "map", "of": {"type": "map", "of": {"type": "data"}}, "default": {},
		"blurb": "What a person sets of a layer by hand, by its role (`piece`, `back`, `floor`): each a form's field."}}}
## A picture's shape not said: the row's `shape`.
const SHAPED := -1.0

var file := ""
var block := ""
var rules := ""
var most := 0
var scale := 0.0
var depth_fall := 0.0
var shape := 0.0
var least_tall := 0.0
## Where its pieces may stand, and how they are folded where they say nothing.
var cards: UprightCards
var _hand: Dictionary = {}
var _hand_edge := 0.0
var _hand_step := 0.0
var _behind_x := 0.0


func _init(row: Dictionary) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	file = String(r["file"])
	block = String(r["block"])
	rules = String(r["rules"])
	most = int(r["most"])
	scale = float(r["scale"])
	depth_fall = float(r["depth_fall"])
	shape = float(r["shape"])
	least_tall = float(r["least_tall"])
	_hand = r["hand"]
	_hand_edge = float(r["hand_edge"])
	_hand_step = float(r["hand_step"])
	_behind_x = float(r["behind_x"])
	cards = UprightCards.new(r["stands"])
	if not String(r["spread"]).is_empty():
		# (the words printed under the pieces begin where the spread's row says)
		cards.front = (float(Data.read("spreads", String(r["spread"]))["text_top"]) - 0.5) * BookKit.PAGE_H \
			- float(r["words_gap"])


static var _made := {}
static var _lock := Mutex.new()


## The design of row [param key] (`data/layered/`), made once. Any thread.
static func of(key: String) -> LayeredDesign:
	_lock.lock()
	var got: LayeredDesign = _made.get(key)
	_lock.unlock()
	if got == null:
		got = LayeredDesign.new(Data.read("layered", key))
		_lock.lock()
		_made[key] = got
		_lock.unlock()
	return got


## Where note [param note]'s design is kept ("" for a note with no file).
func path_of(note: String) -> String:
	var dir := folder_of(note)
	return "" if dir.is_empty() else dir.path_join(file)


## Note [param note]'s own folder ([method NoteUpload.folder_of], reached by path: what it compiles with reads the show,
## which a bare test has none of).
static func folder_of(note: String) -> String:
	if note.is_empty():
		return ""
	return String((load("res://src/reading/note_upload.gd") as GDScript).call("folder_of", note))


## Note [param note]'s design, {} where it has none (or none that reads).
## A design read as one of sizes ([method migrated]).
func load_of(note: String) -> Dictionary:
	return read_file(path_of(note))


## The design in the file at [param path], read as [method load_of] reads it; {} for none.
func read_file(path: String) -> Dictionary:
	return migrated(written(path))


## Note [param note]'s design as [method load_of] reads it, read once for each time its file changes ([method Files.held]):
## SHARED, never changed. What a card or a pipeline row asks at each refresh: a read is the file parsed and every cut-out's
## painting asked its shape ([method migrated]).
func held_of(note: String) -> Dictionary:
	var path := path_of(note)
	var d: Variant = Files.held(path, read_file) if not path.is_empty() else {}
	return d if d is Dictionary else {}


## The design in the file at [param path] as it is written, nothing read into it; {} for none. What a hand sets is written
## into this ([method set_by_hand]): a size [method migrated] works out stays worked out anew from the pictures at each read.
static func written(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


## How much larger a thing stands at depth [param z] (page units, + toward the reader) than at the spine's: smaller farther
## back, as a stage set's figures are. Pure.
func depth_of(z: float) -> float:
	return maxf(1.0 + depth_fall * z, 0.2)


## How tall a meter stands at the spine's depth in spread [param entry] (page units).
func scale_of(entry: Dictionary) -> float:
	var v: Variant = entry.get("scale")
	return float(v) if (v is float or v is int) and float(v) > 0.0 else scale


## The real height of what cut-out [param piece] shows (meters): its own `size`, else its `kind`'s in [param design]'s `sizes`;
## -1 where neither says.
static func size_of(design: Dictionary, piece: Dictionary) -> float:
	var own: Variant = piece.get("size")
	if (own is float or own is int) and float(own) > 0.0:
		return float(own)
	var sizes: Variant = design.get("sizes")
	var kind := String(piece.get("kind", "")).strip_edges().to_lower()
	if sizes is Dictionary and not kind.is_empty():
		for k: Variant in sizes:
			if String(k).strip_edges().to_lower() == kind and (sizes[k] is float or sizes[k] is int) and float(sizes[k]) > 0.0:
				return float(sizes[k])
	return -1.0


## How tall cut-out [param piece] of spread [param entry] asks to stand (page units): its real height at the spread's scale and
## its depth; -1 where it has no size (the book stands it where it would put it).
func asked_height(design: Dictionary, entry: Dictionary, piece: Dictionary) -> float:
	var size := size_of(design, piece)
	if size <= 0.0:
		return -1.0
	return size * scale_of(entry) * depth_of(float(piece.get("z", 0.0)))


## [param design] as one of sizes: each cut-out with neither a size nor a sized kind, but a height and a depth, given the size
## that stands it as tall as it stood under that height ([method UprightCards.stood], at its painting's shape), its spread
## given its scale (the row's `scale` where it says none); its height let go. A design already of sizes comes back as it is. Pure
## but for reading the paintings' sizes.
func migrated(design: Dictionary) -> Dictionary:
	var spreads: Variant = design.get("spreads")
	if not (spreads is Array):
		return design
	var out := design
	var copied := false
	for n in (spreads as Array).size():
		var entry: Variant = spreads[n]
		if not (entry is Dictionary) or not ((entry as Dictionary).get("pieces") is Array):
			continue
		for i in ((entry as Dictionary)["pieces"] as Array).size():
			var piece: Variant = entry["pieces"][i]
			if not (piece is Dictionary) or size_of(design, piece) > 0.0 or not (piece as Dictionary).has("height") \
				or not (piece as Dictionary).has("z"):
				continue
			if not copied:
				out = design.duplicate(true)
				copied = true
			var e: Dictionary = out["spreads"][n]
			var pc: Dictionary = e["pieces"][i]
			var words := String(pc.get("picture", "")).strip_edges()
			var own := shape_of(key_of("piece", words)) if not words.is_empty() else shape
			var tall := cards.stood(pc, own).height
			if not e.has("scale"):
				e["scale"] = scale
			pc["size"] = snappedf(tall / (scale_of(e) * depth_of(float(pc["z"]))), 0.0001)
			pc.erase("height")
	return out


## Width over height of painting [param key], read from its file's header; the row's `shape` where none is painted.
func shape_of(key: String) -> float:
	var is_so := painted_shape(key)
	return is_so if is_so > 0.0 else shape


## ...and 0 where none is.
static func painted_shape(key: String) -> float:
	var path := Illustrations.path_for(key)
	var size := ImageHeader.size_of(path) if not path.is_empty() else Vector2i.ZERO
	return float(size.x) / float(size.y) if size.x > 0 and size.y > 0 else 0.0


## The role of layer [param layer] ("back", "floor", "piece N"): its key in its row's `hand`.
static func role_of(layer: String) -> String:
	return layer if layer in ["back", "floor"] else "piece"


## What a person sets of a layer of role [param role], each field with the range the page gives it (its row's `hand`).
func hand_fields(role: String) -> Dictionary:
	var out: Dictionary = (_hand.get(role, {}) as Dictionary).duplicate(true)
	if role == "floor":
		return out
	var reach := cards.reach - _hand_edge
	out["x"]["min"] = -reach if role == "piece" else -_behind_x
	out["x"]["max"] = reach if role == "piece" else _behind_x
	out["z"]["min"] = cards.back + _hand_edge
	out["z"]["max"] = snappedf(cards.front - _hand_edge, 0.01) if role == "piece" else 0.0
	return out


## Layer [param layer] ("back", "floor", "piece N") of scene [param scene] in [param design] as written, {} for none.
static func layer_of(design: Dictionary, scene: int, layer: String) -> Dictionary:
	var entry := scene_of(design, scene)
	if layer in ["back", "floor"]:
		return entry[layer] if entry.get(layer) is Dictionary else {}
	var i := int(layer.get_slice(" ", 1)) if layer.begins_with("piece ") and layer.get_slice(" ", 1).is_valid_int() else -1
	var pieces: Array = entry.get("pieces", []) if entry.get("pieces") is Array else []
	return pieces[i] if i >= 0 and i < pieces.size() and pieces[i] is Dictionary else {}


## Layer [param layer] as the book stands it: what a person set by hand laid over what was written (its row's `hand`).
static func stood(layer: Dictionary) -> Dictionary:
	return layer.merged(layer["hand"], true) if layer.get("hand") is Dictionary else layer


## [param design] with every layer as the book stands it ([method stood]); itself where nothing is set by hand.
static func by_hand(design: Dictionary) -> Dictionary:
	var spreads: Variant = design.get("spreads")
	if not (spreads is Array):
		return design
	var any := false
	for entry: Variant in spreads:
		if not (entry is Dictionary):
			continue
		for role: Variant in ["back", "floor"]:
			any = any \
				or ((entry as Dictionary).get(role) is Dictionary
				and ((entry[role] as Dictionary) as Dictionary).get("hand") is Dictionary)
		for p: Variant in ((entry as Dictionary).get("pieces", []) if (entry as Dictionary).get("pieces") is Array else []):
			any = any or (p is Dictionary and (p as Dictionary).get("hand") is Dictionary)
	if not any:
		return design
	var out := design.duplicate(true)
	for entry: Variant in out["spreads"]:
		if not (entry is Dictionary):
			continue
		for role: Variant in ["back", "floor"]:
			if (entry as Dictionary).get(role) is Dictionary:
				entry[role] = stood(entry[role])
		if (entry as Dictionary).get("pieces") is Array:
			for i in (entry["pieces"] as Array).size():
				if entry["pieces"][i] is Dictionary:
					entry["pieces"][i] = stood(entry["pieces"][i])
	return out


## Every layer of [param design] a person can move by hand, in order: `[{scene, layer, role, words, key}]` - a made scene's
## scenery, floor and cut-outs, each with the words it is painted from and its picture's key.
func layers_of(design: Dictionary) -> Array:
	var out: Array = []
	var spreads: Array = design.get("spreads", []) if design.get("spreads") is Array else []
	for n in spreads.size():
		var entry: Dictionary = spreads[n] if spreads[n] is Dictionary else {}
		if not layered(entry):
			continue
		var names: Array = ["back", "floor"]
		for i in mini((entry.get("pieces", []) as Array).size() if entry.get("pieces") is Array else 0, most):
			names.append("piece %d" % i)
		for name: Variant in names:
			var words := String(layer_of(design, n, String(name)).get("picture", "")).strip_edges()
			if not words.is_empty():
				var role := role_of(String(name))
				out.append({"scene": n, "layer": name, "role": role, "words": words, "key": key_of(role, words)})
	return out


## What field [param field] of layer [param layer] of scene [param scene] is now, as the book stands it: its hand-set value,
## else what was written, else what the book takes where nothing says.
func hand_now(design: Dictionary, scene: int, layer: String, field: String) -> float:
	var l := stood(layer_of(design, scene, layer))
	var role := role_of(layer)
	if field == "size" and role == "piece":
		return maxf(size_of(design, l), 0.0)
	var v: Variant = l.get(field)
	if v is float or v is int:
		return float(v)
	if role == "back" and cards.scenery.has(field):
		return float(cards.scenery[field])
	return 1.0 if field == "size" else 0.0


## [param design] with field [param field] of layer [param layer] of scene [param scene] set by hand to [param value] (null:
## unset, what was written holding again), clamped so the piece still rests on its page (its row's `hand`) - its picture
## [param aspect] wide for each of its tall: `{design}` (a copy; [param design] is left as it is; with `held`, why it stands
## smaller than asked) or `{error}`. Pure.
func set_by_hand(design: Dictionary, scene: int, layer: String, field: String, value: Variant,
		aspect := SHAPED) -> Dictionary:
	var role := role_of(layer)
	var fields := hand_fields(role)
	if layer_of(design, scene, layer).is_empty():
		return {"error": "the design has no such layer"}
	if not fields.has(field):
		return {"error": "a %s has no %s to set" % [{"piece": "cut-out", "back": "scenery"}.get(role, role), field]}
	if aspect == SHAPED:
		aspect = shape
	var out := design.duplicate(true)
	var l := layer_of(out, scene, layer)
	var hand: Dictionary = l["hand"] if l.get("hand") is Dictionary else {}
	if value == null:
		hand.erase(field)
	else:
		if not (value is float or value is int):
			return {"error": "%s is a number" % String(fields[field]["label"]).to_lower()}
		var was := hand_now(design, scene, layer, field)
		var bounds := Types.resolve(fields[field] as Dictionary)
		var asked := clampf(float(value), float(bounds["min"]), float(bounds["max"]))
		hand[field] = asked
		l["hand"] = hand
		if role != "floor":
			hand[field] = _resting(out, scene, role, l, field, was, aspect)
		hand[field] = snappedf(float(hand[field]), 0.0001)
		# (held smaller than asked: said, with the way it has more room - and where it could not grow at all, nothing is set)
		if field in ["size", "height"] and float(hand[field]) < asked - 0.001:
			var why := _held_why(role, l, aspect)
			if float(hand[field]) <= was + 0.001:
				return {"error": why}
			return {"design": out, "held": why}
	if hand.is_empty():
		l.erase("hand")
	else:
		l["hand"] = hand
	return {"design": out}


## The value of field [param field] in layer [param l]'s `hand` (scene [param scene] of [param design]) held to where the piece
## of role [param role] rests on its page: a size or a height to what stands at its place, no less than [member least_tall];
## a place or a turn brought back toward [param was] until the piece stands that tall there.
func _resting(design: Dictionary, scene: int, role: String, l: Dictionary, field: String, was: float,
		aspect: float) -> float:
	var hand: Dictionary = l["hand"]
	var entry := scene_of(design, scene)
	var room := func() -> float: return room_of(role, l, aspect)
	if field == "height":
		return clampf(float(hand[field]), minf(least_tall, room.call()), room.call())
	if field == "size":
		var per := scale_of(entry) * depth_of(float(stood(l).get("z", 0.0)))
		return clampf(float(hand[field]), minf(least_tall, room.call()) / per, maxf(room.call(), least_tall) / per)
	if room.call() >= least_tall:
		return float(hand[field])
	# pushed where it cannot stand: the nearest to what was asked where it can, found between that and where it was
	var asked := float(hand[field])
	hand[field] = was
	if room.call() < least_tall:
		return asked
	var lo := was
	var hi := asked
	for i in 14:
		var mid := (lo + hi) * 0.5
		hand[field] = mid
		if room.call() >= least_tall:
			lo = mid
		else:
			hi = mid
	return lo


## How tall a hand can stand the piece of role [param role] layer [param l] is, at most, where it is ([method stood]; laid over
## with [param more]), by itself: the scenery at its own shape, a cut-out at its picture's [param aspect] ([method
## UprightCards.stood]: its feet inside the page and off the words - taller than what folds flat inside the page, which holds
## only what the engineer sized).
func room_of(role: String, l: Dictionary, aspect: float, more := {}) -> float:
	var whole: Dictionary = (cards.scenery if role == "back" else cards.one).merged(stood(l), true).merged(more, true)
	# (the room a hand has: [method UprightCards.sized_by_hand])
	whole["hand"] = {"size": 1.0}
	return cards.stood(whole.merged({"height": 100.0}, true),
		maxf(float(whole["aspect"]), 0.3) if role == "back" else aspect).height


# Why a piece stands smaller than asked, and the way it has more room: tried a step nearer the spine, farther back and nearer
# the reader.
func _held_why(role: String, l: Dictionary, aspect: float) -> String:
	var at := stood(l)
	var x := float(at.get("x", 0.0))
	var z := float(at.get("z", 0.0))
	var here := room_of(role, l, aspect)
	var best := ""
	var most := here * 1.02
	for way: Variant in [["Across nearer 0 (toward the spine)", {"x": x - signf(x) * minf(absf(x), _hand_step)}],
			["a lower Depth (farther back)", {"z": z - _hand_step}],
				["a higher Depth (nearer the reader)", {"z": z + _hand_step}]]:
		var r := room_of(role, l, aspect, way[1])
		if r > most:
			most = r
			best = String(way[0])
	return "It is as large as it can stand here with its feet on the page and off the words. " \
		+ ("It has more room with %s." % best
		if not best.is_empty() else "Turn it, or move it, for more room.")


## [param design] kept as note [param note]'s. "" done, else why not. Never from a process that may not write the author's things.
func save(note: String, design: Dictionary) -> String:
	if not Files.authors_writable():
		return "this process may not write the author's things"
	var p := path_of(note)
	if p.is_empty():
		return "the note has no file"
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	if not Files.write_text(p, JSON.stringify(design, "\t")).is_empty():
		return "could not write %s" % p
	return ""


## The scene [param scene]'s entry in [param design], {} for none.
static func scene_of(design: Dictionary, scene: int) -> Dictionary:
	var spreads: Variant = design.get("spreads")
	if not (spreads is Array) or scene < 0 or scene >= (spreads as Array).size() or not ((spreads as Array)[scene] is Dictionary):
		return {}
	return (spreads as Array)[scene]


## Whether scene entry [param entry] makes its own layers (any of them a picture of its own words).
static func layered(entry: Dictionary) -> bool:
	if entry.get("back") is Dictionary and not String((entry["back"] as Dictionary).get("picture", "")).is_empty():
		return true
	if entry.get("floor") is Dictionary and not String((entry["floor"] as Dictionary).get("picture", "")).is_empty():
		return true
	for p: Variant in (entry.get("pieces", []) if entry.get("pieces") is Array else []):
		if p is Dictionary and not String((p as Dictionary).get("picture", "")).is_empty():
			return true
	return false


## A layer's picture, as the library keys it: [param role] "back", "floor", "piece" or "cover", painted from [param words].
static func key_of(role: String, words: String) -> String:
	return Manuscript.image_key({"back": "scenery: ", "floor": "floor: ", "cover": "cover: "}.get(role, "popup: ")
		+ words.strip_edges())


## What a layer of [param role] is painted as ([method Illustrations.placement_guide]).
static func placement_of(role: String) -> String:
	return {"back": Illustrations.SPREAD, "floor": Illustrations.FLOOR, "cover": Illustrations.COVER}.get(role,
		Illustrations.POPUP)


## The cover's entry in [param design], {} for none.
static func cover_of(design: Dictionary) -> Dictionary:
	return design["cover"] if design.get("cover") is Dictionary else {}


## The key of the cover's own picture in cover entry [param cover], "" where it keeps the script's.
static func cover_key(cover: Dictionary) -> String:
	var words := String(cover.get("picture", "")).strip_edges()
	return "" if words.is_empty() else key_of("cover", words)


## Every picture [param design]'s layers are painted from: `[{key, prompt, placement, scene, layer}]` (`layer` "back",
## "floor" or "piece N"; the cover's own first, its scene -1 and its layer "cover"), each picture once.
func pictures_of(design: Dictionary) -> Array:
	var out: Array = []
	var seen := {}
	var cover := cover_of(design)
	var ck := cover_key(cover)
	if not ck.is_empty():
		seen[ck] = true
		out.append({"key": ck, "prompt": String(cover["picture"]).strip_edges(), "placement": Illustrations.COVER, "scene": -1,
			"layer": "cover"})
	var spreads: Array = design.get("spreads", []) if design.get("spreads") is Array else []
	for n in spreads.size():
		var entry: Dictionary = spreads[n] if spreads[n] is Dictionary else {}
		var layers: Array = []
		for role: Variant in ["back", "floor"]:
			if entry.get(role) is Dictionary:
				layers.append([role, role, entry[role]])
		var pieces: Array = entry.get("pieces", []) if entry.get("pieces") is Array else []
		for i in mini(pieces.size(), most):
			if pieces[i] is Dictionary:
				layers.append(["piece", "piece %d" % i, pieces[i]])
		for l: Variant in layers:
			var words := String((l[2] as Dictionary).get("picture", "")).strip_edges()
			if words.is_empty():
				continue
			var key := key_of(String(l[0]), words)
			if seen.has(key):
				continue
			seen[key] = true
			out.append({"key": key, "prompt": words, "placement": placement_of(String(l[0])), "scene": n, "layer": l[1]})
	return out


# --- as an agent works it ----------------------------------------------------------------------------------
#
# [param painter] answers `status(key)`, `generate(image)`, `refine(image, ask)` and `error_of(key)` as [Illustrations] does. A
# layer is told by its place alone ("back", "floor", "0" the first cut-out). A scene's number is checked by whoever asks.

func _say(reply: String, vars := {}) -> String:
	return Rules.say("%s.replies.%s" % [rules, reply], vars)


## The scenes of [param words]: `[{index, words, brief, marks}]` - `marks` the script's own pictures, `{role, prompt}`.
static func scenes_in(words: String) -> Array:
	var blocks := Manuscript.blocks(Manuscript.read_part(words)).filter(func(b: Dictionary) -> bool:
		return String(b.get("placement", "")) != "cover")
	var out: Array = []
	var i := 0
	for sc: Variant in SpreadLayout.scenes_of(blocks):
		var said := PackedStringArray()
		for b: Variant in sc["text"]:
			said.append(String((b as Dictionary).get("text", "")))
		var brief: Array = (sc as Dictionary).get("brief", [])
		var marks: Array = []
		for b: Variant in sc["art"]:
			marks.append({"role": "floor" if String((b as Dictionary).get("placement", "")) == "floor" else "scenery",
				"prompt": String(b["prompt"])})
		for b: Variant in sc["pops"]:
			marks.append({"role": "cut-out", "prompt": String(b["prompt"])})
		out.append({"index": i, "words": " ".join(said), "brief": String((brief[0] as Dictionary)["prompt"])
			if not brief.is_empty() else "",
			"marks": marks})
		i += 1
	return out


## Scene [param n]'s layers in [param design]: `[{layer, role, key, prompt, placement, piece}]`, scenery and floor first.
func told_layers(design: Dictionary, n: int) -> Array:
	return layers_of(design).filter(func(l: Dictionary) -> bool: return int(l["scene"]) == n).map(func(l: Dictionary) -> Dictionary:
		return {"layer": String(l["layer"]).trim_prefix("piece "), "role": l["role"], "key": l["key"], "prompt": l["words"],
			"placement": placement_of(l["role"]), "piece": layer_of(design, n, l["layer"])})


func _painted(painter: Object, key: String) -> String:
	var st := String(painter.call("status", key))
	var wide := painted_shape(key)
	return _say("painted", {"shape": "%.2f" % wide}) if st == "ready" and wide > 0.0 else _say("unpainted", {st: true})


## Every scene of [param words] as [param design] has it: its words, its brief and its layers as they stand.
static func told(of_key: String, design: Dictionary, words: String, painter: Object) -> String:
	var of_it := of(of_key)
	var sizes: Variant = design.get("sizes")
	var out := PackedStringArray([of_it._say("sizes",
		{"sizes": JSON.stringify(sizes) if sizes is Dictionary and not (sizes as Dictionary).is_empty() else ""}), ""])
	for d: Dictionary in scenes_in(words):
		var entry := scene_of(design, int(d["index"]))
		out.append(of_it._say("scene", d.merged({"scale": "%.3f" % of_it.scale_of(entry), "layered": layered(entry),
			"layers": of_it.told_layers(design, int(d["index"])).map(func(l: Dictionary) -> Dictionary:
				var g: Dictionary = (l["piece"] as Dictionary).duplicate()
				g.erase("picture")
				return {"layer": l["layer"], "prompt": l["prompt"], "painted": of_it._painted(painter, l["key"]),
					"shape": JSON.stringify(g)})})))
	return "\n".join(out)


## [param design] with scene [param args]`.scene` of [param words] stood as [param args] say - its `back`, `floor`, `pieces` and
## `scale`, and the `sizes` of its kinds laid over the book's - or `{refused, ...}`, the reply that turns it away and its slots.
static func put(of_key: String, design: Dictionary, words: String, args: Dictionary) -> Dictionary:
	var count := scenes_in(words).size()
	var n := int(args.get("scene", -1))
	if n < 0 or n >= count:
		return {"refused": "no_scene_of", "scene": n, "last": count - 1}
	var out := design.duplicate(true)
	var spreads: Array = out.get("spreads", []) if out.get("spreads") is Array else []
	while spreads.size() <= n:
		spreads.append({})
	var entry: Dictionary = spreads[n] if spreads[n] is Dictionary else {}
	for role: String in ["back", "floor"]:
		if args.get(role) is Dictionary:
			entry[role] = args[role]
	if _positive(args.get("scale")):
		entry["scale"] = float(args["scale"])
	if args.get("sizes") is Dictionary:
		var sizes: Dictionary = out.get("sizes", {}) if out.get("sizes") is Dictionary else {}
		for k: Variant in args["sizes"]:
			if _positive(args["sizes"][k]):
				sizes[String(k).strip_edges().to_lower()] = float(args["sizes"][k])
		out["sizes"] = sizes
	if args.get("pieces") is Array:
		var pieces: Array = (args["pieces"] as Array).filter(func(p: Variant) -> bool: return p is Dictionary)
		if pieces.size() > of(of_key).most:
			return {"refused": "too_many", "most": of(of_key).most, "given": pieces.size()}
		entry["pieces"] = pieces
	spreads[n] = entry
	out["spreads"] = spreads
	return out


static func _positive(v: Variant) -> bool:
	return (v is float or v is int) and float(v) > 0.0


## [param design] kept as note [param note]'s and handed to what plays it, the document [param live] gives.
static func kept(of_key: String, note: String, design: Dictionary, live: Callable) -> bool:
	var err := of(of_key).save(note, design) if not note.is_empty() else ""
	if not err.is_empty():
		push_warning("ghost: %s design - %s" % [of_key, err])
	var doc: Variant = live.call() if live.is_valid() else null
	if doc is Dictionary:
		(doc as Dictionary)[of(of_key).block] = design
	return err.is_empty()


# [param image] asked of [param painter] where it has not been painted or asked for: "" asked, "-" not needed, else why it was
# not.
static func _wanted(painter: Object, image: Dictionary) -> String:
	return String(painter.call("generate", {"key": image["key"], "prompt": image["prompt"], "placement": image["placement"]})) \
		if String(painter.call("status", String(image["key"]))) in ["missing", "error"] else "-"


## Scene [param n] as it stands, each layer not painted yet asked of [param painter].
static func stood_told(of_key: String, design: Dictionary, n: int, painter: Object) -> String:
	var of_it := of(of_key)
	var entry := scene_of(design, n)
	var asked := 0
	var said := PackedStringArray()
	var all := of_it.told_layers(design, n)
	var heights := of_it._heights(design, entry, all)
	for l: Dictionary in all:
		var why := _wanted(painter, l)
		if why.is_empty():
			asked += 1
		elif why != "-":
			said.append(of_it._say("layer_unasked", {"layer": l["layer"], "why": why}))
		if l["role"] == "floor":
			said.append(of_it._say("floor_stands"))
			continue
		var p: Dictionary = l["piece"]
		var wide := painted_shape(l["key"])
		var back: bool = l["role"] == "back"
		said.append(of_it._say("layer_stands", {"layer": l["layer"], "stood": of_it._stands(design, p,
			maxf(float(p.get("aspect", of_it.cards.scenery["aspect"])), 0.3) if back else of_it.shape_of(l["key"]),
			wide <= 0.0 and not back, float(heights.get(l["layer"], -1.0)), entry)}))
	return of_it._say("stood", {"scene": n, "asked": asked, "one": asked == 1, "layers": "\n".join(said)})


# How tall each cut-out of [param all] stands, by its layer ([method UprightCards.together]): its size at the spread's scale and
# its depth, the spread shrunk together where one would not stand in the page.
func _heights(design: Dictionary, entry: Dictionary, all: Array) -> Dictionary:
	var up := all.filter(func(l: Dictionary) -> bool: return l["role"] == "piece" and not bool((l["piece"] as Dictionary).get("hidden", false)))
	var stood_at := cards.together(up.map(func(l: Dictionary) -> Dictionary: return l["piece"]),
		PackedFloat32Array(up.map(func(l: Dictionary) -> float: return asked_height(design, entry, l["piece"]) if (l["piece"] as Dictionary).has("z") else -1.0)),
		PackedFloat32Array(up.map(func(l: Dictionary) -> float: return shape_of(l["key"]))))
	var out := {}
	for i in up.size():
		out[up[i]["layer"]] = stood_at[i]
	return out


## How piece [param p] of spread [param entry] stands for a picture [param wide] wide for each of its tall, in words: a cut-out
## at [param stood] tall (its size at the spread's scale and depth, -1 for none), the scenery at its own height.
func _stands(design: Dictionary, p: Dictionary, wide: float, guessed: bool, stood: float, entry: Dictionary) -> String:
	if bool(p.get("hidden", false)):
		return _say("flat")
	var size := size_of(design, p)
	if stood > 0.0:
		var q := p.merged({"height": stood}, true)
		var fp := cards.stood(q, wide)
		var feet := PackedStringArray()
		for f in fp.feet:
			feet.append("(%.2f, %.2f)" % [f.x, f.y])
		var full := asked_height(design, entry, p)
		return _say("stands_sized", {"named": p.has("kind"), "kind": String(p["kind"]) if p.has("kind") else "",
			"size": "%.2f" % size, "z": "%.2f" % float(p.get("z", 0.0)), "stood": "%.2f" % stood, "feet": ", ".join(feet),
			"guessed": guessed, "shrunk": "%.0f" % (100.0 * (1.0 - stood / full)) if stood < full - 0.005 else ""})
	if not p.has("z") or not p.has("height"):
		return _say("unplaced")
	var fp := cards.stood(p, wide)
	var h := fp.height
	var asked := float(p.get("height", 0.4))
	var feet := PackedStringArray()
	for f in fp.feet:
		feet.append("(%.2f, %.2f)" % [f.x, f.y])
	return _say("stands", {"height": "%.2f" % h, "feet": ", ".join(feet), "guessed": guessed,
		"asked": "%.2f" % asked if h < asked - 0.005 else ""})


## Scene [param n]'s layers and how each is painted, once none of them is waiting for [param painter] or being painted, or [param
## seconds] are up.
static func waited(of_key: String, design: Dictionary, n: int, painter: Object, seconds: float) -> String:
	var all := of(of_key).told_layers(design, n)
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until and all.any(func(l: Dictionary) -> bool:
		return String(painter.call("status", l["key"])) in ["queued", "running"]):
		await (Engine.get_main_loop() as SceneTree).process_frame
	return "\n".join(PackedStringArray(all.map(func(l: Dictionary) -> String:
		var failed := String(painter.call("status", l["key"])) == "error"
		return of(of_key)._say("layer_painted",
			{"layer": l["layer"], "painted": of(of_key)._painted(painter, l["key"]), "failed": failed,
			"error": painter.call("error_of", l["key"]) if failed else ""}))))


## Layer [param layer] of scene [param n] painted again with only [param ask] changed: what is said, or `{error}`.
static func repainted(of_key: String, design: Dictionary, n: int, layer: String, ask: String, painter: Object) -> Variant:
	var of_it := of(of_key)
	var found := of_it.told_layers(design, n).filter(func(l: Dictionary) -> bool: return l["layer"] == layer)
	if found.is_empty():
		return {"error": of_it._say("no_layer", {"scene": n, "layer": layer})}
	if String(painter.call("status", found[0]["key"])) != "ready":
		return {"error": of_it._say("layer_unpainted", {"layer": layer})}
	if ask.is_empty():
		return {"error": of_it._say("no_ask")}
	var why := _again(painter, found[0], ask)
	return of_it._say("layer_repainting", {"layer": layer}) if why.is_empty() else {"error": why}


static func _again(painter: Object, image: Dictionary, ask: String) -> String:
	return String(painter.call("refine", {"key": image["key"], "prompt": image["prompt"], "placement": image["placement"]}, ask))


## The cover's picture: [param design]'s own, else the script's (`<!-- image (cover): -->`) - `{key, prompt, placement, own}`, {}
## for none.
static func cover_picture(design: Dictionary, words: String) -> Dictionary:
	var c := cover_of(design)
	var key := cover_key(c)
	if not key.is_empty():
		return {"key": key, "prompt": String(c["picture"]).strip_edges(), "placement": Illustrations.COVER, "own": true}
	for b: Dictionary in Manuscript.blocks(Manuscript.read_part(words)):
		if String(b.get("placement", "")) == Illustrations.COVER:
			return {"key": String(b["key"]), "prompt": String(b["prompt"]), "placement": Illustrations.COVER, "own": false}
	return {}


## The cover of [param words] as it stands: its title and author, its picture's words and whether it is painted, and where the
## picture sits in its room.
static func cover_told(of_key: String, design: Dictionary, words: String, painter: Object) -> String:
	var pic := cover_picture(design, words)
	var c := cover_of(design)
	return of(of_key)._say("cover",
		{"title": FrontMatter.field_of(words, "book"), "author": FrontMatter.field_of(words, "author"),
		"has_picture": not pic.is_empty(), "picture": String(pic.get("prompt", "")),
		"painted": of(of_key)._painted(painter, pic["key"]) if not pic.is_empty() else "", "own": bool(pic.get("own", false)),
		"scale": "%.2f" % float(c.get("scale", 1.0)), "x": "%.2f" % float(c.get("x", 0.0)), "y": "%.2f" % float(c.get("y", 0.0))})


## [param design] with its cover as [param args] say: the picture's `scale`, `x` and `y` kept to their room, and a `picture` of
## its own.
static func cover_put(design: Dictionary, args: Dictionary) -> Dictionary:
	var out := design.duplicate(true)
	var c := cover_of(out)
	for k: String in COVER_ROOM:
		if args.has(k):
			c[k] = clampf(float(args[k]), COVER_ROOM[k], 1.0)
	var asked := String(args.get("picture", "")).strip_edges()
	if not asked.is_empty():
		c["picture"] = asked
	out["cover"] = c
	return out


## The least each number of a cover's place may be; the most is 1.
const COVER_ROOM := {"scale": BoundBookPart.COVER_LEAST, "x": -1.0, "y": -1.0}


static func cover_least() -> float:
	return BoundBookPart.COVER_LEAST


## The cover as [param args] left it, what of them was kept to its room, and its picture asked of [param painter] - a new one, or
## the one it has with only its `ask` changed: what is said, or `{error}`.
static func cover_set(of_key: String, design: Dictionary, words: String, args: Dictionary, painter: Object) -> Variant:
	var of_it := of(of_key)
	var said := PackedStringArray()
	for k: String in COVER_ROOM:
		if args.has(k) and (float(args[k]) < COVER_ROOM[k] - 1e-6 or float(args[k]) > 1.0 + 1e-6):
			said.append(of_it._say("outside", {"name": k, "value": "%.2f" % float(args[k]), "least": "%.2f" % COVER_ROOM[k]}))
	var pic := cover_picture(design, words)
	if not String(args.get("picture", "")).strip_edges().is_empty():
		var why := _wanted(painter, pic)
		if why != "-":
			said.append(of_it._say("cover_painting") if why.is_empty() else of_it._say("cover_unasked", {"why": why}))
	var ask := String(args.get("ask", "")).strip_edges()
	if not ask.is_empty():
		if pic.is_empty():
			return {"error": of_it._say("cover_bare")}
		if String(painter.call("status", pic["key"])) != "ready":
			return {"error": of_it._say("cover_unpainted")}
		var why := _again(painter, pic, ask)
		if not why.is_empty():
			return {"error": why}
		said.append(of_it._say("cover_repainting"))
	return "\n".join(PackedStringArray([of_it._say("cover_set", {"cover": cover_told(of_key, design, words, painter)})]) + said)
