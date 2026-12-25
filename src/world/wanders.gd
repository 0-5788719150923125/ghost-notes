extends RefCounted
class_name Wanders

## Wanders - a row whose copies wander through the air, each about the place it stands ([constant SCHEMA], a row's `wanders`):
## spores, dust, embers, lights far off. Its layout says where they are and how many. WHAT WANDERS IS A SPECK, never a body
## ([method alive], [method bodied]): it turns no way it goes and takes no steps, so a thing with legs slides about. What lives is
## a small agent ([SmallAgent]), and a row that has one wander is refused as it is written. A part named `wing` beats in the
## places that were written so. All of it is the copies' shaders' (shaders/wanders.gdshaderinc) on the show's clock, so a thousand
## cost no more than a thousand that stand.
##
## Pure but for the materials it tells. Test: tests/world/city_stages_unit.gd.

const WINGS := {"wing": true, "wings": true}
const SCHEMA := {"type": "record", "blurb": "Its copies wander through the air about where they stand: spores, dust, embers, flakes. `lift` them off what they stand on. Nothing alive: a moth, a beetle, a fish is a small agent, never a row.", "fields": {
	"reach": {"type": "centimeters", "min": 0.1, "max": 800.0, "default": 12.0,
		"blurb": "How far from its place each goes (m)."},
	"speed": {"type": "number", "length": true, "min": 0.0, "max": 200.0, "default": 4.0,
		"blurb": "How fast (m a second): spores 1, embers 5."},
	"up": {"type": "fraction", "default": 0.6, "blurb": "How much of that is up and down."},
	"beats": {"type": "number", "min": 0.0, "max": 30.0, "default": 0.0, "blurb": "For what has wings (a part `wing`, spread to both sides of the middle, its front toward +z): how many times a second they beat, and it faces the way it goes. A great slow butterfly 1.2; 0 it has none and turns no way."},
	"opens": {"type": "angle", "min": 0.0, "max": 90.0, "default": 65.0, "blurb": "How far its wings swing (degrees)."},
	"flashes": {"type": "fraction", "default": 0.0,
		"blurb": "How much its light goes down between one flash and the next: 0 steady, 0.9 a firefly."},
	"every": {"type": "seconds", "min": 0.2, "default": 3.0, "blurb": "How long one flash to the next is (s)."}}}


## How far from alike two sides of a thing may be, a share of its width.
const ALIKE := 0.04


## Which rows of [param file] have a living thing wander, `[row, thing]` each: one whose wings beat, or a thing [param body_of]
## (its key -> whether it has a body, [method bodied]) says is no speck.
static func alive(file: Variant, body_of: Callable) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	var rows: Variant = (file as Dictionary).get("distributions") if file is Dictionary else null
	for r: Variant in rows if rows is Array else []:
		var row := DataPath.record(r)
		if not row.get("wanders") is Dictionary:
			continue
		for m: Variant in row["members"] if row.get("members") is Array else []:
			var thing := String(DataPath.record(m).get("thing", ""))
			if float((row["wanders"] as Dictionary).get("beats", 0.0)) > 0.0 or bool(body_of.call(thing)):
				out.append(PackedStringArray([String(row.get("key", "")), thing]))
	return out


## Whether a thing whose parts fill [param boxes] has a body: parts in pairs either side of its middle - legs, wings, eyes - and a
## front unlike its back. A flake, a grain or a tuft has no such pairs; a lantern has, and is the same from behind.
static func bodied(boxes: Array[AABB]) -> bool:
	if boxes.size() < 3:
		return false
	var whole := boxes[0]
	for b in boxes:
		whole = whole.merge(b)
	var near := whole.size.length() * ALIKE
	var pairs := false
	var behind := true
	for b in boxes:
		pairs = pairs or absf(b.get_center().x) > near and _beside(boxes, b, Vector3(-1.0, 1.0, 1.0), near)
		behind = behind and _beside(boxes, b, Vector3(1.0, 1.0, -1.0), near)
	return pairs and not behind


# Whether one of [param boxes] is where [param box] is seen in a mirror [param flip]
static func _beside(boxes: Array[AABB], box: AABB, flip: Vector3, near: float) -> bool:
	var at := box.get_center() * flip
	for b in boxes:
		if b.get_center().distance_to(at) < near and (b.size - box.size).length() < near:
			return true
	return false


## Whether the part named [param part] is a wing.
static func is_wing(part: String) -> bool:
	return not ColorSets.part_for(part, WINGS).is_empty()


## The materials under [param node], a row's copies, told how they wander as [param said] says; nothing where it says nothing.
static func tell(node: Node, said: Variant) -> void:
	if not said is Dictionary:
		return
	var d: Dictionary = Schema.filled(said, SCHEMA)
	var reach := float(d["reach"]) * 0.01
	for mat in CityLights.mats_of(node):
		mat.set_shader_parameter("wander_by", Vector4(reach, float(d["speed"]) * 0.01, float(d["up"]), float(d["beats"])))
		mat.set_shader_parameter("wander_light", Vector2(float(d["flashes"]), float(d["every"])))
		mat.set_shader_parameter("wander_opens", deg_to_rad(float(d["opens"])))
	_wide(node, reach)


# (none is left out of the picture for standing outside it while it has wandered in)
static func _wide(node: Node, reach: float) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).extra_cull_margin = reach
	for c in node.get_children():
		_wide(c, reach)
