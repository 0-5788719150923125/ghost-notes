extends RefCounted
class_name ScriptGrammar

## ScriptGrammar - a note's script read on its definition's grammar (next/formats_as_data.md): its lines as blocks, each mark's
## verb and each special line answered by the part of the definition that reads it (its `MARKS`, `classify`, `FENCES` and
## `REGIONS`), and how the format's own reader reads its lines, each an option it sets ([method grammar]). [ScriptWalk] walks
## the blocks for the formats whose parts act in the voice's silences; a reader with a walk of its own hands each block to its
## handler with its own state ([method each_block]). Pure. Gate: tests/legacy/bespoke/script_walk_unit.gd.

## Own-line marks the voice reads: a hesitation, a delivery.
const VOICE_LINE := "^\\s*(?:<!--\\s*(?:hesitation|delivery)\\b(?:(?!-->)[\\s\\S])*?-->\\s*)+$"
## What a turn is heard through, said outright on the line after its cue: group 1 the band ([constant VoiceFX.HEARD]).
const HEARD_LINE := "^\\s*<!--\\s*heard\\s*:\\s*([A-Za-z_]+)\\s*-->\\s*$"
## A fence's close.
const FENCE_CLOSE := "^\\s*```\\s*$"


## Each script's static methods, by name (what a part answers): asked once.
static var _methods := {}


## Does [param script] answer [param method] (a static of its own)?
static func answers(script: Script, method: String) -> bool:
	var path := script.resource_path
	if not _methods.has(path):
		var found := {}
		for m in script.get_script_method_list():
			if int((m as Dictionary).get("flags", 0)) & METHOD_FLAG_STATIC:
				found[String((m as Dictionary)["name"])] = true
		_methods[path] = found
	return (_methods[path] as Dictionary).has(method)


## Every mark's verb a script for format [param format_key] may use: each of its definition's parts' `MARKS` and `REGIONS`, then
## [param own_script]'s (the format's own) - a verb written with a space (`new tab`) said with any space there, one opening with
## `/` a closing mark.
static func verbs(format_key: String, own_script: Script = null) -> PackedStringArray:
	var out := PackedStringArray()
	var scripts := _scripts_of(format_key, own_script)
	var told := _told_of(format_key, own_script)
	for n in scripts.size():
		var consts := (scripts[n] as Script).get_script_constant_map()
		for verb: Variant in marks_of(scripts[n], told[n]):
			out.append(String(verb))
		for verb: Variant in consts.get("REGIONS", {}):
			out.append(String(verb))
	return out


## The scripts a script for format [param format_key] is read by: its definition's parts', then [param own_script].
static func _scripts_of(format_key: String, own_script: Script) -> Array:
	var scripts: Array = []
	for p: Variant in (Format.REGISTRY.get(format_key, {}) as Dictionary).get("parts", []):
		var path := FormatPart.script_of(String((p as Dictionary).get("part", "")) if p is Dictionary else "")
		if not path.is_empty():
			scripts.append(load(path))
	if own_script != null:
		scripts.append(own_script)
	return scripts


## What each of [method _scripts_of]'s scripts is told by the definition (its entry's `settings`; {} for the format's own).
static func _told_of(format_key: String, own_script: Script) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Variant in (Format.REGISTRY.get(format_key, {}) as Dictionary).get("parts", []):
		var entry: Dictionary = p if p is Dictionary else {}
		if not FormatPart.script_of(String(entry.get("part", ""))).is_empty():
			out.append(entry.get("settings", {}) if entry.get("settings") is Dictionary else {})
	if own_script != null:
		out.append({})
	return out


## The marks part script [param script] answers, told [param settings] by its definition: its `MARKS`, and those its settings
## name where it says them (its static `marks_named(settings)`, `{verb: handler}`: a part whose marks are data, [StatesPart]).
static func marks_of(script: Script, settings: Dictionary) -> Dictionary:
	var out: Dictionary = (script.get_script_constant_map().get("MARKS", {}) as Dictionary).duplicate()
	if answers(script, "marks_named"):
		out.merge(script.call("marks_named", settings) as Dictionary)
	return out


## The pattern of an own-line mark for [param marks] ([method verbs]): group 1 the verb as written, 2 what follows its colon -
## or, [param named], 2 the mark's name (`<!-- draw #fig: ... -->`) and 3 what follows its colon.
static func mark_pattern(marks: PackedStringArray, named := false) -> String:
	var forms := PackedStringArray()
	var by_length := Array(marks)
	by_length.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	for verb: Variant in by_length:
		var v := String(verb)
		var lead := ""
		if v.begins_with("/"):
			lead = "/\\s*"
			v = v.substr(1)
		var words := PackedStringArray()
		for w in v.split(" ", false):
			words.append(_escaped(String(w)))
		forms.append(lead + "\\s+".join(words))
	return "^\\s*<!--\\s*(" + "|".join(forms) + ")" + ("(?:\\s+#([\\w-]+))?" if named else "") \
		+ "\\s*(?::\\s*((?:(?!-->)[\\s\\S])*?))?\\s*-->\\s*$"


static func _escaped(word: String) -> String:
	var out := ""
	for ch in word:
		out += ("\\" + ch) if ch in ".^$*+?()[]{}|\\" else ch
	return out


## What a script for format [param format_key] is read by, gathered once ([method blocks]): its definition's parts' scripts then
## [param own_script]; the fences they read (`FENCES`, `{name: its static reader(lines, classify)}`) and the regions (`REGIONS`,
## `{verb: its static reader(arg, lines)}`: opened by an own-line mark of that verb, closed by its `/verb`, by another own-line
## mark or by the end); what answers each mark (`MARKS` as `{verb: handler}`) and block (`BLOCKS`) for [method each_block]; the
## patterns a fence opens with and an own-line mark is ([method mark_pattern] of [method verbs]). The own script's options say how
## its lines are read, each off where it says nothing: `VOICE` (its voice comments' verbs), `IN_PARA` (the kinds of line kept in
## the paragraph round them - `voice`, `speaker`, `note`, `heard`), `NAMED` (a mark may carry a `#name`), `JOINED` (a paragraph
## says whether it opens on the line straight after an own-line block, `joined`), `PARA_JOIN` and `PARA_STRIP` (a paragraph's
## lines joined by that, a line break where it says none, each stripped), `RUNS_OVER` (the verbs whose own-line marks may run over
## several lines; any comment where it names none), `RUN_RAW` (a comment over several lines joined as written, every line of it
## kept), `LINES` (an own-line block keeps its `line`) and `PASSAGES` (the script is passages, [method _passages]).
static func grammar(format_key: String, own_script: Script = null) -> Dictionary:
	var key := "%s|%s" % [format_key, own_script.resource_path if own_script != null else ""]
	if _grammars.has(key):
		return _grammars[key]
	var scripts := _scripts_of(format_key, own_script)
	var fences := {}
	var regions := {}
	var marks := {}
	var kinds := {}
	var told := _told_of(format_key, own_script)
	for n in scripts.size():
		var sc: Script = scripts[n]
		var consts := sc.get_script_constant_map()
		var f: Dictionary = consts.get("FENCES", {})
		for name: Variant in f:
			fences[String(name)] = [sc, String(f[name])]
		var r: Dictionary = consts.get("REGIONS", {})
		for name: Variant in r:
			regions[String(name)] = [sc, String(r[name])]
		var m := marks_of(sc, told[n])
		for verb: Variant in m:
			marks[String(verb).replace(" ", "")] = [sc, String(m[verb])]
		var bl: Dictionary = consts.get("BLOCKS", {})
		for kind: Variant in bl:
			kinds[String(kind)] = [sc, String(bl[kind])]
	# (a script's voice comments, kept on their own line: its own `VOICE` verbs where it names them)
	var own: Dictionary = own_script.get_script_constant_map() if own_script != null else {}
	var voiced := VOICE_LINE
	if own.has("VOICE"):
		voiced = "^\\s*(?:<!--\\s*(?:%s)\\b(?:(?!-->)[\\s\\S])*?-->\\s*)+$" % "|".join(PackedStringArray(own["VOICE"]))
	var said := verbs(format_key, own_script)
	var g := {"scripts": scripts, "fences": fences, "regions": regions, "marks": marks, "kinds": kinds, "own": own_script,
		"open": "^\\s*```\\s*(%s)\\s*$" % "|".join(PackedStringArray(fences.keys())),
		"mark": mark_pattern(said, bool(own.get("NAMED", false))) if not said.is_empty() else "", "voice": voiced,
		"in_para": PackedStringArray(own.get("IN_PARA", [])), "named": bool(own.get("NAMED", false)),
		"joined": bool(own.get("JOINED", false)), "para_join": String(own.get("PARA_JOIN", "\n")),
		"para_strip": bool(own.get("PARA_STRIP", false)), "runs_over": PackedStringArray(own.get("RUNS_OVER", [])),
		"run_raw": bool(own.get("RUN_RAW", false)), "lines": bool(own.get("LINES", false)),
		"passages": bool(own.get("PASSAGES", false))}
	_grammars[key] = g
	return g


static var _grammars := {}


## Script [param body] as blocks, in order, as grammar [param g] reads it ([method grammar]): `{kind: "para", text}`, `{kind:
## "speaker", name}`, `{kind: "heard", band}`, `{kind: "voice", text}` (an own-line hesitation or delivery), `{kind: "mark", verb,
## arg}`, what a part reads a line as (its `classify(line)`), a fence as (its `FENCES`) and a region as (its `REGIONS`). Notes are
## dropped. A line a part reads that says `runs` is one block with the lines of its kind straight after it (`lines`, each its
## `text`); one that says `opens` begins a paragraph its plain lines go on (`text`, its own first). [param whole]: the body read
## with its frontmatter.
static func blocks(body: String, g: Dictionary, whole := false) -> Array:
	var src := body if whole else Manuscript.strip_frontmatter(body)
	if bool(g.get("passages", false)):
		return _passages(src, g)
	var out: Array = []
	var p := {"lines": [], "head": {}, "joined": false}  # the paragraph being read
	var run := {}  # the run being read (a part's line that says `runs`)
	var fence := ""
	var fenced := PackedStringArray()
	var region := ""
	var region_arg := ""
	var regioned := PackedStringArray()
	var after_block := false  # the line before was an own-line block
	var in_para: PackedStringArray = g.get("in_para", PackedStringArray())
	var strip := bool(g.get("para_strip", false))
	var regions: Dictionary = g.get("regions", {})
	for line in _logical_lines(src, g):
		var s := String(line)
		if not fence.is_empty():
			if Manuscript._rx(FENCE_CLOSE).search(s) != null:
				_end_fence(out, fence, fenced, g)
				fence = ""
				fenced = PackedStringArray()
			else:
				fenced.append(s)
			continue
		if not region.is_empty():
			if Manuscript._rx("^\\s*<!--\\s*/" + _escaped(region) + "\\s*-->\\s*$").search(s) != null:
				_end_region(out, region, region_arg, regioned, g)
				region = ""
				continue
			var other := _mark_of(s, g)
			if other.is_empty() or String(other["verb"]) == region:
				regioned.append(s)
				continue
			_end_region(out, region, region_arg, regioned, g)
			region = ""
		var fo := Manuscript._rx(String(g["open"])).search(s) if not (g["fences"] as Dictionary).is_empty() else null
		if fo != null:
			_end_run(out, run)
			run = {}
			_end_para(out, p, g)
			fence = fo.get_string(1)
			after_block = false
			continue
		var b := classify(s, g)
		var kind := String(b.get("kind", ""))
		if kind == "mark" and regions.has(String(b["verb"])):
			_end_run(out, run)
			run = {}
			_end_para(out, p, g)
			region = String(b["verb"])
			region_arg = String(b["arg"])
			regioned = PackedStringArray()
			after_block = false
			continue
		if b.is_empty() or in_para.has(kind):
			_end_run(out, run)
			run = {}
			if (p["lines"] as Array).is_empty():
				p["joined"] = after_block
			(p["lines"] as Array).append(s.strip_edges() if strip else s)
			continue
		if bool(b.get("runs", false)):
			_end_para(out, p, g)
			if run.is_empty() or String(run["kind"]) != kind:
				_end_run(out, run)
				run = b.duplicate()
				run.erase("runs")
				run.erase("text")
				run["lines"] = []
			(run["lines"] as Array).append(String(b.get("text", "")))
			after_block = false
			continue
		_end_run(out, run)
		run = {}
		_end_para(out, p, g)
		if bool(b.get("opens", false)):
			var head := b.duplicate()
			head.erase("opens")
			head.erase("text")
			p["head"] = head
			(p["lines"] as Array).append(String(b.get("text", "")))
			continue
		after_block = not kind in ["blank", "note"]
		if after_block:
			if bool(g.get("lines", false)):
				b["line"] = s
			out.append(b)
	_end_run(out, run)
	_end_para(out, p, g)
	if not region.is_empty():
		_end_region(out, region, region_arg, regioned, g)
	if not fence.is_empty():
		_end_fence(out, fence, fenced, g)
	return out


## Script [param src] as passages ([method blocks], for a grammar that says `PASSAGES`): each line kept as written - blank lines,
## cues, notes, a comment over several lines - in a passage, `{kind: "passage", text}`, before each cut and after the last (one
## with no lines too); a cut an own-line mark or a line a part reads ([method classify]).
static func _passages(src: String, g: Dictionary) -> Array:
	var out: Array = []
	var lines := PackedStringArray()
	for line in src.split("\n"):
		var s := String(line)
		var b := _mark_of(s, g)
		if b.is_empty():
			b = _classified(s, g)
		if b.is_empty():
			lines.append(s)
			continue
		out.append({"kind": "passage", "text": "\n".join(lines)})
		lines = PackedStringArray()
		if bool(g.get("lines", false)):
			b["line"] = s
		out.append(b)
	out.append({"kind": "passage", "text": "\n".join(lines)})
	return out


## [param src]'s lines, a comment that runs over several lines joined into one - outside a fenced block, whose lines are kept as
## they are. Where grammar [param g] names the verbs that run over (`runs_over`), only an own-line mark of one does; where it says
## `run_raw`, every line of the comment is kept as written (a space for each line break).
static func _logical_lines(src: String, g: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var held := ""
	var fenced := false
	var opens := not (g["fences"] as Dictionary).is_empty()
	var raw := bool(g.get("run_raw", false))
	var over: PackedStringArray = g.get("runs_over", PackedStringArray())
	var starts := ""
	if not over.is_empty():
		var forms := PackedStringArray()
		for verb in over:
			forms.append(_escaped(String(verb)))
		starts = "^\\s*<!--\\s*(?:%s)\\b" % "|".join(forms)
	for line in src.split("\n"):
		var s := String(line)
		if not held.is_empty():
			if raw:
				held += " " + s
				if not _unclosed(held):
					out.append(held)
					held = ""
			else:
				held += " " + s.strip_edges()
				if s.contains("-->"):
					out.append(held)
					held = ""
			continue
		if opens and Manuscript._rx(String(g["open"])).search(s) != null and not fenced:
			fenced = true
			out.append(s)
			continue
		if fenced:
			if Manuscript._rx(FENCE_CLOSE).search(s) != null:
				fenced = false
			out.append(s)
			continue
		var runs := false
		if not starts.is_empty():
			runs = Manuscript._rx(starts).search(s) != null and not s.contains("-->")
		elif raw:
			runs = _unclosed(s)
		else:
			var open := s.rfind("<!--")
			runs = open >= 0 and s.find("-->", open) < 0
		if runs:
			held = s
			continue
		out.append(s)
	if not held.is_empty():
		out.append(held)
	return out


## Does [param s] end inside a comment (each comment closed by the first `-->` after it)?
static func _unclosed(s: String) -> bool:
	var at := 0
	while true:
		var o := s.find("<!--", at)
		if o < 0:
			return false
		var c := s.find("-->", o + 4)
		if c < 0:
			return true
		at = c + 3
	return false


## A fenced block's blocks, as the part that reads that fence reads them ([param lines], its reader handed [method classify] for
## the lines it leaves as lines).
static func _end_fence(out: Array, fence: String, lines: PackedStringArray, g: Dictionary) -> void:
	var r: Array = (g["fences"] as Dictionary).get(fence, [])
	if r.is_empty():
		return
	out.append_array((r[0] as Script).call(String(r[1]), lines, func(line: String) -> Dictionary: return classify(line, g)))


## A region's blocks, as the part that reads it reads them: [param arg] what its opening mark said, [param lines] its lines.
static func _end_region(out: Array, verb: String, arg: String, lines: PackedStringArray, g: Dictionary) -> void:
	var r: Array = (g["regions"] as Dictionary).get(verb, [])
	if not r.is_empty():
		out.append_array((r[0] as Script).call(String(r[1]), arg, lines))


## What one line is, as grammar [param g] reads it: a block ({} for a line of a paragraph; `blank` and `note` for what ends one
## and is dropped) - a speaker cue, `heard:`, an own-line mark, what a part reads it as (its `classify(line)`), a voice mark.
static func classify(s: String, g: Dictionary) -> Dictionary:
	if s.strip_edges().is_empty():
		return {"kind": "blank"}
	var who := Manuscript.speaker_of_line(s)
	if not who.is_empty():
		return {"kind": "speaker", "name": who}
	var hd := Manuscript._rx(HEARD_LINE).search(s)
	if hd != null:
		return {"kind": "heard", "band": hd.get_string(1).to_lower()}
	var m := _mark_of(s, g)
	if not m.is_empty():
		return m
	var b := _classified(s, g)
	if not b.is_empty():
		return b
	if Manuscript._rx(String(g.get("voice", VOICE_LINE))).search(s) != null:
		return {"kind": "voice", "text": s.strip_edges()}
	if Manuscript._rx("^\\s*(?:<!--(?:(?!-->)[\\s\\S])*?-->\\s*)+$").search(s) != null:
		return {"kind": "note"}
	return {}


## Line [param s] as an own-line mark of grammar [param g]: `{kind: "mark", verb, arg}` (and its `name` where the grammar says
## `named`), {} for any other line.
static func _mark_of(s: String, g: Dictionary) -> Dictionary:
	var pattern := String(g.get("mark", ""))
	if pattern.is_empty():
		return {}
	var m := Manuscript._rx(pattern).search(s)
	if m == null:
		return {}
	var verb := m.get_string(1).replace(" ", "").to_lower()
	if bool(g.get("named", false)):
		return {"kind": "mark", "verb": verb, "name": m.get_string(2), "arg": m.get_string(3).strip_edges()}
	return {"kind": "mark", "verb": verb, "arg": m.get_string(2).strip_edges()}


## Line [param s] as the first of grammar [param g]'s parts that reads it reads it (its `classify(line)`), {} where none does.
static func _classified(s: String, g: Dictionary) -> Dictionary:
	for sc: Variant in g["scripts"]:
		if answers(sc, "classify"):
			var b: Dictionary = (sc as Script).call("classify", s)
			if not b.is_empty():
				return b
	return {}


## The paragraph [param p] read so far, as a block: its lines joined as grammar [param g] says (`para_join`), a `para` or the kind
## of the line that opened it (`head`) - and read afresh.
static func _end_para(out: Array, p: Dictionary, g: Dictionary) -> void:
	var lines: Array = p["lines"]
	if lines.is_empty():
		return
	var head: Dictionary = p["head"]
	var b: Dictionary = head.duplicate() if not head.is_empty() else {"kind": "para"}
	b["text"] = String(g.get("para_join", "\n")).join(PackedStringArray(lines))
	if bool(g.get("joined", false)) and head.is_empty():
		b["joined"] = bool(p["joined"])
	out.append(b)
	p["lines"] = []
	p["head"] = {}
	p["joined"] = false


## The run [param run] read so far as its block ({} for none).
static func _end_run(out: Array, run: Dictionary) -> void:
	if not run.is_empty():
		out.append(run)


## Blocks [param all] (as [method blocks] reads them on grammar [param g]) walked in order with a reader's own [param state]:
## each handed to what answers it - a mark's verb in a part's `MARKS`, any other block's kind in its `BLOCKS` - as `(state, block,
## index)`, a block nothing answers passed by. A grammar's own script that answers `before_block(state, block, index)` sees each
## answered block first, and false passes it by.
static func each_block(all: Array, g: Dictionary, state: Object) -> void:
	var own: Script = g.get("own")
	var first := own != null and answers(own, "before_block")
	var marks: Dictionary = g.get("marks", {})
	var kinds: Dictionary = g.get("kinds", {})
	for bi in all.size():
		var blk: Dictionary = all[bi]
		var kind := String(blk["kind"])
		var h: Array = marks.get(String(blk.get("verb", "")), []) if kind == "mark" else kinds.get(kind, [])
		if h.is_empty():
			continue
		if first and not bool(own.call("before_block", state, blk, bi)):
			continue
		(h[0] as Script).call(String(h[1]), state, blk, bi)
