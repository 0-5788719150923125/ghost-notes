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

const FIELDS := {
	"screen": {"label": "Screen", "type": "text", "default": "terminal",
		"blurb": "The thing whose face `screen` is the terminal's glass."},
	"glass_word": {"label": "Read a word", "type": "number", "default": 0.3,
		"blurb": "Seconds the eye stays on the glass for each word on the panel left up."},
	"glass_least": {"label": "Read least", "type": "number", "default": 6.0,
		"blurb": "The least the eye stays to read the glass after a block or a line (seconds)."},
	"glass_most": {"label": "Read most", "type": "number", "default": 16.0,
		"blurb": "The most it stays to read the glass (seconds), before the sentence the voice is in."},
	"glass_sentence": {"label": "Sentence's end", "type": "number", "default": 6.0,
		"blurb": "It stays on to the end of the sentence the voice is in if that ends within this long (seconds)."},
	"role": {"label": "Role", "type": "text", "default": "keyboard",
		"blurb": "What its keyboard plays in the set: where its keys are heard from ([method Format.where])."},
}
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
	_ix_of = null


## The acts as a frame reads them ([method _index]): what each puts on the glass, typed, made again when the acts are another
## list or a longer one.
enum Act { NONE, SESSION, TYPE, STRIKE, SLEEP }
var _ix_of: Variant = null                         # the acts indexed, and how many there were
var _ix_n := -1
var _ix_kind := PackedByteArray()
var _ix_glass: Array[Dictionary] = []
var _ix_ops: Array[Array] = []
var _ix_text := PackedStringArray()
var _ix_decide := PackedFloat32Array()
var _ix_len := PackedFloat32Array()


func _acts_changed(acts: Array) -> bool:
	return not is_same(acts, _ix_of) or acts.size() != _ix_n


## Each act's kind, glass, session steps, typed text and strike's moments, typed.
func _index(acts: Array) -> void:
	_ix_of = acts
	_ix_n = acts.size()
	_ix_kind.resize(_ix_n)
	_ix_glass.resize(_ix_n)
	_ix_ops.resize(_ix_n)
	_ix_text.resize(_ix_n)
	_ix_decide.resize(_ix_n)
	_ix_len.resize(_ix_n)
	for i in _ix_n:
		var a: Dictionary = acts[i]
		var kind := Act.NONE
		match String(a["kind"]):
			"session": kind = Act.SESSION
			"type": kind = Act.TYPE
			"strike": kind = Act.STRIKE
			"sleep": kind = Act.SLEEP
		_ix_kind[i] = kind
		_ix_glass[i] = a["glass"] if kind != Act.NONE else {}
		_ix_ops[i] = a["ops"] if kind == Act.SESSION else []
		_ix_text[i] = String(a["text"]) if kind == Act.TYPE else ""
		_ix_decide[i] = float(a["decide"]) if kind == Act.STRIKE else 0.0
		_ix_len[i] = float(a["len"]) if kind == Act.STRIKE else 0.0


## The glass at [param t]: `{lines, asleep, cursor, cursor_at, bar, chosen, alert, crash}` from the format's acts ([method
## Format.held_plan]). [param whole]: a redacted run being typed is there whole from its first key.
func terminal_at(t: float, whole := false) -> Dictionary:
	var key := Vector2(t, 1.0 if whole else 0.0)
	if key == _key:
		return _at
	var plan := format.held_plan() if format != null else Format.ActPlan.new()
	var acts := plan.acts
	if _acts_changed(acts):
		_index(acts)
	var t0s := plan.t0
	var sps := plan.sp
	var chars := plan.chars
	var g := {}
	var asleep := true
	for i in range(_ix_n - 1, -1, -1):
		var t0 := t0s[i]
		if t0 > t or t0 == INF:
			continue
		match _ix_kind[i]:
			Act.SESSION:
				g = TerminalProgram.at(_ix_glass[i], _ix_ops[i], (t - t0) * sps[i], whole)
			Act.TYPE:
				var times: PackedFloat32Array = chars.get(i, PackedFloat32Array())
				var text := _ix_text[i]
				var n := 0
				while n < times.size() and times[n] <= t:
					n += 1
				while whole and n > 0 and n < text.length() and TerminalProgram.is_redacted(text.unicode_at(n - 1)) \
						and TerminalProgram.is_redacted(text.unicode_at(n)):
					n += 1
				g = TerminalProgram.typed(_ix_glass[i], text, n)
				g["awake"] = true
			Act.STRIKE:
				var from := t0 + _ix_decide[i] / sps[i]
				var end := t0 + _ix_len[i] / sps[i]
				g = TerminalProgram.struck(_ix_glass[i], clampf((t - from) / maxf(end - from, 0.01), 0.0, 1.0))
			Act.SLEEP:
				g = _ix_glass[i]
				if t >= t0 + 0.6:
					g = g.duplicate()
					g["awake"] = false
			_:
				continue
		asleep = not TerminalProgram.awake(g)
		break
	var out := {"lines": PackedStringArray(), "asleep": asleep, "cursor": false}
	if not asleep:
		out = TerminalProgram.shown(g, _cfg, fposmod(t, BLINK * 2.0) < BLINK)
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


## What it is heard doing, as sounds of the format's plan where its thing stands: the tube waking, each key, space
## and enter of a session's commands, lines, changed rows and picks, of a typed line as its keys are struck and of a strike
## backspacing it, the tube going down to sleep, and its bell (a `bell` act's, an alert's).
func sounds() -> Array:
	var at := format.where(String(setting("role"))) if format != null else Vector3.ZERO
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
				for o: Variant in a["ops"]:
					var op: Dictionary = o
					match String(op["op"]):
						"wake":
							out.append({"t": t + float(op["t"]) / sp, "what": "crt", "at": at})
						"alert":
							out.append({"t": t + float(op["t"]) / sp, "kind": "bell", "at": at})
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
							for k: Variant in op["back"]:
								out.append({"t": t + float(k) / sp, "what": "key", "at": at})
							for k: Variant in op["keys"]:
								out.append({"t": t + float(k) / sp, "what": "key", "at": at})
						"select":
							for k: Variant in op["presses"]:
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
			"bell":
				out.append({"t": bell_at(i), "kind": "bell", "at": at})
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
		for sp: Variant in drawn["spans"]:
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
		for part: Variant in parts:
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


## When the eye turns to the terminal for act [param i] ([method Format.part_looks]): a block's steps and a said line typed, held
## while the glass is read and on to the end of the sentence the voice is in, then staying on the panel left up however long the
## voice goes on about it (never pulled back to the whole view for nothing); a strike, sleep.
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
	var at: Dictionary = spot.call("terminal", 0.0)
	match String(a["kind"]):
		"session":
			return [{"t0": t, "t1": e + 1.5, "hold": _glass_hold(i, t + float(a["rest"]) / sps[i]), "linger": INF, "spot": at}]
		"type":
			var last := int(a["to"]) - 1
			var done := _said_end(last) if last >= int(a["from"]) else t + 2.0
			done = done if done < INF else t + 30.0
			return [{"t0": t, "t1": done + 2.5, "hold": _glass_hold(i, done), "linger": INF, "spot": at}]
		"strike", "sleep":
			return [{"t0": t, "t1": e + 1.0, "spot": at}]
		"bell":
			return [{"t0": t, "t1": bell_at(i) + 1.5, "spot": at}]
	return []


## Until when the eye stays on the glass for act [param i], its steps or its typing done at [param done]: the glass read
## (`glass_word` a word on the panel it leaves up, `glass_least` to `glass_most`), then on to the end of the sentence being said
## if that ends within `glass_sentence`.
func _glass_hold(i: int, done: float) -> float:
	if done == INF:
		return INF
	var plan := format.act_plan() if format != null else {}
	var a: Dictionary = (plan.get("acts", []) as Array)[i]
	var read := done + clampf(float(setting("glass_word")) * float(a.get("words", 0)), float(setting("glass_least")),
		float(setting("glass_most")))
	var ends := _ends()
	for si in range(int(a["after"]), ends.size()):
		var w := _said_end(si)
		if w == INF or w > read + float(setting("glass_sentence")):
			break
		if w >= read and ends[si] == 1:
			return w + 0.3
	return read


## The words heard so far and which of them end a sentence ([method Format.words_followed]).
func _said_end(si: int) -> float:
	var f: ReadingFollower = format.words_followed().get("follower") if format != null else null
	return INF if f == null or si < 0 or si >= f.said1.size() or f.said1[si] == ReadingFollower.NO_TIME else f.said1[si]


func _ends() -> PackedByteArray:
	return format.words_followed().get("ends", PackedByteArray()) if format != null else PackedByteArray()


## When bell act [param i] sounds: as the block after it goes up, when one follows in the same silence - a block at its first
## step, a said line at its first key; else half way through its own rest.
func bell_at(i: int) -> float:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	var chars: Dictionary = plan.get("chars", {})
	var own := t0s[i] + float((acts[i] as Dictionary)["rest"]) * 0.5 / sps[i]
	var k := i + 1
	if k >= acts.size() or t0s[k] == INF or int((acts[k] as Dictionary)["after"]) != int((acts[i] as Dictionary)["after"]):
		return own
	var b: Dictionary = acts[k]
	match String(b["kind"]):
		"session":
			for o: Variant in b["ops"]:
				if String((o as Dictionary)["op"]) != "wake":
					return t0s[k] + float(o["t"]) / sps[k]
			return t0s[k]
		"type":
			var keys: PackedFloat32Array = chars.get(k, PackedFloat32Array())
			return keys[0] if not keys.is_empty() and keys[0] < INF else t0s[k]
	return own


## Each said line's keys, each key's moment ([method _typed_ahead]): typed ahead of its voice; [param was] the keys as they last
## stood. INF past the words heard yet.
func keys(was: Dictionary) -> Dictionary:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var out := {}
	for i in acts.size():
		var a: Dictionary = acts[i]
		if String(a["kind"]) != "type":
			continue
		var text := String(a["text"])
		var times := PackedFloat32Array()
		times.resize(text.length())
		times.fill(INF)
		out[i] = times if t0s[i] == INF else _typed_ahead(i, text, times, was.get(i, PackedFloat32Array()), plan)
	return out


func _said_start(si: int) -> float:
	var f: ReadingFollower = format.words_followed().get("follower") if format != null else null
	return INF if f == null or si < 0 or si >= f.said0.size() or f.said0[si] == ReadingFollower.NO_TIME else f.said0[si]


## A said line's keys: its first [constant TerminalProgram.AHEAD_WORDS] words at a typist's pace in the rest before the voice,
## done as it begins; then a way through the band - the keys at least [constant TerminalProgram.AHEAD_LEAST] and at most
## [constant TerminalProgram.AHEAD_MOST] words ahead of the word being said - at its evenest pace ([method PenPace.taut]),
## so a short word is not rushed nor a pause crawled through; each word's keys struck unevenly on it, as a hand does
## ([method TerminalProgram.hand_times]). The keys of a line under way already struck in [param was] stay as they were, the
## way going on from the last of them. INF past the words heard yet.
func _typed_ahead(i: int, text: String, out: PackedFloat32Array, was: PackedFloat32Array, plan: Dictionary) -> PackedFloat32Array:
	var acts: Array = plan["acts"]
	var t0s: PackedFloat32Array = plan["t0"]
	var begun: Dictionary = plan.get("begun", {})
	var now := float(plan.get("now", 0.0))
	var a: Dictionary = acts[i]
	var spans: Array = a["spans"]
	if spans.is_empty():
		return out
	var heard := 0
	while heard < spans.size() and _said_start(_span_word(a, heard)) < INF:
		heard += 1
	var start := t0s[i] + TerminalProgram.TYPE_LEAD * 0.6
	var lead := mini(TerminalProgram.AHEAD_WORDS, spans.size())
	var lead_c := float(int((spans[lead - 1] as Dictionary)["c1"]))
	var lead_end := start + lead_c * TerminalProgram.KEY_EACH
	if heard > 0:
		lead_end = minf(lead_end, _said_start(_span_word(a, 0)) - 0.05)
	var done := 0
	var go := Vector2(start, 0.0)
	if begun.has(i) and was.size() == text.length():
		while done < text.length() and was[done] <= now:
			out[done] = was[done]
			done += 1
		if done > 0:
			go = Vector2(was[done - 1], float(done))
	var knots := PackedVector2Array([go])
	if go.y < lead_c:
		knots.append(Vector2(maxf(lead_end, go.x + 0.01), lead_c))
	if heard > lead:
		var lows := PackedVector2Array()
		var highs := PackedVector2Array()
		for k in heard:
			var said := _said_start(_span_word(a, k))
			lows.append(Vector2(said - 0.05,
				float(int((spans[mini(k + TerminalProgram.AHEAD_LEAST, heard - 1)] as Dictionary)["c1"]))))
			if k + TerminalProgram.AHEAD_MOST < spans.size():
				highs.append(Vector2(said, float(int((spans[k + TerminalProgram.AHEAD_MOST] as Dictionary)["c1"]))))
		var end := Vector2(_said_start(_span_word(a, heard - 1)) - 0.05, float(int((spans[heard - 1] as Dictionary)["c1"])))
		var here := knots[knots.size() - 1]
		if end.y > here.y:
			end.x = maxf(end.x, here.x + 0.01)
			var way := PenPace.taut(here, lows, highs, end)
			for p in way.slice(1):
				knots.append(p)
	# what is typed past the last word said (a line said only in part): on at the pace it was typed at, once all are heard
	var tail_from := knots[knots.size() - 1]
	if heard == spans.size() and tail_from.y >= float(int((spans.back() as Dictionary)["c1"])) and tail_from.y \
		< float(text.length()):
		var pace := (tail_from.x - knots[0].x) / maxf(tail_from.y - knots[0].y, 1.0)
		pace = clampf(pace, TerminalProgram.KEY_LEAST, TerminalProgram.KEY_EACH)
		knots.append(Vector2(tail_from.x + pace * (float(text.length()) - tail_from.y), float(text.length())))
	var reach := knots[knots.size() - 1].y
	if reach >= float(text.length()) and float(int((spans.back() as Dictionary)["c1"])) < float(text.length()):
		spans = spans.duplicate()
		spans.append({"c0": int((spans.back() as Dictionary)["c1"]), "c1": text.length()})
	for k in spans.size():
		var c0 := int((spans[k] as Dictionary)["c0"])
		var c1 := int((spans[k] as Dictionary)["c1"])
		if float(c1) > reach + 0.001:
			break
		if c1 <= done:
			continue
		var s := _on_way(knots, float(c0))
		var e := _on_way(knots, float(c1))
		var hand := TerminalProgram.hand_times(text, c0, c1)
		for c in range(maxi(c0, done), c1):
			out[c] = maxf(s + hand[c - c0] * (e - s), go.x)
	return out


## The spoken word span [param k] of typed action [param a] is typed ahead of: its `word` where the words said are not the
## typed ones ([method said_keys]), else the k-th from the action's first.
static func _span_word(a: Dictionary, k: int) -> int:
	return int(((a["spans"] as Array)[k] as Dictionary).get("word", int(a["from"]) + k))


## When a way of keys ([method _typed_ahead]'s knots, `Vector2(time, keys struck)`) has struck [param keys]; INF past it.
static func _on_way(knots: PackedVector2Array, keys: float) -> float:
	if keys <= knots[0].y:
		return knots[0].x
	for k in range(1, knots.size()):
		if keys <= knots[k].y:
			var dy := knots[k].y - knots[k - 1].y
			return knots[k].x if dy <= 1e-6 else lerpf(knots[k - 1].x, knots[k].x, (keys - knots[k - 1].y) / dy)
	return INF


## The spoken words typed on the glass as they are said, `{spoken word: true}` ([method SpinePart.captioned]): never captioned.
func shown_words() -> Dictionary:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	if not is_same(acts, _shown_of):
		_shown_of = acts
		_shown = {}
		for a: Variant in acts:
			if String((a as Dictionary)["kind"]) == "type":
				for k in ((a as Dictionary)["spans"] as Array).size():
					_shown[_span_word(a, k)] = true
	return _shown


var _shown := {}
var _shown_of: Array = []


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The blocks of a script this part answers ([ScriptWalk]).
const BLOCKS := {"run": "on_run", "crash": "on_crash", "type": "on_type"}
## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"sleep": "mark_sleep", "strike": "mark_strike", "bell": "mark_bell"}
const BACKSPACE := 28.0
const BACKSPACE_MOST := 4.0
## The terminal's bell: the half beat the voice waits for it.
const BELL := 0.35
## A strike: the writer decides (the letter's), then backspaces at this many characters a second, held to at most.
const DECIDE := 3.0
const DECIDE_MOST := 30.0
const SAID_GAP := 8
## A block's last `key:` lines that the paragraph straight after it says are typed ahead of its words ([method said_keys]):
## said where at least SAID_LEAST of their words are, in order, the first within SAID_OPENS words of the line's start and the
## paragraph's, no more than SAID_GAP words parting two on either side (a word left out, a clause put in).
const SAID_LEAST := 3
const SAID_OPENS := 3
## The terminal: the screen saver coming on (before a said line, [constant TerminalProgram.TYPE_LEAD]).
const SLEEP := 1.2
## [param glass] with the other side's typing [param shown] added under the panel up: never the room's line a strike takes off.
static func _typed_theirs(glass: Dictionary, shown: String) -> Dictionary:
	var kept: Variant = glass.get("last_typed", {})
	var g := TerminalProgram.typed(glass, shown, shown.length())
	g["last_typed"] = kept
	return g
## The length of a strike's or a `decide`'s pause: the mark's number (seconds), else [constant DECIDE].
static func decide_of(arg: String) -> float:
	var a := arg.strip_edges()
	return clampf(float(a), 0.0, DECIDE_MOST) if a.is_valid_float() else DECIDE
## Where typed words [param tokens] (normalized, [method WordMatch.norm]) are said in [param words] as they open:
## `[Vector2i(token, word)]`, the longest match in order, kept from its start while no more than [constant SAID_GAP] words
## part two matches on either side, and opening within [constant SAID_OPENS] words of both. [] for fewer than
## [constant SAID_LEAST]: the words say something else.
static func said_after(tokens: PackedStringArray, words: PackedStringArray) -> Array:
	var n := tokens.size()
	var m := mini(words.size(), n * 2 + SAID_GAP * 2)
	if n == 0 or m == 0:
		return []
	var dp := PackedInt32Array()
	dp.resize((n + 1) * (m + 1))
	for i in range(n - 1, -1, -1):
		for k in range(m - 1, -1, -1):
			var here := i * (m + 1) + k
			if tokens[i] == words[k]:
				dp[here] = dp[(i + 1) * (m + 1) + k + 1] + 1
			else:
				dp[here] = maxi(dp[(i + 1) * (m + 1) + k], dp[i * (m + 1) + k + 1])
	var pairs: Array = []
	var i := 0
	var k := 0
	while i < n and k < m:
		if tokens[i] == words[k] and dp[i * (m + 1) + k] == dp[(i + 1) * (m + 1) + k + 1] + 1:
			pairs.append(Vector2i(i, k))
			i += 1
			k += 1
		elif dp[(i + 1) * (m + 1) + k] >= dp[i * (m + 1) + k + 1]:
			i += 1
		else:
			k += 1
	if pairs.is_empty() or (pairs[0] as Vector2i).x > SAID_OPENS or (pairs[0] as Vector2i).y > SAID_OPENS:
		return []
	var kept: Array = [pairs[0]]
	for q in range(1, pairs.size()):
		var a: Vector2i = kept.back()
		var b: Vector2i = pairs[q]
		if b.x - a.x - 1 > SAID_GAP or b.y - a.y - 1 > SAID_GAP:
			break
		kept.append(b)
	return kept if kept.size() >= SAID_LEAST else []
## A block's last `key:` lines (from [param lines], run [param bi] of [param all]) that the paragraph straight after it -
## past a voice's cue - opens by saying ([method said_after]), read on into the paragraphs after it that only a voice's cue
## parts from it (a delivery, a hesitation: their words follow on in what is said): `{at, text, spans, said}`, the line they
## begin on, the text as the glass types it (each line wrapped at [param width], parted by line breaks), each word said with
## its characters (`{c0, c1, word}`, `word` its place in those words, the first from the text's start, a word's spaces after
## it with it), and how many of those words that runs through. {} where it says none of them or anything else comes between
## (a picture: the typing stays where it is written, before it).
static func said_keys(lines: PackedStringArray, all: Array, bi: int, width: int) -> Dictionary:
	var at := lines.size()
	while at > 0:
		var m := ScriptWalk.rx(TerminalProgram.LINE_KIND).search(String(lines[at - 1]))
		if m == null or m.get_string(1) != "key" or not m.get_string(2).is_empty():
			break
		at -= 1
	if at == lines.size():
		return {}
	var j := bi + 1
	while j < all.size() and String((all[j] as Dictionary)["kind"]) in ["speaker", "heard"]:
		j += 1
	if j >= all.size() or String((all[j] as Dictionary)["kind"]) != "para":
		return {}
	var typed := PackedStringArray()
	for k in range(at, lines.size()):
		var said := TerminalProgram.redacted(String(ScriptWalk.rx(TerminalProgram.LINE_KIND).search(String(lines[k])).get_string(3)).strip_edges())
		typed.append("\n".join(TerminalProgram.wrapped(said, width)))
	var shown := "\n".join(typed)
	var spans := ScriptWalk.typed_spans(shown)
	var tokens := PackedStringArray()
	for sp: Variant in spans:
		tokens.append(WordMatch.norm(shown.substr(int(sp["c0"]), int(sp["c1"]) - int(sp["c0"])).strip_edges()))
	var words := ScriptWalk.words_of(String((all[j] as Dictionary)["text"]))
	var q := j + 1
	while q < all.size() and words.size() < tokens.size() * 2 + SAID_GAP * 2 \
		and String((all[q] as Dictionary)["kind"]) in ["voice", "para"]:
		if String((all[q] as Dictionary)["kind"]) == "para":
			words.append_array(ScriptWalk.words_of(String((all[q] as Dictionary)["text"])))
		q += 1
	var pairs := said_after(tokens, words)
	if pairs.is_empty():
		return {}
	var out: Array = []
	var c0 := 0
	for pr: Variant in pairs:
		var c1 := int((spans[(pr as Vector2i).x] as Dictionary)["c1"])
		out.append({"c0": c0, "c1": c1, "word": (pr as Vector2i).y})
		c0 = c1
	return {"at": at, "text": shown, "spans": out, "said": (pairs.back() as Vector2i).y + 1}


## What a script has left this part as it is walked ([method ScriptWalk.of]).
class Marks extends RefCounted:
	var term := {}  # the terminal's settings ([method TerminalProgram.config_of])
	var glass := TerminalProgram.blank()  # the terminal's glass as the script has left it
	var typed: Array = []  # typed block action indices since the last print
	var last_typed: int = -1


static func walk_state(c: ScriptWalk) -> Marks:
	var m := Marks.new()
	m.term = TerminalProgram.config_of(c.body)
	return m


## The `run` block ([ScriptWalk]).
static func on_run(c: ScriptWalk, blk: Dictionary, bi: int) -> void:
	var m := c.of("terminal") as Marks
	# its last key: lines, where the paragraph straight after says them, are typed ahead of those words instead
	var keys := said_keys(blk["lines"], c.all, bi, int(m.term["width"]))
	var lines: PackedStringArray = blk["lines"]
	if not keys.is_empty():
		lines = lines.slice(0, int(keys["at"]))
	var run := TerminalProgram.compile(lines, m.glass, m.term, c.warnings)
	if not (run["ops"] as Array).is_empty():
		# a line typed straight after it is typed once the panel is read: the voice waits for the read too, and for a
		# while longer where that line chooses one of the panel's options - it is thought over
		var then_typed := not keys.is_empty() \
			or (bi + 1 < c.all.size() and String((c.all[bi + 1] as Dictionary).get("kind", "")) == "type")
		var waits := float(run["len"]) if then_typed else float(run["rest"])
		if keys.is_empty() and then_typed \
			and TerminalProgram.choice_row(run["glass"], ScriptWalk.shown_of(String((c.all[bi + 1] as Dictionary)["text"]))) >= 0:
			waits += TerminalProgram.CHOICE_THINK
		c.act(c.spoken.size(), {"kind": "session", "ops": run["ops"], "glass": m.glass}, waits,
			maxf(float(run["len"]), waits))
		m.glass = run["glass"]
		c.ringing = ""
	if not keys.is_empty():
		var shown := String(keys["text"])
		var from := c.spoken.size()
		var kspans: Array = keys["spans"]
		for sp: Variant in kspans:
			(sp as Dictionary)["word"] = from + int((sp as Dictionary)["word"])
		var lead_c := int((kspans[mini(TerminalProgram.AHEAD_WORDS, kspans.size()) - 1] as Dictionary)["c1"])
		var lead := TerminalProgram.TYPE_LEAD + TerminalProgram.KEY_EACH * float(lead_c)
		c.act(from,
			{"kind": "type", "text": shown, "from": from, "to": from + int(keys["said"]),
			"spans": kspans, "glass": m.glass, "theirs": true}, lead, lead)
		m.glass = _typed_theirs(m.glass, shown)
		c.ringing = ""

## The `crash` block ([ScriptWalk]).
static func on_crash(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var m := c.of("terminal") as Marks
	# the program dies on its words (silently as a step of a block; here in a voice that says them over it)
	var text := String(blk["text"])
	var run := TerminalProgram.compile(PackedStringArray(["crash: " + text]), m.glass, m.term, c.warnings)
	var voice := String(blk["voice"])
	var who := voice if voice != c.room and not c.room.is_empty() else (c.room if not c.room.is_empty() else c.speaker)
	var heard := ""
	if who != c.room:
		heard = c.heard_of(voice, false)
	var said := ScriptWalk.said_of(ScriptWalk.shown_of(text))
	var words := ScriptWalk.words_of(said)
	var crashed := {"kind": "session", "ops": run["ops"], "glass": m.glass}
	if heard == ScriptWalk.RECEIVER:
		# the receiver opens under the words, the camera kept on the glass
		crashed.merge({"heard": ScriptWalk.RECEIVER, "storm": c.of("receiver").get(&"storm"), "from": c.spoken.size(),
			"to": c.spoken.size() + words.size()})
	c.act(c.spoken.size(), crashed, float(run["rest"]), float(run["len"]))
	m.glass = run["glass"]
	c.hold()
	c.flush(who, heard)
	c.said_as = who
	c.heard_as = heard
	c.speak.append(said)
	c.spoken.append_array(words)
	c.said_any = c.said_any or not words.is_empty()
	c.gap = []
	c.ringing = ""

## The `type` block ([ScriptWalk]).
static func on_type(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var m := c.of("terminal") as Marks
	var raw := String(blk["text"])
	var voice := String(blk.get("voice", ""))
	if ScriptWalk.rx(TerminalProgram.REDACT).search(raw) != null:
		c.warnings.append("redact: a type: line is said, so its redacted words are left out (redact on a line that is not said)")
	var shown := "\n".join(TerminalProgram.wrapped(ScriptWalk.shown_of(raw), int(m.term["width"])))
	var who := c.room if not c.room.is_empty() else c.speaker
	var heard := ""
	if not voice.is_empty() and voice != c.room:
		who = voice
		heard = c.heard_of(voice, false)
	c.hold()
	c.flush(who, heard)
	c.said_as = who
	c.heard_as = heard
	var voice_text := ScriptWalk.said_of(shown)
	var words := ScriptWalk.words_of(voice_text)
	var keyed := ScriptWalk.typed_spans(shown)
	var from := c.spoken.size()
	var ahead := TerminalProgram.TYPE_LEAD + TerminalProgram.KEY_EACH \
		* float(int((keyed[mini(TerminalProgram.AHEAD_WORDS, keyed.size()) - 1] as Dictionary)["c1"])) \
		if not keyed.is_empty() else TerminalProgram.TYPE_LEAD
	var theirs := bool(blk.get("theirs", false))
	var typed_as := {"kind": "type", "text": shown, "from": from, "to": from + words.size(), "spans": keyed,
		"glass": m.glass,
		"theirs": theirs}
	if heard == ScriptWalk.RECEIVER:
		typed_as["heard"] = ScriptWalk.RECEIVER
		typed_as["storm"] = c.of("receiver").get(&"storm")
	var chose := TerminalProgram.choice_row(m.glass, shown) >= 0
	m.glass = _typed_theirs(m.glass, shown) if theirs else TerminalProgram.typed(m.glass, shown, shown.length())
	var i := c.act(from, typed_as, ahead, ahead)
	c.hold()
	c.flush(who, heard)
	c.speak.append(voice_text)
	c.spoken.append_array(words)
	c.said_any = c.said_any or not words.is_empty()
	c.gap = []
	# a read line is the other side's typing: the printer and a strike are the room's own
	if not theirs:
		m.typed.append(i)
		m.last_typed = i
	c.ringing = ""
	# a choice stays in sight a while once it is made: the camera holds on the terminal before what follows
	if chose:
		c.act(c.spoken.size(), {"kind": "look", "at": "terminal"}, TerminalProgram.CHOICE_HOLD,
			TerminalProgram.CHOICE_HOLD)

## The `sleep` mark ([ScriptWalk]).
static func mark_sleep(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	var m := c.of("terminal") as Marks
	c.act(at, {"kind": "sleep", "glass": m.glass}, SLEEP, SLEEP)
	m.glass = m.glass.duplicate()
	m.glass["awake"] = false

## The `strike` mark ([ScriptWalk]).
static func mark_strike(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var m := c.of("terminal") as Marks
	if m.last_typed < 0:
		c.warnings.append("strike with nothing typed")
		return
	var a: Dictionary = c.actions[m.last_typed]
	a["struck"] = true
	var wait := decide_of(arg)
	var back := minf(float(String(a["text"]).length()) / BACKSPACE, BACKSPACE_MOST)
	c.act(at, {"kind": "strike", "block": m.last_typed, "decide": wait, "glass": m.glass},
		wait + back, wait + back)
	m.glass = TerminalProgram.struck(m.glass, 1.0)
	m.last_typed = -1

## The `bell` mark ([ScriptWalk]).
static func mark_bell(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	c.act(at, {"kind": "bell"}, BELL, BELL)


# --- its glass ([method stood]) -------------------------------------------------------------------------------------------------

var _glass: ShaderMaterial = null


## The glass of the thing playing `screen`, shown this part's picture ([Glass]).
func stood(on: Dictionary) -> void:
	_glass = Glass.bind(on, String(setting("screen")), "screen", texture())
	var rig: Variant = (on.get("rigs", {}) as Dictionary).get(String(setting("screen")))
	_screen_mesh = (rig as Object).call("face", "screen") if rig is Object else null
	_curve = float(Glass.of_face((rig as Object).call("face_part", "screen") if rig is Object else null).get("curve", 0.0))


var _screen: Variant = null                       # the `screen` setting, held until the settings change


func settings_changed() -> void:
	_screen = null


## The terminal at [param t]: its screen drawn, its glass showing it lit by the grid - or the film playing on it (a film's
## `show_on`, [method Format.asked]). Hands back how much it lights the world.
func pose(t: float) -> Dictionary:
	var st := terminal_at(t)
	show(st)
	# what the screen throws on the world: as much as its glass is lit, never a whole screen's worth for a cursor alone; a film's
	# picture, a screenful
	if _screen == null:
		_screen = String(setting("screen"))
	var screen: String = _screen
	var fed := {screen: {"lit": maxf(TerminalProgram.lit_share(st) * format.grid(t),
		0.6 * float(format.asked("film_power", [screen], 0.0)))}}
	if _glass == null or bool(format.asked("show_on", [screen, _glass, t], false)):
		return fed
	_glass.set_shader_parameter("has_face", true)
	_glass.set_shader_parameter("face", texture())
	_glass.set_shader_parameter("mono", 0.0)
	_glass.set_shader_parameter("snow", 0.0)
	_glass.set_shader_parameter("power", format.grid(t, false))
	_glass.set_shader_parameter("rising", format.grid_rising(t))
	return fed


## The script read ([method Format.part_took]): the terminal's settings, and (read [param fresh]) the words each session and each
## typed line leaves on the glass (each act's `words`).
func took(parsed: Dictionary, seed: int, fresh: bool) -> void:
	var term: Dictionary = parsed.get("terminal", TerminalProgram.config_of(""))
	configure(term)
	for a: Variant in parsed.get("actions", []) if fresh else []:
		var act: Dictionary = a
		match String(act["kind"]):
			"session":
				act["words"] = TerminalProgram.words_on(TerminalProgram.up(TerminalProgram.at(act["glass"], act["ops"], INF)),
					term)
			"type":
				var after := TerminalProgram.typed(act["glass"], String(act["text"]), String(act["text"]).length())
				act["words"] = TerminalProgram.words_on(TerminalProgram.up(after), term)

## What act [param a] turns the eye to (a spot's key), "" for one not its own: the terminal, for what is typed or shown on it.
func look_key(a: Dictionary) -> String:
	return "terminal" if String(a["kind"]) in ["session", "type", "strike", "sleep", "bell"] else ""


var _screen_mesh: MeshInstance3D = null   # its glass's mesh, and how it bulges (for what is hidden on it)
var _curve := 0.0


## The redacted words on the glass at [param t], each on the glass it is on ([CensorPart]): a run being typed is covered to its
## end from its first key, as an editor's box goes up when a name begins to appear (unless finishing it would wrap or scroll the
## screen: then as it stands).
func censored(t: float) -> Array:
	var shown := terminal_at(t)
	var runs: Array = []
	if not bool(shown["asleep"]):
		var lines: PackedStringArray = shown["lines"]
		runs = redactions(lines)
		if not runs.is_empty():
			var whole: PackedStringArray = terminal_at(t, true)["lines"]
			if whole.size() == lines.size() and whole[0] == lines[0]:
				runs = redactions(whole)
	for r: Variant in runs:
		(r as Dictionary)["glass"] = _screen_mesh
		(r as Dictionary)["curve"] = _curve
	return runs


## The fences a script's terminal session is written in ([method ScriptGrammar.blocks]).
const FENCES := {"terminal": "fence_terminal"}


## A terminal fence's [param lines] as blocks: its runs, said lines and marks ([method TerminalProgram.split]), each line it
## leaves as a line read as the script reads one ([param classify]).
static func fence_terminal(lines: PackedStringArray, classify: Callable) -> Array:
	var out: Array = []
	for item: Variant in TerminalProgram.split("\n".join(lines)):
		var it: Dictionary = item
		if String(it["kind"]) == "line":
			var b: Dictionary = classify.call(String(it["text"]))
			if not b.is_empty() and not String(b["kind"]) in ["blank", "note"]:
				out.append(b)
		else:
			out.append(it)
	return out


## What the read says of the terminal: its settings ([method TerminalProgram.config_of]).
static func read_out(c: ScriptWalk) -> Dictionary:
	return {"terminal": (c.of("terminal") as Marks).term}


## The acts placed again ([method SpinePart.plan_after]): what was worked out of the glass let go.
func planned() -> void:
	forget()
