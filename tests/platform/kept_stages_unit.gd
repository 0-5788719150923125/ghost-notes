extends "res://tests/unit_ok_case.gd"

## KeptStages (src/platform/kept_stages.gd): a unit of tests/platform/platform_units_check.gd (`-- --only=kept_stages_unit`)
##
## A chain of plain numbers, each stage told by those before it, beside the same worked one after the other:
## - the same from nothing kept, all of it and any part, on one to six workers, in hundreds of orders.
## - what is asked for alone is opened; a stage changed is made with what reads it, and nothing else (control: what it makes is
##   another).
## - other code opens nothing; code not to be trusted keeps nothing.
## - a stage whose own code is in doubt is made each time with what reads it, and the others are kept as ever.
## - a file cut short, changed, or of something else is made again; those longest unused go first past the most.
## - a stage that comes to nothing is named and nothing is answered.

const ROOT := "user://kept_stages_unit"
const MANY := 24


func _init() -> void:
	Files.remove_tree(ROOT)
	KeptStages.moved = ROOT
	var truth := _graph("code", 7).run(_all())
	_ok(truth.size() == MANY, "all that is asked for is answered")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var right := 0
	for k in 240:
		KeptStages.shuffled = k * 31 + 1
		if k % 10 == 0:
			_clear(1.0, rng)
		elif k % 3 > 0:
			_clear(0.4, rng)
		var g := _graph("code", 7)
		g.threads = 1 + k % 6
		var got := g.run(_all() if k % 2 == 0 else ["s%d" % (MANY - 1)])
		right += 1 if (got == truth if k % 2 == 0 else got["s%d" % (MANY - 1)] == truth["s%d" % (MANY - 1)]) else 0
		g.keep()
	KeptStages.shuffled = 0
	_ok(right == 240, "the same whatever is kept, on one to six workers, in any order (%d of 240)" % right)
	var whole := _graph("code", 7)
	whole.run(_all())
	whole.keep()
	var again := _graph("code", 7)
	_ok(again.run(_all()) == truth and again.made.is_empty() and again.opened.size() == MANY, "kept, all is opened")
	var told := [0]
	for k in 2:
		var every := _graph("code", 7 + k)
		every.only_opens = func() -> void: told[0] += 1
		every.add("each", 1, ["s0"], func(read: Dictionary) -> Variant: return read["s0"], false)
		every.run(_all() + ["each"])
		_ok(told[0] == 1, "all opened but one made every time, it is said that nothing of them is read" if k == 0
			else "CONTROL: with others to make, it is not")
	# each kept as it is made: what was come to is there though nobody says keep
	_clear(1.0, rng)
	_graph("code", 7).run(_all())
	var without := _graph("code", 7)
	without.run(_all())
	KeptStages.at_once = true
	_graph("code", 7).run(_all())
	KeptStages.at_once = false
	var after := _graph("code", 7)
	_ok(after.run(_all()) == truth and after.made.is_empty() and without.opened.is_empty(),
		"each kept as it is made, all is opened with nobody saying keep (control: else nothing is)")
	var last := _graph("code", 7)
	last.run(["s%d" % (MANY - 1)])
	_ok(last.opened.size() == 1 and last.made.is_empty(), "one asked for alone is opened alone")
	var other := _graph("code", 8)
	var got := other.run(_all())
	_ok(other.made == _told_by(5) and got != truth, "one changed is made with what reads it: %s (control: they are others)"
		% ", ".join(other.made))
	var newer := _graph("other code", 7)
	newer.run(_all())
	_ok(newer.opened.is_empty() and newer.made.size() == MANY, "other code opens nothing")
	var none := _graph("", 7)
	none.run(_all())
	_ok(none.opened.is_empty() and none.to_keep() == 0, "with no word for the code nothing is opened and nothing kept")
	_damaged(truth)
	_unsure()
	_pruned()
	var fails := KeptStages.new("user://plain", "code")
	fails.add("a", ["a"], [], func(_v: Dictionary) -> Variant: return null)
	fails.add("b", ["b"], [], func(_v: Dictionary) -> Variant: return 1)
	_ok(fails.run(["a", "b"]).is_empty() and fails.undone == PackedStringArray(["a"]), "one that comes to nothing is named")
	KeptStages.moved = ""
	_ok(not KeptStages.writable(), "a test with no folder of its own may keep nothing")
	Files.remove_tree(ROOT)
	quit(1 if _fails > 0 else 0)


func _all() -> Array:
	return range(MANY).map(func(i: int) -> String: return "s%d" % i)


func _needs(i: int) -> Array:
	return range(i).filter(func(j: int) -> bool: return (i * 7 + j * 5) % 4 == 0).map(func(j: int) -> String: return "s%d" % j)


# What is told by stage [param at], it too, in order.
func _told_by(at: int) -> Array[String]:
	var out: Array[String] = ["s%d" % at]
	for i in range(at + 1, MANY):
		if _needs(i).any(func(n: String) -> bool: return out.has(n)):
			out.append("s%d" % i)
	return out


func _graph(code: String, fifth: int) -> KeptStages:
	var g := KeptStages.new("user://plain", code)
	g.threads = 1
	for i in MANY:
		var own := fifth if i == 5 else i
		g.add("s%d" % i, ["number", i, own], _needs(i), func(v: Dictionary) -> PackedInt64Array:
			var out := PackedInt64Array([own * 1000 + i])
			for n: String in _needs(i):
				out.append(hash(v[n]))
			return out)
	return g


func _files() -> PackedStringArray:
	var dir := ProjectSettings.globalize_path(ROOT.path_join("plain"))
	var out := PackedStringArray()
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			out.append(dir.path_join(f))
	return out


func _clear(share: float, rng: RandomNumberGenerator) -> void:
	for f in _files():
		if rng.randf() <= share:
			Files.remove(f)


func _damaged(truth: Dictionary) -> void:
	var g := _graph("code", 7)
	var bytes := FileAccess.get_file_as_bytes(g.path_of(g.key_of("s1")))
	var bad := bytes.duplicate()
	bad[bad.size() - 1] ^= 1
	for k: Array in [["s1", bytes.slice(0, bytes.size() - 4)], ["s2", PackedByteArray()],
		["s3", "nothing of ours".to_utf8_buffer()],
			["s4", bytes.slice(0, 20)]]:
		FileAccess.open(g.path_of(g.key_of(k[0])), FileAccess.WRITE).store_buffer(k[1])
	FileAccess.open(g.path_of(g.key_of("s0")), FileAccess.WRITE).store_buffer(bad)
	var got := g.run(_all())
	var made := g.made.duplicate()
	made.sort()
	_ok(got == truth and made == ["s0", "s1", "s2", "s3", "s4"], "a file cut short, changed or not ours is made again: %s"
		% ", ".join(made))
	g.keep()
	var mended := _graph("code", 7)
	_ok(mended.run(_all()) == truth and mended.made.is_empty(), "...and kept whole again")


func _pruned() -> void:
	var g := _graph("code", 7)
	var was := _files().size()
	var old := g.path_of(g.key_of("s9"))
	OS.execute("touch", ["-d", "2001-01-01", old])
	g.used(PackedStringArray([g.key_of("s9")]))
	_ok(FileAccess.get_modified_time(old) > Time.get_unix_time_from_system() - 100.0 and g.open(g.key_of("s9")) != null,
		"one opened is used now, and whole")
	OS.execute("touch", ["-d", "2001-01-01", old])
	g.prune(1 << 40)
	_ok(_files().size() == was, "control: with room for all none goes")
	var all := 0
	for f in _files():
		all += FileAccess.get_size(f)
	g.prune(all - 1)
	_ok(not FileAccess.file_exists(old) and _files().size() == was - 1, "past the most the oldest goes, and it alone")


func _unsure() -> void:
	var graph := func(doubted: bool) -> KeptStages:
		var g := KeptStages.new("user://unsure", "code")
		g.add("land", ["land", "its code"], [], func(_v: Dictionary) -> Variant: return 1)
		g.add("trees", ["trees", KeptStages.UNSURE if doubted else &"its code"], [], func(_v: Dictionary) -> Variant: return 2)
		g.add("wood", ["wood", "its code"], ["land", "trees"], func(v: Dictionary) -> Variant: return int(v["land"]) + int(v["trees"]))
		return g
	for doubted: bool in [true, false]:
		for again in 2:
			var g: KeptStages = graph.call(doubted)
			var got := g.run(["land", "wood"])
			g.keep()
			if again == 0:
				continue
			_ok(got["wood"] == 3 and (g.made == (["trees", "wood"] if doubted else [])),
				"%s: made again %s" % ["one in doubt" if doubted else "CONTROL: none in doubt", g.made])
