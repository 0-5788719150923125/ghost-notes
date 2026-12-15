extends RefCounted
class_name BoundBlock

## BoundBlock - a block of leaves seen in section: one side of a bound book as it lies open, from the spine out to its fore-edge,
## under the leaf lying on it ([method BoundSection.profile]) - its head and tail in the look of paper's edges, its fore-edge the
## ramp its fanned leaves end on, its top and its end at the spine in the gutter's dark, so where a leaf lifts the binding's
## shadow shows and never the boards. How far it keeps under the leaf is a row ([constant SCHEMA]); the lengths are the book's
## units, a page 1 wide.
##
## A BLOCK CASTS BY A CASTER OF ITS OWN ([method caster], the drawn one casts nothing): a candle's shadow is drawn true only of
## small triangles ([ShadowCasters]), and a block's faces are as long as it is.
##
## Test: tests/world/bound_block_unit.gd, tests/format/popup_check.gd.

const SCHEMA := {"type": "record", "fields": {
	"under": {"type": "number", "min": 0.0, "max": 0.1, "default": 0.002,
		"blurb": "How far under its leaf its head and tail stop, so the two never fight for one surface."},
	"dark_under": {"type": "number", "min": 0.0, "max": 0.1, "default": 0.004,
		"blurb": "How much further under it its top keeps, clear of where the leaf passes over it."},
	"inside": {"type": "number", "min": 0.0, "max": 0.1, "default": 0.003,
		"blurb": "How far inside the leaves' outer edge its fore-edge stands."},
	"dark": {"type": "color", "default": "#4d3826", "blurb": "The gutter's dark: what shows of it between two leaves."},
	"step": {"type": "number", "min": 0.005, "max": 1.0, "default": 0.04, "blurb": "The longest step of what casts its shadow."}}}

var under := 0.002
var step := 0.04
var _deep := 1.0
var _floor := 0.0
var _past := 0.0
var _dark_under := 0.004
var _inside := 0.003
var _dark: StandardMaterial3D
static var _caster_mat: StandardMaterial3D = null


## Blocks [param deep] deep along the spine, standing on [param floor], each beginning [param past] short of the spine as its leaf
## does.
func _init(row: Dictionary, deep: float, floor: float, past: float) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	under = float(r["under"])
	step = float(r["step"])
	_dark_under = float(r["dark_under"])
	_inside = float(r["inside"])
	_deep = deep
	_floor = floor
	_past = past
	_dark = StandardMaterial3D.new()
	_dark.albedo_color = Color.html(String(r["dark"]))
	_dark.roughness = 1.0


## A block under [param parent], nothing in it yet: drawn, casting nothing itself, and under it what casts its shadow in its place
## (as [method ShadowCasters.cut_under] leaves a caster).
static func stood(parent: Node3D, called: String) -> MeshInstance3D:
	var block := MeshInstance3D.new()
	block.name = called
	block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.set_meta("shadow_twin", true)
	var cast := MeshInstance3D.new()
	cast.name = "ShadowTwin"
	cast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if _caster_mat == null:
		_caster_mat = StandardMaterial3D.new()
		_caster_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_caster_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cast.material_override = _caster_mat
	cast.set_meta("shadow_of", true)
	block.add_child(cast)
	parent.add_child(block)
	return block


## [param block] ([method stood]) made the block on side [param side] (-1 left, 1 right) in section [param prof], its paper's
## edges [param look], and what casts its shadow with it.
func fill(block: MeshInstance3D, side: float, prof: BoundSection.Profile, look: Material) -> void:
	var drawn := mesh(side, prof)
	drawn.surface_set_material(0, look)
	block.mesh = drawn
	(block.get_child(0) as MeshInstance3D).mesh = caster(side, prof)


## Where point [param p] of a block's section lies on side [param side], [param in_by] inside it and [param down] under it: never
## past the spine nor under the floor.
func _at(side: float, p: Vector2, in_by: float, down: float) -> Vector2:
	return Vector2(side * maxf(p.x - _past - in_by, 0.0), _floor + maxf(p.y - down, 0.0))


## The block on side [param side] in section [param prof], solid from its leaf to the floor all the way in to the spine: its two
## ends and its fore-edge the first surface, its top and its end at the spine, where the other block's meets it, the second.
func mesh(side: float, prof: BoundSection.Profile) -> ArrayMesh:
	var half := _deep * 0.5
	var tops := PackedVector2Array()
	for p in prof.top:
		tops.append(_at(side, p, 0.0, under))
	var fore := PackedVector2Array()
	for p in prof.fore:
		fore.append(_at(side, p, _inside, under))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)       # (each face flat: an end and the fore-edge meet at a corner, never a rounding)
	for z: float in [-half, half]:
		var out := Vector3(0.0, 0.0, signf(z))
		for i in tops.size() - 1:
			Faced.quad(st, Vector3(tops[i].x, _floor, z), Vector3(tops[i + 1].x, _floor, z), _on(tops[i + 1], z), _on(tops[i], z),
				out)
		# (what lies past the top leaf's edge, out to the ramp)
		var foot := Vector3(fore[0].x, _floor, z)
		for j in fore.size() - 1:
			Faced.quad(st, foot, _on(fore[j + 1], z), _on(fore[j], z), foot, out)
	for j in fore.size() - 1:
		Faced.quad(st, _on(fore[j], -half), _on(fore[j + 1], -half), _on(fore[j + 1], half), _on(fore[j], half),
			Vector3(side, 0.5, 0.0))
	st.generate_normals()
	var made := st.commit()
	var dark := SurfaceTool.new()
	dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	dark.set_smooth_group(-1)
	var down := Vector2(0.0, _dark_under)
	for i in tops.size() - 1:
		Faced.quad(dark, _on(tops[i] - down, -half), _on(tops[i + 1] - down, -half), _on(tops[i + 1] - down, half),
			_on(tops[i] - down, half), Vector3.UP)
	Faced.quad(dark, _on(tops[0], -half), Vector3(tops[0].x, _floor, -half), Vector3(tops[0].x, _floor, half), _on(tops[0], half),
		Vector3(-side, -0.2, 0.0))
	dark.generate_normals()
	dark.commit(made)
	made.surface_set_material(1, _dark)
	return made


static func _on(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


## What casts the shadow of the block on side [param side] in section [param prof] ([method mesh]'s own shape): its top, its
## fore-edge and its two ends as a grid no step of which is longer than its `step`, its points alone.
func caster(side: float, prof: BoundSection.Profile) -> ArrayMesh:
	var half := _deep * 0.5
	# the block's outline in section, from the spine over its top and down its fore-edge
	var line := PackedVector2Array()
	for i in prof.top.size():
		_carry(line, _at(side, prof.top[i], 0.0, under), i == prof.top.size() - 1)
	for p in prof.fore:
		_carry(line, _at(side, p, _inside, under), true)
	var tall := 0.0
	for p in line:
		tall = maxf(tall, p.y - _floor)
	var pts := PackedVector3Array()
	var idx := PackedInt32Array()
	# its top and fore-edge, row by row along the spine
	var rows := ceili(_deep / step)
	for k in rows + 1:
		for p in line:
			pts.append(_on(p, lerpf(-half, half, float(k) / float(rows))))
	_grid(idx, 0, rows, line.size())
	# its two ends, each column of the outline cut from the floor up
	var ups := maxi(1, ceili(tall / step))
	for z: float in [-half, half]:
		var base := pts.size()
		for j in ups + 1:
			for p in line:
				pts.append(Vector3(p.x, lerpf(_floor, p.y, float(j) / float(ups)), z))
		_grid(idx, base, ups, line.size())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## [param line] carried on to [param p] in steps no longer than its `step`; a point nearer the last than half a step is left out
## unless [param always].
func _carry(line: PackedVector2Array, p: Vector2, always: bool) -> void:
	if line.is_empty():
		line.append(p)
		return
	var from := line[line.size() - 1]
	var gap := from.distance_to(p)
	if gap < step * 0.5 and not always:
		return
	var steps := maxi(1, ceili(gap / step))
	for i in range(1, steps + 1):
		line.append(from.lerp(p, float(i) / float(steps)))


## The triangles of a grid of [param rows] rows of [param n] points each, from point [param base], into [param idx].
static func _grid(idx: PackedInt32Array, base: int, rows: int, n: int) -> void:
	for k in rows:
		for i in n - 1:
			var a := base + k * n + i
			idx.append_array(PackedInt32Array([a, a + 1, a + n + 1, a, a + n + 1, a + n]))
