extends FormatPart
class_name RidePart

## RidePart - what a set is aboard and the wind over it (next/formats_as_data.md): each thing's moving parts ([Props.build]'s
## `movers`) swung, leaned and turned as the ride ([Rides]) and the wind ([Winds]) move them - a hanging thing's weight swung, a
## rock tipped on the edge of what it rests on, a turn about the up - inside its thing, so the light and its shadows follow; and
## what the eye's mount gives aboard it (`ride_give`). Planned before anything stands on the set, its wind the set's light's; a
## function of show time ([method tick]).
##
## Test: tests/world/ride_unit.gd.

## What the set is aboard ([method Rides.plan]), or {} for a set standing still.
var ride := {}
## The set's wind ([method Winds.plan]): its light's, or still air - shared by the light, the air and the work.
var wind := {}
## What moves with the ride and the wind: `[{node, r, pivot, into, kind, at, contact}]`.
var movers: Array = []
## [member ride] as a frame reads it ([method Rides.Plan.of]), made again when the ride is another.
var _plan: Rides.Plan = null


## The set aboard what [param told] says ([method Rides.plan], drawn from [param seed]; {}: standing still), nothing on it yet.
func board(told: Dictionary, seed: int) -> void:
	ride = Rides.plan(told, seed)
	movers = []


## A thing's moving parts ([param b], [method Props.build]'s, standing as [param node]), made ready to answer the ride and the
## wind: each one's oscillator ([method Rides.responder], from how far it reaches as it stands - the thing's size and scale
## counted), where it is held, the turn from the set's space into its thing's, and where it stands (for the wind's eddies). Past
## [constant Rides.MAX_MOVERS] on a set, a thing's stand as built.
func take_movers(b: Dictionary, node: Node3D) -> void:
	var into := node.transform.basis.orthonormalized().inverse()
	var sized := float(b.get("sized", 1.0)) * node.transform.basis.get_scale().x
	var inner: Node3D = node.get_child(0) if node.get_child_count() > 0 else node
	for m: Variant in b.get("movers", []):
		if movers.size() >= Rides.MAX_MOVERS:
			return
		var md: Dictionary = m
		var move: Dictionary = md["move"]
		var pivot: Vector3 = md["pivot"]
		movers.append({"node": md["node"], "pivot": pivot, "into": into, "kind": String(move["kind"]),
			"r": Rides.responder(ride, move, float(md["reach"]) * sized, int(md["salt"])),
			"at": node.transform * (inner.transform * pivot), "contact": md.get("contact", PackedVector3Array())})


## Every moving part at show time [param t] ([method Rides.pose]): turned about where it is held - a lean about the level axis
## square to it (a hanging thing's weight swung that way, a rock tipped on the edge of what it rests on furthest the way it leans
## - [method Props._contact]), a turn about the up.
func tick(t: float) -> void:
	if _plan == null or not is_same(_plan.src, ride):
		_plan = Rides.Plan.of(ride)
	for md: Dictionary in movers:
		var node: Node3D = md["node"]
		if not is_instance_valid(node):
			continue
		if not (md.get("rt") is Rides.Responder):
			md["rt"] = Rides.Responder.of(md["r"])
		var pose := Rides.posed(_plan, wind, md["rt"], t, md["at"])
		var lean: Vector2 = pose["lean"]
		var into: Basis = md["into"]
		var kind := String(md["kind"])
		var pivot: Vector3 = md["pivot"]
		var rot := Basis.IDENTITY
		var turn := float(pose["turn"])
		if absf(turn) > 1e-7:
			rot = Basis(Vector3.UP, turn)
		# a lean toward d turns its top (or, hanging, its weight) toward d: about up x d
		var axis := Vector3(lean.y, 0.0, -lean.x) * (-1.0 if kind == "swing" else 1.0)
		var a := axis.length()
		if a > 1e-7:
			rot = Basis((into * (axis / a)).normalized(), a) * rot
			var contact: PackedVector3Array = md["contact"]
			if kind == "rock" and not contact.is_empty():
				var d := into * Vector3(lean.x, 0.0, lean.y)
				var far := -INF
				for c in contact:
					if c.dot(d) > far:
						far = c.dot(d)
						pivot = c
		node.transform = Transform3D(rot, pivot - rot * pivot)


## What the eye's mount gives at show time [param t] aboard the ride ([method Rides.camera]): a faint buzz, a quick nod at a jolt.
func ride_give(t: float) -> Vector3:
	return Rides.camera(ride, t)
