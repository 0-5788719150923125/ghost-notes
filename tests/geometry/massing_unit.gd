extends "res://tests/unit_ok_case.gd"

## How a building is put together out of blocks (src/geometry/massing.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=massing_unit`)
##
## - every building stands within the size it was given, on the ground, each block on something; the variants run from the fewest
##   storeys to the most, and no two seeds make one building.
## - told `twins` alone, what stands on the lowest block is alike on both sides. CONTROL: told `pair` alone it is not.
## - made of the thing's own materials; a thing with no walls is left as it was.

const SIZE := Vector3(10.0, 9.0, 12.0)
const MATS := {"wall": {}, "roof": {}, "trim": {}, "window": {}, "door": {}}


func _init() -> void:
	var thing := {"name": "house", "parts": [{"shape": "box"}]}
	var out := 0
	var floating := 0
	var shapes := {}
	var heights := PackedFloat32Array()
	for s in 60:
		var made := Massing.of(thing, MATS, SIZE, {}, float(s % 6) / 5.0, s)
		var walls := _walls(made)
		var top := 0.0
		for b in walls:
			top = maxf(top, b.end.y)
			if absf(b.position.x) > 5.01 or b.end.x > 5.01 or b.position.z < -6.01 or b.end.z > 6.01:
				out += 1
			var held := b.position.y < 0.01
			for c in walls:
				held = held \
					or (absf(c.end.y - b.position.y) < 0.01
					and c.grow(0.01).encloses(AABB(b.position, Vector3(b.size.x, 0.001, b.size.z))))
			floating += 0 if held else 1
		heights.append(top)
		shapes[JSON.stringify(made["parts"])] = true
	_ok(out == 0, "no block past the size given (%d)" % out)
	_ok(floating == 0, "each stands on the ground or wholly on another (%d do not)" % floating)
	_ok(shapes.size() == 60, "sixty seeds, sixty buildings (%d)" % shapes.size())
	var low := 0.0
	var high := 0.0
	for s in 60:
		low += heights[s] if s % 6 == 0 else 0.0
		high += heights[s] if s % 6 == 5 else 0.0
	_ok(high > low * 2.5, "the last variant stands far over the first (%.1f against %.1f)" % [high / 10.0, low / 10.0])
	var none := {"plain": 0.0, "back": 0.0, "pair": 0.0, "twins": 0.0, "corner": 0.0, "row": 0.0, "wings": 0.0}
	_ok(_alike(none.merged({"twins": 1.0}, true)) == 12, "twins are alike")
	_ok(_alike(none.merged({"pair": 1.0}, true)) < 4, "CONTROL: a pair is not")
	_ok(Massing.of(thing, {"iron": {}}, SIZE, {}, 1.0, 1) == thing, "a thing with no walls stays as it was")
	print("massing_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## How many of twelve buildings told [param told] have the two blocks on their lowest one the same size.
func _alike(told: Dictionary) -> int:
	var n := 0
	for s in 40:
		var walls := _walls(Massing.of({"parts": []}, MATS, SIZE, told, 1.0, s))
		if walls.size() < 3 or walls[1].position.y < 0.01:
			continue
		var on := walls.filter(func(b: AABB) -> bool: return absf(b.position.y - walls[0].end.y) < 0.01)
		if on.size() == 2 and (on[0] as AABB).size.is_equal_approx((on[1] as AABB).size):
			n += 1
		if s >= 39 or n >= 12:
			break
	return n


func _walls(thing: Dictionary) -> Array[AABB]:
	var out: Array[AABB] = []
	for p: Dictionary in thing["parts"]:
		if String(p["material"]) == "wall" and String(p["shape"]) == "box":
			var at := Vector3(p["at"][0], p["at"][1], p["at"][2])
			var size := Vector3(p["size"][0], p["size"][1], p["size"][2])
			out.append(AABB(at - Vector3(size.x * 0.5, 0.0, size.z * 0.5), size))
	return out
