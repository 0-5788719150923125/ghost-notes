extends "res://tests/unit_ok_case.gd"

## The suns down a ribbon's coil ([AxisSuns], [method Ribbon.hollows]): on the line it goes round, unevenly apart whatever its
## loops do, clear of the band, the same each time and others for another `draw`; none where none is written or nothing loops (the
## controls); each lighting its ground as its `light` says; and no eye looks through one.

const LONG := {"width": 200, "ahead": [{"length": 3000, "bend": 350, "aside": 600}, {"length": 3000, "bend": 350, "aside": 600},
	{"length": 3000, "bend": 350, "aside": 600}, {"length": 3000, "bend": 350, "aside": 600},
		{"length": 3000, "bend": 350, "aside": 600},
	{"length": 3000, "bend": 350, "aside": 600}, {"length": 3000, "bend": 350, "aside": 600},
		{"length": 3000, "bend": 350, "aside": 600}]}
const COIL := {"width": 200, "ahead": [{"length": 3000, "bend": 350, "aside": 500}, {"length": 1500, "bend": 20},
	{"length": 4000, "bend": 350, "aside": 700}], "behind": [{"length": 2600, "bend": 200, "aside": 500}]}


func _init() -> void:
	_placed()
	var one := {"width": 200, "ahead": [{"length": 3000, "bend": 350, "aside": 500}], "suns": {"light": 0.5}}
	var r := Ribbon.of(one)
	_ok(r.hung_suns.size() == 1 and Ribbon.of(COIL).hollows().size() == 2,
		"a coil's hollows are its whole loops', no half turn's")
	var mid: Vector3 = r.hung_suns[0][0]
	var off: float = r.hung_suns[0][2]
	var near := INF
	var far := 0.0
	for i in 21:
		var f := r.frame(lerpf(300.0, 2700.0, i / 20.0))
		# (across the coil: along it the band goes aside, and the sun stays)
		var to := (mid - f.origin) * Vector3(0.0, 1.0, 1.0)
		near = minf(near, to.length())
		far = maxf(far, to.length())
	_ok(near > off * 0.85 and far < off * 1.15, "it hangs in the middle of its loop (%.2f to %.2f m, %.2f)" % [near, far, off])
	var suns := AxisSuns.built(r)
	_ok(suns.get_child_count() == 1, "each is stood")
	var light := suns.get_child(0).get_node("Light") as OmniLight3D
	_ok(absf(light.light_energy / off - 0.5 * SkyLook.SUN) < 0.001 and light.omni_range > off * 1.5,
		"its light at its ground is what it says")
	_ok(suns.get_child(0).is_in_group(AxisSuns.GROUP) and float(suns.get_child(0).get_meta("radius")) > 0.1, "it can be found")
	suns.free()
	_ok(r.in_way([], mid + Vector3(3, 0, 0), mid - Vector3(3, 0, 0), 0.1), "no eye looks through one")
	_ok(not r.in_way([], mid + Vector3(0, -3, -3), mid + Vector3(0, -3, 3), 0.1), "THE CONTROL: past one it may")
	_ok(Ribbon.of(COIL).hung_suns.is_empty(), "THE CONTROL: none written, none hung")
	_ok(Ribbon.of({"ahead": [{"length": 3000, "bend": 90}], "suns": {}}).hung_suns.is_empty(), "nothing loops, none hung")
	quit(0 if _fails == 0 else 1)


func _placed() -> void:
	var many := LONG.duplicate(true)
	many["suns"] = {"apart": 900, "draw": 3}
	var r := Ribbon.of(many)
	var loops := r.hollows()
	var gaps := PackedFloat32Array()
	var on_loop := 0
	for i in r.hung_suns.size():
		var at: Vector3 = r.hung_suns[i][0]
		if i > 0:
			gaps.append(at.distance_to(r.hung_suns[i - 1][0] as Vector3))
		var near := INF
		for h: Array in loops:
			near = minf(near, at.distance_to(h[0] as Vector3))
		on_loop += int(near < 0.5)
		_ok(r._clear_at(at) > float(r.hung_suns[i][1]) * 1.4, "sun %d is clear of the band" % i)
	var sorted := gaps.duplicate()
	sorted.sort()
	_ok(gaps.size() >= 3 and sorted[sorted.size() - 1] > sorted[0] * 1.5, "they are unevenly apart (%s m)" % [gaps])
	_ok(on_loop < r.hung_suns.size() and r.hung_suns.size() < loops.size(),
		"fewer than the loops, and not in their middles (%d of %d, %d loops)"
		% [on_loop, r.hung_suns.size(), loops.size()])
	_ok(str(Ribbon.of(many).hung_suns) == str(r.hung_suns), "the same each time")
	many["suns"]["draw"] = 4
	_ok(str(Ribbon.of(many).hung_suns) != str(r.hung_suns), "THE CONTROL: another draw, other places")
