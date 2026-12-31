extends RefCounted
class_name Bubbled

## Bubbled - a row whose copies let go of bubbles now and then ([constant SCHEMA], a row's `bubbles`): plants under water giving
## off their air, a vent, a wreck. A string near by is seen bubble by bubble, one far off as a thread of light.
##
## EACH THAT DOES IS ON ITS OWN: its numbers are drawn from where it stands, so no two keep time however they were laid, whatever
## they are of. It has a pace of its own, and each round of it is a matter of chance - nothing at all as often as not, or a string
## begun anywhere in it, a few or many, quick or in dribs and drabs. The few that do are the row's, shared out among all its
## kinds.
##
## All of it is one [MultiMesh] a row, moved by shaders/bubbled.gdshader on the show's clock, so it costs a frame nothing here.
## A worker's. Test: tests/world/bubbled_unit.gd.

const SHADER := preload("res://shaders/bubbled.gdshader")
const MOST := 400
const SCHEMA := {"type": "record", "blurb": "Its copies let go of bubbles now and then, a string of them rising from one and then another, near and far: plants under water giving off their air, a vent, a wreck. A few of them, `most`, seldom, each by itself.", "fields": {
	"most": {"type": "whole", "min": 1, "max": MOST, "default": 60,
		"blurb": "How many of its copies do, spread evenly among them."},
	"every": {"type": "seconds", "min": 2.0, "max": 600.0, "default": 14.0,
		"blurb": "How long one of them waits between one string and the next, about (s)."},
	"many": {"type": "whole", "min": 1, "max": 40, "default": 12, "blurb": "How many bubbles a string has at the most."},
	"size": {"type": "centimeters", "min": 0.05, "max": 200.0, "default": 4.0,
		"blurb": "How wide the largest are (m): 0.02 off a leaf, 0.3 out of a wreck."},
	"rise": {"type": "centimeters", "min": 10.0, "max": 40000.0, "default": 900.0,
		"blurb": "How far up they go before they are gone (m)."},
	"speed": {"type": "number", "length": true, "min": 0.1, "max": 5000.0, "default": 40.0,
		"blurb": "How fast they rise (m a second): 0.4."},
	"color": {"type": "color", "default": "#bcd2e6", "blurb": "The light on them: pale where the place is lit, dim in the dark."},
	"up": {"type": "number", "min": 0.0, "max": 1.5, "default": 0.95,
		"blurb": "How far up the copy they leave it, a share of its height."}}}
## How long a string takes to leave (s), and how many times that the slowest does; the least share of its wait that is only
## waiting.
const LEAVES := 2.2
const LINGERS := 2.4
const WAITS := 0.3


## The bubbles of [param copies] of a thing that fills [param box] (m), as [param said] says; null for none. They are
## [param share] of all the row's copies.
static func of(key: String, said: Variant, copies: InstancedProps.Copies, box: AABB, share := 1.0) -> MultiMeshInstance3D:
	if not said is Dictionary or copies.count() == 0:
		return null
	var d: Dictionary = Schema.filled(said, SCHEMA)
	var at := places(copies, box, maxi(roundi(float(d["most"]) * share), 1), float(d["up"]))
	var many := int(d["many"])
	var rise := float(d["rise"]) * 0.01
	var speed := float(d["speed"]) * 0.01
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	mm.mesh = card
	mm.instance_count = at.size() * many
	mm.buffer = strings(at, many)
	var fills := AABB(at[0], Vector3.ZERO)
	for p in at:
		fills = fills.expand(p)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("size", float(d["size"]) * 0.01)
	mat.set_shader_parameter("rise", rise)
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("every", waits(float(d["every"]), rise, speed))
	mat.set_shader_parameter("leaves", LEAVES)
	mat.set_shader_parameter("takes", takes(rise, speed))
	mat.set_shader_parameter("lit", Color.html(String(d["color"])))
	var out := MultiMeshInstance3D.new()
	out.name = key + " bubbles"
	out.multimesh = mm
	out.material_override = mat
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fills.size.y += rise
	out.custom_aabb = fills.grow(rise * 0.15)
	return out


## Where [param most] of [param copies] at the most let go of theirs, [param up] of the way up what fills [param box].
static func places(copies: InstancedProps.Copies, box: AABB, most: int, up: float) -> PackedVector3Array:
	var top := box.get_center()
	top.y = box.position.y + box.size.y * up
	var out := PackedVector3Array()
	var from := mini(most, copies.count())
	for i in from:
		out.append(copies.xforms[int((i + 0.5) * copies.count() / from)] * top)
	return out


## [param many] bubbles at each of [param at], as a [MultiMesh] holds them: each its place, its string's two numbers and how far
## down the string it is.
static func strings(at: PackedVector3Array, many: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in at.size():
		var p := at[i]
		var own := hash(Vector3i((p * 1000.0).round()))
		for j in many:
			out.append_array(PackedFloat32Array([1.0, 0.0, 0.0, p.x, 0.0, 1.0, 0.0, p.y, 0.0, 0.0, 1.0, p.z,
				float(own & 2047) / 2048.0, (j + 0.5) / many, float((own >> 11) & 2047) / 2048.0, 0.0]))
	return out


## How long one waits from one string to the next (s) that is asked to wait [param every]: never less than its bubbles take to be
## gone, so none is cut off on its way.
static func waits(every: float, rise: float, speed: float) -> float:
	return maxf(every, takes(rise, speed) / (1.0 - WAITS) * QUICKEST)


## How long one string is seen at the most (s): the last of it let go, and gone.
static func takes(rise: float, speed: float) -> float:
	return rise / maxf(speed * SLOWEST, 1e-6) + LEAVES * LINGERS


## The slowest bubble beside `speed`, and the soonest one comes round beside `every` (shaders/bubbled.gdshader).
const SLOWEST := 0.75
const QUICKEST := 1.6
