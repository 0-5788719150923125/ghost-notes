extends "res://tests/unit_case.gd"

## Test for a paper doll's keys ([CartoonMotion] on a doll's body, [DollBody]): Ann, Bo and Cy all dolls of one made shape,
## resting with their arms down where a check tells them no other way, Ann's line from 3 s and Bo's answer a short pause after
## it, over a dozen seeds; each check reads the keys as the stage does ([CartoonKeys]).
##
## - EVERY CHANNEL READS, IN ORDER: no errors from [CartoonKeys], every channel's keys in time order, the same seed the same
##   keys; every doll's keys made whole, its hands' drawings and where each is put among them, whatever business it is given
##   (Cy, free while the others talk, takes a habit or glances away on some seeds).
## - A SHOUT IS A FIST OR A POINT: Ann's line ending in "!" ends with a hand in a fist or pointing (CONTROL: ended with ".", it
##   never does).
## - THE BODY LEADS, THE HAND FOLLOWS: as she throws herself into it, her chest moves before her upper arm, and that before her
##   forearm.
## - THE ONE SHOUTED AT RECOILS: Bo's hands come up as her shout ends (CONTROL: after a line ended with ".", they stay down).
## - EACH HOLD NAMES THE POSE IT SHOWS (`NAME.pose`, what a puppet held in key poses shows): Ann's shout ends named a fist or a
##   point, Bo's recoil named a recoil (CONTROL: after a line ended with ".", Bo is named his stance).
## - A FOREARM BROUGHT TOWARD THE CAMERA IS SHORTER, AS IT TURNS: a long said line framed with both hands shows each forearm
##   well under its length, and before it all of it; no piece ever shows more than all of it or less than a fifth.
## - A DOLL RESTS IN ITS OWN WAY: Bo told to rest with his arms crossed holds them so from the start, both hands in front and in
##   fists (CONTROL: told his arms down, they hang, relaxed at his sides); a dozen names rest in more than one way, each the same
##   on every seed.
## - A REST THAT KEEPS HOLDS ITS HAND THROUGH A GESTURE: Ann resting a hand on her right hip explains with her left, and the
##   right stays on the hip (CONTROL: resting with her arms crossed, which does not keep, the right comes down to her side).
##
## Run: a unit of tests/cartoon/cartoon_units_check.gd (`-- --only=doll_motion_unit`)

const CAST := ["ann", "bo", "cy"]
const SHAPE := {"at": {
	"hips": Vector2(0, 0), "chest": Vector2(0, -40), "neck": Vector2(0, -160), "head": Vector2(0, -180),
	"head_tip": Vector2(0, -300),
	"upper_arm_l": Vector2(60, -150), "forearm_l": Vector2(70, -60), "hand_l": Vector2(72, 20), "hand_l_tip": Vector2(72, 70),
	"upper_arm_r": Vector2(-60, -150), "forearm_r": Vector2(-70, -60), "hand_r": Vector2(-72, 20),
	"hand_r_tip": Vector2(-72, 70),
	"thigh_l": Vector2(25, 10), "shin_l": Vector2(28, 120), "foot_l": Vector2(28, 220),
	"thigh_r": Vector2(-25, 10), "shin_r": Vector2(-28, 120), "foot_r": Vector2(-28, 220)}}
const SEEDS := 12
const ANN_AT := 3.0
const PAUSE := 0.85

var _fails: Array = []


func _init() -> void:
	var bodies := {}
	for n: String in CAST:
		bodies[n] = {"doll": true, "chin": 0.3, "shape": SHAPE, "rests": [[]]}
	var shout := _scene(6, "!")
	var said := _scene(6, ".")
	var long := _scene(12, ".")

	# EVERY CHANNEL READS, IN ORDER
	var errors := PackedStringArray()
	var unordered := PackedStringArray()
	var unmade := PackedStringArray()
	var busy := 0
	for sc: Dictionary in [shout, said, long]:
		for seed in SEEDS:
			var ch := _made(sc, bodies, seed)
			errors.append_array(CartoonKeys.from(ch).errors)
			for n: String in CAST:
				if not (ch.has(n + ".at.hand_l") and ch.has(n + ".at.hand_r") and ch.has(n + ".draw.hand_l")
						and ch.has(n + ".draw.hand_r")):
					unmade.append("%s (seed %d)" % [n, seed])
			if ch.has("cy.bone.head+glance") or (ch.get("cy.bone.upper_arm_l", []) as Array).size() > 1 \
					or (ch.get("cy.bone.upper_arm_r", []) as Array).size() > 1:
				busy += 1
			for c: String in ch:
				var last := -INF
				for k: Variant in (ch[c] as Array):
					var t := float((k as Dictionary)["t"])
					if t < last - 0.0001 and not unordered.has(c):
						unordered.append(c)
					last = t
	_check(errors.is_empty(), "every channel reads: %s" % [errors])
	_check(unordered.is_empty(), "every channel's keys in time order: %s" % [unordered])
	_check(unmade.is_empty(), "every doll's keys made whole, its hands' drawings and where each is put among them: %s" % [unmade])
	_check(busy > 0, "and Cy is given business on some takes (%d of %d)" % [busy, SEEDS * 3])
	_check(str(_made(shout, bodies, 3)) == str(_made(shout, bodies, 3)), "the same seed makes the same keys")

	# A SHOUT IS A FIST OR A POINT; THE BODY LEADS; THE ONE SHOUTED AT RECOILS
	var ann_end := _line_end(shout, "Ann")
	var last_t0 := _last_t0(shout, "Ann")
	var shook := 0
	var calm := 0
	var leads := 0
	var gestures := 0
	var recoils := 0
	var stays := 0
	var named := 0
	var calm_named := 0
	for seed in SEEDS:
		var ch := _made(shout, bodies, seed)
		var k := CartoonKeys.from(ch)
		var ann: Dictionary = (k.at(ann_end - 0.2)["cast"] as Dictionary)["ann"]
		var draws: Dictionary = ann["draws"]
		var hands := [String(draws.get("hand_l", "")), String(draws.get("hand_r", ""))]
		if hands.has("fist") or hands.has("point"):
			shook += 1
		var calm_ann: Dictionary = (CartoonKeys.from(_made(said, bodies, seed)).at(ann_end - 0.2)["cast"] as Dictionary)["ann"]
		var calm_hands: Dictionary = calm_ann["draws"]
		if not ["fist", "point"].has(String(calm_hands.get("hand_l", ""))) \
				and not ["fist", "point"].has(String(calm_hands.get("hand_r", ""))):
			calm += 1
		# which arm gestures: the one whose upper arm moves furthest in her line
		var side := "l" if absf(float((ann["bones"] as Dictionary).get("upper_arm_l", 0.0))) \
			>= absf(float((ann["bones"] as Dictionary).get("upper_arm_r", 0.0))) else "r"
		var chest := _first_move(ch, "ann.bone.chest", ANN_AT - 0.5)
		var upper := _first_move(ch, "ann.bone.upper_arm_" + side, ANN_AT - 0.5)
		var fore := _first_move(ch, "ann.bone.forearm_" + side, ANN_AT - 0.5)
		if upper < INF:
			gestures += 1
			if chest < upper and upper < fore:
				leads += 1
		var mid := last_t0 + 0.08 + 0.45
		var bo: Dictionary = (k.at(mid)["cast"] as Dictionary)["bo"]
		var before: Dictionary = (k.at(1.0)["cast"] as Dictionary)["bo"]
		if absf(float((bo["bones"] as Dictionary).get("forearm_l", 0.0))) > 30.0 \
				and absf(float((before["bones"] as Dictionary).get("forearm_l", 0.0))) < 10.0:
			recoils += 1
		var calm_bo: Dictionary = (CartoonKeys.from(_made(said, bodies, seed)).at(mid)["cast"] as Dictionary)["bo"]
		if absf(float((calm_bo["bones"] as Dictionary).get("forearm_l", 0.0))) < 10.0:
			stays += 1
		if ["fist", "point"].has(String(ann["pose"])) and String(bo["pose"]) == "recoil":
			named += 1
		if CartoonMotion.DOLL_STANCES.has(String(calm_bo["pose"])):
			calm_named += 1
	_check(shook == SEEDS, "a line ending in \"!\" ends with a fist or a point (%d of %d seeds)" % [shook, SEEDS])
	_check(calm == SEEDS, "CONTROL: ended with \".\", never (%d of %d)" % [calm, SEEDS])
	_check(gestures == SEEDS and leads == gestures,
		"the chest moves before the upper arm, and that before the forearm (%d of %d gestures)" % [leads, gestures])
	_check(recoils == SEEDS, "Bo's hands come up as her shout ends (%d of %d)" % [recoils, SEEDS])
	_check(stays == SEEDS, "CONTROL: after a line ended with \".\", they stay down (%d of %d)" % [stays, SEEDS])
	_check(named == SEEDS, "Ann's shout is named a fist or a point and Bo's recoil a recoil (%d of %d)" % [named, SEEDS])
	_check(calm_named == SEEDS, "CONTROL: after a line ended with \".\", Bo is named his stance (%d of %d)" % [calm_named, SEEDS])

	# A FOREARM BROUGHT TOWARD THE CAMERA IS SHORTER, AS IT TURNS
	var long_mid := (ANN_AT + _line_end(long, "Ann")) * 0.5
	var short := 0
	var whole := 0
	var within := true
	for seed in SEEDS:
		var k := CartoonKeys.from(_made(long, bodies, seed))
		var during: Dictionary = (k.at(long_mid)["cast"] as Dictionary)["ann"]
		var nears: Dictionary = during["nears"]
		if float(nears.get("forearm_l", 1.0)) < 0.6 and float(nears.get("forearm_r", 1.0)) < 0.6:
			short += 1
		var before: Dictionary = (k.at(1.0)["cast"] as Dictionary)["ann"]
		if is_equal_approx(float((before["nears"] as Dictionary).get("forearm_l", 1.0)), 1.0):
			whole += 1
		for f in int((_line_end(long, "Bo") + 2.0) * 10.0):
			for n: String in CAST:
				for v: Variant in ((k.at(float(f) * 0.1)["cast"] as Dictionary)[n]["nears"] as Dictionary).values():
					within = within and float(v) <= 1.0001 and float(v) >= 0.2
	_check(short == SEEDS, "framed with both hands, each forearm shows well under its length (%d of %d)" % [short, SEEDS])
	_check(whole == SEEDS, "and before it, all of it (%d of %d)" % [whole, SEEDS])
	_check(within, "no piece ever shows more than all of it or less than a fifth")

	# A DOLL RESTS IN ITS OWN WAY
	var told := func(who: String, rests: Array) -> Dictionary:
		var b := bodies.duplicate(true)
		(b[who] as Dictionary)["rests"] = rests
		return b
	var crossed_bo := CartoonKeys.from(_made(said, told.call("bo", [["crossed", "l"]]), 1))
	var crossed: Dictionary = (crossed_bo.at(1.0)["cast"] as Dictionary)["bo"]
	var down: Dictionary = (CartoonKeys.from(_made(said, told.call("bo", [[]]), 1)).at(1.0)["cast"] as Dictionary)["bo"]
	_check(crossed["ats"] == {"hand_l": "front", "hand_r": "front"} and String(crossed["draws"]["hand_l"]) == "fist",
		"Bo told to rest with his arms crossed holds them so from the start: %s %s" % [crossed["ats"], crossed["draws"]])
	_check(down["ats"] == {"hand_l": "side", "hand_r": "side"} and String(down["draws"]["hand_l"]) == "relaxed",
		"CONTROL: told his arms down, they hang at his sides: %s %s" % [down["ats"], down["draws"]])
	var ways := {}
	for i in 12:
		ways[str(CartoonMotion._doll_rests("name%d" % i)[0])] = true
	var untold := bodies.duplicate(true)
	for who: String in CAST:
		(untold[who] as Dictionary).erase("rests")
	var own := true
	var first := {}
	for seed in 4:
		var cast: Dictionary = CartoonKeys.from(_made(said, untold, seed)).at(1.0)["cast"]
		for who: String in CAST:
			var hands := str([cast[who]["ats"], cast[who]["draws"]])
			own = own and String(first.get(who, hands)) == hands
			first[who] = hands
	_check(ways.size() > 2, "a dozen names rest in more than one way (%d): %s" % [ways.size(), ways.keys()])
	_check(own, "each the same on every seed: %s" % [first])

	# A REST THAT KEEPS HOLDS ITS HAND THROUGH A GESTURE
	var said_mid := (ANN_AT + _line_end(said, "Ann")) * 0.5
	var held := 0
	var lefts := 0
	var released := 0
	for seed in SEEDS:
		var hip_keys := CartoonKeys.from(_made(said, told.call("ann", [["hip", "r"]]), seed))
		var on_hip: Dictionary = (hip_keys.at(said_mid)["cast"] as Dictionary)["ann"]
		if String(on_hip["draws"]["hand_l"]) != "open":
			continue
		lefts += 1
		if String(on_hip["ats"]["hand_r"]) == "on":
			held += 1
		var crossed_keys := CartoonKeys.from(_made(said, told.call("ann", [["crossed", "l"]]), seed))
		var arms: Dictionary = (crossed_keys.at(said_mid)["cast"] as Dictionary)["ann"]
		if String(arms["ats"]["hand_r"]) == "side":
			released += 1
	_check(lefts > 0 and held == lefts,
		"resting a hand on her right hip, she explains with her left and the right stays on it (%d of %d)" % [held, lefts])
	_check(released == lefts, "CONTROL: resting with her arms crossed, the right comes down (%d of %d)" % [released, lefts])

	if _fails.is_empty():
		print("doll_motion_unit: ALL OK")
		quit(0)
	else:
		for f in _fails:
			print("doll_motion_unit: FAIL  " + f)
		quit(1)


# Ann's line of [param n] words from ANN_AT, its last word ending in [param mark], and Bo's answer PAUSE after it.
func _scene(n: int, mark: String) -> Dictionary:
	var sc := {"words": [], "phones": []}
	var t := _say(sc, "Ann", ANN_AT, n, mark)
	_say(sc, "Bo", t + PAUSE, 6, ".")
	return sc


func _made(sc: Dictionary, bodies: Dictionary, seed: int) -> Dictionary:
	return CartoonMotion.made(PackedStringArray(CAST), sc["words"], sc["phones"], "the yard", seed, bodies)


# [param n] words by [param who] from [param at], each a closed lip and an open vowel, the last ending in [param mark]: where
# the last ends.
func _say(sc: Dictionary, who: String, at: float, n: int, mark: String) -> float:
	var t := at
	for i in n:
		var t0 := t
		for s: String in ["m", "a"]:
			var d := 0.06 if s == "m" else 0.16
			(sc["phones"] as Array).append({"p": s, "t0": t, "t1": t + d})
			t += d
		(sc["words"] as Array).append({"text": "ma" + (mark if i == n - 1 else ""), "t0": t0, "t1": t, "speaker": who})
		if i < n - 1:
			t += 0.08
	return t


func _line_end(sc: Dictionary, who: String) -> float:
	var end := 0.0
	for w: Dictionary in sc["words"]:
		if String(w["speaker"]) == who:
			end = maxf(end, float(w["t1"]))
	return end


func _last_t0(sc: Dictionary, who: String) -> float:
	var at := 0.0
	for w: Dictionary in sc["words"]:
		if String(w["speaker"]) == who:
			at = maxf(at, float(w["t0"]))
	return at


# When channel [param c] first moves after [param from]: its first key there whose value differs from the one before. INF where
# it never does.
func _first_move(ch: Dictionary, c: String, from: float) -> float:
	var keys: Array = ch.get(c, [])
	for i in range(1, keys.size()):
		var k: Dictionary = keys[i]
		if float(k["t"]) >= from and absf(float(k["v"]) - float((keys[i - 1] as Dictionary)["v"])) > 0.01:
			return float((keys[i - 1] as Dictionary)["t"]) if float((keys[i - 1] as Dictionary)["t"]) >= from else float(k["t"])
	return INF


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
