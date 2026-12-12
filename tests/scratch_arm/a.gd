extends SceneTree
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	var t := ImageTexture.create_from_image(img)
	var tex := {"tape": t, "chart": t, "spine": t, "dial": t, "GOOD": t, "BAD": t}
	var worst := 0.0
	var bads: Array = []
	var plate := 0.0
	for seed in range(1, 41):
		var s := DispatchSet.new()
		var node := s.build(PackedStringArray(["AISLE", "VAN", "COUGH", "LIGHTS"]), seed, tex)
		var t0 := Time.get_ticks_usec()
		var sat: Dictionary = s.sat
		bads.append(snappedf(float(sat["bad"]), 0.01))
		var rig: PropRig = s.rigs["monitor_arm"]
		var xf: Transform3D = sat["xf"]
		var p: Vector3 = s.bounds_xf(rig.node) * (rig.point("plate") as Vector3)
		plate = maxf(plate, p.distance_to(xf * Vector3(0, 0, -float((sat["held"]["size"] as Vector3).z) * 0.5)))
		if seed <= 3:
			print(seed, " ", sat["values"], " ", xf.origin, " foot ", sat["foot"])
		node.free()
	print("bads ", bads)
	print("plate off ", plate)
	quit()
