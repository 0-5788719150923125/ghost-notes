extends RefCounted
class_name LinePrinter

## LinePrinter - words printed a line at a time by a head going across paper: a dot-matrix printer, a receipt printer, a teletype,
## a typewriter somebody types on. What kind is a row ([constant SCHEMA], `data/printers/`): how wide its paper is, how long a
## line takes and how much of that the head goes across for, whether it prints on its way back, what it feeds when it is done.
##
## Everything is worked from what it was given to print ([Print]) and the moment asked: [method at] is the paper then, the line
## coming out and where the head is.
##
## Pure. Test: tests/world/line_printer_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is."},
	"blurb": {"type": "text", "required": true, "blurb": "How it prints, in a sentence."},
	"columns": {"type": "count", "required": true,
		"blurb": "How many characters across its paper is; a longer line goes on under itself."},
	"lead": {"type": "seconds", "default": 0.0, "blurb": "The beat before the head moves."},
	"line": {"type": "seconds", "required": true, "blurb": "How long a line takes, fed and all."},
	"across": {"type": "fraction", "default": 1.0,
		"blurb": "The share of that the head goes across for; the rest feeds the paper a line."},
	"back": {"type": "toggle", "default": false, "blurb": "Every other line is printed on the head's way back."},
	"feed": {"type": "seconds", "default": 0.0,
		"blurb": "How long it feeds an empty line for when a print is done; 0 feeds none."},
	"least": {"type": "seconds", "default": 0.0, "blurb": "The least a print is given of the show, whatever it prints."},
	"most": {"type": "seconds", "default": 0.0, "blurb": "The most, 0 for as long as it takes."},
	"fold": {"type": "count", "default": 0, "blurb": "How many lines lie between two folds of its paper; 0, a roll."},
	"holds": {"type": "number", "default": 60.0, "blurb": "How many lines its paper's picture is tall."},
	"sound": {"type": "key", "default": "", "blurb": "What is heard while it prints; nothing where empty."}}}


## What it is given to print: its `lines`, from `t` on, at `speed` times its pace.
class Print extends RefCounted:
	var t := 0.0
	var speed := 1.0
	var lines := PackedStringArray()

	func _init(at_t: float, what: PackedStringArray, pace := 1.0) -> void:
		t = at_t
		lines = what
		speed = pace


## The paper at a moment: the `lines` on it, the line coming out as far as the head has gone (`partial`), how far into feeding the
## next line it is (`feed`, 0 to 1) and where the head is across it (`head`, -0.5 to 0.5).
class Page extends RefCounted:
	var lines := PackedStringArray()
	var partial := ""
	var feed := 0.0
	var head := 0.0


var row: Dictionary
## Lines between two folds (one at least), and the most lines its paper's picture can show.
var fold := 1
var shows := 0
var _lead := 0.0
var _line := 1.0
var _across := 1.0
var _feed := 0.0
var _back := false


func _init(of_row: Dictionary) -> void:
	row = Schema.filled(of_row, SCHEMA)
	_lead = float(row["lead"])
	_line = maxf(float(row["line"]), 0.001)
	_across = clampf(float(row["across"]), 0.001, 1.0)
	_feed = float(row["feed"])
	_back = bool(row["back"])
	fold = maxi(int(row["fold"]), 1)
	shows = ceili(float(row["holds"])) + 1


## How much of the show printing [param lines] lines is given (s).
func secs(lines: int) -> float:
	var most := float(row["most"])
	return clampf(_lead + _line * float(lines) + _feed, float(row["least"]), most if most > 0.0 else INF)


## How many sheets, fold to fold, its paper's picture is tall (one for a roll).
func sheets() -> float:
	return float(row["holds"]) / float(row["fold"]) if int(row["fold"]) > 0 else 1.0


## [param text] as it prints it: its lines, one wider than the paper going on under itself.
func set_out(text: String) -> PackedStringArray:
	var wide := maxi(int(row["columns"]), 1)
	var out := PackedStringArray()
	for line in text.split("\n"):
		var s := String(line)
		if s.is_empty():
			out.append("")
		while not s.is_empty():
			out.append(s.substr(0, wide))
			s = s.substr(wide)
	return out


## The paper at [param t], given [param prints] in order.
func at(prints: Array[Print], t: float) -> Page:
	var page := Page.new()
	for p in prints:
		if p.t > t or p.t == INF:
			continue
		var u := (t - p.t) * p.speed - _lead
		var past := u - float(p.lines.size()) * _line
		if past >= 0.0:
			page.lines.append_array(p.lines)
			if _feed <= 0.0:
				continue
			if past >= _feed:
				page.lines.append("")
			else:
				page.feed = past / _feed
			continue
		var k := int(floor(maxf(u, 0.0) / _line))
		var w := fposmod(maxf(u, 0.0), _line) / _line
		for j in mini(k, p.lines.size()):
			page.lines.append(p.lines[j])
		if u < 0.0 or k >= p.lines.size():
			continue
		var gone := clampf(w / _across, 0.0, 1.0)
		var line := p.lines[k]
		var n := int(gone * float(line.length()))
		var homeward := _back and k % 2 == 1
		page.partial = " ".repeat(line.length() - n) + line.substr(line.length() - n) if homeward else line.substr(0, n)
		page.head = (1.0 - gone if homeward else gone) - 0.5
		page.feed = clampf((w - _across) / (1.0 - _across), 0.0, 1.0) if _across < 1.0 else 0.0
	page.feed = snappedf(page.feed, 0.05)
	return page
