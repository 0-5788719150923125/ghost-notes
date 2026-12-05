extends AgentToolset
class_name DecoratorTools

## DecoratorTools - the decorator's tools (next/painted_surface.md): what is painted at the table this episode, designed as
## elements on the surface it goes on - written, seen there, and handed in. Served over ghost's MCP server ([AgentTools]) to a
## writer that takes tools; one that cannot hands the design in in one reply ([TableProducer]).
##
## A design is seen before it is handed in: `look` draws it on the processor ([method Skins.look]: the bare surface shaded, every
## element in its paint, a millimeter grid, the outline and the landmarks). What the decorator reads of its tools and their
## answers is rules/table/decorator.yaml's.

const RULES := "table/decorator"
const SUBMITTED := SUBMISSION
const LOOKS := 24
## How much of an element may lie off the surface before `submit` asks once.
const OFF_MOST := 0.35
## How little an element may differ from what it is laid over, in any of red, green and blue (0-1), in the same finish, before it
## is said to be hardly seen (a base nearly the color of the bare mask shows nothing).
const UNSEEN := 0.08

const RESUME_FIELDS := ["_raw", "_looks", "_warned", "reference", "submitted"]

const TOOLS := {
	"design": {"args": {"name": {"type": "string"}, "on": {"type": "string"},
			"elements": {"type": "array", "items": {"type": "object"}}, "remove": {"type": "array", "items": {"type": "string"}}},
		"writes": "draft", "by": "_design"},
	"look": {"args": {"stage": {"type": "string"}, "on": {"type": "string"}}, "writes": "nothing", "by": "_look"},
	"submit": {"writes": "job", "by": "_submit"},
}

var dir := ""
var submitted := false
## The face painted first that the first surface's design copies (`face_ref.png`, [method Skins.face_reference]; "" none): each
## look of it shows the painting beside it.
var reference := ""
## The skins the table has ([method Skins.skins_of]).
var skins: Array = []

var _raw := {}               # skin index -> {name, elements: [...]} as written
var _looks := 0
var _warned := false


func _init(job_dir: String, table_skins: Array, keep := false) -> void:
	dir = job_dir
	skins = table_skins
	DirAccess.make_dir_recursive_absolute(dir)
	if not keep:
		AgentToolset.clear_run(dir, true)


func release() -> void:
	_released = true


func looks_used() -> int:
	return _looks


func instructions() -> String:
	return say("instructions")


func _one_at_a_time() -> bool:
	return true


func _refuse(_name: String) -> Dictionary:
	if _released:
		return {"text": reply("closed"), "error": true}
	return {}


## The surface [param on] names (a thing, or "thing/part"), or the first - -1 for none.
func _skin_of(on: Variant) -> int:
	if skins.is_empty():
		return -1
	if not (on is String) or String(on).strip_edges().is_empty():
		return 0
	var name := String(on).strip_edges().to_lower()
	for k in skins.size():
		var s: Dictionary = skins[k]
		if name == String(s["thing"]).to_lower() or name == ("%s/%s" % [s["thing"], s["part"]]).to_lower():
			return k
	return -1


func _design(args: Dictionary) -> Dictionary:
	var si := _skin_of(args.get("on"))
	if si < 0:
		return {"text": reply("no_surface", {"on": str(args.get("on", "")), "names": ", ".join(_names())}), "error": true}
	var raw: Dictionary = _raw.get(si, {"name": "", "elements": []})
	if args.get("name") is String:
		raw["name"] = args["name"]
	var list: Array = raw["elements"]
	var gone: Array = (args.get("remove") as Array).map(func(x: Variant) -> String: return str(x).strip_edges().to_lower()) if args.get("remove") is Array else []
	list = list.filter(func(e: Dictionary) -> bool: return not gone.has(str(e.get("id", "")).strip_edges().to_lower()))
	for e: Variant in (args.get("elements") if args.get("elements") is Array else []):
		if not (e is Dictionary):
			continue
		var id := str((e as Dictionary).get("id", "")).strip_edges().to_lower()
		var at := -1
		for i in list.size():
			if str((list[i] as Dictionary).get("id", "")).strip_edges().to_lower() == id and not id.is_empty():
				at = i
		if at >= 0:
			list[at] = e
		else:
			list.append(e)
	raw["elements"] = list
	_raw[si] = raw
	return {"text": _said(si)}


func _names() -> PackedStringArray:
	var out := PackedStringArray()
	for s: Variant in skins:
		out.append(String((s as Dictionary)["thing"])
			+ ("/" + String((s as Dictionary)["part"]) if not String((s as Dictionary)["part"]).is_empty() else ""))
	return out


## The design on skin [param si] as it now stands, in words, and what was wrong with what was written.
func _said(si: int) -> String:
	var skin: Dictionary = skins[si]
	var made := Skins.sanitize(_raw.get(si, {}), skin["frame"], String(skin.get("outline", "")))
	return reply("said", {"name": str(made["name"]), "on": _names()[si], "count": (made["elements"] as Array).size(),
		"summary": Skins.summary(made, skin["frame"]),
		"notes": Array(made["notes"]).map(func(n: Variant) -> String: return str(n)),
		"off": ", ".join(_off(si, made)), "unseen": ", ".join(_unseen(si, made))})


## The elements of [param made] that hardly show against what they are laid over on skin [param si] ([constant UNSEEN]):
## the bare surface (matte), or the last fill laid before them under their middle, in nearly its color and finish.
## A change of finish (powder over satin) shows.
func _unseen(si: int, made: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var skin: Dictionary = skins[si]
	var bare_s := String(skin.get("color", ""))
	var bare := Color.html(bare_s) if Color.html_is_valid(bare_s) else Color.WHITE
	var laid: Array = []          # [its extent, its color, its finish]: the fills laid so far
	for e: Variant in made["elements"]:
		var ed: Dictionary = e
		var kind := String(ed["kind"])
		if kind in ["mist", "stones"] or not Color.html_is_valid(String(ed["paint"])):
			continue
		var r := Skins.bounds(ed, skin["frame"])
		var under := bare
		var under_finish := "matte"
		for k in range(laid.size() - 1, -1, -1):
			if ((laid[k] as Array)[0] as Rect2).has_point(r.get_center()):
				under = (laid[k] as Array)[1]
				under_finish = (laid[k] as Array)[2]
				break
		var c := Color.html(String(ed["paint"]))
		if maxf(absf(c.r - under.r), maxf(absf(c.g - under.g), absf(c.b - under.b))) < UNSEEN and String(ed["finish"]) \
			== under_finish:
			out.append(reply("unseen_one", {"id": str(ed["id"]), "paint": str(ed["paint"]), "under": "#" + under.to_html(false)}))
		if kind == "fill":
			laid.append([r, c, String(ed["finish"])])
	return out


## The elements of [param made] that lie mostly off skin [param si]'s surface (outside its outline).
func _off(si: int, made: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var skin: Dictionary = skins[si]
	var outline := String(skin.get("outline", ""))
	if outline.is_empty():
		return out
	for e: Variant in made["elements"]:
		var ed: Dictionary = e
		if String(ed["kind"]) == "stones" or String(ed.get("d", "")) == "all":
			continue
		# (its whole extent, never cut to the surface's frame: one drawn wholly past it is the most off)
		var b0 := Skins.bounds(ed, skin["frame"]).grow(1.0)
		var rect := Rect2(b0.position.floor(), (b0.end.ceil() - b0.position.floor()).max(Vector2(1.0, 1.0)))
		var inside := Skins.cover(ed, rect, 1.0, outline, skin["frame"])
		var all := Skins.cover(ed, rect, 1.0, "", skin["frame"])
		if inside == null or all == null:
			continue
		var a := 0.0
		var b := 0.0
		for y in all.get_height():
			for x in all.get_width():
				b += all.get_pixel(x, y).a
				a += inside.get_pixel(x, y).a
		if b > 1.0 and a < b * (1.0 - OFF_MOST):
			out.append(reply("off_one", {"id": str(ed["id"]), "percent": roundi((1.0 - a / b) * 100.0)}))
	return out


func _look(args: Dictionary) -> Dictionary:
	if _looks >= LOOKS:
		return {"text": reply("no_looks"), "error": true}
	var si := _skin_of(args.get("on"))
	if si < 0:
		return {"text": reply("no_surface", {"on": str(args.get("on", "")), "names": ", ".join(_names())}), "error": true}
	var made := Skins.sanitize(_raw.get(si, {}), (skins[si] as Dictionary)["frame"],
		String((skins[si] as Dictionary).get("outline", "")))
	var img := Skins.look(skins[si], made, String(args.get("stage", "")) if args.get("stage") is String else "")
	if si == 0 and not reference.is_empty():
		img = _beside(img, Image.load_from_file(reference))
	_looks += 1
	var path := dir.path_join("look_%02d.jpg" % _looks)
	if not Files.save_image(img, path).is_empty():
		return {"text": reply("unshown"), "error": true}
	# the picture itself is handed back: AgentTools sends only an Image, not a path
	return {"text": reply("looked", {"left": LOOKS - _looks}), "images": [img]}


## [param look] with [param painting] to its right, as tall as it ([param look] alone where the painting cannot be read).
static func _beside(look: Image, painting: Image) -> Image:
	if painting == null or painting.is_empty():
		return look
	var p := painting.duplicate() as Image
	p.convert(look.get_format())
	p.resize(maxi(roundi(float(p.get_width()) * float(look.get_height()) / float(p.get_height())), 1), look.get_height(),
		Image.INTERPOLATE_BILINEAR)
	var out := Image.create(look.get_width() + p.get_width() + 8, look.get_height(), false, look.get_format())
	out.fill(Color.BLACK)
	out.blit_rect(look, Rect2i(Vector2i.ZERO, look.get_size()), Vector2i.ZERO)
	out.blit_rect(p, Rect2i(Vector2i.ZERO, p.get_size()), Vector2i(look.get_width() + 8, 0))
	return out


## The designs as a file holds them ([WorkPaint] reads `skin.json`): each surface's, with where it is and what it is in.
func designs() -> Dictionary:
	var out: Array = []
	for si: Variant in _raw:
		var skin: Dictionary = skins[int(si)]
		var raw: Dictionary = _raw[si]
		out.append({"thing": skin["thing"], "part": skin["part"],
			"frame": [(skin["frame"] as Vector2).x, (skin["frame"] as Vector2).y],
			"outline": skin["outline"], "name": raw.get("name", ""), "elements": raw.get("elements", [])})
	return {"designs": out}


func _submit() -> Dictionary:
	if _raw.is_empty():
		return {"text": reply("nothing"), "error": true}
	for si: Variant in _raw:
		var made := Skins.sanitize(_raw[si], (skins[int(si)] as Dictionary)["frame"],
			String((skins[int(si)] as Dictionary).get("outline", "")))
		if (made["elements"] as Array).is_empty():
			return {"text": reply("unpaintable", {"on": _names()[int(si)], "said": _said(int(si))}), "error": true}
		if String(made["name"]).is_empty():
			return {"text": reply("no_name"), "error": true}
		var off := _off(int(si), made)
		if not off.is_empty() and not _warned:
			_warned = true
			return {"text": reply("off", {"off": ", ".join(off)}), "error": true}
	var err := Files.write_text(dir.path_join(SUBMITTED), JSON.stringify(designs(), "\t"))
	if not err.is_empty():
		return {"text": reply("unwritten", {"error": err}), "error": true}
	submitted = true
	return {"text": reply("handed_in")}
