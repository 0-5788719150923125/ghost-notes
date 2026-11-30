extends FormatPart
class_name TerminalPart

## TerminalPart - a terminal's glass over show time (next/formats_as_data.md): one program on a fixed screen ([TerminalProgram]),
## dark until a block wakes it, then the glass the last act at it began from played to the moment - a `session`'s steps, a `type`
## typed as far as its keys (each act's keys' moments, the plan's `chars`), a `strike` backspacing it, `sleep` darkening it - the
## cursor blinking while it is awake. The format hands it the program's settings ([method configure]: title, width, keys) and its
## colors ([method set_ink]); it draws its own glass ([method texture]), says where its redacted words lie ([method redactions])
## and plays its keys' sounds ([method sounds]).
##
## Test: tests/dispatch/dispatch_check.gd (the Dispatch desk's terminal), tests/dispatch/dispatch_redact_check.gd (its glass).

## The glass (px), its type's face and size (px), its line (px), where its first line and first column are.
const SIZE := Vector2i(1120, 840)
const FACE := "res://fonts/cards/CourierPrime-Bold.ttf"
const FONT := 22
const LINE := 33.0
const MARGIN := Vector2(78.0, 70.0)
## A crash's glass: its ground the text's color at this share (the screen's glow and gain bring it up to the color, where a full
## one blows out to white and floods the letters), and its words this many times the type's size.
const CRASH_GROUND := 0.5
const CRASH_FONT := 2
## The cursor's blink: on this long, off as long (seconds).
const BLINK := 0.53
## Its text and its dark until [method set_ink] says otherwise.
const INK := Color(0.4315, 1.0, 0.5059)
const DARK := Color(0.0056, 0.016, 0.0074)

var _cfg := {}
var _ink := INK
var _dark := DARK
var _font: Font
var _vp: SubViewport
var _face: _Glass
var _key := Vector2(NAN, NAN)    # the moment [method terminal_at] last worked out, and whether whole...
var _at := {}                    # ...and what it was


func mount(_st: SubViewport) -> void:
	_font = load(FACE)
	_vp = SubViewport.new()
	_vp.size = SIZE
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vp)
	_face = _Glass.new(self)
	_vp.add_child(_face)


## Its glass (null before it is mounted).
func texture() -> Texture2D:
	return _vp.get_texture() if _vp != null else null


## The program's settings ([method TerminalProgram.config_of]: its title, width and keys).
func configure(cfg: Dictionary) -> void:
	_cfg = cfg
	forget()


## Its text drawn in [param ink] on [param dark] from here: drawn again where either changed.
func set_ink(ink: Color, dark: Color) -> void:
	if ink == _ink and dark == _dark:
		return
	_ink = ink
	_dark = dark
	_redraw()


## What it last worked out let go: the acts were placed again.
func forget() -> void:
	_key = Vector2(NAN, NAN)


## The glass at [param t]: `{lines, asleep, cursor, cursor_at, bar, chosen, alert, crash}` from the format's acts ([method
## Format.act_plan]). [param whole]: a redacted run being typed is there whole from its first key.
func terminal_at(t: float, whole := false) -> Dictionary:
	var key := Vector2(t, 1.0 if whole else 0.0)
	if key == _key:
		return _at
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	var chars: Dictionary = plan.get("chars", {})
	var g := {}
	var asleep := true
	for i in range(acts.size() - 1, -1, -1):
		var a: Dictionary = acts[i]
		var t0 := t0s[i]
		if t0 > t or t0 == INF:
			continue
		match String(a["kind"]):
			"session":
				g = TerminalProgram.at(a["glass"], a["ops"], (t - t0) * sps[i], whole)
			"type":
				var times: PackedFloat32Array = chars.get(i, PackedFloat32Array())
				var text := String(a["text"])
				var n := 0
				while n < times.size() and times[n] <= t:
					n += 1
				while whole and n > 0 and n < text.length() and TerminalProgram.is_redacted(text.unicode_at(n - 1)) \
						and TerminalProgram.is_redacted(text.unicode_at(n)):
					n += 1
				g = TerminalProgram.typed(a["glass"], text, n)
				g["awake"] = true
			"strike":
				var from := t0 + float(a["decide"]) / sps[i]
				var end := t0 + float(a["len"]) / sps[i]
				g = TerminalProgram.struck(a["glass"], clampf((t - from) / maxf(end - from, 0.01), 0.0, 1.0))
			"sleep":
				g = a["glass"]
				if t >= t0 + 0.6:
					g = g.duplicate()
					g["awake"] = false
			_:
				continue
		asleep = not bool(g.get("awake", false))
		break
	var out := {"lines": PackedStringArray(), "asleep": asleep, "cursor": false}
	if not asleep:
		var rows := TerminalProgram.rows_of(g, _cfg)
		out = {"lines": rows["lines"], "asleep": false, "cursor": fposmod(t, BLINK * 2.0) < BLINK, "cursor_at": rows["cursor"],
			"bar": rows["bar"], "chosen": rows["chosen"], "alert": rows["alert"], "crash": rows["crash"]}
	_key = key
	_at = out
	return out


## Its glass drawn as [param st] ([method terminal_at]) has it, only when that changed.
func show(st: Dictionary) -> void:
	if _face == null or st == _face.state:
		return
	_face.state = st
	_redraw()


func _redraw() -> void:
	if _face != null:
		_face.queue_redraw()
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## What it is heard doing, as sounds of the format's plan at [param at] (where its keyboard is): the tube waking, each key, space
## and enter of a session's commands, lines, changed rows and picks, of a typed line as its keys are struck and of a strike
## backspacing it, and the tube going down to sleep. (An alert's beep is the format's.)
func sounds(at: Vector3) -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	var chars: Dictionary = plan.get("chars", {})
	var out: Array = []
	for i in acts.size():
		var a: Dictionary = acts[i]
		var t := t0s[i]
		if t == INF:
			continue
		var sp := sps[i]
		match String(a["kind"]):
			"session":
				for o in a["ops"]:
					var op: Dictionary = o
					match String(op["op"]):
						"wake":
							out.append({"t": t + float(op["t"]) / sp, "what": "crt", "at": at})
						"command":
							var typed := String(op["text"])
							var keys: PackedFloat32Array = op["keys"]
							for c in keys.size():
								out.append({"t": t + keys[c] / sp, "what": "space" if typed[c] == " " else "key", "at": at})
							out.append({"t": t + float(op["enter"]) / sp, "what": "enter", "at": at})
						"key":
							var text := String(op["text"])
							var times: PackedFloat32Array = op["times"]
							for c in times.size():
								out.append({"t": t + times[c] / sp, "what": "key" if text[c] != " " else "space", "at": at})
						"set":
							for k in op["back"]:
								out.append({"t": t + float(k) / sp, "what": "key", "at": at})
							for k in op["keys"]:
								out.append({"t": t + float(k) / sp, "what": "key", "at": at})
						"select":
							for k in op["presses"]:
								out.append({"t": t + float(k) / sp, "what": "key", "at": at})
							if float(op["enter"]) >= 0.0:
								out.append({"t": t + float(op["enter"]) / sp, "what": "enter", "at": at})
			"type":
				var times: PackedFloat32Array = chars.get(i, PackedFloat32Array())
				var text := String(a["text"])
				for c in times.size():
					if times[c] == INF:
						break
					var ch := text[c]
					out.append({"t": times[c], "what": "space" if ch == " " else ("enter" if ch == "\n" else "key"), "at": at})
			"strike":
				var decide := float(a["decide"]) / sp
				var block: Dictionary = acts[int(a["block"])]
				var n := String(block["text"]).length()
				var back := t + float(a["len"]) / sp - (t + decide)
				for c in mini(n, 160):
					out.append({"t": t + decide + back * float(c) / float(maxi(n, 1)), "what": "key", "at": at})
			"sleep":
				out.append({"t": t + 0.1, "what": "crt", "at": at})
	return out


## Where the redacted words lie on the terminal's [param lines] (its lines from the top, as [method terminal_at] has
## them): `{rect, key}` for each run - its rect (px) from the run's first letter to past its last, a line high about
## the letters' middle; its key, its words and column, the same however it scrolls.
func redactions(lines: PackedStringArray) -> Array:
	var out: Array = []
	for k in lines.size():
		var drawn := TerminalProgram.unredacted(String(lines[k]))
		var text := String(drawn["text"])
		var mid := MARGIN.y + LINE * float(k) - float(FONT) * 0.32
		for sp in drawn["spans"]:
			var run: Vector2i = sp
			var x0 := MARGIN.x + _advance(text.substr(0, run.x))
			var x1 := MARGIN.x + _advance(text.substr(0, run.y))
			out.append({"rect": Rect2(x0, mid - LINE * 0.5, x1 - x0, LINE),
				"key": hash([text.substr(run.x, run.y - run.x), run.x]), "line": LINE, "size": Vector2(SIZE)})
	return out


func _advance(text: String) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x if not text.is_empty() else 0.0


## The terminal ([method TerminalProgram.rows_of]): its rows from the top (redacted words as themselves; [CensorPart]
## hides them over the picture), the title row in inverse across the panel (`bar`, its columns), a chosen option's row in inverse
## across its words (`chosen`: row, first and last column), a block cursor at
## `cursor_at` (column, row) when `cursor` is on, and an `alert` boxed over the middle of the panel; dark when asleep. A
## crash is the glass in the screen's color edge to edge, its words in black at the middle, a line each part of them.
func _draw(c: CanvasItem, st: Dictionary) -> void:
	var size := Vector2(SIZE)
	c.draw_rect(Rect2(Vector2.ZERO, size), _dark)
	if bool(st.get("asleep", true)):
		return
	var crash := String(st.get("crash", ""))
	if not crash.is_empty():
		c.draw_rect(Rect2(Vector2.ZERO, size),
			Color(_ink.r * CRASH_GROUND, _ink.g * CRASH_GROUND, _ink.b * CRASH_GROUND))
		var big := FONT * CRASH_FONT
		var parts := TerminalProgram.wrapped(String(TerminalProgram.unredacted(crash)["text"]), TerminalProgram.COLUMNS
			/ CRASH_FONT - 6)
		var step := LINE * float(CRASH_FONT)
		var top := size.y * 0.5 - step * (float(parts.size()) * 0.5 - 0.75)
		for k in parts.size():
			c.draw_string(_font, Vector2(0.0, top + step * float(k)), String(parts[k]), HORIZONTAL_ALIGNMENT_CENTER, size.x, big,
				Color.BLACK)
		return
	var lines: PackedStringArray = st.get("lines", PackedStringArray())
	var cw := _font.get_string_size("M", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x
	var bar: Vector2i = st.get("bar", Vector2i(-1, -1))
	var pick: Vector3i = st.get("chosen", Vector3i(-1, 0, 0))
	for k in lines.size():
		var y := MARGIN.y + LINE * float(k)
		var text := String(TerminalProgram.unredacted(String(lines[k]))["text"])
		var span := Vector2i(bar.x, bar.y) if k == 0 and bar.x >= 0 \
			else (Vector2i(pick.y, pick.z) if k == pick.x else Vector2i(-1, -1))
		if span.x < 0:
			c.draw_string(_font, Vector2(MARGIN.x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT, _ink)
			continue
		# only the cells inside the bar are dark; the rest of the row keeps its ink
		var x0 := MARGIN.x + _advance(text.substr(0, span.x)) - 4.0
		var x1 := MARGIN.x + _advance(text.substr(0, span.y)) + 4.0
		c.draw_rect(Rect2(x0, y - LINE * 0.74, x1 - x0, LINE * 0.98), _ink)
		var parts := [[0, span.x, _ink], [span.x, span.y, _dark], [span.y, text.length(), _ink]]
		for part in parts:
			var a: int = part[0]
			var b: int = part[1]
			if b <= a:
				continue
			c.draw_string(_font, Vector2(MARGIN.x + _advance(text.substr(0, a)), y), text.substr(a, b - a),
				HORIZONTAL_ALIGNMENT_LEFT, -1, FONT, part[2])
	if bool(st.get("cursor", false)):
		var at: Vector2i = st.get("cursor_at", Vector2i(0, maxi(lines.size() - 1, 0)))
		var cy := MARGIN.y + LINE * float(at.y)
		c.draw_rect(Rect2(MARGIN.x + cw * float(at.x) + 2.0, cy - float(FONT) * 0.78, cw * 0.9, float(FONT)
			* 0.95), _ink)
	var alert: PackedStringArray = st.get("alert", PackedStringArray())
	if not alert.is_empty():
		var wide := 0
		for l in alert:
			wide = maxi(wide, String(l).length())
		var cols := float(wide + 6)
		var mid_col := float(TerminalProgram.COLUMNS) * 0.5
		var top_row := float(TerminalProgram.BODY_TOP + TerminalProgram.BODY_ROWS / 2) - float(alert.size() + 2) * 0.5
		var box := Rect2(MARGIN.x + cw * (mid_col - cols * 0.5), MARGIN.y + LINE * (top_row - 0.74),
			cw * cols, LINE * float(alert.size() + 2))
		c.draw_rect(box, _dark)
		c.draw_rect(box, _ink, false, 3.0)
		c.draw_rect(box.grow(-7.0), _ink, false, 1.5)
		for k in alert.size():
			var l := String(alert[k])
			var x := MARGIN.x + cw * (mid_col - float(l.length()) * 0.5)
			c.draw_string(_font, Vector2(x, MARGIN.y + LINE * (top_row + 1.0 + float(k))), l, HORIZONTAL_ALIGNMENT_LEFT,
				-1, FONT, _ink)


## Its glass, drawn by the terminal.
class _Glass extends Node2D:
	var terminal: TerminalPart
	var state := {}

	func _init(t: TerminalPart) -> void:
		terminal = t

	func _draw() -> void:
		terminal._draw(self, state)
