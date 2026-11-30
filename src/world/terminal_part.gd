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
	"glass_word": {"label": "Read a word", "type": "num", "default": 0.3,
		"blurb": "Seconds the eye stays on the glass for each word on the panel left up."},
	"glass_least": {"label": "Read least", "type": "num", "default": 6.0,
		"blurb": "The least the eye stays to read the glass after a block or a line (seconds)."},
	"glass_most": {"label": "Read most", "type": "num", "default": 16.0,
		"blurb": "The most it stays to read the glass (seconds), before the sentence the voice is in."},
	"glass_sentence": {"label": "Sentence's end", "type": "num", "default": 6.0,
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
				for o in a["ops"]:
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
			for o in b["ops"]:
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
## typed ones ([method TerminalProgram.said_keys]), else the k-th from the action's first.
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
		for a in acts:
			if String((a as Dictionary)["kind"]) == "type":
				for k in ((a as Dictionary)["spans"] as Array).size():
					_shown[_span_word(a, k)] = true
	return _shown


var _shown := {}
var _shown_of: Array = []
