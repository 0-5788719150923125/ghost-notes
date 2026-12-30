extends RefCounted
class_name CodeReach

## CodeReach - of a heap of scripts, only what a few functions can come to: the functions, constants and variables they name, what
## those name in turn, and the shaders and files of data/ named on the way. What [CodeStamp] keys kept work by, so that a script
## changed anywhere else leaves it kept.
##
##   var got := CodeReach.of([["CityStages", "_land"]], files)      # {parts: {"Landform.of": text, ...}, files: [paths]}
##
## A SCRIPT IS CUT INTO ITS PARTS: each function, constant, variable, enum and class within it (whole), and its head. GDScript
## says no types to a reader of its text, so where a name could be several things it is all of them, and what is reached is always
## more than what runs:
## - `Known.name` is that class's own, or its base's; a bare name the script's own, its base's, or what a class over it has in its
##   place, unless the function has a variable of that name.
## - `.name` on anything else is that part of every class something reached makes, holds or types a value as; never a `static`
##   one, a constant or a class, which are asked by their class's name.
## - a word in quotes is a variable of any of those, and a function where it is handed to `call`, `Callable` or the like; one that
##   begins with `_` is the script's own function wherever it stands.
## - a class made has all the engine calls by itself ([constant CALLED]).
## A NAME PUT TOGETHER AS IT RUNS is seen by none of these: write a function's name whole where it is called by name.
##
## What lies outside the files handed in is not looked at. Any thread; a file read once is held till it changes.
##
## Test: tests/platform/code_reach_unit.gd. To hold it against what really runs, profile the work (`scripts/profile.py --most
## 9000`): each function called is in the stamp or was called by something else.

## What the engine calls of a script by itself.
const CALLED := ["_init", "_static_init", "_notification", "_ready", "_process", "_physics_process", "_enter_tree", "_exit_tree",
	"_draw", "_to_string", "_get", "_set", "_get_property_list", "_input", "_gui_input", "_unhandled_input",
	"_unhandled_key_input", "_shortcut_input", "_get_minimum_size", "_make_custom_tooltip", "_initialize", "_finalize",
	"_integrate_forces", "_has_point", "_iter_init", "_iter_next", "_iter_get"]

enum {BARE, CLASS, OF_CLASS, OF_ANY, QUOTED, CALLED_BY_NAME, SCRIPT, FILE, ROWS}

## A script as it was cut: what it says part by part, and what each names.
class Cut:
	var path := ""
	var name := ""
	var base := ""
	var when := 0
	var said := {}                     # a part -> its text ("" the head)
	var also := {}                     # a name a file is preloaded as -> its path
	var fixed := {}                    # the parts asked by the class's name alone: static, constants, classes
	var functions := {}
	var names := {}                    # a part -> what it names, once asked: [[what it is, name, of which class], ...]

static var _lock := Mutex.new()
static var _cuts := {}                 # path -> Cut
static var _words := {}                # name -> its RegEx


## What [param roots] (each `[class, part]`) come to among [param files]: `parts`, each "Class.part" with what it says, and
## `files`, every script, shader and file of data/ one of them is in or names. {} where one of the roots is not there: nothing is
## known then.
static func of(roots: Array, files: PackedStringArray) -> Dictionary:
	_lock.lock()
	var walk := Walk.new()
	for path in files:
		if path.ends_with(".gd"):
			var c := _cut(path)
			if not c.name.is_empty():
				walk.known[c.name] = c
				walk.at[path] = c.name
		else:
			walk.at[path] = ""
	for c: Cut in walk.known.values():
		if walk.known.has(c.base):
			(walk.over.get_or_add(c.base, []) as Array).append(c.name)
	for r: Array in roots:
		walk.come_to(String(r[0]), String(r[1]))
	var found := walk.parts.size() == roots.size()
	walk.run()
	var out := {"parts": walk.parts, "files": walk.touched()} if found else {}
	_lock.unlock()
	return out


## Every script read again when next asked: a test's, which writes one twice in a second.
static func forget() -> void:
	_lock.lock()
	_cuts.clear()
	_lock.unlock()


class Walk:
	var known := {}                    # class -> Cut
	var at := {}                       # path -> its class, "" for what is no script
	var over := {}                     # class -> those that extend it
	var parts := {}
	var read := {}                     # the shaders and files of data/
	var made := {}                     # classes there may be a value of
	var opened := {}                   # ...and those asked for by their file, any part of which may be called by name
	var asked := {}                    # a name asked of any value -> how (OF_ANY, QUOTED, CALLED_BY_NAME)
	var left: Array = []

	func come_to(c: String, part: String) -> void:
		var key := c + "." + part
		if not parts.has(key) and known.has(c) and (known[c] as Cut).said.has(part):
			parts[key] = (known[c] as Cut).said[part]
			left.append([c, part])

	# The class [param c] or one under it that has [param part], "" for none.
	func owner(c: String, part: String) -> String:
		while known.has(c):
			if (known[c] as Cut).said.has(part):
				return c
			c = (known[c] as Cut).base
		return ""

	func _answers(c: String, part: String, how: int) -> void:
		var cut: Cut = known[c]
		if cut.said.has(part) and not cut.fixed.has(part) and (how != QUOTED or not cut.functions.has(part)):
			come_to(c, part)

	func make(c: String) -> void:
		while known.has(c) and not made.has(c):
			made[c] = true
			come_to(c, "")
			for part: String in CALLED:
				come_to(c, part)
			for part: String in asked:
				_answers(c, part, asked[part])
			c = (known[c] as Cut).base

	func ask(part: String, how: int) -> void:
		var was: int = asked.get(part, -1)
		if was == how or was == CALLED_BY_NAME or was == OF_ANY and how == QUOTED:
			return
		asked[part] = how
		for c: String in made:
			_answers(c, part, how)
		if how == CALLED_BY_NAME:
			for c: String in opened:
				come_to(c, part)

	func open(c: String) -> void:
		make(c)
		if not opened.has(c):
			opened[c] = true
			for part: String in asked:
				if asked[part] == CALLED_BY_NAME:
					come_to(c, part)

	func file(path: String) -> void:
		if at.has(path) and not read.has(path):
			read[path] = true
			for inner in CodeReach._named(FileAccess.get_file_as_string(path)) if path.get_extension() in ["gdshader",
					"gdshaderinc"] else PackedStringArray():
				file(inner)

	func run() -> void:
		while not left.is_empty():
			var one: Array = left.pop_back()
			var c: String = one[0]
			come_to(c, "")
			var cut: Cut = known[c]
			if known.has(cut.base):
				come_to(cut.base, "")
			for n: Array in CodeReach._names(cut, one[1]):
				var what: String = n[1]
				match int(n[0]):
					BARE:
						var by := owner(c, what)
						if not by.is_empty():
							come_to(by, what)
							if over.has(by) or over.has(c):
								ask(what, OF_ANY)
						elif what == "self" or what == "new":
							make(c)
					CLASS:
						make(what)
					OF_CLASS:
						if known.has(n[2]):
							come_to(n[2], "")
							var by := owner(n[2], what)
							if by.is_empty():
								ask(what, OF_ANY)
							else:
								come_to(by, what)
					OF_ANY, QUOTED, CALLED_BY_NAME:
						ask(what, n[0])
					SCRIPT:
						if at.has(what):
							open(at[what])
					FILE:
						file(what)
					ROWS:
						for k in Data.keys(what):
							file(Data.path_of(what, k))

	func touched() -> PackedStringArray:
		var out := read.duplicate()
		for path: String in at:
			if parts.has(String(at[path]) + "."):
				out[path] = true
		var list := PackedStringArray(out.keys())
		list.sort()
		return list


# --- a script cut into its parts --------------------------------------------------------------------------

static func _word(name: String, says: String) -> RegEx:
	if not _words.has(name):
		_words[name] = RegEx.create_from_string(says)
	return _words[name]


static func _cut(path: String) -> Cut:
	var when := FileAccess.get_modified_time(path)
	var had: Cut = _cuts.get(path)
	if had != null and had.when == when:
		return had
	var c := Cut.new()
	c.when = when
	c.path = path
	var begins := _word("begins", "^(?:@\\w+(?:\\([^)]*\\))? )*(static )?(func|var|const|signal|enum|class)\\b ?(\\w*)")
	var caps := _word("caps", "\\b[A-Z][A-Z0-9_]*\\b")
	var now: Array = [""]
	var lines := {"": []}
	for line in CodeStamp.said(CodeStamp.text_of(path)).split("\n"):
		var first := line.unicode_at(0) if not line.is_empty() else 9
		if first != 9 and first != 32:
			var m := begins.search(line)
			if m != null:
				var kind := m.get_string(2)
				now = [m.get_string(3)]
				if m.get_string(3).is_empty():
					now = caps.search_all(line).map(func(x: RegExMatch) -> String: return x.get_string())
				for part: String in now:
					if not lines.has(part):
						lines[part] = []
					if kind == "func":
						c.functions[part] = true
					if not m.get_string(1).is_empty() or kind in ["const", "enum", "class"]:
						c.fixed[part] = true
			elif line.begins_with("class_name "):
				c.name = line.get_slice(" ", 1)
			elif line.begins_with("extends "):
				c.base = line.get_slice(" ", 1)
		for part: String in now:
			(lines[part] as Array).append(line)
	for part: String in lines:
		c.said[part] = "\n".join(PackedStringArray(lines[part]))
		if part != "" and c.fixed.has(part):
			var other := _word("other", "^const \\w+\\b[^\\n]*preload\\(\"(res://src/[^\"]+\\.gd)\"\\)").search(c.said[part])
			if other != null:
				c.also[part] = other.get_string(1)
	_cuts[path] = c
	return c


## The shaders, fonts and files of data/ [param text] names by path.
static func _named(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for m in _word("files", "res://(?:shaders|fonts|data)/[\\w/.-]+\\.\\w+").search_all(text):
		out.append(m.get_string())
	return out


# What part [param part] of [param c] names ([member Cut.names]).
static func _names(c: Cut, part: String) -> Array:
	if c.names.has(part) or part.is_empty():
		return c.names.get(part, [])
	var out := {}
	var tell := func(what: int, name: String, of_class: String) -> void:
		out[[what, name, of_class]] = true
	var text: String = c.said[part]
	var whole := text.begins_with("class")
	if text.contains("res://") and not CodeStamp.LISTS.has(c.path):
		for path in _named(text):
			tell.call(FILE, path, "")
	for m in _word("rows", "Data\\.(?:read|keys)\\(\"(\\w+)\"").search_all(text):
		tell.call(ROWS, m.get_string(1), "")
	# (its words in quotes taken out, and what is said after a #, in one pass: either may hold the other's mark)
	var bare := PackedStringArray()
	var from := 0
	for m in _word("quotes", "\"(?:[^\"\\\\]|\\\\.)*\"|#[^\\n]*").search_all(text):
		bare.append(text.substr(from, m.get_start() - from))
		from = m.get_end()
		if text[m.get_start()] == "#":
			continue
		bare.append("\"\"")
		var said := m.get_string().trim_prefix("\"").trim_suffix("\"")
		if said.begins_with("res://src/") and said.ends_with(".gd"):
			tell.call(SCRIPT, said, "")
		elif said.is_valid_ascii_identifier():
			var before := text.substr(maxi(m.get_start() - 60, 0), mini(m.get_start(), 60))
			var by_name := _word("by_name", "(?:call|callv|call_deferred|has_method|Callable|connect|emit_signal|call_group)"
				+ "\\([^\"\\n]*$").search(before) != null
			tell.call(CALLED_BY_NAME if by_name else QUOTED, said, "")
			if by_name or said.begins_with("_"):
				tell.call(BARE, said, "")
	bare.append(text.substr(from))
	var plain := "".join(bare)
	var own := {}
	for m in _word("own", "\\b(?:var|for)\\s+(\\w+)").search_all(plain):
		own[m.get_string(1)] = true
	for m in _word("takes", "\\bfunc\\s*\\w*\\(((?:[^()]|\\([^()]*\\))*)\\)").search_all(plain):
		var takes := _word("held", "\\([^()]*\\)|\\[[^\\[\\]]*\\]").sub(m.get_string(1), "", true)
		for one in _word("one", "(?:^|,)\\s*(\\w+)").search_all(takes):
			own[one.get_string(1)] = true
	for m in _word("inner", "\\bfunc (\\w+)").search_all(plain) if whole else []:
		own[m.get_string(1)] = true
	for m in _word("words", "(\\.)?\\s*\\b([A-Za-z_]\\w*)\\b(\\s*\\.\\s*[A-Za-z_]\\w*)?(?=(\\s*\\()?)").search_all(plain):
		_said(c, m, own, whole, tell)
	c.names[part] = out.keys()
	return c.names[part]


# A word as [method _names] comes to it, with the one after its dot.
static func _said(c: Cut, m: RegExMatch, own: Dictionary, whole: bool, tell: Callable) -> void:
	var word := m.get_string(2)
	var after := m.get_string(3).strip_edges().trim_prefix(".").strip_edges()
	if not m.get_string(1).is_empty():
		tell.call(OF_ANY, word, "")
		if not after.is_empty():
			tell.call(OF_ANY, after, "")
		return
	if c.also.has(word):
		tell.call(BARE, word, "")
		var other: Cut = _cuts.get(c.also[word])
		word = other.name if other != null and not other.name.is_empty() else word
	if word[0] == word[0].to_upper() and word[0] != "_" and _is_class(word):
		if after.is_empty() or after == "new":
			tell.call(CLASS, word, "")
		else:
			tell.call(OF_CLASS, after, word)
		return
	if not own.has(word) or not whole and not m.get_string(4).is_empty() and after.is_empty():
		tell.call(BARE, word, "")
	if not after.is_empty():
		tell.call(OF_ANY, after, "")


static func _is_class(word: String) -> bool:
	return _classes().has(word)


static var _all := {}


static func _classes() -> Dictionary:
	if _all.is_empty():
		for c: Dictionary in ProjectSettings.get_global_class_list():
			_all[String(c["class"])] = true
	return _all
