extends RefCounted
class_name RowLights

## RowLights - the light that a row's copies throw on what is round them ([constant SCHEMA], a row's `light`): a torch on a cave's
## wall, a lantern over a stall, a thing that shines by itself. A copy's own glow lights nothing but itself; this does.
##
## Pure but for its nodes. A worker's. Test: tests/world/city_stages_unit.gd.

## The most a row throws, however many it is asked for.
const MOST := 200
const SCHEMA := {"type": "record", "blurb": "The light each copy throws on what is round it: a torch, a lantern, a thing that shines. For the few that matter, up to `most`: lamps by the hundred glow by `lit` and light nothing.", "fields": {
	"color": {"type": "color", "default": "#ffb469", "blurb": "Its color."},
	"reach": {"type": "centimeters", "min": 4.0, "max": 4000.0, "default": 60.0, "blurb": "How far it goes (cm)."},
	"bright": {"type": "number", "min": 0.0, "max": 12.0, "default": 1.0,
		"blurb": "How bright it is: 1 as bright a third of the way out as daylight is."},
	"up": {"type": "number", "min": 0.0, "max": 1.5, "default": 0.9,
		"blurb": "How far up the copy it is, a share of its height."},
	"most": {"type": "whole", "min": 1, "max": MOST, "default": 80,
		"blurb": "The most that throw any, spread evenly among the copies."}}}


## The lights of [param copies] of a thing that fills [param box] (m), as [param said] says ([constant SCHEMA]); null for none.
static func of(said: Variant, copies: InstancedProps.Copies, box: AABB) -> Node3D:
	if not said is Dictionary or copies.count() == 0:
		return null
	var d: Dictionary = Schema.filled(said, SCHEMA)
	var out := Node3D.new()
	out.name = "Lights"
	var reach := float(d["reach"]) * 0.01
	var foot := box.get_center()
	foot.y = box.position.y + box.size.y * float(d["up"])
	var many := mini(int(d["most"]), copies.count())
	for k in many:
		var light := OmniLight3D.new()
		light.name = "Light%d" % k
		light.position = copies.xforms[int((k + 0.5) * copies.count() / many)] * foot
		light.omni_range = reach
		light.light_color = Color.html(String(d["color"]))
		light.light_energy = float(d["bright"]) * maxf(reach, 0.1)
		light.light_specular = 1.0
		light.shadow_enabled = false
		out.add_child(light)
	return out
