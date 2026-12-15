extends RefCounted
class_name DataPath

## DataPath - edits of nested data (Dictionaries and Arrays) as pure functions, addressed by a path: the keys
## and indexes from the root down, `["sequence", 2, "track", "spans", 0, "from"]`.
##
## Every edit returns a new root and leaves its argument as it was. Godot's containers are references, so an
## in-place edit reaches everything that holds the same Dictionary (a card, the Director, the document's last
## snapshot) and "what changed" can no longer be asked. With a new root per edit an editor's history is a list
## of roots and an undo is taking the one before. The whole root is copied per edit, not only the path walked:
## sharing the untouched branches would bring the aliasing back.
##
## A path that leads nowhere is a no-op, never an error and never a repair: [method put] makes the maps a path
## names on its way down, and nothing else invents structure.


## The value at [param path], or [param fallback] where the path leads nowhere.
static func at(root: Variant, path: Array, fallback: Variant = null) -> Variant:
	var node: Variant = root
	for key: Variant in path:
		if not _has(node, key):
			return fallback
		node = node[key]
	return node


## Whether [param path] leads to a value.
static func has(root: Variant, path: Array) -> bool:
	var node: Variant = root
	for key: Variant in path:
		if not _has(node, key):
			return false
		node = node[key]
	return true


## [param root] with [param value] at [param path]. A map the path names and the data lacks is
## made on the way down; an index must be one the list has, or one past its end (an append).
static func put(root: Variant, path: Array, value: Variant) -> Variant:
	if path.is_empty():
		return copy(value)
	var out: Variant = copy(root)
	if not (out is Dictionary or out is Array):
		out = {}
	var node: Variant = out
	for i in path.size() - 1:
		var key: Variant = path[i]
		if not _has(node, key):
			if not (node is Dictionary):
				return copy(root)             # a list cannot grow a map in its middle
			node[key] = {}
		node = node[key]
	var last: Variant = path[path.size() - 1]
	if node is Array:
		var arr: Array = node
		var i := int(last)
		if typeof(last) != TYPE_INT or i < 0 or i > arr.size():
			return copy(root)
		if i == arr.size():
			arr.append(copy(value))
		else:
			arr[i] = copy(value)
	elif node is Dictionary:
		node[last] = copy(value)
	else:
		return copy(root)
	return out


## [param root] without what is at [param path]: a key erased, a list's item removed.
static func cut(root: Variant, path: Array) -> Variant:
	var out: Variant = copy(root)
	if path.is_empty() or not has(out, path):
		return out
	var node: Variant = at(out, path.slice(0, path.size() - 1))
	var last: Variant = path[path.size() - 1]
	if node is Array:
		(node as Array).remove_at(int(last))
	elif node is Dictionary:
		(node as Dictionary).erase(last)
	return out


## [param root] with [param item] put into the list at [param path], before [param index]
## (clamped to the list; the list is made when the path's last key has none).
static func insert(root: Variant, path: Array, index: int, item: Variant) -> Variant:
	var list: Variant = at(root, path)
	var arr: Array = (list as Array).duplicate(true) if list is Array else []
	arr.insert(clampi(index, 0, arr.size()), copy(item))
	return put(root, path, arr)


## [param root] with the list at [param path]'s item [param from] moved to stand at [param to].
static func move(root: Variant, path: Array, from: int, to: int) -> Variant:
	var list: Variant = at(root, path)
	if not (list is Array) or from < 0 or from >= (list as Array).size():
		return copy(root)
	var arr: Array = (list as Array).duplicate(true)
	var item: Variant = arr[from]
	arr.remove_at(from)
	arr.insert(clampi(to, 0, arr.size()), item)
	return put(root, path, arr)


## [param v] as a line of text, whatever a writer made it: no blanks round it, a whole number with no point (JSON's arrive as
## floats), "" for nothing.
static func text(v: Variant) -> String:
	if v is String:
		return (v as String).strip_edges()
	if v is float and is_equal_approx(v, roundf(v)):
		return str(int(v))
	return "" if v == null else str(v).strip_edges()


## [param text] on one line, its blanks single spaces.
static func one_line(text: String) -> String:
	return " ".join(text.replace("\t", " ").replace("\n", " ").replace("\r", " ").split(" ", false))


## The first [param n] words of [param text], "..." where it was cut.
static func clip(text: String, n: int) -> String:
	var w := one_line(text).split(" ", false)
	return " ".join(w) if w.size() <= n else " ".join(w.slice(0, n)) + "..."


## The last [param n] words of [param text], "..." where it was cut.
static func tail(text: String, n: int) -> String:
	var w := one_line(text).split(" ", false)
	return " ".join(w) if w.size() <= n else "..." + " ".join(w.slice(w.size() - n))


## The first word of [param v], its letters alone (a hyphen and an apostrophe are two), at most [param most] of them.
static func first_word(v: Variant, most: int) -> String:
	var out := ""
	for c in text(v).get_slice(" ", 0):
		if c.to_lower() in "abcdefghijklmnopqrstuvwxyz-'":
			out += c
	return out.left(most)


## A title is never shouted: one written with no small letter at all is set in sentence case - its first letter a capital, the
## rest small, "I" itself. Never a capital on every word: title case's small words want a list of words, and the writer is asked
## for title case itself. One with any small letter is the writer's own casing, kept: an acronym in a title as written stays.
static func not_shouted(title: String) -> String:
	var letters := 0
	for i in title.length():
		var c := title.substr(i, 1)
		if c.to_lower() != c.to_upper():
			letters += 1
			if c == c.to_lower():
				return title
	if letters < 4:
		return title
	var words := title.to_lower().split(" ")
	for i in words.size():
		var w := String(words[i])
		if w == "i" or w.begins_with("i'"):
			words[i] = "I" + w.substr(1)
	var out := " ".join(words)
	for i in out.length():
		var c := out.substr(i, 1)
		if c.to_lower() != c.to_upper():
			return out.substr(0, i) + c.to_upper() + out.substr(i + 1)
	return out


## [param v] where it is a record, else an empty one.
static func record(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


## A list a writer was asked for, as strings: a JSON array, or one comma-separated string -
## writers return both.
static func strings(v: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	var items: Array = v if v is Array else Array(v) if v is PackedStringArray \
		else (Array((v as String).split(",")) if v is String else [])
	for x: Variant in items:
		var t := str(x).strip_edges()
		if not t.is_empty():
			out.append(t)
	return out


## Equal as data: maps by key whatever their order, lists in order, numbers by value whatever
## their type (YAML reads `4`, JSON gives `4.0`).
static func same(a: Variant, b: Variant) -> bool:
	var num := [TYPE_INT, TYPE_FLOAT]
	if typeof(a) in num and typeof(b) in num:
		return is_equal_approx(float(a), float(b))
	if a is Dictionary and b is Dictionary:
		if (a as Dictionary).size() != (b as Dictionary).size():
			return false
		for k: Variant in a:
			if not (b as Dictionary).has(k) or not same(a[k], b[k]):
				return false
		return true
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return false
		for i in (a as Array).size():
			if not same(a[i], b[i]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b


static func _has(node: Variant, key: Variant) -> bool:
	if node is Dictionary:
		return (node as Dictionary).has(key)
	if node is Array:
		return typeof(key) == TYPE_INT and int(key) >= 0 and int(key) < (node as Array).size()
	return false


## A deep copy of [param v] where it is a Dictionary or an Array, else [param v] itself.
static func copy(v: Variant) -> Variant:
	if v is Dictionary:
		return (v as Dictionary).duplicate(true)
	if v is Array:
		return (v as Array).duplicate(true)
	return v


## [param words] said as a list: "a", "a and b", "a, b and c".
static func listed(words: Array) -> String:
	var w := PackedStringArray(words)
	return "".join(w) if w.size() <= 1 else ", ".join(w.slice(0, w.size() - 1)) + " and " + w[w.size() - 1]


## What [param of] holds under [param name], however either is cased; null for nothing.
static func named(of: Dictionary, name: String) -> Variant:
	if of.has(name):
		return of[name]
	for k: Variant in of:
		if String(k).to_lower() == name.to_lower():
			return of[k]
	return null
