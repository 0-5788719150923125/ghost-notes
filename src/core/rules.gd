extends RefCounted
class_name Rules

## Rules - what the agents are told, kept as text a person reads: `rules/<group>/<role>.yaml`. The code decides
## when a rule applies and fills in what it knows; the words are here.
##
## A file is a map of parts. A part is the text itself, or a list of items read in order, each one or more lines
## of what the agent reads (joined by line breaks):
##
##   - This episode                       a line, as it is
##   - ""                                 an empty line
##   - >-                                 a paragraph, folded from as many lines of the file as it takes
##       You are the SET dresser ...
##   - {when: box, say: ...}              only when the code's flag is true; "!box" only when it is not;
##                                        a list, only when all are
##   - {insert: tables}                   a block the code makes - a registry's words, a list of earlier
##                                        episodes
##   - {include: moves}                   another part of this file - or of another, "table/reader.moves"
##   - {each: zones, say: ...}            the line once for each entry of a list the code gives, the
##                                        entry's own fields filled in
##
## Inside the words, a little of Mustache's: `{{name}}` is a value the code gives; `{{#flag}}...{{/flag}}` is
## there only when the flag is true (or a text that is not empty), `{{^flag}}...{{/flag}}` only when it is not;
## a tag alone on its line takes its line with it. Every rule's reason is a `#` comment above it.
##
## Three parts are maps, each entry words of its own, reached by a path past the part ("table/diorama.replies.closed"):
##
##   tools     each tool the role's toolset serves ([AgentToolset]), by its row's key: its `label`, its `blurb` (what the agent
##             reads of it) and `args`, each argument's words by its path (`places.thing`: `thing` in each item of `places`)
##   replies   what the toolset answers, each by the name its code asks for ([method AgentToolset.reply])
##   job       what the role's job is, said to the person ([method job]: `again`, what the ⟳ on its Pipeline row does)
##
## Nothing is filled in silently: a name the code did not give is left as `{{name}}` and said in [member
## missing], which the test holds empty (tests/core/rules_unit.gd), as it holds every file to parse.

const DIR := "res://rules"

## Every name a render could not fill, as "file.part: name", since the last [method clear].
static var missing := PackedStringArray()
static var _files := {}
## Held round the files read and what is missing: a toolset may answer on a worker.
static var _lock := Mutex.new()


## The words at [param path] ("table/set_dresser.prompt": the file, then the part, then an entry of a map part) as the
## agent reads them, with [param vars] filled in.
static func say(path: String, vars: Dictionary = {}) -> String:
	var got: Variant = at(path)
	if got is Dictionary:
		_miss("%s: a map of words, not words" % path)
		return ""
	return _render(got, vars, path)


## What the role [param role] ("sound/designer") says of its job to the person: its `job` entry [param name] (`again`, what
## the ⟳ on its Pipeline row does), with [param vars] filled in.
static func job(role: String, name := "again", vars: Dictionary = {}) -> String:
	return say("%s.job.%s" % [role, name], vars)


## What is at [param path] in its rules file as parsed - text, a list of items, or a map - and null, said in [member missing],
## where nothing is.
static func at(path: String) -> Variant:
	var cut := path.find(".", path.rfind("/") + 1)
	var file := path.substr(0, cut)
	var v: Variant = load_file(file)
	for key in path.substr(cut + 1).split("."):
		if not (v is Dictionary and (v as Dictionary).has(key)):
			_miss("%s: no part called \"%s\"" % [file, path.substr(cut + 1)])
			return null
		v = (v as Dictionary)[key]
	return v


## A rules file, parsed once: `{part: text or items}`. `{}` (and an error) when it cannot be read.
static func load_file(file: String) -> Dictionary:
	_lock.lock()
	if _files.has(file):
		var held: Dictionary = _files[file]
		_lock.unlock()
		return held
	var path := DIR.path_join(file + ".yaml")
	var text := FileAccess.get_file_as_string(path)
	var got := MiniYaml.parse(text)
	var data: Dictionary = got["data"] if bool(got["ok"]) and got["data"] is Dictionary else {}
	if not bool(got["ok"]):
		push_error("rules: %s - %s" % [path, String(got["error"])])
		_miss("%s: does not parse - %s" % [file, String(got["error"])])
	elif text.is_empty():
		_miss("%s: no such file" % file)
	_files[file] = data
	_lock.unlock()
	return data


## Forget what was read and what was missing: the next [method say] reads the files again.
static func clear() -> void:
	_lock.lock()
	_files.clear()
	missing.clear()
	_lock.unlock()


static func _render(part: Variant, vars: Dictionary, where: String) -> String:
	if part is String:
		return fill(part, vars, where)
	if not (part is Array):
		return "" if part == null else fill(str(part), vars, where)
	var out := PackedStringArray()
	for item: Variant in part:
		if item == null:
			out.append("")
		elif item is Dictionary:
			var d: Dictionary = item
			if d.has("when") and not _all(d["when"], vars):
				continue
			if d.has("include"):
				var inc := String(d["include"])
				var file := where.substr(0, where.find(".", where.rfind("/") + 1))
				out.append(say(inc if inc.contains("/") else file + "." + inc, vars))
			elif d.has("insert"):
				var name := String(d["insert"])
				if vars.has(name):
					var v: Variant = vars[name]
					out.append("\n".join(v) if v is PackedStringArray or v is Array else str(v))
				else:
					_miss("%s: %s" % [where, name])
			elif d.has("each"):
				var list: Variant = vars.get(String(d["each"]))
				if not (list is Array):
					_miss("%s: %s (a list)" % [where, String(d["each"])])
					continue
				for e: Variant in list:
					var mine := vars.duplicate()
					if e is Dictionary:
						mine.merge(e, true)
					else:
						mine["it"] = e
					out.append(fill(String(d.get("say", "")), mine, where))
			else:
				out.append(fill(String(d.get("say", "")), vars, where))
		else:
			out.append(fill(str(item), vars, where))
	return "\n".join(out)


## Whether every flag of [param when] (a name, "!name", or a list of them) holds in [param vars].
static func _all(when: Variant, vars: Dictionary) -> bool:
	for w: Variant in (when if when is Array else [when]):
		var name := String(w).strip_edges()
		var want := not name.begins_with("!")
		if truthy(vars.get(name.trim_prefix("!"))) != want:
			return false
	return true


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


static var _rx_alone := RegEx.create_from_string("(?m)^[ \\t]*(\\{\\{[#^/][\\w-]+\\}\\})[ \\t]*\\n")
static var _rx_section := RegEx.create_from_string("(?s)\\{\\{([#^])([\\w-]+)\\}\\}((?:(?!\\{\\{[#^]).)*?)\\{\\{/\\2\\}\\}")
static var _rx_name := RegEx.create_from_string("\\{\\{([\\w-]+)\\}\\}")


## [param line] said in [member missing].
static func _miss(line: String) -> void:
	_lock.lock()
	missing.append(line)
	_lock.unlock()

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
