extends AgentToolset
class_name PopupTools

## PopupTools - what the paper engineer ([PopupEngineer]) can do while it makes a pop-up book's spreads in layers: read each
## scene (its words and the script's brief for its spread), stand a scene's layers - each a picture of its own words, painted
## as a cut-out, as scenery or as a floor ([PopupDesign]) - wait while new paintings land, look at the spread as the show sees it
## and from above and the side ([PopupStudio]), and refine one layer's painting with only what it asks changed. The cover
## likewise: looked at closed as the show opens on it, its picture sized and placed in its room between the title and the author
## ([method BoundBookPart.cover_plan]), refined or given a painting of its own in place of the script's. The design is kept at
## each change and handed to a playing book at once. The script's words are never touched. Served as tools ([AgentTools]); what
## the engineer reads of them and their answers, and the line its Pipeline row shows ([member doing]), is
## rules/popup/engineer.yaml's.

## The studio that photographs a spread, by path: loaded when a look is asked for (it draws through the app's own stage, which
## a bare test has none of).
const STUDIO := "res://src/row/popup_studio.gd"
## The views a look may ask for ([PopupStudio]).
const VIEWS := ["front", "above", "side"]
## The longest one wait may be (seconds): an agent's call is given ten minutes.
const WAIT_MOST := 300
## A layer as `stand` is given it.
const LAYER := {"type": "object", "properties": {
	"picture": {"type": "string"}, "z": {"type": "number"}, "x": {"type": "number"}, "kind": {"type": "string"},
	"size": {"type": "number"}, "height": {"type": "number"},
	"folds": {"type": "array", "items": {"type": "number"}}, "turns": {"type": "array", "items": {"type": "number"}},
	"at": {"type": "integer"}, "aspect": {"type": "number"}, "hidden": {"type": "boolean"}}}

const RULES := "popup/engineer"
const TOOLS := {
	"scenes": {"writes": "nothing", "by": "_scenes_said"},
	"stand": {"args": {"scene": {"type": "integer"}, "back": LAYER, "floor": LAYER, "pieces": {"type": "array", "items": LAYER},
			"scale": {"type": "number"}, "sizes": {"type": "object", "additionalProperties": {"type": "number"}}},
		"required": ["scene"], "writes": "note", "by": "_stand_now"},
	"wait": {"args": {"scene": {"type": "integer"}, "seconds": {"type": "number"}}, "required": ["scene"], "writes": "nothing",
		"by": "_wait_now"},
	"look": {"args": {"scene": {"type": "integer"}, "views": {"type": "array", "items": {"type": "string"}}},
		"required": ["scene"], "writes": "nothing", "by": "_look_now"},
	"refine": {"args": {"scene": {"type": "integer"}, "layer": {"type": "string"}, "ask": {"type": "string"}},
		"required": ["scene", "layer", "ask"], "writes": "note", "by": "_refine_now"},
	"look_cover": {"writes": "nothing", "by": "_look_cover_now"},
	"cover": {"args": {"scale": {"type": "number"}, "x": {"type": "number"}, "y": {"type": "number"},
			"picture": {"type": "string"}, "ask": {"type": "string"}}, "writes": "note", "by": "_cover_now"},
}

## The note's path: its design is kept in its folder.
var note := ""
## The note's words as they stand: `func() -> String`.
var body: Callable
## The reading's document the book draws (its desk, its light), `func() -> Dictionary`; the design is set in it as it changes.
var document: Callable
## A picture asked for: `func(image: Dictionary) -> String` (`{key, prompt, placement}`), "" queued, else why not.
var paint: Callable = Illustrations.generate
## A picture painted again with only [param ask] changed: `func(image: Dictionary, ask: String) -> String`.
var redo: Callable = Illustrations.refine
## Where a picture is: `func(key: String) -> String`, Illustrations' status ("missing", "queued", "running", "ready", "error").
var state: Callable = Illustrations.status
## The design as it stands.
var design := {}
var _shapes := {}                # picture key -> width / height of its painting


func instructions() -> String:
	return say("instructions")


func _words() -> Dictionary:
	return {"most": PopupDesign.MOST, "wait_most": WAIT_MOST, "least": BoundBookPart.COVER_LEAST}


func _refuse(_name: String) -> Dictionary:
	if _note_words().is_empty():
		return {"error": reply("closed")}
	return {}


func _no_tool(name: String) -> Dictionary:
	return {"error": reply("no_tool", {"name": name})}


## The note's words as they stand, "" once it is closed.
func _note_words() -> String:
	return String(body.call()) if body.is_valid() else ""


## What the engineer is doing now, in a few words, as its last tool call says it ("" before any): the line its Pipeline row
## shows while it works ([method PopupEngineer.line]).
var doing := ""


## [member doing] said for a call to [param tool] (its rules' `doing`), on the scene [param args] names.
func _doing(tool: String, args: Dictionary = {}) -> void:
	doing = say("doing", {tool: true, "scene": int(args.get("scene", 0)) + 1})


func _scenes_said() -> Dictionary:
	_doing("scenes")
	return {"text": scenes_text(_note_words())}


func _stand_now(args: Dictionary) -> Dictionary:
	_doing("stand", args)
	return _stand(_note_words(), args)


func _wait_now(args: Dictionary) -> Dictionary:
	_doing("wait", args)
	return await _wait(_note_words(), args)


func _look_now(args: Dictionary) -> Dictionary:
	_doing("look", args)
	return await _look(_note_words(), args)


func _refine_now(args: Dictionary) -> Dictionary:
	_doing("refine", args)
	return _refine(_note_words(), args)


func _look_cover_now() -> Dictionary:
	_doing("look_cover")
	return await _look_cover(_note_words())


func _cover_now(args: Dictionary) -> Dictionary:
	_doing("cover")
	return _cover(_note_words(), args)


## The cover of [param words] as the engineer is told it: its title and author, its picture's words and whether it is painted,
## and where the picture sits in its room.
func cover_text(words: String) -> String:
	var pic := _cover_picture(words)
	var c := PopupDesign.cover_of(design)
	return reply("cover", {"title": FrontMatter.field_of(words, "book"), "author": FrontMatter.field_of(words, "author"),
		"has_picture": not pic.is_empty(), "picture": String(pic.get("prompt", "")),
		"painted": _painted_said(String(pic["key"])) if not pic.is_empty() else "", "own": bool(pic.get("own", false)),
		"scale": "%.2f" % float(c.get("scale", 1.0)), "x": "%.2f" % float(c.get("x", 0.0)), "y": "%.2f" % float(c.get("y", 0.0))})


## The cover's picture: the design's own, else the script's (`<!-- image (cover): -->`) - `{key, prompt, placement, own}`, {}
## for none.
func _cover_picture(words: String) -> Dictionary:
	var c := PopupDesign.cover_of(design)
	var key := PopupDesign.cover_key(c)
	if not key.is_empty():
		return {"key": key, "prompt": String(c["picture"]).strip_edges(), "placement": Illustrations.COVER, "own": true}
	for b: Variant in Manuscript.blocks(Manuscript.read_part(words)):
		if String((b as Dictionary).get("placement", "")) == Illustrations.COVER:
			return {"key": String(b["key"]), "prompt": String(b["prompt"]), "placement": Illustrations.COVER, "own": false}
	return {}


func _cover(words: String, args: Dictionary) -> Dictionary:
	var c := PopupDesign.cover_of(design).duplicate()
	var said := PackedStringArray()
	for k: Variant in ["scale", "x", "y"]:
		if not args.has(k):
			continue
		var lo := BoundBookPart.COVER_LEAST if k == "scale" else -1.0
		var v := float(args[k])
		if v < lo - 1e-6 or v > 1.0 + 1e-6:
			said.append(reply("outside", {"name": k, "value": "%.2f" % v, "least": "%.2f" % lo}))
		c[k] = clampf(v, lo, 1.0)
	var asked := String(args.get("picture", "")).strip_edges()
	if not asked.is_empty():
		c["picture"] = asked
	design["cover"] = c
	_keep()
	var pic := _cover_picture(words)
	if not asked.is_empty():
		var st := String(state.call(String(pic["key"]))) if state.is_valid() else "missing"
		if st == "missing" or st == "error":
			var why := String(paint.call({"key": pic["key"], "prompt": pic["prompt"], "placement": pic["placement"]})) \
				if paint.is_valid() else reply("no_painter")
			said.append(reply("cover_painting") if why.is_empty() else reply("cover_unasked", {"why": why}))
	var ask := String(args.get("ask", "")).strip_edges()
	if not ask.is_empty():
		if pic.is_empty():
			return {"error": reply("cover_bare")}
		if String(state.call(String(pic["key"]))) != "ready":
			return {"error": reply("cover_unpainted")}
		var why := String(redo.call({"key": pic["key"], "prompt": pic["prompt"], "placement": pic["placement"]}, ask)) \
			if redo.is_valid() else reply("no_painter")
		if not why.is_empty():
			return {"error": why}
		said.append(reply("cover_repainting"))
	said.insert(0, reply("cover_set", {"cover": cover_text(words)}))
	return {"text": "\n".join(said)}


func _look_cover(words: String) -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return {"text": reply("no_pictures")}
	var doc: Dictionary = (document.call() as Dictionary).duplicate() if document.is_valid() else {}
	doc["source"] = words
	doc["title"] = FrontMatter.field_of(words, "title")
	doc["popup"] = design
	var images: Array = await (load(STUDIO) as GDScript).call("look_cover", doc)
	return {"text": reply("cover_seen"), "images": images}


## Every scene of [param words] as the engineer is told it: its words, its brief and its layers as they stand.
func scenes_text(words: String) -> String:
	var sizes: Variant = design.get("sizes")
	var out := PackedStringArray([reply("sizes", {"sizes": JSON.stringify(sizes)
		if sizes is Dictionary and not (sizes as Dictionary).is_empty() else ""}), ""])
	for sc: Variant in _scenes(words):
		var d: Dictionary = sc
		var n := int(d["index"])
		var entry := PopupDesign.scene_of(design, n)
		var layers: Array = []
		if PopupDesign.layered(entry):
			for l: Variant in _layers(n):
				layers.append({"layer": String(l["layer"]), "prompt": String(l["prompt"]),
					"painted": _painted_said(String(l["key"])), "shape": JSON.stringify(_geometry(l["piece"]))})
		out.append(reply("scene", {"index": n, "words": String(d["words"]), "brief": String(d["brief"]), "marks": d["marks"],
			"scale": "%.3f" % PopupDesign.scale_of(entry), "layered": PopupDesign.layered(entry), "layers": layers}))
	return "\n".join(out)


func _painted_said(key: String) -> String:
	var st := String(state.call(key)) if state.is_valid() else "missing"
	var shape := _shape_of(key)
	if st == "ready" and shape > 0.0:
		return reply("painted", {"shape": "%.2f" % shape})
	return reply("unpainted", {st: true})


## A layer's design without its picture's words, for the listing.
static func _geometry(piece: Dictionary) -> Dictionary:
	var g := piece.duplicate()
	g.erase("picture")
	return g


## The scenes of [param words]: `[{index, words, brief, marks}]` - `marks` the script's own pictures, `{role, prompt}`.
func _scenes(words: String) -> Array:
	var blocks := Manuscript.blocks(Manuscript.read_part(words)).filter(func(b: Dictionary) -> bool:
		return String(b.get("placement", "")) != "cover")
	var out: Array = []
	var i := 0
	for sc: Variant in PopupLayout.scenes_of(blocks):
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


## Scene [param n]'s layers as the design has them: `[{layer, role, key, prompt, placement, piece}]`, scenery and floor first.
func _layers(n: int) -> Array:
	var entry := PopupDesign.scene_of(design, n)
	var out: Array = []
	for role: Variant in ["back", "floor"]:
		if entry.get(role) is Dictionary and not String((entry[role] as Dictionary).get("picture", "")).is_empty():
			out.append(_layer(role, role, entry[role]))
	var pieces: Array = entry.get("pieces", []) if entry.get("pieces") is Array else []
	for i in mini(pieces.size(), PopupDesign.MOST):
		if pieces[i] is Dictionary and not String((pieces[i] as Dictionary).get("picture", "")).is_empty():
			out.append(_layer("piece", str(i), pieces[i]))
	return out


static func _layer(role: String, name: String, piece: Dictionary) -> Dictionary:
	var words := String(piece["picture"]).strip_edges()
	return {"layer": name, "role": role, "key": PopupDesign.key_of(role, words), "prompt": words,
		"placement": PopupDesign.placement_of(role), "piece": piece}


## Width over height of the painting [param key] is, 0 for none painted.
func _shape_of(key: String) -> float:
	if _shapes.has(key):
		return float(_shapes[key])
	var path := Illustrations.path_for(key)
	if path.is_empty():
		return 0.0
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return 0.0
	_shapes[key] = float(img.get_width()) / float(maxi(img.get_height(), 1))
	return float(_shapes[key])


func _stand(words: String, args: Dictionary) -> Dictionary:
	var count := _scenes(words).size()
	var n := int(args.get("scene", -1))
	if n < 0 or n >= count:
		return {"error": reply("no_scene_of", {"scene": n, "last": count - 1})}
	var spreads: Array = design.get("spreads", []) if design.get("spreads") is Array else []
	while spreads.size() <= n:
		spreads.append({})
	var entry: Dictionary = (spreads[n] as Dictionary).duplicate(true) if spreads[n] is Dictionary else {}
	for role: Variant in ["back", "floor"]:
		if args.get(role) is Dictionary:
			entry[role] = args[role]
	if (args.get("scale") is float or args.get("scale") is int) and float(args["scale"]) > 0.0:
		entry["scale"] = float(args["scale"])
	if args.get("sizes") is Dictionary:
		var sizes: Dictionary = design.get("sizes", {}) if design.get("sizes") is Dictionary else {}
		for k: Variant in args["sizes"]:
			if (args["sizes"][k] is float or args["sizes"][k] is int) and float(args["sizes"][k]) > 0.0:
				sizes[String(k).strip_edges().to_lower()] = float(args["sizes"][k])
		design["sizes"] = sizes
	if args.get("pieces") is Array:
		var pieces: Array = (args["pieces"] as Array).filter(func(p: Variant) -> bool: return p is Dictionary)
		if pieces.size() > PopupDesign.MOST:
			return {"error": reply("too_many", {"most": PopupDesign.MOST, "given": pieces.size()})}
		entry["pieces"] = pieces
	spreads[n] = entry
	design["spreads"] = spreads
	_keep()
	var asked := 0
	var said := PackedStringArray()
	var words_z := (PopupLayout.TEXT_TOP - 0.5) * BookKit.PAGE_H - 0.02
	var heights := _heights(n, words_z)
	for l: Variant in _layers(n):
		var key := String(l["key"])
		var st := String(state.call(key)) if state.is_valid() else "missing"
		if st == "missing" or st == "error":
			var why := String(paint.call({"key": key, "prompt": l["prompt"], "placement": l["placement"]})) if paint.is_valid() \
				else reply("no_painter")
			if why.is_empty():
				asked += 1
			else:
				said.append(reply("layer_unasked", {"layer": String(l["layer"]), "why": why}))
		if String(l["role"]) == "floor":
			said.append(reply("floor_stands"))
			continue
		var shape := _shape_of(key)
		var p: Dictionary = l["piece"]
		var aspect := maxf(float(p.get("aspect", PopupPart.SCENERY["aspect"])), 0.3) if String(l["role"]) == "back" \
			else (shape if shape > 0.0 else 0.8)
		said.append(reply("layer_stands", {"layer": String(l["layer"]), "stood": _stood(p, aspect, words_z,
			shape <= 0.0 and String(l["role"]) != "back", float(heights.get(String(l["layer"]), -1.0)), entry)}))
	return {"text": reply("stood", {"scene": n, "asked": asked, "one": asked == 1, "layers": "\n".join(said)})}


## How tall each cut-out of scene [param n] stands, by its layer's name ([method PopupPart.stood_heights]): its size at the
## spread's scale and its depth, the spread shrunk together where one would not stand in the page.
func _heights(n: int, words_z: float) -> Dictionary:
	var entry := PopupDesign.scene_of(design, n)
	var names: Array = []
	var pieces: Array = []
	var asks := PackedFloat32Array()
	var aspects := PackedFloat32Array()
	for l: Variant in _layers(n):
		if String(l["role"]) != "piece" or bool((l["piece"] as Dictionary).get("hidden", false)):
			continue
		var shape := _shape_of(String(l["key"]))
		names.append(String(l["layer"]))
		pieces.append(l["piece"])
		asks.append(PopupDesign.asked_height(design, entry, l["piece"]) if (l["piece"] as Dictionary).has("z") else -1.0)
		aspects.append(shape if shape > 0.0 else PopupDesign.SHAPE)
	var stood := PopupPart.stood_heights(pieces, asks, aspects, words_z)
	var out := {}
	for i in names.size():
		out[names[i]] = stood[i]
	return out


## How piece [param p] of spread [param entry] stands for a picture [param shape] wide for each of its tall, in words: a cut-out
## at [param stood] tall (its size at the spread's scale and depth, -1 for none), the scenery at its own height.
func _stood(p: Dictionary, shape: float, words_z: float, guessed: bool, stood: float, entry: Dictionary) -> String:
	if bool(p.get("hidden", false)):
		return reply("flat")
	var size := PopupDesign.size_of(design, p)
	if stood > 0.0:
		var q := p.merged({"height": stood}, true)
		var fp := PopupPart.footprint(q, shape, words_z)
		var feet := PackedStringArray()
		for f in (fp["feet"] as PackedVector2Array):
			feet.append("(%.2f, %.2f)" % [f.x, f.y])
		var full := PopupDesign.asked_height(design, entry, p)
		return reply("stands_sized", {"named": p.has("kind"), "kind": String(p["kind"]) if p.has("kind") else "",
			"size": "%.2f" % size, "z": "%.2f" % float(p.get("z", 0.0)), "stood": "%.2f" % stood, "feet": ", ".join(feet),
			"guessed": guessed, "shrunk": "%.0f" % (100.0 * (1.0 - stood / full)) if stood < full - 0.005 else ""})
	if not p.has("z") or not p.has("height"):
		return reply("unplaced")
	var fp := PopupPart.footprint(p, shape, words_z)
	var h := float(fp["height"])
	var asked := float(p.get("height", 0.4))
	var feet := PackedStringArray()
	for f in (fp["feet"] as PackedVector2Array):
		feet.append("(%.2f, %.2f)" % [f.x, f.y])
	return reply("stands", {"height": "%.2f" % h, "feet": ", ".join(feet), "guessed": guessed,
		"asked": "%.2f" % asked if h < asked - 0.005 else ""})


func _wait(words: String, args: Dictionary) -> Dictionary:
	var n := int(args.get("scene", -1))
	if n < 0 or n >= _scenes(words).size():
		return {"error": reply("no_scene", {"scene": n})}
	var until := Time.get_ticks_msec() + int(clampf(float(args.get("seconds", 120.0)), 1.0, float(WAIT_MOST)) * 1000.0)
	var tree := Engine.get_main_loop() as SceneTree
	while Time.get_ticks_msec() < until:
		var waiting := false
		for l: Variant in _layers(n):
			var st := String(state.call(String(l["key"]))) if state.is_valid() else "ready"
			if st == "queued" or st == "running":
				waiting = true
		if not waiting:
			break
		await tree.process_frame
	var said := PackedStringArray()
	for l: Variant in _layers(n):
		var key := String(l["key"])
		var st := String(state.call(key)) if state.is_valid() else "ready"
		said.append(reply("layer_painted", {"layer": String(l["layer"]), "painted": _painted_said(key), "failed": st == "error",
			"error": Illustrations.error_of(key) if st == "error" else ""}))
	return {"text": "\n".join(said)}


func _look(words: String, args: Dictionary) -> Dictionary:
	var n := int(args.get("scene", -1))
	if n < 0 or n >= _scenes(words).size():
		return {"error": reply("no_scene", {"scene": n})}
	if DisplayServer.get_name() == "headless":
		return {"text": reply("no_pictures")}
	var views: Array = []
	for v: Variant in (args.get("views", VIEWS) as Array):
		if VIEWS.has(String(v)):
			views.append(String(v))
	if views.is_empty():
		views = VIEWS.duplicate()
	var doc: Dictionary = (document.call() as Dictionary).duplicate() if document.is_valid() else {}
	doc["source"] = words
	doc["title"] = FrontMatter.field_of(words, "title")
	doc["popup"] = design
	var images: Array = await (load(STUDIO) as GDScript).call("look", doc, n, views)
	return {"text": reply("spread_seen", {"scene": n, "views": ", ".join(views)}), "images": images}


func _refine(words: String, args: Dictionary) -> Dictionary:
	var n := int(args.get("scene", -1))
	if n < 0 or n >= _scenes(words).size():
		return {"error": reply("no_scene", {"scene": n})}
	var which := String(args.get("layer", "")).strip_edges()
	var found: Dictionary = {}
	for l: Variant in _layers(n):
		if String(l["layer"]) == which:
			found = l
	if found.is_empty():
		return {"error": reply("no_layer", {"scene": n, "layer": which})}
	if String(state.call(String(found["key"]))) != "ready":
		return {"error": reply("layer_unpainted", {"layer": which})}
	var ask := String(args.get("ask", "")).strip_edges()
	if ask.is_empty():
		return {"error": reply("no_ask")}
	var why := String(redo.call({"key": found["key"], "prompt": found["prompt"], "placement": found["placement"]}, ask)) \
		if redo.is_valid() else reply("no_painter")
	if not why.is_empty():
		return {"error": why}
	return {"text": reply("layer_repainting", {"layer": which})}


## The design kept as the note's, and handed to a playing book.
func _keep() -> void:
	if not note.is_empty():
		var err := PopupDesign.save(note, design)
		if not err.is_empty():
			push_warning("ghost: popup design - %s" % err)
	if document.is_valid():
		var doc: Variant = document.call()
		if doc is Dictionary:
			(doc as Dictionary)["popup"] = design
