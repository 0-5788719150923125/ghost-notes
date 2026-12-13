extends SceneTree

## What each host of the Environment dresses ([EnvironmentRig]: the desk, the pop-up book's desk, the Dispatch desk) for a few
## Environment blocks, printed as lines a diff compares: the scene's [Environment] (its tonemap, exposure, ambient and fog), the
## shafts and beams and the air under its world (every node, its transform, its mesh and its material's parameters), every other
## light's energy and color, the host's own shares (its lamp, candles, crack, receiver) and each lit prop's light scale. Each
## block is dressed on a host of its own (`fresh`), and all of them one after another on one host (`sequence`).
##
##   godot --headless --path . --script tests/legacy/bespoke/environment_fingerprint_probe.gd --log-file dist/env_fp.log | grep '^FP' > dist/env_fp.txt

const Desk := preload("res://tests/legacy/bespoke/dispatch_kit.gd")
const FIXTURE := "res://tests/fixtures/dispatch_note.md"

## The blocks: none; moonlit with shafts and pixies and shares; candlelit fog and dust; shafts, beams, haze and snow with the lamp
## out; its own light brighter with ground fog, embers, fireflies and a heard share; beams alone with wisps and flies; daylight
## with its lamp on, shafts and a fog set aside.
const SPECS := [
	{},
	{"elements": [{"kind": "light", "preset": "moonlight", "brightness": 2.0}, {"kind": "shafts", "count": 4, "inner": 0},
		{"kind": "pixies"}], "lights": {"terminal": 0.5, "lamp": 0.5}},
	{"elements": [{"kind": "light", "preset": "candlelight"}, {"kind": "fog", "density": 0.8}, {"kind": "dust", "count": 90}]},
	{"elements": [{"kind": "shafts"}, {"kind": "beams"}, {"kind": "haze"}, {"kind": "snow"}],
		"lights": {"lamp": 0.0, "taper": 0.4}},
	{"elements": [{"kind": "light", "preset": "own", "brightness": 1.5},
		{"kind": "fog", "seed": 77, "height": 25.0, "activation": "wisps"},
		{"kind": "embers"}, {"kind": "fireflies"}], "heard": {"receiver": 0.5}},
	{"elements": [{"kind": "beams", "count": 5, "palette": "warm"}, {"kind": "wisps"}, {"kind": "flies"}]},
	{"elements": [{"kind": "light", "preset": "daylight", "lamp": "on"},
		{"kind": "shafts", "count": 2, "inner": 2, "spread": 12.0},
		{"kind": "fog", "off": true}, {"kind": "dust"}]},
]

var _ran := false


func _process(_delta: float) -> bool:
	if _ran:
		return false
	_ran = true
	var sun := _sun_seed()
	for host: Variant in ["desk:1", "desk:%d" % sun, "popup", "dispatch"]:
		for i in SPECS.size():
			var h: Dictionary = _mount(String(host))
			_dress(h, Surroundings.sanitize(SPECS[i]))
			_print("%s fresh %d" % [host, i], _fingerprint(h))
			_unmount(h)
		var h: Dictionary = _mount(String(host))
		for i in SPECS.size():
			_dress(h, Surroundings.sanitize(SPECS[i]))
			_print("%s sequence %d" % [host, i], _fingerprint(h))
		_unmount(h)
	quit(0)
	return true


## A desk's number whose look lights it through a window (its `sun` says where from), for shafts that follow it.
func _sun_seed() -> int:
	for s in range(2, 400):
		var light: Dictionary = DressedTop.of("desk", s).get("light", {})
		if light.get("sun") is Dictionary \
			and ((light["sun"] as Dictionary).get("from") is float or (light["sun"] as Dictionary).get("from") is int):
			return s
	return 2


func _mount(host: String) -> Dictionary:
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	vp.own_world_3d = true
	root.add_child(vp)
	var m: Object
	if host.begins_with("desk:"):
		var d := Format.make("desk")
		d.feed = ShowFeed.new()
		d.mount(vp)
		_dress_top(d, {}, int(host.get_slice(":", 1)))
		m = d
	elif host == "popup":
		var p := Format.make("popup")
		p.feed = ShowFeed.new()
		p.mount(vp)
		m = p
	else:
		var md: Desk = Desk.made()
		md.feed = ShowFeed.new()
		md.format.mount(vp)
		(md.script() as ScriptPart).load_note(FileAccess.get_file_as_string(FIXTURE), {"seed": 3})
		m = md
	return {"host": host, "vp": vp, "m": m}


func _dress(h: Dictionary, spec: Dictionary) -> void:
	var m: Variant = h["m"]
	if m is Desk:
		(m as Desk).dress(spec)
	else:
		_dress_top(m as Format, spec, 1 if String(h["host"]) == "popup" else int(String(h["host"]).get_slice(":", 1)))


## Format [param f]'s top dressed with nothing chosen on it, in Environment [param spec], as number [param number].
static func _dress_top(f: Format, spec: Dictionary, number: int) -> void:
	(f.part_by("top") as TopPart)._dress({}, Surroundings.sanitize(spec), number)


func _unmount(h: Dictionary) -> void:
	var vp: SubViewport = h["vp"]
	var m: Node = (h["m"] as Desk).format if h["m"] is Desk else h["m"]
	if m.get_parent() != null:
		m.get_parent().remove_child(m)
	m.free()
	vp.queue_free()


func _print(head: String, lines: PackedStringArray) -> void:
	for l in lines:
		print("FP %s | %s" % [head, l])


func _fingerprint(h: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var m: Variant = h["m"]
	var f: Format = (m as Desk).format if m is Desk else m
	var env := f.world_env
	var w3 := f.world_root
	for k: Variant in ["background_color", "tonemap_mode", "tonemap_exposure", "tonemap_white", "ambient_light_color",
		"ambient_light_energy",
			"fog_enabled", "fog_density", "volumetric_fog_enabled", "volumetric_fog_density", "volumetric_fog_albedo",
			"volumetric_fog_length", "volumetric_fog_emission", "volumetric_fog_anisotropy", "glow_enabled"]:
		out.append("env %s = %s" % [k, _v(env.get(k))])
	out.append("env base exposure = %s" % _v(env.get_meta(Tonemaps.BASE_META, -1.0)))
	# the shafts and beams, then the air, wherever under the world they were put
	var roots := _env_roots(w3)
	for kind: Variant in ["Rays", "Beams", "Air"]:
		var found := 0
		for n: Variant in roots:
			if String(roots[n]) == kind:
				found += 1
				_tree(n, 0, out, "%s %d" % [kind, found])
		out.append("%s count = %d" % [kind, found])
	# every light outside them, in the order the world holds them
	var lights: Array = []
	_lights(w3, lights, roots)
	for i in lights.size():
		var l: Light3D = lights[i]
		out.append("light %d %s vis=%s energy=%s color=%s" % [i, l.get_class(), l.visible, _v(l.light_energy), _v(l.light_color)])
	if m is Desk:
		var md: Desk = m
		out.append("dispatch lamp share = %s crack = %s/%s vis=%s candles = %s vis=%s receiver = %s"
			% [_v(md.own_lights().lamp_share()), _v(md.own_lights()._strong[1]),
			_v(md.crack.light_energy), md.crack.visible, _v(md.candles.light_energy), md.candles.visible,
			_v((md.synth() as SynthPart).synth.share("receiver") if (md.synth() as SynthPart).synth != null else -1.0)])
		var keys: Array = md.top.rigs.keys()
		keys.sort()
		for k: Variant in keys:
			out.append("rig %s light scale = %s" % [k, _v((md.top.rigs[k] as PropRig).get("_light_scale"))])
	else:
		out.append("candle shares = %s" % _v((f.part_by("set") as SetPart)._flames.shares))
	return out


## The shafts', beams' and air's roots under [param w3], not on their way out, each -> what it is: a root of shafts or beams by
## its `levels` ([method Surroundings.rays]), the air's by its name or, renamed beside one on its way out, by holding only what
## the air builds.
func _env_roots(w3: Node) -> Dictionary:
	var out := {}
	for c in w3.get_children():
		if c.is_queued_for_deletion():
			continue
		if c.has_meta("levels"):
			out[c] = "Rays" if c.has_meta("shafts") else "Beams"
		elif String(c.name) == "Air" or (String(c.name).begins_with("@Node3D@") and c.get_child_count() > 0
				and c.get_children().all(func(k: Node) -> bool: return k is FogVolume or k is MultiMeshInstance3D or k is OmniLight3D)):
			out[c] = "Air"
	return out


func _lights(n: Node, out: Array, skip: Dictionary) -> void:
	for c in n.get_children():
		if c.is_queued_for_deletion() or skip.has(c):
			continue
		if c is Light3D:
			out.append(c)
		_lights(c, out, skip)


func _tree(n: Node, depth: int, out: PackedStringArray, head: String) -> void:
	var name := String(n.name)
	var line := "%s %s%s %s" \
		% [head, "  ".repeat(depth), n.get_class(), head.get_slice(" ", 0) if depth == 0
		else ("@" if name.begins_with("@") else name)]
	if n is Node3D:
		line += " xf=%s vis=%s" % [_v((n as Node3D).transform), (n as Node3D).visible]
	if n is GeometryInstance3D:
		var gi := n as GeometryInstance3D
		line += " aabb=%s mat=%s" % [_v(gi.custom_aabb), _mat(gi.material_override)]
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mesh := (n as MeshInstance3D).mesh
		line += " mesh=%s %s" % [mesh.get_class(), _v(mesh.get_aabb())]
	if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		var mm := (n as MultiMeshInstance3D).multimesh
		line += " mm=%d/%d buf=%d mesh=%s" % [mm.instance_count, mm.visible_instance_count, hash(mm.buffer),
			_v(mm.mesh.get_aabb()) if mm.mesh != null else "-"]
	if n is FogVolume:
		var fv := n as FogVolume
		line += " fog size=%s shape=%d mat=%s" % [_v(fv.size), fv.shape, _mat(fv.material)]
	if n is Light3D:
		line += " light energy=%s color=%s" % [_v((n as Light3D).light_energy), _v((n as Light3D).light_color)]
	var metas := PackedStringArray()
	for k in n.get_meta_list():
		if String(k) == "levels":
			var lv: Dictionary = n.get_meta(k)
			var ks: Array = lv.keys()
			ks.sort()
			metas.append("levels=%s" % [ks.map(func(key: Variant) -> String: return "%s:%s" % [key, _v(float((lv[key] as Dictionary)["strength"]))])])
	if not metas.is_empty():
		line += " " + " ".join(metas)
	out.append(line)
	for c in n.get_children():
		if not c.is_queued_for_deletion():
			_tree(c, depth + 1, out, head)


func _mat(m: Material) -> String:
	if m == null:
		return "-"
	if m is ShaderMaterial:
		var sm := m as ShaderMaterial
		var parts := PackedStringArray(["shader:%d" % (sm.shader.code.hash() if sm.shader != null else 0)])
		if sm.shader != null:
			for u: Variant in sm.shader.get_shader_uniform_list():
				var un := String((u as Dictionary)["name"])
				parts.append("%s=%s" % [un, _v(sm.get_shader_parameter(un))])
		return "{%s}" % ", ".join(parts)
	return m.get_class()


## A value in words, its floats to five places.
func _v(x: Variant) -> String:
	if x is float:
		return "%.5f" % x
	if x is Vector2 or x is Vector3 or x is Vector4 or x is Color or x is Quaternion:
		var parts := PackedStringArray()
		var n := 4 if (x is Color or x is Vector4 or x is Quaternion) else (3 if x is Vector3 else 2)
		for i in n:
			parts.append("%.5f" % float(x[i]))
		return "(%s)" % ", ".join(parts)
	if x is Transform3D:
		var t: Transform3D = x
		return "[%s %s %s %s]" % [_v(t.basis.x), _v(t.basis.y), _v(t.basis.z), _v(t.origin)]
	if x is AABB:
		return "[%s %s]" % [_v((x as AABB).position), _v((x as AABB).size)]
	if x is Array or x is PackedFloat32Array or x is PackedVector3Array or x is PackedColorArray:
		var parts := PackedStringArray()
		for e: Variant in x:
			parts.append(_v(e))
		return "[%s]" % ", ".join(parts)
	if x is Dictionary:
		var ks: Array = (x as Dictionary).keys()
		ks.sort()
		return "{%s}" % ", ".join(ks.map(func(k: Variant) -> String: return "%s: %s" % [k, _v((x as Dictionary)[k])]))
	if x is Texture2D:
		return "tex %s" % _v(Vector2((x as Texture2D).get_size()))
	if x is Object:
		return (x as Object).get_class() if x != null else "null"
	return str(x)
