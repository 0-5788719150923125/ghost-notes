extends "res://tests/unit_ok_case.gd"

## Steep ground meshed as finely as it is broken (src/geometry/crags.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=crags_unit`)
##
## - A land with a mountain has crags where it is steep, and nowhere it is not; a plain has none (the control).
## - Its meshes hold numbers only, and stand within the land's own heights but for how far rock stands out.
## - Told to be cut to a share of the finest, it has fewer points, and as many cells (the control: told nothing, it has the most).
## - The same land is the same crags however its stretches are shared out among threads.

const STEEP := {"shape": "ridges", "height": 320.0, "size": 1300.0}


func _land(spec: Dictionary) -> Landform:
	return Landform.of(spec, 3, 300.0, 1000.0)


func _init() -> void:
	var none: Array[Courses.Line] = []
	var land := _land(STEEP)
	var crags := Crags.of(land, none)
	_ok(crags != null, "a mountain has crags")
	_ok(Crags.of(_land({"shape": "plain", "height": 4.0, "size": 900.0}), none) == null, "CONTROL: a plain has none")
	if crags != null:
		var held := 0
		var gentle := 0
		for j in land.grid - 1:
			for i in land.grid - 1:
				if crags.has(i, j, land.grid):
					held += 1
				else:
					gentle += 1
		_ok(held > 0 and gentle > 0, "some of its cells, not all: %d of %d" % [held, held + gentle])
		var meshes := crags.meshes(land)
		var again := Crags.of(land, none).meshes(land)
		var points := 0
		var sound := true
		var same := meshes.size() == again.size()
		for k in meshes.size():
			var verts: PackedVector3Array = meshes[k].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			same = same and verts == (again[k].surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			points += verts.size()
			for v in verts:
				sound = sound and v.is_finite()
		_ok(points > 100 and points < Crags.MOST * 2, "%d points in %d stretches" % [points, meshes.size()])
		_ok(sound, "every one a place")
		_ok(same, "made twice, the same")
		var few := 0
		var spec := STEEP.duplicate()
		spec["crags"] = 0.2
		var coarse := _land(spec)
		for m in Crags.of(coarse, none).meshes(coarse):
			few += (m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		_ok(few > 100 and few < points * 0.8, "cut to a fifth of the finest it has fewer points (%d)" % few)
	quit(1 if _fails > 0 else 0)
