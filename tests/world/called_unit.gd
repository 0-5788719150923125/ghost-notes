extends "res://tests/unit_ok_case.gd"

## called_unit - somebody reached on a thing taken up to the ear ([Called]), on a ship's radio with two sets on its wall and no
## show round it, its acts handed to it as a part of a format would. It holds:
##
## - one called is taken up, dialed and at the ear by its voice, home again once hung up, and one set is never in two places;
## - one that rings is shaken in its place until a hand takes it (control: left alone, for as long as it rings);
## - a message is read until its answer is sent, and an answer not heard yet holds it up (control: with none, it goes home read);
## - it is heard where the show says the one it is on hangs, and it asks nothing of a show that is not there.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=called_unit`)

const RADIO := {"play": "called", "label": "Radio handset", "blurb": "A ship's, on a hook by the wheel.", "pad": "phone",
	"lift": 0.5, "dial": 0.6, "to_ear": 0.2, "press": 0.1, "send": 0.3, "far_rings": 1, "far_on": 0.1, "answer": 0.2,
		"hang_up": 0.8,
	"chime": 0.2, "read_lift": 1.0, "read_down": 1.0,
	"heard": {"rings": {"kind": "bell"}, "dialed": {"what": "click"}}}


func _init() -> void:
	_call()
	_ring()
	_message()
	print("called_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _radio(given: FacePlay.Given) -> Called:
	var c := Called.new(Schema.filled(RADIO, CalledOn.SCHEMA) as Dictionary)
	c.role = "radio"
	c.show.where = func(who: String) -> Vector3: return Vector3(2.0 if who == "radio BRIDGE" else 5.0, 1.0, 0.0)
	c.take(given)
	c.laid()
	return c


func _call() -> void:
	var given := FacePlay.Given.new()
	given.add({"kind": "call", "label": "BRIDGE", "after": 0, "rest": 1.5, "len": 1.5,
		"parts": [{"label": "BRIDGE", "move": "dial", "at": 0.0}]}, 2.0, 1.0, 0)
	given.add({"kind": "hang_up", "label": "BRIDGE", "rest": 0.5, "len": 0.8}, 10.0, 1.0, 1)
	given.said0 = PackedFloat32Array([4.0])
	given.said1 = PackedFloat32Array([4.5])
	given.said_n = 1
	var c := _radio(given)
	var twice := false
	for k in range(1, c.moves().size()):
		twice = twice or c.moves()[k].t0 < c.moves()[k - 1].ends() - 0.0001
	_ok(c.phone_at("BRIDGE", 1.0) == "row" and c.phone_at("BRIDGE", 4.0) == "ear" and c.phone_at("BRIDGE", 12.0) == "row"
		and c.phone_at("ENGINE", 4.0) == "row" and not twice,
		"one called is at the ear by its voice and home once hung up (control: the other stays), never two moves at once")
	var sounds := c.heard(20.0)
	_ok(sounds.any(func(s: Dictionary) -> bool: return String(s.get("what", "")) == "click" and s["at"] == Vector3(2.0, 1.0, 0.0)),
		"it is heard where it hangs")


func _ring() -> void:
	var rung := func(answered: bool) -> Dictionary:
		var given := FacePlay.Given.new()
		given.add({"kind": "ring", "label": "BRIDGE", "rest": 1.0, "len": 6.0}, 0.0, 1.0, 0)
		if answered:
			given.add({"kind": "call", "label": "BRIDGE", "after": 0, "rest": 1.0, "len": 1.0,
				"parts": [{"label": "BRIDGE", "move": "answer", "at": 0.0}]}, 2.0, 1.0, 1)
		return _radio(given).work_acts(func(_name: String) -> int: return 0).filter(
			func(a: Dictionary) -> bool: return String(a["name"]).begins_with("ring"))[0]
	_ok(is_equal_approx(float(rung.call(true)["t1"]), 2.0) and is_equal_approx(float(rung.call(false)["t1"]), 6.0),
		"one that rings is shaken until it is taken (control: left alone, till it stops)")


func _message() -> void:
	var read := func(answer_heard: Variant) -> Called:
		var given := FacePlay.Given.new()
		given.add({"kind": "text", "label": "BRIDGE", "words": "slow ahead", "rest": 2.0, "len": 3.0}, 0.0, 1.0, 0)
		if answer_heard != null:
			given.add({"kind": "reply", "label": "BRIDGE", "text": "aye", "from": 0, "to": 1, "rest": 1.0, "len": 1.0}, 4.0, 1.0,
				1)
			given.said0 = PackedFloat32Array([5.0 if answer_heard else ReadingFollower.NO_TIME])
			given.said1 = PackedFloat32Array([5.5 if answer_heard else ReadingFollower.NO_TIME])
			given.said_n = 1
		var c := _radio(given)
		given.chars = c.keys(given, {})
		c.laid()
		return c
	var sent: Called = read.call(true)
	var waits: Called = read.call(false)
	var none: Called = read.call(null)
	var t := sent.sent_at(1)
	_ok(t > 5.5 and t < 8.0 and sent.phone_at("BRIDGE", t - 0.05) == "read" and sent.phone_at("BRIDGE", t + 1.2) == "row"
		and waits.phone_at("BRIDGE", 60.0) == "read" and none.phone_at("BRIDGE", 5.0) == "row",
		"a message is read till its answer is sent (%.2f s), held up while that is not heard (control: with none, home)" % t)
	var thread: Array = sent.reading("BRIDGE", t - 0.2)["thread"]
	_ok(thread.size() == 2 and (thread[1] as SmallScreen.Message).words == "aye" and (thread[0] as SmallScreen.Message).words
		== "slow ahead", "its screen holds both")
