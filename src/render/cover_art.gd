extends RefCounted
class_name CoverArt

## CoverArt - a book's cover drawn from a design (data/covers/, [constant SCHEMA]) for whatever sheet it is bound in ([Binding]):
## the same design is cut anew for a screen's one panel, a paperback's sheet and a case's, its lengths shares of the panel it is
## on, so nothing is stretched from one to another.
##
## A design is a ground of paper, a picture where it has room for one, a MASS (all that is under each of its lines, in ink), lines
## round a panel, blocks of display type, a column of running text on the back and a line down the spine. TYPE ACROSS THE MASS'S
## EDGE COMES OUT THE OPPOSITE OF WHAT IS UNDER IT, letter by letter: mass and type are one even-odd shape ([PrintSheet]), so
## nothing here asks where an edge falls. Type with an `ink` of its own is printed over it all.
##
## EVERYTHING FITS: a title is as large as its longest line lets it be and no taller than its share, a column's type as large as
## clears the mass's edge over it and the printer's barcode under it. What is said comes by name ([method draw]'s `words`:
## `title`, `subtitle`, `author`, `blurb`); one with nothing to say takes no room.
##
## A design's `knobs` are what of it a person may turn: each a typed row and the path of the number it is ([method tuned]).
##
## Pure, and the processor's alone: a worker's.
##
## Test: tests/render/cover_art_unit.gd.

const CASES := ["upper", "lower", "as_written"]
const POINT := {"type": "record", "fields": {
	"on": {"type": "choice", "options": ["front", "back", "spine", "sheet"], "default": "sheet", "blurb": "The panel it is on."},
	"at": {"type": "vec2", "blurb": "Where on it, shares of its width and height, up from its lower left corner."},
	"along": {"type": "whole", "min": 0, "blurb": "In place of `at`: a point of this earlier line (its number)..."},
	"up": {"type": "number", "default": 1.0, "blurb": "...as high as this share of the sheet's height."},
}}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What the design is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What it looks like."},
	"inks": {"type": "map", "of": {"type": "color"}, "required": true,
		"blurb": "Its colors by name: `ink` and `paper`, and any more."},
	"mass": {"type": "record", "blurb": "What is solid ink: all of the sheet under every one of its lines.", "fields": {
		"under": {"type": "list", "required": true, "blurb": "The lines.", "of": {"type": "record", "fields": {
			"from": POINT, "to": POINT,
			"wraps": {"type": "toggle", "default": false, "blurb": "Only on a sheet with a back and a spine."}}}}}},
	"frames": {"type": "list", "default": [], "blurb": "Lines round a panel.", "of": {"type": "record", "fields": {
		"on": {"type": "choice", "options": ["front", "back"], "default": "front", "blurb": "The panel."},
		"in": {"type": "number", "min": 0.0, "max": 0.5, "default": 0.05, "blurb": "How far in from its edge, of its width."},
		"wide": {"type": "number", "min": 0.1, "max": 20.0, "default": 1.0, "blurb": "How wide the line is (points)."},
		"ink": {"type": "key", "default": "ink", "blurb": "Its color, one of `inks`."}}}},
	"picture": {"type": "record", "blurb": "Where a picture stands.", "fields": {
		"on": {"type": "choice", "options": ["front", "back"], "default": "front", "blurb": "The panel."},
		"box": {"type": "data", "required": true, "blurb": "Its left, foot, width and height, shares of the panel."}}},
	"type": {"type": "list", "default": [], "blurb": "Blocks of display type.", "of": {"type": "record", "fields": {
		"say": {"type": "key", "required": true, "blurb": "What it says: a name of the cover's words."},
		"on": {"type": "choice", "options": ["front", "back"], "default": "front", "blurb": "The panel."},
		"face": {"type": "ref", "to": "fonts", "required": true, "blurb": "Its type face."},
		"case": {"type": "choice", "options": CASES, "default": "as_written", "blurb": "Capitals, small letters or as written."},
		"breaks": {"type": "choice", "options": ["words", "fill"], "default": "fill",
			"blurb": "`words`, a line for each word, the longest as wide as `wide`; `fill`, as many words to a line as fit."},
		"wide": {"type": "number", "min": 0.05, "max": 1.0, "default": 0.8, "blurb": "How wide it may be, of its panel."},
		"tall": {"type": "number", "min": 0.02, "max": 1.0, "default": 0.5, "blurb": "How tall it may be, of its panel."},
		"size": {"type": "number", "min": 0.01, "max": 1.0, "blurb": "Its type's size, of its panel's height."},
		"of": {"type": "key", "blurb": "Sized by an earlier block: the name that block says..."},
		"share": {"type": "number", "min": 0.05, "max": 4.0, "default": 1.0, "blurb": "...and the share of its size."},
		"center": {"type": "vec2", "required": true, "blurb": "Where its middle is, shares of its panel."},
		"alone": {"type": "vec2", "blurb": "...and where it is on a cover with no picture, where that is another place."},
		"pitch": {"type": "number", "min": 1.0, "max": 5.0, "default": 1.4,
			"blurb": "From line to line, in the height of a capital."},
		"ink": {"type": "key", "blurb": "Its color, one of `inks`; none, the opposite of what is under it."}}}},
	"column": {"type": "record", "blurb": "The back's running text (`blurb`), its paragraphs parted.", "fields": {
		"face": {"type": "ref", "to": "fonts", "required": true, "blurb": "Its type face."},
		"wide": {"type": "number", "min": 0.2, "max": 0.95, "default": 0.68, "blurb": "How wide it is, of the back."},
		"sizes": {"type": "vec2", "default": [6.75, 11.0], "blurb": "The smallest and the largest its type may be (points)."},
		"pitch": {"type": "number", "min": 1.0, "max": 3.0, "default": 1.42, "blurb": "From line to line, in its size."},
		"apart": {"type": "number", "min": 0.0, "max": 3.0, "default": 0.55, "blurb": "Between paragraphs, in lines."},
		"stretch": {"type": "number", "min": 0.0, "max": 3.0, "default": 0.42,
			"blurb": "The most a space opens to fill a line, in its size; 0, set from the left."},
		"clear_of": {"type": "whole", "min": 0, "blurb": "The line of the mass it stands under (its number)."},
		"clear": {"type": "number", "min": 0.0, "max": 200.0, "default": 25.5, "blurb": "How far under it (points)."},
		"top": {"type": "number", "min": 0.2, "max": 1.0, "default": 0.9, "blurb": "The highest it reaches, of the back."},
		"ink": {"type": "key", "blurb": "Its color, one of `inks`; none, the opposite of what is under it."}}},
	"spine": {"type": "record", "blurb": "The line down the spine: the title and its subtitle, the author at its foot.",
		"fields": {
		"face": {"type": "ref", "to": "fonts", "required": true, "blurb": "Its type face."},
		"case": {"type": "choice", "options": CASES, "default": "as_written", "blurb": "The title's and the author's case."},
		"ink": {"type": "key", "default": "ink", "blurb": "Its color, one of `inks`."}}},
	"knobs": {"type": "map", "of": {"type": "data"}, "default": {},
		"blurb": "What a person may turn: each a typed row, with `at`, the path in the design of what it is."},
}}
## The spine: its margin at each end and the least between title and author (of its length), the subtitle's size (of the
## title's) and where it sits between the title's baseline (0) and the spine's middle (1), and the sizes of type (points; `_BY`
## of the spine's width).
const SPINE_MARGIN := 0.105
const SPINE_GAP := 0.06
const SPINE_SUB := 0.66
const SPINE_SEAT := 0.5
const SPINE_TITLE := Vector2(9.0, 20.0)
const SPINE_TITLE_BY := 0.4233
const SPINE_AUTHOR := Vector2(7.0, 14.5)
const SPINE_AUTHOR_BY := 0.2893
## The narrowest spine printed on (points).
const SPINE_LEAST := 14.2


## A line of the mass, y = m x + b.
class Edge:
	extends RefCounted
	var m := 0.0
	var b := 0.0

	func _init(p: Vector2, q: Vector2) -> void:
		m = (q.y - p.y) / (q.x - p.x) if not is_equal_approx(p.x, q.x) else 1.0e6
		b = p.y - m * p.x

	func y_at(x: float) -> float:
		return m * x + b


## Every design there is, key -> row.
static func all() -> Dictionary:
	var out := {}
	for k in Data.keys("covers"):
		out[k] = Data.read("covers", k, SCHEMA)
	return out


## What of [param design] a person may set, as rows of a form: its colors (`ink_NAME`) and its knobs, each at the design's own.
static func rows_of(design: Dictionary) -> Dictionary:
	var out := {}
	for name: String in design["inks"]:
		out["ink_" + name] = {"label": name.capitalize(), "type": "color", "default": design["inks"][name],
			"blurb": "The cover's %s." % name}
	for k: String in design["knobs"]:
		var row: Dictionary = (design["knobs"][k] as Dictionary).duplicate()
		row["default"] = _at(design, row["at"])
		row.erase("at")
		out[k] = row
	return out


## [param design] with what a person set of it ([param set_to], keys of [method rows_of]) in place of its own.
static func tuned(design: Dictionary, set_to: Dictionary) -> Dictionary:
	var out := design.duplicate(true)
	for k: String in set_to:
		if k.begins_with("ink_") and (out["inks"] as Dictionary).has(k.trim_prefix("ink_")):
			if Schema.is_color(set_to[k]):
				out["inks"][k.trim_prefix("ink_")] = set_to[k]
		elif (out["knobs"] as Dictionary).has(k) and Schema.is_number(set_to[k]):
			var path: Array = out["knobs"][k]["at"]
			var holder: Variant = _at(out, path.slice(0, -1))
			holder[_step(path[-1])] = float(set_to[k])
	return out


static func _at(from: Variant, path: Array) -> Variant:
	var v: Variant = from
	for step: Variant in path:
		v = v[_step(step)]
	return v


# (a number read from JSON is a float, and a list is asked by a whole one)
static func _step(step: Variant) -> Variant:
	return int(step) if step is float else step


## The cover of [param design] on [param wrap]'s sheet, saying [param words] (name -> text), with [param picture] where the design
## has room for one.
static func draw(design: Dictionary, wrap: Binding.Wrap, words: Dictionary, picture: Image = null) -> PrintSheet:
	var sheet := PrintSheet.new(wrap.size)
	var inks := {}
	for name: String in design["inks"]:
		inks[name] = Color.from_string(String(design["inks"][name]), Color.BLACK)
	var type := OutlineType.new()
	sheet.box(Rect2(Vector2.ZERO, wrap.size), inks["paper"])
	var stands: Variant = design.get("picture")
	var pictured: bool = stands is Dictionary and picture != null and (wrap.wraps or String(stands["on"]) == "front")
	if pictured:
		var on := wrap.panel(String(stands["on"]))
		var b: Array = stands["box"]
		sheet.put(picture, Rect2(on.position + Vector2(b[0], b[1]) * on.size, Vector2(b[2], b[3]) * on.size))
	var solid: Array[PackedVector2Array] = []
	var edges: Array[Edge] = []
	if design.get("mass") is Dictionary:
		edges = _edges(design["mass"]["under"], wrap)
		solid.append(_mass(edges, wrap.size))
	var over: Array = []           # [rings, color], printed after
	var sizes := {}
	for row: Dictionary in design["type"]:
		if not wrap.wraps and String(row["on"]) != "front":
			continue
		var rings := _block(type, row, wrap.panel(String(row["on"])), said(words, String(row["say"]), String(row["case"])), sizes,
			row["alone"] if not pictured and row.get("alone") is Array else row["center"])
		_print(rings, row, inks, solid, over)
	if wrap.wraps and design.get("column") is Dictionary:
		_print(_column(type, design["column"], wrap, edges, String(words.get("blurb", ""))), design["column"], inks, solid, over)
	sheet.fill(solid, inks["ink"])
	for f: Dictionary in design["frames"]:
		if wrap.wraps or String(f["on"]) == "front":
			var on := wrap.panel(String(f["on"]))
			sheet.frame(on.grow(-float(f["in"]) * on.size.x), float(f["wide"]), inks.get(String(f["ink"]), inks["ink"]))
	for o: Array in over:
		sheet.fill(o[0], o[1])
	if wrap.wraps and design.get("spine") is Dictionary:
		sheet.fill(_spine(type, design["spine"], wrap, words), inks.get(String(design["spine"]["ink"]), inks["ink"]))
	return sheet


## What [param words] say as [param name], in [param cased] ([constant CASES]), its quotes and spaces as print has them.
static func said(words: Dictionary, name: String, cased: String) -> String:
	var t := String(words.get(name, "")).strip_edges()
	return t.to_upper() if cased == "upper" else t.to_lower() if cased == "lower" else t


static func _print(rings: Array[PackedVector2Array], row: Dictionary, inks: Dictionary, solid: Array[PackedVector2Array],
		over: Array) -> void:
	if inks.has(row.get("ink")):
		over.append([rings, inks[row["ink"]]])
	else:
		solid.append_array(rings)


static func _edges(rows: Array, wrap: Binding.Wrap) -> Array[Edge]:
	var out: Array[Edge] = []
	for row: Dictionary in rows:
		if wrap.wraps or not bool(row["wraps"]):
			out.append(Edge.new(_point(row["from"], wrap, out), _point(row["to"], wrap, out)))
	return out


static func _point(p: Dictionary, wrap: Binding.Wrap, edges: Array[Edge]) -> Vector2:
	if p.get("along") != null:
		var e := edges[int(p["along"])]
		var y := float(p["up"]) * wrap.size.y
		return Vector2((y - e.b) / e.m, y)
	var on := wrap.panel(String(p["on"]))
	return on.position + Vector2(p["at"][0], p["at"][1]) * on.size


# All of a sheet of [param size] under every one of [param edges].
static func _mass(edges: Array[Edge], size: Vector2) -> PackedVector2Array:
	var poly := PrintSheet.ring_of(Rect2(Vector2.ZERO, size))
	for e in edges:
		var kept := PackedVector2Array()
		for i in poly.size():
			var a := poly[i]
			var c := poly[(i + 1) % poly.size()]
			var under_a := e.y_at(a.x) - a.y
			var under_c := e.y_at(c.x) - c.y
			if under_a >= 0.0:
				kept.append(a)
			if (under_a > 0.0) != (under_c > 0.0):
				kept.append(a.lerp(c, under_a / (under_a - under_c)))
		poly = kept
	return poly


# Block [param row] saying [param text] on panel [param on] with its middle at [param center], each line in the middle by its ink;
# its size kept in [param sizes] by what it says, for the blocks sized by it.
static func _block(type: OutlineType, row: Dictionary, on: Rect2, text: String, sizes: Dictionary,
		center: Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if text.is_empty():
		return out
	var face := String(row["face"])
	var wide := float(row["wide"]) * on.size.x
	var tall := float(row["tall"]) * on.size.y
	var pitch := float(row["pitch"])
	var by_word := String(row["breaks"]) == "words"
	var size := float(row["share"]) * float(sizes.get(row.get("of"), 0.0))
	if size <= 0.0:
		size = float(row["size"]) * on.size.y if row.get("size") != null else 1000.0
	if by_word:
		for word in text.split(" ", false):
			size = minf(size, type.size_for(word, face, wide))
	var lines := PackedStringArray()
	var cap := 0.0
	var high := 0.0
	# (a block too tall, or with one word wider than its room, is set smaller until it is neither)
	for _try in 60:
		lines = text.split(" ", false) if by_word else type.filled(text, face, size, wide)
		cap = type.cap(face, size)
		high = cap * (1.0 + pitch * float(lines.size() - 1))
		var over := 1.0
		for l in lines:
			over = maxf(over, type.line(l, face, size).ink.size.x / maxf(wide, on.size.x * 0.9 if not by_word else wide))
		if high <= tall * 1.0001 and over <= 1.0001:
			break
		size *= tall / high if by_word and high > tall else 0.95
	sizes[row["say"]] = size
	var top := on.position.y + on.size.y * float(center[1]) + high * 0.5
	for i in lines.size():
		var l := type.line(lines[i], face, size)
		out.append_array(l.at(Vector2(on.position.x + on.size.x * float(center[0]) - l.ink.get_center().x,
			top - cap * (1.0 + pitch * float(i)))))
	return out


# The back's running text, as large as fits between what is over it and the barcode, in the middle of that room.
static func _column(type: OutlineType, row: Dictionary, wrap: Binding.Wrap, edges: Array[Edge],
		text: String) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var paragraphs := PackedStringArray()
	for p in text.split("\n\n", false):
		if not p.strip_edges().is_empty():
			paragraphs.append(" ".join(p.replace("\n", " ").split(" ", false)))
	if paragraphs.is_empty():
		return out
	var face := String(row["face"])
	var on := wrap.back
	var wide := float(row["wide"]) * on.size.x
	var left := on.get_center().x - wide * 0.5
	var floor_y := on.position.y + (Binding.BARCODE.y + 2.0 * Binding.BARCODE_IN) * PrintSheet.PT
	var roof := on.position.y + on.size.y * float(row["top"])
	if row.get("clear_of") != null and int(row["clear_of"]) < edges.size():
		var e := edges[int(row["clear_of"])]
		roof = minf(e.y_at(left), e.y_at(left + wide)) - float(row["clear"])
	var lines: Array = []          # [words, how far under the first capital's top, whether its paragraph ends]
	var size := float(row["sizes"][1])
	while true:
		lines = []
		var pitch := float(row["pitch"]) * size
		var down := type.cap(face, size)
		for i in paragraphs.size():
			down += pitch * float(row["apart"]) if i > 0 else 0.0
			var broken := type.broken(paragraphs[i], face, size, wide)
			for k in broken.size():
				lines.append([broken[k], down, k == broken.size() - 1])
				down += pitch
		if float(lines[-1][1]) <= roof - floor_y or size - 0.25 < float(row["sizes"][0]):
			break
		size -= 0.25
	var top := (floor_y + roof) * 0.5 + float(lines[-1][1]) * 0.5
	for l: Array in lines:
		var at := Vector2(left, top - float(l[1]))
		var opened := type.opened(String(l[0]), face, size, at, wide, float(row["stretch"])) if not bool(l[2]) \
			else ([] as Array[PackedVector2Array])
		out.append_array(opened if not opened.is_empty() else type.line(String(l[0]), face, size).at(at))
	return out


# The line down the spine, read from its head: the title, its subtitle smaller after a colon, and the author ending at its foot.
static func _spine(type: OutlineType, row: Dictionary, wrap: Binding.Wrap, words: Dictionary) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var on := wrap.spine
	if wrap.pages < Binding.SPINE_PAGES or on.size.x < SPINE_LEAST:
		return out
	var face := String(row["face"])
	var title := said(words, "title", String(row["case"]))
	var subtitle := said(words, "subtitle", "upper")
	var author := said(words, "author", String(row["case"]))
	var lead := title + ":" if not subtitle.is_empty() else title
	var margin := on.size.y * SPINE_MARGIN
	var signed := type.line(author, face, clampf(on.size.x * SPINE_AUTHOR_BY, SPINE_AUTHOR.x, SPINE_AUTHOR.y))
	var room := on.size.y - 2.0 * margin - signed.ink.size.x - (on.size.y * SPINE_GAP if not author.is_empty() else 0.0)
	var size := clampf(on.size.x * SPINE_TITLE_BY, SPINE_TITLE.x, SPINE_TITLE.y)
	var first: OutlineType.Line
	var second: OutlineType.Line
	var gap := 0.0
	# (a spine too short for both at the smallest size keeps the title alone)
	while true:
		first = type.line(lead, face, size)
		second = type.line(subtitle, face, size * SPINE_SUB)
		gap = type.line(title + ": ", face, size).advance if not subtitle.is_empty() else 0.0
		var ends := maxf(first.ink.end.x, gap + second.ink.end.x if not subtitle.is_empty() else 0.0)
		if ends - first.ink.position.x <= room:
			break
		if size <= SPINE_TITLE.x:
			if subtitle.is_empty():
				size *= 0.95
				continue
			subtitle = ""
			lead = title
			continue
		size -= 0.25
	var start := on.end.y - margin + first.ink.position.x
	var middle := on.get_center().x
	var seat := middle - first.ink.get_center().y
	out.append_array(first.under(_down(seat, start)))
	if not subtitle.is_empty():
		out.append_array(second.under(_down(lerpf(seat, middle - second.ink.get_center().y, SPINE_SEAT), start - gap)))
	if not author.is_empty():
		out.append_array(signed.under(_down(middle - signed.ink.get_center().y, on.position.y + margin + signed.ink.end.x)))
	return out


# Type turned to read from the head of a spine down, its baseline at [param x] and its pen starting at [param y].
static func _down(x: float, y: float) -> Transform2D:
	return Transform2D(Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(x, y))
