extends "res://tests/unit_ok_case.gd"

## hand_throws_unit - solids thrown by hand ([HandThrows]), handed a record as [ThrownBake] writes one: a game's dice (the
## `throws` of data/played/board.json) and stones out of a pouch, one kind, each person's two at their place, thrown slowly:
##
## - each person's lie at their own place, and one in the air is not lying there too (the control: another person's are);
## - a throw is picked up there, shaken, goes where its record has it, lies, and goes home as the next begins or once it has lain;
## - what came up is on the face its record says is seen;
## - what is seen at rest is given to a camera, never one behind a screen or of too many;
## - it is heard knocking in the hand, then as its record has it, against the top and against another; nothing lying still;
## - every throw is asked for from its thrower's side, with the heap at each place in the way.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=hand_throws_unit`)

const STONES := {"solid": "die_%d", "kept": [6, 6], "rise": 1.0, "shake": 2.0, "lies": 3.0, "home_takes": 1.0,
	"shake_rate": 1.0, "rattle": {"rate": 4.0, "hard": 0.5}}

var _when := {1: 10.0, 2: 40.0, 3: 100.0}


func _reached(id: int) -> float:
	return float(_when.get(id, INF))


func _init() -> void:
	_play(Data.read("played", "board")["throws"])
	_play(STONES)
	print("hand_throws_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## One thing's record: from the hand down to [param to], on [param face], over a second.
static func _rec(to: Vector3, face: int) -> Dictionary:
	return {"dur": 1.0,
		"things": [{"keys": PackedFloat32Array([0, 0.5, 0.2, 0.5, 0, 0, 0, 1, 1, to.x, to.y, to.z, 0, 0, 0, 1]), "face": face}],
		"hits": PackedFloat32Array([0.5, 0.1, 0.0, 0.1, 1.2, 0.01, 0.8, 0.1, 0.0, 0.1, 0.4, 0.01]),
			"against": PackedStringArray(["rest", "thing"])}


func _play(row: Dictionary) -> void:
	var root := Node3D.new()
	var h := HandThrows.new(row, SatRound.of("board"), 5)
	h.seats = {"Al": 90.0, "Bo": -90.0}
	h.sets = {"Al": {"material": "wood", "color": "#804020", "size": 2.0}}
	h.when = _reached
	h.top = "cloth"
	var names := ["1", "2", "3", "4", "5", "6"]
	h.add(1, "Al", [{"kind": 6, "face": 2, "printed": names}], false, [], root)
	h.add(2, "Bo", [{"kind": 6, "face": 4, "printed": names}], true, [], root)
	h.add(3, "Bo", [{"kind": 6, "face": 0, "printed": names}], false, [], root)
	h.keep("Al", root)
	h.keep("Bo", root)
	_ok(not h.ready() and h.rested(4).is_empty(), "nothing is thrown until its record is in")
	h.take({1: _rec(Vector3(0.1, 0.02, 0.2), 3), 2: _rec(Vector3(-0.1, 0.02, 0.2), 1), 3: _rec(Vector3(-0.3, 0.02, 0.2), 5)})
	_ok(h.ready(), "...and then it is")
	var d := h.throws[0].things[0]
	var lying := func(who: String, t: float) -> bool:
		h.tick(t)
		return h.homes.filter(func(k: HandThrows.Kept) -> bool: return k.who == who and k.kind == 6).all(func(k: HandThrows.Kept) -> bool: return k.node.visible)
	_ok(h.homes.size() == (row["kept"] as Array).size() * 2 and h.homes.all(func(k: HandThrows.Kept) -> bool:
		return signf(k.node.position.x) == (1.0 if k.who == "Al" else -1.0) and k.node.position.y \
			> 0.0), "each person's lie at their own place")
	_ok(lying.call("Al", 9.9) and not d.node.visible, "theirs lies at home before it is thrown")
	_ok(not lying.call("Al", 10.5) and lying.call("Bo", 10.5) and d.node.visible, "not while it is out; another's does")
	h.tick(10.0)
	var held := d.node.position
	_ok(held.distance_to(h.throws[0].home) < 0.05, "it is picked up there")
	var thrown := 10.0 + h.in_hand()
	h.tick(thrown + 1.0)
	_ok(d.node.position.is_equal_approx(Vector3(0.1, 0.02, 0.2)), "it lies where its record has it")
	_ok(absf(d.node.basis.get_scale().x - 2.0) < 1e-3, "as big as its owner's are")
	var solid := CutSolid.convex(h.solid_of(6))
	_ok((d.node.basis.orthonormalized() * solid.faces[solid.paired()[2]].normal).dot(solid.faces[3].normal) > 0.99,
		"what came up is on the face its record says is seen")
	h.tick(thrown + 1.0 + float(h.row["lies"]) + float(h.row["home_takes"]) + 0.01)
	_ok(not d.node.visible, "once it has lain it goes home")
	_when[2] = thrown + 1.5
	h.tick(thrown + 1.5 + float(h.row["home_takes"]) * 0.999)
	_ok(d.node.position.distance_to(h.throws[0].home) < 0.05, "...or as the next is thrown")
	_when[2] = 40.0
	var rests := h.rested(1)
	_ok(rests.size() == 2 and rests[0].who == "Al" and is_equal_approx(rests[0].stops, thrown + 1.0)
		and rests[0].at.is_equal_approx(Vector3(0.1, 0.02, 0.2)),
		"a camera is given what is seen at rest, never one behind a screen")
	_ok(h.rested(0).is_empty(), "...nor too many at once")
	_ok(h.sounds_in(0.0, 10.0).is_empty() and h.sounds_in(thrown + 1.01, 39.0).is_empty(), "silent before, and lying still")
	_ok(h.sounds_in(10.0, thrown).size() >= 3, "it knocks in the hand")
	var hits := h.sounds_in(thrown + 0.01, thrown + 1.0)
	_ok(hits.size() == 2 and String(hits[0]["against"]) == "cloth" and String(hits[1]["against"])
		== String(Substances.of("wood")["sound"]),
		"and is heard on the top, and on another of its own")
	var req := h.request([{"faces": PackedVector3Array()}])
	_ok((req["throws"] as Array).size() == 3 and (req["throws"][0]["hand"] as Vector3).x > 1.0
		and (req["throws"][1]["hand"] as Vector3).x < -1.0,
		"each is thrown from its thrower's side")
	_ok((req["boxes"] as Array).size() == 3, "with what lies at each place in the way")
	root.free()
