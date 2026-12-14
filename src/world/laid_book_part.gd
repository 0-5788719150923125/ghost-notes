extends FormatPart
class_name LaidBookPart

## LaidBookPart - a bound book lying open on a dressed top ([TopPart]): the book at its real size, a page [code]page_m[/code]
## wide, its floor on the top, its own plain desk put away. It says where the top is seen from widest (`top_seen`): the book's
## wide framing, in the world. Beside `top` and `bound_book` in a definition.
##
## Test: tests/world/passages_unit.gd (a definition stood on it), tests/format/popup_check.gd.

const FIELDS := {
	"page_m": {"label": "Page width", "type": "meters", "default": 0.19,
		"blurb": "How wide one page of the book is on the top."},
}

var _book: OpenBook
var _page_m := 0.19


func took_parts() -> void:
	_page_m = maxf(float(setting("page_m")), 0.01)
	_book = format.asked("the_bound_book")
	_book.build_world = _build_world
	_book.laid = true


## The book's world built ([member OpenBook.build_world]): the bound book's own, then the book at its size on the top.
func _build_world() -> void:
	format.answerer("the_bound_book").call(&"_build_world_own")
	_book.stand_on(DressedTop.under(String((format.part_by("top")).setting("top"))), _page_m)


## Where the wide view's camera stands, in the world.
func top_seen() -> Transform3D:
	var w: Dictionary = format.asked("framing_wide", [], {})
	var p := deg_to_rad(float(w["pitch"]))
	var aim := _book.node.position + (w["aim"] as Vector3) * _page_m
	var at := aim + Vector3(0.0, sin(p), cos(p)) * float(w["dist"]) * _page_m
	return Transform3D(Basis.IDENTITY, at).looking_at(aim, Vector3.UP)
