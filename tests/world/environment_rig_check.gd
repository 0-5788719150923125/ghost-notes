extends SceneTree

## environment_rig_check - what is round a scene, dressed by one part ([EnvironmentRig]) in every format that mounts one.
## Every format whose script holds an [EnvironmentRig], or whose definition names an [EnvironmentPart]
## (data/formats/, a format made of parts), is mounted headless, and through each one's rig, as its format set it up:
##
## - every kind of element ([constant Surroundings.KINDS]) the rig shows (not a format part's, [method Surroundings.hosted]) shows
##   once added: what it dresses differs from the block without it,
##   and its group's part has it (a light the exposure its brightness says; a room light the room's light - a sky its fill at its
##   strength and the world's ambient its, a sun the sun, a lamp out of the shot a lamp of its own; the rest of the light shafts
##   or beams in the rays; a fog the scene's volumetric fog and a fog volume in the air, motes the air's motes, a sound what is
##   heard); and its first property set away from what its number draws shows too;
## - that change re-dresses only the parts its group feeds, an element of every other group standing as it was; the same block
##   again re-dresses nothing;
## - each lit prop the format shines at its share;
## - a room its host lights itself ([member EnvironmentRig.own_room]) has what the host gave it and no more;
## - release leaves nothing dressed (the room's light taken down, the world's ambient its own again), and the next apply
##   dresses it all again;
## - the format reads the note's environment from its document into its rig, its definition's starting entries placed in it once
##   ([method Format.environment_of]; the control: a document with none of its own dresses no shafts and no fog).
##
## Controls that must fail: a rig whose apply skips fog (a fog leaves the volumetric fog off); a rig that builds rays only where
## shafts are (colored beams alone show nothing); a rig whose apply skips the room's light (a sky, a sun or a lamp out of the
## shot lights nothing); a format whose document has no environment.
##
##   godot --headless --path . --script tests/world/environment_rig_check.gd

## What each group of elements ([constant Surroundings.GROUPS]) feeds of a rig: a change to one of its elements re-dresses these
## parts alone.
const GROUP_PARTS := {"light": ["light", "room", "own", "rays"], "air": ["fog", "air"], "sound": ["sound", "wind"]}
## Every part a rig dresses.
const PARTS := ["light", "room", "own", "wind", "lit", "rays", "fog", "air", "sound"]
## The number every element tried here is drawn with.
const SEED := 4242

var _fails := 0
var _ran := false


## What a format reads a reading's document from (the Subtitles' `document`, which needs the app).
class Doc extends RefCounted:
	var document := {}
	var words: Array = []

	func now() -> float:
		return 0.0

	func cursor() -> float:
		return 0.0


## A rig whose apply never reaches the fog: the control a fog must catch.
class SkipsFog extends EnvironmentRig:
	func _dress_fog() -> void:
		pass


## A rig whose apply never builds the room's light: the control a room light must catch.
class SkipsRoom extends EnvironmentRig:
	func _dress_room(_light: Dictionary) -> void:
		pass


## A rig that builds rays only where shafts are: colored beams alone are a kind it does not dress.
class OnlyShafts extends EnvironmentRig:
	func _dress_rays() -> void:
		if rays != null:
			rays.release()
		rays = null
		if Surroundings.has_shafts(spec):
			rays = Surroundings.rays(spec, _key_color(), toward, onto, reach)
			root.add_child(rays.root)


func _process(_delta: float) -> bool:
	if _ran:
		return false
	_ran = true
	_run()
	print("environment_rig_check: %s" % ("ok" if _fails == 0 else "%d failed" % _fails))
	quit(1 if _fails > 0 else 0)
	return true


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
	print("  %s %s" % ["ok  " if cond else "FAIL", what])


func _run() -> void:
	var formats := _formats()
	_ok(formats.size() >= 4, "every format that mounts a rig is found in the registry (%s)" % ", ".join(formats.map(func(f: Dictionary) -> String: return String(f["key"]))))
	var desk_like: EnvironmentRig = null
	for f: Variant in formats:
		print("-- %s" % f["key"])
		var h := _mount(f)
		var rig: EnvironmentRig = h["rig"]
		_ok(rig != null, "%s holds a rig once mounted" % f["key"])
		if rig == null:
			_unmount(h)
			continue
		_document(f, h)
		for kind: Variant in Surroundings.KINDS:
			# (a kind a format part shows, never the rig: held by that part's own test)
			if Surroundings.hosted(String(kind)).is_empty():
				_kind(String(f["key"]), rig, String(kind))
		_again(String(f["key"]), rig)
		_lit(String(f["key"]), rig)
		_release(String(f["key"]), rig)
		_own_room(String(f["key"]), rig)
		if desk_like == null and is_zero_approx(rig.fog_density):
			desk_like = _copy(rig, SkipsFog.new(Environment.new(), Node3D.new()))
			var only := _copy(rig, OnlyShafts.new(Environment.new(), Node3D.new()))
			var dark := _copy(rig, SkipsRoom.new(Environment.new(), Node3D.new()))
			_controls(desk_like, only, dark)
			desk_like.root.free()
			only.root.free()
			dark.root.free()
		_unmount(h)
	_ok(desk_like != null, "a format with no haze of its own lends its inputs to the controls")


# --- the formats ---------------------------------------------------------------------------------------------------------

## Every format whose script holds an [EnvironmentRig] (`{key, script, rig}`: the rig's member's name) or whose definition names
## an [EnvironmentPart] (`{key, part: true}`).
func _formats() -> Array:
	var out: Array = []
	for k: Variant in Format.REGISTRY:
		var row: Dictionary = Format.REGISTRY[k]
		if (row.get("parts", []) as Array).any(func(p: Dictionary) -> bool: return String(p.get("part", "")) == "environment"):
			out.append({"key": k, "part": true})
			continue
		var path := String(row.get("script", ""))
		if path.is_empty() or not ResourceLoader.exists(path):
			continue
		var script: Script = load(path)
		for p in script.get_script_property_list():
			if String((p as Dictionary).get("class_name", "")) == "EnvironmentRig":
				out.append({"key": k, "script": script, "rig": String((p as Dictionary)["name"])})
				break
	return out


func _mount(f: Dictionary) -> Dictionary:
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	vp.own_world_3d = true
	root.add_child(vp)
	if f.has("part"):
		# made from its definition, its part's rig built once its world stands (its first frame)
		var made := Format.make(String(f["key"]))
		made.feed = ShowFeed.new()
		made.mount(vp)
		var part := made.part(EnvironmentPart) as EnvironmentPart
		if part != null:
			part.advance(null, 0.0, 1.0)
		return {"vp": vp, "m": made, "part": part, "rig": part.rig() if part != null else null}
	var m: Format = (f["script"] as GDScript).new()
	m.feed = ShowFeed.new()
	m.mount(vp)
	return {"vp": vp, "m": m, "rig": m.get(String(f["rig"]))}


func _unmount(h: Dictionary) -> void:
	var m: Node = h["m"]
	if m.get_parent() != null:
		m.get_parent().remove_child(m)
	m.free()
	(h["vp"] as Node).queue_free()


## The note's environment read from the format's document into its rig: its fog and its shafts dressed; the control, a document
## with none, dresses none.
func _document(f: Dictionary, h: Dictionary) -> void:
	var m: Format = h["m"]
	var rig: EnvironmentRig = h["rig"]
	var doc := Doc.new()
	var block := {"elements": [{"kind": "fog", "seed": SEED, "density": 0.9},
		{"kind": "shafts", "seed": SEED, "count": 3, "inner": 0}]}
	doc.document = {"source": "", "title": "Fixture", "environment": block}
	_read(h, doc)
	# (the block as the format shows it: its definition's starting entries placed in it once, [method Format.environment_of])
	var shown := func() -> Array: return Surroundings.sanitize(Format.environment_of(m, doc.document))["elements"]
	_ok(rig.spec["elements"] == shown.call() and rig.rays != null
		and rig.rays.root.get_child_count() == 3 and rig.air != null and not rig.air.fogs.is_empty()
			and rig.env.volumetric_fog_enabled,
		"%s reads the note's environment into its rig: three shafts and a fog" % f["key"])
	doc.document = {"source": "", "title": "Fixture"}
	_read(h, doc)
	var shafts := 0 if rig.rays == null else rig.rays.root.get_child_count()
	_ok(rig.spec["elements"] == shown.call() and shafts == 0
		and (rig.air == null or rig.air.fogs.is_empty()),
		"CONTROL: %s's document with no environment of its own dresses no shafts and no fog, only its format's starting entries"
			% f["key"])
	if not h.has("part"):
		m.set("_subs", null)


## The format of [param h] reading [param doc]'s environment: its part handed the document and a frame, or its script's own.
func _read(h: Dictionary, doc: Object) -> void:
	if h.has("part"):
		# the format's own frames, as the show steps it: the document read and its parts told (a desk's look built from it, which
		# hands its environment part what it dresses by), then the part dressing it
		var m: Format = h["m"]
		m.bind_captions(doc)
		for _i in 3:
			m.advance(null, 1.0 / 60.0, 1.0)
		return
	(h["m"] as Format).set("_subs", doc)
	(h["m"] as Format).call("_ensure_doc")


# --- every kind --------------------------------------------------------------------------------------------------------------

## Kind [param kind] through [param rig]: shown once added, its first property set away from its draw shown too, and that change
## re-dressing only what its group feeds while an element of every other group stands as it was.
func _kind(host: String, rig: EnvironmentRig, kind: String) -> void:
	var group := String((Surroundings.KINDS[kind] as Dictionary)["group"])
	if not GROUP_PARTS.has(group):
		_ok(false, "%s: group %s feeds no part of a rig" % [kind, group])
		return
	var by := _bystanders(group)
	var plain := {"kind": kind, "seed": SEED}
	var field := _field(kind)
	var moved := plain.duplicate()
	moved[field["name"]] = field["value"]
	rig.apply({"elements": by})
	var without := _seen(rig)
	rig.apply({"elements": by + [plain]})
	var added := _seen(rig)
	var why := _shows(rig, kind)
	var rays_was := rig.rays
	var air_was := rig.air
	var done := rig.apply({"elements": by + [moved]})
	var changed := _seen(rig)
	var others := PARTS.filter(func(p: String) -> bool: return done.has(p) and not (GROUP_PARTS[group] as Array).has(p))
	var standing := (done.has("rays") or rig.rays == rays_was) and (done.has("air") or rig.air == air_was)
	_ok(added != without and why.is_empty() and changed != added and not done.is_empty() and others.is_empty() and standing,
		"%s %s: shows (%s), its %s at %s shows, re-dressing %s alone (%s)%s" % [host, kind, "yes" if added != without else "no",
		field["name"], field["value"], GROUP_PARTS[group], done.keys(), "" if why.is_empty() else " - " + why])


## One element of each group but [param group], none of them the light: what stands while another changes.
func _bystanders(group: String) -> Array:
	var out: Array = []
	for g: Variant in GROUP_PARTS:
		if g == group:
			continue
		for k: Variant in Surroundings.KINDS:
			var el := {"kind": k, "seed": SEED + 1}
			if String((Surroundings.KINDS[k] as Dictionary)["group"]) == g and Surroundings.hosted(String(k)).is_empty() \
				and Surroundings.light_element({"elements": [el]}).is_empty():
				out.append(el)
				break
	return out


## The first property of [param kind] a number can be, and a value of it other than its element's draw: `{name, value}`.
func _field(kind: String) -> Dictionary:
	var fields := Surroundings.fields_of(kind)
	var drawn := Surroundings.values_of(Surroundings.element({"kind": kind, "seed": SEED}))
	for n: Variant in fields:
		var r := Types.resolve(fields[n] as Dictionary)
		if not (String(r.get("control", "")) == "number" and r.has("min") and r.has("max")):
			continue
		for u: Variant in [0.37, 0.63, 0.9]:
			var v: Variant = lerpf(float(r["min"]), float(r["max"]), u)
			if bool(r.get("whole", false)):
				v = roundi(float(v))
			if not is_equal_approx(float(v), float(drawn.get(n, -INF))):
				return {"name": n, "value": v}
	return {"name": "seed", "value": SEED + 7}


## Why [param kind] in [member EnvironmentRig.spec] does not show in its group's part ("" where it does): the light at its
## brightness in the exposure; a room light in the room's light ([method _room_shows]); any other light in the rays; a fog in the
## volumetric fog and a fog volume; motes in the air's motes; a sound in what is heard.
func _shows(rig: EnvironmentRig, kind: String) -> String:
	var row: Dictionary = Surroundings.KINDS[kind]
	var all: Array = rig.spec["elements"]
	var at := -1
	for i in all.size():
		if String((all[i] as Dictionary)["kind"]) == kind:
			at = i
	if at < 0:
		return "not kept in the block"
	match String(row["group"]):
		"light":
			if not Surroundings.light_element(rig.spec).is_empty() and String(Surroundings.light_element(rig.spec)["kind"]) \
				== kind:
				var want := rig.exposure * Surroundings.brightness(rig.spec)
				return "" if is_equal_approx(float(rig.env.get_meta(Tonemaps.BASE_META, -1.0)), want) \
					else "the exposure is not its brightness"
			if kind in Surroundings.ROOM_KINDS:
				return _room_shows(rig, kind, all[at])
			if rig.rays == null or not (rig.rays.root.get_meta("levels", {}) as Dictionary).has(at):
				return "no rays for it"
		"air":
			var fx: Dictionary = row["effect"]
			if rig.air == null:
				return "no air"
			match String(fx["kind"]):
				"fog":
					if not rig.env.volumetric_fog_enabled:
						return "the volumetric fog is off"
					if rig.air.fogs.is_empty():
						return "no fog volume"
				"motes":
					if rig.air.motes.is_empty():
						return "no motes"
		"sound":
			var part := String(row["part"])
			var heard: Variant = rig.sound().get(part)
			if heard == null or (heard is Array and (heard as Array).is_empty()):
				return "not heard"
	return ""


## Why room light [param el] of [param kind] does not show in [param rig]'s room's light ("" where it does): a sky its fill at its
## strength, the world's ambient as that fill gives it; a sun the sun; a lamp out of the shot a lamp for each one in use.
func _room_shows(rig: EnvironmentRig, kind: String, el: Dictionary) -> String:
	var room: Lights.Rig = rig.room
	if room == null:
		return "no room light"
	var v := Surroundings.values_of(el)
	match kind:
		"sky":
			if not is_equal_approx(float((room.light["sky"] as Dictionary)["strength"]), float(v["strength"])):
				return "the room's fill is not its strength"
			if rig.env != null and not is_equal_approx(rig.env.ambient_light_energy, room.sky_energy * (1.0 - room.sky_top)):
				return "the world's ambient is not the room's fill"
		"sun":
			if room.sun == null:
				return "no sun"
		"room_lamp":
			if room.lamps.size() != Surroundings.in_use(rig.spec, "light").filter(func(e: Dictionary) -> bool:
					return String(e["kind"]) == "room_lamp").size():
				return "no lamp for it"
	return ""


## What [param rig] has dressed, in words: the exposure, the world's ambient and the volumetric fog, the room's light, the rays
## and the air (every node, its transform, a light's color and strength, its material's settings and its instances), each lit
## prop's scale and what is heard.
func _seen(rig: EnvironmentRig) -> String:
	var out := PackedStringArray()
	var e := rig.env
	out.append("exposure %s ambient %s %s fog %s %s %s %s"
		% [e.get_meta(Tonemaps.BASE_META, -1.0), e.ambient_light_color, e.ambient_light_energy, e.volumetric_fog_enabled,
		e.volumetric_fog_density, e.volumetric_fog_albedo, e.volumetric_fog_length])
	out.append("room " + (_nodes(rig.room.root) if rig.room != null else "-"))
	out.append("rays " + (_nodes(rig.rays.root) if rig.rays != null else "-"))
	out.append("air " + (_nodes(rig.air.root) if rig.air != null else "-"))
	for k: Variant in rig._lit:
		out.append("lit %s %s" % [k, (rig._lit[k] as PropRig).get("_light_scale")])
	out.append("sound %s" % str(rig.sound()))
	return "\n".join(out)


func _nodes(n: Node) -> String:
	var line := "%s %s" % [n.get_class(), (n as Node3D).transform if n is Node3D else ""]
	if n is Light3D:
		line += " %s %s" % [(n as Light3D).light_color, (n as Light3D).light_energy]
	if n is GeometryInstance3D and (n as GeometryInstance3D).material_override is ShaderMaterial:
		line += _params((n as GeometryInstance3D).material_override as ShaderMaterial)
	if n is FogVolume and (n as FogVolume).material is ShaderMaterial:
		line += " %s%s" % [(n as FogVolume).size, _params((n as FogVolume).material as ShaderMaterial)]
	if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		line += " %d %d" \
			% [(n as MultiMeshInstance3D).multimesh.instance_count, hash((n as MultiMeshInstance3D).multimesh.buffer)]
	var kids := PackedStringArray()
	for c in n.get_children():
		kids.append(_nodes(c))
	return line + "{" + ";".join(kids) + "}"


func _params(m: ShaderMaterial) -> String:
	var out := PackedStringArray()
	for u: Variant in m.shader.get_shader_uniform_list():
		var v: Variant = m.get_shader_parameter(String((u as Dictionary)["name"]))
		if not (v is Object):
			out.append(str(v))
	return "(" + ",".join(out) + ")"


# --- change, shares, release ---------------------------------------------------------------------------------------------------

## The same block again re-dresses nothing and leaves what stands where it is (the control: one property changed re-dresses).
func _again(host: String, rig: EnvironmentRig) -> void:
	var block := {"elements": [{"kind": "shafts", "seed": SEED}, {"kind": "dust", "seed": SEED}, {"kind": "rain", "seed": SEED}]}
	rig.apply(block)
	var rays := rig.rays
	var air := rig.air
	var again := rig.apply(block.duplicate(true))
	_ok(again.is_empty() and rig.rays == rays and rig.air == air, "%s: the same block again re-dresses nothing" % host)
	(block["elements"][1] as Dictionary)["glow"] = 0.2
	_ok(rig.apply(block).keys() == ["air"], "CONTROL: %s: the dust's glow changed re-dresses the air" % host)


## Each lit prop the format shines ([method EnvironmentRig.shine]) at its share by its role, a heard share and a light's both
## reaching the host's own; a prop that is nobody's at 1.
func _lit(host: String, rig: EnvironmentRig) -> void:
	rig.apply({})
	var lights := {}
	for k: Variant in rig._lit:
		lights[String(rig._role_of.call(String(k)) if rig._role_of.is_valid() else String(k))] = 0.4
	var done := rig.apply({"lights": lights, "heard": {"receiver": 0.5}})
	var all := true
	for k: Variant in rig._lit:
		all = all and is_equal_approx(float((rig._lit[k] as PropRig).get("_light_scale")), 0.4)
	_ok(all and done.has("own") and (lights.is_empty() or done.has("lit")) and not done.has("rays") and not done.has("air"),
		"%s: its %d lit props at their share, its own lights tuned (%s)" % [host, rig._lit.size(), done.keys()])
	rig.apply({})


## Release leaves nothing dressed (the world's ambient its own again), and the next apply dresses every part again.
func _own_room(host: String, rig: EnvironmentRig) -> void:
	var had := rig.own_room
	rig.own_room = Lights.sanitize({"sky": {"strength": 0.3}, "lamps": [{"name": "a fire", "look": "fire"}]})
	rig.apply({})
	var night := rig.room != null and rig.room.sun == null and rig.room.lamps.size() == 1
	rig.own_room = Lights.sanitize({"sky": {"strength": 0.3}, "sun": {}})
	rig.apply({})
	_ok(night and rig.room != null and rig.room.sun != null,
		"%s: its host's own room by night is lit by its lamp and no sun (control: one with a sun has it)" % host)
	rig.own_room = had
	rig.release()


func _release(host: String, rig: EnvironmentRig) -> void:
	var block := {"elements": [{"kind": "shafts", "seed": SEED}, {"kind": "beams", "seed": SEED}, {"kind": "fog", "seed": SEED},
		{"kind": "dust", "seed": SEED}, {"kind": "sky", "seed": SEED, "strength": 0.9}]}
	rig.release()
	var own_ambient := rig.env.ambient_light_energy if rig.env != null else 0.0
	rig.apply(block)
	var rays_root := rig.rays.root if rig.rays != null else null
	var air_root := rig.air.root if rig.air != null else null
	var room_root: Node = rig.room.root if rig.room != null else null
	rig.release()
	_ok(rays_root != null and air_root != null and room_root != null and rig.rays == null and rig.air == null
		and rig.room == null and rays_root.is_queued_for_deletion() and air_root.is_queued_for_deletion()
		and room_root.is_queued_for_deletion()
			and (rig.env == null or is_equal_approx(rig.env.ambient_light_energy, own_ambient)),
		"%s: release leaves nothing dressed, its own ambient again" % host)
	var done := rig.apply(block)
	_ok(PARTS.all(func(p: String) -> bool: return done.has(p)) and rig.rays != null and rig.air != null and rig.room != null,
		"%s: the next apply dresses it all again (%s)" % [host, done.keys()])
	rig.apply({})


# --- the controls --------------------------------------------------------------------------------------------------------------

## A rig of the class of [param to] with every input of [param from] but its world (its own environment, and its own root).
func _copy(from: EnvironmentRig, to: EnvironmentRig) -> EnvironmentRig:
	for p in from.get_property_list():
		var n := String((p as Dictionary)["name"])
		if int((p as Dictionary)["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and not n.begins_with("_") \
				and not n in ["env", "root", "spec", "rays", "air", "room", "tune_own"]:
			to.set(n, from.get(n))
	root.add_child(to.root)
	return to


func _controls(skips_fog: EnvironmentRig, only_shafts: EnvironmentRig, skips_room: EnvironmentRig) -> void:
	print("-- the controls")
	for kind: Variant in Surroundings.KINDS:
		var fx: Dictionary = (Surroundings.KINDS[kind] as Dictionary).get("effect", {})
		if String(fx.get("kind", "")) == "fog":
			skips_fog.apply({"elements": [{"kind": kind, "seed": SEED}]})
			var why := _shows(skips_fog, String(kind))
			_ok(not why.is_empty(), "CONTROL: a rig that skips fog fails %s (%s)" % [kind, why])
	only_shafts.apply({"elements": [{"kind": "beams", "seed": SEED}]})
	var why := _shows(only_shafts, "beams")
	_ok(not why.is_empty(), "CONTROL: a rig that builds rays only for shafts fails colored beams alone (%s)" % why)
	only_shafts.apply({"elements": [{"kind": "beams", "seed": SEED}, {"kind": "shafts", "seed": SEED}]})
	_ok(_shows(only_shafts, "beams").is_empty(), "...and with shafts beside them, it shows them")
	for kind: Variant in Surroundings.ROOM_KINDS:
		skips_room.apply({"elements": [{"kind": kind, "seed": SEED}]})
		var dark := _shows(skips_room, String(kind))
		_ok(not dark.is_empty(), "CONTROL: a rig that skips the room's light fails %s (%s)" % [kind, dark])
	skips_fog.release()
	only_shafts.release()
	skips_room.release()
