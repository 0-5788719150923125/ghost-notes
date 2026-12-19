extends "res://tests/unit_ok_case.gd"

## A net of lines ([LineNet], the layout `strung`) and how it is drawn ([HungLines]): a unit of tests/world/world_units_check.gd.
##
## - a town of streets, a pole here and there and a hamlet far off: every house is served and all of it is one net, poles stood on
##   the way to what none is near (control: with no pole to stand, the hamlet is out of reach and said to be).
## - no line goes through a house or comes lower than it may over the ground, its sag within its slack (control: the same ends let
##   hang far do; a kind that may touch does touch).
## - the same number hangs the same net, another another.
## - every kind there is reads and is drawn within its bounds; none hangs nothing; a net on the walls keeps to them.
## - a line is drawn from end to end as a copy; what hangs on one hangs at its height, turned along it.


# Houses in blocks over [param n] by [param n] streets, and a hamlet of 6 far off.
static func _town(n: int) -> WallSpots.Stood:
	var s := WallSpots.Stood.new()
	var dice := Roll.rng(5, "town")
	for x in n:
		for z in n:
			for k in 6:
				for side: float in [-1.0, 1.0]:
					_house(s, Vector2(x * 34.0 + k * 4.4, z * 16.0 + side * 2.6), 0.0 if side > 0.0 else 180.0,
						dice.randf_range(4.0, 7.0))
	for k in 6:
		_house(s, Vector2(-150.0 - k * 7.0, 60.0 + (k % 2) * 8.0), k * 40.0, 5.0)
	return s


static func _house(s: WallSpots.Stood, at: Vector2, yaw: float, tall: float) -> void:
	s.at.append(at)
	s.bottom.append(0.0)
	s.size.append(Vector3(4, tall, 4))
	s.yaw.append(yaw)


static func _poles(n: int) -> Array[LineNet.Support]:
	var out: Array[LineNet.Support] = []
	for z in n:
		for k in n * 3:
			var p := LineNet.Support.new()
			p.at = Vector2(k * 11.0, z * 16.0 + 6.0)
			p.yaw = PI * 0.5
			for h: float in [-0.5, 0.0, 0.5]:
				p.holds.append(Vector3(p.at.x, 8.0, p.at.y + h))
			out.append(p)
	return out


# How many of [param net]'s lines pass through a house neither of their ends is on, and the lowest any comes between its ends.
static func _through(net: LineNet.Net, s: WallSpots.Stood) -> Vector2:
	var hit := 0
	var low := INF
	for i in net.count():
		if net.sort[i] == LineNet.LOOSE:
			continue
		var struck := false
		for k in range(1, 20):
			var p := net.at(i, k / 20.0)
			low = minf(low, p.y)
			for j in s.at.size():
				var q := (Vector2(p.x, p.z) - s.at[j]).rotated(deg_to_rad(s.yaw[j]))
				if absf(q.x) < s.size[j].x * 0.5 - 0.7 and absf(q.y) < s.size[j].z * 0.5 - 0.7 and p.y < s.size[j].y - 0.05 :
					struck = true
		hit += 1 if struck else 0
	return Vector2(hit, low)


func _init() -> void:
	var town := _town(3)
	var none: Array[WallSpots.Stood] = []
	var how := LineNet.how_of("neat", {"served": 1.0, "over": 2.0}, 3)
	var net := LineNet.strung(how, town, _poles(3), none, null, 3)
	print("  %d houses, %d lines, %d poles of its own, %d touching"
		% [town.at.size(), net.count(), net.poles.size(), net.touching])
	_ok(net.unserved() == 0 and net.asked.count(1) == town.at.size(), "every house is served, in one net (%d left)"
		% net.unserved())
	_ok(net.poles.size() > 3, "poles are stood on the way to the hamlet")
	var bare := LineNet.strung(how, town, _poles(3), none, null, 3, false)
	_ok(bare.unserved() == 6, "THE CONTROL: with no pole to stand the hamlet is left out (%d)" % bare.unserved())
	var met := _through(net, town)
	_ok(met.x <= net.touching and net.touching <= 1 and met.y >= 1.99, "no line goes through a house or hangs too low: %s" % met)
	var longest := 0.0
	for i in net.count():
		longest = maxf(longest, net.sag[i] / LineNet._sagged(0.009 * 1.3, net.a[i].distance_to(net.b[i])))
	_ok(longest <= 1.0, "each hangs within its slack (%.2f)" % longest)
	for i in net.count():
		net.sag[i] += 5.0
	var dropped := _through(net, town)
	_ok(dropped.x > 0.0 and dropped.y < 1.9, "THE CONTROL: let hang far, they do: %s" % dropped)

	var again := LineNet.strung(how, town, _poles(3), none, null, 3)
	var same := LineNet.strung(how, town, _poles(3), none, null, 3)
	var other := LineNet.strung(how, town, _poles(3), none, null, 4)
	_ok(again.a == same.a and again.b == same.b and again.sag == same.sag, "the same number hangs the same net")
	_ok(again.sag != other.sag, "...and another another")

	for k: Dictionary in LineNet.told():
		var said := LineNet.how_of(String(k["key"]), null, 9)
		var wrong := Schema.problems(said, LineNet.FIELDS, "how")
		var one := LineNet.strung(said, town, _poles(3), none, null, 9)
		print("  %s: %d lines, %d of %d unserved, %d touching"
			% [k["key"], one.count(), one.unserved(), one.asked.count(1), one.touching])
		_ok(wrong.is_empty() and one.count() > 0, "%s reads and hangs (%s)" % [k["key"], wrong])
		if String(k["key"]) == "lines_tangled":
			_ok(one.touching > 0 and one.sort.has(LineNet.MESS) and one.sort.has(LineNet.LOOSE),
				"a tangle touches, with needless lines and loose ends")
		if String(k["key"]) == "lines_walls":
			var far := 0.0
			for i in one.count():
				far = maxf(far, one.a[i].distance_to(one.b[i]))
			_ok(far <= 4.6, "on the walls none is longer than a wall or a gap (%.1f)" % far)
			_ok(int(_through(one, town).x) == 0, "...and none goes through one")
	print("  ", LineNet.problems("braided", null), LineNet.problems("neat", {"through": "tunnel"}),
		LineNet.problems("neat", {"served": 1}))
	_ok(LineNet.strung(LineNet.how_of("", null, 1), town, _poles(3), none, null, 1).count() == 0,
		"with no kind said nothing is hung")
	_ok(not LineNet.problems("braided", null).is_empty() and not LineNet.problems("neat", {"through": "tunnel"}).is_empty()
		and LineNet.problems("neat", {"served": 1}).is_empty(), "a kind there is none of and a way there is none of are said")

	# a house whose long walls end at its eaves, half way up, its gables going on
	var eaved := PackedFloat32Array()
	eaved.resize(WallSpots.SIDES * WallSpots.UP * WallSpots.ALONG)
	eaved.fill(WallSpots.NONE)
	for s in WallSpots.SIDES:
		for v in (WallSpots.UP if s % 2 == 1 else WallSpots.UP / 2):
			for u in WallSpots.ALONG:
				eaved[(s * WallSpots.UP + v) * WallSpots.ALONG + u] = 0.1
	var gird := LineNet._gird(eaved)
	_ok(gird[0] < 0.5 and gird[0] > 0.4 and is_equal_approx(gird[1], 0.1),
		"lines go round a house under its eaves, on its walls (%.2f up)" % gird[0])
	for s: int in [0, 2]:
		for i in WallSpots.UP * WallSpots.ALONG:
			eaved[s * WallSpots.UP * WallSpots.ALONG + i] = 0.1
	_ok(LineNet._gird(eaved)[0] > 0.8, "THE CONTROL: with walls all the way up they go round high")

	var copies := HungLines.copies_of(again)
	var xf := copies.xforms[0]
	_ok((xf * Vector3(-0.5, 0, 0)).distance_to(again.a[0] * 0.01) < 1e-5
		and (xf * Vector3(0.5, 0, 0)).distance_to(again.b[0] * 0.01) < 1e-5
		and (xf * Vector3(0, 1, 0)).distance_to(again.at(0, 0.5) * 0.01) < 1e-5, "a copy is its line: its ends and its middle")
	var node := HungLines.drawn(copies)
	var drawn := 0
	for c in node.get_children():
		drawn += (c as MultiMeshInstance3D).multimesh.instance_count
	_ok(drawn == again.count(), "every line is drawn once")
	node.free()
	var pts := LineNet.points({"which": "trunk", "share": 1.0, "spacing": 2.0}, again, 2)
	_ok(pts.count() > 20 and pts.base[0] < 8.6 and pts.base[0] > 5.0, "what hangs on a run hangs at its height")
	_ok(LineNet.points({"which": "mess", "share": 1.0, "spacing": 2.0}, again, 2).count() == 0,
		"THE CONTROL: none on a sort there is none of")
	quit(0 if _fails == 0 else 1)
