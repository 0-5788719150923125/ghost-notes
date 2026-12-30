extends RefCounted
class_name RowMirrors

## RowMirrors - a row's copies polished enough to see somebody in ([constant SCHEMA], a row's `mirrors`), each with a
## [MirrorGlass] on its face (+z, or its top): for the one or two things a camera comes right up to, since what one shows is drawn
## again.
##
## [method of] says where they go, on a worker and as plain data a stage is kept by; [method opened] makes them, on the app's
## thread. Test: tests/world/row_mirrors_unit.gd.

const MOST := 3
const SCHEMA := {"type": "record", "blurb": "For one thing or two with a round polished face, that a camera comes right up to: what passes before that face is seen in it, so one that is behind the camera is known by its reflection.", "fields": {
	"across": {"type": "fraction", "default": 0.9, "blurb": "How much of its width the polished face is."},
	"tint": {"type": "color", "default": "#ffe2ac", "blurb": "The color of the metal: all that is seen in it takes it."},
	"up": {"type": "toggle", "default": false,
		"blurb": "That its polished face is its top: a looking-glass lying on its back, a still pool, that shows the underside of what goes over it."},
	"whole": {"type": "toggle", "default": false,
		"blurb": "All that is before it is seen in it, the ground and what stands there, and not only the creatures and the crystals: truer, and that much drawn twice while it is in the frame."}}}
## The end of the name of what holds them.
const NAMED := " mirrors"
## The visual layer of what glows ([method shown]), seen in one beside the creatures that carry a light ([constant
## PropBody.LIT_LAYER]).
const SHINES := 1 << 11
const SEEN := (1 << 10) | SHINES


## Where the glasses of [param copies] of a thing that fills [param box] (m) go, as [param said] says; null for none.
static func of(key: String, said: Variant, copies: InstancedProps.Copies, box: AABB) -> Node3D:
	if not said is Dictionary or copies.count() == 0:
		return null
	var d: Dictionary = Schema.filled(said, SCHEMA)
	var out := Node3D.new()
	out.name = key + NAMED
	var faces: Array[Transform3D] = []
	var up := bool(d["up"])
	var wide := minf(box.size.x, box.size.z if up else box.size.y) * 0.5 * float(d["across"])
	var c := box.get_center()
	var at := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, box.end.y, c.z)) if up \
		else Transform3D(Basis.IDENTITY, Vector3(c.x, c.y, box.end.z))
	for k in mini(copies.count(), MOST):
		faces.append(copies.xforms[k] * at * Transform3D(Basis.from_scale(Vector3.ONE * wide), Vector3.ZERO))
	out.set_meta("faces", faces)
	out.set_meta("tint", String(d["tint"]))
	out.set_meta("whole", bool(d["whole"]))
	return out


## Drawing [param node] of what throws a light seen in a mirror as well.
static func shown(node: Node) -> void:
	for n in node.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).layers |= SHINES


## The glasses of all under [param root], made.
static func opened(root: Node) -> Array[MirrorGlass]:
	var out: Array[MirrorGlass] = []
	for n in root.find_children("*" + NAMED, "Node3D", false, false):
		for old in n.get_children():
			old.free()
		for at: Transform3D in n.get_meta("faces", []):
			var glass := MirrorGlass.new()
			n.add_child(glass)
			glass.transform = at
			glass.made(Color.html(String(n.get_meta("tint", "#ffffff"))), 0xfffff if bool(n.get_meta("whole", false)) else SEEN)
			out.append(glass)
	return out
