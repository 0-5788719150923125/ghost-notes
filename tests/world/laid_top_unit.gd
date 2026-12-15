extends "res://tests/unit_ok_case.gd"

## laid_top_unit - a crowded top laid from rows alone ([LaidTop]): a watchmaker's bench (tests/fixtures/layouts/watch_bench.json),
## with no desk, room, roots, paper or arm, on 12 numbers.
##
## - Its clocks stand in the recipe's row, one a label, each in a color of the palette its note keeps; its lamp on either side.
## - What is packed stands in nothing (CONTROL: the tea stood where the first clock is, does), and the ring it left lies by it.
## - The page stands only where it is asked for, with its spot, its way to the hand clear; a tool cup taken off is gone.
## - The same number lays the same top, another another.
## - A make chosen at another size is stood at that size wherever the set puts it.
## - What a hand put somewhere stands there, turned and sized as it was left, whether the recipe writes it or packs it, the rest
##   packed round it (CONTROL: let go of, it stands where the recipe has it).
## - Its roles, and what its note may choose of them, are read off the rows: a choice for no thing of it is dropped.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=laid_top_unit`)

const BENCH := "res://tests/fixtures/layouts/watch_bench.json"


func _init() -> void:
	var sides := {}
	var rows := true
	var clear := true
	var rings := true
	for number in range(1, 13):
		var s := _laid(number, {})
		sides[s.flip] = true
		for i in s.copies.size():
			var at: Vector3 = (s.copies[i]["home"] as Transform3D).origin
			rows = rows and is_equal_approx(at.y, 0.92) \
				and (i == 0 or is_equal_approx(at.distance_to((s.copies[i - 1]["home"] as Transform3D).origin), 0.2))
		rows = rows and s.copies.size() == 4 and s.copy_spot("C", 20.0)["aim"] != s.copy_spot("D", 20.0)["aim"]
		for k: String in s.on.misfits:
			clear = clear and float(s.on.misfits[k]) < 1000.0
		var ring := s.root.get_node_or_null("Ring") as Node3D
		rings = rings and ring != null and Vector2(ring.position.x, ring.position.z).distance_to(s.on.at_of("tea")) < 0.02
		s.root.free()
	_ok(rows and sides.size() == 2, "its clocks stand in a row, one a label, and it is laid either way round")
	_ok(clear and rings, "what is packed stands in nothing, and the ring it left lies by it")
	var s := _laid(3, {})
	var tea: Node3D = s.on.things["tea"]
	var in_clock := Transform3D(Basis.IDENTITY, (s.copies[0]["home"] as Transform3D).origin)
	_ok(s.on.misfit(s.recipe["fit"], "tea", tea, Layout.shape(tea), in_clock, s.names(), []) >= 1000.0,
		"CONTROL: stood in a clock, it does not fit")
	_ok(s.taken == null and not s.spots.offered().has("page") and s.rigs.has("tools") and s.grown() == null and s.paper == null,
		"a thing asked for by nothing is not there, nor its spot; what the recipe leaves out is left out")
	var asked := _laid(3, {"pencil_cup": {"aside": true}}, {"page": true})
	var out := asked.taken.drawn()
	_ok(asked.spots.offered().has("page") and asked.taken.clear(out, asked.taken.route(out)) and not asked.rigs.has("tools"),
		"asked for, the page stands there, its way to the hand clear; the cup taken off is gone")
	var again := _laid(3, {})
	var other := _laid(4, {})
	_ok(again.on.at == _laid_at(s) and other.on.at != again.on.at, "the same number lays the same top, another another")
	var gold := _laid(3, {"brass": {"palette": "bright"}})
	_ok(_body(gold) == "ffd24a" and _body(again) != "ffd24a", "its copies are colored from the palette its note keeps")
	_sized()
	_by_hand()
	var told := LaidTop.makes_of(BENCH,
		{"things": {"mug": {"kept": "x"}, "terminal": {"kept": "x"}}, "brass": {"palette": "metal"}})
	_ok(told.keys() == ["mug", "brass"] and told["brass"] == {"palette": "metal"},
		"its note chooses only of what stands there (%s)" % [told])
	_ok(LaidTop.roles_of(BENCH).keys() == ["lamp", "clock", "pencil_cup", "mug", "tablet"], "its roles are its rows'")
	for t: LaidTop in [s, asked, again, other, gold]:
		t.root.free()
	print("laid_top_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _laid(number: int, makes: Dictionary, wants := {}) -> LaidTop:
	var s := LaidTop.new(BENCH, number, makes)
	s.build(PackedStringArray(["A", "B", "C", "D"]), {}, wants)
	return s


## Where the things of [param s] stand, the tea that was tried elsewhere back where it was laid.
static func _laid_at(s: LaidTop) -> Dictionary:
	var back := _laid(s.seed, {})
	s.on.at["tea"] = back.on.at["tea"]
	back.root.free()
	return s.on.at


## The color the first clock's case is painted.
static func _body(s: LaidTop) -> String:
	var rig: PropRig = s.copies[0]["rig"]
	return (MakeDress.worn(rig, "dark")[0].get_shader_parameter("color") as Color).to_html(false)


## A node carrying a size of its own, stood and turned by what holds it: it keeps that size.
func _sized() -> void:
	var rig := PropRig.new(PropMakes.made("mug", {}, 1))
	var own := LaidTop.held_by(rig) == rig.node
	rig.node.scale = Vector3.ONE * 0.5
	var holds := LaidTop.held_by(rig)
	holds.transform = Transform3D(Basis(Vector3.UP, 1.0), Vector3(1, 2, 3))
	var on := StoodOn.new({"w": 2.0, "far": -0.5, "near": 0.5, "y": 0.8}, null, Vector3.ZERO)
	_ok(own and is_equal_approx(on.place_of(rig.node).basis.get_scale().x, 0.5),
		"a make at another size keeps it wherever it is put")
	holds.free()


func _by_hand() -> void:
	var own := _laid(3, {})
	var s := LaidTop.new(BENCH, 3)
	var to := Vector2(0.05, 0.2)
	s.placed = {"places": {"tea": [to.x, to.y], "lamp": [9.0, 0.0]}, "turns": {"tea": 40.0}, "sizes": {"tea": 1.5}}
	s.build(PackedStringArray(["A", "B", "C", "D"]), {})
	var tea: Node3D = s.on.things["tea"]
	var was: Node3D = own.on.things["tea"]
	var size := func(n: Node3D) -> float: return Layout.part_of(Layout.gather(n, n.transform))["box"].size.y
	_ok(Vector2(tea.position.x, tea.position.z).is_equal_approx(to) and Vector2(was.position.x, was.position.z).distance_to(to)
		> 0.02
		and is_equal_approx(size.call(tea), size.call(was) * 1.5),
			"a packed thing stands where a hand put it, as large as it was made")
	_ok(is_equal_approx(s.on.at_of("lamp").x, 0.75) and s.on.at_of("lamp") != own.on.at_of("lamp"),
		"a written one too, kept on the top")
	var clear := true
	for k: String in s.on.misfits:
		clear = clear and float(s.on.misfits[k]) < 1000.0
	_ok(clear and not s.on.misfits.has("tea"), "and the rest are packed round it")
	own.root.free()
	s.root.free()
