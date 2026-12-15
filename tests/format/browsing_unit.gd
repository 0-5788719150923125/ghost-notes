extends "res://tests/unit_ok_case.gd"

## browsing_unit - a screen read over show time, its engines alone ([BrowseActs], [Scrolled], [FlatSight], [method
## BrowsingPart.clock_of], [FaceLaid]), each told numbers the tablet's are not. No renderer.
##
## - The acts as they fell: the device turns and its two layouts dissolve over the turn, the new one held from the middle; the
##   hand is busy while it works and only looking while it thinks; each act is a step the screen is drawn from (control: the same
##   acts at twice the speed are done in half the time; the same list handed again is not read again).
## - The line read is kept in the band the hand keeps it in, high or low (control: the other's is read outside it).
## - A page is closed in on as it is read and let go at its end, one barely written on less, one looked at held part way, none
##   while the hand works; another page is another look, quickly; its distances follow the size of the page.
## - A chapter's clock is the same wherever the reading starts, its rests where its acts are.
## - A point of a picture on a face is found in the world and back, however the thing lies (control: for a picture of another size
##   it is elsewhere).
##
##   a unit of tests/format/format_units_check.gd (`-- --only=browsing_unit`)

const PAGE := "<!-- url: long.test -->\n\n# Long\n\n%s\n\n<!-- landscape -->\n\nOnce more, on its side.\n\n<!-- new tab -->\n<!-- url: next.test -->\n\nThe next page.\n"


func _init() -> void:
	var long := PackedStringArray()
	for p in 14:
		long.append("Line %d goes on for a while so that the page has to move under whoever reads it. And another after it." % p)
	var doc := WebScript.parse(PAGE % "\n\n".join(long))
	var placed := _placed(doc, 1.0)
	_acts(placed, _placed(doc, 2.0))
	_scrolled(doc, placed)
	_sight()
	_clock(doc)
	_face()
	print("browsing_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## The words read and the acts placed in the rests between them: `[schedule, starts, ends]`, the hand [param speed] quick.
func _placed(doc: Dictionary, speed: float) -> Array:
	var st0 := PackedFloat32Array()
	var st1 := PackedFloat32Array()
	var sched: Array = []
	var t := 1.0
	var next := 0
	var asked: Array = doc["actions"]
	for si in (doc["spoken"] as PackedInt32Array).size():
		while next < asked.size() and int((asked[next] as Dictionary)["after"]) <= si:
			sched.append({"a": asked[next], "t0": t, "s": 1.0 / speed})
			t += float((asked[next] as Dictionary)["dur"]) / speed
			next += 1
		st0.append(t)
		st1.append(t + 0.3)
		t += 0.4
	return [sched, st0, st1]


func _of_kind(sched: Array, kind: String) -> Dictionary:
	for e: Dictionary in sched:
		if String((e["a"] as Dictionary)["kind"]) == kind:
			return e
	return {}


func _acts(placed: Array, quick: Array) -> void:
	var acts := BrowseActs.new()
	_ok(acts.take(placed[0]) and not acts.take(placed[0]), "the acts are read once for a list")
	var turn := _of_kind(placed[0], "rotate")
	var ph := BrowseActs.phases(turn["a"])
	var t0 := float(turn["t0"])
	var mid := t0 + (float(ph["fade0"]) + float(ph["fade1"])) * 0.5
	_ok(acts.turn_at(t0) == 0.0 and acts.turn_at(t0 + float(ph["cam1"]) * 0.5) == 0.5 and acts.turn_at(t0 + 5.0) == 1.0
		and acts.orient_at(mid - 0.01) == 0 and acts.orient_at(mid + 0.01) == 1 and acts.fade_at(mid).z == 0.5
		and acts.fade_at(t0) == BrowseActs.WHOLE, "it turns on its side, the new layout held from the middle of the dissolve")
	var fast := BrowseActs.new()
	fast.take(quick[0])
	var f0 := float(_of_kind(quick[0], "rotate")["t0"])
	_ok(fast.turn_at(f0 + float(ph["cam1"]) * 0.5) == 1.0, "control: at twice the speed it has turned in half the time")
	var tab := _of_kind(placed[0], "tab")
	var thinks := float(BrowseActs.phases(tab["a"])["think"])
	_ok(acts.hand_at(float(tab["t0"]) + thinks * 0.5) == BrowseActs.SKIMMING and acts.hand_at(float(tab["t0"]) + thinks + 0.1)
		== BrowseActs.BUSY and acts.hand_at(float((placed[1] as PackedFloat32Array)[40])) == 0,
		"the hand thinks, then works; while the page is read it is still")
	var here := acts.shown_at(1)
	_ok(acts.shown_at(0) < here and acts.arrived_at(1, here - 0.1) == -INF and acts.arrived_at(1, here + 1.0) == here
		and acts.shown_at(9) == INF and acts.steps.size() >= 4, "each page comes up where its act fell (%d steps)"
			% acts.steps.size())


func _scrolled(doc: Dictionary, placed: Array) -> void:
	var acts := BrowseActs.new()
	acts.take(placed[0])
	var screen := ScreenBrowsing.new()
	screen.begin(doc)
	var lowest := PackedFloat32Array()
	var highest := PackedFloat32Array()
	var swiped := PackedInt32Array()
	for row: Dictionary in [{"from": 0.05, "to": 0.3}, {"from": 0.5, "to": 0.85}]:
		var pages := Scrolled.new(row)
		pages.begin(doc, screen, acts)
		pages.plan(placed[1], placed[2])
		var low := 0.0
		var high := 1.0
		var moved := {}
		for si in (doc["spoken"] as PackedInt32Array).size():
			var w: Dictionary = doc["words"][doc["spoken"][si]]
			var t := float((placed[1] as PackedFloat32Array)[si]) + 0.15
			if int(w["page"]) != 0 or acts.orient_at(t) != 0:
				continue
			var at := pages.at(0, t, 0)
			moved[at] = true
			var y := ((screen.page(0, 0).word_rect[doc["spoken"][si]] as Rect2).get_center().y - at) / ScreenBrowsing.view(0)
			low = maxf(low, y)
			if at > 0.0:
				high = minf(high, y)
		lowest.append(low)
		highest.append(high)
		swiped.append(moved.size())
	_ok(lowest[0] < 0.36 and lowest[1] < 0.9 and lowest[1] > 0.6 and swiped[0] > 2,
		"a line is kept high on the page or low, as the hand keeps it (to %.2f, to %.2f; %d places)"
			% [lowest[0], lowest[1], swiped[0]])
	_ok(lowest[1] > 0.36, "control: the one kept low is read below where the other is kept (%.2f)" % lowest[1])


func _sight() -> void:
	var sight := FlatSight.new({"tall": 0.1, "wide": [1.0, 0.8], "near": [0.5, 0.4], "arc_words": 20.0, "arrive_wide": 2.0,
		"arrive_ease": 1.0})
	var of := func(share: float, words: int) -> float: return sight.arc(WritingWatch.Reading.through(share, words))
	_ok(of.call(0.0, 50) == 0.0 and of.call(0.5, 50) == 1.0 and of.call(1.0, 50) == 0.0 and of.call(0.5, 10) == 0.5,
		"a page is closed in on and let go, one half the words half as far")
	var up := FlatSight.Up.new()
	up.page = 0
	up.what = "first"
	up.arc = 1.0
	up.since = 10.0
	var band := Vector2(0.2, 0.4)
	for _i in 200:
		sight.step(up, band, 0.1)
	var read := sight.k
	var slow := sight.pace
	up.looked = true
	sight.step(up, band, 0.1)
	var looked := sight.k
	up.looked = false
	up.busy = true
	sight.step(up, band, 0.1)
	var busy := sight.k
	up.busy = false
	up.what = "second"
	up.since = 0.5
	sight.step(up, band, 0.1)
	_ok(read == 1.0 and looked == 0.5 and busy == 0.0 and sight.k == 0.0 and slow == 1.0 and sight.pace < 0.5,
		"close to read, half way to look, wide while the hand works and as another page comes up, quickly (pace %.2f)"
			% sight.pace)
	var shot := FlatShot.new()
	var face := FaceLaid.new(Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO), Vector2(0.15, 0.2))
	sight.fit(face.size.y)
	sight.frame(shot, face, up, Vector3.ZERO)
	var upright := shot.wide_dist
	up.turned = 1.0
	sight.frame(shot, face, up, Vector3.ZERO)
	_ok(is_equal_approx(upright, 2.0) and is_equal_approx(shot.wide_dist, 1.6) and is_equal_approx(shot.close_dist, 0.8)
		and shot.heading > 89.0,
		"a page twice the size is seen from twice as far, one on its side from nearer, a quarter turn round (%.2f, %.2f)"
		% [upright, shot.wide_dist])


func _clock(doc: Dictionary) -> void:
	var n := (doc["spoken"] as PackedInt32Array).size()
	var a := BrowsingPart.clock_of(n, doc["actions"], 2.0, 0.5)
	var bare := BrowsingPart.clock_of(n, [], 2.0, 0.5)
	var first := int((doc["actions"][0] as Dictionary)["after"])
	_ok(a.size() == n and bare[0] == 2.0 and a[first] > bare[first] and is_equal_approx(bare[3], 2.0
		+ 3.0 * BrowsingPart.WORD) and a[n - 1] - bare[n - 1] > 5.0,
		"a chapter's clock rests where its acts are (%.1f s of them)" % (a[n - 1] - bare[n - 1]))


func _face() -> void:
	var laid := Transform3D(Basis(Vector3.UP, deg_to_rad(30.0)) * Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP),
		Vector3(0.2, 0.1, -0.3))
	var face := FaceLaid.new(laid, Vector2(0.15, 0.2))
	var of := Vector2(600.0, 800.0)
	var p := Vector2(120.0, 700.0)
	var at := face.point(p, of)
	_ok(face.pixel(at, of).distance_to(p) < 0.01 and absf(face.plane().distance_to(at)) < 1e-5 and absf(face.heading() - 30.0)
		< 0.01
		and face.point(of * 0.5, of).distance_to(laid.origin) < 1e-6, "a point on a face is found in the world and back")
	_ok(face.pixel(at, of * 2.0).distance_to(p) > 100.0, "control: not for a picture of another size")
