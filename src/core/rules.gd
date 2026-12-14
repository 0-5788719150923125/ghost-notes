extends RefCounted
class_name Rules

## Rules - what the agents are told, kept as text a person reads: `rules/<group>/<role>.md`. The code decides
## when a rule applies and fills in what it knows; the words are here.
##
## A file is its parts, each under a heading that names it: `# prompt`, or `# replies.closed` for an entry of a map of
## words - the name the code asks by ("table/diorama.replies.closed"). Under a heading are the words as the agent reads
## them, written as Markdown is:
##
##   - WRAPPED LINES ARE ONE LINE: a line break inside a paragraph is a space, and the spaces a line starts with mean nothing.
##   - A BLANK LINE IS A BLANK LINE (several are one; a part begins and ends with none).
##   - A LIST'S ITEMS ARE A LINE EACH: after a blank line, a line starting `- `, `* ` or `1. ` begins a list, and so does
##     each such line after it; an item's wrapped lines join it. Inside a paragraph a line starting so is only wrapped.
##   - A FENCED BLOCK (``` alone on the line before it and the line after) is read line for line as written, its spaces
##     kept; the fences are not sent. A block that holds ``` takes a longer fence.
##   - A LINE THAT IS ONLY A TAG STANDS ALONE: it joins no paragraph, and a tag that prints nothing takes its line with it.
##
## The tags are a little of Mustache's:
##
##   {{name}}                     a value the code gives; alone on its line, a block the code makes (a list, a line each)
##   {{#flag}}...{{/flag}}        there only when the flag is true (or a text, a list or a number that is not empty)
##   {{^flag}}...{{/flag}}        only when it is not
##   {{#each rows}}...{{/each}}   the lines between, once for each entry of a list the code gives, the entry's own fields
##                                filled in (`{{it}}` an entry that is no map)
##   {{> part}}                   another part of this file - or of another, `{{> table/reader.moves}}`
##   {{! why }}                   a comment, read by nobody: every rule's reason, above it. It may run over lines and name tags.
##
## A section inside a paragraph closes in it. One round whole lines has its tags alone on their lines, where several may
## open together (`{{#tools}}{{^cardless}}`: all must hold) and close together. `{{#each}}`, `{{>}}` and `{{!}}` only
## stand alone.
##
## Three maps of words are every role's alike, each entry a part:
##
##   tools.<key>   each tool the role's toolset serves ([AgentToolset]), by its row's key: its `label`, its `blurb` (what the
##                 agent reads of it) and `args.<path>`, each argument's words (`args.places.thing`: `thing` in each item of
##                 `places`)
##   replies.<name>   what the toolset answers, each by the name its code asks for ([method AgentToolset.reply])
##   job.<name>    what the role's job is, said to the person ([method job]: `again`, what the ⟳ on its Pipeline row does)
##
## Nothing is filled in silently: a name the code did not give is left as `{{name}}` and said in [member missing], which
## the test holds empty (tests/core/rules_unit.gd), as it holds every file to read. A file that cannot be read - a
## section never closed, words before the first heading - is an error naming its line, and reads as no parts.

const DIR := "res://rules"
const EXT := ".md"

enum {LINE, BLANK, INSERT, IF, EACH, PARTIAL}


## One piece of a part, in the order written.
class Piece:
	var kind := LINE
	## A LINE's words (a fenced block's, its lines); an INSERT's, IF's and EACH's name; a PARTIAL's path.
	var text := ""
	## Whether an IF's flag must hold.
	var want := true
	## What an IF or an EACH holds.
	var kids: Array[Piece] = []

	static func of(kind_: int, text_ := "", want_ := true) -> Piece:
		var p := Piece.new()
		p.kind = kind_
		p.text = text_
		p.want = want_
		return p


## The words under one heading.
class Part:
	var pieces: Array[Piece] = []


## Every name a render could not fill, as "file.part: name", since the last [method clear].
static var missing := PackedStringArray()
static var _files := {}
## Held round the files read and what is missing: a toolset may answer on a worker.
static var _lock := Mutex.new()


## The words at [param path] ("table/set_dresser.prompt": the file, then the part's name) as the agent reads them, with
## [param vars] filled in.
static func say(path: String, vars: Dictionary = {}) -> String:
	var part := _part(path)
	if part == null:
		return ""
	var out := []
	_render(part.pieces, vars, path, out)
	var lines := PackedStringArray()
	var gap := false
	for line: Variant in out:
		if line == null:
			gap = not lines.is_empty()
		else:
			if gap:
				lines.append("")
			gap = false
			lines.append(String(line))
	return "\n".join(lines)


## What the role [param role] ("sound/designer") says of its job to the person: its `job` entry [param name] (`again`, what
## the ⟳ on its Pipeline row does), with [param vars] filled in.
static func job(role: String, name := "again", vars: Dictionary = {}) -> String:
	return say("%s.job.%s" % [role, name], vars)


## Whether [param path] is written: a part ("table/diorama.replies.closed"), or a map with an entry ("table/diorama.replies").
## Nothing is said missing.
static func has(path: String) -> bool:
	var parts := _load(_file_of(path))
	var key := _key_of(path)
	if parts.has(key):
		return true
	for name: String in parts:
		if name.begins_with(key + "."):
			return true
	return false


## Whether there is a rules file [param file] ("table/diorama"), or one held in its place ([method hold]).
static func is_there(file: String) -> bool:
	_lock.lock()
	var held := _files.has(file) and not (_files[file] as Dictionary).is_empty()
	_lock.unlock()
	return held or FileAccess.file_exists(file_path(file))


## The parts under [param path], each by the rest of its name: a map's entries ("table/diorama.tools.place.args": each
## argument's path), or a file's every part ("table/diorama").
static func names(path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var key := _key_of(path)
	for name: String in _load(_file_of(path)):
		if key.is_empty():
			out.append(name)
		elif name.begins_with(key + "."):
			out.append(name.substr(key.length() + 1))
	return out


## The part at [param path] as written, its wrapped lines one line and nothing filled in; "" (and said in [member missing])
## where nothing is.
static func written(path: String) -> String:
	var part := _part(path)
	if part == null:
		return ""
	var out := []
	_written(part.pieces, out)
	return "\n".join(PackedStringArray(out)).strip_edges()


## Where the rules file [param file] ("table/diorama") is kept.
static func file_path(file: String) -> String:
	return DIR.path_join(file + EXT)


## [param text] held as the rules file [param file] in place of reading one: a test's fixture. What is wrong with it; ""
## for nothing.
static func hold(file: String, text: String) -> String:
	var got := parse(text)
	_lock.lock()
	_files[file] = got["parts"]
	_lock.unlock()
	return String(got["error"])


## Forget what was read and what was missing: the next [method say] reads the files again.
static func clear() -> void:
	_lock.lock()
	_files.clear()
	missing.clear()
	_lock.unlock()


## [param text] read as a rules file: `{parts: {name: Part}, error: ""}` - or no parts, and what is wrong on which line.
static func parse(text: String) -> Dictionary:
	var reader := _Reader.new()
	reader.read(text)
	return {"parts": reader.parts if reader.error.is_empty() else {}, "error": reader.error}


## Whether [param v] counts as set: true, a number not 0, a word, list or map not empty, anything else not null.
static func truthy(v: Variant) -> bool:
	if v is bool:
		return v
	if v is String or v is StringName:
		return not String(v).is_empty()
	if v is int or v is float:
		return v != 0
	if v is Dictionary:
		return not (v as Dictionary).is_empty()
	if v is Array or v is PackedStringArray:
		return not Array(v).is_empty()
	return v != null


## [param text] with [param vars] filled in: sections first (innermost out), then names.
static func fill(text: String, vars: Dictionary, where := "") -> String:
	if not text.contains("{{"):
		return text
	var s := _rx_alone.sub(text, "$1", true)
	while true:
		var m := _rx_section.search(s)
		if m == null:
			break
		var on := truthy(vars.get(m.get_string(2)))
		var keep := on if m.get_string(1) == "#" else not on
		s = s.substr(0, m.get_start()) + (m.get_string(3) if keep else "") + s.substr(m.get_end())
	var out := ""
	var at := 0
	for m in _rx_name.search_all(s):
		var name := m.get_string(1)
		out += s.substr(at, m.get_start() - at)
		if vars.has(name):
			out += str(vars[name])
		else:
			out += m.get_string()
			_miss("%s: %s" % [where, name])
		at = m.get_end()
	return out + s.substr(at)


static var _rx_alone := RegEx.create_from_string("(?m)^[ \\t]*(\\{\\{[#^/][\\w-]+\\}\\})[ \\t]*\\n")
static var _rx_section := RegEx.create_from_string("(?s)\\{\\{([#^])([\\w-]+)\\}\\}((?:(?!\\{\\{[#^]).)*?)\\{\\{/\\2\\}\\}")
static var _rx_name := RegEx.create_from_string("\\{\\{([\\w-]+)\\}\\}")
static var _rx_key := RegEx.create_from_string("^[\\w:-]+(?:\\.[\\w:-]+)*$")
static var _rx_fence := RegEx.create_from_string("^(`{3,})[\\w-]*$")
static var _rx_opens := RegEx.create_from_string("^(?:\\{\\{[#^][\\w-]+\\}\\}|\\{\\{#each [\\w-]+\\}\\})+$")
static var _rx_open := RegEx.create_from_string("\\{\\{(#each |[#^])([\\w-]+)\\}\\}")
static var _rx_closes := RegEx.create_from_string("^(?:\\{\\{/[\\w-]+\\}\\})+$")
static var _rx_close := RegEx.create_from_string("\\{\\{/([\\w-]+)\\}\\}")
static var _rx_partial := RegEx.create_from_string("^\\{\\{> ?([\\w/.:-]+)\\}\\}$")
static var _rx_lone := RegEx.create_from_string("^\\{\\{([\\w-]+)\\}\\}$")
static var _rx_item := RegEx.create_from_string("^(?:[-*]|\\d+[.)]) ")
static var _rx_tag := RegEx.create_from_string("\\{\\{([#^/])([\\w-]+)\\}\\}")
static var _rx_block_only := RegEx.create_from_string("\\{\\{(?:#each |>|!)")


## The file a path names: "table/diorama" of "table/diorama.replies.closed".
static func _file_of(path: String) -> String:
	var cut := path.find(".", path.rfind("/") + 1)
	return path if cut < 0 else path.substr(0, cut)


## The part a path names: "replies.closed" of "table/diorama.replies.closed"; "" for a file's own path.
static func _key_of(path: String) -> String:
	var cut := path.find(".", path.rfind("/") + 1)
	return "" if cut < 0 else path.substr(cut + 1)


## The part at [param path]; null, said in [member missing], where nothing is or a map of parts is.
static func _part(path: String) -> Part:
	var file := _file_of(path)
	var key := _key_of(path)
	var parts := _load(file)
	if parts.has(key):
		return parts[key]
	if not key.is_empty() and has(path):
		_miss("%s: a map of words, not words" % path)
	else:
		_miss("%s: no part called \"%s\"" % [file, key])
	return null


## A rules file's parts by name, read once: `{name: Part}`. `{}` (and an error) when it cannot be read.
static func _load(file: String) -> Dictionary:
	_lock.lock()
	if _files.has(file):
		var held: Dictionary = _files[file]
		_lock.unlock()
		return held
	var text := FileAccess.get_file_as_string(file_path(file))
	var got := parse(text)
	if not String(got["error"]).is_empty():
		push_error("rules: %s - %s" % [file_path(file), String(got["error"])])
		_miss("%s: cannot be read - %s" % [file, String(got["error"])])
	elif text.is_empty():
		_miss("%s: no such file" % file)
	var parts: Dictionary = got["parts"]
	_files[file] = parts
	_lock.unlock()
	return parts


## [param pieces] as the agent reads them, onto [param out]: a line each, null where a blank line is.
static func _render(pieces: Array[Piece], vars: Dictionary, where: String, out: Array) -> void:
	for p in pieces:
		match p.kind:
			LINE:
				var line := fill(p.text, vars, where)
				out.append(null if line.is_empty() else line)
			BLANK:
				out.append(null)
			INSERT:
				if not vars.has(p.text):
					_miss("%s: %s" % [where, p.text])
					out.append("{{%s}}" % p.text)
					continue
				var v: Variant = vars[p.text]
				var block := "\n".join(v) if v is PackedStringArray or v is Array else str(v)
				out.append(null if block.is_empty() else block)
			IF:
				if truthy(vars.get(p.text)) == p.want:
					_render(p.kids, vars, where, out)
			EACH:
				var list: Variant = vars.get(p.text)
				if not (list is Array):
					_miss("%s: %s (a list)" % [where, p.text])
					continue
				for e: Variant in list:
					var mine := vars.duplicate()
					if e is Dictionary:
						mine.merge(e, true)
					else:
						mine["it"] = e
					_render(p.kids, mine, where, out)
			PARTIAL:
				var path := p.text if p.text.contains("/") else _file_of(where) + "." + p.text
				var part := _part(path)
				if part != null:
					_render(part.pieces, vars, path, out)


## [param pieces] as written, onto [param out], a line each.
static func _written(pieces: Array[Piece], out: Array) -> void:
	for p in pieces:
		match p.kind:
			LINE:
				out.append(p.text)
			BLANK:
				if not out.is_empty() and out[-1] != "":
					out.append("")
			INSERT:
				out.append("{{%s}}" % p.text)
			PARTIAL:
				out.append("{{> %s}}" % p.text)
			_:
				_written(p.kids, out)


## [param line] said in [member missing].
static func _miss(line: String) -> void:
	_lock.lock()
	missing.append(line)
	_lock.unlock()


## A rules file read line by line into its parts.
class _Reader:
	var parts := {}
	var error := ""
	var _part: Part = null
	## The sections open, innermost last, and the line each opened on.
	var _open: Array[Piece] = []
	var _open_at := PackedInt32Array()
	## The paragraph being read, a line each, and whether it is a list's item.
	var _para := PackedStringArray()
	var _listed := false

	func read(text: String) -> void:
		var fence := 0
		var fenced := 0
		var lit := PackedStringArray()
		var depth := 0
		var commented := 0
		var n := 0
		for raw in text.split("\n"):
			n += 1
			var s := raw.strip_edges()
			if depth > 0:
				depth = _comment(s, depth, n)
			elif fence > 0:
				if s.length() >= fence and s.count("`") == s.length():
					_line("\n".join(lit), fenced)
					fence = 0
					lit.clear()
				else:
					lit.append(raw.strip_edges(false, true))
			elif s.begins_with("{{!"):
				_flush(n)
				commented = n
				depth = _comment(s, 0, n)
			elif raw.begins_with("# "):
				_heading(raw.substr(2).strip_edges(), n)
			elif _part == null:
				if not s.is_empty():
					_fail(n, "words before the first heading")
			elif s.is_empty():
				_flush(n)
				_add(Piece.of(BLANK))
			elif Rules._rx_fence.search(s) != null:
				_flush(n)
				fence = Rules._rx_fence.search(s).get_string(1).length()
				fenced = n
			elif Rules._rx_opens.search(s) != null:
				_flush(n)
				for m in Rules._rx_open.search_all(s):
					_open.append(Piece.of(EACH if m.get_string(1) == "#each " else IF, m.get_string(2), m.get_string(1) != "^"))
					_open_at.append(n)
			elif Rules._rx_closes.search(s) != null:
				_flush(n)
				for m in Rules._rx_close.search_all(s):
					_close(m.get_string(1), n)
			elif Rules._rx_partial.search(s) != null:
				_flush(n)
				_add(Piece.of(PARTIAL, Rules._rx_partial.search(s).get_string(1)))
			elif Rules._rx_lone.search(s) != null:
				_flush(n)
				_add(Piece.of(INSERT, Rules._rx_lone.search(s).get_string(1)))
			elif not _para.is_empty() and not (_listed and Rules._rx_item.search(s) != null):
				_para.append(s)
			else:
				_flush(n)
				_para.append(s)
				_listed = Rules._rx_item.search(s) != null
			if not error.is_empty():
				return
		_flush(n)
		_trim()
		if depth > 0:
			_fail(commented, "a comment is never closed")
		elif fence > 0:
			_fail(fenced, "a fenced block is never closed")
		elif not _open.is_empty():
			_fail(_open_at[-1], "`%s` is opened and never closed" % _open[-1].text)

	func _fail(n: int, what: String) -> void:
		if error.is_empty():
			error = "line %d: %s" % [n, what]

	func _add(piece: Piece) -> void:
		if _open.is_empty():
			_part.pieces.append(piece)
		else:
			_open[-1].kids.append(piece)

	## The part read so far without the blank lines it begins and ends with.
	func _trim() -> void:
		if _part == null:
			return
		while not _part.pieces.is_empty() and _part.pieces[0].kind == BLANK:
			_part.pieces.remove_at(0)
		while not _part.pieces.is_empty() and _part.pieces[-1].kind == BLANK:
			_part.pieces.remove_at(_part.pieces.size() - 1)

	## The paragraph read so far, as one line.
	func _flush(n: int) -> void:
		if not _para.is_empty():
			_line(" ".join(_para), n)
			_para.clear()

	## [param text] as a line of the part, its own sections each closed in it.
	func _line(text: String, n: int) -> void:
		if Rules._rx_block_only.search(text) != null:
			_fail(n, "`{{#each}}`, `{{>}}` and `{{!}}` stand alone on their lines")
		var open := PackedStringArray()
		for m in Rules._rx_tag.search_all(text):
			if m.get_string(1) != "/":
				open.append(m.get_string(2))
			elif open.is_empty() or open[-1] != m.get_string(2):
				_fail(n, "`{{/%s}}` closes nothing in its own lines" % m.get_string(2))
				return
			else:
				open.remove_at(open.size() - 1)
		if not open.is_empty():
			_fail(n, "`%s` is opened and not closed in its own lines (a section round whole lines has its tags alone on theirs)"
				% open[-1])
		_add(Piece.of(LINE, text))

	func _heading(key: String, n: int) -> void:
		_flush(n)
		if not _open.is_empty():
			_fail(_open_at[-1], "`%s` is opened and never closed" % _open[-1].text)
		elif Rules._rx_key.search(key) == null:
			_fail(n, "a heading names a part (`# name` or `# map.entry`), and \"%s\" is no name" % key)
		elif parts.has(key):
			_fail(n, "the part `%s` is written twice" % key)
		else:
			_trim()
			_part = Part.new()
			parts[key] = _part

	func _close(name: String, n: int) -> void:
		if _open.is_empty():
			_fail(n, "`{{/%s}}` closes nothing" % name)
			return
		var piece: Piece = _open.pop_back()
		var at := _open_at[-1]
		_open_at.remove_at(_open_at.size() - 1)
		if name != ("each" if piece.kind == EACH else piece.text):
			_fail(n, "`{{/%s}}` closes `%s`, opened on line %d" % [name, piece.text, at])
			return
		_add(piece)

	## How deep a comment still is after its line [param s], entered [param depth] deep: each `{{` in it a level and each
	## `}}` one back, so a comment may name tags; 0 where it closes, which ends its line.
	func _comment(s: String, depth: int, n: int) -> int:
		var at := 0
		while true:
			var a := s.find("{{", at)
			var b := s.find("}}", at)
			if a < 0 and b < 0:
				break
			if a >= 0 and (b < 0 or a < b):
				depth += 1
				at = a + 2
			else:
				depth -= 1
				at = b + 2
				if depth == 0:
					if not s.substr(at).strip_edges().is_empty():
						_fail(n, "words after a comment's end")
					break
		return depth
