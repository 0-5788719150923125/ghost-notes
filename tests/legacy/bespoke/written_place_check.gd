extends "res://tests/probe_case.gd"

## Things stand where the set dresser wrote them. A thing with an `at` is stood by [method LayoutPlacer.stand_at], not hunted for
## in a zone; over several seeds, on a fixture of its own:
##
##   - a thing whose written spot is clear stands exactly there, turned and sized as written - no hand's jitter; one moved was
##     moved for a real reason: its written foot runs off the top, into where the cards go, into another thing, or is a flame in
##     front of the middle (the control: each move's written foot is tested by the test's own geometry, and must hit one of
##     those);
##   - a thing written across the edge of the cards' room is moved out of it, no further than it must go (control: its written
##     foot overlaps the room), and its reason names the cards;
##   - a thing written over another whose top holds its foot rests on it where it is written, the other its `on` (control: the
##     written feet overlap); one written over a thing whose top does not hold it (a slab on a peg) stands beside it, never in
##     it, the other named (control: the written feet overlap);
##   - a flame written in front of the middle is moved behind it (control: it was written in front);
##   - a thing written deep in the cards' room finds no spot within [constant TableLook.NUDGE_MOST] and is left off, kept in the
##     blueprint's `unstood` with where it was written and why;
##   - a thing with no `at` still finds a spot in its zone, clear of every written thing;
##   - a crowded table - 28 small things written in rows round the back and sides - stands nearly whole;
##   - what rests on another (`on`, [method LayoutPlacer.rest_on]) stands on it: a book on a book on its cover, a stone on that
##     one higher again, a bead with no `at` over the middle of an open dish on its floor and under its rim (controls: each foot
##     lies over what it rests on, where on the table it could not stand); a thing on one left off stands where it is written, on
##     the table; one whose foot runs off what it rests on is left off, its reason saying so; the blueprint marks what rests;
##   - the blueprint ([method TableThings.blueprint]) holds every stood thing, its written spot and move, the spread's cards,
##     where nothing may stand, the camera; and the drawing ([method TableBlueprint.view]) fits every thing.
##
##   tests/run_boot_probe.sh tests/legacy/bespoke/written_place_check.gd 300
##
## A boot probe (the format reaches the Director); no GPU needed - placement is geometry.

const DIR := "user://written_place_check"
const SEEDS := 6

var format: TablePart
var subs: Subtitles
var _script := ""


func _ready() -> void:
	_run.call_deferred()


static func _box(name: String, size: Array, at: Variant = null, turn := 0.0, scale := 1.0) -> Dictionary:
	var out := {"name": name, "parts": [{"shape": "box", "size": size, "material": "wood"}], "turn": turn, "scale": scale}
	if at != null:
		out["at"] = at
	return out


static func _candle(name: String, at: Array) -> Dictionary:
	return {"name": name, "at": at,
		"parts": [{"shape": "lathe", "profile": [[0, 0], [2.2, 0], [2.2, 7], [0, 7]], "material": "wax", "wick": true}]}


const MATERIALS := {"wood": {"kind": "wood", "color": "#6a4a2a"}, "wax": {"kind": "wax", "color": "#e8dcc0"}}


func _run() -> void:
	_fixture()
	var stage := SubViewport.new()
	stage.size = Vector2i(640, 360)
	stage.own_world_3d = true
	add_child(stage)
	Director.detach()
	format = TablePart.made()
	format.format.mount(stage)
	Director.attach(stage, format.format)
	Director.hold(true)
	subs = preload("res://src/show/subtitles.gd").new()
	add_child(subs)
	format.format.bind_captions(subs)
	_script = MarkedScript.of("table").compose([{"kind": "shuffle", "card": 0, "text": "Shuffle the deck."},
		{"kind": "draw", "card": 1, "text": "One."}, {"kind": "draw", "card": 2, "text": "Two."},
		{"kind": "draw", "card": 3, "text": "Three."}, {"kind": "spread", "card": 0, "text": "Done."}])

	var n := {"exact": 0, "exact_clear": 0, "written": 0, "moved": 0, "moved_real": 0, "jitter": 0, "edge_out": 0, "edge_ok": 0,
		"edge_far": 0,
		"edge_hit": 0, "edge_cards": 0, "on_ok": 0, "on_hit": 0, "on_named": 0, "climb_ok": 0, "climb_hit": 0, "flame_ok": 0,
		"flame_front": 0, "deep_off": 0,
			"deep_hit": 0,
		"zone_ok": 0, "crowd": 0, "crowd_of": 0, "print_ok": 0, "touching": 0, "rest_book": 0, "rest_stone": 0, "rest_over": 0,
		"rest_dish": 0, "rest_fallen": 0, "rest_off": 0, "rest_marked": 0}
	for s in range(1, SEEDS + 1):
		# a first build, to learn where this seed's cards go
		_build(s, {"materials": MATERIALS, "things": []})
		var mid: Vector3 = format._plan.mid
		var room: Rect2 = format._things_part.shuffle_rect()
		var away := -signf(format._plan.deck_base.x) if absf(format._plan.deck_base.x) > 0.01 else -1.0
		var cm := func(p: Vector2) -> Array: return [(p.x - Tables.ORIGIN.x) * 100.0, (p.y - Tables.ORIGIN.y) * 100.0]
		var edge_at := Vector2(room.get_center().x, room.position.y)
		var flame_at := Vector2(mid.x + away * 0.45, mid.z + 0.03)
		var things: Array = [
			_box("a ledger", [14, 3, 10], [-42.0, -26.0], 25.0),
			_box("a tin", [5, 4, 5], [44.0, -28.0], -40.0, 1.5),
			_box("a block", [8, 6, 8], [-46.0, -14.0]),
			# across the back edge of the cards' room
			_box("a dish", [6, 2, 6], cm.call(edge_at)),
			# on top of the ledger, written second
			_box("a stone", [5, 3, 5], [-42.0, -26.0]),
			# a peg, and a slab written over it that its top cannot hold
			_box("a peg", [2, 6, 2], [40.0, -14.0]),
			_box("a slab", [12, 2, 10], [40.0, -14.0]),
			_candle("a pillar", cm.call(flame_at)),
			# deep in the cards' room
			_box("a crate", [10, 5, 10], cm.call(room.get_center())),
			# no spot written: its zone's
			{"name": "a bottle", "place": "back right", "parts": [{"shape": "box", "size": [4, 8, 4], "material": "wood"}]},
		]
		_build(s, {"materials": MATERIALS, "things": things})
		var stood := {}
		for th: Variant in format._things_part.on_table:
			stood[String((th as Dictionary)["name"])] = th
		var keep: Array = format._things_part.off_limits()
		for t: Variant in things:
			var d: Dictionary = t
			if not d.has("at") or not stood.has(String(d["name"])):
				continue
			var th: Dictionary = stood[String(d["name"])]
			var node: Node3D = th["node"]
			var want := Tables.ORIGIN + Vector2(float(d["at"][0]), float(d["at"][1])) * 0.01
			n["written"] += 1
			var yaw := atan2(-node.transform.basis.x.z, node.transform.basis.x.x)
			var k := node.transform.basis.get_scale().x
			if absf(angle_difference(yaw, deg_to_rad(float(d.get("turn", 0.0))))) > 0.001 \
				or absf(k - float(d.get("scale", 1.0))) > 0.001:
				n["jitter"] += 1
			var at := Vector2(node.position.x, node.position.z)
			if at.distance_to(want) < 0.001:
				n["exact"] += 1
				n["exact_clear"] += 0 if _hits(th["outline"], keep, th, false) else 1
			else:
				n["moved"] += 1
				# the test's own geometry: the written foot must really hit something
				var foot: PackedVector2Array = Geo.moved(th["outline"], want - at)
				if _hits(foot, keep, th, int(th["lit"]) > 0 and want.y > mid.z):
					n["moved_real"] += 1
		# Across the cards' room: out of it, no further than it must go
		var dish: Dictionary = stood.get("a dish", {})
		if not dish.is_empty():
			var at := Vector2((dish["node"] as Node3D).position.x, (dish["node"] as Node3D).position.z)
			n["edge_ok"] += 1 if not _hits(dish["outline"], keep, dish, false) and not _hits_room(dish["outline"], keep) else 0
			n["edge_far"] += _nearer_clear(dish, edge_at, keep)
			n["edge_hit"] += 1 if _hits(Geo.moved(dish["outline"], edge_at - at), keep, {}, false) else 0
			n["edge_cards"] += 1 if String(dish["why"]).contains("cards") else 0
		else:
			n["edge_out"] += 1
		# Over another whose top holds it: on it, where written
		var stone: Dictionary = stood.get("a stone", {})
		var ledger: Dictionary = stood.get("a ledger", {})
		if not stone.is_empty() and not ledger.is_empty():
			var at := Vector2((stone["node"] as Node3D).position.x, (stone["node"] as Node3D).position.z)
			n["climb_ok"] += 1 if at.distance_to(Tables.ORIGIN + Vector2(-0.42, -0.26)) < 0.001 \
				and String(stone.get("on", "")) == "a ledger" and absf(float(stone.get("base", 0.0)) - 0.03) < 0.002 else 0
			n["climb_hit"] += 1 if Geo.within(stone["outline"], ledger["outline"], 0.0) else 0
		# Over one whose top does not: beside it, never in it
		var slab: Dictionary = stood.get("a slab", {})
		var peg: Dictionary = stood.get("a peg", {})
		if not slab.is_empty() and not peg.is_empty():
			n["on_ok"] += 1 if not Geo.within(slab["outline"], peg["outline"], 0.0) else 0
			var was := Geo.moved(slab["outline"], Tables.ORIGIN + Vector2(0.40, -0.14)
				- Vector2((slab["node"] as Node3D).position.x, (slab["node"] as Node3D).position.z))
			n["on_hit"] += 1 if Geo.within(was, peg["outline"], 0.0) else 0
			n["on_named"] += 1 if String(slab["why"]).contains("a peg") else 0
		# A flame in front of the middle goes behind it
		var pillar: Dictionary = stood.get("a pillar", {})
		if not pillar.is_empty():
			n["flame_ok"] += 1 if (pillar["node"] as Node3D).position.z <= mid.z + 1e-4 else 0
			n["flame_front"] += 1 if flame_at.y > mid.z else 0
		# Deep in the cards' room: left off, and the blueprint says where it was written and why
		var bp: Dictionary = format._things_part.blueprint()
		for u: Variant in bp["unstood"]:
			if String((u as Dictionary)["name"]) == "a crate" \
				and ((u as Dictionary)["written"] as Vector2).distance_to(room.get_center()) < 0.001 \
					and String((u as Dictionary)["why"]).contains("cards"):
				n["deep_off"] += 1
		n["deep_hit"] += 1 if room.has_point(room.get_center()) and not stood.has("a crate") else 0
		# A zone's thing among written ones
		var bottle: Dictionary = stood.get("a bottle", {})
		if not bottle.is_empty() and bottle.get("written") == null:
			var clear := true
			for other: Variant in format._things_part.on_table:
				if other != bottle and Geo.within(bottle["outline"], (other as Dictionary)["outline"], 0.0):
					clear = false
			n["zone_ok"] += 1 if clear else 0
		# The blueprint holds what stood, and the drawing fits it
		var fits := (bp["things"] as Array).size() == format._things_part.on_table.size() and (bp["cards"] as Array).size() \
			== (format._plan.slots as Array).size() \
			and not (bp["keep_out"] as Array).is_empty() and bp["camera"] is Transform3D
		for t: Variant in bp["things"]:
			if String((t as Dictionary)["name"]) == "a slab":
				fits = fits and (t as Dictionary)["written"] is Vector2 and float((t as Dictionary)["moved"]) > 0.0
		var v := TableBlueprint.view(bp)
		var room_px: Rect2 = v["room"]
		for t: Variant in bp["things"]:
			var bb: Rect2 = (t as Dictionary)["bb"]
			fits = fits and room_px.grow(1.0).has_point(TableBlueprint._to_px(v, bb.position)) \
				and room_px.grow(1.0).has_point(TableBlueprint._to_px(v, bb.end))
		n["print_ok"] += 1 if fits else 0
		# A crowded table: rows of small things round the back and the sides
		var crowd: Array = []
		for i in 14:
			crowd.append(_box("back %d" % i, [4, 3, 4], [-52.0 + i * 8.0, -30.0], i * 13.0))
		for i in 7:
			crowd.append(_box("left %d" % i, [4, 5, 4], [-50.0, -24.0 + i * 6.0]))
			crowd.append(_box("right %d" % i, [4, 5, 4], [50.0, -24.0 + i * 6.0]))
		_build(s, {"materials": MATERIALS, "things": crowd})
		n["crowd"] += format._things_part.on_table.size()
		n["crowd_of"] += crowd.size()
		for i in format._things_part.on_table.size():
			for j in range(i + 1, format._things_part.on_table.size()):
				if Geo.within((format._things_part.on_table[i] as Dictionary)["outline"],
					(format._things_part.on_table[j] as Dictionary)["outline"], 0.0):
					n["touching"] += 1
		# One thing resting on another
		var thin := _box("a thin book", [12, 2, 9], [-40.0, -24.0], 10.0)
		thin["on"] = "a thick book"
		var flat := _box("a flat stone", [4, 1.5, 4], [-41.0, -24.0])
		flat["on"] = "a thin book"
		var bead := _box("a bead", [1.5, 1.5, 1.5])
		bead["on"] = "a shallow dish"
		var crate := _box("a crate", [10, 5, 10], cm.call(room.get_center()))
		var pebble := _box("a pebble", [2, 1, 2], [46.0, -14.0])
		pebble["on"] = "a crate"
		var rod := _box("a long rod", [30, 1, 2])
		rod["on"] = "a flat stone"
		_build(s, {"materials": MATERIALS, "things": [_box("a thick book", [14, 4, 10], [-40.0, -24.0]), thin, flat,
			{"name": "a shallow dish", "at": [40.0, -24.0], "parts": [{"shape": "lathe", "material": "wood",
				"profile": [[0, 0], [5, 0], [5.5, 2.5], [5, 2.5], [4.4, 0.5], [0, 0.5]]}]}, bead, crate, pebble, rod]})
		var rest := {}
		for th: Variant in format._things_part.on_table:
			rest[String((th as Dictionary)["name"])] = th
		var y_of := func(nm: String) -> float: return (rest[nm]["node"] as Node3D).position.y if rest.has(nm) else -1.0
		if rest.has("a thin book") and rest.has("a thick book"):
			n["rest_book"] += 1 if absf(float(y_of.call("a thin book")) - 0.04) < 0.0015 and String(rest["a thin book"]["on"]) \
				== "a thick book" else 0
			n["rest_over"] += 1 if Geo.within(rest["a thin book"]["outline"], rest["a thick book"]["outline"], 0.0) else 0
		if rest.has("a flat stone"):
			n["rest_stone"] += 1 if absf(float(y_of.call("a flat stone")) - 0.06) < 0.002 else 0
		if rest.has("a bead") and rest.has("a shallow dish"):
			var dish_at := Vector2((rest["a shallow dish"]["node"] as Node3D).position.x,
				(rest["a shallow dish"]["node"] as Node3D).position.z)
			var bead_at := Vector2((rest["a bead"]["node"] as Node3D).position.x, (rest["a bead"]["node"] as Node3D).position.z)
			n["rest_dish"] += 1 if float(y_of.call("a bead")) > 0.002 and float(y_of.call("a bead")) < 0.012 \
				and bead_at.distance_to(dish_at) < 0.01 else 0
		if rest.has("a pebble") and not rest.has("a crate"):
			var pat := Vector2((rest["a pebble"]["node"] as Node3D).position.x, (rest["a pebble"]["node"] as Node3D).position.z)
			n["rest_fallen"] += 1 if float(y_of.call("a pebble")) == 0.0 \
				and pat.distance_to(Tables.ORIGIN + Vector2(0.46, -0.14)) < 0.001 else 0
		for u: Variant in format._things_part.unstood:
			if String((u as Dictionary)["name"]) == "a long rod" \
				and String((u as Dictionary)["why"]).contains("runs off a flat stone"):
				n["rest_off"] += 1 if not rest.has("a long rod") else 0
		for t: Variant in format._things_part.blueprint()["things"]:
			if String((t as Dictionary)["name"]) == "a flat stone" and String((t as Dictionary).get("on", "")) == "a thin book":
				n["rest_marked"] += 1
	print(n)
	_ok(n["written"] >= SEEDS * 6 and n["exact"] >= n["written"] - SEEDS * 3,
		"a clear written spot is where a thing stands (%d of %d exactly where written)" % [n["exact"], n["written"]])
	_ok(n["exact_clear"] == n["exact"], "control: every thing that stood where written stood clear (%d of %d)"
		% [n["exact_clear"], n["exact"]])
	_ok(n["jitter"] == 0, "every written thing turned and sized as written (%d not)" % n["jitter"])
	_ok(n["moved"] > 0 and n["moved_real"] == n["moved"], "every move was for a real reason (%d of %d) - and some were made"
		% [n["moved_real"], n["moved"]])
	_ok(n["edge_out"] == 0 and n["edge_ok"] == SEEDS and n["edge_far"] == 0, "a thing across the cards' room is moved out of it, no further than it must (%d clear, %d nearer spots were clear, %d left off)"
		% [n["edge_ok"], n["edge_far"], n["edge_out"]])
	_ok(n["edge_hit"] == SEEDS and n["edge_cards"] == SEEDS,
		"control: its written spot was in the cards' room, and its reason says so (%d, %d)" % [n["edge_hit"], n["edge_cards"]])
	_ok(n["climb_ok"] == SEEDS, "a thing written over another whose top holds it rests on its top where written, on it (%d)"
		% n["climb_ok"])
	_ok(n["climb_hit"] == SEEDS, "control: its foot lies over the other's (%d)" % n["climb_hit"])
	_ok(n["on_ok"] == SEEDS and n["on_named"] == SEEDS,
		"a thing written over one whose top cannot hold it stands beside it, the other named (%d, %d)"
			% [n["on_ok"], n["on_named"]])
	_ok(n["on_hit"] == SEEDS, "control: written where it was, it stood in the other (%d)" % n["on_hit"])
	_ok(n["flame_ok"] == SEEDS and n["flame_front"] == SEEDS,
		"a flame written in front of the middle stands behind it (%d; control %d written in front)"
		% [n["flame_ok"], n["flame_front"]])
	_ok(n["deep_off"] == SEEDS and n["deep_hit"] == SEEDS,
		"a thing deep in the cards' room is left off, the blueprint saying where and why (%d)" % n["deep_off"])
	_ok(n["zone_ok"] == SEEDS, "a thing with no written spot still finds one, clear of the written (%d)" % n["zone_ok"])
	_ok(n["print_ok"] == SEEDS, "the blueprint holds every stood thing, and the drawing fits it (%d)" % n["print_ok"])
	_ok(n["crowd"] >= int(n["crowd_of"] * 0.9) and n["touching"] == 0,
		"a crowded table stands nearly whole, nothing in anything (%d of %d, %d touching)"
		% [n["crowd"], n["crowd_of"], n["touching"]])
	_ok(n["rest_book"] == SEEDS and n["rest_stone"] == SEEDS,
		"a book on a book rests on its cover, a stone on that one higher again (%d, %d)"
		% [n["rest_book"], n["rest_stone"]])
	_ok(n["rest_over"] == SEEDS, "control: the book on top lies over the one under it, where it could not stand on the table (%d)"
		% n["rest_over"])
	_ok(n["rest_dish"] == SEEDS, "a bead with no `at` rests over the middle of an open dish, on its floor and under its rim (%d)"
		% n["rest_dish"])
	_ok(n["rest_fallen"] == SEEDS, "a thing on one left off stands where it is written, on the table (%d)" % n["rest_fallen"])
	_ok(n["rest_off"] == SEEDS, "a thing whose foot runs off what it rests on is left off, its reason saying so (%d)"
		% n["rest_off"])
	_ok(n["rest_marked"] == SEEDS, "the blueprint marks what rests on what (%d)" % n["rest_marked"])
	Director.hold(false)
	Director.detach()
	Files.remove_tree(DIR)
	print("written_place_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## The table for seed [param s] with [param table] as its set dresser's.
func _build(s: int, table: Dictionary) -> void:
	var f := FileAccess.open(DIR.path_join("table.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(table))
	f.close()
	var cards: Array = []
	for i in 3:
		cards.append({"key": "c%d" % i, "name": "Card %d" % i, "numeral": str(i), "reversed": false,
			"jumper": false, "position": {}, "booklet": {}, "art": ""})
	var doc := {"show": "written-check", "seed": s, "dir": DIR, "images": {"surface": DIR.path_join("surface.png")},
		"plan": {"look": {"candles": 1}}, "cards": cards}
	subs.document = {"source": _script, "title": "Written Check", "table": doc}
	format._key = ""
	format._ensure_doc()


## How many spots nearer [param written] than [param th] was moved to would have been clear for it, on a
## grid as fine as the nudge's step (none, when it went no further than it must). Only what stood before it
## counts - here, the cards' room and the table's edge, the things before it standing far off.
func _nearer_clear(th: Dictionary, written: Vector2, keep: Array) -> int:
	var at := Vector2((th["node"] as Node3D).position.x, (th["node"] as Node3D).position.z)
	var reach := at.distance_to(written) - 2.0 * float(Layout.recipe(TableThings.RECIPE)["place"]["written"]["step"])
	var step := float(Layout.recipe(TableThings.RECIPE)["place"]["written"]["step"])
	var out := 0
	var y := -reach
	while y <= reach:
		var x := -reach
		while x <= reach:
			if Vector2(x, y).length() <= reach:
				var foot := Geo.moved(th["outline"], written + Vector2(x, y) - at)
				if not _hits_room(foot, keep):
					out += 1
			x += step
		y += step
	return out


func _hits_room(foot: PackedVector2Array, keep: Array) -> bool:
	for q in foot:
		if Tables.sdf(format._top_o, q) > -Tables.THING_EDGE:
			return true
	for r: Variant in keep:
		if Geo.within(foot, Geo.of_rect(r as Rect2), 0.0):
			return true
	return false


## Whether [param foot] may not stand: off the top, where the cards go, in another stood thing (not
## [param self], nor what it rests on or what rests on it), or [param flame_front].
func _hits(foot: PackedVector2Array, keep: Array, self_: Dictionary, flame_front: bool) -> bool:
	if flame_front:
		return true
	for q in foot:
		if Tables.sdf(format._top_o, q) > -Tables.THING_EDGE:
			return true
	for r: Variant in keep:
		if Geo.within(foot, Geo.of_rect(r as Rect2), 0.0):
			return true
	for th: Variant in format._things_part.on_table:
		var other := String((th as Dictionary)["name"])
		var me := String(self_.get("name", ""))
		var resting := other == String(self_.get("on", "")) or String((th as Dictionary).get("on", "")) == me
		if th != self_ and other != me and not resting \
				and Geo.within(foot, (th as Dictionary)["outline"],
					float(Layout.recipe(TableThings.RECIPE)["place"]["written"]["gap"])):
			return true
	return false


func _fixture() -> void:
	Files.remove_tree(DIR)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var surf := Image.create(256, 160, false, Image.FORMAT_RGB8)
	surf.fill(Color(0.3, 0.12, 0.14))
	surf.save_png(DIR.path_join("surface.png"))
