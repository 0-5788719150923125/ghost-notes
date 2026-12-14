extends "res://tests/probe_case.gd"

## scene_record_probe - what each scene of the roster is made of, written down to be held loosely against another run
## ([code]scripts/pose_diff.py[/code]): each row of [SceneRoster], a script or a declaration, built at each seed and played a
## thirtieth of a second at a time over a made-up track, read at each moment. Headless and read-only; it holds nothing but that
## every row was built.
##
##   tests/run_boot_probe.sh tests/scene/scene_record_probe.gd 3600 --out=dist/records/scenes/a.jsonl
##       [--scenes=eye,two_eyes] [--seeds=1,2,3] [--at=0,5,20]
##
## [code]--scenes[/code] takes a scene by its file's name, every behavior the roster gives it; one off the roster
## ([code]wallpaper[/code]) is recorded on `drift`, and only when named.
##
## A line of JSON a moment: `scene`, `behavior`, `seed`, `t`, and
##   nodes      its nodes, itself among them, by engine class and how many
##   bounds     what its canvas items drew, [left, top, right, bottom] about the middle, the frame's short side 1
##   batch      the triangles its frame's builder made ([FrameForge]) and their own bounds; none for a scene without one
##   meshes     each mesh's surfaces, each [vertices, faces]: an engine mesh in the tree, and each [Mesh3D] it holds
##   materials  each material in the tree: its shader or class, and its parameters by name
##   told       framing, lifecycle, the shapes it morphs from and to, what it hands on, whether it has finished
##   settings   what an entry may tell it, by name; `chosen`, what the seed drew for each
##   layers     its [Layer]s by key and how many; `forms`, each named class it holds and how many
##
## A frame's builder runs on this thread, every step, so no record waits on a worker and a simulation in a builder has run every
## step by the moment it is read.
##
## Left out: pixels, and how many shapes a scene draws by the canvas's own calls, which only a renderer says (a scene of flat
## shapes is its bounds, its settings and what it holds); what a named mesh's vertices are; `stage`, whose content is its
## storyboard entry's; and a morph, each scene standing as it does when nothing handed it anything.

const DT := 1.0 / 30.0
const SIZE := Vector2i(1280, 720)
## Members never walked: the show, the camera, the audio and the declaration, which are handed to a scene.
const HANDED := ["feed", "mod", "view", "last_f", "shot", "declaration", "behavior", "spec", "_f"]
## Classes a scene holds that are no form of it.
const PLUMBING := ["AudioFeatures", "ModBank", "SceneView", "ShowFeed", "ShowValue", "ScenePlay", "FrameForge", "TriBatch",
	"SimClock"]


## A show's clock and a tonal signature that moves.
class DrivenFeed:
	extends ShowFeed
	var t := 0.0

	func show_time() -> float:
		return t

	func signature() -> PackedFloat32Array:
		var sig := PackedFloat32Array()
		sig.resize(12)
		for k in 12:
			sig[k] = maxf(0.0, sin(t * 0.37 + float(k) * 0.9) * (0.5 + 0.5 * sin(t * 0.11)))
		return sig


## What a walk over a scene's members found.
class Held:
	extends RefCounted
	var seen := {}
	var forms := {}
	var meshes: Array = []
	var forges: Array[FrameForge] = []


var _feed := DrivenFeed.new()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var told := {"out": "dist/records/scenes/record.jsonl", "scenes": "", "seeds": "1,2,3", "at": "0,5,20"}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			told[a.get_slice("=", 0).trim_prefix("--")] = a.substr(a.find("=") + 1)
	FrameForge._sync_known = true
	FrameForge._sync = true
	add_child(_feed)
	var rows := _rows(String(told["scenes"]).split(",", false))
	var path := String(told["out"])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	var lines := 0
	for row: Array in rows:
		var began := Time.get_ticks_msec()
		var got := 0
		for s in String(told["seeds"]).split_floats(","):
			for line: String in await _recorded(String(row[0]), String(row[1]), int(s), String(told["at"]).split_floats(",")):
				file.store_line(line)
				got += 1
			file.flush()
		lines += got
		_ok(got > 0, "%s %s: %d moments, %.1f s" % [row[0], row[1], got, (Time.get_ticks_msec() - began) * 0.001])
	file.close()
	print("scene_record_probe: %d rows, %d lines to %s, %d FAILED" % [rows.size(), lines, path, _fails])
	get_tree().quit(1 if _fails > 0 or rows.is_empty() else 0)


## The rows to record, each [a scene's name, its behavior]: the roster's, those named in [param named], or all.
static func _rows(named: PackedStringArray) -> Array:
	var out: Array = []
	var found := {}
	for i in SceneRoster.SCENES.size():
		var name := SceneRoster.name_at(i)
		if named.is_empty() or named.has(name):
			out.append([name, String(SceneRoster.SCENES[i]["behavior"])])
			found[name] = true
	for name in named:
		if not found.has(name):
			out.append([name, "drift"])
	return out


## The scene [param name] from seed [param sv], a line at each moment of [param at]; none where it cannot be made.
func _recorded(name: String, behavior: String, sv: int, at: PackedFloat64Array) -> PackedStringArray:
	var out := PackedStringArray()
	var scene := SceneRoster.make(name)
	if scene == null:
		return out
	var frame := SubViewport.new()
	frame.size = SIZE
	frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(frame)
	scene.feed = _feed
	_feed.t = 0.0
	frame.add_child(scene)
	scene.init_with_seed(sv, behavior)
	var forges := _held(scene).forges
	var step := 0
	for t in at:
		while step == 0 or float(step) * DT <= t + 0.001:
			_feed.t = float(step) * DT
			scene.update(_features(_feed.t), DT)
			for forge in forges:
				forge.flush()
			step += 1
		out.append(JSON.stringify(await _line(scene, name, behavior, sv, t), "", true))
	frame.queue_free()
	await get_tree().process_frame
	return out


func _line(scene: GhostScene, name: String, behavior: String, sv: int, t: float) -> Dictionary:
	# Twice: a scene may make the item it draws a field on as it first draws.
	for i in 2:
		scene.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
	var held := _held(scene)
	var nodes := {}
	var materials: Array = []
	var drawn := Rect2()
	var any := false
	var all: Array[Node] = [scene]
	all.append_array(scene.find_children("*", "", true, false))
	for n in all:
		nodes[n.get_class()] = int(nodes.get(n.get_class(), 0)) + 1
		var item := n as CanvasItem
		if item != null:
			# An item given a rect of its own reports that one: taken off, the renderer works out what was drawn.
			RenderingServer.canvas_item_set_custom_rect(item.get_canvas_item(), false)
			item.queue_redraw()
			if item.material != null:
				materials.append(_material(item.material))
		var shown := n as GeometryInstance3D
		if shown != null and shown.material_override != null:
			materials.append(_material(shown.material_override))
		var body := n as MeshInstance3D
		if body != null and body.mesh != null:
			held.meshes.append(_surfaces(body.mesh, materials))
		var many := n as MultiMeshInstance3D
		if many != null and many.multimesh != null and many.multimesh.mesh != null:
			held.meshes.append(_surfaces(many.multimesh.mesh, materials))
	await get_tree().process_frame
	await get_tree().process_frame
	for n in all:
		var item := n as CanvasItem
		if item == null:
			continue
		var r := RenderingServer.debug_canvas_item_get_rect(item.get_canvas_item())
		if r.has_area():
			r = item.get_global_transform() * r
			drawn = drawn.merge(r) if any else r
			any = true
	var out := {"scene": name, "behavior": behavior, "seed": sv, "t": t, "nodes": nodes,
		"bounds": _about(drawn, scene) if any else [], "meshes": held.meshes, "materials": materials,
		"told": {"framing": scene.framing, "lifecycle": scene.lifecycle, "morph_in": scene.morph_in,
			"morph_out": scene.morph_out, "hands_on": _sorted(scene.morph_payload()), "finished": scene.finished()},
		"settings": _sorted(SceneRoster.fields_of(name)), "chosen": _plain(scene.chosen),
		"layers": _layers(scene), "forms": held.forms}
	if not held.forges.is_empty():
		out["batch"] = _batch(held.forges, scene)
	return out


## The triangles the builders' last frames hold, and their bounds.
static func _batch(forges: Array[FrameForge], scene: GhostScene) -> Dictionary:
	var tris := 0
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for forge in forges:
		for chunk: Dictionary in forge._packet:
			tris += (chunk["idx"] as PackedInt32Array).size() / 3
			for p in chunk["pts"] as PackedVector2Array:
				lo = lo.min(p)
				hi = hi.max(p)
	return {"tris": tris, "bounds": _edges(lo / scene.unit(), hi / scene.unit()) if tris > 0 else []}


## [param r], in the frame's pixels, as edges about its middle, the short side 1.
static func _about(r: Rect2, scene: GhostScene) -> Array:
	return _edges((r.position - scene.size * 0.5) / scene.unit(), (r.end - scene.size * 0.5) / scene.unit())


static func _edges(lo: Vector2, hi: Vector2) -> Array:
	return [snappedf(lo.x, 0.001), snappedf(lo.y, 0.001), snappedf(hi.x, 0.001), snappedf(hi.y, 0.001)]


static func _layers(scene: GhostScene) -> Dictionary:
	var out := {}
	for l: Layer.Base in scene.layers:
		for key: String in Layer.REGISTRY:
			if Layer.script_of(key) == l.get_script():
				out[key] = int(out.get(key, 0)) + 1
	return out


static func _surfaces(mesh: Mesh, materials: Array) -> Array:
	var out: Array = []
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var pts: Variant = arrays[Mesh.ARRAY_VERTEX] if not arrays.is_empty() else null
		var idx: Variant = arrays[Mesh.ARRAY_INDEX] if not arrays.is_empty() else null
		var count := (pts as PackedVector3Array).size() if pts is PackedVector3Array else 0
		out.append([count, ((idx as PackedInt32Array).size() if idx is PackedInt32Array else count) / 3])
		if mesh.surface_get_material(i) != null:
			materials.append(_material(mesh.surface_get_material(i)))
	return out


## A material as its shader's file, else its class, and its parameters by name: a shader's uniforms, any other's stored
## properties.
static func _material(m: Material) -> Dictionary:
	var params := {}
	var of := m as ShaderMaterial
	if of == null or of.shader == null:
		for p: Dictionary in m.get_property_list():
			if int(p["usage"]) & PROPERTY_USAGE_STORAGE != 0 and not String(p["name"]).begins_with("resource_"):
				params[p["name"]] = _plain(m.get(p["name"]))
		return {"of": m.get_class(), "params": params}
	var uniform := RegEx.create_from_string("(?m)^\\s*(?:instance\\s+|global\\s+)?uniform\\s+(?:\\w+p\\s+)?\\w+\\s+(\\w+)")
	for found in uniform.search_all(of.shader.code):
		params[found.get_string(1)] = _plain(of.get_shader_parameter(found.get_string(1)))
	return {"of": of.shader.resource_path, "params": params}


static func _held(scene: GhostScene) -> Held:
	var out := Held.new()
	out.seen[scene.get_instance_id()] = true
	_walk_members(scene, out)
	return out


static func _walk(v: Variant, out: Held) -> void:
	if v is Array:
		for x: Variant in v:
			if x is Object or x is Array or x is Dictionary:
				_walk(x, out)
	elif v is Dictionary:
		for k: Variant in v:
			var x: Variant = v[k]
			if x is Object or x is Array or x is Dictionary:
				_walk(x, out)
	elif v is RefCounted and not v is Resource:
		var o := v as RefCounted
		if o.get_script() == null or out.seen.has(o.get_instance_id()):
			return
		out.seen[o.get_instance_id()] = true
		var name := String((o.get_script() as Script).get_global_name())
		if not name.is_empty() and not PLUMBING.has(name):
			out.forms[name] = int(out.forms.get(name, 0)) + 1
		if o is FrameForge:
			out.forges.append(o as FrameForge)
			return
		if o is Mesh3D:
			out.meshes.append([[(o as Mesh3D).verts.size(), (o as Mesh3D).faces.size()]])
			return
		if o is AudioFeatures or o is TriBatch:
			return
		_walk_members(o, out)


static func _walk_members(o: Object, out: Held) -> void:
	for p: Dictionary in o.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0 and not HANDED.has(String(p["name"])) \
				and [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY, TYPE_NIL].has(int(p["type"])):
			_walk(o.get(p["name"]), out)


static func _sorted(d: Dictionary) -> Array:
	var out := d.keys()
	out.sort()
	return out


## [param v] as JSON keeps it: a number to four places, a list item by item, a vector or a color as words, an object its class.
static func _plain(v: Variant) -> Variant:
	if v is float:
		return snappedf(v, 0.0001) if is_finite(v) else str(v)
	if v == null or v is bool or v is int or v is String:
		return v
	if v is Object:
		return (v as Object).get_class()
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[str(k)] = _plain(v[k])
		return out
	if v is Array or v is PackedFloat32Array or v is PackedFloat64Array or v is PackedVector2Array or v is PackedColorArray:
		var out: Array = []
		for x: Variant in v:
			out.append(_plain(x))
		return out
	return str(v)


## The track: a loudness that swells, a spectrum whose peak travels, a beat every half second.
static func _features(t: float) -> AudioFeatures:
	var f := AudioFeatures.new()
	f.time = t
	var loud := clampf(0.30 + 0.45 * pow(sin(t * 0.55) * 0.5 + 0.5, 1.5), 0.0, 1.0)
	var bands := PackedFloat32Array()
	bands.resize(AudioFeatures.BAND_COUNT)
	for b in AudioFeatures.BAND_COUNT:
		var x := float(b) / float(maxi(1, AudioFeatures.BAND_COUNT - 1))
		var peak := 0.5 + 0.45 * sin(t * 0.37)
		bands[b] = clampf(loud * (1.0 - 0.45 * x) * exp(-8.0 * pow(x - peak, 2.0))
			+ 0.12 * loud * (0.6 + 0.4 * sin(x * 21.0 + t * 2.0)), 0.0, 1.0)
	f.bands = bands
	f.energy = loud
	f.bass = loud * 0.9
	f.low_mid = loud * 0.75
	f.mid = loud * 0.6
	f.high = loud * 0.45
	f.treble = loud * 0.35
	f.flux = 0.02 + 0.03 * absf(sin(t * 1.7))
	f.movement = 0.3 + 0.3 * sin(t * 0.23)
	f.beat = 1.0 if fposmod(t, 0.5) < DT else 0.0
	f.beat_period = 0.5
	return f
