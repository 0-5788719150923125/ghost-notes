extends RefCounted
class_name TopView

## TopView - what a camera over a top sees of it: the eye stood at a pitch, a distance and a turn round what it looks at ([method
## stood]), the stretch of the top in its picture ([method seen_points]), how tall a thing can stand anywhere on it and be seen
## whole ([method headroom_at]), and what it sees past the top's far edge, as the room's picture is asked for ([method past]).
## The top is the world's floor plane here: y 0, x across, z toward whoever sits at it (meters).
##
## Pure, any thread. Test: tests/world/top_view_unit.gd.

## How far down the frame the line of [method headroom_at] runs, as a share of its height, and how far under a thing's top it is
## held (m): what just touches the frame's edge is not seen whole.
const CLEAR := 0.03
const UNDER := 0.01
## A 36 x 24 mm frame's half height: a lens is said in millimeters on one.
const HALF_FRAME := 12.0

## How far nearer than the middle of the picture work is done, and how clear of everything its spot is kept, each tried in turn
## until one is found (m).
const WORKED_NEARER := 0.06
const CLEAR_BY: Array[float] = [0.1, 0.075, 0.05, 0.0]


## A drawn view ([Draws]: `pitch` and `yaw` degrees, `dist` from `target`, and whatever else was drawn) with the `camera` it
## stands, each list of three numbers in it a Vector3.
static func stood(drawn: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in drawn:
		var v: Variant = drawn[k]
		out[k] = Vector3(float(v[0]), float(v[1]), float(v[2])) if v is Array and (v as Array).size() == 3 else v
	var target: Vector3 = out["target"]
	var yaw := deg_to_rad(float(out["yaw"]))
	var p := deg_to_rad(float(out["pitch"]))
	var eye := target + Vector3(sin(yaw) * cos(p), sin(p), cos(yaw) * cos(p)) * float(out["dist"])
	out["camera"] = Transform3D(Basis.looking_at(target - eye, Vector3.UP), eye)
	return out


## The top as the camera [param cam] with [param fov] sees it, sampled: the middle of every cell of [param grid] over [param rect]
## (x by z) that lies on [param top] (a top made safe, [BuiltTop]) and in the picture.
static func seen_points(cam: Transform3D, fov: float, top: Dictionary, rect: Rect2, grid: Vector2i) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in points(rect, grid):
		if not BuiltTop.inside(top, Vector2(p.x, p.z), 0.0):
			continue
		var sp: Variant = Cameras.project(cam, fov, p)
		if sp != null and (sp as Vector2).x > 0.0 and (sp as Vector2).x < 1.0 and (sp as Vector2).y > 0.0 \
			and (sp as Vector2).y < 1.0:
			out.append(p)
	return out


## The middle of every cell of [param grid] over [param rect] (x by z), on the top.
static func points(rect: Rect2, grid: Vector2i) -> PackedVector3Array:
	var out := PackedVector3Array()
	var cell := rect.size / Vector2(grid)
	for gy in grid.y:
		for gx in grid.x:
			out.append(Vector3(rect.position.x + (gx + 0.5) * cell.x, 0.0, rect.position.y + (gy + 0.5) * cell.y))
	return out


## How tall a thing at [param p] (x by z) can stand and be seen whole (m): where the vertical through it meets the plane every
## point at the frame's top lies on. That plane passes through the lens, so the height is linear in x and z and every height's
## line on the top is straight. INF where the frame's top never reaches over it; 0 where it cuts the top itself.
static func headroom_at(cam: Transform3D, fov: float, p: Vector2) -> float:
	var r := headroom_plane(cam, fov)
	return INF if is_inf(r.z) else maxf(p.x * r.x + p.y * r.y + r.z, 0.0)


## [method headroom_at] as the plane it is, before it is kept above the top: the height at (x, z) is x * r.x + z * r.y + r.z.
## r.z is INF where the frame's top never comes down over the top.
static func headroom_plane(cam: Transform3D, fov: float) -> Vector3:
	var k := tan(deg_to_rad(fov * 0.5))
	# in the camera's own space the frame's top is l.y = -(0.5 - CLEAR) * 2 k l.z
	var n := cam.basis * Vector3(0.0, 1.0, (1.0 - 2.0 * CLEAR) * k)
	if n.y <= 1e-6:
		return Vector3(0.0, 0.0, INF)
	var c := cam.origin
	return Vector3(-n.x / n.y, -n.z / n.y, c.y + (n.x * c.x + n.z * c.z) / n.y - UNDER)


## [method headroom_at] told at [param p], whole centimeters found in steps of half of one, up to [param most].
static func headroom_cm(cam: Transform3D, fov: float, p: Vector2, most := 0.6) -> int:
	var h := 0.0
	while h < most:
		var top: Variant = Cameras.project(cam, fov, Vector3(p.x, h + UNDER, p.y))
		if top == null or (top as Vector2).y < CLEAR:
			break
		h += 0.005
	return roundi(h * 100.0)


## What the camera sees past a top whose far edge is at [param far_z], [param high] over the floor, asked for as a photograph from
## its eye through a [param lens] (millimeters), tilted down to the middle of the band it sees there, so that band lies across the
## picture's middle, where a painter puts the place: `{view, lens_mm, tilt, eye_cm, band, floor_m}` - `tilt` degrees under level,
## `band` `[from, to]` degrees under level (the frame's top, the far edge), `floor_m` how far off the floor is across the
## picture's middle.
static func past(cam: Transform3D, fov: float, far_z: float, high: float, lens: float) -> Dictionary:
	var fwd := -cam.basis.z
	var top := rad_to_deg(asin(clampf(-fwd.y, -1.0, 1.0))) - fov * 0.5
	var ahead := Vector2(fwd.x, fwd.z).normalized()
	var across := (cam.origin.z - far_z) / maxf(-ahead.y, 0.2)
	var edge := rad_to_deg(atan2(cam.origin.y, across))
	var tilt := roundf((maxf(top, 0.0) + edge) * 0.5)
	var eye := high + cam.origin.y
	return {"view": "tilted", "lens_mm": lens, "tilt": tilt, "eye_cm": roundi(eye * 100.0),
		"band": [snappedf(top, 0.1), snappedf(edge, 0.1)], "floor_m": snappedf(eye / tan(deg_to_rad(maxf(tilt, 1.0))), 0.1)}


## How far down picture [param view] ([method past]) a line of sight [param below] degrees under level lies, as a share of its
## height from its top (outside 0-1 off the picture).
static func down_picture(view: Dictionary, below: float) -> float:
	var half := atan(HALF_FRAME / maxf(float(view["lens_mm"]), 1.0))
	return 0.5 + tan(deg_to_rad(below - float(view.get("tilt", 0.0)))) / (2.0 * tan(half))


## Where on the top work is best seen by the camera [param cam], large and whole: the middle of its picture, [constant
## WORKED_NEARER] toward whoever sits there (x by z).
static func worked_at(cam: Transform3D) -> Vector2:
	var fwd := -cam.basis.z
	var aim := cam.origin + fwd * (-cam.origin.y / minf(fwd.y, -0.05))
	return Vector2(aim.x, aim.z + WORKED_NEARER)


## The spot nearest [param goal] (x by z) on the top whose outline is [param top_o] ([method BuiltTop.top_outline]) that is clear
## of every rectangle of [param keep], by the first of [constant CLEAR_BY] that finds one: [param goal] itself where none does.
static func clear_spot(goal: Vector2, top_o: Dictionary, keep: Array) -> Vector3:
	for clear in CLEAR_BY:
		var best := Vector2.INF
		var best_d := INF
		for gz in range(-10, 13):
			for gx in range(-20, 21):
				var p := goal + Vector2(float(gx), float(gz)) * 0.01
				if BuiltTop.sdf(top_o, p) > -clear * 0.5:
					continue
				var free := true
				for b: Rect2 in keep:
					if Vector2(maxf(0.0, maxf(b.position.x - p.x, p.x - b.end.x)),
						maxf(0.0, maxf(b.position.y - p.y, p.y - b.end.y))).length() < clear:
						free = false
						break
				if free and p.distance_to(goal) < best_d:
					best_d = p.distance_to(goal)
					best = p
		if best != Vector2.INF:
			return Vector3(best.x, 0.0, best.y)
	return Vector3(goal.x, 0.0, goal.y)


## A camera's frame on the top: its edge walked round, each ray to where it meets the top - or [param reach] out, where it never
## comes down to it. A polygon on the top (x, z).
static func frame_on(cam: Transform3D, fov: float, reach := 3.0) -> PackedVector2Array:
	var k := tan(deg_to_rad(fov * 0.5))
	var edge: Array = []
	for i in 40:
		edge.append(Vector2(float(i) / 20.0 - 1.0, 1.0))
	for i in 40:
		edge.append(Vector2(1.0, 1.0 - float(i) / 20.0))
	for i in 40:
		edge.append(Vector2(1.0 - float(i) / 20.0, -1.0))
	for i in 40:
		edge.append(Vector2(-1.0, -1.0 + float(i) / 20.0))
	var out := PackedVector2Array()
	for e: Variant in edge:
		var d := (cam.basis * Vector3((e as Vector2).x * k * 16.0 / 9.0, (e as Vector2).y * k, -1.0)).normalized()
		var q: Vector3
		if d.y < -0.02:
			q = cam.origin + d * minf(-cam.origin.y / d.y, reach)
		else:
			q = cam.origin + Vector3(d.x, 0.0, d.z).normalized() * reach
		out.append(Vector2(q.x, q.z))
	return out
