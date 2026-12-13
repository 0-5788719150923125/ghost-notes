extends FormatPart
class_name CountPart

## CountPart - a thing in a world that shows a number running over show time ([Counted]): a clock on a desk, a counter on a wall.
## What kind it is is a row of `data/counts/` (its `count`), what shows it a face of `data/faces/` (`shows`) on its thing. It is
## set by an act that carries a number (`act`, `reads`), runs to the end of what is heard, is heard as its wheels land where its
## thing stands, and is looked at as the picture comes up from the black on it.
##
## Test: tests/world/counted_unit.gd (the count); tests/legacy/bespoke/dispatch_check.gd (the Dispatch desk's clock).

const FIELDS := {
	"count": {"label": "Count", "type": "ref", "to": "counts", "default": "", "blurb": "What it counts and how its wheels turn."},
	"shows": {"label": "Shown on", "type": "ref", "to": "faces", "default": "",
		"blurb": "The face it is drawn on ([method Counted.states] its states)."},
	"role": {"label": "Role", "type": "ref", "to": "roles", "default": "",
		"blurb": "What its thing plays in the set: where it is heard from and looked at ([method Format.where])."},
	"face": {"label": "Face", "type": "key", "default": "",
		"blurb": "Which face of its thing it is shown on (its make's `face`)."},
	"act": {"label": "Set by", "type": "key", "default": "", "blurb": "The kind of act that sets it."},
	"reads": {"label": "Reads", "type": "key", "default": "",
		"blurb": "The field of that act its number is read from (below nought: the act sets nothing)."},
	"after": {"label": "Turns after", "type": "key", "default": "",
		"blurb": "The field of that act saying how far into it the wheels turn (s, at speed 1); as it begins where empty."},
	"ahead": {"label": "Ahead", "type": "seconds", "max": 200.0, "default": 180.0,
		"blurb": "How far past the last word heard its turns are planned, while the reading's end is not heard yet."},
	"said_by": {"label": "Said by", "type": "key", "default": "",
		"blurb": "The kind of act whose text may open on a number of it (a line typed at 22:54): one far off it is warned of."},
	"off": {"label": "Off by", "type": "count", "default": 5, "blurb": "How far off such a number may be before it is said so."},
}
## A steady voice, seconds a word: how a script never heard yet is placed, to judge what it says of the count.
const WORD := 0.42

var counted: Counted
var sets: Array[Counted.Set] = []
var until := 0.0                # how far it runs
var _face: Faces.Shown
var _bound := false
## The words as the spine follows them and what it answers of the acts ([SpineState]), taken once; null without a spine.
var spine_st: SpineState


func took_parts() -> void:
	spine_st = SpineState.of(format)


func mount(_st: SubViewport) -> void:
	counted = Counted.new(Data.read("counts", String(setting("count"))))
	_face = Faces.shown(self, Data.read("faces", String(setting("shows"))))


## What it shows at [param t] (null before it is set).
func shown_at(t: float) -> Counted.Shown:
	return counted.at(sets, t) if counted != null else null


## The number it shows at [param t], -1 before it is set: what another thing of the world showing the same reads ([method
## Format.asked]).
func count_at(t: float) -> int:
	var now := shown_at(t)
	return now.to if now != null else -1


## When it is set and how far it runs, from where the acts fell: each act that carries a number turns it `after` into it, set from
## the act's start; it runs to the voice's last word, what is done after it ([method SpineState.after_last]) and the outro, and
## while the last word is not heard yet only `ahead` past the last word that is (the plan is made again as words come). A mid-way
## start's acts before it count from where they fall on the reading (the spine's `on_reading`), never from the far past they are
## placed in.
func looked() -> void:
	var w := format.words_followed()
	var f: ReadingFollower = w.get("follower")
	var last := spine_st.word_t1(int(w.get("spoken_n", 0)) - 1) if spine_st != null else INF
	until = last + (spine_st.after_last() if spine_st != null else 0.0) + (format.feed.tail() if format.feed != null else 0.0)
	if last == INF:
		var k := f.known_last() if f != null else -1
		var heard := (spine_st.word_t1(k) if spine_st != null else INF) if k >= 0 else 0.0
		until = (heard if heard < INF else 0.0) + float(setting("ahead"))
	var plan := format.held_plan()
	var after := String(setting("after"))
	sets.clear()
	for i in mini(plan.acts.size(), plan.t0.size()):
		var n := _set_by(plan.acts[i])
		if n >= 0 and plan.t0[i] < INF:
			var into := float((plan.acts[i] as Dictionary).get(after, 0.0)) / plan.sp[i] if not after.is_empty() else 0.0
			sets.append(Counted.Set.new(float(format.asked("on_reading", [i, plan.t0[i] + into], 0.0)), n,
				float(format.asked("on_reading", [i, plan.t0[i]], 0.0))))


## The number act [param a] sets it to, -1 for none.
func _set_by(a: Dictionary) -> int:
	return int(a.get(String(setting("reads")), -1)) if String(a["kind"]) == String(setting("act")) else -1


## Each wheel heard as it lands, where its thing stands.
func sounds() -> Array:
	var what := String(counted.row["sound"]) if counted != null else ""
	var out: Array = []
	if what.is_empty():
		return out
	var at := format.where(String(setting("role")))
	for t in counted.landings(sets, until):
		out.append({"t": t, "what": what, "at": at})
	return out


## The set stood: the face bound to its thing's ([Glass]).
func stood(on: Dictionary) -> void:
	_bound = _face != null and Glass.bind(on, String(setting("role")), String(setting("face")), _face.texture()) != null


func pose(t: float) -> void:
	if not _bound:
		return
	var told := counted.states(shown_at(t))
	for k: String in told:
		_face.state(k, float(told[k]))


## What act [param a] turns the eye to (a spot's key), "" for one that does not set it.
func look_key(a: Dictionary) -> String:
	return String(setting("role")) if _set_by(a) >= 0 else ""


## Up from the black on it: the eye there in the dark ([method SpineState.black_from]), holding while its wheels turn and the
## voice rests, then easing to the whole view.
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.held_plan()
	if i >= plan.acts.size() or plan.t0[i] == INF or _set_by(plan.acts[i]) < 0:
		return []
	var at: Dictionary = spot.call(String(setting("role")), -1.0)
	if at.is_empty():
		return []
	var held := plan.t0[i] + float((plan.acts[i] as Dictionary)["rest"]) / plan.sp[i]
	return [{"t0": spine_st.black_from(i) if spine_st != null else plan.t0[i], "t1": held, "spot": at, "linger": 0.0,
			"kind": String(setting("act")), "seen": plan.t0[i]},
		{"t0": held, "t1": held + 2.0, "spot": spot.call("home", 0.0)}]


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## What the definition walked by [param c] says of its count, each setting at its default where it says nothing.
static func _told(c: ScriptWalk) -> Dictionary:
	return Schema.filled(c.part_settings.get("count", {}), {"type": "record", "fields": FIELDS})


## How long its wheels take to turn to a number set (s), as the act that sets it asks ([method ScriptWalk.asked]).
static func count_turn(c: ScriptWalk) -> float:
	return Counted.new(Data.read("counts", String(_told(c)["count"]))).whole()


## The walk done ([method ScriptWalk.read]): a line that opens on a number more than `off` from the count as it is said is warned
## of, both placed by a steady voice ([constant WORD], the rests at their lengths).
static func walked(c: ScriptWalk) -> void:
	var told := _told(c)
	var kind := String(told["said_by"])
	if kind.is_empty():
		return
	var counts := Counted.new(Data.read("counts", String(told["count"])))
	var at := PackedFloat32Array()             # each word's moment, and one past the last
	at.resize(c.spoken.size() + 1)
	var t := 0.0
	var k := 0
	for w in at.size():
		while k < c.actions.size() and int((c.actions[k] as Dictionary)["after"]) <= w:
			t += float((c.actions[k] as Dictionary)["rest"])
			k += 1
		at[w] = t
		t += WORD
	var placed: Array[Counted.Set] = []
	for act: Dictionary in c.actions:
		if String(act["kind"]) == String(told["act"]) and int(act.get(String(told["reads"]), -1)) >= 0:
			var from := at[int(act["after"])]
			placed.assign([Counted.Set.new(from, int(act[String(told["reads"])]), from)])
		elif String(act["kind"]) == kind and not placed.is_empty():
			var said := counts.read(String(act["text"]))
			if said < 0:
				continue
			var now := counts.at(placed, at[int(act["from"])]).to
			var off := said - now
			var wraps := int(counts.row["wraps"])
			if wraps > 0:
				off = posmod(off + wraps / 2, wraps) - wraps / 2
			if absi(off) > int(told["off"]):
				c.warnings.append("%s: %s is said about %s on it (%+d, by a steady voice)"
					% [told["role"], counts.text(said), counts.text(now), off])


## What a script has the set build only for it ([method ScriptWalk.wants_of]): its thing, where an act sets it to a number or the
## note's own block names it.
static func wants(told: Dictionary, parsed: Dictionary, block: Dictionary) -> Dictionary:
	var role := String(told.get("role", FIELDS["role"]["default"]))
	var reads := String(told.get("reads", FIELDS["reads"]["default"]))
	if block.has(role) or (parsed.get("actions", []) as Array).any(func(a: Dictionary) -> bool: return int(a.get(reads, -1)) >= 0):
		return {role: true}
	return {}
