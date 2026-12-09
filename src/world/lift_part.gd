extends FormatPart
class_name LiftPart

## LiftPart - a thing lifted to the mouth and drunk from (next/formats_as_data.md): a `lift` mark lifts the thing playing `role`
## gently upright out of where it stands and carries it on an arc to the mouth ([method CarryWays.arc]: only as high as clears
## what stands under it), coming up to it from below, just under the eye wherever it is now and out of the picture past its lower
## edge; held there for the sip, and set back the same way - each way as long as the script times it, or longer where the show
## audit's pace asks it ([method lifts_planned]); never tipping, swaying as the hand holding it does. A hand carries it along its
## own way, a Work `follow` ([method work_acts], [method work_paths]); the eye takes in the whole view while it goes. The set
## hands it where the thing stands and how a way clears (its generator's `lift_home`, `lift_tall`, `lift_radius`, `way_clear`,
## `desk_root`); the eye is the format's camera, where it turns as a lift begins the attention's (`eye_spot`).
##
## Test: tests/legacy/bespoke/dispatch_check.gd (the mug drunk from).

const FIELDS := {
	"role": {"label": "Role", "type": "ref", "to": "roles", "default": "mug",
		"blurb": "What its thing plays in the set: what is lifted, where it is heard from."},
	"mouth": {"label": "Mouth", "type": "vec3", "default": [0.03, -0.17, -0.01],
		"blurb": "Where the mouth is in the camera's frame (m): under the picture's lower edge, so it is never before the eye."},
	"lift": {"label": "Lifted", "type": "pair", "default": [0.06, 0.32],
		"blurb": "How far it is lifted out of where it stands, at the least and at the most (m), as what stands under its way asks."},
	"under": {"label": "From under", "type": "number", "default": 0.12,
		"blurb": "How far below the mouth it comes up to it from (m)."},
	"nearer": {"label": "Nearer", "type": "number", "default": 0.05,
		"blurb": "...and from how far nearer the near side (m)."},
	"gap": {"label": "Gap", "type": "number", "default": 0.02,
		"blurb": "How far it keeps over what it passes over (m)."},
	"sway": {"label": "Sway", "type": "pair", "default": [0.0015, 0.0],
		"blurb": "How a hand holding it sways it ([method Gesture.held_of]): how far it drifts (m) and turns (degrees), at the mouth."},
}

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"lift": "mark_lift"}
## A thing lifted (the mug drunk from): brought up gently, carefully, as a full mug is, held at the mouth for a sip, and set back
## down as gently; the voice goes on this far into its way down.
const LIFT_UP := 2.8
const LIFT_HOLD := 3.0
const LIFT_DOWN := 2.4
const LIFT_SAID := 0.5

var _stood := false
var _home := Transform3D()           # where the thing stands, how tall and wide it is, and how a way past the set clears
var _tall := 0.0
var _radius := 0.0
var _clear := Callable()
var _desk_root: Node3D = null        # the set its ways are in
var _seed := 1
var _lifts := {}                     # a lift act -> how long its way up and its way down take (s, [method lifts_planned])
var _ways := {}                      # each way's least, by the camera it was measured for ([method CarryWays.least_secs])
var _held := false                   # whether a hand holds it, as last posed


func stood(on: Dictionary) -> void:
	var made: Dictionary = on.get("generated", {})
	_stood = made.has("lift_home")
	_home = made.get("lift_home", Transform3D())
	_tall = float(made.get("lift_tall", 0.0))
	_radius = float(made.get("lift_radius", 0.0))
	_clear = made.get("way_clear", Callable())
	_desk_root = made.get("desk_root")
	_ways = {}
	_lifts = {}


## The script read ([method Format.part_took]): the night's seed, its sway's.
func took(_parsed: Dictionary, seed: int, _fresh: bool) -> void:
	_seed = seed


func reseed(seed: int) -> void:
	_seed = seed


## How far it is lifted on its way from [param home] up to [param mouth]: no higher than clears what stands under its way (`lift`;
## the tallest it may be where nothing lower clears).
func lift_of(home: Vector3, mouth: Vector3) -> float:
	return CarryWays.arc_lift(home, mouth, vec2("lift"), float(setting("nearer")), float(setting("under")),
		func(samples: PackedVector3Array) -> bool:
			return bool(_clear.call(samples, _radius, _tall, float(setting("gap")), [String(setting("role"))])) \
				if _clear.is_valid() \
				else true)


## Where it is [param s] of its way (0 where it stands at [param home], 1 at the mouth at [param mouth]).
func way_at(home: Vector3, mouth: Vector3, s: float) -> Vector3:
	return CarryWays.arc(home, mouth, lift_of(home, mouth), s, float(setting("nearer")), float(setting("under")))


## How long each lift's way up to the mouth and back down takes: as the script times it, or longer where its way is longer than
## that allows at the show audit's pace - the mouth under the eye as the camera the plan turns to has it as the lift begins and at
## the mouth. As timed until the set stands.
func lifts_planned() -> void:
	_lifts = {}
	if not _stood:
		return
	var plan := format.act_plan()
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	var mouth_at := vec3("mouth")
	var nearer := float(setting("nearer"))
	var under := float(setting("under"))
	for i in mini(acts.size(), t0s.size()):
		if String((acts[i] as Dictionary)["kind"]) != "lift" or t0s[i] == INF:
			continue
		var up := LIFT_UP / sps[i]
		var least := 0.0
		for when: Variant in [t0s[i] - 0.01, t0s[i], t0s[i] + up]:
			least = maxf(least, CarryWays.least_secs(_ways, format.asked("eye_spot", [when], {}), String(setting("role")),
				func(cam: Transform3D) -> Callable:
					var home := _home.origin
					var mouth := cam * mouth_at
					var lift := lift_of(home, mouth)
					var mid := Vector3(0.0, _tall * 0.5, 0.0)
					return func(u: float) -> Vector3: return CarryWays.arc(home, mouth, lift, Hands.smooth(u), nearer, under) + mid))
		_lifts[i] = Vector2(maxf(up, least), maxf(LIFT_DOWN / sps[i], least))


## Lift act [param i]'s way up and way down (s).
func ways_of(i: int) -> Vector2:
	var sps: PackedFloat32Array = format.held_plan().sp
	return _lifts.get(i, Vector2(LIFT_UP, LIFT_DOWN) / (sps[i] if i < sps.size() else 1.0))


## How long lift act [param i] takes: its way up, its hold at the mouth and its way down (s).
func secs_of(i: int) -> float:
	var sps: PackedFloat32Array = format.held_plan().sp
	var ways := ways_of(i)
	return ways.x + LIFT_HOLD / (sps[i] if i < sps.size() else 1.0) + ways.y


## When the thing lifted by act [param i] is back where it stands.
func end_of(i: int) -> float:
	var t0s: PackedFloat32Array = format.held_plan().t0
	return t0s[i] + secs_of(i)


## The lift acts placed so far, by their place among the acts ([method Format.held_plan]): the lifts found again only as the acts
## are read anew.
func _placed() -> Array:
	var plan := format.held_plan()
	if not is_same(plan.acts, _lifts_seen):
		_lifts_seen = plan.acts
		_lift_acts = PackedInt32Array()
		for i in plan.acts.size():
			if String((plan.acts[i] as Dictionary)["kind"]) == "lift":
				_lift_acts.append(i)
	var out: Array = []
	for i in _lift_acts:
		if i < plan.t0.size() and plan.t0[i] < INF:
			out.append(i)
	return out


var _lifts_seen: Array = []      # the acts the lifts were found in ([method _placed])
var _lift_acts := PackedInt32Array()


## Lift act [param i], [param u] of the way through it, at show time [param t] (the set's own space): lifted upright, carried on
## its arc to the mouth under the eye wherever it is now, held for the sip, set back the same way; swaying as a hand holds it.
func drunk(i: int, u: float, t: float) -> Transform3D:
	var sps: PackedFloat32Array = format.held_plan().sp
	var ways := ways_of(i)
	var hold := LIFT_HOLD / sps[i]
	var e := u * secs_of(i)
	var k := 1.0
	if e < ways.x:
		k = Hands.smooth(e / ways.x)
	elif e >= ways.x + hold:
		k = 1.0 - Hands.smooth((e - ways.x - hold) / ways.y)
	var cam := format.world_camera.global_transform if format.world_camera != null else Transform3D()
	var xf := Transform3D(_home.basis, way_at(_home.origin, cam * vec3("mouth"), k))
	var sway := vec2("sway")
	xf = Gesture.held_of(String(setting("role")), _seed, t, xf * Vector3(0.0, _tall * 0.5, 0.0), sway.x * k, sway.y * k) * xf
	var inv := _desk_root.global_transform.affine_inverse() if _desk_root != null and _desk_root.is_inside_tree() \
		else Transform3D.IDENTITY
	return inv * xf


## Each lift's way, by its Work path's name ([method Format.part_work]'s acts follow it).
func work_paths() -> Dictionary:
	var out := {}
	for i: Variant in _placed():
		var at: int = i
		out["lift %d" % i] = func(u: float, t: float) -> Transform3D: return drunk(at, u, t)
	return out


## Each lift as a hand carries it: the thing [param thing_of] names by its role along its way.
func work_acts(thing_of: Callable) -> Array:
	var th := int(thing_of.call(String(setting("role"))))
	if th < 0 or not _stood:
		return []
	var t0s: PackedFloat32Array = format.held_plan().t0
	var out: Array = []
	for i: Variant in _placed():
		out.append({"name": "lift %d" % i,
			"tracks": [{"_ch": "t%d:pose" % th, "_ti": th, "law": "follow", "path": "lift %d" % i}],
			"t0": t0s[i], "t1": t0s[i] + secs_of(i)})
	return out


## Heard: lifted out of where it stands, and set down again.
func sounds() -> Array:
	if not _stood:
		return []
	var t0s: PackedFloat32Array = format.held_plan().t0
	var at := format.where(String(setting("role")))
	var out: Array = []
	for i: Variant in _placed():
		out.append({"t": t0s[i] + 0.1, "what": "lift", "at": at})
		out.append({"t": end_of(i) - 0.05, "what": "thud", "at": at})
	return out


## The whole view while it is lifted: it is seen to rise toward the eye and leave the picture past its lower edge.
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.act_plan()
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	if i >= acts.size() or t0s[i] == INF or String((acts[i] as Dictionary)["kind"]) != "lift":
		return []
	return [{"t0": t0s[i], "t1": t0s[i] + float((acts[i] as Dictionary)["len"]) / sps[i], "spot": spot.call("home", 0.0)}]


## Whether a hand holds it at [param t].
func pose(t: float) -> void:
	_held = false
	var t0s: PackedFloat32Array = format.held_plan().t0
	for i: Variant in _placed():
		if t0s[i] <= t and t <= end_of(i):
			_held = true


## Whether a hand holds the thing keyed [param key] as last posed (the show audit's).
func holds(key: String) -> bool:
	return key == String(setting("role")) and _held


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The `lift` mark ([ScriptWalk]): the thing it names lifted and drunk from.
static func mark_lift(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	c.act(at, {"kind": "lift", "thing": arg.strip_edges().to_lower()},
		LIFT_UP + LIFT_HOLD + LIFT_DOWN * LIFT_SAID, LIFT_UP + LIFT_HOLD + LIFT_DOWN)

## What act [param a] turns the eye to (a spot's key), "" for one not its own: the whole view, as it is lifted.
func look_key(a: Dictionary) -> String:
	return "home" if String(a["kind"]) == "lift" else ""


## The acts placed again and the eye's looks laid ([method SpinePart.plan_after]): each lift's ways timed for where the eye is.
func looked() -> void:
	lifts_planned()
