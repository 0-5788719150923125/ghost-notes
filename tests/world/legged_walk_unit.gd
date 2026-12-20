extends "res://tests/unit_ok_case.gd"

## A walk on legs (src/world/legged_walk.gd): a unit of tests/world/world_units_check.gd (`-- --only=legged_walk_unit`)
##
## - A foot on the ground stays where it is while the body goes on over it (control: one lifted does not).
## - With `strays` no step is like the last, each foot still held while it stands, and the walk comes round with no seam.
## - Each leg keeps its length, thigh and shin, whatever its foot does, and the shin ends at its foot.
## - Some feet stand at every moment, on either side.
## - A thing with no legs told has no walk; what is of a leg is its bones', and what is of the body the body's.


func _init() -> void:
	const STRIDE := 12.0
	var goes := STRIDE / LeggedWalk.STANDS
	var slid := 0.0
	var moved := 0.0
	for n in 100:
		var at := float(n) / 100.0
		var here := LeggedWalk.step_at(0.0, at, STRIDE, 5.0) + Vector3(0.0, 0.0, goes * at)
		var first := LeggedWalk.step_at(0.0, 0.0, STRIDE, 5.0)
		if at < LeggedWalk.STANDS:
			slid = maxf(slid, here.distance_to(first))
		else:
			moved = maxf(moved, here.distance_to(first))
	_ok(slid < 0.001, "a foot set down stays there: %.4f" % slid)
	_ok(moved > 5.0, "CONTROL: one lifted goes on: %.1f" % moved)
	var rest: Array[PackedVector3Array] = []
	for side: float in [-1.0, 1.0]:
		for k in 4:
			rest.append(PackedVector3Array([Vector3(7.0 * side, 20.0, 9.0 - k * 6.0), Vector3(14.0 * side, 30.0, 12.0 - k * 8.0),
				Vector3(18.0 * side, 0.0, 18.0 - k * 12.0)]))
	var off := 0.0
	var least := 8
	for n in 48:
		var at := float(n) / 48.0
		var bones := LeggedWalk.bones_at(rest, at, STRIDE, 5.0, 0.5)
		var stands := 0
		for k in 8:
			var knee := bones[1 + k * 2] * rest[k][1]
			off = maxf(off, knee.distance_to(bones[2 + k * 2] * rest[k][1]))
			off = maxf(off,
				(bones[2 + k * 2] * rest[k][2]).distance_to(rest[k][2]
				+ LeggedWalk.step_at(LeggedWalk.phase_of(k, 4), at, STRIDE, 5.0)))
			off = maxf(off, (bones[0] * rest[k][0]).distance_to(bones[1 + k * 2] * rest[k][0]))
			stands += 1 if fposmod(at + LeggedWalk.phase_of(k, 4), 1.0) < LeggedWalk.STANDS else 0
		least = mini(least, stands)
	_ok(off < 0.05, "its joints hold together at every moment: %.4f" % off)
	_ok(least >= 3, "never fewer than three feet down: %d" % least)
	# a walk whose steps are unlike each other: a foot still stays where it is set down, and it comes round with no seam
	var held := 0.0
	var unlike := 0.0
	for k in 8:
		var ph := LeggedWalk.phase_of(k, 4)
		for n in LeggedWalk.ROUNDS:
			var at := float(n) + 1.0 - ph + 0.01
			var a0 := LeggedWalk.stray_at(k, ph, at, 2.0)
			held = maxf(held, a0.distance_to(LeggedWalk.stray_at(k, ph, at + LeggedWalk.STANDS - 0.02, 2.0)))
			unlike = maxf(unlike, a0.distance_to(LeggedWalk.stray_at(k, ph, at + 1.0, 2.0)))
	_ok(held < 1e-4 and unlike > 0.5, "each step its own, held while the foot stands: %.5f, %.2f" % [held, unlike])
	var ends := LeggedWalk.bones_at(rest, 0.0, STRIDE, 5.0, 0.5, 0.12)
	var comes := LeggedWalk.bones_at(rest, float(LeggedWalk.ROUNDS), STRIDE, 5.0, 0.5, 0.12)
	var seam := 0.0
	for b in ends.size():
		seam = maxf(seam, (ends[b] * Vector3(5, 20, 5)).distance_to(comes[b] * Vector3(5, 20, 5)))
	_ok(seam < 0.01, "its last step leads into its first: %.5f" % seam)
	var faces := {"verts": PackedVector3Array([Vector3(16, 12, 15), Vector3(17, 12, 15), Vector3(16, 13, 15), Vector3(0, 20, 0),
		Vector3(1, 20, 0), Vector3(0, 21, 0)]),
			"normals": PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP,
		Vector3.UP]), "colors": PackedColorArray([Color.RED, Color.RED, Color.RED, Color.RED, Color.RED, Color.RED]),
		"parts": PackedFloat32Array([0, 0, 0, 0, 0, 0])}
	_ok(LeggedWalk.of(faces, null, 1.0, Vector3.ZERO) == null, "no legs told, no walk")
	var walk := LeggedWalk.of(faces,
		{"stride": 12.0, "thick": 3.0, "each": [{"hip": [7, 20, 9], "knee": [14, 30, 12], "foot": [18, 0, 18]}]},
		1.0, Vector3.ZERO)
	var bone: PackedFloat32Array = walk.surface[1][Mesh.ARRAY_CUSTOM1]
	_ok(bone[0] == 2.0 and bone[12] == 0.0, "a shin's face is the shin's, the body's the body's")
	# a machine of two balls, each on a leg of its own, made of few faces: none from one to the other
	var ball := SphereMesh.new()
	ball.radius = 2.0
	ball.height = 4.0
	var a := ball.get_mesh_arrays()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var parts := PackedFloat32Array()
	for side: float in [-1.0, 1.0]:
		for i: int in a[Mesh.ARRAY_INDEX]:
			verts.append((a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i] + Vector3(side * 10.0, 5.0, 0.0))
			normals.append((a[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i])
			colors.append(Color.RED)
			parts.append(0.0)
	var two := LeggedWalk.of({"verts": verts, "normals": normals, "colors": colors, "parts": parts},
		{"thick": 3.0, "each": [{"hip": [-10, 10, 0], "knee": [-10, 5, 0], "foot": [-10, 0, 0]},
		{"hip": [10, 10, 0], "knee": [10, 5, 0], "foot": [10, 0, 0]}]}, 1.0, Vector3.ZERO)
	for on: bool in [true, false]:
		two.rigid = on
		var less := two.fewer(300).surface_get_arrays(0)
		var idx: PackedInt32Array = less[Mesh.ARRAY_INDEX]
		var across := 0
		for t in range(0, idx.size(), 3):
			var of: PackedFloat32Array = less[Mesh.ARRAY_CUSTOM1]
			across += 1 if of[idx[t] * 4] != of[idx[t + 1] * 4] or of[idx[t] * 4] != of[idx[t + 2] * 4] else 0
		if on:
			_ok(across == 0 and idx.size() < (two.surface[1][Mesh.ARRAY_INDEX] as PackedInt32Array).size(),
				"made of fewer faces, each still one bone's: %d" % (idx.size() / 3))
		else:
			_ok(across > 0, "CONTROL: made fewer all together, some are of two: %d" % across)
	quit(1 if _fails > 0 else 0)
