extends RefCounted
class_name FigureCompare

## FigureCompare - a 3D figure measured against its character's painted turnaround ([Turnaround], data/turnaround.json): the
## sheet's views read and named, the figure rendered square-on from each one's side ([method FigureStudio.shots]; a side view
## from both of its sides, the nearer kept), and each pair measured band by band from the soles up. Each band is named by the
## joint at its height, and its edges by the side of the figure they are on (its left, right, front or back), so a designer
## reads "its shoulders stand 2 cm out on each side" before it looks.
##
## [method compare] renders on the app's thread (the studio's) and measures on a worker. What it gives is data; the designer's
## words for it are FigureTools' (rules/figures/designer.yaml).

## The sides of a figure a picture's edge may lie on: a direction in its own space (it faces +z, its own left +x).
const SIDES := {"left": Vector3(1, 0, 0), "right": Vector3(-1, 0, 0), "front": Vector3(0, 0, 1), "back": Vector3(0, 0, -1)}


## The turnaround among sheets [param sheets] (picture paths) a figure is measured against: the one at [param pick] (from 0)
## where it is given and reads, else the first that reads as one. `{path, image, views}` - `views` its regions left to right -
## or {} for none.
static func sheet_of(sheets: Array, pick := -1) -> Dictionary:
	var order: Array = sheets if pick < 0 else sheets.slice(pick, pick + 1)
	for p: Variant in order:
		var path := String(p)
		var img := Image.load_from_file(path) if FileAccess.file_exists(path) else null
		if img == null or img.is_empty():
			continue
		var views := Turnaround.views_of(img)
		if pick >= 0 or Turnaround.is_turnaround(views):
			return {"path": path, "image": img, "views": views}
	return {}


## Figure [param spec] (its pictures in [param folder]) measured against sheet [param sheet] ([method sheet_of]), its views
## named [param names] left to right (by how many it has where empty), standing as [param how] says: `{views, picture}` - each
## view `{name, flipped, score, worst, colors}` (`worst` and `colors` bands as [method Turnaround.measured] gives them, each with
## `joint`, `left_side` and `right_side` added), `picture` one Image of every view's overlay. {} where nothing can be measured,
## `{error}` where the names do not fit the sheet.
static func compare(spec: Dictionary, folder: String, sheet: Dictionary, names: Array[String], how := {}) -> Dictionary:
	var regions: Array[Rect2i] = sheet.get("views", [] as Array[Rect2i])
	if regions.is_empty():
		return {}
	if names.is_empty():
		names = Turnaround.order_of(regions.size())
	if names.size() != regions.size():
		return {"error": "count", "views": regions.size()}
	var dirs: Array[Vector3] = []
	for n in names:
		var d := Turnaround.direction(n)
		if d == Vector3.ZERO:
			return {"error": "name", "name": n}
		dirs.append(d)
		dirs.append(Turnaround.other_side(d))
	var got: Dictionary = await FigureStudio.shots(spec, folder, how, dirs)
	var images: Array[Image] = got.get("images", [] as Array[Image])
	if images.size() != dirs.size():
		return {}
	var rest := FigureBody.rest_of(spec.get("joints", {}) as Dictionary)
	var img: Image = sheet["image"]
	var cm_px := float(got["cm_px"])
	return await Workers.away(func() -> Dictionary: return measure(img, regions, names, dirs, images, cm_px, rest),
		"figure compare", {})


## The pure half of [method compare], on any thread: each view of [param img] at [param regions], named [param names], against
## the renders [param images] (two a view: from [param dirs]' side and its other side), [param cm_px] centimeters a render's
## pixel, its bands named by the joints of [param rest].
static func measure(img: Image, regions: Array[Rect2i], names: Array[String], dirs: Array[Vector3], images: Array[Image],
		cm_px: float, rest: Dictionary) -> Dictionary:
	var views: Array = []
	var overlays: Array[Image] = []
	for i in regions.size():
		var best := {}
		var best_model := {}
		var best_view := {}
		var best_dir := Vector3.ZERO
		var flipped := false
		for k in 2:
			var shot := images[i * 2 + k]
			if k == 1 and dirs[i * 2 + 1].is_equal_approx(dirs[i * 2]):
				break
			var model := Turnaround.silhouette_of(shot, true)
			var view := Turnaround.silhouette(img, regions[i], shot.get_height())
			var m := Turnaround.measured(view, model, cm_px)
			if not m.is_empty() and (best.is_empty() or float(m["score"]) > float(best["score"])):
				best = m
				best_model = model
				best_view = view
				best_dir = dirs[i * 2 + k]
				flipped = k == 1
		if best.is_empty():
			continue
		var worst := Turnaround.worst(best)
		var colors := Turnaround.off_colors(best)
		for b: Variant in worst + colors:
			_named(b as Dictionary, best_dir, rest)
		views.append({"name": names[i], "flipped": flipped, "score": float(best["score"]), "worst": worst, "colors": colors})
		overlays.append(Turnaround.overlay(best_view, best_model))
	return {"views": views, "picture": _laid(overlays)}


## The mean score of [param result]'s views ([method compare]): 0 for none.
static func score_of(result: Dictionary) -> float:
	var views: Array = result.get("views", [])
	var sum := 0.0
	for v: Variant in views:
		sum += float((v as Dictionary)["score"])
	return sum / views.size() if not views.is_empty() else 0.0


# Band [param b] named: the joint of [param rest] whose height is nearest its middle (a left one for a pair), and the sides of
# the figure its picture's left and right edges lie on, seen from [param dir].
static func _named(b: Dictionary, dir: Vector3, rest: Dictionary) -> void:
	var mid := (float(b["lo"]) + float(b["hi"])) * 0.5
	var joint := ""
	var near := INF
	for j: Variant in rest:
		var n := String(j)
		if n.ends_with("_r") or n.contains("_r_") or n.contains("index_") or n.contains("middle_") or n.contains("ring_") \
				or n.contains("pinky_") or n.contains("thumb_") or n.contains("eye") or n.begins_with("jaw"):
			continue
		var d := absf((rest[j] as Vector3).y - mid)
		if d < near:
			near = d
			joint = n
	b["joint"] = joint
	var right := Vector3.UP.cross(dir).normalized()
	b["right_side"] = _side(right)
	b["left_side"] = _side(-right)


static func _side(v: Vector3) -> String:
	var best := ""
	var most := -INF
	for k: String in SIDES:
		var d := v.dot(SIDES[k] as Vector3)
		if d > most:
			most = d
			best = k
	return best


# Pictures [param shots] side by side on one sheet, made smaller where it would be wider than an agent is shown whole.
static func _laid(shots: Array[Image]) -> Image:
	if shots.is_empty():
		return null
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var out := Image.create(w * shots.size(), h, false, Image.FORMAT_RGB8)
	for i in shots.size():
		out.blit_rect(shots[i], Rect2i(Vector2i.ZERO, shots[i].get_size()), Vector2i(i * w, 0))
	var edge := TextGen.LOOK_EDGE
	if out.get_width() > edge:
		out.resize(edge, int(float(h) * edge / out.get_width()), Image.INTERPOLATE_LANCZOS)
	return out
