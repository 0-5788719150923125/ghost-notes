extends RefCounted
class_name HandActs

## HandActs - what hands nobody sees do to the things of a format's world (next/studio.md; next/formats_as_data.md): the words an
## act's mark may use, as rows, and each act made into its motion. WHAT THE HANDS WORK IS THE SET'S, never this engine's: the
## things, which of them each verb takes and the tools a hand brings are its definition's [HandsPart], handed in with the set's
## `geo` (its `hands`), and an act on a thing goes by that thing's KIND - a `ball`, a `body` or a `pair` - never by its name. An
## act is a pure function of its own time ([method make]): where each thing it moves is ([member Gesture.RATE] a second), where
## the windscreen is pressed (`touches`), how the camera and the microphone shake from a tap, and the CONTACT LANES its sound is
## made from (`sound`, hosts/music/contact.py's spec) - for each contact where it is round the microphone, how fast it slides and
## how hard it presses, and each hit with its speed. The same motion is seen and heard.
##
## A verb's law ([VerbLaws]) is laid on what it is done to by that kind's layer ([constant SURFACES], [method surface_of]: the
## windscreen's [FurSurface], the pair's [PairSurface], a body's [BodySurface]; the brush a hand brings, [BrushTool]). Where the
## microphone is, how big its windscreen is and where the things rest are the set's ([method HandsPart.measure]'s `geo`), and so
## is how big what the hands work is - MEASURED FROM THE MAKE USED, never assumed. All of it in the motion its sound is made
## from. The listener is a head at the capsule, turned as the viewer is (x to the viewer's right, y up, z toward the viewer).
##
## Test: tests/studio/studio_script_check.gd.

## What an act does. `things` what it can be done to (the first its own), `tool` what does it (contact.py's materials), `secs` how
## long it takes when its mark gives none, and the motion it is made of: its `strokes` (their pace in cycles a second, half a
## stroke `reach` in m, how hard `press` in N) or its `taps` (taps a second in a roll `rate`, the most in a roll `group`, the rest
## between rolls `gap` in s, the speed landing `speed` in m/s, how far off between rolls `hover` in m) - each moved by its `law`
## ([constant VerbLaws.LAWS]; the circles pattern by `circles`). Laid by the layer of what it is done to ([constant SURFACES]):
## its own way where it names one (`lays`, a function of that layer), unless the thing is one of the kinds it names in `not_on`;
## else that layer's `on`.
const VERBS := {
	"rub": {"label": "Rub", "blurb": "Fingertips rubbed over it: on the windscreen a deep, soft sweep that rises and roughens as they go faster; on a hard thing its grain under a soft fingertip.",
		"tool": "skin", "secs": 14.0, "law": "strokes", "strokes": {"pace": 1.5, "reach": 0.024, "press": 1.1}},
	"brush": {"label": "Brush", "blurb": "The powder brush swept over it: on the windscreen a soft, airy swish and crackle; on the camera's lens, quiet and far from the microphone.",
		"tool": "bristle", "secs": 14.0, "law": "strokes", "strokes": {"pace": 1.1, "reach": 0.03, "press": 1.0},
		"lays": "brush", "not_on": ["pair"]},
	"scratch": {"label": "Scratch", "blurb": "Fingernails scratched over it, quick and short: on the windscreen a crisp, dense crackle over a deep rumble; on a hard thing a bright scratch that rings it.",
		"tool": "nail", "secs": 10.0, "law": "strokes", "strokes": {"pace": 2.9, "reach": 0.011, "press": 0.9}},
	"tap": {"label": "Tap", "blurb": "Tapped in rolls of two to five with rests between: a nail's click and what the thing rings with - the camera's hollow plastic, the microphone's metal body, a wooden block; on the windscreen a soft thump.",
		"tool": "nail", "secs": 8.0, "law": "taps", "taps": {"rate": 6.5, "group": 4, "gap": 0.55, "speed": 0.38},
			"lays": "tap"},
	"scrape": {"label": "Scrape", "blurb": "One wooden block slid along the other: a rasp that rises with the speed, and a creak where it goes slow and presses hard.",
		"tool": "wood", "secs": 12.0, "law": "strokes", "strokes": {"pace": 1.0, "reach": 0.035, "press": 1.4},
			"lays": "scrape"},
	"knock": {"label": "Knock",
		"blurb": "The two wooden blocks struck together in rolls: a dry, quick knock, deep this close to the microphone.",
		"tool": "wood", "secs": 8.0, "law": "taps", "taps": {"rate": 4.5, "group": 3, "gap": 0.55, "speed": 0.45, "hover": 0.03},
		"lays": "knock"},
	"cup": {"label": "Cup",
		"blurb": "Both hands closed round the windscreen, squeezing and turning: a deep pressure rumble in both ears at once.",
		"tool": "skin", "secs": 12.0, "law": "strokes", "strokes": {"pace": 0.45, "reach": 0.012, "press": 2.6}, "lays": "cup"},
}
## What a verb is laid on, by the kind of thing it is done to (its row's `kind`, [method kind_of]): each its own layer ([method
## surface_of]: [FurSurface], [PairSurface], [BodySurface]), what lays a verb's law on it.
const SURFACES := {
	"ball": {"label": "The windscreen",
		"blurb": "The fur ball round the microphone: the motion laid over its fur, the strands parted where a hand presses."},
	"pair": {"label": "The pair", "blurb": "The two blocks held up together: one carried on the other, the motion between them."},
	"body": {"label": "A body", "blurb": "Any other thing: the motion laid on its surface where the hand reaches it."},
}
## Where round the microphone, as the listener hears it: `at` a direction (x right, y up, z toward the viewer), or `sweep`
## for one that moves over the act.
const SIDES := {
	"left": {"label": "Left", "blurb": "The microphone's left, as you see it: the left ear.", "at": Vector3(-1.0, 0.0, 0.0)},
	"right": {"label": "Right", "blurb": "Its right: the right ear.", "at": Vector3(1.0, 0.0, 0.0)},
	"front": {"label": "Front", "blurb": "The side toward the camera.", "at": Vector3(0.0, 0.0, -1.0)},
	"back": {"label": "Back", "blurb": "The side toward you.", "at": Vector3(0.0, 0.0, 1.0)},
	"top": {"label": "Top", "blurb": "Over the top.", "at": Vector3(0.0, 1.0, 0.0)},
	"front-left": {"label": "Front left", "blurb": "Between the camera's side and the left.",
		"at": Vector3(-0.7071, 0.0, -0.7071)},
	"front-right": {"label": "Front right", "blurb": "Between the camera's side and the right.",
		"at": Vector3(0.7071, 0.0, -0.7071)},
	"back-left": {"label": "Back left", "blurb": "Between your side and the left.", "at": Vector3(-0.7071, 0.0, 0.7071)},
	"back-right": {"label": "Back right", "blurb": "Between your side and the right.", "at": Vector3(0.7071, 0.0, 0.7071)},
	"around": {"label": "Around", "blurb": "Circling the microphone once over the act: from the left, round the front, to the right and back round your side.", "sweep": "around"},
	"left to right": {"label": "Left to right", "blurb": "From the left ear over the top to the right.", "sweep": "over"},
	"right to left": {"label": "Right to left", "blurb": "From the right ear over the top to the left.", "sweep": "over back"},
}
## Which hand does it, as a mark names it: each word and the hand it means.
const HANDS := {"left hand": "left", "right hand": "right", "both hands": "both", "two hands": "both"}
## What takes both hands whatever the mark says.
const BOTH_HANDS := ["cup", "scrape", "knock"]
## The longest an act may name in seconds (an act with no seconds goes on as long as the words do).
const LONGEST := 600.0
## How fast: `pace` the strokes' rate as it begins (times the act's own), `to` as it ends (times where it began).
const PACES := {
	"slow": {"label": "Slow", "blurb": "Unhurried, long strokes: dark and deep.", "pace": 0.55},
	"quick": {"label": "Quick", "blurb": "Brisk: brighter, rougher, louder.", "pace": 1.7},
	"faster": {"label": "Faster", "blurb": "Speeding up over the act: the sound rises and roughens.", "to": 2.1},
	"slower": {"label": "Slower", "blurb": "Slowing over the act: the sound sinks and softens.", "to": 0.42},
}
## How hard, times the act's own press.
const PRESSES := {
	"soft": {"label": "Soft", "blurb": "Barely pressing: light and airy.", "press": 0.45},
	"firm": {"label": "Firm", "blurb": "Pressing in: heavier, deeper, and a scrape catches and creaks when slow.", "press": 2.0},
}
## How the strokes go.
const PATTERNS := {
	"circles": {"label": "Circles", "blurb": "Round and round instead of back and forth."},
	"long": {"label": "Long strokes", "blurb": "Strokes nearly twice as long.", "reach": 1.8},
	"short": {"label": "Short strokes", "blurb": "Short, quick strokes.", "reach": 0.5},
}
## What the sound host knows a thing to be made of (hosts/music/contact.py MATERIALS, held to it by test_contact.py): every
## contact's and hit's `on` and `by` is one of these.
const SOUND_MATERIALS := ["wood", "plastic", "metal", "glass", "fur", "skin", "nail", "bristle"]
## The words of a mark that are not a thing, side, pace, press or pattern: `under` (the words after it said over it) and a tool.
const TOOLS := {"nails": "nail", "fingertips": "skin", "fingers": "skin"}

## How a carry eases ([method carry]: brought, most of the way covered early and the last of it drifted in).
const CARRY_EASE := 1.8
## How high a thing carried back or handed on lifts at the middle of the way (m, [method Work.carried]).
const CARRY_LIFT := 0.04
## How long a thing the hands bring takes to come and to go back (s: unhurried, as ASMR is), and the least an act's own work lasts
## (s).
const COME := 2.2
## An open act's pace and pressure ease over this long (s); one that circles goes round once in [constant AROUND] seconds, and one
## that crosses from ear to ear goes across in [constant OVER] and back.
const RAMP := 20.0
const AROUND := 16.0
const OVER := 9.0
const GO := 2.2
const WORK_LEAST := 1.2
## What the sound is told: its tail after the act (s).
const TAIL := 1.2


## Every word an act's mark may use, as a reader is told them (rules/table/studio.yaml): each verb with what it sounds like and
## the things it takes, then the things ([param hands], [method HandsPart.of]), sides, paces, pressures, patterns and tools - from
## these rows, so what a reader is told is what the format reads.
static func vocabulary(hands: Dictionary) -> String:
	var out := PackedStringArray()
	var takes: Dictionary = hands.get("takes", {})
	var things: Dictionary = hands.get("things", {})
	out.append("Verbs (what the hands do), each with what it can be done to - the first its own when no thing is named:")
	for v in VERBS:
		if takes.has(v):
			out.append("- %s (%s): %s" % [v, ", ".join(PackedStringArray(takes[v])), String(VERBS[v]["blurb"])])
	out.append("Things:")
	for k in things:
		out.append("- %s: %s" % [k, String(things[k]["blurb"])])
	for group in [["Sides round the microphone", SIDES], ["Paces", PACES], ["Pressures", PRESSES], ["Patterns", PATTERNS]]:
		out.append("%s:" % String(group[0]))
		var rows: Dictionary = group[1]
		for k in rows:
			out.append("- %s: %s" % [k, String(rows[k]["blurb"])])
	out.append("Tools: %s (the verb's own when none is named)." % ", ".join(PackedStringArray(TOOLS.keys())))
	out.append("Hands: %s - which hand does it (else the one on the side it works, else a free one; %s take both)."
		% [", ".join(PackedStringArray(HANDS.keys())), ", ".join(PackedStringArray(BOTH_HANDS))])
	out.append("Seconds: a number, how long the act lasts (%d to %d) - else it goes on until its closing mark, until another act takes its hand, or to the end." % [1, int(LONGEST)])
	out.append("alone: with its seconds, heard on its own - the voice waits it out.")
	return "\n".join(out)


## Whether [param word] names something in [param rows] (a key or one of its `also`), and which.
static func key_in(rows: Dictionary, word: String) -> String:
	var w := word.strip_edges().to_lower()
	if rows.has(w):
		return w
	for k in rows:
		if ((rows[k] as Dictionary).get("also", []) as Array).has(w):
			return k
	return ""


## Act [param act] ([ActMarks]'s: verb, thing, side, secs, pace, press, pattern, tool, seed) made into its motion and its
## sound's lanes, with the set's [param geo] ([method HandsPart.measure]). See the header for what it holds. An act with its
## seconds (`timed`, the default where it does not say) is made whole, brought, worked and put back; one that goes on until
## something ends it is made [param horizon] seconds long and OPEN - a pure function of its own time, the same wherever two
## lengths of it overlap, with nothing drawn at its end (whatever ends it lifts the hand and puts the thing back).
static func make(act_in: Dictionary, geo: Dictionary, horizon := -1.0) -> Dictionary:
	var act := act_in.duplicate()
	var verb := String(act.get("verb", "rub"))
	var thing := String(act.get("thing", ""))
	if thing.is_empty():
		thing = own_thing(geo, verb)
	var open := not bool(act.get("timed", true)) and horizon > 0.0
	act["_open"] = open
	var secs := horizon if open else maxf(float(act.get("secs", VERBS[verb]["secs"])), 0.5)
	var blocks := holds_pair(act, geo)
	# (`held_until`: where, made whole, its own putting back begins - an act that takes the same things next takes them from
	# there; `come_late` and `go_late`: a thing whose hand comes after the other's, bringing it and taking it back, by how long)
	var out := {"secs": secs, "open": open, "come": PairSurface.COME if blocks else COME, "go": PairSurface.GO if blocks else GO,
		"held_until": (secs - (PairSurface.GO if blocks else GO)) if not open else INF,
		"come_late": {}, "go_late": {}, "tracks": {}, "touches": [], "shake": {},
			"sound": {"secs": secs, "tail": 0.0 if open else TAIL,
		"lane_rate": Gesture.RATE, "contacts": [], "hits": []}}
	# laid by the layer of what it is done to ([constant SURFACES]): its verb's own way, else the layer's own
	var row: Dictionary = VERBS[verb]
	var kind := kind_of(geo, thing)
	var lays := String(row.get("lays", ""))
	if lays.is_empty() or (row.get("not_on", []) as Array).has(kind):
		lays = "on"
	surface_of(kind).call(lays, act, verb, thing, secs, geo, out)
	return out


## The layer of the kind of thing [param kind] ([constant SURFACES]): what lays a verb's law on it - a body's for any other.
static func surface_of(kind: String) -> Script:
	match kind:
		"ball":
			return FurSurface
		"pair":
			return PairSurface
	return BodySurface


## Whether [param act] has a pair brought up: done to it, or a knock or a scrape between its two.
static func holds_pair(act: Dictionary, geo: Dictionary) -> bool:
	return kind_of(geo, String(act.get("thing", ""))) == "pair" or String(act.get("verb", "")) in ["knock", "scrape"]


# --- what the hands work: the set's ----------------------------------------------------------------------------------------

## What the hands work in the set [param geo] ([HandsPart]: `things`, `takes`, `tools`), {} where it says none.
static func hands_of(geo: Dictionary) -> Dictionary:
	return geo["hands"] if geo.get("hands") is Dictionary else {}


## Thing [param thing]'s row ({} where the set has no such thing).
static func row_of(geo: Dictionary, thing: String) -> Dictionary:
	var things: Dictionary = hands_of(geo).get("things", {})
	return things[thing] if things.get(thing) is Dictionary else {}


## Thing [param thing]'s surface's kind: `ball`, `body` or `pair`.
static func kind_of(geo: Dictionary, thing: String) -> String:
	return String(row_of(geo, thing).get("kind", "body"))


## Whether thing [param thing] is the ball or sits in its reach (`in_ball`): what is struck there is carried to the capsule, and a
## brush kept out of the fur round it.
static func in_ball(geo: Dictionary, thing: String) -> bool:
	return kind_of(geo, thing) == "ball" or bool(row_of(geo, thing).get("in_ball", false))


## The thing verb [param verb] works where its mark names none: the first it takes ("" where it takes none).
static func own_thing(geo: Dictionary, verb: String) -> String:
	var takes: Array = (hands_of(geo).get("takes", {}) as Dictionary).get(verb, [])
	return String(takes[0]) if not takes.is_empty() else ""


## The two roles the set's pair is (`holds`: the one carried on top, then the one under it), ["", ""] where it has none.
static func pair_of(geo: Dictionary) -> Array:
	var things: Dictionary = hands_of(geo).get("things", {})
	for k in things:
		if String((things[k] as Dictionary).get("kind", "")) == "pair":
			return (things[k] as Dictionary).get("holds", ["", ""])
	return ["", ""]


## The pair's own name in the set ("" where it has none).
static func pair_thing(geo: Dictionary) -> String:
	var things: Dictionary = hands_of(geo).get("things", {})
	for k in things:
		if String((things[k] as Dictionary).get("kind", "")) == "pair":
			return String(k)
	return ""


## The role of the thing verb [param verb] is done with where a hand brings one (`tools`), else the verb's own name.
static func tool_role(geo: Dictionary, verb: String) -> String:
	return String((hands_of(geo).get("tools", {}) as Dictionary).get(verb, verb))


# --- the strokes' settings -----------------------------------------------------------------------------------------------

## What does [param act]: the tool its mark names, else [param own].
static func tool_of(act: Dictionary, own: String) -> String:
	var t := String(act.get("tool", ""))
	return t if not t.is_empty() else own


## The strokes [param act] asks for, over its verb's own ([constant VERBS] `strokes`; a verb with none, the rub's).
static func stroke_opts(act: Dictionary, verb: String) -> Dictionary:
	var own: Dictionary = (VERBS.get(verb, {}) as Dictionary).get("strokes", VERBS["rub"]["strokes"])
	var pace := float(own["pace"])
	var reach := float(own["reach"])
	var press := float(own["press"])
	var pace_k := 1.0
	var to_k := 1.0
	for p in act.get("paces", []):
		var row: Dictionary = PACES.get(String(p), {})
		pace_k *= float(row.get("pace", 1.0))
		to_k *= float(row.get("to", 1.0))
	var pr := String(act.get("press", ""))
	press *= float((PRESSES.get(pr, {}) as Dictionary).get("press", 1.0))
	var pat := String(act.get("pattern", ""))
	reach *= float((PATTERNS.get(pat, {}) as Dictionary).get("reach", 1.0))
	var law := "circles" if pat == "circles" else String((VERBS.get(verb, {}) as Dictionary).get("law", "strokes"))
	return {"law": law, "pace": pace * pace_k, "pace_to": pace * pace_k * to_k, "reach": reach, "arc": reach * 0.2,
		"press": press, "press_to": press, "circles": pat == "circles", "breaks": 0.04, "open": bool(act.get("_open", false)),
		"ramp": RAMP} if bool(act.get("_open", false)) else {"law": law, "pace": pace * pace_k, "pace_to": pace * pace_k * to_k,
		"reach": reach, "arc": reach * 0.2, "press": press, "press_to": press, "circles": pat == "circles", "breaks": 0.04}


## Where round the microphone side [param side] is, [param s] of the way through the act (a unit direction, the listener's).
static func side_at(side: String, s: float) -> Vector3:
	var row: Dictionary = SIDES.get(side, SIDES["back"])
	if row.has("at"):
		return (row["at"] as Vector3).normalized()
	var k := Hands.smooth(s) * 0.5 + s * 0.5
	match String(row["sweep"]):
		"around":
			# from the left, round the front (toward the camera), to the right and back round the viewer's side
			var a := PI + TAU * k
			return Vector3(cos(a), 0.12 * sin(TAU * k), sin(a)).normalized()
		"over":
			var b := PI * (1.0 - k)
			return Vector3(cos(b), sin(b) * 0.9, 0.35).normalized()
		_:
			var c := PI * k
			return Vector3(cos(c), sin(c) * 0.9, 0.35).normalized()


## Where round the microphone [param act] works at sample [param i] of [param n] (a unit direction, the listener's): its side
## [param s] of the way through a timed act; an open one circles or crosses on its own clock ([constant AROUND], [constant OVER]),
## back and forth, for as long as it goes on.
static func dir_at(act: Dictionary, i: int, n: int) -> Vector3:
	var side := String(act.get("side", "back"))
	if not bool(act.get("_open", false)):
		return side_at(side, float(i) / float(maxi(n - 1, 1)))
	var row: Dictionary = SIDES.get(side, SIDES["back"])
	if row.has("at"):
		return (row["at"] as Vector3).normalized()
	var t := float(i) / Gesture.RATE
	if String(row["sweep"]) == "around":
		var a := PI + TAU * t / AROUND
		return Vector3(cos(a), 0.12 * sin(TAU * t / AROUND), sin(a)).normalized()
	# across and back again, eased at each end as a hand turns
	var k := pingpong(t / OVER, 1.0)
	return side_at(side, Hands.smooth(k))


## The two directions along the surface at [param d]: around it (level) first, then up it.
static func tangents(d: Vector3) -> Array:
	var up := Vector3.UP
	var e1 := up.cross(d)
	if e1.length() < 0.2:
		e1 = Vector3.RIGHT
	e1 = e1.normalized()
	var e2 := d.cross(e1).normalized()
	return [e1, e2]


# --- taps --------------------------------------------------------------------------------------------------------------

## Act [param act] tapped on [param thing] in rolls of its verb's taps ([constant VERBS] `tap`: [method VerbLaws.taps], quicker by
## its pace, harder by its press), landing where the layer [param surface] of what it is done to says (its `tap_spot`: `{at,
## body}`, or `each` where a tap at a time lands) - each heard there, by a nail or what its row says taps it (`tapped_by`), a
## strike on the microphone itself carried through it to the capsule.
static func taps_on(act: Dictionary, thing: String, secs: float, geo: Dictionary, out: Dictionary, surface: Script) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var tool := tool_of(act, String(row_of(geo, thing).get("tapped_by", VERBS["tap"]["tool"])))
	var kind := kind_of(geo, thing)
	var o: Dictionary = (VERBS["tap"]["taps"] as Dictionary).duplicate()
	for p in act.get("paces", []):
		o["rate"] = float(o["rate"]) * float((PACES.get(String(p), {}) as Dictionary).get("pace", 1.0))
	o["speed"] = float(o["speed"]) * float((PRESSES.get(String(act.get("press", "")), {}) as Dictionary).get("press", 1.0))
	var start := PairSurface.COME if kind == "pair" else 0.0
	var work := maxf(secs - ((PairSurface.COME + (0.0 if bool(act["_open"]) else PairSurface.GO)) if kind == "pair" else 0.0),
		WORK_LEAST)
	var tp := VerbLaws.taps(seed, work, o)
	var hits: Array = tp["hits"]
	var spot: Dictionary = surface.call("tap_spot", act, thing, geo, out, tp, work, seed)
	var material := String(row_of(geo, thing)["material"])
	for h in hits:
		var at_w: Vector3 = (spot["each"] as Callable).call(float(h["t"])) if spot.has("each") else spot["at"]
		var at_l: Vector3 = lis.affine_inverse() * at_w
		var hit := {"t": float(h["t"]) + start, "speed": float(h["speed"]), "on": material, "by": tool,
			"at": [at_l.x, at_l.y, at_l.z]}
		# a strike on the microphone itself is carried through it to the capsule
		if in_ball(geo, thing):
			hit["handling"] = true
		if spot.get("body") != null:
			hit["body"] = spot["body"]
		(out["sound"]["hits"] as Array).append(hit)


# --- carried and drawn ---------------------------------------------------------------------------------------------------

## A thing carried from [param from] to [param to] over [param secs] as a hand carries it: minimum-jerk along a path bowed by
## [param bow], turned on the way. A list of transforms, [constant Gesture.RATE] a second.
static func carry(seed: int, from: Transform3D, to: Transform3D, secs: float, bow: Vector3, arriving := true) -> Array:
	var path := Gesture.reach(seed, from.origin, to.origin, maxf(secs, 0.1), bow, false)
	var q0 := from.basis.get_rotation_quaternion()
	var q1 := to.basis.get_rotation_quaternion()
	var out: Array = []
	var n := path.size()
	for i in n - 1:
		# (brought, it covers most of the way early - out of shot - and drifts the last of it in; taken back, it leaves slowly and
		# hurries once it is away)
		var u := float(i) / float(maxi(n - 1, 1))
		var w := 1.0 - pow(1.0 - u, CARRY_EASE) if arriving else pow(u, CARRY_EASE)
		var x := w * float(n - 1)
		var j := mini(int(x), n - 1)
		var at: Vector3 = path[j].lerp(path[mini(j + 1, n - 1)], x - float(j))
		out.append(Transform3D(Basis(q0.slerp(q1, Hands.smooth(w))).scaled(from.basis.get_scale()), at))
	return out


## A basis whose y is [param y], turned as little as it can be from [param up_hint] round it.
static func basis_y(y: Vector3, up_hint: Vector3) -> Basis:
	var yy := y.normalized()
	var x := up_hint.cross(yy)
	if x.length() < 0.1:
		x = Vector3.RIGHT.cross(yy)
	x = x.normalized()
	var z := x.cross(yy).normalized()
	return Basis(x, yy, z)


## A path's way of going, a sample each: its direction times [param size] while it touches ([param on]): which way the fur is
## laid over, and which way a handle trails.
static func sweeps(p: PackedVector3Array, on: PackedFloat32Array, size: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(p.size())
	for i in p.size():
		var a := maxi(i - 3, 0)
		var b := mini(i + 3, p.size() - 1)
		var v := p[b] - p[a]
		var k := on[i] if i < on.size() else 1.0
		out[i] = v.normalized() * size * k if v.length() > 1e-6 else Vector3.ZERO
	return out


## [param p] eased over about [param secs] seconds (an exponential follow, a sample each): what lags a hand's motion.
static func eased(p: PackedVector3Array, secs: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(p.size())
	var k := 1.0 - exp(-1.0 / (Gesture.RATE * maxf(secs, 0.001)))
	var v := p[0] if not p.is_empty() else Vector3.ZERO
	for i in p.size():
		v = v.lerp(p[i], k)
		out[i] = v
	return out


## A table of points as contact.py's lanes, in the listener's frame already: x, y, z, speed and force, a sample each.
static func lanes(here: PackedVector3Array, speed: PackedFloat32Array, force: PackedFloat32Array) -> Dictionary:
	var x := PackedFloat32Array()
	var y := PackedFloat32Array()
	var z := PackedFloat32Array()
	for p in here:
		x.append(p.x)
		y.append(p.y)
		z.append(p.z)
	return {"x": x, "y": y, "z": z, "speed": speed, "force": force}


## [param p] begun [param k] samples late (its first held before it): a lane laid where its work begins in the act.
static func shift(p: PackedVector3Array, k: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	if p.is_empty():
		return out
	out.resize(k)
	out.fill(p[0])
	out.append_array(p)
	return out


static func shift_f(p: PackedFloat32Array, k: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(k)
	out.append_array(p)
	return out
