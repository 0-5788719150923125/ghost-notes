extends FormatPart
class_name LampPart

## LampPart - a lamp switched on and off over show time (next/formats_as_data.md): lit until a `lamp` act (`on` false) clicks it
## off, its filament's glow dying fast from the click; one that turns it on brings it up as quickly. The format asks how lit it is
## ([method lit_at]) and lays its own shares over it (the light chosen, the grid); it feeds its thing that ([method feeds]), is
## heard clicked ([method sounds]) and looked at as the whole view while it changes ([method looks_for]).
##
## Test: tests/dispatch/dispatch_check.gd (the Dispatch desk's lamp).

const FIELDS := {
	"role": {"label": "Role", "type": "text", "default": "lamp",
		"blurb": "What its thing plays in the set: where it is heard from and what it feeds ([method Format.where])."},
	"at": {"label": "Click at", "type": "number", "default": 0.3,
		"blurb": "How far into a lamp act the hand reaches its switch, its click (seconds at speed 1)."},
	"fade": {"label": "Fade", "type": "number", "default": 0.18,
		"blurb": "How long the filament's glow takes to die or come up (seconds)."},
}


## When lamp act [param i] clicks, at its placing now (INF until placed).
func click_at(i: int) -> float:
	var plan := format.act_plan() if format != null else {}
	var t0: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sp: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	return t0[i] + float(setting("at")) / sp[i] if i < t0.size() and t0[i] < INF else INF


## How lit it is at [param t] (0 to 1).
func lit_at(t: float) -> float:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var fade := float(setting("fade"))
	var lit := 1.0
	for i in acts.size():
		var a: Dictionary = acts[i]
		if String(a["kind"]) != "lamp":
			continue
		var at := click_at(i)
		if at > t:
			continue
		var u := clampf((t - at) / fade, 0.0, 1.0)
		lit = lerpf(lit, 1.0 if bool(a["on"]) else 0.0, 1.0 - (1.0 - u) * (1.0 - u))
	return lit


## What it feeds its thing at [param t]: how lit (`lit`).
func feeds(t: float) -> Dictionary:
	return {String(setting("role")): {"lit": lit_at(t) * float(format.asked("lamp_share", [], 1.0)) * format.grid(t)}}


## Its click at each lamp act, where its thing stands.
func sounds() -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var at := format.where(String(setting("role"))) if format != null else Vector3.ZERO
	var out: Array = []
	for i in acts.size():
		if String((acts[i] as Dictionary)["kind"]) == "lamp" and click_at(i) < INF:
			out.append({"t": click_at(i), "what": "lamp", "at": at})
	return out


## The whole view as it is switched, to see it go dark or come up.
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	if i >= acts.size() or t0s[i] == INF or String((acts[i] as Dictionary)["kind"]) != "lamp":
		return []
	return [{"t0": t0s[i], "t1": t0s[i] + float((acts[i] as Dictionary)["len"]) / sps[i] + 2.5, "spot": spot.call("home", 0.0)}]


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"lamp": "mark_lamp"}
## The lamp: the voice's rest (its click is its part's, [LampPart]).
const LAMP := 0.8


## The `lamp` mark ([ScriptWalk]).
static func mark_lamp(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var said := arg.strip_edges().to_lower()
	if not said in ["on", "off"]:
		c.warnings.append("lamp: %s - the lamp is on or off" % said)
		return
	c.act(at, {"kind": "lamp", "on": said == "on"}, LAMP, LAMP)

## What act [param a] turns the eye to (a spot's key), "" for one not its own: the whole view, as the lamp goes on or off.
func look_key(a: Dictionary) -> String:
	return "home" if String(a["kind"]) == "lamp" else ""
