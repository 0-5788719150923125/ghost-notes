extends RefCounted
class_name MadeFigure

## MadeFigure - a 3D figure of the figure tools ([FigureBuild]: its class's joints, its pieces, what it wears) as one a place's
## rows may have ([LivingFigures]): its whole surface one skin in the colors its pieces and their marks have, its poses the
## class's ([FigureBody]), and an action's take ([FigureTake]) gone round and round. So whoever was made, dressed and taught to
## walk there walks down a street here, one or a hundred of them.
##
## A TAKE GOES ROUND: the action is played three times over, the middle one kept and its end eased into how it began, so it has no
## seam though no two strides of it are alike. Its feet are on the ground at every moment, and how far it goes is how far the foot
## that stands is carried back, so no foot slides.
##
## Seen from a street's length away: its face does not move, and a hanging cloth follows its joints and is not pushed out by the
## limbs under it (leave out, with `without`, the legs a long dress hides).
##
## Use, on a worker: [method built] with what a file of data/living/ says. Test: tests/world/made_figure_unit.gd.

## How much of its end is eased into its beginning.
const SEAM := 0.3
## How far the shoulders of one hang from where they are modeled, level (radians); the arms hang as they did.
const SLOPES := 0.3


## Figure [param d] (a file of data/living/ with what it `is` under it): its spec `made`, some of its pieces left out
## (`without`) or in other colors (`colors`), its `acts`.
static func built(d: Dictionary) -> LivingFigures.Figure:
	var fig := FigureBuild.build(dressed(d["made"], d["colors"], d["without"]), String(d.get("folder", "")))
	var sk: Skeleton3D = fig["skeleton"]
	var rest: Dictionary = fig["rest"]
	var out := LivingFigures.Figure.new()
	out.tall = FigureBody.tall_of(rest) * 0.01
	for i in sk.get_bone_count():
		out.names.append(sk.get_bone_name(i))
		out.parent.append(sk.get_bone_parent(i))
		out.rest.append((rest[sk.get_bone_name(i)] as Vector3) * 0.01)
	out.poses["stand"] = _posed(out, FigureBody.pose("stand", "l", rest), rest)
	for nm: String in d["acts"]:
		var a: Dictionary = d["acts"][nm]
		for p: Variant in a.get("poses", []):
			if not out.poses.has(String(p)):
				out.poses[String(p)] = _posed(out, FigureBody.pose(String(p), "l", rest), rest)
		var act := LivingFigures.doing(out, a)
		if a.has("take"):
			_round(out, act, FigureActions.row_of(String(a["take"])), int(a.get("seed", 1)), rest)
		out.acts[nm] = act
	out.mesh = LivingFigures.simpler_far_off(_skin(sk))
	(fig["node"] as Node).free()
	return out


## Spec [param spec] with its pieces named in [param without] left out and those in [param colors] (`{name: #rrggbb}`) in those.
static func dressed(spec: Dictionary, colors: Dictionary, without: Array) -> Dictionary:
	var out := spec.duplicate(true)
	var pieces: Array = []
	for p: Dictionary in out.get("pieces", []):
		if not without.has(String(p.get("name", ""))):
			p["color"] = colors.get(String(p.get("name", "")), p.get("color", "#808080"))
			pieces.append(p)
	out["pieces"] = pieces
	return out


# Turns `turns` of a body at rest as `rest` as a figure's pose: where its hips are, its feet on the ground, and each bone's turn.
static func _posed(who: LivingFigures.Figure, turns: Dictionary, rest: Dictionary, root := Vector3.ZERO) -> Array:
	var all := turns.duplicate()
	for hand: String in ["hand_l", "hand_r"]:
		all.merge(FigureBody.hand_turns("relaxed", hand))
	for side: String in ["_l", "_r"]:
		var down := Quaternion(Vector3.BACK, -SLOPES if side == "_l" else SLOPES)
		all["shoulder" + side] = (all.get("shoulder" + side, Quaternion.IDENTITY) as Quaternion) * down
		all["upper_arm" + side] = down.inverse() * (all.get("upper_arm" + side, Quaternion.IDENTITY) as Quaternion)
	var own: Array[Quaternion] = []
	for nm in who.names:
		own.append(all.get(nm, Quaternion.IDENTITY))
	return [who.rest[0] + Vector3(root.x, FigureBody.grounded(rest, turns), root.z) * 0.01, own]


# Act `act` as action `row` goes round, by the take seed `seed` draws.
static func _round(who: LivingFigures.Figure, act: LivingFigures.Doing, row: Dictionary, seed: int, rest: Dictionary) -> void:
	var keys: Array = row.get("keys", [])
	if keys.size() < 2:
		return
	var first: Dictionary = keys[0]
	var last: Dictionary = keys[-1]
	var from := float(first.get("t", 0.0))
	var long := float(last["t"]) - from
	var gone := FigureBody.v3(last.get("root")) - FigureBody.v3(first.get("root"))
	var thrice: Array = []
	for k in 3:
		for i in keys.size() - (1 if k < 2 else 0):
			var key: Dictionary = (keys[i] as Dictionary).duplicate(true)
			var at := FigureBody.v3(key.get("root")) + gone * float(k)
			key["t"] = float(key["t"]) - from + long * k
			key["root"] = [at.x, at.y, at.z]
			thrice.append(key)
	var take := FigureTake.make(row.merged({"keys": thrice}, true), seed, rest)
	act.poses.clear()
	act.every = long
	act.even = true
	var feet: Array = []
	for f in LivingFigures.MOMENTS:
		var u := float(f) / LivingFigures.MOMENTS
		var eased := smoothstep(1.0 - SEAM, 1.0, u)
		var now := take.turns_at(long * (1.0 + u))
		var before := take.turns_at(long * u)
		for j: String in now:
			now[j] = (now[j] as Quaternion).slerp(before[j], eased)
		var ahead := gone * u
		var root := (take.root_at(long * (1.0 + u)) - gone - ahead).lerp(take.root_at(long * u) - ahead, eased)
		act.poses.append(_posed(who, now, rest, root))
		feet.append(_feet(FigureBody.frames(rest, now), root))
	act.goes = _stride(feet) / long


# Where each foot of a body whose joints are as `frames` says is: the lowest of its places, centimeters.
static func _feet(frames: Dictionary, root: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for side: String in ["_l", "_r"]:
		out.append((frames["foot" + side] as Transform3D).origin + Vector3(root.x, 0.0, root.z))
	return out


# How far the foot that stands is carried back in one time round (cm): what the whole body goes by.
static func _stride(feet: Array) -> float:
	var out := 0.0
	for i in feet.size():
		var a: PackedVector3Array = feet[i]
		var b: PackedVector3Array = feet[(i + 1) % feet.size()]
		var on := 0 if a[0].y + b[0].y < a[1].y + b[1].y else 1
		out += a[on].z - b[on].z
	return maxf(out, 0.0)


# Every piece shown on skeleton `sk` as a surface a figure of data/living/ has.
static func _skin(sk: Skeleton3D) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for n: Node in sk.get_children():
		var mi := n as MeshInstance3D
		if mi == null or not mi.visible or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(s) as ShaderMaterial
			var arrays := MadeOf.arrays(mi.mesh, s)
			if mat == null or arrays[Mesh.ARRAY_BONES] == null:
				continue
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var rest := PackedFloat32Array()
			for p in verts:
				rest.append_array(PackedFloat32Array([p.x, p.y, p.z]))
			var out := []
			out.resize(Mesh.ARRAY_MAX)
			for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_INDEX]:
				out[k] = arrays[k]
			out[Mesh.ARRAY_COLOR] = _colors(mat, verts, arrays[Mesh.ARRAY_COLOR])
			out[Mesh.ARRAY_CUSTOM0] = rest
			LivingFigures.add_surface(mesh, out, {"glow": float(_said(mat, "glow", 0.0))})
	return mesh


# The color each of `verts` (m, at rest) has in a piece's material `mat`: its own, what is `painted` on it, its marks.
static func _colors(mat: ShaderMaterial, verts: PackedVector3Array, painted: Variant) -> PackedColorArray:
	var base := (_said(mat, "color", Color.GRAY) as Color).srgb_to_linear()
	var tints := PackedColorArray()
	if painted is PackedColorArray and bool(_said(mat, "tinted", false)):
		tints = painted
	var at: PackedVector3Array = _said(mat, "mark_at", PackedVector3Array())
	var size: PackedVector3Array = _said(mat, "mark_size", PackedVector3Array())
	var colors: PackedColorArray = _said(mat, "mark_color", PackedColorArray())
	var marks := int(_said(mat, "marks_n", 0))
	var out := PackedColorArray()
	for i in verts.size():
		var c := base * tints[i].srgb_to_linear() if i < tints.size() else base
		for m in marks:
			if ((verts[i] - at[m]) / size[m]).length() < 1.0:
				c = colors[m].srgb_to_linear()
		c.a = 1.0
		out.append(c)
	return out


static func _said(mat: ShaderMaterial, key: String, dflt: Variant) -> Variant:
	var v: Variant = mat.get_shader_parameter(key)
	return dflt if v == null else v
