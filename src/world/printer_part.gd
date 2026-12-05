extends FormatPart
class_name PrinterPart

## PrinterPart - a dot-matrix printer over show time (next/formats_as_data.md): each `print` act's `lines` printed a character at
## a time as the head goes across and back, the paper fed a line at a time and once more when a print is done. The format asks it
## where the head is and what is on the paper ([method state_at]), feeds its set's paper that far and hands back how far it came
## out ([method show]); it draws the paper's printed side ([method texture]): continuous paper with sprocket holes and a
## perforation every panel.
##
## Test: tests/dispatch/dispatch_check.gd (the Dispatch desk's printer).

const FIELDS := {
	"role": {"label": "Role", "type": "text", "default": "printer",
		"blurb": "What its thing plays in the set: where it is heard from ([method Format.where])."},
}
## A print: the beat before the head moves, each line's seconds, and the feed after the last (seconds at speed 1).
const LEAD := 0.5
const LINE := 0.42
const FEED := 0.8
## The share of a line's seconds the head takes going across; the rest feeds the paper a line.
const ACROSS := 0.82
## The paper's printed side (px), a printed line's height on it, and the lines a panel holds between perforations.
const PAPER_SIZE := Vector2i(768, 3584)
const PAPER_LINE := 15.0
const PAPER_FOLD := 38
const PRINT_FACE := "res://fonts/cards/CourierPrime-Bold.ttf"

var _vp: SubViewport
var _face: _Paper
var _font: Font


func mount(_st: SubViewport) -> void:
	_font = load(PRINT_FACE)
	_vp = SubViewport.new()
	_vp.size = PAPER_SIZE
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vp)
	_face = _Paper.new(self)
	_vp.add_child(_face)


## The paper's printed side (null before it is mounted).
func texture() -> Texture2D:
	return _vp.get_texture() if _vp != null else null


## The printer at [param t] from the format's acts ([method Format.act_plan]): `{lines, partial, feed, head}` - every print's
## lines so far, the line printing as far as the head has gone (every other line printed going back), how far into feeding the
## next line (0-1), and where the head is across (-0.5 to 0.5).
func state_at(t: float) -> Dictionary:
	var st := _state_of(t)
	return {"lines": st.lines, "partial": st.partial, "feed": st.feed, "head": st.head}


## The printer at a moment ([method state_at]), typed.
class State:
	var lines := PackedStringArray()
	var partial := ""
	var feed := 0.0
	var head := 0.0


## [method state_at] typed ([State]), the acts as a frame reads them ([method _index]).
func _state_of(t: float) -> State:
	var plan := format.held_plan() if format != null else Format.ActPlan.new()
	if _acts_changed(plan.acts):
		_index(plan.acts)
	var t0 := plan.t0
	var sp := plan.sp
	var lines := PackedStringArray()
	var partial := ""
	var feed := 0.0
	var head := 0.0
	for i in _ix_n:
		if not _ix_print[i] or t0[i] > t or t0[i] == INF:
			continue
		var pl: PackedStringArray = _ix_lines[i]
		var u := (t - t0[i]) * sp[i] - LEAD
		var past := u - float(pl.size()) * LINE
		if past >= 0.0:
			lines.append_array(pl)
			if past >= FEED:
				lines.append("")
			else:
				feed = past / FEED
			continue
		var k := int(floor(maxf(u, 0.0) / LINE))
		var w := fposmod(maxf(u, 0.0), LINE) / LINE
		for j in mini(k, pl.size()):
			lines.append(pl[j])
		if u >= 0.0 and k < pl.size():
			var across := clampf(w / ACROSS, 0.0, 1.0)
			var line := String(pl[k])
			partial = line.substr(0, int(across * float(line.length()))) if k % 2 == 0 \
				else line.substr(line.length() - int(across * float(line.length())))
			if k % 2 == 1:
				partial = " ".repeat(line.length() - partial.length()) + partial
			head = (across if k % 2 == 0 else 1.0 - across) - 0.5
			feed = clampf((w - ACROSS) / (1.0 - ACROSS), 0.0, 1.0)
	var st := State.new()
	st.lines = lines
	st.partial = partial
	st.feed = snappedf(feed, 0.05)
	st.head = head
	return st


## The acts as a frame reads them: whether each prints, and its lines.
var _ix_of: Variant = null
var _ix_n := 0
var _ix_print := PackedByteArray()
var _ix_lines: Array = []


func _acts_changed(acts: Array) -> bool:
	return not is_same(acts, _ix_of) or acts.size() != _ix_n


func _index(acts: Array) -> void:
	_ix_of = acts
	_ix_n = acts.size()
	_ix_print.resize(_ix_n)
	_ix_lines.resize(_ix_n)
	for i in _ix_n:
		var a: Dictionary = acts[i]
		var printing := String(a["kind"]) == "print"
		_ix_print[i] = 1 if printing else 0
		_ix_lines[i] = a["lines"] if printing else PackedStringArray()


## The paper drawn as [param st] ([method state_at]) has it, [param fed] lines of it come out of the slot, only when that changed.
func show(st: Dictionary, fed: float) -> void:
	var s := State.new()
	s.lines = st["lines"]
	s.partial = st["partial"]
	s.feed = st["feed"]
	_show(s, fed)


func _show(st: State, fed: float) -> void:
	if _face == null:
		return
	var now := {"lines": st.lines, "partial": st.partial, "feed": st.feed, "fed": fed}
	if now == _face.state:
		return
	_face.state = now
	_face.queue_redraw()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## The paper as it lies from the slot (the picture's foot) back along itself: continuous paper, sprocket holes down both edges and
## a perforation every panel ([constant PAPER_FOLD] lines), each where `fed` lines of feeding have brought it; the lines printed,
## the newest nearest the slot, each older line further along as the paper fed.
func _draw_paper(c: CanvasItem, st: Dictionary) -> void:
	var size := Vector2(PAPER_SIZE)
	c.draw_rect(Rect2(Vector2.ZERO, size), Color(0.93, 0.92, 0.87))
	var shift := float(st.get("feed", 0.0)) * PAPER_LINE
	var fed := float(st.get("fed", 0.0)) * PAPER_LINE
	var fold := PAPER_LINE * float(PAPER_FOLD)
	var hole := fold / 22.0
	var y := size.y - fposmod(fed, hole)
	while y > 8.0:
		for x: Variant in [16.0, size.x - 16.0]:
			c.draw_circle(Vector2(x, y), 5.5, Color(0.18, 0.17, 0.15))
		y -= hole
	c.draw_line(Vector2(32, 0), Vector2(32, size.y), Color(0.75, 0.74, 0.7), 1.0)
	c.draw_line(Vector2(size.x - 32, 0), Vector2(size.x - 32, size.y), Color(0.75, 0.74, 0.7), 1.0)
	var fy := size.y - fposmod(fed, fold)
	while fy > 0.0:
		c.draw_dashed_line(Vector2(0, fy), Vector2(size.x, fy), Color(0.7, 0.69, 0.65), 1.0, 4.0)
		fy -= fold
	var lines: PackedStringArray = st.get("lines", PackedStringArray())
	var ink := Color(0.12, 0.13, 0.2, 0.88)
	var partial := String(st.get("partial", ""))
	var yy := size.y - 10.0 - shift
	if not partial.is_empty():
		c.draw_string(_font, Vector2(44, yy), partial, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)
	for k in range(lines.size() - 1, -1, -1):
		yy -= PAPER_LINE
		if yy < 24.0:
			break
		c.draw_string(_font, Vector2(44, yy), String(lines[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)


## The paper, drawn by the printer.
class _Paper extends Node2D:
	var printer: PrinterPart
	var state := {}

	func _init(p: PrinterPart) -> void:
		printer = p

	func _draw() -> void:
		printer._draw_paper(self, state)


## What it is heard doing: each print's head screeching across and its paper fed, from where its thing stands - its own
## timing with it (`lead`, `line`, `feed`), which its recipe reads (data/sounds/dispatch.json).
func sounds() -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sp: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	var at := format.where(String(setting("role"))) if format != null else Vector3.ZERO
	var out: Array = []
	for i in acts.size():
		var a: Dictionary = acts[i]
		if String(a["kind"]) == "print" and t0[i] < INF:
			out.append({"t": t0[i], "t1": t0[i] + float(a["len"]) / sp[i], "kind": "print",
				"lines": (a["lines"] as PackedStringArray).size(), "lead": LEAD, "line": LINE, "feed": FEED,
				"at": at})
	return out


## When the eye turns to the printer for act [param i] ([method Format.part_looks]): while it prints, and a beat.
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	if i >= acts.size() or t0s[i] == INF:
		return []
	var a: Dictionary = acts[i]
	var t := t0s[i]
	var e := t + float(a["len"]) / sps[i]
	return [{"t0": t, "t1": e + 0.8, "spot": spot.call(String(setting("role")), 0.0)}] if String(a["kind"]) == "print" else []


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"print": "mark_print"}
## The printer's paper is this many characters across.
const PRINT_COLUMNS := 80
## The printer's least and most seconds (its lead, lines and feed are its own, [PrinterPart]).
const PRINT_LEAST := 2.4
const PRINT_MOST := 9.0
## [param text] with every redacted character as an X: what the printer prints of it.
static func plain(text: String) -> String:
	var out := ""
	for i in text.length():
		out += "X" if TerminalProgram.is_redacted(text.unicode_at(i)) else text[i]
	return out
## A typed block as the printer prints it: its lines, each cut to the paper's width.
static func printed_lines(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line in text.split("\n"):
		var s := String(line)
		if s.is_empty():
			out.append("")
		while not s.is_empty():
			out.append(s.substr(0, PRINT_COLUMNS))
			s = s.substr(PRINT_COLUMNS)
	return out


## The `print` mark ([ScriptWalk]).
static func mark_print(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	var text := PackedStringArray()
	for k: Variant in c.of("terminal").get(&"typed"):
		var a: Dictionary = c.actions[int(k)]
		if not bool(a.get("struck", false)):
			text.append(String(a["text"]))
	c.of("terminal").set(&"typed", [])
	if text.is_empty():
		text.append(plain("\n".join(TerminalProgram.up(c.of("terminal").get(&"glass")).get("body", PackedStringArray()))))
	var lines := printed_lines("\n\n".join(text))
	var secs := clampf(PrinterPart.LEAD + PrinterPart.LINE * float(lines.size()) + PrinterPart.FEED,
		PRINT_LEAST, PRINT_MOST)
	c.act(at, {"kind": "print", "lines": lines}, secs, secs)


# --- on the desk ([method stood]) -----------------------------------------------------------------------------------------------

var _feed_paper := Callable()   # the set's paper fed out (m) -> how far it is out ([method stood])
var _sheet := Vector2.ZERO      # a sheet's size (m)
var _st_t := NAN                # the state last asked, and when
var _st: State = null


## The paper the set made: fed out by its `feed_paper`, its printed side dressed in this part's picture by its `wear_print`.
func stood(on: Dictionary) -> void:
	var made: Dictionary = on.get("generated", {})
	_feed_paper = made.get("feed_paper", Callable())
	_sheet = made.get("sheet", Vector2.ZERO)
	var pm := StandardMaterial3D.new()
	pm.albedo_texture = texture()
	pm.roughness = 0.9
	var wear: Callable = made.get("wear_print", Callable())
	if wear.is_valid():
		wear.call(pm)


func _state(t: float) -> State:
	if t != _st_t:
		_st_t = t
		_st = _state_of(t)
	return _st


## What the printer's head feeds its rig at [param t] (`printer`: `head`).
func feeds(t: float) -> Dictionary:
	return {String(setting("role")): {"head": _state(t).head}} if _feed_paper.is_valid() else {}


## The paper at [param t]: fed out as far as it is printed, the picture drawn as far as it is out.
func pose(t: float) -> void:
	if not _feed_paper.is_valid():
		return
	var st := _state(t)
	var line := _sheet.y / float(PAPER_FOLD)
	var fed := float(_feed_paper.call((float(st.lines.size()) + st.feed) * line))
	_show(st, fed / line)

## What act [param a] turns the eye to (a spot's key), "" for one not its own: the printer, for what it prints.
func look_key(a: Dictionary) -> String:
	return "printer" if String(a["kind"]) == "print" else ""
