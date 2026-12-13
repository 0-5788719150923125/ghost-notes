extends RefCounted
class_name ScriptWalk

## ScriptWalk - a note's script walked block by block (next/formats_as_data.md): the words said and the voice's text, the acts
## made and the silence each falls in, and each part's state as the script has left it. The script is read on its definition's
## grammar ([ScriptGrammar]); a block's kind and a mark's verb are answered by the part that names it (its `BLOCKS` and `MARKS`,
## `{kind or verb: its static handler}`), its state kept here for it ([method of], its `walk_state(walk)`); the words themselves
## (a speaker cue, `heard:`, a voice mark, a paragraph) are the walk's. A paragraph asks the parts what it is heard through
## (`heard_through`) and lets them act around it (`before_said`, `after_said`, in the definition's order); what still plays as a
## silence ends holds the voice (`hold`). Pure: a function of the note's words. Gate: tests/legacy/bespoke/script_walk_unit.gd,
## tests/legacy/bespoke/dispatch_script_unit.gd.

## A margin the voice's rest has past the action's own time: a breath before the next word.
const REST_PAD := 0.3
## A hesitation that names no length, as a voice's Hesitations has it by default: what the desk counts it as between two of its
## own actions.
const HESITATE := Delivery.HESITATE_DEFAULT
const HESITATION := Manuscript.HESITATION
## What a picture pinned to a screen is told, after the screen and a comma (`image (feed, unwatched)`): it lands with the
## camera left on what it was on.
const UNWATCHED := "unwatched"
## What a voice with no phone of its own is heard through when the room types its words: the receiver
## ([constant VoiceFX.HEARD]).
const RECEIVER := "receiver"
const COMMENT := Manuscript.COMMENT
## The desk at rest, seen whole before anything moves (seconds): the breath the voice opens on, every opening's settle
## ([constant Openings.SETTLE]).
const OPENING := Openings.SETTLE
## The blocks the walk answers itself.
const BLOCKS := {"speaker": "on_speaker", "heard": "on_heard", "voice": "on_voice", "para": "on_para"}


var body := ""
var block := {}  # the note's own block for its format (a `desk:`, [method block_of])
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
var part_settings := {}  # each part's settings as its definition tells them, by its key: what a mark its settings name reads
var pending: PackedStringArray = PackedStringArray()  # voice marks and rests waiting for the next words
var open_image: int = -1  # the picture over the whole screen still up (an index into spans)
var reply_to: String = ""  # where the room's next words are typed (a phone's label, or one of `answers`)
var answers := {}  # what else a `reply` may name -> asked by its part why it cannot be answered now ("" where it can)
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


## The walk of [param body_text] as format [param format_key]'s definition has it: its parts' blocks and marks. [param
## films_found] and [param sounds_made]: what a `play` and a `sound:` mark may name.
func _init(body_text: String, films_found: Dictionary, sounds_made: Dictionary, format_key: String) -> void:
	body = body_text
	films = films_found
	sounds = sounds_made
	_take(get_script(), "")
	for p: Variant in (Format.REGISTRY.get(format_key, {}) as Dictionary).get("parts", []):
		var entry: Dictionary = p if p is Dictionary else {}
		var key := String(entry.get("part", ""))
		var path := FormatPart.script_of(key)
		if not path.is_empty():
			part_settings[key] = entry.get("settings", {}) if entry.get("settings") is Dictionary else {}
			_take(load(path), key)


func _take(script: Script, key: String) -> void:
	var consts := script.get_script_constant_map()
	for kind: Variant in consts.get("BLOCKS", {}):
		if _blocks.has(kind):
			push_error("ScriptWalk: two parts answer the block %s" % kind)
		_blocks[kind] = [script, String((consts["BLOCKS"] as Dictionary)[kind])]
	var marks := ScriptGrammar.marks_of(script, part_settings.get(key, {}))
	for verb: Variant in marks:
		var said := String(verb).replace(" ", "")
		if _marks.has(said):
			push_error("ScriptWalk: two parts answer the mark %s" % verb)
		_marks[said] = [script, String(marks[verb])]
	if not key.is_empty() and ScriptGrammar.answers(script, "walk_state"):
		own[key] = script.call("walk_state", self)
	_scripts.append(script)


## What a mark's parentheses say ([param said]: `feed`, `feed, unwatched`): `{where, told}` - where it is pinned, and each word
## after it.
static func pinned(said: String) -> Dictionary:
	var parts := said.split(",", false)
	var told := PackedStringArray()
	for k in range(1, parts.size()):
		told.append(String(parts[k]).strip_edges())
	return {"where": String(parts[0]).strip_edges() if not parts.is_empty() else "", "told": told}


## Script [param body] read and walked for format [param format_key]: `{speakable, spoken, actions, spans, room, warnings, dark,
## heard, wants}` ([method wants_of]) and what each part says of it (its `read_out(walk)`). Each part sets out before the walk
## (its `walk_begin(walk)`) and has its say once every block is walked (its `walked(walk)`: what is left open, what is wrong);
## then what still plays holds the voice, the voice's last marks are written and each act's silence measured ([method silences]).
## Pure.
static func read(body_text: String, films_found: Dictionary, sounds_made: Dictionary, format_key: String) -> Dictionary:
	var c := ScriptWalk.new(body_text, films_found, sounds_made, format_key)
	c.block = block_of(body_text, format_key)
	c.all = ScriptGrammar.blocks(body_text, ScriptGrammar.grammar(format_key))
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
	for sc: Variant in c._scripts:
		if ScriptGrammar.answers(sc, "read_out"):
			out.merge((sc as Script).call("read_out", c), true)
	out["wants"] = wants_of(format_key, out, body_text)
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
	for sp: Dictionary in spans:
		var g: Array = (sp as Dictionary).get("gap", [])
		var at := int(sp.get("in_gap", 0))
		sp["fwd"] = written(g, 0, at)
		sp["back"] = written(g, at, g.size())
		(sp as Dictionary).erase("gap")
		(sp as Dictionary).erase("in_gap")


## The note's own block that the parts of format [param format_key] read (`block` of its `script` part), as written in [param
## body_text]'s frontmatter ({} for none).
static func block_of(body_text: String, format_key: String) -> Dictionary:
	var named := String(Format.part_settings(format_key, "script").get("block", ""))
	return FrontMatter.read_block(body_text, named).get("data", {}) if not named.is_empty() else {}


## What a script in format [param format_key] is read by, gathered here once, on the app's thread: then a worker walking one only
## ever reads it.
static func warm(format_key: String) -> void:
	if not _warmed.has(format_key):
		read("", {}, {}, format_key)
		_warmed[format_key] = true


static var _warmed := {}


## What the script walked as [param parsed] (read from [param body_text]) has the set of format [param format_key] build only for
## it, by the role it plays: each part's `wants(settings, parsed, block)` (a clock where one is set, a tablet where one is taken
## up).
static func wants_of(format_key: String, parsed: Dictionary, body_text: String) -> Dictionary:
	return _gather(format_key, "wants", [parsed, block_of(body_text, format_key)])


## The spare things the script walked as [param parsed] works, which cannot be taken off: each part's `works(settings, parsed)` (a
## switch, where it is thrown).
static func works_of(format_key: String, parsed: Dictionary) -> Dictionary:
	return _gather(format_key, "works", [parsed])


## What every part of format [param format_key] answers to [param what] (a static returning a Dictionary), handed what its
## definition tells it then [param args], merged.
static func _gather(format_key: String, what: String, args: Array) -> Dictionary:
	var out := {}
	for p: Variant in (Format.REGISTRY.get(format_key, {}) as Dictionary).get("parts", []):
		var entry: Dictionary = p if p is Dictionary else {}
		var path := FormatPart.script_of(String(entry.get("part", "")))
		if path.is_empty() or not ScriptGrammar.answers(load(path), what):
			continue
		var told: Dictionary = entry.get("settings", {}) if entry.get("settings") is Dictionary else {}
		out.merge((load(path) as Script).callv(what, [told] + args), true)
	return out


## Part [param key]'s state as the script has left it (null where the definition has no such part).
func of(key: String) -> RefCounted:
	return own.get(key)


## Every block walked in order, each handed to what answers its kind (a mark, its verb), what is made in the black hushed.
func walk() -> void:
	var bi := -1
	for blk: Dictionary in all:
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
	for s: Variant in _scripts:
		if ScriptGrammar.answers(s, what):
			(s as Script).callv(what, args)


## What the first part answering [param what] says to [param args] ([param fallback] where none does).
func asked(what: String, args: Array, fallback: Variant) -> Variant:
	for s: Variant in _scripts:
		if ScriptGrammar.answers(s, what):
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
		for g: Variant in gap:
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
			var n := WordMatch.norm(piece)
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
		if WordMatch.norm(m.get_string()).is_empty():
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
			if tok.begins_with("<!--") or WordMatch.norm(tok).is_empty() or n >= spoken.size():
				continue
			out[n] = 1 if stop.search(tok) != null else 0
			last = n
			n += 1
		if last >= 0:
			out[last] = 1
	return out
