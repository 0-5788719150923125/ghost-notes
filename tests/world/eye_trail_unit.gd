extends "res://tests/unit_ok_case.gd"

## eye_trail_unit - how long a copy takes from one drawing to the next ([EyeTrail], [ShownShots]'s trail):
##
## - the trail is where the eye was, evenly back over the seconds, as it is at that moment and never remembered;
## - after a cut it is where the shot began, and so it is at the show's start (control: with no cut told it goes back past one);
## - the shot a dissolve fades away keeps a trail of its own across the cut, and has none once it is gone;
## - the ranges of what is drawn widen by at least what the eye went, at once, and come back where it stands still;
## - at a lighter level every range is drawn in, a node's and its shader's alike, and what is seen large hardly at all.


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
	# (a cut that no float half as fine holds: 148.995 is kept as a hair less)
	var fine := 148.995
	var odd := ShownShots.new(PackedVector2Array([Vector2(0.0, 200.0)]), func(t: float) -> EyeShot:
		return _at(0.0 if t < fine else 500.0), 1.0)
	odd.cuts = PackedFloat32Array([fine])
	_ok(odd.cuts[0] < fine, "control: the cut is kept a hair before itself")
	_ok(is_equal_approx(odd.trail(151.0, 8.0, 9)[8].x, 500.0), "...and its shot's trail never reaches back over it")
	var going := shots.trail(21.0, 8.0, 9, true)
	_ok(going.size() == 9 and is_equal_approx(going[0].x, 21.0) and is_equal_approx(going[8].x, 13.0),
		"the shot fading away keeps its own (%s)" % [going])
	_ok(shots.trail(23.0, 8.0, 9, true).is_empty(), "control: gone, it has none")
	var covers := true
	for far: float in [0.02, 0.11, 0.8, 5.0, 40.0]:
		covers = covers and EyeTrail.LEAST * pow(EyeTrail.STEP, float(EyeTrail.step_for(far))) >= far * 0.9999
	_ok(covers and EyeTrail.step_for(0.0) == -1, "widened by at least as far as the eye went")
	_ranges(shots)
	_eased()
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
	# (one of a heap, that hands over in two seconds: the eye goes a meter a second)
	var heap := Node3D.new()
	heap.set_meta("mats", [])
	heap.set_meta(TieredProps.HANDS, true)
	heap.set_meta(TieredProps.STEPS, 2)
	root.add_child(heap)
	var quick := MeshInstance3D.new()
	quick.visibility_range_end = 30.0
	heap.add_child(quick)
	var trail := EyeTrail.of(root)
	trail.tick(10.0, shots)
	_ok(quick.visibility_range_end >= 32.0 and quick.visibility_range_end < 34.0,
		"what hands over in two seconds is there for no longer (%.1f)" % quick.visibility_range_end)
	_ok(near.visibility_range_end >= 38.0 and far.visibility_range_begin <= 12.0 and far.visibility_range_end == 0.0
		and mat.get_shader_parameter("eye_trail") == trail.texture, "both drawings are there for as long as a copy may be fading")
	trail.tick(20.0, shots)
	trail.tick(0.0, shots)
	_ok(is_equal_approx(near.visibility_range_end, 30.0), "the eye where it began, each range is its own")
	root.free()


# A lighter level draws every range in, the node's and its shader's by one share, and gives it back.
func _eased() -> void:
	var tiers := {"draws": [{"draw": "whole", "until": 0.03}, {"draw": "plain", "until": 0.01}], "kept": 0.2,
		"eased": [{"whole": 0.5, "plain": 0.8, "shape": 1.0}]}
	var large := {"draws": [{"draw": "whole", "until": 0.18}, {"draw": "plain", "until": 0.01}], "kept": 0.2,
		"eased": tiers["eased"]}
	var eases := WorldTiers.eases(tiers)
	_ok(is_equal_approx(eases[0][0], 0.5) and is_equal_approx(eases[0][1], 0.8), "a drawing reaches its level's share (%s)"
		% [eases])
	_ok(is_equal_approx(WorldTiers.eases(large)[0][0], 0.9), "...but what is seen large is as it was made")
	_ok(WorldTiers.eases(tiers, 100000) == eases and is_equal_approx(WorldTiers.eases(tiers, 50000000)[0][0], 0.25),
		"a crowd of millions of faces gives way twice over, a light one no sooner")
	var root := Node3D.new()
	var holder := Node3D.new()
	holder.set_meta(TieredProps.HANDS, true)
	holder.set_meta(TieredProps.EASES, eases)
	root.add_child(holder)
	var mats: Array[ShaderMaterial] = []
	var nodes: Array[MeshInstance3D] = []
	for i in 2:
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = "shader_type spatial;\nuniform vec4 handed;"
		mat.set_shader_parameter("handed", Vector4(0.0, 10.0, 0.1, 1.0) if i == 0 else Vector4(10.0, 30.0, 0.1, 1.0))
		var m := MeshInstance3D.new()
		m.custom_aabb = AABB(Vector3.ZERO, Vector3(2.0, 0.0, 0.0))
		m.material_override = mat
		m.visibility_range_begin = 0.0 if i == 0 else 9.0
		m.visibility_range_end = 11.0 if i == 0 else 31.0
		m.set_meta(TieredProps.DRAWING, i)
		holder.add_child(m)
		mats.append(mat)
		nodes.append(m)
	holder.set_meta("mats", mats)
	var shots := ShownShots.new(PackedVector2Array([Vector2(0.0, 20.0)]), func(_t: float) -> EyeShot: return _at(0.0), 1.0)
	var trail := EyeTrail.of(root)
	trail.tick(1.0, shots)
	_ok(is_equal_approx(nodes[0].visibility_range_end, 11.0) and WorldTiers.levels == 1, "control: at the full, each is its own")
	WorldTiers.eased = 1
	trail.tick(1.0, shots)
	var a: Vector4 = mats[0].get_shader_parameter("handed")
	var b: Vector4 = mats[1].get_shader_parameter("handed")
	_ok(is_equal_approx(a.y, 5.0) and is_equal_approx(a.y, b.x) and is_equal_approx(b.y, 24.0),
		"a copy is still handed over at one distance, nearer (%s, %s)" % [a, b])
	_ok(is_equal_approx(nodes[0].visibility_range_end, 6.0) and is_equal_approx(nodes[1].visibility_range_begin, 4.0)
		and is_equal_approx(nodes[1].visibility_range_end, 25.0), "...and the nodes are there for it (%.1f, %.1f, %.1f)"
			% [nodes[0].visibility_range_end, nodes[1].visibility_range_begin, nodes[1].visibility_range_end])
	WorldTiers.eased = 0
	trail.tick(1.0, shots)
	_ok(is_equal_approx(nodes[0].visibility_range_end, 11.0) and mats[1].get_shader_parameter("handed")
		== Vector4(10.0, 30.0, 0.1, 1.0),
		"all of it again, as it was")
	root.free()


static func _at(x: float) -> EyeShot:
	var s := EyeShot.new()
	s.eye = Vector3(x, 0.0, 0.0)
	return s
