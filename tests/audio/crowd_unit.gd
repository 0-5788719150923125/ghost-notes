extends "res://tests/unit_ok_case.gd"

## A distribution of voices (src/audio/crowd.gd): a unit of tests/audio/audio_units_check.gd (`-- --only=crowd_unit`)
##
## - Every crowd of data/draws/ draws its voices with nothing to say about them, within the most a crowd has.
## - A city block is dozens of voices: most far off and quiet, a few near and distinct - and those sparse, speaking seldom
##   (control: the far ones are many times as many as the near).
## - The same number draws the same crowd (control: another number draws other people); a tier left out moves no other tier.
## - A voice drawn out of range is held to it, a field it does not know and an activation there is none of said (control: one
##   drawn in range is kept as drawn).
## - A corpus's lines go round the crowd: each voice's lines its own and none twice, every line someone's once there are voices
##   enough, and all of them together held to the most said (control: a crowd that wants more is shrunk alike).
## - A town square has people passing who come close a line at a time (control: its far voices hardly move).
## - An episode's crowd as its writer replies: its crowd and its lines kept, each on one line, the empty, the repeated and what
##   is no words left out, at most the most kept; a crowd there is none of, too few lines and a reply that is no object are
##   said (control: the reply as written is kept, nothing said). Its writer is told every crowd there is.


func _init() -> void:
	_files()
	_block()
	_seeded()
	_held()
	_shared()
	_passing()
	_landed()
	print("crowd_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _files() -> void:
	var files := Crowd.files()
	_ok(files.size() >= 3 and files.has("crowd_block"), "the crowds there are: %s" % ", ".join(PackedStringArray(files.values())))
	for key: String in files:
		for seed: int in [1, 2, 3]:
			var notes := PackedStringArray()
			var drawn := Crowd.of(key, seed, notes)
			_ok(notes.is_empty() and drawn.size() > 0 and drawn.size() <= Crowd.MOST,
				"%s draws %d voices with nothing to say (%s)" % [key, drawn.size(), "; ".join(notes)])


func _block() -> void:
	var crowd := Crowd.of("crowd_block", 7)
	var far := 0
	var near: Array[Crowd.Member] = []
	for v in crowd:
		if v.presence < 0.3 and v.level <= -28.0:
			far += 1
		if v.presence >= 0.7:
			near.append(v)
	_ok(crowd.size() >= 30, "a city block is dozens of voices (%d)" % crowd.size())
	_ok(far * 2 >= crowd.size() and near.size() >= 1 and far >= near.size() * 4,
		"most far off and quiet (%d), a few near (%d) - THE CONTROL: the far many times the near" % [far, near.size()])
	var sparse := true
	for v in near:
		sparse = sparse and v.act != "steady" and v.thresh >= 0.3 and v.every >= 15.0
	_ok(sparse, "the near ones speak seldom: a sparse activation, a high threshold, long between their turns")


func _key(crowd: Array[Crowd.Member]) -> String:
	return str(crowd.map(func(v: Crowd.Member) -> Dictionary: return v.to_dict()))


func _seeded() -> void:
	_ok(_key(Crowd.of("crowd_park", 11)) == _key(Crowd.of("crowd_park", 11)), "the same number draws the same crowd")
	_ok(_key(Crowd.of("crowd_park", 11)) != _key(Crowd.of("crowd_park", 12)), "THE CONTROL: another number, other people")
	var row := Data.read("draws", "crowd_park", Draws.SCHEMA)
	var gives: Dictionary = (row["gives"] as Dictionary).duplicate()
	var all := Crowd.voices(gives, String(row["salt"]), 4)
	gives.erase("around")
	var fewer := Crowd.voices(gives, String(row["salt"]), 4)
	var close_all := all.filter(func(v: Crowd.Member) -> bool: return v.tier == "close")
	var close_fewer := fewer.filter(func(v: Crowd.Member) -> bool: return v.tier == "close")
	_ok(fewer.size() < all.size() and str(close_all.map(func(v: Crowd.Member) -> Dictionary: return v.to_dict()))
		== str(close_fewer.map(func(v: Crowd.Member) -> Dictionary: return v.to_dict())),
		"a tier left out moves no other tier")


func _held() -> void:
	var notes := PackedStringArray()
	var v := Crowd.voice_of("far", {"level": -400.0, "presence": 3.0, "says": 2.6, "act": "shout", "mood": "slow",
		"colour": 1.0}, notes)
	_ok(is_equal_approx(v.level, -60.0) and is_equal_approx(v.presence, 1.0) and v.says == 3 and v.act == "steady"
		and is_equal_approx(v.mood, 60.0) and notes.size() == 3,
		"a voice out of range is held to it, what it does not know said (%s)" % "; ".join(notes))
	var kept := Crowd.voice_of("far", {"level": -33.5, "presence": 0.2, "act": "spike", "tone": "Gruff"})
	_ok(is_equal_approx(kept.level, -33.5) and is_equal_approx(kept.presence, 0.2) and kept.act == "spike"
		and kept.tone == "Gruff", "THE CONTROL: one in range is kept as drawn")


func _shared() -> void:
	var crowd := Crowd.of("crowd_block", 3)
	var lines := 60
	var each := Crowd.repertoires(crowd, lines, 3)
	var seen := {}
	var own := true
	var total := 0
	for i in each.size():
		var mine := {}
		for x in each[i]:
			own = own and not mine.has(x) and x >= 0 and x < lines
			mine[x] = true
			seen[x] = true
		total += each[i].size()
		own = own and each[i].size() == mini(crowd[i].says, lines)
	_ok(own and each.size() == crowd.size(), "each voice's lines its own, none twice, as many as it says")
	_ok(seen.size() == lines, "every line is someone's once there are voices enough (%d of %d, %d said)" % [seen.size(), lines,
		total])
	var many: Array[Crowd.Member] = []
	for i in 60:
		many.append(Crowd.voice_of("far", {"says": 24}))
	var shrunk := Crowd.repertoires(many, 100, 3)
	var said := 0
	for r in shrunk:
		said += r.size()
	_ok(said <= Crowd.SAID_MOST and said > Crowd.SAID_MOST / 2 and shrunk.all(func(r: PackedInt32Array) -> bool:
		return r.size() == shrunk[0].size()), "THE CONTROL: a crowd wanting %d lines says %d, each shrunk alike" % [60 \
			* 24, said])


func _passing() -> void:
	var near := 0.0
	var far := 1.0
	var passing := 0
	for seed: int in [1, 2, 3, 4]:
		for v in Crowd.of("crowd_square", seed):
			if v.tier == "passing":
				passing += 1
				near = maxf(near, v.near)
				far = minf(far, v.near)
	var still := 0.0
	for v in Crowd.of("crowd_square", 1):
		if v.tier == "far":
			still = maxf(still, v.near)
	_ok(passing >= 16 and far >= 0.6, "a town square has people passing who come close a line at a time (Near %.2f to %.2f)"
		% [far, near])
	_ok(still <= 0.15, "THE CONTROL: its far voices hardly move (Near %.2f at most)" % still)


func _landed() -> void:
	var lines: Array = []
	for i in 20:
		lines.append("  line   %d\n of the square " % i)
	var reply := JSON.stringify({"crowd": "crowd_square", "lines": lines + ["", "  line 3 of the square", 7, " "]})
	var kept := Crowd.landed("```json\n" + reply + "\n```")
	_ok(not kept.has("error") and String(kept["crowd"]) == "crowd_square" and (kept["lines"] as Array).size() == 20
		and String((kept["lines"] as Array)[3]) == "line 3 of the square",
		"its crowd and its lines kept, each on one line, the empty, repeated and wordless left out (%s)" % str(kept).left(160))
	var many: Array = []
	for i in Crowd.LINES_MOST + 30:
		many.append("a line %d" % i)
	_ok((Crowd.landed(JSON.stringify({"crowd": "crowd_park", "lines": many}))["lines"] as Array).size() == Crowd.LINES_MOST,
		"at most %d lines kept" % Crowd.LINES_MOST)
	var none := Crowd.landed(JSON.stringify({"crowd": "crowd_moon", "lines": lines}))
	var few := Crowd.landed(JSON.stringify({"crowd": "crowd_park", "lines": ["one", "two"]}))
	var junk := Crowd.landed("no reply at all")
	_ok(String(none.get("error", "")).contains("crowd_moon") and String(few.get("error", "")).contains("at least")
		and junk.has("error"), "a crowd there is none of, too few lines and no object are said")
	var told := Crowd.told()
	var all := true
	for key: String in Crowd.files():
		all = all and told.contains("`%s`" % key)
	_ok(all, "its writer is told every crowd there is")
