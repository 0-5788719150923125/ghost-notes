extends FormatPart
class_name RestsPart

## RestsPart - acts placed in the rests a voice leaves (next/formats_as_data.md): each act falls before the word it is written
## before (its `after`), back from that word by what was written after it in the same silence (`back`) and its own `rest`, never
## before the word before it ended plus `lead` - squeezed quicker where the silence came out short (its speed); with the word
## after it not heard yet, on from the word before by what was written before it (`fwd`). INF until either word is heard. Once
## begun an act is kept where it began: a live reading's words arrive a sentence at a time. The format hands it the acts ([method
## begin]) and the words heard, and asks where each falls ([method place], [method starts], [method speeds]).
##
## Test: tests/legacy/bespoke/dispatch_check.gd (the Dispatch desk's plan).

const FIELDS := {
	"lead": {"label": "Lead", "type": "number", "default": 0.12,
		"blurb": "The least time an act starts after the word before it ends (seconds)."},
}

var _acts: Array = []
var _t0 := PackedFloat32Array()  # each act's start (INF until placed)
var _sp := PackedFloat32Array()  # ...and its speed (1, or quicker where its silence was short)
var _held := {}                  # an act begun -> [t0, speed]


## The acts to place ([param acts]: each with its `after`, `rest`, `back` and `fwd`): none placed, none begun.
func take_acts(acts: Array) -> void:
	_acts = acts
	_t0 = PackedFloat32Array()
	_t0.resize(acts.size())
	_t0.fill(INF)
	_sp = PackedFloat32Array()
	_sp.resize(acts.size())
	_sp.fill(1.0)
	_held = {}


## Every act's place let go, begun or not: the words were heard again from the start.
func forget_begun() -> void:
	_held = {}


## Whether act [param i] has begun (and so is kept where it began).
func begun(i: int) -> bool:
	return _held.has(i)


## What has begun, `{act: [t0, speed]}`.
func held() -> Dictionary:
	return _held


## Every act placed again against the words [param follower] has heard (the first [param spoken] the script's), what has begun by
## show time [param now] kept where it began.
func place(follower: ReadingFollower, spoken: int, now: float) -> void:
	for i in _acts.size():
		if _held.has(i):
			_t0[i] = float(_held[i][0])
			_sp[i] = float(_held[i][1])
			continue
		var got := _place(i, follower, spoken)
		_t0[i] = got.x
		_sp[i] = got.y
		if got.x <= now and got.x < INF:
			_held[i] = [got.x, got.y]


## Each act's start, as last placed.
func starts() -> PackedFloat32Array:
	return _t0


## Each act's speed, as last placed.
func speeds() -> PackedFloat32Array:
	return _sp


## Where act [param i] falls: `(t0, speed)`.
func _place(i: int, follower: ReadingFollower, spoken: int) -> Vector2:
	var a: Dictionary = _acts[i]
	var lead := float(setting("lead"))
	var n := int(a["after"])
	var rest := float(a["rest"])
	var next0 := _said(follower.said0, n) if n < spoken else INF
	var prev1 := _said(follower.said1, n - 1) if n > 0 else -INF
	if next0 < INF:
		var t := next0 - float(a["back"]) - rest
		if prev1 > -INF and t < prev1 + lead:
			var room := next0 - float(a["back"]) - (prev1 + lead)
			var s := clampf(room / maxf(rest, 0.01), 0.3, 1.0)
			return Vector2(prev1 + lead, 1.0 / s)
		return Vector2(t, 1.0)
	if prev1 > -INF and prev1 < INF:
		return Vector2(prev1 + lead + float(a["fwd"]), 1.0)
	return Vector2(INF, 1.0)


static func _said(at: PackedFloat32Array, n: int) -> float:
	return INF if n < 0 or n >= at.size() or at[n] == ReadingFollower.NO_TIME else at[n]


## The script read ([method Format.part_took]): its acts, none placed yet.
func took(parsed: Dictionary, seed: int, fresh: bool) -> void:
	take_acts(parsed.get("actions", []))
