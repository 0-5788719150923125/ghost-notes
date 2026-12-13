extends RefCounted
class_name Wires

## Wires - the cords of a set that run where they always run, by the rows of a recipe's `wires` ([constant SCHEMA]): from a point
## of one thing's make to a point of another's, each by its `way` - no search, no settling ([CordLay] lays those that must find
## their way). Where a make names no such point the row says where it would be, off its thing's middle.
##
## The ways ([method path]):
## - `sag`: a wire between two points that hangs a little and lies on the top where it would pass under it.
## - `coil`: a spring cord, so many turns, swelling in its middle and bowed aside.
## - `rise`: a wire up from a point into the dark over the set, swaying as it goes.
## - `over`: a stiff lead out of a plug in the back of a thing standing on another, over that one's back edge and down into its
##   back.
##
## Test: tests/world/wires_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"blurb": {"type": "text"},
	"way": {"type": "choice", "options": ["sag", "coil", "rise", "over"], "required": true},
	"from": {"type": "text", "required": true, "blurb": "A thing and a point of its make: `keyboard/cable`."},
	"to": {"type": "text", "blurb": "The same, where it goes; `{side}` in it is `left` or `right` as the wire comes from there."},
	"from_or": {"type": "vec3", "default": [0.0, 0.0, 0.0],
		"blurb": "Off its thing's middle on the top, where its make has no such point; x out from the top's middle."},
	"to_or": {"type": "vec3", "default": [0.0, 0.0, 0.0], "blurb": "The same, of where it goes."},
	"to_off": {"type": "vec3", "default": [0.0, 0.0, 0.0],
		"blurb": "Where it goes in beside that point, in its thing's own space."},
	"radius": {"type": "meters", "default": 0.002},
	"sides": {"type": "whole", "default": 6, "blurb": "How many sides round it has."},
	"points": {"type": "whole", "default": 30, "blurb": "How many stretches it is made of."},
	"color": {"type": "color", "default": "#141416"},
	"rough": {"type": "number", "default": 0.6},
	"sag": {"type": "meters", "default": 0.0, "blurb": "sag: how far its middle hangs under the straight line."},
	"lies": {"type": "meters", "default": 0.003, "blurb": "sag: how high over the top its middle is where it lies on it."},
	"turns": {"type": "number", "default": 10.0, "blurb": "coil: how many turns."},
	"swell": {"type": "meters", "default": 0.008, "blurb": "coil: how wide the turns are in the middle, and how much higher."},
	"bow": {"type": "meters", "default": 0.0, "blurb": "coil: how far aside its middle lies."},
	"short": {"type": "meters", "default": 0.2, "blurb": "rise: how far under the room's ceiling it is lost."},
	"lean": {"type": "meters", "default": 0.5, "blurb": "rise: how far behind its thing it goes as it climbs..."},
	"sway": {"type": "list", "of": {"type": "number"}, "default": [0.05, 0.06],
		"blurb": "rise: ...how far it wanders across and back (m)..."},
	"phase": {"type": "number", "default": 0.0, "blurb": "rise: ...and where in its wander it starts."},
	"out": {"type": "meters", "default": 0.012, "blurb": "over: how far it comes straight out of its plug."}}}


## Row [param row] as it is read: what it leaves out at its default.
static func row_of(row: Dictionary) -> Dictionary:
	return Schema.filled(row, SCHEMA)


## Wire [param row] ([method row_of]) between things standing on [param on], their makes [param rigs] by thing: its path in the
## set's space; [param high] how high the room over the top is, [param box] (for `over`) the box of what its first thing stands
## on, in that thing's own space. Empty where a thing it runs between does not stand.
static func path(row: Dictionary, on: StoodOn, rigs: Dictionary, high: float, box := AABB()) -> PackedVector3Array:
	var from := String(row["from"])
	if not rigs.has(from.get_slice("/", 0)):
		return PackedVector3Array()
	var a := end_at(from, row["from_or"], on, rigs)
	var n := int(row["points"])
	if String(row["way"]) == "rise":
		return rising(a, high - float(row["short"]), row, n, on.place_of((rigs[from.get_slice("/", 0)] as PropRig).node).basis)
	var to := String(row["to"]).format({"side": "right" if on.at_of(from.get_slice("/", 0)).x > 0.0 else "left"})
	var other := to.get_slice("/", 0)
	if not rigs.has(other):
		return PackedVector3Array()
	match String(row["way"]):
		"coil":
			return coiled(a, end_at(to, row["to_or"], on, rigs), float(row["turns"]), float(row["swell"]), float(row["bow"]), n)
		"over":
			var rig: PropRig = rigs[other]
			if not rig.point(to.get_slice("/", 1)) is Vector3 \
				or not (rigs[from.get_slice("/", 0)] as PropRig).point(from.get_slice("/", 1)) is Vector3:
				return PackedVector3Array()
			var off: Array = row["to_off"]
			var jack: Vector3 = rig.point(to.get_slice("/", 1))
			return over(a, jack + Vector3(float(off[0]), float(off[1]), float(off[2])), on.place_of(rig.node), box,
				float(row["radius"]), float(row["out"]))
	return sagging(a, end_at(to, row["to_or"], on, rigs), float(row["sag"]), float(on.top["y"]) + float(row["lies"]), n)


## Where "thing/point" [param end] is, or [param fallback] off where its thing stands, its x out from the top's middle.
static func end_at(end: String, fallback: Array, on: StoodOn, rigs: Dictionary) -> Vector3:
	var key := end.get_slice("/", 0)
	var rig: PropRig = rigs[key]
	var p: Variant = rig.point(end.get_slice("/", 1))
	if p is Vector3:
		return on.place_of(rig.node) * (p as Vector3)
	var o := on.place_of(rig.node).origin
	return Vector3(o.x + float(fallback[0]) * (signf(o.x) if o.x != 0.0 else 1.0), o.y + float(fallback[1]), o.z
		+ float(fallback[2]))


## From [param a] to [param b] in [param n] stretches, hanging [param sag] under the straight line in its middle and lying at
## [param low] where it would go under.
static func sagging(a: Vector3, b: Vector3, sag: float, low: float, n := 24) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n + 1:
		var u := float(i) / float(n)
		var p := a.lerp(b, u)
		p.y -= sag * 4.0 * u * (1.0 - u)
		p.y = maxf(p.y, low)
		out.append(p)
	return out


## A spring cord from [param a] to [param b]: [param turns] round, swelling to [param swell] in its middle and as much higher,
## bowed [param bow] aside.
static func coiled(a: Vector3, b: Vector3, turns: float, swell: float, bow: float, n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var u := float(i) / float(n - 1)
		var p := a.lerp(b, u)
		var ang := u * TAU * turns
		var wide := swell * sin(u * PI)
		p += Vector3(cos(ang) * wide, sin(ang) * wide + swell * sin(u * PI), 0.0)
		p.x += bow * sin(u * PI)
		out.append(p)
	return out


## Up from [param a] to [param top], wandering as [param row] says, turned as its thing is ([param basis]).
static func rising(a: Vector3, top: float, row: Dictionary, n: int, basis := Basis.IDENTITY) -> PackedVector3Array:
	var sway: Array = row["sway"]
	var phase := float(row["phase"])
	var out := PackedVector3Array()
	for i in n:
		var u := float(i) / float(n - 1)
		out.append(a + basis * Vector3(float(sway[0]) * sin(u * 3.0 + phase), u * (top - a.y),
			-u * float(row["lean"]) - float(sway[1]) * sin(u * PI)))
	return out


## A lead from a plug at [param a] down into [param jack] (in the space of what it stands on, which is at [param xf] and fills
## [param box] there): [param out] straight out of its plug, over the back edge and down the back, [param radius] clear of it.
static func over(a: Vector3, jack: Vector3, xf: Transform3D, box: AABB, radius: float, out: float) -> PackedVector3Array:
	var side := xf.basis.x.normalized()
	var back := -xf.basis.z.normalized()
	var tip := xf.affine_inverse() * a
	var edge := xf * Vector3(tip.x + 0.01, box.end.y + radius, box.position.z - 0.004)
	var into := xf * jack
	return CordLay.curve([a, a + side * out, a + side * (out + 0.008) + back * 0.02 + Vector3.DOWN * 0.012, edge,
		edge + back * 0.012 + Vector3.DOWN * 0.03, into + back * 0.012 + Vector3.UP * 0.02, into], 6)


## A cord along [param way], [param radius] round, in [param mat]: no part of the box its thing fills ([constant Layout.THIN]).
static func cord(way: PackedVector3Array, radius: float, sides: int, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := TubeMesh.of(way, radius, sides)
	mesh.set_meta(Layout.THIN, true)
	m.mesh = mesh
	m.material_override = mat
	return m


## A plain surface: [param color], how rough and how metal.
static func plain(color: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m
