extends "res://tests/unit_ok_case.gd"

## figure_take_unit - a take of an action by one body ([FigureTake]), on the plain body (data/figures/plain.json: every joint
## of the humanoid, fingers included).
##
##   a unit of tests/stage/stage_units_check.gd (`-- --only=figure_take_unit`)
##
## - THE SAME SEED IS THE SAME TAKE, turn for turn, and is made once ([method FigureTake.of] hands the same object); ANOTHER SEED
##   IS ANOTHER TAKE (CONTROL: some joint differs by more than a degree).
## - A TAKE VARIES WITHIN ITS BOUNDS: settled on its last pose, every joint is within its own `vary` of the take that varies
##   nothing (CONTROL: that take is not the same as the varied one).
## - A HELD POSE VARIES ONCE: a pose held over two keys stands the same at both (CONTROL: two keys of different poses differ).
## - THE HIPS LEAD AND THE HAND COMES LAST: from standing to pointing, the hand gets most of the way there later than the hips.
## - IT NEVER OVERSHOOTS A KEY WITHOUT ITS SPRINGS, and with them the hand swings past its key and settles (follow-through).
## - LIFE: a still take with life blinks, its lids shut at least once in six seconds, and breathes; with none it neither blinks
##   nor moves.
## - ITS FACE FOLLOWS ITS KEYS: a key's `pleased` smiles by then; its fingers curl to a key's hand shape.
## - AN UNKNOWN POSE IS SAID: a key naming a pose there is none of is left out and named in its errors.
## - ITS HIPS GO WHERE ITS KEYS SAY: a walk carries them forward as far as its keys say, scaled to the body's height.

var rest: Dictionary


func _init() -> void:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/figures/plain.json"))
	rest = FigureBody.rest_of(spec["joints"] as Dictionary)

	var wave: Dictionary = FigureActions.row_of("wave")
	var a := FigureTake.make(wave, 1, rest)
	var b := FigureTake.make(wave, 1, rest)
	var same := true
	for t: float in [0.0, 0.5, 1.2, 2.0]:
		var ta := a.turns_at(t)
		var tb := b.turns_at(t)
		for j: Variant in ta:
			same = same and (ta[j] as Quaternion).is_equal_approx(tb[j])
	_ok(same and a.frames > 0, "the same seed makes the same take (%d frames)" % a.frames)
	_ok(FigureTake.of(wave, 7, rest) == FigureTake.of(wave, 7, rest), "a take asked for again is the one made")
	var c := FigureTake.make(wave, 2, rest)
	_ok(_most_apart(a, c, 1.0) > 1.0, "CONTROL: another seed is another take (%.1f degrees apart at most)"
		% _most_apart(a, c, 1.0))

	# bounded: settled on its last pose, life and springs out of it
	var still := wave.duplicate(true)
	still["life"] = 0.0
	var plain := still.duplicate(true)
	plain["vary"] = {"pose": 0.0, "time": 0.0}
	var varied := FigureTake.make(still, 3, rest)
	var none := FigureTake.make(plain, 3, rest)
	var tv := varied.turns_at(varied.length)
	var tn := none.turns_at(none.length)
	var within := true
	var worst := ""
	var differs := false
	for j: Variant in tv:
		var off := rad_to_deg((tv[j] as Quaternion).angle_to(tn[j]))
		var most := float(FigureBody.joint(String(j), "vary", 0.0)) * sqrt(3.0) + 0.6
		if off > most:
			within = false
			worst = "%s %.1f > %.1f" % [j, off, most]
		differs = differs or off > 0.5
	_ok(within, "settled, every joint is within its own vary of the take that varies nothing %s" % worst)
	_ok(differs, "CONTROL: the take that varies nothing is not the varied one")

	# held once
	var held := {"keys": [{"t": 0.0, "pose": "stand"}, {"t": 1.0, "pose": "point"}, {"t": 2.0, "pose": "point"},
		{"t": 3.0, "pose": "crossed"}], "life": 0.0, "spring": 0.0, "lag": 0.0}
	var h := FigureTake.make(held, 5, rest)
	var t1 := h.turns_at(1.0)
	var t2 := h.turns_at(2.0)
	var t3 := h.turns_at(3.0)
	_ok(rad_to_deg((t1["upper_arm_l"] as Quaternion).angle_to(t2["upper_arm_l"])) < 0.05
		and rad_to_deg((t1["thigh_l"] as Quaternion).angle_to(t2["thigh_l"])) < 0.05,
			"a pose held over two keys stands the same at both")
	_ok(rad_to_deg((t2["upper_arm_l"] as Quaternion).angle_to(t3["upper_arm_l"])) > 5.0,
		"CONTROL: two keys of different poses differ")

	# the hips lead, the hand comes last
	var reach := {"keys": [{"t": 0.0, "pose": "stand"}, {"t": 0.5, "pose": "point", "turn": {"hips": [0, 20, 0]}}],
		"vary": {"pose": 0.0, "time": 0.0}, "life": 0.0, "spring": 0.0}
	var r := FigureTake.make(reach, 1, rest)
	var hips_at := _most_way(r, "hips")
	var hand_at := _most_way(r, "hand_l")
	_ok(hand_at > hips_at + 0.05, "the hand gets most of the way later than the hips (%.2f s after %.2f s)" % [hand_at, hips_at])

	# no overshoot without springs; follow-through with them
	var thrown := {"keys": [{"t": 0.0, "pose": "stand"}, {"t": 0.3, "pose": "point"}], "vary": {"pose": 0.0, "time": 0.0},
		"life": 0.0, "spring": 0.0}
	var s0 := FigureTake.make(thrown, 1, rest)
	var sprung := thrown.duplicate(true)
	sprung["spring"] = 1.5
	var s1 := FigureTake.make(sprung, 1, rest)
	_ok(_overshoot(s0, "hand_l") < 0.3, "without its springs the hand never passes its key (%.2f degrees)"
		% _overshoot(s0, "hand_l"))
	_ok(_overshoot(s1, "hand_l") > 1.0, "with them it swings past its key and settles (%.2f degrees)" % _overshoot(s1, "hand_l"))

	# life
	var idle := {"keys": [{"t": 0.0, "pose": "stand"}, {"t": 6.0, "pose": "stand"}], "vary": {"pose": 0.0, "time": 0.0}}
	var alive := FigureTake.make(idle, 4, rest)
	var dead_row := idle.duplicate(true)
	dead_row["life"] = 0.0
	var dead := FigureTake.make(dead_row, 4, rest)
	_ok(_least_lids(alive) < 0.2 and _most_apart(alive, dead, 0.2) > 0.2,
		"with life it blinks (lids %.2f at least) and breathes" % _least_lids(alive))
	_ok(_least_lids(dead) > 0.99 and _moved(dead) < 0.1, "CONTROL: with none it neither blinks nor moves (%.2f degrees)"
		% _moved(dead))

	# face and fingers
	var at_pleased := 0.45 + 0.3
	_ok(float(a.face_at(at_pleased).get("mouthSmileLeft", 0.0)) > 0.3, "a key's face is on it by then (smile %.2f)"
		% float(a.face_at(at_pleased).get("mouthSmileLeft", 0.0)))
	var fist := {"keys": [{"t": 0.0, "pose": "stand"}, {"t": 0.5, "pose": "stand", "hands": {"l": "fist"}}],
		"vary": {"pose": 0.0, "time": 0.0}, "life": 0.0, "spring": 0.0}
	var fz := FigureTake.make(fist, 1, rest)
	var curl := rad_to_deg((fz.turns_at(fz.length)["index_2_l"] as Quaternion).get_angle())
	_ok(curl > 60.0, "its fingers curl to a key's hand shape (%.0f degrees)" % curl)

	# unknown pose
	var bad := {"keys": [{"t": 0.0, "pose": "stand"}, {"t": 1.0, "pose": "no_such_pose"}]}
	var e := FigureTake.make(bad, 1, rest)
	_ok(not e.errors.is_empty() and str(e.errors).contains("no_such_pose"), "a key naming no pose there is is named: %s"
		% str(e.errors))

	# the hips go forward
	var walk := FigureTake.make(FigureActions.row_of("walk"), 1, rest)
	var gone := walk.root_at(walk.length).z
	var want := 144.0 * FigureBody.tall_of(rest) / FigureBody.WRITTEN_TALL
	_ok(absf(gone - want) < 2.0, "a walk carries the hips forward as its keys say (%.0f of %.0f cm)" % [gone, want])
	quit(1 if _fails > 0 else 0)


func _most_apart(a: FigureTake, b: FigureTake, step: float) -> float:
	var most := 0.0
	var t := 0.0
	while t <= minf(a.length, b.length):
		var ta := a.turns_at(t)
		var tb := b.turns_at(t)
		for j: Variant in ta:
			if tb.has(j):
				most = maxf(most, rad_to_deg((ta[j] as Quaternion).angle_to(tb[j])))
		t += step
	return most


func _most_way(take: FigureTake, j: String) -> float:
	var end: Quaternion = take.turns_at(take.length)[j]
	var start: Quaternion = take.turns_at(0.0)[j]
	var whole := start.angle_to(end)
	var t := 0.0
	while t < take.length:
		if (take.turns_at(t)[j] as Quaternion).angle_to(start) >= whole * 0.8:
			return t
		t += 1.0 / FigureTake.RATE
	return take.length


func _overshoot(take: FigureTake, j: String) -> float:
	var end: Quaternion = take.turns_at(take.length)[j]
	var start: Quaternion = take.turns_at(0.0)[j]
	var whole := start.angle_to(end)
	var most := 0.0
	var t := 0.0
	while t < take.length:
		var q: Quaternion = take.turns_at(t)[j]
		if q.angle_to(start) > whole:
			most = maxf(most, rad_to_deg(q.angle_to(end)))
		t += 1.0 / FigureTake.RATE
	return most


func _least_lids(take: FigureTake) -> float:
	var least := 1.0
	var t := 0.0
	while t < take.length:
		least = minf(least, float(take.face_at(t).get(FigureTake.LIDS, 1.0)))
		t += 1.0 / FigureTake.RATE
	return least


func _moved(take: FigureTake) -> float:
	var first := take.turns_at(0.0)
	var most := 0.0
	var t := 0.0
	while t < take.length:
		var now := take.turns_at(t)
		for j: Variant in now:
			most = maxf(most, rad_to_deg((now[j] as Quaternion).angle_to(first[j])))
		t += 0.1
	return most
