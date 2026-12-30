extends Node3D
class_name Fountain

## Fountain - water that is really thrown and falls (`world.fountains`, [constant SCHEMA]): every drop of a jet leaves its nozzle
## at the speed that carries it as high and as far as is asked and goes by gravity alone, so a jet is one bright rope where it is
## fast and comes apart into drops as it falls; what lands leaps again, small, and rings the pool. Over the lip of a bowl it hangs
## in a thin sheet that ripples and tears.
##
## A drop's place is worked out from the show's clock by shaders/fountain_drops.gdshader, so a frame costs the app's thread
## nothing and a scrub, a render and the live show agree. Its pool is a disc of its own a little over whatever basin stands there.
##
## Test: tests/world/fountain_unit.gd.

const DROPS := preload("res://shaders/fountain_drops.gdshader")
const POOL := preload("res://shaders/fountain_pool.gdshader")
const SHEET := preload("res://shaders/fountain_sheet.gdshader")
const JET := {"type": "record", "fields": {
	"ring": {"type": "number", "length": true, "min": 0.0, "default": 0.0,
		"blurb": "How far from the middle its nozzles stand (m); 0 one in the middle."},
	"count": {"type": "whole", "min": 1, "max": 64, "default": 1, "blurb": "How many nozzles, evenly round."},
	"high": {"type": "number", "length": true, "default": 0.5, "blurb": "How high over `at` they stand (m)."},
	"up": {"type": "number", "length": true, "min": 0.001, "default": 2.0,
		"blurb": "How high over its nozzle the water climbs (m)."},
	"lands": {"type": "number", "length": true, "min": 0.0, "default": 1.0,
		"blurb": "How far from the middle it comes down (m)."},
	"down": {"type": "number", "length": true, "default": 0.0,
		"blurb": "How high over `at` that is (m): the pool's own level, or a bowl's."},
	"turn": {"type": "degrees", "min": -360.0, "default": 0.0, "blurb": "How far round the first nozzle is."},
	"beats": {"type": "fraction", "default": 0.0,
		"blurb": "How far it rises and sinks, slowly, each nozzle after the one beside it: 0 steady."}}}
const FALL := {"type": "record", "fields": {
	"ring": {"type": "number", "length": true, "min": 0.0, "required": true,
		"blurb": "How wide the bowl is whose lip it goes over (m, from the middle)."},
	"high": {"type": "number", "length": true, "required": true, "blurb": "How high over `at` that lip is (m)."},
	"down": {"type": "number", "length": true, "default": 0.0, "blurb": "How high over `at` the water it falls into is (m)."},
	"out": {"type": "number", "length": true, "min": 0.0, "default": 0.12, "blurb": "How far out from the lip it lands (m)."}}}
const SCHEMA := {"type": "list", "of": {"type": "record", "fields": {
	"key": {"type": "key", "required": true, "blurb": "Its name."},
	"at": {"type": "list", "length": true, "of": {"type": "number"}, "required": true,
		"blurb": "The middle of its pool, at the water's own level, [x, y, z] (m)."},
	"pool": {"type": "number", "length": true, "min": 0.0, "default": 2.0,
		"blurb": "How far its water reaches from the middle (m)."},
	"jets": {"type": "list", "of": JET, "default": [], "blurb": "What it throws up."},
	"falls": {"type": "list", "of": FALL, "default": [], "blurb": "What hangs over the lips of its bowls."},
	"color": {"type": "color", "default": "#e8fbff", "blurb": "The light in its drops."},
	"deep": {"type": "color", "default": "#0f8f9c", "blurb": "The color of its pool, lit from under."},
	"glows": {"type": "number", "min": 0.0, "max": 8.0, "default": 0.6, "blurb": "How brightly the pool is lit from under."},
	"bright": {"type": "number", "min": 0.0, "max": 8.0, "default": 1.0, "blurb": "How bright its drops are."}}},
	"default": [],
	"blurb": "Fountains whose water is thrown and falls as water does: jets, bowls that spill over, a pool that rings where it lands."}

## How many drops are in the air in one second of a jet's flight, how many leap again where one lands, and the most in all.
const A_SECOND := 420
const LEAPS := 26
const MOST := 40000
const G := 9.81
const ROUND := 72
const DOWN := 10

var _mats: Array[ShaderMaterial] = []


## The fountains of [param world] (a place's `world`, drawn), a true meter [param meter] meters of its model.
static func fountains(world: Dictionary, meter: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for said: Variant in (world["fountains"] if world.get("fountains") is Array else []):
		if said is Dictionary:
			var f := Fountain.new()
			f._laid(Schema.filled(said, SCHEMA["of"]), meter)
			out.append(f)
	return out


## How fast water leaves a nozzle that climbs [param up] over it and comes down [param drop] under it [param far] off, by gravity
## [param g]: how fast along and up, and how long it is in the air.
static func thrown(up: float, drop: float, far: float, g: float) -> Vector3:
	var v := sqrt(2.0 * g * up)
	var t := v / g + sqrt(2.0 * maxf(up + drop, 0.0) / g)
	return Vector3(far / t, v, t)


func _laid(d: Dictionary, meter: float) -> void:
	name = "%s fountain" % d["key"]
	var at: Array = d["at"]
	position = Vector3(at[0], at[1], at[2]) * 0.01
	var g := G * meter
	var rows := PackedFloat32Array()
	var lands := PackedVector4Array()
	var tall := 0.0
	for jet: Dictionary in d["jets"]:
		var j: Dictionary = Schema.filled(jet, JET)
		var ring := float(j["ring"]) * 0.01
		var high := float(j["high"]) * 0.01
		var down := float(j["down"]) * 0.01
		var to := float(j["lands"]) * 0.01
		var v := thrown(float(j["up"]) * 0.01, high - down, to - ring, g)
		tall = maxf(tall, high + float(j["up"]) * 0.01)
		var n := int(j["count"])
		var each := mini(int(v.z * A_SECOND), MOST / maxi(n * (d["jets"] as Array).size(), 1))
		for i in n:
			var a := deg_to_rad(float(j["turn"])) + TAU * i / n
			var way := Vector3(sin(a), 0.0, cos(a))
			for k in each + LEAPS:
				var leaps := k >= each
				var p := way * (to if leaps else ring) + Vector3.UP * (down if leaps else high)
				var u := (k - each + 0.5) / LEAPS if leaps else (k + 0.5) / each
				# (each a transform whose columns hold where it goes and how fast, its place the nozzle's)
				rows.append_array(PackedFloat32Array([
					way.x, v.x, float(i) / n, p.x,
					way.z, v.y, float(j["beats"]), p.y,
					1.0 if leaps else 0.0, v.z, 0.0, p.z,
					fposmod((rows.size() / 16 + 1) * 0.6180339887, 1.0), u, fposmod((rows.size() / 16 + 1) * 0.7548776662, 1.0),
						0.0]))
			if absf(down) < 0.05 * meter + 0.02 * float(d["pool"]) * 0.01 and lands.size() < 24:
				lands.append(Vector4(way.x * to, way.z * to, v.z, fposmod(i * 0.618, 1.0)))
	var pool := float(d["pool"]) * 0.01
	if rows.size() > 0:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var card := QuadMesh.new()
		card.size = Vector2.ONE
		mm.mesh = card
		mm.instance_count = rows.size() / 16
		mm.buffer = rows
		var drops := MultiMeshInstance3D.new()
		drops.name = "Drops"
		drops.multimesh = mm
		drops.material_override = _made(DROPS,
			{"g": g, "meter": meter, "lit": Color.html(String(d["color"])), "bright": float(d["bright"])})
		drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drops.custom_aabb = AABB(Vector3(-pool, -0.2 * meter, -pool) * 1.3,
			Vector3(pool * 2.6, tall * 1.3 + 0.4 * meter, pool * 2.6))
		add_child(drops)
	for fall: Dictionary in d["falls"]:
		_hung(Schema.filled(fall, FALL), d, meter)
	if pool > 0.0:
		var disc := MeshInstance3D.new()
		disc.name = "Pool"
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * pool * 2.0
		disc.mesh = plane
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.material_override = _made(POOL, {"pool": pool, "meter": meter, "deep": Color.html(String(d["deep"])),
			"lit": Color.html(String(d["color"])), "glows": float(d["glows"]), "lands": lands, "many": lands.size()})
		add_child(disc)


# The sheet over the lip of one bowl: a skirt that leaves it level and falls.
func _hung(f: Dictionary, d: Dictionary, meter: float) -> void:
	var ring := float(f["ring"]) * 0.01
	var high := float(f["high"]) * 0.01
	var down := float(f["down"]) * 0.01
	var out := float(f["out"]) * 0.01
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in DOWN + 1:
		var k := float(i) / DOWN
		for j in ROUND + 1:
			var a := TAU * j / ROUND
			var way := Vector3(sin(a), 0.0, cos(a))
			st.set_uv(Vector2(a * ring / meter, k * (high - down) / meter))
			st.set_uv2(Vector2(k, float(j) / ROUND))
			st.set_normal((way * (high - down) + Vector3.UP * out).normalized())
			# (as far out as it has had time to go: the root of how far it has fallen)
			st.add_vertex(way * (ring + out * sqrt(k)) + Vector3.UP * lerpf(high, down, k))
	for i in DOWN:
		for j in ROUND:
			var a := i * (ROUND + 1) + j
			for k: int in [a, a + 1, a + ROUND + 1, a + 1, a + ROUND + 2, a + ROUND + 1]:
				st.add_index(k)
	var node := MeshInstance3D.new()
	node.name = "Sheet"
	node.mesh = st.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = _made(SHEET, {"lit": Color.html(String(d["color"])), "bright": float(d["bright"]),
		"falls": (high - down) / meter})
	add_child(node)


func _made(shader: Shader, with: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for k: String in with:
		mat.set_shader_parameter(k, with[k])
	_mats.append(mat)
	return mat


## As it is at show time [param t].
func tick(t: float, _gone: float) -> void:
	for m in _mats:
		m.set_shader_parameter("clock", fmod(t, 3600.0))
