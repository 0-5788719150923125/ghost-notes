extends "res://tests/unit_ok_case.gd"

## figure_wear_unit - what a 3D figure wears, each a prop put on a slot ([FigureWear]), on a small figure of the plain body's
## joints (data/figures/plain.json) with one piece, the props written in place.
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=figure_wear_unit`)
##
## - GIRTH IS READ FROM THE SCULPT: a body whose arm strokes are twice as thick is twice as thick round its upper arm.
## - A FIT KEEPS EACH POINT'S PLACE ALONG ITS BONE: a point halfway down the plain body's forearm and 5 cm out from it is halfway
##   down a forearm half as long again, twice as far out where the arm is twice as thick (CONTROL: fitted to the plain body
##   itself, it stays where it was written).
## - AN UNKNOWN NAME IS SAID: a slot there is none of, a prop not in the library, two things on one slot.
## - A RIGID WEAR SITS ON ITS SLOT: a hat's foot is at the top of the head, riding the head alone.
## - A SKINNED WEAR FOLLOWS ITS JOINTS: a band written round the plain body's upper arm is round this body's longer one, and
##   follows the upper arm most.
## - ONE THING A SLOT: a second hat takes the first's place; taken off, nothing is on the head.
## - A SIDED WEAR IS MIRRORED: a glove on the right lies across x from one on the left (CONTROL: on the left it is at +x).
## - A SIDED WEAR IS ONE SIDE'S: a boot shell (drawn on both sides, as every shell is) worn on each foot is one boot a foot,
##   each on its own side (CONTROL: the same shell worn on the legs, a slot of no side, is on both).
## - A THING WORN WITH A LAYER IS IN THE GARMENTS' ORDER: a mail shirt 3 cm off the torso at layer 0.5 is under a surcoat (layer
##   1), the surcoat kept off it in front and behind (CONTROL: with no layer it is made on the body alone, through the surcoat).
## - A SCULPTED PIECE WITH A LAYER LIES OVER THE GARMENTS UNDER IT: a strap down the chest at layer 2 lies on a surcoat (layer
##   1), out past it, and the surcoat beside it is as it is on the strapless side (CONTROL: with no layer the surcoat is kept
##   off it, bulging out over it).
## - A FIGURE IS FRAMED WHOLE ([method FigureStudio.whole_framed]): a halo 40 cm over its head is in its box, which is as deep as
##   it is wide round its middle (CONTROL: without it, the box is the body's, short of where the halo would be).
## - A LOOK IS SET ON WHAT IT WEARS TOO ([FigureLook]): a drawn one in the figure's shader; Plain in each of its prop's own
##   materials, a surface each - a hanging cloth too, its own material told the limbs it lies over as the figure's shader is
##   (CONTROL: a thing that does not hang is told none).
##
## Group: figures

var plain: Dictionary
var rest0: Dictionary


func _init() -> void:
	plain = JSON.parse_string(FileAccess.get_file_as_string(FigureWear.PLAIN_FILE))
	rest0 = FigureBody.rest_of(plain["joints"] as Dictionary)

	# girth
	var thin := {"pieces": [{"mirror": true, "strokes": [{"points": [[17, 133, -2, 4.0], [20, 108, -3, 4.0]]}]}]}
	var thick := {"pieces": [{"mirror": true, "strokes": [{"points": [[17, 133, -2, 8.0], [20, 108, -3, 8.0]]}]}]}
	var g1 := FigureWear.girths(thin, rest0)
	var g2 := FigureWear.girths(thick, rest0)
	_ok(absf(float(g2["upper_arm_l"]) / float(g1["upper_arm_l"]) - 2.0) < 0.01 and absf(float(g2["upper_arm_r"]) - 8.0) < 0.01,
		"a body whose arm strokes are twice as thick is twice as thick round its upper arm (%.1f, %.1f)"
		% [float(g1["upper_arm_l"]), float(g2["upper_arm_l"])])

	# the fit
	var a0: Vector3 = rest0["forearm_l"]
	var b0: Vector3 = rest0["hand_l"]
	var out := (b0 - a0).cross(Vector3(0, 0, 1)).normalized()
	var p := (a0 + b0) * 0.5 + out * 5.0
	var rest1 := rest0.duplicate()
	rest1["hand_l"] = a0 + (b0 - a0) * 1.5
	var girth0 := {"forearm_l": 3.0}
	var girth1 := {"forearm_l": 6.0}
	var moved := FigureWear.fitted(PackedVector3Array([p]), rest0, girth0, rest1, girth1, ["forearm_l"])[0]
	var a1: Vector3 = rest1["forearm_l"]
	var b1: Vector3 = rest1["hand_l"]
	var foot := Geometry3D.get_closest_point_to_segment(moved, a1, b1)
	_ok(absf(foot.distance_to(a1) / a1.distance_to(b1) - 0.5) < 0.02 and absf(moved.distance_to(foot) - 10.0) < 0.2,
		"a point halfway down the forearm is halfway down a longer one, twice as far out (%.2f along, %.1f cm out)"
		% [foot.distance_to(a1) / a1.distance_to(b1), moved.distance_to(foot)])
	var same := FigureWear.fitted(PackedVector3Array([p]), rest0, girth0, rest0, girth0, ["forearm_l", "upper_arm_l"])[0]
	_ok(same.distance_to(p) < 0.01, "CONTROL: fitted to the plain body itself it stays where it was written")

	# checks
	var said := FigureWear.checked([{"slot": "tail", "prop": "x"}, {"slot": "head", "prop": "no such prop in any library"},
		{"slot": "head", "thing": _hat(6.0)}])
	_ok(said.size() == 3 and str(said).contains("tail") and str(said).contains("not in the library")
		and str(said).contains("second"),
		"a slot there is none of, a prop not in the library and two on one slot are each said: %s" % str(said))

	# a small figure: the plain body's joints, one piece
	var spec := {"name": "small", "joints": plain["joints"], "cut": false, "pieces": [{"name": "torso", "color": "#c0a080",
		"bones": ["hips", "spine", "chest"], "strokes": [{"points": [[0, 100, 0, 12], [0, 130, 0, 12]]}]}]}
	var fig := FigureBuild.build(spec, "")
	var errs := FigureWear.put_on(fig, spec, [{"slot": "head", "thing": _hat(6.0)}])
	var hat: MeshInstance3D = (fig["wears"] as Dictionary).get("head")
	var hat_id := hat.get_instance_id() if hat != null else 0
	var tip: Vector3 = rest0.get("head_tip", Vector3.ZERO)
	var lowest := _lowest(hat)
	_ok(errs.is_empty() and hat != null and absf(lowest - tip.y / 100.0) < 0.01 and _main_bone(fig, hat) == "head",
		"a hat's foot is at the top of the head (%.3f m, the head's top %.3f m), riding the head %s"
			% [lowest, tip.y / 100.0, str(errs)])

	# skinned: a band round the plain body's upper arm, on a body with longer arms
	var ua: Vector3 = rest0["upper_arm_l"]
	var fa: Vector3 = rest0["forearm_l"]
	var band := {"thing": {"name": "band", "parts": [{"shape": "sculpt", "material": "m", "strokes": [{"points": [
		[ua.x + (fa.x - ua.x) * 0.4, ua.y + (fa.y - ua.y) * 0.4, ua.z + (fa.z - ua.z) * 0.4, 5.0],
		[ua.x + (fa.x - ua.x) * 0.6, ua.y + (fa.y - ua.y) * 0.6, ua.z + (fa.z - ua.z) * 0.6, 5.0]]}]}]},
		"materials": {"m": {"color": "#4060a0"}}}
	var long_joints: Dictionary = (plain["joints"] as Dictionary).duplicate(true)
	for j: String in ["forearm_l", "hand_l"]:
		if long_joints.get(j) is Array:
			var v := FigureBody.v3(long_joints[j])
			var w := ua + (v - ua) * 1.4
			long_joints[j] = [w.x, w.y, w.z]
	var long_spec := spec.duplicate(true)
	long_spec["joints"] = long_joints
	var lfig := FigureBuild.build(long_spec, "")
	FigureWear.put_on(lfig, long_spec, [{"slot": "torso", "thing": band}])
	var worn: MeshInstance3D = (lfig["wears"] as Dictionary).get("torso")
	var lrest: Dictionary = lfig["rest"]
	var mid := (lrest["upper_arm_l"] as Vector3).lerp(lrest["forearm_l"], 0.5) / 100.0
	var middle := _middle(worn)
	_ok(worn != null and middle.distance_to(mid) < 0.02 and _main_bone(lfig, worn) == "upper_arm_l",
		"a band written round the plain body's upper arm is round this body's longer one (%.3f m off), following it most (%s)"
		% [middle.distance_to(mid) if worn != null else -1.0, _main_bone(lfig, worn) if worn != null else ""])

	# one a slot, and taken off
	FigureWear.put_on(fig, spec, [{"slot": "head", "thing": _hat(4.0)}])
	var hats := 0
	for n: Node in (fig["skeleton"] as Node).get_children():
		hats += 1 if String(n.name).begins_with(FigureWear.PREFIX + "head") else 0
	_ok(hats == 1 and ((fig["wears"] as Dictionary)["head"] as Node).get_instance_id() != hat_id,
		"a second hat takes the first's place (%d on the head)" % hats)
	FigureWear.take_off(fig, "head")
	_ok(not (fig["wears"] as Dictionary).has("head")
		and (fig["skeleton"] as Node).find_child(FigureWear.PREFIX + "head", false, false) == null,
		"taken off, nothing is on the head")

	# mirrored
	var glove := {"slot": "hand", "thing": _hat(3.0)}
	var glove_r := glove.duplicate(true)
	glove_r["side"] = "r"
	FigureWear.put_on(fig, spec, [glove, glove_r])
	var gl := _middle((fig["wears"] as Dictionary)["hand"])
	var gr := _middle((fig["wears"] as Dictionary)["hand_r"])
	_ok(gl.x > 0.1, "CONTROL: held on the left it is at +x (%.3f)" % gl.x)
	_ok(absf(gl.x + gr.x) < 0.005 and absf(gl.y - gr.y) < 0.005, "held on the right it lies across x (%.3f, %.3f)" % [gl.x, gr.x])
	var boot := {"thing": {"name": "a boot", "parts": [{"shape": "shell", "over": ["feet", "legs"], "ease": 0.3,
		"thickness": 0.5, "cuts": [{"at": "shin_l", "past": 20, "keep": "after"}]}]}, "materials": {}}
	FigureWear.put_on(fig, spec, [{"slot": "foot", "thing": boot}, {"slot": "foot", "side": "r", "thing": boot}])
	var bl := _verts((fig["wears"] as Dictionary)["foot"])
	var br := _verts((fig["wears"] as Dictionary)["foot_r"])
	_ok(not bl.is_empty() and not br.is_empty() and _xs(bl).x > 0.0 and _xs(br).y < 0.0,
		"a boot shell worn on each foot is one boot a foot: x %s on the left, %s on the right" % [_xs(bl), _xs(br)])
	FigureWear.take_off(fig, "foot")
	FigureWear.take_off(fig, "foot_r")
	FigureWear.put_on(fig, spec, [{"slot": "legs", "thing": boot}])
	var both := _xs(_verts((fig["wears"] as Dictionary)["legs"]))
	_ok(both.x < 0.0 and both.y > 0.0, "CONTROL: worn on the legs, a slot of no side, it is on both: x %s" % both)
	FigureWear.take_off(fig, "legs")
	FigureLook.apply(fig, "clean")
	var hand := (fig["wears"] as Dictionary)["hand"] as MeshInstance3D
	var gm := hand.get_surface_override_material(0) as ShaderMaterial
	_ok(gm == hand.get_meta(&"cel") and is_equal_approx(float(gm.get_shader_parameter("cut")), 0.12)
		and is_equal_approx(float((gm.next_pass as ShaderMaterial).get_shader_parameter("px")), 3.0),
			"a drawn look is set on what it wears too, in the figure's shader")
	# plain: each of its prop's materials its own surface, drawn in that material, read at rest
	FigureWear.put_on(fig, spec, [{"slot": "head", "thing": {"thing": {"name": "two-tone hat", "parts": [
		{"shape": "ball", "material": "felt", "size": [8, 4, 8]}, {"shape": "ball", "material": "pin", "at": [0, 3, 0],
		"size": [2, 2, 2]}]}, "materials": {"felt": {"kind": "fabric", "color": "#304080"}, "pin": {"kind": "metal",
		"color": "#c0a040"}}}}])
	FigureLook.apply(fig, "lit")
	var two := (fig["wears"] as Dictionary)["head"] as MeshInstance3D
	var own: Array = []
	for i in two.get_surface_override_material_count():
		own.append(two.get_surface_override_material(i))
	var all_own := own.size() == 2
	for m: Variant in own:
		all_own = all_own and m is ShaderMaterial and m != two.get_meta(&"cel") \
			and bool((m as ShaderMaterial).get_shader_parameter("rest_space"))
	_ok(all_own, "under Plain, a thing of two materials is two surfaces, each drawn in its own material read at rest (%d)"
		% own.size())
	FigureLook.apply(fig, "clean")
	_ok(two.get_surface_override_material(1) == two.get_meta(&"cel"), "a drawn look puts the figure's shader back")
	FigureWear.put_on(fig, spec, [{"slot": "skirt", "thing": _hat(6.0)}])
	FigureLook.apply(fig, "lit")
	var skirt := (fig["wears"] as Dictionary).get("skirt") as MeshInstance3D
	var sm := skirt.get_surface_override_material(0) as ShaderMaterial if skirt != null else null
	FigureBuild.pose(fig, {}, {})
	_ok(sm != null and sm != skirt.get_meta(&"cel") and int(sm.get_shader_parameter("drape_n")) == 4
		and sm.get_shader_parameter("drape_r") == (skirt.get_meta(&"cel") as ShaderMaterial).get_shader_parameter("drape_r"),
		"under Plain a hanging cloth is drawn in its own material, told the four limbs it lies over as the figure's shader is")
	var hm := two.get_surface_override_material(0) as ShaderMaterial
	_ok(hm != null and hm.get_shader_parameter("drape_n") == null,
		"CONTROL: a thing that does not hang is told no limbs")
	var tall := FigureBody.tall_of(fig["rest"] as Dictionary) / 100.0
	var bare := FigureStudio.whole_framed(fig)
	var halo := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.1
	ring.outer_radius = 0.12
	halo.mesh = ring
	halo.position = Vector3(0.0, tall + 0.4, 0.0)
	(fig["node"] as Node).add_child(halo)
	var whole := FigureStudio.whole_framed(fig)
	_ok(whole.end.y >= tall + 0.405 and is_equal_approx(whole.size.x, whole.size.z)
		and is_equal_approx(whole.get_center().x, 0.0) and is_equal_approx(whole.get_center().z, 0.0),
		"a figure is framed whole, a halo over its head in its box, as deep as it is wide round its middle: %s" % whole)
	_ok(bare.end.y < tall + 0.3, "CONTROL: without it, the box is the body's: %s" % bare)
	(fig["node"] as Node).free()
	(lfig["node"] as Node).free()
	_layered()
	_strapped()
	quit(1 if _fails > 0 else 0)


# A strap sculpted down the chest's front at x 7, 0.4 cm off the skin, under a surcoat: at a layer over it, and at none.
func _strapped() -> void:
	var base := FigureLibrary.plain()
	base["pieces"] = (base["pieces"] as Array).filter(func(p: Dictionary) -> bool:
		return ["torso", "legs"].has(String(FigureForm.field(p, "form", ""))))
	var rest := FigureBody.rest_of(base["joints"] as Dictionary)
	var torso: Dictionary = FigureForm.expanded(base)["pieces"][0]
	var skin := Props.field_of(FigureParts.strokes_of(torso), true)
	var lo := (rest["spine"] as Vector3).y - 2.0
	var hi := (rest["chest"] as Vector3).y + 6.0
	var points: Array = []
	for k in 5:
		var y := lerpf(hi, lo, float(k) / 4.0)
		points.append([7.0, y, _front(skin, 7.0, y) + 0.4, 1.0])
	var at := lerpf(lo, hi, 0.5)
	var got := {}
	for lay: Variant in [2.0, null]:
		var spec := base.duplicate(true)
		var strap := {"name": "strap", "bones": ["spine", "chest"], "fit": "body", "color": "#7a4a2c", "blend": 3.0,
			"strokes": [{"points": points}]}
		if lay != null:
			strap["layer"] = lay
		(spec["pieces"] as Array).append_array([{"name": "surcoat", "garment": "surcoat"}, strap])
		var made := FigureBuild.build(spec, "")
		var by := {}
		for n: Node in (made["node"] as Node).find_children("*", "MeshInstance3D", true, false):
			by[String(n.name)] = n
		got[lay] = [_cut(by["surcoat"] as MeshInstance3D, at, 7.0, 1.0).x, _cut(by["surcoat"] as MeshInstance3D, at, -7.0, 1.0).x,
			_cut(by["strap"] as MeshInstance3D, at, 7.0, 1.0).x]
		(made["node"] as Node).free()
	var on: Array = got[2.0]
	var under: Array = got[null]
	_ok(float(on[2]) > float(on[0]) + 0.3 and absf(float(on[0]) - float(on[1])) < 0.2,
		"a strap at layer 2 lies on the surcoat, %.2f cm out past it, the surcoat beside it %.2f cm from its strapless side"
			% [float(on[2]) - float(on[0]), float(on[0]) - float(on[1])])
	_ok(float(under[0]) - float(under[1]) > 0.3 and float(under[2]) < float(under[0]),
		"CONTROL: with no layer the surcoat bulges %.2f cm out over it" % (float(under[0]) - float(under[1])))


# How far out in front (z, centimeters) field [param f]'s skin is at x [param x], height [param y].
func _front(f: Dictionary, x: float, y: float) -> float:
	var pts := PackedVector3Array()
	for i in 400:
		pts.append(Vector3(x, y, 30.0 - 0.1 * float(i)))
	var box := AABB(pts[-1], Vector3.ZERO).expand(pts[0])
	var d := Props._sample(f, Props._near(f, box.grow(1.0)), pts)
	for i in pts.size():
		if d[i] < 0.0:
			return pts[i].z
	return 0.0


# A surcoat over a mail shirt, the shirt worn at a layer and at none, on the plain body's torso and legs.
func _layered() -> void:
	var shirt := {"name": "a mail shirt", "parts": [{"shape": "shell", "material": "m", "over": ["torso"], "ease": 3.0,
		"thickness": 0.6}]}
	var past := {}
	for lay: Variant in [0.5, null]:
		var spec := FigureLibrary.plain()
		spec["pieces"] = (spec["pieces"] as Array).filter(func(p: Dictionary) -> bool:
			return ["torso", "legs"].has(String(FigureForm.field(p, "form", ""))))
		(spec["pieces"] as Array).append({"name": "surcoat", "garment": "surcoat"})
		var w := {"slot": "torso", "thing": {"thing": shirt, "materials": {"m": {"kind": "metal"}}}}
		if lay != null:
			w["layer"] = lay
		spec["wears"] = [w]
		var made := FigureBuild.build(spec, "")
		var rest: Dictionary = made["rest"]
		var by := {}
		for n: Node in (made["node"] as Node).find_children("*", "MeshInstance3D", true, false):
			by[String(n.name)] = n
		var at := lerpf((rest["spine"] as Vector3).y, (rest["chest"] as Vector3).y, 0.5)
		var coat := _cut(by["surcoat"] as MeshInstance3D, at)
		var mail := _cut(by[FigureWear.PREFIX + "torso"] as MeshInstance3D, at)
		past[lay] = Vector2(coat.x - mail.x, mail.y - coat.y)
		(made["node"] as Node).free()
	var over: Vector2 = past[0.5]
	var through: Vector2 = past[null]
	_ok(over.x > 0.0 and over.y > 0.0,
		"a mail shirt at layer 0.5 is under the surcoat: the surcoat %.2f cm out of it in front, %.2f behind"
		% [over.x, over.y])
	_ok(through.x < 0.0 or through.y < 0.0, "CONTROL: with no layer it comes through the surcoat: %.2f cm in front, %.2f behind"
		% [through.x, through.y])


# Where the plane y = [param h] (centimeters) cuts [param mi] within [param half] cm of x [param x0]: Vector2(its front, its
# back), z in cm.
func _cut(mi: MeshInstance3D, h: float, x0 := 0.0, half := 5.0) -> Vector2:
	var arr := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var out := Vector2(-INF, INF)
	for t in range(0, idx.size(), 3):
		for e in 3:
			var p := v[idx[t + e]] * 100.0
			var q := v[idx[t + (e + 1) % 3]] * 100.0
			if (p.y - h) * (q.y - h) > 0.0 or is_equal_approx(p.y, q.y):
				continue
			var c := p.lerp(q, (h - p.y) / (q.y - p.y))
			if absf(c.x - x0) < half:
				out = Vector2(maxf(out.x, c.z), minf(out.y, c.z))
	return out


func _hat(r: float) -> Dictionary:
	return {"thing": {"name": "hat", "parts": [{"shape": "sculpt", "material": "m", "strokes": [{"points": [[0, r, 0, r]]}]}]},
		"materials": {"m": {"color": "#803020"}}}


func _verts(mi: MeshInstance3D) -> PackedVector3Array:
	return mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


func _lowest(mi: MeshInstance3D) -> float:
	var least := INF
	for v: Vector3 in _verts(mi):
		least = minf(least, v.y)
	return least


# The least and most x of points [param v]: (least, most).
func _xs(v: PackedVector3Array) -> Vector2:
	var out := Vector2(INF, -INF)
	for q in v:
		out = Vector2(minf(out.x, q.x), maxf(out.y, q.x))
	return out


func _middle(mi: MeshInstance3D) -> Vector3:
	var vs := _verts(mi)
	var sum := Vector3.ZERO
	for v: Vector3 in vs:
		sum += v
	return sum / maxf(float(vs.size()), 1.0)


func _main_bone(fig: Dictionary, mi: MeshInstance3D) -> String:
	var arr := mi.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var by := {}
	for i in bones.size():
		by[bones[i]] = float(by.get(bones[i], 0.0)) + ws[i]
	var best := -1
	for b: Variant in by:
		if best < 0 or float(by[b]) > float(by[best]):
			best = int(b)
	return (fig["skeleton"] as Skeleton3D).get_bone_name(best)
