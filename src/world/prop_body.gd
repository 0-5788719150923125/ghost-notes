extends RefCounted
class_name PropBody

## PropBody - a small agent whose body is a designed prop ([constant SmallAgent.MAKERS] `prop`, data/small_agents/creature.json):
## the prop of the Dex its value `body` names by its name ([ThingLibrary]; a key of a thing the episode's plan has, `creature_2`,
## is the make playing it there, [PropMakes]) - built off the tree once and drawn by instancing ([InstancedProps]), alone or as a
## school of `many`. A frame tells its [Follower] the agent's spine ([method Follower.follow]); nothing is shown until the prop is
## built, and nothing where the episode has no such thing.
##
## Alone, it is turned the way the middle of its spine goes, banked into the turn and swaying as `sway` says; one designed upright
## (taller than it is long, a squid) stays upright, turned only the way it goes across. Its fins, wings and flippers flap and its
## tail and arms sweep as `beats` and `beat` say, by their parts' names ([method beat_of], prop_common.gdshaderinc `beat_part`). A
## school keeps each one at a place of its own in a long ball round the spine, drawn from the agent's number, so a turn runs back
## through them as a flock's does ([FlockBody]); each darts a little about its place as `restless` says.
##
## One that comes within [constant LENS_CLEAR] of its lengths of the camera shrinks away into its middle, never cut by the lens.
##
## The prop is made a centimeter to the meter, its head toward +z: each one is scaled so its longest side is the agent's
## `length` (a thing designed upright, a squid rising, stays upright).
##
## Test: tests/world/prop_body_unit.gd.

const PROPORTIONS := {"type": "record", "required": true, "blurb": "None: its body is a prop.", "fields": {}}
## A school's halves: aside, up, along (shares of its length), as a flock's ball.
const HALF := Vector3(0.3, 0.16, 0.42)
## How far one sways from side to side at a Sway of 1 (radians).
const SWAY := 0.35
## How many times a second one of [constant SWAY_LONG] sways; a longer one slower.
const SWAY_RATE := 1.6
const SWAY_LONG := 0.1
## How near the lens one may come, in its own lengths, before it shrinks away (whole at twice this): nearer, the lens's near
## plane would cut it into slices.
const LENS_CLEAR := 2.5
## The parts that flap as it goes, about the middle of its body (a wing, a fin, a flipper), and those that sweep from side to
## side (a tail, an arm), by their names ([method ColorSets.part_for]).
const FLAPS := {"wing": true, "wings": true, "fin": true, "fins": true, "flipper": true, "flippers": true}
const SWEEPS := {"tail": true, "tails": true, "fluke": true, "flukes": true, "arm": true, "arms": true, "tentacle": true,
	"tentacles": true}


## How the part named [param part] beats: 1 it flaps, 2 it sweeps, 0 it is still (the shader's `beat_part`).
static func beat_of(part: String) -> int:
	if not ColorSets.part_for(part, FLAPS).is_empty():
		return 1
	return 2 if not ColorSets.part_for(part, SWEEPS).is_empty() else 0


## How long the agent [param values] (staged: centimeters of its model) is first to last (m): one, or the school.
static func reach(values: Dictionary) -> float:
	var one := float(values["length"]) * 0.01
	var n := many(values)
	if n <= 1:
		return one
	return clampf(one * float(values.get("apart", 2.2)) * FlockBody.FILLS * pow(float(n), 1.0 / 3.0), one, FlockBody.LONGEST)


## How many go together.
static func many(values: Dictionary) -> int:
	return clampi(int(values.get("many", 1)), 1, 200)


## Its body is nothing of itself: what is seen is its [Follower].
static func mesh(_values: Dictionary, _proportions: Dictionary) -> ArrayMesh:
	return ArrayMesh.new()


static func material(_values: Dictionary, _proportions: Dictionary) -> ShaderMaterial:
	return ShaderMaterial.new()


## What follows the spine of agent [param values] (staged), [param length] (m) first to last, the episode's thing built for it
## from [param made_of] (`{dir, makes, seed}`: the episode's folder, the set's makes and its number).
static func follows(values: Dictionary, _proportions: Dictionary, length: float, made_of: Dictionary) -> Node3D:
	return Follower.new(values, length, made_of)


## [param values] drawn small on the dark: as many pale shapes as go together, a fish's outline each.
static func picture(values: Dictionary, _proportions: Dictionary, seed: int, img: Image) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var n := mini(many(values), 24)
	var tint := Color.from_string(String(values.get("color", "#ffffff")), Color.WHITE)
	var c := tint.lerp(Color(0.75, 0.8, 0.85), 0.5)
	var w := float(img.get_width())
	var h := float(img.get_height())
	var each := clampf(0.55 * w / sqrt(float(n)), 6.0, w * 0.6)
	for i in n:
		var at := Vector2(w * 0.5, h * 0.5) if n == 1 else Vector2(r.randf_range(0.2, 0.8) * w, r.randf_range(0.25, 0.75) * h)
		_fish(img, at, each, c)


# One outline [param long] pixels long at [param at]: a body and a tail.
static func _fish(img: Image, at: Vector2, long: float, c: Color) -> void:
	var half := long * 0.5
	for x in range(int(at.x - half), int(at.x + half) + 1):
		var u := (float(x) - (at.x - half)) / maxf(long, 1.0)
		var tall := (0.22 * sin(PI * clampf((u - 0.18) / 0.82, 0.0, 1.0)) if u > 0.18 else 0.16 * (0.18 - u) / 0.18) * long
		for y in range(int(at.y - tall), int(at.y + tall) + 1):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
				img.set_pixel(x, y, c)


## The picture the Props card keeps of body [param body] as episode folder [param dir]'s plan makes it ([PropStudio], by its
## hash), drawn to [param size]: null where it has none yet. Any thread.
static func kept_picture(body: String, dir: String, size: Vector2i) -> Image:
	if body.is_empty():
		return null
	var choice := Creatures.make_of(body, dir, {})
	if choice.is_empty():
		choice = {"kept": body}
	var sp := PropMakes.spec(Creatures.ROLE, choice, 0)
	if sp.is_empty():
		return null
	var have := PropStudio.cached(ThingLibrary.hash_of(sp["thing"], sp["materials"]))
	if have.is_empty():
		return null
	var img := (have["image"] as Image).duplicate() as Image
	var fit := minf(float(size.x) / img.get_width(), float(size.y) / img.get_height())
	img.resize(maxi(int(img.get_width() * fit), 1), maxi(int(img.get_height() * fit), 1), Image.INTERPOLATE_BILINEAR)
	img.convert(Image.FORMAT_RGB8)
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	out.fill(Color(0.03, 0.035, 0.06))
	out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), (size - img.get_size()) / 2)
	return out


## Body [param body] (a Dex prop's name, or the key of a thing the episode's plan has) built from [param made_of] (`{dir, makes,
## seed}`) as a copy draws it: `{copied, size}` - its meshes where they stand in it ([method InstancedProps.meshes_of]) and its
## box (m) - or {} where there is none. A worker's.
static func built(body: String, made_of: Dictionary) -> Dictionary:
	var makes: Dictionary = made_of.get("makes", {}) if made_of.get("makes") is Dictionary else {}
	var choice := Creatures.make_of(body, String(made_of.get("dir", "")), makes)
	if choice.is_empty():
		choice = {"kept": body}
	var role := Creatures.ROLE
	var key := body
	var seed := int(made_of.get("seed", 0))
	var sp := PropMakes.spec(role, choice, seed) if not choice.is_empty() else {}
	if sp.is_empty():
		return {}
	var safe := Props.sanitize({"things": [sp["thing"]], "materials": InstancedProps.drawable(sp["materials"])}, ["#ffffff"])
	if (safe["things"] as Array).is_empty():
		return {}
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], hash([seed, key]), false, true)
	var out := {"copied": InstancedProps.meshes_of(b), "size": b["size"]}
	(b["node"] as Node).free()
	return out


## Where one of a school of [param n] keeps, numbered [param i] by [param salt]: a place in a ball one across each way, evenly
## through it however many there are (x aside, y up, z along, each -1 to 1).
static func place_in(i: int, n: int, salt: int) -> Vector3:
	if n <= 1:
		return Vector3.ZERO
	var f := float(i) + 0.5 + float(salt % 997) * 0.001
	var r := pow(fposmod(0.5 + f * 0.8191725134, 1.0), 1.0 / 3.0)
	var b := 1.0 - 2.0 * fposmod(0.5 + f * 0.6710436067, 1.0)
	var a := TAU * fposmod(0.5 + f * 0.5497004779, 1.0)
	var l := sqrt(maxf(1.0 - b * b, 0.0))
	return Vector3(l * cos(a), l * sin(a), b) * r


## The spine [param spine] (head first, [method Flights.spine]) at [param u] (0 its head, 1 its tail): where, which way it goes
## (toward the head) and its bank.
static func along(spine: PackedVector4Array, u: float) -> Array:
	var last := spine.size() - 1
	var at := clampf(u, 0.0, 1.0) * float(last)
	var i := mini(int(floor(at)), last - 1)
	var f := at - float(i)
	var p0 := spine[i]
	var p1 := spine[i + 1]
	var where := Vector3(p0.x, p0.y, p0.z).lerp(Vector3(p1.x, p1.y, p1.z), f)
	var goes := Vector3(p0.x - p1.x, p0.y - p1.y, p0.z - p1.z)
	return [where, goes.normalized() if goes.length() > 1e-6 else Vector3.FORWARD, lerpf(p0.w, p1.w, f)]


## How one is held: at [param where], its head toward [param goes], banked [param bank] and turned [param yaw] off it, scaled by
## [param by] about the middle of its box [param box].
static func held(where: Vector3, goes: Vector3, bank: float, yaw: float, by: float, box: AABB) -> Transform3D:
	var z := goes.rotated(Vector3.UP, yaw).normalized()
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 1e-5 else Vector3.RIGHT
	var y := z.cross(x).normalized()
	var basis := Basis(x, y, z).rotated(z, bank) if absf(bank) > 1e-5 else Basis(x, y, z)
	basis = basis.scaled_local(Vector3.ONE * by)
	return Transform3D(basis, where - basis * box.get_center())


## What follows an agent's spine: its prop drawn once for each that goes together.
class Follower:
	extends Node3D

	var values: Dictionary
	var length := 0.0
	var made_of: Dictionary
	var _box := {}
	var _task := -1
	var _built := {}
	var _copies := InstancedProps.Copies.new()
	var _drawn: Node3D = null
	var _inner: Array[Transform3D] = []
	var _parts: Array[String] = []
	var _places: Array[Vector3] = []
	var _phase := PackedFloat32Array()
	var _upright := false
	var _across := Vector3.BACK      # the way it last went across, for one upright going straight up or down

	func _init(v: Dictionary, long: float, of: Dictionary) -> void:
		values = v
		length = long
		made_of = of
		name = "Prop body"
		var n := PropBody.many(values)
		var salt := int(values.get("seed", 0))
		var tint := Color.from_string(String(values.get("color", "#ffffff")), Color.WHITE)
		for i in n:
			_places.append(PropBody.place_in(i, n, salt))
			_phase.append(fposmod(float(i) * 0.6180339887 + float(salt % 101) * 0.01, 1.0) * TAU)
			_copies.xforms.append(Transform3D.IDENTITY)
			_copies.tint.append(tint)
			_copies.glow.append(0.0)
			_copies.own.append(fposmod(float(i) * 0.7548776662 + 0.5, 1.0))
			_copies.lit.append(1.0)

	func _enter_tree() -> void:
		if _task >= 0 or not _built.is_empty():
			return
		var key := String(values.get("body", ""))
		if key.is_empty():
			return
		var box := _box
		var of := made_of.duplicate(true)
		var make := func() -> void: box["built"] = PropBody.built(key, of)
		if ShowFeed.render_waits():
			make.call()
			_take()
		else:
			_task = WorkerThreadPool.add_task(make, true, "a creature's prop")

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and _task >= 0:
			Workers.release(_task)
			_task = -1

	func _take() -> void:
		var b: Dictionary = _box.get("built", {})
		_box.clear()
		if b.is_empty():
			_built = {"none": true}
			return
		_built = b
		_drawn = InstancedProps.drawn(b, _copies)
		add_child(_drawn)
		var box: AABB = b["size"]
		_upright = box.size.y > maxf(box.size.x, box.size.z)
		var beats := Vector2(float(values.get("beats", 0.0)), deg_to_rad(float(values.get("beat", 0.0))))
		var k := 0
		var meshes := InstancedProps.meshes_of(b)
		for m: Dictionary in meshes:
			_inner.append(m["xform"])
			_parts.append(ColorSets.part_for(m["name"], _copies.parts))
		for c in _drawn.get_children():
			if c is MultiMeshInstance3D and k < meshes.size():
				var mat := (c as MultiMeshInstance3D).material_override as ShaderMaterial
				var how := PropBody.beat_of(String(meshes[k]["name"]))
				if mat != null and how > 0:
					mat.set_shader_parameter("beat_part", how)
					mat.set_shader_parameter("beats", beats)
					mat.set_shader_parameter("beat_inner", Projection(meshes[k]["xform"] as Transform3D))
					mat.set_shader_parameter("beat_hinge", box.get_center())
				k += 1

	## Where the agent is this frame: [param spine] (head first) [param size] (m) long at show time [param t].
	func follow(spine: PackedVector4Array, size: float, t: float) -> void:
		if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			_take()
		if _drawn == null or spine.size() < 2:
			return
		var box: AABB = _built["size"]
		var one := float(values["length"]) * 0.01
		var by := one / maxf(maxf(box.size.x, box.size.y), maxf(box.size.z, 1e-6))
		var n := _places.size()
		var sway := float(values.get("sway", 0.0)) * PropBody.SWAY
		var restless := float(values.get("restless", 0.0))
		var rate := PropBody.SWAY_RATE * sqrt(PropBody.SWAY_LONG / maxf(one, 1e-4))
		for i in n:
			var s := _places[i]
			var ph := _phase[i]
			var u := 0.5 - s.z * PropBody.HALF.z if n > 1 else 0.5
			var on: Array = PropBody.along(spine, u)
			var where: Vector3 = on[0]
			var goes: Vector3 = on[1]
			if n > 1:
				var side := Vector3.UP.cross(goes)
				side = side.normalized() if side.length() > 1e-5 else Vector3.RIGHT
				var up := goes.cross(side).normalized()
				var dart := Vector3(sin(t * 0.9 + ph), sin(t * 1.3 + ph * 1.7), sin(t * 0.7 + ph * 2.3)) * restless * 0.5
				where += side * (s.x * PropBody.HALF.x + dart.x * PropBody.HALF.x) * size \
					+ up * (s.y * PropBody.HALF.y + dart.y * PropBody.HALF.y) * size + goes * dart.z * one
			var yaw := sin(t * TAU * rate + ph) * sway
			if _upright:
				var flat := Vector3(goes.x, 0.0, goes.z)
				if flat.length() > 0.15:
					_across = flat.normalized()
				_copies.xforms[i] = PropBody.held(where, _across, 0.0, yaw, by, box)
			else:
				_copies.xforms[i] = PropBody.held(where, goes, float(on[2]), yaw, by, box)
		# (one at the lens shrinks away into its own middle rather than be sliced by the near plane)
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		if cam != null:
			var clear := maxf(one * PropBody.LENS_CLEAR, cam.near * 4.0)
			var eye := global_transform.affine_inverse() * cam.global_position
			for i in n:
				var xf := _copies.xforms[i]
				var mid := xf * box.get_center()
				var k_near := smoothstep(clear, clear * 2.0, mid.distance_to(eye))
				if k_near < 1.0:
					_copies.xforms[i] = Transform3D(xf.basis.scaled(Vector3.ONE * k_near), mid - xf.basis * box.get_center()
						* k_near)
		var k := 0
		for c in _drawn.get_children():
			if c is MultiMeshInstance3D and k < _inner.size():
				(c as MultiMeshInstance3D).multimesh.buffer = InstancedProps.buffer(_copies, _inner[k], _parts[k])
				k += 1
