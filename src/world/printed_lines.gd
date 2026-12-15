extends FacePlay
class_name PrintedLines

## PrintedLines - words printed a line at a time by a head going across paper: a dot-matrix printer, a receipt printer, a
## teletype, a typewriter somebody types on. The play `lines` ([FacePlay]): its row (data/plays/) says how wide its paper is, how
## long a line takes and how much of that the head goes across for, whether it prints on its way back, what it feeds when it is
## done.
##
## Each of its acts carries the `lines` it prints, its own pace its speed: [method at] is the paper at a moment, the line coming
## out and where the head is. Its face is told its `lines`, the one `printing` and how far into the next it is fed (`feed`), its
## prop where its `head` is.
##
## Pure. Test: tests/world/printed_lines_unit.gd.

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


## The paper at a moment: the `lines` on it, the line coming out as far as the head has gone (`partial`), how far into feeding the
## next line it is (`feed`, 0 to 1) and where the head is across it (`head`, -0.5 to 0.5).
class Page extends RefCounted:
	var lines := PackedStringArray()
	var partial := ""
	var feed := 0.0
	var head := 0.0


var _given := Given.new()
var _lines: Array[PackedStringArray] = []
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


func take(given: Given) -> void:
	_given = given
	_lines.clear()
	for act in given.acts:
		_lines.append(act["lines"])


func shown(t: float) -> Told:
	var page := at(t)
	var out := Told.new()
	out.fill = {"lines": Array(page.lines.slice(-shows)), "printing": page.partial, "feed": page.feed}
	out.feeds = {"head": page.head}
	out.out = float(page.lines.size()) + page.feed
	out.a_sheet = float(fold)
	return out


## Each print, with its own timing for its recipe to read (`lead`, `line`, `feed`).
func heard(_until: float) -> Array:
	var out: Array = []
	if not String(row["sound"]).is_empty():
		for k in _lines.size():
			out.append({"t": _given.at[k], "t1": _given.at[k] + float(_given.acts[k]["len"]) / _given.sp[k],
				"kind": String(row["sound"]), "lines": _lines[k].size(), "lead": _lead, "line": float(row["line"]),
					"feed": _feed})
	return out


func act_of(said: String) -> Dictionary:
	return {"lines": set_out(said)}


## How much of the show printing [param act]'s lines is given (s).
func secs(act: Dictionary) -> float:
	var most := float(row["most"])
	return clampf(_lead + _line * float((act["lines"] as PackedStringArray).size()) + _feed, float(row["least"]), most if most
		> 0.0 else INF)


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


## The paper at [param t].
func at(t: float) -> Page:
	var page := Page.new()
	for p in _lines.size():
		if _given.at[p] > t:
			continue
		var lines := _lines[p]
		var u := (t - _given.at[p]) * _given.sp[p] - _lead
		var past := u - float(lines.size()) * _line
		if past >= 0.0:
			page.lines.append_array(lines)
			if _feed <= 0.0:
				continue
			if past >= _feed:
				page.lines.append("")
			else:
				page.feed = past / _feed
			continue
		var k := int(floor(maxf(u, 0.0) / _line))
		var w := fposmod(maxf(u, 0.0), _line) / _line
		for j in mini(k, lines.size()):
			page.lines.append(lines[j])
		if u < 0.0 or k >= lines.size():
			continue
		var gone := clampf(w / _across, 0.0, 1.0)
		var line := lines[k]
		var n := int(gone * float(line.length()))
		var homeward := _back and k % 2 == 1
		page.partial = " ".repeat(line.length() - n) + line.substr(line.length() - n) if homeward else line.substr(0, n)
		page.head = (1.0 - gone if homeward else gone) - 0.5
		page.feed = clampf((w - _across) / (1.0 - _across), 0.0, 1.0) if _across < 1.0 else 0.0
	page.feed = snappedf(page.feed, 0.05)
	return page
