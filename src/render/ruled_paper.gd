extends RefCounted
class_name RuledPaper

## RuledPaper - the lines printed on a sheet before anyone writes on it: rules from the first to the foot, one under the other,
## and the lines down its side. How far apart, how heavy and where are a row ([constant SCHEMA]): a legal pad, a composition book,
## a ledger, graph paper.
##
## Test: tests/render/ruled_paper_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"first": {"type": "number", "min": 0.0, "max": 8192.0, "required": true, "blurb": "How far down the first rule is (px)."},
	"every": {"type": "number", "min": 1.0, "max": 8192.0, "required": true, "blurb": "From one rule to the next (px)."},
	"last": {"type": "number", "min": 0.0, "max": 8192.0, "required": true,
		"blurb": "No rule is printed past this far down (px)."},
	"wide": {"type": "number", "min": 0.0, "max": 8192.0, "default": 1.8, "blurb": "How heavy a rule is (px)..."},
	"first_wide": {"type": "number", "min": 0.0, "max": 8192.0, "default": 0.0,
		"blurb": "...and the first, where it is heavier."},
	"margins": {"type": "list", "of": {"type": "record", "fields": {
		"at": {"type": "number", "min": 0.0, "max": 8192.0, "required": true, "blurb": "How far in from the left (px)."},
		"wide": {"type": "number", "min": 0.0, "max": 8192.0, "default": 2.0, "blurb": "How heavy it is (px)."}}}, "default": [],
			"blurb": "The lines down the sheet."}}}

## One line printed: across at [member at] px down, or down the sheet at [member at] px in.
class Line extends RefCounted:
	var down := false
	var at := 0.0
	var wide := 1.0

	func _init(is_down: bool, place: float, heavy: float) -> void:
		down = is_down
		at = place
		wide = heavy


## The lines of [param row], the rules from the top, then the margins.
static func lines(row: Dictionary) -> Array[Line]:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	var out: Array[Line] = []
	var y := float(r["first"])
	while y <= float(r["last"]) + 0.5:
		var first := out.is_empty() and float(r["first_wide"]) > 0.0
		out.append(Line.new(false, y, float(r["first_wide"]) if first else float(r["wide"])))
		y += float(r["every"])
	for m: Dictionary in r["margins"]:
		out.append(Line.new(true, float(m["at"]), float(m["wide"])))
	return out


## [param row]'s lines printed on a sheet [param size] big drawn on [param ci], its rules in [param rule] and its margins in
## [param margin].
static func draw(ci: CanvasItem, size: Vector2, row: Dictionary, rule: Color, margin: Color) -> void:
	for l in lines(row):
		if l.down:
			ci.draw_line(Vector2(l.at, 0.0), Vector2(l.at, size.y), margin, l.wide, true)
		else:
			ci.draw_line(Vector2(0.0, l.at), Vector2(size.x, l.at), rule, l.wide, true)
