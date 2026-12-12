extends FormatPart
class_name ClockPart

## ClockPart - a flip clock over show time (next/formats_as_data.md): four split-flap cards and a colon, set to a time where the
## format says and running a minute a minute from there, each minute's cards turning over as a split-flap's do, the rightmost that
## changes first. The format hands it when each time is set ([method set_times]: a time set comes up a minute short and turns that
## minute, the black before it a jump in the story's time) and how far it runs; it draws its own face ([method texture], [method
## show]) and plays its own sounds ([method sounds]: a click as each card slaps down).
##
## Test: tests/legacy/bespoke/dispatch_check.gd (the Dispatch desk's clock); its cards,
## tests/legacy/bespoke/dispatch_script_unit.gd.

const FIELDS := {
	"ahead": {"label": "Ahead", "type": "seconds", "max": 200.0, "default": 180.0,
		"blurb": "How far past the last word heard its turns are planned, while the reading's end is not heard yet."},
	"face": {"label": "Face", "type": "key", "default": "cards",
		"blurb": "Which face of its thing its cards are shown on (its make's `face`)."},
	"role": {"label": "Role", "type": "ref", "to": "roles", "default": "clock",
		"blurb": "What its thing plays in the set: where it is heard from ([method Format.where])."},
}
## A card turning over: one flap's whole turn (seconds) and the share of it at which it slaps down (its face, [constant FACE],
## falls it faster all the way, as a flap let go does, and bounces it off its stop); each digit to the left trips this long after
## the one on its right, so four turn in [constant TURN].
const FLAP := 0.16
const LAND := 0.8
const STAGGER := 0.06
const TURN := FLAP + 3.0 * STAGGER
## The face its thing shows ([Faces], data/faces/): four cards and a colon, each card's digit and how far it has flapped a state
## (`d0`..`d3`: the digit it turns from times ten plus the one it turns to, -1 blank; `f0`..`f3`: 0 to 1 through its flap).
const FACE := "flip_clock"
## Most turns counted after a time set, so a clock never set again stops counting somewhere (a minute each).
const TURNS_MOST := 600

var _sets: Array = []            # each time set: [t (its cards turning over), minutes into the day, from (when it is set)]
var _until := 0.0                # how far it runs
var _face: Faces.Shown
## The words as the spine follows them and what it answers of the acts ([SpineState]), taken once; null without a spine.
var spine_st: SpineState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	spine_st = SpineState.of(format)


func mount(_st: SubViewport) -> void:
	_face = Faces.shown(self, Data.read("faces", FACE))


## The face its thing shows (null before it is mounted).
func texture() -> Texture2D:
	return _face.texture() if _face != null else null


## When each time is set, [param sets] `[[t, minutes, from]]` (t when its cards turn over, minutes into the day, and from when
## it is set: before then the cards stand as they were), in order; it runs to [param until].
func set_times(sets: Array, until: float) -> void:
	_sets = sets
	_until = until


## The clock at [param t]: `{from, to, u}` - what its cards show and, while they turn, what they turn from - {} with no time set
## yet. A time set turns them to it from a minute before it; from there it runs a minute a minute, each minute turning over.
func clock_at(t: float) -> Dictionary:
	var set_t := -INF
	var set_to := -1
	var was := -1
	for s: Variant in _sets:
		if float(s[2]) > t:
			break
		# the cards come up a minute short of the time set and turn that minute, never from wherever they had run to before
		was = int(s[1]) - 1
		set_t = float(s[0])
		set_to = int(s[1])
	return {} if set_to < 0 else _at(t, set_t, set_to, was)


func _at(t: float, set_t: float, set_to: int, was: int) -> Dictionary:
	if t < set_t + TURN:
		var u := clampf((t - set_t) / TURN, 0.0, 1.0)
		return {"from": text(was), "to": text(set_to if t >= set_t else was), "u": u if t >= set_t else 1.0}
	var gone := int(floor((t - set_t) / 60.0))
	var into := t - set_t - float(gone) * 60.0
	if gone > 0 and into < TURN:
		return {"from": text(set_to + gone - 1), "to": text(set_to + gone), "u": into / TURN}
	return {"from": text(set_to + gone), "to": text(set_to + gone), "u": 1.0}


## Every turn of the cards: `[t, from, to]` - each time set (from a minute before it) and each minute after, to the next time set
## or as far as it runs. Counted, never asked of [method clock_at] a minute at a time.
func turns() -> Array:
	var out: Array = []
	for k in _sets.size():
		var t := float(_sets[k][0])
		var c := int(_sets[k][1])
		out.append([t, text(c - 1), text(c)])
		var stop: float = _sets[k + 1][0] if k + 1 < _sets.size() else _until
		var g := 1
		while t + 60.0 * float(g) < stop and g < TURNS_MOST:
			out.append([t + 60.0 * float(g), text(c + g - 1), text(c + g)])
			g += 1
	return out


## What the clock is heard doing, as sounds of the format's plan where its thing stands: a click as each card slaps down,
## at every turn.
func sounds() -> Array:
	var at := format.where(String(setting("role"))) if format != null else Vector3.ZERO
	var out: Array = []
	for turn: Variant in turns():
		var starts := flap_starts(String(turn[1]), String(turn[2]))
		for k in 4:
			if starts[k] >= 0.0:
				out.append({"t": float(turn[0]) + starts[k] + LAND * FLAP, "what": "detent", "at": at})
	return out


## Its face as the clock stands at [param t] (blank cards before a time is set): each card's digits and how far it has flapped,
## the rightmost that changes first ([method flap_starts]).
func show(t: float) -> void:
	if _face == null:
		return
	var c := clock_at(t)
	var st := c if not c.is_empty() else {"from": "--:--", "to": "--:--", "u": 1.0}
	var old := String(st["from"]).replace(":", "")
	var now := String(st["to"]).replace(":", "")
	var u := clampf(float(st["u"]), 0.0, 1.0)
	var starts := flap_starts(String(st["from"]), String(st["to"]))
	for k in 4:
		var digits := old[k].is_valid_int() and now[k].is_valid_int() if k < old.length() and k < now.length() else false
		_face.state("d%d" % k, float(int(old[k]) * 10 + int(now[k])) if digits else -1.0)
		_face.state("f%d" % k, clampf((u * TURN - starts[k]) / FLAP, 0.0, 1.0) if starts[k] >= 0.0 and u < 1.0 else 1.0)


## [param minutes] into the day as the cards show it, `HH:MM`.
static func text(minutes: int) -> String:
	var m := posmod(minutes, 24 * 60)
	return "%02d:%02d" % [m / 60, m % 60]


## When each digit of a turn from [param was] to [param now] (HH:MM) begins to flap, in seconds after the turn begins: the
## rightmost that changes first, each changed one to its left [constant STAGGER] after; -1 for a digit that stays.
static func flap_starts(was: String, now: String) -> PackedFloat32Array:
	var a := was.replace(":", "")
	var b := now.replace(":", "")
	var out := PackedFloat32Array([-1.0, -1.0, -1.0, -1.0])
	var n := 0
	for k in range(3, -1, -1):
		if k < a.length() and k < b.length() and a[k] != b[k]:
			out[k] = float(n) * STAGGER
			n += 1
	return out


## The set stood: its cards bound to its thing's face ([Glass]).
func stood(on: Dictionary) -> void:
	_bound = Glass.bind(on, String(setting("role")), String(setting("face")), texture()) != null


## The cards at [param t], where the set has a clock.
func pose(t: float) -> void:
	if _bound:
		show(t)


var _bound := false


## Up from the black on the clock (a fade up setting a time): the eye there in the dark, holding while its cards turn and a beat,
## then easing to the whole view. When the black is whole is the spine's to say ([method SpineState.black_from]).
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	if i >= acts.size() or t0s[i] == INF:
		return []
	var a: Dictionary = acts[i]
	if String(a["kind"]) != "fade" or bool(a["to"]) or int(a.get("clock", -1)) < 0:
		return []
	var at: Dictionary = spot.call(String(setting("role")), -1.0)
	if at.is_empty():
		return []
	var from := spine_st.black_from(i) if spine_st != null else t0s[i]
	var held := t0s[i] + float(a["rest"]) / sps[i]
	return [{"t0": from, "t1": held, "spot": at, "linger": 0.0, "kind": "fade", "seen": t0s[i]},
		{"t0": held, "t1": held + 2.0, "spot": spot.call("home", 0.0)}]


## How long the cards take to turn as a fade comes up on the clock (s), as a script's `fade:` asks ([method ScriptWalk.asked]).
static func clock_turn() -> float:
	return TURN

## What act [param a] turns the eye to (a spot's key), "" for one not its own: the clock, as a fade comes up on it.
func look_key(a: Dictionary) -> String:
	return "clock" if String(a["kind"]) == "fade" and not bool(a["to"]) and int(a.get("clock", -1)) >= 0 else ""


## When each time is set and how far the clock runs, from where the acts fell ([method set_times]): each fade up with a time turns
## its cards to it as the picture comes up (the black is a jump in the story's time), set from the fade's start; it runs to the
## voice's last word and what is done after it ([method SpineState.after_last]) and the outro, and while the last word is not
## heard yet only `ahead` past the last word that is (the plan is made again as words come). A mid-way start's fades before it
## count from where they fall on the reading (the spine's `on_reading`), never from the far past its earlier acts are placed in.
func clock_planned() -> void:
	var w := format.words_followed()
	var f: ReadingFollower = w.get("follower")
	var n := int(w.get("spoken_n", 0))
	var last := spine_st.word_t1(n - 1) if spine_st != null else INF
	var until := last + (spine_st.after_last() if spine_st != null else 0.0) + (format.feed.tail() if format.feed != null
		else 0.0)
	if last == INF:
		var k := f.known_last() if f != null else -1
		var heard := (spine_st.word_t1(k) if spine_st != null else INF) if k >= 0 else 0.0
		until = (heard if heard < INF else 0.0) + float(setting("ahead"))
	var plan := format.act_plan()
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	var sets: Array = []
	for i in mini(acts.size(), t0s.size()):
		var a: Dictionary = acts[i]
		if String(a["kind"]) == "fade" and int(a.get("clock", -1)) >= 0 and t0s[i] < INF:
			sets.append([float(format.asked("on_reading", [i, t0s[i] + float(a["secs"]) / sps[i]], 0.0)), int(a["clock"]),
				float(format.asked("on_reading", [i, t0s[i]], 0.0))])
	set_times(sets, until)


## The time at [param t] in minutes into the day, as the cards say ([method clock_at]); late evening before it is set: what a
## tablet's status bar says.
func minutes_at(t: float) -> int:
	var hm := String(clock_at(t).get("to", "")).split(":")
	return int(hm[0]) * 60 + int(hm[1]) if hm.size() == 2 else 22 * 60


const CLOCK_OFF := 5
const CLOCK_WORD := 0.42


## A said line that opens on a time (`22:54.`) more than [constant CLOCK_OFF] minutes off the desk's clock when it is typed,
## both placed by a steady voice ([constant CLOCK_WORD] seconds a word, the rests at their lengths): the warnings.
static func clock_check(actions: Array, words: int) -> PackedStringArray:
	var out := PackedStringArray()
	var at := PackedFloat32Array()             # each word's moment, and one past the last
	at.resize(words + 1)
	var t := 0.0
	var k := 0
	for w in words + 1:
		while k < actions.size() and int((actions[k] as Dictionary)["after"]) <= w:
			t += float((actions[k] as Dictionary)["rest"])
			k += 1
		at[w] = t
		t += CLOCK_WORD
	var set_at := -1.0
	var set_to := -1
	for a: Variant in actions:
		var act: Dictionary = a
		if String(act["kind"]) == "fade" and int(act.get("clock", -1)) >= 0:
			set_at = at[int(act["after"])]
			set_to = int(act["clock"])
		elif String(act["kind"]) == "type" and set_to >= 0:
			var m := ScriptWalk.rx("^\\s*([0-9]{1,2}):([0-9]{2})\\b").search(String(act["text"]))
			if m == null:
				continue
			var said := int(m.get_string(1)) * 60 + int(m.get_string(2))
			var clock := set_to + int((at[int(act["from"])] - set_at) / 60.0)
			var off := posmod(said - clock + 720, 1440) - 720
			if absi(off) > CLOCK_OFF:
				out.append("clock: %s is typed about %s on the clock (%+d minutes, by a steady voice)"
					% [m.get_string(), text(clock), off])
	return out


## The walk done ([method ScriptWalk.read]): a said time far off the clock is said so ([method clock_check]).
static func walked(c: ScriptWalk) -> void:
	c.warnings.append_array(clock_check(c.actions, c.spoken.size()))


## What a read script [param parsed] asks the set to build for this part ([method ScriptWalk.gather]): a clock where the note's
## own block [param block] names one, or a fade comes up on a time.
static func wants(parsed: Dictionary, block: Dictionary) -> Dictionary:
	if block.has("clock"):
		return {"clock": true}
	for a: Dictionary in parsed.get("actions", []):
		if String((a as Dictionary)["kind"]) == "fade" and int(a.get("clock", -1)) >= 0:
			return {"clock": true}
	return {}
