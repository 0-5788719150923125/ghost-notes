extends "res://tests/check_case.gd"

## loops_check - how many scripts name each other round and round: to load one of a loop is to load all of it, and to edit one is
## to make every test of any of them stale, so a loop is what a run waits for.
##
## No loop of src/ is of more than [constant MOST] scripts. One that grew past it names what a lower script asked of a higher
## one: move the few lines it wanted (a constant, a pure function) to the lower. Read off the text, nothing loaded. CONTROL:
## with one script naming the app's session the same count is far past it.
##
##   godot --headless --path . --script res://tests/core/loops_check.gd

const MOST := 30

var _names := {}         # a class or an autoload -> its script
var _words := RegEx.create_from_string("\\b[A-Z]\\w+\\b")
var _paths := RegEx.create_from_string("(?:preload|extends)\\s*\\(?\\s*\"res://(src/[^\"]+\\.gd)\"")
var _said := RegEx.create_from_string("\"(?:\\\\.|[^\"\\\\])*\"")


func _init() -> void:
	var texts := {}
	_read("res://src", texts)
	var project := ConfigFile.new()
	project.load("res://project.godot")
	for k in project.get_section_keys("autoload"):
		_names[k] = String(project.get_value("autoload", k)).trim_prefix("*").trim_prefix("res://")
	var needs := {}
	for f: String in texts:
		needs[f] = _needs(f, String(texts[f]), texts)
	var worst := _largest(needs)
	_ok(texts.size() > 500, "every script read (%d)" % texts.size())
	_ok(worst.size() <= MOST, "the largest loop is of %d scripts, %d at the most%s" % [worst.size(), MOST,
		"" if worst.size() <= MOST else ":\n        " + "\n        ".join(PackedStringArray(worst))])
	(needs["src/core/files.gd"] as Array).append("src/app/main.gd")
	var made := _largest(needs)
	_ok(made.size() > MOST, "CONTROL: a script at the bottom naming one at the top makes a loop of %d" % made.size())
	print("loops_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _read(dir: String, into: Dictionary) -> void:
	for d in DirAccess.get_directories_at(dir):
		_read(dir.path_join(d), into)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			var path := dir.path_join(f)
			var text := FileAccess.get_file_as_string(path)
			into[path.trim_prefix("res://")] = text
			for line in text.split("\n"):
				if line.begins_with("class_name "):
					_names[line.get_slice(" ", 1).strip_edges()] = path.trim_prefix("res://")
					break


func _needs(own: String, text: String, all: Dictionary) -> Array:
	var out := {}
	for m in _paths.search_all(text):
		out[m.get_string(1)] = true
	var code := PackedStringArray()
	for line in text.split("\n"):
		if not line.strip_edges().begins_with("#"):
			code.append(_said.sub(line, "", true).get_slice("#", 0))
	for m in _words.search_all("\n".join(code)):
		if _names.has(m.get_string()):
			out[_names[m.get_string()]] = true
	out.erase(own)
	return out.keys().filter(func(p: String) -> bool: return all.has(p))


# The largest set of scripts each of which reaches all the others (Tarjan's, with a stack of its own).
static func _largest(needs: Dictionary) -> Array:
	var index := {}
	var low := {}
	var on := {}
	var stack: Array = []
	var best: Array = []
	for root: String in needs:
		if index.has(root):
			continue
		var work: Array = [[root, 0]]
		while not work.is_empty():
			var top: Array = work.back()
			var v: String = top[0]
			if int(top[1]) == 0:
				index[v] = index.size()
				low[v] = index[v]
				stack.append(v)
				on[v] = true
			var next: Array = needs[v]
			var went := false
			while int(top[1]) < next.size():
				var w: String = next[int(top[1])]
				top[1] = int(top[1]) + 1
				if not index.has(w):
					work.append([w, 0])
					went = true
					break
				if on.has(w):
					low[v] = mini(low[v], index[w])
			if went:
				continue
			work.pop_back()
			if not work.is_empty():
				var up: String = (work.back() as Array)[0]
				low[up] = mini(low[up], low[v])
			if low[v] == index[v]:
				var some: Array = []
				while true:
					var w: String = stack.pop_back()
					on.erase(w)
					some.append(w)
					if w == v:
						break
				if some.size() > best.size():
					best = some
	return best
