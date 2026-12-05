extends FormatPart
class_name PowerPart

## PowerPart - the grid a world runs on, over show time (next/formats_as_data.md): whole until a `power` act (`on` false) takes
## it down - its breaker a beat into the act, every glow dying over `fade`, flickering as a tube's picture collapses - and back up
## as quickly where one brings it on. The format asks how much power there is ([method power_at]) and whether it is coming back
## ([method rising]), and lights what runs on it by that.
##
## Test: tests/dispatch/dispatch_check.gd (the Dispatch desk's grid).

const FIELDS := {
	"battery": {"label": "On batteries", "type": "list", "default": ["tablet"],
		"blurb": "The things that run on their own batteries, lit whatever the grid does."},
	"role": {"label": "Role", "type": "text", "default": "keyboard",
		"blurb": "Where its breaker is heard from: what that thing plays in the set ([method Format.where])."},
	"at": {"label": "Breaker at", "type": "number", "default": 0.25,
		"blurb": "How far into a power act its breaker goes, its thunk (seconds at speed 1)."},
	"fade": {"label": "Fade", "type": "number", "default": 0.45,
		"blurb": "How long every glow takes to die or come back (seconds)."},
}

var _acts: PackedInt32Array = PackedInt32Array()   # the power acts, in order ([method index])
var _acts_on := PackedByteArray()                   # ...each one bringing the power on (1) or taking it down (0)


## The settings its frame reads, read once into typed fields (again as a note sets one, [method settings_changed]).
func _take_settings() -> void:
	_settings_taken = true
	_breaker_at = float(setting("at"))
	_fade = float(setting("fade"))
	_battery = PackedStringArray()
	for k: Variant in setting("battery"):
		_battery.append(String(k))


func settings_changed() -> void:
	_settings_taken = false


var _settings_taken := false
var _breaker_at := 0.0
var _fade := 0.0
var _battery := PackedStringArray()


## The power acts found again in the format's acts ([method Format.act_plan]): after the acts are read.
func index() -> void:
	_acts = PackedInt32Array()
	_acts_on = PackedByteArray()
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	for i in acts.size():
		if String((acts[i] as Dictionary)["kind"]) == "power":
			_acts.append(i)
			_acts_on.append(1 if bool((acts[i] as Dictionary)["on"]) else 0)


## When power act [param i] throws its breaker, at its placing now (INF until placed).
func breaker_at(i: int) -> float:
	var plan := format.held_plan() if format != null else Format.ActPlan.new()
	var t0 := plan.t0
	var sp := plan.sp
	if not _settings_taken:
		_take_settings()
	return t0[i] + _breaker_at / sp[i] if i < t0.size() and t0[i] < INF else INF


## How much power there is at [param t] (0 to 1): whole until a power act takes it down, every glow dying over `fade` from its
## breaker, flickering as it goes ([param flicker]: a tube's glass takes it steady, or its collapse strobes); one bringing it on
## brings it back as quickly.
func power_at(t: float, flicker := true) -> float:
	var plan := format.held_plan() if format != null else Format.ActPlan.new()
	var n_acts := plan.acts.size()
	if not _settings_taken:
		_take_settings()
	var fade := _fade
	var lit := 1.0
	for n in _acts.size():
		var i := _acts[n]
		if i >= n_acts:
			continue
		var at := breaker_at(i)
		if at > t:
			continue
		var on := _acts_on[n] == 1
		var u := clampf((t - at) / fade, 0.0, 1.0)
		lit = lerpf(lit, 1.0 if on else 0.0, u)
		if flicker and u < 1.0 and not on:
			lit *= 0.5 + 0.5 * float(fposmod((t - at) * 23.0, 1.0) < 0.65)
	return lit


## Whether the grid is coming back at [param t]: the last power act gone through brings it on and it is still fading in.
func rising(t: float) -> bool:
	var plan := format.held_plan() if format != null else Format.ActPlan.new()
	var n_acts := plan.acts.size()
	var up := false
	for n in _acts.size():
		var i := _acts[n]
		if i >= n_acts:
			continue
		var at := breaker_at(i)
		if at > t:
			continue
		up = _acts_on[n] == 1 and t - at < _fade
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


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"power": "mark_power"}
## The power going off (or coming back): the voice's rest - the breaker's thunk, every glass collapsing to its dot and gone.
const POWER := 1.6


## The `power` mark ([ScriptWalk]).
static func mark_power(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var said := arg.strip_edges().to_lower()
	if not said in ["on", "off"]:
		c.warnings.append("power: %s - the power is on or off" % said)
		return
	c.act(at, {"kind": "power", "on": said == "on"}, POWER, POWER)


# --- the things it runs ([method stood]) ----------------------------------------------------------------------------------------

var _rigs := {}                 # every thing the set stood, by its key
var _cards: Array = []          # the cards the grid lights (a dial, a meter) and how bright at full power
var _card_glow := 0.0


func stood(on: Dictionary) -> void:
	_rigs = on.get("rigs", {})
	var made: Dictionary = on.get("generated", {})
	_cards = made.get("lit_cards", [])
	_card_glow = float(made.get("card_glow", 0.0))


## Everything that runs on the grid at the power it has at [param t] ([method PropRig.set_power]): its lights and its glowing
## parts, the cards it lights. What runs on its batteries (`battery`) stays lit, and a screen a film plays on at the film's (its
## `film_power`, [method Format.asked]).
func pose(t: float) -> void:
	var now := power_at(t)
	if not _settings_taken:
		_take_settings()
	var battery := _battery
	for k: Variant in _rigs:
		if String(k) in battery:
			continue
		(_rigs[k] as PropRig).set_power(maxf(now, float(format.asked("film_power", [String(k)], 0.0))))
	for card: Variant in _cards:
		if card != null and (card as MeshInstance3D).material_override is StandardMaterial3D:
			((card as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = _card_glow * now


## The script read ([method Format.part_took]): which acts throw the grid.
func took(parsed: Dictionary, seed: int, fresh: bool) -> void:
	index()

## What act [param a] turns the eye to (a spot's key), "" for one not its own: the whole view, as the grid goes or comes back.
func look_key(a: Dictionary) -> String:
	return "home" if String(a["kind"]) == "power" else ""
