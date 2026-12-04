extends RefCounted
class_name PopupDesign

## PopupDesign - how a pop-up book's spreads are made, layer by layer ([PopupPart]): the note's own, kept in its folder as JSON
## ([constant FILE], [method folder_of]) and carried to the book in the reading's document (`popup`). Written by the paper
## engineer ([PopupEngineer]), who makes each scene from the script's brief for it (`<!-- spread: -->`) in layers of its own:
## each layer is a picture of its own words (painted as [method pictures_of] says) standing as a piece of card does.
##
##     {"cover": {"picture": "...",                 the cover's own painting, in place of the script's (`<!-- image (cover): -->`)
##                "scale": 0.8,                     its size, a share of the largest it may stand between the title and author
##                "x": 0.0, "y": 0.0},              where it sits in what its room leaves round it, -1 to 1 each way (0 centered)
##      "sizes": {"person": 1.8, ...},              each kind of thing's real height in meters, named once for the book
##      "spreads": [                                one a scene, in order
##         {"back": LAYER,                          the scenery, standing whole behind everything (a theater's flat)
##          "floor": {"picture": "..."},            printed flat on both pages under the pieces, seen from above
##          "scale": 0.25,                          how tall a meter stands at the spine's depth (page units; [constant SCALE])
##          "pieces": [LAYER, ...]}]}               cut-outs, farthest back first (at most [constant MOST])
##
##     LAYER  {"picture": "a crowd, seen ...",      what is painted for it: a cut-out on magenta, the scenery whole
##             "z": -0.2,                           depth of the crease on the spine (page units; + toward the reader)
##             "x": 0.0,                            ...and across from it (0: on the spine)
##             "kind": "person",                    a cut-out: what it shows, its height the design's `sizes` say ...
##             "size": 1.8,                         ...or its own (meters): the tallest thing in its picture
##             "height": 0.45,                      the scenery: how tall it stands at most (a page is 1 wide, 1.5 deep)
##             "folds": [0.5],                      where the picture is creased, as fractions across it
##             "turns": [-18, 18],                  each panel turned from facing the reader (degrees; + its right end back)
##             "at": 1,                             which crease (0 the left edge, folds.size() + 1 the right) is on the spine
##             "aspect": 2.4,                       the scenery's shape (width / height), its picture cropped to it
##             "hand": {"x": 0.2, "turn": 10}}      what a person set of it by hand, laid over the rest ([constant HAND])
##
## A LAYER IS MOVED AND SIZED BY HAND ([constant HAND], [method set_by_hand]): where it stands, how large and how its folds are
## turned as a whole (`turn`, degrees added to every panel's), kept in its `hand` beside what the engineer wrote - unset, the
## engineer's holds again - and stood by the book as the two laid together ([method by_hand]). A value is clamped as it is set so
## the piece still rests on its page: its foot inside the page and off the words, and standing at least [constant LEAST_TALL].
## A piece set by hand stands by itself ([method PopupPart.shared_ask]): it never shrinks the spread's others.
## A floor is printed, so its place is which part of its picture the pages show.
##
## A CUT-OUT STANDS AS TALL AS WHAT IT SHOWS ([method asked_height]): its real height (its `size`, else its `kind`'s in `sizes`)
## times its spread's `scale`, smaller the farther back it stands ([method depth_of]) as a stage set's figures are; the book
## shrinks a whole spread together where one of its cut-outs would not stand inside the page ([method PopupPart.stood_heights]),
## so things of a kind stand alike at a depth and a person is never taller than a house. A design written before sizes (its
## cut-outs given heights) is read as one with them ([method migrated]): each cut-out's size worked back from the height it
## stood at, so the book keeps its shape until the engineer stands it again.
##
## The cover is composed by the book ([method BoundBookPart.fit_cover], [method BoundBookPart.cover_plan]). A scene the design
## says nothing of stands what the script's own picture marks say, if any (`<!-- image: -->` its scenery,
## `<!-- popup: -->` its cut-outs).

## The most cut-outs a designed spread stands (beside its scenery and floor).
const MOST := 10
const FILE := "popup.json"
## How tall a meter stands at the spine's depth where a spread does not say (page units), and how much smaller a thing stands
## for each page unit farther back (larger nearer).
const SCALE := 0.25
const DEPTH_FALL := 0.4
## A cut-out's picture shape where its painting's is not known (width over height).
const SHAPE := 0.8
## The least a piece moved or sized by hand stands (page units), and the room kept between its crease and the edge of where a
## piece may stand.
const LEAST_TALL := 0.06
const HAND_EDGE := 0.04
## What a person sets of a layer by hand, by its role: each a field of the Props card's entry ([SchemaForm]'s shape), its range
## what [method hand_fields] gives the page's.
const HAND := {
	"piece": {
		"x": {"label": "Across", "type": "float", "step": 0.01,
			"blurb": "Where its crease stands across the spread, in page widths from the spine: - left, + right."},
		"z": {"label": "Depth", "type": "float", "step": 0.01,
			"blurb": "Where its crease stands from the spine's middle, in page widths: - toward the head of the book, + toward the reader."},
		"size": {"label": "Size", "type": "float", "min": 0.02, "max": 12.0, "step": 0.05,
			"blurb": "How tall what it shows really is, in meters: the spread's scale stands it. As large as its feet have page for, off the words: nearer the spine it has more room. Sized by hand it may stand taller than folds flat inside the shut book."},
		"turn": {"label": "Turn", "type": "float", "min": -45.0, "max": 45.0, "step": 1.0,
			"blurb": "Its folds turned as one, in degrees: + its right end back."}},
	"back": {
		"x": {"label": "Across", "type": "float", "step": 0.01,
			"blurb": "Where the scenery's crease stands across the spread, in page widths from the spine."},
		"z": {"label": "Depth", "type": "float", "step": 0.01,
			"blurb": "Where the scenery stands from the spine's middle, in page widths: - toward the head of the book."},
		"height": {"label": "Height", "type": "float", "min": 0.12, "max": 1.2, "step": 0.01,
			"blurb": "How tall the scenery stands at most, in page widths. Held to what stands inside the page."},
		"turn": {"label": "Turn", "type": "float", "min": -30.0, "max": 30.0, "step": 1.0,
			"blurb": "Its folds turned as one, in degrees: + its right end back."}},
	"floor": {
		"x": {"label": "Across", "type": "float", "min": -1.0, "max": 1.0, "step": 0.02,
			"blurb": "Which part of the picture the pages show, across: -1 its left, 1 its right, of what its size leaves."},
		"z": {"label": "Depth", "type": "float", "min": -1.0, "max": 1.0, "step": 0.02,
			"blurb": "Which part of the picture the pages show, up and down: -1 its top, 1 its bottom, of what is left over."},
		"size": {"label": "Size", "type": "float", "min": 1.0, "max": 3.0, "step": 0.02,
			"blurb": "How large the picture is printed: 1 covers the pages, more prints it larger."}},
}


## Where note [param note]'s design is kept ("" for a note with no file).
static func path_of(note: String) -> String:
	var dir := folder_of(note)
	return "" if dir.is_empty() else dir.path_join(FILE)


## Note [param note]'s own folder ([method NoteUpload.folder_of], reached by path: what it compiles with reads the show,
## which a bare test has none of).
static func folder_of(note: String) -> String:
	if note.is_empty():
		return ""
	return String((load("res://src/reading/note_upload.gd") as GDScript).call("folder_of", note))


## Note [param note]'s design, {} where it has none (or none that reads).
## A design read as one of sizes ([method migrated]).
static func load_of(note: String) -> Dictionary:
	return read_file(path_of(note))


## The design in the file at [param path], read as [method load_of] reads it; {} for none.
static func read_file(path: String) -> Dictionary:
	return migrated(written(path))


## Note [param note]'s design as [method load_of] reads it, read once for each time its file changes ([method Files.held]):
## SHARED, never changed. What a card or a pipeline row asks at each refresh: a read is the file parsed and every cut-out's
## painting asked its shape ([method migrated]).
static func held_of(note: String) -> Dictionary:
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
static func depth_of(z: float) -> float:
	return maxf(1.0 + DEPTH_FALL * z, 0.2)


## How tall a meter stands at the spine's depth in spread [param entry] (page units).
static func scale_of(entry: Dictionary) -> float:
	var v: Variant = entry.get("scale")
	return float(v) if (v is float or v is int) and float(v) > 0.0 else SCALE


## The real height of what cut-out [param piece] shows (meters): its own `size`, else its `kind`'s in [param design]'s `sizes`;
## -1 where neither says.
static func size_of(design: Dictionary, piece: Dictionary) -> float:
	var own: Variant = piece.get("size")
	if (own is float or own is int) and float(own) > 0.0:
		return float(own)
	var sizes: Variant = design.get("sizes")
	var kind := String(piece.get("kind", "")).strip_edges().to_lower()
	if sizes is Dictionary and not kind.is_empty():
		for k in sizes:
			if String(k).strip_edges().to_lower() == kind and (sizes[k] is float or sizes[k] is int) and float(sizes[k]) > 0.0:
				return float(sizes[k])
	return -1.0


## How tall cut-out [param piece] of spread [param entry] asks to stand (page units): its real height at the spread's scale and
## its depth; -1 where it has no size (the book stands it where it would put it).
static func asked_height(design: Dictionary, entry: Dictionary, piece: Dictionary) -> float:
	var size := size_of(design, piece)
	if size <= 0.0:
		return -1.0
	return size * scale_of(entry) * depth_of(float(piece.get("z", 0.0)))


## [param design] as one of sizes: each cut-out with neither a size nor a sized kind, but a height and a depth, given the size
## that stands it as tall as it stood under that height ([method PopupPart.footprint], at its painting's shape), its spread
## given its scale ([constant SCALE] where it says none); its height let go. A design already of sizes comes back as it is. Pure
## but for reading the paintings' sizes.
static func migrated(design: Dictionary) -> Dictionary:
	var spreads: Variant = design.get("spreads")
	if not (spreads is Array):
		return design
	var out := design
	var copied := false
	var words_z := (PopupLayout.TEXT_TOP - 0.5) * BookKit.PAGE_H - 0.02
	for n in (spreads as Array).size():
		var entry: Variant = spreads[n]
		if not (entry is Dictionary) or not ((entry as Dictionary).get("pieces") is Array):
			continue
		for i in ((entry as Dictionary)["pieces"] as Array).size():
			var piece: Variant = entry["pieces"][i]
			if not (piece is Dictionary) or size_of(design, piece) > 0.0 or not piece.has("height") or not piece.has("z"):
				continue
			if not copied:
				out = design.duplicate(true)
				copied = true
			var e: Dictionary = out["spreads"][n]
			var pc: Dictionary = e["pieces"][i]
			var words := String(pc.get("picture", "")).strip_edges()
			var shape := shape_of(key_of("piece", words)) if not words.is_empty() else SHAPE
			var stood := float(PopupPart.footprint(pc, shape, words_z)["height"])
			if not e.has("scale"):
				e["scale"] = SCALE
			pc["size"] = snappedf(stood / (scale_of(e) * depth_of(float(pc["z"]))), 0.0001)
			pc.erase("height")
	return out


## Width over height of painting [param key], read from its file's header; [constant SHAPE] where none is painted.
static func shape_of(key: String) -> float:
	var path := Illustrations.path_for(key)
	if path.is_empty():
		return SHAPE
	var size := ImageHeader.size_of(path)
	return float(size.x) / float(size.y) if size.x > 0 and size.y > 0 else SHAPE


## The depth the words begin at on a spread (page units from the spine's middle): a piece stands back of it.
static func words_z() -> float:
	return (PopupLayout.TEXT_TOP - 0.5) * BookKit.PAGE_H - 0.02


## The role of layer [param layer] ("back", "floor", "piece N"): its key in [constant HAND].
static func role_of(layer: String) -> String:
	return layer if layer in ["back", "floor"] else "piece"


## What a person sets of a layer of role [param role], each field with the range the page gives it ([constant HAND]).
static func hand_fields(role: String) -> Dictionary:
	var out: Dictionary = (HAND.get(role, {}) as Dictionary).duplicate(true)
	if role == "floor":
		return out
	var reach := PopupPart.REACH_X - HAND_EDGE
	out["x"]["min"] = -reach if role == "piece" else -0.5
	out["x"]["max"] = reach if role == "piece" else 0.5
	out["z"]["min"] = PopupPart.BACK_Z + HAND_EDGE
	out["z"]["max"] = snappedf(words_z() - HAND_EDGE, 0.01) if role == "piece" else 0.0
	return out


## Layer [param layer] ("back", "floor", "piece N") of scene [param scene] in [param design] as written, {} for none.
static func layer_of(design: Dictionary, scene: int, layer: String) -> Dictionary:
	var entry := scene_of(design, scene)
	if layer in ["back", "floor"]:
		return entry[layer] if entry.get(layer) is Dictionary else {}
	var i := int(layer.get_slice(" ", 1)) if layer.begins_with("piece ") and layer.get_slice(" ", 1).is_valid_int() else -1
	var pieces: Array = entry.get("pieces", []) if entry.get("pieces") is Array else []
	return pieces[i] if i >= 0 and i < pieces.size() and pieces[i] is Dictionary else {}


## Layer [param layer] as the book stands it: what a person set by hand laid over what was written ([constant HAND]).
static func stood(layer: Dictionary) -> Dictionary:
	return layer.merged(layer["hand"], true) if layer.get("hand") is Dictionary else layer


## [param design] with every layer as the book stands it ([method stood]); itself where nothing is set by hand.
static func by_hand(design: Dictionary) -> Dictionary:
	var spreads: Variant = design.get("spreads")
	if not (spreads is Array):
		return design
	var any := false
	for entry in spreads:
		if not (entry is Dictionary):
			continue
		for role in ["back", "floor"]:
			any = any or (entry.get(role) is Dictionary and (entry[role] as Dictionary).get("hand") is Dictionary)
		for p in (entry.get("pieces", []) if entry.get("pieces") is Array else []):
			any = any or (p is Dictionary and (p as Dictionary).get("hand") is Dictionary)
	if not any:
		return design
	var out := design.duplicate(true)
	for entry in out["spreads"]:
		if not (entry is Dictionary):
			continue
		for role in ["back", "floor"]:
			if entry.get(role) is Dictionary:
				entry[role] = stood(entry[role])
		if entry.get("pieces") is Array:
			for i in (entry["pieces"] as Array).size():
				if entry["pieces"][i] is Dictionary:
					entry["pieces"][i] = stood(entry["pieces"][i])
	return out


## Every layer of [param design] a person can move by hand, in order: `[{scene, layer, role, words, key}]` - a made scene's
## scenery, floor and cut-outs, each with the words it is painted from and its picture's key.
static func layers_of(design: Dictionary) -> Array:
	var out: Array = []
	var spreads: Array = design.get("spreads", []) if design.get("spreads") is Array else []
	for n in spreads.size():
		var entry: Dictionary = spreads[n] if spreads[n] is Dictionary else {}
		if not layered(entry):
			continue
		var names: Array = ["back", "floor"]
		for i in mini((entry.get("pieces", []) as Array).size() if entry.get("pieces") is Array else 0, MOST):
			names.append("piece %d" % i)
		for name in names:
			var words := String(layer_of(design, n, String(name)).get("picture", "")).strip_edges()
			if not words.is_empty():
				var role := role_of(String(name))
				out.append({"scene": n, "layer": name, "role": role, "words": words, "key": key_of(role, words)})
	return out


## What field [param field] of layer [param layer] of scene [param scene] is now, as the book stands it: its hand-set value,
## else what was written, else what the book takes where nothing says.
static func hand_now(design: Dictionary, scene: int, layer: String, field: String) -> float:
	var l := stood(layer_of(design, scene, layer))
	var role := role_of(layer)
	if field == "size" and role == "piece":
		return maxf(size_of(design, l), 0.0)
	var v: Variant = l.get(field)
	if v is float or v is int:
		return float(v)
	if role == "back" and PopupPart.SCENERY.has(field):
		return float(PopupPart.SCENERY[field])
	return 1.0 if field == "size" else 0.0


## [param design] with field [param field] of layer [param layer] of scene [param scene] set by hand to [param value] (null:
## unset, what was written holding again), clamped so the piece still rests on its page ([constant HAND]) - its picture
## [param shape] wide for each of its tall: `{design}` (a copy; [param design] is left as it is; with `held`, why it stands
## smaller than asked) or `{error}`. Pure.
static func set_by_hand(design: Dictionary, scene: int, layer: String, field: String, value: Variant,
		shape := SHAPE) -> Dictionary:
	var role := role_of(layer)
	var fields := hand_fields(role)
	if layer_of(design, scene, layer).is_empty():
		return {"error": "the design has no such layer"}
	if not fields.has(field):
		return {"error": "a %s has no %s to set" % [{"piece": "cut-out", "back": "scenery"}.get(role, role), field]}
	var out := design.duplicate(true)
	var l := layer_of(out, scene, layer)
	var hand: Dictionary = l["hand"] if l.get("hand") is Dictionary else {}
	if value == null:
		hand.erase(field)
	else:
		if not (value is float or value is int):
			return {"error": "%s is a number" % String(fields[field]["label"]).to_lower()}
		var was := hand_now(design, scene, layer, field)
		var asked := clampf(float(value), float(fields[field]["min"]), float(fields[field]["max"]))
		hand[field] = asked
		l["hand"] = hand
		if role != "floor":
			hand[field] = _resting(out, scene, role, l, field, was, shape)
		hand[field] = snappedf(float(hand[field]), 0.0001)
		# (held smaller than asked: said, with the way it has more room - and where it could not grow at all, nothing is set)
		if field in ["size", "height"] and float(hand[field]) < asked - 0.001:
			var why := _held_why(role, l, shape)
			if float(hand[field]) <= was + 0.001:
				return {"error": why}
			return {"design": out, "held": why}
	if hand.is_empty():
		l.erase("hand")
	else:
		l["hand"] = hand
	return {"design": out}


## The value of field [param field] in layer [param l]'s `hand` (scene [param scene] of [param design]) held to where the piece
## of role [param role] rests on its page: a size or a height to what stands at its place, no less than [constant LEAST_TALL];
## a place or a turn brought back toward [param was] until the piece stands that tall there.
static func _resting(design: Dictionary, scene: int, role: String, l: Dictionary, field: String, was: float,
		shape: float) -> float:
	var hand: Dictionary = l["hand"]
	var entry := scene_of(design, scene)
	var room := func() -> float: return room_of(role, l, shape)
	if field == "height":
		return clampf(float(hand[field]), minf(LEAST_TALL, room.call()), room.call())
	if field == "size":
		var per := scale_of(entry) * depth_of(float(stood(l).get("z", 0.0)))
		return clampf(float(hand[field]), minf(LEAST_TALL, room.call()) / per, maxf(room.call(), LEAST_TALL) / per)
	if room.call() >= LEAST_TALL:
		return float(hand[field])
	# pushed where it cannot stand: the nearest to what was asked where it can, found between that and where it was
	var asked := float(hand[field])
	hand[field] = was
	if room.call() < LEAST_TALL:
		return asked
	var lo := was
	var hi := asked
	for i in 14:
		var mid := (lo + hi) * 0.5
		hand[field] = mid
		if room.call() >= LEAST_TALL:
			lo = mid
		else:
			hi = mid
	return lo


## How tall a hand can stand the piece of role [param role] layer [param l] is, at most, where it is ([method stood]; laid over
## with [param more]), by itself: the scenery at its own shape, a cut-out at its picture's [param shape] ([method
## PopupPart.footprint]: its feet inside the page and off the words - taller than what folds flat inside the page, which holds
## only what the engineer sized).
static func room_of(role: String, l: Dictionary, shape: float, more := {}) -> float:
	var whole: Dictionary = (PopupPart.SCENERY if role == "back" else PopupPart.V).merged(stood(l), true).merged(more, true)
	# (the room a hand has: [method PopupPart.sized_by_hand])
	whole["hand"] = {"size": 1.0}
	return float(PopupPart.footprint(whole.merged({"height": 100.0}, true),
		maxf(float(whole["aspect"]), 0.3) if role == "back" else shape, words_z())["height"])


# Why a piece stands smaller than asked, and the way it has more room: tried a step nearer the spine, farther back and nearer
# the reader.
static func _held_why(role: String, l: Dictionary, shape: float) -> String:
	var at := stood(l)
	var x := float(at.get("x", 0.0))
	var z := float(at.get("z", 0.0))
	var here := room_of(role, l, shape)
	var best := ""
	var most := here * 1.02
	for way in [["Across nearer 0 (toward the spine)", {"x": x - signf(x) * minf(absf(x), HAND_STEP)}],
			["a lower Depth (farther back)", {"z": z - HAND_STEP}], ["a higher Depth (nearer the reader)", {"z": z + HAND_STEP}]]:
		var r := room_of(role, l, shape, way[1])
		if r > most:
			most = r
			best = String(way[0])
	return "It is as large as it can stand here with its feet on the page and off the words. " \
		+ ("It has more room with %s." % best
		if not best.is_empty() else "Turn it, or move it, for more room.")


## How far a piece is tried moved to find where it has more room (page units).
const HAND_STEP := 0.08


## [param design] kept as note [param note]'s. "" done, else why not. Never from a process that may not write the author's things.
static func save(note: String, design: Dictionary) -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var st: Node = tree.root.get_node_or_null("Settings") if tree != null else null
	# Settings by name, so this loads in a bare test where no autoload is; with none, nothing may be written
	if st == null or bool(st.call("is_read_only")):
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
	for p in (entry.get("pieces", []) if entry.get("pieces") is Array else []):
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
static func pictures_of(design: Dictionary) -> Array:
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
		for role in ["back", "floor"]:
			if entry.get(role) is Dictionary:
				layers.append([role, role, entry[role]])
		var pieces: Array = entry.get("pieces", []) if entry.get("pieces") is Array else []
		for i in mini(pieces.size(), MOST):
			if pieces[i] is Dictionary:
				layers.append(["piece", "piece %d" % i, pieces[i]])
		for l in layers:
			var words := String((l[2] as Dictionary).get("picture", "")).strip_edges()
			if words.is_empty():
				continue
			var key := key_of(String(l[0]), words)
			if seen.has(key):
				continue
			seen[key] = true
			out.append({"key": key, "prompt": words, "placement": placement_of(String(l[0])), "scene": n, "layer": l[1]})
	return out
