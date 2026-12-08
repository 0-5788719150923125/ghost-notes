extends WorkMember
class_name HandsWork

## HandsWork - what hands nobody sees hold, a member of the one act engine's work ([Work], [WorkMember]): the work poses each
## thing the hands keep by law `hand` (one track a thing, the whole show long, [method HandsPart.work_acts]) from the hands' acts
## as they stand ([method took]: each act's motion as the work made it ([method made]), where it begins and ends, the set's rests
## and sizes) -
## handed from act to act, brought from wherever the act before left it, held swaying while the next waits, carried back
## ([method Work.held_at]: the latest act that has it winning; the hands' way of handing things on, [method handing]), pushed
## clear as was worked out ahead ([method cleared], [method push_of]), as big as it is drawn at rest; where no act has it, where
## it rests. Each kept thing is marked held or not as the work's frame begins, and the surfaces the acts touch are drawn there by
## their layers, members of the work beside it ([method layers], [HandLayer]: the windscreen's fur pressed where the fingertips
## are, each rig a stroke or a tap sways swayed, the brush's hairs bent), each from the holds at that moment ([method hold_at]).
##
## AN ACT'S MOTION IS MADE BY THE WORK ([method made], [method Work.motion]) on a worker, as its sound is: its verb's law
## ([VerbLaws]) laid by the layer of the kind of thing it is done to ([method HandLayer.surface_of]), each thing it moves a
## recorded track.
##
## ONE TRACK A THING, SEEN AND HEARD: the push that keeps a group clear is worked out once, ahead, on a worker ([method
## stretches], [method cleared]: one push a group as a [ThingTrack]); the pose looks it up ([method push_of]) and every contact
## lane and hit of an act holding that group is moved by the same lookup at the show time it sounds ([method heard]) - so a knock
## pushed clear of the eye is heard where it is drawn. A window's key is the hash of what it is made from, so a window the push
## moves otherwise is made again and one it leaves as it was is not. ONE THING TOUCHING IS ONE SOUND, whichever act or hand has
## it: an act is silent once another takes what it holds, and heard along the carry where it takes it still touching, as far as
## the carry lifts it ([method handed_over]).
##
## THE TAKE IS PLANNED ONE WAY for the card and the scene ([method of_take], [method made_of]): the acts a script and its Format
## block give ([method acts_of]), where each begins and ends on the voice's words ([method WordsPart.placed]), how long one that
## goes on is made ([method horizon]), so a sound the card made is the one the scene plays, and an export hears what was made.
## Pure: the same script, block, words, bookend, set and head give the same plan.
##
## Test: tests/studio/studio_track_check.gd.

## How far past the show an act that goes on is made before it is made longer (s), and in what steps.
const HORIZON_SPARE := 20.0
const HORIZON_STEP := 30.0
## How long a thing the hands bring takes to come and to go back (s: unhurried, as ASMR is), how high one carried back or handed
## on lifts at the middle of the way (m, [method Work.carried]), and an act's sound's tail after it (s).
const COME := 2.2
const GO := 2.2
const CARRY_LIFT := 0.04
const TAIL := 1.2
## How long a thing waiting for the next act to take it comes into its hand's sway (s); and a pair handed from act to act by two
## hands: how long after the first the second comes (s), and how high each lifts on the way (m: the one on top, the one under it).
const WAIT_EASE := 0.6
## A thing handed on still touching: how high the carry lifts it before it is heard touching no more (m: its sound eased away as
## it rises, [method handed_over]).
const HANDOFF_TOUCH := 0.02
const HANDOFF_LAG := 0.4
const HANDOFF_LIFT := Vector2(0.07, 0.02)
## What keeps the held things clear ([ThingTrack], [KeepOut]), worked out this many times a second: the blocks' nearest surface
## this far from the eye (m), looked for this far either side (s), so they ease aside before the head comes and back after; pushed
## out in front, toward the camera and a little down ([constant FRONT]), never round behind the head or swung about it; how little
## of the way from the eye that is taken to win (a cosine), the most it moves them (m) and how fast the push rises and falls
## (m/s); how far outside the windscreen's fur they stay, and over the ground (m: the floor, [Resting]). Both blocks by one push:
## one held on the other stays on it.
const CLEAR_RATE := 30.0
const EYE_CLEAR := 0.24
## A tool working a surface (the brush) is turned about its tip instead ([method ThingTrack.swung_from]): its length kept this far
## from the eye (m), turned at most this far (radians).
const TOOL_EYE_CLEAR := 0.18
const TOOL_TURN_MOST := 1.3
## A piece held up to show is kept this far from the eye (m): near enough to see well; and this far from a tool a hand works with
## meanwhile, at each of these shares of the tool's length from its handle's end to its tip, anywhere nothing holds the tool
## standing this far off.
const HELD_EYE_CLEAR := 0.17
const TOOL_CLEAR := 0.05
const TOOL_POINTS: Array[float] = [0.0, 0.5, 1.0]
const FAR := Vector3(0.0, -100.0, 0.0)
const CLEAR_AHEAD := 0.75
const FRONT := Vector3(0.0, -0.35, -0.94)
const FRONT_LEAST := 0.35
const PUSH_MOST := 0.25
const PUSH_SPEED := 0.1
const FUR_CLEAR := 0.01
const GROUND_CLEAR := 0.003

# the hands' acts as they stand ([method took]): each act's motion, its place, the acts, where each takes each thing up from, what
# keeps the held things clear, and the set
var _made: Array = []
var _t0 := PackedFloat32Array()
var _t1 := PackedFloat32Array()
var _acts: Array = []
var _from := {}
var _clear: Array = []
var _stood: Dictionary = {}
var _v := 0                             # how many times they have been taken
# what the hands hold at one moment ([method hold_at]), of which taking and when
var _held := {}
var _held_v := -1
var _held_t := NAN
var _holding := {}                      # ...what the acts hold then, and the act holding the brush (-1 none)
var _brushing := -1
# what a frame reads, typed, made again as what it is made from changes ([method took]): the set, each act, and each stretch kept
# clear
var _set := SetView.new()
var _act_views: Array[ActView] = []
var _clear_views: Array[ClearView] = []
# the layers of what the acts touch, members of the work that draw each frame ([method layers])
var _brush := BrushTool.new()
var _body := BodySurface.new()
var _fur := FurSurface.new()
var _pair := PairSurface.new()
var _piece := HeldPiece.new()
var _by := {}                           # thing -> the act holding it at [member _held_t] ([method holding_act])


func _init() -> void:
	for layer: Variant in layers():
		(layer as HandLayer).hands_work = self


func work_laws() -> PackedStringArray:
	return PackedStringArray(["hand"])


## The layers of what the acts touch, each a member of the work beside this one that draws its thing in the work's frame
## ([HandLayer]): the brush, a body, the windscreen, the pair.
func layers() -> Array:
	return [_brush, _body, _fur, _pair, _piece]


## The hands' acts as they stand: each act's motion [param made] (null until made), its place [param t0] - [param t1] (show
## time, INF unknown), the acts [param acts], where each act takes each thing up from [param from] (kept by the caller until the
## acts move, [method Work.thing_in]), what keeps the held things clear [param clear] ([method cleared]) and the set [param stood]
## (`rigs`, `geo`).
func took(made: Array, t0: PackedFloat32Array, t1: PackedFloat32Array, acts: Array, from: Dictionary, clear: Array,
	stood: Dictionary) -> void:
	if not is_same(stood, _set.stood):
		_set = SetView.of(stood)
	if not is_same(clear, _clear) or _clear_views.size() != clear.size():
		_clear_views = []
		for c: Variant in clear:
			_clear_views.append(ClearView.of(c))
	_act_views.resize(mini(made.size(), acts.size()))
	for i in _act_views.size():
		var v := _act_views[i]
		if made[i] != null and (v == null or not is_same(v.m, made[i]) or not is_same(v.a, acts[i])):
			_act_views[i] = ActView.of(made[i], acts[i])
	_made = made
	_t0 = t0
	_t1 = t1
	_acts = acts
	_from = from
	_clear = clear
	_stood = stood
	_v += 1


## Law `hand`: thing `thing` where the hands have it at show time [param T] ([method hold_at]), [param from] where the set has
## none.
func work_pose(e: Dictionary, _tau: float, _d: float, T: float, from: Transform3D, _x0: Transform3D,
	_q0: Vector3) -> Transform3D:
	return (hold_at(T)["posed"] as Dictionary).get((e["track"] as ActTrack).thing, from)


## The hands' world as the acts' motions and places stand, as [method Work.thing_in] reads it.
func scene() -> Dictionary:
	var geo: Dictionary = _stood.get("geo", {})
	return Work.handed(_made, _t0, _t1, _acts, geo.get("rests", {}), handing(geo), _from)


## The hands' world as the set read for a frame has it ([method scene]).
func _scene_now() -> Dictionary:
	return Work.handed(_made, _t0, _t1, _acts, _set.rests, _set.handing, _from)


## Everything the hands hold at show time [param t]: `{posed, held, touches, shake, brushing}` - each kept thing where its act (or
## its rest) has it: the act's motion as it was made, handed on and swaying ([method Work.held_at]), pushed clear as was worked
## out ahead ([method push_of]), at its size; each hand on the windscreen (`{track, u, fade}`, null for none); how far each rig a
## stroke or a tap sways is swayed; and the act holding the brush now (-1 none). Worked out once a moment a taking: what the work
## poses and every layer draws from.
func hold_at(t: float) -> Dictionary:
	if _held_v == _v and _held_t == t:
		return _held
	_held_v = _v
	_held_t = t
	_held = {"posed": {}, "touches": [null, null], "shake": {}, "brushing": -1}
	_holding = {}
	_by = {}
	_brushing = -1
	_shake = {}
	touch_track = [null, null]
	if _stood.is_empty():
		return _held
	var set := _set
	var rigs := set.rigs
	var touches := [null, null]
	var shake := {}
	for role: Variant in _body.bases(_stood, set.things):
		shake[role] = 0.0
	var sc := _scene_now()
	var by := {}
	var posed := Work.held_by(sc, t, by)
	_by = by
	var brushing := int(by.get(set.tool, -1))
	for i in mini(_made.size(), _t0.size()):
		if not Work.act_reaches(sc, i, t):
			continue
		var a := _act_views[i]
		var u := t - _t0[i]
		var end := _t1[i]
		var whole := a.timed and end >= _t0[i] + a.secs - 0.05
		# where it ends the hand lifts and what it brought is carried back - unless the act, made whole, does that itself
		var lifted := 0.0 if end == INF else clampf((t - end) / ContactSounds.RELEASE, 0.0, 1.0)
		var held_u := u if (whole or end == INF) else minf(u, end - _t0[i])
		var slot := a.slot
		for tc: Variant in a.touches:
			if slot < 2:
				touches[slot] = {"track": tc, "u": minf(held_u, a.secs), "fade": 1.0 - lifted}
				touch_track[slot] = tc
				touch_u[slot] = minf(held_u, a.secs)
				touch_fade[slot] = 1.0 - lifted
			slot += 1
		for j in a.shake_keys.size():
			var k: Variant = a.shake_keys[j]
			shake[k] = float(shake.get(k, 0.0)) + Gesture.at(a.shake_tracks[j], minf(held_u, a.secs)) * (1.0 - lifted)
	# what is held as clear as was worked out ahead for it ([method keep_clear]): pushed, and a tool turned about its tip
	for k: Variant in posed:
		var clear := _push_now(String(k), t)
		if not clear.is_zero_approx():
			posed[k] = (posed[k] as Transform3D).translated(clear)
		var track := _track_now(String(k), t)
		if track != null and not track.swing.is_empty():
			posed[k] = track.swung(posed[k], t)
	var out := {}
	for j in set.kept.size():
		var k: Variant = set.kept[j]
		if not rigs.has(k):
			continue
		# (held, as big as it is drawn at rest: a track carries no size; laid out of shot, it lies still)
		if posed.has(k):
			var xf: Transform3D = posed[k]
			var s := set.scales[j]
			out[k] = Transform3D(xf.basis.scaled(Vector3(s, s, s)), xf.origin) if not is_equal_approx(s, 1.0) else xf
		else:
			out[k] = set.rests.get(k, Transform3D())
	_held = {"posed": out, "held": posed, "touches": touches, "shake": shake, "brushing": brushing}
	_holding = posed
	_brushing = brushing
	_shake = shake
	return _held


## Each hand on the windscreen as [method hold_at] last had it (its `touches`), typed: its track (`{at, depth, push}`, null for
## none), how far into it and how much of its press is left.
var touch_track: Array = [null, null]
var touch_u := PackedFloat64Array([0.0, 0.0])
var touch_fade := PackedFloat64Array([0.0, 0.0])


## The act holding thing [param k] at show time [param t] (-1 none, [method hold_at]).
func holding_act(k: String, t: float) -> int:
	hold_at(t)
	return int(_by.get(k, -1))


## The act holding the brush at show time [param t] (-1 none, [method hold_at]).
func brushing_at(t: float) -> int:
	hold_at(t)
	return _brushing


## How far each rig a stroke or a tap sways is swayed at show time [param t]: `{role: radians}` ([method hold_at]'s `shake`).
func shake_at(t: float) -> Dictionary:
	hold_at(t)
	return _shake


var _shake := {}


## How far thing [param k] is pushed clear at show time [param t] ([method push_of] on the stretches as they stand).
func _push_now(k: String, t: float) -> Vector3:
	for c in _clear_views:
		if t >= c.from and t <= c.to and c.roles.has(k):
			return c.track.push_at(t)
	return Vector3.ZERO


## The track that keeps thing [param k] clear at show time [param t], null where none does.
func _track_now(k: String, t: float) -> ThingTrack:
	for c in _clear_views:
		if t >= c.from and t <= c.to and c.roles.has(k):
			return c.track
	return null


## The set the acts stand on (`rigs`, `geo`; {} before one stands), as the layers draw on it.
func set_of() -> Dictionary:
	return _stood


## The set as a frame reads it ([SetView]).
func set_view() -> SetView:
	return _set


## Act [param i]'s motion (null for none), its start and its end (show time, INF for none).
func act_made(i: int) -> Variant:
	return _made[i] if i >= 0 and i < mini(_made.size(), mini(_t0.size(), _t1.size())) else null


func act_t0(i: int) -> float:
	return _t0[i] if i >= 0 and i < mini(_made.size(), mini(_t0.size(), _t1.size())) else INF


func act_t1(i: int) -> float:
	return _t1[i] if i >= 0 and i < mini(_made.size(), mini(_t0.size(), _t1.size())) else INF


## As the work's frame begins at show time [param t] (before its things are posed, [param solver] false): each kept thing
## marked held or not, as the hands have it then.
func work_tick(t: float, solver: bool) -> void:
	if solver or _stood.is_empty():
		return
	var rigs := _set.rigs
	hold_at(t)
	var held := _holding
	for k: Variant in _set.kept:
		if rigs.has(k):
			(rigs[k] as PropRig).held = held.has(k)


# --- an act's motion, made by the work ---------------------------------------------------------------------------------

## Act [param act_in] ([ActMarks]'s: verb, thing, side, secs, pace, press, pattern, tool, seed) made into its motion and its
## sound's lanes by the work ([method Work.motion]), with the set's [param geo] ([method HandsPart.measure]): where each thing
## it moves is ([constant Gesture.RATE] a second, a recorded track), where the windscreen is pressed (`touches`), how the camera
## and the microphone shake from a tap, and the CONTACT LANES its sound is made from (`sound`, hosts/music/contact.py's spec) -
## for each contact where it is round the microphone, how fast it slides and how hard it presses, and each hit with its speed.
## The same motion is seen and heard. Its verb's law ([VerbLaws]) is laid by the layer of the kind of thing it is done to
## ([method HandLayer.surface_of]), by the verb's own way where its row names one (`lays`), else the layer's `on`. An act with its
## seconds (`timed`, the default where it does not say) is made whole, brought, worked and put back; one that goes on until
## something ends it is made [param horizon] seconds long and OPEN - a pure function of its own time, the same wherever two
## lengths of it overlap, with nothing drawn at its end (whatever ends it lifts the hand and puts the thing back). The listener
## is a head at the capsule, turned as the viewer is (x to the viewer's right, y up, z toward the viewer). A worker's.
static func made(act_in: Dictionary, geo: Dictionary, horizon := -1.0) -> Dictionary:
	var act := act_in.duplicate()
	var verb := String(act.get("verb", "rub"))
	var thing := String(act.get("thing", ""))
	if thing.is_empty():
		thing = HandLayer.own_thing(geo, verb)
	var open := not bool(act.get("timed", true)) and horizon > 0.0
	act["_open"] = open
	var secs := horizon if open else maxf(float(act.get("secs", VerbLaws.VERBS[verb]["secs"])), 0.5)
	# (a pair brought up comes and goes in both hands, one after the other)
	var blocks := holds_pair(act, geo)
	var row: Dictionary = VerbLaws.VERBS[verb]
	var kind := HandLayer.kind_of(geo, thing)
	var lays := String(row.get("lays", ""))
	if lays.is_empty() or (row.get("not_on", []) as Array).has(kind):
		lays = "on"
	var m := Work.motion(act, verb, thing, secs, open, PairSurface.COME if blocks else COME, PairSurface.GO if blocks else GO,
		TAIL, HandLayer.surface_of(kind), lays, geo)
	# (its sound made with the knobs its words set, [ActTune], over its classes', [SoundClasses]: heard by its verb and thing)
	var tune: Dictionary = act.get("tune", {})
	if not tune.is_empty() and m.get("sound") is Dictionary:
		(m["sound"] as Dictionary)["tune"] = tune.duplicate(true)
	m["verb"] = verb
	m["thing"] = thing
	return m


## The acts [param acts] made into motion on the set [param geo] ([method made]): an act that goes on made [param
## horizons]`[i]` seconds long (at least a window, [ContactSounds]), else its own default. Pure; a worker's - for the card and the
## scene alike.
static func motions(acts: Array, geo: Dictionary, horizons := {}) -> Array:
	var out: Array = []
	for a: Variant in acts:
		var i := int((a as Dictionary).get("i", out.size()))
		# (an act that goes on is made at least a window long: a shorter one would have no window to sound in)
		out.append(made(a, geo, maxf(float(horizons.get(i, ContactSounds.OPEN_LEAST)),
			ContactSounds.WINDOW + ContactSounds.OVERLAP + 0.5)))
	return out


## Whether [param act] has a pair brought up: done to it, or a knock or a scrape between its two.
static func holds_pair(act: Dictionary, geo: Dictionary) -> bool:
	return HandLayer.kind_of(geo, String(act.get("thing", ""))) == "pair" or String(act.get("verb", "")) in ["knock", "scrape"]


# --- the take planned, for the card and the scene alike ----------------------------------------------------------------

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
	for a: Variant in acts:
		var i := int((a as Dictionary)["i"])
		if not bool((a as Dictionary)["timed"]):
			# (one the take does not place yet made as long as a steady voice would take to reach where it ends)
			horizons[i] = horizon(t0[i], t1[i], 0.0) if t0[i] < INF else maxf(horizon(INF, INF, 0.0),
				ceilf((float(lengths.get(i, 0.0)) + HORIZON_SPARE) / HORIZON_STEP) * HORIZON_STEP)
	return {"acts": acts, "t0": t0, "t1": t1, "horizons": horizons}


## The take's plan [param plan] ([method of_take]) made into motion and sound on set [param geo], the head performed as [param
## head] ([method HeadPart.head_of]), as the card makes it and the scene plays it: `{made, keys, starts, specs, classes}` - each
## act's motion ([method motions]) and its sound's windows, class by class ([method SoundClasses.keyed], [param classes] as
## [method SoundClasses.resolve] gives them), made from it as it is heard ([method heard]), where the push that keeps what it
## holds clear ([method cleared]) moves it. A worker's.
static func made_of(plan: Dictionary, geo: Dictionary, head: Dictionary, classes := {}) -> Dictionary:
	var acts: Array = plan["acts"]
	var t0: PackedFloat32Array = plan["t0"]
	var made := motions(acts, geo, plan.get("horizons", {}))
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
	var of: Array = []
	var specs := {}
	for j in acts.size():
		var i := int((acts[j] as Dictionary)["i"])
		var m: Dictionary = made[j]
		var w := SoundClasses.keyed(heard(m, t0[i] if i < t0.size() else INF, clear, geo, s, i), bool(m.get("open", false)),
			String(m["verb"]), String(m["thing"]), classes)
		keys.append(w["keys"])
		starts.append(w["starts"])
		of.append(w["classes"])
		specs.merge(w["specs"], true)
	return {"made": made, "keys": keys, "starts": starts, "specs": specs, "classes": of}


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
	return {"come": COME, "go": GO, "lift": CARRY_LIFT, "wait_ease": WAIT_EASE, "lag": HANDOFF_LAG,
		"pair_lift": HANDOFF_LIFT, "pair": HandLayer.pair_of(geo), "pair_box": PairSurface.box(geo),
			"drift": BrushTool.DRIFT,
		"held_drift": PairSurface.HELD_DRIFT, "held_turn": PairSurface.HELD_TURN}


# --- keeping the held things clear -------------------------------------------------------------------------------------

## The stretches of show time a hand holds each group the set keeps clear in ([method kept_of], set [param geo]), as motions
## [param made] placed at [param t0] - [param t1] stand: each `{group, from, to, acts, is, sig}` - `is` the acts in it, `sig` what
## it is of (the group, each act in it, where it begins and ends, how long its motion is made, and the head [param head]), so a
## stretch worked out before is kept while that holds.
static func stretches(made: Array, t0: PackedFloat32Array, t1: PackedFloat32Array, head: Dictionary, geo: Dictionary) -> Array:
	var all: Array = []
	var kept := kept_of(geo)
	for group: Variant in kept:
		var spans: Array = []
		for i in mini(made.size(), t0.size()):
			if t0[i] == INF or made[i] == null:
				continue
			var m: Dictionary = made[i]
			if not (kept[group] as Array).any(func(k: String) -> bool: return (m["tracks"] as Dictionary).has(k)):
				continue
			var secs := float(m["secs"])
			var end := t1[i] if t1[i] < INF else t0[i] + secs
			spans.append({"group": group, "from": t0[i], "to": end + float(m.get("go", GO)) + Work.latest(m, "go_late")
				+ 0.5,
				"acts": ["%d:%.4f:%.4f:%.2f" % [i, t0[i], t1[i], secs]], "is": [i]})
		spans.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["from"]) < float(y["from"]))
		var out: Array = []
		for sp: Variant in spans:
			if not out.is_empty() and float(sp["from"]) <= float((out.back() as Dictionary)["to"]) + 1.0:
				var last: Dictionary = out.back()
				last["to"] = maxf(float(last["to"]), float(sp["to"]))
				(last["acts"] as Array).append_array(sp["acts"])
				(last["is"] as Array).append_array(sp["is"])
			else:
				out.append(sp)
		for sp: Variant in out:
			(sp as Dictionary)["sig"] = "%s|%s|%s" % [group, ",".join(PackedStringArray(sp["acts"])), str(head.hash())]
		all.append_array(out)
	return all


## Each of [param spans] ([method stretches]) of studio [param s] worked out: `{sig, group, from, to, track}` - the group's things
## sampled ([ThingTrack]) and kept clear: the blocks and a piece held up of the eye as [param head] moves it (pushed in front)
## and of the windscreen's fur, the blocks of each other where one lies; the brush's hard parts of the windscreen's fur, and its
## length of the eye by a turn about its tip, the bristles left where they work; and every one over the set's ground. A
## worker's.
static func cleared(s: Dictionary, spans: Array, head: Dictionary) -> Array:
	var geo: Dictionary = s["geo"]
	var rests: Dictionary = geo.get("rests", {})
	var out: Array = []
	for sp: Variant in spans:
		var group := String(sp["group"])
		var from := float(sp["from"])
		var to := float(sp["to"])
		var box: AABB = PairSurface.box(geo) if group == HandLayer.pair_thing(geo) \
			else HeldPiece.box_of(geo, group) if (geo.get("held", {}) as Dictionary).has(group) else geo.get("brush_box", AABB())
		var roles: Array = kept_of(geo).get(group, [])
		var tracks: Array = []
		for k: Variant in roles:
			tracks.append(ThingTrack.sample(func(t: float) -> Variant: return Work.posed_in(s, k, t), from, to, CLEAR_RATE, box,
				rests.get(k, Transform3D())))
		var volumes: Array = []
		var reach := float(geo.get("fur_out", 0.0))
		var eyes := PackedVector3Array()
		eyes.resize((tracks[0] as ThingTrack).size())
		for i in eyes.size():
			eyes[i] = eye_in(head, geo, from + float(i) / CLEAR_RATE)
		var held_up := (geo.get("held", {}) as Dictionary).has(group)
		if held_up:
			volumes.append({"kind": "point", "at": eyes, "clear": HELD_EYE_CLEAR, "way": FRONT, "least": FRONT_LEAST,
				"most": PUSH_MOST, "window": CLEAR_AHEAD, "speed": PUSH_SPEED})
			if geo.get("fur_c") is Vector3:
				volumes.append({"kind": "ball", "at": geo["fur_c"], "r": reach + FUR_CLEAR, "window": CLEAR_AHEAD,
					"speed": PUSH_SPEED})
			# (and of each tool a hand works with meanwhile, along its length: two things held at once never pass through each
			# other)
			for other: Variant in kept_of(geo):
				var tool_tip: Variant = tip_of(geo, String(other))
				if not (tool_tip is Vector3):
					continue
				for share: float in TOOL_POINTS:
					var along := PackedVector3Array()
					along.resize(eyes.size())
					for i in along.size():
						var xf: Variant = Work.posed_in(s, String(other), from + float(i) / CLEAR_RATE)
						along[i] = (xf as Transform3D) * ((tool_tip as Vector3) * share) if xf is Transform3D else FAR
					volumes.append({"kind": "point", "at": along, "clear": TOOL_CLEAR, "way": Vector3.ZERO, "most": PUSH_MOST,
						"window": CLEAR_AHEAD, "speed": PUSH_SPEED})
		if group == HandLayer.pair_thing(geo):
			volumes.append({"kind": "point", "at": eyes, "clear": EYE_CLEAR, "way": FRONT, "least": FRONT_LEAST,
				"most": PUSH_MOST,
				"window": CLEAR_AHEAD, "speed": PUSH_SPEED})
			if geo.get("fur_c") is Vector3:
				volumes.append({"kind": "ball", "at": geo["fur_c"], "r": reach + FUR_CLEAR, "window": CLEAR_AHEAD,
					"speed": PUSH_SPEED})
			volumes.append({"kind": "set_down", "way": Vector3.UP, "clear": PairSurface.BLOCK_CLEAR, "window": 0.3,
				"speed": PUSH_SPEED})
		elif geo.get("fur_c") is Vector3 and box.size.length() > 0.0:
			volumes.append({"kind": "ball", "at": geo["fur_c"], "r": reach + BrushTool.CLEAR,
				"window": BrushTool.WINDOW,
				"speed": BrushTool.SPEED})
		if not (geo.get("ground", []) as Array).is_empty() and box.size.length() > 0.0:
			volumes.append({"kind": "ground", "surfaces": geo["ground"], "clear": GROUND_CLEAR, "window": CLEAR_AHEAD,
				"speed": PUSH_SPEED})
		ThingTrack.kept_out(tracks, volumes)
		var tip: Variant = tip_of(geo, group)
		if tip is Vector3 and not held_up and group != HandLayer.pair_thing(geo):
			(tracks[0] as ThingTrack).swung_from(eyes, tip, TOOL_EYE_CLEAR, TOOL_TURN_MOST, CLEAR_AHEAD,
				{"at": geo["fur_c"], "r": reach} if geo.get("fur_c") is Vector3 else {})
		out.append({"sig": sp["sig"], "group": group, "roles": roles, "from": from, "to": to, "track": tracks[0]})
	return out


## The tip of the tool a hand brings as role [param role], in its own space as a hand holds it (its verb's `_tip_v`, [method
## HandsPart.measure]), null where no tool plays it.
static func tip_of(geo: Dictionary, role: String) -> Variant:
	for v: Variant in (HandLayer.hands_of(geo).get("tools", {}) as Dictionary):
		if HandLayer.tool_role(geo, String(v)) == role and geo.get("%s_tip_v" % String(v)) is Vector3:
			return geo["%s_tip_v" % String(v)]
	return null


## How far thing [param k] is pushed clear at show time [param t] by what [param clear] ([method cleared]) worked out: zero where
## no stretch of it holds it. A lookup - the pose's and the sound's.
static func push_of(clear: Array, k: String, t: float) -> Vector3:
	for c: Variant in clear:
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


## The groups the set's hands keep clear, by name, each its roles: the pair (its two, [method HandLayer.pair_of]) and each tool a
## hand brings ([method HandLayer.tool_role]).
static func kept_of(geo: Dictionary) -> Dictionary:
	var out := {}
	var pair := HandLayer.pair_thing(geo)
	if not pair.is_empty():
		out[pair] = HandLayer.pair_of(geo)
	for v: Variant in (HandLayer.hands_of(geo).get("tools", {}) as Dictionary):
		var role := HandLayer.tool_role(geo, String(v))
		out[role] = [role]
	# (a piece brought out, where one stands)
	for k: Variant in (geo.get("held", {}) as Dictionary):
		var role := String(HandLayer.row_of(geo, String(k)).get("role", k))
		out[role] = [role]
	return out


# --- heard where it is drawn ---------------------------------------------------------------------------------------------

## The thing kept clear ([method kept_of], set [param geo]) motion [param m] holds, "" for none: every contact and hit of its
## sound is on it (the brush's tip, the held block's face), so it moves with that thing's push.
static func held_of(m: Variant, geo: Dictionary) -> String:
	if not (m is Dictionary):
		return ""
	var tracks: Dictionary = (m as Dictionary)["tracks"]
	var kept := kept_of(geo)
	for group: Variant in kept:
		for k: Variant in kept[group]:
			if tracks.has(k):
				return String(k)
	return ""


## Act motion [param m] placed at [param t0] (show time) as it is heard: its sound ([method made]'s `sound`) as what it holds is
## handed on in studio [param s] (act [param i], [method handed_over]), with every contact lane's place and every hit's moved by
## the push on what it holds at the show time it sounds ([method push_of] on [param clear], the very lookup the pose lays on it),
## turned into the listener's frame of set [param geo] - so it is heard where it is drawn. The sound as made where nothing hands
## it on or pushes it: the same lanes, the same keys.
static func heard(m: Dictionary, t0: float, clear: Array, geo: Dictionary, s := {}, i := -1) -> Dictionary:
	var k := held_of(m, geo)
	if k.is_empty() or t0 == INF or not (geo.get("listener") is Transform3D):
		return m["sound"]
	var sound := handed_over(m, t0, s, i, k)
	# (only the stretches of what it holds that reach its time and push at all)
	var group := ""
	var kept := kept_of(geo)
	for g: Variant in kept:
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
	for c: Variant in sound.get("contacts", []):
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
	for h: Variant in sound.get("hits", []):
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


## Act [param i]'s sound (motion [param m] placed at [param t0] in studio [param s], holding thing [param k]) as the thing is
## handed on: silent from where a later act takes the thing (the latest act holding a thing poses it, [method Work.held_by]),
## and, while the thing is carried over from where the act before left it still touching the same surface ([method
## Work.thing_in]'s `come`), heard along that carry - its place, its press and its speed eased from the last act's to its own on
## the same curve the pose takes, as far as it still touches as the carry lifts it ([constant HANDOFF_TOUCH]) - so one thing
## touching is one continuous sound whichever hand or act has it, eased away as it is lifted off and back as it lands, never
## heard in the air. The sound as made where neither holds.
static func handed_over(m: Dictionary, t0: float, s: Dictionary, i: int, k: String) -> Dictionary:
	var sound: Dictionary = m["sound"]
	if s.is_empty() or i < 0:
		return sound
	var made: Array = s["made"]
	var t0s: PackedFloat32Array = s["t0"]
	var cut := INF
	for n in range(i + 1, mini(made.size(), t0s.size())):
		if made[n] != null and t0s[n] != INF and ((made[n] as Dictionary)["tracks"] as Dictionary).has(k):
			cut = minf(cut, maxf(t0s[n], t0))
	var from_j := -1
	for j in mini(i, mini(made.size(), t0s.size())):
		if Work.thing_in(s, j, k, t0) != null:
			from_j = j
	if cut == INF and from_j < 0:
		return sound
	var r: Dictionary = s["rules"]
	var come := float(m.get("come", r["come"]))
	var lag := minf(float((m.get("come_late", {}) as Dictionary).get(k, 0.0)), float(r["lag"]))
	var span := maxf(come - Work.latest(m, "come_late"), 0.1)
	var lr := float(sound.get("lane_rate", Gesture.RATE))
	var prev: Array = ((made[from_j] as Dictionary)["sound"] as Dictionary).get("contacts", []) if from_j >= 0 else []
	var prev_lr := float(((made[from_j] as Dictionary)["sound"] as Dictionary).get("lane_rate", Gesture.RATE)) \
		if from_j >= 0 else lr
	var contacts: Array = []
	for c: Variant in sound.get("contacts", []):
		var lanes: Dictionary = (c as Dictionary)["lanes"]
		var x: PackedFloat32Array = (lanes["x"] as PackedFloat32Array).duplicate()
		var y: PackedFloat32Array = (lanes["y"] as PackedFloat32Array).duplicate()
		var z: PackedFloat32Array = (lanes["z"] as PackedFloat32Array).duplicate()
		var speed: PackedFloat32Array = (lanes["speed"] as PackedFloat32Array).duplicate()
		var force: PackedFloat32Array = (lanes["force"] as PackedFloat32Array).duplicate()
		var n := force.size()
		var stop := n if cut == INF else clampi(int(ceil((cut - t0) * lr)), 0, n)
		# (carried over still touching: the last act's contact on the same surface, as it was where this act takes the thing)
		var pc := {}
		var ip := -1
		for q: Variant in prev:
			if String((q as Dictionary).get("on", "")) != String((c as Dictionary).get("on", "")):
				continue
			var qf: PackedFloat32Array = ((q as Dictionary)["lanes"] as Dictionary)["force"]
			var at := clampi(int((t0 - t0s[from_j]) * prev_lr), 0, qf.size() - 1)
			if not qf.is_empty() and qf[at] > 0.001 and (pc.is_empty() or qf[at] > float(pc["f"])):
				pc = {"lanes": (q as Dictionary)["lanes"], "f": qf[at]}
				ip = at
		if not pc.is_empty() and n > 0:
			var pl: Dictionary = pc["lanes"]
			var ic := clampi(int(come * lr), 0, n - 1)
			var a := Vector3((pl["x"] as PackedFloat32Array)[ip], (pl["y"] as PackedFloat32Array)[ip],
				(pl["z"] as PackedFloat32Array)[ip])
			var b := Vector3(x[ic], y[ic], z[ic])
			# (pressed as the last act left it, eased to its own stroke's press where it lands - and only as far as it still
			# touches: the carry lifts it as the pose does, and the sound eases away as it rises and back as it comes down)
			var fa := float(pc["f"])
			var fb := force[ic]
			var va := (pl["speed"] as PackedFloat32Array)[ip]
			var vb := speed[ic]
			var lift := float(r["lift"])
			var last := a
			for j in mini(ic, stop):
				var e := Hands.smooth(clampf((float(j) / lr - lag) / span, 0.0, 1.0))
				var p := a.lerp(b, e)
				x[j] = p.x
				y[j] = p.y
				z[j] = p.z
				force[j] = lerpf(fa, fb, e) * (1.0 - smoothstep(0.0, HANDOFF_TOUCH, lift * sin(PI * e)))
				speed[j] = maxf(lerpf(va, vb, e), (p - last).length() * lr if j > 0 else 0.0)
				last = p
		for j in range(stop, n):
			force[j] = 0.0
		var cc := (c as Dictionary).duplicate()
		var ll := lanes.duplicate()
		ll["x"] = x
		ll["y"] = y
		ll["z"] = z
		ll["speed"] = speed
		ll["force"] = force
		cc["lanes"] = ll
		contacts.append(cc)
	var out := sound.duplicate()
	out["contacts"] = contacts
	out["hits"] = (sound.get("hits", []) as Array).filter(func(h: Dictionary) -> bool: return t0 + float(h["t"]) < cut)
	return out


## Each of acts [param which] (their own numbers) of studio [param s] as it is heard ([method heard] with [param clear]), class by
## class ([param classes], [method SoundClasses.resolve]): `{i: {keys, starts, specs, classes}}` ([method SoundClasses.keyed]).
## A worker's.
static func heard_all(s: Dictionary, which: Array, clear: Array, classes := {}) -> Dictionary:
	var out := {}
	var made: Array = s["made"]
	var t0: PackedFloat32Array = s["t0"]
	for i: Variant in which:
		var m: Dictionary = made[int(i)]
		out[int(i)] = SoundClasses.keyed(heard(m, t0[int(i)], clear, s["geo"], s, int(i)), bool(m.get("open", false)),
			String(m["verb"]),
			String(m["thing"]), classes)
	return out


# --- what a frame reads, typed ------------------------------------------------------------------------------------------

## The set the acts stand on as a frame reads it: its rigs and measures, the things the hands work, where each kept thing rests,
## the brush's role, how things are handed on ([method handing]), and each kept thing ([method kept_of]) with its size at rest.
class SetView:
	var stood := {}
	var rigs := {}
	var geo := {}
	var things := {}
	var rests := {}
	var tool := ""
	var handing := {}
	var kept: Array = []
	var scales := PackedFloat64Array()

	static func of(s: Dictionary) -> SetView:
		var v := SetView.new()
		v.stood = s
		if s.is_empty():
			return v
		v.rigs = s["rigs"]
		v.geo = s["geo"]
		v.things = HandLayer.hands_of(v.geo).get("things", {})
		v.rests = v.geo.get("rests", {})
		v.tool = HandLayer.tool_role(v.geo, "brush")
		v.handing = HandsWork.handing(v.geo)
		var sizes: Dictionary = v.geo.get("scales", {})
		for group: Variant in HandsWork.kept_of(v.geo).values():
			for k: Variant in group:
				v.kept.append(k)
				v.scales.append(float(sizes.get(k, 1.0)))
		return v


## An act as a frame reads it: its motion and its row (what it was read from), how long the motion is, whether it is timed, the
## hand's slot (left 0, right 1), where it presses the windscreen and what each rig it sways does.
class ActView:
	var m: Dictionary
	var a: Dictionary
	var secs := 0.0
	var timed := false
	var slot := 1
	var touches: Array = []
	var shake_keys: Array = []
	var shake_tracks: Array = []

	static func of(made: Dictionary, act: Dictionary) -> ActView:
		var v := ActView.new()
		v.m = made
		v.a = act
		v.secs = float(made["secs"])
		v.timed = bool(act["timed"])
		v.slot = 0 if String(act.get("hand", "right")) == "left" else 1
		v.touches = made["touches"]
		var shake: Dictionary = made["shake"]
		for k: Variant in shake:
			v.shake_keys.append(k)
			v.shake_tracks.append(shake[k])
		return v


## A stretch kept clear ([method cleared]): when it holds, the roles it pushes and its push.
class ClearView:
	var from := 0.0
	var to := 0.0
	var roles: Array = []
	var track: ThingTrack

	static func of(c: Dictionary) -> ClearView:
		var v := ClearView.new()
		v.from = float(c["from"])
		v.to = float(c["to"])
		v.roles = c.get("roles", [])
		v.track = c["track"]
		return v
