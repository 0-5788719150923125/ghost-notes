extends RefCounted
class_name HungLines

## HungLines - a net of lines ([LineNet]) drawn: every span a copy of one strip of few faces, bent where it is drawn
## (shaders/hung_line.gdshader) and blown a little by the world's one wind. A copy ([method copies_of]) is its line itself: its
## x from end to end, its y how far its middle hangs, its z the level ground's z, so any net is one mesh and a few numbers a line.
##
## Lines are gathered in squares, each let go past where its longest is gone; they cast no shadow, being thinner than one is
## drawn.
##
## Test: tests/world/line_net_unit.gd.

const SHADER := preload("res://shaders/hung_line.gdshader")
## How many pieces a line is drawn in.
const PIECES := 12
## How far across a square of them is (m).
const SQUARE := 1.6
## How far off each sort is gone by, m for each m it is long (the shader's `fades`), and a square's the farthest of them.
const FADES := Vector4(90.0, 35.0, 90.0, 35.0)
## The least a line's middle is told to hang, so which way is down is never lost (m).
const HANG_LEAST := 1e-5
const COLOR := Color("#26221f")


static var _strip: ArrayMesh = null
static var _lock := Mutex.new()


## The strip every line is drawn from: along x from -0.5 to 0.5, its box as deep as a line hangs.
static func strip() -> ArrayMesh:
	_lock.lock()
	if _strip == null:
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		for i in PIECES:
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var t := (i + c.x) / PIECES
				# (where it really hangs, so the box round it is its own)
				v.append(Vector3(t - 0.5, 4.0 * t * (1.0 - t), (c.y - 0.5) * 0.02))
				uv.append(Vector2(t, c.y))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_TEX_UV] = uv
		_strip = ArrayMesh.new()
		_strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		MadeOf.tell(_strip, [Mesh.PRIMITIVE_TRIANGLES, arrays, 0])
	var out := _strip
	_lock.unlock()
	return out


## Net [param net]'s lines as copies (m), each of color [param colors] in turn of its own number (none: a dark cord).
static func copies_of(net: LineNet.Net, colors: PackedColorArray = []) -> InstancedProps.Copies:
	var out := InstancedProps.Copies.new()
	for i in net.count():
		var sag := net.sag[i] * 0.01
		var arch := sag < 0.0
		out.add(_between(net.a[i] * 0.01, net.b[i] * 0.01, Vector3.DOWN
			* (minf(sag, -HANG_LEAST) if arch else maxf(sag, HANG_LEAST)),
			Vector3.BACK), colors[int(net.own[i] * 997.0) % colors.size()] if not colors.is_empty() else COLOR, net.thick * 0.01,
			net.own[i], float(net.sort[i]) + (8.0 if arch else 0.0))
	return out


static func _between(a: Vector3, b: Vector3, hang: Vector3, south: Vector3) -> Transform3D:
	return Transform3D(Basis(b - a, hang, south * 0.01), (a + b) * 0.5)


## Copies [param copies] with their ends where [param ribbon] has them, each hanging toward its ground there.
static func bent(copies: InstancedProps.Copies, ribbon: Ribbon) -> InstancedProps.Copies:
	var out := InstancedProps.Copies.new()
	for i in copies.count():
		var xf := copies.xforms[i]
		var half := xf.basis.x * 0.5
		var f := ribbon.frame(xf.origin.z * 100.0).basis
		out.add(_between(ribbon.point(xf.origin - half), ribbon.point(xf.origin + half), f * xf.basis.y, f * Vector3.BACK),
			copies.tint[i], copies.glow[i], copies.own[i], copies.lit[i])
	return out


## What row [param p] hung, drawn, on [param ribbon] where there is one: told as [CityLights] reads a row's node.
static func node_of(p: Distribution.Placed, ribbon: Ribbon = null) -> Node3D:
	var out := drawn(bent(p.lines, ribbon) if ribbon != null else p.lines)
	out.name = "%s lines" % p.key
	for k: Array in [["member", "lines"], ["name", "lines"], ["glow", 0.0], ["windows", false], ["copies", p.lines.count()]]:
		out.set_meta(String(k[0]), k[1])
	return out


# How far off a line of sort [param sort] is gone by, for each of its length.
static func _fade(sort: float) -> float:
	return FADES.x if fmod(sort, 8.0) in [float(LineNet.TRUNK), float(LineNet.OVER)] else FADES.y


## The nodes drawing [param copies], a square of them each and those soon gone apart from the rest.
static func drawn(copies: InstancedProps.Copies) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Lines"
	var squares := {}
	for i in copies.count():
		var at := copies.xforms[i].origin
		var fade := _fade(copies.lit[i])
		var key := Vector4i(floori(at.x / SQUARE), floori(at.y / SQUARE), floori(at.z / SQUARE), int(fade))
		if not squares.has(key):
			squares[key] = PackedInt32Array()
		var list: PackedInt32Array = squares[key]
		list.append(i)
		squares[key] = list
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("fades", FADES)
	for key: Vector4i in squares:
		var which: PackedInt32Array = squares[key]
		var told := PackedFloat32Array()
		told.resize(which.size() * 20)
		var longest := 0.0
		var n := 0
		for i in which:
			var xf := copies.xforms[i]
			var b := xf.basis
			longest = maxf(longest, b.x.length())
			var sort := copies.lit[i]
			var c := copies.tint[i].srgb_to_linear()
			for v: float in [b.x.x, b.y.x, b.z.x, xf.origin.x, b.x.y, b.y.y, b.z.y, xf.origin.y, b.x.z, b.y.z, b.z.z, xf.origin.z,
					c.r, c.g, c.b, 1.0, copies.glow[i], copies.own[i], fmod(sort, 8.0), 1.0 if sort >= 8.0 else 0.0]:
				told[n] = v
				n += 1
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = strip()
		mm.instance_count = which.size()
		mm.buffer = told
		MadeOf.tell(mm, told)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = longest * float(key.w) + SQUARE
		holder.add_child(mmi)
	return holder
