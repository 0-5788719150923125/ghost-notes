extends SceneTree

## The test of work at the table ([Motions], [WorkActs], [Formula]; next/table_work.md), with no renderer.
##
##   godot --headless --path . --script res://tests/world/table_work_check.gd
##
## Each check's comment says what it asserts and its control. They cover: a formula is arithmetic and nothing else (it refuses
## unknown names; the control is Godot's own Expression, which runs `instance_from_id`); the clock (hands run at their rates, a
## scrubbed reading starts at its time, a hand an act sets goes on running); the work is done where it is seen; seated parts come
## out, set down on what is under them, grinding in a vessel, rubbing over a place by a hand's own motion, copies of a part are
## one part; what an act leaves stays; the reading cues the work (word cues, silences, filling to the next act's word, spare time
## shared by work not trips); a live reading's words arrive without a jump; moves go on through their places; made safe (an act
## with no beat, an unknown law, a track naming nothing are left out and said); put back as it was (lids, pestles, set down by a
## tray); written words; held-up things are never still; a part turned on its hinge or slid on its slide, or riding one, is never
## taken for still; a loose thing's size is its own. A pour is held by tests/world/physics_check.gd.

var _fails := 0


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _run() -> void:
	await process_frame
	for check: Variant in [_formula, _clock, _clock_law, _grind, _rub, _at_the_spot, _seated, _set_down, _carry, _through_keys,
		_copies,
		_cued,
			_live_words, _cue_order, _after_quiet, _until_its_word, _spare_to_work, _safe, _write, _held_up, _hinged_not_still,
				_loose_size,
			_put_back, _aloft, _press_part]:
		var done: Variant = (check as Callable).call()
		_ok(done == true, "%s stopped part way (a script error - see above)" % (check as Callable).get_method())
	print("table_work_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## A format with no stage, as far as [WorkActs] reads one: its root, its still air, its plan.
static func _format() -> TablePart:
	var m := TablePart.made()
	m._root3 = Node3D.new()
	m._props = Node3D.new()
	m._root3.add_child(m._props)
	m._wind = {}
	return m


## [param spec] built and stood on [param m] at [param at] (meters, the table's space): `{node, built, thing}`.
static func _stand(m: TablePart, spec: Dictionary, name: String, at: Vector3, seed := 5) -> Dictionary:
	var safe := Props.sanitize(spec, [])
	var thing: Dictionary = {}
	for t: Variant in safe["things"]:
		if String((t as Dictionary)["name"]) == name:
			thing = t
	var b := Props.build(thing, safe["materials"], seed)
	var node: Node3D = b["node"]
	node.transform = Transform3D(Basis.IDENTITY, at)
	m._props.add_child(node)
	m._work.take(thing, b, node)
	return {"node": node, "built": b, "thing": thing}


func _formula() -> bool:
	var vars := PackedStringArray(["t", "u"])
	var c := Formula.compile("90 + 30 * sin(tau * t / 1.5)", vars)
	_ok(bool(c["ok"]) and is_equal_approx(Formula.run(c["code"], {"t": 0.375}), 120.0),
		"90 + 30 sin(tau t / 1.5) at t = 0.375 is not 120")
	var p := Formula.compile("2 + 3 * 4 ^ 2 - -1", vars)
	_ok(bool(p["ok"]) and is_equal_approx(Formula.run(p["code"], {}), 51.0), "2 + 3 * 4^2 - -1 is not 51: %s"
		% str(Formula.run(p["code"], {})))
	var z := Formula.compile("1 / (t - t)", vars)
	_ok(bool(z["ok"]) and Formula.run(z["code"], {"t": 2.0}) == 0.0, "a division by zero is not 0")
	for bad: Variant in ["instance_from_id(1)", "print(1)", "OS.get_name()", "load(\"res://x\")", "t t", "sin(1, 2)", "(1",
		"Engine"]:
		_ok(not bool(Formula.compile(bad, vars)["ok"]), "the formula \"%s\" was not refused" % bad)
	# the control: Godot's own Expression, with no object behind it, still reaches a live object
	var e := Expression.new()
	e.parse("instance_from_id(%d).get_class()" % root.get_instance_id())
	_ok(str(e.execute([], null, false)) == "Window",
		"the control: Expression no longer reaches a live object (then it might be safe - look again)")
	return true


## A wall clock: a face, and the hands named, hinged at the dial's middle (z toward the reader).
static func _clock_spec(jointed: bool) -> Dictionary:
	var hand := func(nm: String, length: float, run: Dictionary) -> Dictionary:
		var p := {"name": nm, "shape": "box", "size": [0.3, length, 0.1], "at": [0, 10, 1.2], "material": "brass"}
		if jointed:
			p["joint"] = {"kind": "hinge", "at": [0, 10, 1.2], "axis": [0, 0, 1]}
			p["runs"] = run
		return p
	return {"things": [{"name": "the clock", "parts": [
		{"shape": "lathe", "profile": [[0, 0], [6, 0], [6, 1], [0, 1]], "turn": [90, 0, 0], "at": [0, 10, 0],
			"material": "brass"},
		hand.call("minute hand", 4.5, {"law": "turn", "rate": -0.1}),
		hand.call("hour hand", 3.0, {"law": "turn", "rate": -1.0 / 120.0, "from": -90.0}),
		hand.call("second hand", 5.0, {"law": "turn", "rate": -6.0, "tick": 60})]}],
		"materials": {"brass": {"kind": "metal", "color": "#b08d3c"}}}


## How far a work's node is turned about z (degrees, clockwise from the reader's side positive).
static func _turned(n: Node3D) -> float:
	return -rad_to_deg(n.transform.basis.get_euler().z)


func _clock() -> bool:
	var m := _format()
	_stand(m, _clock_spec(true), "the clock", Vector3.ZERO)
	m._work.build(null, 0)
	var works: Array = m._work.works
	var by := {}
	for w: Variant in works:
		by[String((w as Dictionary)["name"])] = (w as Dictionary)["node"]
	_ok(by.has("minute hand") and by.has("hour hand") and by.has("second hand"), "the clock's hands are not working parts: %s"
		% str(by.keys()))
	if by.size() < 3:
		return true
	m._work.tick(0.0)
	_ok(absf(_turned(by["minute hand"])) < 0.01, "the minute hand is turned at the opening")
	_ok(absf(_turned(by["hour hand"]) - 90.0) < 0.01, "the hour hand does not stand at three: %s" % _turned(by["hour hand"]))
	m._work.tick(600.0)
	_ok(absf(_turned(by["minute hand"]) - 60.0) < 0.05, "ten minutes in, the minute hand has turned %s degrees, not 60"
		% _turned(by["minute hand"]))
	_ok(absf(_turned(by["hour hand"]) - 95.0) < 0.05, "ten minutes in, the hour hand stands at %s degrees, not 95"
		% _turned(by["hour hand"]))
	# the hand turns about the dial's middle: its pivot stays where it was
	var pivot := Vector3(0, 0.1, 0.012)
	_ok(((by["minute hand"] as Node3D).transform * pivot).distance_to(pivot) < 1e-5,
		"the minute hand did not turn about the dial's middle")
	# a ticking hand stands on its steps (a second and a half past a tick it has long settled)
	m._work.tick(10.5)
	var s := _turned(by["second hand"])
	_ok(absf(s - 60.0) < 0.2, "a ticking second hand stands at %s degrees ten and a half seconds in, not on its step at 60" % s)
	# the control: the same hands, named but with no joint and nothing to run, stand as built
	var still := _format()
	_stand(still, _clock_spec(false), "the clock", Vector3.ZERO)
	still._work.build(null, 0)
	still._work.tick(600.0)
	var moved := 0
	for w: Variant in still._work.works:
		if absf(_turned((w as Dictionary)["node"])) > 0.01:
			moved += 1
	_ok(moved == 0, "the control: %d hand(s) with no joint turned" % moved)
	return true


## A mortar (a bowl named, its floor a point, herbs in it) and its pestle (free, a tip and a grip).
static func _mortar_spec() -> Dictionary:
	return {"things": [
		{"name": "mortar", "parts": [
			{"name": "bowl", "shape": "lathe", "profile": [[0, 0], [5, 0], [6, 5], [6.5, 5.3], [5.4, 5], [4.3, 1.2], [0, 1.2]],
				"material": "stone", "points": {"floor": [0, 1.2, 0]}},
			{"name": "herbs", "shape": "ball", "size": [3, 1, 3], "at": [0, 1.2, 0], "material": "leaf"}]},
		{"name": "pestle", "parts": [
			{"name": "pestle", "shape": "lathe", "profile": [[0, 0], [1.1, 0, 0.5], [0.8, 4], [0.9, 12], [0, 12.4]],
				"smooth": true,
				"material": "stone", "joint": {"kind": "free"}, "points": {"tip": [0, 0, 0], "grip": [0, 12, 0]}}]}],
		"materials": {"stone": {"kind": "stone", "color": "#8a8580"}, "leaf": {"kind": "plant", "color": "#4a6a2a"}}}


## A kettle whose pot has a bar across its mouth and a coal bed beside it, each part with a `floor` of its own (the coal bed's
## first), and a spoon.
static func _kettle_spec() -> Dictionary:
	return {"things": [
		{"name": "kettle", "parts": [
			{"name": "coal bed", "shape": "box", "size": [6, 1, 6], "at": [12, 0, 0], "material": "stone",
				"points": {"floor": [12, 1, 0]}},
			{"name": "pot", "shape": "lathe", "profile": [[0, 0], [5, 0], [6, 5], [6.5, 5.3], [5.4, 5], [4.3, 1.2], [0, 1.2]],
				"material": "stone", "points": {"floor": [0, 1.2, 0]}},
			{"name": "bar", "shape": "box", "size": [14, 0.5, 1], "at": [0, 4.0, 0], "material": "stone"}]},
		{"name": "spoon", "parts": [
			{"name": "spoon", "shape": "lathe", "profile": [[0, 0], [0.6, 0, 0.3], [0.4, 3], [0.4, 14], [0, 14.3]],
				"smooth": true,
				"material": "stone", "joint": {"kind": "free"}, "points": {"tip": [0, 0, 0], "grip": [0, 14, 0]}}]}],
		"materials": {"stone": {"kind": "stone", "color": "#8a8580"}}}


## A PART NAMED "thing/part" IS FOUND WHERE A LAW NAMES IT, AND TOGETHER: an aim's `around` the pot's own floor and its `press`
## onto the pot's surface alone, so the spoon's tip goes round on the pot's floor - never the bar over it nor the coal bed beside
## it. A name that is not on the table refuses its track and `act` says why: never left out silently, and never a `press` kept
## while the `around` it goes round falls back to where the spoon stood. Controls: the whole kettle pressed meets the bar first,
## and the kettle's own `floor` is the coal bed's; a part that is not there, a point it does not have, and an `around` naming
## nothing beside a `press` that is found are each refused.
func _press_part() -> bool:
	var m := _format()
	var at := Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y)
	_stand(m, _kettle_spec(), "kettle", at)
	_stand(m, _kettle_spec(), "spoon", at + Vector3(0.0, 0.0, 0.15))
	var stir := func(around: String, press: String) -> Dictionary:
		return {"thing": "spoon", "part": "spoon", "law": "aim",
			"tip": {"point": "tip", "around": around, "radius": 1.5, "period": 2.0, "press": press, "gap": 0.3},
			"grip": {"point": "grip", "around": "kettle/pot.floor", "lift": 12, "radius": 3.0, "period": 2.0}}
	m._work.build({"acts": [
		{"name": "stir", "beat": 1, "length": 6, "tracks": [stir.call("kettle/pot.floor", "kettle/pot")]},
		{"name": "no-lid", "beat": 1, "length": 3, "tracks": [stir.call("kettle/pot.floor", "kettle/lid")]},
		{"name": "no-rim", "beat": 1, "length": 3, "tracks": [stir.call("kettle/pot.rim", "kettle/pot")]},
		{"name": "half", "beat": 1, "length": 3, "tracks": [stir.call("kettle/nothing.floor", "kettle/pot")]}]}, 1)
	var kept: Array = (m._work.acts as Array).map(func(a: Dictionary) -> String: return String(a["name"]))
	var said := "; ".join(m._work.notes)
	_ok(kept == ["stir"], "only the act whose every name is found is kept, not %s (%s)" % [str(kept), said])
	_ok(said.contains("no-lid") and said.contains("has no part called \"lid\""),
		"a press onto a part that is not there is not said: %s" % said)
	_ok(said.contains("no-rim") and said.contains("no point called \"rim\""),
		"an around a part's point it does not have is not said: %s" % said)
	_ok(said.contains("half") and said.contains("`around`") and said.contains("\"nothing\""),
		"a press found beside an around naming nothing is not refused whole: %s" % said)
	# ...what each names: the pot's floor and surface, not the kettle's
	var w := m._work
	var pw: int = w._work_of(w._thing_named("kettle"), "pot")
	var pot_floor: Vector3 = (w._rest["w%d:pose" % pw] as Transform3D) * Vector3(0.0, 0.012, 0.0)
	var floor_at: Vector3 = w.place_of("kettle/pot.floor", Vector3.INF)
	_ok(floor_at.distance_to(pot_floor) < 0.001, "\"kettle/pot.floor\" is %s, not the pot's floor %s"
		% [str(floor_at), str(pot_floor)])
	_ok(w.place_of("kettle.floor", Vector3.INF).distance_to(floor_at) > 0.05,
		"the control: the kettle's own floor is the pot's, not the coal bed's")
	var over := floor_at + Vector3(0.01, 0.02, 0.0)
	var on_pot := w._surface_under("kettle/pot", over)
	var on_kettle := w._surface_under("kettle", over)
	_ok(absf(on_pot - 0.012) < 0.0005, "the pot's surface under its middle is %.1f cm up, not its floor's 1.2" % (on_pot * 100.0))
	_ok(on_kettle > 0.04, "the control: the whole kettle pressed meets %.1f cm up, under the bar (4.5)" % (on_kettle * 100.0))
	if kept != ["stir"]:
		m._root3.free()
		return true
	# ...and the spoon's tip goes round on the pot's floor, its gap over it, once the hand has brought it there
	var times: Dictionary = w.rehearse(10.0)
	var g: Array = times["stir"]
	var sw: int = w._work_of(w._thing_named("spoon"), "spoon")
	var worst := 0.0
	w._planned = true
	for i in 10:
		var t := float(g[0]) + Work.BLEND_IN + 0.2 + float(i) * 0.45
		w.tick(t)
		var tip: Vector3 = w._world_of((w.works[sw] as Dictionary)["node"]) * Vector3.ZERO
		worst = maxf(worst, absf(tip.y - 0.015))
	w._planned = false
	_ok(worst < 0.001, "the spoon's tip pressed onto the pot is %.1f mm off its floor and gap while it stirs" % (worst * 1000.0))
	m._root3.free()
	return true


func _grind() -> bool:
	var m := _format()
	var mortar := _stand(m, _mortar_spec(), "mortar", Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y))
	_stand(m, _mortar_spec(), "pestle", Vector3(Tables.ORIGIN.x + 0.12, 0.0, Tables.ORIGIN.y))
	var acts := {"acts": [{"name": "grind", "beat": 1, "length": 6,
		"tracks": [{"thing": "pestle", "part": "pestle", "law": "aim",
			"tip": {"point": "tip", "around": "mortar.floor", "radius": 1.5, "period": 1.5, "press": "mortar", "gap": 0.3},
			"grip": {"point": "grip", "around": "mortar.floor", "lift": 13, "radius": 3.5, "period": 1.5}},
			{"thing": "mortar", "part": "herbs", "state": "grow", "law": "to", "value": 0.2}]},
		{"name": "smash", "beat": 2, "length": 3,
		"tracks": [{"thing": "pestle", "part": "pestle", "law": "aim",
			"tip": {"point": "tip", "around": "mortar.floor", "lift": -4.0, "radius": 5.0, "period": 3.0},
			"grip": {"point": "grip", "around": "mortar.floor", "lift": 9, "radius": 6, "period": 3.0}}]}]}
	m._work.build(acts, 2)
	_ok((m._work.acts as Array).size() == 2, "the grinding acts were not kept: %s" % "; ".join(m._work.notes))
	if (m._work.acts as Array).size() < 2:
		return true
	var times: Dictionary = m._work.rehearse(10.0)
	var g: Array = times["grind"]
	# The tip is on the bowl's surface, past the moment the hand brings it there - as the law puts it (`_planned`: the physics
	# then keeps the pestle's head out of the bowl's wall, physics_check's to hold)
	var tm: TriangleMesh = m._work._mesh_of(m._work._thing_named("mortar"))
	var pw: int = m._work._work_of(m._work._thing_named("pestle"), "pestle")
	var worst := 0.0
	m._work._planned = true
	for i in 12:
		var t := float(g[0]) + Work.BLEND_IN + 0.1 + float(i) * 0.4
		m._work.tick(t)
		var tip: Vector3 = m._work._world_of((m._work.works[pw] as Dictionary)["node"]) * Vector3.ZERO
		var hit: Dictionary = Work._ray(tm, tip + Vector3(0, 0.06, 0), Vector3.DOWN)
		if hit.is_empty():
			worst = INF
			break
		worst = maxf(worst, absf(tip.y - (hit["position"] as Vector3).y - 0.003))
	m._work._planned = false
	_ok(worst < 0.0006, "the pestle's tip leaves the bowl's surface by %s mm while it grinds"
		% str(snappedf(worst * 1000.0, 0.01)))
	var ok_check: Dictionary = m._work.check("grind")
	_ok(int(ok_check["through"]) == 0, "grinding pressed into the bowl is said to pass through something:\n%s"
		% String(ok_check["text"]))
	m._work.rehearse(10.0)
	m._work.tick(float(g[1]) + 1.0)
	var hw: int = m._work._work_of(m._work._thing_named("mortar"), "herbs")
	var herbs: Node3D = (m._work.works[hw] as Dictionary)["node"]
	_ok(absf(herbs.transform.basis.get_scale().x - 0.2) < 0.01, "the herbs ground away are %s of their size, not 0.2"
		% herbs.transform.basis.get_scale().x)
	# The control: the pestle driven down through the bowl's wall is caught
	var bad: Dictionary = m._work.check("smash")
	_ok(int(bad["through"]) > 0, "a pestle driven through the bowl's wall was not caught:\n%s" % String(bad["text"]))
	m._root3.free()
	return true


## A pestle rubbed back and forth over the mortar's floor ([constant Motions.LAWS] `rub`): it goes a reach either way along its
## heading (control: a rub of a hair's reach barely moves); aimed with its tip rubbing the floor, pressed on the bowl, its grip
## going round above as the herbs it works are ground down (as the grind's), it passes through nothing.
func _rub() -> bool:
	var spans := []
	for reach: Variant in [2.0, 0.1]:
		var m := _format()
		_stand(m, _mortar_spec(), "mortar", Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y))
		_stand(m, _mortar_spec(), "pestle", Vector3(Tables.ORIGIN.x + 0.12, 0.0, Tables.ORIGIN.y))
		m._work.build({"acts": [{"name": "rub", "beat": 1, "length": 6, "tracks": [{"thing": "pestle", "part": "pestle",
			"law": "rub", "at": "mortar.floor", "rub": {"law": "strokes", "pace": 1.5, "reach": reach}, "press": "mortar",
			"gap": 0.3}]}]}, 1)
		_ok((m._work.acts as Array).size() == 1, "the rub was not kept: %s" % "; ".join(m._work.notes))
		if (m._work.acts as Array).is_empty():
			m._root3.free()
			return true
		var t0 := float((m._work.rehearse(8.0)["rub"] as Array)[0])
		var pw: int = m._work._work_of(m._work._thing_named("pestle"), "pestle")
		var lo := Vector3.INF
		var hi := -Vector3.INF
		# (the plan as drawn, with no physics baked over it: `_planned`, as the grind's)
		m._work._planned = true
		for i in 40:
			m._work.tick(t0 + Work.BLEND_IN + 0.1 + float(i) * 0.12)
			var at: Vector3 = m._work._world_of((m._work.works[pw] as Dictionary)["node"]) * Vector3.ZERO
			lo = lo.min(at)
			hi = hi.max(at)
		m._work._planned = false
		spans.append(hi.x - lo.x)
		m._root3.free()
	_ok(float(spans[0]) > 0.02 and float(spans[0]) < 0.08, "a rub of a 2 cm reach goes %.1f cm along its heading, not 2-8"
		% (float(spans[0]) * 100.0))
	_ok(float(spans[1]) < float(spans[0]) * 0.3, "control: a rub of a hair's reach goes as far (%.1f against %.1f cm)"
		% [float(spans[1]) * 100.0, float(spans[0]) * 100.0])
	var g := _format()
	_stand(g, _mortar_spec(), "mortar", Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y))
	_stand(g, _mortar_spec(), "pestle", Vector3(Tables.ORIGIN.x + 0.12, 0.0, Tables.ORIGIN.y))
	g._work.build({"acts": [{"name": "work", "beat": 1, "length": 6, "tracks": [{"thing": "pestle", "part": "pestle",
		"law": "aim", "tip": {"point": "tip", "at": "mortar.floor", "rub": {"law": "strokes", "pace": 1.5, "reach": 1.5},
			"press": "mortar", "gap": 0.3},
		"grip": {"point": "grip", "around": "mortar.floor", "lift": 13, "radius": 3.5, "period": 1.5}},
		{"thing": "mortar", "part": "herbs", "state": "grow", "law": "to", "value": 0.2}]}]}, 1)
	_ok((g._work.acts as Array).size() == 1, "the rubbing aim was not kept: %s" % "; ".join(g._work.notes))
	if not (g._work.acts as Array).is_empty():
		g._work.rehearse(8.0)
		var c: Dictionary = g._work.check("work")
		_ok(int(c["through"]) == 0, "a pestle's tip rubbed over the mortar's floor is said to pass through something:\n%s"
			% String(c["text"]))
	g._root3.free()
	return true


func _clock_law() -> bool:
	var m := _format()
	var spec := _clock_spec(true)
	var parts: Array = ((spec["things"] as Array)[0] as Dictionary)["parts"]
	# written as the clock it is, the hour hand built at twelve and the video starting at three
	(parts[1] as Dictionary)["runs"] = {"clock": "minute"}
	(parts[2] as Dictionary)["runs"] = {"law": "clock", "hand": "hour", "shows": "12:00", "time": "3:00"}
	(parts[3] as Dictionary)["runs"] = {"law": "clock", "hand": "second"}
	_stand(m, spec, "the clock", Vector3.ZERO)
	m._work.build({"acts": [
		{"name": "set-it", "beat": "intro", "length": 4,
			"tracks": [{"thing": "the clock", "part": "minute hand", "law": "to", "value": -30}]},
		{"name": "turn-it", "beat": "intro", "length": 4,
			"tracks": [{"thing": "the clock", "part": "second hand", "law": "turn", "rate": -6}]}]}, 0)
	var by := {}
	for w: Variant in m._work.works:
		by[String((w as Dictionary)["name"])] = (w as Dictionary)["node"]
	var kept: Array = (m._work.acts as Array).map(func(a: Dictionary) -> String: return String(a["name"]))
	_ok(kept == ["set-it"], "a turn on a hand that runs was not left out: %s" % str(kept))
	_ok("; ".join(m._work.notes).contains("already runs all the time"), "a turn left out on a running hand was not said: %s"
		% "; ".join(m._work.notes))
	m._work.tick(0.0)
	_ok(absf(_turned(by["hour hand"]) - 90.0) < 0.01,
		"the hour hand built at twelve does not stand at three as the video starts: %s" % _turned(by["hour hand"]))
	m._work.tick(600.0)
	_ok(absf(_turned(by["hour hand"]) - 95.0) < 0.05, "ten minutes in, the clock's hour hand stands at %s degrees, not 95"
		% _turned(by["hour hand"]))
	m._work.tick(10.5)
	_ok(absf(_turned(by["second hand"]) - 60.0) < 0.2,
		"the clock's second hand does not tick: %s degrees ten and a half seconds in" % _turned(by["second hand"]))
	# A scrubbed reading's clock keeps the reading's time: begun ten minutes in, the hour hand stands where ten minutes into the
	# video has it - the control, from the top, stands at three
	m._work.since = 600.0
	m._work.tick(0.0)
	var scrubbed := _turned(by["hour hand"])
	m._work.since = 0.0
	m._work.tick(0.0)
	_ok(absf(scrubbed - 95.0) < 0.05,
		"a reading begun ten minutes in shows the hour hand at %s degrees, not 95: its clock began again" % scrubbed)
	_ok(absf(_turned(by["hour hand"]) - 90.0) < 0.01, "the control: from the top, the hour hand is not at three: %s"
		% _turned(by["hour hand"]))
	# A hand set by an act goes on running from where it was set: set to 30 past at 104 s, then 49.6 more by 600 s
	m._work.rehearse(100.0)
	m._work.tick(104.0)
	_ok(absf(_turned(by["minute hand"]) - 30.0) < 0.05, "the act did not set the minute hand to 30 degrees: %s"
		% _turned(by["minute hand"]))
	m._work.tick(600.0)
	_ok(absf(_turned(by["minute hand"]) - 79.6) < 0.05, "a minute hand an act set stood %s degrees at 600 s, not 79.6: it stopped"
		% _turned(by["minute hand"]))
	# the control: the same act on a hinge that runs nothing holds where it was set
	var still := _format()
	var spec2 := _clock_spec(true)
	((((spec2["things"] as Array)[0] as Dictionary)["parts"] as Array)[1] as Dictionary).erase("runs")
	_stand(still, spec2, "the clock", Vector3.ZERO)
	still._work.build({"acts": [{"name": "set-it", "beat": "intro", "length": 4,
		"tracks": [{"thing": "the clock", "part": "minute hand", "law": "to", "value": -30}]}]}, 0)
	still._work.rehearse(100.0)
	still._work.tick(600.0)
	var mh: Node3D = null
	for w: Variant in still._work.works:
		if String((w as Dictionary)["name"]) == "minute hand":
			mh = (w as Dictionary)["node"]
	_ok(mh != null and absf(_turned(mh) - 30.0) < 0.05, "the control: a hand that runs nothing moved on after its act: %s"
		% (_turned(mh) if mh != null else "none"))
	m._root3.free()
	still._root3.free()
	return true


## A mortar off to the left, its pestle its own part (as the first real set dresser built one): [param laid] -
## after the grinding the pestle is laid down on the table beside it, rather than left in the bowl.
func _bench(laid: bool) -> TablePart:
	var m := _format()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	m._plan.cam_base = TableLook.sample_layout(rng)["camera"]
	m._plan.cards_from = "none"
	var spec := _mortar_spec()
	var mortar: Dictionary = (spec["things"] as Array)[0]
	var pestle: Dictionary = ((((spec["things"] as Array)[1] as Dictionary)["parts"] as Array)[0] as Dictionary).duplicate(true)
	# standing in the bowl, its points in the mortar's own centimeters
	pestle["at"] = [0, 1.2, 0]
	pestle["points"] = {"tip": [0, 1.2, 0], "grip": [0, 13.2, 0]}
	mortar["parts"] = [(mortar["parts"] as Array)[0], pestle]
	_stand(m, spec, "mortar", Vector3(Tables.ORIGIN.x - 0.29, 0.0, Tables.ORIGIN.y - 0.12))
	var acts: Array = [
		{"name": "bring-mortar", "beat": "intro", "length": 3,
			"tracks": [{"thing": "mortar", "law": "carry", "to": "work", "lift": 4}]},
		{"name": "grind", "beat": "intro", "length": 6, "tracks": [{"thing": "mortar", "part": "pestle", "law": "aim",
			"tip": {"point": "tip", "around": "mortar.floor", "radius": 1.5, "period": 1.5, "press": "mortar", "gap": 0.3},
			"grip": {"point": "grip", "around": "mortar.floor", "lift": 13, "radius": 3.5, "period": 1.5}}]}]
	if laid:
		# ...lifted up out of the bowl first, then carried over and laid down (carried straight off, it went through the rim)
		acts.append({"name": "lay-pestle", "beat": "intro", "length": 3, "tracks": [
			{"thing": "mortar", "part": "pestle", "law": "path", "keys": [{"at": 0.0}, {"at": 0.35, "by": [0, 10, 0]}]},
			{"thing": "mortar", "part": "pestle", "law": "carry", "to": [12, 1, 6], "turn": [0, 0, 90], "lift": 3,
				"between": [0.36, 1.0]}]})
	acts.append({"name": "mortar-home", "beat": "intro", "length": 3, "tracks": [{"thing": "mortar", "law": "carry", "lift": 4}]})
	m._work.build({"acts": acts}, 0)
	return m


## The work is done where it is seen: the work's spot is near the picture's middle and clear of what stands.
func _at_the_spot() -> bool:
	var m := _bench(false)
	_ok((m._work.acts as Array).size() == 3, "the work at the spot was not kept: %s" % "; ".join(m._work.notes))
	if (m._work.acts as Array).size() != 3:
		m._root3.free()
		return true
	var spot: Vector3 = m._tw.work_spot()
	var fwd := -m._plan.cam_base.basis.z
	var middle: Vector3 = m._plan.cam_base.origin + fwd * (-m._plan.cam_base.origin.y / fwd.y)
	_ok(Vector2(spot.x - middle.x, spot.z - middle.z).length() < 0.15, "the work's spot is %.0f cm from the picture's middle"
		% (Vector2(spot.x - middle.x, spot.z - middle.z).length() * 100.0))
	var rest_box: AABB = m._work._world_rest_thing(0) * ((m._work.things[0] as Dictionary)["box"] as AABB)
	_ok(not Rect2(rest_box.position.x, rest_box.position.z, rest_box.size.x,
		rest_box.size.z).grow(0.05).has_point(Vector2(spot.x, spot.z)),
		"the work's spot is where the mortar stands")
	_ok(m._work.parts_report().contains("THE WORK'S SPOT"), "the parts report does not say where the work is done")
	var times: Dictionary = m._work.rehearse(10.0)
	var mortar: Node3D = (m._work.things[0] as Dictionary)["node"]
	m._work.tick(float((times["bring-mortar"] as Array)[1]) + 0.1)
	_ok(Vector2(mortar.position.x - spot.x, mortar.position.z - spot.z).length() < 0.005,
		"the mortar carried to \"work\" stands %.1f cm from the spot"
		% (Vector2(mortar.position.x - spot.x, mortar.position.z - spot.z).length() * 100.0))
	# Ground where it now stands: the pestle's tip on the moved bowl's floor, pressed onto its surface there
	var pw: int = m._work._work_of(0, "pestle")
	var tip_at: Vector3 = ((m._work.works[pw] as Dictionary)["w"]["points"] as Dictionary)["tip"]
	var g: Array = times["grind"]
	var worst := 0.0
	# ...the mortar holding still while it is ground in, never shoved about by its pestle or what it grinds
	var still_at := Vector3.INF
	var slid := 0.0
	for i in 10:
		var t := float(g[0]) + Work.BLEND_IN + 0.1 + float(i) * 0.45
		m._work.tick(t)
		var tip: Vector3 = m._work._world_of((m._work.works[pw] as Dictionary)["node"]) * tip_at
		worst = maxf(worst, Vector2(tip.x - mortar.position.x, tip.z - mortar.position.z).length())
		# ...and on the bowl's floor, 1.2 cm up, its gap of 3 mm over it
		worst = maxf(worst, absf(tip.y - 0.012 - 0.003) * 10.0)
		if still_at == Vector3.INF:
			still_at = mortar.position
		slid = maxf(slid, mortar.position.distance_to(still_at))
	_ok(worst < 0.03, "the pestle grinding round the mortar's floor strays %.1f cm from the moved bowl" % (worst * 100.0))
	_ok(slid < 0.001, "the mortar moves %.1f mm while it is ground in" % (slid * 1000.0))
	var c: Dictionary = m._work.check("grind")
	_ok(int(c["through"]) == 0, "grinding in the moved mortar passes through something:\n%s" % String(c["text"]))
	# Brought to where it grinds without a jump: the hand's lift never switches on whole as the law's place moves; frame by frame
	# through the blend
	var pnode: Node3D = (m._work.works[pw] as Dictionary)["node"]
	var leap := 0.0
	var was := Vector3.INF
	for i in int((Work.BLEND_IN + 0.6) * 30.0):
		m._work.tick(float(g[0]) + float(i) / 30.0)
		var at: Vector3 = m._work._world_of(pnode).origin
		if was != Vector3.INF:
			leap = maxf(leap, at.distance_to(was))
		was = at
	_ok(leap < 0.012, "the pestle jumps %.1f cm in a frame as it is brought to where it grinds" % (leap * 100.0))
	# ...and the hand's lift grows with how far it has to go, never in a step: half a millimeter further never lifts it
	# more than 3 mm higher. The control: from where the law has it, no lift; from far off, a hand's whole lift
	var steepest := 0.0
	for k in 200:
		steepest = maxf(steepest,
			absf(Work.blend_lift(0.5, float(k + 1) * 0.0005) - Work.blend_lift(0.5, float(k) * 0.0005)))
	_ok(steepest < 0.003, "the hand's lift jumps %.1f cm for half a millimeter further to go" % (steepest * 100.0))
	var peak := Hands.LIFT_SHAPE.x / (Hands.LIFT_SHAPE.x + Hands.LIFT_SHAPE.y)
	_ok(Work.blend_lift(peak, 0.0) == 0.0 and is_equal_approx(Work.blend_lift(peak, 0.1), Work.BLEND_LIFT),
		"the control: the lift is not none from where the law has it and a hand's whole from far off")
	# the control: the mortar's floor found where it stood (as places were found) is far from where it is ground
	var then: Vector3 = m._work.place_of("mortar.floor", Vector3.ZERO)
	_ok(Vector2(then.x - spot.x, then.z - spot.z).length() > 0.1,
		"the control: the floor where the mortar stood is near the spot")
	# A pestle left in its mortar goes home with it
	m._work.tick(float((times["mortar-home"] as Array)[1]) + 0.1)
	var tip_home: Vector3 = m._work._world_of((m._work.works[pw] as Dictionary)["node"]) * tip_at
	# (in its bowl, 5 cm across at its floor: let go after the grind, it leans in it, its tip 3 cm from the middle)
	_ok(Vector2(tip_home.x - mortar.position.x, tip_home.z - mortar.position.z).length() < 0.05,
		"a pestle left in its mortar stayed behind when the mortar was carried home: %.0f cm off"
		% (Vector2(tip_home.x - mortar.position.x, tip_home.z - mortar.position.z).length() * 100.0))
	m._root3.free()
	# ...and the control: one laid down on the table stays where it was laid
	var l := _bench(true)
	var lt: Dictionary = l._work.rehearse(10.0)
	var lw: int = l._work._work_of(0, "pestle")
	l._work.tick(float((lt["lay-pestle"] as Array)[1]) + 0.1)
	var laid_at: Vector3 = l._work._world_of((l._work.works[lw] as Dictionary)["node"]).origin
	l._work.tick(float((lt["mortar-home"] as Array)[1]) + 0.1)
	var after: Vector3 = l._work._world_of((l._work.works[lw] as Dictionary)["node"]).origin
	# (a few millimeters: let go, it settles where it was laid - [RigidParts]; carried home with the mortar it would go 29 cm)
	_ok(after.distance_to(laid_at) < 0.005, "the control: a pestle laid on the table went with the mortar: %.1f cm"
		% (after.distance_to(laid_at) * 100.0))
	l._root3.free()
	return true


## A part that starts seated may come out: a vial built standing in a solid rack lifts out of it, and is put back, passing through
## nothing. The control: the same vial carried into a crate beside it is caught going in.
func _seated() -> bool:
	var m := _format()
	var spec := {"things": [{"name": "rack", "parts": [
		{"shape": "box", "size": [12, 4, 4], "at": [0, 0, 0], "material": "wood"},
		{"name": "vial", "shape": "lathe", "profile": [[0, 0], [1, 0], [1, 8], [0, 8]], "at": [0, 1, 0], "material": "glass",
			"joint": {"kind": "free"}}]},
		{"name": "crate", "parts": [{"shape": "box", "size": [10, 10, 10], "material": "wood"}]}],
		"materials": {"wood": {"kind": "wood", "color": "#6a4a2a"}, "glass": {"kind": "ceramic", "color": "#9ab"}}}
	_stand(m, spec, "rack", Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y))
	_stand(m, spec, "crate", Vector3(Tables.ORIGIN.x + 0.2, 0.0, Tables.ORIGIN.y))
	m._work.build({"acts": [
		{"name": "lift-out", "beat": 1, "length": 2,
			"tracks": [{"thing": "rack", "part": "vial", "law": "path", "keys": [{"at": 0}, {"at": 1, "by": [0, 10, 0]}]}]},
		{"name": "put-back", "beat": 1, "length": 2,
			"tracks": [{"thing": "rack", "part": "vial", "law": "path", "keys": [{"at": 0}, {"at": 1, "by": [0, -10, 0]}]}]},
		{"name": "into-crate", "beat": 1, "length": 3,
			"tracks": [{"thing": "rack", "part": "vial", "law": "path",
			"keys": [{"at": 0}, {"at": 0.3, "by": [0, 4, 0]}, {"at": 1, "by": [20, 4, 0]}]}]}]}, 1)
	_ok((m._work.acts as Array).size() == 3, "the rack's acts were not kept: %s" % "; ".join(m._work.notes))
	if (m._work.acts as Array).size() != 3:
		m._root3.free()
		return true
	var out: Dictionary = m._work.check("lift-out")
	_ok(int(out["through"]) == 0, "a vial lifted out of its rack passes through it:\n%s" % String(out["text"]))
	var back: Dictionary = m._work.check("put-back")
	_ok(int(back["through"]) == 0, "a vial put back where it was built passes through its rack:\n%s" % String(back["text"]))
	var bad: Dictionary = m._work.check("into-crate")
	_ok(int(bad["through"]) > 0, "the control: a vial carried into a crate was not caught:\n%s" % String(bad["text"]))
	m._root3.free()
	return true


## Set down on what is under it (carry's `down`): the stopper, lid and pestle rest on what is under them instead of at a height
## worked out by hand.
func _set_down() -> bool:
	var m := _format()
	var spec := {"things": [
		{"name": "jar", "parts": [{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 8], [0, 8]], "material": "glass"},
			{"name": "lid", "shape": "lathe", "profile": [[0, 0], [3.4, 0], [3.4, 1.2], [0, 1.2]], "at": [0, 8, 0],
				"material": "glass", "joint": {"kind": "free"}}]},
		{"name": "book", "parts": [{"shape": "box", "size": [14, 4, 10], "material": "glass"}]}],
		"materials": {"glass": {"kind": "ceramic", "color": "#5a7a6a"}}}
	_stand(m, spec, "jar", Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y))
	_stand(m, spec, "book", Vector3(Tables.ORIGIN.x + 0.25, 0.0, Tables.ORIGIN.y))
	m._work.build({"acts": [
		{"name": "lid-off", "beat": 1, "length": 2,
			"tracks": [{"thing": "jar", "part": "lid", "law": "carry", "to": [9, 0, 6], "turn": [90, 0, 0], "lift": 4,
			"down": true}]},
		{"name": "lid-guessed", "beat": 1, "length": 2,
			"tracks": [{"thing": "jar", "part": "lid", "law": "carry", "to": [-9, 0, 6], "turn": [90, 0, 0], "lift": 4}]},
		{"name": "jar-high", "beat": 1, "length": 2,
			"tracks": [{"thing": "jar", "law": "carry", "to": [0, 3, 12], "lift": 4, "down": true}]},
		{"name": "jar-on-book", "beat": 1, "length": 2,
			"tracks": [{"thing": "jar", "law": "carry", "to": "book.top", "lift": 8, "down": true}]}]}, 1)
	_ok((m._work.acts as Array).size() == 4, "the setting-down acts were not kept: %s" % "; ".join(m._work.notes))
	if (m._work.acts as Array).size() != 4:
		m._root3.free()
		return true
	var times: Dictionary = m._work.rehearse(10.0)
	var lw: int = m._work._work_of(0, "lid")
	var lowest := func(node: Node3D, box: AABB) -> float:
		var xf: Transform3D = m._work._world_of(node)
		var y := INF
		for i in 8:
			y = minf(y, (xf * box.get_endpoint(i)).y)
		return y
	m._work.tick(float((times["lid-off"] as Array)[1]))
	var lid: Node3D = (m._work.works[lw] as Dictionary)["node"]
	var lid_box: AABB = ((m._work.works[lw] as Dictionary)["w"] as Dictionary)["box"]
	_ok(absf(float(lowest.call(lid, lid_box)) - Work.SET_GAP) < 0.001,
		"a lid laid on its side, set down, rests %.1f mm off the table" % (float(lowest.call(lid, lid_box)) * 1000.0))
	_ok(int(m._work.check("lid-off")["through"]) == 0, "a lid set down passes through something:\n%s"
		% String(m._work.check("lid-off")["text"]))
	# the control: laid by a guessed height, the same lid goes into the table
	_ok(int(m._work.check("lid-guessed")["through"]) > 0,
		"the control: a lid laid by a guessed height was not caught in the table")
	m._work.rehearse(10.0)
	var jar: Node3D = (m._work.things[0] as Dictionary)["node"]
	var jar_box: AABB = (m._work.things[0] as Dictionary)["box"]
	m._work.tick(float((times["jar-high"] as Array)[1]))
	_ok(absf(float(lowest.call(jar, jar_box)) - Work.SET_GAP) < 0.001,
		"a jar set down from too high rests %.1f mm off the table" % (float(lowest.call(jar, jar_box)) * 1000.0))
	m._work.tick(float((times["jar-on-book"] as Array)[1]))
	_ok(absf(float(lowest.call(jar, jar_box)) - 0.04 - Work.SET_GAP) < 0.001, "a jar set down on a book rests %.1f mm off it"
		% ((float(lowest.call(jar, jar_box)) - 0.04) * 1000.0))
	m._root3.free()
	return true


func _carry() -> bool:
	var m := _format()
	var spec := {"things": [{"name": "jar",
		"parts": [{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 8], [0, 8]], "material": "glass"}]}],
		"materials": {"glass": {"kind": "ceramic", "color": "#5a7a6a"}}}
	var at := Vector3(0.3, 0.0, -0.2)
	var jar := _stand(m, spec, "jar", at)
	var acts := {"acts": [{"name": "fetch", "beat": 1, "length": 3,
		"tracks": [{"thing": "jar", "law": "carry", "to": [0, 0, 5], "lift": 6}]},
		{"name": "back", "beat": 2, "length": 3, "tracks": [{"thing": "jar", "law": "carry", "lift": 6}]}]}
	m._work.build(acts, 2)
	# two acts a while apart, as a reading spaces them
	m._work.runs = [{"i": 0, "t0": 20.0, "t1": 23.0}, {"i": 1, "t0": 40.0, "t1": 43.0}]
	m._work._timelines()
	var node: Node3D = jar["node"]
	var target := Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y + 0.05)
	m._work.tick(21.5)
	_ok(node.position.y > 0.03, "a jar carried was not lifted on the way: %s" % node.position)
	m._work.tick(30.0)
	_ok(node.position.distance_to(target) < 0.001, "the jar did not stay where it was carried: %s, not %s"
		% [node.position, target])
	m._work.tick(50.0)
	_ok(node.position.distance_to(at) < 0.001, "the jar was not carried back where it was built: %s" % node.position)
	m._root3.free()
	return true


## A move goes on through its places: a path through keys that go on the same way does not stop at them, nor a run of carries at
## the places where one ends and the next begins. The controls: a key the path holds at stops it there, and carries with a pause
## between them stop between.
func _through_keys() -> bool:
	var m := _format()
	var spec := {"things": [{"name": "jar",
		"parts": [{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 8], [0, 8]], "material": "glass"}]}],
		"materials": {"glass": {"kind": "ceramic", "color": "#5a7a6a"}}}
	var jar: Node3D = _stand(m, spec, "jar", Vector3(Tables.ORIGIN.x - 0.2, 0.0, Tables.ORIGIN.y))["node"]
	var carry := func(to: Array, between: Array) -> Dictionary:
		return {"thing": "jar", "law": "carry", "to": to, "lift": 0, "between": between}
	m._work.build({"acts": [
		{"name": "on", "beat": 1, "length": 6, "tracks": [{"thing": "jar", "law": "path",
			"keys": [{"at": 0.0}, {"at": 0.3, "by": [6, 3, 0]}, {"at": 0.6, "by": [12, 3, 0]}, {"at": 1.0, "by": [18, 0, 0]}]}]},
		{"name": "held", "beat": 1, "length": 6, "tracks": [{"thing": "jar", "law": "path",
			"keys": [{"at": 0.0}, {"at": 0.3, "by": [-6, 3, 0]}, {"at": 0.5, "by": [-6, 3, 0]},
				{"at": 1.0, "by": [-18, 0, 0]}]}]},
		{"name": "carried-on", "beat": 1, "length": 6,
			"tracks": [carry.call([-14, 4, 0], [0.0, 0.33]), carry.call([-8, 4, 0], [0.33, 0.66]),
			carry.call([-2, 4, 0], [0.66, 1.0])]},
		{"name": "carried-apart", "beat": 1, "length": 6,
			"tracks": [carry.call([-8, 4, 0], [0.0, 0.3]), carry.call([-14, 4, 0], [0.4, 0.66]),
			carry.call([-20, 4, 0], [0.66, 1.0])]}]}, 1)
	_ok((m._work.acts as Array).size() == 4, "the moves were not all kept: %s" % "; ".join(m._work.notes))
	if (m._work.acts as Array).size() != 4:
		m._root3.free()
		return true
	m._work.runs = [{"i": 0, "t0": 10.0, "t1": 16.0}, {"i": 1, "t0": 30.0, "t1": 36.0}, {"i": 2, "t0": 50.0, "t1": 56.0},
		{"i": 3, "t0": 70.0, "t1": 76.0}]
	m._work._timelines()
	var speed := func(t: float) -> float:
		m._work.tick(t - 0.02)
		var a := jar.position
		m._work.tick(t + 0.02)
		return a.distance_to(jar.position) / 0.04
	var on_keys := minf(float(speed.call(10.0 + 0.3 * 6.0)), float(speed.call(10.0 + 0.6 * 6.0)))
	_ok(on_keys > 0.015, "a path stops at the keys it goes on through: %.1f cm a second there" % (on_keys * 100.0))
	# held still in the air, it is as still as a hand holds it: no faster than the hand's own drift ([method Hands.drift_most])
	var held := float(speed.call(30.0 + 0.4 * 6.0))
	_ok(held < Hands.drift_most(), "the control: a path does not hold at a key it holds at: %.1f cm a second" % (held * 100.0))
	var joins := minf(float(speed.call(50.0 + 0.33 * 6.0)), float(speed.call(50.0 + 0.66 * 6.0)))
	_ok(joins > 0.015, "carries one after another stop where one hands on to the next: %.1f cm a second there" % (joins * 100.0))
	var apart := float(speed.call(70.0 + 0.35 * 6.0))
	# ...stopped, though held up in the air: as a hand holds it ([method _held_up]), never as one moves it
	_ok(apart < 0.006, "the control: carries with a pause between them do not stop in it: %.1f cm a second" % (apart * 100.0))
	# ...and each still ends where it was taken, and goes nowhere past it (looked at as it ends: its next act 14 s on, the hand
	# lets it go there and it is set down, [constant WorkPhysics.HOLD_MOST])
	m._work.tick(55.99)
	var end := Vector3(Tables.ORIGIN.x - 0.02, 0.04, Tables.ORIGIN.y)
	_ok(jar.position.distance_to(end) < 0.002, "carries gone on through do not end where the last one takes it: %s, not %s"
		% [jar.position, end])
	var widest := -INF
	for i in 61:
		m._work.tick(50.0 + float(i) * 0.1)
		widest = maxf(widest, jar.position.x)
	_ok(widest <= end.x + 0.0005, "carries gone on through overshoot their last place: %.1f cm past it"
		% ((widest - end.x) * 100.0))
	m._root3.free()
	return true


## A reading's words for [method _live_words]: a slow voice (a word 0.55 s, a sentence's rest 0.6 s) - every spoken
## word with its sentence.
static func _slow_words(parse: Dictionary) -> Array:
	var ends: Array = []
	for p: Variant in parse["passages"]:
		for w in String((p as Dictionary)["text"]).split(" ", false):
			for piece in String(w).split("\n", false):
				if not WordMatch.norm(piece).is_empty():
					ends.append(String(piece).ends_with(".") or String(piece).ends_with("?"))
	var rests := {}
	for a: Variant in parse["actions"]:
		rests[int((a as Dictionary)["after"])] = float((a as Dictionary)["dur"]) + 0.5
	var out: Array = []
	var t := 1.0
	var sentence := 0
	var spoken: PackedStringArray = parse["spoken"]
	for i in spoken.size():
		if rests.has(i):
			t += float(rests[i])
			sentence += 1
		out.append({"text": spoken[i], "t0": t, "t1": t + 0.45, "sentence": sentence})
		t += 0.55
		if i < ends.size() and bool(ends[i]):
			t += 0.6
			sentence += 1
	return out


## The bench [method _live_words] works: a mortar with its pestle lying apart in a corner of it, and a jar.
func _reading_bench() -> TablePart:
	var m := _format()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	m._plan.cam_base = TableLook.sample_layout(rng)["camera"]
	m._plan.cards_from = "none"
	var spec := _mortar_spec()
	var mortar: Dictionary = (spec["things"] as Array)[0]
	var pestle: Dictionary = ((((spec["things"] as Array)[1] as Dictionary)["parts"] as Array)[0] as Dictionary).duplicate(true)
	pestle["at"] = [16, 0, -6]
	pestle["turn"] = [0, 0, 90]
	pestle["points"] = {"tip": [16, 0.9, -6], "grip": [4, 0.9, -6]}
	mortar["parts"] = [(mortar["parts"] as Array)[0], (mortar["parts"] as Array)[1], pestle]
	(spec["things"] as Array).append({"name": "jar",
		"parts": [{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 8], [0, 8]], "material": "stone"}]})
	_stand(m, spec, "mortar", Vector3(Tables.ORIGIN.x - 0.3, 0.0, Tables.ORIGIN.y - 0.14))
	_stand(m, spec, "jar", Vector3(Tables.ORIGIN.x + 0.3, 0.0, Tables.ORIGIN.y - 0.14))
	m._work.build({"acts": [
		{"name": "fetch-mortar", "beat": 1, "length": 3,
			"tracks": [{"thing": "mortar", "law": "carry", "to": "work", "lift": 4}]},
		{"name": "fetch-jar", "beat": 1, "length": 3,
			"tracks": [{"thing": "jar", "law": "carry", "to": "work", "by": [14, 0, 0], "lift": 4}]},
		{"name": "take-pestle", "beat": 1, "length": 3, "tracks": [{"thing": "mortar", "part": "pestle", "law": "carry",
			"to": "mortar.floor", "by": [0, 7, 0], "turn": [0, 0, 0], "lift": 6}]},
		{"name": "grind", "beat": 1, "length": "under", "tracks": [{"thing": "mortar", "part": "pestle", "law": "aim",
			"tip": {"point": "tip", "around": "mortar.floor", "radius": 1.5, "period": 1.5, "press": "mortar", "gap": 0.3},
			"grip": {"point": "grip", "around": "mortar.floor", "lift": 12, "radius": 3.5, "period": 1.5}}]},
		{"name": "jar-home", "beat": 1, "length": 3, "tracks": [{"thing": "jar", "law": "carry", "lift": 4}]}]}, 1)
	return m


## The work as a live reading's words arrive: words arriving a sentence at a time, a few seconds before they are said, by a voice
## slower than the plan's estimate, plan every act exactly where the same words known from the first frame (an export's) do, and
## nothing the work moves jumps from one frame to the next - the pestle lying apart stays where it lies while its mortar is
## carried, though the act that takes it is not yet placed. The control: the estimate taken for words not yet heard begins acts
## before their words are said.
func _live_words() -> bool:
	var script := "\n\n".join(PackedStringArray([
		"<!-- table: shuffle -->",
			"Welcome back to the bench tonight. It is late, and the house is quiet, and the kettle has gone cold.",
		"<!-- table: draw 1 -->",
			"Here is the first card of the night. It asks for the mortar, and for the ink, and for a little patience.",
		"<!-- table: work 1 -->",
			"<!-- act: fetch-mortar --> First the mortar comes over to us. It is heavy, and cold to the touch. " +
			"<!-- act: fetch-jar --> Then the jar of ink comes over beside it. " +
			"<!-- act: take-pestle --> The pestle comes out of its corner, where it has been lying all evening. " +
			"<!-- act: grind --> And we grind it round and round, slowly, until it is soft and fine. " +
			"<!-- act: jar-home --> The jar goes back home now. That is all it needs from us tonight.",
		"<!-- table: spread -->", "And that is the brew for tonight. Sleep well."]))
	var parse := CardReading.parse(script)
	var spoken: PackedStringArray = parse["spoken"]
	var words := _slow_words(parse)
	var plan := TablePlan.new()
	plan.parse = parse
	plan.hold = 1.0
	var est := plan.estimated_times(spoken.size())
	var end := float((words.back() as Dictionary)["t1"]) + 2.0
	_ok(est[est.size() - 1] < end - 15.0,
		"the voice is not slower than the plan's estimate, as a hushed one is: %.0f s against %.0f" % [end, est[est.size() - 1]])
	var played := {}
	for mode: Variant in ["known", "arriving", "guessed"]:
		var m := _reading_bench()
		# ...the plan as its words arrive, as the acts move what they move (`_planned`): a contact the physics meets is
		# physics_check's
		m._work._planned = true
		var f := ReadingFollower.new()
		f.reset(spoken)
		var heard: Array = []
		var next := 0
		if mode == "known":
			f.extend(words)
			(m.format.part_by("beats") as BeatsPart).place(m._work,
				f.place(parse["actions"], 1.0, TablePart.LEAD, TablePart.TAIL), parse,
				f.said0, f.said1, est,
				0.0)
		var last := {}
		var most := 0.0
		var most_at := ""
		var t := 0.0
		while t < end:
			t += 1.0 / 30.0
			var arrived := false
			# a sentence's words come together, 3 s before its first is said
			while mode != "known" and next < words.size() and float((words[next] as Dictionary)["t0"]) - 3.0 <= t:
				var sn := int((words[next] as Dictionary)["sentence"])
				while next < words.size() and int((words[next] as Dictionary)["sentence"]) == sn:
					heard.append(words[next])
					next += 1
				arrived = true
			if arrived:
				f.extend(heard)
				var s0 := f.said0
				var s1 := f.said1
				if mode == "guessed":
					s0 = s0.duplicate()
					s1 = s1.duplicate()
					for i in s0.size():
						if s0[i] == ReadingFollower.NO_TIME:
							s0[i] = est[i]
							s1[i] = est[i] + 0.4
				(m.format.part_by("beats") as BeatsPart).place(m._work,
					f.place(parse["actions"], 1.0, TablePart.LEAD, TablePart.TAIL), parse,
					s0, s1, est, t)
			m._work.tick(t)
			var nodes: Array = (m._work.things as Array).map(func(th: Dictionary) -> Node3D: return th["node"])
			nodes.append_array((m._work.works as Array).map(func(wk: Dictionary) -> Node3D: return wk["node"]))
			for n: Variant in nodes:
				var at: Vector3 = m._work._world_of(n).origin
				if last.has(n):
					var step := at.distance_to(last[n])
					if step > most:
						most = step
						most_at = "%s at %.2f s" % [String(n.name), t]
				last[n] = at
		var runs := {}
		for r: Variant in m._work.runs:
			runs[String((m._work.acts[int((r as Dictionary)["i"])] as Dictionary)["name"])] = Vector2(float(r["t0"]),
				float(r["t1"]))
		played[mode] = {"runs": runs, "most": most, "at": most_at}
		m._root3.free()
	var known: Dictionary = played["known"]["runs"]
	var arriving: Dictionary = played["arriving"]["runs"]
	_ok(known.size() == 5, "the work's acts were not all planned from the words known up front: %s" % str(known.keys()))
	var off := 0.0
	for nm: Variant in known:
		var b: Vector2 = arriving.get(nm, Vector2(INF, INF))
		off = maxf(off, maxf(absf(b.x - (known[nm] as Vector2).x), absf(b.y - (known[nm] as Vector2).y)))
	_ok(off < 0.01, "as the words arrived the work was planned otherwise than from them all: %.2f s off\n  known up front %s\n  as they arrived %s" % [off, str(known), str(arriving)])
	for mode: Variant in ["known", "arriving"]:
		_ok(float(played[mode]["most"]) < 0.03, "%s: something the work moves jumped %.1f cm in a frame (%s)"
			% [mode, float(played[mode]["most"]) * 100.0, played[mode]["at"]])
	# the control: acts begun on the estimate begin before their words
	var cues := {}
	var f2 := ReadingFollower.new()
	f2.reset(spoken)
	f2.extend(words)
	for c: Variant in parse["cues"]:
		cues[String((c as Dictionary)["name"])] = f2.said0[int((c as Dictionary)["si"])]
	var early := 0.0
	for nm: Variant in (played["guessed"]["runs"] as Dictionary):
		if cues.has(nm):
			early = maxf(early, float(cues[nm]) - ((played["guessed"]["runs"] as Dictionary)[nm] as Vector2).x)
	_ok(early > 2.0, "the control: acts begun on the estimate did not begin before their words: at most %.1f s early" % early)
	return true


## Word cues cannot reorder physical steps, even on different channels: opening must finish before taking a pinch.
## A cue at an unknown word also blocks later cues whose words are already known.
func _cue_order() -> bool:
	var m := _format()
	_stand(m, _mortar_spec(), "mortar", Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y))
	m._work.build({"acts": [
		{"name": "open", "beat": 1, "length": 5,
			"tracks": [{"thing": "mortar", "part": "herbs", "state": "glow", "law": "to", "value": 0.5}]},
		{"name": "pinch", "beat": 1, "length": 2,
			"tracks": [{"thing": "mortar", "part": "herbs", "state": "grow", "law": "to", "value": 0.3}]}]}, 1)
	var action := {"kind": "work", "card": 1, "after": 0, "dur": 0.0}
	var parse := {"actions": [action], "spoken": PackedStringArray(["open", "pinch", "done"]),
		"cues": [{"name": "open", "si": 0}, {"name": "pinch", "si": 1}]}
	var sched := [{"a": action, "t0": 2.0, "s": 1.0}]
	(m.format.part_by("beats") as BeatsPart).place(m._work, sched, parse, PackedFloat32Array([2.0, 3.0, 14.0]),
		PackedFloat32Array([2.5, 3.5, 15.0]),
		PackedFloat32Array(), 0.0)
	var runs := m._work.runs
	_ok(runs.size() == 2 and float(runs[1]["t0"]) >= float(runs[0]["t1"]),
		"a later cue started the pinch before opening finished: %s" % str(runs))
	(m.format.part_by("beats") as BeatsPart).place(m._work, sched, parse,
		PackedFloat32Array([ReadingFollower.NO_TIME, 3.0, 14.0]),
		PackedFloat32Array([ReadingFollower.NO_TIME, 3.5, 15.0]), PackedFloat32Array(), 0.0)
	_ok(m._work.runs.is_empty(), "a later known cue bypassed an earlier unheard cue")
	m._root3.free()
	return true


## A silence is for the work: an act cued at the word a silence comes before begins as the silence does, the act before it done by
## then - and where the act before runs into the silence, as that one ends. The control: the same cue with no silence before its
## word waits for its word.
func _after_quiet() -> bool:
	var m := _format()
	_stand(m, _mortar_spec(), "mortar", Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y))
	m._work.build({"acts": [
		{"name": "open", "beat": 1, "length": 5,
			"tracks": [{"thing": "mortar", "part": "herbs", "state": "glow", "law": "to", "value": 0.5}]},
		{"name": "pinch", "beat": 1, "length": 3,
			"tracks": [{"thing": "mortar", "part": "herbs", "state": "grow", "law": "to", "value": 0.3}]}]}, 1)
	var action := {"kind": "work", "card": 1, "after": 0, "dur": 0.0}
	var said0 := PackedFloat32Array([0.0, 1.0, 11.5, 12.0])
	var said1 := PackedFloat32Array([0.5, 1.5, 11.9, 12.4])
	var sched := [{"a": action, "t0": 0.0, "s": 1.0}]
	var placed := func(quiets: Array) -> Dictionary:
		var parse := {"actions": [action], "spoken": PackedStringArray(["one", "two", "three", "four"]),
			"cues": [{"name": "open", "si": 0}, {"name": "pinch", "si": 2}], "quiets": quiets}
		m._work.begun = {}
		m._work.last_now = -INF
		m._work._plan_key = ""
		(m.format.part_by("beats") as BeatsPart).place(m._work, sched, parse, said0, said1, PackedFloat32Array(), 0.0)
		var by := {}
		for r: Variant in m._work.runs:
			by[String((m._work.acts[int((r as Dictionary)["i"])] as Dictionary)["name"])] = r
		return by
	var placed_in := func() -> Dictionary:
		var parse := {"actions": [action], "spoken": PackedStringArray(["one", "two", "three", "four"]),
			"cues": [{"name": "open", "si": 0}, {"name": "pinch", "si": 2, "quiet": 10.0}], "quiets": [{"si": 2, "s": 10.0}]}
		m._work.begun = {}
		m._work.last_now = -INF
		m._work._plan_key = ""
		(m.format.part_by("beats") as BeatsPart).place(m._work, sched, parse, said0, said1, PackedFloat32Array(), 0.0)
		var by := {}
		for r: Variant in m._work.runs:
			by[String((m._work.acts[int((r as Dictionary)["i"])] as Dictionary)["name"])] = r
		return by
	var quiet: Dictionary = placed.call([{"si": 2, "s": 10.0}])
	_ok(quiet.has("pinch") and absf(float(quiet["pinch"]["t0"]) - 5.0) < 0.01,
		"an act cued after a silence waited it out: it begins at %s, the act before ends at 5.0"
			% str((quiet.get("pinch", {}) as Dictionary).get("t0", "-")))
	# ...and a cue inside the silence, at its end - the next passage's first act after a passage that ends on one
	var inside: Dictionary = placed_in.call()
	_ok(inside.has("pinch") and absf(float(inside["pinch"]["t0"]) - 5.0) < 0.01,
		"an act cued inside a silence, at its end, begins as the silence does too: it begins at %s"
			% str((inside.get("pinch", {}) as Dictionary).get("t0", "-")))
	var plain: Dictionary = placed.call([])
	_ok(plain.has("pinch") and absf(float(plain["pinch"]["t0"]) - 11.5) < 0.01,
		"the control: with no silence before its word it does not wait for its word (begins at %s, its word at 11.5)"
			% str((plain.get("pinch", {}) as Dictionary).get("t0", "-")))
	m._root3.free()
	return true


## An act fills up to the next one's word, guessed while unheard: an act that fills its beat, the act after it cued at a word not
## yet said, ends about when that word is guessed to come, never where the beat ends less the next act's own time. The control:
## with no word cueing the next act, it fills to the beat's end less what that act takes.
func _until_its_word() -> bool:
	var m := _format()
	_stand(m, _mortar_spec(), "mortar", Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y))
	m._work.build({"acts": [
		{"name": "grind", "beat": 1, "length": "under",
			"tracks": [{"thing": "mortar", "part": "herbs", "state": "grow", "law": "to", "value": 0.3}]},
		{"name": "settle", "beat": 1, "length": 1,
			"tracks": [{"thing": "mortar", "part": "herbs", "state": "glow", "law": "to", "value": 0.5}]}]}, 1)
	var action := {"kind": "work", "card": 1, "after": 0, "dur": 0.0}
	var spoken := PackedStringArray(["one", "two", "three", "four", "five", "six", "seven", "eight"])
	var none := ReadingFollower.NO_TIME
	var said0 := PackedFloat32Array([0.0, none, none, none, none, none, none, none])
	var said1 := PackedFloat32Array([0.5, none, none, none, none, none, none, none])
	var est := PackedFloat32Array([0.5, 1.5, 2.5, 3.5, 4.5, 5.5, 6.5, 7.5])
	var placed := func(cues: Array) -> Dictionary:
		m._work.begun = {}
		m._work.last_now = -INF
		m._work._plan_key = ""
		(m.format.part_by("beats") as BeatsPart).place(m._work, [{"a": action, "t0": 0.0, "s": 1.0}],
			{"actions": [action], "spoken": spoken, "cues": cues, "quiets": []},
			said0, said1, est, 0.0)
		var by := {}
		for r: Variant in m._work.runs:
			by[String((m._work.acts[int((r as Dictionary)["i"])] as Dictionary)["name"])] = r
		return by
	var cued: Dictionary = placed.call([{"name": "grind", "si": 0}, {"name": "settle", "si": 5}])
	_ok(cued.has("grind") and absf(float(cued["grind"]["t1"]) - 4.5) < 0.6,
		"an act ends about when the next one's unheard word is guessed to come (4.5 s): it ends at %s"
			% str((cued.get("grind", {}) as Dictionary).get("t1", "-")))
	var in_quiet: Dictionary = placed.call([{"name": "grind", "si": 0}, {"name": "settle", "si": 5, "quiet": 3.0}])
	_ok(in_quiet.has("grind") and absf(float(in_quiet["grind"]["t1"]) - 7.5) < 0.6,
		"...and when the next is cued 3 s into a silence after that word, it ends then (7.5 s): it ends at %s"
			% str((in_quiet.get("grind", {}) as Dictionary).get("t1", "-")))
	var plain: Dictionary = placed.call([{"name": "grind", "si": 0}])
	_ok(plain.has("grind") and float(plain["grind"]["t1"]) > 6.0,
		"THE CONTROL: with no word cueing the next, it fills to the beat's end less that act's time (%s)"
			% str((plain.get("grind", {}) as Dictionary).get("t1", "-")))
	m._root3.free()
	return true


## The time to spare goes to the work, never to its trips: two acts sharing a beat longer than they take, one mostly trips
## (`_fixed`) and one all work, each have their work slowed alike - the first ends at its trips and its share of the spare by its
## work. The control: with no `_fixed`, the spare is shared by each whole length, and the act of trips has its little work slowed
## over seven times, the other under three.
func _spare_to_work() -> bool:
	var m := _format()
	_stand(m, _mortar_spec(), "mortar", Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y))
	m._work.build({"acts": [
		{"name": "trips", "beat": 1, "length": "under",
			"tracks": [{"thing": "mortar", "part": "herbs", "state": "grow", "law": "to", "value": 0.3}]},
		{"name": "strokes", "beat": 1, "length": "under",
			"tracks": [{"thing": "mortar", "part": "herbs", "state": "glow", "law": "to", "value": 0.5}]}]}, 1)
	var action := {"kind": "work", "card": 1, "after": 0, "dur": 0.0}
	var spoken := PackedStringArray(["one", "two", "three", "four", "five", "six", "seven", "eight"])
	var none := ReadingFollower.NO_TIME
	var said0 := PackedFloat32Array([0.0, none, none, none, none, none, none, none])
	var said1 := PackedFloat32Array([0.5, none, none, none, none, none, none, none])
	var est := PackedFloat32Array([0.5, 3.0, 6.0, 9.0, 12.0, 15.0, 18.0, 21.0])
	var placed := func(fixed: bool) -> Dictionary:
		for a: Variant in m._work.acts:
			var ad: Dictionary = a
			ad["_natural"] = 4.0
			ad["_min_length"] = 0.0
			ad.erase("_fixed")
			if fixed:
				ad["_fixed"] = 3.0 if String(ad["name"]) == "trips" else 0.0
		m._work.begun = {}
		m._work.last_now = -INF
		m._work._plan_key = ""
		(m.format.part_by("beats") as BeatsPart).place(m._work, [{"a": action, "t0": 0.0, "s": 1.0}],
			{"actions": [action], "spoken": spoken, "cues": [{"name": "trips", "si": 0}],
			"quiets": []}, said0, said1, est, 0.0)
		var by := {}
		for r: Variant in m._work.runs:
			by[String((m._work.acts[int((r as Dictionary)["i"])] as Dictionary)["name"])] = r
		return by
	var slowed := func(by: Dictionary, nm: String, fixed: float, work: float) -> float:
		return (float(by[nm]["t1"]) - float(by[nm]["t0"]) - fixed) / work if by.has(nm) else -1.0
	var alike: Dictionary = placed.call(true)
	var a1: float = slowed.call(alike, "trips", 3.0, 1.0)
	var a2: float = slowed.call(alike, "strokes", 0.0, 4.0)
	_ok(a1 > 1.0 and absf(a1 - a2) < 0.05, "each act's work is slowed alike, its trips never: %.2f and %.2f times" % [a1, a2])
	var whole: Dictionary = placed.call(false)
	var w1: float = slowed.call(whole, "trips", 3.0, 1.0)
	var w2: float = slowed.call(whole, "strokes", 0.0, 4.0)
	_ok(w1 > 7.0 and w2 < 3.0,
		"THE CONTROL: shared by each whole length, the act of trips has its work slowed %.2f times, the other %.2f" % [w1, w2])
	m._root3.free()
	return true


func _copies() -> bool:
	var m := _format()
	var spec := {"things": [{"name": "inkpot and slips", "parts": [
		{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 4], [0, 4]], "material": "clay"},
		{"name": "slips", "shape": "box", "size": [7, 0.12, 3], "at": [-8, 0, 0], "material": "paper", "joint": {"kind": "free"},
			"copies": {"line": {"count": 4, "step": [0, 0.13, 0]}}}]}],
		"materials": {"clay": {"kind": "ceramic", "color": "#6a5a4a"}, "paper": {"kind": "paper", "color": "#eee6d0"}}}
	_stand(m, spec, "inkpot and slips", Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y))
	var lift := func(part: String) -> Dictionary:
		return {"name": "lift " + part, "beat": 1, "length": 2,
			"tracks": [{"thing": "inkpot and slips", "part": part, "law": "path",
			"keys": [{"at": 0.0}, {"at": 1.0, "by": [0, 4, 0]}]}]}
	m._work.build({"acts": [lift.call("slips"), lift.call("slips 4"), lift.call("slips 1"),
		{"name": "glow", "beat": 1, "length": 2,
			"tracks": [{"thing": "inkpot and slips", "part": "slips", "state": "glow", "law": "to", "value": 1.0}]}]}, 1)
	var g: Array = m._work.groups
	_ok(g.size() == 1 and ((g[0] as Dictionary)["members"] as Array).size() == 4, "the slips are not one part of four copies: %s"
		% str(g))
	_ok((m._work.acts as Array).size() == 4, "not every act was kept: %s" % "; ".join(m._work.notes))
	if g.size() != 1 or (m._work.acts as Array).size() != 4:
		m._root3.free()
		return true
	var members: Array = (g[0] as Dictionary)["members"]
	var report: String = m._work.parts_report()
	_ok(report.contains("4 copies") and report.contains("\"slips 1\" to \"slips 4\""),
		"the parts report does not say how the copies are named:\n%s" % report)
	var all: Dictionary = m._work.check("lift-slips")
	_ok(int(all["through"]) == 0, "the stack lifted as one passed through something:\n%s" % String(all["text"]))
	var top: Dictionary = m._work.check("lift-slips-4")
	_ok(int(top["through"]) == 0, "the top slip lifted alone passed through something:\n%s" % String(top["text"]))
	var bottom: Dictionary = m._work.check("lift-slips-1")
	_ok(int(bottom["through"]) > 0, "the control: the bottom slip lifted alone was not caught passing into the ones above it:\n%s"
		% String(bottom["text"]))
	# played in turn: the stack risen whole, then the top copy again on its own
	m._work.runs = [{"i": 0, "t0": 10.0, "t1": 12.0}, {"i": 1, "t0": 20.0, "t1": 22.0}, {"i": 3, "t0": 30.0, "t1": 32.0}]
	m._work._timelines()
	# ...as the acts move them (`_planned`: let go in the air, the physics lets them fall - [RigidParts], physics_check's to hold)
	m._work._planned = true
	var rest: Array = members.map(func(wi: int) -> Vector3: return (m._work._rest["w%d:pose" % wi] as Transform3D).origin)
	m._work.tick(15.0)
	var risen := true
	for k in members.size():
		var y: float = m._work._world_of((m._work.works[members[k]] as Dictionary)["node"]).origin.y - (rest[k] as Vector3).y
		risen = risen and absf(y - 0.04) < 0.001
	_ok(risen, "the stack lifted as one did not lift every copy 4 cm")
	m._work.tick(25.0)
	var y_top: float = m._work._world_of((m._work.works[members[3]] as Dictionary)["node"]).origin.y - (rest[3] as Vector3).y
	var y_low: float = m._work._world_of((m._work.works[members[0]] as Dictionary)["node"]).origin.y - (rest[0] as Vector3).y
	_ok(absf(y_top - 0.08) < 0.001 and absf(y_low - 0.04) < 0.001,
		"the top copy alone did not rise from where the stack left it: top %.3f, bottom %.3f" % [y_top, y_low])
	m._work._planned = false
	var glows := members.map(func(wi: int) -> float: return float(m._work.value("w%d:glow" % wi, 40.0)))
	_ok(glows.all(func(v: float) -> bool: return absf(v - 1.0) < 1e-4), "a glow on the part did not glow every copy: %s" % str(glows))
	m._root3.free()
	return true


func _cued() -> bool:
	var script := "\n\n".join(PackedStringArray([
		"<!-- table: shuffle -->", "Welcome back to the bench tonight.",
		"<!-- table: draw 1 -->", "Here is the first card.",
		"<!-- table: work 1 -->",
			"Into the mortar it goes and now we <!-- act: grind --> grind it slowly, round and round, until it is fine.",
		"<!-- table: spread -->", "And that is the brew."]))
	var parse := CardReading.parse(script)
	var cues: Array = parse["cues"]
	_ok(cues.size() == 1 and String((cues[0] as Dictionary)["name"]) == "grind", "the act cued at a word was not found: %s"
		% str(cues))
	_ok(not String(parse["speakable"]).contains("act:"), "the voice was handed an act's mark")
	var spoken: PackedStringArray = parse["spoken"]
	var si := int((cues[0] as Dictionary)["si"]) if not cues.is_empty() else -1
	_ok(si >= 0 and si < spoken.size() and spoken[si] == "grind", "the cue is not on the word after it: %s"
		% (spoken[si] if si >= 0 and si < spoken.size() else "none"))
	var m := _format()
	_stand(m, _mortar_spec(), "mortar", Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y))
	_stand(m, _mortar_spec(), "pestle", Vector3(Tables.ORIGIN.x + 0.12, 0.0, Tables.ORIGIN.y))
	m._work.build({"acts": [
		{"name": "drop", "beat": 1, "length": 2,
			"tracks": [{"thing": "mortar", "part": "herbs", "state": "grow", "law": "to", "value": 1.2}]},
		{"name": "grind", "beat": 1, "length": "under",
			"tracks": [{"thing": "mortar", "part": "herbs", "state": "grow", "law": "to", "value": 0.3}]},
		{"name": "settle", "beat": 1, "length": 1.5,
			"tracks": [{"thing": "mortar", "part": "herbs", "state": "glow", "law": "to", "value": 0.5}]}]}, 1)
	# every word said 0.4 s after the last, the actions placed as the follower places them
	var f := ReadingFollower.new()
	f.reset(spoken)
	var words: Array = []
	var t := 5.0
	for i in spoken.size():
		words.append({"text": spoken[i], "t0": t, "t1": t + 0.3})
		t += 0.4
	f.extend(words)
	var sched := f.place(parse["actions"], 1.0, 0.25, 0.2)
	(m.format.part_by("beats") as BeatsPart).place(m._work, sched, parse, f.said0, f.said1, PackedFloat32Array(), 0.0)
	var runs := {}
	for r: Variant in m._work.runs:
		runs[String((m._work.acts[int((r as Dictionary)["i"])] as Dictionary)["name"])] = r
	_ok(runs.size() == 3, "the work's three acts were not all scheduled: %s" % str(runs.keys()))
	if runs.size() < 3:
		return true
	_ok(absf(float(runs["grind"]["t0"]) - f.said0[si]) < 0.01, "the cued act starts at %s, not as its word is said (%s)"
		% [runs["grind"]["t0"], f.said0[si]])
	_ok(absf(float(runs["drop"]["t1"]) - float(runs["drop"]["t0"]) - 2.0) < 0.01,
		"the uncued act before it does not run its own length")
	var spread_after := 0
	for a: Variant in parse["actions"]:
		if String((a as Dictionary)["kind"]) == "spread":
			spread_after = int((a as Dictionary)["after"])
	var last_word := f.said1[spread_after - 1]
	_ok(absf(float(runs["settle"]["t1"]) - last_word) < 0.05,
		"the under act does not leave the act after it the end of the beat: settle ends %s, the beat's last word %s"
		% [runs["settle"]["t1"], last_word])
	_ok(absf(float(runs["settle"]["t0"]) - float(runs["grind"]["t1"])) < 0.01,
		"the act after an under one does not start where it ends")
	# the control: the cue moved one word on is not found at the first word
	_ok(absf(float(runs["grind"]["t0"]) - f.said0[si + 1]) > 0.1, "the control: the cue is as near the next word as its own")
	m._root3.free()
	return true


func _safe() -> bool:
	var made := Motions.sanitize_acts({"acts": [
		{"name": "no-beat", "length": 2, "tracks": [{"thing": "x", "law": "to", "state": "glow", "value": 1}]},
		{"name": "bad-law", "beat": 1, "tracks": [{"thing": "x", "law": "teleport"}]},
		{"name": "kept", "beat": "close",
			"tracks": [{"thing": "x", "part": "y", "law": "swing", "amount": "10 * sin(t)", "period": 2}]}]}, 3)
	var names: Array = (made["acts"] as Array).map(func(a: Dictionary) -> String: return String(a["name"]))
	_ok(names == ["kept"], "made safe, the acts kept are %s, not [kept]" % str(names))
	_ok((made["notes"] as PackedStringArray).size() >= 2, "what was left out was not said: %s" % str(made["notes"]))
	# a formula in a law is kept compiled, and held to the law's range
	var amount: Variant = (((made["acts"] as Array)[0] as Dictionary)["tracks"][0] as Dictionary)["amount"]
	_ok(amount is Dictionary and absf(WorkLaws.num(amount, {"t": PI / 2.0}) - 10.0) < 1e-4, "a law's formula is not worked: %s"
		% str(amount))
	# A thing holding a flame is never moved whole
	var m := _format()
	var spec := {"things": [{"name": "candle",
		"parts": [{"shape": "lathe", "profile": [[0, 0], [1, 0], [1, 8], [0, 8]], "material": "wax", "wick": true}]}],
		"materials": {"wax": {"kind": "wax", "color": "#eee6d0"}}}
	var safe := Props.sanitize(spec, [])
	var b := Props.build(safe["things"][0], safe["materials"], 3)
	b["wicks"] = [Vector3(0, 0.08, 0)]
	var node: Node3D = b["node"]
	m._props.add_child(node)
	m._work.take(safe["things"][0], b, node)
	m._work.build({"acts": [{"name": "move-candle", "beat": 1, "length": 2,
		"tracks": [{"thing": "candle", "law": "carry", "to": [10, 0, 0]}]}]}, 1)
	_ok((m._work.acts as Array).is_empty() and "\n".join(m._work.notes).contains("flame"), "a lit candle was carried: %s"
		% str(m._work.notes))
	m._root3.free()
	return true


## Words are written, never laid on: a slip written "Mandrake" by an act is blank before it, half way through has its first
## letters down and not its last, and after it is written whole - its words in ink, on the slip's top. The controls: a `write` on
## a part that is no sheet is refused, and before the pen begins there are no words at all.
func _write() -> bool:
	var m := _format()
	var spec := {"things": [{"name": "dish", "parts": [
		{"shape": "lathe", "profile": [[0, 0], [5, 0], [5, 1], [0, 1]], "material": "clay"},
		{"name": "slip", "shape": "sheet", "outline": "rect", "size": [4.2, 1.8], "material": "paper", "at": [0, 1.0, 0],
			"joint": {"kind": "free"}},
		{"name": "lid", "shape": "lathe", "profile": [[0, 0], [2, 0], [2, 0.3], [0, 0.3]], "material": "clay", "at": [8, 0, 0],
			"joint": {"kind": "free"}}]}],
		"materials": {"clay": {"kind": "ceramic", "color": "#8a6a4a"}, "paper": {"kind": "paper", "color": "#efe6d2"}}}
	var dish := _stand(m, spec, "dish", Vector3(0.2, 0.0, -0.1))
	m._work.build({"acts": [{"name": "name-it", "beat": 1, "length": 4, "tracks": [
		{"thing": "dish", "part": "slip", "law": "write", "text": "Mandrake", "between": [0.25, 0.75]},
		{"thing": "dish", "part": "lid", "law": "write", "text": "Lid"}]}]}, 1)
	m._work.runs = [{"i": 0, "t0": 10.0, "t1": 14.0}]
	m._work._timelines()
	_ok(" ".join(m._work.notes).contains("is not a sheet"), "the control: a write on the lid, no sheet, was not refused: %s"
		% "; ".join(m._work.notes))
	var wi := -1
	for i in m._work.works.size():
		if String((m._work.works[i] as Dictionary)["name"]) == "slip":
			wi = i
	var slip: Node3D = (m._work.works[wi] as Dictionary)["node"]
	m._work.tick(10.5)
	_ok(slip.get_node_or_null("written") == null, "the control: before the pen begins, the slip carries words")
	m._work.tick(12.0)
	var words: MeshInstance3D = slip.get_node_or_null("written")
	_ok(words != null, "half way through its write, the slip carries no words")
	if words == null:
		m._root3.free()
		return true
	var mat := words.material_override as ShaderMaterial
	_ok(absf(float(mat.get_shader_parameter("written")) - 0.5) < 0.02,
		"half way through its write, the pen has got %.2f of the way" % float(mat.get_shader_parameter("written")))
	# the picture: ink, put down left to right - what is down at 0.5 is the word's left half
	var img: Image = (mat.get_shader_parameter("words") as ImageTexture).get_image()
	var ink := 0
	var left := 0.0
	var right := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.r > 0.5:
				ink += 1
				if x < img.get_width() / 4:
					left = maxf(left, c.g)
				elif x > img.get_width() * 3 / 4:
					right = maxf(right, c.g)
	_ok(ink > 200 and left < 0.4 and right > 0.6,
		"the words' picture: %d points of ink, put down by %.2f at the left and %.2f at the right" % [ink, left, right])
	# on the slip's top, within it
	var box: AABB = ((m._work.works[wi] as Dictionary)["w"] as Dictionary)["box"]
	var lay := words.mesh.get_aabb()
	_ok(lay.position.x >= box.position.x and lay.end.x <= box.end.x and lay.position.z >= box.position.z and lay.end.z
		<= box.end.z
		and absf(lay.position.y - box.end.y) < 0.0005, "the words lie at %s, the slip at %s" % [lay, box])
	m._work.tick(15.0)
	_ok(is_equal_approx(float(mat.get_shader_parameter("written")), 1.0), "after its write, the slip's words are %.2f written"
		% float(mat.get_shader_parameter("written")))
	m._root3.free()
	return true


## A thing held up between moves is never still: a jar carried up and left in the air for its next move a moment later sways as a
## hand holds it, a few millimeters from where it was sent - in the bake too ([method WorkPhysics._held_aloft]; after its last
## move, it is let go). The control: carried onto the table, it lies still.
func _held_up() -> bool:
	var out := {}
	for where: Variant in ["air", "table"]:
		var m := _format()
		var spec := {"things": [{"name": "jar",
			"parts": [{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 8], [0, 8]], "material": "glass"}]}],
			"materials": {"glass": {"kind": "ceramic", "color": "#5a7a6a"}}}
		var node: Node3D = _stand(m, spec, "jar", Vector3(0.3, 0.0, -0.2))["node"]
		m._work.build({"acts": [{"name": "up", "beat": 1, "length": 3, "tracks": [{"thing": "jar", "law": "carry",
			"to": [0, 8 if where == "air" else 0, 5], "lift": 6}]},
			{"name": "down", "beat": 1, "length": 3, "tracks": [{"thing": "jar", "law": "carry", "lift": 2, "down": true}]}]}, 1)
		# ...its next move a hand's pause on (a hand holds nothing in the air longer: [constant WorkPhysics.HOLD_MOST])
		# ...set on the table, it is looked at long after, at rest
		var air: bool = where == "air"
		m._work.runs = [{"i": 0, "t0": 2.0, "t1": 5.0}, {"i": 1, "t0": 5.9 if air else 14.0, "t1": 8.9 if air else 17.0}]
		m._work._timelines()
		var sent := Vector3(Tables.ORIGIN.x, 0.08 if where == "air" else 0.0, Tables.ORIGIN.y + 0.05)
		var most := 0.0
		var far := 0.0
		var last := Vector3.INF
		var t: float = 5.1 if air else 7.0
		while t < (5.85 if air else 12.0):
			m._work.tick(t)
			if last != Vector3.INF:
				most = maxf(most, node.position.distance_to(last) / 0.05)
			last = node.position
			far = maxf(far, node.position.distance_to(sent))
			t += 0.05
		out[where] = [most, far]
		m._root3.free()
	_ok(float(out["air"][0]) > 0.0005 and float(out["air"][1]) < 0.008,
		"a jar held up in the air sways at most %.2f cm a second, %.1f mm from where it was sent" % [
		float(out["air"][0]) * 100.0, float(out["air"][1]) * 1000.0])
	_ok(float(out["table"][0]) < 1e-5 and float(out["table"][1]) < 0.001,
		"the control: a jar set on the table moves %.3f cm a second" % (float(out["table"][0]) * 100.0))
	return true


## A part an act turns on its hinge or slides on its slide, and a free part riding one, is never taken for still where a search
## finds things ([method Work._still]): a lid swung open, a drawer pulled out and the coin lying on it. The control: a flap
## of the same chest no act moves is still, and with no acts the lid, the drawer and the coin are too.
func _hinged_not_still() -> bool:
	var spec := {"things": [{"name": "chest", "parts": [
		{"shape": "box", "size": [12, 4, 8], "material": "wood"},
		{"name": "lid", "shape": "box", "size": [12, 1, 8], "at": [0, 4, 0], "material": "wood",
			"joint": {"kind": "hinge", "at": [0, 4, -4], "axis": [1, 0, 0], "range": [0, 100]}},
		{"name": "flap", "shape": "box", "size": [3, 2, 0.4], "at": [4, 1, 4.2], "material": "wood",
			"joint": {"kind": "hinge", "at": [4, 1, 4.2], "axis": [1, 0, 0], "range": [-90, 0]}},
		{"name": "drawer", "joint": {"kind": "slide", "axis": [0, 0, 1], "range": [0, 6]}, "parts": [
			{"shape": "box", "size": [6, 2, 6], "at": [10, 0, 0], "material": "wood"},
			{"name": "coin", "shape": "lathe", "profile": [[0, 0], [1, 0], [1, 0.2], [0, 0.2]], "at": [10, 2, 0],
				"material": "wood",
				"joint": {"kind": "free"}}]}]}],
		"materials": {"wood": {"kind": "wood", "color": "#5a3a22"}}}
	var acts := {"acts": [
		{"name": "open", "beat": 1, "length": 3, "tracks": [{"thing": "chest", "part": "lid", "law": "to", "value": 80}]},
		{"name": "pull", "beat": 1, "length": 3, "tracks": [{"thing": "chest", "part": "drawer", "law": "to", "value": 5}]}]}
	var still_of := func(raw: Variant) -> Dictionary:
		var m := _format()
		_stand(m, spec, "chest", Vector3(0.0, 0.0, -0.2))
		m._work.build(raw, 1)
		var ti: int = m._work._thing_named("chest")
		var out := {"kept": (m._work.acts as Array).size(), "notes": "; ".join(m._work.notes)}
		for nm: Variant in ["lid", "flap", "drawer", "coin"]:
			var wi: int = m._work._work_of(ti, nm)
			out[nm] = m._work._still("w", wi) if wi >= 0 else null
		m._root3.free()
		return out
	var acted: Dictionary = still_of.call(acts)
	var none: Dictionary = still_of.call(null)
	_ok(int(acted["kept"]) == 2, "the chest's acts were not kept: %s" % acted["notes"])
	_ok(acted["lid"] == false and acted["drawer"] == false and acted["coin"] == false,
		"a lid turned open, a drawer pulled out or the coin on it is taken for still: lid %s, drawer %s, coin %s"
			% [acted["lid"], acted["drawer"], acted["coin"]])
	_ok(acted["flap"] == true and none["lid"] == true and none["flap"] == true and none["drawer"] == true and none["coin"]
		== true,
		"THE CONTROL: a part nothing moves is not still - the flap beside the acts %s; with no acts the lid %s, flap %s, drawer %s, coin %s"
		% [acted["flap"], none["lid"], none["flap"], none["drawer"], none["coin"]])
	return true


## A loose thing's size is its own: a `grow` on a loose part is refused, the note saying how to grind it. The control: a `grow` on
## a part that is not loose is kept.
func _loose_size() -> bool:
	var m := _format()
	var spec := {"things": [{"name": "dish", "parts": [
		{"shape": "lathe", "profile": [[0, 0], [4, 0], [4, 1], [0, 1]], "material": "clay"},
		{"name": "lump", "shape": "ball", "size": [1, 1, 1], "material": "clay", "at": [0, 1, 0], "loose": true},
		{"name": "bloom", "shape": "ball", "size": [1, 1, 1], "material": "clay", "at": [2, 1, 0], "start": {"grow": 0.5}}]}],
		"materials": {"clay": {"kind": "stone", "color": "#8a6a4a"}}}
	_stand(m, spec, "dish", Vector3(0.0, 0.0, -0.2))
	m._work.build({"acts": [{"name": "shrink", "beat": 1, "length": 3,
		"tracks": [{"thing": "dish", "part": "lump", "law": "to", "state": "grow", "value": 0.6}]},
		{"name": "bloom", "beat": 1, "length": 3,
			"tracks": [{"thing": "dish", "part": "bloom", "law": "to", "state": "grow", "value": 1.0}]}]}, 1)
	var said := "; ".join(m._work.notes)
	_ok(said.contains("is loose: its size is its own"), "a loose lump shrunk by `grow` was not refused: %s" % said)
	var kept := (m._work.acts as Array).map(func(a: Dictionary) -> String: return String(a["name"]))
	_ok(kept.has("bloom"), "the control: a `grow` on a part that is not loose was not kept: %s" % said)
	m._root3.free()
	return true


const BACK_SPEC := {"things": [
	{"name": "crock", "parts": [
		{"shape": "lathe", "profile": [[0, 0], [4, 0], [4.1, 6], [3.4, 6.4], [3.3, 6], [3.55, 0.6], [0, 0.6]],
			"material": "clay"},
		{"name": "lid", "shape": "lathe",
			"profile": [[0, 0], [3.2, 0], [3.3, 0.4], [3.9, 0.45], [3.9, 0.9], [1, 1], [0.75, 1.5], [0, 1.7]],
			"material": "wood", "at": [0, 6.4, 0], "joint": {"kind": "free"}}]},
	{"name": "mortar", "parts": [
		{"shape": "lathe",
			"profile": [[0, 0], [5.2, 0], [5.4, 0.6], [4.8, 1.2], [5, 6.4], [6.3, 7.6], [6.6, 8.4], [5.8, 8.4], [4.6, 7.3],
			[4, 4], [2.6, 2], [0, 1.8]],
			"material": "stone", "smooth": true},
		{"name": "pestle", "shape": "lathe",
			"profile": [[0, 0], [1.3, 0], [1.55, 0.8], [1.2, 2.4], [0.7, 3.8], [0.75, 10.8], [1.05, 11.6], [0.8, 12.3],
			[0, 12.5]],
			"material": "stone", "smooth": true, "at": [-1.4, 2.6, 0], "turn": [0, 0, -50], "joint": {"kind": "free"}}]},
	{"name": "tray", "parts": [{"shape": "box", "size": [6, 1.2, 14], "material": "wood"}]}],
	"materials": {"clay": {"kind": "ceramic", "color": "#8a6a4a"}, "wood": {"kind": "wood", "color": "#5a3a22"},
		"stone": {"kind": "stone", "color": "#8a8580"}}}


func _put_back() -> bool:
	# The lid: laid aside upside down (2-4 s), carried home (6-8 s) - or, the controls, carried to its home point and left
	# held there over its crock
	for how: Variant in ["home", "to", "held"]:
		var m := _format()
		_stand(m, BACK_SPEC, "crock", Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y - 0.1))
		var back: Dictionary = {"thing": "crock", "part": "lid", "law": "carry", "lift": 4}
		if how != "home":
			back["to"] = [0, 9.5 if how == "held" else 6.4, -10]
		if how == "held":
			back["turn"] = [0, 0, 0]
		if how != "held":
			back["down"] = true
		m._work.build({"acts": [
			{"name": "off", "beat": 1, "length": 2,
				"tracks": [{"thing": "crock", "part": "lid", "law": "carry", "to": [12, 0, -10], "turn": [0, 0, 180], "lift": 4,
				"down": true}]},
			{"name": "on", "beat": 1, "length": 2, "tracks": [back]}]}, 1)
		m._work.runs = [{"i": 0, "t0": 2.0, "t1": 4.0}, {"i": 1, "t0": 6.0, "t1": 8.0}]
		m._work._timelines()
		var wi := int((m._work._part_of(0, "lid") as Dictionary)["wi"])
		var up: Vector3 = (m._work._work_world(wi, 9.0) as Transform3D).basis.y.normalized()
		var most := 0.0
		var last := Vector3.INF
		var t := 9.0
		while t < 13.0:
			m._work.tick(t)
			var p: Vector3 = (m._work._work_world(wi, t) as Transform3D).origin
			if last != Vector3.INF:
				most = maxf(most, p.distance_to(last))
			last = p
			t += 0.05
		match how:
			"home":
				_ok(up.y > 0.99 and most < 1e-6,
					"the lid carried home stands with its up %s, and moves %.3f mm a tick on its crock"
					% [str(up.snapped(Vector3.ONE * 0.01)), most * 1000.0])
			"to":
				_ok(up.y < 0.2, "the control: the lid carried to a place with no turn stands upright, not as it was laid: %s"
					% str(up.snapped(Vector3.ONE * 0.01)))
			"held":
				_ok(most > 1e-5, "the control: the lid held over its crock never sways")
		m._root3.free()
	# The pestle: laid aside (2-4 s), its mortar carried 20 cm (5-7 s), the pestle carried home (8-10 s)
	var p := _format()
	_stand(p, BACK_SPEC, "mortar", Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y - 0.1))
	p._work.build({"acts": [
		{"name": "aside", "beat": 1, "length": 2,
			"tracks": [{"thing": "mortar", "part": "pestle", "law": "carry", "to": [-15, 0, -10], "turn": [0, 0, 90], "lift": 4,
			"down": true}]},
		{"name": "move", "beat": 1, "length": 2,
			"tracks": [{"thing": "mortar", "law": "carry", "to": [20, 0, -10], "lift": 6, "down": true}]},
		{"name": "home", "beat": 1, "length": 2, "tracks": [{"thing": "mortar", "part": "pestle", "law": "carry", "lift": 6}]}]},
			1)
	p._work.runs = [{"i": 0, "t0": 2.0, "t1": 4.0}, {"i": 1, "t0": 5.0, "t1": 7.0}, {"i": 2, "t0": 8.0, "t1": 10.0}]
	p._work._timelines()
	var pw := int((p._work._part_of(0, "pestle") as Dictionary)["wi"])
	var want: Transform3D = p._work._thing_world(0, 11.0) * p._work._world_rest_thing(0).affine_inverse() \
		* (p._work._rest["w%d:pose" % pw] as Transform3D)
	var got: Transform3D = p._work._work_world(pw, 11.0)
	var built: Transform3D = p._work._rest["w%d:pose" % pw]
	_ok(got.origin.distance_to(want.origin) < 0.002 and got.basis.y.angle_to(want.basis.y) < 0.02
		and want.origin.distance_to(built.origin) > 0.15,
		"the pestle carried home stands %.1f cm from its place in its mortar (%.1f cm from where it was built), turned %.1f degrees off" % [
		got.origin.distance_to(want.origin) * 100.0, got.origin.distance_to(built.origin) * 100.0,
			rad_to_deg(got.basis.y.angle_to(want.basis.y))])
	p._root3.free()
	# The mortar set down by the tray, its box's corner over it - and, the control, over it
	for over: Variant in [false, true]:
		var q := _format()
		_stand(q, BACK_SPEC, "mortar", Vector3(Tables.ORIGIN.x - 0.3, 0.0, Tables.ORIGIN.y - 0.1))
		_stand(q, BACK_SPEC, "tray", Vector3(Tables.ORIGIN.x + (0.06 if over else 0.086), 0.0, Tables.ORIGIN.y - 0.1))
		q._work.build({"acts": [{"name": "down", "beat": 1, "length": 2,
			"tracks": [{"thing": "mortar", "law": "carry", "to": [0, 0, -10], "lift": 6, "down": true}]}]}, 1)
		q._work.runs = [{"i": 0, "t0": 2.0, "t1": 4.0}]
		q._work._timelines()
		var y := (q._work._thing_world(0, 5.0) as Transform3D).origin.y
		if over:
			_ok(y > 0.010, "the control: the mortar set down over the tray stands %.1f mm up, not on it" % (y * 1000.0))
		else:
			_ok(y < 0.002, "the mortar set down by the tray, its box's corner over it, stands %.1f mm up - on the tray's edge, not its own foot" % (y * 1000.0))
		q._root3.free()
	return true


## What a move leaves in the air is said: a jar carried 8 cm up and left there, `act` says it ends in the air. The control: the
## same carry set `down` says not.
func _aloft() -> bool:
	var said := {}
	for down: Variant in [false, true]:
		var m := _format()
		var spec := {"things": [{"name": "jar",
			"parts": [{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 8], [0, 8]], "material": "glass"}]}],
			"materials": {"glass": {"kind": "ceramic", "color": "#5a7a6a"}}}
		_stand(m, spec, "jar", Vector3(0.3, 0.0, -0.2))
		var tr := {"thing": "jar", "law": "carry", "to": [0, 0 if down else 8, 5], "lift": 6}
		if down:
			tr["down"] = true
		m._work.build({"acts": [{"name": "up", "beat": 1, "length": 3, "tracks": [tr]}]}, 1)
		said[down] = String((m._work.check("up") as Dictionary)["text"])
		m._root3.free()
	_ok(not String(said[true]).contains("ENDS IN THE AIR"),
		"the control: set down on the table, the jar was said to be left in the air:\n%s" % String(said[true]))
	_ok(String(said[false]).contains("ENDS IN THE AIR"),
		"carried 8 cm up and left there, `act` did not say the jar ends in the air:\n%s" % String(said[false]))
	return true
