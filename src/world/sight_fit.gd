extends RefCounted
class_name SightFit

## SightFit - where a thing held over a surface stands, picked by what is seen: of the places its row names, the one where most of
## its face is seen, the least is hidden behind it, and what holds it ([Reach]'s chain, its foot along the surface's back) reaches
## it clear of everything standing. A monitor on its arm, a lamp over a page, a sign on a bracket - a recipe's row ([Layout], the
## Dispatch desk's `arm`) says which by its `weights`.
##
## What the caller hands, in the surface's frame (meters):
## - `held`: `{size, face, grip}` - its box, its face (a width and height on its +z side, or none), and the point its holder takes
##   hold of, all about its middle.
## - `holder`: `{joints, tip, foot: {outline, lo, hi}}` in its own space, its foot at the origin ([method PropRig.chain]).
## - `scene`: `{surface: {w, far, y}, side, standing: {bodies, parts, blocks}, eye, eyes, home, sights, ctx}` - `side` 1 or -1 the
##   way the places run out, `standing` what stands by its name ([method Layout.part_at], [method Layout.blocks_at]), `eyes` its
##   close-up's eye (`(middle, normal) -> Vector3`, or none), `home` the whole view (`{aim, eye, fov}`), `sights` what must stay
##   seen ([method Layout.sight]), `ctx` the names its formulas read.
##
## Test: tests/world/sight_fit_unit.gd.

const SCHEMA := {
	"blurb": {"type": "text"},
	"prop": {"type": "key", "blurb": "The role whose make holds it."},
	"chain": {"type": "list", "of": {"type": "key"}, "blurb": "The holder's joints by name, base first."},
	"tip": {"type": "key", "blurb": "The holder's point that takes hold."},
	"foot": {"type": "key", "blurb": "The holder's part that stands on the surface."},
	"wrist": {"type": "record",
		"blurb": "The joints past the tip that turn to the thing held: their `chain`, and the `tip` that meets it.",
		"fields": {"chain": {"type": "list", "of": {"type": "key"}}, "tip": {"type": "key"}}},
	"places": {"type": "record", "required": true,
		"blurb": "Where its middle may be: every one of `x` out from the surface's middle, with every `z` and every height `h` over it.",
		"fields": {"x": {"type": "list", "of": {"type": "number"}}, "z": {"type": "list", "of": {"type": "number"}},
			"h": {"type": "list", "of": {"type": "number"}}}},
	"faces": {"type": "any", "default": "eye", "blurb": "What its face is turned to: `eye`, or a direction [x, y, z]."},
	"turn": {"type": "value", "default": 0.0, "blurb": "Turned off that by up to this many degrees, either way."},
	"grip_back": {"type": "number", "default": 0.0, "blurb": "How far behind its back the holder's tip stops."},
	"foot_from": {"type": "number", "default": 0.0,
		"blurb": "Where along the surface's back the foot is first looked for, out from the middle..."},
	"foot_step": {"type": "number", "default": 0.02, "blurb": "...and every this far from there to the surface's end."},
	"foot_in": {"type": "number", "default": 0.04, "blurb": "How far in from the back edge the foot stands."},
	"foot_end": {"type": "number", "default": 0.04, "blurb": "How far short of the surface's end it is looked for."},
	"margin": {"type": "number", "default": 0.015, "blurb": "The room kept round the foot and the thing held."},
	"clear": {"type": "number", "default": 0.025,
		"blurb": "How far past the held thing's outline, and behind its back, its holder keeps."},
	"thick": {"type": "number", "default": 0.02, "blurb": "Half as thick as the holder is taken to be."},
	"behind": {"type": "number", "default": 0.08, "blurb": "How far past the back edge the holder may lean."},
	"starts": {"type": "list", "of": {"type": "list", "of": {"type": "number"}},
		"blurb": "The poses the holder is bent from: a list of values a joint, every one of each tried with every one of the rest, the first joint's the slowest to change."},
	"weights": {"type": "record", "blurb": "What each fault costs.", "fields": {
		"unreached": {"type": "number", "default": 10000.0, "blurb": "Out of its holder's reach."},
		"in_thing": {"type": "number", "default": 1000.0, "blurb": "In something standing, it or a point of its holder."},
		"reach": {"type": "number", "default": 0.0, "blurb": "A meter from the holder's first joint to its tip."},
		"hidden": {"type": "number", "default": 0.0, "blurb": "All of its face hidden, from the eye or its close-up."},
		"out_of_frame": {"type": "number", "default": 0.0, "blurb": "All of its face out of the whole view."},
		"hides": {"type": "number", "default": 0.0,
			"blurb": "All of what must stay seen hidden behind it, past what each allows, or behind its holder."},
		"chance": {"type": "number", "default": 0.0, "blurb": "Up to this much, drawn."}}},
	"face_points": {"type": "list", "of": {"type": "number"}, "default": [5, 3],
		"blurb": "The points its face is looked at by, across and up..."},
	"face_span": {"type": "list", "of": {"type": "number"}, "default": [0.8, 0.7], "blurb": "...over this share of it."},
	"chain_points": {"type": "number", "default": 8,
		"blurb": "How many steps each stretch of the holder is tried in for what stands..."},
	"held_points": {"type": "number", "default": 16, "blurb": "...and for the thing held."},
	"aspect": {"type": "list", "of": {"type": "number"}, "default": [16, 9], "blurb": "The picture's width and height."},
}


## Row [param row] as it is read: what it leaves out at its default.
static func row_of(row: Dictionary) -> Dictionary:
	return Schema.filled(row, {"type": "record", "fields": SCHEMA})


## Where [param held] stands by row [param row] ([method row_of]) on [param holder] in [param scene], drawn from [param r]: `{xf,
## foot, values, points, bad}` - its middle's place, its holder's foot (x, z), each joint's value, the chain as a line, and what
## it cost. With no free foot or none that reaches, the least bad is still given, its `values` empty where nothing reaches it.
static func place(row: Dictionary, held: Dictionary, holder: Dictionary, scene: Dictionary,
	r: RandomNumberGenerator) -> Dictionary:
	var surface: Dictionary = scene["surface"]
	var eye: Vector3 = scene["eye"]
	var side := float(scene.get("side", 1.0))
	var turn := Layout.value(row["turn"], scene.get("ctx", {}))
	var free := feet(row, holder, scene)
	var chance := float(row["weights"]["chance"])
	var best := {"bad": INF}
	for x: Variant in row["places"]["x"]:
		for z: Variant in row["places"]["z"]:
			for h: Variant in row["places"]["h"]:
				var c := Vector3(side * float(x), float(surface["y"]) + float(h), float(z))
				var to: Vector3 = eye - c if row["faces"] is String \
					else Vector3(row["faces"][0], row["faces"][1], row["faces"][2])
				var b := _facing(to).rotated(Vector3.UP, deg_to_rad(r.randf_range(-turn, turn)))
				var xf := Transform3D(b, c)
				var grip: Vector3 = xf * (held["grip"] as Vector3)
				var foot := Vector2(c.x, float(surface["far"]) + float(row["foot_in"]))
				var near := INF
				for f in free:
					var d := f.distance_to(Vector2(grip.x, grip.z))
					if d < near:
						near = d
						foot = f
				# what it costs by itself first: its holder is bent only for a place that may yet be the best
				var drawn := r.randf() * chance
				var alone := stood(row, held, xf, scene, float(best["bad"])) + drawn
				if alone >= float(best["bad"]):
					continue
				var got := reached(row, holder, held, xf, foot, scene)
				var bad := alone + holding(row, got, scene)
				if bad < float(best["bad"]):
					best = {"xf": xf, "foot": foot, "values": got["values"], "points": got["points"], "bad": bad}
	return best


## The places along the surface's back where [param holder]'s foot stands free.
static func feet(row: Dictionary, holder: Dictionary, scene: Dictionary) -> PackedVector2Array:
	var surface: Dictionary = scene["surface"]
	var out := PackedVector2Array()
	var x := float(row["foot_from"])
	while x < float(surface["w"]) * 0.5 - float(row["foot_end"]):
		var at := Vector2(float(scene.get("side", 1.0)) * x, float(surface["far"]) + float(row["foot_in"]))
		if not foot_meets(row, holder, at, scene):
			out.append(at)
		x += float(row["foot_step"])
	return out


## Whether [param holder]'s foot at [param at] (x, z) meets anything standing.
static func foot_meets(row: Dictionary, holder: Dictionary, at: Vector2, scene: Dictionary) -> bool:
	var foot: Dictionary = holder["foot"]
	var y := float((scene["surface"] as Dictionary)["y"])
	var outline: PackedVector2Array = Transform2D(0.0, at) * (foot["outline"] as PackedVector2Array)
	var grown := Geometry2D.offset_polygon(outline, float(row["margin"]))
	var parts: Dictionary = scene["standing"]["parts"]
	for o: Variant in parts:
		if Layout.meets(grown[0], y + maxf(float(foot["lo"]), 0.0), y + float(foot["hi"]), parts[o]):
			return true
	return false


## How [param holder] bends from its foot at [param foot] to take hold of [param held] standing as [param xf]: `{values, points,
## met}`, from each of the row's `starts` in turn, the first that meets nothing, else the one that meets least; `values` and
## `points` empty where it does not reach.
static func reached(row: Dictionary, holder: Dictionary, held: Dictionary, xf: Transform3D, foot: Vector2,
	scene: Dictionary) -> Dictionary:
	var base := Transform3D(Basis.IDENTITY, Vector3(foot.x, float((scene["surface"] as Dictionary)["y"]), foot.y))
	var to: Vector3 = base.affine_inverse() * (xf * (held["grip"] as Vector3))
	var best := {"values": PackedFloat32Array(), "points": PackedVector3Array(), "met": 1 << 30}
	for start in _poses(row["starts"]):
		var values := Reach.solved(holder["joints"], holder["tip"], to, start)
		if values.is_empty():
			continue
		var points: PackedVector3Array = base * Reach.points(holder["joints"], holder["tip"], values)
		var met := meets(row, points, scene) + through(row, points, held, xf)
		if met < int(best["met"]):
			best = {"values": values, "points": points, "met": met}
		if met == 0:
			break
	return best


## How many points along [param points] (a chain as a line) are in something standing, past the surface's ends or too far behind
## it.
static func meets(row: Dictionary, points: PackedVector3Array, scene: Dictionary) -> int:
	var surface: Dictionary = scene["surface"]
	var bodies: Dictionary = scene["standing"]["bodies"]
	var parts: Dictionary = scene["standing"]["parts"]
	var thick := float(row["thick"])
	var n := 0
	for p in _along(points, int(row["chain_points"])):
		if p.z < float(surface["far"]) - float(row["behind"]) or absf(p.x) > float(surface["w"]) * 0.5:
			n += 1
			continue
		var round := Layout.box(Vector2(p.x - thick, p.z - thick), Vector2(p.x + thick, p.z + thick))
		for o: Variant in bodies:
			if (bodies[o] as AABB).grow(thick).has_point(p) and Layout.meets(round, p.y - thick, p.y + thick, parts[o]):
				n += 1
	return n


## How many points along [param points] are in [param held] standing as [param xf], or before its back within its outline (and
## `clear` round it): none, and it is held from behind.
static func through(row: Dictionary, points: PackedVector3Array, held: Dictionary, xf: Transform3D) -> int:
	var back := xf.affine_inverse()
	var half: Vector3 = (held["size"] as Vector3) * 0.5
	var clear := float(row["clear"])
	var n := 0
	for q in _along(points, int(row["held_points"])):
		var p: Vector3 = back * q
		n += int(absf(p.x) < half.x + clear and absf(p.y) < half.y + clear and p.z > -half.z - clear)
	return n


## What [param held] standing as [param xf] costs, held as [param got] ([method reached]), by the row's `weights`.
static func misfit(row: Dictionary, held: Dictionary, xf: Transform3D, got: Dictionary, scene: Dictionary) -> float:
	return stood(row, held, xf, scene) + holding(row, got, scene)


## What its holder bent as [param got] ([method reached]) costs: out of reach, in things, its length from its first joint,
## what must stay seen behind it.
static func holding(row: Dictionary, got: Dictionary, scene: Dictionary) -> float:
	var weights: Dictionary = row["weights"]
	var points: PackedVector3Array = got["points"]
	if points.is_empty():
		return float(weights["unreached"])
	var bad := int(got["met"]) * float(weights["in_thing"]) + points[0].distance_to(points[points.size() - 1]) \
		* float(weights["reach"])
	var hides := float(weights["hides"])
	if hides > 0.0:
		var thick := float(row["thick"])
		var beams: Array = []
		for i in points.size() - 1:
			var along := points[i + 1] - points[i]
			if along.length() > 0.001:
				beams.append(Layout.block(AABB(Vector3(-thick, -thick, 0), Vector3(thick * 2.0, thick * 2.0, along.length())),
					Transform3D(_facing(along), points[i])))
		for s: Variant in scene["sights"]:
			bad += Layout.hidden(beams, s) * hides
	return bad


## What [param held] standing as [param xf] costs by itself: in something, its face hidden or out of the picture, what must stay
## seen behind it. Past [param beat] it stops counting.
static func stood(row: Dictionary, held: Dictionary, xf: Transform3D, scene: Dictionary, beat := INF) -> float:
	var weights: Dictionary = row["weights"]
	var standing: Dictionary = scene["standing"]
	var bodies: Dictionary = standing["bodies"]
	var size: Vector3 = held["size"]
	var margin := float(row["margin"])
	var block := Layout.block(AABB(-size * 0.5, size), xf)
	var flat := PackedVector2Array()
	var lo := INF
	var hi := -INF
	for i in 8:
		var w: Vector3 = xf * (block["box"] as AABB).get_endpoint(i)
		flat.append(Vector2(w.x, w.z))
		lo = minf(lo, w.y)
		hi = maxf(hi, w.y)
	var grown := Geometry2D.offset_polygon(Geometry2D.convex_hull(flat), margin)
	var room := (block["world"] as AABB).grow(margin)
	var met := 0
	for o: Variant in bodies:
		met += int(room.intersects(bodies[o]) and Layout.meets(grown[0], lo - margin, hi + margin, standing["parts"][o]))
	var bad := met * float(weights["in_thing"])
	if bad >= beat:
		return bad
	var hides := float(weights["hides"])
	if hides > 0.0:
		for s: Variant in scene["sights"]:
			bad += maxf(Layout.hidden([block], s) - float(s["most"]), 0.0) * hides
	var face: Vector2 = held.get("face", Vector2.ZERO)
	if face == Vector2.ZERO:
		return bad
	var pts := PackedVector3Array()
	var across := int(row["face_points"][0])
	var up := int(row["face_points"][1])
	for i in across:
		for j in up:
			var at := Vector2(float(i) / maxf(across - 1, 1.0) - 0.5, float(j) / maxf(up - 1, 1.0) - 0.5)
			pts.append(xf * Vector3(at.x * float(row["face_span"][0]) * face.x, at.y * float(row["face_span"][1]) * face.y,
				size.z * 0.5 + 0.001))
	var hidden := float(weights["hidden"])
	if hidden > 0.0:
		var eyes: Array = [scene["eye"]]
		var close: Callable = scene.get("eyes", Callable())
		if close.is_valid():
			eyes.append(close.call(xf * Vector3(0, 0, size.z * 0.5), xf.basis.z))
		for eye: Variant in eyes:
			var mine := Layout.sight(pts, eye, "held", 0.0)
			for o: Variant in bodies:
				bad += Layout.hidden(standing["blocks"][o], mine) * hidden
	if float(weights["out_of_frame"]) > 0.0:
		bad += (1.0 - Layout.in_frame(pts, scene["home"], float(row["aspect"][0]) / float(row["aspect"][1]))) \
			* float(weights["out_of_frame"])
	return bad


## Every pose of [param starts] (a list of values a joint), the first joint's the slowest to change.
static func _poses(starts: Array) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = [PackedFloat32Array()]
	for joint: Array in starts:
		var next: Array[PackedFloat32Array] = []
		for pose in out:
			for v: Variant in joint:
				var longer := pose.duplicate()
				longer.append(float(v))
				next.append(longer)
		out = next
	return out


## A thing's turn with its +z toward [param to], upright where it can be.
static func _facing(to: Vector3) -> Basis:
	var d := to.normalized()
	return Basis.looking_at(-d, Vector3.UP if absf(d.y) < 0.99 else Vector3.BACK)


## Points along the line [param points], [param steps] steps to each stretch of any length.
static func _along(points: PackedVector3Array, steps: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in points.size() - 1:
		if points[i].distance_to(points[i + 1]) > 0.001:
			for k in steps + 1:
				out.append(points[i].lerp(points[i + 1], float(k) / steps))
	return out
