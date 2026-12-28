extends RefCounted
class_name Binding

## Binding - how a book is bound (data/bindings/, [constant SCHEMA]) and the arithmetic of its cover's sheet: where the back, the
## spine and the front stand on it for a page of a size, a paper and a number of pages ([method sheet]). A binding read on a
## screen has a front alone.
##
## A spine is as thick as its pages, and a case's boards besides. A printer's own template is the word that counts: its size, as a
## person types it off the printer's page ([method size_said]), is taken before the arithmetic, and the spine is what is left.
##
## Pure.
##
## Test: tests/render/binding_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What it is."},
	"screen": {"type": "vec2", "blurb": "Read on a screen: its cover's size in pixels, a front alone."},
	"bleed": {"type": "number", "min": 0.0, "max": 2.0, "default": 0.0,
		"blurb": "How far the cover's sheet runs past the closed book on every side (inches)."},
	"boards": {"type": "record", "blurb": "The boards of a case.", "fields": {
		"over": {"type": "vec2", "default": [0.0, 0.0], "blurb": "How much wider and taller a board is than the page (inches)."},
		"hinge": {"type": "number", "min": 0.0, "max": 2.0, "default": 0.0,
			"blurb": "The joint between the spine and each board (inches)."},
		"thick": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0,
			"blurb": "What the boards add to the spine (inches)."}}},
	"fewest": {"type": "whole", "min": 0, "max": 2000, "default": 0, "blurb": "The fewest pages it is made with."},
	"most": {"type": "whole", "min": 0, "max": 2000, "default": 0, "blurb": "The most pages it is made with; 0 for any."},
}}
## The papers, and how thick a page of each is (inches).
const PAPERS := {
	"white": {"label": "White", "caliper": 0.002252},
	"cream": {"label": "Cream", "caliper": 0.0025},
	"color": {"label": "White, for color", "caliper": 0.002347},
}
## The sizes of page (inches).
const TRIMS := {
	"5x8": {"label": "5 × 8 in", "size": Vector2(5.0, 8.0)},
	"5.25x8": {"label": "5.25 × 8 in", "size": Vector2(5.25, 8.0)},
	"5.5x8.5": {"label": "5.5 × 8.5 in", "size": Vector2(5.5, 8.5)},
	"6x9": {"label": "6 × 9 in", "size": Vector2(6.0, 9.0)},
	"7x10": {"label": "7 × 10 in", "size": Vector2(7.0, 10.0)},
	"8.5x11": {"label": "8.5 × 11 in", "size": Vector2(8.5, 11.0)},
}
## Where the printer sets its barcode on a back: its size, and how far in from the foot and the outer edge (inches).
const BARCODE := Vector2(2.0, 1.2)
const BARCODE_IN := 0.25
## The fewest pages whose spine is printed on.
const SPINE_PAGES := 79


## A cover's sheet, in points, y up from its lower left corner: `size` the whole of it, and where the back, the spine and the
## front of the closed book stand on it. One for a screen has a front alone and is no `wraps`.
class Wrap:
	extends RefCounted
	var size := Vector2.ZERO
	var back := Rect2()
	var spine := Rect2()
	var front := Rect2()
	var wraps := false
	var pages := 0
	## How many pixels across it is made at, 0 for the printer's own resolution.
	var px := 0

	## The panel [param on]: `front`, `back`, `spine`, else the whole sheet.
	func panel(on: String) -> Rect2:
		match on:
			"front":
				return front
			"back":
				return back
			"spine":
				return spine
		return Rect2(Vector2.ZERO, size)


## Every binding there is, key -> row.
static func all() -> Dictionary:
	var out := {}
	for k in Data.keys("bindings"):
		out[k] = Data.read("bindings", k, SCHEMA)
	return out


## What each binding is called, key -> label.
static func labels() -> Dictionary:
	var out := {}
	for k: String in all():
		out[k] = String(all()[k]["label"])
	return out


## The sheet of [param binding] round [param pages] pages of [param trim] (a key of [constant TRIMS]) on [param paper] (one of
## [constant PAPERS]); [param said] its size in inches as the printer's template has it, zero to work it out.
static func sheet(binding: Dictionary, trim: String, paper: String, pages: int, said := Vector2.ZERO) -> Wrap:
	var out := Wrap.new()
	out.pages = pages
	if binding.get("screen") is Array:
		var px := Vector2(binding["screen"][0], binding["screen"][1])
		out.px = roundi(px.x)
		out.size = px / 300.0 * PrintSheet.PT
		out.front = Rect2(Vector2.ZERO, out.size)
		return out
	out.wraps = true
	var boards: Dictionary = binding["boards"] if binding.get("boards") is Dictionary else {}
	var over: Array = boards.get("over", [0.0, 0.0])
	var panel: Vector2 = (TRIMS.get(trim, TRIMS["6x9"]) as Dictionary)["size"] + Vector2(over[0], over[1])
	var hinge := float(boards.get("hinge", 0.0))
	var edge := float(binding.get("bleed", 0.0))
	var spine := pages * float((PAPERS.get(paper, PAPERS["white"]) as Dictionary)["caliper"]) + float(boards.get("thick", 0.0))
	var whole := Vector2(2.0 * (edge + panel.x + hinge) + spine, 2.0 * edge + panel.y)
	if said != Vector2.ZERO:
		edge = (said.y - panel.y) * 0.5
		spine = said.x - 2.0 * (edge + panel.x + hinge)
		whole = said
	var pt := PrintSheet.PT
	out.size = whole * pt
	# (the closed book's face runs from its outer edge to the fold beside the spine, the joint with it)
	var face := Vector2(panel.x + hinge, panel.y)
	out.back = Rect2(Vector2(edge, edge) * pt, face * pt)
	out.spine = Rect2(Vector2(edge + face.x, edge) * pt, Vector2(spine, panel.y) * pt)
	out.front = Rect2(Vector2(edge + face.x + spine, edge) * pt, face * pt)
	return out


## The size in inches [param typed] says (`12.572 x 9.25`), zero for none.
static func size_said(typed: String) -> Vector2:
	var parts := typed.to_lower().replace("×", "x").replace("in", "").split("x", false)
	if parts.size() != 2 or not parts[0].strip_edges().is_valid_float() or not parts[1].strip_edges().is_valid_float():
		return Vector2.ZERO
	return Vector2(float(parts[0]), float(parts[1]))


## Why the size [param said] cannot be [param binding]'s sheet round pages of [param trim], "" where it can: it leaves no spine,
## or no edge to fold or cut.
static func size_wrong(binding: Dictionary, trim: String, said: Vector2) -> String:
	if said == Vector2.ZERO:
		return ""
	var w := sheet(binding, trim, "white", 0, said)
	return "" if w.spine.size.x > 0.0 and w.back.position.y > 0.0 else \
		"%s × %s in is too small a sheet for this book's page." % [String.num(said.x, 4), String.num(said.y, 4)]


## What is wrong with [param pages] pages in [param binding], "" for nothing.
static func pages_wrong(binding: Dictionary, pages: int) -> String:
	if pages > 0 and pages < int(binding.get("fewest", 0)):
		return "%d pages: this binding is made with %d at the fewest." % [pages, int(binding["fewest"])]
	if int(binding.get("most", 0)) > 0 and pages > int(binding["most"]):
		return "%d pages: this binding is made with %d at the most." % [pages, int(binding["most"])]
	return ""
