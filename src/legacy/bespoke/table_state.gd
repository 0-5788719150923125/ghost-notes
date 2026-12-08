extends RefCounted
class_name TableState

## TableState - the table standing as the parts beside it read it: the table owns it ([TablePart]); the cards dealt on it read
## it ([CardsPart]). The episode's plan ([TablePlan]: one seeded stream deciding the eye, the lamp, the deck and the spread
## together), where its acts fell, the episode's clock, the things standing ([TableThings]) and the top's outline, the episode's
## pictures as they land, and whether the table is built aside on a worker - its long loops then give the app a breath ([method
## breathe]). The table writes it; a part beside it only reads.
##
## Test: tests/legacy/bespoke/table_plan_check.gd, tests/legacy/bespoke/table_staging_check.gd,
## tests/legacy/bespoke/table_thread_check.gd.

## What the episode decided: made when it loads, read by everything after.
var plan := TablePlan.new()
## Where the reading's acts fell, as the placing part placed them: `[{a, t0, s}]`.
var sched: Array = []
## The episode's clock (seconds): the reading's, on the clock of the one the table was made for.
var now := 0.0
## What stands on the table ([TableThings]: what stood and what stands, for a wash to go round).
var things: TableThings = null
## The table's top as an outline ([method Tables.top_outline]), read once for the many spots a thing is tried at.
var top_o := Tables.top_outline({})
## Built aside, on a worker thread ([method TablePart._build_away], [method TablePreview._stand]).
var aside := false
## The episode's picture at a path, read again when the file changes and null while it is absent or still being read
## (`(path: String, force: bool) -> Texture2D`), and the foil key measured from it (`(path: String) -> Vector2`).
var picture: Callable
var picture_key: Callable
var _breaths := 0


## The table's state in format [param f] (its `table`), null where it has none: taken once by a reader, so a part put in its
## owner's place after ([method Format.use_part]) goes unseen.
static func of(f: Format) -> TableState:
	var p: FormatPart = f.part_by("table") if f != null else null
	return p.get(&"state") if p != null else null


## A breath for the app, in a table built [member aside]: a worker in a long loop of GDScript holds the engine's object locks so
## tightly that the main thread draws at a few frames a second; a moment given up now and then gives it back its frames and the
## build gets no slower. It changes nothing built.
func breathe() -> void:
	if not aside:
		return
	_breaths += 1
	if _breaths % 64 == 0:
		OS.delay_usec(0)
