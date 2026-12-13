extends FormatPart
class_name PrinterPart

## PrinterPart - a thing in a world that prints ([LinePrinter]): each `print` act's `lines` come out of it a line at a time, its
## head fed across to its rig and its paper as far as it is printed, the paper's printed side a face ([Faces]). What kind of
## printer is a row of `data/printers/` (`prints`); what it is told to print is the rest of the world's to say ([method
## mark_print]).
##
## Its set hands it the paper ([method stood]): `feed_paper` (fed so many meters, answers how far it came out), `sheet` (a sheet's
## size, m) and `wear_print` (dresses the printed side in a material).
##
## Test: tests/world/line_printer_unit.gd (the printing); tests/legacy/bespoke/dispatch_check.gd (the Dispatch desk's).

const FIELDS := {
	"prints": {"label": "Printer", "type": "ref", "to": "printers", "default": "", "blurb": "How it prints."},
	"shows": {"label": "Paper", "type": "ref", "to": "faces", "default": "",
		"blurb": "Its paper's printed side, told its `lines`, the one `printing`, how far into the next it is fed (`feed`) and how many lines are out (`fed`)."},
	"role": {"label": "Role", "type": "ref", "to": "roles", "default": "",
		"blurb": "What its thing plays in the set: where it is heard from ([method Format.where]), and what is fed its `head`."},
}

var printer: LinePrinter
var _paper: Faces.Shown
var _prints: Array[LinePrinter.Print] = []
var _of_act := PackedInt32Array()   # each print's act
var _acts: Variant = null           # the acts they were read from, and how many
var _acts_n := 0
var _feed_paper := Callable()       # the set's paper fed out (m) -> how far it is out ([method stood])
var _sheet := Vector2.ZERO
var _page_t := NAN                  # the page last asked, and when
var _page: LinePrinter.Page = null


func mount(_st: SubViewport) -> void:
	printer = LinePrinter.new(Data.read("printers", String(setting("prints"))))
	_paper = Faces.shown(self, Data.read("faces", String(setting("shows"))))


## The paper at [param t], from the format's acts as they are placed now.
func page_at(t: float) -> LinePrinter.Page:
	var plan := format.held_plan()
	if _acts_changed(plan.acts):
		_take(plan.acts)
	for k in _prints.size():
		_prints[k].t = plan.t0[_of_act[k]]
		_prints[k].speed = plan.sp[_of_act[k]]
	return printer.at(_prints, t)


## Whether [param acts] are others than the ones last read ([method _take]).
func _acts_changed(acts: Array) -> bool:
	return not is_same(acts, _acts) or acts.size() != _acts_n


## What the acts [param acts] give it to print, read once for as long as they stand.
func _take(acts: Array) -> void:
	_acts = acts
	_acts_n = acts.size()
	_prints.clear()
	_of_act.clear()
	for i in _acts_n:
		var a: Dictionary = acts[i]
		if String(a["kind"]) == "print":
			_prints.append(LinePrinter.Print.new(INF, a["lines"]))
			_of_act.append(i)


func _held(t: float) -> LinePrinter.Page:
	if t != _page_t:
		_page_t = t
		_page = page_at(t)
	return _page


## What it is heard doing: each print, where its thing stands, its own timing with it (`lead`, `line`, `feed`) for its recipe to
## read.
func sounds() -> Array:
	var out: Array = []
	if printer == null or String(printer.row["sound"]).is_empty():
		return out
	var plan := format.held_plan()
	var at := format.where(String(setting("role")))
	for i in plan.acts.size():
		var a: Dictionary = plan.acts[i]
		if String(a["kind"]) == "print" and plan.t0[i] < INF:
			out.append({"t": plan.t0[i], "t1": plan.t0[i] + float(a["len"]) / plan.sp[i], "kind": String(printer.row["sound"]),
				"lines": (a["lines"] as PackedStringArray).size(), "lead": float(printer.row["lead"]),
				"line": float(printer.row["line"]), "feed": float(printer.row["feed"]), "at": at})
	return out


func stood(on: Dictionary) -> void:
	var made: Dictionary = on.get("generated", {})
	_feed_paper = made.get("feed_paper", Callable())
	_sheet = made.get("sheet", Vector2.ZERO)
	var wear: Callable = made.get("wear_print", Callable())
	if wear.is_valid() and _paper != null:
		var pm := StandardMaterial3D.new()
		pm.albedo_texture = _paper.texture()
		pm.roughness = 0.9
		wear.call(pm)


## Where its head is at [param t], for its rig.
func feeds(t: float) -> Dictionary:
	return {String(setting("role")): {"head": _held(t).head}} if _feed_paper.is_valid() else {}


## The paper at [param t]: fed out as far as it is printed, its picture drawn as far as it is out.
func pose(t: float) -> void:
	if not _feed_paper.is_valid():
		return
	var page := _held(t)
	var line := _sheet.y / float(printer.fold)
	var fed := float(_feed_paper.call((float(page.lines.size()) + page.feed) * line))
	_paper.fill({"lines": Array(page.lines.slice(-printer.shows)), "printing": page.partial, "feed": page.feed, "fed": fed
		/ line})


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"print": "mark_print"}


## The `print` mark ([ScriptWalk]): what the rest of the world has for it to print (`to_print`: what is on a screen, what was
## typed).
static func mark_print(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	var told: Dictionary = Schema.filled(c.part_settings.get("printer", {}), {"type": "record", "fields": FIELDS})
	var prints := LinePrinter.new(Data.read("printers", String(told["prints"])))
	var lines := prints.set_out(String(c.asked("to_print", [c], "")))
	var secs := prints.secs(lines.size())
	c.act(at, {"kind": "print", "lines": lines}, secs, secs)
