extends "res://tests/unit_ok_case.gd"

## A thing's own warps (src/world/props.gd `warps`, src/geometry/deforms.gd): a unit of tests/world/world_units_check.gd
## (`-- --only=thing_warps_unit`)
##
## - a thing of two parts tapered as one: its top part as narrow as the taper says at its height, measured on the whole thing.
##   Control: unwarped, the top part is as wide as written.
## - a twist bends a plain box: built in bands, its top turned.
## - what is written wrong is said ([method Props.wrong]); the warps' words reach the prop designer ([method Props.describe]).

const STUFF := {"grey": {"kind": "painted", "color": "#8090b0"}}
## A tower 10 cm wide and 100 cm tall, a cap 10 cm wide and 10 cm tall on it.
const TOWER := [{"shape": "box", "size": [10, 100, 10], "material": "grey"},
	{"shape": "box", "size": [10, 10, 10], "at": [0, 100, 0], "material": "grey"}]


func _init() -> void:
	_as_one()
	_twisted()
	_written()
	print("thing_warps_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _built(thing: Dictionary) -> Dictionary:
	var safe := Props.sanitize({"things": [thing], "materials": STUFF}, [])
	return Props.build(safe["things"][0], safe["materials"], 1)


## Every point of the built thing's meshes (meters, in the thing).
static func _points(built: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	for mi: Variant in built["meshes"]:
		var m := mi as MeshInstance3D
		for v: Vector3 in (m.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			out.append(m.transform * v)
	return out


## How far out across (x) the points at least [param above] meters up reach.
static func _half_width(pts: PackedVector3Array, above: float) -> float:
	var w := 0.0
	for q in pts:
		if q.y >= above - 1e-4:
			w = maxf(w, absf(q.x))
	return w


func _as_one() -> void:
	var plain := _built({"name": "tower", "parts": TOWER})
	var w0 := _half_width(_points(plain), 1.1)
	_ok(absf(w0 - 0.05) < 0.005, "control: unwarped, the cap's top is as wide as written (%.4f m half)" % w0)
	(plain["node"] as Node).free()
	var warped := _built({"name": "tower", "parts": TOWER, "warps": [{"use": "taper", "by": 0.5}]})
	var pts := _points(warped)
	var top := _half_width(pts, 1.1)
	var base := 0.0
	for q in pts:
		if q.y < 0.001:
			base = maxf(base, absf(q.x))
	_ok(absf(top - w0 * 0.5) < 0.001 and absf(base - w0) < 0.003,
		"tapered as one, the cap's top is half as wide as the base (%.4f, base %.4f)" % [top, base])
	var mid_cap := _half_width(pts, 1.0)
	_ok(mid_cap > top + 0.001, "the cap narrows over its own height too, measured on the whole thing (%.4f at its foot)"
		% mid_cap)
	(warped["node"] as Node).free()


func _twisted() -> void:
	var plain := _built({"name": "column", "parts": [TOWER[0]]})
	var corner := 0.0
	for q in _points(plain):
		if q.y > 0.999:
			corner = maxf(corner, Vector2(q.x, q.z).length())
	(plain["node"] as Node).free()
	var t := _built({"name": "column", "parts": [TOWER[0]], "warps": [{"use": "twist", "by": 45.0}]})
	var pts := _points(t)
	var heights := {}
	for q in pts:
		heights[snappedf(q.y, 0.001)] = true
	_ok(heights.size() > 6, "a twisted box is built in bands (%d heights)" % heights.size())
	var turned := 0.0
	for q in pts:
		if q.y > 0.999:
			turned = maxf(turned, absf(q.x))
	_ok(absf(turned - corner) < 0.002, "its top turned 45°: a corner now straight out across (%.4f of %.4f)" % [turned, corner])
	(t["node"] as Node).free()


func _written() -> void:
	var bad := Props.wrong({"parts": TOWER, "warps": [{"use": "melt"}]}, STUFF)
	_ok(not bad.is_empty() and "warps" in bad[bad.size() - 1], "an unknown warp is said (%s)" % (bad[bad.size() - 1] if not
		bad.is_empty() else "nothing"))
	_ok(Props.wrong({"parts": TOWER, "warps": [{"use": "twist", "by": 20}]}, STUFF).is_empty(), "a warp written right is not")
	_ok("THING WARPS" in Props.describe() and "`curve`" in Props.describe(), "the prop designer is told of a thing's warps")
