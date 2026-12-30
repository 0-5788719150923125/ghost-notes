extends RefCounted
class_name Falling

## Falling - rain or snow, or under water bubbles rising or threads of slime hanging, at every distance from an eye at once, as an Environment card's Rain and
## snow says ([constant Surroundings.FALLING_FIELDS]): single drops close by, the air full of them over the streets, and past
## those whole curtains, thick in some places and thin in others, closing in the farther the eye looks.
##
## THE NEAR AND THE MIDDLE are drops with places of their own ([constant BOXES], each a box about the eye filled over and over:
## a drop that leaves one side comes in at the other, so a few thousand are rain without end, and each passes the eye as a thing
## in the world does), drawn by `falling_drops.gdshader`. THE FAR is curtains a line of sight goes through on its way
## (`falling_far.gdshader`, the whole frame, behind what stands nearer). Both fall at a speed of their own under the place's one
## wind and follow from the show's clock alone.
##
## Lengths here are true meters, turned by a place's scale. Pure but for the nodes it makes; drawn by [FallingPart].
##
## Test: tests/world/falling_unit.gd.

const DROPS := preload("res://shaders/falling_drops.gdshader")
const CURTAINS := preload("res://shaders/falling_far.gdshader")
## Each box of drops about the eye: its name on the card, how wide it is (m), how many drops fill it at the most, and how large
## one is drawn beside a true one, so that a far one is a wisp of many.
const BOXES := [{"key": "near", "wide": 14.0, "most": 6000, "big": 1.3},
	{"key": "middle", "wide": 70.0, "most": 18000, "big": 3.5},
	{"key": "middle", "wide": 300.0, "most": 26000, "big": 10.0}]
## How fast rain and snow come down (m/s), how wide one is (m), and how long a picture's shutter draws a drop out (s).
const RAIN := {"falls": 8.5, "wide": 0.006, "shutter": 0.035}
const SNOW := {"falls": 1.3, "wide": 0.035, "shutter": 0.0}
## Bubbles rise (a fall below 0), drawn as snow is but each a ring.
const BUBBLES := {"falls": -0.9, "wide": 0.014, "shutter": 0.0}
## Threads hang, hardly sinking, each a curled string that slowly bends, as wide as this from end to end at the most.
const THREADS := {"falls": 0.035, "wide": 0.17, "shutter": 0.0}
## The most over one place.
const MOST := 4

static var _meshes := {}


## One fall of rain or snow as it stands, worked out of its element.
class Fall:
	var snow := false
	var bubbles := false
	var threads := false
	var amount := 0.5
	var near := 0.5
	var middle := 0.5
	var far := 0.5
	var scale := 1.0
	var speed := 1.0
	var patches := 0.4
	var patch := 500.0
	var reach := 2500.0
	var strays := 0.5
	var seed := 0

	## How much of its drops box [param k] holds, 0 to 1.
	func share(k: int) -> float:
		return clampf((near if String(BOXES[k]["key"]) == "near" else middle) * (0.25 + amount), 0.0, 1.0)


## The falls of block [param spec] in use, [constant MOST] at the most.
static func of(spec: Dictionary) -> Array[Fall]:
	var out: Array[Fall] = []
	for el: Dictionary in Surroundings.in_use(spec, "air"):
		if String(el["kind"]) == "falling" and out.size() < MOST:
			out.append(stands(Surroundings.values_of(el), int(el["seed"])))
	return out


## Values [param v] on number [param seed] as they stand.
static func stands(v: Dictionary, seed: int) -> Fall:
	var f := Fall.new()
	f.bubbles = String(v.get("what", "rain")) == "bubbles"
	f.threads = String(v.get("what", "rain")) == "threads"
	f.snow = String(v.get("what", "rain")) == "snow" or f.bubbles or f.threads
	f.seed = seed
	for k: String in ["amount", "near", "middle", "far", "scale", "speed", "patches", "patch", "reach", "strays"]:
		f.set(k, float(v.get(k, f.get(k))))
	return f


## How fast [param f] comes down (true m/s).
static func pace(f: Fall) -> float:
	return float(_like(f)["falls"]) * f.speed


## The drops of box [param k] of [param f] as one node, [param per] true meters to a meter of its place's model.
static func drops(f: Fall, k: int, per: float) -> MultiMeshInstance3D:
	var box: Dictionary = BOXES[k]
	var node := MultiMeshInstance3D.new()
	node.name = "Drops %d" % (k + 1)
	node.multimesh = _mesh(int(box["most"]))
	var mat := ShaderMaterial.new()
	mat.shader = DROPS
	var like := _like(f)
	var wide := float(box["wide"]) * sqrt(f.scale) / per
	mat.set_shader_parameter("wide", wide)
	mat.set_shader_parameter("inner", 0.0 if k == 0 else float((BOXES[k - 1] as Dictionary)["wide"]) / float(box["wide"]) * 0.5)
	mat.set_shader_parameter("size", float(like["wide"]) * float(box["big"]) * f.scale / per)
	mat.set_shader_parameter("long", absf(pace(f)) * float(like["shutter"]) * sqrt(float(box["big"]) * f.scale) / per)
	mat.set_shader_parameter("falls", pace(f) / per)
	mat.set_shader_parameter("snow", f.snow)
	mat.set_shader_parameter("ring", f.bubbles)
	mat.set_shader_parameter("thread", f.threads)
	mat.set_shader_parameter("strays", f.strays)
	mat.set_shader_parameter("salt", f.seed * 7 + k)
	node.material_override = mat
	node.custom_aabb = AABB(Vector3.ONE * -1e4, Vector3.ONE * 2e4)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## The curtains of [param f] beyond its drops.
static func curtains(f: Fall, per: float) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	var node := SkyLook.quad(mat, CURTAINS)
	node.name = "Curtains"
	mat.set_shader_parameter("lattice", FogLayers.lattice())
	mat.set_shader_parameter("per", per)
	mat.set_shader_parameter("reach", f.reach)
	mat.set_shader_parameter("patch_wide", f.patch)
	mat.set_shader_parameter("patches", f.patches)
	mat.set_shader_parameter("falls", pace(f))
	mat.set_shader_parameter("grain", 1.0 / f.scale)
	mat.set_shader_parameter("snow", f.snow)
	mat.set_shader_parameter("salt", float(absi(f.seed) % 997))
	return node


static func _like(f: Fall) -> Dictionary:
	return BUBBLES if f.bubbles else THREADS if f.threads else SNOW if f.snow else RAIN


static func _mesh(most: int) -> MultiMesh:
	if not _meshes.has(most):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var card := QuadMesh.new()
		card.size = Vector2.ONE
		mm.mesh = card
		mm.instance_count = most
		for i in most:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
		_meshes[most] = mm
	return _meshes[most]
