extends RefCounted
class_name PaintedTold

## PaintedTold - what is painted as an agent is told it: a design's surfaces and colors, the canvas they are painted on, and a
## still's facts and words. Each is a gatherer a step's prompt asks by name ([constant Pipeline.ASKS]).


## The language a design is written in, as a decorator reads it: the elements, their finishes and how a tool lays each.
static func skins_language() -> String:
	var finishes: Array = []
	for k: Variant in Skins.FINISHES:
		finishes.append({"finish": k, "blurb": String((Skins.FINISHES[k] as Dictionary)["blurb"])})
	var manners := PackedStringArray()
	for k: Variant in Skins.MANNERS:
		manners.append("%s - %s" % [k, String((Skins.MANNERS[k] as Dictionary)["blurb"])])
	return Rules.say(Skins.WORDS + "language",
		{"soft": int(Skins.SOFT_MOST), "least": "%.1f" % Skins.WIDTH.x, "most": "%.0f" % Skins.WIDTH.y,
		"dots": Skins.MOST_DOTS, "stones": Skins.MOST_STONES, "smear": int(Skins.SMEAR_WIDTH), "finishes": finishes,
			"manners": "; ".join(manners)})


## What a painter is told of that surface: whose it is (`thing`), its width and height, and the table's own paints.
static func face_told(table: Variant) -> Dictionary:
	var surfaces := Skins.skins_of(table)
	var skin: Dictionary = surfaces[0] if not surfaces.is_empty() else {}
	var frame: Vector2 = skin.get("frame", Vector2.ZERO)
	return {"thing": String(skin.get("thing", "the surface")), "width_mm": roundi(frame.x), "height_mm": roundi(frame.y),
		"paints": Skins.table_paints(table if table is Dictionary else {})}


## The same, each color with its share in a hundred.
static func palette_told(folder: String) -> Array:
	return Skins.colors_in(folder).map(func(c: Dictionary) -> Dictionary:
		return {"hex": String(c["hex"]), "percent": maxi(roundi(float(c["share"]) * 100.0), 1)})


static func skin_names(skins: Array) -> Array:
	return skins.map(Skins.called)


## A surface as a designer is told it ([method Skins.skins_of]): its name, its size, its outline and its landmarks.
static func skins_told(skin: Dictionary) -> String:
	var frame: Vector2 = skin["frame"]
	var marks: Array = []
	var lm: Dictionary = skin.get("landmarks", {})
	for k: Variant in lm:
		var d: Dictionary = lm[k]
		var at: Vector2 = d["at"]
		var from: Vector2 = d.get("from", Vector2.ZERO)
		var to: Vector2 = d.get("to", Vector2.ZERO)
		marks.append({"mark": k, "x": roundi(at.x), "y": roundi(at.y), "span": d.has("from"), "x0": roundi(from.x),
			"y0": roundi(from.y), "x1": roundi(to.x), "y1": roundi(to.y),
			"has_wide": not d.has("from") and float(d.get("wide", 0.0)) > 0.0, "wide": roundi(float(d.get("wide", 0.0)))})
	var part := String(skin["part"])
	return Rules.say(Skins.WORDS + "told", {"name": String(skin["thing"]) + ("/" + part if not part.is_empty() else ""),
		"across": roundi(frame.x), "down": roundi(frame.y), "color": skin.get("color", ""), "shape": String(skin["shape"]),
		"outline": String(skin.get("outline", "")), "landmarks": marks})


## Where on [param canvas] a writer's [param said] is: `{where: "all" or the path, holds}` - above 0 where it lies on the surface,
## 0 where it does not, -1 for no path.
static func region_told(canvas: PaintLayers.Canvas, said: Variant) -> Dictionary:
	var where := str(said).strip_edges()
	if where.to_lower() == "all":
		return {"where": "all", "holds": 1}
	var over := canvas.covered(where)
	return {"where": where, "holds": -1 if over.is_empty() else mini(over.count(1), 1)}


## [param canvas] beside the picture it is painted from ([method Canvas.beside]), drawn on a worker: `{image}`.
static func compared(canvas: PaintLayers.Canvas) -> Dictionary:
	return {"image": await Workers.away(func() -> Image: return canvas.beside(), "a canvas seen", null)}


## What picture [param face] (a file) is painted again with on [param table]'s first painted surface: `{canvas, tools: [{name,
## thing, part, kind, mm, swab}], paints: [{name, color, pot, powder}], thing, part, frame, outline}`; nothing where there is no
## picture, no surface, no cream or no tool.
static func paint_layers_bench(table: Variant, face: String) -> Dictionary:
	var ref := Image.load_from_file(face) if FileAccess.file_exists(face) else null
	var skins := Skins.skins_of(table)
	var kit := Skins.kit_of(DataPath.record(table))
	if ref == null or skins.is_empty() or (kit["tools"] as Array).is_empty() \
			or (kit["paints"] as Array).all(func(p: Dictionary) -> bool: return bool(p["powder"])):
		return {}
	var skin: Dictionary = skins[0]
	var canvas := PaintLayers.Canvas.new(skin, kit["paints"], ref)
	return {"canvas": canvas, "thing": skin["thing"], "part": skin["part"], "frame": [canvas.frame.x, canvas.frame.y],
		"outline": canvas.outline,
		"tools": (kit["tools"] as Array).map(func(t: Dictionary) -> Dictionary: return t.merged({"swab": String(t.get("tip", "")) == Skins.SWAB_TIP})),
		"paints": (kit["paints"] as Array).map(func(p: Dictionary) -> Dictionary: return p.merged({"color": "#" + (p["color"] as Color).to_html(false)}, true))}


## What a painter is told of the canvas a card in [param look] is painted on: the `window` its picture shows through, whether it
## is `shaped` or the card is `borderless`, and what a plain window cuts away (`cut`, of its `sides` or its ends, as `cut_px` and
## `cut_percent`) and leaves (`seen`).
static func canvas_told(look: Dictionary) -> Dictionary:
	var printing := PrintedFace.of(look)
	var shape := printing.window_key()
	var shaped := shape != "rect" and Outlines.SHAPES.has(shape) and not printing.bare
	var cut := printing.back_cut()
	var canvas := printing.painted()
	var sides := cut.x > 0
	var off := cut.x if sides else cut.y
	return {"window": String(Outlines.SHAPES.get(shape, "a plain rectangle")), "borderless": printing.bare, "shaped": shaped,
		"sides": sides, "cut": off > 0 and not shaped, "cut_px": off,
		"cut_percent": ceili(100.0 * off / (canvas.x if sides else canvas.y)),
		"seen": "%d x %d" % [canvas.x - 2 * cut.x, canvas.y - 2 * cut.y]}


## What a painter is told of stage [param key] seen from [param angle]: what that angle is asked for as, and how far down its
## picture (per cent) the eye's level, the line figures stand on and how tall one is.
static func still_staging_told(key: String, angle: String) -> Dictionary:
	var stage := StillStaging.of(key).stage_of(angle)
	var out := {"angle": String(Registry.field(CutoutWords.ANGLES, angle, "ask", ""))}
	for slot: Array in [["eye_level", "horizon"], ["stand_line", "feet"], ["person_tall", "person"]]:
		out[slot[0]] = "%d%%" % roundi(float(stage[slot[1]]) * 100.0)
	return out


## What the painter is told of pose [param key]: its row's words, or the game master's own.
static func cutout_words_ask(key: String) -> String:
	if CutoutWords.POSES.has(key):
		return String(Registry.field(CutoutWords.POSES, key, "ask", ""))
	return "%s, whole, head to foot, turned a little toward the RIGHT side of the page" % key.trim_prefix("own:")


## Each of its lists as an agent is told it - the angles, poses, views, shots, effects and airs there are - and, as `..._names`,
## the words themselves where a tool takes one of them.
static func cutout_words_listed() -> Dictionary:
	return {"angles": Registry.told(CutoutWords.ANGLES), "poses": CutoutWords.told(), "views": CutoutWords.views_told(),
		"shots": Registry.told(CutoutWords.SHOTS),
		"effects": Registry.told(CutoutWords.EFFECTS),
		"airs": Registry.told(CutoutWords.AIRS), "angle_names": CutoutWords.ANGLES.keys(), "view_names": FigureBody.VIEWS.keys(),
			"shot_names": CutoutWords.SHOTS.keys(), "air_names": CutoutWords.AIRS.keys(),
		"where_names": CutoutStills.WHERE, "depth_names": CutoutStills.DEPTHS}


## What each page of [param book] is, as it is told of: its staging in words, [param restaged] (by number) why it was staged
## again, and what is `heard` over it ([method PlayedTold.heard_over]).
static func cutout_stills_facts(book: Dictionary, restaged: Dictionary, heard: Array) -> Array:
	var out: Array = []
	for p: Dictionary in book.get("pages", []):
		var n := out.size() + 1
		out.append({"name": String(p.get("name", "")), "set": String(p.get("set", "")),
			"angle": Registry.label(CutoutWords.ANGLES, String(p.get("angle", CutoutStills.WIDE))),
			"where": String(p.get("where", "")), "close": String(p.get("close", "")), "shot": String(p.get("shot", "")),
			"fx": DataPath.strings(p.get("fx", [])), "restaged": restaged.has(str(n)),
				"why": String(DataPath.record(restaged.get(str(n))).get("why", "")),
			"heard": heard[n - 1] if n <= heard.size() else [],
			"cast": (p.get("cast", []) as Array).map(func(m: Dictionary) -> Dictionary: return {"name": CutoutStills.name_of(m), "thing": m.has("thing"),
				"pose": CutoutWords.label(String(m.get("pose", "stand"))), "facing": String(m.get("facing", "")),
					"depth": String(m.get("depth", "")),
				"view": String(m.get("view", "")), "shadow": bool(m.get("shadow", false))})})
	return out


## What is carried as a painter is told it ([method CarriedKit.told]), [param read] what was read of it as it lies on disk.
static func carried_kit_said_of(read: Variant) -> String:
	return CarriedKit.told(CarriedKit.sanitized((read as Dictionary).get("carries", []))) if read is Dictionary else ""


## What the writer of them is told (rules/table/references.md): the kinds there are, the entries locked as they are, and how many
## pictures of the look are attached.
static func references_told(folder: String, shown: Array) -> Dictionary:
	var kinds := PackedStringArray()
	for k: String in References.KINDS:
		kinds.append("- %s: %s" % [k, String((References.KINDS[k] as Dictionary)["blurb"])])
	return {"kinds": "\n".join(kinds),
		"kept": References.text_of({"entries": References.locked_of(References.of_episode(folder)["block"],
			EpisodeOwn.read(folder))}),
		"shown": shown.size()}
