extends "res://tests/unit_ok_case.gd"

## eye_trail_unit - how long a copy takes from one drawing to the next ([EyeTrail], [ShownShots]'s trail):
##
## - the trail is where the eye was, evenly back over the seconds, as it is at that moment and never remembered;
## - after a cut it is where the shot began, and so it is at the show's start (control: with no cut told it goes back past one);
## - the shot a dissolve fades away keeps a trail of its own across the cut, and has none once it is gone;
## - the ranges of what is drawn widen by at least what the eye went, at once, and come back where it stands still.


func _init() -> void:
	var shots := ShownShots.new(PackedVector2Array([Vector2(0.0, 20.0), Vector2(20.0, 40.0)]), func(t: float) -> EyeShot:
		return _at(t if t < 20.0 else 100.0 + t * 2.0), 1.0)
	shots.fading = func(t: float) -> EyeShot: return _at(t) if t >= 20.0 and t < 22.0 else null
	var plain := shots.trail(24.0, 8.0, 9)
	_ok(plain[8].x < 20.0, "control: told of no cut, it goes back past one (%.1f)" % plain[8].x)
	shots.cuts = PackedFloat32Array([20.0])
	var even := shots.trail(10.0, 8.0, 9)
	_ok(even.size() == 9 and is_equal_approx(even[0].x, 10.0) and is_equal_approx(even[8].x, 2.0)
		and is_equal_approx(even[4].x, 6.0), "evenly back over the seconds")
	_ok(is_equal_approx(shots.trail(3.0, 8.0, 9)[8].x, 0.0), "before the show it was where it begins")
	var after := shots.trail(22.0, 8.0, 9)
	_ok(is_equal_approx(after[0].x, 144.0) and is_equal_approx(after[2].x, 140.0) and is_equal_approx(after[8].x, 140.0),
		"after a cut it was where the shot began (%s)" % [after])
	var going := shots.trail(21.0, 8.0, 9, true)
	_ok(going.size() == 9 and is_equal_approx(going[0].x, 21.0) and is_equal_approx(going[8].x, 13.0),
		"the shot fading away keeps its own (%s)" % [going])
	_ok(shots.trail(23.0, 8.0, 9, true).is_empty(), "control: gone, it has none")
	var covers := true
	for far: float in [0.02, 0.11, 0.8, 5.0, 40.0]:
		covers = covers and EyeTrail.LEAST * pow(EyeTrail.STEP, float(EyeTrail.step_for(far))) >= far * 0.9999
	_ok(covers and EyeTrail.step_for(0.0) == -1, "widened by at least as far as the eye went")
	_ranges(shots)
	quit(1 if _fails > 0 else 0)


func _ranges(shots: ShownShots) -> void:
	var root := Node3D.new()
	var holder := Node3D.new()
	var mat := ShaderMaterial.new()
	holder.set_meta("mats", [mat])
	holder.set_meta(TieredProps.HANDS, true)
	root.add_child(holder)
	var near := MeshInstance3D.new()
	near.visibility_range_end = 30.0
	var far := MeshInstance3D.new()
	far.visibility_range_begin = 20.0
	holder.add_child(near)
	holder.add_child(far)
	var trail := EyeTrail.of(root)
	trail.tick(10.0, shots)
	_ok(near.visibility_range_end >= 38.0 and far.visibility_range_begin <= 12.0 and far.visibility_range_end == 0.0
		and mat.get_shader_parameter("eye_trail") == trail.texture, "both drawings are there for as long as a copy may be fading")
	trail.tick(20.0, shots)
	trail.tick(0.0, shots)
	_ok(is_equal_approx(near.visibility_range_end, 30.0), "the eye where it began, each range is its own")
	root.free()


static func _at(x: float) -> EyeShot:
	var s := EyeShot.new()
	s.eye = Vector3(x, 0.0, 0.0)
	return s
