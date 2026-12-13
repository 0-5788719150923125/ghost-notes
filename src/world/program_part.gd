extends FormatPart
class_name ProgramPart

## ProgramPart - a program on a screen over show time ([MenuProgram], data/programs/): dark until a block wakes it, then the glass
## the last act at it began from played to the moment - a `session`'s steps, a `type` typed as far as its keys (each act's keys'
## moments, the plan's `chars`), a `strike` backspacing it, `sleep` darkening it - the cursor blinking while it is awake. How its
## rows are set, what it is heard doing and its paces are the program's row; a said line's keys are its typist's ([method
## Typist.keys_ahead]). The format hands it the program's settings ([method configure]: title, width, keys) and its colors
## ([method set_ink]); it draws its own glass ([method texture]), says where its redacted words lie ([method redactions]) and
## plays its keys' sounds ([method sounds]).
##
## Test: tests/world/menu_program_unit.gd (a catalog's row and its slow hand), tests/legacy/bespoke/dispatch_check.gd (a desk's
## terminal), tests/legacy/bespoke/dispatch_redact_check.gd (its glass).

const FIELDS := {
	"ink": {"label": "Ink", "type": "map", "fields": MakeDress.TOLD, "default": {},
		"blurb": "The color of what a note keeps that its text is drawn in, its glass going with it (none: its face's own)."},
	"screen": {"label": "Screen", "type": "ref", "to": "roles", "default": "terminal",
		"blurb": "The thing whose face `screen` is the terminal's glass."},
	"glass_word": {"label": "Read a word", "type": "seconds", "default": 0.3,
		"blurb": "Seconds the eye stays on the glass for each word on the panel left up."},
	"glass_least": {"label": "Read least", "type": "seconds", "default": 6.0,
		"blurb": "The least the eye stays to read the glass after a block or a line."},
	"glass_most": {"label": "Read most", "type": "seconds", "default": 16.0,
		"blurb": "The most it stays to read the glass, before the sentence the voice is in."},
	"glass_sentence": {"label": "Sentence's end", "type": "seconds", "default": 6.0,
		"blurb": "It stays on to the end of the sentence the voice is in if that ends within this long."},
	"role": {"label": "Role", "type": "ref", "to": "roles", "default": "keyboard",
		"blurb": "What its keyboard plays in the set: where its keys are heard from ([method Format.where])."},
}
## What runs on it ([method program]).
const PROGRAM := "panels"

var _cfg := {}
var _font: Font
var _face: Faces.Shown
var _drawn := {}                 # the state its face was last drawn as
var _key := Vector2(NAN, NAN)    # the moment [method terminal_at] last worked out, and whether whole...
var _at := {}                    # ...and what it was
var _dark := Color.BLACK         # its face's own glass


func mount(_st: SubViewport) -> void:
	var g := program().glass
	_font = Fonts.face(g.font)
	_face = Faces.shown(self, Data.read("faces", g.face))
	_face.fill({"cell": _advance("M"), "left": g.left, "top": g.top, "line": g.line, "type": float(g.type),
		"crash_type": float(g.type * g.crash)})
	_dark = Color.html(String(_face.holds("dark")))


## Its glass (null before it is mounted).
func texture() -> Texture2D:
	return _face.texture() if _face != null else null


## The program it runs ([constant PROGRAM], data/programs/).
static func program() -> MenuProgram:
	return MenuProgram.of(PROGRAM)


## The program's settings ([method MenuProgram.config_of]: its title, width and keys).
func configure(cfg: Dictionary) -> void:
	_cfg = cfg
	forget()


## What a note keeps of the set's things handed on ([LaidTopPart]): its text in the color it reads of them (`ink`).
func took_makes(makes: Dictionary) -> void:
	var row: Dictionary = setting("ink")
	if not row.is_empty() and _face != null:
		set_ink(Color.html(String(MakeDress.told(row, makes))), MakeDress.going_with(_dark, row, makes))


## Its text drawn in [param ink] on [param dark] from here: drawn again where either changed.
func set_ink(ink: Color, dark: Color) -> void:
	if _face != null:
		_face.fill({"ink": "#" + ink.to_html(), "dark": "#" + dark.to_html()})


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
				g = program().at(_ix_glass[i], _ix_ops[i], (t - t0) * sps[i], whole)
			Act.TYPE:
				var times: PackedFloat32Array = chars.get(i, PackedFloat32Array())
				var text := _ix_text[i]
				var n := 0
				while n < times.size() and times[n] <= t:
					n += 1
				while whole and n > 0 and n < text.length() and Redacted.is_one(text.unicode_at(n - 1)) \
						and Redacted.is_one(text.unicode_at(n)):
					n += 1
				g = MenuProgram.typed(_ix_glass[i], text, n)
				g["awake"] = true
			Act.STRIKE:
				var from := t0 + _ix_decide[i] / sps[i]
				var end := t0 + _ix_len[i] / sps[i]
				g = MenuProgram.struck(_ix_glass[i], clampf((t - from) / maxf(end - from, 0.01), 0.0, 1.0))
			Act.SLEEP:
				g = _ix_glass[i]
				if t >= t0 + program().sleep_after:
					g = g.duplicate()
					g["awake"] = false
			_:
				continue
		asleep = not MenuProgram.awake(g)
		break
	var out := {"lines": PackedStringArray(), "asleep": asleep, "cursor": false}
	if not asleep:
		out = program().shown(g, _cfg, fposmod(t, program().blink * 2.0) < program().blink)
	_key = key
	_at = out
	return out


## Its glass drawn as [param st] ([method terminal_at]) has it, only where that changed.
func show(st: Dictionary) -> void:
	var changed := _face != null and not is_same(st, _drawn)
	if changed:
		_drawn = st
		_face.fill(_glass_of(st))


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
	var on := program()
	var out: Array = []
	for i in acts.size():
		var a: Dictionary = acts[i]
		var t := t0s[i]
		if t == INF:
			continue
		var sp := sps[i]
		match String(a["kind"]):
			"session":
				for op: Dictionary in a["ops"]:
					match String(op["op"]):
						"wake":
							out.append(on.sound("wake", t + float(op["t"]) / sp, at))
						"alert":
							out.append(on.sound("alert", t + float(op["t"]) / sp, at))
						"command":
							var typed := String(op["text"])
							var keys: PackedFloat32Array = op["keys"]
							for c in keys.size():
								out.append(on.sound("space" if typed[c] == " " else "key", t + keys[c] / sp, at))
							out.append(on.sound("enter", t + float(op["enter"]) / sp, at))
						"type":
							var text := String(op["text"])
							var times: PackedFloat32Array = op["times"]
							for c in times.size():
								out.append(on.sound("key" if text[c] != " " else "space", t + times[c] / sp, at))
						"retype":
							for k: Variant in op["back"]:
								out.append(on.sound("key", t + float(k) / sp, at))
							for k: Variant in op["keys"]:
								out.append(on.sound("key", t + float(k) / sp, at))
						"select":
							for k: Variant in op["presses"]:
								out.append(on.sound("key", t + float(k) / sp, at))
							if float(op["enter"]) >= 0.0:
								out.append(on.sound("enter", t + float(op["enter"]) / sp, at))
			"type":
				var times: PackedFloat32Array = chars.get(i, PackedFloat32Array())
				var text := String(a["text"])
				for c in times.size():
					if times[c] == INF:
						break
					var ch := text[c]
					out.append(on.sound("space" if ch == " " else ("enter" if ch == "\n" else "key"), times[c], at))
			"strike":
				var decide := float(a["decide"]) / sp
				var block: Dictionary = acts[int(a["block"])]
				var n := String(block["text"]).length()
				var back := t + float(a["len"]) / sp - (t + decide)
				for c in mini(n, 160):
					out.append(on.sound("key", t + decide + back * float(c) / float(maxi(n, 1)), at))
			"sleep":
				out.append(on.sound("sleep", t + 0.1, at))
			"bell":
				out.append(on.sound("bell", bell_at(i), at))
	return out.filter(func(x: Dictionary) -> bool: return not x.is_empty())


## Where the redacted words lie on the terminal's [param lines] (its lines from the top, as [method terminal_at] has
## them): `{rect, key}` for each run - its rect (px) from the run's first letter to past its last, a line high about
## the letters' middle; its key, its words and column, the same however it scrolls.
func redactions(lines: PackedStringArray) -> Array:
	var g := program().glass
	var out: Array = []
	for k in lines.size():
		var drawn := Redacted.read(String(lines[k]))
		var text := String(drawn["text"])
		var mid := g.top + g.line * float(k) - float(g.type) * 0.32
		for run: Vector2i in drawn["spans"]:
			var x0 := g.left + _advance(text.substr(0, run.x))
			var x1 := g.left + _advance(text.substr(0, run.y))
			out.append({"rect": Rect2(x0, mid - g.line * 0.5, x1 - x0, g.line),
				"key": hash([text.substr(run.x, run.y - run.x), run.x]), "line": g.line, "size": g.size})
	return out


func _advance(text: String) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, program().glass.type).x if not text.is_empty() else 0.0


## What its face draws of [param st] (the terminal's rows from the top, [method MenuProgram.rows_of], redacted words as
## themselves: [CensorPart] hides them over the picture): the title row in inverse across the panel (`bar`, its columns), a chosen
## option's row in inverse across its words (`chosen`: row, first and last column), a block cursor at `cursor_at` (column, row)
## when `cursor` is on, and an `alert` boxed over the middle of the panel; nothing when asleep. A crash is the glass in the
## screen's color edge to edge, its words in black at the middle, a line each part of them.
func _glass_of(st: Dictionary) -> Dictionary:
	var out := {"rows": [], "bars": [], "cursor": 0.0, "alerts": [], "alert_rows": [], "crashed": 0.0, "crash": []}
	var crash := String(st.get("crash", ""))
	if bool(st.get("asleep", true)):
		return out
	var gr := program().grid()
	if not crash.is_empty():
		out["crashed"] = 1.0
		out["crash"] = Array(TextGrid.wrapped(String(Redacted.read(crash)["text"]), int(gr["columns"]) / program().glass.crash
			- 6))
		return out
	var lines: PackedStringArray = st.get("lines", PackedStringArray())
	var bar: Vector2i = st.get("bar", Vector2i(-1, -1))
	var pick: Vector3i = st.get("chosen", Vector3i(-1, 0, 0))
	for k in lines.size():
		var text := String(Redacted.read(lines[k])["text"])
		var span := bar if k == 0 and bar.x >= 0 else (Vector2i(pick.y, pick.z) if k == pick.x else Vector2i(-1, -1))
		if span.x < 0:
			(out["rows"] as Array).append({"said": text, "row": k, "col": 0, "inverse": 0})
			continue
		# only the cells inside the bar are dark; the rest of the row keeps its ink
		(out["bars"] as Array).append({"row": k, "col": span.x, "cols": span.y - span.x})
		for part: Vector3i in [Vector3i(0, span.x, 0), Vector3i(span.x, span.y, 1), Vector3i(span.y, text.length(), 0)]:
			if part.y > part.x:
				(out["rows"] as Array).append({"said": text.substr(part.x, part.y - part.x), "row": k, "col": part.x,
					"inverse": part.z})
	if bool(st.get("cursor", false)):
		var at: Vector2i = st.get("cursor_at", Vector2i(0, maxi(lines.size() - 1, 0)))
		out.merge({"cursor": 1.0, "cursor_x": at.x, "cursor_y": at.y}, true)
	var alert: PackedStringArray = st.get("alert", PackedStringArray())
	if not alert.is_empty():
		var wide := 0
		for l in alert:
			wide = maxi(wide, l.length())
		var mid := float(int(gr["columns"])) * 0.5
		var top := float(TextGrid.top(gr, "body") + TextGrid.rows_of(gr, "body") / 2) - float(alert.size() + 2) * 0.5
		out["alerts"] = [{"row": top, "col": mid - float(wide + 6) * 0.5, "cols": wide + 6, "tall": alert.size() + 2}]
		for k in alert.size():
			(out["alert_rows"] as Array).append({"said": alert[k], "row": top + 1.0 + float(k),
				"col": mid - float(alert[k].length()) * 0.5})
	return out


## Act [param i]'s [param look] as this part works it out ([method AttentionPart.looks_for]): a block's steps and a said line
## typed are held to be read ([method _glass_hold]) and lingered on, a bell until it has rung.
func look_timed(i: int, look: Dictionary) -> void:
	var plan := format.held_plan()
	var a: Dictionary = plan.acts[i]
	var t := plan.t0[i]
	match String(a["kind"]):
		"session":
			look.merge({"hold": _glass_hold(i, t + float(a["rest"]) / plan.sp[i]), "linger": INF})
		"type":
			var last := int(a["to"]) - 1
			var done := _said_end(last) if last >= int(a["from"]) else t + 2.0
			done = done if done < INF else t + 30.0
			look.merge({"t1": done + 2.5, "hold": _glass_hold(i, done), "linger": INF}, true)
		"bell":
			look["t1"] = bell_at(i) + 1.5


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
	return format.sentence_end(int(a["after"]), read, read + float(setting("glass_sentence")))


## When spoken word [param si] was heard ending (INF not yet; [method Format.words_followed]).
func _said_end(si: int) -> float:
	var f: ReadingFollower = format.words_followed().get("follower") if format != null else null
	return INF if f == null or si < 0 or si >= f.said1.size() or f.said1[si] == ReadingFollower.NO_TIME else f.said1[si]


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
		if t0s[i] < INF:
			out[i] = _typed_ahead(i, text, was.get(i, PackedFloat32Array()), plan)
			continue
		var times := PackedFloat32Array()
		times.resize(text.length())
		times.fill(INF)
		out[i] = times
	return out


func _said_start(si: int) -> float:
	var f: ReadingFollower = format.words_followed().get("follower") if format != null else null
	return INF if f == null or si < 0 or si >= f.said0.size() or f.said0[si] == ReadingFollower.NO_TIME else f.said0[si]


## A said line's keys ([method Typist.keys_ahead]), typed from just after its act begins, ahead of the words its spans are of.
func _typed_ahead(i: int, text: String, was: PackedFloat32Array, plan: Dictionary) -> PackedFloat32Array:
	var a: Dictionary = (plan["acts"] as Array)[i]
	var spans: Array = a["spans"]
	var said := PackedFloat32Array()
	for k in spans.size():
		said.append(_said_start(_span_word(a, k)))
	return program().typist.keys_ahead(text, spans, said, (plan["t0"] as PackedFloat32Array)[i],
		was if (plan.get("begun", {}) as Dictionary).has(i) else PackedFloat32Array(), float(plan.get("now", 0.0)))


## The spoken word span [param k] of typed action [param a] is typed ahead of: its `word` where the words said are not the
## typed ones ([method said_keys]), else the k-th from the action's first.
static func _span_word(a: Dictionary, k: int) -> int:
	return int(((a["spans"] as Array)[k] as Dictionary).get("word", int(a["from"]) + k))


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


## [param glass] with the other side's typing [param shown] added under the panel up: never the room's line a strike takes off.
static func _typed_theirs(glass: Dictionary, shown: String) -> Dictionary:
	var kept: Variant = glass.get("last_typed", {})
	var g := MenuProgram.typed(glass, shown, shown.length())
	g["last_typed"] = kept
	return g


## A block's last `key:` lines (from [param lines], run [param bi] of [param all]) that the paragraph straight after it - past a
## voice's cue - opens by saying ([method WordMatch.said_as_opens]), read on into the paragraphs after it that only a voice's cue
## parts from it (a delivery, a hesitation: their words follow on in what is said): `{at, text, spans, said}`, the line they begin
## on, the text as the glass types it (each line wrapped at [param width], parted by line breaks), each word said with its
## characters (`{c0, c1, word}`, `word` its place in those words, the first from the text's start, a word's spaces after it with
## it), and how many of those words that runs through. {} where it says none of them or anything else comes between (a picture:
## the typing stays where it is written, before it).
static func said_keys(lines: PackedStringArray, all: Array, bi: int, width: int) -> Dictionary:
	var at := lines.size()
	while at > 0:
		var m := ScriptWalk.rx(MenuProgram.LINE_KIND).search(String(lines[at - 1]))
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
		var said := Redacted.hidden(String(ScriptWalk.rx(MenuProgram.LINE_KIND).search(String(lines[k])).get_string(3)).strip_edges())
		typed.append("\n".join(TextGrid.wrapped(said, width)))
	var shown := "\n".join(typed)
	var spans := ScriptWalk.typed_spans(shown)
	var tokens := PackedStringArray()
	for sp: Variant in spans:
		tokens.append(WordMatch.norm(shown.substr(int(sp["c0"]), int(sp["c1"]) - int(sp["c0"])).strip_edges()))
	var words := ScriptWalk.words_of(String((all[j] as Dictionary)["text"]))
	var q := j + 1
	while q < all.size() and words.size() < tokens.size() * 2 + WordMatch.SAID_GAP * 2 \
		and String((all[q] as Dictionary)["kind"]) in ["voice", "para"]:
		if String((all[q] as Dictionary)["kind"]) == "para":
			words.append_array(ScriptWalk.words_of(String((all[q] as Dictionary)["text"])))
		q += 1
	var pairs := WordMatch.said_as_opens(tokens, words)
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
	var term := {}  # the terminal's settings ([method program().config_of])
	var glass := MenuProgram.blank()  # the terminal's glass as the script has left it
	var typed: Array = []  # typed block action indices since the last print
	var last_typed: int = -1


static func walk_state(c: ScriptWalk) -> Marks:
	var m := Marks.new()
	m.term = program().config_of(c.body)
	return m


## What a printer is told to print ([method PrinterPart.mark_print]): all typed since it last was, what is not struck; with
## nothing typed, what stands on the glass, every redacted character an X.
static func to_print(c: ScriptWalk) -> String:
	var mine := c.of("terminal") as Marks
	var text := PackedStringArray()
	for k: int in mine.typed:
		if not bool((c.actions[k] as Dictionary).get("struck", false)):
			text.append(String(c.actions[k]["text"]))
	mine.typed = []
	if not text.is_empty():
		return "\n\n".join(text)
	var out := ""
	for ch in "\n".join(MenuProgram.up(mine.glass).get("body", PackedStringArray())):
		out += "X" if Redacted.is_one(ch.unicode_at(0)) else ch
	return out


## The `run` block ([ScriptWalk]).
static func on_run(c: ScriptWalk, blk: Dictionary, bi: int) -> void:
	var m := c.of("terminal") as Marks
	# its last key: lines, where the paragraph straight after says them, are typed ahead of those words instead
	var keys := said_keys(blk["lines"], c.all, bi, int(m.term["width"]))
	var lines: PackedStringArray = blk["lines"]
	if not keys.is_empty():
		lines = lines.slice(0, int(keys["at"]))
	var run := program().compile(lines, m.glass, m.term, c.warnings)
	if not (run["ops"] as Array).is_empty():
		# a line typed straight after it is typed once the panel is read: the voice waits for the read too, and for a
		# while longer where that line chooses one of the panel's options - it is thought over
		var then_typed := not keys.is_empty() \
			or (bi + 1 < c.all.size() and String((c.all[bi + 1] as Dictionary).get("kind", "")) == "type")
		var waits := float(run["len"]) if then_typed else float(run["rest"])
		if keys.is_empty() and then_typed \
			and MenuProgram.choice_row(run["glass"], ScriptWalk.shown_of(String((c.all[bi + 1] as Dictionary)["text"]))) >= 0:
			waits += program().choice_think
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
		var lead_c := int((kspans[mini(program().typist.ahead, kspans.size()) - 1] as Dictionary)["c1"])
		var lead := program().typist.lead + program().typist.key * float(lead_c)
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
	var run := program().compile(PackedStringArray(["crash: " + text]), m.glass, m.term, c.warnings)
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
	if ScriptWalk.rx(Redacted.MARK).search(raw) != null:
		c.warnings.append("redact: a type: line is said, so its redacted words are left out (redact on a line that is not said)")
	var shown := "\n".join(TextGrid.wrapped(ScriptWalk.shown_of(raw), int(m.term["width"])))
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
	var ahead := program().typist.lead + program().typist.key \
		* float(int((keyed[mini(program().typist.ahead, keyed.size()) - 1] as Dictionary)["c1"])) \
		if not keyed.is_empty() else program().typist.lead
	var theirs := bool(blk.get("theirs", false))
	var typed_as := {"kind": "type", "text": shown, "from": from, "to": from + words.size(), "spans": keyed,
		"glass": m.glass,
		"theirs": theirs}
	if heard == ScriptWalk.RECEIVER:
		typed_as["heard"] = ScriptWalk.RECEIVER
		typed_as["storm"] = c.of("receiver").get(&"storm")
	var chose := MenuProgram.choice_row(m.glass, shown) >= 0
	m.glass = _typed_theirs(m.glass, shown) if theirs else MenuProgram.typed(m.glass, shown, shown.length())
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
		c.act(c.spoken.size(), {"kind": "look", "at": "terminal"}, program().choice_hold,
			program().choice_hold)

## The `sleep` mark ([ScriptWalk]).
static func mark_sleep(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	var m := c.of("terminal") as Marks
	c.act(at, {"kind": "sleep", "glass": m.glass}, program().sleep, program().sleep)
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
	var wait := program().decided(arg)
	var back := minf(float(String(a["text"]).length()) / program().backspace, program().strike_most)
	c.act(at, {"kind": "strike", "block": m.last_typed, "decide": wait, "glass": m.glass},
		wait + back, wait + back)
	m.glass = MenuProgram.struck(m.glass, 1.0)
	m.last_typed = -1

## The `bell` mark ([ScriptWalk]).
static func mark_bell(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	c.act(at, {"kind": "bell"}, program().bell, program().bell)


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
	var fed := {screen: {"lit": maxf(program().lit_share(st) * format.grid(t),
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
	var term: Dictionary = parsed.get("terminal", program().config_of(""))
	configure(term)
	for act: Dictionary in parsed.get("actions", []) if fresh else []:
		match String(act["kind"]):
			"session":
				act["words"] = MenuProgram.words_on(MenuProgram.up(program().at(act["glass"], act["ops"], INF)),
					term)
			"type":
				var after := MenuProgram.typed(act["glass"], String(act["text"]), String(act["text"]).length())
				act["words"] = MenuProgram.words_on(MenuProgram.up(after), term)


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


## A terminal fence's [param lines] as blocks: its runs, said lines and marks ([method MenuProgram.split]), each line it
## leaves as a line read as the script reads one ([param classify]).
static func fence_terminal(lines: PackedStringArray, classify: Callable) -> Array:
	var out: Array = []
	for it: Dictionary in MenuProgram.split("\n".join(lines)):
		if String(it["kind"]) == "line":
			var b: Dictionary = classify.call(String(it["text"]))
			if not b.is_empty() and not String(b["kind"]) in ["blank", "note"]:
				out.append(b)
		else:
			out.append(it)
	return out


## What the read says of the terminal: its settings ([method MenuProgram.config_of]).
static func read_out(c: ScriptWalk) -> Dictionary:
	return {"terminal": (c.of("terminal") as Marks).term}


## The acts placed again ([method SpinePart.plan_after]): what was worked out of the glass let go.
func planned() -> void:
	forget()
