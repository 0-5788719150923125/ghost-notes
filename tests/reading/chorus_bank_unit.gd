extends "res://tests/unit_ok_case.gd"

## The note's corpus said and kept (src/reading/chorus_bank.gd): a unit of tests/reading/reading_units_check.gd
## (`-- --only=chorus_bank_unit`)
##
## - A line said in pieces is one take heard from its place: the pieces in order with a breath between, rung out and cut where
##   it falls quiet, at the voice's rate, both ears kept as float WAVs (control: a piece that is not there is said, and nothing
##   is kept). Read back at another rate, it is as long at that rate.
## - A voice seated to one side is heard louder in that ear (control: one seated ahead is heard alike in both); a far one is
##   darker than a near one (its highs fall away before its level).
## - A crowd member's voice: its reader of the voice's, a second blended in where the voice blends (control: none where it
##   does not), its tone and pace, its place - and none of the voice's own ambience, resonance or second take.
## - What an episode keeps of its chorus is read from its folder, its takes held once read; a folder with none keeps nothing.
## - An episode's own crowd is a corpus said by its crowd under the voices, its lines as kept (control: none where it keeps
##   none, names no crowd there is, or has no lines).
## - Taken off by a hand, it is heard no more and its step is none of the episode's, so Generate writes none; put back, it is
##   there as it was (the control); a corpus of the note's is heard all the while.

const ROOT := "user://chorus_bank_unit"
const SR := 24000


func _init() -> void:
	Files.remove_tree(ROOT)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	_placed()
	_sides()
	_member()
	_said()
	_own()
	_taken_off()
	Files.remove_tree(ROOT)
	print("chorus_bank_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## A take of [param seconds] of one level [param v], as the voice host writes one.
func _take(name: String, seconds: float, v: float) -> String:
	var frames := PackedVector2Array()
	frames.resize(int(seconds * SR))
	frames.fill(Vector2(v, v))
	return Splice.write_wav(ROOT.path_join(name), frames, 1, SR)


## A take of [param seconds] of a tone at [param hz].
func _tone(name: String, seconds: float, hz: float) -> String:
	var frames := PackedVector2Array()
	frames.resize(int(seconds * SR))
	for i in frames.size():
		var v := 0.3 * sin(TAU * hz * float(i) / float(SR))
		frames[i] = Vector2(v, v)
	return Splice.write_wav(ROOT.path_join(name), frames, 1, SR)


func _dials(more := {}) -> Dictionary:
	var s := ReadingPanel.SLOT_DEFAULTS.duplicate(true)
	s.merge(more, true)
	return s


func _ears(stem: String) -> Array:
	var l := ChorusBank._read(stem + ".l.wav", HeardWave.wav_info(stem + ".l.wav"))
	var r := ChorusBank._read(stem + ".r.wav", HeardWave.wav_info(stem + ".r.wav"))
	return [l, r]


func _loud(x: PackedFloat32Array) -> float:
	var sum := 0.0
	for v in x:
		sum += v * v
	return sqrt(sum / float(maxi(x.size(), 1)))


func _placed() -> void:
	var a := _take("a.wav", 0.5, 0.25)
	var b := _take("b.wav", 0.25, -0.5)
	var to := ROOT.path_join("line")
	var got := ChorusBank.placed([a, b], [{}, {}], _dials(), to)
	var ears := _ears(to)
	var l: PackedFloat32Array = ears[0]
	var gap := int(ChorusBank.JOIN_GAP * SR)
	var info := HeardWave.wav_info(to + ".l.wav")
	_ok(l.size() >= int(0.75 * SR) + gap and l.size() < int(0.75 * SR) + gap + int(ChorusBank.TAIL * SR)
		and is_equal_approx(float(got.get("length", 0.0)), float(l.size()) / float(SR)) and bool(info.get("float", false))
		and int(info.get("rate", 0)) == SR and (ears[1] as PackedFloat32Array).size() == l.size(),
		"a line said in pieces is one take, both ears kept as float WAVs, cut where it falls quiet (%s)" % str(got))
	_ok(absf(l[2000] - 0.25) < 0.02 and absf(l[int(0.5 * SR) + gap / 2]) < 0.02 and l[int(0.75 * SR) + gap - 200] < -0.4,
		"...the pieces in order, the breath silent (%.3f, %.3f, %.3f)" % [l[2000], l[int(0.5 * SR) + gap / 2],
			l[int(0.75 * SR) + gap - 200]])
	var missing := ChorusBank.placed([a, ROOT.path_join("gone.wav")], [], _dials(), ROOT.path_join("never"))
	_ok(missing.has("error") and not FileAccess.file_exists(ROOT.path_join("never.l.wav")),
		"THE CONTROL: a piece not there is said, and nothing is kept (%s)" % str(missing))
	var dir := ROOT.path_join("rates")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir.path_join(ChorusBank.DIR)))
	ChorusBank.placed([a], [], _dials(), dir.path_join(ChorusBank.DIR).path_join("x"))
	var clips := ChorusBank.clips_of(dir, {"lines": [{"left": "x.l.wav", "right": "x.r.wav"}]}, SR * 2)
	var at_two: PackedFloat32Array = (clips[0] as Array)[0] if not (clips[0] as Array).is_empty() else PackedFloat32Array()
	_ok(at_two.size() >= SR and at_two.size() < SR + 4 and absf(at_two[2000] - 0.25) < 0.02,
		"read back at twice the rate, a take is as long at that rate (%d frames)" % at_two.size())


func _sides() -> void:
	var t := _tone("tone.wav", 0.6, 300.0)
	ChorusBank.placed([t], [], _dials({"seat": 90.0}), ROOT.path_join("right"))
	ChorusBank.placed([t], [], _dials({"seat": 0.0}), ROOT.path_join("ahead"))
	var right := _ears(ROOT.path_join("right"))
	var ahead := _ears(ROOT.path_join("ahead"))
	_ok(_loud(right[1]) > _loud(right[0]) * 1.5, "a voice seated to the right is heard louder in the right ear (%.3f to %.3f)"
		% [_loud(right[1]), _loud(right[0])])
	_ok(absf(_loud(ahead[1]) - _loud(ahead[0])) < 0.01 * _loud(ahead[0]), "THE CONTROL: one seated ahead is heard alike in both")
	var hiss := _tone("high.wav", 0.6, 6000.0)
	var low := _tone("low.wav", 0.6, 200.0)
	var bright := {}
	for p: float in [1.0, 0.1]:
		ChorusBank.placed([hiss], [], _dials({"presence": p}), ROOT.path_join("hi%.1f" % p))
		ChorusBank.placed([low], [], _dials({"presence": p}), ROOT.path_join("lo%.1f" % p))
		bright[p] = _loud(_ears(ROOT.path_join("hi%.1f" % p))[0]) / maxf(_loud(_ears(ROOT.path_join("lo%.1f" % p))[0]), 1e-9)
	_ok(float(bright[0.1]) < float(bright[1.0]) * 0.5, "a far voice is darker than a near one (highs to lows %.3f against %.3f)"
		% [float(bright[0.1]), float(bright[1.0])])


func _member() -> void:
	var base := _dials({"voice": "kokoro", "ambience": 0.6, "resonance": 0.4, "double": 0.5, "pace": 1.3})
	var readers := [{"reader": "af_heart"}, {"reader": "am_adam"}, {"reader": "bf_emma"}, {"reader": "bm_george"}]
	var m := Crowd.voice_of("far", {"reader": 0.6, "second": 0.1, "blend": 0.3, "tone": "Gruff", "pace": 0.9, "seat": -70.0,
		"presence": 0.2, "room": 0.7, "near": 0.1, "lean": 0.2})
	var s := ChorusBank.member_cfg(m, base, readers, true)
	_ok(int(s["speaker"]) == 2 and String(s["blend"]).begins_with("mix:") and "bf_emma" in String(s["blend"])
		and "af_heart" in String(s["blend"]), "a member speaks as its reader, a second blended in (%s)" % String(s["blend"]))
	_ok(Delivery.TONE_PRESETS.keys()[int(s["tone"])] == "Gruff" and is_equal_approx(float(s["pace"]), 0.9)
		and is_equal_approx(float(s["seat"]), -70.0) and is_equal_approx(float(s["presence"]), 0.2)
		and is_equal_approx(float(s["room"]), 0.7), "...in its tone, at its pace, from its place")
	_ok(float(s["ambience"]) == 0.0 and float(s["resonance"]) == 0.0 and float(s["double"]) == 0.0,
		"...with none of the voice's own ambience, resonance or second take")
	_ok(String(ChorusBank.member_cfg(m, base, readers, false)["blend"]).is_empty(),
		"THE CONTROL: no blend where the voice does not blend")


func _said() -> void:
	var dir := ROOT.path_join("episode")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir.path_join(ChorusBank.DIR)))
	_ok(ChorusBank.said(dir).is_empty(), "a folder with no chorus keeps nothing")
	ChorusBank.placed([_take("c.wav", 0.4, 0.1)], [], _dials(), dir.path_join(ChorusBank.DIR).path_join("crowd_0_0"))
	Files.write_text(dir.path_join(ChorusBank.FILE), JSON.stringify({"sig": "abc", "copies": [{"key": "crowd.md",
		"voices": [{"who": "crowd.md 0", "tier": "far", "speaks": {"every": 6.0}, "spread": 0.0, "level": -30.0,
			"lines": [{"text": "Fresh fish!", "left": "crowd_0_0.l.wav", "right": "crowd_0_0.r.wav", "length": 0.4}]}]}]}))
	var kept := ChorusBank.said(dir)
	_ok(String(kept.get("sig", "")) == "abc" and (kept["copies"] as Array).size() == 1, "what an episode keeps is read back")
	var takes := ChorusBank.takes_of(kept, dir, SR)
	var again := ChorusBank.takes_of(kept, dir, SR)
	_ok(takes.size() == 1 and ((takes[0] as Array)[0] as Array).size() == 1 and is_same(takes, again),
		"its takes are read, and held once read")


func _taken_off() -> void:
	EpisodeOwn.allow_writes_for_test(ROOT)
	var ep := Episode.at_dir(ROOT.path_join("place/7"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ep.dir))
	Files.write_text(ep.dir.path_join("plan.json"), JSON.stringify({"format": "city", "seed": 7, "spread": {"positions": []}}))
	var kept := {"sig": "abc", "copies": [{"key": "market.md", "voices": []}, {"key": ChorusBank.OWN, "voices": []}]}
	Files.write_text(ep.dir.path_join(ChorusBank.FILE), JSON.stringify(kept))
	var there := func() -> Array: return (ChorusBank.said(ep.dir).get("copies", []) as Array).map(func(c: Dictionary) -> String:
		return String(c["key"]))
	_ok(ep.steps().has("crowd") and there.call() == ["market.md", ChorusBank.OWN], "control: a place spoken in has a crowd")
	_ok(EpisodeOwn.set_crowdless(ep.dir, true).is_empty() and there.call() == ["market.md"]
		and String(ChorusBank.said(ep.dir)["sig"]) != "abc", "taken off, it is heard no more, and the note's corpus is")
	_ok(not ep.steps().has("crowd"), "...and Generate writes none")
	_ok(EpisodeOwn.set_crowdless(ep.dir, false).is_empty() and ep.steps().has("crowd") and (there.call() as Array).size() == 2,
		"put back, it is there as it was")
	EpisodeOwn.allow_writes_for_test("")


func _own() -> void:
	var own := ChorusBank.own_crowd({"crowd": "crowd_square", "lines": [" Two coffees, please ", "", 3, "Left at the fountain"]})
	_ok(String(own.get("key", "")) == ChorusBank.OWN and String(own.get("crowd", "")) == "crowd_square"
		and own.get("lines", []) == ["Two coffees, please", "Left at the fountain"]
		and float(own.get("crowd_level", 0.0)) == ChorusBank.UNDER,
		"an episode's own crowd is a corpus said by its crowd under the voices (%s)" % str(own))
	_ok(ChorusBank.own_crowd(null).is_empty() and ChorusBank.own_crowd({"crowd": "crowd_moon", "lines": ["a"]}).is_empty()
		and ChorusBank.own_crowd({"crowd": "crowd_park", "lines": ["", 4]}).is_empty(),
		"THE CONTROL: none where it keeps none, names no crowd there is, or has no lines")
