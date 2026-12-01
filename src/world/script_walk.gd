extends RefCounted
class_name ScriptWalk

## ScriptWalk - a note's script walked block by block (next/formats_as_data.md): the words said and the voice's text, the acts
## made and the silence each falls in, and each part's state as the script has left it. A block's kind and a mark's verb are
## answered by the part of the format's definition that names it (its `BLOCKS` and `MARKS`, `{kind or verb: its static handler}`),
## its state kept here for it ([method of], its `walk_state(walk)`); the words themselves (a speaker cue, `heard:`, a voice mark,
## a paragraph) are the walk's. A paragraph asks the parts what it is heard through (`heard_through`) and lets them act around it
## (`before_said`, `after_said`, in the definition's order); what still plays as a silence ends holds the voice (`hold`). Pure: a
## function of the note's words. Gate: tests/world/script_walk_unit.gd,
## tests/dispatch/dispatch_script_unit.gd.

## A margin the voice's rest has past the action's own time: a breath before the next word.
const REST_PAD := 0.3
## A hesitation that names no length, as the voice's Hesitate dial has it by default ([constant
## ReadingCast.HESITATE_DEFAULT]): what the desk counts it as between two of its own actions.
const HESITATE := 1.5
const HESITATION := Manuscript.HESITATION
## What a picture pinned to a screen is told, after the screen and a comma (`image (feed, unwatched)`): it lands with the
## camera left on what it was on.
const UNWATCHED := "unwatched"
## What a voice with no phone of its own is heard through when the room types its words: the receiver
## ([constant VoiceFX.HEARD]).
const RECEIVER := "receiver"
const COMMENT := Manuscript.COMMENT
## Words redacted inside a shown block or a session: group 1 the words.
## A redacted character is itself moved up by this much (Supplementary Private Use Area-A, U+F0000-U+FFFFD).
## Own-line marks the voice reads: a hesitation, a delivery.
const VOICE_LINE := "^\\s*(?:<!--\\s*(?:hesitation|delivery)\\b(?:(?!-->)[\\s\\S])*?-->\\s*)+$"
## What a turn is heard through, said outright on the line after its cue: group 1 the band ([constant VoiceFX.HEARD]).
const HEARD_LINE := "^\\s*<!--\\s*heard\\s*:\\s*([A-Za-z_]+)\\s*-->\\s*$"
const FENCE_CLOSE := "^\\s*```\\s*$"
## The desk at rest, seen whole before anything moves (seconds): the breath the voice opens on, every opening's settle
## ([constant Openings.SETTLE]).
const OPENING := Openings.SETTLE
## The blocks the walk answers itself.
const BLOCKS := {"speaker": "on_speaker", "heard": "on_heard", "voice": "on_voice", "para": "on_para"}

## Each script's static methods, by name (what a part answers): asked once.
static var _methods := {}

var body := ""
var block := {}  # the note's own block for its format (a `desk:`), as the format read it
var films := {}  # the films a `play` may name: `{what: {secs, ready, why}}`
var sounds := {}  # the sounds made from their marks' words: `{key: {secs, tail}}`
var spoken: PackedStringArray = PackedStringArray()
var speak: PackedStringArray = PackedStringArray()  # the voice's text, a block a line apart
var actions: Array = []
var spans: Array = []
var heard_runs: Array = []  # the runs of words heard through something: {band, from, to}
var warnings: PackedStringArray = PackedStringArray()
var room: String = ""
var speaker: String = ""  # whose turn the next words are
var said_as: String = ""  # the speaker cue last written into the voice's text
var heard_as: String = ""  # ...and what it was heard through
var said_any: bool = false
var ringing: String = ""  # what rang last, until it is answered or words go by
var gap: Array = []  # this silence's rests in order: [seconds, action index or -1]
var pending: PackedStringArray = PackedStringArray()  # voice marks and rests waiting for the next words
var open_image: int = -1  # the picture over the whole screen still up (an index into spans)
var reply_to: String = ""  # where the room's next words are typed (a phone's label, or a part's key)
var told: String = ""  # what this turn is heard through, said outright (`heard:`)
var all: Array = []  # the note's blocks, in order
var dark := false  # in the black (before a fade up, or between two fades): what is marked happens at once
var hush_from: int = -1  # ...the first action made in the black not yet hushed
var jump: bool = false  # come back up from the black: the next thing tracked starts afresh
## Each part's state as the script has left it, by the part's key ([method of]).
var own := {}
var _blocks := {}  # a block's kind -> [its script, its handler]
var _marks := {}  # a mark's verb -> [its script, its handler]
var _scripts: Array = []  # each part's script, in the definition's order


## The walk of [param body_text] as format [param format_key]'s definition has it: its parts' blocks and marks, then
## [param own_script]'s (the format's own, its `MARKS`). [param films_found] and [param sounds_made]: what a `play` and a `sound:`
## mark may name.
func _init(body_text: String, films_found: Dictionary, sounds_made: Dictionary, format_key: String,
	own_script: Script = null) -> void:
	body = body_text
	films = films_found
	sounds = sounds_made
	_take(get_script(), "")
	for p in (Format.REGISTRY.get(format_key, {}) as Dictionary).get("parts", []):
		var key := String((p as Dictionary).get("part", "")) if p is Dictionary else ""
		var path := FormatPart.script_of(key)
		if not path.is_empty():
			_take(load(path), key)
	if own_script != null:
		_take(own_script, "")


func _take(script: Script, key: String) -> void:
	var consts := script.get_script_constant_map()
	for kind in consts.get("BLOCKS", {}):
		if _blocks.has(kind):
			push_error("ScriptWalk: two parts answer the block %s" % kind)
		_blocks[kind] = [script, String((consts["BLOCKS"] as Dictionary)[kind])]
	for verb in consts.get("MARKS", {}):
		var said := String(verb).replace(" ", "")
		if _marks.has(said):
			push_error("ScriptWalk: two parts answer the mark %s" % verb)
		_marks[said] = [script, String((consts["MARKS"] as Dictionary)[verb])]
	if not key.is_empty() and _answers(script, "walk_state"):
		own[key] = script.call("walk_state", self)
	_scripts.append(script)


static func _answers(script: Script, method: String) -> bool:
	var path := script.resource_path
	if not _methods.has(path):
		var found := {}
		for m in script.get_script_method_list():
			if int((m as Dictionary).get("flags", 0)) & METHOD_FLAG_STATIC:
				found[String((m as Dictionary)["name"])] = true
		_methods[path] = found
	return (_methods[path] as Dictionary).has(method)


## Every mark's verb a script for format [param format_key] may use: each of its definition's parts' `MARKS`, then [param
## own_script]'s (the format's own) - a verb written with a space (`new tab`) said with any space there, one opening with `/` a
## closing mark.
static func verbs(format_key: String, own_script: Script = null) -> PackedStringArray:
	var out := PackedStringArray()
	var scripts: Array = []
	for p in (Format.REGISTRY.get(format_key, {}) as Dictionary).get("parts", []):
		var path := FormatPart.script_of(String((p as Dictionary).get("part", "")) if p is Dictionary else "")
		if not path.is_empty():
			scripts.append(load(path))
	if own_script != null:
		scripts.append(own_script)
	for sc in scripts:
		for verb in (sc as Script).get_script_constant_map().get("MARKS", {}):
			out.append(String(verb))
	return out


## The pattern of an own-line mark for [param marks] ([method verbs]): group 1 the verb as written, 2 what follows its colon.
static func mark_pattern(marks: PackedStringArray) -> String:
	var forms := PackedStringArray()
	var by_length := Array(marks)
	by_length.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	for verb in by_length:
		var v := String(verb)
		var lead := ""
		if v.begins_with("/"):
			lead = "/\\s*"
			v = v.substr(1)
		var words := PackedStringArray()
		for w in v.split(" ", false):
			words.append(_escaped(String(w)))
		forms.append(lead + "\\s+".join(words))
	return "^\\s*<!--\\s*(" + "|".join(forms) + ")\\s*(?::\\s*((?:(?!-->)[\\s\\S])*?))?\\s*-->\\s*$"


static func _escaped(word: String) -> String:
	var out := ""
	for ch in word:
		out += ("\\" + ch) if ch in ".^$*+?()[]{}|\\" else ch
	return out


## What a script for format [param format_key] is read by, gathered once ([method blocks]): `{scripts, fences, open, mark}` - its
## definition's parts' scripts then [param own_script], the fences they read (`FENCES`, `{name: its static reader}`), the pattern
## a fence opens with and an own-line mark's ([method mark_pattern] of [method verbs]).
static func grammar(format_key: String, own_script: Script = null) -> Dictionary:
	var key := "%s|%s" % [format_key, own_script.resource_path if own_script != null else ""]
	if _grammars.has(key):
		return _grammars[key]
	var scripts: Array = []
	for p in (Format.REGISTRY.get(format_key, {}) as Dictionary).get("parts", []):
		var path := FormatPart.script_of(String((p as Dictionary).get("part", "")) if p is Dictionary else "")
		if not path.is_empty():
			scripts.append(load(path))
	if own_script != null:
		scripts.append(own_script)
	var fences := {}
	for sc in scripts:
		var f: Dictionary = (sc as Script).get_script_constant_map().get("FENCES", {})
		for name in f:
			fences[String(name)] = [sc, String(f[name])]
	# (a script's voice comments, kept on their own line: its own `VOICE` verbs where it names them; kept in the paragraph round
	# them where it says `VOICE_IN_PARA`)
	var own: Dictionary = own_script.get_script_constant_map() if own_script != null else {}
	var voiced := VOICE_LINE
	if own.has("VOICE"):
		voiced = "^\\s*(?:<!--\\s*(?:%s)\\b(?:(?!-->)[\\s\\S])*?-->\\s*)+$" % "|".join(PackedStringArray(own["VOICE"]))
	var g := {"scripts": scripts, "fences": fences,
		"open": "^\\s*```\\s*(%s)\\s*$" % "|".join(PackedStringArray(fences.keys())),
		"mark": mark_pattern(verbs(format_key, own_script)), "voice": voiced,
			"voice_in_para": bool(own.get("VOICE_IN_PARA", false))}
	_grammars[key] = g
	return g


static var _grammars := {}


## Script [param body] as blocks, in order, as grammar [param g] reads it ([method grammar]): `{kind: "para", text}`, `{kind:
## "speaker", name}`, `{kind: "heard", band}`, `{kind: "voice", text}` (an own-line hesitation or delivery), `{kind: "mark", verb,
## arg}`, what a part reads a line as (its `classify(line)`) and what it reads a fence as (its `FENCES`). Notes are dropped.
static func blocks(body: String, g: Dictionary) -> Array:
	var src := Manuscript.strip_frontmatter(body)
	var out: Array = []
	var para := PackedStringArray()
	var fence := ""
	var fenced := PackedStringArray()
	for line in _logical_lines(src, g):
		var s := String(line)
		if not fence.is_empty():
			if rx(FENCE_CLOSE).search(s) != null:
				_end_fence(out, fence, fenced, g)
				fence = ""
				fenced = PackedStringArray()
			else:
				fenced.append(s)
			continue
		var fo := rx(String(g["open"])).search(s) if not (g["fences"] as Dictionary).is_empty() else null
		if fo != null:
			_end_para(out, para)
			fence = fo.get_string(1)
			continue
		var b := classify(s, g)
		if b.is_empty() or (bool(g.get("voice_in_para", false)) and String(b["kind"]) in ["voice", "speaker"]):
			para.append(s)
			continue
		_end_para(out, para)
		if not String(b["kind"]) in ["blank", "note"]:
			out.append(b)
	_end_para(out, para)
	if not fence.is_empty():
		_end_fence(out, fence, fenced, g)
	return out


## [param src]'s lines, a comment that runs over several lines joined into one - outside a fenced block, whose lines are kept as
## they are.
static func _logical_lines(src: String, g: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var held := ""
	var fenced := false
	var opens := not (g["fences"] as Dictionary).is_empty()
	for line in src.split("\n"):
		var s := String(line)
		if not held.is_empty():
			held += " " + s.strip_edges()
			if s.contains("-->"):
				out.append(held)
				held = ""
			continue
		if opens and rx(String(g["open"])).search(s) != null and not fenced:
			fenced = true
			out.append(s)
			continue
		if fenced:
			if rx(FENCE_CLOSE).search(s) != null:
				fenced = false
			out.append(s)
			continue
		var open := s.rfind("<!--")
		if open >= 0 and s.find("-->", open) < 0:
			held = s
			continue
		out.append(s)
	if not held.is_empty():
		out.append(held)
	return out


## A fenced block's blocks, as the part that reads that fence reads them ([param lines], its reader handed [method classify] for
## the lines it leaves as lines).
static func _end_fence(out: Array, fence: String, lines: PackedStringArray, g: Dictionary) -> void:
	var r: Array = (g["fences"] as Dictionary).get(fence, [])
	if r.is_empty():
		return
	out.append_array((r[0] as Script).call(String(r[1]), lines, func(line: String) -> Dictionary: return classify(line, g)))


## What one line is, as grammar [param g] reads it: a block ({} for a line of a paragraph; `blank` and `note` for what ends one
## and is dropped) - a speaker cue, `heard:`, an own-line mark, what a part reads it as (its `classify(line)`), a voice mark.
static func classify(s: String, g: Dictionary) -> Dictionary:
	if s.strip_edges().is_empty():
		return {"kind": "blank"}
	var who := Manuscript.speaker_of_line(s)
	if not who.is_empty():
		return {"kind": "speaker", "name": who}
	var hd := rx(HEARD_LINE).search(s)
	if hd != null:
		return {"kind": "heard", "band": hd.get_string(1).to_lower()}
	var m := rx(String(g["mark"])).search(s)
	if m != null:
		return {"kind": "mark", "verb": m.get_string(1).replace(" ", "").to_lower(), "arg": m.get_string(2).strip_edges()}
	for sc in g["scripts"]:
		if _answers(sc, "classify"):
			var b: Dictionary = (sc as Script).call("classify", s)
			if not b.is_empty():
				return b
	if rx(String(g.get("voice", VOICE_LINE))).search(s) != null:
		return {"kind": "voice", "text": s.strip_edges()}
	if rx("^\\s*(?:<!--(?:(?!-->)[\\s\\S])*?-->\\s*)+$").search(s) != null:
		return {"kind": "note"}
	return {}


## What a mark's parentheses say ([param said]: `feed`, `feed, unwatched`): `{where, told}` - where it is pinned, and each word
## after it.
static func pinned(said: String) -> Dictionary:
	var parts := said.split(",", false)
	var told := PackedStringArray()
	for k in range(1, parts.size()):
		told.append(String(parts[k]).strip_edges())
	return {"where": String(parts[0]).strip_edges() if not parts.is_empty() else "", "told": told}


static func _end_para(out: Array, para: PackedStringArray) -> void:
	if para.is_empty():
		return
	out.append({"kind": "para", "text": "\n".join(para)})
	para.clear()


## Script [param body] read and walked for format [param format_key] ([param own_script] its own marks, [param own_block] the
## note's own block for it): `{speakable, spoken, actions, spans, room, warnings, dark, heard}` and what each part says of it (its
## `read_out(walk)`). Each part sets out before the walk (its `walk_begin(walk)`) and has its say once every block is walked (its
## `walked(walk)`: what is left open, what is wrong); then what still plays holds the voice, the voice's last marks are written
## and each act's silence measured ([method silences]). Pure.
static func read(body_text: String, films_found: Dictionary, sounds_made: Dictionary, format_key: String,
	own_script: Script = null,
		own_block := {}) -> Dictionary:
	var c := ScriptWalk.new(body_text, films_found, sounds_made, format_key, own_script)
	c.block = own_block
	c.all = blocks(body_text, grammar(format_key, own_script))
	c.dark = bool(c.asked("opens_dark", [c.all], false))
	c.each("walk_begin", [c])
	if not c.dark:
		c.gap.append([OPENING, -1])
		c.pending.append("<!-- action-hold: %s -->" % String.num(OPENING, 2))
	c.walk()
	if c.hush_from >= 0:
		c.hush(c.hush_from)
	c.each("walked", [c])
	c.hold()
	if not c.pending.is_empty():
		if c.speak.is_empty() or not c.said_any:
			c.speak.append(" ".join(c.pending))
		else:
			c.speak[c.speak.size() - 1] = String(c.speak[c.speak.size() - 1]) + " " + " ".join(c.pending)
	c.silences()
	if not c.reply_to.is_empty():
		c.warnings.append("reply: no words of the room's after it to type")
	var out := {"speakable": "\n\n".join(c.speak), "spoken": c.spoken, "actions": c.actions, "spans": c.spans, "room": c.room,
		"warnings": c.warnings, "dark": bool(c.asked("opens_dark", [c.all], false)), "heard": c.heard_runs}
	for sc in c._scripts:
		if _answers(sc, "read_out"):
			out.merge((sc as Script).call("read_out", c), true)
	return out


## Each action's `fwd` and `back`: the seconds of its silence written before and after it - its hesitations and the rests
## of the actions in it, in order (each action holds its silence's list, `gap`, until now). A picture over the whole screen
## ([param spans]) has its `fwd` and `back` the same way, from where it was written in its silence (`in_gap`).
func silences() -> void:
	for i in actions.size():
		var act: Dictionary = actions[i]
		var g: Array = act.get("gap", [])
		var mine := -1
		for k in g.size():
			if int((g[k] as Array)[1]) == i:
				mine = k
				break
		act["fwd"] = written(g, 0, mine if mine >= 0 else g.size())
		act["back"] = written(g, mine + 1, g.size()) + REST_PAD
		act.erase("gap")
		act.erase("hold_at")
	for sp in spans:
		var g: Array = (sp as Dictionary).get("gap", [])
		var at := int(sp.get("in_gap", 0))
		sp["fwd"] = written(g, 0, at)
		sp["back"] = written(g, at, g.size())
		(sp as Dictionary).erase("gap")
		(sp as Dictionary).erase("in_gap")


## What every part of grammar [param g] answers to [param what] with [param args] (each a static returning a Dictionary), merged:
## what a script asks of its world (`wants`: what the set builds only for it; `works`: the spare things it works).
static func gather(g: Dictionary, what: String, args: Array) -> Dictionary:
	var out := {}
	for sc in g["scripts"]:
		if _answers(sc, what):
			out.merge((sc as Script).callv(what, args), true)
	return out


## Part [param key]'s state as the script has left it (null where the definition has no such part).
func of(key: String) -> RefCounted:
	return own.get(key)


## Every block walked in order, each handed to what answers its kind (a mark, its verb), what is made in the black hushed.
func walk() -> void:
	var bi := -1
	for b in all:
		var blk: Dictionary = b
		bi += 1
		if hush_from >= 0:
			hush(hush_from)
			hush_from = actions.size()
		var kind := String(blk["kind"])
		if kind == "mark":
			var verb := String(blk["verb"])
			var h: Array = _marks.get(verb, [])
			if not h.is_empty():
				(h[0] as Script).callv(String(h[1]), [self, blk, verb, String(blk["arg"]), spoken.size()])
		else:
			var h: Array = _blocks.get(kind, [])
			if not h.is_empty():
				(h[0] as Script).callv(String(h[1]), [self, blk, bi])


## Every part answering [param what] asked it with [param args], in the definition's order.
func each(what: String, args: Array) -> void:
	for s in _scripts:
		if _answers(s, what):
			(s as Script).callv(what, args)


## What the first part answering [param what] says to [param args] ([param fallback] where none does).
func asked(what: String, args: Array, fallback: Variant) -> Variant:
	for s in _scripts:
		if _answers(s, what):
			return (s as Script).callv(what, args)
	return fallback


## What a turn of [param who] is heard through, as the parts say (`heard_through`; "" in the room). [param free_hand]: a
## paragraph's turn, which a phone at the ear keeps off the receiver.
func heard_of(who: String, free_hand: bool) -> String:
	return String(asked("heard_through", [self, who, free_hand], ""))


## An action before spoken word [param at]: added, its rest written into the voice's text, its place in its silence noted. Returns
## its index.
func act(at: int, a: Dictionary, rest: float, length: float) -> int:
	a["after"] = at
	a["rest"] = rest
	a["len"] = maxf(length, rest)
	actions.append(a)
	var i := actions.size() - 1
	a["gap"] = gap
	gap.append([rest, i])
	if rest > 0.0:
		pending.append("<!-- action-hold: %s -->" % String.num(rest + REST_PAD, 2))
	return i


## The voice's text for the next words: a speaker cue where the voice or what it is heard through changes, then what waited for
## them (voice marks, rests) - so a rest before a turn is that turn's, leading its first word.
func flush(who: String, heard: String) -> void:
	if who != said_as or heard != heard_as:
		var cue := "<!-- speaker: %s -->" % who
		if not heard.is_empty():
			cue += "\n<!-- heard: %s -->" % heard
		speak.append(cue)
	if not pending.is_empty():
		speak.append(" ".join(pending))
		pending.clear()


## What still plays as this silence ends holds the voice (every part's `hold`).
func hold() -> void:
	each("hold", [self])


## The actions made in the black from [param from] on happen at once: the voice waits for none of them but a sound and a fade
## (their rests out of the silence and out of the voice's text).
func hush(from: int) -> void:
	for i in range(from, actions.size()):
		var a: Dictionary = actions[i]
		if String(a["kind"]) in ["sound", "fade"] or float(a["rest"]) <= 0.0:
			continue
		var hold_at := "<!-- action-hold: %s -->" % String.num(float(a["rest"]) + REST_PAD, 2)
		var k := pending.rfind(hold_at)
		if k >= 0:
			pending.remove_at(k)
		for g in gap:
			if int((g as Array)[1]) == i:
				(g as Array)[0] = 0.0
		a["rest"] = 0.0
		a["dark"] = true


## [param pattern] compiled once ([method Manuscript._rx], safe from a worker).
static func rx(pattern: String) -> RegEx:
	return Manuscript._rx(pattern)


## The seconds written into silence [param g] from entry [param a] to before [param b]: each hesitation, and each action's rest
## with its pad.
static func written(g: Array, a: int, b: int) -> float:
	var secs := 0.0
	for k in range(a, mini(b, g.size())):
		secs += float((g[k] as Array)[0]) + (REST_PAD if int((g[k] as Array)[1]) >= 0 else 0.0)
	return secs


## A paragraph's spoken words, normalized - what the voice says of it.
static func words_of(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var plain := Manuscript._rx(Manuscript.COMMENT).sub(text, "", true)
	for w in plain.split(" ", false):
		for piece in String(w).split("\n", false):
			var n := TabletScript.norm(piece)
			if not n.is_empty():
				out.append(n)
	return out


## A typed block as shown: its marks out and the spaces they leave closed up, line by line.
static func shown_of(text: String) -> String:
	var lines := PackedStringArray()
	for line in text.split("\n"):
		var s := rx(COMMENT).sub(String(line), " ", true)
		lines.append(rx(" {2,}").sub(s, " ", true).strip_edges())
	return "\n".join(lines)


## What the voice says of a typed block [param shown], and so what its captions show: its lines run together, and a block
## set all in capitals said in sentence case (every word of two capitals or more lowered, a sentence's first raised again),
## because the voice reads a short word in capitals as an initialism ([constant TextNorm.INITIALISMS]). A block with no
## capital at all (typed as a person types to themselves) has each sentence's first letter raised and `i` made `I`: a
## small letter after a full stop continues the sentence ([method Phonemes._ends_sentence]), so as typed it would be one
## sentence to the voice and one caption too long to show. A block of both is said as written, its capitals kept (an
## initialism in a log line is one); a named letter, `[D]`, stays the letter.
static func said_of(shown: String) -> String:
	var text := " ".join(shown.split("\n", false))
	var small := text == text.to_lower()
	if not small and text != text.to_upper():
		return text
	var out := PackedStringArray()
	var opens := true
	for tok in text.split(" ", false):
		var t := String(tok)
		if small:
			if rx("^i(?:'[a-z]+)?[.,!?;:]*$").search(t) != null:
				t = "I" + t.substr(1)
			if opens:
				t = _raised(t)
		elif rx("[A-Z]").search_all(t).size() >= 2 and not t.begins_with("["):
			t = t.to_lower()
			if opens:
				t = _raised(t)
		out.append(t)
		opens = t.ends_with(".") or t.ends_with("!") or t.ends_with("?") or t.ends_with("]") or t.ends_with(":")
	return " ".join(out)


## [param t] with its first letter raised.
static func _raised(t: String) -> String:
	var first := rx("[A-Za-z]").search(t)
	if first == null:
		return t
	return t.substr(0, first.get_start()) + t[first.get_start()].to_upper() + t.substr(first.get_start() + 1)


## Where each spoken word of a typed block is on the screen: `[{c0, c1}]`, one a word the voice says, the characters of
## [param shown] it types - a word's spaces and line breaks after it with it, so the keys stop at a word's end.
static func typed_spans(shown: String) -> Array:
	var out: Array = []
	var toks := rx("\\S+").search_all(shown)
	for i in toks.size():
		var m: RegExMatch = toks[i]
		if TabletScript.norm(m.get_string()).is_empty():
			if not out.is_empty():
				(out.back() as Dictionary)["c1"] = m.get_end()
			continue
		out.append({"c0": m.get_start(), "c1": m.get_end()})
	for i in out.size():
		var next := shown.length() if i == out.size() - 1 else int((out[i + 1] as Dictionary)["c0"])
		(out[i] as Dictionary)["c1"] = next
	if not out.is_empty():
		(out[0] as Dictionary)["c0"] = 0
	return out


# --- the words ----------------------------------------------------------------------------------------------------------------

## The `speaker` block ([ScriptWalk]).
static func on_speaker(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	c.speaker = String(blk["name"])
	c.told = ""
	if c.room.is_empty():
		c.room = c.speaker

## The `heard` block ([ScriptWalk]).
static func on_heard(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	c.told = String(blk["band"])
	if not VoiceFX.HEARD.has(c.told):
		c.warnings.append("heard: %s is no band (%s)" % [c.told, ", ".join(PackedStringArray(VoiceFX.HEARD.keys()))])
		c.told = ""

## The `voice` block ([ScriptWalk]).
static func on_voice(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var t := String(blk["text"])
	c.pending.append(t)
	for m in rx(HESITATION).search_all(t):
		var v := m.get_string(1) if not m.get_string(1).is_empty() else m.get_string(2)
		c.gap.append([float(v) if not v.is_empty() else HESITATE, -1])


## The `para` block ([ScriptWalk]): said by whoever the last speaker cue names (the narrator before any), the room's voice the
## first named; heard through what it is said to be (`heard:`), else what the parts say ([method heard_of]); the parts act around
## it (`before_said`, `after_said`).
static func on_para(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var text := String(blk["text"])
	var who := c.speaker if not c.speaker.is_empty() else Manuscript.NARRATOR
	if c.room.is_empty():
		c.room = who
	var heard := c.told
	if heard.is_empty():
		# a voice with no phone of its own: somebody in the caller's room while a phone is at the ear, else the receiver
		heard = c.heard_of(who, true)
	if who != c.room and heard.is_empty():
		c.warnings.append("%s speaks with no phone open: heard in the room" % who)
	c.each("before_said", [c, who, heard, text])
	c.hold()
	c.flush(who, heard)
	c.said_as = who
	c.heard_as = heard
	c.speak.append(text)
	var words := words_of(text)
	c.spoken.append_array(words)
	c.said_any = c.said_any or not words.is_empty()
	if not heard.is_empty() and not words.is_empty():
		var run: Dictionary = c.heard_runs.back() if not c.heard_runs.is_empty() else {}
		if String(run.get("band", "")) == heard and int(run["to"]) == c.spoken.size() - words.size():
			run["to"] = c.spoken.size()
		else:
			c.heard_runs.append({"band": heard, "from": c.spoken.size() - words.size(), "to": c.spoken.size()})
	if not words.is_empty():
		c.gap = []
		c.ringing = ""
	c.each("after_said", [c, who, heard, text])


# --- a read script's words ---------------------------------------------------------------------------------------------

## Which spoken words end a sentence in [param parsed]: 1 for each that ends in `.`, `!` or `?` (a quote or bracket after it
## kept) or ends its paragraph - the voice's text walked as [method rehearsal] walks it (the spoken words themselves are
## normalized, their punctuation gone).
static func sentence_ends(parsed: Dictionary) -> PackedByteArray:
	var spoken: PackedStringArray = parsed["spoken"]
	var out := PackedByteArray()
	out.resize(spoken.size())
	var token := rx("<!--.*?-->|\\S+")
	var stop := rx("[.!?][\"')\\]]*$")
	var n := 0
	for chunk in String(parsed["speakable"]).split("\n\n"):
		var last := -1
		for m in token.search_all(String(chunk)):
			var tok := m.get_string()
			if tok.begins_with("<!--") or TabletScript.norm(tok).is_empty() or n >= spoken.size():
				continue
			out[n] = 1 if stop.search(tok) != null else 0
			last = n
			n += 1
		if last >= 0:
			out[last] = 1
	return out


## A steady voice's word times for [param parsed] (for a probe and a test): every spoken word [param word] seconds, a
## sentence's rest after each paragraph, and the rests the script writes and its hesitations at their lengths - as
## [method DeskScript.rehearsal] does for the desk, and as a live reading's words arrive: `{text, t0, t1}`.
static func rehearsal(parsed: Dictionary, word := 0.32, pause := 0.35, lead := 1.0) -> Array:
	var spoken: PackedStringArray = parsed["spoken"]
	var token := rx("<!--\\s*action-hold\\s*:\\s*([0-9.]+)\\s*-->|<!--\\s*hesitation\\s*(?::\\s*([0-9.]+))?\\s*-->|<!--.*?-->|\\S+")
	var out: Array = []
	var t := lead
	for chunk in String(parsed["speakable"]).split("\n\n"):
		var any := false
		for m in token.search_all(String(chunk)):
			if not m.get_string(1).is_empty():
				t += float(m.get_string(1))
			elif m.get_string().contains("hesitation"):
				t += float(m.get_string(2)) if not m.get_string(2).is_empty() else HESITATE
			elif not m.get_string().begins_with("<!--") and not TabletScript.norm(m.get_string()).is_empty():
				if out.size() < spoken.size():
					out.append({"text": spoken[out.size()], "t0": t, "t1": t + word * 0.9, "sentence": 0})
				t += word
				any = true
		if any:
			t += pause
	return out
