extends "res://tests/unit_ok_case.gd"

## When and over what the ground's creatures are walked ([method GroundLife.trip]): a unit of
## tests/world/cities_units_check.gd (`-- --only=ground_trip_unit`)
## Group: cities
##
## - A kind is walked while the nearest ground a shot shows is within sight of it, until one is too small to be made out
##   ([constant LookedAt.FAR]), and no longer: a camera drawing out from it leaves it behind (control: a kind seen from as far as
##   the camera ever goes is walked to the end).
## - It is walked over what stands there and through none of it, and what it seeks is its food.
## - A walk is kept, and opened by whoever would walk the same.
## - One of a crowd is told how much room there is: no solid is nearer any place than its picture says, read as the card reads
##   it, and nearly all of the room is told (control: two dozen spots tried round a place miss solids in it).
## - A kind there would be thousands of is left to its shader, and near the camera there are as many as it says, its first grid
##   holding too few (control: alone it does).


func _init() -> void:
	# a camera drawing straight out, steeply down, from 10 cm off to 10 m in a hundred seconds
	var shots := ShownShots.new(PackedVector2Array([Vector2(0.0, 100.0)]), func(t: float) -> EyeShot:
		var off := 0.1 * pow(100.0, t / 100.0)
		var e := EyeShot.new()
		e.eye = Vector3(0.0, sin(1.05), cos(1.05)) * off
		e.fov = 36.0
		return e, 9.0 / 16.0)
	var at := PackedVector2Array()
	var bottom := PackedFloat32Array()
	var size := PackedVector3Array()
	var yaw := PackedFloat32Array()
	for i in 40:
		at.append(Vector2.from_angle(i * 2.4) * (4.0 + i * 1.5))
		bottom.append(0.0)
		size.append(Vector3(4.0, 3.0, 3.0))
		yaw.append(i * 31.0)
	var solid := {"at": at, "bottom": bottom, "size": size, "yaw": yaw}
	var stood := {"slab": {"top": 0.0}, "lanes": [], "placed": {"crumbs": solid}}
	var near := _trip(stood, shots, {"seen_to": 100.0})
	# (when the camera is as far off as one of 1 cm can be made out, and what a walk is given either side)
	var gone := 100.0 * log(LookedAt.FAR / 10.0) / log(100.0)
	_ok(near.ask.from == 0.0 and near.ask.to > gone - 15.0 and near.ask.to < gone + 10.0,
		"walked while it is in sight (%.0f to %.0f s)"
		% [near.ask.from, near.ask.to])
	var far := _trip(stood, shots, {"seen_to": 5000.0, "many": 1.0})
	_ok(far.ask.to >= 100.0, "CONTROL: one seen from anywhere, to the end (%.0f s)" % far.ask.to)
	_ok(not near.crowded and _trip(stood, shots, {"seen_to": 5000.0, "many": 100000.0}).crowded,
		"thousands are left to the shader")
	_roomy(_trip(stood, shots, {"seen_to": 100.0, "many": 1.0e6}))
	var germs := {"length": 0.001, "many": 2.0e8}
	var grids := GroundLife.grids(germs, 0.36, 44)
	var there := PackedFloat32Array()
	for g in grids:
		there.append(g.y / pow(g.x * 2.0 / 44.0, 2.0) * 1.0e4)
	var sum := 0.0
	for n in there:
		sum += n
	_ok(grids.size() == 2 and is_equal_approx(grids[0].x, 0.36) and grids[1].x >= 0.1 and absf(sum / 2.0e8 - 1.0) < 0.01,
		"a crowd is as many as it says near the camera (%d grids, %.0f a square mm)" % [grids.size(), sum * 1.0e-6])
	_ok(there[0] < 2.0e8 * 0.5, "CONTROL: its first grid alone holds too few (%.0f)" % (there[0] * 1.0e-6))
	_ok(GroundLife.grids({"length": 1.0, "many": 1.0}, 360.0, 16).size() == 1, "a few have one grid")
	var ways := near.walked()
	_ok(ways != null and ways.many > 5 and near.ask.solid.at.size() == 40 and near.ask.food.size() == 40,
		"over what stands, to what it seeks (%d walked among %d, %d of them food)"
		% [ways.many if ways != null else 0, near.ask.solid.at.size(), near.ask.food.size()])
	var through := 0
	for k in ways.many:
		for i in range(0, ways.image.get_width(), 7):
			var here := ways.image.get_pixel(i, k * Foraging.ROWS)
			through += int(near.ask.solid.near(Vector2(here.r, here.g)).y < 0.0)
	_ok(through == 0, "and through none of it (%d)" % through)
	_kept(stood, shots, ways)
	quit(1 if _fails > 0 else 0)


func _roomy(crowd: GroundLife.Trip) -> void:
	var room := crowd.room()
	var n := room.image.get_width()
	var px := room.rect.size.x / n
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var over := 0
	var least := INF
	var open := 0
	var missed := 0
	var solid := crowd.ask.solid
	for tried in 6000:
		# (every other one tried beside something that stands, where the room is narrow)
		var at := Vector2(r.randf_range(1.0, n - 2.0), r.randf_range(1.0, n - 2.0))
		if tried % 2 == 0 and not solid.at.is_empty():
			var k := r.randi_range(0, solid.at.size() - 1)
			var by := solid.at[k] + Vector2.from_angle(r.randf() * TAU) \
				* (solid.half[k].length() + r.randf() * crowd.ask.long * 5.0)
			at = ((by - room.rect.position) / px - Vector2(0.5, 0.5)).clamp(Vector2.ONE, Vector2.ONE * (n - 2.0))
		var c := Vector2i(at.floor())
		var u := at - Vector2(c)
		var said := lerpf(lerpf(room.image.get_pixelv(c).r, room.image.get_pixel(c.x + 1, c.y).r, u.x),
			lerpf(room.image.get_pixel(c.x, c.y + 1).r, room.image.get_pixel(c.x + 1, c.y + 1).r, u.x), u.y)
		var p := room.rect.position + (at + Vector2(0.5, 0.5)) * px
		var is_off := INF
		for i in crowd.ask.solid.at.size():
			is_off = minf(is_off, crowd.ask.solid.off(i, p).z)
		if is_off <= 0.0:
			over += int(said > 0.0)
			continue
		over += int(said > is_off + 0.001)
		if is_off < crowd.ask.long * 5.0:
			open += 1
			least = minf(least, said - is_off)
		# (a ring five lengths wide)
		var ring := crowd.ask.long * 5.0
		if is_off < ring * 0.9:
			var found := false
			for k in 24:
				var q := p + Vector2.from_angle(TAU * k / 12.0) * ring * (1.0 if k < 12 else 0.5)
				found = found or crowd.ask.solid.near(q).y < 0.0
			missed += int(not found)
	_ok(over == 0 and open > 500 and least > -px * 2.5,
		"a crowd is told no more room than there is (%d over, %d near, short by %.2f at the most)"
		% [over, open, -least])
	_ok(missed > 0, "CONTROL: spots tried round a place miss what stands there (%d)" % missed)


static func _trip(stood: Dictionary, shots: ShownShots, said: Dictionary) -> GroundLife.Trip:
	var values := {"length": 1.0, "speed": 2.0, "rest": 1.0, "seed": 3, "many": 40.0, "out": 1.0, "keeps": GroundLife.KEEPS[2],
		"shy": 0.0, "seeks": "crumbs"}
	values.merge(said, true)
	return GroundLife.trip(stood, CritterBody, values, shots, 100.0)


## A walk kept is opened again by whoever would walk the same, to the last number; anything it is walked from changed is another.
func _kept(stood: Dictionary, shots: ShownShots, ways: Foraging.Ways) -> void:
	KeptStages.moved = ProjectSettings.globalize_path("user://ground_trip_unit_%d" % OS.get_process_id())
	var first := _trip(stood, shots, {"seen_to": 100.0})
	var walked := first.walked(true)
	_ok(not first.opened and walked.image.get_data() == ways.image.get_data(), "CONTROL: nothing kept, it is walked")
	var again := _trip(stood, shots, {"seen_to": 100.0})
	var opened := again.walked(true)
	_ok(again.opened and str(opened.plain()) == str(ways.plain()), "walked once, it is opened, and is the same walk")
	var key := first.key()
	for said: Array in [["speed", 2.1], ["shy", 5.0], ["seed", 4], ["rest", 1.5]]:
		var other := _trip(stood, shots, {"seen_to": 100.0, said[0]: said[1]})
		other.walked()
		_ok(not other.opened and other.key() != key, "another %s is another walk" % said[0])
	var moved := stood.duplicate(true)
	var at: PackedVector2Array = moved["placed"]["crumbs"]["at"]
	at[3] += Vector2(0.5, 0.0)
	moved["placed"]["crumbs"]["at"] = at
	var round := _trip(moved, shots, {"seen_to": 100.0})
	round.walked()
	_ok(not round.opened, "one thing moved where they go is another walk")
	Files.remove_tree(KeptStages.moved)
	KeptStages.moved = ""
