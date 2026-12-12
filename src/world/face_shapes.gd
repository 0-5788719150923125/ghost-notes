extends RefCounted
class_name FaceShapes

## FaceShapes - a layer of a face drawn from rows ([Faces], its kind `shapes`): each row a shape ([constant SHAPES]: a box, a
## circle, a line, an arc, a path, words or a picture) drawn `many` times, or once for each item of a list its owner fills
## (`each`). Any number in a row may be a formula ([Formula]) of the names handed: `i` (which copy, from 0), `many`, `k` (which
## point of a path), `w` and `h` (the face in the layer's own units), `r1` to `r4` (the copy's own draws, 0 to 1), the numbers the
## layer `takes`, the numbers of its item, and the terms before it ([Terms]: the layer's `terms`, then the row's own).
##
## What an owner may change is in the layer's `takes`, each with what it holds until filled: a number, a text (a color or words),
## a list of texts or numbers, a list of items (each its numbers and texts by name), a path's points with how brightly each glows,
## or a picture. [method Faces.Shown.fill] fills them,
## and the layer is drawn again only where they changed. Words name what they say in braces: `{printed}`. A copy whose `alpha`
## is 0 is not drawn, which is how a row leaves one out.
##
## Use: [method why_not] says why a layer is refused; [method of] makes one to [method draw] on a canvas.
##
## Test: tests/world/face_shapes_unit.gd (rows, names, refusals), tests/world/faces_check.gd (pixels, a real renderer).

const SHAPES := {"box": "A box from `at`, `span` across and down.", "circle": "A circle round `at`, `r` from its middle.",
	"line": "A line from `at` to `to`.", "arc": "Part of a ring round `at`, `r` out, from `from` degrees to `till`.",
	"path": "A line through `points`, each measured from `at`; filled, the shape they close.",
	"words": "Words, the foot of their first line at `at`.",
	"picture": "A picture the layer takes, `span` across and down from `at`."}
const HANDED := ["i", "many", "k", "w", "h", "r1", "r2", "r3", "r4"]
## The most copies of a row, and points of a path.
const MANY_MOST := 4000
const POINTS_MOST := 256
## From this many workings of its terms on, a row's are made a script ([method Terms.fast]).
const FAST := 12

## A row's numbers: each a number or a formula, what it is where the row leaves it out, and what it says.
const NUMBERS := {
	"r": [10.0, "A circle's or an arc's reach from its middle."],
	"from": [0.0, "Where an arc begins, degrees: 0 to the right, 90 down."],
	"till": [360.0, "Where an arc ends, degrees."],
	"width": [1.0, "How thick a line, an arc or an outline is drawn."],
	"dash": [0.0, "How long a line's dashes are: 0 for a whole line."],
	"turn": [0.0, "Its turn about `at`, degrees."],
	"alpha": [1.0, "How much of it shows, 0 to 1: 0 is not drawn."],
	"mix": [0.0, "How far its color has gone to `color_to`, 0 to 1."],
	"size": [16.0, "Its words' size."],
	"lean": [0.0, "The share of its words' width left of `at`: 0 from it, 0.5 about it, 1 up to it."],
	"wide": [0.0, "How wide its words may run before the next line: 0 for one line as long as it is."],
	"roll": [0.0, "How far down a picture its top begins, a share of it: what is above goes on under its foot."]}
const PAIRS := {"at": [0.0, 0.0], "to": [0.0, 0.0], "span": [10.0, 10.0], "scale": [1.0, 1.0]}

## A row, for [constant Faces.SCHEMA].
const ROW := {"type": "record", "fields": {
	"shape": {"type": "choice", "options": SHAPES, "required": true, "blurb": "What it draws."},
	"many": {"blurb": "How many of it, a number or a formula of what the layer takes: 1 where it says none."},
	"each": {"type": "key", "blurb": "The list, of those the layer takes, it is drawn once for each item of."},
	"terms": {"type": "list", "of": {"type": "list", "of": {"type": "text"}},
		"blurb": "Its own terms, `[name, formula]` in order, worked for each copy."},
	"at": {"type": "list", "blurb": "Where it is, across and down: each a number or a formula."},
	"to": {"type": "list", "blurb": "Where a line ends, across and down."},
	"span": {"type": "list", "blurb": "A box's width and height."},
	"points": {"blurb": "A path's points: `[[x, y], ...]`, how many, each at `point`, or the name of a list of them the layer takes."},
	"glow": {"type": "key",
		"blurb": "The list, of those the layer takes, of how much of a path shows at each of its points, 0 to 1."},
	"scale": {"type": "list", "blurb": "What the points a path takes are multiplied by, across and down."},
	"image": {"type": "key", "blurb": "The picture, of those the layer takes."},
	"roll": {"blurb": "How far down a picture its top begins, a share of it: what is above goes on under its foot."},
	"point": {"type": "list", "blurb": "Point `k` of a path whose `points` is how many, across and down."},
	"r": {"blurb": "A circle's or an arc's reach from its middle."},
	"from": {"blurb": "Where an arc begins, degrees: 0 to the right, 90 down."},
	"till": {"blurb": "Where an arc ends, degrees."},
	"width": {"blurb": "How thick a line, an arc or an outline is drawn."},
	"dash": {"blurb": "How long a line's dashes are: 0 for a whole line."},
	"turn": {"blurb": "Its turn about `at`, degrees."},
	"fill": {"type": "toggle", "default": true, "blurb": "Whether a box, a circle or a path is filled, not outlined."},
	"color": {"type": "text", "default": "#ffffff", "blurb": "Its color, or the name of a text the layer takes that holds one."},
	"color_to": {"type": "text", "blurb": "The color `mix` takes it toward."},
	"mix": {"blurb": "How far its color has gone to `color_to`, 0 to 1."},
	"alpha": {"blurb": "How much of it shows, 0 to 1: 0 is not drawn."},
	"text": {"blurb": "Its words, or a list of them, one a copy; `{name}` says what is taken or worked by that name."},
	"says": {"type": "key", "blurb": "Or what it says whole: what is taken or worked by this name."},
	"font": {"type": "key", "default": "typed", "blurb": "The type face its words are set in, by its key ([Fonts])."},
	"size": {"blurb": "Its words' size."},
	"lean": {"blurb": "The share of its words' width left of `at`: 0 from it, 0.5 about it, 1 up to it."},
	"wide": {"blurb": "How wide its words may run before the next line: 0 for one line as long as it is."},
	"lines": {"type": "whole", "default": 1, "blurb": "The most lines of them where they have a width: the rest is left out."}}}


## One row, read: its terms and its numbers compiled together, each number a term of its own (`=r`, `=at0`).
class _Shape:
	var row := {}
	var kind := ""
	var each := ""
	var slots := PackedStringArray()
	var code: Array = []
	var many: Array = []              # its count's steps ([Formula])
	var listed := 0                   # the points listed, 0 where `point` is worked for each
	var points := 0
	var filled := ""                  # the list of points its owner fills
	var at := {}                      # a number's name -> its slot
	var font: Font = null
	var base := PackedFloat64Array()  # every slot, those that never change as they are
	var reads := PackedInt32Array()   # the slots of the names it is handed that it reads
	var writes := PackedInt32Array()  # the slot each term of its code fills
	var says := PackedStringArray()   # the braces in its words that say a number...
	var says_at := PackedInt32Array() # ...and the slot of each
	var holds := PackedStringArray()  # the names in braces that say a text the layer takes
	var color := Color.WHITE          # as it is filled now
	var color_to := Color.WHITE
	var draws := false                # whether it reads r1 to r4
	var made: GDScript = null


var _shapes: Array[_Shape] = []
var _held := {}
var _unit := 1.0
var _area := Vector2.ONE
var _seed := 0
var _why := ""


## Why layer [param layer] is refused ("" where it is not).
static func why_not(layer: Dictionary) -> String:
	return of(layer, Vector2(256, 256))._why


## Layer [param layer] of a face [param size] pixels, its draws from [param seed].
static func of(layer: Dictionary, size: Vector2, seed := 0) -> FaceShapes:
	var out := FaceShapes.new()
	out._unit = maxf(float(layer.get("unit", 1.0)), 0.001)
	out._area = size / out._unit
	out._seed = seed
	out._held = (layer.get("takes", {}) as Dictionary).duplicate(true)
	var rows: Array = layer.get("shapes", [])
	for n in rows.size():
		var why := out._read(rows[n], layer.get("terms", []))
		if not why.is_empty():
			out._why = "its shape %d: %s" % [n + 1, why]
			break
	return out


## What its owner has now in [param what] (by the names the layer takes; another is nothing): true where that changed it.
func fill(what: Dictionary) -> bool:
	var changed := false
	for k: Variant in what:
		if _held.has(k) and (typeof(_held[k]) != typeof(what[k]) or _held[k] != what[k]):
			_held[k] = what[k]
			changed = true
	return changed


## Whether the layer takes [param name], and what it holds by it.
func has(name: String) -> bool:
	return _held.has(name)


func held(name: String) -> Variant:
	return _held.get(name)


func _read(row: Dictionary, shared: Array) -> String:
	var s := _Shape.new()
	s.row = row
	s.kind = String(row.get("shape", ""))
	s.each = String(row.get("each", ""))
	var names := PackedStringArray(HANDED)
	for k: Variant in _held:
		if _held[k] is float or _held[k] is int:
			names.append(String(k))
	var counted := Formula.compile(str(row.get("many", 1)), names)
	if not bool(counted["ok"]):
		return "its `many`: " + String(counted["error"])
	s.many = counted["code"]
	if not s.each.is_empty():
		if not (_held.get(s.each) is Array):
			return "its `each` is \"%s\", no list the layer takes" % s.each
		var first: Variant = (_held[s.each] as Array)[0] if not (_held[s.each] as Array).is_empty() else ""
		if first is Dictionary:
			for k: Variant in (first as Dictionary):
				if not ((first as Dictionary)[k] is String):
					names.append(String(k))
		elif not (first is String):
			names.append(s.each)
	for k in names:
		if names.count(k) > 1 or Formula.CONSTANTS.has(k) or Formula.FUNCS.has(k):
			return "the name \"%s\" is taken twice, or is a constant's or a function's" % k
	var terms: Array = shared.duplicate()
	terms.append_array(row.get("terms", []))
	var got := Terms.compile(terms, names)
	if not bool(got["ok"]):
		return String(got["error"])
	s.slots = names.duplicate()
	s.code = (got["code"] as Array).duplicate()
	for t: Variant in terms:
		s.slots.append(String((t as Array)[0]))
	var known := s.slots.duplicate()
	var asked := {}
	for k: String in NUMBERS:
		asked[k] = row.get(k, (NUMBERS[k] as Array)[0])
	for k: String in PAIRS:
		var v: Array = row.get(k, PAIRS[k])
		if v.size() != 2:
			return "its `%s` is no pair" % k
		asked[k + "0"] = v[0]
		asked[k + "1"] = v[1]
	if row.get("points") is Array:
		var pts: Array = row["points"]
		s.listed = pts.size()
		for p in pts.size():
			asked["p%dx" % p] = (pts[p] as Array)[0]
			asked["p%dy" % p] = (pts[p] as Array)[1]
	elif row.get("points") is String:
		if not _held.has(row["points"]):
			return "its `points` are \"%s\", no list the layer takes" % row["points"]
		s.filled = String(row["points"])
	elif row.has("points"):
		s.points = clampi(int(row["points"]), 2, POINTS_MOST)
		var v: Array = row.get("point", [])
		if v.size() != 2:
			return "its `points` are %d, and its `point` is no pair" % s.points
		asked["pkx"] = v[0]
		asked["pky"] = v[1]
	for k: String in asked:
		var step := Formula.compile(str(asked[k]), known)
		if not bool(step["ok"]):
			return "its `%s` (%s): %s" % [k, str(asked[k]), String(step["error"])]
		s.at[k] = s.slots.size()
		s.slots.append("=" + k)
		s.base.resize(s.slots.size())
		var steps: Array = step["code"]
		if steps.size() == 1 and int((steps[0] as Array)[0]) == Formula.NUM:
			s.base[-1] = float((steps[0] as Array)[1])
		else:
			s.code.append(["=" + k, steps])
	var said := str(_words(row))
	var wants := {}
	var read: Array = []
	for n in range(s.code.size() - 1, -1, -1):          # a term nothing reads is not worked
		var nm := String((s.code[n] as Array)[0])
		if not (nm.begins_with("=") or wants.has(nm) or said.contains("{%s}" % nm)):
			continue
		read.push_front(s.code[n])
		for step: Array in (s.code[n] as Array)[1]:
			if int(step[0]) == Formula.VAR:
				wants[String(step[1])] = true
	s.code = read
	for term: Array in s.code:
		s.writes.append(s.slots.find(String(term[0])))
	for k in names.size():
		if wants.has(names[k]) or said.contains("{%s}" % names[k]):
			s.reads.append(k)
	for k in names.size() + terms.size():
		if said.contains("{%s}" % s.slots[k]):
			s.says.append("{%s}" % s.slots[k])
			s.says_at.append(k)
	for k: Variant in _held:
		if _held[k] is String and said.contains("{%s}" % k):
			s.holds.append(String(k))
	s.draws = wants.has("r1") or wants.has("r2") or wants.has("r3") or wants.has("r4")
	if s.kind == "picture" and not _held.has(row.get("image", "")):
		return "its `image` is \"%s\", nothing the layer takes" % row.get("image", "")
	if s.kind == "words":
		s.font = Fonts.face(String(row.get("font", "typed")))
	_shapes.append(s)
	return ""


## Its shapes drawn on [param c], the first undermost, as it is filled now: in [param c]'s own `_draw`.
func draw(c: CanvasItem) -> void:
	for n in _shapes.size():
		_draw_shape(c, _shapes[n], n)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_shape(c: CanvasItem, s: _Shape, n: int) -> void:
	var vars := {"w": _area.x, "h": _area.y}
	for k: Variant in _held:
		if s.slots.has(String(k)) and (_held[k] is float or _held[k] is int):
			vars[k] = float(_held[k])
	var items: Array = _held[s.each] if not s.each.is_empty() else []
	var many := clampi(items.size() if not s.each.is_empty() else roundi(Formula.run(s.many, vars)), 0, MANY_MOST)
	if s.made == null and many * maxi(s.points, 1) >= FAST:
		s.made = Terms.fast(s.code, s.slots)
	vars["many"] = float(many)
	s.color = _color(String(s.row.get("color", "#ffffff")))
	s.color_to = _color(String(s.row["color_to"])) if s.row.has("color_to") else s.color
	for i in many:
		vars["i"] = float(i)
		vars["k"] = 0.0
		if s.draws:
			for j in 4:
				vars["r%d" % (j + 1)] = float(hash([_seed, n, i, j]) & 0xFFFFFF) / 16777216.0
		var item: Variant = items[i] if i < items.size() else null
		if item is Dictionary:
			for k: Variant in (item as Dictionary):
				if not ((item as Dictionary)[k] is String):
					vars[k] = float((item as Dictionary)[k])
		elif item != null and not (item is String):
			vars[s.each] = float(item)
		_draw_one(c, s, vars, item, i)


## Row [param s]'s terms and numbers worked from [param vars], by slot.
func _worked(s: _Shape, vars: Dictionary) -> PackedFloat64Array:
	var v := s.base.duplicate()
	for k in s.reads:
		v[k] = float(vars.get(s.slots[k], 0.0))
	if s.made != null:
		return s.made.call(&"run", v)
	Terms.work(s.code, vars)
	for n in s.writes.size():
		v[s.writes[n]] = float(vars[(s.code[n] as Array)[0]])
	return v


func _draw_one(c: CanvasItem, s: _Shape, vars: Dictionary, item: Variant, i: int) -> void:
	var v := _worked(s, vars)
	var alpha := clampf(v[s.at["alpha"]], 0.0, 1.0)
	if alpha <= 0.0:
		return
	var color := s.color.lerp(s.color_to, clampf(v[s.at["mix"]], 0.0, 1.0))
	color.a *= alpha
	var at := Vector2(v[s.at["at0"]], v[s.at["at1"]])
	var to := Vector2(v[s.at["to0"]], v[s.at["to1"]]) - at
	var width := v[s.at["width"]]
	var r := v[s.at["r"]]
	var fill := bool(s.row.get("fill", true))
	c.draw_set_transform_matrix(Transform2D.IDENTITY.scaled(Vector2.ONE * _unit)
		* Transform2D(deg_to_rad(v[s.at["turn"]]), at))
	match s.kind:
		"box":
			c.draw_rect(Rect2(Vector2.ZERO, Vector2(v[s.at["span0"]], v[s.at["span1"]])), color, fill, -1.0 if fill else width)
		"circle":
			if fill:
				c.draw_circle(Vector2.ZERO, r, color)
			else:
				c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 96, color, width, true)
		"line":
			var dash := v[s.at["dash"]]
			if dash > 0.0:
				c.draw_dashed_line(Vector2.ZERO, to, color, width, dash)
			else:
				c.draw_line(Vector2.ZERO, to, color, width, minf(absf(to.x), absf(to.y)) > 0.01)
		"arc":
			c.draw_arc(Vector2.ZERO, r, deg_to_rad(v[s.at["from"]]), deg_to_rad(v[s.at["till"]]), 96, color, width, true)
		"path":
			var pts := _path(s, vars, v)
			if s.row.has("glow") and pts.size() >= 2:
				c.draw_polyline_colors(pts, _glowing(String(s.row["glow"]), color, pts.size()), width, true)
			elif fill and pts.size() >= 3:
				c.draw_colored_polygon(pts, color)
			elif not fill and pts.size() >= 2:
				c.draw_polyline(pts, color, width, true)
		"words":
			var said := _said(s, v, item, i)
			var px := maxi(roundi(v[s.at["size"]]), 1)
			var lean := v[s.at["lean"]]
			var wide := v[s.at["wide"]]
			if wide > 0.0:
				c.draw_multiline_string(s.font, Vector2(-wide * lean, 0.0), said, HORIZONTAL_ALIGNMENT_LEFT if lean < 0.25
					else (HORIZONTAL_ALIGNMENT_RIGHT if lean > 0.75 else HORIZONTAL_ALIGNMENT_CENTER), wide, px,
					int(s.row.get("lines", 1)), color)
				return
			var x := -lean * s.font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x if lean != 0.0 else 0.0
			c.draw_string(s.font, Vector2(x, 0.0), said, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
		"picture":
			var tex: Texture2D = _held[s.row["image"]]
			if tex != null:
				var whole := Vector2(tex.get_size())
				c.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, Vector2(v[s.at["span0"]], v[s.at["span1"]])),
					Rect2(Vector2(0.0, v[s.at["roll"]] * whole.y), whole), color)


## [param color] at each of [param n] points as bright as the list [param named] has it there.
func _glowing(named: String, color: Color, n: int) -> PackedColorArray:
	var glow := PackedFloat32Array(_held.get(named, []))
	var out := PackedColorArray()
	out.resize(n)
	for k in n:
		out[k] = Color(color, color.a * (glow[k] if k < glow.size() else 1.0))
	return out


## The points of row [param s]'s path: those its owner filled, those it lists, or `point` worked at each `k`.
func _path(s: _Shape, vars: Dictionary, v: PackedFloat64Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if not s.filled.is_empty():
		return Transform2D(0.0, Vector2(v[s.at["scale0"]], v[s.at["scale1"]]), 0.0, Vector2.ZERO) \
			* PackedVector2Array(_held[s.filled])
	for p in s.listed:
		pts.append(Vector2(v[s.at["p%dx" % p]], v[s.at["p%dy" % p]]))
	for k in s.points:
		vars["k"] = float(k)
		var at_k := _worked(s, vars)
		pts.append(Vector2(at_k[s.at["pkx"]], at_k[s.at["pky"]]))
	return pts


## Shape [param row]'s words as they are written: its `text`, or what its `says` names, whole.
static func _words(row: Dictionary) -> Variant:
	return "{%s}" % row["says"] if row.has("says") else row.get("text", "")


## Row [param s]'s words for copy [param i], whose item is [param item], each `{name}` in them said.
func _said(s: _Shape, v: PackedFloat64Array, item: Variant, i: int) -> String:
	var text: Variant = _words(s.row)
	var out := String((text as Array)[i] if i < (text as Array).size() else "") if text is Array else String(text)
	if not out.contains("{"):
		return out
	if item is Dictionary:
		for k: Variant in (item as Dictionary):
			if (item as Dictionary)[k] is String:
				out = out.replace("{%s}" % k, (item as Dictionary)[k])
	elif item is String:
		out = out.replace("{%s}" % s.each, item)
	for k in s.holds:
		out = out.replace("{%s}" % k, String(_held[k]))
	for n in s.says.size():
		var x := v[s.says_at[n]]
		out = out.replace(s.says[n], str(roundi(x)) if absf(x - roundf(x)) < 0.005 else String.num(x, 2))
	return out


func _color(named: String) -> Color:
	return Color.from_string(String(_held[named]) if _held.get(named) is String else named, Color.WHITE)
