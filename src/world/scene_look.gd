extends RefCounted
class_name SceneLook

## SceneLook - a set as an agent placing its things sees it ([PropTools], [SceneTools]): a report in numbers ([method report]) -
## the tops things stand on, the stretches the show keeps clear, every thing's box and footprint where it stands, each pair that
## pass into each other, what stands off its top or in a clear stretch, and one thing asked about measured against those near
## it - and pictures of the set as it stands ([method views]): from above with every thing numbered as the report numbers it,
## from the viewer's side, and close on the thing asked about.
##
## WHAT THE VIDEO SHOWS IS THE SHOW'S OWN EYE, never a view made up here: handed the eye as the show has it at a moment (`eyes`:
## [method Format.show_eye], now and wherever the agent jumped the video to), the report says which things are wholly in its
## frame, cut by its edge or out of it, and what stretch of each top it takes in ([method sight]), and a picture is drawn
## through it. Built from the note's makes and places and what the set's
## generator was handed ([method SetPart.build_of]), never the playing set's own nodes; what the show lays in a clear stretch
## (a book another part builds) is drawn as a plain slab.
##
## A SET WITH CAMERAS OF ITS OWN (its definition's `scene`, [method recorded]) is looked at through those, and told where its
## things fall through each, what stands on a point of what, and the faces of what it stands in ([method _told_of]).
##
## Every word of the report and the pictures' captions is rules/table/scene.md's, or the file a set's `scene` names. Test:
## tests/world/scene_look_unit.gd (the measures), tests/studio/studio_script_check.gd (a set with cameras);
## tests/format/book_look_probe.gd `--scene` saves the pictures.

const RULES := "table/scene"
## How big a view is (px), the lens and pitch of the view from the viewer's side (degrees), how far back it stands (the share of
## what would fit all it takes in from any side), and how far round the thing asked about its close views stand back (its size's
## times).
const VIEW := Vector2i(1152, 720)
const FRONT_FOV := 32.0
const FRONT_PITCH := 42.0
const FRONT_FIT := 0.8
const BACK := 3.2
## A gap this small (cm) is a touch, and one thing is measured against those nearer than this (cm).
const TOUCH := 0.6
const NEAR := 40.0
## How far round what stands the whole views reach (m), and how thick a clear stretch's slab is drawn (m).
const ROUND := 0.1
const SLAB := 0.025
## How far out a corner of the show's frame that never comes down to a top is taken to see (m).
const SEEN_FAR := 60.0


## The set of format [param key] stood from [param makes], [param places] and [param inputs] as an agent placing [param role]
## (a name a place is written under; "": the whole set) sees it: `{report, views}` - the report made on a worker, the pictures
## saved in [param dir] (none where nothing can be drawn here). [param eyes]: the show's own eye at each moment asked about
## ([method sight]), each measured in the report and looked through in a picture; with none the report says the camera is not
## known.
static func look(key: String, makes: Dictionary, places: Dictionary, inputs: Dictionary, role: String, dir: String,
	eyes: Array = []) -> Dictionary:
	var built: Dictionary = await Workers.away(func() -> Dictionary: return SetPart.build_of(key, makes, places, inputs),
		"a set built", {})
	if built.is_empty():
		return {"report": "", "views": []}
	var m := of_built(key, built, makes, places, role, eyes)
	var pics: Array = await _views(built, m, role, dir) if PropStudio.can_see() else []
	var root: Node = built.get("root")
	if root != null and is_instance_valid(root):
		if root.is_inside_tree():
			root.queue_free()
		else:
			root.free()
	return {"report": report(m), "views": pics}


## Whether format [param key]'s set has cameras of its own to be looked at through.
static func recorded(key: String) -> bool:
	return not String(Format.part_settings(key, "set").get("scene", "")).is_empty()


## What [method of_built] measured, in words.
static func report(m: Dictionary) -> String:
	return Rules.say(String(m["words"]) + ".report", m)


## The stood set [param built] ([method SetPart.build_of]) measured ([method measured]), and with cameras of its own what they see
## of it.
static func of_built(key: String, built: Dictionary, makes: Dictionary, places: Dictionary, role: String,
	eyes: Array = []) -> Dictionary:
	var boxes := {}
	for k: Variant in (built.get("rigs", {}) as Dictionary):
		boxes[String(k)] = SetPlaces.box_of(((built["rigs"] as Dictionary)[k] as PropRig).node)
	var m := measured(key, boxes, built.get("ground", []), makes, places, role, eyes)
	m["words"] = String(Format.part_settings(key, "set").get("scene", "")) if recorded(key) else RULES
	if recorded(key):
		_told_of(key, built, m)
	return m


## The things of format [param key]'s set, each by its name the box it stands in ([param boxes]: `{name: AABB}`), on the surfaces
## [param ground] ([Resting]), measured for an agent placing [param role], as the report's names: `place`, the lists `tops`,
## `clear`, `over`, `things` (each numbered `n`, with its box `at`), `into`, `near`, the texts `off` and `kept`, their `has_`
## flags, `focus` the thing asked about, and `sights`: what the show's eye sees at each of [param eyes] ([method sight]), said.
## Lengths are centimeters. Pure.
static func measured(key: String, boxes: Dictionary, ground: Array, makes: Dictionary, places: Dictionary,
	role: String, eyes: Array = []) -> Dictionary:
	var spec := Format.part_settings(key, "set")
	var named := SetPlaces.place_names(spec, makes)
	var tops: Array = []
	var surfaces: Array = ground.filter(func(s: Dictionary) -> bool:
		return not (s.get("outline", PackedVector2Array()) as PackedVector2Array).is_empty())
	for s: Dictionary in surfaces:
		var b := Geo.bounds(s["outline"])
		tops.append({"name": String(s.get("name", "the top")), "y": _n(float(s["y"])), "x0": _n(b.position.x), "x1": _n(b.end.x),
			"z0": _n(b.position.y), "z1": _n(b.end.y)})
	var clear: Array = []
	var clear_rects: Array[Rect2] = []
	var over: Array = []
	for th: Dictionary in SetPlaces.each_thing(spec.get("things", [])):
		if not (th.get("spread") is Dictionary):
			continue
		var rule := StoodOn.spread_rule(th["spread"], ground)
		for c: Rect2 in rule["clear"]:
			if not clear_rects.has(c):
				clear_rects.append(c)
				clear.append({"x0": _n(c.position.x), "x1": _n(c.end.x), "z0": _n(c.position.y), "z1": _n(c.end.y)})
		var o: Rect2 = rule["over"]
		over.append({"x0": _n(o.position.x), "x1": _n(o.end.x), "z0": _n(o.position.y), "z1": _n(o.end.y), "rect": o})
	var rows := {}
	for th: Dictionary in SetPlaces.each_thing(spec.get("things", [])):
		rows[String(th.get("key", ""))] = th
	var things: Array = []
	var n := 0
	for k: Variant in boxes:
		n += 1
		var name := String(k)
		var b: AABB = boxes[k]
		var row: Dictionary = rows.get(name, {})
		var r := String(row.get("role", PropMakes.role_of_key(name)))
		var placed_as := String(row.get("placed_as", name))
		var make: Dictionary = makes.get(name, makes.get(r, {})) if makes.get(name, makes.get(r, {})) is Dictionary else {}
		var moved: Dictionary = places.get(placed_as, {}) if places.get(placed_as) is Dictionary else {}
		things.append({"n": n, "name": name,
			"what": String(make.get("kept", (PropMakes.ROLES.get(r, {}) as Dictionary).get("label", name.replace("_", " ")))),
			"asked": String(make.get("asked", "")), "has_asked": not String(make.get("asked", "")).is_empty(),
			"middle": _v(b.get_center()), "size": _v(b.size), "x0": _n(b.position.x), "x1": _n(b.end.x), "z0": _n(b.position.z),
			"z1": _n(b.end.z), "foot": _n(b.position.y), "top": _n(b.end.y), "moved": JSON.stringify(moved),
			"has_moved": not moved.is_empty(), "placed": named.has(placed_as), "focus": placed_as == role, "at": b,
			"called": name.replace("_", " "), "copy": r != name,
				"under": _v(Vector3(b.get_center().x, b.position.y, b.get_center().z))})
	var into: Array = []
	var near: Array = []
	for i in things.size():
		for j in range(i + 1, things.size()):
			var a: Dictionary = things[i]
			var b: Dictionary = things[j]
			var g := gap(a["at"], b["at"])
			if g < -TOUCH:
				into.append({"a": String(a["name"]), "b": String(b["name"]), "by": _c(-g)})
			if (bool(a["focus"]) or bool(b["focus"])) and g < NEAR:
				var one: Dictionary = a if bool(a["focus"]) else b
				var other: Dictionary = b if bool(a["focus"]) else a
				near.append({"other": String(other["name"]), "named": String(other["called"]), "one": String(one["called"]),
					"into": g < -TOUCH,
					"touching": absf(g) <= TOUCH,
					"apart": g > TOUCH, "by": _c(absf(g))})
	var off: Array = []
	var kept: Array = []
	for t: Dictionary in things:
		if not bool(t["placed"]):
			continue
		var foot := Rect2((t["at"] as AABB).position.x, (t["at"] as AABB).position.z, (t["at"] as AABB).size.x,
			(t["at"] as AABB).size.z)
		if not StoodOn.on_tops(foot, surfaces) and not bool((places.get(String(t["name"]), {}) as Dictionary).get("hung", false)):
			off.append(String(t["name"]))
		if clear_rects.any(func(c: Rect2) -> bool: return StoodOn.apart(foot, c) < -TOUCH * 0.01):
			kept.append(String(t["name"]))
	var sights := PackedStringArray()
	var through: Array = []
	for e: Variant in eyes:
		var seen := sight(e, things, surfaces)
		if bool(seen["missed"]):
			seen["why"] = Rules.say("%s.why.%s" % [RULES, String(seen["why"])]).strip_edges()
		sights.append(Rules.say(RULES + (".no_sight" if bool(seen["missed"]) else ".sight"), seen).strip_edges())
		if not bool(seen["missed"]):
			through.append(e)
	return {"sights": "\n\n".join(sights), "has_sights": not sights.is_empty(), "eyes": through,
		"place": place_of(key), "tops": tops, "has_tops": not tops.is_empty(), "clear": clear,
		"has_clear": not clear.is_empty(),
		"over": over, "has_over": not over.is_empty(), "things": things, "has_things": not things.is_empty(),
		"into": into, "has_into": not into.is_empty(), "off": ", ".join(PackedStringArray(off)), "has_off": not off.is_empty(),
		"kept": ", ".join(PackedStringArray(kept)), "has_kept": not kept.is_empty(), "near": near,
			"has_near": not near.is_empty(),
		"focus": role, "has_focus": things.any(func(t: Dictionary) -> bool: return bool(t["focus"])),
		"asked_focus": not role.is_empty(), "clear_rects": clear_rects, "surfaces": surfaces}


## What the cameras of the stood set [param built] see of what [param m] measured, as its words' names: where each stands, each
## thing's `through`, the `faces` of what the set stands in, and the `relations` of the one asked about; `cameras` the cameras
## themselves.
static func _told_of(key: String, built: Dictionary, m: Dictionary) -> void:
	var words := String(m["words"])
	var rigs: Dictionary = built.get("rigs", {})
	var geo: Dictionary = built.get("geo", {})
	var eye := Transform3D(Basis.looking_at(WorldPart.look_of(key) - WorldPart.eye_of(key), Vector3.UP), WorldPart.eye_of(key))
	var cameras: Array = [{"name": "eye", "xf": eye, "fov": WorldPart.fov_of(key), "aspect": 16.0 / 9.0}]
	var lens := ScreenPart.sees(key, rigs)
	if not lens.is_empty():
		cameras.append(lens.merged({"name": "lens"}))
		m.merge({"lens": _v((lens["xf"] as Transform3D).origin), "lens_fov": roundi(float(lens["fov"])),
			"toward": _v((lens["xf"] as Transform3D).origin - (lens["xf"] as Transform3D).basis.z)})
	for t: Dictionary in m["things"]:
		var through := ""
		for c: Dictionary in cameras:
			var f := framed(t["at"], c["xf"], float(c["fov"]), float(c["aspect"]))
			var seen := bool(f["seen"])
			var said := {String(c["name"]): true, "out": not seen, "off": String(f["off"]), "dist": _n(float(f["dist"]))}
			if seen:
				said.merge({"x0": "%.2f" % f["lo"].x, "x1": "%.2f" % f["hi"].x, "y0": "%.2f" % f["lo"].y, "y1": "%.2f"
					% f["hi"].y,
					"has_cut": not (f["cut"] as PackedStringArray).is_empty(), "cut": " and ".join(f["cut"]),
						"tall": roundi(float(f["tall"]) * 100.0)})
			through += Rules.say(words + ".seen", said).strip_edges()
		t["through"] = through
	var faces := PackedStringArray()
	for g: Variant in built.get("grounds", {}):
		var rig: PropRig = rigs.get(g)
		if rig == null or rig.face_names().is_empty():
			continue
		var list: Array = []
		for n: Variant in rig.face_names():
			var xf := rig.node.transform * rig.face_xf(String(n))
			var size := rig.face_size(String(n))
			var out := xf.basis.z.normalized()
			list.append({"name": String(n).replace("_", " "), "middle": _v(xf.origin), "w": _n(size.x), "h": _n(size.y),
				"facing": "[%.1f, %.1f, %.1f]" % [out.x, out.y, out.z]})
		faces.append(Rules.say(words + ".faces", {"of": String(g).replace("_", " ").to_upper(), "faces": list}).strip_edges())
	var relations: Array = []
	for t: Dictionary in SetPlaces.each_thing(Format.part_settings(key, "set").get("things", [])):
		var said := _rests(words, t, rigs) if t.get("at") is Dictionary else ""
		if not said.is_empty() and String(m["focus"]) in [String(t["key"]), String((t["at"] as Dictionary)["of"])]:
			relations.append(said)
	var look := WorldPart.look_of(key)
	m.merge({"cameras": cameras, "has_lens": not lens.is_empty(), "eye": _v(eye.origin), "look": _v(look),
		"fov": roundi(WorldPart.fov_of(key)),
		"wide": roundi(rad_to_deg(2.0 * atan(tan(deg_to_rad(WorldPart.fov_of(key)) * 0.5) * 16.0 / 9.0))),
		"ear": _v((geo["listener"] as Transform3D).origin) if geo.get("listener") is Transform3D else "",
			"shelf": _n(SetPart.shelf_of(key)),
		"aside": _n(HeadPlan.SIDEWAYS), "nearest": _n(HeadPlan.NEAREST), "highest": _n(HeadPlan.HIGHEST),
			"faces": "\n\n".join(faces),
		"has_faces": not faces.is_empty(), "relations": relations, "focus": String(m["focus"]).replace("_", " "),
		"focus_loud": String(m["focus"]).replace("_", " ").to_upper()}, true)


## How thing [param t] of a set, standing on another's point, stands to it in [param rigs], said; "" where either is not there.
static func _rests(words: String, t: Dictionary, rigs: Dictionary) -> String:
	var on := String((t["at"] as Dictionary)["of"])
	var mine: PropRig = rigs.get(String(t["key"]))
	var its: PropRig = rigs.get(on)
	var by: Variant = mine.point_in_thing(String(t.get("by", ""))) if mine != null and its != null else null
	if not (by is Vector3):
		return ""
	var point := String((t["at"] as Dictionary).get("point", ""))
	var head: Vector3 = mine.node.transform * (by as Vector3)
	var box := SetPlaces.box_of(its.node)
	var under := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var at: Variant = its.point_in_thing(point) if point != "foot" else null
	if at is Vector3:
		under = its.node.transform * (at as Vector3)
	var up := under.y - head.y
	return Rules.say(words + ".rests", {"one": on.replace("_", " "), "other": String(t["key"]).replace("_", " "), "point": point,
		"by": String(t["by"]).replace("_", " "), "top": String(t["by"]) == "top", "above": up > TOUCH * 0.01, "below": up < -TOUCH
			* 0.01,
		"on": absf(up) <= TOUCH * 0.01, "cm": _n(absf(up)),
			"across": _n(Vector2(under.x - head.x, under.z - head.z).length())}).strip_edges()


## How far apart boxes [param a] and [param b] are (cm): above 0 the gap between them, below 0 how far they pass into each other.
static func gap(a: AABB, b: AABB) -> float:
	var apart := Vector3(maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x), 0.0),
		maxf(maxf(a.position.y - b.end.y, b.position.y - a.end.y), 0.0),
		maxf(maxf(a.position.z - b.end.z, b.position.z - a.end.z), 0.0))
	if apart.length() > 0.0:
		return apart.length() * 100.0
	var into := minf(minf(minf(a.end.x - b.position.x, b.end.x - a.position.x),
		minf(a.end.y - b.position.y, b.end.y - a.position.y)),
		minf(a.end.z - b.position.z, b.end.z - a.position.z))
	return -into * 100.0


## Where box [param b] falls in a view from [param eye] (looking down its -z), its lens [param vfov] degrees tall and [param
## aspect] times as wide: `{seen, x, y, lo, hi, cut, share, tall, dist, off}` - `x` and `y` its middle from -1 (the left, the
## bottom edge) to 1, `lo` and `hi` the corners of what of it is in view, `cut` the frame's edges it runs past, `share` how much
## of what it covers is in the frame (0-1), `tall` the share of the view's height it fills, `dist` meters to its middle, `off`
## where it lies out of view ("" where it is seen). Pure.
static func framed(b: AABB, eye: Transform3D, vfov: float, aspect: float) -> Dictionary:
	var tv := tan(deg_to_rad(vfov) * 0.5)
	var th := tv * aspect
	var inv := eye.affine_inverse()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var ahead := 0
	for i in 8:
		var c := inv \
			* (b.position + Vector3(b.size.x * float(i & 1), b.size.y * float((i >> 1) & 1), b.size.z * float((i >> 2) & 1)))
		if c.z > -0.01:
			continue
		ahead += 1
		var q := Vector2((c.x / -c.z) / th, (c.y / -c.z) / tv)
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	var dist := eye.origin.distance_to(b.get_center())
	if ahead == 0:
		return {"seen": false, "off": "behind it", "dist": dist}
	var seen := hi.x > -1.0 and lo.x < 1.0 and hi.y > -1.0 and lo.y < 1.0
	var off := ""
	if not seen:
		off = "left of the frame" if hi.x <= -1.0 \
			else ("right of the frame" if lo.x >= 1.0 else ("below the frame" if hi.y <= -1.0 else "above the frame"))
	var in_lo := Vector2(clampf(lo.x, -1.0, 1.0), clampf(lo.y, -1.0, 1.0))
	var in_hi := Vector2(clampf(hi.x, -1.0, 1.0), clampf(hi.y, -1.0, 1.0))
	var whole := (hi.x - lo.x) * (hi.y - lo.y)
	return {"seen": seen, "x": clampf((lo.x + hi.x) * 0.5, -9.0, 9.0), "y": clampf((lo.y + hi.y) * 0.5, -9.0, 9.0),
		"lo": in_lo, "hi": in_hi, "cut": _cut_edges(lo, hi),
		"share": clampf((in_hi.x - in_lo.x) * (in_hi.y - in_lo.y) / whole, 0.0, 1.0) if whole > 1e-9 and seen else float(seen),
		"tall": (clampf(hi.y, -1.0, 1.0) - clampf(lo.y, -1.0, 1.0)) * 0.5, "dist": dist, "off": off}


## The frame's edges a thing seen from [param lo] to [param hi] (view units) runs past.
static func _cut_edges(lo: Vector2, hi: Vector2) -> PackedStringArray:
	var out := PackedStringArray()
	if lo.x < -1.0:
		out.append("left")
	if hi.x > 1.0:
		out.append("right")
	if lo.y < -1.0:
		out.append("bottom")
	if hi.y > 1.0:
		out.append("top")
	return out


## What the show's eye [param e] sees of [param things] ([method measured]'s) and of the tops [param surfaces], as rules/table/
## scene.md's `sight` names it: `moment`, `length`, `now`, and - where it has an `xf` - the lists `tops` ({name, none, corners,
## x0, x1, z0, z1}: the stretch of each top in the frame), `cut` ({name, n, edges, share, fixed}) and `unseen` ({name, n, off,
## fixed}; `fixed`: the set's own, which no place moves), the
## text `whole`, and their `has_` flags; where it has none, `missed` and `why`. An eye is `{name, moment, length, xf, fov,
## aspect}` in the set's own frame ([method Format.show_eye]). Nothing hidden behind another thing is told: the picture shows
## that. Pure.
static func sight(e: Dictionary, things: Array, surfaces: Array) -> Dictionary:
	var out := {"moment": String(e.get("moment", "")), "length": String(e.get("length", "")),
		"now": String(e.get("name", "")) == "now", "missed": not (e.get("xf") is Transform3D), "why": String(e.get("why", ""))}
	if bool(out["missed"]):
		return out
	var xf: Transform3D = e["xf"]
	var fov := float(e.get("fov", 40.0))
	var aspect := float(e.get("aspect", 16.0 / 9.0))
	var whole := PackedStringArray()
	var cut: Array = []
	var unseen: Array = []
	for t: Dictionary in things:
		var f := framed(t["at"], xf, fov, aspect)
		if not bool(f["seen"]):
			unseen.append({"name": String(t["name"]), "n": int(t["n"]), "off": String(f["off"]),
				"fixed": not bool(t.get("placed", true))})
		elif (f["cut"] as PackedStringArray).is_empty():
			whole.append("[%d] %s" % [int(t["n"]), String(t["name"])])
		else:
			cut.append({"name": String(t["name"]), "n": int(t["n"]), "edges": " and ".join(f["cut"] as PackedStringArray),
				"share": str(roundi(float(f["share"]) * 100.0)), "fixed": not bool(t.get("placed", true))})
	var tops: Array = []
	for s: Dictionary in surfaces:
		var seen := seen_of(xf, fov, aspect, float(s["y"]), s["outline"])
		var row := {"name": String(s.get("name", "the top")), "none": seen.is_empty()}
		if not seen.is_empty():
			var b := Geo.bounds(seen)
			var pts := PackedStringArray()
			for p in seen:
				pts.append("[%d, %d]" % [roundi(p.x * 100.0), roundi(p.y * 100.0)])
			row.merge({"corners": ", ".join(pts), "x0": _n(b.position.x), "x1": _n(b.end.x), "z0": _n(b.position.y),
				"z1": _n(b.end.y)})
		tops.append(row)
	out.merge({"tops": tops, "has_tops": not tops.is_empty(), "whole": ", ".join(whole), "has_whole": not whole.is_empty(),
		"cut": cut, "has_cut": not cut.is_empty(), "unseen": unseen, "has_unseen": not unseen.is_empty()})
	return out


## The stretch of a top at height [param y] with outline [param outline] (x by z) that a view from [param eye] takes in, its lens
## [param vfov] degrees tall and [param aspect] times as wide: the frame's four corners cast onto the top's plane (one that never
## comes down to it, [constant SEEN_FAR] out) and cut to the outline. Empty where it sees none of it. Pure.
static func seen_of(eye: Transform3D, vfov: float, aspect: float, y: float, outline: PackedVector2Array) -> PackedVector2Array:
	var tv := tan(deg_to_rad(vfov) * 0.5)
	var th := tv * aspect
	var quad := PackedVector2Array()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var dir := (eye.basis * Vector3(c.x * th, c.y * tv, -1.0)).normalized()
		var reach := (y - eye.origin.y) / dir.y if dir.y < -1e-4 else SEEN_FAR
		var hit := eye.origin + dir * clampf(reach, 0.0, SEEN_FAR)
		quad.append(Vector2(hit.x, hit.z))
	var best := PackedVector2Array()
	var most := 0.0
	for poly: PackedVector2Array in Geometry2D.intersect_polygons(outline, quad):
		var b := Geo.bounds(poly)
		if b.get_area() > most:
			most = b.get_area()
			best = poly
	return best


## Pictures of [param built] as [param m] measured it ([method measured]), saved in [param dir]: from above (every thing
## numbered), from the viewer's side, with a thing asked about, [param role], from its right and from above it, and through the
## show's own eye at each moment it was measured from, numbered too. Their paths. Drawn here: [param built]'s root is put in a
## viewport of its own.
static func _views(built: Dictionary, m: Dictionary, role: String, dir: String) -> Array:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = VIEW
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	PropStudio.tree().root.add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	world.add_child(built["root"])
	SetFlames.still(built)
	var cameras: Array = m.get("cameras", [])
	if cameras.is_empty():
		StudioLook.light(world)
	var cam := Camera3D.new()
	cam.environment = StudioLook.environment()
	cam.near = 0.01
	cam.far = 40.0
	world.add_child(cam)
	var things: Array = m["things"]
	# what the show lays in each clear stretch, as a plain slab on the top under it
	for c: Rect2 in m["clear_rects"]:
		var slab := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(c.size.x, SLAB, c.size.y)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.78, 0.74, 0.66)
		box.material = mat
		slab.mesh = box
		var y := Resting.ground_at(m["surfaces"], c.get_center())
		slab.position = Vector3(c.get_center().x, (y if y > -INF else 0.0) + SLAB * 0.5, c.get_center().y)
		world.add_child(slab)
	# what the whole views take in: the things a place moves (every thing, where none is and nothing is spread), the clear
	# stretches and the stretches things are spread over
	var all := AABB()
	var first := true
	var framed: Array = things.filter(func(t: Dictionary) -> bool: return bool(t["placed"]))
	for t: Dictionary in framed if not framed.is_empty() or not (m["over"] as Array).is_empty() else things:
		all = (t["at"] as AABB) if first else all.merge(t["at"])
		first = false
	for c: Rect2 in m["clear_rects"]:
		var b := AABB(Vector3(c.position.x, all.position.y if not first else 0.0, c.position.y),
			Vector3(c.size.x, SLAB, c.size.y))
		all = b if first else all.merge(b)
		first = false
	for o: Dictionary in m["over"]:
		var r: Rect2 = o["rect"]
		var b := AABB(Vector3(r.position.x, all.position.y if not first else 0.0, r.position.y),
			Vector3(r.size.x, SLAB, r.size.y))
		all = b if first else all.merge(b)
		first = false
	all = all.grow(ROUND)
	var mid := all.get_center()
	var caption := _label(vp, 18)
	caption.position = Vector2(10, 6)
	var marks: Array = []
	for t: Dictionary in things:
		var l := _label(vp, 15)
		l.text = str(int(t["n"]))
		marks.append(l)
	var aspect := float(VIEW.x) / float(VIEW.y)
	var reach := all.size.length() * 0.5
	var front := Basis.from_euler(Vector3(-deg_to_rad(FRONT_PITCH), 0.0, 0.0))
	var shots: Array = cameras.map(func(c: Dictionary) -> Array: return [String(c["name"]), c["xf"], float(c["fov"]), 0.0, false, c])
	if cameras.is_empty():
		shots = [["above", Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(mid.x, all.end.y + 2.0, mid.z)),
			0.0,
				maxf(all.size.z, all.size.x / aspect), true],
			["front", Transform3D(front, mid + front.z * (reach * FRONT_FIT / tan(deg_to_rad(FRONT_FOV) * 0.5))), FRONT_FOV, 0.0,
				true]]
	for t: Dictionary in things:
		if not bool(t["focus"]):
			continue
		var c := (t["at"] as AABB).get_center()
		var r := maxf((t["at"] as AABB).size.length() * 0.5, 0.08)
		shots.append(["side", Transform3D(Basis.looking_at(Vector3.LEFT, Vector3.UP), c + Vector3(r * BACK, 0.03, 0.0)), 40.0,
			0.0,
			false])
		shots.append(["over", Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), c + Vector3(0.0, r * BACK, 0.0)), 40.0,
			0.0,
			false])
	# ...and through the show's own eye at each moment asked about, the frame as wide as the video's
	var eyes: Array = m.get("eyes", [])
	for i in eyes.size():
		var e: Dictionary = eyes[i]
		shots.append(["camera", e["xf"], float(e.get("fov", 40.0)), 0.0, true, e, i])
	DirAccess.make_dir_recursive_absolute(dir)
	var out: Array = []
	for s: Variant in shots:
		var eye: Dictionary = s[5] if (s as Array).size() > 5 else {}
		vp.size = Vector2i(VIEW.x, roundi(float(VIEW.x) / clampf(float(eye["aspect"]), 0.4, 3.0))) if eye.has("aspect") else VIEW
		cam.transform = s[1]
		if float(s[2]) > 0.0:
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			cam.fov = float(s[2])
		else:
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = float(s[3])
		caption.text = Rules.say("%s.shot.%s" % [m["words"], String(s[0])], {"focus": role.replace("_", " "),
			"moment": String(eye.get("moment", "")), "now": String(eye.get("name", "")) == "now",
				"has_eyes": not eyes.is_empty()})
		for i in marks.size():
			var l: Label = marks[i]
			var top := (things[i]["at"] as AABB).get_center() + Vector3(0.0, (things[i]["at"] as AABB).size.y * 0.5, 0.0)
			l.visible = bool(s[4]) and not cam.is_position_behind(top)
			l.position = cam.unproject_position(top) - Vector2(6.0, 10.0)
		var img: Image = await PropStudio.render(vp, PropStudio.FRAMES)
		if img != null:
			var path := dir.path_join("scene_%s.png"
				% (String(s[0]) if (s as Array).size() < 7 else "camera_%d" % (int(s[6]) + 1)))
			Files.save_image(img, path)
			out.append(path)
	vp.queue_free()
	return out


static func _label(vp: SubViewport, px: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	vp.add_child(l)
	return l


## [param m] meters as centimeters to the half.
static func _n(m: float) -> String:
	return str(snappedf(m * 100.0, 0.5))


## [param c] centimeters to the tenth.
static func _c(c: float) -> String:
	return str(snappedf(c, 0.1))


static func _v(v: Vector3) -> String:
	return "[%s, %s, %s]" % [_n(v.x), _n(v.y), _n(v.z)]


## Format [param key]'s place said in words ("the study").
static func place_of(key: String) -> String:
	return "the " + Registry.label(Format.REGISTRY, key).to_lower() if Format.REGISTRY.has(key) else "the set"
