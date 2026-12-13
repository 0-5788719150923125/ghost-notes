extends RefCounted
class_name SmallScreen

## SmallScreen - what a small screen says in each of its modes (a phone's call, its ring, a message being read; a pager's, a
## parking meter's), as rows ([constant SCHEMA], data/screens/): each mode some lines, each line its own words, or what whoever
## has the screen tells it by a name, and where it stands; and a mode may show a thread, messages from either side, the newest at
## the foot. It says where each line goes ([method rows], [method filling]); the face it names draws them.
##
## Pure. Test: tests/world/small_screen_unit.gd.

const LINE := {"type": "record", "fields": {
	"says": {"type": "text", "default": "", "blurb": "Its own words..."},
	"tells": {"type": "key", "default": "", "blurb": "...and after them what the screen is told by this name."},
	"y": {"type": "number", "min": -4096.0, "max": 4096.0, "required": true, "blurb": "How far down it stands."},
	"size": {"type": "number", "min": 1.0, "max": 1024.0, "required": true, "blurb": "Its letters' size."},
	"lean": {"type": "fraction", "default": 0.5, "blurb": "From the left (0), in the middle (0.5) or up to the right (1)."},
	"wraps": {"type": "toggle", "default": false, "blurb": "Broken over lines where it is wider than the screen, not run on."}}}
const THREAD := {"type": "record", "blurb": "Where the messages it is told of (`thread`) stand, left out where it shows none.",
	"fields": {
	"top": {"type": "number", "min": 0.0, "max": 4096.0, "required": true, "blurb": "How far down its first line stands."},
	"line": {"type": "number", "min": 1.0, "max": 1024.0, "required": true, "blurb": "From one line to the next."},
	"rows": {"type": "count", "min": 1, "max": 200, "required": true,
		"blurb": "How many lines there is room for: the latest are kept."},
	"size": {"type": "count", "min": 1, "max": 1024, "required": true, "blurb": "Its letters' size."},
	"inset": {"type": "number", "min": 0.0, "max": 4096.0, "default": 0.0,
		"blurb": "How much narrower than the screen a message is."},
	"cursor": {"type": "text", "default": "", "blurb": "What stands after one being typed."},
	"sent": {"type": "text", "default": "",
		"blurb": "What is said under one of this side's once it is sent; nothing where empty."},
	"sent_size": {"type": "number", "min": 1.0, "max": 1024.0, "default": 14.0, "blurb": "...in letters this size."}}}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What screen it is, in a sentence."},
	"face": {"type": "ref", "to": "faces", "required": true,
		"blurb": "The face that draws it: it takes `rows`, `awake` and `ruled`."},
	"font": {"type": "key", "default": "typed", "blurb": "The type a thread is measured in ([Fonts])."},
	"span": {"type": "vec2", "required": true, "blurb": "Its width and height in the units its lines are placed in."},
	"margin": {"type": "number", "min": 0.0, "max": 4096.0, "default": 0.0,
		"blurb": "How far in from its sides its lines stand."},
	"modes": {"type": "map", "required": true,
		"blurb": "Each thing it can be showing, by name; asleep in a mode it does not have.",
		"of": {"type": "record", "fields": {
			"lines": {"type": "list", "of": LINE, "default": [], "blurb": "What it says."},
			"needs": {"type": "key", "default": "", "blurb": "Nothing is shown until it is told this by name."},
			"ruled": {"type": "toggle", "default": false, "blurb": "A rule under its first line."},
			"thread": THREAD}}}}}

## One line of a mode, and where a mode's messages stand, read once.
class Line:
	var says := ""
	var tells := ""
	var y := 0.0
	var size := 1.0
	var lean := 0.5
	var wraps := false

	func of(told: Dictionary) -> String:
		if tells.is_empty():
			return says
		var now := str(told.get(tells, ""))
		return now if says.is_empty() else says + " " + now


class Mode:
	var lines: Array[Line] = []
	var needs := ""
	var ruled := false
	var thread := {}


## One message of a thread: whose it is, its words as far as they are typed, and whether it has been sent.
class Message extends RefCounted:
	var ours := false
	var words := ""
	var sent := true

	func _init(is_ours: bool, said: String, is_sent: bool) -> void:
		ours = is_ours
		words = said
		sent = is_sent


var face := ""
var wide := 0.0
var margin := 0.0
var _font: Font
var _modes := {}

static var _made := {}
static var _guard := Mutex.new()


func _init(of_row: Dictionary) -> void:
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	face = String(row["face"])
	margin = float(row["margin"])
	wide = float((row["span"] as Array)[0]) - margin * 2.0
	_font = Fonts.face(String(row["font"]))
	for k: String in row["modes"]:
		var from: Dictionary = row["modes"][k]
		var m := Mode.new()
		m.needs = String(from["needs"])
		m.ruled = bool(from["ruled"])
		m.thread = Schema.filled(from.get("thread", {}), THREAD) if from.has("thread") else {}
		for l: Dictionary in from["lines"]:
			var line := Line.new()
			line.says = String(l["says"])
			line.tells = String(l["tells"])
			line.y = float(l["y"])
			line.size = float(l["size"])
			line.lean = float(l["lean"])
			line.wraps = bool(l["wraps"])
			m.lines.append(line)
		_modes[k] = m


## Screen [param named] (data/screens/), read once.
static func of(named: String) -> SmallScreen:
	_guard.lock()
	var out: SmallScreen = _made.get(named)
	if out == null:
		out = SmallScreen.new(Data.read("screens", named))
		_made[named] = out
	_guard.unlock()
	return out


## What its face is filled with in mode [param mode], told [param told] by name: dark in a mode it does not have.
func filling(mode: String, told: Dictionary) -> Dictionary:
	var m: Mode = _modes.get(mode)
	return {"awake": 0.0 if m == null else 1.0, "ruled": 1.0 if m != null and m.ruled else 0.0, "rows": rows(mode, told)}


## What it says in mode [param mode], each line `{said, x, y, px, middle, room}` in its units: its lines, told [param told] (a
## name -> its words; `thread` an Array of [Message]), then its thread.
func rows(mode: String, told: Dictionary) -> Array:
	var m: Mode = _modes.get(mode)
	var out: Array = []
	if m == null or (not m.needs.is_empty() and str(told.get(m.needs, "")).is_empty()):
		return out
	for l in m.lines:
		out.append(_row(l.of(told), l.y, l.size, l.lean, wide if l.wraps else 0.0))
	if not m.thread.is_empty():
		out.append_array(_thread(m.thread, told.get("thread", [])))
	return out


func _row(said: String, y: float, px: float, lean: float, room := 0.0) -> Dictionary:
	return {"said": said, "x": margin + wide * lean, "y": y, "px": px, "middle": lean, "room": room}


## Messages [param said] down the screen as [param how] places them: theirs at the left, this side's at the right as it is typed,
## a cursor while it is, and what says it went under it once it has - the newest at the foot.
func _thread(how: Dictionary, said: Array) -> Array:
	var px := int(how["size"])
	var lines: Array = []
	for e: Message in said:
		var typing := e.ours and not e.sent
		for l in _wrap(e.words + (String(how["cursor"]) if typing else ""), wide + margin * 2.0 - float(how["inset"]), px):
			lines.append(_row(l, 0.0, float(px), 1.0 if e.ours else 0.0))
		if e.ours and e.sent and not String(how["sent"]).is_empty():
			lines.append(_row(String(how["sent"]), 0.0, float(how["sent_size"]), 1.0))
		lines.append(_row("", 0.0, float(px), 0.5))
	lines = lines.slice(-int(how["rows"]))
	for k in lines.size():
		(lines[k] as Dictionary)["y"] = float(how["top"]) + float(how["line"]) * float(k)
	return lines


## [param text] in lines no wider than [param width] at [param px].
func _wrap(text: String, width: float, px: int) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" ", false):
		var tried := word if line.is_empty() else line + " " + word
		if _font.get_string_size(tried, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width and not line.is_empty():
			out.append(line)
			line = word
		else:
			line = tried
	if not line.is_empty():
		out.append(line)
	return out
