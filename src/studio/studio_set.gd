extends RefCounted
class_name StudioSet

## StudioSet - the studio as the viewer sits in it (next/studio.md, "The set"): the creator's chair, a camera on its tripod in the
## middle of the frame looking back at the viewer from inside a ring light, a giant fluffy microphone in front of it, low in the
## frame, and the things the hands work laid on a side table beside the chair, out of every view, until an act brings them up. Black
## round all of it.
##
## Every thing is a prop playing a role ([PropMakes]: `camera`, `tripod`, `ring_light`, `microphone`, `block`, `brush`, `backdrop`,
## `room` - the dark room round it all),
## its make the note's choice ([StudioProps]: a prop an agent designed, [RoleDesign]), placed where the note moves it from where the
## studio stands it ([constant PLACE_FIELDS]; a place is the scene's, never a version of the prop), worked through its rig ([PropRig]);
## a role with no make yet stands empty. [method build] makes it all off the tree (a worker builds it) and hands back the root, the rigs
## and the set's geometry: where the capsule is and how the listener is turned, the windscreen's size and how far its fur reaches, the
## camera's body, lens and flip screen, where the things rest, and what the hands work MEASURED FROM THE MAKE USED, never assumed - the
## block's box and its face, the brush's tip and its hard parts, how big each is drawn while held (`scales`). The camera's own things
## are on [constant CAMERA_LAYER], which its own screen never sees.

## Where the viewer's eye is and where it looks (m), and its lens (vertical degrees).
const EYE := Vector3(0.0, 1.30, 0.0)
const LOOK := Vector3(0.0, 1.27, -0.95)
const VFOV := 28.0
## Where the camera's lens is, and the ring light's middle behind it (m).
const LENS := Vector3(0.0, 1.30, -0.95)
const RING := Vector3(0.0, 1.30, -1.17)
## Where the microphone's capsule is (m): low in the frame, the top of its windscreen just under the camera.
const CAPSULE := Vector3(0.0, 1.132, -0.62)
## The top of the side table beside the chair, where the worked things lie (m): low, below every view.
const SHELF := 0.62
## Where the green screen stands, behind the viewer's chair facing the camera: out of the viewer's sight, the flip screen's
## background (m).
const BACKDROP := Vector3(0.0, 0.0, 0.95)
## Where each thing rests (m, and degrees turned), below the frame wherever the head goes and below the flip screen's view until an act
## brings it up ([StudioActs]): the brush on its side on the side table beside the chair, the blocks stacked low under the microphone -
## brought up from below, never past the face. `block_a` lies on `block_b`, as high over it as the make is tall ([constant STACK_GAP]):
## its height here is where the stack stands.
const RESTS := {
	"block_b": [Vector3(-0.3, SHELF, -0.42), Vector3(0.0, 20.0, 0.0)],
	"block_a": [Vector3(-0.295, SHELF, -0.425), Vector3(0.0, 31.0, 0.0)],
	"brush": [Vector3(0.28, SHELF + 0.008, 0.05), Vector3(-85.0, 30.0, 0.0)],
}
## The hair between the stacked blocks' faces (m): touching, never in one plane.
const STACK_GAP := 0.0005
## What a role with no make is measured as: the windscreen's radius and its fur's length, the brush's tip, the block's box (m).
const FUR_R := 0.088
const FUR_LEN := 0.024
const BRUSH_TIP := 0.186
const BLOCK_BOX := AABB(Vector3(-0.075, 0.0, -0.025), Vector3(0.15, 0.02, 0.05))
## The render layer the camera's own things are on (its screen never sees them).
const CAMERA_LAYER := 2
## Where the room's middle stands on the floor: between the chair and the ring light, so all of the studio is inside it.
const ROOM := Vector3(0.0, 0.0, -0.3)
## Each role's number, salted from the set's: the same set draws the same makes.
const SALTS := {"camera": "studio camera", "tripod": "studio tripod", "ring_light": "studio ring", "microphone": "studio mic",
	"block": "studio block", "brush": "studio brush", "backdrop": "studio backdrop", "room": "studio room"}
## Where a thing is moved from where the studio stands it, as a note places it (a thing's entry on the Props card, a refine that
## places it): centimeters, degrees and a size, each its range and default - and what the agent placing it is told of each.
const PLACE_FIELDS := {
	"x": {"label": "Across", "blurb": "Centimeters toward the viewer's right (left, less than 0).", "type": "float", "min": -150.0, "max": 150.0, "step": 0.5, "default": 0.0},
	"y": {"label": "Up", "blurb": "Centimeters up (down, less than 0).", "type": "float", "min": -150.0, "max": 150.0, "step": 0.5, "default": 0.0},
	"z": {"label": "Toward you", "blurb": "Centimeters toward the viewer (away, toward the camera, less than 0).", "type": "float", "min": -150.0, "max": 150.0, "step": 0.5, "default": 0.0},
	"turn": {"label": "Turn", "blurb": "Degrees turned about its upright, to its own left (to its right, less than 0).", "type": "float", "min": -180.0, "max": 180.0, "step": 1.0, "default": 0.0},
	"tilt": {"label": "Tip", "blurb": "Degrees tipped back (forward, less than 0).", "type": "float", "min": -90.0, "max": 90.0, "step": 1.0, "default": 0.0},
	"roll": {"label": "Lean", "blurb": "Degrees leaned toward its own left (its right, less than 0).", "type": "float", "min": -90.0, "max": 90.0, "step": 1.0, "default": 0.0},
	"scale": {"label": "Size", "blurb": "How much bigger it is made here (1 its own size).", "type": "float", "min": 0.25, "max": 4.0, "step": 0.01, "default": 1.0},
}
## The number every studio is built with - the playing show's, the Pipeline card's, a render's and an agent's look alike: a make
## built with another comes out a hair otherwise (its fur's strands), and the hands' sounds made on one would not be the ones played on
## the other.
const SEED := 1
## The roles the studio sets out (the block twice).
const ROLES := ["camera", "tripod", "ring_light", "microphone", "block", "brush", "backdrop", "room"]
## The light: a soft warm key from over the viewer's left shoulder (its color, energy and where it is), a dim fill, and how little
## the room gives back.
const KEY_COLOR := Color(1.0, 0.86, 0.72)
const KEY_ENERGY := 2.4
const KEY_AT := Vector3(-0.75, 1.95, 0.35)
## Where the key is aimed: between the microphone and the camera, so both catch it.
const KEY_AIM := Vector3(0.0, 1.18, -0.72)
const FILL := 0.08
const AMBIENT := Color(0.05, 0.05, 0.06)


## The studio built off the tree from [param seed] and the makes chosen ([param makes]: `{role: choice}`, [PropMakes]): `{root,
## rigs: {camera, tripod, ring_light, microphone, block_a, block_b, brush}, geo}` - see the header. Touches no tree.
static func build(seed: int, makes := {}, places := {}) -> Dictionary:
	var root := Node3D.new()
	root.name = "Studio"
	var rigs := {}
	for role in ["camera", "tripod", "ring_light", "microphone", "brush", "backdrop", "room"]:
		var b := PropMakes.made(role, makes.get(role, {}) if makes.get(role) is Dictionary else {}, hash([seed, SALTS[role]]))
		if b.is_empty():
			continue
		var rig := PropRig.new(b)
		rigs[role] = rig
		root.add_child(rig.node)
	var bb := PropMakes.made("block", makes.get("block", {}) if makes.get("block") is Dictionary else {}, hash([seed, SALTS["block"]]))
	if not bb.is_empty():
		var one := PropRig.new(bb)
		rigs["block_b"] = one
		rigs["block_a"] = one.copy()
		root.add_child(one.node)
		root.add_child((rigs["block_a"] as PropRig).node)
	var geo := _place(rigs, places)
	_light(root)
	return {"root": root, "rigs": rigs, "geo": geo}


## Each thing put where it stands - by its relations (the camera by its lens, the tripod's head under the camera's foot, the ring
## light by its middle, the microphone by its capsule), then moved as the note places it ([param places], [method moved]): each place
## moves its own thing alone, so a camera floating off its tripod is brought down onto it. The set's geometry is worked out from where
## they really are: the lens where the camera is, the sound heard at the capsule where it is.
static func _place(rigs: Dictionary, places := {}) -> Dictionary:
	var geo := {"fur_r": FUR_R, "fur_len": FUR_LEN, "brush_tip": BRUSH_TIP, "block_size": BLOCK_BOX.size, "block_box": BLOCK_BOX,
		"block_face": Vector3(0.0, BLOCK_BOX.end.y, 0.0), "scales": {}}
	var view := Basis.looking_at(LOOK - EYE, Vector3.UP)
	geo["listener"] = Transform3D(view, CAPSULE)
	geo["eye"] = Transform3D(view, EYE)
	if rigs.has("microphone"):
		var mic: PropRig = rigs["microphone"]
		var cap: Variant = mic.point_in_thing("capsule")
		var c: Vector3 = cap if cap is Vector3 else Vector3(0.0, 0.272, 0.0)
		mic.node.position = CAPSULE - mic.node.basis * c
		moved(mic, places.get("microphone", {}))
		geo["listener"] = Transform3D(view, mic.node.transform * c)
		var screen := mic.part("windscreen")
		if screen != null:
			for mi in screen.find_children("*", "MeshInstance3D", true, false):
				var box := (mi as MeshInstance3D).get_aabb()
				var xf := mic.node.transform * chain(mi, mic.node)
				geo["fur_r"] = maxf(box.size.x, box.size.z) * 0.5 * xf.basis.get_scale().x
				# the windscreen's own middle, wherever the microphone stands: what the hands work round (the capsule may sit at its top)
				geo["fur_c"] = xf * box.get_center()
				# its fur: how long its strands are, and how far out they reach - the ball what is hard keeps out of
				for hair in mi.find_children("*", "MultiMeshInstance3D", true, false):
					if not (hair as Node).has_meta("fur"):
						continue
					var hx := mic.node.transform * chain(hair, mic.node)
					var mat := (hair as GeometryInstance3D).material_override as ShaderMaterial
					if mat != null and mat.get_shader_parameter("fur_len") != null:
						geo["fur_len"] = float(mat.get_shader_parameter("fur_len")) * hx.basis.get_scale().x
					# (the strip's own box: its strands' placeholders stand at the corners of all they may reach, [method FurStrands.strip])
					var mm := (hair as MultiMeshInstance3D).multimesh
					if mm != null and mm.mesh != null:
						var reach := mm.mesh.get_aabb().size * 0.5 * hx.basis.get_scale()
						geo["fur_out"] = minf(reach.x, minf(reach.y, reach.z))
					break
				break
		var body: Variant = mic.point_in_thing("body")
		geo["mic_body"] = mic.node.transform * (body as Vector3 if body is Vector3 else Vector3(0.0, 0.13, 0.034))
	else:
		geo["mic_body"] = CAPSULE + Vector3(0.0, -0.14, 0.034)
	var cam_origin := LENS
	var mount := LENS
	geo["lens"] = LENS
	if rigs.has("camera"):
		var cam: PropRig = rigs["camera"]
		var lens: Variant = cam.point_in_thing("lens")
		var l: Vector3 = lens if lens is Vector3 else Vector3(0.006, 0.039, 0.114)
		cam.node.position = LENS - cam.node.basis * l
		# where the tripod's head goes: under the camera's own foot (its meshes' lowest, at its origin's place) as the studio stands
		# it - a make whose origin is not its foot still sits on the head, and the camera moved here moves alone
		var foot_box := StudioScene.box_of(cam.node)
		mount = Vector3(cam.node.position.x, foot_box.position.y if foot_box.size.length() > 0.0 else cam.node.position.y, cam.node.position.z)
		moved(cam, places.get("camera", {}))
		cam_origin = cam.node.position
		geo["lens"] = cam.node.transform * l
		var top: Variant = cam.point_in_thing("body")
		geo["camera_body"] = cam.node.transform * (top as Vector3 if top is Vector3 else Vector3(0.03, 0.078, 0.0))
		# its flip screen's middle: where the head looks to see itself
		var face := cam.face("screen")
		if face != null:
			geo["screen_at"] = cam.node.transform * chain(face, cam.node).origin
		_layer(cam.node)
	else:
		geo["camera_body"] = LENS + Vector3(0.03, 0.04, -0.1)
	geo["lens_n"] = Vector3(0.0, 0.0, 1.0)
	geo["camera_at"] = cam_origin
	if rigs.has("tripod"):
		# its head under the camera's foot as the studio stands the camera ([param places] move each alone)
		var tri: PropRig = rigs["tripod"]
		var top2: Variant = tri.point_in_thing("top")
		tri.node.position = mount - tri.node.basis * (top2 as Vector3 if top2 is Vector3 else Vector3(0.0, 1.348, 0.0))
		moved(tri, places.get("tripod", {}))
		_layer(tri.node)
	if rigs.has("ring_light"):
		var ring: PropRig = rigs["ring_light"]
		var mid: Variant = ring.point_in_thing("middle")
		ring.node.position = RING - ring.node.basis * (mid as Vector3 if mid is Vector3 else Vector3(0.0, 0.4, 0.0))
		moved(ring, places.get("ring_light", {}))
		_layer(ring.node)
		_round_the_lens(ring.node)
	if rigs.has("backdrop"):
		# turned to face the camera: its front (+z) toward -z, its foot on the floor
		var back: PropRig = rigs["backdrop"]
		back.node.transform = Transform3D(Basis(Vector3.UP, PI) * back.node.basis, BACKDROP)
		moved(back, places.get("backdrop", {}))
	if rigs.has("room"):
		# round everything: its floor on the floor, its middle between the chair and the ring light
		var room: PropRig = rigs["room"]
		room.node.position = ROOM
		moved(room, places.get("room", {}))
	var rests := {}
	for k in RESTS:
		var r: Array = RESTS[k]
		var deg: Vector3 = r[1]
		var rest := Transform3D(Basis.from_euler(Vector3(deg_to_rad(deg.x), deg_to_rad(deg.y), deg_to_rad(deg.z))), r[0])
		var rig_key := String(k)
		if rigs.has(rig_key):
			(rigs[rig_key] as PropRig).node.transform = rest
			# (both blocks are the block's, as placed)
			moved(rigs[rig_key], places.get("block" if rig_key.begins_with("block") else rig_key, {}))
			rest = (rigs[rig_key] as PropRig).node.transform
			# (how big it is drawn wherever a hand holds it: a track carries no size)
			(geo["scales"] as Dictionary)[rig_key] = rest.basis.get_scale().x
		rests[k] = rest
	# what the hands work, measured as big as its make is drawn: the brush's tip and its hard parts, the block's box and its face
	if rigs.has("brush"):
		var brush: PropRig = rigs["brush"]
		var k := float((geo["scales"] as Dictionary).get("brush", 1.0))
		var tip: Variant = brush.point_in_thing("tip")
		if tip is Vector3:
			# (in its own space as a hand holds it: an act's track places it by that)
			geo["brush_tip_v"] = (tip as Vector3) * k
			geo["brush_tip"] = (geo["brush_tip_v"] as Vector3).length()
		geo["brush_hard"] = hard_parts(brush, geo.get("brush_tip_v", Vector3(0.0, BRUSH_TIP, 0.0)), k)
		geo["brush_box"] = hard_box(brush, k)
	if rigs.has("block_b"):
		# (a make fitted to the role says its box as fitted, [method PropMakes.fitted])
		var block: PropRig = rigs["block_b"]
		var bsize: Variant = block.built.get("size")
		if bsize is AABB and (bsize as AABB).size.length() > 0.0:
			var kb := float(place_of(places.get("block", {})).get("scale", 1.0))
			geo["block_box"] = AABB((bsize as AABB).position * kb, (bsize as AABB).size * kb)
			geo["block_size"] = (geo["block_box"] as AABB).size
			var face: Variant = block.point_in_thing("face")
			var box: AABB = geo["block_box"]
			geo["block_face"] = (face as Vector3) * float((geo["scales"] as Dictionary).get("block_b", 1.0)) if face is Vector3 \
				else Vector3(box.get_center().x, box.end.y, box.get_center().z)
	# the top block lies on the other, as high over its foot as the block is tall
	if rests.has("block_a") and rests.has("block_b"):
		rests["block_a"] = stacked(rests["block_b"], rests["block_a"], geo["block_box"])
		if rigs.has("block_a"):
			(rigs["block_a"] as PropRig).node.transform = rests["block_a"]
	geo["rests"] = rests
	if float(geo.get("fur_out", 0.0)) <= float(geo["fur_r"]):
		geo["fur_out"] = float(geo["fur_r"]) + float(geo["fur_len"]) * FurStrands.REACH
	return geo


## Block [param over] laid on block [param under] (both with box [param box], in their own space): where it stands across, turned as
## it is, its underside on the other's top ([constant STACK_GAP] over it).
static func stacked(under: Transform3D, over: Transform3D, box: AABB) -> Transform3D:
	var up := under.basis.y.normalized()
	return Transform3D(over.basis, Vector3(over.origin.x, under.origin.y, over.origin.z) + up * (box.end.y - box.position.y + STACK_GAP))


## Where node [param n] stands in [param root]'s own space, through every node between.
static func chain(n: Node, root: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != root and at is Node3D:
		xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


## [param rig]'s hard parts (every mesh but a tuft's hairs, [Bristles]) as one box in its own space as a hand holds it ([param k] times as
## big as built).
static func hard_box(rig: PropRig, k: float) -> AABB:
	var out := AABB()
	var any := false
	for mi in rig.node.find_children("*", "MeshInstance3D", true, false):
		var mat := (mi as MeshInstance3D).material_override
		if mat != null and mat.has_meta("tuft"):
			continue
		var b := chain(mi, rig.node) * (mi as MeshInstance3D).get_aabb()
		b = AABB(b.position * k, b.size * k)
		out = b if not any else out.merge(b)
		any = true
	return out


## [param rig]'s hard parts (every mesh but a tuft's hairs, [Bristles]) as capsules along the way to its tip [param tip_v], in its own
## space as a hand holds it ([param k] times as big as built): each `[from, to, radius]` - as far along it and as far round it as each
## part's box reaches, so a capsule holds its part whole.
static func hard_parts(rig: PropRig, tip_v: Vector3, k: float) -> Array:
	var out: Array = []
	var axis := tip_v.normalized() if tip_v.length() > 1e-6 else Vector3.UP
	for mi in rig.node.find_children("*", "MeshInstance3D", true, false):
		var mat := (mi as MeshInstance3D).material_override
		if mat != null and mat.has_meta("tuft"):
			continue
		var box := (mi as MeshInstance3D).get_aabb()
		var xf := chain(mi, rig.node)
		var lo := INF
		var hi := -INF
		var r := 0.0
		for c in 8:
			var p := xf * (box.position + box.size * Vector3(c & 1, (c >> 1) & 1, (c >> 2) & 1)) * k
			var s := p.dot(axis)
			lo = minf(lo, s)
			hi = maxf(hi, s)
			r = maxf(r, (p - axis * s).length())
		if lo < INF:
			out.append([axis * lo, axis * hi, r])
	return out


## [param rig] moved as [param place] says ([constant PLACE_FIELDS]: centimeters across, up and toward the viewer, degrees turned,
## tipped and leaned, how much bigger): turned and scaled about its own foot, then moved. Nothing for an empty place.
static func moved(rig: PropRig, place: Variant) -> void:
	var p := place_of(place)
	if p.is_empty():
		return
	var xf := rig.node.transform
	var k := float(p.get("scale", 1.0))
	var turn := Basis.from_euler(Vector3(deg_to_rad(float(p.get("tilt", 0.0))), deg_to_rad(float(p.get("turn", 0.0))), deg_to_rad(float(p.get("roll", 0.0)))))
	xf.basis = turn * xf.basis.scaled(Vector3(k, k, k))
	xf.origin += Vector3(float(p.get("x", 0.0)), float(p.get("y", 0.0)), float(p.get("z", 0.0))) * 0.01
	rig.node.transform = xf


## A place as written made safe ([constant PLACE_FIELDS]): each field in its range, those at their default left out.
static func place_of(d: Variant) -> Dictionary:
	var out := {}
	if not (d is Dictionary):
		return out
	for k in PLACE_FIELDS:
		var v: Variant = (d as Dictionary).get(k)
		if not (v is float or v is int):
			continue
		var row: Dictionary = PLACE_FIELDS[k]
		var x := clampf(float(v), float(row["min"]), float(row["max"]))
		if not is_equal_approx(x, float(row["default"])):
			out[k] = x
	return out


## The places a Format block [param block] gives the studio's things: `{role: place}`, each made safe, empty ones left out.
static func places_of(block: Dictionary) -> Dictionary:
	var out := {}
	var src: Dictionary = block.get("places", {}) if block.get("places") is Dictionary else {}
	for role in src:
		if ROLES.has(String(role)):
			var p := place_of(src[role])
			if not p.is_empty():
				out[String(role)] = p
	return out


## Every mesh under [param n] on the camera's own layer.
static func _layer(n: Node) -> void:
	for mi in n.find_children("*", "VisualInstance3D", true, false):
		(mi as VisualInstance3D).layers = 1 << (CAMERA_LAYER - 1)


## The ring light's own light passing round what stands at its middle (everything on [constant CAMERA_LAYER]: the camera, its tripod,
## the ring itself), as a ring of lamps round a lens shines: none of it lit from inside the camera, none of it shading the light.
static func _round_the_lens(n: Node) -> void:
	var own := 1 << (CAMERA_LAYER - 1)
	for l in n.find_children("*", "Light3D", true, false):
		(l as Light3D).light_cull_mask &= ~own
		(l as Light3D).shadow_caster_mask &= ~own


## The key and the fill (the ring light is a prop, and lights itself).
static func _light(root: Node3D) -> void:
	var key := SpotLight3D.new()
	key.name = "Key"
	key.light_color = KEY_COLOR
	key.light_energy = KEY_ENERGY
	key.spot_range = 4.0
	key.spot_angle = 38.0
	key.spot_angle_attenuation = 1.6
	key.shadow_enabled = true
	key.shadow_blur = ShadowFilter.blur(3.0)
	root.add_child(key)
	key.transform = Transform3D(Basis.looking_at(KEY_AIM - KEY_AT, Vector3.UP), KEY_AT)
	var fill := DirectionalLight3D.new()
	fill.name = "Fill"
	fill.light_energy = FILL
	fill.light_color = Color(0.75, 0.82, 1.0)
	root.add_child(fill)
	fill.rotation_degrees = Vector3(-35.0, 160.0, 0.0)


## The viewer's camera for [param geo]: in the chair, looking at the camera.
static func eye_of(geo: Dictionary) -> Transform3D:
	return geo["eye"]
