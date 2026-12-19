extends "res://tests/unit_ok_case.gd"

## How much of an episode's last audit still holds (src/export/audit_reuse.gd), and a run that goes on from it ([RenderAudit]): a
## unit of tests/export/export_units_check.gd (`-- --only=audit_reuse_unit`)
##
## - The same script and times hold for all of it; a word changed, or only its time, holds to before that word; a mark added to
##   the script between two words too; another plan for none of it.
## - What moves nothing is not counted, and what does is (control).
## - A run begins again at a moment whose places were kept, before what changed, with nothing found going on over it.
## - Gone on from, what was found before stands, what is found after is added, and the whole reads as one audit; found otherwise
##   than it was, it says so (control: standing the same, it goes on).


func _take(words: Array, source := "") -> Dictionary:
	var out: Array = []
	for i in words.size():
		out.append({"t0": i * 10.0, "text": words[i]})
	return {"words": out, "book": {"source": " ".join(PackedStringArray(words)) if source.is_empty() else source}}


## A box standing at [param x] at [param t].
func _frame(t: float, x: float) -> Dictionary:
	return {"t": t, "things": {"cup": {"kind": "cup", "xf": Transform3D(Basis(), Vector3(x, 0.0, 0.0)),
		"box": AABB(Vector3.ONE * -0.02, Vector3.ONE * 0.04), "held": false, "shown": true, "parts": [], "ground": false}}}


func _init() -> void:
	var words := ["one", "two", "three", "four", "five", "six"]
	var was := AuditReuse.made_of([{"a": 1}], _take(words))
	var kept: Dictionary = JSON.parse_string(JSON.stringify(was))
	_ok(AuditReuse.holds_to(kept, AuditReuse.made_of([{"a": 1}], _take(words))) == INF, "the same holds for all of it, read back")
	var other := words.duplicate()
	other[4] = "FIVE"
	_ok(AuditReuse.holds_to(kept, AuditReuse.made_of([{"a": 1}], _take(other))) == 30.0 - AuditReuse.AHEAD,
		"a word changed: it holds to before the word")
	var late := _take(words)
	late["words"][5]["t0"] = 51.0
	_ok(AuditReuse.holds_to(kept, AuditReuse.made_of([{"a": 1}], late)) == 40.0 - AuditReuse.AHEAD, "...or only its time")
	_ok(AuditReuse.holds_to(kept, AuditReuse.made_of([{"a": 1}], _take(words, "one two three <!-- do: pour --> four five six")))
		== 10.0 * 1.0 - 10.0 or AuditReuse.holds_to(kept, AuditReuse.made_of([{"a": 1}],
		_take(words, "one two three <!-- do: pour --> four five six"))) <= 20.0 - AuditReuse.AHEAD,
		"a mark added after the third word: it holds to before that")
	_ok(AuditReuse.holds_to(kept, AuditReuse.made_of([{"a": 2}], _take(words))) == 0.0, "another plan: none of it")
	_ok(AuditReuse.told({"look": 1, "camera": 2}, AuditReuse.IDLE) == {"camera": 2},
		"a look moves nothing; THE CONTROL: a camera does")
	var got := {"to": 70.0, "marks": {"15": {}, "30": {}, "45": {}, "60": {}}, "findings": [{"t0": 44.0, "t1": 46.0}]}
	_ok(AuditReuse.begin_at(got, 52.0) == 30.0, "it begins again where nothing found goes on over it")
	_ok(AuditReuse.begin_at(got, INF) == 60.0 and AuditReuse.begin_at(got, 9.0) == 0.0, "...as late as it may, or at the start")
	_goes_on()
	quit(1 if _fails > 0 else 0)


func _goes_on() -> void:
	var dir := OS.get_temp_dir().path_join("ghost_audit_reuse_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var first := dir.path_join("a.json")
	var whole := RenderAudit.new(null, first, func() -> float: return 0.0)
	whole.length = 60.0
	# (jumping once, at 5 s)
	for i in 400:
		whole.add(_frame(i * 0.1, 0.0 if i < 50 else 0.5))
	whole._write(true)
	var was := RenderAudit.read(first)
	_ok((was["marks"] as Dictionary).keys() == ["15", "30"], "where things stand is kept as it goes")
	var found_before := (was["findings"] as Array).size()
	var then := RenderAudit.new(null, dir.path_join("b.json"), func() -> float: return 0.0)
	then.onto(first, 30.0)
	for i in range(50, 600):
		then.add(_frame(i * 0.1, 0.5 if i < 450 else 1.0))
	then._write(true)
	var now := RenderAudit.read(dir.path_join("b.json"))
	_ok(not then.parted and found_before > 0 and (now["findings"] as Array).size() > found_before and float(now["from"]) == 0.0
		and (now["marks"] as Dictionary).size() == 3,
		"gone on: what was found stands and what is found after is added (%d, then %d)"
			% [found_before, (now["findings"] as Array).size()])
	var off := RenderAudit.new(null, dir.path_join("c.json"), func() -> float: return 0.0)
	off.onto(first, 30.0)
	for i in range(280, 400):
		off.add(_frame(i * 0.1, 0.8))
	_ok(off.parted and bool(RenderAudit.read(dir.path_join("c.json"))["parted"]),
		"THE CONTROL: elsewhere than it was, it says so")
	Files.remove_tree(dir)
