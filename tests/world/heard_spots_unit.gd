extends "res://tests/unit_ok_case.gd"

## Sounds that stand somewhere in a place, heard from its camera (src/world/heard_spots.gd): a unit of
## tests/world/world_units_check.gd (`-- --only=heard_spots_unit`)
##
## - A spot on the camera's right is louder in the right ear and earlier there, and in the left looking the other way (control:
##   one straight ahead, the same in both).
## - Nearer is louder and brighter; under water, behind a wall and behind the head duller; past where it carries, nothing.
## - At a cut what the new shot is near is there at once and what the old was near is gone, with no step in the sound itself.
## - A creature that leads the way is heard from where it is, as loud as its own camera is near.
## - One that moves goes from side to side; one with a `during` is silent outside it.
## - The samples are the same however they are asked for, and the same again.
## - A place with none is the field as it was, sample for sample; the water dulls it.
## - What is wrong with one is said: no sound, no place, a creature that leads nothing, nowhere near any way.
## - The card lists each, and a hand's `on` and `level` are heard.
## - Coins come in runs and drums in rounds; what drips and keeps time of itself is as it was.

const LONG := 40.0
const RATE := 22050
const HUM := {"hum": {"size": 0.8, "tone": 1.0}}


func _init() -> void:
	_sides()
	_far()
	_cuts()
	_led()
	_moves()
	_same()
	_field()
	_problems()
	_card()
	_kinds()
	print("heard_spots_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _way(key: String, from: float, path: Array, look: Array = []) -> Dictionary:
	return {"key": key, "from": from, "path": path, "look": look, "glide": 0.0}


func _spot(name: String, at: Array, more := {}) -> Dictionary:
	return {"name": name, "at": at, "sound": HUM, "full": 5.0, "carries": 100.0}.merged(more, true)


func _file(ways: Array, places: Array, water := 0.0) -> Dictionary:
	return {"distributions": [], "world": {"passes": {"only": true, "ways": ways}},
		"heard": {"sounds": {}, "places": places, "water": water}}


## What is heard of the file's first spot at show time `t`.
func _at(file: Dictionary, t: float) -> HeardSpots.Heard:
	var said := HeardSpots.said_of(file)
	return HeardSpots.heard_at(Earshot.of(file, 3, LONG), said.spots[0], 0, t, said.water)


func _made(file: Dictionary, t0: float, seconds: float, field := {}) -> Array:
	return HeardSpots.new(field, {}, 3, RATE, t0, {}, Earshot.of(file, 3, LONG), HeardSpots.said_of(file)) \
		.render_ahead(int(seconds * RATE))


func _loud(x: PackedFloat32Array, from := 0, to := -1) -> float:
	var e := 0.0
	var end := x.size() if to < 0 else to
	for i in range(from, end):
		e += x[i] * x[i]
	return sqrt(e / maxi(end - from, 1))


const STILL := [[0, 2, 0], [0, 2, -1]]


func _sides() -> void:
	var north := [_way("w", 0.0, STILL, [0, 2, -900])]
	var south := [_way("w", 0.0, STILL, [0, 2, 900])]
	var right := _file(north, [_spot("a", [[20, 2, 0]])])
	_ok(_at(right, 5.0).side > 0.9 and _at(_file(south, right["heard"]["places"]), 5.0).side < -0.9,
		"what is east is on the right looking north and on the left looking south")
	_ok(absf(_at(_file(north, [_spot("a", [[0, 2, -20]])]), 5.0).side) < 0.05, "THE CONTROL: straight ahead it is in the middle")
	var got := _made(right, 5.0, 3.0)
	var l: PackedFloat32Array = got[0]
	var r: PackedFloat32Array = got[1]
	_ok(_loud(r) > _loud(l) * 1.8, "...and is louder there (%.5f against %.5f)" % [_loud(r), _loud(l)])
	# (how many samples later the left is most like the right)
	var best := 0
	var most := -INF
	for lag in range(-20, 21):
		var s := 0.0
		for i in range(RATE * 2, RATE * 2 + 6000):
			s += r[i] * l[i + lag]
		if s > most:
			most = s
			best = lag
	_ok(best >= 4 and best <= 14, "...and earlier (%d samples)" % best)


func _far() -> void:
	var from := func(at: Array, more := {}, water := 0.0) -> HeardSpots.Heard:
		return _at(_file([_way("w", 0.0, STILL, [0, 2, -900])], [_spot("a", [at], more)], water), 5.0)
	var near: HeardSpots.Heard = from.call([0, 2, -6])
	var far: HeardSpots.Heard = from.call([0, 2, -45])
	_ok(near.loud > far.loud * 4.0 and near.top > far.top * 1.3, "far off it is quieter and duller")
	_ok((from.call([0, 2, -120]) as HeardSpots.Heard).loud == 0.0, "past where it carries it is not heard")
	_ok((from.call([0, 2, -6], {}, 1.0) as HeardSpots.Heard).top < near.top * 0.3, "under water it is muffled")
	var walled: HeardSpots.Heard = from.call([0, 2, -6], {"behind": 1.0})
	_ok(walled.top < near.top * 0.5 and walled.loud < near.loud, "behind a wall it is duller and quieter")
	_ok((from.call([0, 2, 6]) as HeardSpots.Heard).top < near.top, "behind the head it is duller")


func _cuts() -> void:
	var ways := [_way("a", 0.0, STILL), _way("b", 0.5, [[5000, 2, 0], [5000, 2, -1]])]
	var file := _file(ways, [_spot("here", [[3, 2, -5]]), _spot("there", [[4997, 2, -5]])])
	var said := HeardSpots.said_of(file)
	var ear := Earshot.of(file, 3, LONG)
	var loud := func(k: int, t: float) -> float: return HeardSpots.heard_at(ear, said.spots[k], 0, t, 0.0).loud
	_ok(loud.call(0, 19.9) > 0.5 and loud.call(1, 19.9) == 0.0, "before the cut the first is heard and the second is not")
	_ok(loud.call(0, 20.0 + HeardSpots.CUT) < 0.001 and loud.call(1, 20.0 + HeardSpots.CUT) > 0.5,
		"a moment after it, the other way about")
	var got := _made(file, 18.0, 4.0)
	var l: PackedFloat32Array = got[0]
	var step := func(from: float, to: float) -> float:
		var most := 0.0
		for i in range(int(from * RATE), int(to * RATE)):
			most = maxf(most, absf(l[i + 1] - l[i]))
		return most
	_ok(step.call(1.98, 2.2) < 1.6 * maxf(step.call(1.6, 1.95), step.call(2.4, 3.4)), "no click at the cut")
	var r: PackedFloat32Array = got[1]
	_ok(_loud(r, int(1.7 * RATE), int(1.95 * RATE)) > _loud(l, int(1.7 * RATE), int(1.95 * RATE))
		and _loud(l, int(2.3 * RATE), int(2.8 * RATE)) > _loud(r, int(2.3 * RATE), int(2.8 * RATE)),
			"the side changes with the shot")


func _led() -> void:
	var ways: Array = [_way("a", 0.0,
		[[0, 5, 0], [0, 5, -80]]).merged({"led": {"by": "fish", "camera": [[0, 1, -6], [0, 8, -60]]}})]
	var spot := {"name": "its fins", "by": "fish", "sound": HUM, "full": 6.0, "carries": 200.0}
	var file := _file(ways, [spot])
	var early := 0.0
	var late := 0.0
	for i in 40:
		early += _at(file, 1.0 + i * 0.1).loud / 40.0
		late += _at(file, 35.0 + i * 0.1).loud / 40.0
	_ok(early > late * 3.0 and late > 0.0, "a creature is heard from its camera, less as it draws back (%.2f, %.2f)"
		% [early, late])
	var ear := Earshot.of(file, 3, LONG)
	var way := ear.ways[0]
	_ok(ear.shot_of(way, 5.0).eye.is_equal_approx(ear.led_of(way).shot(5.0).eye), "...which is the camera it is seen from")


func _moves() -> void:
	var file := _file([_way("w", 0.0, STILL, [0, 2, -900])],
		[_spot("a", [[-40, 2, -10], [40, 2, -10]], {"moves": true, "during": [0.25, 0.75]})])
	_ok(_at(file, 13.0).side < -0.5 and _at(file, 27.0).side > 0.5, "one that moves goes by, from the left to the right")
	_ok(_at(file, 5.0).loud == 0.0 and _at(file, 35.0).loud == 0.0 and _at(file, 20.0).loud > 0.1, "only while it is heard")


func _same() -> void:
	var file := _file([_way("w", 0.0, STILL), _way("x", 0.1, [[0, 2, 30], [0, 2, 20]])],
		[_spot("a", [[9, 2, -5]], {"sound": {"works": {"size": 0.6, "beat": 0.5}}})], 1.0)
	var whole := _made(file, 3.0, 2.0)
	var y := HeardSpots.new({}, {}, 3, RATE, 3.0, {}, Earshot.of(file, 3, LONG), HeardSpots.said_of(file))
	var l := PackedFloat32Array()
	while l.size() < RATE * 2:
		l.append_array(y.render_ahead(700)[0])
	var same := true
	for i in RATE * 2:
		same = same and l[i] == (whole[0] as PackedFloat32Array)[i]
	_ok(same and _loud(l) > 0.0, "the samples are the same however they are asked for")


func _field() -> void:
	var file := _file([_way("w", 0.0, STILL)], [])
	var sound := Soundscape.sanitize({"static": {"size": 0.8}})
	var plain := SynthPlace.new(sound, {}, 3, RATE).render_ahead(RATE)
	_ok(plain[0] == _made(file, 0.0, 1.0, sound)[0].slice(0, plain[0].size()), "a place with none is its field as it was")
	file["heard"]["water"] = 1.0
	var rough := func(x: PackedFloat32Array) -> float:
		var d := 0.0
		for i in range(RATE / 2, RATE - 1):
			d += absf(x[i + 1] - x[i])
		return d / maxf(_loud(x), 1e-9)
	_ok(rough.call(_made(file, 0.0, 1.0, sound)[0]) < rough.call(plain[0]) * 0.6, "under water the field is muffled too")
	_ok(HeardSpots.said_of({"heard": {"sounds": "sounds_night"}}).none(), "one that says nothing of either has none")


func _problems() -> void:
	var ways := [_way("w", 0.0, STILL)]
	var said := func(p: Dictionary) -> String: return "\n".join(HeardSpots.problems(_file(ways, [p])))
	_ok(said.call(_spot("a", [[0, 2, -10]])) == "", "a good one has nothing wrong with it (%s)"
		% said.call(_spot("a", [[0, 2, -10]])))
	_ok("no way comes near" in said.call(_spot("a", [[0, 2, -900]])), "one no way comes near is said")
	_ok("parts of a sound" in said.call({"name": "a", "at": [[0, 2, 0]], "sound": {}}), "...one with no sound")
	_ok("where it is" in said.call({"name": "a", "sound": HUM}), "...one that is nowhere")
	_ok("leads none" in said.call({"name": "a", "by": "nobody", "sound": HUM}), "...one of a creature that leads no way")
	var among := _file(ways, [_spot("a", [[0, 2, -10]])])
	among["world"]["passes"]["only"] = false
	_ok("only where" in "\n".join(HeardSpots.problems(among)), "...and any where the camera is not known ahead")


func _card() -> void:
	var file := _file([_way("w", 0.0, STILL)], [_spot("the pump", [[4, 2, -5]])])
	var row: Array = SoundField.listed(file, 3).filter(func(x: Dictionary) -> bool: return x["name"] == "The pump")
	_ok(row.size() == 1 and row[0]["line"] == "Hum, heard from the camera up to 100 m off.", "the card lists it (%s)" % str(row))
	var with := func(how: Dictionary) -> HeardSpots.Said: return HeardSpots.said_of(file, {String(row[0]["part"]): how})
	_ok((with.call({"on": false}) as HeardSpots.Said).spots.is_empty(), "set aside there it is not heard")
	_ok((with.call({"level": 6.0}) as HeardSpots.Said).spots[0].level > 1.9, "...and leveled there it is louder")


func _kinds() -> void:
	var play := func(sound: Dictionary) -> PackedFloat32Array:
		return SynthPlace.new(Soundscape.sanitize(sound), {}, 3, 11025).render_ahead(11025 * 17)[0]
	_ok(play.call({"works": {"size": 0.5}}) == play.call({"works": {"size": 0.5, "kind": "machines"}}),
		"machines are what keeps time of itself")
	var drums: PackedFloat32Array = play.call({"works": {"kind": "drums", "size": 1.0, "beat": 1.0}})
	_ok(_loud(drums, 11025 * 4, 11025 * 9) > _loud(drums, 11025 * 14, 11025 * 16) * 8.0,
		"drums are played for a round, then rested")
	_ok(_loud(play.call({"drips": {"kind": "coins", "size": 1.0, "often": 1.0}})) > 0.0, "coins are heard")
	_ok(_loud(play.call({"creatures": [{"name": "w", "size": 1.0, "calls": ["song"], "rate": 20}]})) > 0.0, "a whale sings")
