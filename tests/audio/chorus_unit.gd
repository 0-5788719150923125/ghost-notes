extends "res://tests/unit_ok_case.gd"

## When a voice of a corpus speaks (src/audio/chorus.gd): a unit of tests/audio/audio_units_check.gd (`-- --only=chorus_unit`)
##
## - The same lines, way of speaking and seed say the same lines at the same moments (control: another seed does not).
## - A voice speaking at every slot says every line once before any comes again, and never twice running across a round's
##   turn, over many rounds.
## - Its gaps keep near the gap asked: none under a fifth of it, none over twice it, and on the whole the gap itself.
## - Windows side by side join exactly into the window they make, far into the clock too (an hour in), for a bursty, sparse
##   voice as well.
## - A voice never talks over itself: each line begins after the one before it ends, its turns of several lines `gap` apart
##   (control: lines longer than a slot, said as they come, would overlap - the turn after keeps quiet instead).
## - Its drive wanders slowly and smoothly between -1 and 1; a sparse activation speaks far less often than a steady one,
##   a stepped one never below its threshold (control: steady speaks at every slot).
## - A way of speaking out of range is held to it; nothing for no lines or no time; one line is said over and over.

const STEADY := {"act": "steady", "every": 8.0, "burst": 1.0}


func _init() -> void:
	_same()
	_rounds()
	_gaps()
	_windows()
	_itself()
	_activity()
	_edges()
	print("chorus_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _key(said: Array[Chorus.Said]) -> String:
	var parts := PackedStringArray()
	for s in said:
		parts.append("%.4f:%d:%d" % [s.at, s.line, s.who])
	return ",".join(parts)


func _lengths(n: int, each := 0.0) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	out.fill(each)
	return out


func _same() -> void:
	var act := {"act": "steady", "every": 5.0}
	var a := Chorus.turns(act, _lengths(7), 11, 0.0, 120.0)
	var b := Chorus.turns(act, _lengths(7), 11, 0.0, 120.0)
	_ok(not a.is_empty() and _key(a) == _key(b), "the same lines, way and seed: the same lines at the same moments")
	_ok(_key(a) != _key(Chorus.turns(act, _lengths(7), 12, 0.0, 120.0)), "THE CONTROL: another seed says them otherwise")


func _rounds() -> void:
	var n := 9
	var said := Chorus.turns({"every": 2.0}, _lengths(n), 3, 0.0, 2.0 * n * 40)
	var whole := true
	for r in 40:
		var seen := {}
		for i in n:
			seen[said[r * n + i].line] = true
		whole = whole and seen.size() == n
	_ok(said.size() >= n * 40 and whole, "every line once before any comes again, round after round (%d said)" % said.size())
	var twice := 0
	for i in range(1, said.size()):
		if said[i].line == said[i - 1].line:
			twice += 1
	_ok(twice == 0, "never the same line twice running (%d)" % twice)
	var turns := 0
	for r in range(1, 400):
		if Chorus._shuffled(n, 3, r)[0] == Chorus._shuffled(n, 3, r - 1)[n - 1]:
			turns += 1
	_ok(turns > 0, "THE CONTROL: shuffled alone, a round can open on the line the last ended on (%d of 400)" % turns)


func _gaps() -> void:
	var every := 8.0
	var said := Chorus.turns(STEADY, _lengths(5), 21, 0.0, 3600.0)
	var least := INF
	var most := 0.0
	for i in range(1, said.size()):
		var gap := said[i].at - said[i - 1].at
		least = minf(least, gap)
		most = maxf(most, gap)
	var mean := (said[-1].at - said[0].at) / float(said.size() - 1)
	_ok(least >= every * 0.2 - 1e-6 and most <= every * 1.8 + 1e-6 and absf(mean - every) < every * 0.02,
		"the gaps keep near the gap asked (%.2f to %.2f s, %.3f on the whole, asked %.1f)" % [least, most, mean, every])


func _windows() -> void:
	var bursty := {"act": "sigmoid", "every": 6.0, "burst": 3.0, "gap": 0.5, "sharp": 6.0, "thresh": 0.1, "mood": 40.0}
	for act: Dictionary in [{"every": 3.5}, bursty]:
		var lengths := PackedFloat32Array([1.2, 2.0, 0.8, 1.5, 2.6, 1.1])
		for from: float in [0.0, 3600.0]:
			var whole := Chorus.turns(act, lengths, 4, from, from + 240.0)
			var joined: Array[Chorus.Said] = []
			var cuts := [from, from + 1.0, from + 17.3, from + 17.31, from + 50.0, from + 133.7, from + 240.0]
			for i in range(1, cuts.size()):
				joined.append_array(Chorus.turns(act, lengths, 4, cuts[i - 1], cuts[i]))
			_ok(_key(whole) == _key(joined) and not whole.is_empty(),
				"windows side by side join exactly into theirs, %s, from %.0f s (%d said)" % [act.get("act", "steady"), from,
					whole.size()])


func _itself() -> void:
	var lengths := PackedFloat32Array([1.4, 2.2, 0.9, 3.1, 1.7, 2.5, 1.0, 2.8])
	var act := {"act": "steady", "every": 5.0, "burst": 3.0, "gap": 0.7}
	var said := Chorus.turns(act, lengths, 8, 0.0, 1800.0)
	var over := 0
	var in_turn := 0
	for i in range(1, said.size()):
		var end := said[i - 1].at + lengths[said[i - 1].line]
		if said[i].at < end - 1e-4:
			over += 1
		elif said[i].at - end < 0.7 * 1.5 + 1e-4:
			in_turn += 1
	_ok(over == 0 and in_turn > said.size() / 4,
		"a voice never talks over itself, its turns' lines a gap apart (%d over, %d in turns of %d)"
		% [over, in_turn, said.size()])
	# THE CONTROL: lines longer than a slot, as the slots draw them, with no turn keeping quiet
	var long := _lengths(4, 7.0)
	var drawn := 0
	for k in 400:
		var t := Chorus._turn(Chorus.act_of({"every": 5.0}), long, 8, k, {})
		var u := Chorus._turn(Chorus.act_of({"every": 5.0}), long, 8, k + 1, {})
		if (t[0] as Chorus.Said).at + 7.0 > (u[0] as Chorus.Said).at:
			drawn += 1
	var kept := Chorus.turns({"every": 5.0}, long, 8, 0.0, 2000.0)
	var overlaps := 0
	for i in range(1, kept.size()):
		if kept[i].at < kept[i - 1].at + 7.0 - 1e-4:
			overlaps += 1
	_ok(drawn > 0 and overlaps == 0,
		"THE CONTROL: lines longer than a slot would overlap as drawn (%d of 400), and the turn after keeps quiet (%d)"
			% [drawn, overlaps])


func _activity() -> void:
	var least := 1.0
	var most := -1.0
	var jump := 0.0
	for i in 20000:
		var d := Chorus.drive(5, 60.0, float(i) * 0.1)
		least = minf(least, d)
		most = maxf(most, d)
		if i > 0:
			jump = maxf(jump, absf(d - Chorus.drive(5, 60.0, float(i - 1) * 0.1)))
	_ok(least < -0.5 and most > 0.5 and least >= -1.0 and most <= 1.0 and jump < 0.05,
		"the drive wanders slowly and smoothly between -1 and 1 (%.2f to %.2f, at most %.3f a tenth of a second)"
			% [least, most, jump])
	var lengths := _lengths(6, 1.0)
	var steady := Chorus.turns({"every": 6.0}, lengths, 9, 0.0, 3600.0).size()
	var sparse := Chorus.turns({"act": "spike", "every": 6.0, "sharp": 8.0}, lengths, 9, 0.0, 3600.0).size()
	_ok(steady == 600 and sparse > 0 and sparse < steady / 5,
		"a sparse voice speaks far less often than a steady one (%d against %d)" % [sparse, steady])
	var step := {"act": "step", "every": 6.0, "thresh": 0.2, "mood": 50.0}
	var below := 0
	for s in Chorus.turns(step, lengths, 9, 0.0, 3600.0):
		if Chorus.drive(9, 50.0, s.at) <= 0.2:
			below += 1
	var steady_below := 0
	for s in Chorus.turns({"every": 6.0, "mood": 50.0}, lengths, 9, 0.0, 3600.0):
		if Chorus.drive(9, 50.0, s.at) <= 0.2:
			steady_below += 1
	_ok(below == 0 and steady_below > 0,
		"a stepped voice never speaks below its threshold (control: a steady one does, %d times)" % steady_below)


func _edges() -> void:
	var held := Chorus.act_of({"act": "shout", "every": -3.0, "burst": 40, "thresh": "high"})
	_ok(held["act"] == "steady" and is_equal_approx(float(held["every"]), 1.0) and is_equal_approx(float(held["burst"]), 6.0)
		and is_equal_approx(float(held["thresh"]), 0.0), "a way of speaking out of range is held to it")
	_ok(Chorus.turns(STEADY, PackedFloat32Array(), 1, 0.0, 100.0).is_empty()
		and Chorus.turns(STEADY, _lengths(4), 1, 50.0, 50.0).is_empty(), "nothing for no lines or no time")
	var one := Chorus.turns({"every": 5.0}, _lengths(1), 1, 0.0, 100.0)
	_ok(one.size() == 20 and one.all(func(s: Chorus.Said) -> bool: return s.line == 0), "one line is said over and over")
