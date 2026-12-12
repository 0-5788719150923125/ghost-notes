extends "res://tests/unit_case.gd"

## head_lane_unit - the voice placed where the script puts the speaker's head ([HeadMarks], [HeadPlan]). It holds:
##
## - a head mark is read with how many spoken words come before it, its own words never spoken, a heading never counted;
## - a mark is timed at the start of the word after it as a take says it, naming its phrase; one whose word is not heard yet is
##   left out; a name the bank has no phrase for is named;
## - a show with a bank is performed whether or not its script calls a phrase (control: with no bank nothing is placed);
## - a show's kept phrases reach its voice only in a format that performs a head (control: the same show in a format with none);
## - an act on a thing only a near head reaches keeps the head near from just before its first word to its end (control: an act
##   on a thing with no reach keeps nothing), and the plan is handed it;
## - a look mark is read apart from the head's, its words unspoken; it names a thing's part as seen (its top-left the thing's
##   leftmost way and its highest), a way in degrees, or a sweep from one to the other, the name said once and its seconds last (4
##   where none); a name the head does not see is said back (control: a part alone with no thing before it); two opposite sides
##   joined ("left-right") are a sweep from one to the other (control: "top-left" is one side); it is timed at the word after it
##   for its seconds; a look lands on the thing itself, the point of it nearest the side asked (a string of lights round a window:
##   its lights, control: a thing with no points, its box);
## - a reading started part way is matched from where it begins: a mark before it left out, one after it timed at its word, and
##   the plan made on the whole reading's clock (control: matched from the top, the mark after it is never found);
## - the lane steps evenly from its first frame to its last, as the chain eases between its points;
## - the chain hands a placed voice to the ear the head leans to: leaning in at the left, the left ear louder (control: with no
##   lane both ears alike); a mouth turned away is duller (less above the muffle's corner, control: facing); a lane is used for
##   one buffer only, as `side` is;
## - the head at the capsule all the way round ([member VoiceFX.ears_at]): a mouth at the left ear is heard there first and
##   louder, one behind (the camera's side) darker than one in front (the chair's) at the same distance (control: at the right,
##   the right ear louder).
##
##   a unit of tests/reading/reading_units_check.gd (`-- --only=head_lane_unit`)

var _fails := 0
var _checks := 0


## A show with phrases kept (a library of this unit's, tests/fixtures/studio/library) is performed in a format with a head, and
## in no other.
func _check_format() -> void:
	var was := Library.root
	Library.root = "res://tests/fixtures/studio/library"
	var show := {"table": {"show": "a-show"}}
	var studio: Array = ReadingPanel.head_of(show.merged({"format": {"use": "studio"}}), "")
	var study: Array = ReadingPanel.head_of(show.merged({"format": {"use": "study"}}), "")
	Library.root = was
	_ok(studio.size() == 1 and Format.names_part("studio", "head"),
		"a show's kept phrases place its voice in a format that performs a head (%d phrase)" % studio.size())
	_ok(study.is_empty() and not Format.names_part("study", "head") and ReadingPanel.head_of(show, "").is_empty(),
		"control: in a format with no head, and in a note that names no format, the same show's phrases place nothing")


func _init() -> void:
	_check_format()
	var bank := HeadBank.phrases_of(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/studio/head_bank.json")))
	var body := "# A title\n\nHello there, my friend.\n<!-- head: Lean In Left -->\nNow I am close to you.\n"
	var d := HeadMarks.read(body)
	_ok((d["marks"] as Array).size() == 1 and int((d["marks"] as Array)[0]["after"]) == 4
		and not (d["spoken"] as PackedStringArray).has("left")
		and not (d["spoken"] as PackedStringArray).has("title"),
			"a mark is read after its four words, its own words and the heading unspoken: %s" % str(d))
	var words: Array = []
	var t := 1.0
	for w: Variant in ["Hello", "there,", "my", "friend.", "Now", "I", "am", "close", "to", "you."]:
		words.append({"text": w, "t0": t, "t1": t + 0.3})
		t += 0.4
	var timed := HeadMarks.timed(body, words)
	_ok(timed.size() == 1 and is_equal_approx(float(timed[0]["at"]), 2.6) and timed[0]["name"] == "lean in left",
		"it is timed at the word after it, naming its phrase: %s" % str(timed))
	_ok(HeadMarks.timed(body, words.slice(0, 3)).is_empty(), "a mark whose word is not heard yet is left out")
	_ok(HeadMarks.unknown(body + "<!-- head: cartwheel -->", bank) == PackedStringArray(["cartwheel"]),
		"a name the bank has no phrase for is named")
	_ok(not HeadMarks.plan("Hello there, my friend. Now I am close to you.", words, bank).is_empty()
		and HeadMarks.plan(body, words, []).is_empty(),
		"a show with a bank is performed with no phrase called (control: with no bank, nothing)")

	# the head kept near while the hands work the windscreen: a span from just before the act's first word to its closing mark
	# (control: an act on the blocks, which hold no reach, keeps nothing)
	var hands := {"things": {"fur": {"kind": "ball", "reach": 0.6, "also": ["windscreen"]},
		"blocks": {"kind": "pair", "both": true, "also": ["block"]}},
		"takes": {"rub": ["fur", "blocks"], "knock": ["blocks"]}, "tools": {}}
	var acted := "Hello there, <!-- rub: fur, slow --> my friend. Now I am <!-- /rub --> close to you.\n"
	var near := HeadMarks.near(acted, words, hands)
	var none := HeadMarks.near("Hello there, <!-- knock: blocks --> my friend. Now I am close to you.\n", words, hands)
	_ok(near.size() == 1 and is_equal_approx(float(near[0][0]), 1.8 - HeadMarks.REACH_LEAD)
		and is_equal_approx(float(near[0][1]), 3.8) and is_equal_approx(float(near[0][2]), 0.6) and none.is_empty(),
		"an act on the windscreen keeps the head near from before its first word to its closing mark: %s (control: %s)"
			% [str(near), str(none)])
	var kept := HeadMarks.plan(acted, words, bank, {}, HeadPlan.feel_of([], {}, hands))
	_ok((kept.get("feel", {}) as Dictionary).get("near") == near, "the plan is handed the span to keep")

	# where the eyes go
	var sights := {"eyes": Vector3(0.0, 0.16, 0.59),
		"things": {"dressing": {"lo": Vector2(-40.0, -5.0), "hi": Vector2(40.0, 25.0), "far": 2.0}}}
	var looked := "Hello there, <!-- look: dressing, top-left to right, 6 --> my friend. <!-- head: lean in left -->" \
		+ "Now I am close.\n"
	var ld := HeadMarks.read(looked)
	_ok((ld["looks"] as Array).size() == 1 and int((ld["looks"] as Array)[0]["after"]) == 2 and (ld["marks"] as Array).size() == 1
		and not (ld["spoken"] as PackedStringArray).has("dressing"),
			"a look mark is read apart, its words unspoken: %s" % str(ld))
	var tl := HeadMarks.look_of("dressing, top-left to right, 6", sights)
	var eyes: Vector3 = sights["eyes"]
	# (the way from the eyes to a point: degrees round from facing the camera, and up)
	var way_to := func(at: Variant) -> Vector2:
		var to: Vector3 = at if at is Vector3 else eyes
		var way := (to - eyes).normalized()
		return Vector2(rad_to_deg(atan2(way.x, -way.z)), rad_to_deg(asin(way.y))).snappedf(0.01)
	_ok(way_to.call(tl.get("from")) == Vector2(-40.0, 25.0) and way_to.call(tl.get("to")) == Vector2(40.0, 10.0)
		and is_equal_approx(float(tl.get("secs", 0.0)), 6.0),
		"its top-left is the leftmost way and the highest, swept over to its right: %s" % str(tl))
	var deg := HeadMarks.look_of("30 left, 20 up", sights)
	_ok(way_to.call(deg.get("from")) == Vector2(-30.0, 20.0) and deg.get("to") == deg.get("from")
		and is_equal_approx(float(deg["secs"]), HeadMarks.LOOK_SECS), "a way in degrees, held its own seconds: %s" % str(deg))
	_ok(HeadMarks.look_of("lights, left", sights).get("why") == "lights" and HeadMarks.look_of("top-left", sights).has("why")
		and HeadMarks.unseen(looked + "<!-- look: window -->", sights) == PackedStringArray(["window"]),
		"a name it does not see is said back (control: a part alone, with no thing before it)")
	# a thing that closes round a hollow (a string of lights hung over a window and down its sides): its middle is the point of
	# it nearest its box's middle, the lights along its top; the control - a thing with no points on it - its box's middle
	var lights := PackedVector3Array()
	for i in 9:
		lights.append(Vector3(-40.0 + 10.0 * i, 25.0, 2.0))
	for i in 4:
		lights.append(Vector3(-40.0, 20.0 - 8.0 * i, 2.0))
		lights.append(Vector3(40.0, 20.0 - 8.0 * i, 2.0))
	var hung := {"eyes": eyes, "things": {"dressing": (sights["things"]["dressing"] as Dictionary).merged({"pts": lights})}}
	var mid_on := HeadMarks.look_of("dressing, middle", hung)
	var mid_box := HeadMarks.look_of("dressing, middle", sights)
	_ok(way_to.call(mid_on.get("from")) == Vector2(0.0, 25.0) and way_to.call(mid_box.get("from")) == Vector2(0.0, 10.0),
		"the middle of a string of lights round a window is its lights' (%s), not the window's (the control: no points, %s)"
			% [way_to.call(mid_on.get("from")), way_to.call(mid_box.get("from"))])
	var lr := HeadMarks.look_of("dressing, left-right, 4", hung)
	var tl_on := HeadMarks.look_of("dressing, top-left, 4", hung)
	_ok(lr == HeadMarks.look_of("dressing, left to right, 4", hung) and lr["from"] != lr["to"] and tl_on["from"] == tl_on["to"],
		"two opposite sides joined are not the sweep from one to the other (%s; control: top-left is one side, %s)" % [lr, tl_on])
	var lk := HeadMarks.looks(looked, words, sights)
	_ok(lk.size() == 1 and is_equal_approx(float(lk[0][0]), 1.8) and is_equal_approx(float(lk[0][1]), 7.8),
		"it is timed at the word after it for its seconds: %s" % str(lk))

	# a reading started part way: its words from there, timed from 0
	# (sixty words before it, as a script has many: the follower looks only a few words ahead)
	var long_body := "One two three four five six. <!-- head: lean in left -->Seven eight nine ten.\n" \
		+ " ".join(PackedStringArray(range(60).map(func(_i: int) -> String: return "la"))) + ".\n" \
		+ "Eleven twelve thirteen. <!-- head: lean in left -->Fourteen fifteen sixteen.\n"
	var later: Array = []
	var lt := 0.2
	for w: Variant in ["Eleven", "twelve", "thirteen.", "Fourteen", "fifteen", "sixteen."]:
		later.append({"text": w, "t0": lt, "t1": lt + 0.3})
		lt += 0.4
	var start := {"words": PackedStringArray(["eleven", "twelve", "thirteen"]), "index": 70, "time": 30.0}
	var mid_way := HeadMarks.timed(long_body, later, start)
	var from_top := HeadMarks.timed(long_body, later)
	_ok(mid_way.size() == 1 and is_equal_approx(float(mid_way[0]["at"]), 1.4)
		and not from_top.any(func(c: Dictionary) -> bool: return is_equal_approx(float(c["at"]), 1.4)),
		"a reading started part way: the mark before it left out, the one after timed at its word (%s; control from the top: %s)"
			% [str(mid_way), str(from_top)])
	var pw := HeadMarks.plan(long_body, later, bank, {}, {}, start)
	_ok(is_equal_approx(float(pw.get("since", -1.0)), 30.0), "its plan is made on the whole reading's clock (%s)"
		% str(pw.get("since")))

	# leaning in at the left, held: the lane of a plan that calls it at the start
	var plan := HeadPlan.make([{"at": 0.0, "name": "lean in left"}], [], [bank[1]], 1, {}, 0.01)
	var sr := 24000
	var lane := HeadMarks.lane(plan, 0, sr * 6, sr)
	_ok(lane.size() == ceili(float(sr * 6) / VoiceFX.PLACE_STEP) + 1 or lane.size() == ceili(float(sr * 6) / VoiceFX.PLACE_STEP),
		"the lane steps evenly over the frames (%d points)" % lane.size())

	# the chain, placed and not
	var tone := PackedFloat32Array()
	tone.resize(sr * 6)
	for i in tone.size():
		tone[i] = 0.2 * sin(TAU * 220.0 * float(i) / float(sr))
	var placed := _heard(tone, HeadMarks.lane(plan, 0, tone.size(), sr), sr)
	var plain := _heard(tone, PackedVector3Array(), sr)
	_ok(placed.x > placed.y * 1.4, "leaning in at the left, the left ear is louder (%.4f, %.4f)" % [placed.x, placed.y])
	_ok(absf(plain.x - plain.y) < plain.x * 0.02, "control: with no lane both ears alike (%.4f, %.4f)" % [plain.x, plain.y])
	# a bright tone heard with the mouth facing the microphone, then turned away
	var bright := PackedFloat32Array()
	bright.resize(sr * 3)
	for i in bright.size():
		bright[i] = 0.2 * sin(TAU * 5000.0 * float(i) / float(sr))
	var facing := PackedVector3Array()
	var away := PackedVector3Array()
	for i in ceili(float(bright.size()) / VoiceFX.PLACE_STEP) + 1:
		facing.append(Vector3(0.0, 0.0, 0.0))
		away.append(Vector3(0.0, 0.0, 1.0))
	var f_e := _heard(bright, facing, sr)
	var a_e := _heard(bright, away, sr)
	_ok(a_e.x < f_e.x * 0.4, "a mouth turned away is duller: %.5f against %.5f facing" % [a_e.x, f_e.x])
	var fx := VoiceFX.new()
	fx.setup(sr)
	fx.place = lane
	fx.process_stereo(tone.slice(0, 1024))
	_ok(fx.place.is_empty(), "a lane is used for one buffer only")

	# the head at the capsule, all the way round: a click heard from a mouth at the left reaches the left ear first and louder
	var click := PackedFloat32Array()
	click.resize(sr)
	click[sr / 2] = 0.8
	var left := _still(Vector3(-0.3, 0.0, 0.0), click.size())
	var out := _ears(click, left, sr)
	var peak := Vector2i(-1, -1)
	var most := Vector2.ZERO
	for i in out.size():
		if absf(out[i].x) > most.x:
			most.x = absf(out[i].x)
			peak.x = i
		if absf(out[i].y) > most.y:
			most.y = absf(out[i].y)
			peak.y = i
	_ok(peak.x < peak.y and peak.y - peak.x >= roundi(0.0004 * sr) and most.x > most.y * 1.5,
		"a mouth at the left ear is heard there first and louder (%d frames ahead; %.3f against %.3f)"
			% [peak.y - peak.x, most.x, most.y])
	var front := _ears_energy(bright, _still(Vector3(0.0, 0.0, 0.4), bright.size()), sr)
	var behind := _ears_energy(bright, _still(Vector3(0.0, 0.0, -0.4), bright.size()), sr)
	var mid := _ears_energy(bright, _still(Vector3(0.0, 0.0, 0.4), bright.size()), sr)
	_ok(behind.x < front.x * 0.6 and absf(behind.x - behind.y) < behind.x * 0.05
		and is_equal_approx(snappedf(mid.x / front.x, 0.001), 1.0),
		"a mouth behind (the camera's side) is darker than one in front (the chair's) at the same distance, both ears alike (%.5f against %.5f)" % [behind.x, front.x])
	var right := _ears_energy(tone, _still(Vector3(0.3, 0.0, 0.0), tone.size()), sr)
	_ok(right.y > right.x * 2.0, "control: a mouth at the right is louder in the right ear (%.4f, %.4f)" % [right.x, right.y])

	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


## A mouth held at [param q] (listener frame, m) over [param n] frames, as [member VoiceFX.ears_at] takes it.
func _still(q: Vector3, n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in ceili(float(n) / VoiceFX.PLACE_STEP) + 1:
		out.append(q)
	return out


## [param pcm] through a fresh chain heard by the head at the capsule from [param mouths].
func _ears(pcm: PackedFloat32Array, mouths: PackedVector3Array, sr: int) -> PackedVector2Array:
	var fx := VoiceFX.new()
	fx.setup(sr)
	fx.place = PackedVector3Array()
	fx.place.resize(mouths.size())
	fx.ears_at = mouths
	return fx.process_stereo(pcm.duplicate())


## Each ear's energy over the last two seconds of [param pcm] heard from [param mouths].
func _ears_energy(pcm: PackedFloat32Array, mouths: PackedVector3Array, sr: int) -> Vector2:
	var out := _ears(pcm, mouths, sr)
	var e := Vector2.ZERO
	for i in range(maxi(out.size() - sr * 2, 0), out.size()):
		e += Vector2(out[i].x * out[i].x, out[i].y * out[i].y)
	return e


## The left and right ears' energy over the last two seconds of [param pcm] through a fresh chain, placed by [param lane].
func _heard(pcm: PackedFloat32Array, lane: PackedVector3Array, sr: int) -> Vector2:
	var fx := VoiceFX.new()
	fx.setup(sr)
	fx.place = lane
	var out := fx.process_stereo(pcm.duplicate())
	var e := Vector2.ZERO
	for i in range(out.size() - sr * 2, out.size()):
		e += Vector2(out[i].x * out[i].x, out[i].y * out[i].y)
	return e


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
	print(("ok    " if cond else "FAIL  ") + what)
