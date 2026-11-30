extends FormatPart
class_name PowerPart

## PowerPart - the grid a world runs on, over show time (next/formats_as_data.md): whole until a `power` act (`on` false) takes
## it down - its breaker a beat into the act, every glow dying over `fade`, flickering as a tube's picture collapses - and back up
## as quickly where one brings it on. The format asks how much power there is ([method power_at]) and whether it is coming back
## ([method rising]), and lights what runs on it by that.
##
## Test: tests/dispatch/dispatch_check.gd (the Dispatch desk's grid).

const FIELDS := {
	"role": {"label": "Role", "type": "text", "default": "keyboard",
		"blurb": "Where its breaker is heard from: what that thing plays in the set ([method Format.where])."},
	"at": {"label": "Breaker at", "type": "num", "default": 0.25,
		"blurb": "How far into a power act its breaker goes, its thunk (seconds at speed 1)."},
	"fade": {"label": "Fade", "type": "num", "default": 0.45,
		"blurb": "How long every glow takes to die or come back (seconds)."},
}

var _acts: PackedInt32Array = PackedInt32Array()   # the power acts, in order ([method index])


## The power acts found again in the format's acts ([method Format.act_plan]): after the acts are read.
func index() -> void:
	_acts = PackedInt32Array()
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	for i in acts.size():
		if String((acts[i] as Dictionary)["kind"]) == "power":
			_acts.append(i)


## When power act [param i] throws its breaker, at its placing now (INF until placed).
func breaker_at(i: int) -> float:
	var plan := format.act_plan() if format != null else {}
	var t0: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sp: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	return t0[i] + float(setting("at")) / sp[i] if i < t0.size() and t0[i] < INF else INF


## How much power there is at [param t] (0 to 1): whole until a power act takes it down, every glow dying over `fade` from its
## breaker, flickering as it goes ([param flicker]: a tube's glass takes it steady, or its collapse strobes); one bringing it on
## brings it back as quickly.
func power_at(t: float, flicker := true) -> float:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var fade := float(setting("fade"))
	var lit := 1.0
	for i in _acts:
		if i >= acts.size():
			continue
		var at := breaker_at(i)
		if at > t:
			continue
		var on := bool((acts[i] as Dictionary)["on"])
		var u := clampf((t - at) / fade, 0.0, 1.0)
		lit = lerpf(lit, 1.0 if on else 0.0, u)
		if flicker and u < 1.0 and not on:
			lit *= 0.5 + 0.5 * float(fposmod((t - at) * 23.0, 1.0) < 0.65)
	return lit


## Whether the grid is coming back at [param t]: the last power act gone through brings it on and it is still fading in.
func rising(t: float) -> bool:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var up := false
	for i in _acts:
		if i >= acts.size():
			continue
		var at := breaker_at(i)
		if at > t:
			continue
		up = bool((acts[i] as Dictionary)["on"]) and t - at < float(setting("fade"))
	return up


## What the grid is heard doing: its breaker going (or coming back) where `role` stands, and while it is down the world's receiver
## dead (`unpowered`, until it comes back).
func sounds() -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var at := format.where(String(setting("role"))) if format != null else Vector3.ZERO
	var out: Array = []
	for n in _acts.size():
		var i := _acts[n]
		var b := breaker_at(i)
		if b == INF:
			continue
		var on := bool((acts[i] as Dictionary)["on"])
		out.append({"t": b, "what": "power_on" if on else "breaker", "at": at})
		if not on:
			var back := INF
			for m in range(n + 1, _acts.size()):
				if bool((acts[_acts[m]] as Dictionary)["on"]):
					back = breaker_at(_acts[m])
					break
			out.append({"t": b, "t1": back if back < INF else b + 1e6, "kind": "unpowered"})
	return out


## The whole view as the grid goes down or comes back, to see it go dark.
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	if i >= acts.size() or t0s[i] == INF or String((acts[i] as Dictionary)["kind"]) != "power":
		return []
	return [{"t0": t0s[i], "t1": t0s[i] + float((acts[i] as Dictionary)["len"]) / sps[i] + 2.5, "spot": spot.call("home", 0.0)}]
