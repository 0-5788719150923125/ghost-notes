extends "res://tests/unit_ok_case.gd"

## filed_unit - flat things kept in a hollow one ([Filed]), with no tree, on a crate with posts in its corners and on toast in a
## rack:
##
## - the room in a crate is inside its walls and clear of its posts (the control: its bounds less a wall are not), and a thing
##   open on a side, or solid, has none; a box's lid is open below;
## - things on edge stand on the floor inside the room, a pitch apart, in files side by side; loose ones never touch the ones
##   beside them (the control: turned as far as they could be, they would), the last lean back;
## - things in piles lie inside their plots, none lower than the one under it, every one of them laid; the piles uneven (the
##   control: squared, they are the same height) and lower where the room is (the control: at their own pitch they would pass its
##   rim);
## - the same from the same seed.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=filed_unit`)

const TOAST := Vector2(0.1, 0.1)
const THICK := 0.012


func _init() -> void:
	var wood := {"wood": {"kind": "wood", "color": "#a08060"}}
	var walls := {"shape": "extrude", "outline": "rect", "size": [40, 30], "height": 20, "wall": 1, "material": "wood"}
	var posts: Array = [walls]
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			posts.append({"shape": "box", "size": [4, 20, 4], "at": [17 * x, 0, 12 * z], "material": "wood"})
	var crate := _built(posts, wood)
	var room := Filed.room_in(crate)
	var bounds := (crate["size"] as AABB).grow(-0.01)
	_ok(room.has_volume() and room.end.z <= 0.101 and room.position.z >= -0.101 and absf(room.position.y - 0.01) < 0.001
		and bounds.end.z > 0.13,
		"the room in a crate is clear of its posts (%s; control, its bounds less a wall: %s)" % [room, bounds])
	_ok(not Filed.room_in(_built([{"shape": "box", "size": [10, 10, 10], "material": "wood"}], wood)).has_volume()
		and not Filed.room_in(_built([{"shape": "box", "size": [20, 1, 20], "material": "wood"},
			{"shape": "box", "size": [1, 10, 20], "at": [-9, 1, 0], "material": "wood"}], wood)).has_volume(),
		"a solid thing has no room, nor one open on a side")
	var lid := PropMakes.to_build("res://data/props/box_lid.prop.json", {"wide": 20, "deep": 30})
	_ok(not Filed.room_in(Props.build(lid["thing"], lid["materials"], 0)).has_volume(),
		"a box's lid holds nothing: it is open below")
	var rack := AABB(Vector3(-0.12, 0.02, -0.2), Vector3(0.24, 0.1, 0.4))
	var stand := Basis(Vector3.RIGHT, PI * 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var toast := Filed.on_edge(rack, TOAST, THICK, 12, 0.03, stand, rng, 2)
	var apart := true
	for i in range(2, 12):
		apart = apart and absf(((toast[i - 2] as Transform3D).origin - (toast[i] as Transform3D).origin).length() - 0.03) < 1e-5
	_ok(apart and toast.all(func(t: Transform3D) -> bool: return is_equal_approx(t.origin.y, 0.07) and rack.has_point(t.origin)) and (toast[0] as Transform3D).origin.x < 0.0 and (toast[1] as Transform3D).origin.x > 0.0,
		"toast stands on the rack's floor a pitch apart, in two files")
	var loose := Filed.on_edge(rack, TOAST, THICK, 24, 0.014, stand, rng, 1, 0.0, 1.0, 4, 0.3)
	var most := 0.0
	for i in 20:
		most = maxf(most, absf(asin(clampf((loose[i] as Transform3D).basis.x.z, -1.0, 1.0))) * TOAST.x * 0.5)
	var last: Transform3D = loose[23]
	_ok(most > 0.0 and most < 0.014 - THICK and absf(last.basis.z.angle_to(Vector3.DOWN) - 0.3) < 0.02
		and (loose[19] as Transform3D).basis.z.angle_to(Vector3.DOWN) < 0.01,
		"loose, no side reaches the one beside it (%.5f of %.5f free), and only the last lean back" % [most, 0.014 - THICK])
	var tiles := Vector2(0.05, 0.05)
	var piles := Filed.piled(rack, tiles, 800, 0.004, 1.0, rng)
	var squared := Filed.piled(rack, tiles, 800, 0.004, 0.0, rng)
	var laid := 0
	var kept := true
	var tallest := 0
	var lowest := 1000
	for p: Dictionary in piles:
		var things: Array = p["things"]
		laid += things.size()
		tallest = maxi(tallest, things.size())
		lowest = mini(lowest, things.size())
		for j in things.size():
			var t: Transform3D = things[j]
			kept = kept and (p["rect"] as Rect2).grow(0.0001).has_point(Vector2(t.origin.x, t.origin.z)) and t.origin.y \
				< rack.end.y and (j == 0 or t.origin.y > (things[j - 1] as Transform3D).origin.y)
	_ok(laid == 800 and kept and tallest * 0.004 > rack.size.y and tallest > lowest, "800 tiles lie in uneven piles (%d to %d) inside the room (control: the tallest at their own pitch, %.2f m, would pass its rim)" % [lowest, tallest, tallest * 0.004])
	_ok(((squared[0] as Dictionary)["things"] as Array).size() - ((squared[-1] as Dictionary)["things"] as Array).size() <= 1,
		"control: squared, the piles are one height")
	rng.seed = 9
	var a := Filed.piled(rack, tiles, 50, 0.004, 1.0, rng)
	rng.seed = 9
	_ok(str(a) == str(Filed.piled(rack, tiles, 50, 0.004, 1.0, rng)), "the same from the same seed")
	print("filed_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


static func _built(parts: Array, materials: Dictionary) -> Dictionary:
	var safe := Props.sanitize({"things": [{"name": "a thing", "parts": parts}], "materials": materials}, [])
	return Props.build((safe["things"] as Array)[0], safe["materials"], 1)
