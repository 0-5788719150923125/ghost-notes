extends FormatPart
class_name SwitchPart

## SwitchPart - a toggle thrown from side to side over show time (next/formats_as_data.md): at `rest` until a `switch` act throws
## it to its `side`, snapping over in `throw`. It feeds its thing which way it stands ([method feeds]: `side`, -1 one way to 1 the
## other), is heard toggled ([method sounds]) and looked at while it is thrown ([method looks_for]).
##
## Test: tests/dispatch/dispatch_check.gd (the Dispatch desk's switch box).

const FIELDS := {
	"role": {"label": "Role", "type": "text", "default": "switch",
		"blurb": "What its thing plays in the set: where it is heard from, looked at and what it feeds ([method Format.where])."},
	"rest": {"label": "At rest", "type": "text", "default": "GOOD",
		"blurb": "The side it stands to before anything throws it (the other is every other)."},
	"at": {"label": "Thrown at", "type": "number", "default": 0.65,
		"blurb": "How far into a switch act it is thrown (seconds at speed 1)."},
	"throw": {"label": "Throw", "type": "number", "default": 0.08,
		"blurb": "How long it takes to snap over (seconds)."},
}


func _thrown(i: int, t0s: PackedFloat32Array, sps: PackedFloat32Array) -> float:
	return t0s[i] + float(setting("at")) / sps[i] if t0s[i] < INF else INF


## What it feeds its thing at [param t]: which way it stands (`side`: -1 at rest's side, 1 the other, between while it snaps
## over).
func feeds(t: float) -> Dictionary:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	var rest := String(setting("rest"))
	var throw := float(setting("throw"))
	var side := rest
	var u := 1.0
	for i in acts.size():
		var a: Dictionary = acts[i]
		if String(a["kind"]) != "switch" or t0s[i] > t or t0s[i] == INF:
			continue
		var at := _thrown(i, t0s, sps)
		var was := side
		side = String(a["side"])
		u = clampf((t - at) / throw, 0.0, 1.0) if t < at + throw else 1.0
		if t < at:
			side = was
			u = 1.0
	var want := -1.0 if side == rest else 1.0
	return {String(setting("role")): {"side": want if u >= 1.0 else lerpf(-want, want, u)}}


## Its toggle at each throw, where its thing stands.
func sounds() -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	var at := format.where(String(setting("role"))) if format != null else Vector3.ZERO
	var out: Array = []
	for i in acts.size():
		if String((acts[i] as Dictionary)["kind"]) == "switch" and t0s[i] < INF:
			out.append({"t": _thrown(i, t0s, sps), "what": "toggle", "at": at})
	return out


## Close on it while it is thrown, and a beat.
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	if i >= acts.size() or t0s[i] == INF or String((acts[i] as Dictionary)["kind"]) != "switch":
		return []
	return [{"t0": t0s[i], "t1": t0s[i] + float((acts[i] as Dictionary)["len"]) / sps[i] + 1.6,
		"spot": spot.call(String(setting("role")), 0.0)}]


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"switch": "mark_switch"}
const SWITCH := 1.3


## The `switch` mark ([ScriptWalk]).
static func mark_switch(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	c.act(at, {"kind": "switch", "side": arg.strip_edges().to_upper()}, SWITCH, SWITCH)

## What act [param a] turns the eye to (a spot's key), "" for one not its own: the switch, thrown.
func look_key(a: Dictionary) -> String:
	return "switch" if String(a["kind"]) == "switch" else ""


## The spare things a read script [param parsed] works, which cannot be taken off ([method ScriptWalk.gather]): the switch, where
## it is thrown.
static func works(parsed: Dictionary) -> Dictionary:
	for a: Variant in parsed.get("actions", []):
		if String((a as Dictionary)["kind"]) == "switch":
			return {"switch": true}
	return {}
