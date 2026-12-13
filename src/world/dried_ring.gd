extends RefCounted
class_name DriedRing

## DriedRing - the ring a wet foot leaves as it dries: a thin, uneven, dull rim with a gap where it never was wet, and the arc of
## an older one a little off it ([method mesh]), laid a hair over the top beside the thing that left it ([method laid]). Opaque
## and matte, lit and shadowed as the top is: a translucent disc catches none of a lamp's light and reads as glass.
##
## Test: tests/world/dried_ring_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"blurb": {"type": "text"},
	"under": {"type": "key", "required": true, "blurb": "The thing that left it."},
	"color": {"type": "color", "default": "#4c3321"},
	"rough": {"type": "number", "default": 0.95},
	"off": {"type": "meters", "default": 0.014, "blurb": "How far off the thing's foot it dried, so it shows beside it."},
	"wide": {"type": "list", "of": {"type": "number"}, "default": [0.0022, 0.0016],
		"blurb": "Its rim's width where it is thinnest, and how much wider it swells, on a ring 37.5 mm round (m)."},
	"gap": {"type": "number", "default": 0.25, "blurb": "Half as wide as the gap where it never was wet (radians)."},
	"salt": {"type": "text", "default": "ring", "blurb": "What its draws are salted with: another, another ring."}}}

## The ring the shape is drawn at (m): a mug's foot.
const ROUND := 0.0375


## The ring row [param row] ([constant SCHEMA]) leaves on [param on] by its thing, whose foot is [param radius] round, drawn from
## [param seed].
static func laid(row: Dictionary, on: StoodOn, radius: float, seed: int) -> MeshInstance3D:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	var salt := String(r["salt"])
	var off := Vector2.from_angle(float(hash([seed, salt]) % 628) / 100.0) * float(r["off"])
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	ring.mesh = mesh(r, hash([seed, salt + " shape"]))
	ring.material_override = Wires.plain(Color.html(String(r["color"])), float(r["rough"]))
	ring.position = on.over(on.at_of(String(r["under"])) + off, 0.0004)
	ring.scale = Vector3.ONE * (radius / ROUND)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ring


## The ring's shape, flat and facing up, [constant ROUND] round, and the older arc's, from [param seed].
static func mesh(row: Dictionary, seed: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var gap_at := r.randf() * TAU
	var older := Vector2(r.randf_range(-0.014, 0.014), r.randf_range(-0.014, 0.014))
	var from := r.randf() * TAU
	var arc := r.randf_range(1.6, 2.6)
	var phase := r.randf() * TAU
	var wide: Array = row["wide"]
	var widths := Vector2(float(wide[0]), float(wide[1]))
	_arc(st, Vector2.ZERO, ROUND, 0.0, TAU, phase, 1.0, widths, gap_at, float(row["gap"]))
	_arc(st, older, ROUND - 0.001, from, arc, phase, 0.6, widths, 0.0, 0.0)
	return st.commit()


static func _arc(st: SurfaceTool, c: Vector2, rad: float, a0: float, span: float, phase: float, weight: float, widths: Vector2,
		gap_at: float, gap: float) -> void:
	var n := int(96.0 * span / TAU)
	for i in n:
		var t0 := a0 + span * float(i) / float(n)
		var t1 := a0 + span * float(i + 1) / float(n)
		if gap > 0.0 and absf(angle_difference(t0, gap_at)) < gap:
			continue
		var in0 := rad + 0.0012 * sin(t0 * 3.0 + phase)
		var in1 := rad + 0.0012 * sin(t1 * 3.0 + phase)
		var p := PackedVector2Array([Vector2.from_angle(t0) * in0 + c,
			Vector2.from_angle(t0) * (in0 + _width(t0, phase, weight, widths)) + c,
			Vector2.from_angle(t1) * in1 + c, Vector2.from_angle(t1) * (in1 + _width(t1, phase, weight, widths)) + c])
		# clockwise from above (Godot's front)
		for k: int in [0, 2, 1, 1, 2, 3]:
			st.add_vertex(Vector3(p[k].x, 0.0, p[k].y))


## How wide the rim is at angle [param t]: thin, swelling and thinning round the ring, an older one thinner.
static func _width(t: float, phase: float, weight: float, widths: Vector2) -> float:
	var w := widths.x + widths.y * (0.5 + 0.5 * sin(t * 2.0 + phase * 0.7)) + 0.0006 * sin(t * 7.0 + phase)
	if weight < 1.0:
		w *= weight * (0.5 + 0.5 * sin(t * 1.3 + phase))
	return maxf(w, 0.0004)
