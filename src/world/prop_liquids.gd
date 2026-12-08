extends Node
class_name PropLiquids

## PropLiquids - a built thing's liquids drawn as a work draws them ([WorkPhysics]) wherever no work holds the thing: each the
## inside of the vessel round it, cut at a surface that stays level however the thing is turned, keeps the share of the inside
## it was built with, and sloshes as the thing is moved. It is in every view of a prop ([PropStudio]: the 3D view, its pictures,
## a designer's look at what it made) and in every scene that sets props down and moves them by hand ([PropMakes.made]: a held
## glass, [HeldPiece]). It never pours: a thing turned over keeps its liquid.
##
## Made off the tree from what [method Props.build] handed back ([method of]): a child of the thing's node, kept as the build's
## `liquids`. Once a frame, after the show has posed what moves, it levels each liquid where its vessel stands. A scene that works
## out at show time how a surface leans says so ([method hold]), and the liquid follows it, so a scrub and a render agree. Told
## nothing, it steps its own slosh from how the vessel moves, a frame at a time (a prop turned in the hand). Its surface is a
## liquid's (the shader's: climbing the wall, its lean bent as a sloshing mode, roughened as it moves), and a scene that taps the
## vessel rings it from the wall struck.
##
## The drawing is the work's own, one body for both: the inside as the liquid's mesh ([method inside_mesh]), its shader by how
## clear it is ([method shader]), the inside's tables handed to it ([method cavity]), and the slosh ([method mode], [method
## slosh]).
##
## Test: tests/legacy/bespoke/prop_liquids_check.gd.

## From what clarity a liquid is seen through (the clear shader, under the glass round it): a brew, ink or wine below it keeps
## the opaque body.
const CLEAR := 0.5
## The first sloshing mode's root (an upright cylinder's, w0^2 = g xi / R tanh(xi h / R)), gravity, how much of a slosh a period
## loses here, and the most a surface tips (radians).
const XI := 1.8412
const GRAVITY := 9.81
const DAMP := 0.05
const TIP_MOST := 0.35
## The longest frame a slosh is stepped across (seconds), and the farthest a surface may jump in one (meters): past either (a
## hidden view, a scrub, a thing set somewhere else), the slosh starts again from still.
const STEP_MOST := 0.1
const JUMP_MOST := 0.25
## Runs after the show has posed what moves (the default is 0).
const AFTER_POSES := 100
## The rings a surface carries at once and how long one runs (seconds: the shader's `RING_LIFE`); how high a tap's ring rises at
## the wall for each m/s the tap lands at (meters); and how roughened a surface is for each radian a second it tips, up to the
## most.
const RINGS := 12
const RING_LIFE := 1.6
const RING_RISE := 0.0012
const CHOP := 0.05
const CHOP_MOST := 0.08

const _SHADER := preload("res://shaders/prop_liquid.gdshader")
const _SHADER_CLEAR := preload("res://shaders/prop_liquid_clear.gdshader")


## One liquid in its vessel: the vessel's inside, its holder and its part's place there, the liquid's meshes, the share of the
## inside it fills, its slosh as last stepped, and whether its meshes were last told of any ring.
class _Liquid:
	var vessel: Vessel
	var holder: Node3D
	var xform := Transform3D.IDENTITY
	var meshes: Array[MeshInstance3D] = []
	var share := 0.0
	var d := Vector2.ZERO
	var dd := Vector2.ZERO
	var c1 := Vector3.INF
	var c2 := Vector3.INF
	var rang := false


var _liquids: Array[_Liquid] = []
var _held := false
var _lean := Vector2.ZERO
var _rate := 0.0
var _rings: Array = []
var _time := 0.0


func _ready() -> void:
	# a copy of a node duplicates this with nothing in it: the copy's rig gives it its liquids ([method copy_into])
	process_priority = AFTER_POSES
	set_process(not _liquids.is_empty())


func _process(delta: float) -> void:
	if not _held:
		_time += delta
	for L in _liquids:
		_level(L, delta)


## Built thing [param b]'s liquids ([method Props.build]'s answer, [param materials] the sanitized ones), made ready to draw and
## put under its node; null where it holds none. Each liquid part goes in the smallest hollow part of the thing that holds its
## middle; one in none is left as built. Touches no tree: a worker makes it.
static func of(b: Dictionary, materials: Dictionary) -> PropLiquids:
	var root := b.get("node") as Node3D
	if root == null:
		return null
	var solids: Array = b.get("solids", [])
	var wet: Array = []
	for si in solids.size():
		var m: Variant = materials.get(((solids[si] as Dictionary)["part"] as PropPart).material)
		if m is Dictionary and String((m as Dictionary).get("kind", "")) == "liquid":
			wet.append(si)
	if wet.is_empty():
		return null
	# every hollow part that is not a liquid, its inside and where its part stands in the thing
	var hollow: Array = []
	for si in solids.size():
		if si in wet:
			continue
		var sd: Dictionary = solids[si]
		var f := ShapeField.of(sd["part"], sd["box"])
		if not f.hollow():
			continue
		var vs := Vessel.of(f)
		if vs != null:
			hollow.append({"sd": sd, "vessel": vs, "at": _in(sd["holder"], root) * (sd["xform"] as Transform3D)})
	var out := PropLiquids.new()
	out.name = "Liquids"
	var taken := {}
	for si: Variant in wet:
		var ld: Dictionary = solids[si]
		var at_l := _in(ld["holder"], root) * (ld["xform"] as Transform3D)
		var box: AABB = ld["box"]
		var best := -1
		for k in hollow.size():
			var h: Dictionary = hollow[k]
			var into := (h["at"] as Transform3D).affine_inverse() * (at_l * box.get_center())
			if not taken.has(k) and (h["vessel"] as Vessel).contains(into) \
				and (best < 0 or (h["vessel"] as Vessel).volume < (hollow[best]["vessel"] as Vessel).volume):
				best = k
		if best < 0:
			continue
		taken[best] = true
		var h: Dictionary = hollow[best]
		var L := _Liquid.new()
		L.vessel = h["vessel"]
		L.holder = (h["sd"] as Dictionary)["holder"]
		L.xform = (h["sd"] as Dictionary)["xform"]
		var at_v: Transform3D = h["at"]
		# as full as it was drawn: the share of the inside under its top, upright
		var top := at_v.affine_inverse() * (at_l * Vector3(box.get_center().x, box.end.y, box.get_center().z))
		var up := (at_v.basis.inverse() * Vector3.UP).normalized()
		L.share = L.vessel.share_under(up, top.dot(up))
		var c := at_v * L.vessel.surface_middle(up, L.vessel.level(up, L.share))
		for mi: Variant in ld["meshes"]:
			var mesh := mi as MeshInstance3D
			var mat := mesh.material_override as ShaderMaterial if mesh != null else null
			if mat == null:
				continue
			var to_vessel := at_v.affine_inverse() * _in(mesh, root)
			var inside := inside_mesh(L.vessel, to_vessel.affine_inverse())
			if inside != null:
				mesh.mesh = inside
			shader(mat)
			cavity(mat, L.vessel, to_vessel)
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# as it stands before a frame is drawn (a picture taken at once): its surface where it was drawn
			var mw := _in(mesh, root)
			mat.set_shader_parameter("surface_at", mw.affine_inverse() * c)
			mat.set_shader_parameter("surface_up", (mw.basis.transposed() * Vector3.UP).normalized())
			mat.set_shader_parameter("level_up", (mw.basis.transposed() * Vector3.UP).normalized())
			L.meshes.append(mesh)
		if not L.meshes.is_empty():
			out._liquids.append(L)
	if out._liquids.is_empty():
		out.free()
		return null
	root.add_child(out)
	b["liquids"] = out
	return out


## Whether it draws any liquid.
func any() -> bool:
	return not _liquids.is_empty()


## The most of its vessel's inside any of its liquids fills (0..1), as it was built.
func share() -> float:
	var most := 0.0
	for L in _liquids:
		most = maxf(most, L.share)
	return most


## Whether [param n] holds a mesh a liquid is drawn as: what tips it would carry the inside off the vessel it is cut by.
func holds(n: Node) -> bool:
	for L in _liquids:
		for mesh in L.meshes:
			if is_instance_valid(mesh) and (mesh == n or n.is_ancestor_of(mesh)):
				return true
	return false


## How its surfaces lean now ([param lean], radians toward the set's x and z: each surface's up tips that way, as a work's do)
## and show time [param t], from a scene that works them out at show time: it follows these from now on, never its own steps.
## [param rings] are the taps ringing it now (`[t, toward, speed]`: the show time each landed, the way from its middle to the wall
## struck in the set's space, m/s) and [param rate] how fast it tips (radians a second).
func hold(lean: Vector2, t: float, rings: Array = [], rate := 0.0) -> void:
	_held = true
	_lean = lean
	_time = t
	_rings = rings
	_rate = rate


## Its liquids given to [param other], a copy of its node's ([PropRig]'s copy), each found there by [param found] (`(node) ->
## node`, the copy's node standing where it stands).
func copy_into(other: PropLiquids, found: Callable) -> PropLiquids:
	for L in _liquids:
		var M := _Liquid.new()
		M.vessel = L.vessel
		M.holder = found.call(L.holder)
		M.xform = L.xform
		M.share = L.share
		for mesh in L.meshes:
			M.meshes.append(found.call(mesh) as MeshInstance3D)
		other._liquids.append(M)
	other.set_process(not other._liquids.is_empty())
	return other


## Liquid [param L] levelled where its vessel stands now, sloshing as it is told or, told nothing, as the frame of [param delta]
## seconds moved it.
func _level(L: _Liquid, delta: float) -> void:
	if not is_instance_valid(L.holder) or not L.holder.is_inside_tree():
		return
	var vs := L.vessel
	var xf := L.holder.global_transform * L.xform
	var up := (xf.basis.inverse() * Vector3.UP).normalized()
	var s := vs.level(up, L.share)
	var c_w := xf * vs.surface_middle(up, s)
	var k := pow(absf(xf.basis.determinant()), 1.0 / 3.0)
	var lean := _lean
	var rate := _rate
	if not _held:
		var jumped := L.c1 != Vector3.INF and c_w.distance_to(L.c1) > JUMP_MOST
		if delta <= 0.0 or delta > STEP_MOST or jumped:
			L.c1 = Vector3.INF
			L.c2 = Vector3.INF
			L.d = Vector2.ZERO
			L.dd = Vector2.ZERO
		var a := Vector3.ZERO
		if L.c1 != Vector3.INF and L.c2 != Vector3.INF:
			a = (c_w - 2.0 * L.c1 + L.c2) / (delta * delta)
		L.c2 = L.c1
		L.c1 = c_w
		if delta > 0.0 and delta <= STEP_MOST:
			var w0 := mode(maxf(vs.surface_radius(up, s) * k, 0.003), maxf(vs.depth(up, s) * k, 0.001))
			var got := slosh(L.d, L.dd, Vector2(a.x, a.z) / GRAVITY, w0, delta, DAMP)
			L.d = got[0]
			L.dd = got[1]
			if L.d.length() < 1e-5 and L.dd.length() < 1e-4:
				L.d = Vector2.ZERO
				L.dd = Vector2.ZERO
		lean = L.d
		rate = L.dd.length()
	var n_w := (Vector3.UP + Vector3(lean.x, 0.0, lean.y)).normalized()
	# each tap's ring from the wall it struck, newest first
	var r_w := vs.surface_radius(up, s) * k
	var ring_w: Array[Vector4] = []
	var ring_size := PackedFloat32Array()
	for i in range(_rings.size() - 1, -1, -1):
		var rg: Array = _rings[i]
		var age := _time - float(rg[0])
		var toward := Vector3((rg[1] as Vector3).x, 0.0, (rg[1] as Vector3).z).normalized()
		if age < 0.0 or age > RING_LIFE or toward == Vector3.ZERO or ring_w.size() >= RINGS:
			continue
		var at := c_w + toward * r_w
		ring_w.append(Vector4(at.x, at.y, at.z, float(rg[0])))
		ring_size.append(RING_RISE * float(rg[2]))
	for mesh in L.meshes:
		if not is_instance_valid(mesh):
			continue
		var mat := mesh.material_override as ShaderMaterial
		if mat == null:
			continue
		var mw := mesh.global_transform
		mat.set_shader_parameter("surface_at", mw.affine_inverse() * c_w)
		mat.set_shader_parameter("surface_up", (mw.basis.transposed() * n_w).normalized())
		mat.set_shader_parameter("level_up", (mw.basis.transposed() * Vector3.UP).normalized())
		mat.set_shader_parameter("show_time", _time)
		mat.set_shader_parameter("chop", minf(rate * CHOP, CHOP_MOST))
		if ring_w.is_empty() and not L.rang:
			continue
		var inv := mw.affine_inverse()
		var ra := PackedVector4Array()
		var rs := ring_size.duplicate()
		for rw in ring_w:
			var p := inv * Vector3(rw.x, rw.y, rw.z)
			ra.append(Vector4(p.x, p.y, p.z, rw.w))
		while ra.size() < RINGS:
			ra.append(Vector4(0.0, 0.0, 0.0, -100.0))
			rs.append(0.0)
		mat.set_shader_parameter("ring_at", ra)
		mat.set_shader_parameter("ring_size", rs)
		mat.set_shader_parameter("ring_count", ring_w.size())
	L.rang = not ring_w.is_empty()


## [param n]'s place in [param root]'s own space, through its parents (off the tree as well as on it).
static func _in(n: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != root:
		if at is Node3D:
			xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


# --- the drawing, one body for a work and for this -------------------------------------------------------------------------

## Material [param mat] turned to the liquid's shader: seen through when it is as clear as [constant CLEAR], drawn under the
## glass round it (its glass and it are both seen through, and the nearer of the two is not always the one drawn last).
static func shader(mat: ShaderMaterial) -> void:
	var clarity: Variant = mat.get_shader_parameter("clarity")
	var clear := clarity != null and float(clarity) >= CLEAR
	mat.shader = _SHADER_CLEAR if clear else _SHADER
	mat.render_priority = -1 if clear else 0


## The inside of [param vs] as a mesh, its part's space carried by [param to] into the mesh's own; null where it has none.
static func inside_mesh(vs: Vessel, to: Transform3D) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var geos := Props._shaped(PropPart.of(vs.part_spec()), rng)
	if geos.is_empty():
		return null
	var g: Props.Tris = (geos[0] as Dictionary)["geo"]
	if vs.field.kind == "extrude":
		g.lift(vs.floor_y)
	var nb := to.basis.inverse().transposed()
	for i in g.v.size():
		g.v[i] = to * vs.warp_point(g.v[i])
		g.n[i] = (nb * g.n[i]).normalized()
	return g.mesh()


## The inside of [param vs] handed to liquid shader [param mat] ([method Vessel.shader_tables]), [param to_vessel] carrying the
## mesh's space into the vessel's part space.
static func cavity(mat: ShaderMaterial, vs: Vessel, to_vessel: Transform3D) -> void:
	var tb := vs.shader_tables()
	mat.set_shader_parameter("cavity_xf", Projection(to_vessel))
	mat.set_shader_parameter("cavity_scale", tb["scale"])
	mat.set_shader_parameter("cavity_pivot", tb["pivot"])
	mat.set_shader_parameter("cavity_y", tb["y"])
	mat.set_shader_parameter("cavity_mid", tb["mid"])
	mat.set_shader_parameter("cavity_r", tb["r"])
	mat.set_shader_parameter("cavity_a", tb["a"])
	mat.set_shader_parameter("cavity_known", true)
	var round := true
	for a: float in tb["a"] as PackedFloat32Array:
		round = round and absf(a - (tb["a"] as PackedFloat32Array)[0]) < 1e-4
	mat.set_shader_parameter("cavity_round", round)


## The first sloshing mode's angular frequency of a surface [param r] round over liquid [param depth] deep (meters).
static func mode(r: float, depth: float) -> float:
	return sqrt(GRAVITY * XI / r * tanh(XI * depth / r))


## A surface's tip [param d] and how fast it tips [param dd], [param dt] seconds on in two half steps: a damped ring at its mode
## [param w0], losing [param damp] of a period, driven toward [param drive] (radians: the way the vessel is pushed over gravity,
## its surface rising behind the push), held within [constant TIP_MOST]. `[d, dd]`.
static func slosh(d: Vector2, dd: Vector2, drive: Vector2, w0: float, dt: float, damp: float) -> Array:
	for _sub in 2:
		var h := dt * 0.5
		dd += (-2.0 * damp * w0 * dd - w0 * w0 * (d - drive)) * h
		d += dd * h
	return [d.limit_length(TIP_MOST), dd]
