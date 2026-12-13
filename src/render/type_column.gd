extends RefCounted
class_name TypeColumn

## TypeColumn - printed matter set down a column, as data (data/columns/, [constant SCHEMA]): a booklet's page, the text on the
## back of a card, a label, a ticket. A column is ROWS set from its top down, each a line of words, a list, a rule, a small shape
## or the running text, in the fields it is handed by name; a row set at the `foot` goes at its bottom, and the running text takes
## the room between. EVERYTHING FITS: a line is set as large as its size says or as its width lets it be, the text as large as its
## room lets it be. A row whose words are not there is not set, and takes no room.
##
## Type nobody wrote ([method draw] with `unsaid`) is ruled word by word where the column would set it, its lengths drawn from a
## seed: the backs of a deck's unread cards, a page seen across a room.
##
## Lengths are the caller's pixels. Draws on any canvas item, in its `_draw`.
##
## Test: tests/render/type_column_unit.gd.

const ALIGN := {"left": HORIZONTAL_ALIGNMENT_LEFT, "center": HORIZONTAL_ALIGNMENT_CENTER, "right": HORIZONTAL_ALIGNMENT_RIGHT,
	"justified": HORIZONTAL_ALIGNMENT_FILL}
## The colors a row may be printed in, each the caller's: the ink, the accent, a paler ink, what reads on a band of the accent.
const INKS := ["ink", "accent", "pale", "on_accent"]
const ROW := {"type": "record", "fields": {
	"set": {"type": "choice", "options": ["words", "list", "rule", "shape", "box", "space", "text"], "required": true,
		"blurb": "What is set: a line of `words`, a `list` of them, a `rule`, a small `shape` in the middle, a `box` round the column's sheet, a `space`, or the running `text`, which takes the room left."},
	"say": {"type": "key", "blurb": "The field its words come from."},
	"when": {"type": "key", "blurb": "The field it is set only with."},
	"face": {"type": "choice", "options": ["title", "book", "italic"], "default": "book", "blurb": "Which type face."},
	"ink": {"type": "choice", "options": INKS, "default": "ink", "blurb": "Its color."},
	"size": {"type": "count", "min": 6, "max": 200, "default": 24, "blurb": "Its type's size, at the most."},
	"least": {"type": "count", "min": 6, "max": 200, "default": 14, "blurb": "The smallest the running text is set."},
	"align": {"type": "choice", "options": ["left", "center", "right", "justified"], "default": "left",
		"blurb": "How it is set across."},
	"before": {"type": "number", "min": -40.0, "max": 200.0, "default": 0.0, "blurb": "The room over it."},
	"gap": {"type": "number", "min": -40.0, "max": 200.0, "default": 0.0, "blurb": "The room under it."},
	"share": {"type": "vec2", "default": [0.0, 1.0],
		"blurb": "From where to where across the column a rule runs, shares of its width."},
	"wide": {"type": "number", "min": 0.0, "max": 40.0, "default": 1.0,
		"blurb": "How heavy a rule or a box's line is; a box of 0 is filled."},
	"stays": {"type": "toggle", "default": false, "blurb": "Whether what comes next is set from where this one was."},
	"beside": {"type": "record", "blurb": "Another field on the same line, at its right end.", "fields": {
		"say": {"type": "key", "required": true, "blurb": "The field."},
		"size": {"type": "count", "default": 24, "blurb": "Its size."},
		"ink": {"type": "choice", "options": INKS, "default": "accent", "blurb": "Its color."}}},
	"joined": {"type": "text", "blurb": "A list set on one line, with this between its words."},
	"most": {"type": "count", "min": 1, "max": 40, "default": 12, "blurb": "The most of a list that is set."},
	"columns": {"type": "count", "min": 1, "max": 4, "default": 1,
		"blurb": "How many columns a list is set in, filled down the left one first."},
	"bullet": {"type": "number", "min": 0.0, "max": 20.0, "default": 0.0,
		"blurb": "The radius of the dot before each of a list."},
	"capital": {"type": "count", "max": 6, "default": 0,
		"blurb": "How many lines tall the letter the text opens on is; 0 for none."},
	"points": {"type": "list", "of": {"type": "vec2"}, "blurb": "A shape's points, from where it stands."},
	"inset": {"type": "vec2", "default": [0.0, 0.0],
		"blurb": "How far in from the sheet's edges a box is, at its sides and its ends."},
	"tall": {"type": "number", "min": 0.0, "max": 4000.0, "default": 0.0,
		"blurb": "How tall a box is; 0: to the sheet's other end."},
	"round": {"type": "number", "min": 0.0, "max": 60.0, "default": 0.0, "blurb": "How round a box's corners are."},
	"foot": {"type": "toggle", "default": false, "blurb": "Whether it is set at the column's foot, the last of them lowest."},
}}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What the setting is called."},
	"blurb": {"type": "text", "required": true, "blurb": "How it is set, as an agent choosing one is told."},
	"sort": {"type": "key", "required": true, "blurb": "What it is a setting of: those of one sort are offered together."},
	"margins": {"type": "list", "of": {"type": "number", "min": 0.0, "max": 400.0}, "required": true,
		"blurb": "The room kept at its sides, its top and its bottom."},
	"rows": {"type": "list", "required": true, "of": ROW, "blurb": "What is set, from the top down."}}}
## Type nobody wrote: how thick its bars are against the type's size, how strong, and how much of a line a name's and a fact's
## take.
const BAR := 0.4
const BAR_INK := 0.55
const NAME_LONG := Vector2(0.45, 0.85)
const FACT_LONG := Vector2(0.3, 0.75)


## Column [param name]'s rows, {} for none.
static func of(name: String) -> Dictionary:
	return Data.read("columns", name, SCHEMA) if Data.keys("columns").has(name) else {}


## The columns of sort [param sort], each name with its words.
static func offered(sort: String) -> Dictionary:
	var out := {}
	for name: String in Data.keys("columns"):
		if String(of(name)["sort"]) == sort:
			out[name] = String(of(name)["blurb"])
	return out


## The largest size up to [param size] at which [param text] in [param font] is no wider than [param width].
static func fit(font: Font, text: String, size: int, width: float) -> int:
	while size > 10 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	return size


## Column [param column] set on sheet [param sheet] of [param ci]: [param say] its fields by name (words, or a list of them),
## [param faces] its type faces (`title`, `book`, `italic`), [param inks] its colors ([constant INKS]). [param unsaid]: a seed,
## where nobody wrote it, -1 where it is written.
static func draw(ci: CanvasItem, column: Dictionary, sheet: Rect2, say: Dictionary, faces: Dictionary, inks: Dictionary,
		unsaid := -1) -> void:
	_setting(ci, column, sheet, say, faces, inks, unsaid).run(column["rows"])


## Where [method draw] would set each line of words, in order: what it says, its box and its size. Nothing drawn.
static func laid(column: Dictionary, sheet: Rect2, say: Dictionary, faces: Dictionary) -> Array[Line]:
	var c := _setting(null, column, sheet, say, faces, {}, -1)
	c.run(column["rows"])
	return c.lines


static func _setting(ci: CanvasItem, column: Dictionary, sheet: Rect2, say: Dictionary, faces: Dictionary, inks: Dictionary,
		unsaid: int) -> Setting:
	var c := Setting.new()
	var m: Array = column["margins"]
	c.ci = ci
	c.sheet = sheet
	c.room = Rect2(sheet.position + Vector2(float(m[0]), float(m[1])), sheet.size
		- Vector2(2.0 * float(m[0]), float(m[1]) + float(m[2])))
	for k: Variant in say:
		c.say[k] = Array(say[k] as PackedStringArray) if say[k] is PackedStringArray else say[k]
	c.faces = faces
	c.inks = inks
	if unsaid >= 0:
		c.rng = RandomNumberGenerator.new()
		c.rng.seed = unsaid
	return c


## A line of words as it is set: what it says, the box it stands in (the running text's, all of it) and its size.
class Line:
	extends RefCounted
	var text := ""
	var box := Rect2()
	var size := 0


## One column being set.
class Setting:
	extends RefCounted

	var ci: CanvasItem
	var sheet: Rect2
	var room: Rect2
	var say := {}
	var faces := {}
	var inks := {}
	var rng: RandomNumberGenerator      # draws the bars of type nobody wrote, null where it is written
	var y := 0.0
	var lines: Array[Line] = []         # each line of words set

	func run(rows: Array) -> void:
		y = room.position.y
		var foot: Array = []
		var text := {}
		for row: Dictionary in rows:
			if bool(row["foot"]):
				foot.append(row)
			elif not _there(row):
				continue
			elif String(row["set"]) == "text":
				text = row
			else:
				_lay_row(row)
		foot.reverse()
		for row: Dictionary in foot:
			if _there(row):
				room.size.y -= _tall(row)
				var from := y
				y = room.end.y
				_lay_row(row)
				y = from
		if not text.is_empty():
			y += float(text["before"])
			_text(text)

	func _words(field: String) -> String:
		return String(say.get(field, "")).strip_edges() if not (say.get(field) is Array) else ""

	func _list(row: Dictionary) -> PackedStringArray:
		var out := DataPath.strings(say.get(row.get("say", ""), [])).slice(0, int(row["most"]))
		# (two columns stay even)
		return out.slice(0, out.size() - out.size() % int(row["columns"])) if out.size() > int(row["columns"]) else out

	func _there(row: Dictionary) -> bool:
		if rng != null:
			return not (String(row["set"]) == "words" and row.has("when"))
		for field: String in ["when", "say"]:
			var v: Variant = say.get(row[field]) if row.has(field) else "-"
			if v == null or (v is String and (v as String).strip_edges().is_empty()) or (v is Array and (v as Array).is_empty()):
				return false
		return true

	func _ink(row: Dictionary) -> Color:
		return inks.get(row["ink"], Color.BLACK)

	## [param text] on one line at [param base], set across [param w] from [param x].
	func _say(font: Font, x: float, base: float, w: float, text: String, align: HorizontalAlignment, size: int,
		color: Color) -> void:
		var l := Line.new()
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		l.text = text
		l.size = size
		l.box = Rect2(x + (w - wide)
			* (0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else (1.0 if align == HORIZONTAL_ALIGNMENT_RIGHT else 0.0)),
			base - font.get_ascent(size), wide, font.get_height(size))
		lines.append(l)
		if ci != null:
			ci.draw_string(font, Vector2(x, base), text, align, w, size, color)

	func _line(row: Dictionary) -> String:
		return String(row["joined"]).join(_list(row)) if row.has("joined") else _words(String(row.get("say", "")))

	func _size(row: Dictionary, text: String, width: float) -> int:
		return TypeColumn.fit(faces[row["face"]], text, int(row["size"]), width) if rng == null else int(row["size"])

	## How much of the column a row takes.
	func _tall(row: Dictionary) -> float:
		var out := float(row["before"]) + float(row["gap"])
		if String(row["set"]) == "words" or (String(row["set"]) == "list" and row.has("joined")):
			out += (faces[row["face"]] as Font).get_height(_size(row, _line(row), room.size.x))
		return out

	func _lay_row(row: Dictionary) -> void:
		var from := y
		y += float(row["before"])
		var x := room.position.x
		var w := room.size.x
		match String(row["set"]):
			"words":
				_one(row, _line(row))
			"list" when row.has("joined") and rng == null:
				_one(row, _line(row))
			"list":
				_listed(row)
			"rule":
				var share: Array = row["share"]
				var at := y + float(row["wide"]) * 0.5
				if ci != null:
					ci.draw_line(Vector2(x + w * float(share[0]), at), Vector2(x + w * float(share[1]), at), _ink(row),
						float(row["wide"]), true)
				y += float(row["wide"])
			"shape":
				var pts := PackedVector2Array()
				for p: Array in row.get("points", []):
					pts.append(Vector2(x + w * 0.5 + float(p[0]), y + float(p[1])))
				if ci != null:
					ci.draw_colored_polygon(pts, _ink(row))
			"box":
				var inset := Vector2(float(row["inset"][0]), float(row["inset"][1]))
				var r := Rect2(sheet.position + inset, sheet.size - inset * 2.0)
				if float(row["tall"]) > 0.0:
					r.size.y = float(row["tall"])
				if ci != null:
					TypeColumn.box(ci, r, _ink(row), float(row["round"]), float(row["wide"]))
				y = from
				return
		y = from if bool(row["stays"]) else y + float(row["gap"])

	## A line of words, and what is set beside it.
	func _one(row: Dictionary, text: String) -> void:
		var font: Font = faces[row["face"]]
		var w := room.size.x
		var by: Dictionary = row.get("beside", {})
		var other := _words(String(by.get("say", ""))) if rng == null else ""
		if not other.is_empty():
			w -= font.get_string_size(other, HORIZONTAL_ALIGNMENT_LEFT, -1, int(by["size"])).x + float(row["size"]) * 0.35
		var size := _size(row, text, w)
		var base := y + font.get_ascent(size)
		if rng != null:
			var long := w * rng.randf_range(NAME_LONG.x, NAME_LONG.y)
			var at := room.position.x + ((w - long) * 0.5 if String(row["align"]) == "center" else 0.0)
			_bars(at, at + long, base, size, _ink(row))
		else:
			_say(font, room.position.x, base, w, text, ALIGN[row["align"]], size, _ink(row))
		if not other.is_empty():
			_say(font, room.position.x, base, room.size.x, other, HORIZONTAL_ALIGNMENT_RIGHT, int(by["size"]), _ink(by))
		y = base + font.get_descent(size)

	func _listed(row: Dictionary) -> void:
		var font: Font = faces[row["face"]]
		var items := _list(row) if rng == null \
			else PackedStringArray(range(rng.randi_range(2, mini(5, int(row["most"])))).map(str))
		var columns := int(row["columns"]) if items.size() > 1 else 1
		var down := ceili(float(items.size()) / columns)
		var wide := room.size.x / columns
		var lead := float(row["bullet"]) * 5.5
		var pitch := font.get_height(int(row["size"])) + float(row["gap"])
		for i in items.size():
			var size := _size(row, items[i], wide - lead)
			var at := Vector2(room.position.x + wide * (i / down) + lead, y + pitch * (i % down)
				+ font.get_ascent(int(row["size"])))
			if lead > 0.0 and ci != null:
				ci.draw_circle(at - Vector2(lead - float(row["bullet"]) * 1.5, size * 0.3), float(row["bullet"]), inks["accent"])
			if rng != null:
				_bars(at.x, at.x + (wide - lead) * rng.randf_range(FACT_LONG.x, FACT_LONG.y), at.y, size, _ink(row))
			else:
				_say(font, at.x, at.y, wide - lead, items[i], HORIZONTAL_ALIGNMENT_LEFT, size, _ink(row))
		y += pitch * down - float(row["gap"])

	## The running text, from here to the foot, as large as fits.
	func _text(row: Dictionary) -> void:
		var font: Font = faces[row["face"]]
		var words := _words(String(row.get("say", "")))
		var capital := int(row["capital"]) if rng == null else 0
		var align: HorizontalAlignment = ALIGN[row["align"]]
		var left := room.end.y - y
		var size := int(row["size"])
		if rng != null:
			size = roundi(lerpf(float(row["least"]), float(size), 0.7))
			var pitch := font.get_height(size)
			var most := int(left / pitch)
			var many := mini(most, maxi(2, int(most * rng.randf_range(0.55, 1.0))))
			for i in many:
				_bars(room.position.x, room.position.x + room.size.x * (rng.randf_range(0.3, 0.8) if i == many - 1 else 1.0),
					y + pitch * i + font.get_ascent(size), size, _ink(row))
			return
		while size > int(row["least"]) and _lay(font, words, size, capital).tall > left:
			size -= 1
		var l := Line.new()
		l.text = words
		l.size = size
		l.box = Rect2(room.position.x, y, room.size.x, _lay(font, words, size, capital).tall)
		lines.append(l)
		if ci == null:
			return
		if capital > 0:
			_capital(row, font, words, size, capital)
			return
		# (justified but for its last line: stretched, a line of two words stands them at its ends)
		ci.draw_multiline_string(font, Vector2(room.position.x, y + font.get_ascent(size)), words, align, room.size.x, size, -1,
			_ink(row), TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND,
			TextServer.JUSTIFICATION_KASHIDA | TextServer.JUSTIFICATION_WORD_BOUND | TextServer.JUSTIFICATION_SKIP_LAST_LINE
				| TextServer.JUSTIFICATION_DO_NOT_SKIP_SINGLE_LINE)

	## [param words] at [param size], the first [param tall_by] lines beside a capital: how tall they are, and, with a capital,
	## how large it is, the words beside it a line each, and the rest.
	func _lay(font: Font, words: String, size: int, tall_by: int) -> Laid:
		var out := Laid.new()
		out.rest = words
		if tall_by > 0:
			out.rest = words.substr(1)
			out.capital = int(font.get_height(size) * (tall_by + 0.3))
			var wide: float = room.size.x \
				- (faces["title"] as Font).get_string_size(words.left(1), HORIZONTAL_ALIGNMENT_LEFT, -1, out.capital).x - 12.0
			var all := out.rest.split(" ", false)
			var i := 0
			for l in tall_by:
				var line := ""
				while i < all.size() \
					and font.get_string_size((line + " " + all[i]).strip_edges(), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= wide:
					line = (line + " " + all[i]).strip_edges()
					i += 1
				out.beside.append(line)
			out.rest = " ".join(all.slice(i))
		out.tall = font.get_height(size) * out.beside.size()
		if not out.rest.is_empty():
			out.tall += font.get_multiline_string_size(out.rest, HORIZONTAL_ALIGNMENT_LEFT, room.size.x, size).y
		return out

	## The text opening on a capital as tall as the lines beside it. One that hangs below its line (a J, a Q) is raised by what
	## would reach the next, and made smaller so that its top stays where it was.
	func _capital(row: Dictionary, font: Font, words: String, size: int, tall_by: int) -> void:
		var title: Font = faces["title"]
		var laid := _lay(font, words, size, tall_by)
		var high := font.get_height(size)
		var base := y + high * (tall_by - 1) + font.get_ascent(size)
		var big := laid.capital
		var ink_of := TypeColumn.ink_extent(title, words.left(1))
		var free := maxf(high - size * 0.75 - 2.0, 0.0)
		if ink_of.y * big > free:
			var scaled := (ink_of.x * big + free) / (ink_of.x + ink_of.y)
			base -= ink_of.y * scaled - free
			big = int(scaled)
		ci.draw_string(title, Vector2(room.position.x, base), words.left(1), HORIZONTAL_ALIGNMENT_LEFT, -1, big, inks["accent"])
		var in_by := title.get_string_size(words.left(1), HORIZONTAL_ALIGNMENT_LEFT, -1, laid.capital).x + 12.0
		var at := y + font.get_ascent(size)
		for line in laid.beside:
			ci.draw_string(font, Vector2(room.position.x + in_by, at), line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, _ink(row))
			at += high
		if not laid.rest.is_empty():
			ci.draw_multiline_string(font, Vector2(room.position.x, at), laid.rest, HORIZONTAL_ALIGNMENT_LEFT, room.size.x, size,
				-1, _ink(row))

	## Words nobody wrote, from [param x0] to [param x1] on line [param base].
	func _bars(x0: float, x1: float, base: float, size: int, color: Color) -> void:
		var thick := size * BAR
		while x0 < x1 - thick:
			var long := minf(thick * rng.randf_range(1.5, 6.0), x1 - x0)
			ci.draw_rect(Rect2(x0, base - thick, long, thick), Color(color, BAR_INK))
			x0 += long + thick * 0.9


## A text as it is laid: how tall, and what stands beside its capital.
class Laid:
	extends RefCounted
	var tall := 0.0
	var capital := 0
	var beside := PackedStringArray()
	var rest := ""


## A box on [param ci], its corners [param round] round: its line [param wide] wide, or filled where that is 0.
static func box(ci: CanvasItem, r: Rect2, color: Color, round := 0.0, wide := 0.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(int(round))
	sb.bg_color = color
	sb.draw_center = wide <= 0.0
	sb.anti_aliasing = true
	if wide > 0.0:
		sb.set_border_width_all(int(maxf(1.0, wide)))
		sb.border_color = color
	ci.draw_style_box(sb, r)


## How far the ink of letter [param ch] rises over its line (x) and hangs under it (y), a share of its size.
static func ink_extent(font: Font, ch: String) -> Vector2:
	var rids := font.get_rids()
	if rids.is_empty() or ch.is_empty():
		return Vector2.ZERO
	var ts := TextServerManager.get_primary_interface()
	var glyph := ts.font_get_glyph_index(rids[0], 100, ch.unicode_at(0), 0)
	var lo := 0.0
	var hi := 0.0
	for p: Vector3 in ts.font_get_glyph_contours(rids[0], 100, glyph).get("points", PackedVector3Array()):
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	return Vector2(-lo, hi) / 100.0
