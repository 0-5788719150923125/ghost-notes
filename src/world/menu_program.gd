extends RefCounted
class_name MenuProgram

## MenuProgram - a program of panels and keys on a fixed screen, worked by a script's blocks of lines: an office's old database, a
## library's catalog, a cash machine. Its screen, its prompt and its pace are a row ([constant SCHEMA], data/programs/). Every
## line of a block is one thing that happens on the glass, in order.
##
## The glass is its row's `grid` (data/grids/, [TextGrid]), never a scrolling shell: row 1 the program's title (inverse)
## and the panel's name, row 2 the panel's second line, a blank, the body (drawn a line at a time; when it is full the body
## alone scrolls), a blank, the panel's keys spaced evenly, and the command line `> `. A panel is `width` columns wide, set in
## the middle of the glass. What is drawn on the body - lines printed, typed, retyped, cleared - is played as the grid's events.
##
## The note's top-level `terminal:` block holds what every panel shares: `title`, `width`, and `keys` (a key -> a kept
## panel's id; an id ending in `*` is a series: with `r: record-*`, `> r` opens record-1 and `> r 4` record-4). In a block:
##
##     > words                    typed on the command line a key at a time, entered and cleared. It opens the panel
##                                written on the next line; else what it is bound to - the panel up's keys, then the
##                                frontmatter's (a digit too); `> open ID` a kept panel. Nothing: INVALID OPTION, warned.
##                                `> words {2}`: held two seconds typed, before it is entered
##     panel: id = NAME | L | R   a new panel replacing the glass, rows 1 and 2 at once, then the lines after it down the
##                                body; with an id it is kept, and comes back as it last stood. `NAME`, `NAME | L` too
##     panel: id                  a kept panel opened again, its body drawn down the glass
##     keys: N NEXT > id, X MENU  the panel's keys, on its keys row; `> id` binds the key to a kept panel
##     type: words typed into the body and said behind the keys (by the format's voice), wrapped at the width; lines
##                                of it one straight after another, in one voice, are one passage typed on and read through.
##                                One that names an option on the panel (`type: [D]` under `[D] ALL OF THE ABOVE`) chooses it:
##                                typed on the command line and entered, that row shown in inverse - thought over first, kept
##                                in sight after
##     type (Name): words         ...said in that voice
##     read: words                typed into the body by the other side of the glass (the target on the mirror) and read
##                                aloud by the room behind the keys, as `type:` is said; never the room's typing, so never
##                                printed or struck. `read (Name):` read in that voice
##     key: words                 typed into the body quickly and never said; a block's last ones that the paragraph
##                                straight after it says are typed ahead of those words instead (the format's
##                                script says which), the voice reading behind the keys
##     show: words                drawn down the body, wrapped at the width
##     set: LABEL ... VALUE       the body row beginning LABEL becomes this line: what differs backspaced, typed again.
##                                Straight after the panel is come back to (`> 3`, then its `set:` lines) the row is
##                                there as the panel is drawn, never typed again: it comes back as it now stands
##     select: LABEL              the arrow keys move a bar in inverse over the panel's items ([method items_of]) from where
##                                it was left (else the first) to the one beginning LABEL, a press an item; Enter then opens
##                                the panel written on the next line (none: the bar stays where it stopped, no Enter)
##     wait: 2                    two seconds on what is up, in place of the read
##     alert: line | line         a box over the panel, with the terminal's beep; gone at the next command or panel
##     crash: words               the program dies: the whole glass the screen's color, the words in black at its middle,
##                                every panel gone, until a panel is drawn again or the screen wakes from sleep.
##                                `crash (Name): words` - that voice says them over it
##     print, strike, clear       the printer; the last typed line backspaced away; the body emptied
##     <!-- static: 4 -->         any desk mark, at that point of the block
##     # words                    a note
##     anything else              a body line as written; `{2}` in it stops the drawing there for two seconds, and a run
##                                of dots just before it fills over those seconds as a progress bar ([method TextGrid.filled])
##
## After a panel is drawn the operator reads it before the next step ([method read_of]: a new one by its words, one come back to a
## glance), unless a `wait:` says how long; lines drawn onto a panel already up are read the same way, silently, at a reader's
## pace (its `read_drawn`) - an answer is taken in before it is answered. The voice waits for a block's steps and comes back
## at its end, the last panel still being read.
##
## The glass is simulated through the whole note as it is parsed ([method compile], [method typed], [method struck]), so each
## action at the terminal carries the glass it starts from, and the format draws a moment by playing that action's own steps
## ([method at]) and setting the rows ([method rows_of]).

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What program it is, in a sentence."},
	"grid": {"type": "ref", "to": "grids", "required": true,
		"blurb": "Its glass: the grid whose regions are `title`, `sub`, `body`, `keys` and `command`."},
	"typist": {"type": "ref", "to": "typists", "required": true, "blurb": "Whose hand is at its keys."},
	"block": {"type": "key", "required": true,
		"blurb": "The note's block its title, width and keys are read from; a warning begins with it."},
	"width": {"type": "count", "min": 4, "max": 400, "required": true,
		"blurb": "A panel's width where the note gives none (columns)."},
	"prompt": {"type": "text", "default": "> ", "blurb": "What its command line begins with."},
	"invalid": {"type": "text", "required": true, "blurb": "What an alert says when a command opens nothing."},
	"lit_glyph": {"type": "fraction", "required": true, "blurb": "How much of a character's cell its glyph lights."},
	"lit_full": {"type": "number", "min": 0.01, "max": 1.0, "required": true,
		"blurb": "The share of the screen's cells lit that is as bright as the screen gets: a panel full of text."},
	"wake": {"type": "number", "min": 0.0, "max": 60.0, "required": true, "blurb": "A sleeping screen waking (s)."},
	"prompt_wait": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "The cursor waiting on the command line before the first key (s)."},
	"enter_after": {"type": "number", "min": 0.0, "max": 60.0, "required": true, "blurb": "Enter after the last key (s)."},
	"answer_after": {"type": "number", "min": 0.0, "max": 60.0, "required": true, "blurb": "The program answering (s)."},
	"line_each": {"type": "number", "min": 0.0, "max": 60.0, "required": true, "blurb": "A body line drawn (s)."},
	"key_line": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "A `key:` line's key, and a row's changed by `set:` (s)..."},
	"key_line_most": {"type": "number", "min": 0.01, "max": 600.0, "required": true,
		"blurb": "...the whole line typed in this at most (s)."},
	"choice_think": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "How long the operator thinks over a panel's options before choosing one, past reading it (s)."},
	"choice_hold": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "How long the choice stays in sight before what follows (s)."},
	"read_least": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "A new panel is read before the next step for this long (s)..."},
	"read_word": {"type": "number", "min": 0.0, "max": 60.0, "required": true, "blurb": "...and this for each word on it (s)..."},
	"read_most": {"type": "number", "min": 0.0, "max": 60.0, "required": true, "blurb": "...at most this (s)."},
	"known_look": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "A panel come back to is glanced at for this long (s)."},
	"read_drawn": {"type": "number", "min": 0.0, "max": 60.0, "required": true, "blurb": "A word drawn onto a panel already up is read for this long (s): an answer is taken in before it is answered..."},
	"read_drawn_most": {"type": "number", "min": 0.0, "max": 60.0, "required": true, "blurb": "...at most this (s)."},
	"alert_least": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "An alert is read for this long (s)..."},
	"alert_word": {"type": "number", "min": 0.0, "max": 60.0, "required": true, "blurb": "...and this for each word of it (s)."},
	"backspace": {"type": "number", "min": 0.1, "max": 1000.0, "required": true,
		"blurb": "How many characters a second are backspaced."},
	"select_first": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "A `select:`'s bar is up this long before the first arrow key (s)."},
	"select_each": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "An arrow key a press (s), each item glanced at as it passes."},
	"select_hold": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "The item chosen is looked at this long before Enter (s)."},
	"voice_after": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "The voice comes back this long after a block's last step (s)."},
	"sleep": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "The voice waits this long as the screen goes to sleep (s)..."},
	"sleep_after": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "...which is dark this far into it (s)."},
	"bell": {"type": "number", "min": 0.0, "max": 60.0, "required": true, "blurb": "The voice waits this long for its bell (s)."},
	"decide": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "A `strike` with no number is thought over this long (s)..."},
	"decide_most": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "...and one with a number, at most this (s)."},
	"strike_most": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "A line struck is backspaced in this at most (s)."},
	"blink": {"type": "number", "min": 0.01, "max": 60.0, "required": true,
		"blurb": "The cursor is on this long, and off as long (s)."},
	"glass": {"type": "record", "required": true, "blurb": "How its rows are set on its glass.", "fields": {
		"face": {"type": "ref", "to": "faces", "required": true,
			"blurb": "The face that draws it: it takes these numbers, `ink` and `dark`, and what is up."},
		"font": {"type": "key", "default": "typed", "blurb": "Its type ([Fonts]): every letter as wide as the next."},
		"type": {"type": "number", "min": 4.0, "max": 400.0, "required": true, "blurb": "Its type's size (px)..."},
		"line": {"type": "number", "min": 4.0, "max": 800.0, "required": true, "blurb": "...a row's height (px)."},
		"left": {"type": "number", "min": 0.0, "max": 8192.0, "required": true, "blurb": "Where its first column is (px)..."},
		"top": {"type": "number", "min": 0.0, "max": 8192.0, "required": true, "blurb": "...and its first row's foot (px)."},
		"crash": {"type": "count", "min": 1, "max": 20, "default": 2,
			"blurb": "A crash's words are this many times the type's size."}}},
	"heard": {"type": "map", "of": {"type": "map"}, "default": {},
		"blurb": "What it is heard doing, a sound of the format's plan each, `{what: ...}` or `{kind: ...}`: `wake`, `sleep`, `key`, `space`, `enter`, `alert`, `bell`. One it does not name is silent."},
	"crash_hold": {"type": "number", "min": 0.0, "max": 60.0, "required": true,
		"blurb": "A crash is seen this long before what comes after it (s)."}}}

## A block's line kinds: group 1 the kind, group 2 a voice (`type (Name):`, `read (Name):`), group 3 the rest.
const LINE_KIND := "^(panel|keys|type|read|key|show|select|set|wait|alert|crash)\\s*(?:\\(\\s*([^)]*?)\\s*\\))?\\s*:\\s?(.*)$"
const BARE_KIND := "^(print|clear|strike)\\b\\s*(?::\\s*(.*))?$"
## A pause inside a body line: `{2}`, a space before it taken with it.
const PAUSE := " ?\\{\\s*([0-9]+(?:\\.[0-9]+)?)\\s*\\}"
## A kept panel's id, as `panel:` names one.
const ID := "^[a-z0-9][a-z0-9_*-]*$"
## A cell of a body row, as a `select:` reads one: words parted by one or two spaces (three or more part two cells).
const CELL := "\\S+(?: {1,2}\\S+)*"


var width := 65
var prompt := "> "
var invalid := ""
var block := ""
var typist: Typist
var lit_glyph := 0.0
var lit_full := 0.0
var wake := 0.0
var prompt_wait := 0.0
var enter_after := 0.0
var answer_after := 0.0
var line_each := 0.0
var key_line := 0.0
var key_line_most := 0.0
var choice_think := 0.0
var choice_hold := 0.0
var read_least := 0.0
var read_word := 0.0
var read_most := 0.0
var known_look := 0.0
var read_drawn := 0.0
var read_drawn_most := 0.0
var alert_least := 0.0
var alert_word := 0.0
var backspace := 0.0
var select_first := 0.0
var select_each := 0.0
var select_hold := 0.0
var voice_after := 0.0
var crash_hold := 0.0
var sleep := 0.0
var sleep_after := 0.0
var bell := 0.0
var decide := 0.0
var decide_most := 0.0
var strike_most := 0.0
var blink := 0.5
var glass: Setting
var heard := {}
var _grid := {}

static var _made := {}
static var _guard := Mutex.new()


## How its rows are set on its glass (its row's `glass`), and the glass's picture size (px).
class Setting extends RefCounted:
	var face := ""
	var font := ""
	var type := 1
	var line := 1.0
	var left := 0.0
	var top := 0.0
	var crash := 1
	var size := Vector2.ONE

	func _init(row: Dictionary) -> void:
		face = String(row["face"])
		font = String(row["font"])
		type = int(row["type"])
		line = float(row["line"])
		left = float(row["left"])
		top = float(row["top"])
		crash = int(row["crash"])
		var s: Array = (Data.read("faces", face) as Dictionary)["size"]
		size = Vector2(float(s[0]), float(s[1]))


## The program of row [param of_row], on [param on_grid] where one is given, its row's grid where none is.
func _init(of_row: Dictionary, on_grid := {}) -> void:
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	_grid = on_grid if not on_grid.is_empty() else Data.read("grids", String(row["grid"]))
	typist = Typist.of(String(row["typist"]))
	width = int(row["width"])
	prompt = String(row["prompt"])
	invalid = String(row["invalid"])
	block = String(row["block"])
	lit_glyph = float(row["lit_glyph"])
	lit_full = float(row["lit_full"])
	wake = float(row["wake"])
	prompt_wait = float(row["prompt_wait"])
	enter_after = float(row["enter_after"])
	answer_after = float(row["answer_after"])
	line_each = float(row["line_each"])
	key_line = float(row["key_line"])
	key_line_most = float(row["key_line_most"])
	choice_think = float(row["choice_think"])
	choice_hold = float(row["choice_hold"])
	read_least = float(row["read_least"])
	read_word = float(row["read_word"])
	read_most = float(row["read_most"])
	known_look = float(row["known_look"])
	read_drawn = float(row["read_drawn"])
	read_drawn_most = float(row["read_drawn_most"])
	alert_least = float(row["alert_least"])
	alert_word = float(row["alert_word"])
	backspace = float(row["backspace"])
	select_first = float(row["select_first"])
	select_each = float(row["select_each"])
	select_hold = float(row["select_hold"])
	voice_after = float(row["voice_after"])
	crash_hold = float(row["crash_hold"])
	sleep = float(row["sleep"])
	sleep_after = float(row["sleep_after"])
	bell = float(row["bell"])
	decide = float(row["decide"])
	decide_most = float(row["decide_most"])
	strike_most = float(row["strike_most"])
	blink = float(row["blink"])
	glass = Setting.new(row["glass"])
	heard = row["heard"]


## Program [param named] (data/programs/), read once.
static func of(named: String) -> MenuProgram:
	_guard.lock()
	var out: MenuProgram = _made.get(named)
	if out == null:
		out = MenuProgram.new(Data.read("programs", named))
		_made[named] = out
	_guard.unlock()
	return out


## [param pattern] compiled once ([method Manuscript._rx], safe from a worker).
static func _rx(pattern: String) -> RegEx:
	return Manuscript._rx(pattern)


## The sound of [param doing] (a key of its `heard`) at show time [param t] from [param at], as a format's plan has one; {} where
## it is silent.
func sound(doing: String, t: float, at: Vector3) -> Dictionary:
	var row: Dictionary = heard.get(doing, {})
	return {} if row.is_empty() else {"t": t, "at": at}.merged(row)


## How long a `strike` marked [param arg] is thought over: its number (seconds), else its row's.
func decided(arg: String) -> float:
	var a := arg.strip_edges()
	return clampf(float(a), 0.0, decide_most) if a.is_valid_float() else decide


## Its glass's grid (a [TextGrid] row).
func grid() -> Dictionary:
	return _grid


## The note's block for it (its `block`): `{title, width, keys: {key: id}}` (keys lowered).
func config_of(body: String) -> Dictionary:
	var data: Variant = FrontMatter.read_block(body, block).get("data", {})
	var d: Dictionary = data if data is Dictionary else {}
	var keys := {}
	var given: Variant = d.get("keys", {})
	if given is Dictionary:
		for k: Variant in given as Dictionary:
			keys[String(k).strip_edges().to_lower()] = String((given as Dictionary)[k]).strip_edges().to_lower()
	var wide := int(d["width"]) if str(d.get("width", "")).is_valid_int() else width
	return {"title": String(d.get("title", "")), "width": clampi(wide, mini(20, int(_grid["columns"])), int(_grid["columns"])),
		"keys": keys}


## The glass before anything: asleep, no panel.
static func blank() -> Dictionary:
	return {"awake": false, "up": "", "kept": {}, "oneoff": {}, "drawn": -1, "command": "", "alert": PackedStringArray(),
		"cursor": "command", "last_typed": {}}


static func _panel(name: String, left: String, right: String) -> Dictionary:
	return {"id": "", "name": name, "left": left, "right": right, "keys": [], "body": PackedStringArray()}


## The panel up on [param g] ({} for none).
static func up(g: Dictionary) -> Dictionary:
	var id := String(g.get("up", ""))
	if not id.is_empty():
		return (g["kept"] as Dictionary).get(id, {})
	return g.get("oneoff", {})


## [param g] with the panel up its own (a copy), so changing it leaves the glass it came from as it was.
static func _own_up(g: Dictionary) -> Dictionary:
	var id := String(g["up"])
	if not id.is_empty():
		var kept: Dictionary = (g["kept"] as Dictionary).duplicate()
		kept[id] = (kept.get(id, _panel("", "", "")) as Dictionary).duplicate(true)
		g["kept"] = kept
		return kept[id]
	if (g["oneoff"] as Dictionary).is_empty():
		g["oneoff"] = _panel("", "", "")
	else:
		g["oneoff"] = (g["oneoff"] as Dictionary).duplicate(true)
	return g["oneoff"]


## A block's lines as `[{kind: run, lines} | {kind: type, text, voice, theirs} | {kind: line, text}]`: the steps between
## the said lines and the desk marks gathered into runs; `theirs` a `read:` line; `line` a desk mark (or `print`, `strike`)
## for the script to read as its own. Said lines of one kind one straight after another in one voice are one passage, its
## lines parted by line breaks: typed on across each line's end and read straight through. A line naming an option
## ([method option_label]) stands alone, and a strike takes the passage's last line off alone.
static func split(text: String) -> Array:
	var out: Array = []
	var run := PackedStringArray()
	var joins := false                   # the line before was a said line, nothing after it yet
	for raw in text.split("\n"):
		var s := String(raw).rstrip(" \t")
		var m := _rx(LINE_KIND).search(s)
		if m != null and m.get_string(1) in ["type", "read"]:
			var said := m.get_string(3).strip_edges()
			var voice := m.get_string(2).strip_edges()
			var theirs := m.get_string(1) == "read"
			var prev: Dictionary = out.back() if joins else {}
			if not prev.is_empty() and String(prev["voice"]) == voice and bool(prev["theirs"]) == theirs \
				and option_label(said).is_empty() \
					and option_label((prev["lines"] as PackedStringArray)[0]).is_empty():
				var joined: PackedStringArray = prev["lines"]
				joined.append(said)
				prev["lines"] = joined
				prev["text"] = "\n".join(joined)
				continue
			_end_run(out, run)
			out.append({"kind": "type", "text": said, "voice": voice, "theirs": theirs, "lines": PackedStringArray([said])})
			joins = true
			continue
		joins = false
		if m != null and m.get_string(1) == "crash" and not m.get_string(2).strip_edges().is_empty():
			_end_run(out, run)
			out.append({"kind": "crash", "text": m.get_string(3).strip_edges(), "voice": m.get_string(2).strip_edges()})
			continue
		var bare := _rx(BARE_KIND).search(s)
		if bare != null and bare.get_string(1) != "clear":
			_end_run(out, run)
			var whole: Dictionary = out.back() if not out.is_empty() else {}
			if bare.get_string(1) == "strike" and String(whole.get("kind", "")) == "type" \
				and (whole["lines"] as PackedStringArray).size() > 1:
				var lines: PackedStringArray = whole["lines"]
				var last := lines[lines.size() - 1]
				lines.remove_at(lines.size() - 1)
				whole["lines"] = lines
				whole["text"] = "\n".join(lines)
				out.append({"kind": "type", "text": last, "voice": whole["voice"], "theirs": whole["theirs"],
					"lines": PackedStringArray([last])})
			var arg := bare.get_string(2).strip_edges()
			out.append({"kind": "line", "text": "<!-- %s%s -->"
				% [bare.get_string(1), (": " + arg) if not arg.is_empty() else ""]})
			continue
		if _rx("^\\s*<!--[\\s\\S]*-->\\s*$").search(s) != null and _rx(Redacted.MARK).search(s) == null:
			_end_run(out, run)
			out.append({"kind": "line", "text": s.strip_edges()})
			continue
		run.append(s)
	_end_run(out, run)
	return out


static func _end_run(out: Array, run: PackedStringArray) -> void:
	var lines := run.duplicate()
	while not lines.is_empty() and lines[0].strip_edges().is_empty():
		lines.remove_at(0)
	while not lines.is_empty() and lines[lines.size() - 1].strip_edges().is_empty():
		lines.remove_at(lines.size() - 1)
	if not lines.is_empty():
		out.append({"kind": "run", "lines": lines})
	run.clear()


## The steps of a run of [param lines] from glass [param glass], timed: `{ops, rest, len, glass}` - `ops` each `{op, t, ...}`
## (seconds from the run's start), `rest` what the voice waits (its last step done), `len` with the last panel read, `glass`
## the glass after it. What it gets wrong is added to [param warnings].
func compile(lines: PackedStringArray, glass: Dictionary, cfg: Dictionary, warnings: PackedStringArray) -> Dictionary:
	var g := glass.duplicate(true)
	var wide := int(cfg.get("width", width))
	var ops: Array = []
	var t := 0.0
	var reading := -1.0                  # a panel just drawn: how long it is read before the next step (-1 none)
	var known := false                   # ...it was come back to
	var came_back := -1                  # the step that brought a kept panel back, nothing done on it since (-1 none)
	var drawn := 0                       # words drawn onto a panel already up, not read yet
	var steps := 0
	if not bool(g["awake"]):
		t = _step(g, ops, {"op": "wake", "t": t}, t) + wake
	for k in lines.size():
		var s := String(lines[k])
		var st := s.strip_edges()
		if st == "#" or st.begins_with("# "):
			continue
		var m := _rx(LINE_KIND).search(s)
		var bare := _rx(BARE_KIND).search(s)
		var kind := m.get_string(1) if m != null else ("clear" if bare != null and bare.get_string(1) == "clear" else "")
		if s.begins_with(">"):
			kind = "command"
		var comes_changed := kind == "set" and came_back >= 0
		if kind != "set":
			came_back = -1
		# a panel just drawn is read before the next step (its own lines, keys and shown words are its drawing; a wait
		# says how long instead; a row it comes back changed with is its drawing too)
		if reading >= 0.0 and not kind in ["", "keys", "show", "wait"] and not comes_changed:
			t += known_look if known else reading
			reading = -1.0
		# ...and lines drawn onto a panel already up are read before the next key or command
		if drawn > 0 and not kind in ["", "keys", "show"]:
			if kind != "wait":
				t += minf(read_least + read_drawn * float(drawn), read_drawn_most)
			drawn = 0
		match kind:
			"command":
				# `{2}` after it: held that long, typed, before it is entered
				var asked := s.substr(1).strip_edges()
				var held := 0.0
				var pm := _rx(PAUSE).search(asked)
				if pm != null:
					held = float(pm.get_string(1))
					asked = _rx(PAUSE).sub(asked, "", true).strip_edges()
				var typed := Redacted.hidden(asked)
				var keys := PackedFloat32Array()
				var c0 := t + prompt_wait
				var tk := c0
				for c in typed.length():
					var ch := " " if typed.unicode_at(c) == Redacted.BASE + 32 else typed[c]
					tk += typist.stroke(hash([typed, k, steps]), c, ch, typist.key)
					keys.append(tk)
				var enter := tk + enter_after + held
				_step(g, ops, {"op": "command", "t": t, "text": typed, "keys": keys, "enter": enter}, t)
				t = enter + answer_after
				steps += 1
				if _next_is_panel(lines, k):
					continue
				var said := String(Redacted.read(typed)["text"])
				var to := _resolve(said, g, cfg)
				if to.is_empty() or not (g["kept"] as Dictionary).has(to):
					_warn(warnings, "> %s opens nothing%s"
						% [said, (" (%s is no kept panel)" % to) if not to.is_empty() else ""])
					_step(g, ops, {"op": "alert", "t": t, "lines": PackedStringArray([invalid])}, t)
					t += alert_least
					continue
				t = _reopen(g, ops, to, t)
				came_back = ops.size() - 1
				reading = read_of(up(g), cfg)
				known = true
			"panel":
				var spec := m.get_string(3).strip_edges()
				if _rx(ID).search(spec) != null and not spec.contains("|"):
					if not (g["kept"] as Dictionary).has(spec):
						_warn(warnings, "panel: %s is no kept panel yet" % spec)
						continue
					t = _reopen(g, ops, spec, t)
					came_back = ops.size() - 1
					reading = read_of(up(g), cfg)
					known = true
					continue
				var id := ""
				var head := spec.get_slice("|", 0)
				if head.contains("="):
					id = head.get_slice("=", 0).strip_edges().to_lower()
					spec = spec.substr(spec.find("=") + 1)
					if _rx(ID).search(id) == null:
						_warn(warnings, "panel id %s - lower case, digits and dashes" % id)
				var parts := spec.split("|")
				var p := _panel(String(parts[0]).strip_edges(), String(parts[1]).strip_edges() if parts.size() > 1 else "",
					String(parts[2]).strip_edges() if parts.size() > 2 else "")
				p["id"] = id
				_fits(cfg["title"], p["name"], wide, warnings, spec)
				_fits(p["left"], p["right"], wide, warnings, spec)
				t = _step(g, ops, {"op": "open", "t": t, "id": id, "def": p}, t) + line_each
				reading = read_of(up(g), cfg)
				known = false
			"keys":
				_step(g, ops, {"op": "keys", "t": t, "keys": keys_of(m.get_string(3))}, t)
				var shown := TextGrid.spread(_labels(up(g)["keys"] as Array), wide)
				if shown.length() > wide:
					_warn(warnings, "keys wider than the panel: %s" % m.get_string(3))
			"key":
				var said := Redacted.hidden(m.get_string(3).strip_edges())
				var text := "\n".join(TextGrid.wrapped(said, wide))
				var times := PackedFloat32Array()
				var pace := minf(key_line, key_line_most / maxf(float(text.length()), 1.0))
				var tk := t
				for c in text.length():
					tk += pace * (1.0 + typist.give * (TextGrid.unit(hash([text, k]), c) * 2.0 - 1.0))
					times.append(tk)
				_step(g, ops, {"op": "type", "t": t, "region": "body", "text": text, "times": times}, t)
				t = tk + line_each
			"show":
				for row in TextGrid.wrapped(Redacted.hidden(m.get_string(3).strip_edges()), wide):
					t = _line(g, ops, String(row), t, wide, warnings)
				if reading >= 0.0:
					reading = read_of(up(g), cfg)
				else:
					drawn += _words(m.get_string(3))
			"set":
				var line := Redacted.hidden(m.get_string(3).rstrip(" "))
				var p := up(g)
				var row := find_row(p.get("body", PackedStringArray()), label_of(line))
				if row < 0:
					_warn(warnings, "set: no row begins %s on %s"
						% [label_of(line), String(p.get("name", "the glass"))])
					continue
				var old := String((p["body"] as PackedStringArray)[row])
				var lead := old.length() - old.lstrip(" ").length()
				if line.lstrip(" ").length() == line.length():
					line = old.substr(0, lead) + line
				if comes_changed:
					# the panel just come back comes back as it now stands: the row drawn with the rest of it, and read as
					# what is new on it
					var back: Dictionary = ops[came_back]
					var rows: Dictionary = back.get("set", {})
					rows[row] = line
					back["set"] = rows
					var own := _own_up(g)
					var body: PackedStringArray = own["body"]
					body[row] = line
					own["body"] = body
					reading = minf(read_least + read_word * float(_words(" ".join(PackedStringArray(rows.values())))), read_most)
					known = false
				else:
					t = _set_row(g, ops, row, old, line, t, k)
				if line.length() > wide:
					_warn(warnings, "a line wider than the panel (%d > %d): %s"
						% [line.length(), wide, line.strip_edges()])
			"select":
				var label := m.get_string(3).strip_edges()
				var body: PackedStringArray = up(g).get("body", PackedStringArray())
				var items := items_of(body)
				var to := item_of(body, items, label)
				if to < 0:
					_warn(warnings, "select: no item begins %s on %s" % [label, String(up(g).get("name", "the glass"))])
					continue
				var from := maxi(items.find(up(g).get("chosen")), 0)
				var path := PackedInt32Array([from])
				var presses := PackedFloat32Array()
				var tk := t + select_first
				while path[path.size() - 1] != to:
					path.append(path[path.size() - 1] + signi(to - from))
					presses.append(tk)
					tk += select_each * (1.0 + typist.give * (TextGrid.unit(hash([label, k]), presses.size()) * 2.0 - 1.0))
				var last := presses[presses.size() - 1] if not presses.is_empty() else t + select_first
				var opens := _next_is_panel(lines, k)
				var enter := last + select_hold if opens else -1.0
				_step(g, ops, {"op": "select", "t": t, "items": items, "path": path, "presses": presses, "enter": enter}, t)
				t = enter + answer_after if opens else last + line_each
				steps += 1
			"wait":
				var secs := m.get_string(3).strip_edges()
				if not secs.is_valid_float():
					_warn(warnings, "wait: %s is no number of seconds" % secs)
					continue
				reading = -1.0
				_step(g, ops, {"op": "wait", "t": t, "d": float(secs)}, t)
				t += clampf(float(secs), 0.0, 60.0)
			"alert":
				var said := PackedStringArray()
				for part in m.get_string(3).split("|"):
					said.append(String(part).strip_edges())
				_step(g, ops, {"op": "alert", "t": t, "lines": said}, t)
				t += alert_least + alert_word * float(_words(" ".join(said)))
			"crash":
				reading = -1.0
				drawn = 0
				t = _step(g, ops, {"op": "crash", "t": t, "text": Redacted.hidden(m.get_string(3).strip_edges())}, t) \
					+ crash_hold
			"clear":
				_step(g, ops, {"op": "clear", "t": t, "region": "body"}, t)
			_:
				t = _line(g, ops, Redacted.hidden(s), t, wide, warnings)
				if reading >= 0.0:
					reading = read_of(up(g), cfg)
				else:
					drawn += _words(s)
	var rest := t + voice_after
	var last := read_of(up(g), cfg) if reading >= 0.0 else 0.0
	return {"ops": ops, "rest": rest, "len": rest + last, "glass": g}


## Is the next line of [param lines] after [param k] (notes passed over) a panel's?
static func _next_is_panel(lines: PackedStringArray, k: int) -> bool:
	for j in range(k + 1, lines.size()):
		var s := String(lines[j]).strip_edges()
		if s.is_empty() or s == "#" or s.begins_with("# "):
			continue
		var m := _rx(LINE_KIND).search(String(lines[j]))
		return m != null and m.get_string(1) == "panel"
	return false


func _warn(warnings: PackedStringArray, what: String) -> void:
	warnings.append("%s: %s" % [block, what])


## A step added to [param ops] and played onto [param g]: returns its time.
func _step(g: Dictionary, ops: Array, op: Dictionary, t: float) -> float:
	ops.append(op)
	var after := at(g, [op], INF)
	g.merge(after, true)
	return t


## A kept panel opened again: its header at once, its body drawn down the glass (its step's `set`, the rows it comes back
## changed with). Returns when it is drawn.
func _reopen(g: Dictionary, ops: Array, id: String, t: float) -> float:
	var rows := ((g["kept"] as Dictionary)[id]["body"] as PackedStringArray).size()
	_step(g, ops, {"op": "open", "t": t, "id": id, "rows": rows}, t)
	return t + line_each * float(rows)


## A body line drawn: what comes before each `{N}` first, the rest after its pause. Returns when it is drawn.
func _line(g: Dictionary, ops: Array, raw: String, t: float, wide: int, warnings: PackedStringArray) -> float:
	var text := ""
	var segs: Array = []                  # [shown up to this column, from this many seconds into the line]
	var at := 0
	var pause := 0.0
	for m in _rx(PAUSE).search_all(raw):
		var from := text.length()
		text += raw.substr(at, m.get_start() - at)
		var held := float(m.get_string(1))
		segs.append_array(TextGrid.filled(text, from, pause, held, hash([raw, segs.size()]), _grid.get("fill", {})))
		pause += held
		at = m.get_end()
	text += raw.substr(at)
	segs.append([text.length(), pause])
	if text.length() > wide:
		_warn(warnings, "a line wider than the panel (%d > %d): %s" % [text.length(), wide, text.strip_edges()])
	_step(g, ops, {"op": "print", "t": t, "region": "body", "text": text, "segs": segs}, t)
	return t + pause + line_each


## A row changed in place ([method TextGrid.retyped]): from where the two differ to where they agree again, the old backspaced
## (from its end back) and the new typed at a `key:` line's pace. Returns when it is done.
func _set_row(g: Dictionary, ops: Array, row: int, old: String, new: String, t: float, salt: int) -> float:
	var ev := TextGrid.retyped("body", row, old, new, t, prompt_wait * 0.5, backspace, key_line, typist.give, salt)
	_step(g, ops, ev, t)
	return maxf(TextGrid.end_of(ev), t + prompt_wait * 0.5) + line_each


## The glass [param glass] [param r] seconds into [param ops] (INF: all of them). [param whole]: a redacted run being typed
## is there whole from its first key, where the censor's box goes up.
func at(glass: Dictionary, ops: Array, r: float, whole := false) -> Dictionary:
	var g := glass.duplicate()
	var joined: Callable = Redacted.is_one if whole else Callable()
	for op: Dictionary in ops:
		var t := float(op["t"])
		if t > r:
			break
		match String(op["op"]):
			"wake":
				g["awake"] = true
				g.erase("crash")
			"command":
				var text := String(op["text"])
				var n := TextGrid.typed_n(op["keys"], r, text, joined)
				g["command"] = text.substr(0, n) if r < float(op["enter"]) else ""
				g["alert"] = PackedStringArray()
				g["cursor"] = "command"
			"open":
				g["alert"] = PackedStringArray()
				g["cursor"] = "command"
				g.erase("crash")
				var id := String(op["id"])
				if op.has("def"):
					var p: Dictionary = (op["def"] as Dictionary).duplicate(true)
					if id.is_empty():
						g["oneoff"] = p
					else:
						var kept: Dictionary = (g["kept"] as Dictionary).duplicate()
						kept[id] = p
						g["kept"] = kept
					g["up"] = id
					g["drawn"] = -1
				else:
					g["up"] = id
					# the rows it comes back changed with (`{row: line}`), there as it is drawn
					if op.has("set"):
						var p := _own_up(g)
						var body: PackedStringArray = p["body"]
						for row: Variant in op["set"]:
							if int(row) < body.size():
								body[int(row)] = String(op["set"][row])
						p["body"] = body
					var rows := int(op["rows"])
					var n := clampi(int(floor((r - t) / line_each)) + 1, 0, rows) if r < INF else rows
					g["drawn"] = -1 if n >= rows else n
			"keys":
				_own_up(g)["keys"] = op["keys"]
			"print", "type", "retype", "clear":
				var p := _own_up(g)
				var body: PackedStringArray = p["body"]
				p["body"] = TextGrid.step(body, op, r, joined)
				if String(op["op"]) == "type":
					var text := String(op["text"])
					g["cursor"] = "body" if TextGrid.typed_n(op["times"], r, text, joined) < text.length() else "command"
				elif String(op["op"]) == "retype" and int(op["row"]) < body.size():
					g["cursor"] = "command"
			"select":
				var presses: PackedFloat32Array = op["presses"]
				var n := 0
				while n < presses.size() and presses[n] <= r:
					n += 1
				_own_up(g)["chosen"] = (op["items"] as Array)[(op["path"] as PackedInt32Array)[n]]
				g["alert"] = PackedStringArray()
				g["cursor"] = "command"
			"alert":
				g["alert"] = op["lines"]
			"crash":
				g["crash"] = String(op["text"])
				g["alert"] = PackedStringArray()
				g["command"] = ""
	return g


## The glass [param glass] with the first [param n] characters of a said line [param text] (wrapped, its rows on lines)
## typed under the panel up; all of it noted as the line last typed, which a strike takes away. A line naming an option on the
## panel ([method choice_row]) is typed on the command line instead and, entered, chooses that row: shown in inverse.
static func typed(glass: Dictionary, text: String, n: int) -> Dictionary:
	var choice := choice_row(glass, text)
	if choice >= 0:
		var gc := glass.duplicate()
		var pc := _own_up(gc)
		gc["cursor"] = "command"
		if n < text.length():
			gc["command"] = text.substr(0, maxi(n, 0))
		else:
			gc["command"] = ""
			var row := String((pc["body"] as PackedStringArray)[choice])
			pc["chosen"] = Vector3i(choice, row.length() - row.lstrip(" ").length(), row.rstrip(" ").length())
		return gc
	var g := glass.duplicate()
	var p := _own_up(g)
	var body: PackedStringArray = p["body"]
	var from := body.size()
	var shown := text.substr(0, clampi(n, 0, text.length()))
	if not shown.is_empty():
		body.append_array(shown.split("\n"))
	p["body"] = body
	g["cursor"] = "body"
	if n >= text.length():
		g["cursor"] = "command"
		g["last_typed"] = {"up": g["up"], "from": from, "rows": text.split("\n").size()}
	return g


## The glass [param glass] with the line last typed [param u] of the way backspaced off it (1: gone, and nothing left to
## strike).
static func struck(glass: Dictionary, u: float) -> Dictionary:
	var g := glass.duplicate()
	var last: Dictionary = g.get("last_typed", {})
	if last.is_empty() or String(last["up"]) != String(g["up"]):
		return g
	var p := _own_up(g)
	var body: PackedStringArray = p["body"]
	var from := int(last["from"])
	var rows := mini(int(last["rows"]), body.size() - from)
	if rows <= 0:
		return g
	var text := "\n".join(body.slice(from, from + rows))
	var keep := text.substr(0, int(round((1.0 - clampf(u, 0.0, 1.0)) * float(text.length()))))
	var out := body.slice(0, from)
	if not keep.is_empty():
		out.append_array(keep.split("\n"))
	out.append_array(body.slice(from + rows))
	p["body"] = out
	g["cursor"] = "body" if u < 1.0 else "command"
	if u >= 1.0:
		g["last_typed"] = {}
	return g


## How much of the glass is lit in screen [param st] (a terminal's: its lines, its inverse bar, its
## alert's box), 0 dark to 1 a panel full of text: each character's cell a quarter lit by its glyph (`lit_glyph`), the
## bar's cells three quarters by their inverse, over `lit_full` of the screen - what the screen throws on the desk.
func lit_share(st: Dictionary) -> float:
	if bool(st.get("asleep", true)):
		return 0.0
	if not String(st.get("crash", "")).is_empty():
		return 1.0
	var lit := 0.0
	for line in (st.get("lines", PackedStringArray()) as PackedStringArray):
		lit += float(String(line).replace(" ", "").length()) * lit_glyph
	var bar: Variant = st.get("bar")
	if bar is Vector2i and (bar as Vector2i).x >= 0:
		lit += float((bar as Vector2i).y - (bar as Vector2i).x) * (0.75 - lit_glyph)
	var pick: Variant = st.get("chosen")
	if pick is Vector3i and (pick as Vector3i).x >= 0:
		lit += float((pick as Vector3i).z - (pick as Vector3i).y) * (0.75 - lit_glyph)
	for line in (st.get("alert", PackedStringArray()) as PackedStringArray):
		lit += float(String(line).length() + 4) * lit_glyph
	return clampf(lit / (float(int(_grid["columns"]) * int(_grid["rows"])) * lit_full), 0.0, 1.0)


## The option a typed [param text] would name, bracketed (`[D]` for `[D]` or `d`), or "" for a line shaped like none.
static func option_label(text: String) -> String:
	var t := text.strip_edges().to_upper()
	if t.is_empty() or t.contains("\n") or t.length() > 5:
		return ""
	var label := t if t.begins_with("[") else "[%s]" % t
	return label if _rx("^\\[[^\\]\\s]{1,3}\\]$").search(label) != null else ""


## The body row of the panel up on [param glass] that a typed [param text] chooses - an option row beginning with its bracketed
## label (`[D] ALL OF THE ABOVE` for `[D]` or `D`), the last such - or -1 where it names none.
static func choice_row(glass: Dictionary, text: String) -> int:
	var label := option_label(text)
	if label.is_empty():
		return -1
	var p := up(glass)
	if p.is_empty():
		return -1
	var body: PackedStringArray = p.get("body", PackedStringArray())
	for i in range(body.size() - 1, -1, -1):
		var row := String(body[i]).strip_edges().to_upper()
		if row.begins_with(label) and row.length() > label.length():
			return i
	return -1


## The items a `select:` moves its bar over on [param body]: each row cut into cells where three or more spaces part its words,
## as `Vector3i(row, first column, last column)`, down the first cells of the rows, then down the second (a table of two
## columns read as a list).
static func items_of(body: PackedStringArray) -> Array:
	var columns: Array = []
	for row in body.size():
		var c := 0
		for m in _rx(CELL).search_all(String(body[row])):
			if columns.size() <= c:
				columns.append([])
			(columns[c] as Array).append(Vector3i(row, m.get_start(), m.get_end()))
			c += 1
	var out: Array = []
	for col: Variant in columns:
		out.append_array(col)
	return out


## The item of [param items] on [param body] that begins with [param label] followed by a space, a dot or its end; -1 for none.
static func item_of(body: PackedStringArray, items: Array, label: String) -> int:
	for i in items.size():
		var it: Vector3i = items[i]
		var cell := String(body[it.x]).substr(it.y, it.z - it.y)
		if not label.is_empty() and cell.begins_with(label) \
			and (cell.length() == label.length() or cell[label.length()] in [" ", "."]):
			return i
	return -1


## The glass [param g] as its rows: `{lines (the grid's rows, the panel set in the middle), crash (the words of a crash, the
## glass nothing else; "" for none), bar: Vector2i (row 1's columns,
## inverse), chosen: Vector3i (a chosen option's row, or the cell a `select:` bar is on, and its first and last columns,
## inverse; row -1 none), cursor: Vector2i
## (column, row), alert: PackedStringArray}`.
func rows_of(g: Dictionary, cfg: Dictionary) -> Dictionary:
	var r := _rows(g, cfg)
	return {"lines": r[0], "bar": r[1], "chosen": r[2], "cursor": r[3], "alert": r[4], "crash": r[5]}


## The awake glass [param g] as a terminal shows it : `{lines, asleep (false), cursor (shown:
## [param blink]), cursor_at, bar, chosen, alert, crash}`, each as [method rows_of] has it.
func shown(g: Dictionary, cfg: Dictionary, blink: bool) -> Dictionary:
	var r := _rows(g, cfg)
	return {"lines": r[0], "asleep": false, "cursor": blink, "cursor_at": r[3], "bar": r[1], "chosen": r[2], "alert": r[4],
		"crash": r[5]}


## Whether glass [param g] is awake.
static func awake(g: Dictionary) -> bool:
	return bool(g.get("awake", false))


## [method rows_of]'s rows in order: lines, bar, chosen, cursor, alert, crash.
func _rows(g: Dictionary, cfg: Dictionary) -> Array:
	var gr := _grid
	var wide := int(cfg.get("width", width))
	var pad := maxi(0, (int(gr["columns"]) - wide) / 2)
	var body_top := TextGrid.top(gr, "body")
	var regions := {}
	var p := up(g)
	var bar := Vector2i(-1, -1)
	var chosen := Vector3i(-1, 0, 0)
	var body_end := body_top
	var last_row := ""
	if not p.is_empty():
		regions["title"] = PackedStringArray([TextGrid.ends(String(cfg.get("title", "")), String(p["name"]), wide)])
		regions["sub"] = PackedStringArray([TextGrid.ends(String(p["left"]), String(p["right"]), wide)])
		if not String(p["name"]).is_empty() or not String(cfg.get("title", "")).is_empty():
			bar = Vector2i(pad, pad + wide)
		var body: PackedStringArray = p["body"]
		var drawn := int(g.get("drawn", -1))
		var shown := body.slice(0, drawn) if drawn >= 0 else body
		var from := TextGrid.first_shown(gr, "body", shown.size())
		regions["body"] = shown
		var pick: Variant = p.get("chosen")
		if pick is Vector3i and (pick as Vector3i).x >= from and (pick as Vector3i).x < shown.size():
			chosen = Vector3i(body_top + (pick as Vector3i).x - from, pad + (pick as Vector3i).y, pad + (pick as Vector3i).z)
		body_end = body_top + shown.size() - from
		last_row = String(shown[shown.size() - 1]) if not shown.is_empty() else ""
		regions["keys"] = PackedStringArray([TextGrid.spread(_labels(p["keys"] as Array), wide)])
	regions["command"] = PackedStringArray([prompt + String(g.get("command", ""))])
	var lines := TextGrid.lines(gr, regions, pad)
	var cursor := Vector2i(pad + prompt.length() + String(g.get("command", "")).length(), TextGrid.top(gr, "command"))
	if String(g.get("cursor", "command")) == "body":
		cursor = Vector2i(pad + last_row.length(), maxi(body_end - 1, body_top))
	return [lines, bar, chosen, cursor, g.get("alert", PackedStringArray()), String(g.get("crash", ""))]


## How long the operator reads panel [param p] before going on: `read_least` and `read_word` a word on it,
## at most `read_most`.
func read_of(p: Dictionary, cfg: Dictionary) -> float:
	if p.is_empty():
		return read_least
	return minf(read_least + read_word * float(words_on(p, cfg)), read_most)


## The words on panel [param p]: its header and body (a run of dots is no word).
static func words_on(p: Dictionary, cfg: Dictionary) -> int:
	var text := " ".join([String(cfg.get("title", "")), String(p.get("name", "")), String(p.get("left", "")),
		String(p.get("right", ""))])
	return _words(text + " " + " ".join(p.get("body", PackedStringArray())))


static func _words(text: String) -> int:
	var n := 0
	for m in _rx("\\S+").search_all(text):
		if _rx("[A-Za-z0-9]").search(m.get_string()) != null:
			n += 1
	return n


## Where a command [param typed] goes on glass [param g] with no panel written after it: a kept panel's id, "" for nowhere.
## `open ID`; else its first word as a key of the panel up, then of the frontmatter (a series `id-*` takes the second word,
## or 1).
static func _resolve(typed: String, g: Dictionary, cfg: Dictionary) -> String:
	var words := typed.strip_edges().to_lower()
	if words.begins_with("open "):
		return words.substr(5).strip_edges()
	var head := words.get_slice(" ", 0)
	var arg := words.get_slice(" ", 1).strip_edges() if words.contains(" ") else ""
	for key: Dictionary in up(g).get("keys", []):
		if String(key["key"]).to_lower() == head and not String(key["to"]).is_empty():
			return String(key["to"])
	var keys: Dictionary = cfg.get("keys", {})
	if keys.has(head):
		var to := String(keys[head])
		if to.ends_with("*"):
			to = to.trim_suffix("*") + (arg if not arg.is_empty() else "1")
		return to
	return ""


## A `keys:` line's keys: `[{key, label, to}]` - each part's first word the key, the rest its label, `> id` what it opens.
static func keys_of(line: String) -> Array:
	var out: Array = []
	for part in line.split(",", false):
		var s := String(part).strip_edges()
		var to := ""
		if s.contains(">"):
			to = s.get_slice(">", 1).strip_edges().to_lower()
			s = s.get_slice(">", 0).strip_edges()
		if s.is_empty():
			continue
		out.append({"key": s.get_slice(" ", 0), "label": s, "to": to})
	return out


static func _labels(keys: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for k: Variant in keys:
		out.append(String((k as Dictionary)["label"]))
	return out


func _fits(left: String, right: String, wide: int, warnings: PackedStringArray, spec: String) -> void:
	if left.length() + right.length() + (1 if not left.is_empty() and not right.is_empty() else 0) > wide:
		_warn(warnings, "a header wider than the panel: %s" % spec)


## A `set:` line's label: what comes before its first run of dots (or two spaces), trimmed.
static func label_of(line: String) -> String:
	var s := line.strip_edges()
	var m := _rx(" ?\\.{2,}|  ").search(s)
	return s.substr(0, m.get_start()).strip_edges() if m != null else s


## The row of [param body] that begins (past its indent) with [param label] followed by a space or a dot; -1 for none.
static func find_row(body: PackedStringArray, label: String) -> int:
	if label.is_empty():
		return -1
	for k in body.size():
		var row := String(body[k]).lstrip(" ")
		if row.begins_with(label) and (row.length() == label.length() or row[label.length()] in [" ", "."]):
			return k
	return -1
