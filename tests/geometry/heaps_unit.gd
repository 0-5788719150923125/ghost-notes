extends "res://tests/unit_ok_case.gd"

## A unit of its folder's. [Heaps]: mounds as one ground. Highest at a mound's middle, nothing past its foot (the control), no
## steeper than loose stuff lies, broken by lumps where it is rough and not where it is not, and two that meet are one ground with
## no step in it.

const GRAIN := 10.0


func _init() -> void:
	_of_a_mound()
	_of_roughness()
	_of_two_that_meet()
	quit(1 if _fails > 0 else 0)


func _one(rough: float, places := PackedVector2Array([Vector2.ZERO])) -> Heaps:
	var bottoms := PackedFloat32Array()
	var sizes := PackedVector3Array()
	var yaws := PackedFloat32Array()
	for i in places.size():
		bottoms.append(100.0)
		sizes.append(Vector3(2000.0, 600.0, 2000.0))
		yaws.append(30.0 * i)
	return Heaps.of(places, bottoms, sizes, yaws, GRAIN, rough, 5)


func _of_a_mound() -> void:
	var h := _one(0.0)
	var top := h.height_at(0.0, 0.0)
	_ok(top > 100.0 + 600.0 * 0.85 and top < 100.0 + 600.0 * 1.05, "its middle stands about as high as it is tall (%.0f)" % top)
	_ok(is_nan(h.height_at(1900.0, 0.0)), "there is none of it past its foot")
	_ok(h.height_at(700.0, 0.0) < top - 200.0, "it falls away from its middle")
	var steepest := 0.0
	for i in range(-90, 91):
		for j in range(-90, 91, 6):
			var n := h.faces_at(i * 10.0, j * 10.0)
			steepest = maxf(steepest, rad_to_deg(n.angle_to(Vector3.UP)))
	_ok(steepest < 48.0, "it is no steeper than loose stuff lies (%.0f degrees)" % steepest)


func _of_roughness() -> void:
	var smooth := _bumps(_one(0.0))
	var rough := _bumps(_one(1.0))
	_ok(rough > smooth * 3.0, "a rough one is broken (%.2f) where a smooth one is not (%.2f)" % [rough, smooth])


# How far each point stands off the middle of its neighbors, on average.
func _bumps(h: Heaps) -> float:
	var sum := 0.0
	for i in range(-60, 60):
		var x := i * GRAIN
		sum += absf(h.height_at(x, 50.0) - (h.height_at(x - GRAIN * 2.0, 50.0) + h.height_at(x + GRAIN * 2.0, 50.0)) * 0.5)
	return sum / 120.0


func _of_two_that_meet() -> void:
	var h := _one(0.0, PackedVector2Array([Vector2.ZERO, Vector2(1100.0, 0.0)]))
	var step := 0.0
	for i in range(0, 1100):
		step = maxf(step, absf(h.height_at(i + 1.0, 0.0) - h.height_at(float(i), 0.0)))
	_ok(step < 2.0, "there is no step where they meet (%.2f cm a cm)" % step)
	_ok(h.height_at(550.0, 0.0) < h.height_at(0.0, 0.0), "there is a saddle between them")
