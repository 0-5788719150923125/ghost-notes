extends RefCounted
class_name BrowseActs

## BrowseActs - what a hand does on a screen that shows the web, where it fell: the acts a script's marks ask for ([WebScript]), as a
## gaps part placed them in the voice's rests (`[{a, t0, s}]`, [method GapsPart.schedule]), each one's moments ([method
## WebScript.phases]) at its speed. From them, at any moment: how far the device is turned to landscape and the dissolve between
## its two layouts ([method turn_at], [method fade_at]), when a page comes up ([method shown_at], [method arrived_at]), whether
## the hand is at work or the eye only skimming ([method hand_at]) - and the steps the browsing engine draws the screen from
## ([member steps], [ScreenBrowsing]).
##
## Handed the acts as they are placed ([method take]): read again only where they are another list. Pure. Test:
## tests/format/browsing_unit.gd.

enum Kind { OTHER, ROTATE, SKIM }
## What the hand is at ([method hand_at]): an act of its own under way; the eye only looking.
const BUSY := 1
const SKIMMING := 2
## No dissolve under way ([method fade_at]).
const WHOLE := Vector3(0.0, 0.0, -1.0)

## The acts as placed, and as [ScreenBrowsing]'s steps.
var sched: Array = []
var steps: Array = []

var _t0 := PackedFloat64Array()
var _s := PackedFloat64Array()
var _kind := PackedByteArray()
var _page := PackedInt32Array()
var _to := PackedInt32Array()
var _show := PackedFloat64Array()
var _end := PackedFloat64Array()
var _think := PackedFloat64Array()
var _cam1 := PackedFloat64Array()
var _fade0 := PackedFloat64Array()
var _fade1 := PackedFloat64Array()


## The acts as they fell ([param placed]): answers whether they are another list than before.
func take(placed: Array) -> bool:
	var changed := not is_same(placed, sched)
	if changed:
		sched = placed
		_index()
		steps = _made_steps()
	return changed


## Act [param a]'s moments ([method WebScript.phases]).
static func phases(a: Dictionary) -> Dictionary:
	return WebScript.phases(String(a["kind"]), String(a.get("text", "")), int(a.get("n", 0)), int(a.get("m", 0)),
		(a.get("hops", []) as Array).size())


func _index() -> void:
	var n := sched.size()
	_t0.resize(n)
	_s.resize(n)
	_show.resize(n)
	_end.resize(n)
	_think.resize(n)
	_cam1.resize(n)
	_fade0.resize(n)
	_fade1.resize(n)
	_kind.resize(n)
	_page.resize(n)
	_to.resize(n)
	for k in n:
		var e: Dictionary = sched[k]
		var a: Dictionary = e["a"]
		var ph := phases(a)
		var kind := String(a["kind"])
		_t0[k] = float(e["t0"])
		_s[k] = float(e["s"])
		_kind[k] = Kind.ROTATE if kind == "rotate" else (Kind.SKIM if kind == "skim" else Kind.OTHER)
		_page[k] = int(a.get("page", -9))
		_to[k] = int(a["to"]) if kind == "rotate" else 0
		_show[k] = float(ph.get("show", NAN))
		_end[k] = float(ph["end"])
		_think[k] = float(ph.get("think", -1.0))
		_cam1[k] = float(ph.get("cam1", 1.0))
		_fade0[k] = float(ph.get("fade0", 0.0))
		_fade1[k] = float(ph.get("fade1", 0.0))


## The last quarter turn begun by [param t] (-1 for none).
func _last_turn(t: float) -> int:
	var out := -1
	for k in _t0.size():
		if t < _t0[k]:
			break
		if _kind[k] == Kind.ROTATE:
			out = k
	return out


## How far the device has turned toward landscape at [param t]: 0..1, eased.
func turn_at(t: float) -> float:
	var k := _last_turn(t)
	if k < 0:
		return 0.0
	return lerpf(float(1 - _to[k]), float(_to[k]), smoothstep(0.0, 1.0, (t - _t0[k]) / _s[k] / _cam1[k]))


## Which layout the screen holds at [param t] (0 portrait, 1 landscape) - the new one from the middle of its dissolve.
func orient_at(t: float) -> int:
	var k := _last_turn(t)
	if k < 0:
		return 0
	return _to[k] if (t - _t0[k]) / _s[k] >= (_fade0[k] + _fade1[k]) * 0.5 else 1 - _to[k]


## The dissolve under way at [param t]: `Vector3(from, to, how far)`, or [constant WHOLE].
func fade_at(t: float) -> Vector3:
	var k := _last_turn(t)
	if k < 0:
		return WHOLE
	var u := (t - _t0[k]) / _s[k]
	if u <= _fade0[k] or u >= _fade1[k]:
		return WHOLE
	return Vector3(float(1 - _to[k]), float(_to[k]), smoothstep(_fade0[k], _fade1[k], u))


## When page [param p] comes on screen, or INF.
func shown_at(p: int) -> float:
	for k in _t0.size():
		if _page[k] == p:
			return _t0[k] + _show[k] * _s[k]
	return INF


## When page [param p] last came on screen at or before [param t] - a page come back to by Back arrives again. -INF when it has
## not.
func arrived_at(p: int, t: float) -> float:
	var out := -INF
	for k in _t0.size():
		if _page[k] == p:
			var show := _t0[k] + _show[k] * _s[k]
			if show <= t:
				out = maxf(out, show)
	return out


## What the hand is at, at [param t]: [constant BUSY] where an act of its own is under way, [constant SKIMMING] where the eye only
## looks - a skim, or the thinking before a new tab - or both, or 0.
func hand_at(t: float) -> int:
	var out := 0
	for k in _t0.size():
		if t < _t0[k]:
			break
		var u := (t - _t0[k]) / _s[k]
		if u < _end[k]:
			out |= SKIMMING if _kind[k] == Kind.SKIM or u < _think[k] else BUSY
	return out


## The acts as the browsing engine's steps ([ScreenBrowsing]): each one's moments in show seconds.
func _made_steps() -> Array:
	var out: Array = []
	for e: Dictionary in sched:
		var a: Dictionary = e["a"]
		var t0 := float(e["t0"])
		var s := maxf(float(e["s"]), 0.001)
		var ph := phases(a)
		var at := func(k: String) -> float: return t0 + float(ph[k]) * s
		var step := {"t0": t0, "pace": 1.0 / s}
		for k: String in ["tab", "behind"]:
			if a.has(k):
				step[k] = a[k]
		match String(a["kind"]):
			"wake":
				step["on"] = Vector2(at.call("on0"), at.call("on1"))
			"open":
				step["taps"] = [{"t": at.call("tap"), "at": "icon"}]
				step["opens"] = Vector2(at.call("open0"), at.call("open1"))
			"link":
				step["taps"] = [{"t": at.call("tap"), "at": "link", "from": int(a["from"]), "word": int(a["word"])}]
				if bool(a.get("new_tab", false)):
					# a link that redirects opens a tab of its own, a beat after the tap, blank and loading
					step["adds"] = float(at.call("tap")) + 0.15 * s
					step["adds_page"] = -2
			"type", "search":
				var box := String(a["kind"]) == "search" and not bool(a.get("bar", false))
				step["taps"] = [{"t": at.call("tap"), "at": "search", "from": int(a["from"])} if box
					else {"t": at.call("tap"), "at": "bar"}]
				var text := String(a.get("text", ""))
				var ct := WebScript.char_times(text)
				var keys := PackedFloat32Array()
				for k in text.length():
					keys.append(float(at.call("chars0")) + ct[k] * s)
				step.merge({"field": "search" if box else "bar", "text": text, "edit": at.call("edit"), "keys": keys,
					"go": at.call("go")})
			"back":
				step["taps"] = [{"t": at.call("tap"), "at": "back"}]
			"tab":
				step["taps"] = [{"t": at.call("tap"), "at": "plus"}]
				step["adds"] = at.call("add")
				step["adds_page"] = -1
			_:
				continue
		if ph.has("show"):
			step["show"] = at.call("show")
			step["page"] = int(a["page"])
		if ph.has("load0"):
			step["load"] = Vector2(at.call("load0"), at.call("load1"))
		if not (a.get("hops", []) as Array).is_empty():
			step["hops"] = a["hops"]
			step["hops0"] = at.call("hops0")
		out.append(step)
	return out
