extends "res://tests/unit_ok_case.gd"

## living_figures_unit - the figures a row's copies may be ([LivingFigures]):
##
## - every one of data/living/ is built, and does what it says it does;
## - a row asking for a figure or an act there is none of is told so (control: one that asks for what there is is not);
## - copies in step are in one pose a share of the act apart, whatever the episode's number (control: those that are not differ);
## - what a figure holds is seen in its hand, not buried in it (control: a phone set inside a palm);
## - a crowd's walk is drawn with fewer triangles on the same points, and a figure that goes nowhere has none.
##
##   a unit of tests/world/cities_units_check.gd (`-- --only=living_figures_unit`)
##
## Group: cities

const ARMS := {"key": "arms",
	"acts": {"figure": "robot_arm", "does": {"picks up and sets down": 1}, "in_step": true, "apart": 0.25}}


func _init() -> void:
	var told := LivingFigures.told()
	_ok(told.size() >= 8, "there are figures to tell of: %s" % [told.map(func(d: Dictionary) -> String: return d["key"])])
	for key: String in ["robot_arm", "toe_man", "lioness"]:
		var who := LivingFigures.figure(key)
		_ok(who != null and who.mesh.get_surface_count() > 0 and not who.acts.is_empty(), "%s is built" % key)
	_ok(not LivingFigures.problems({"figure": "nobody"}, "x").is_empty(), "a figure there is none of is refused")
	_ok(not LivingFigures.problems({"figure": "robot_arm", "does": {"sings": 1}}, "x").is_empty(),
		"...and an act it does not know")
	_ok(LivingFigures.problems(ARMS["acts"], "x").is_empty(), "CONTROL: what there is is not")

	var one := _arms(ARMS, 3)
	var other := _arms(ARMS, 99)
	one.tick(10.0, 0.1, Vector3.ZERO, 100.0)
	other.tick(12.0, 0.1, Vector3.ZERO, 100.0)
	_ok(_same(one, 0, other, 1), "a quarter of an act later the second is as the first was")
	_ok(not _same(one, 0, one, 1), "CONTROL: at one moment the two are not")
	var loose := ARMS.duplicate(true)
	(loose["acts"] as Dictionary)["in_step"] = false
	var mine := _arms(loose, 3)
	mine.tick(10.0, 0.1, Vector3.ZERO, 100.0)
	_ok(not _same(one, 0, mine, 0), "CONTROL: nor is one that keeps its own time")
	for f: LivingFigures in [one, other, mine]:
		f.free()
	var away := _arms(ARMS, 3)
	var off := Vector3(0.0, 0.0, 1e6)
	away.tick(10.0, 0.1, off, 100.0)
	_ok((away.get_child(1) as Skeleton3D).position.is_equal_approx(Vector3(1, 0, 0)),
		"one too far off to be moved stands in its place")
	_ok(is_equal_approx((away.get_child(1) as Skeleton3D).scale.x, 0.5), "...and at its size")
	away.free()

	var walk := LivingFigures.gait("tall_hatted_man")
	var few := walk.fewer(900)
	_ok(few.surface_get_array_index_len(0) <= 5400 and few.surface_get_array_index_len(0) > 1350
		and few.surface_get_array_len(0) == walk.mesh.surface_get_array_len(0), "a crowd's walker has %d triangles of %d" % [
		few.surface_get_array_index_len(0) / 3, walk.mesh.surface_get_array_index_len(0) / 3])
	_ok(LivingFigures.gait("robot_arm") == null, "what goes nowhere has no walk")
	_noticed()
	_held()
	quit(0 if _fails == 0 else 1)


# One that notices turns its head to a camera near it, and to neither one far off nor one behind it (control: one that does not
# notice).
func _noticed() -> void:
	var row := {"acts": {"figure": "tall_hatted_man", "does": {"stands": 1}, "each": [1000, 1000]}}
	var plain := _arms(row, 5)
	var sees := row.duplicate(true)
	sees["acts"]["notices"] = 1.0
	var aware := _arms(sees, 5)
	var at := (aware.get_child(0) as Skeleton3D).position
	var turned := func(eye: Vector3) -> float:
		for f: LivingFigures in [plain, aware]:
			f.tick(3.0, 0.1, eye, 100.0)
		var head := (aware.get_child(0) as Skeleton3D).find_bone("head")
		# (the joint's own turn: out of the tree a skeleton works no whole poses)
		return rad_to_deg((plain.get_child(0) as Skeleton3D).get_bone_pose_rotation(head).angle_to(
			(aware.get_child(0) as Skeleton3D).get_bone_pose_rotation(head)))
	var tall := (aware.get_child(0) as Skeleton3D).scale.x
	var front := (aware.get_child(0) as Skeleton3D).transform.basis.z.normalized()
	var side := (aware.get_child(0) as Skeleton3D).transform.basis.x.normalized()
	_ok(turned.call(at + (front + side) * tall * 3.0) > 25.0, "its head goes to a camera near it (%.0f degrees)" % turned.call(at
		+ (front + side) * tall * 3.0))
	_ok(turned.call(at + (front + side) * tall * 40.0) < 1.0, "not to one far off")
	_ok(turned.call(at - front * tall * 3.0) < 3.0, "nor to one behind it")
	plain.free()
	aware.free()


func _arms(row: Dictionary, seed: int) -> LivingFigures:
	var p := Distribution.Placed.new()
	p.key = "arms"
	var copies := InstancedProps.Copies.new()
	for i in 2:
		copies.xforms.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.5), Vector3(i, 0, 0)))
	p.copies = {"a#member#0": copies}
	return LivingFigures.of(p, row, seed)


func _same(a: LivingFigures, i: int, b: LivingFigures, j: int) -> bool:
	var x := a.get_child(i) as Skeleton3D
	var y := b.get_child(j) as Skeleton3D
	for k in x.get_bone_count():
		if x.get_bone_pose_rotation(k).angle_to(y.get_bone_pose_rotation(k)) > 0.002:
			return false
	return true


## How much of a held thing's surface is clear of the skin, at the least.
const SEEN := 0.4
## How far from its joint a hand's own skin goes (cm).
const HAND := 16.0


func _held() -> void:
	var held := 0
	for key: String in LivingFigures.told().map(func(d: Dictionary) -> String: return d["key"]):
		var file := LivingFigures.said(key)
		for w: Dictionary in file.get("worn", []):
			if String(w["joint"]).begins_with("hand"):
				held += 1
				var clear := _clear(file, w)
				_ok(clear >= SEEN, "%s: what is on %s is %d%% clear of the skin" % [key, w["joint"], roundi(clear * 100.0)])
	_ok(held > 0, "there are things held: %d" % held)
	var inside := {"joint": "hand_r", "part": {"shape": "box", "size": [6.5, 13, 1.0], "at": [26, 73, 6.6], "round": 0.6}}
	var hid := _clear(LivingFigures.said("toe_man"), inside)
	_ok(hid < SEEN, "CONTROL: a phone inside the palm is only %d%% clear" % roundi(hid * 100.0))


# The share of worn thing `w`'s surface outside the hand's skin in figure file `file`, as it stands.
func _clear(file: Dictionary, w: Dictionary) -> float:
	var mesh := ArrayMesh.new()
	LivingFigures._surface(mesh, (w["part"] as Dictionary).duplicate(true), w, func(at: PackedVector3Array) -> Array:
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(at.size() * FigureBuild.BONES_PER)
		weights.resize(at.size() * FigureBuild.BONES_PER)
		weights.fill(1.0 / FigureBuild.BONES_PER)
		return [bones, weights])
	if mesh.get_surface_count() == 0:
		return 0.0
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# (by its area: a rounded edge has most of the points and little of what is seen)
	var clear := 0.0
	var all := 0.0
	for i in range(0, index.size(), 3):
		var a := points[index[i]] * 100.0
		var b := points[index[i + 1]] * 100.0
		var c := points[index[i + 2]] * 100.0
		var area := (b - a).cross(c - a).length()
		all += area
		if not _in_skin((a + b + c) / 3.0, file):
			clear += area
	return clear / maxf(all, 1e-6)


# Whether `p` is inside the skin of file `file`'s hand.
func _in_skin(p: Vector3, file: Dictionary) -> bool:
	var at: Array = file["joints"]["hand_r"]
	var hand := Vector3(at[1], at[2], at[3])
	for s: Dictionary in file["skin"]:
		var q := Vector3(absf(p.x), p.y, p.z) if bool(s.get("mirror", true)) else p
		for stroke: Dictionary in s["strokes"]:
			if bool(stroke.get("carve", false)):
				continue
			var line: Array = stroke["points"]
			if line.any(func(a: Array) -> bool: return hand.distance_to(Vector3(a[0], a[1], a[2])) > HAND):
				continue
			for i in line.size():
				var a: Array = line[i]
				var b: Array = line[mini(i + 1, line.size() - 1)]
				var from := Vector3(a[0], a[1], a[2])
				var along := Vector3(b[0], b[1], b[2]) - from
				var u := clampf((q - from).dot(along) / maxf(along.length_squared(), 1e-6), 0.0, 1.0)
				if q.distance_to(from + along * u) < lerpf(float(a[3]), float(b[3]), u):
					return true
	return false
