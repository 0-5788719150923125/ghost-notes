extends RefCounted
class_name ActPlan

## ActPlan - what a format's hands play, worked out ONE way for its card and its scene (next/formats_as_data.md; what the hands
## work is the set's, [HandsPart] in its `geo`): [WorldRows] makes the acts' sounds from the episode's take ([method of_take],
## [method made_of]) and its format's [HandsPart] plays them as the voice is heard, both through these - the acts a script and its
## Format block give ([method acts_of]), where each begins and ends on the voice's words ([method WordsPart.placed]), how long one
## that goes on is made ([method horizon]), the head performed on the words ([method head_of]), where each thing is over show time
## ([method Work.thing_in]: handed from act to act, waiting, carried back), what keeps the held things clear ([method cleared],
## one push a group as a [ThingTrack]) and each act's sound made from where what it holds is drawn ([method heard]). So a sound
## the card made is the one the scene plays, and an export hears what was made.
##
## ONE TRACK A THING, SEEN AND HEARD: the push that keeps a group clear is worked out once, ahead, on a worker; the frame looks it
## up ([method push_of]) and every contact lane and hit of an act holding that group is moved by the same lookup at the show time
## it sounds ([method heard]) - so a knock pushed clear of the eye is heard where it is drawn. A window's key is the hash of what
## it is made from, so a window the push moves otherwise is made again and one it leaves as it was is not.
##
## Pure: the same script, block, words, bookend, set and head give the same plan. Gate: tests/studio/studio_track_check.gd.

## How far past the show an act that goes on is made before it is made longer (s), and in what steps.
const HORIZON_SPARE := 20.0
const HORIZON_STEP := 30.0
## How long a thing waiting for the next act to take it comes into its hand's sway (s); and a pair handed from act to act by two
## hands: how long after the first the second comes (s), and how high each lifts on the way (m: the one on top, the one under it).
const WAIT_EASE := 0.6
const HANDOFF_LAG := 0.4
const HANDOFF_LIFT := Vector2(0.07, 0.02)
## What keeps the held things clear ([ThingTrack], [KeepOut]), worked out this many times a second: the blocks' nearest surface
## this far from the eye (m), looked for this far either side (s), so they ease aside before the head comes and back after; pushed
## out in front, toward the camera and a little down ([constant FRONT]), never round behind the head or swung about it; how little
## of the way from the eye that is taken to win (a cosine), the most it moves them (m) and how fast the push rises and falls
## (m/s); and how far outside the windscreen's fur they stay (m). Both blocks by one push: one held on the other stays on it.
const CLEAR_RATE := 30.0
const EYE_CLEAR := 0.24
const CLEAR_AHEAD := 0.75
const FRONT := Vector3(0.0, -0.35, -0.94)
const FRONT_LEAST := 0.35
const PUSH_MOST := 0.25
const PUSH_SPEED := 0.1
const FUR_CLEAR := 0.01
## The things kept clear, each group by one push (the blocks a hand holds one on the other).


## The acts of [param script] as its Format block's words [param marks] ([method HandsPart.marks_of]) and takes [param takes] have
## them: `{parsed, acts}` ([method ActMarks.parse], [method ActMarks.with_takes]).
static func acts_of(reader: ActMarks, script: String, marks: Dictionary, takes: Dictionary) -> Dictionary:
	var parsed := reader.parse(script, marks)
	return {"parsed": parsed, "acts": ActMarks.with_takes(parsed["acts"], takes)}


## How long an act that goes on is made, begun at [param t0] and ending at [param t1] (INF while unknown) with the show at [param
## now]: to its end where that is known, else well past the show - with [constant HORIZON_SPARE] to spare, in steps of [constant
## HORIZON_STEP], so a longer one made later keeps every window of the shorter.
static func horizon(t0: float, t1: float, now: float) -> float:
	var need := ContactSounds.OPEN_LEAST
	if t1 < INF and t0 < INF:
		need = t1 - t0 + ContactSounds.RELEASE + 1.0
	elif t0 < INF:
		need = maxf(ContactSounds.OPEN_LEAST, now - t0 + ContactSounds.AHEAD * 2.0)
	return ceilf((need + HORIZON_SPARE) / HORIZON_STEP) * HORIZON_STEP


## The plan for a take: script [param script] with its block's [param marks] and [param takes], the voice's [param words] (each
## `{text, t0, t1}`) with the show's [param intro] and [param tail] - `{acts, t0, t1, horizons}`: what [method
## ContactSounds.make_all] makes, as the scene would make it for that take.
static func of_take(reader: ActMarks, script: String, marks: Dictionary, takes: Dictionary, words: Array, intro: float,
	tail: float) -> Dictionary:
	var got := acts_of(reader, script, marks, takes)
	var parsed: Dictionary = got["parsed"]
	var acts: Array = got["acts"]
	var spoken: PackedStringArray = parsed["spoken"]
	var f := ReadingFollower.new()
	f.reset(spoken)
	f.extend(words)
	var p := WordsPart.placed(acts, f, spoken.size(), intro, tail)
	var t0: PackedFloat32Array = p["t0"]
	var t1: PackedFloat32Array = p["t1"]
	var horizons := {}
	var lengths := ActMarks.lengths(parsed)
	for a in acts:
		var i := int((a as Dictionary)["i"])
		if not bool((a as Dictionary)["timed"]):
			# (one the take does not place yet made as long as a steady voice would take to reach where it ends)
			horizons[i] = horizon(t0[i], t1[i], 0.0) if t0[i] < INF else maxf(horizon(INF, INF, 0.0),
				ceilf((float(lengths.get(i, 0.0)) + HORIZON_SPARE) / HORIZON_STEP) * HORIZON_STEP)
	return {"acts": acts, "t0": t0, "t1": t1, "horizons": horizons}


## The take's plan [param plan] ([method of_take]) made into motion and sound on set [param geo], the head performed as [param
## head] ([method head_of]), as the card makes it and the scene plays it: `{made, keys, starts, specs}` - each act's motion
## ([method ContactSounds.motions]) and its sound's windows ([method ContactSounds.keyed]) made from it as it is heard ([method
## heard]), where the push that keeps what it holds clear ([method cleared]) moves it. A worker's.
static func made_of(plan: Dictionary, geo: Dictionary, head: Dictionary) -> Dictionary:
	var acts: Array = plan["acts"]
	var t0: PackedFloat32Array = plan["t0"]
	var made := ContactSounds.motions(acts, geo, plan.get("horizons", {}))
	# (each motion by its act's own number, as the scene keeps them)
	var by_i: Array = []
	by_i.resize(t0.size())
	for j in acts.size():
		var i := int((acts[j] as Dictionary)["i"])
		if i < by_i.size():
			by_i[i] = made[j]
	var s := scene_of(by_i, t0, plan["t1"], acts, geo)
	var clear := cleared(s, stretches(by_i, t0, plan["t1"], head, geo), head)
	var keys: Array = []
	var starts: Array = []
	var specs := {}
	for j in acts.size():
		var i := int((acts[j] as Dictionary)["i"])
		var w := ContactSounds.keyed(heard(made[j], t0[i] if i < t0.size() else INF, clear, geo),
			bool((made[j] as Dictionary).get("open", false)))
		keys.append(w["keys"])
		starts.append(w["starts"])
		specs.merge(w["specs"], true)
	return {"made": made, "keys": keys, "starts": starts, "specs": specs}


## The head performed for script [param source] as [param words] say it, from the show's phrases [param bank] ([HeadMarks],
## [HeadPlan]), as gently as [param feel] says, a move's look aimed at the lens or the flip screen where they are on set [param
## geo]; {} where the show has no phrases (the eye sits in the chair).
static func head_of(source: String, words: Array, bank: Array, geo: Dictionary, feel: Dictionary) -> Dictionary:
	if bank.is_empty():
		return {}
	var targets := {}
	if geo.get("listener") is Transform3D:
		var lis: Transform3D = geo["listener"]
		targets["lens"] = lis.affine_inverse() * (geo["lens"] as Vector3)
		if geo.get("screen_at") is Vector3:
			targets["screen"] = lis.affine_inverse() * (geo["screen_at"] as Vector3)
	return HeadMarks.plan(source, words, bank, targets, feel)


# --- where each thing is -----------------------------------------------------------------------------------------------

## The studio as motions [param made], places [param t0] and [param t1] (show time, a value an act), acts [param acts] and set
## [param geo] stand, as [method Work.thing_in] reads it: a copy a worker may read while the studio goes on (the motions
## themselves are never changed once made, only replaced), with each thing's acts ([method Work.handed]) and the hands' way of
## handing things on ([method handing]).
static func scene_of(made: Array, t0: PackedFloat32Array, t1: PackedFloat32Array, acts: Array, geo: Dictionary) -> Dictionary:
	var s := Work.handed(made.duplicate(), t0.duplicate(), t1.duplicate(), acts, geo.get("rests", {}), handing(geo), {}, true)
	s["geo"] = geo
	return s


## How the set [param geo]'s hands hand things on ([method Work.thing_in]'s rules): how long a thing takes to come and go, how
## high it lifts, how a waiting one comes into its hand's sway and how far it sways, and the pair handed on by two hands (one
## lagging and lifted less) that sways as one about the held one's middle.
static func handing(geo: Dictionary) -> Dictionary:
	return {"come": HandActs.COME, "go": HandActs.GO, "lift": HandActs.CARRY_LIFT, "wait_ease": WAIT_EASE, "lag": HANDOFF_LAG,
		"pair_lift": HANDOFF_LIFT, "pair": HandActs.pair_of(geo), "pair_box": HandActs._block_box(geo),
			"drift": HandActs.BRUSH_DRIFT,
		"held_drift": HandActs.HELD_DRIFT, "held_turn": HandActs.HELD_TURN}


# --- keeping the held things clear -------------------------------------------------------------------------------------

## The stretches of show time a hand holds each group the set keeps clear in ([method kept_of], set [param geo]), as motions
## [param made] placed at [param t0] - [param t1] stand: each `{group, from, to, acts, is, sig}` - `is` the acts in it, `sig` what
## it is of (the group, each act in it, where it begins and ends, how long its motion is made, and the head [param head]), so a
## stretch worked out before is kept while that holds.
static func stretches(made: Array, t0: PackedFloat32Array, t1: PackedFloat32Array, head: Dictionary, geo: Dictionary) -> Array:
	var all: Array = []
	var kept := kept_of(geo)
	for group in kept:
		var spans: Array = []
		for i in mini(made.size(), t0.size()):
			if t0[i] == INF or made[i] == null:
				continue
			var m: Dictionary = made[i]
			if not (kept[group] as Array).any(func(k: String) -> bool: return (m["tracks"] as Dictionary).has(k)):
				continue
			var secs := float(m["secs"])
			var end := t1[i] if t1[i] < INF else t0[i] + secs
			spans.append({"group": group, "from": t0[i], "to": end + float(m.get("go", HandActs.GO)) + Work.latest(m, "go_late")
				+ 0.5,
				"acts": ["%d:%.4f:%.4f:%.2f" % [i, t0[i], t1[i], secs]], "is": [i]})
		spans.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["from"]) < float(y["from"]))
		var out: Array = []
		for sp in spans:
			if not out.is_empty() and float(sp["from"]) <= float((out.back() as Dictionary)["to"]) + 1.0:
				var last: Dictionary = out.back()
				last["to"] = maxf(float(last["to"]), float(sp["to"]))
				(last["acts"] as Array).append_array(sp["acts"])
				(last["is"] as Array).append_array(sp["is"])
			else:
				out.append(sp)
		for sp in out:
			(sp as Dictionary)["sig"] = "%s|%s|%s" % [group, ",".join(PackedStringArray(sp["acts"])), str(head.hash())]
		all.append_array(out)
	return all


## Each of [param spans] ([method stretches]) of studio [param s] worked out: `{sig, group, from, to, track}` - the group's things
## sampled ([ThingTrack]) and kept clear: the blocks of the eye as [param head] moves it, of the windscreen's fur and of each
## other where one lies; the brush's hard parts of the windscreen's fur. A worker's.
static func cleared(s: Dictionary, spans: Array, head: Dictionary) -> Array:
	var geo: Dictionary = s["geo"]
	var rests: Dictionary = geo.get("rests", {})
	var out: Array = []
	for sp in spans:
		var group := String(sp["group"])
		var from := float(sp["from"])
		var to := float(sp["to"])
		var box: AABB = HandActs._block_box(geo) if group == HandActs.pair_thing(geo) else geo.get("brush_box", AABB())
		var roles: Array = kept_of(geo).get(group, [])
		var tracks: Array = []
		for k in roles:
			tracks.append(ThingTrack.sample(func(t: float) -> Variant: return Work.posed_in(s, k, t), from, to, CLEAR_RATE, box,
				rests.get(k, Transform3D())))
		var volumes: Array = []
		var reach := float(geo.get("fur_out", 0.0))
		if group == HandActs.pair_thing(geo):
			var eyes := PackedVector3Array()
			eyes.resize((tracks[0] as ThingTrack).size())
			for i in eyes.size():
				eyes[i] = eye_in(head, geo, from + float(i) / CLEAR_RATE)
			volumes.append({"kind": "point", "at": eyes, "clear": EYE_CLEAR, "way": FRONT, "least": FRONT_LEAST,
				"most": PUSH_MOST,
				"window": CLEAR_AHEAD, "speed": PUSH_SPEED})
			if geo.get("fur_c") is Vector3:
				volumes.append({"kind": "ball", "at": geo["fur_c"], "r": reach + FUR_CLEAR, "window": CLEAR_AHEAD,
					"speed": PUSH_SPEED})
			volumes.append({"kind": "set_down", "way": Vector3.UP, "clear": HandActs.BLOCK_CLEAR, "window": 0.3,
				"speed": PUSH_SPEED})
		elif geo.get("fur_c") is Vector3 and box.size.length() > 0.0:
			volumes.append({"kind": "ball", "at": geo["fur_c"], "r": reach + HandActs.BRUSH_CLEAR,
				"window": HandActs.BRUSH_WINDOW,
				"speed": HandActs.BRUSH_SPEED})
		ThingTrack.kept_out(tracks, volumes)
		out.append({"sig": sp["sig"], "group": group, "roles": roles, "from": from, "to": to, "track": tracks[0]})
	return out


## How far thing [param k] is pushed clear at show time [param t] by what [param clear] ([method cleared]) worked out: zero where
## no stretch of it holds it. A lookup - the frame's and the sound's.
static func push_of(clear: Array, k: String, t: float) -> Vector3:
	for c in clear:
		if t >= float((c as Dictionary)["from"]) and t <= float((c as Dictionary)["to"]) \
			and ((c as Dictionary).get("roles", []) as Array).has(k):
			return ((c as Dictionary)["track"] as ThingTrack).push_at(t)
	return Vector3.ZERO


## Where the eye is at show time [param t] on set [param geo]: the creator's head as [param head] performs it ([HeadPlan]), else
## the chair.
static func eye_in(head: Dictionary, geo: Dictionary, t: float) -> Vector3:
	if head.is_empty() or not (geo.get("listener") is Transform3D):
		return (geo["eye"] as Transform3D).origin
	return (geo["listener"] as Transform3D) * (HeadPlan.pose_at(head, t)["eyes"] as Vector3)


# --- heard where it is drawn ---------------------------------------------------------------------------------------------

## The thing kept clear ([method kept_of], set [param geo]) motion [param m] holds, "" for none: every contact and hit of its
## sound is on it (the brush's tip, the held block's face), so it moves with that thing's push.
static func held_of(m: Variant, geo: Dictionary) -> String:
	if not (m is Dictionary):
		return ""
	var tracks: Dictionary = (m as Dictionary)["tracks"]
	var kept := kept_of(geo)
	for group in kept:
		for k in kept[group]:
			if tracks.has(k):
				return String(k)
	return ""


## Act motion [param m] placed at [param t0] (show time) as it is heard: its sound ([method HandActs.make]'s `sound`) with every
## contact lane's place and every hit's moved by the push on what it holds at the show time it sounds ([method push_of] on [param
## clear], the very lookup the frame lays on it), turned into the listener's frame of set [param geo] - so it is heard where it is
## drawn. The sound as made where nothing pushes it (unplaced, holding nothing kept clear, or never pushed): the same lanes, the
## same keys.
static func heard(m: Dictionary, t0: float, clear: Array, geo: Dictionary) -> Dictionary:
	var sound: Dictionary = m["sound"]
	var k := held_of(m, geo)
	if k.is_empty() or t0 == INF or not (geo.get("listener") is Transform3D):
		return sound
	# (only the stretches of what it holds that reach its time and push at all)
	var group := ""
	var kept := kept_of(geo)
	for g in kept:
		if (kept[g] as Array).has(k):
			group = g
	var span := float(m["secs"]) + float(sound.get("tail", 0.0))
	var near: Array = clear.filter(func(c: Dictionary) -> bool: return String(c["group"]) == group and float(c["from"]) <= t0 + span \
		and float(c["to"]) >= t0 and not ((c["track"] as ThingTrack).push.is_empty()))
	if near.is_empty():
		return sound
	var to_lis := (geo["listener"] as Transform3D).basis.inverse()
	var lr := float(sound.get("lane_rate", Gesture.RATE))
	var moved := false
	var contacts: Array = []
	for c in sound.get("contacts", []):
		var lanes: Dictionary = (c as Dictionary)["lanes"]
		var x: PackedFloat32Array = (lanes["x"] as PackedFloat32Array).duplicate()
		var y: PackedFloat32Array = (lanes["y"] as PackedFloat32Array).duplicate()
		var z: PackedFloat32Array = (lanes["z"] as PackedFloat32Array).duplicate()
		var any := false
		for j in x.size():
			var p := push_of(near, k, t0 + float(j) / lr)
			if p != Vector3.ZERO:
				var v := to_lis * p
				x[j] += v.x
				y[j] += v.y
				z[j] += v.z
				any = true
		if not any:
			contacts.append(c)
			continue
		var cc := (c as Dictionary).duplicate()
		var ll := lanes.duplicate()
		ll["x"] = x
		ll["y"] = y
		ll["z"] = z
		cc["lanes"] = ll
		contacts.append(cc)
		moved = true
	var hits: Array = []
	for h in sound.get("hits", []):
		var p := push_of(near, k, t0 + float((h as Dictionary)["t"]))
		if p == Vector3.ZERO:
			hits.append(h)
			continue
		var v := to_lis * p
		var at: Array = (h as Dictionary)["at"]
		var hh := (h as Dictionary).duplicate()
		hh["at"] = [float(at[0]) + v.x, float(at[1]) + v.y, float(at[2]) + v.z]
		hits.append(hh)
		moved = true
	if not moved:
		return sound
	var out := sound.duplicate()
	out["contacts"] = contacts
	out["hits"] = hits
	return out


## Each of acts [param which] (their own numbers) of studio [param s] as it is heard ([method heard] with [param clear]): `{i:
## {keys, starts, specs}}` ([method ContactSounds.keyed]). A worker's.
static func heard_all(s: Dictionary, which: Array, clear: Array) -> Dictionary:
	var out := {}
	var made: Array = s["made"]
	var t0: PackedFloat32Array = s["t0"]
	for i in which:
		var m: Dictionary = made[int(i)]
		out[int(i)] = ContactSounds.keyed(heard(m, t0[int(i)], clear, s["geo"]), bool(m.get("open", false)))
	return out


## The groups the set's hands keep clear, by name, each its roles: the pair (its two, [method HandActs.pair_of]) and each tool a
## hand brings ([method HandActs.tool_role]).
static func kept_of(geo: Dictionary) -> Dictionary:
	var out := {}
	var pair := HandActs.pair_thing(geo)
	if not pair.is_empty():
		out[pair] = HandActs.pair_of(geo)
	for v in (HandActs.hands_of(geo).get("tools", {}) as Dictionary):
		var role := HandActs.tool_role(geo, String(v))
		out[role] = [role]
	return out
