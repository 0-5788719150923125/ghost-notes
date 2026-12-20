extends RefCounted
class_name FigureWear

## FigureWear - what a 3D figure wears and carries, each a prop put on as a doll is dressed (next/figures_3d.md): a hat, a coat,
## boots, a sword in its hand, each taken off and swapped for another without touching the body. A figure's `wears` lists them,
## each `{prop, slot, side?, at?, turn?, scale?, layer?}` - `prop` a prop kept in the library ([ThingLibrary]) or `thing` a prop
## written in place (`{thing, materials}`, as the library keeps one), `slot` a row of data/figures/slots.json - and [method
## put_on] builds them onto a built figure ([FigureBuild]), drawn in its look: each surface flat in its prop's own color, inked as
## the body is.
##
## Two fits, as the slot says:
##   - RIGID: built as the prop is (meters, standing on the origin) and set at the slot's joint by the slot's `anchor` (the top,
##     bottom or middle of its box), moved by `at` (centimeters), turned by `turn` (degrees) and sized by `scale`; it rides that
##     joint whole. On its right side (`side: "r"`) it is mirrored.
##   - SKINNED: written as a body's own piece is, around the plain body every figure starts from (data/figures/plain.json:
##     centimeters, facing +z, its own left at +x, feet on y = 0), and FITTED to this body bone by bone ([method fitted]): each
##     point keeps its place along its bone, its distance out from it grown or shrunk by how much thicker this body is there
##     ([method girths], read from its sculpt), so a coat made once fits every body of the class. It follows the slot's joints by
##     how near each point is, and a slot that hangs (`drape`: a skirt) is pushed out over the limbs it names as they move.
##
## Built on a worker as the figure is: nothing here needs the tree. Test: tests/world/figure_wear_unit.gd.

const SLOTS_FILE := "res://data/figures/slots.json"
const PLAIN_FILE := "res://data/figures/plain.json"
## What a figure's wears row keeps.
const OWN := ["prop", "thing", "slot", "side", "at", "turn", "scale", "layer"]
## The most things a figure wears.
const MOST := 16
## How many centimeters of give a skinned wear has between the joints it follows, and how far out a hanging one lies over a limb
## past the limb's own girth.
const BLEND := 4.0
const DRAPE_OUT := 1.5
## How far off the body's surface a skinned wear is kept at least, centimeters ([method Props.kept_out]).
const KEPT_OFF := 0.25
## The fewest ovals a lofted piece under a shell is drawn with when the pieces it covers share a sculpt's strokes.
const SHELL_LOFT_LEAST := 6
## The ways a shell's cut may face in place of its joint's bone: the body's front (+z), back, up, down, and out to its left.
const FACINGS := {"front": Vector3.BACK, "back": Vector3.FORWARD, "up": Vector3.UP, "down": Vector3.DOWN, "out": Vector3.RIGHT}
## The node a wear hangs as under the skeleton: this and its key ([method key_of]).
const PREFIX := "wear_"

static var SLOTS: Dictionary = _slots()
static var _plain := {}
static var _plain_lock := Mutex.new()


## What wears row [param w] is known by on a figure: its slot, and `_r` on its right (one of each a figure wears at once).
static func key_of(w: Dictionary) -> String:
	var slot := String(w.get("slot", ""))
	return slot + "_r" if bool((SLOTS.get(slot, {}) as Dictionary).get("sided", false)) and String(w.get("side", "l")) == "r" \
		else slot


## Wears [param wears] each as it is read: a thing written in place as `{thing: {thing, materials}}`, however it was written -
## its `thing` the thing itself (`{name, parts}`) with its materials in it or beside it on the row - and a `prop` naming a thing
## written in place on another row (the right foot's boot named after the left's) given that thing.
static func resolved(wears: Array) -> Array:
	var out: Array = []
	var written := {}
	for w: Variant in wears:
		var row: Dictionary = (w as Dictionary).duplicate(true) if w is Dictionary else {}
		var src := source_of(row)
		if not src.is_empty():
			row["thing"] = src
			row.erase("materials")
			var n := String((src["thing"] as Dictionary).get("name", ""))
			written[n] = src
			written[ThingLibrary.generic(n)] = src
		out.append(row if w is Dictionary else w)
	for row: Variant in out:
		if row is Dictionary and not (row as Dictionary).has("thing"):
			var name := String((row as Dictionary).get("prop", ""))
			if written.has(name) and ThingLibrary.held(name).is_empty():
				(row as Dictionary)["thing"] = (written[name] as Dictionary).duplicate(true)
				(row as Dictionary).erase("prop")
	return out


## The thing wears row [param w] writes in place, `{thing, materials}`, read from either way it is written ([method resolved]);
## {} where it names a prop instead.
static func source_of(w: Dictionary) -> Dictionary:
	var t: Variant = w.get("thing")
	if not (t is Dictionary):
		return {}
	var td: Dictionary = t
	if td.get("thing") is Dictionary:
		return {"thing": td["thing"], "materials": td.get("materials", w.get("materials", {}))}
	if not (td.get("parts") is Array):
		return {}
	var thing := td.duplicate(true)
	var mats: Variant = thing.get("materials", w.get("materials", {}))
	thing.erase("materials")
	return {"thing": thing, "materials": mats if mats is Dictionary else {}}


## What is wrong with wears [param wears], each a line ([] for nothing): a slot there is none of, a prop not in the library, a
## side on a slot worn in the middle, two in one slot, more than [constant MOST].
static func checked(wears_in: Array) -> Array:
	var wears := resolved(wears_in)
	var out: Array = []
	if wears.size() > MOST:
		out.append("it wears %d things: at most %d" % [wears.size(), MOST])
	var seen := {}
	for i in wears.size():
		if not (wears[i] is Dictionary):
			out.append("wear %d is not a wear" % (i + 1))
			continue
		var w: Dictionary = wears[i]
		var slot := String(w.get("slot", ""))
		if not SLOTS.has(slot):
			out.append("wear %d's slot \"%s\" is none there is (%s)" % [i + 1, slot, ", ".join(PackedStringArray(SLOTS.keys()))])
			continue
		if w.has("side") and not ["l", "r"].has(String(w["side"])):
			out.append("wear %d's side \"%s\" is not l or r" % [i + 1, w["side"]])
		if w.has("layer") and not (w["layer"] is float or w["layer"] is int):
			out.append("wear %d's layer \"%s\" is not a number" % [i + 1, w["layer"]])
		if not w.has("thing") and ThingLibrary.held(String(w.get("prop", ""))).is_empty():
			out.append("wear %d's prop \"%s\" is not in the library" % [i + 1, w.get("prop", "")])
		var k := key_of(w)
		if seen.has(k):
			out.append("wear %d is a second thing on the %s" % [i + 1, k])
		seen[k] = true
	return out


## Wears [param wears] with every thing written in place kept in the library as a prop of its own and worn by its name: what a
## figure wears is a prop like any other, on the Dex, taken off and kept on a shelf, worn by any figure. A prop of its name
## already kept takes it as a new version, used ([method ThingLibrary.add_version]), or uses the version it already is; [param
## note] and [param by] say who asked and who made it. A row that cannot be kept stays written in place.
static func kept_apart(wears_in: Array, note := "", by := "") -> Array:
	var wears := resolved(wears_in)
	var out: Array = []
	for w: Variant in wears:
		var row: Dictionary = (w as Dictionary).duplicate(true) if w is Dictionary else {}
		if not (row.get("thing") is Dictionary):
			out.append(w)
			continue
		var src: Dictionary = row["thing"]
		var thing: Dictionary = src.get("thing", {}) if src.get("thing") is Dictionary else {}
		var mats: Dictionary = src.get("materials", {}) if src.get("materials") is Dictionary else {}
		var e := ThingLibrary.entry_of(thing, mats)
		if e.is_empty():
			out.append(w)
			continue
		var name := String(e["name"])
		var held := ThingLibrary.read(name)
		var why := ""
		if held.is_empty():
			var slot := String((SLOTS.get(String(row.get("slot", "")), {}) as Dictionary).get("label", ""))
			why = ThingLibrary.keep(thing, mats, ("Worn: " + slot.to_lower()) if not slot.is_empty() else "")
		else:
			var i := ThingLibrary.hashes_of(held).find(String(e["hash"]))
			if i < 0:
				var whys: Array = []
				i = ThingLibrary.add_version(name, thing, mats, note, by, whys)
				why = String(whys[0]) if i < 0 and not whys.is_empty() else ("it could not be kept" if i < 0 else "")
			if why.is_empty() and i != ThingLibrary.used_of(held):
				why = ThingLibrary.use_version(name, i)
		if not why.is_empty():
			out.append(w)
			continue
		row.erase("thing")
		row["prop"] = name
		out.append(row)
	return out


## Wears [param wears] put on figure [param fig] ([method FigureBuild.build]; [param spec] what it was built from): each built and
## hung under its skeleton, one already on its slot taken off first. What could not be put on, each a line.
static func put_on(fig: Dictionary, spec: Dictionary, wears_in: Array) -> Array:
	var wears := resolved(wears_in)
	var errors := checked(wears)
	if not fig.has("wears"):
		fig["wears"] = {}
	var rest: Dictionary = fig["rest"]
	var girth: Dictionary = fig.get("girth", {}) if fig.get("girth") is Dictionary else {}
	if girth.is_empty():
		girth = girths(spec, rest)
		fig["girth"] = girth
	if not fig.has("body"):
		fig["body"] = body_of(spec)
	# (a thing with a layer was shaped as the figure was built, over what is worn under it: made the same here)
	var lowers: Dictionary = fig.get("wear_lower", {}) if fig.get("wear_lower") is Dictionary else {}
	for w: Variant in wears.slice(0, MOST):
		if not (w is Dictionary) or not SLOTS.has(String((w as Dictionary).get("slot", ""))):
			continue
		var made := _made(w as Dictionary)
		if made.is_empty():
			errors.append("%s has no parts that build" % String((w as Dictionary).get("prop", key_of(w as Dictionary))))
			continue
		var under: Array = lowers.get(key_of(w as Dictionary), [[], 0])
		var mi := _built(fig, w as Dictionary, made, girth, under[0] as Array, int(under[1]))
		if mi == null:
			errors.append("%s builds nothing" % String((w as Dictionary).get("prop", key_of(w as Dictionary))))
			continue
		take_off(fig, key_of(w as Dictionary))
		(fig["skeleton"] as Node).add_child(mi)
		mi.skeleton = NodePath("..")
		(fig["wears"] as Dictionary)[key_of(w as Dictionary)] = mi
	return errors


## What figure [param fig] wears on [param key] ([method key_of]) taken off: gone from it at once.
static func take_off(fig: Dictionary, key: String) -> void:
	var by: Dictionary = fig.get("wears", {})
	var mi: Variant = by.get(key)
	if mi is MeshInstance3D:
		var drapes: Array = fig.get("drapes", [])
		for d: Variant in drapes.duplicate():
			if (d as Dictionary).get("wear") == key:
				drapes.erase(d)
		var n := mi as MeshInstance3D
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
		if n.is_inside_tree():
			n.queue_free()
		else:
			n.free()
	by.erase(key)


## How thick a body built from [param written] is round each of its joints at rest as [param rest] (`{joint: centimeters}`): its
## sculpt's strokes (a loft's ovals, [method FigureParts.strokes_of]), each point's radius counted to the bone it lies nearest,
## averaged. A joint no stroke lies near is its parent's.
static func girths(written: Dictionary, rest: Dictionary) -> Dictionary:
	var spec := FigureForm.expanded(written)
	var segs := _segments(rest, FigureBody.ORDER)
	var sum := {}
	var n := {}
	for p: Variant in (spec.get("pieces", []) as Array if spec.get("pieces") is Array else []):
		if not (p is Dictionary):
			continue
		var both := bool((p as Dictionary).get("mirror", false)) or String((p as Dictionary).get("side", "")) == "l"
		for s: Variant in FigureParts.strokes_of(p as Dictionary):
			if not (s is Dictionary) or bool((s as Dictionary).get("carve", false)):
				continue
			for pt: Variant in ((s as Dictionary).get("points", []) as Array if (s as Dictionary).get("points") is Array else []):
				if not (pt is Array) or (pt as Array).size() < 3:
					continue
				var a: Array = pt
				var r := float(a[3]) if a.size() >= 4 else 0.0
				if (s as Dictionary).get("size") is Array and ((s as Dictionary)["size"] as Array).size() >= 3:
					var sz: Array = (s as Dictionary)["size"]
					r = (float(sz[0]) + float(sz[2])) * 0.5
				if r <= 0.0:
					continue
				var at := Vector3(float(a[0]), float(a[1]), float(a[2]))
				for v: Vector3 in ([at, Vector3(-at.x, at.y, at.z)] if both else [at]):
					var j := _nearest(v, segs)
					if j.is_empty():
						continue
					sum[j] = float(sum.get(j, 0.0)) + r
					n[j] = int(n.get(j, 0)) + 1
	var out := {}
	for j: String in FigureBody.ORDER:
		if not rest.has(j):
			continue
		if n.has(j):
			out[j] = float(sum[j]) / float(n[j])
		else:
			var up := FigureBody.parent_in(j, rest)
			out[j] = float(out.get(up, 4.0))
	return out


## Points [param cm] (centimeters, around a body at rest as [param from_rest], as thick as [param from_girth]) moved onto a body
## at rest as [param to_rest], as thick as [param to_girth], following the bones of [param joints]: each point's place along the
## bones nearest it kept, how far out from them it is grown or shrunk by how much thicker the body is there, the bones' moves
## blended by how near each is.
static func fitted(cm: PackedVector3Array, from_rest: Dictionary, from_girth: Dictionary, to_rest: Dictionary,
		to_girth: Dictionary, joints: Array) -> PackedVector3Array:
	var bones: Array = []
	for j: Variant in joints:
		var name := String(j)
		if not from_rest.has(name) or not to_rest.has(name):
			continue
		var nxt := FigureBody.next_in(name, from_rest)
		var a0: Vector3 = from_rest[name]
		var b0: Vector3 = from_rest.get(nxt, from_rest.get(name + "_tip", a0 + Vector3(0, 1, 0)))
		var a1: Vector3 = to_rest[name]
		var b1: Vector3 = to_rest.get(nxt, to_rest.get(name + "_tip", a1 + (b0 - a0)))
		var l0 := maxf(a0.distance_to(b0), 0.01)
		var l1 := maxf(a1.distance_to(b1), 0.01)
		var u0 := (b0 - a0) / l0
		var u1 := (b1 - a1) / l1
		var turn := Quaternion(u0, u1) if u0.dot(u1) > -0.999 else Quaternion(Vector3.FORWARD, PI)
		var k := float(to_girth.get(name, 1.0)) / maxf(float(from_girth.get(name, 1.0)), 0.01)
		bones.append([a0, b0, u0, l0, a1, u1, l1, turn, clampf(k, 0.25, 4.0)])
	var out := PackedVector3Array()
	out.resize(cm.size())
	if bones.is_empty():
		return cm.duplicate()
	var d := PackedFloat32Array()
	d.resize(bones.size())
	for i in cm.size():
		var p := cm[i]
		var least := INF
		for bi in bones.size():
			var b: Array = bones[bi]
			d[bi] = p.distance_to(Geometry3D.get_closest_point_to_segment(p, b[0], b[1]))
			least = minf(least, d[bi])
		var sum := Vector3.ZERO
		var total := 0.0
		for bi in bones.size():
			var w := exp(-(d[bi] - least) / BLEND)
			if w < 0.01:
				continue
			var b: Array = bones[bi]
			var off: Vector3 = p - (b[0] as Vector3)
			var u0: Vector3 = b[2]
			var along := off.dot(u0)
			var across := off - u0 * along
			var moved: Vector3 = (b[4] as Vector3) + (b[7] as Quaternion) * (u0 * along * (float(b[6]) / float(b[3]))
				+ across * float(b[8]))
			sum += moved * w
			total += w
		out[i] = sum / total
	return out


# The prop wears row [param w] puts on, sanitized ({thing, materials}); {} where it names none there is.
static func _made(w: Dictionary) -> Dictionary:
	var src: Dictionary = {}
	if w.get("thing") is Dictionary:
		src = w["thing"]
	else:
		src = ThingLibrary.held(String(w.get("prop", "")))
	if not (src.get("thing") is Dictionary):
		return {}
	var safe := Props.sanitize({"things": [shelled(src["thing"] as Dictionary)], "materials": src.get("materials", {})}, [])
	if (safe["things"] as Array).is_empty():
		return {}
	return {"thing": (safe["things"] as Array)[0], "materials": safe["materials"]}


## The body a figure written as [param spec] wears things over: `{fields, key}` - each of its pieces' sculpt fields (centimeters,
## at rest; [method Props.field_of]; a loft's from its ovals, [method FigureParts.strokes_of]) and what they are made from, for
## keeping what is fitted over it.
static func body_of(spec: Dictionary) -> Dictionary:
	var fields: Array = []
	var made: Array = []
	for p: Variant in (FigureForm.expanded(spec).get("pieces", []) as Array):
		if not (p is Dictionary):
			continue
		var pd: Dictionary = p
		var strokes := FigureParts.strokes_of(pd)
		if strokes.is_empty():
			continue
		var both := bool(FigureForm.field(pd, "mirror", false)) or String(FigureForm.field(pd, "side", "")) == "l"
		var f := Props.field_of(strokes, both)
		if not f.is_empty():
			fields.append(f)
			made.append([strokes, both])
	return {"fields": fields, "key": hash(made)}


## Worn thing [param thing] with each of its `shell` parts made a sculpt (Props' `shell`): the plain body's pieces it names
## (`over`: torso, neck, arms, legs, feet) held as a skin `ease` centimeters off them and `thickness` thick, cut at the joints
## its `cuts` name - each `{at: a joint, past: centimeters along its bone, keep: "before" (toward the body's middle) or "after",
## tilt: degrees, front up, facing: a way named in [constant FACINGS] in place of the bone's}`, one at a joint of an arm or a
## leg cutting that whole limb and never the body's middle or another limb - its cut edges rounded by `rim`,
## its `folds` (`{count, depth, sharp}`) rippling it round; one that `hang`s from a joint (`hang_past` centimeters above it)
## falls straight down from there over what it covers, widening by `flare`. Written round the plain body as every skinned thing
## is, it is fitted to each body with the rest of the thing. Its other parts as written.
static func shelled(thing: Dictionary) -> Dictionary:
	if not (thing.get("parts") is Array):
		return thing
	var out := thing.duplicate()
	var parts: Array = []
	var plain: Dictionary = {}
	for p: Variant in (thing["parts"] as Array):
		if not (p is Dictionary) or String((p as Dictionary).get("shape", "")) != "shell":
			parts.append(p)
			continue
		if plain.is_empty():
			plain = _plain_body()
		var made := _shell_part(p as Dictionary, plain)
		if not made.is_empty():
			parts.append(made)
	out["parts"] = parts
	return out


# The bones of the limb joint [param j] is on, on a body at rest as [param rest] - every one from where the limb leaves the body's
# middle to its tips - and those of the body's middle a shell covers (named in [param covered]), each a pair of places in a flat
# list (its left side and middle, as a mirrored sculpt is drawn): [limb, others]. [] where its cut goes right through: at a joint
# of the body's middle or the head, or on a shell that covers none of the middle (a boot's).
static func _limb_bones(j: String, rest: Dictionary, covered: Dictionary) -> Array:
	if not j.ends_with("_l"):
		return []
	var up := FigureBody.parent_in(j, rest)
	while not up.is_empty():
		if up == "head":
			return []
		up = FigureBody.parent_in(up, rest)
	# (the limb's root: the last joint up from it that is still on its side)
	var root := j
	while FigureBody.parent_in(root, rest).ends_with("_l"):
		root = FigureBody.parent_in(root, rest)
	var limb: Array = []
	var others: Array = []
	for k: Variant in rest:
		var n := String(k)
		if n.ends_with("_tip") or n.ends_with("_r"):
			continue
		var nxt := FigureBody.next_in(n, rest)
		var a: Vector3 = rest[n]
		var b: Vector3 = rest[nxt] if not nxt.is_empty() else rest.get(n + "_tip", a)
		var mine := false
		var at := n
		while not at.is_empty() and not mine:
			mine = at == root
			at = FigureBody.parent_in(at, rest)
		# (another limb is no part of either: a hand hanging by a thigh keeps nothing of a boot)
		if mine:
			limb.append_array([[a.x, a.y, a.z], [b.x, b.y, b.z]])
		elif not n.ends_with("_l") and covered.has(n):
			others.append_array([[a.x, a.y, a.z], [b.x, b.y, b.z]])
	return [limb, others] if not others.is_empty() else []


# Whether piece [param p]'s field is its lofts' ovals ([method FigureParts.strokes_of]): it writes no strokes of its own.
static func _lofted(p: Dictionary) -> bool:
	var written: Variant = p.get("strokes")
	var own := written is Array and not (written as Array).is_empty()
	return not own and (p.get("loft") is Dictionary or p.get("loft") is Array)


# Shell part [param p] as a sculpt round the plain body [param plain] ([method _plain_body]): {} where it covers no piece, the
# lofts' ovals of the pieces it covers shared out so that all of them are in it.
static func _shell_part(p: Dictionary, plain: Dictionary) -> Dictionary:
	var over: Array = p.get("over", ["torso"]) if p.get("over") is Array else ["torso"]
	var strokes: Array = []
	var covered := {}
	var mine: Array = []
	var full: Array = []
	var lofted := 0
	var own := 0
	for piece: Dictionary in (plain["pieces"] as Array):
		if not over.has(String(piece.get("name", ""))) or String(piece.get("side", "")) != "":
			continue
		for b: Variant in (FigureForm.field(piece, "bones", []) as Array):
			covered[String(b)] = true
		mine.append(piece)
		full.append(FigureParts.strokes_of(piece).size())
		if _lofted(piece):
			lofted += int(full[-1])
		else:
			own += int(full[-1])
	for i in mine.size():
		var piece: Dictionary = mine[i]
		# (a sculpt keeps Props.MAX_STROKES strokes: the lofts' ovals shared out among the pieces it covers, so each is whole)
		var most := FigureParts.LOFT_STROKES
		if _lofted(piece) and lofted + own > Props.MAX_STROKES:
			most = maxi(floori(float(full[i]) * float(Props.MAX_STROKES - own) / float(lofted)), SHELL_LOFT_LEAST)
		for st: Variant in FigureParts.strokes_of(piece, most):
			if st is Dictionary and not bool((st as Dictionary).get("carve", false)):
				var one := (st as Dictionary).duplicate()
				if not one.has("blend"):
					one["blend"] = piece.get("blend", -1.0)
				strokes.append(one)
	if strokes.is_empty():
		return {}
	var rest: Dictionary = plain["rest"]
	var cuts: Array = []
	for c: Variant in (p.get("cuts", []) as Array if p.get("cuts") is Array else []):
		if not (c is Dictionary):
			continue
		var j := String((c as Dictionary).get("at", ""))
		# (the sculpt is mirrored: a cut on the right is the same cut on the left)
		if j.ends_with("_r"):
			j = FigureBody.mirrored(j)
		if not rest.has(j):
			continue
		var nxt := FigureBody.next_in(j, rest)
		var to: Vector3 = rest.get(nxt, rest.get(j + "_tip", rest[j]))
		var dir := (to - (rest[j] as Vector3)).normalized()
		# (or the way it faces, named: a face's opening is cut toward the front)
		var facing := String((c as Dictionary).get("facing", ""))
		if FACINGS.has(facing):
			dir = FACINGS[facing]
		if dir == Vector3.ZERO:
			continue
		var tilt := deg_to_rad(clampf(float((c as Dictionary).get("tilt", 0.0)), -80.0, 80.0))
		dir = dir.rotated(Vector3.RIGHT, -tilt).normalized()
		var at: Vector3 = (rest[j] as Vector3) + dir * clampf(float((c as Dictionary).get("past", 0.0)), -60.0, 60.0)
		var keep_before := String((c as Dictionary).get("keep", "before")) != "after"
		var toward := dir if keep_before else -dir
		var cut := {"at": [at.x, at.y, at.z], "toward": [toward.x, toward.y, toward.z]}
		# (a cut at a limb's joint cuts that limb alone: the shell nearer its bones than those of the body's middle it covers)
		var limb := _limb_bones(j, rest, covered)
		if not limb.is_empty():
			cut["near"] = limb[0]
			cut["far"] = limb[1]
		cuts.append(cut)
	var out := p.duplicate()
	for k: String in ["over", "cuts", "ease", "thickness", "rim", "hang", "hang_past", "flare", "folds"]:
		out.erase(k)
	out["shape"] = "sculpt"
	out["mirror"] = true
	out["strokes"] = strokes
	out["shell"] = {"ease": p.get("ease", 1.0), "thickness": p.get("thickness", 0.4), "rim": p.get("rim", 0.2), "cuts": cuts,
		"folds": p.get("folds", {})}
	# (a shell that hangs falls from its joint's height down)
	var hang := String(p.get("hang", ""))
	if hang.ends_with("_r"):
		hang = FigureBody.mirrored(hang)
	if rest.has(hang):
		(out["shell"] as Dictionary)["top"] = (rest[hang] as Vector3).y + clampf(float(p.get("hang_past", 0.0)), -60.0, 60.0)
		(out["shell"] as Dictionary)["flare"] = p.get("flare", 0.1)
	return out


# A mesh's triangles on the left of the body's middle (+x, by their middles) and the points they use: `[cm, normals, index,
# colors]`.
static func _left_side(cm: PackedVector3Array, normals: PackedVector3Array, index: PackedInt32Array,
		colors: PackedColorArray) -> Array:
	var remap := PackedInt32Array()
	remap.resize(cm.size())
	remap.fill(-1)
	var out_cm := PackedVector3Array()
	var out_n := PackedVector3Array()
	var out_c := PackedColorArray()
	var out_i := PackedInt32Array()
	for t in range(0, index.size() - 2, 3):
		if cm[index[t]].x + cm[index[t + 1]].x + cm[index[t + 2]].x < 0.0:
			continue
		for k in 3:
			var i := index[t + k]
			if remap[i] < 0:
				remap[i] = out_cm.size()
				out_cm.append(cm[i])
				out_n.append(normals[i])
				out_c.append(colors[i])
			out_i.append(remap[i])
	return [out_cm, out_n, out_i, out_c]


# Wears row [param w]'s prop [param made] built onto figure [param fig]: one mesh in the figure's look, skinned to its bones. Its
# shape fitted to this body is made once for this prop, row and body ([method Props.held]): a figure built again with the same
# clothes on makes none of them again.
static func _built(fig: Dictionary, w: Dictionary, made: Dictionary, girth: Dictionary, lower: Array = [],
		lower_key := 0) -> MeshInstance3D:
	var geo := _geo(fig, w, made, girth, lower, lower_key)
	if geo.is_empty():
		return null
	return _mesh(fig, w, (geo[0] as PackedVector3Array).duplicate(), (geo[1] as PackedVector3Array).duplicate(),
		(geo[2] as PackedInt32Array).duplicate(), (geo[3] as PackedColorArray).duplicate(), geo[4], geo[5], geo[6])


# [method _geometry], held by all it is made from.
static func _geo(fig: Dictionary, w: Dictionary, made: Dictionary, girth: Dictionary, lower: Array, lower_key: int) -> Array:
	var body: Dictionary = fig.get("body", {}) if fig.get("body") is Dictionary else {}
	return Props.held(hash(["wear", made, w, fig["rest"], girth, body.get("key", 0), lower_key]), func() -> Array:
		return _geometry(fig, w, made, girth, lower))


## Wears row [param w]'s layer among its figure's garments and plates ([method FigureBuild.worn_layer_of]): its `layer`, or NAN
## where it says none - made on the body alone after them, neither kept off them nor they off it.
static func layer_of(w: Dictionary) -> float:
	return float(w["layer"]) if w.get("layer") is float or w.get("layer") is int else NAN


## Wears row [param w] shaped as a layer while figure [param fig] is built (`rest`, `skeleton`, `girth`, `body`, `wear_lower`):
## over [param lower], what is worn under it ([method FigureParts.worn_layer]s, all they are keyed by [param lower_key]),
## remembered in `wear_lower` so [method put_on] makes it the same. Its outside `[centimeters, normals, index]`; [] for none.
static func layer_surface(fig: Dictionary, w: Dictionary, lower: Array, lower_key: int) -> Array:
	if not SLOTS.has(String(w.get("slot", ""))):
		return []
	var made := _made(w)
	if made.is_empty():
		return []
	(fig["wear_lower"] as Dictionary)[key_of(w)] = [lower.duplicate(), lower_key]
	var geo := _geo(fig, w, made, fig["girth"] as Dictionary, lower, lower_key)
	if geo.is_empty():
		return []
	# (its outside alone, as a garment's: each face looking away from the bones it follows, or from its middle for a thing
	# that rides a joint whole)
	var bones: Array = []
	if bool(geo[6]):
		for sg: Array in (geo[5] as Array):
			bones.append([sg[0], sg[1]])
	return [geo[0], geo[1], FigureParts.outside(geo[0] as PackedVector3Array, geo[1] as PackedVector3Array,
		geo[2] as PackedInt32Array, bones)]


# Wears row [param w]'s prop [param made] shaped onto figure [param fig], a skinned one kept off [param lower] (what is worn
# under it): `[centimeters, normals, index, colors, materials, segs, skinned]` for [method _mesh], [] for nothing.
static func _geometry(fig: Dictionary, w: Dictionary, made: Dictionary, girth: Dictionary, lower: Array = []) -> Array:
	var slot: Dictionary = SLOTS[String(w["slot"])]
	var right := bool(slot.get("sided", false)) and String(w.get("side", "l")) == "r"
	var rigid := String(slot.get("fit", "rigid")) == "rigid"
	var b := Props.build(made["thing"], made["materials"], absi(hash(w)) % 100000, not rigid)
	var root: Node = b["node"]
	var got := surfaces(b, root)
	root.free()
	var cm: PackedVector3Array = got[0]
	var normals: PackedVector3Array = got[1]
	var index: PackedInt32Array = got[2]
	var colors: PackedColorArray = got[3]
	var own: Array = got[4]
	if cm.is_empty():
		return []
	var rest: Dictionary = fig["rest"]
	var sk: Skeleton3D = fig["skeleton"]
	var scale := clampf(float(w.get("scale", 1.0)), 0.1, 10.0)
	var at := FigureBody.v3(w.get("at"))
	var turn := FigureBody.v3(w.get("turn"))
	if rigid:
		var box: AABB = b["size"]
		var top := box.end.y if String(slot.get("anchor", "middle")) == "top" else \
			(box.position.y if String(slot.get("anchor", "middle")) == "bottom" else box.get_center().y)
		var shift := Vector3(-box.get_center().x, -top, -box.get_center().z) * 100.0
		var on := String(slot.get("on", "chest"))
		var basis := Basis.from_euler(turn * (PI / 180.0)) * Basis.from_scale(Vector3.ONE * scale)
		for i in cm.size():
			cm[i] = basis * (cm[i] + shift) + at
			normals[i] = (basis * normals[i]).normalized()
		if right:
			_mirror(cm, normals, index)
			on = FigureBody.mirrored(on)
		var place: Vector3 = rest.get(on, rest.get(on.trim_suffix("_tip"), Vector3.ZERO))
		for i in cm.size():
			cm[i] += place
		# a tip rides the joint it is the tip of
		var bone := on if sk.find_bone(on) >= 0 else on.trim_suffix("_tip")
		if sk.find_bone(bone) < 0:
			bone = FigureBody.parent_in(bone, rest)
		return [cm, normals, index, colors, own, [[Vector3.ZERO, Vector3.ZERO, sk.find_bone(bone)]], false]
	# skinned: written round the plain body, fitted to this one
	var plain := _plain_body()
	var follows: Array = []
	for j: Variant in (slot.get("follows", []) as Array):
		follows.append(FigureBody.mirrored(String(j)) if right else String(j))
	if bool(slot.get("sided", false)):
		# (a sided slot is written for the left, +x: what a mirrored part makes on the other side is the other row's)
		var one := _left_side(cm, normals, index, colors)
		cm = one[0]
		normals = one[1]
		index = one[2]
		colors = one[3]
		if cm.is_empty():
			return []
	if right:
		_mirror(cm, normals, index)
	if scale != 1.0 or at != Vector3.ZERO:
		for i in cm.size():
			cm[i] = cm[i] * scale + at
	var segs_of: Array = follows.duplicate()
	for j: String in follows:
		var up := FigureBody.parent_in(j, rest)
		if not up.is_empty() and not segs_of.has(up):
			segs_of.append(up)
		var nxt := FigureBody.next_in(j, rest)
		if rest.has(nxt) and not segs_of.has(nxt):
			segs_of.append(nxt)
	var moved := fitted(cm, plain["rest"], plain["girth"], rest, girth, segs_of)
	# (where this body is fuller than its girths say, the fitted thing is pushed out over it)
	var body: Dictionary = fig.get("body", {})
	if not (body.get("fields", []) as Array).is_empty():
		moved = Props.kept_out(body["fields"] as Array, moved, KEPT_OFF)
	if not lower.is_empty():
		# (over what is worn under it, out along the way from the nearest of its joints' bones)
		var bones := _segments(rest, segs_of)
		var from := PackedVector3Array()
		for q in moved:
			from.append(FigureParts.on_bones(q, bones))
		moved = FigureParts.kept_off(lower, moved, from, KEPT_OFF)
	normals = _renormal_fit(normals, index, moved)
	var segs: Array = []
	for j: String in follows:
		var bi := sk.find_bone(j)
		if bi < 0 or not rest.has(j):
			continue
		var nxt := FigureBody.next_in(j, rest)
		segs.append([rest[j], rest.get(nxt, rest.get(j + "_tip", rest[j])), bi])
	if segs.is_empty():
		return []
	return [moved, normals, index, colors, own, segs, true]


# A wear's mesh: points [param cm] (centimeters, at rest) skinned to [param segs] ([method FigureBuild.weights]), colored by
# [param colors], a surface for each of the prop's materials [param own] (a color's alpha names its own), drawn in the figure's
# look and ink; one that hangs given its slot's drape. Each surface keeps its prop material as meta `own_src`, for a look
# that draws things as they are ([method FigureLook.apply]): a hanging cloth's own materials drape as the figure's shader does
# ([method draped]).
static func _mesh(fig: Dictionary, w: Dictionary, cm: PackedVector3Array, normals: PackedVector3Array, index: PackedInt32Array,
		colors: PackedColorArray, own: Array, segs: Array, skinned: bool) -> MeshInstance3D:
	var verts := PackedVector3Array()
	verts.resize(cm.size())
	var at_rest := PackedFloat32Array()
	at_rest.resize(cm.size() * 4)
	for i in cm.size():
		verts[i] = cm[i] / 100.0
		at_rest[i * 4] = verts[i].x
		at_rest[i * 4 + 1] = verts[i].y
		at_rest[i * 4 + 2] = verts[i].z
	var bones := PackedInt32Array()
	var ws := PackedFloat32Array()
	if skinned:
		var got := FigureBuild.weights(cm, segs, BLEND)
		bones = got[0]
		ws = got[1]
	else:
		bones.resize(cm.size() * FigureBuild.BONES_PER)
		ws.resize(cm.size() * FigureBuild.BONES_PER)
		var bi := int((segs[0] as Array)[2])
		for i in cm.size():
			bones[i * FigureBuild.BONES_PER] = bi
			ws[i * FigureBuild.BONES_PER] = 1.0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = ws
	arrays[Mesh.ARRAY_CUSTOM0] = at_rest
	# (a surface for each material, its triangles by their first point's material)
	var by := {}
	for k in range(0, index.size() - 2, 3):
		var m := clampi(roundi(colors[index[k]].a * 255.0) - 1, 0, maxi(own.size() - 1, 0))
		if not by.has(m):
			by[m] = []
		(by[m] as Array).append_array([index[k], index[k + 1], index[k + 2]])
	var mesh := ArrayMesh.new()
	var own_mats: Array = []
	var ms: Array = by.keys()
	ms.sort()
	for m: int in ms:
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(by[m])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		MadeOf.tell_surface(mesh, mesh.get_surface_count() - 1, arrays)
		own_mats.append(own[m] if m < own.size() else null)
	var mat := ShaderMaterial.new()
	mat.shader = load(FigureBuild.CEL)
	mat.set_shader_parameter("color", Color.WHITE)
	mat.set_shader_parameter("shade", FigureBuild.SHADE)
	mat.set_shader_parameter("tinted", true)
	var inks: Array = fig.get("inks", [])
	var ink: ShaderMaterial = inks[0] if not inks.is_empty() else null
	var key := key_of(w)
	var slot: Dictionary = SLOTS[String(w["slot"])]
	if slot.get("drape") is Array and ink != null:
		var limbs := {}
		var girth: Dictionary = fig.get("girth", {})
		for j: Variant in (slot["drape"] as Array):
			limbs[String(j)] = float(girth.get(String(j), 6.0)) + DRAPE_OUT
		mat.next_pass = PropBuilds.material_copy(ink)
		inks.append(mat.next_pass)
		(fig["drapes"] as Array).append({"mats": [mat, mat.next_pass], "limbs": limbs, "wear": key})
	else:
		mat.next_pass = ink
	if not bool(fig.get("cut", true)):
		mat.set_shader_parameter("carve", 0.0)
		mat.set_shader_parameter("hatch", 0.0)
	var mi := MeshInstance3D.new()
	mi.name = PREFIX + key
	mi.mesh = mesh
	mi.skin = _skin_of(fig)
	for s in mesh.get_surface_count():
		mi.set_surface_override_material(s, mat)
	mi.set_meta(&"cel", mat)
	# (the prop's materials as built, shared by every figure wearing it: copied only where a look draws them, on the app's
	# thread - never here, where a worker builds it)
	mi.set_meta(&"own_src", own_mats)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Prop material [param m] as a worn thing draws it: its own copy, its surface read where each point is at rest (CUSTOM0) so
## its grain, weave and wear stay on the cloth as the figure moves; null stays null.
static func riding(m: Material) -> Material:
	if m == null:
		return null
	var c := PropBuilds.material_copy(m)
	if c is ShaderMaterial:
		(c as ShaderMaterial).set_shader_parameter("rest_space", true)
	return c


## Materials [param mats] (a worn thing's own, [method riding]) made to hang as what figure [param fig] wears on [param key]
## does: told the limbs its cloth lies over now, and from then on with every pose ([method FigureBuild.pose]). Nothing for a
## thing that does not hang.
static func draped(fig: Dictionary, key: String, mats: Array) -> void:
	for d: Variant in (fig.get("drapes", []) as Array):
		if (d as Dictionary).get("wear") != key:
			continue
		var held: Array = (d as Dictionary)["mats"]
		var cel := held[0] as ShaderMaterial
		for m: Variant in mats:
			var sm := m as ShaderMaterial
			if sm == null or held.has(sm):
				continue
			for u: String in ["drape_n", "drape_a", "drape_b", "drape_r", "drape_thick"]:
				sm.set_shader_parameter(u, cel.get_shader_parameter(u))
			held.append(sm)


# The skin every piece of figure [param fig] shares.
static func _skin_of(fig: Dictionary) -> Skin:
	for n: Node in (fig["skeleton"] as Node).get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).skin != null:
			return (n as MeshInstance3D).skin
	return null


## A built prop's surfaces as one: `[centimeters, normals, index, colors, materials]`, each surface in its material's color,
## welded; a point's color's alpha names its material (`materials[roundi(a * 255) - 1]`), so surfaces of two materials stay
## two where they meet.
static func surfaces(b: Dictionary, root: Node) -> Array:
	var mats: Array = []
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for m: Variant in (b["meshes"] as Array):
		var mi := m as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var t := mi.transform
		var up := mi.get_parent()
		while up != null and up != root and up is Node3D:
			t = (up as Node3D).transform * t
			up = up.get_parent()
		if up != root and root is Node3D:
			t = (root as Node3D).transform * t
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.material_override if mi.material_override != null else mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			var c := _color_of(mat)
			var mi_of := mats.find(mat)
			if mi_of < 0 and mats.size() < 254:
				mats.append(mat)
				mi_of = mats.size() - 1
			c.a = float(maxi(mi_of, 0) + 1) / 255.0
			var arr := MadeOf.arrays(mi.mesh, s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns: Variant = arr[Mesh.ARRAY_NORMAL]
			var idx: Variant = arr[Mesh.ARRAY_INDEX]
			var from := verts.size()
			for i in vs.size():
				verts.append(t * vs[i])
				normals.append((t.basis * (ns as PackedVector3Array)[i]).normalized() if ns is PackedVector3Array
					and i < (ns as PackedVector3Array).size() else Vector3.UP)
				colors.append(c)
			if idx is PackedInt32Array and not (idx as PackedInt32Array).is_empty():
				for i: int in idx:
					index.append(from + i)
			else:
				for i in vs.size():
					index.append(from + i)
	var w := FigureBuild.welded(verts, normals, index, 0.0, colors)
	var cm: PackedVector3Array = w[0]
	for i in cm.size():
		cm[i] *= 100.0
	return [cm, w[1], w[2], w[3], mats]


# The flat color a prop's material draws in.
static func _color_of(mat: Material) -> Color:
	if mat is ShaderMaterial:
		var c: Variant = (mat as ShaderMaterial).get_shader_parameter("color")
		if c is Color:
			return c
	if mat is BaseMaterial3D:
		return (mat as BaseMaterial3D).albedo_color
	return Color(0.5, 0.5, 0.5)


# Points and normals mirrored across x in place, and the triangles turned to face out again.
static func _mirror(cm: PackedVector3Array, normals: PackedVector3Array, index: PackedInt32Array) -> void:
	for i in cm.size():
		cm[i].x = -cm[i].x
		normals[i].x = -normals[i].x
	for k in range(0, index.size() - 2, 3):
		var t := index[k + 1]
		index[k + 1] = index[k + 2]
		index[k + 2] = t


# The normals of a surface fitted onto another body: each point's from its triangles where it moved.
static func _renormal_fit(normals: PackedVector3Array, index: PackedInt32Array, moved: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(moved.size())
	for k in range(0, index.size() - 2, 3):
		var a := moved[index[k]]
		var n := (moved[index[k + 1]] - a).cross(moved[index[k + 2]] - a)
		out[index[k]] += n
		out[index[k + 1]] += n
		out[index[k + 2]] += n
	for i in out.size():
		var n := out[i]
		# a triangle's front is clockwise in Godot: its cross product points in; turned out where the built normal agrees
		out[i] = (-n).normalized() if n.length_squared() > 0.0 and (-n).dot(normals[i]) >= 0.0 else \
			(n.normalized() if n.length_squared() > 0.0 else normals[i])
	return out


static func _plain_body() -> Dictionary:
	_plain_lock.lock()
	if _plain.is_empty():
		var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAIN_FILE))
		var s: Dictionary = spec if spec is Dictionary else {}
		var rest := FigureBody.rest_of(s.get("joints", {}) as Dictionary)
		_plain = {"rest": rest, "girth": girths(s, rest), "pieces": FigureForm.expanded(s).get("pieces", [])}
	var out := _plain
	_plain_lock.unlock()
	return out


static func _segments(rest: Dictionary, joints: Array) -> Array:
	var out: Array = []
	for j: Variant in joints:
		var name := String(j)
		if not rest.has(name):
			continue
		var nxt := FigureBody.next_in(name, rest)
		var to: Vector3 = rest.get(nxt, rest.get(name + "_tip", rest[name]))
		out.append([rest[name], to, name])
	return out


static func _nearest(v: Vector3, segs: Array) -> String:
	var best := ""
	var least := INF
	for s: Array in segs:
		var d := v.distance_to(Geometry3D.get_closest_point_to_segment(v, s[0], s[1]))
		if d < least:
			least = d
			best = String(s[2])
	return best




static func _slots() -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(SLOTS_FILE))
	if not (got is Dictionary):
		push_error("FigureWear: %s does not read" % SLOTS_FILE)
		return {}
	return ((got as Dictionary).get("slots", {}) as Dictionary)
