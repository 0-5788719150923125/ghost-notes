extends HandLayer
class_name BodySurface

## BodySurface - a body's layer ([constant HandLayer.SURFACES] `body`): any other hard thing in its place, a verb's law laid on
## its surface where the hand reaches it ([method on]; [method tap], the brush's sweep, [method brush]) - its point `at` the set
## measures, out of it along `normal`, its strokes along `along` ([method spot_of]) - and the rig its row `shakes` swayed as a
## stroke or a tap sways it (`shake`: Hz, settling s, radians at 1 m/s; rolled by `roll`), each frame in the work's about where it
## stood ([method work_tick], [method sway]). The laying is a worker's: pure on the act and the set's `geo`.
##
## Test: tests/studio/studio_script_check.gd.

## The rigs a stroke or a tap sways, as they stood when the set landed ({role: Transform3D}), the set they are of, its rigs, and
## how each rolls as it sways ({role: its tip's roll}).
var _bases := {}
var _seen: Dictionary = {}
var _rigs := {}
var _rolls := {}


## The camera's or the microphone's body rubbed or scratched by a hand nobody sees: it sways a little with the strokes.
static func on(act: Dictionary, verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var o := VerbLaws.stroke_opts(act, verb)
	o["press"] = float(o["press"]) * 0.6
	o["press_to"] = o["press"]
	var g := VerbLaws.strokes(seed, secs, o)
	var s := spot_of(thing, geo)
	var a1: Vector3 = s["along"]
	var a2 := (s["normal"] as Vector3).cross(a1).normalized()
	var u: PackedFloat32Array = g["u"]
	var w: PackedFloat32Array = g["w"]
	var n := u.size()
	var here := PackedVector3Array()
	here.resize(n)
	var sway_k := PackedFloat32Array()
	sway_k.resize(n)
	for i in n:
		here[i] = lis.affine_inverse() * ((s["at"] as Vector3) + a1 * u[i] + a2 * w[i])
		sway_k[i] = u[i] / maxf(float(o["reach"]), 0.005) * 0.0012 * (g["on"] as PackedFloat32Array)[i]
	out["shake"][String(row_of(geo, thing).get("shakes", "camera"))] = sway_k
	var c := {"kind": verb, "on": String(row_of(geo, thing)["material"]),
		"by": tool_of(act, String(VerbLaws.VERBS[verb]["tool"])),
		"lanes": lanes(here, Gesture.speeds(u, w), g["press"])}
	if row_of(geo, thing).has("body"):
		c["body"] = row_of(geo, thing)["body"]
	(out["sound"]["contacts"] as Array).append(c)


## The powder brush swept over it ([method BrushTool.sweep]).
static func brush(act: Dictionary, verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	BrushTool.sweep(act, verb, thing, secs, geo, out)


## Tapped in rolls ([method HandLayer.taps_on]): a nail's click and what the thing rings with.
static func tap(act: Dictionary, _verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	taps_on(act, thing, secs, geo, out, BodySurface)


## Where a roll of taps [param tp] lands on body [param thing], `{at, body}`: its surface's point, ringing as its row says, the
## rig it `shakes` swayed by each tap ([param out]'s `shake`).
static func tap_spot(_act: Dictionary, thing: String, geo: Dictionary, out: Dictionary, tp: Dictionary, _work: float,
	_seed: int) -> Dictionary:
	var s := spot_of(thing, geo)
	var spot := {"at": s["at"], "body": row_of(geo, thing).get("body")}
	var who := String(row_of(geo, thing).get("shakes", ""))
	if not who.is_empty():
		out["shake"][who] = shake(tp["hits"], (tp["lift"] as PackedFloat32Array).size(), row_of(geo, thing)["shake"])
	return spot


## A hard thing's surface where it is worked: its point, which way is out of it, and which way the strokes run along it.
static func spot_of(thing: String, geo: Dictionary) -> Dictionary:
	var row := row_of(geo, thing)
	var lis: Transform3D = geo["listener"]
	return {"at": geo.get(String(row.get("at", "")), lis.origin), "normal": way(geo, row.get("normal", "y")),
		"along": way(geo, row.get("along", "x"))}


## A way named by a row: a vector (`[x, y, z]`), `x`, `y` or `z` (the listener's axes), else what the set measured by that name.
static func way(geo: Dictionary, v: Variant) -> Vector3:
	if v is Array:
		return FormatPart.as_vec3(v)
	var lis: Transform3D = geo["listener"]
	match String(v):
		"x":
			return lis.basis.x
		"y":
			return lis.basis.y
		"z":
			return lis.basis.z
	return geo[String(v)] if geo.get(String(v)) is Vector3 else lis.basis.y


## A tap's shake: each hit sets the thing swaying ([param row]: Hz, settling s, radians at 1 m/s), summed - [param n] samples.
static func shake(hits: Array, n: int, row: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / Gesture.RATE
		var a := 0.0
		for h: Variant in hits:
			var since := t - float(h["t"])
			if since > 0.0 and since < float(row[1]) * 6.0:
				a += float(h["speed"]) * float(row[2]) * exp(-since / float(row[1])) * sin(TAU * float(row[0]) * since)
		out[i] = a
	return out


## As the work's frame begins at show time [param t] ([param solver] false): each rig a stroke or a tap sways swayed as the
## hands' acts sway it then ([method HandsWork.hold_at]'s `shake`).
func work_tick(t: float, solver: bool) -> void:
	var by := hands_work
	if solver or by == null:
		return
	var sv := by.set_view()
	if sv.stood.is_empty():
		return
	sway(sv.stood, sv.things, by.hold_at(t)["shake"])


## Each rig a stroke or a tap sways ([param things]' `shakes`) on set [param stood], swayed by [param by] (`{role: radians}`)
## about where it stood when the set landed, rolled as its row says (`roll`, of its tip). The rigs it sways are taken as they
## stand the first time a set is told ([method bases]).
func sway(stood: Dictionary, things: Dictionary, by: Dictionary) -> void:
	for role: Variant in bases(stood, things):
		var a := float(by.get(role, 0.0))
		(_rigs[role] as PropRig).node.transform = (_bases[role] as Transform3D) \
			* Transform3D(Basis.from_euler(Vector3(a, 0.0, a * float(_rolls[role]))), Vector3.ZERO)


## The rigs a stroke or a tap sways on set [param stood] ([param things]' `shakes`), as they stood when it landed: `{role:
## Transform3D}`.
func bases(stood: Dictionary, things: Dictionary) -> Dictionary:
	if not is_same(stood, _seen):
		_seen = stood
		_bases = {}
		_rolls = {}
		_rigs = stood["rigs"]
		for k: Variant in things:
			var role := String((things[k] as Dictionary).get("shakes", ""))
			if not role.is_empty() and _rigs.has(role) and not _bases.has(role):
				_bases[role] = (_rigs[role] as PropRig).node.transform
				_rolls[role] = _roll_of(things, role)
	return _bases


## How rig [param role] rolls as it sways: the `roll` of the first thing that sways it.
static func _roll_of(things: Dictionary, role: String) -> float:
	for k: Variant in things:
		if String((things[k] as Dictionary).get("shakes", "")) == role:
			return float((things[k] as Dictionary).get("roll", 0.0))
	return 0.0
