extends Node

## What one frame of the `caustics` layer (src/layers/caustics.gd) costs by its stages, and how fast its waves run: what decides
## how fine its grid can be. A probe, for looking: it times the machine.
##
##   tests/run_boot_probe.sh tests/scene/caustics_cost_probe.gd 240 [how many seeds] [a declared scene's name, tidepool]

const Caustics := preload("res://src/layers/caustics.gd")
const REPS := 8


func _ready() -> void:
	FrameForge._sync_known = true
	FrameForge._sync = true
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[0]) if args.size() > 0 else 6
	var name := String(args[1]) if args.size() > 1 else "tidepool"
	for s in seeds:
		var scene := GhostScene.declared(name)
		scene.size = Vector2(1920, 1080)
		scene.init_with_seed(3000 + s, "drift")
		for l: Layer.Base in scene.layers:
			if l is Caustics:
				_time(l as Caustics, 3000 + s)
		scene.free()
	get_tree().quit()


func _time(l: Caustics, seed_value: int) -> void:
	for i in l._heights.size():
		l._heights[i] = l._most[i] * 0.6            # a middling loudness: a wave that is down is not worked out
	var b := l._bent
	var now := l._now()
	b.run({"now": now})                             # the mesh, made once
	var spent := PackedFloat64Array([0.0, 0.0, 0.0, 0.0])
	for _r in REPS:
		var cols := PackedColorArray()
		cols.resize(b.across * b.down + (b.across - 1) * (b.down - 1))
		var at := PackedInt64Array([Time.get_ticks_usec()])
		b.ripple(now)
		at.append(Time.get_ticks_usec())
		var thrown := b.cast_light()
		at.append(Time.get_ticks_usec())
		b.spread()
		at.append(Time.get_ticks_usec())
		b.shade(now, float(b.wet) / maxf(0.0001, thrown), cols)
		b._middles(cols)
		at.append(Time.get_ticks_usec())
		for k in 4:
			spent[k] += float(at[k + 1] - at[k]) / 1000.0 / REPS
	var n := b.waves.count()
	var quick := INF
	var slow := 0.0
	for i in n:
		var period := TAU / maxf(0.0001, b.waves._om[i])
		quick = minf(quick, period)
		slow = maxf(slow, period)
	print("caustics_cost: seed %d, %2d waves on %dx%d, %.1f px a node: %.1f ms (surface %.1f, light %.1f, soften %.1f, shade %.1f), waves of %.2f to %.2f s"
		% [seed_value, n, b.across, b.down, now.cell, spent[0] + spent[1] + spent[2] + spent[3], spent[0], spent[1], spent[2],
			spent[3], quick, slow])
