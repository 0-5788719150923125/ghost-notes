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
## Where the microphone is, how big its windscreen is and where the things rest are the set's ([method HandsPart.measure]'s
## `geo`), and so is how big what the hands work is - MEASURED FROM THE MAKE USED, never assumed: the blocks stack, meet and are
## heard by the make's box and face, carried the top of the stack first up and last down ([method _stacked]); the brush's hard
## parts are kept out of the windscreen's fur and carried round it ([method _round_the_windscreen], [KeepOut]); a hand's sway is
## drawn from the thing's own name ([method Gesture.held_of]). All of it in the motion its sound is made from. The listener is a
## head at the capsule, turned as the viewer is (x to the viewer's right, y up, z toward the viewer).
##
## Test: tests/studio/studio_script_check.gd.

## What an act does. `things` what it can be done to (the first its own), `tool` what does it (contact.py's materials), `secs` how
## long it takes when its mark gives none, and the motion it is made of: its `strokes` (their pace in cycles a second, half a
## stroke `reach` in m, how hard `press` in N) or its `taps` (taps a second in a roll `rate`, the most in a roll `group`, the rest
## between rolls `gap` in s, the speed landing `speed` in m/s, how far off between rolls `hover` in m) - each moved by its `law`
## ([constant VerbLaws.LAWS]; the circles pattern by `circles`). What lays it where it is done its own way (`lays`, a layer below,
## unless the thing is one of the kinds it names in `not_on`); else what it is done to says ([constant SURFACES]).
const VERBS := {
	"rub": {"label": "Rub", "blurb": "Fingertips rubbed over it: on the windscreen a deep, soft sweep that rises and roughens as they go faster; on a hard thing its grain under a soft fingertip.",
		"tool": "skin", "secs": 14.0, "law": "strokes", "strokes": {"pace": 1.5, "reach": 0.024, "press": 1.1}},
	"brush": {"label": "Brush", "blurb": "The powder brush swept over it: on the windscreen a soft, airy swish and crackle; on the camera's lens, quiet and far from the microphone.",
		"tool": "bristle", "secs": 14.0, "law": "strokes", "strokes": {"pace": 1.1, "reach": 0.03, "press": 1.0},
		"lays": "_brush_on", "not_on": ["pair"]},
	"scratch": {"label": "Scratch", "blurb": "Fingernails scratched over it, quick and short: on the windscreen a crisp, dense crackle over a deep rumble; on a hard thing a bright scratch that rings it.",
		"tool": "nail", "secs": 10.0, "law": "strokes", "strokes": {"pace": 2.9, "reach": 0.011, "press": 0.9}},
	"tap": {"label": "Tap", "blurb": "Tapped in rolls of two to five with rests between: a nail's click and what the thing rings with - the camera's hollow plastic, the microphone's metal body, a wooden block; on the windscreen a soft thump.",
		"tool": "nail", "secs": 8.0, "law": "taps", "taps": {"rate": 6.5, "group": 4, "gap": 0.55, "speed": 0.38},
			"lays": "_tap"},
	"scrape": {"label": "Scrape", "blurb": "One wooden block slid along the other: a rasp that rises with the speed, and a creak where it goes slow and presses hard.",
		"tool": "wood", "secs": 12.0, "law": "strokes", "strokes": {"pace": 1.0, "reach": 0.035, "press": 1.4},
			"lays": "_scrape"},
	"knock": {"label": "Knock",
		"blurb": "The two wooden blocks struck together in rolls: a dry, quick knock, deep this close to the microphone.",
		"tool": "wood", "secs": 8.0, "law": "taps", "taps": {"rate": 4.5, "group": 3, "gap": 0.55, "speed": 0.45, "hover": 0.03},
		"lays": "_knock"},
	"cup": {"label": "Cup",
		"blurb": "Both hands closed round the windscreen, squeezing and turning: a deep pressure rumble in both ears at once.",
		"tool": "skin", "secs": 12.0, "law": "strokes", "strokes": {"pace": 0.45, "reach": 0.012, "press": 2.6}, "lays": "_cup"},
}
## What a verb is laid on, by the kind of thing it is done to (its row's `kind`, [method kind_of]): the layer that lays the verb's
## law on it (`lays`).
const SURFACES := {
	"ball": {"label": "The windscreen",
		"blurb": "The fur ball round the microphone: the motion laid over its fur, the strands parted where a hand presses.",
		"lays": "_on_fur"},
	"pair": {"label": "The pair", "blurb": "The two blocks held up together: one carried on the other, the motion between them.",
		"lays": "_on_block"},
	"body": {"label": "A body", "blurb": "Any other thing: the motion laid on its surface where the hand reaches it.",
		"lays": "_on_body"},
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

## How long the blocks take to be brought and taken back (s: two hands, one after the other, [constant HANDS_APART] apart), and
## how it eases ([method _carry]: brought, most of the way covered early and the last of it drifted in).
const BLOCK_COME := 3.0
const BLOCK_GO := 3.0
const HANDS_APART := 0.8
const CARRY_EASE := 1.8
## How high a thing carried back or handed on lifts at the middle of the way (m, [method Work.carried]).
const CARRY_LIFT := 0.04
## How far over a block coming down its first edge touches before it lies flat (m, [method _landing]).
const LAND_EDGE := 0.004
## How a held block takes a blow from the other ([method _bump_at]): how far it gives (m for each meter a second of the blow), how
## fast it springs back (Hz), how soon that dies away (s), and how far it tips about its length as it gives (radians a meter).
const BUMP_DEPTH := 0.008
const BUMP_HZ := 7.0
const BUMP_DIES := 0.09
const BUMP_TIP := 2.5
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
## How far out from the capsule the blocks are held (m), and how far above it: in front of the windscreen's top, where the chair
## sees them.
const HOLD_OUT := 0.22
const HOLD_UP := 0.045
## What the sound is told: its tail after the act (s).
const TAIL := 1.2
## How a hand holding a block sways it while it works (m, degrees: [method Gesture.held_of]), how far the brush drifts as it is
## carried (m), and the hair between two blocks' faces that meet (m).
const HELD_DRIFT := 0.005
const HELD_TURN := 3.0
const BRUSH_DRIFT := 0.0018
const CONTACT := 0.0005
## What keeps one block off the other while a hand carries either ([KeepOut]): worked out this many times a second, how far apart
## they stay (m), and how fast its push rises or falls (m/s); and what keeps the brush round the windscreen: how far its hard
## parts stay outside the fur's reach (m), worked out how many times a second, over how long either side (s) and how fast (m/s).
const KEEP_RATE := 30.0
const PUSH_SPEED := 0.3
const BLOCK_CLEAR := 0.003
const BRUSH_CLEAR := 0.004
const BRUSH_RATE := 60.0
const BRUSH_WINDOW := 0.4
const BRUSH_SPEED := 0.4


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
	var out := {"secs": secs, "open": open, "come": BLOCK_COME if blocks else COME, "go": BLOCK_GO if blocks else GO,
		"held_until": (secs - (BLOCK_GO if blocks else GO)) if not open else INF,
		"come_late": {}, "go_late": {}, "tracks": {}, "touches": [], "shake": {},
			"sound": {"secs": secs, "tail": 0.0 if open else TAIL,
		"lane_rate": Gesture.RATE, "contacts": [], "hits": []}}
	# laid as its verb's row says, else as what it is done to does ([constant SURFACES])
	var row: Dictionary = VERBS[verb]
	var kind := kind_of(geo, thing)
	var lays := String(row.get("lays", ""))
	if lays.is_empty() or (row.get("not_on", []) as Array).has(kind):
		lays = String((SURFACES.get(kind, SURFACES["body"]) as Dictionary)["lays"])
	(HandActs as Script).call(lays, act, verb, thing, secs, geo, out)
	return out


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
static func _tool(act: Dictionary, own: String) -> String:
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


## Where on the windscreen a hand is (world): [param v] from its middle (the listener's frame, m) - the windscreen's own middle
## (`fur_c`), which may stand off the capsule the sound is heard at.
static func on_fur(geo: Dictionary, v: Vector3) -> Vector3:
	var lis: Transform3D = geo["listener"]
	return (geo["fur_c"] as Vector3) + lis.basis * v if geo.get("fur_c") is Vector3 else lis * v


## The two directions along the surface at [param d]: around it (level) first, then up it.
static func tangents(d: Vector3) -> Array:
	var up := Vector3.UP
	var e1 := up.cross(d)
	if e1.length() < 0.2:
		e1 = Vector3.RIGHT
	e1 = e1.normalized()
	var e2 := d.cross(e1).normalized()
	return [e1, e2]


# --- the windscreen, with hands nobody sees ------------------------------------------------------------------------------

static func _on_fur(act: Dictionary, verb: String, _thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var g := VerbLaws.strokes(seed, secs, stroke_opts(act, verb))
	var tool := _tool(act, String(VERBS[verb]["tool"]))
	var lis: Transform3D = geo["listener"]
	var r := float(geo["fur_r"])
	var fl := float(geo["fur_len"])
	var u: PackedFloat32Array = g["u"]
	var w: PackedFloat32Array = g["w"]
	var press: PackedFloat32Array = g["press"]
	var on: PackedFloat32Array = g["on"]
	var n := u.size()
	var here := PackedVector3Array()
	var tat := PackedVector3Array()
	var depth := PackedFloat32Array()
	here.resize(n)
	tat.resize(n)
	depth.resize(n)
	for i in n:
		var d := dir_at(act, i, n)
		var e: Array = tangents(d)
		var dir := (d * r + (e[0] as Vector3) * u[i] + (e[1] as Vector3) * w[i]).normalized()
		var dep := clampf(press[i] / 2.0, 0.0, 1.0) * fl * 0.85 * on[i]
		here[i] = lis.affine_inverse() * on_fur(geo, dir * (r + fl * 0.5 - dep))
		tat[i] = on_fur(geo, dir * (r + fl * 0.5))
		depth[i] = dep
	var sp := Gesture.speeds3(here)
	out["touches"].append({"at": tat, "depth": depth, "push": _sweeps(tat, on, fl * 0.9)})
	(out["sound"]["contacts"] as Array).append({"kind": "scratch" if verb == "scratch" else "rub",
		"on": String(row_of(geo, String(act.get("thing", ""))).get("material", "fur")), "by": tool,
		"lanes": _lanes(here, sp, press)})


static func _cup(act: Dictionary, _verb: String, _thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var r := float(geo["fur_r"])
	var fl := float(geo["fur_len"])
	for hand in 2:
		var o := stroke_opts(act, "cup")
		o["circles"] = true
		var g := VerbLaws.strokes(seed + 31 * hand, secs, o)
		var side := Vector3(-1.0 if hand == 0 else 1.0, 0.05, 0.15).normalized()
		var u: PackedFloat32Array = g["u"]
		var w: PackedFloat32Array = g["w"]
		var press: PackedFloat32Array = g["press"]
		var on: PackedFloat32Array = g["on"]
		var n := u.size()
		var here := PackedVector3Array()
		var tat := PackedVector3Array()
		var depth := PackedFloat32Array()
		here.resize(n)
		tat.resize(n)
		depth.resize(n)
		var e: Array = tangents(side)
		for i in n:
			# a squeeze that comes and goes on the hand's own rhythm
			var dir := (side * r + (e[1] as Vector3) * u[i] + (e[0] as Vector3) * w[i]).normalized()
			var dep := clampf(press[i] / 3.0, 0.0, 1.0) * fl * 0.95 * on[i]
			here[i] = lis.affine_inverse() * on_fur(geo, dir * (r + fl * 0.5 - dep))
			tat[i] = on_fur(geo, dir * (r + fl * 0.5))
			depth[i] = dep
		out["touches"].append({"at": tat, "depth": depth, "push": _sweeps(tat, on, fl * 0.6)})
		(out["sound"]["contacts"] as Array).append({"kind": "cup",
			"on": String(row_of(geo, String(act.get("thing", ""))).get("material", "fur")), "by": "skin",
			"lanes": _lanes(here, Gesture.speeds3(here), press)})


# --- the powder brush --------------------------------------------------------------------------------------------------

## The brush brought from where it rests, swept over [param thing] (the windscreen, the lens, the camera's body or the
## microphone's), and taken back.
static func _brush_on(act: Dictionary, _verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var work := maxf(secs - COME - (0.0 if bool(act["_open"]) else GO), WORK_LEAST)
	var g := VerbLaws.strokes(seed, work, stroke_opts(act, "brush"))
	var u: PackedFloat32Array = g["u"]
	var w: PackedFloat32Array = g["w"]
	var press: PackedFloat32Array = g["press"]
	var on: PackedFloat32Array = g["on"]
	var n := u.size()
	var tips := PackedVector3Array()         # where the bristles touch (world)
	var outs := PackedVector3Array()         # which way the handle leaves the surface (world)
	var here := PackedVector3Array()         # the contact, the listener's
	var tat := PackedVector3Array()
	var depth := PackedFloat32Array()
	tips.resize(n)
	outs.resize(n)
	here.resize(n)
	tat.resize(n)
	depth.resize(n)
	var r := float(geo["fur_r"])
	var fl := float(geo["fur_len"])
	var surface := String(row_of(geo, thing).get("material", "fur"))
	var nrms := PackedVector3Array()         # which way is out of what the bristles touch (world)
	nrms.resize(n)
	# (on the lens the strokes keep to its glass, which is smaller than a stroke elsewhere)
	var fit := float(row_of(geo, thing).get("fit", 1.0))
	var held := tool_role(geo, "brush")
	for i in n:
		var p: Vector3
		var away: Vector3
		if kind_of(geo, thing) == "ball":
			var d := dir_at(act, i + (int(COME * Gesture.RATE) if bool(act["_open"]) else 0), n)
			var e: Array = tangents(d)
			var dir := (d * r + (e[0] as Vector3) * u[i] + (e[1] as Vector3) * w[i]).normalized()
			var dep := clampf(press[i] / 1.2, 0.0, 1.0) * fl * 0.75 * on[i]
			p = on_fur(geo, dir * (r + fl * 0.5 - dep))
			# the hand holds the handle steady, out from the side worked, whatever the tip does
			away = lis.basis * (d + Vector3(0.0, 0.45, 0.0)).normalized()
			tat[i] = on_fur(geo, dir * (r + fl * 0.5))
			depth[i] = dep
			nrms[i] = lis.basis * dir
		else:
			var spot: Dictionary = _surface_of(thing, geo)
			var nrm: Vector3 = spot["normal"]
			var a1: Vector3 = spot["along"]
			var a2 := nrm.cross(a1).normalized()
			var lift := (1.0 - on[i]) * 0.02
			p = (spot["at"] as Vector3) + (a1 * u[i] + a2 * w[i]) * fit + nrm * (lift - 0.002 * on[i])
			# (on the lens it comes at the glass nearly face-on from the side of the hand holding it, so its bristles cover the
			# glass - what the lens itself sees, and its screen - and the handle never hides them from the eye)
			var side := (-1.0 if String(act.get("hand", "right")) == "left" else 1.0) \
				* float(row_of(geo, thing).get("brush_aside", 0.0))
			away = (nrm + lis.basis.x * side + Vector3(0.0, float(row_of(geo, thing).get("brush_up", 0.5)), 0.0)).normalized()
			nrms[i] = nrm
			surface = String(row_of(geo, thing)["material"])
		tips[i] = p
		outs[i] = away
	# the handle trails the stroke a little: leaning back from where the tip is going, eased (a hand's lag)
	var vel := _eased(_sweeps(tips, on, 1.0), 0.12)
	var lead := int(COME * Gesture.RATE)
	var rest: Transform3D = (geo["rests"] as Dictionary)[held]
	# (its tip where its make says, in its own space: the bristles land where the stroke is, whichever way the make was drawn)
	var tip_v: Vector3 = geo.get("brush_tip_v", Vector3(0.0, float(geo["brush_tip"]), 0.0))
	var poses: Array = []
	for i in n:
		var axis := ((outs[i] as Vector3) - (vel[i] as Vector3) * 0.18).normalized()
		var y := -axis
		poses.append(_basis_y(y, lis.basis.y).orthonormalized())
	var first := Transform3D(poses[0], tips[0] - (poses[0] as Basis) * tip_v + (outs[0] as Vector3) * 0.03)
	var last := Transform3D(poses[n - 1], tips[n - 1] - (poses[n - 1] as Basis) * tip_v + (outs[n - 1] as Vector3) * 0.03)
	var track := _carry(seed, rest, first, COME, Vector3(0.0, 0.05, 0.0))
	# how hard the bristles are pressed and which way is out of what they touch, a sample each beside the track (none in the air)
	var bpress := PackedFloat32Array()
	var bnorm := PackedVector3Array()
	bpress.resize(track.size())
	bnorm.resize(track.size())
	for i in n:
		var b: Basis = poses[i]
		track.append(Transform3D(b, tips[i] - b * tip_v))
		bpress.append(clampf(press[i] / 1.2, 0.0, 1.0) * on[i])
		bnorm.append(nrms[i])
	if not bool(act["_open"]):
		track.append_array(_carry(seed + 1, last, rest, secs - COME - work, Vector3(0.0, 0.04, 0.0), false))
	# its hard parts kept outside the windscreen's fur all the while, and, carried to anything else, all of it kept round the
	# windscreen
	track = _round_the_windscreen(track, geo, tip_v, in_ball(geo, thing))
	# what is heard is where the tip is drawn: on the windscreen pressed as deep as the brush now reaches
	for i in n:
		var p: Vector3 = (track[lead + i] as Transform3D) * tip_v
		if kind_of(geo, thing) == "ball":
			var lifted := (p - tips[i]).dot((tips[i] - (geo["fur_c"] as Vector3)).normalized()) if geo.get("fur_c") is Vector3 \
				else 0.0
			depth[i] = maxf(depth[i] - maxf(lifted, 0.0), 0.0)
		here[i] = lis.affine_inverse() * p
	var sp := Gesture.speeds3(here)
	out["tracks"][held] = Work.sampled(track)
	out["press"] = {held: bpress}
	out["normals"] = {held: bnorm}
	if kind_of(geo, thing) == "ball":
		out["touches"].append({"at": _shift(tat, lead), "depth": _shift_f(depth, lead),
			"push": _sweeps(_shift(tat, lead), _shift_f(on, lead), fl * 0.8)})
	var lanes := _lanes(_shift(here, lead), _shift_f(sp, lead), _shift_f(press, lead))
	var c := {"kind": "brush", "on": surface, "by": "bristle", "lanes": lanes}
	if row_of(geo, thing).has("body"):
		c["body"] = row_of(geo, thing)["body"]
	(out["sound"]["contacts"] as Array).append(c)


## A brush's track [param xfs] ([constant Gesture.RATE] a second) kept round the windscreen ([KeepOut]): its hard parts
## (`brush_hard`, [method HandsPart.hard_parts]) outside its fur's reach all the while and - where [param hard_only] is false, the
## brush carried to something else - all of it, its tip [param tip_v] too, so it goes round the windscreen and never through it,
## pushed across the way it is going. Pushed out from the windscreen's middle, eased; [param xfs] as it is where nothing comes
## near.
static func _round_the_windscreen(xfs: Array, geo: Dictionary, tip_v: Vector3, hard_only: bool) -> Array:
	if not (geo.get("fur_c") is Vector3) or xfs.size() < 2:
		return xfs
	var c: Vector3 = geo["fur_c"]
	var big := float(geo.get("fur_out", float(geo["fur_r"]) + float(geo["fur_len"]) * FurStrands.REACH)) + BRUSH_CLEAR
	var hard: Array = geo.get("brush_hard", [])
	var axis := tip_v.normalized() if tip_v.length() > 1e-6 else Vector3.UP
	var thick := 0.008
	var back := 0.0
	for h in hard:
		thick = maxf(thick, float((h as Array)[2]))
		back = minf(back, ((h as Array)[0] as Vector3).dot(axis))
	var n := int(float(xfs.size() - 1) / Gesture.RATE * BRUSH_RATE) + 1
	var pose := func(i: int) -> Transform3D: return xfs[clampi(int(round(float(i) / BRUSH_RATE * Gesture.RATE)), 0, xfs.size() - 1)]
	var need_at := func(i: int, p: Vector3) -> Vector3:
		var xf: Transform3D = (pose.call(i) as Transform3D).translated(p)
		var need := Vector3.ZERO
		for h in hard:
			var v := KeepOut.segment_ball(xf * ((h as Array)[0] as Vector3), xf * ((h as Array)[1] as Vector3),
				float((h as Array)[2]), c, big)
			if v.length() > need.length():
				need = v
		if hard_only:
			return need
		var whole := KeepOut.segment_ball(xf * (axis * back), xf * tip_v, thick, c, big)
		if whole.length() > need.length():
			need = whole
		# (across the way it is going: round the windscreen, never held back on its way)
		var ahead: Vector3 = (pose.call(mini(i + 1, n - 1)) as Transform3D).origin \
			- (pose.call(maxi(i - 1, 0)) as Transform3D).origin
		if need.length() > 0.0 and ahead.length() > 1e-5:
			var across := need - ahead.normalized() * need.dot(ahead.normalized())
			var gain := across.normalized().dot(need.normalized()) if across.length() > 1e-6 else 0.0
			if gain > 0.3:
				need = across.normalized() * (need.length() / gain)
		return need
	var push := KeepOut.track(n, BRUSH_RATE, need_at, BRUSH_WINDOW, BRUSH_SPEED)
	if not KeepOut.moves(push):
		return xfs
	for j in xfs.size():
		xfs[j] = (xfs[j] as Transform3D).translated(KeepOut.at(push, BRUSH_RATE, float(j) / Gesture.RATE))
	return xfs


# --- taps --------------------------------------------------------------------------------------------------------------

static func _tap(act: Dictionary, _verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var tool := _tool(act, String(row_of(geo, thing).get("tapped_by", VERBS["tap"]["tool"])))
	var kind := kind_of(geo, thing)
	var o: Dictionary = (VERBS["tap"]["taps"] as Dictionary).duplicate()
	for p in act.get("paces", []):
		o["rate"] = float(o["rate"]) * float((PACES.get(String(p), {}) as Dictionary).get("pace", 1.0))
	o["speed"] = float(o["speed"]) * float((PRESSES.get(String(act.get("press", "")), {}) as Dictionary).get("press", 1.0))
	var start := BLOCK_COME if kind == "pair" else 0.0
	var work := maxf(secs - ((BLOCK_COME + (0.0 if bool(act["_open"]) else BLOCK_GO)) if kind == "pair" else 0.0), WORK_LEAST)
	var tp := VerbLaws.taps(seed, work, o)
	var hits: Array = tp["hits"]
	var lift: PackedFloat32Array = tp["lift"]
	var spot := {}
	if kind == "ball":
		var d := side_at(String(act.get("side", "back")), 0.0)
		var r := float(geo["fur_r"])
		var fl := float(geo["fur_len"])
		var n := lift.size()
		var tat := PackedVector3Array()
		var depth := PackedFloat32Array()
		var push := PackedVector3Array()
		tat.resize(n)
		depth.resize(n)
		push.resize(n)
		var e: Array = tangents(d)
		for i in n:
			var dir := (d * r + (e[0] as Vector3) * (tp["u"] as PackedFloat32Array)[i] + (e[1] as Vector3)
				* (tp["w"] as PackedFloat32Array)[i]).normalized()
			tat[i] = on_fur(geo, dir * (r + fl * 0.5))
			depth[i] = fl * 0.7 * (1.0 - clampf(lift[i] / 0.006, 0.0, 1.0))
		out["touches"].append({"at": tat, "depth": depth, "push": push})
		spot = {"at": on_fur(geo, d * r), "body": null}
	elif kind == "pair":
		var b: Transform3D = _held(act, geo)["b"]
		var box := _block_box(geo)
		var on_top := _block_face(geo) + Vector3(minf(0.03, box.size.x * 0.3), 0.0, 0.0)
		spot = {"body": _block_body(geo)}
		# the top block of the stack brought up, held while it is tapped (each tap nudging it, the hand swaying it), and taken
		# back
		var rest: Transform3D = (geo["rests"] as Dictionary)[String(pair_of(geo)[0])]
		var track := _carry(seed, rest, b, BLOCK_COME, Vector3(0.0, 0.04, 0.0))
		var held: Array = []
		for i in lift.size():
			var tt := float(i) / Gesture.RATE
			var nudge := 0.0
			for h in hits:
				var since := tt - float(h["t"])
				if since > 0.0 and since < 0.4:
					nudge += float(h["speed"]) * 0.004 * exp(-since / 0.06) * sin(TAU * 11.0 * since)
			held.append(_swayed(String(pair_of(geo)[0]), seed, tt, Transform3D(b.basis, b.origin + b.basis.y * -nudge), box,
				_sway_in(tt, work, bool(act["_open"]))))
		track.append_array(held)
		if not bool(act["_open"]):
			track.append_array(_carry(seed + 1, held[held.size() - 1], rest, BLOCK_GO, Vector3(0.0, 0.04, 0.0), false))
		out["tracks"][String(pair_of(geo)[0])] = Work.sampled(track)
		# (each tap heard where it lands on the block as the hand holds it then)
		spot["each"] = func(t: float) -> Vector3: return (held[clampi(int(t * Gesture.RATE), 0, held.size() - 1)] as Transform3D) * on_top
	else:
		var s := _surface_of(thing, geo)
		spot = {"at": s["at"], "body": row_of(geo, thing).get("body")}
		var who := String(row_of(geo, thing).get("shakes", ""))
		if not who.is_empty():
			out["shake"][who] = _shake(hits, lift.size(), row_of(geo, thing)["shake"])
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


static func _knock(act: Dictionary, _verb: String, _thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var work := maxf(secs - BLOCK_COME - (0.0 if bool(act["_open"]) else BLOCK_GO), WORK_LEAST)
	var o: Dictionary = (VERBS["knock"]["taps"] as Dictionary).duplicate()
	o["speed"] = float(o["speed"]) * float((PRESSES.get(String(act.get("press", "")), {}) as Dictionary).get("press", 1.0))
	var tp := VerbLaws.taps(seed, work, o)
	var held := _held(act, geo)
	var b: Transform3D = held["b"]
	var a: Transform3D = held["a"]
	var lift: PackedFloat32Array = tp["lift"]
	var box := _block_box(geo)
	var open := bool(act["_open"])
	# (the blows first: the blocks are brought to where the first begins and taken back from where the last ends, never jumping)
	var wa: Array = []
	var wb: Array = []
	var hits: Array = tp["hits"]
	for i in lift.size():
		var tt := float(i) / Gesture.RATE
		var w := _sway_in(tt, work, open)
		# the held block taking each blow: given a little the way it is struck, sprung back, tipped a touch, and swaying as the
		# hand holding it does - and the striking block, while it is on it, going with it
		var held_b := _bump_at(hits, tt, b) * _swayed(String(pair_of(geo)[1]), seed, tt, b, box, w)
		# (the striking block stood on the held one as it is now, so the gap between them is the lift and nothing more; off it,
		# its own hand sways it, and none of that is left where it lands)
		var landed := _landing(held_b * (b.affine_inverse() * a), held_b, lift[i], _edge_at(seed, tt), box)
		var off := smoothstep(0.0, 0.02, lift[i]) * w
		wa.append(_swayed(String(pair_of(geo)[0]), seed, tt, landed, box, off) if off > 0.0 else landed)
		wb.append(held_b)
	var tracks := _stacked(seed, geo, wa, wb, open)
	out["tracks"][String(pair_of(geo)[0])] = Work.sampled(tracks[0])
	out["tracks"][String(pair_of(geo)[1])] = Work.sampled(tracks[1])
	out["come_late"] = {String(pair_of(geo)[1]): HANDS_APART}
	out["go_late"] = {String(pair_of(geo)[0]): HANDS_APART}
	# (each blow heard where the two meet, as the hands hold them then)
	var face := _block_face(geo)
	var body := _block_body(geo)
	for h in tp["hits"]:
		var at_l: Vector3 = lis.affine_inverse() \
			* ((wb[clampi(int(float(h["t"]) * Gesture.RATE), 0, wb.size() - 1)] as Transform3D) * face)
		(out["sound"]["hits"] as Array).append({"t": float(h["t"]) + BLOCK_COME, "speed": float(h["speed"]), "on": "wood",
			"by": "wood",
			"at": [at_l.x, at_l.y, at_l.z], "body": body, "body2": body})


static func _scrape(act: Dictionary, _verb: String, _thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var work := maxf(secs - BLOCK_COME - (0.0 if bool(act["_open"]) else BLOCK_GO), WORK_LEAST)
	var g := VerbLaws.strokes(seed, work, stroke_opts(act, "scrape"))
	var held := _held(act, geo)
	var b: Transform3D = held["b"]
	var a: Transform3D = held["a"]
	var u: PackedFloat32Array = g["u"]
	var w: PackedFloat32Array = g["w"]
	var on: PackedFloat32Array = g["on"]
	var n := u.size()
	var here := PackedVector3Array()
	here.resize(n)
	var box := _block_box(geo)
	var face := _block_face(geo)
	var open := bool(act["_open"])
	# (the strokes first: the blocks are brought to where the first begins and taken back from where the last ends, never jumping)
	var wa: Array = []
	var wb: Array = []
	for i in n:
		var tt := float(i) / Gesture.RATE
		var yaw := 0.05 * Gesture.wave(seed + 9, tt, 3.0, 0.8)
		var slid := Transform3D(a.basis.rotated(b.basis.y.normalized(), yaw), a.origin + b.basis.x * u[i] + b.basis.z * w[i])
		var held_b := _swayed(String(pair_of(geo)[1]), seed, tt, b, box, _sway_in(tt, work, open))
		# (the sliding block on the held one as it is now: the gap between them is the lift alone)
		var lifted := _landing(held_b * (b.affine_inverse() * slid), held_b, (1.0 - on[i]) * 0.012, _edge_at(seed, tt), box)
		wa.append(lifted)
		wb.append(held_b)
		# (heard where they meet: on the held block's face, under the sliding one)
		here[i] = lis.affine_inverse() * (held_b * (face + Vector3(u[i], 0.0, w[i])))
	var tracks := _stacked(seed, geo, wa, wb, open)
	out["tracks"][String(pair_of(geo)[0])] = Work.sampled(tracks[0])
	out["tracks"][String(pair_of(geo)[1])] = Work.sampled(tracks[1])
	out["come_late"] = {String(pair_of(geo)[1]): HANDS_APART}
	out["go_late"] = {String(pair_of(geo)[0]): HANDS_APART}
	var lead := int(BLOCK_COME * Gesture.RATE)
	var body := _block_body(geo)
	(out["sound"]["contacts"] as Array).append({"kind": "scrape", "on": "wood", "by": "wood", "body": body, "body2": body,
		"lanes": _lanes(_shift(here, lead), _shift_f(Gesture.speeds(u, w), lead), _shift_f(g["press"], lead))})


## A block's face rubbed or scratched by a hand nobody sees: the top block of the stack brought up, held (nudged by the strokes,
## swayed by the hand holding it), taken back.
static func _on_block(act: Dictionary, verb: String, _thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var open := bool(act["_open"])
	var work := maxf(secs - BLOCK_COME - (0.0 if open else BLOCK_GO), WORK_LEAST)
	var g := VerbLaws.strokes(seed, work, stroke_opts(act, verb))
	var b: Transform3D = _held(act, geo)["b"]
	var box := _block_box(geo)
	var face := _block_face(geo)
	var u: PackedFloat32Array = g["u"]
	var w: PackedFloat32Array = g["w"]
	var n := u.size()
	var here := PackedVector3Array()
	here.resize(n)
	var rest: Transform3D = (geo["rests"] as Dictionary)[String(pair_of(geo)[0])]
	var tb := _carry(seed + 2, rest, b, BLOCK_COME, Vector3(0.0, 0.03, 0.0))
	for i in n:
		var tt := float(i) / Gesture.RATE
		var held_b := _swayed(String(pair_of(geo)[0]), seed, tt, b.translated(b.basis.x * u[i] * 0.04), box,
			_sway_in(tt, work, open))
		tb.append(held_b)
		here[i] = lis.affine_inverse() * (held_b * (face + Vector3(u[i], 0.0, w[i])))
	if not open:
		tb.append_array(_carry(seed + 3, tb[tb.size() - 1], rest, BLOCK_GO, Vector3(0.0, 0.03, 0.0), false))
	out["tracks"][String(pair_of(geo)[0])] = Work.sampled(tb)
	var lead := int(BLOCK_COME * Gesture.RATE)
	(out["sound"]["contacts"] as Array).append({"kind": verb if verb != "brush" else "brush", "on": "wood",
		"by": _tool(act, String(VERBS[verb]["tool"])), "body": _block_body(geo),
		"lanes": _lanes(_shift(here, lead), _shift_f(Gesture.speeds(u, w), lead), _shift_f(g["press"], lead))})


## The camera's or the microphone's body rubbed or scratched by a hand nobody sees: it sways a little with the strokes.
static func _on_body(act: Dictionary, verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var o := stroke_opts(act, verb)
	o["press"] = float(o["press"]) * 0.6
	o["press_to"] = o["press"]
	var g := VerbLaws.strokes(seed, secs, o)
	var s := _surface_of(thing, geo)
	var a1: Vector3 = s["along"]
	var a2 := (s["normal"] as Vector3).cross(a1).normalized()
	var u: PackedFloat32Array = g["u"]
	var w: PackedFloat32Array = g["w"]
	var n := u.size()
	var here := PackedVector3Array()
	here.resize(n)
	var sway := PackedFloat32Array()
	sway.resize(n)
	for i in n:
		here[i] = lis.affine_inverse() * ((s["at"] as Vector3) + a1 * u[i] + a2 * w[i])
		sway[i] = u[i] / maxf(float(o["reach"]), 0.005) * 0.0012 * (g["on"] as PackedFloat32Array)[i]
	out["shake"][String(row_of(geo, thing).get("shakes", "camera"))] = sway
	var c := {"kind": verb, "on": String(row_of(geo, thing)["material"]), "by": _tool(act, String(VERBS[verb]["tool"])),
		"lanes": _lanes(here, Gesture.speeds(u, w), g["press"])}
	if row_of(geo, thing).has("body"):
		c["body"] = row_of(geo, thing)["body"]
	(out["sound"]["contacts"] as Array).append(c)


# --- where things are --------------------------------------------------------------------------------------------------

## A hard thing's surface where it is worked: its point, which way is out of it, and which way the strokes run along it.
static func _surface_of(thing: String, geo: Dictionary) -> Dictionary:
	var row := row_of(geo, thing)
	var lis: Transform3D = geo["listener"]
	return {"at": geo.get(String(row.get("at", "")), lis.origin), "normal": _way(geo, row.get("normal", "y")),
		"along": _way(geo, row.get("along", "x"))}


## A way named by a row: a vector (`[x, y, z]`), `x`, `y` or `z` (the listener's axes), else what the set measured by that name.
static func _way(geo: Dictionary, v: Variant) -> Vector3:
	if v is Array:
		return FormatPart.as_vec3(v)
	var lis: Transform3D = geo["listener"]
	match String(v):
		"x":
			return lis.basis.x
		"y":
			return lis.basis.y
		"z":
			return lis.basis.z
	return geo[String(v)] if geo.get(String(v)) is Vector3 else lis.basis.y


## Where the blocks are held for [param act]: `b` the one held still, `a` the other above it - in front of the microphone on the
## act's side.
static func _held(act: Dictionary, geo: Dictionary) -> Dictionary:
	var lis: Transform3D = geo["listener"]
	var d := side_at(String(act.get("side", "back")), 0.0)
	var at := lis * (d * HOLD_OUT + Vector3(0.0, HOLD_UP, 0.0))
	var yaw := atan2(d.x, d.z) * 0.25
	# turned a little and tipped toward the eye, so the chair sees a top and a side, never a flat face
	var basis := lis.basis * Basis(Vector3.UP, yaw + 0.3) * Basis(Vector3.RIGHT, 0.42)
	var b := Transform3D(basis, at)
	# (its underside on the other's face, as tall as the make is)
	var box := _block_box(geo)
	var a := Transform3D(basis * Basis(Vector3.UP, 0.08), at + basis.y * (box.end.y - box.position.y + CONTACT))
	return {"a": a, "b": b}


## The block's box in its own space as a hand holds it ([method HandsPart.measure]'s `block_box`, measured from the make).
static func _block_box(geo: Dictionary) -> AABB:
	return geo.get("block_box", AABB())


## The middle of the block's top face, the face worked and struck (the make's `face` point).
static func _block_face(geo: Dictionary) -> Vector3:
	var box := _block_box(geo)
	return geo.get("block_face", Vector3(box.get_center().x, box.end.y, box.get_center().z))


## The block as it rings, as big as its make is: a bar its length, width and thickness.
static func _block_body(geo: Dictionary) -> Dictionary:
	var s := _block_box(geo).size
	var body: Dictionary = (row_of(geo, pair_thing(geo)).get("body", {"shape": "bar"}) as Dictionary).duplicate()
	body["size"] = [snappedf(s.x, 0.0001), snappedf(s.z, 0.0001), snappedf(s.y, 0.0001)]
	return body


## Block [param xf] (its box [param box]) as the hand holding it sways it at [param t] of an act with [param seed] ([method
## Gesture.held_of], drawn from its own name [param key]), [param w] of the way: about its own middle.
static func _swayed(key: String, seed: int, t: float, xf: Transform3D, box: AABB, w: float) -> Transform3D:
	if w <= 0.0:
		return xf
	return Gesture.held_of(key, seed, t, xf * box.get_center(), HELD_DRIFT * w, HELD_TURN * w) * xf


## How much of a hand's sway a thing held while it is worked has at [param t] of the work [param work] seconds long: none as it is
## brought and as it is taken back ([param open]: never taken back here), all of it in between.
static func _sway_in(t: float, work: float, open: bool) -> float:
	var w := smoothstep(0.0, 0.6, t)
	return w if open else w * smoothstep(0.0, 0.6, work - t)


## The two blocks' tracks round their work ([param wa] the top one's, [param wb] the held one's, a sample each): THE TOP OF THE
## STACK FIRST UP AND LAST DOWN - the top block brought first to above where the other is held and the other brought under it
## after [constant HANDS_APART], and taken back the other way round, the held one first and the top one onto it - so neither
## passes the other on the way; and the top one kept off the other wherever a hand carries either ([KeepOut]). `[track_a,
## track_b]`.
static func _stacked(seed: int, geo: Dictionary, wa: Array, wb: Array, open: bool) -> Array:
	var rests: Dictionary = geo["rests"]
	var ta := _carry_early(seed, rests[String(pair_of(geo)[0])], wa[0], BLOCK_COME, HANDS_APART, Vector3(0.0, 0.05, 0.0))
	var tb := _carry_late(seed + 2, rests[String(pair_of(geo)[1])], wb[0], BLOCK_COME, HANDS_APART, Vector3(0.0, 0.03, 0.0))
	var work := Vector2i(ta.size(), ta.size() + wa.size())
	ta.append_array(wa)
	tb.append_array(wb)
	if not open:
		tb.append_array(_carry_early(seed + 3, wb[wb.size() - 1], rests[String(pair_of(geo)[1])], BLOCK_GO, HANDS_APART,
			Vector3(0.0, 0.03, 0.0), false))
		ta.append_array(_carry_late(seed + 1, wa[wa.size() - 1], rests[String(pair_of(geo)[0])], BLOCK_GO, HANDS_APART,
			Vector3(0.0, 0.05, 0.0), false))
	return [_kept_off(ta, tb, _block_box(geo), work), tb]


## Track [param ta] kept [constant BLOCK_CLEAR] off [param tb] (both blocks, box [param box]) outside the samples [param work]
## (where they meet by design), pushed up - over it ([KeepOut]); [param ta] as it is where they never come near.
static func _kept_off(ta: Array, tb: Array, box: AABB, work: Vector2i) -> Array:
	var n := int(float(ta.size() - 1) / Gesture.RATE * KEEP_RATE) + 1
	var at := func(track: Array, i: int) -> Transform3D:
		return track[clampi(int(round(float(i) / KEEP_RATE * Gesture.RATE)), 0, track.size() - 1)]
	var need := func(i: int, p: Vector3) -> Vector3:
		var j := int(round(float(i) / KEEP_RATE * Gesture.RATE))
		if j >= work.x and j < work.y:
			return Vector3.ZERO
		return KeepOut.box_box((at.call(ta, i) as Transform3D).translated(p), box, at.call(tb, i), box, Vector3.UP, BLOCK_CLEAR)
	var push := KeepOut.track(n, KEEP_RATE, need, 0.2, PUSH_SPEED)
	if not KeepOut.moves(push):
		return ta
	for j in ta.size():
		ta[j] = (ta[j] as Transform3D).translated(KeepOut.at(push, KEEP_RATE, float(j) / Gesture.RATE))
	return ta


## Block [param a] coming down onto [param b] from [param lift] meters off it as a hand brings it, never quite level: tipped, the
## edge of its underside at [param edge] (radians round its middle, [method _edge_at]) lowest - that edge touches once it is
## within [constant LAND_EDGE] of [param b], and the rest settles flat as the last of the lift goes. [param box] the block's.
static func _landing(a: Transform3D, b: Transform3D, lift: float, edge: float, box: AABB) -> Transform3D:
	if lift <= 0.0:
		return a
	var up := b.basis.y.normalized()
	var low := maxf(lift - LAND_EDGE, 0.0)
	var a1 := Transform3D(a.basis, a.origin + up * low)
	# the low edge's point on its underside, and the line it tips about there
	var r := Vector3(cos(edge) * box.size.x * 0.5, 0.0, sin(edge) * box.size.z * 0.5)
	if r.length() < 1e-5:
		return a1
	var under := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var pivot := a1 * (under + r)
	var axis := (a1.basis * Vector3(-r.z, 0.0, r.x)).normalized()
	var across := 2.0 * r.length()
	var tip := atan((lift - low) / maxf(across, 1e-4))
	var turn := Basis(axis, tip)
	# (tipped the way that lifts the far side)
	if (turn * (a1.basis * -r)).dot(up) < (a1.basis * -r).dot(up):
		turn = Basis(axis, -tip)
	return Transform3D(turn, pivot - turn * pivot) * a1


## How a held block [param b] is moved at time [param t] by the blows [param hits] (each `{t, speed}`) it has taken: each pressing
## it the way it was struck ([constant BUMP_DEPTH] a meter a second of the blow) and springing back, dying away ([constant
## BUMP_HZ], [constant BUMP_DIES]), tipping it a little about its length - the identity where none is still felt.
static func _bump_at(hits: Array, t: float, b: Transform3D) -> Transform3D:
	var give := 0.0
	for h in hits:
		var since := t - float((h as Dictionary)["t"])
		if since >= 0.0 and since < BUMP_DIES * 6.0:
			give += float((h as Dictionary)["speed"]) * BUMP_DEPTH * exp(-since / BUMP_DIES) * sin(TAU * BUMP_HZ * since)
	if absf(give) < 1e-6:
		return Transform3D.IDENTITY
	var down := -b.basis.y.normalized()
	var length := b.basis.x.normalized()
	var tip := Basis(length, give * BUMP_TIP)
	return Transform3D(Basis.IDENTITY, b.origin + down * give) * Transform3D(tip, Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, -b.origin)


## Which edge of a block coming down leads at time [param t] of an act with [param seed]: an angle round its underside, turning
## slowly from one landing to the next.
static func _edge_at(seed: int, t: float) -> float:
	return TAU * float(absi(hash([seed, "edge"])) % 1000) / 1000.0 + 2.2 * Gesture.wave(seed + 11, t, 5.0, 2.0)


## A thing carried from [param from] to [param to] over [param secs] as a hand carries it: minimum-jerk along a path bowed by
## [param bow], turned on the way. A list of transforms, [constant Gesture.RATE] a second.
static func _carry(seed: int, from: Transform3D, to: Transform3D, secs: float, bow: Vector3, arriving := true) -> Array:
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


## [method _carry] beginning [param late] seconds in, standing at [param from] till then - the second hand coming after the first.
static func _carry_late(seed: int, from: Transform3D, to: Transform3D, secs: float, late: float, bow: Vector3,
	arriving := true) -> Array:
	var out: Array = []
	for i in int(late * Gesture.RATE):
		out.append(from)
	out.append_array(_carry(seed, from, to, secs - late, bow, arriving))
	return out


## [method _carry] done [param early] seconds before [param secs] are up, standing at [param to] after - the first hand going
## before the second.
static func _carry_early(seed: int, from: Transform3D, to: Transform3D, secs: float, early: float, bow: Vector3,
	arriving := true) -> Array:
	var out := _carry(seed, from, to, secs - early, bow, arriving)
	for i in int(early * Gesture.RATE):
		out.append(to)
	return out


## A basis whose y is [param y], turned as little as it can be from [param up_hint] round it.
static func _basis_y(y: Vector3, up_hint: Vector3) -> Basis:
	var yy := y.normalized()
	var x := up_hint.cross(yy)
	if x.length() < 0.1:
		x = Vector3.RIGHT.cross(yy)
	x = x.normalized()
	var z := x.cross(yy).normalized()
	return Basis(x, yy, z)


## A path's way of going, a sample each: its direction times [param size] while it touches ([param on]): which way the fur is
## laid over, and which way a handle trails.
static func _sweeps(p: PackedVector3Array, on: PackedFloat32Array, size: float) -> PackedVector3Array:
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
static func _eased(p: PackedVector3Array, secs: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(p.size())
	var k := 1.0 - exp(-1.0 / (Gesture.RATE * maxf(secs, 0.001)))
	var v := p[0] if not p.is_empty() else Vector3.ZERO
	for i in p.size():
		v = v.lerp(p[i], k)
		out[i] = v
	return out


## A tap's shake: each hit sets the thing swaying ([param row]: Hz, settling s, radians at 1 m/s), summed - [param n] samples.
static func _shake(hits: Array, n: int, row: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / Gesture.RATE
		var a := 0.0
		for h in hits:
			var since := t - float(h["t"])
			if since > 0.0 and since < float(row[1]) * 6.0:
				a += float(h["speed"]) * float(row[2]) * exp(-since / float(row[1])) * sin(TAU * float(row[0]) * since)
		out[i] = a
	return out


## A table of points as contact.py's lanes, in the listener's frame already: x, y, z, speed and force, a sample each.
static func _lanes(here: PackedVector3Array, speed: PackedFloat32Array, force: PackedFloat32Array) -> Dictionary:
	var x := PackedFloat32Array()
	var y := PackedFloat32Array()
	var z := PackedFloat32Array()
	for p in here:
		x.append(p.x)
		y.append(p.y)
		z.append(p.z)
	return {"x": x, "y": y, "z": z, "speed": speed, "force": force}


## [param p] begun [param k] samples late (its first held before it): a lane laid where its work begins in the act.
static func _shift(p: PackedVector3Array, k: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	if p.is_empty():
		return out
	out.resize(k)
	out.fill(p[0])
	out.append_array(p)
	return out


static func _shift_f(p: PackedFloat32Array, k: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(k)
	out.append_array(p)
	return out
