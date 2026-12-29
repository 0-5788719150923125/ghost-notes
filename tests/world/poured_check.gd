extends "res://tests/check_case.gd"

## poured_check - loose things poured and let settle as real bodies ([PouredBake]), run for real in a process of its own over a
## square of a few pieces:
##
## - they lie as things do that fell: every way there is, on one another, none in the air over the heap and none through its
##   floor;
## - most lie nearly flat, as a poured coin does, and some lean on others;
## - what is kept of it covers the square, seen from above, and is fewer than was poured;
## - a slab laid among them first is where it was laid, with coins on it.
##
##     timeout 120 godot --headless --path . --script tests/world/poured_check.gd

const OUT := "res://dist/check_poured"
const SIDE := 5.0


func _init() -> void:
	_run.call_deferred()


func _disc(wide: float, tall: float, sides: int) -> Dictionary:
	var m := CylinderMesh.new()
	m.top_radius = wide * 0.5
	m.bottom_radius = wide * 0.5
	m.height = tall
	m.radial_segments = sides
	m.rings = 0
	var a := m.get_mesh_arrays()
	var v := PackedVector3Array()
	for i in a[Mesh.ARRAY_INDEX] as PackedInt32Array:
		v.append((a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i])
	var tones := PackedColorArray()
	var slots := PackedByteArray()
	for i in v.size() / 3:
		tones.append(Color.GOLD)
		slots.append(0)
	return {"points": Poured.corners(v), "verts": v, "tones": tones, "slots": slots}


func _run() -> void:
	var dir := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(dir)
	var wide := SIDE + PouredBake.ROUND * 2.0
	var falls: Array = []
	for i in int(Poured.FILL * wide * wide):
		falls.append([0, 1.0])
	var slab := Transform3D(Basis.IDENTITY, Vector3(0.5, 1.0, 0.5))
	var req := {"out": dir.path_join("a.bin"), "side": SIDE, "deep": 3, "things": [_disc(1.0, 0.1, 12), _disc(1.0, 0.12, 4)],
		"squares": [{"set": [[1, 2.4, slab]], "poured": falls, "seed": 3}]}
	if FileAccess.file_exists(String(req["out"])):
		DirAccess.remove_absolute(String(req["out"]))
	Files.write_bytes(dir.path_join("a.request"), var_to_bytes(req))
	var pid := OS.create_process(OS.get_executable_path(), WorkAssembly._project_args() + PackedStringArray(["--log-file",
		dir.path_join("a.log"), "--headless", "--audio-driver", "Dummy", "--fixed-fps", str(PouredBake.TICKS), "--script",
		"res://src/world/poured_bake.gd", "--", dir.path_join("a.request")]))
	while OS.is_process_running(pid):
		await create_timer(0.05).timeout
	var f := FileAccess.open(String(req["out"]), FileAccess.READ)
	_ok(f != null, "the pour was written")
	if f == null:
		quit(1)
		return
	var sq: Dictionary = (bytes_to_var(f.get_buffer(f.get_length())) as Dictionary)["squares"][0]
	var of: PackedInt32Array = sq["of"]
	var xf: PackedFloat32Array = sq["xf"]
	var low := INF
	var high := -INF
	var flat := 0
	var leaning := 0
	var slabs := 0
	for i in of.size():
		var up := absf(xf[i * 12 + 4])
		var at := Vector3(xf[i * 12 + 9], xf[i * 12 + 10], xf[i * 12 + 11])
		low = minf(low, at.y)
		high = maxf(high, at.y)
		flat += int(up > 0.9)
		leaning += int(up < 0.8)
		if of[i] == 1:
			slabs += 1
			_ok(Vector2(at.x - 0.5, at.z - 0.5).length() < 0.001, "what was laid first is where it was laid")
	_ok(of.size() > SIDE * SIDE and of.size() < falls.size(), "%d of %d are kept" % [of.size(), falls.size()])
	_ok(high - low < 3.0, "none hang over the heap or fell through its floor: they span %.1f" % (high - low))
	_ok(flat > of.size() * 0.4 and leaning > 3, "%d lie nearly flat and %d lean" % [flat, leaning])
	_ok(slabs == 1, "the slab is seen among them")
	var ids: PackedInt32Array = sq["ids"]
	var bare := 0
	for id in ids:
		bare += int(id < 0)
	# (one whose middle is past the edge is the next square's: its picture is here, its number is not)
	_ok(ids.size() == PouredBake.PX * PouredBake.PX and bare < ids.size() * 0.3, "they cover it: %d of %d points bare"
		% [bare, ids.size()])
	print("poured_check: ", "ok" if _fails == 0 else "%d failed" % _fails)
	quit(1 if _fails > 0 else 0)
