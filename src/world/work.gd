extends RefCounted
class_name Work

## Work - acts played on things over show time (next/formats_as_data.md): the one engine every format moves its things by, driven
## by data - named for no format and assuming no table. A pure function of show time: a part's turn, a vessel's fill, a thing's
## place are worked out from the time and the schedule, never stepped, so a render, a scrub and a tool's picture agree.
##
## Its laws are [WorkLaws]' closed forms (a formula is [Formula]'s), its curves [Hands]'. What a format has that no other does - a
## table's physics, paint, liquids, sheets and game - is the format's own, answered through the hooks a format's work overrides.
##
## It sits with the set it moves ([Props], [PropRig]); its set is data: things and parts in the set's own space (meters, its
## ground at y = 0). Being lifted out of [CardsWork] slice by slice (next/formats_as_data.md); CardsWork extends it meanwhile.


## An act's length when "under" has nothing to measure yet (seconds): it fills what its beat leaves it once the beat's end is
## known.
const UNDER_GUESS := 12.0
## The channel a hand that works alone keeps busy ([method _hand_alone]): its acts go one after another, whatever they move.
const HAND_ALONE := "hand:alone"

## The set as a format hands it: the node its space is measured from (a thing's place is its transform walked up to here, so a set
## built aside, off the tree, is walked by hand), where a place written in centimeters is measured from (meters, that space), and
## the eye a thing brought to the mouth is held under, with its lens (degrees, the frame's short side).
var set_root: Node3D = null
var set_origin := Vector3.ZERO
var eye := Transform3D.IDENTITY
var eye_fov := 50.0
## The show's seed: each move's own hand is drawn from it with its act's name ([method _fit_acts]).
var seed := 0
## The work's own node, under the set's root, that what a member draws hangs from (null: none, a twin's); and what each part
## is made of, the set's materials made safe ([method Props.sanitize]), as a solver reads them.
var node: Node3D = null
var materials := {}

## A tool a law brings to where it says (an aim, a circle) is lifted on the way as a hand lifts it, over whatever rim it goes into
## (meters, at the middle of the move) - not at all from nearer than BLEND_NEAR.x, wholly from further than BLEND_NEAR.y (meters).
const BLEND_LIFT := 0.1
const BLEND_NEAR := Vector2(0.01, 0.05)
## A thing laid where it rests ([method _lay]): its points within this of the surface under it touch it (meters).
const LAY_TOUCH := 0.0008
## A move bringing its thing's lowest point within this of the set's ground (its y = 0) lays it down ([method _laid_by]; meters).
const LAID_NEAR := 0.03
## The scale the work's meshes are cast on in ([method _ray_mesh]): centimeters.
const RAY_SCALE := 100.0
## What a carry clears is looked down on in a grid this many points each way over what it covers ([method _probes_of]).
const CLEAR_GRID := 6
## A thing brought to the mouth passes this far over what is built under its way, whatever it is (meters).
const DRINK_OVER := 0.04
## A pour's or a dip's way there: the share of it the thing is lifted before it turns ([method _turn_share]).
const BRING_TURN_FROM := 0.2

var things: Array = []        # [{name, node, rest, works: [i], lit, box (the thing's own), mesh (world, lazily)}]
var works: Array = []         # [{thing, name, node, w (Props._worker's work), kind, mats, color, glow}]
## A part with copies is one part to the acts (a stack of slips, a bed of coals): by its name alone
## every copy is worked - a state on each, a move as one body - and by "name K" its K-th copy alone, in
## the order they were built ([method _part_of]).
var groups: Array = []        # [{thing, name, members: [work index], middle (the copies', in the first's space)}]
var _group_of := {}           # work index -> its group, for a copy
var acts: Array = []          # the episode's acts, made safe (Motions.sanitize_acts)
var notes := PackedStringArray()
var _chan := {}               # channel -> [{t0, t1, track, from, end, i}] in order of t0
var _rest := {}               # channel -> its value before anything acts on it
var _runs_of := {}            # channel -> the laws its part follows all the time
var _parent_work := {}        # work index -> the work it is a part of, or -1 ([method _within])
var _laid_of: Array = []      # act -> the channels it leaves laid down ([method _laid_by]), found once for the acts
var _still_of := {}           # "t3"/"w12" -> whether it is where it was built at every moment ([method _still])
## What the format's solver moves, not the acts : each hinge that hangs free and swings by its
## weight and what lies on it - a balance's beam - and each part hung from one, kept level (`{from: the
## hinge, at: where it hangs, axis}`, its node's own space)...
var swings := {}
var hung := {}
var posed := {}
var posed_things := {}
# pose, angle or offset channel -> true: a thing or part some act of the episode moves ([method build]) -
var _moved := {}
                              # never what the schedule has placed so far, which a live reading's words grow
var _pose_order := PackedInt32Array()   # every work, each after the part it hangs from ([method _order_of_posing])
var _soft := {}               # work index -> true: a part that changes (fills, grows, comes and goes) or is a liquid -
                              # what a tool goes into, never a surface it is pressed onto or kept out of
## How far into the reading the show began (seconds; [member CardsPlan.since]): a part that runs all the time keeps the
## reading's time - a clock scrubbed to the middle shows the middle's.
var since := 0.0
## PLACES THAT MOVE: a format's named transforms over show time, `{name: Callable(T) -> Transform3D}` in the set's space - a phone
## held at the ear, in the frame of an eye the format moves. A carry's `place` ends there, turned as the place is, and what it
## carried is held there as the place moves (the hand never quite still) until the next act takes it - or, `rests`, set there
## and let go (a phone laid open on a desk); a carry's `from_place` begins wherever that place is as it goes. A moving place is
## the format's to keep clear of what it must not touch.
var places := {}
## WAYS A FORMAT DRAWS ITSELF: `{name: Callable(u, T) -> Transform3D}`, the set's space - a way its format has always drawn for
## one of its things (the Dispatch desk's mug to the mouth under a camera it moves), played by a `follow` act ([method _pose])
## over its time, [param u] 0 to 1, at show time [param T]. Where two formats would draw the same way, it is a law of its own
## instead.
var paths := {}
## How long a thing held at a place takes to come to its hold's sway, and to leave it before the next act (seconds).
const PLACE_HOLD_IN := 0.6
## A probe's: whether each frame's cost is kept by section ([method _spent]), and what it came to.
var profiling := false
var profile := {}

## A TWIN of this work poses for a solver on a thread of its own ([method twin]): the work's node-free data, each field by when it
## is handed - "made" as the twin is made (what the set is); "bound" then and again at every [method rebind] (what the acts
## decide); "planned" then and with every plan; "baked" by the solver itself (its own solids and vessels, never this work's
## copies of them) - and how: "shared" the same container, never written once handed; "copied" a number or a vector; "entries"
## each channel's entries a copy of its own (posing keeps what it finds on an entry, and both threads pose). A member hands its
## own the same way ([method WorkMember.work_plan_fields]).
const PLAN_FIELDS := {
	"set_root": ["made", "shared"],
	"set_origin": ["made", "copied"],
	"eye": ["made", "copied"],
	"eye_fov": ["made", "copied"],
	"seed": ["made", "copied"],
	"things": ["made", "shared"],
	"works": ["made", "shared"],
	"groups": ["made", "shared"],
	"_group_of": ["made", "shared"],
	"_rest": ["made", "shared"],
	"_runs_of": ["made", "shared"],
	"_parent_work": ["made", "shared"],
	"materials": ["made", "shared"],
	"swings": ["made", "shared"],
	"hung": ["made", "shared"],
	"since": ["made", "copied"],
	"acts": ["bound", "shared"],
	"_moved": ["bound", "shared"],
	"_soft": ["bound", "shared"],
	"_chan": ["planned", "entries"],
	"runs": ["planned", "shared"],
	"_solids_ref": ["baked", "shared"],
	"_liquids_ref": ["baked", "shared"],
}


## An act's track as a frame reads it ([method _pose]): its law and what the law says, typed - made once from the track
## ([method of]), which is never written once the acts are bound - and where its thing or part stood as built.
class Law:
	var tr: Dictionary = {}
	var name := ""
	var is_pose := false
	var wi := -1
	var has_ti := false
	var gi := -1
	var has_gi := false
	var home_wi := -1
	var home_ti := -1
	var hand := 0
	var x0 := Transform3D.IDENTITY
	var q0 := Vector3.ZERO
	var window := Vector2(0.0, 1.0)
	var blends := false
	var has_from_place := false
	var from_place := ""
	var has_place := false
	var place := ""
	var rests := false
	var has_to := false
	var to: Variant = null
	var by := Vector3.ZERO
	var has_turn := false
	var turn := Basis.IDENTITY
	var trip := -1
	var has_trip := false
	var down := false
	var lift := 0.0
	var between := Vector2.ZERO
	var path := ""
	var on := 1.0
	var off := 0.0
	var rate := 37.0
	var shake := 0.1
	var twist := 0.0
	var keys: Array = []
	var key_at := PackedFloat64Array()
	var key_turn: Array[Basis] = []
	var around: Variant = null
	var has_press := false
	var press := ""
	var gap := 0.15
	var tip: Dictionary = {}
	var grip: Dictionary = {}
	var tip_point := ""
	var grip_point := ""
	var roll: Variant = 0.0
	var key_at32 := PackedFloat32Array()
	var key_by := PackedVector3Array()
	var tip_end: AimEnd = null
	var grip_end: AimEnd = null
	var tip_l := Vector3.ZERO
	var grip_l := Vector3.UP * 0.1
	var track_pos := PackedVector3Array()
	var track_rot := PackedFloat32Array()
	var track_rate := Gesture.RATE
	var has_box := false              # what it moves as it stood, found as a drink first needs it
	var box := AABB()

	func keep_box(b: AABB) -> void:
		box = b
		has_box = true

	## Track [param track] of work [param w]'s acts, typed.
	static func of(w: Work, track: Dictionary) -> Law:
		var out := Law.new()
		var tr := track
		out.tr = tr
		out.name = String(tr["law"])
		var ch := String(tr["_ch"])
		out.is_pose = ch.ends_with(":pose")
		out.wi = int(tr.get("_wi", -1))
		out.has_ti = tr.has("_ti")
		out.has_gi = tr.has("_gi")
		out.gi = int(tr["_gi"]) if out.has_gi else -1
		out.hand = int(tr.get("_hand", 0))
		out.window = Work._window(tr)
		out.blends = out.name in ["aim", "circle", "rub", "pen", "point"]
		out.has_from_place = tr.has("from_place")
		out.from_place = String(tr["from_place"]) if out.has_from_place else ""
		out.has_place = tr.has("place")
		out.place = String(tr["place"]) if out.has_place else ""
		out.rests = true if tr.get("rests", false) else false
		out.has_to = tr.has("to")
		out.to = tr.get("to")
		out.by = tr.get("by", Vector3.ZERO)
		out.has_turn = tr.has("turn")
		out.turn = Basis.from_euler((tr["turn"] as Vector3) * (PI / 180.0)) if out.has_turn else Basis.IDENTITY
		out.has_trip = tr.has("_trip")
		out.trip = int(tr["_trip"]) if out.has_trip else -1
		out.down = true if tr.get("down", false) else false
		out.lift = float(tr.get("lift", 0.0))
		out.between = tr["between"] if tr.get("between") is Vector2 else Vector2.ZERO
		out.path = String(tr.get("path", ""))
		out.on = float(tr.get("on", 1.0))
		out.off = float(tr.get("off", 0.0))
		out.rate = float(tr.get("rate", 37.0))
		out.shake = float(tr.get("shake", 0.1))
		out.twist = float(tr.get("twist", 0.0))
		if out.name == "path" and tr.get("keys") is Array:
			out.keys = tr["keys"]
			for k: Variant in out.keys:
				out.key_at.append(float((k as Dictionary)["at"]))
				out.key_turn.append(Basis.from_euler(((k as Dictionary).get("turn", Vector3.ZERO) as Vector3) * (PI / 180.0)))
				out.key_at32.append(float((k as Dictionary)["at"]))
				out.key_by.append(((k as Dictionary).get("by", Vector3.ZERO) as Vector3) * 0.01)
		out.around = tr.get("around", tr.get("at"))
		out.has_press = tr.has("press")
		out.press = String(tr["press"]) if out.has_press else ""
		out.gap = float(tr.get("gap", 0.15))
		if out.name == "aim":
			out.tip = tr["tip"]
			out.grip = tr["grip"]
			out.tip_point = String(out.tip["point"])
			out.grip_point = String(out.grip["point"])
			out.tip_end = AimEnd.of(out.tip)
			out.grip_end = AimEnd.of(out.grip)
			if out.wi >= 0:
				out.tip_l = w._point_local(out.wi, out.tip_point)
				out.grip_l = w._point_local(out.wi, out.grip_point)
		if out.name == "track":
			out.track_pos = tr["pos"]
			out.track_rot = tr["rot"]
			out.track_rate = float(tr.get("rate", Gesture.RATE))
		out.roll = tr.get("roll", 0.0)
		if out.is_pose:
			out.x0 = w._rest.get(ch, Transform3D.IDENTITY)
			out.q0 = w._pivot(tr)
			# (where it goes home: a group's first copy's thing, or its own part's - [method Work._home_of])
			out.home_wi = int(((w.groups[out.gi] as Dictionary)["members"] as Array)[0]) if out.has_gi else out.wi
			out.home_ti = int((w.works[out.home_wi] as Dictionary)["thing"]) if out.home_wi >= 0 and not out.has_ti else -1
		return out


## What a place's name names in the set ([method Work.place_of]): nothing, a part's own point, or the box of a part or a thing
## (its top, its base or its middle).
class PlaceRef:
	const NONE := 0
	const POINT := 1
	const WORK_BOX := 2
	const THING_BOX := 3
	var kind := NONE
	var wi := -1
	var ti := -1
	var point := Vector3.ZERO
	var box := AABB()
	var side := 0


## One end of an aim ([member Law.tip], [member Law.grip]) as a frame reads it ([method Work._end_at]): round what, at what,
## pressed onto what.
class AimEnd:
	var src: Dictionary = {}
	var has_around := false
	var around: Variant = null
	var has_at := false
	var at: Variant = null
	var has_press := false
	var press := ""
	var gap := 0.15

	static func of(end: Dictionary) -> AimEnd:
		var out := AimEnd.new()
		out.src = end
		out.has_around = end.has("around")
		out.around = end.get("around")
		out.has_at = end.has("at")
		out.at = end.get("at")
		out.has_press = end.has("press")
		out.press = String(end["press"]) if out.has_press else ""
		out.gap = float(end.get("gap", 0.15))
		return out


## A channel's entry as a frame reads it ([method value]): the entry itself (what members are handed), when it runs and holds its
## channel, where it begins and ends, its law ([Law]), and what posing finds ([constant FOUND]: a carry's room, how it is laid
## and set down, its way over what is in it and its rise, a path's way over, a tool's way in) - typed, each kept on the entry
## too as it is found, for the next plan. Made once an entry, and again where the plan changes it ([method Work._posed_list]).
class Posed:
	var e: Dictionary = {}
	var law: Law = null
	var s0 := 0.0
	var s1 := 0.0
	var t0 := 0.0
	var t1 := 0.0
	var from: Variant = null
	var end: Variant = null
	var m := PackedVector3Array()
	var has_room := false
	var room := Vector3.ZERO
	var has_lay := false
	var lay := Transform3D.IDENTITY
	var has_clear := false
	var clear := 0.0
	var has_rise := false
	var rise := Vector2.ZERO
	var has_down := false
	var down := 0.0
	var has_clear_path := false
	var clear_path := PackedFloat32Array()
	var has_entry := false
	var entry := 0.0

	static func of(w: Work, entry: Dictionary) -> Posed:
		var out := Posed.new()
		out.e = entry
		out.law = Law.of(w, entry["track"])
		out.s0 = float(entry["s0"])
		out.s1 = float(entry["s1"])
		out.t0 = float(entry["t0"])
		out.t1 = float(entry["t1"])
		out.from = entry.get("from")
		out.end = entry.get("end")
		out.m = entry.get("_m", PackedVector3Array())
		out.has_room = entry.has("_room")
		out.room = entry["_room"] if out.has_room else Vector3.ZERO
		out.has_lay = entry.has("_lay")
		out.lay = entry["_lay"] if out.has_lay else Transform3D.IDENTITY
		out.has_clear = entry.has("_clear")
		out.clear = float(entry["_clear"]) if out.has_clear else 0.0
		out.has_rise = entry.has("_rise")
		out.rise = entry["_rise"] if out.has_rise else Vector2.ZERO
		out.has_down = entry.has("_down")
		out.down = float(entry["_down"]) if out.has_down else 0.0
		out.has_clear_path = entry.has("_clear_path")
		out.clear_path = entry["_clear_path"] if out.has_clear_path else PackedFloat32Array()
		out.has_entry = entry.has("_entry")
		out.entry = float(entry["_entry"]) if out.has_entry else 0.0
		return out

	func keep_room(v: Vector3) -> void:
		room = v
		has_room = true
		e["_room"] = v

	func keep_lay(v: Transform3D) -> void:
		lay = v
		has_lay = true
		e["_lay"] = v

	func keep_clear(v: float) -> void:
		clear = v
		has_clear = true
		e["_clear"] = v

	func keep_rise(v: Vector2) -> void:
		rise = v
		has_rise = true
		e["_rise"] = v

	func keep_down(v: float) -> void:
		down = v
		has_down = true
		e["_down"] = v

	func keep_clear_path(v: PackedFloat32Array) -> void:
		clear_path = v
		has_clear_path = true
		e["_clear_path"] = v

	func keep_entry(v: float) -> void:
		entry = v
		has_entry = true
		e["_entry"] = v


## A twin of this work for a solver on a thread of its own, nothing in it touching a node: a plain engine, each member's own part
## of it joined ([method WorkMember.work_twin]), handed the plan as made, bound and planned ([method plan_state]).
func twin() -> Work:
	var w := Work.new()
	for m: WorkMember in members.duplicate():
		m.work_twin(w)
	w.adopt_plan(plan_state())
	return w


## What a twin of this work is handed at [param when] ("made", "bound", "planned"): the engine's [constant PLAN_FIELDS] and each
## member's own ([method WorkMember.work_plan_state]). Read on this work's own thread: the entries are copied here.
func plan_state(when: Array = ["made", "bound", "planned"]) -> Dictionary:
	var out := plan_values(self, PLAN_FIELDS, when)
	for m in members:
		out.merge(m.work_plan_state(when))
	return out


## Fields [param fields] of [param of] (as [constant PLAN_FIELDS] declares them) handed at [param when], each as its field says.
static func plan_values(of: Object, fields: Dictionary, when: Array) -> Dictionary:
	var out := {}
	for f: Variant in fields:
		var spec: Array = fields[f]
		if when.has(spec[0]):
			out[f] = _entries_copy(of.get(f)) if String(spec[1]) == "entries" else of.get(f)
	return out


## The plan [param state] taken up by this twin ([method plan_state], or what the solver hands of its own): each field of the
## engine's set, each member taking its own ([method WorkMember.work_adopt_plan]), and what was worked out from the plan before
## forgotten ([method _clear_plan_caches]). A field neither the engine's nor a member's is an error, and is left out.
func adopt_plan(state: Dictionary) -> void:
	for f: Variant in state:
		if PLAN_FIELDS.has(f):
			set(f, state[f])
		elif not members.any(func(m: WorkMember) -> bool: return m.work_plan_fields().has(f)):
			push_error("Work.adopt_plan: \"%s\" is not one of the plan's fields" % f)
	for m: WorkMember in members.duplicate():
		m.work_adopt_plan(state)
	_clear_plan_caches()


## What was worked out from the plan forgotten, found again as it is next asked: where each thing is still ([member
## _still_of]) and what each act leaves laid down ([member _laid_of]).
func _clear_plan_caches() -> void:
	_still_of = {}
	_laid_of = []
	_posed_of = {}
	_forget_views()


## Each channel's entries of [param chan], each a copy (what they hold - a track, a pose - is never written again): posing an
## entry keeps what it found on it (a carry's way over what is in it, its room, how far it sets down), and the app's thread
## and a twin posing for the format's solver on its own thread both pose, so each needs its own.
static func _entries_copy(chan: Dictionary) -> Dictionary:
	var out := {}
	for ch: Variant in chan:
		var list: Array = []
		for e: Variant in chan[ch]:
			list.append((e as Dictionary).duplicate())
		out[ch] = list
	return out


## Where beat [param b] comes in the reading: the intro first, the close last, a numbered beat in its place.
static func _beat_rank(b: Variant) -> int:
	if b is String and String(b) == "intro":
		return 0
	if b is String and String(b) == "close":
		return 1 << 30
	return int(b) if (b is int or b is float or (b is String and String(b).is_valid_int())) else 1 << 29


## A thing is one only as far as something holds it together (next/table_physics.md): a
## hand moving a thing whole grips what is fixed to it - its own unjointed geometry - and what stands free
## in it or on it (a `free` joint: a jar, a cork, a ladle on its rest) rides that as a body of its own, or
## does not. A thing with nothing fixed to it - four jars side by side with no tray under them - is the
## hand's trips: act [param act_name]'s whole moves of it (its [param tracks]) made by its free parts
## one at a time, each to its own place in the arrangement. Each trip keeps the original move's
## duration; the act grows to make room, and the reading's scheduler cannot quicken it below that
## duration. A part of one of them moved with it in the same stretch (a cork fetched with its jar) goes
## in its jar's trip.
func _trips(act: Dictionary, tracks: Array) -> Array:
	var act_name := String(act["name"])
	var by_thing := {}
	for k in tracks.size():
		var tr: Dictionary = tracks[k]
		if tr.has("_ti") and String(tr["law"]) in ["carry", "path"] and not _grippable(int(tr["_ti"])):
			if not by_thing.has(int(tr["_ti"])):
				by_thing[int(tr["_ti"])] = []
			(by_thing[int(tr["_ti"])] as Array).append(k)
	if by_thing.is_empty():
		return tracks
	var out: Array = []
	var gone := {}
	var trips := 1
	for ti: Variant in by_thing:
		var ks: Array = by_thing[ti]
		var parts := _trip_parts(int(ti))
		var names := PackedStringArray()
		for wi: Variant in parts:
			names.append(String((works[wi] as Dictionary)["name"]))
		if parts.is_empty():
			notes.append("%s: \"%s\" has nothing fixed to it and no free part to carry: a hand finds nothing of it to move"
				% [act_name, String((things[ti] as Dictionary)["name"])])
			for k: Variant in ks:
				gone[k] = true
			continue
		notes.append("%s: \"%s\" has nothing that holds its %d parts together (%s) - moved one at a time, with time for each trip"
			% [
			act_name, String((things[ti] as Dictionary)["name"]), parts.size(), ", ".join(names)])
		trips = maxi(trips, parts.size())
		var lo := INF
		var hi := -INF
		for k: Variant in ks:
			var w := _window(tracks[k])
			lo = minf(lo, w.x)
			hi = maxf(hi, w.y)
		var span := maxf(hi - lo, 1e-3)
		var share := span / float(parts.size())
		# ...and its parts' own moves in that stretch, made in their trip
		var riders := {}
		for k in tracks.size():
			var tr: Dictionary = tracks[k]
			if ks.has(k) or not tr.has("_wi") or not String(tr.get("_ch", "")).ends_with(":pose"):
				continue
			var w := _window(tr)
			if w.y <= lo or w.x >= hi:
				continue
			for pi in parts.size():
				if _node_within((works[int(tr["_wi"])] as Dictionary)["node"], (works[parts[pi]] as Dictionary)["node"]):
					riders[k] = pi
					gone[k] = true
		for pi in parts.size():
			var wi := int(parts[pi])
			var a := lo + share * float(pi)
			var remap := func(u: float) -> float: return a + (u - lo) * (share / span)
			for k: Variant in ks:
				var tr: Dictionary = (tracks[k] as Dictionary).duplicate(true)
				tr.erase("_ti")
				tr["part"] = String((works[wi] as Dictionary)["name"])
				tr["_wi"] = wi
				tr["_ch"] = "w%d:pose" % wi
				tr["_trip"] = int(ti)
				if String(tr["law"]) == "carry":
					var w: Vector2 = tr["between"]
					tr["between"] = Vector2(remap.call(w.x), remap.call(w.y))
				else:
					for key: Variant in tr["keys"]:
						(key as Dictionary)["at"] = remap.call(float((key as Dictionary)["at"]))
				out.append(tr)
			for k: Variant in riders:
				if int(riders[k]) != pi:
					continue
				var tr: Dictionary = (tracks[k] as Dictionary).duplicate(true)
				if tr.get("between") is Vector2:
					var w: Vector2 = tr["between"]
					tr["between"] = Vector2(remap.call(clampf(w.x, lo, hi)), remap.call(clampf(w.y, lo, hi)))
				elif tr.get("keys") is Array:
					for key: Variant in tr["keys"]:
						(key as Dictionary)["at"] = remap.call(clampf(float((key as Dictionary)["at"]), lo, hi))
				out.append(tr)
		for k: Variant in ks:
			gone[k] = true
	var kept: Array = []
	for k in tracks.size():
		if not gone.has(k):
			kept.append(tracks[k])
	if trips > 1:
		act["length"] = float(act["length"]) * float(trips)
		act["_min_length"] = act["length"]
	return kept + out


## Whether a hand moving thing [param ti] whole grips anything of it: any of it drawn that is in none of its free or loose parts.
func _grippable(ti: int) -> bool:
	var th: Dictionary = things[ti]
	var free: Array = []
	for wi: Variant in th["works"]:
		var wk: Dictionary = works[wi]
		if String(wk["kind"]) == "free" or bool((wk["w"] as Dictionary).get("loose", false)):
			free.append(wk["node"])
	for m: Variant in th["meshes"]:
		var mi := m as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		if free.any(func(n: Node3D) -> bool: return _node_within(mi, n)):
			continue
		return true
	return false


## THING [param ti]'s parts a hand carries one by one: each free part of it in no other free part of it, not loose.
func _trip_parts(ti: int) -> Array:
	var th: Dictionary = things[ti]
	var free: Array = []
	for wi: Variant in th["works"]:
		var wk: Dictionary = works[wi]
		if String(wk["kind"]) == "free" and not bool((wk["w"] as Dictionary).get("loose", false)) and not _group_of.has(wi):
			free.append(wi)
	var out: Array = []
	for wi: Variant in free:
		var inner := false
		for o: Variant in free:
			if o != wi and _node_within((works[wi] as Dictionary)["node"], (works[o] as Dictionary)["node"]):
				inner = true
				break
		if not inner:
			out.append(wi)
	return out


## Whether [param n] is [param of] or hangs from it.
static func _node_within(n: Node, of: Node) -> bool:
	return n == of or of.is_ancestor_of(n)


## Whether a path's keys move a free part (`by`, `turn`) rather than a number.
static func _path_moves(track: Dictionary) -> bool:
	for k: Variant in track.get("keys", []):
		if (k as Dictionary).has("by") or (k as Dictionary).has("turn"):
			return true
	return false


## The channel a part's running law [param law] drives, or "".
func _run_channel(wi: int, law: Dictionary) -> String:
	if law.has("state"):
		return "w%d:%s" % [wi, String(law["state"])]
	match String((works[wi] as Dictionary)["kind"]):
		"hinge":
			return "w%d:angle" % wi
		"slide":
			return "w%d:offset" % wi
	return ""


func _thing_named(name: String) -> int:
	var low := name.strip_edges().to_lower()
	for i in things.size():
		if String((things[i] as Dictionary)["name"]).to_lower() == low:
			return i
	for i in things.size():
		if String((things[i] as Dictionary)["name"]).to_lower().contains(low) and not low.is_empty():
			return i
	return -1


## Thing [param ti]'s working part called [param part]: `{wi, gi}` - a part with copies named alone is all of
## them ([member groups]: `gi` its group, `wi` its first copy), and "name K" (or "name #K") its K-th copy alone,
## `gi` -1; `wi` -1 when it names none.
func _part_of(ti: int, part: String) -> Dictionary:
	var low := part.strip_edges().to_lower()
	for wi: Variant in (things[ti] as Dictionary)["works"]:
		if String((works[wi] as Dictionary)["name"]).to_lower() == low:
			return {"wi": wi, "gi": int(_group_of.get(wi, -1))}
	var j := low.length()
	while j > 0 and low.unicode_at(j - 1) >= 48 and low.unicode_at(j - 1) <= 57:
		j -= 1
	if j > 0 and j < low.length():
		var k := int(low.substr(j))
		var base := low.substr(0, j).strip_edges().trim_suffix("#").strip_edges()
		for g: Variant in groups:
			var members: Array = (g as Dictionary)["members"]
			if int(g["thing"]) == ti and String(g["name"]).to_lower() == base and k >= 1 and k <= members.size():
				return {"wi": int(members[k - 1]), "gi": -1}
	return {"wi": -1, "gi": -1}


func _work_of(ti: int, part: String) -> int:
	return int(_part_of(ti, part)["wi"])


## Work [param wi]'s name as the acts name it: a copy's with its number.
func _part_label(wi: int) -> String:
	var nm := String((works[wi] as Dictionary)["name"])
	var gi := int(_group_of.get(wi, -1))
	return nm if gi < 0 else "%s %d" % [nm, ((groups[gi] as Dictionary)["members"] as Array).find(wi) + 1]


## Whether work [param wi] is moved in any act: on its own, or with its copies.
func _part_moves(wi: int) -> bool:
	return _moved.has("w%d:pose" % wi) or _moved.has("g%d:pose" % int(_group_of.get(wi, -1)))


## "thing/part" -> the part's work, or -1.
func _work_named(s: String) -> int:
	var at := s.rfind("/")
	if at < 0:
		return -1
	var ti := _thing_named(s.substr(0, at))
	return _work_of(ti, s.substr(at + 1)) if ti >= 0 else -1


func _part_names(ti: int) -> String:
	var out := PackedStringArray()
	for wi: Variant in (things[ti] as Dictionary)["works"]:
		var n := String((works[wi] as Dictionary)["name"])
		if not n.is_empty():
			out.append(n)
	return ", ".join(out) if not out.is_empty() else "none"


## What [param name] names in the set: a thing (`{ti, wi: -1}`) or, written "thing/part", one of its parts (`{ti, wi}`) -
## or `{why}`: what of it is not there, in the words `act` refuses a track with.
func _named(name: String) -> Dictionary:
	var s := name.strip_edges()
	var cut := s.rfind("/")
	if cut >= 0:
		var ti := _thing_named(s.substr(0, cut))
		if ti >= 0:
			var part := s.substr(cut + 1).strip_edges()
			var wi := _work_of(ti, part)
			if wi < 0:
				return {"why": "\"%s\" has no part called \"%s\" (its parts: %s)"
					% [String((things[ti] as Dictionary)["name"]), part, _part_names(ti)]}
			return {"ti": ti, "wi": wi}
	# ...a thing whose own name holds a "/"
	var whole := _thing_named(s)
	if whole < 0:
		return {"why": "no thing in the set is called \"%s\"" % (s.substr(0, cut) if cut >= 0 else s)}
	return {"ti": whole, "wi": -1}


## A work's own point by name, in its node's space - or its middle.
func _point_local(wi: int, name: String) -> Vector3:
	var w: Dictionary = (works[wi] as Dictionary)["w"]
	var pts: Dictionary = w.get("points", {})
	for k: Variant in pts:
		if String(k).to_lower() == name.to_lower():
			return pts[k]
	return w.get("middle", Vector3.ZERO)


## Whether work [param wi] (a face's, [member things]' `face_work`; -1 the thing's own) is part [param part] or hangs in it.
func _of_part(wi: int, part: int) -> bool:
	var c := wi
	while c >= 0:
		if c == part:
			return true
		c = int(_parent_work.get(c, -1))
	return false


## Whether [param mi] is part of something a tool goes into ([member _soft]): a heap being ground, a liquid.
func _is_soft(mi: Node) -> bool:
	for wi: Variant in _soft:
		var n: Node3D = (works[int(wi)] as Dictionary)["node"]
		if n == mi or n.is_ancestor_of(mi):
			return true
	return false


## A mesh rays are cast on, from [param faces] (meters): kept in centimeters ([constant RAY_SCALE]).
## Godot's ray and triangle test takes a triangle whose edges' product is under its epsilon (0.00001) for
## one the ray runs along - in meters, a lathe's slivers round its axis and a bowl's two-centimeter floor
## would be missed. Cast on with [method _ray].
## What [param faces] fill (meters): a ray mesh's box ([method _meshes_at]).
static func _faces_box(faces: PackedVector3Array) -> AABB:
	var box := AABB(faces[0], Vector3.ZERO)
	for q in faces:
		box = box.expand(q)
	return box


static func _ray_mesh(faces: PackedVector3Array) -> TriangleMesh:
	var big := PackedVector3Array()
	big.resize(faces.size())
	for i in faces.size():
		big[i] = faces[i] * RAY_SCALE
	var tm := TriangleMesh.new()
	tm.create_from_faces(big)
	return tm


## The first of [method _ray_mesh]'s mesh [param tm] a ray from [param from] along [param dir] meets (meters): its
## `position`, or empty.
static func _ray(tm: TriangleMesh, from: Vector3, dir: Vector3) -> Dictionary:
	var hit: Dictionary = tm.intersect_ray(from * RAY_SCALE, dir)
	if hit.is_empty():
		return hit
	return {"position": (hit["position"] as Vector3) / RAY_SCALE, "normal": hit.get("normal", Vector3.UP),
		"face": int(hit.get("face_index", -1))}


## Which act each cue starts (next/editing.md step 2: words do not name the work's place in line):
## [param cues] as [method CardReading.parse] gives them, each named for the act it starts - its own name
## where an act is called that, else the next act not yet cued that lays the layer it names (an act made
## from a painting is named by its place in line, which a repaint changes; its layers keep their names).
## A cue naming neither is left as it is, and starts nothing: the problem a Timeline says ([method
## TableEpisode.timeline]). -> the cues, each a copy, `name` the act's.
static func resolve_cues(cues: Array, acts: Array) -> Array:
	var named := {}
	for a: Variant in acts:
		named[String((a as Dictionary).get("name", ""))] = true
	var out: Array = []
	var after := -1          # the act the last layer cue started: a later one starts an act after it
	var claimed := {}
	for c: Variant in cues:
		var cd: Dictionary = (c as Dictionary).duplicate()
		var nm := String(cd.get("name", ""))
		if not named.has(nm):
			for i in range(maxi(after, 0), acts.size()):
				var a: Dictionary = acts[i]
				if not claimed.has(i) and (a.get("layers", []) as Array).has(nm):
					cd["name"] = String(a["name"])
					cd["layer"] = nm
					claimed[i] = true
					after = i
					break
		out.append(cd)
	return out


## The channels act [param i] leaves laid down ([constant LAID_REST]): each whose last track in it is set
## `down`, or a path ending with what it moves on the set's ground - its lowest point as built, and each path's
## way up or down since, followed through the acts in their order (a carry sent elsewhere leaves it
## unknown, and it is not counted). Found once for the acts.
func _laid_by(i: int) -> Array:
	if _laid_of.size() != acts.size():
		_laid_of = []
		var low := {}
		for a: Variant in acts:
			var last := {}        # channel -> [where in its act it ends, its last track]
			for t: Variant in (a as Dictionary)["tracks"]:
				var tr: Dictionary = t
				var ch := String(tr.get("_ch", ""))
				if not ch.ends_with(":pose"):
					continue
				var w := _window(tr)
				if not last.has(ch) or w.y >= float((last[ch] as Array)[0]):
					last[ch] = [w.y, tr]
				if not low.has(ch):
					low[ch] = _lowest_built(ch, tr)
				if String(tr["law"]) == "path" and not (tr["keys"] as Array).is_empty():
					low[ch] = float(low[ch]) \
						+ (((tr["keys"] as Array).back() as Dictionary).get("by", Vector3.ZERO) as Vector3).y * 0.01
				else:
					low[ch] = NAN
			var laid: Array = []
			for ch: Variant in last:
				var tr: Dictionary = (last[ch] as Array)[1]
				if bool(tr.get("down", false)) or (String(tr["law"]) == "path" and float(low[ch]) <= LAID_NEAR):
					laid.append(ch)
			_laid_of.append(laid)
	return _laid_of[i] if i < _laid_of.size() else []


## How high what track [param tr] moves stands at its lowest as built (meters, the set's ground 0), or NAN for a set of copies.
func _lowest_built(ch: String, tr: Dictionary) -> float:
	var rest: Transform3D = _rest.get(ch, Transform3D.IDENTITY)
	if tr.has("_ti"):
		return (rest * ((things[int(tr["_ti"])] as Dictionary)["box"] as AABB)).position.y
	if tr.has("_gi") or not tr.has("_wi"):
		return NAN
	return (rest * (((works[int(tr["_wi"])] as Dictionary)["w"] as Dictionary).get("box", AABB()) as AABB)).position.y


## The first moment (show seconds) at which plan [param now] is not plan [param was]: the soonest start of a run either has that
## the other has not at the same times - everything before it is posed alike in both. -INF with nothing to go by.
static func _same_until(was: Array, now: Array) -> float:
	if was.is_empty():
		return -INF
	var before := {}
	for r: Variant in was:
		before[int((r as Dictionary)["i"])] = [float((r as Dictionary)["t0"]), float((r as Dictionary)["t1"])]
	var out := INF
	var seen := {}
	for r: Variant in now:
		var i := int((r as Dictionary)["i"])
		var t0 := float((r as Dictionary)["t0"])
		var t1 := float((r as Dictionary)["t1"])
		seen[i] = true
		var b: Variant = before.get(i)
		if b == null:
			out = minf(out, t0)
		elif float((b as Array)[0]) != t0 or float((b as Array)[1]) != t1:
			out = minf(out, minf(t0, float((b as Array)[0])))
	for i: Variant in before:
		if not seen.has(i):
			out = minf(out, float((before[i] as Array)[0]))
	return out


## An entry's name among the plans: its channel, its act and which of the act's tracks it is.
static func _found_key(e: Dictionary) -> String:
	return "%s|%s|%d" % [e["ch"], e["act"], int(e["order"])]


## The stretch of its act track [param tr] holds its channel over, 0..1: its `between`, a path's keys, or all.
static func _window(tr: Dictionary) -> Vector2:
	if tr.get("between") is Vector2:
		return tr["between"]
	if String(tr["law"]) == "path" and tr.get("keys") is Array and not (tr["keys"] as Array).is_empty():
		var keys: Array = tr["keys"]
		return Vector2(float((keys[0] as Dictionary)["at"]),
			maxf(float((keys[keys.size() - 1] as Dictionary)["at"]), float((keys[0] as Dictionary)["at"]) + 0.01))
	return Vector2(0.0, 1.0)


func _add(ch: String, entry: Dictionary) -> void:
	if not _chan.has(ch):
		_chan[ch] = []
	(_chan[ch] as Array).append(entry)


## A channel's value with nothing acting on it at show time [param T]: what it started as, under what it runs - in
## the reading's time ([member since]).
func _run_value(ch: String, T: float) -> Variant:
	var v: Variant = _rest.get(ch, 0.0)
	var rt := T + since
	for law: Variant in _runs_of.get(ch, []):
		if v is Color:
			v = WorkLaws.tint(law, v, rt, 1.0, rt)
		elif v is float:
			v = WorkLaws.scalar(law, float(v), rt, 1.0, rt)
	return v


## Work [param wi] to work [param own]: 1 when it is that work or a part in it that goes where it goes (a stopper in its
## jar), -1 a part in it that the work moves on its own (taken out, it is wherever it was put), 0 another.
func _within(wi: int, own: int) -> int:
	if wi < 0:
		return 0
	if wi == own:
		return 1
	var up := int(_parent_work.get(wi, -1))
	while up >= 0 and up != own:
		up = int(_parent_work.get(up, -1))
	if up != own:
		return 0
	return -1 if _moved.has("w%d:pose" % wi) else 1


## How high a hand lifts a tool it brings to where a law has it, [param s] of the way there from [param
## far] meters off: as far as it has to go - never a step from no lift at all to the whole of one, which a
## law's place moving 2 cm would throw a tool up in a frame.
static func blend_lift(s: float, far: float) -> float:
	return BLEND_LIFT * Hands.lift_at(s) * smoothstep(BLEND_NEAR.x, BLEND_NEAR.y, far)


## A path's place at [param u] through its act ([param d] seconds): through its [param keys] from [param
## p_from] - on through them with slopes [param mk] (meters a second, [method _chains]) or eased from each
## to the next - and bowed between each two a little to one side, as a hand goes ([method Hands.bow],
## [param seed]).
static func _path_at(keys: Array, mk: PackedVector3Array, p_from: Vector3, d: float, u: float, seed: int) -> Vector3:
	var ats := PackedFloat32Array()
	var bys := PackedVector3Array()
	for k: Variant in keys:
		ats.append(float((k as Dictionary)["at"]))
		bys.append(((k as Dictionary).get("by", Vector3.ZERO) as Vector3) * 0.01)
	return _path_along(ats, bys, mk, p_from, d, u, seed)


## [method _path_at] of keys as their moments [param ats] and their offsets [param bys] (meters), typed ([member Law.key_at32],
## [member Law.key_by]).
static func _path_along(ats: PackedFloat32Array, bys: PackedVector3Array, mk: PackedVector3Array, p_from: Vector3, d: float,
		u: float, seed: int) -> Vector3:
	var ps := PackedVector3Array()
	for b in bys:
		ps.append(p_from + b)
	if u <= ats[0]:
		return ps[0]
	if u >= ats[ats.size() - 1]:
		return ps[ps.size() - 1]
	var i := 0
	while i < ats.size() - 2 and u > ats[i + 1]:
		i += 1
	var lin := (u - ats[i]) / maxf(ats[i + 1] - ats[i], 1e-6)
	var p := ps[i].lerp(ps[i + 1], Hands.timing(lin))
	if mk.size() == ats.size():
		var ms := PackedVector3Array()
		for m in mk:
			ms.append(m * d)
		p = Hands.through(ats, ps, ms, u)
	return p + Hands.bow(ps[i], ps[i + 1], lin, hash([seed, i]))


## The point a pose track [param tr] moves its thing or part by, where it stood as built (the set's space, meters):
## a group's middle, a part's pivot or middle - a thing's own origin.
func _pivot(tr: Dictionary) -> Vector3:
	var x0: Transform3D = _rest.get(String(tr["_ch"]), Transform3D.IDENTITY)
	var wi := int(tr.get("_wi", -1))
	var pivot_local := Vector3.ZERO
	if tr.has("_gi"):
		pivot_local = (groups[int(tr["_gi"])] as Dictionary)["middle"]
	elif wi >= 0:
		var w: Dictionary = (works[wi] as Dictionary)["w"]
		pivot_local = (w["joint"] as Dictionary).get("pivot", w.get("middle", Vector3.ZERO)) if w.get("joint") is Dictionary \
			else w.get("middle", Vector3.ZERO)
	return x0 * pivot_local


## The least lift that takes a move from [param a] to [param b] over what [param built] says stands there ([method
## WorkAssembly.built_reach]), the thing's foot [param foot] under the point moved. Looked at along the way, with a little more
## each time until it clears: none, for a way that never comes over it.
static func lift_over(a: Vector3, b: Vector3, seed: int, built: Dictionary, foot: float) -> float:
	var at: Vector2 = built["at"]
	var reach := float(built["reach"]) + DRINK_OVER
	var need := float(built["top"]) + DRINK_OVER
	var lift := 0.0
	for _try in 24:
		var clear := true
		for k in range(1, 40):
			var p := Hands.carried(a, b, Vector3.ZERO, Vector3.ZERO, lift, float(k) / 40.0, seed)
			if Vector2(p.x, p.z).distance_to(at) < reach and p.y - foot < need:
				clear = false
				break
		if clear:
			return lift
		lift += 0.02
	return lift


## Where to look under box [param box] posed [param x]: `[points across the whole of what it covers,
## its lowest point's height]` - a grid [constant CLEAR_GRID] by CLEAR_GRID over it, never its corners
## alone: an open jar's rim is a ring four millimeters wide, and a box's corners and middle could look
## down into another jar's hollow at its floor.
static func _probes_of(x: Transform3D, box: AABB) -> Array:
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for i in 8:
		var c := x * box.get_endpoint(i)
		lo = lo.min(c)
		hi = hi.max(c)
	var probes: Array = []
	for i in CLEAR_GRID:
		for k in CLEAR_GRID:
			probes.append(Vector3(lerpf(lo.x, hi.x, float(i) / float(CLEAR_GRID - 1)), lo.y,
				lerpf(lo.z, hi.z, float(k) / float(CLEAR_GRID - 1))))
	return [probes, lo.y]


## How far a thing brought somewhere has turned at [param s] of its way there: lifted before it turns - none of it for the first
## [constant BRING_TURN_FROM] of the way, so a long thing lying down never sweeps what it lies on as it turns.
static func _turn_share(s: float) -> float:
	return clampf((s - BRING_TURN_FROM) / (1.0 - BRING_TURN_FROM), 0.0, 1.0)


## A dip's tip at height [param y] of its rim's middle ([param plan]'s `hs` and `tips`, from the top down): the least that clears
## there, between the depths it was found at (degrees).
static func _dip_tip(plan: Dictionary, y: float) -> float:
	var hs: PackedFloat32Array = plan["hs"]
	var tips: PackedFloat32Array = plan["tips"]
	if y >= hs[0]:
		return tips[0]
	for j in range(1, hs.size()):
		if y >= hs[j]:
			return lerpf(tips[j - 1], tips[j], (hs[j - 1] - y) / maxf(hs[j - 1] - hs[j], 1e-6))
	return tips[tips.size() - 1]


## Whether a ray straight down through point [param c] can meet [method _meshes_at]'s mesh [param m]: its
## box where it is spans the point across - so a set-down's rays are not each cast at every mesh in the set.
static func _over(m: Array, c: Vector3) -> bool:
	var b: AABB = m[2]
	return c.x >= b.position.x - 0.001 and c.x <= b.end.x + 0.001 and c.z >= b.position.z - 0.001 and c.z <= b.end.z + 0.001


## Whether a thing ([param owner] "t", [param oi] its index) or part ("w") is where it was built at every
## moment: no act moves it, nor the parts it hangs from, nor its thing, none of them runs, swings or hangs
## from a swing - so where a search finds it needs nothing worked out ([method _room], [method
## _meshes_at]: of a set's hundreds of solids, most). A twin posing for a format's own solver, where it has things
## ([member posed]), asks every one; with no rigid part it finds this as the work does. Found once
## for the acts in force ([member _still_of]), forgotten when they are fitted or a plan is taken up ([method
## _clear_plan_caches]).
func _still(owner: String, oi: int) -> bool:
	if not posed.is_empty() or not posed_things.is_empty():
		return false
	var key := owner + str(oi)
	if _still_of.has(key):
		return _still_of[key]
	var out := true
	var ti := oi
	if owner == "w":
		var c := oi
		while c >= 0 and out:
			for k: Variant in ["pose", "angle", "offset"]:
				if _moved.has("w%d:%s" % [c, k]) or _runs_of.has("w%d:%s" % [c, k]):
					out = false
			if _moved.has("g%d:pose" % int(_group_of.get(c, -1))) or swings.has(c) or hung.has(c):
				out = false
			c = int(_parent_work.get(c, -1))
		ti = int((works[oi] as Dictionary)["thing"])
	if _moved.has("t%d:pose" % ti) or _runs_of.has("t%d:pose" % ti):
		out = false
	_still_of[key] = out
	return out


## The line a thing touching at [param touching] tips about, its middle of mass at [param c]: [a point on it, its way] - turning
## about it by a positive angle brings the middle down. Empty where the middle stands over what it touches (it rests).
static func _tip_axis(touching: PackedVector3Array, c: Vector3) -> Array:
	if touching.is_empty():
		return []
	var flat := func(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
	var cf: Vector2 = flat.call(c)
	if touching.size() == 1 or _spread(touching) < LAY_TOUCH:
		var a := touching[0]
		var d := Vector3(c.x - a.x, 0.0, c.z - a.z)
		if d.length() < LAY_TOUCH:
			return []
		return [a, Vector3.UP.cross(d).normalized()]
	# ...what holds it up, seen from above: the hull of where it touches; past one of its edges, it tips over that edge
	var pts2 := PackedVector2Array()
	for p in touching:
		pts2.append(flat.call(p))
	var hull := Geometry2D.convex_hull(pts2)
	if hull.size() >= 4 and Geo.has_point(hull, cf):
		return []
	var best := -1
	var least := INF
	var n := hull.size() - 1 if hull.size() >= 4 else hull.size()
	for i in n:
		var p0: Vector2 = hull[i]
		var p1: Vector2 = hull[(i + 1) % hull.size()] if hull.size() < 4 else hull[i + 1]
		var q := Geometry2D.get_closest_point_to_segment(cf, p0, p1)
		if q.distance_to(cf) < least:
			least = q.distance_to(cf)
			best = i
	if best < 0 or least < LAY_TOUCH:
		return []
	var e0: Vector2 = hull[best]
	var e1: Vector2 = hull[(best + 1) % hull.size()] if hull.size() < 4 else hull[best + 1]
	var a := Vector3(e0.x, touching[0].y, e0.y)
	var k := Vector3(e1.x - e0.x, 0.0, e1.y - e0.y).normalized()
	if k.cross(c - a).y > 0.0:
		k = -k
	return [a, k]


## How far apart the points [param pts] lie, at most (meters).
static func _spread(pts: PackedVector3Array) -> float:
	var most := 0.0
	for p in pts:
		most = maxf(most, p.distance_to(pts[0]))
	return most


## Thing [param ti]'s BODY in its own space: the box of its meshes but its free parts' ([method _ridden]) - its whole box
## when it is nothing else.
func _body_of(ti: int) -> AABB:
	var th: Dictionary = things[ti]
	var loose: Array = []
	for wi: Variant in th["works"]:
		if String((works[wi] as Dictionary)["kind"]) == "free":
			loose.append((works[wi] as Dictionary)["node"])
	var body := AABB()
	var any := false
	for m: Variant in th["meshes"]:
		var mi := m as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var under := false
		for n: Variant in loose:
			under = under or n == mi or (n as Node).is_ancestor_of(mi)
		if under:
			continue
		var xf := Transform3D.IDENTITY
		var q: Node = mi
		while q != null and q != th["node"] and q is Node3D:
			xf = (q as Node3D).transform * xf
			q = q.get_parent()
		var bb := xf * mi.get_aabb()
		body = bb if not any else body.merge(bb)
		any = true
	return body if any else th["box"]


## The world transform of a part turned [param r] and moved so that its rest point [param q0] is at [param p].
static func _rebuilt(r: Basis, p: Vector3, q0: Vector3, x0: Transform3D) -> Transform3D:
	return Transform3D(r, p - r * q0) * x0


## Every work, each after the part it hangs from ([method tick]: a part is posed against where its parent is), found once.
func _order_of_posing() -> PackedInt32Array:
	if _pose_order.size() == works.size():
		return _pose_order
	var list: Array = []
	for wi in works.size():
		var d := 0
		var c := int(_parent_work.get(wi, -1))
		while c >= 0:
			d += 1
			c = int(_parent_work.get(c, -1))
		list.append([d, wi])
	list.sort()
	_pose_order = PackedInt32Array()
	for e: Variant in list:
		_pose_order.append(int((e as Array)[1]))
	return _pose_order


## A frame's cost by what took it, while [member profiling] (a probe's): microseconds by section.
func _spent(section: String, since: int) -> int:
	if not profiling:
		return 0
	var now := Time.get_ticks_usec()
	profile[section] = int(profile.get(section, 0)) + now - since
	return now


## The works of the thing that work [param wi] is part of.
func _works_of_thing_with(wi: int) -> Array:
	for th: Variant in things:
		if ((th as Dictionary)["works"] as Array).has(wi):
			return (th as Dictionary)["works"]
	return [wi]


## A draw in [0, 1) for puff [param k] of the plume [param plume], by [param salt] (which of its numbers).
static func _hash01(k: int, salt: int, plume: int) -> float:
	var h := hash([k, salt, plume, "puff"])
	return float(h & 0xFFFFFF) / float(0x1000000)


## What track [param tr] moves, as the acts know it.
func _track_label(tr: Dictionary) -> String:
	if int(tr.get("_wi", -1)) >= 0:
		return "%s's %s" \
			% [String((things[int((works[int(tr["_wi"])] as Dictionary)["thing"])] as Dictionary)["name"]),
			_part_label(int(tr["_wi"]))]
	if int(tr.get("_ti", -1)) >= 0:
		return String((things[int(tr["_ti"])] as Dictionary)["name"])
	return String(tr.get("thing", "it"))


## Whether [param p] is inside [param tm]: an odd count of its surfaces straight above it.
static func _inside(tm: TriangleMesh, p: Vector3) -> bool:
	var o := p
	var n := 0
	for i in 12:
		var hit: Dictionary = _ray(tm, o, Vector3.UP)
		if hit.is_empty():
			break
		n += 1
		o = (hit["position"] as Vector3) + Vector3.UP * 0.0002
	return n % 2 == 1


# --- what a format's work answers (each a default here: a set with no such thing) -----------------------------------------------

## A spot the acts may name (the format's work spot, `work`), null for a name that is none.
func spot(name: String) -> Variant:
	for m in members:
		var at: Variant = m.work_spot_named(name)
		if at != null:
			return at
	return null


## Whether the work's solver runs on the caller's thread, the work waiting on it: as its members say ([method
## WorkMember.work_solves_here]), else wherever the work's node is out of the tree (a set built aside, a test).
func solves_here() -> bool:
	for m in members:
		var here: Variant = m.work_solves_here()
		if here != null:
			return bool(here)
	return node == null or not node.is_inside_tree()


## Whether the work's set stands on a stage, a show playing it (a member making a record ahead waits for it whole where it does
## not): as its members say ([method WorkMember.work_on_stage]), else wherever the work's node is in the tree.
func on_stage() -> bool:
	for m in members:
		var on: Variant = m.work_on_stage()
		if on != null:
			return bool(on)
	return node != null and node.is_inside_tree()


## The outline of the ground the set stands on, past whose edge what falls goes off it ([method Tables.top_outline]'s keys): as
## its members say ([method WorkMember.work_ground_outline]), `{}` where it has no edge.
func ground_outline() -> Dictionary:
	for m in members:
		var o: Variant = m.work_ground_outline()
		if o != null:
			return o
	return {}


## Where hinge [param wi], swinging by its own weight, is at show time [param t] (degrees): where a member swings it (a solver,
## [method WorkMember.work_swing]), else as it was let hang.
func _swing_at(wi: int, t: float) -> float:
	for m in members:
		var got: Variant = m.work_swing(wi, t)
		if got != null:
			return float(got)
	return float(swung.get(wi, swings[wi]))


## What the work is made of besides the engine ([WorkMember]): each told after the work's own hooks, a law one names posed by it.
var members: Array[WorkMember] = []
var _by_law := {}                       # law -> the member that poses it


## Member [param m] joined to the work (once).
func join(m: WorkMember) -> void:
	if not members.has(m):
		members.append(m)
		for law in m.work_laws():
			if not _by_law.has(law):
				_by_law[law] = m


## The member that poses law [param law]: one joined, else one the work makes for it ([method _member_made_for]); null where none.
func member_of(law: String) -> WorkMember:
	var m: WorkMember = _by_law.get(law)
	return m if m != null else _member_made_for(law)


## Member [param m] gone from the work (another taking its place).
func leave(m: WorkMember) -> void:
	members.erase(m)
	for law: Variant in _by_law.keys():
		if _by_law[law] == m:
			_by_law.erase(law)
	for o in members:
		for law in o.work_laws():
			if not _by_law.has(law):
				_by_law[law] = o


## The members not kept across sets dropped ([method WorkMember.work_kept]), once the work is let go.
func _drop_members() -> void:
	members = members.filter(func(m: WorkMember) -> bool: return m.work_kept())
	_by_law = {}
	for m in members:
		for law in m.work_laws():
			if not _by_law.has(law):
				_by_law[law] = m


## A member made for law [param law] the first time a track asks for it, joined (null: none, the work's own law).
func _member_made_for(law: String) -> WorkMember:
	for m: WorkMember in members.duplicate():
		var made: Variant = m.work_made_for(law)
		if made != null:
			return made
	return null


## A pose under a law only the format knows (entry [param e], [param tau] seconds into its act of [param d]; show time [param T];
## from [param from], [param x0] where it was built, [param q0] its pivot): where it was.
func _pose_own(_e: Dictionary, _tau: float, _d: float, _T: float, from: Transform3D, _x0: Transform3D,
	_q0: Vector3) -> Transform3D:
	return from


## How high a thing brought to the mouth goes over what the format built that no act moves (meters): the most any member says.
func _over_built(tr: Dictionary, p_from: Vector3, mouth: Vector3, seed: int, q0: Vector3, x0: Transform3D) -> float:
	var most := 0.0
	for m in members:
		most = maxf(most, m.work_over_built(tr, p_from, mouth, seed, q0, x0))
	return most


## A plan was made: what the format works out from it (paint laid, cues, its solver told).
func _planned_own() -> void:
	pass


## How much a thing an act left up in the air is held there (0-1, its sway), between entry [param e] and [param next]: none.
func _held_up(ch: String, e: Dictionary, next: Dictionary, t: float) -> float:
	for m in members:
		var up: Variant = m.work_held_up(ch, e, next, t)
		if up != null:
			return float(up)
	return 0.0


## Where a member walks channel [param ch] at [param t] between entry [param e] and [param next] (null: none does).
func _between(ch: String, e: Dictionary, next: Dictionary, t: float) -> Variant:
	for m in members:
		var at: Variant = m.work_between(ch, e, next, t)
		if at != null:
			return at
	return null


## Whether a member has walked entry [param e]'s tool to where its law has it already ([method WorkMember.work_held_on]).
func _held_on(e: Dictionary) -> bool:
	for m in members:
		if m.work_held_on(e):
			return true
	return false


## How long a law that says where a tool is (an aim, a circle) takes to bring it there from where it was,
## at an act's start (seconds): a hand moves the pestle into the bowl before it grinds.
const BLEND_IN := 0.8
## ...and lifted a hand's whole BLEND_LIFT however clear its way, turned more than BLEND_TURN.y on the
## way there - from nothing at BLEND_TURN.x (radians): what turns sweeps where its way does not go.
const BLEND_TURN := Vector2(0.35, 1.0)
## How far above a pressed point its ray starts (meters): above the point, below a vessel's rim - and how many faces of a thing's
## other parts it looks past for the part a press names ([method _surface_under]).
const PRESS_FROM := 0.06
const PRESS_PAST := 8
## A place found through another thing's moves ([method _thing_world]) - a pestle ground round a mortar
## that is itself carried - is followed this many things deep; past it, a thing is where it stood.
const PLACE_DEPTH := 3
## A thing set down rests this far above what it is set on (meters): on it, never in it.
const SET_GAP := 0.0005
## ...and what it stands on is under the points of its surface this near its lowest (meters, [method _foot]).
const FOOT := 0.003
## A thing set down in the set is laid as it rests there ([method _lay]): turned about what it touches while its middle of mass is
## outside what holds it up, at most this far each time (radians), its points within LAY_TOUCH of the surface touching it
## (meters).
const LAY_MOST := 1.6
## ...met by at most this many points of its surface.
const LAY_POINTS := 320
## A loose part let go within this much of its own thing's box (meters) is IN it, and rides it ([method _ridden]).
const RIDE_GROW := 0.01
## A carry or path begun within this long of the last one's end on the same thing goes on from it, one move ([method
## _chains]) (seconds).
const CHAIN_GAP := 0.05
## What posing an entry finds and keeps on it - a carry's room, how far it is set down, its way over what
## is in it and its rise, a path's, a pour's or a dip's plan, a tool's way in - kept for the next plan
## where nothing it rests on changed, with where it began and ended ([method _timelines]).
const FOUND := ["_down", "_clear", "_clear_path", "_room", "_rise", "_pour", "_dip", "_entry"]
## How far a point against a vessel's wall may be from its inside, toward its axis, and still be in it (meters, [method
## _against_inside]).
const INSIDE_NEAR := 0.008
## A carry clears what stands in its way ([method _clearance]): its lowest point this far over the highest
## thing under it (meters), looked at in this many places through this stretch of the move - where the
## hand's lift is at least this share of its highest ([method Hands.lift_at]) - from this far up
## (meters); a carry shorter than CLEAR_FROM (meters) is a nudge, and the most a hand lifts (meters).
const CLEAR_GAP := 0.02
const CLEAR_SAMPLES := 12
const CLEAR_SPAN := Vector2(0.1, 0.8)
const CLEAR_SHAPE := 0.3
const CLEAR_FROM_Y := 2.0
const CLEAR_FROM := 0.05
const CLEAR_MOST := 0.35
## What stands this close round a thing (meters) it rises clear of before it goes, or comes down among last ([method
## _rise_among]).
const AMONG := 0.015
## Room for it ([method _room]): a thing a move leaves where another already stands is set the nearest
## place beside it that is clear - looked for in rings ROOM_STEP apart out to ROOM_MOST (meters), clear
## when none of its surface (ROOM_POINTS of its points, each solid) is further into another solid than
## ROOM_DEEP (meters), and set ROOM_SPARE further out than that.
const ROOM_STEP := 0.01
const ROOM_MOST := 0.2
const ROOM_POINTS := 60
const ROOM_DEEP := 0.002
## ...and set this much further out than the first place clear (meters).
const ROOM_SPARE := 0.005
## A drink ([method _drink_at]): the share of its stretch each way, how far from the lens it is held along
## the lens's axis (meters), how far clear of the frame's foot all of it then is (meters), how far it is
## tipped toward the lens (degrees: under a full cup's brink), how high it rises at the least on its way
## (meters), and the least its stretch takes (seconds).
const DRINK_UP := 0.36
## A liquid boils, and is heard to, past this much `boil` ([method boiling]).
const BOIL_HEARD := 0.02
## A thing's shade on the cloth follows it ([method _tick_shades]): gone while it is lifted more than this
## or tipped more than this (meters, radians) - set down elsewhere, it lies where it is set; and a moving
## part carries its thing's shade only when it is at least this share of the thing seen from above and of its height.
const SHADE_LIFT := 0.003
const SHADE_TIP := 0.05
const SHADE_SHARE := 0.5
## How near a surface's points come to another's to be touching it ([method _aloft], meters).
const TOUCHING := 0.004
## How many moments of an act [method check] looks at, and how many points of each moving thing it follows at most.
const CHECK_STEPS := 24
const CHECK_POINTS := 260
## A moving thing within this much of where it was built (meters, radians) is home, as it was built
## ([method check]): what it stands in there is the set dresser's, never the act's.
const HOME_NEAR := 0.01
const HOME_TURN := 0.09
## ...and the room it stood in as built, grown this much (meters), is its own slot: a vial set back down into its
## rack goes home through no wall of the rack.
const SLOT_GROW := 0.002
## How far into what it is pressed onto a tool may go and still be meeting it, not passing through it ([method check]):
## its head on a bowl's sloping wall as it goes round (meters).
const PRESS_INTO := 0.006
## The least a drink takes (s): a sip shorter than this is drawn out to it.
const DRINK_LEAST := 6.0
var _drunk := {}              # a liquid's work -> how full the drinks so far leave it ([method _drunk_from])
var _aloft_of := {}           # a channel and where a move left it -> whether it touches nothing there
const DRINK_FAR := 0.18
const DRINK_CLEAR := 0.02
const DRINK_TIP := 9.0
const DRINK_LIFT := 0.07
var runs: Array = []          # when each act runs: [{i, t0, t1}]
var _found_before := {}
# a channel ("w7:pose") -> its thing's or part's middle of mass as built, the table's space ([method _lay])
var _middle_of := {}
var _runs_before: Array = []
# the physics' solids, their fields ([method _foot]) - the twin's the bake's own, this work's copies of them
var _solids_ref: Array = []
var _liquids_ref: Array = []  # ...and its vessels, each `{solid, vessel, full_v}` ([method _pour_plan])
## ...and, on a twin posing for the format's solver, where it has them as it solves: each swinging hinge's angle (degrees), each
## part it moves as a rigid body ([RigidParts]) and each whole thing - the work itself asks the solver's frames.
var swung := {}
var _quiet_spans := {}        # work -> the stretches it may change in, this plan, or null: any time ([method _settled])
var _posed_of := {}           # channel -> [its entries, each as a frame reads it] ([method _posed_list])
var _place_refs := {}         # a place's name -> what it names ([method _place_ref])
var _full := true             # the next frame poses every part ([method tick])
var _depth := 0               # how deep a place is being found through another thing's moves ([method _thing_world])
var _views: Array = []        # by work, as a frame reads it ([WorkView], [method _view])
var _thing_views: Array = []  # by thing, as a frame reads it ([ThingView], [method _thing_view])
var _press_targets := {}      # what a press names -> it, as a frame reads it ([PressTarget], [method _press_target])
var _insides: Array = []      # the solver's vessels as a frame reads them ([InsideView], [method _same_inside])...
var _insides_of: Array = [null, null]  # ...and the liquids and solids they were made from


## A thing ([member things]) as a frame reads it ([method _world_rest_thing], [method _ridden]): its node, where it stood, its
## box and body, its pose's channel - made again when the thing is another, or once where it stood is kept ([method
## _forget_views]).
class ThingView:
	var th: Dictionary = {}
	var node: Node3D = null
	var rest := Transform3D.IDENTITY
	var has_rest_world := false
	var rest_world := Transform3D.IDENTITY
	var body := AABB()
	var ch_pose := ""

	static func of(entry: Dictionary, ti: int) -> ThingView:
		var out := ThingView.new()
		out.th = entry
		out.node = entry["node"]
		out.rest = entry["rest"]
		out.has_rest_world = entry.has("rest_world")
		out.rest_world = entry["rest_world"] if out.has_rest_world else Transform3D.IDENTITY
		out.body = entry.get("body", entry["box"])
		out.ch_pose = "t%d:pose" % ti
		return out


## What a press names ([method _surface_under]) as a frame reads it: its thing and part, whether the part is free and where it
## stood, and the surface a ray meets, found as it is first pressed on.
class PressTarget:
	var named := false
	var ti := -1
	var pw := -1
	var free := false
	var rest := Transform3D.IDENTITY
	var has_mesh := false
	var mesh: TriangleMesh = null
	var owners := PackedInt32Array()

	func keep_mesh(tm: TriangleMesh, faces: PackedInt32Array) -> void:
		mesh = tm
		owners = faces
		has_mesh = true


## A vessel of the solver's ([member _liquids_ref]) as a frame reads it ([method _same_inside]): the part it is, what it is
## posed by and where in it, its inside.
class InsideView:
	var wi := -1
	var thing := false
	var oi := -1
	var local := Transform3D.IDENTITY
	var vessel: Vessel = null


## Thing [param ti] as a frame reads it ([ThingView]), made again when the thing is another.
func _thing_view(ti: int) -> ThingView:
	var v: ThingView = _thing_views[ti] if ti < _thing_views.size() else null
	if v == null or not is_same(v.th, things[ti]):
		v = ThingView.of(things[ti], ti)
		if _thing_views.size() <= ti:
			_thing_views.resize(maxi(things.size(), ti + 1))
		_thing_views[ti] = v
	return v


## What the set's names and things were read as forgotten, read again as they are next asked: a thing added, where each stood
## kept, the set cleared or another taken up.
func _forget_views() -> void:
	_place_refs = {}
	_thing_views = []
	_press_targets = {}


## What [param target] names for a press ([method _surface_under]): found once a name.
func _press_target(target: String) -> PressTarget:
	if _press_targets.has(target):
		return _press_targets[target]
	var pt := PressTarget.new()
	var found := _named(target)
	if not found.has("why"):
		pt.named = true
		pt.ti = int(found["ti"])
		pt.pw = int(found["wi"])
		pt.free = pt.pw >= 0 and String((works[pt.pw] as Dictionary)["kind"]) == "free"
		if pt.pw >= 0:
			pt.rest = _rest["w%d:pose" % pt.pw]
	_press_targets[target] = pt
	return pt


## A work ([member works]) as a frame reads it ([method _pose_work], [method _joint]): its node, thing and kind, its joint, its
## materials and its channels' names - typed, made once from the entry, which is never written once the work is built.
class WorkView:
	var wk: Dictionary = {}
	var node: Node3D = null
	var ti := -1
	var free := false
	var kind := ""
	var base := Vector3.ZERO
	var mats: Array = []
	var axis := Vector3.ZERO          # its joint's axis and pivot (its node's own space)
	var pivot := Vector3.ZERO
	var has_range := false
	var range := Vector2.ZERO
	var ch_pose := ""
	var ch_fill := ""
	var ch_grow := ""
	var ch_shown := ""
	var ch_tint := ""
	var ch_glow := ""
	var ch_boil := ""
	var ch_angle := ""
	var ch_offset := ""
	var ch_group := ""                 # its copies' pose's channel, where it is one ([method Work._view])
	var box := AABB()
	var hung: Variant = null           # what it hangs from ([member Work.hung]) as last read, and that typed
	var hung_axis := Vector3.ZERO
	var hung_from := -1
	var hung_at := Vector3.ZERO

	static func of(entry: Dictionary, wi: int) -> WorkView:
		var out := WorkView.new()
		out.wk = entry
		out.node = entry["node"]
		out.ti = int(entry["thing"])
		out.kind = String(entry["kind"])
		out.free = out.kind == "free"
		var w: Dictionary = entry["w"]
		out.base = w.get("base", Vector3.ZERO)
		out.box = w.get("box", AABB())
		out.mats = entry["mats"]
		var jt: Dictionary = w.get("joint", {}) if w.get("joint") is Dictionary else {}
		out.axis = jt.get("axis", Vector3.ZERO)
		out.pivot = jt.get("pivot", Vector3.ZERO)
		out.has_range = jt.get("range") is Vector2
		out.range = jt["range"] if out.has_range else Vector2.ZERO
		for k: Variant in ["pose", "fill", "grow", "shown", "tint", "glow", "boil", "angle", "offset"]:
			out.set("ch_" + k, "w%d:%s" % [wi, k])
		return out

	func hang(h: Dictionary) -> void:
		hung = h
		hung_axis = h["axis"]
		hung_from = int(h["from"])
		hung_at = h["at"]


## Work [param wi] as a frame reads it ([WorkView]), made again when the work is another.
func _view(wi: int) -> WorkView:
	var v: WorkView = _views[wi] if wi < _views.size() else null
	if v == null or not is_same(v.wk, works[wi]):
		v = WorkView.of(works[wi], wi)
		v.ch_group = "g%d:pose" % int(_group_of.get(wi, -1))
		if _views.size() <= wi:
			_views.resize(maxi(works.size(), wi + 1))
		_views[wi] = v
	return v


## [param node]'s transform in the set's own space - walked up by hand, as a set built aside is not in the tree.
func _world_of(node: Node3D) -> Transform3D:
	var xf := node.transform
	var p := node.get_parent()
	while p != null and p != set_root and p is Node3D:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## Where [param node]'s parent is in the set's space.
func _parent_world(node: Node3D) -> Transform3D:
	var p := node.get_parent()
	return _world_of(p as Node3D) if p is Node3D and p != set_root else Transform3D.IDENTITY


## Thing [param ti] as it stood, in the set's space.
func _world_rest_thing(ti: int) -> Transform3D:
	var v := _thing_view(ti)
	if v.has_rest_world:
		return v.rest_world
	return _parent_world(v.node) * v.rest


## A place a law names ([method Motions._place]) in meters in the set's space: [x, y, z] centimeters
## from the set's origin ([member set_origin]), the work's spot (`work`, [method work_spot]), or a point by name - a
## thing's (`thing.point`, any of its parts' points) or one part's own (`thing/part.point`); `top`, `middle`
## and `base` of either too - where it is at show time [param T]: a mortar carried to the middle is ground
## in there ([method _thing_world]); where it stood, for NAN. [param fallback] when it names nothing in the
## set ([method _place_why] says why, as `act` refuses the track).
func place_of(v: Variant, fallback: Vector3, T := NAN) -> Vector3:
	if v is Vector3:
		var c: Vector3 = v
		return set_origin + c * 0.01
	if not (v is String):
		return fallback
	var s := String(v)
	var sp: Variant = spot(s.strip_edges().to_lower())
	if sp != null:
		return sp
	var ref := _place_ref(s)
	match ref.kind:
		PlaceRef.POINT:
			return _work_world(ref.wi, T) * ref.point
		PlaceRef.WORK_BOX, PlaceRef.THING_BOX:
			var box: AABB = _work_world(ref.wi, T) * ref.box if ref.kind == PlaceRef.WORK_BOX else _thing_world(ref.ti, T) \
				* ref.box
			var mid := box.get_center()
			match ref.side:
				1:
					return Vector3(mid.x, box.end.y, mid.z)
				-1:
					return Vector3(mid.x, box.position.y, mid.z)
			return mid
	return fallback


## What place name [param s] names in the set ([method place_of], a spot apart): found once a name, the set's things and parts
## never renamed once built.
func _place_ref(s: String) -> PlaceRef:
	if _place_refs.has(s):
		return _place_refs[s]
	var ref := PlaceRef.new()
	var at := s.rfind(".")
	var found := _named(s.substr(0, at)) if at >= 0 else {"why": ""}
	if not found.has("why"):
		var ti := int(found["ti"])
		var pw := int(found["wi"])
		var pt := s.substr(at + 1).strip_edges().to_lower()
		for wi: Variant in ([pw] if pw >= 0 else (things[ti] as Dictionary)["works"]):
			var pts: Dictionary = ((works[wi] as Dictionary)["w"] as Dictionary).get("points", {})
			for k: Variant in pts:
				if ref.kind == PlaceRef.NONE and String(k).to_lower() == pt:
					ref.kind = PlaceRef.POINT
					ref.wi = int(wi)
					ref.point = pts[k]
		if ref.kind == PlaceRef.NONE:
			ref.kind = PlaceRef.WORK_BOX if pw >= 0 else PlaceRef.THING_BOX
			ref.wi = pw
			ref.ti = ti
			ref.box = (((works[pw] as Dictionary)["w"] as Dictionary).get("box", AABB())) as AABB if pw >= 0 \
				else (things[ti] as Dictionary)["box"] as AABB
			ref.side = 1 if pt == "top" else (-1 if pt == "base" else 0)
	_place_refs[s] = ref
	return ref


## Thing [param ti] where it is at show time [param T], in the set's space: moved by the work, or as it
## stood (for NAN, or a thing nothing moves). A pure function of the schedule - never the node as it was
## last posed. On a twin posing for the format's solver, a thing an act moves is where the solver has it, a rigid body ([member
## posed_things]).
func _thing_world(ti: int, T: float) -> Transform3D:
	if not is_nan(T) and posed_things.has(ti):
		return posed_things[ti]
	var ch := "t%d:pose" % ti
	if is_nan(T) or not _chan.has(ch) or _depth > PLACE_DEPTH:
		return _world_rest_thing(ti)
	_depth += 1
	var x: Transform3D = value(ch, T)
	_depth -= 1
	return x


## Work [param wi] where it is at show time [param T]: a free part moved by the work where it was moved
## (riding its thing when it was left in it, [method _ridden]), any other part where the part it is a part
## of has it - or its thing - turned on its own joint ([method _joint]): a balance's pan where its beam
## has tipped it, so a lump laid on the pan moves with it. A part the format's solver moves as a rigid body is
## where the solver has it, on a twin posing for the format's solver ([member posed]).
func _work_world(wi: int, T: float) -> Transform3D:
	if not is_nan(T) and posed.has(wi):
		return posed[wi]
	var v := _view(wi)
	if not is_nan(T) and _depth <= PLACE_DEPTH and v.free:
		var own := v.ch_pose
		var gch := "g%d:pose" % int(_group_of.get(wi, -1))
		if _moved.has(own) or _moved.has(gch):
			_depth += 1
			var x: Transform3D = value(own, T) if _chan.has(own) else _rest[own]
			if _moved.has(gch):
				x = (value(gch, T) as Transform3D) * (_rest[gch] as Transform3D).affine_inverse() * x
			x = _ridden(wi, x, T)
			_depth -= 1
			return x
	return _base_world(wi, T) if is_nan(T) else _base_world(wi, T) * _joint(wi, T)


## Work [param wi] where the part it is a part of (or its thing) has it at show time [param T], before its own joint.
func _base_world(wi: int, T: float) -> Transform3D:
	var v := _view(wi)
	var at_rest: Transform3D = _rest[v.ch_pose] if _rest.has(v.ch_pose) else _world_of(v.node)
	var pw := int(_parent_work.get(wi, -1))
	if pw >= 0 and _rest.has("w%d:pose" % pw):
		return _work_world(pw, T) * (_rest["w%d:pose" % pw] as Transform3D).affine_inverse() * at_rest
	return _thing_world(v.ti, T) * _world_rest_thing(v.ti).affine_inverse() * at_rest


## Work [param wi]'s joint at show time [param t], in its node's own space: a hinge turned about its pivot
## by its angle, a slide moved along its axis - a hinge that swings free by its own weight where the
## format's solver has it - and a part hung from a swinging hinge turned back about where it hangs, so it hangs
## level as the beam tips (a balance's pans).
func _joint(wi: int, t: float) -> Transform3D:
	var v := _view(wi)
	match v.kind:
		"hinge":
			var b := Basis(v.axis, deg_to_rad(_angle(wi, t)))
			return Transform3D(b, v.pivot - b * v.pivot)
		"slide":
			var o := float(value(v.ch_offset, t)) * 0.01
			if v.has_range:
				o = clampf(o, v.range.x * 0.01, v.range.y * 0.01)
			return Transform3D(Basis.IDENTITY, v.axis * o)
	if hung.has(wi):
		var h: Dictionary = hung[wi]
		if not is_same(v.hung, h):
			v.hang(h)
		var b := Basis(v.hung_axis, -deg_to_rad(_angle(v.hung_from, t)))
		return Transform3D(b, v.hung_at - b * v.hung_at)
	return Transform3D.IDENTITY


## Hinge [param wi]'s angle at show time [param t] (degrees), held to its range: where its acts turn it - or, one that
## swings by its own weight ([member swings]), where the format's solver has swung it.
func _angle(wi: int, t: float) -> float:
	var a := 0.0
	var v := _view(wi)
	if swings.has(wi):
		a = _swing_at(wi, t)
	else:
		a = float(value(v.ch_angle, t))
	if v.has_range:
		a = clampf(a, v.range.x, v.range.y)
	return a


## A loose part rides its thing: a free part let go in its own thing (a pestle left in its mortar), or
## standing in it as built and not yet picked up, goes with the thing when the thing is moved after -
## [param x], its place as the work left it, carried as the thing has been since; one laid down anywhere
## else stays where it was laid. While a track holds it, it is where the track has it.
func _ridden(wi: int, x: Transform3D, T: float) -> Transform3D:
	var v := _view(wi)
	var ti := v.ti
	var tv := _thing_view(ti)
	if not _chan.has(tv.ch_pose):
		return x
	var own := v.ch_pose
	var ch := own if _moved.has(own) else v.ch_group
	var let_go := NAN
	var list: Array = _chan.get(ch, [])
	if not list.is_empty():
		for p: Variant in _posed_list(ch, list):
			var pe := p as Posed
			if pe.s0 > T:
				break
			if T < pe.s1:
				return x
			let_go = pe.s1
	# Not yet picked up, it is where it was built: in its thing (a pestle standing in its bowl), it goes
	# where the thing is carried
	var then := _thing_world(ti, let_go) if not is_nan(let_go) else _world_rest_thing(ti)
	var now := _thing_world(ti, T)
	if then.is_equal_approx(now):
		return x
	# IN IT: standing in its body - over it, and down below its top (a pestle's middle stands above a mortar's rim)
	var part: AABB = (then.affine_inverse() * x) * v.box
	var body: AABB = tv.body.grow(RIDE_GROW)
	var mid := part.get_center()
	if mid.x < body.position.x or mid.x > body.end.x or mid.z < body.position.z or mid.z > body.end.z \
			or part.position.y > body.end.y or part.end.y < body.position.y:
		return x
	return now * then.affine_inverse() * x


## [param p] (meters, the set's space) kept on [param target]'s surface below it - a thing's, or one part's ("thing/part",
## [method _named]) - [param gap] centimeters above it, where it is at show time [param T], its surface carried there; or as it
## was where nothing of it is below it.
func _press(target: String, p: Vector3, gap: float, T := NAN) -> Vector3:
	var y := _surface_under(target, p, T)
	return p if is_nan(y) else Vector3(p.x, y + gap * 0.01, p.z)


## The height of [param target]'s surface under [param p] (meters, the set's space) at show time [param T] - a thing's, or
## one part's ("thing/part": a free part's own surface, any other part's faces of its thing's, never the rest of the thing:
## an iron pot's floor, never the coal bed beside it) - or NAN where nothing of it is under it.
func _surface_under(target: String, p: Vector3, T := NAN) -> float:
	var pt := _press_target(target)
	if not pt.named:
		return NAN
	var ti := pt.ti
	var pw := pt.pw
	if not pt.has_mesh:
		pt.keep_mesh(_part_mesh_of(pw) if pt.free else _mesh_of(ti), _face_works(ti))
	var tm := pt.mesh
	var back := Transform3D.IDENTITY
	var only := -1
	if pt.free:
		back = pt.rest * _work_world(pw, T).affine_inverse()
	else:
		# the ray in the thing's own place as it stood, where its surface was taken - or the part's, turned on its joint
		back = pt.rest * _work_world(pw, T).affine_inverse() if pw >= 0 \
			else _world_rest_thing(ti) * _thing_world(ti, T).affine_inverse()
		only = pw
	if tm == null:
		return NAN
	var dir := (back.basis * Vector3.DOWN).normalized()
	var from := back * (p + Vector3(0.0, PRESS_FROM, 0.0))
	var owners := pt.owners
	for k in PRESS_PAST:
		var hit: Dictionary = _ray(tm, from, dir)
		if hit.is_empty():
			return NAN
		var face := int(hit["face"])
		var at: Vector3 = hit["position"]
		if only < 0 or (face >= 0 and face < owners.size() and _of_part(owners[face], only)):
			return (back.affine_inverse() * at).y
		# ...another part's face first: looked past it
		from = at + dir * 0.0002
	return NAN


## Which part each face of thing [param ti]'s surface is ([method _mesh_of]), once it is made.
func _face_works(ti: int) -> PackedInt32Array:
	return (things[ti] as Dictionary).get("face_work", PackedInt32Array())


## Thing [param ti]'s surface as it stood, for a ray to meet: made once, whatever the work has posed it at since.
func _mesh_of(ti: int) -> TriangleMesh:
	var th: Dictionary = things[ti]
	var got: TriangleMesh = th["mesh"]
	if got != null:
		return got
	if bool(th.get("meshless", false)):
		return null
	var faces := PackedVector3Array()
	var to_rest := _world_rest_thing(ti) * _world_of(th["node"]).affine_inverse()
	# ...without its loose parts, which are what is pressed onto it (a mortar's own pestle)
	var loose: Array = []
	var of_node := {}
	for wi: Variant in th["works"]:
		of_node[(works[wi] as Dictionary)["node"]] = int(wi)
		if String((works[wi] as Dictionary)["kind"]) == "free":
			loose.append((works[wi] as Dictionary)["node"])
	var face_work := PackedInt32Array()
	for m: Variant in th["meshes"]:
		var mi := m as MeshInstance3D
		if mi == null or mi.mesh == null or _is_soft(mi):
			continue
		if loose.any(func(n: Node3D) -> bool: return n == mi or n.is_ancestor_of(mi)):
			continue
		var xf := to_rest * _world_of(mi)
		var fs := MeshFaces.of(mi.mesh)
		for q in fs:
			faces.append(xf * q)
		# ...and whose each face is: the part it hangs in nearest, or the thing's own (-1) - what a press on one part meets
		var fw := -1
		var up: Node = mi
		while up != null and up != th["node"]:
			if of_node.has(up):
				fw = int(of_node[up])
				break
			up = up.get_parent()
		for k in fs.size() / 3:
			face_work.append(fw)
	if faces.is_empty():
		# known to have none: never measured again (the solver's thread asks, and may touch no node)
		th["meshless"] = true
		return null
	var tm := _ray_mesh(faces)
	th["mesh"] = tm
	th["mesh_box"] = _faces_box(faces)
	th["face_work"] = face_work
	return tm


## Free part [param wi]'s surface as it was built (the set's space), for a ray to meet where the part
## is at a moment ([method _top_under]) - a thing's own mesh leaves its free parts out, so a jar fetched
## on its own, or a ladle on its rest, would stand in nothing a hand carried over or set down onto. Its
## own free parts left out; null for a loose part or one that is not free.
func _part_mesh_of(wi: int) -> TriangleMesh:
	var wk: Dictionary = works[wi]
	if wk.has("mesh"):
		return wk["mesh"]
	wk["mesh"] = null
	if String(wk["kind"]) != "free" or bool((wk["w"] as Dictionary).get("loose", false)):
		return null
	var node: Node3D = wk["node"]
	var inner: Array = []
	for o in works.size():
		if o != wi and String((works[o] as Dictionary)["kind"]) == "free" \
			and _node_within((works[o] as Dictionary)["node"], node):
			inner.append((works[o] as Dictionary)["node"])
	var to_rest := (_rest["w%d:pose" % wi] as Transform3D) * _world_of(node).affine_inverse()
	var faces := PackedVector3Array()
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n != node and inner.has(n):
			continue
		stack.append_array(n.get_children())
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or _is_soft(mi):
			continue
		var xf := to_rest * _world_of(mi)
		for q in MeshFaces.of(mi.mesh):
			faces.append(xf * q)
	if not faces.is_empty():
		wk["mesh"] = _ray_mesh(faces)
		wk["mesh_box"] = _faces_box(faces)
	return wk["mesh"]


## Each channel's timeline, from [member runs]: every act's tracks, each with where its channel was as it
## began (`from`) and where it left it (`end`) - the end of one the start of the next. A track holds its
## channel over its own stretch of its act (`s0`..`s1`: its `between`, or a path's first and last keys), so
## an act can carry a thing over, tip it, and carry it back, one track after another on the same part.
func _timelines() -> void:
	_chan = {}
	_quiet_spans = {}
	_full = true
	var items: Array = []
	for r: Variant in runs:
		var a: Dictionary = acts[int(r["i"])]
		var t0 := float(r["t0"])
		var t1 := float(r["t1"])
		var order := 0
		for t: Variant in a["tracks"]:
			var tr: Dictionary = t
			var w := _window(tr)
			if not String(tr.get("_ch", "")).is_empty():
				var it := {"ch": String(tr["_ch"]), "track": tr, "t0": t0, "t1": t1, "i": int(r["i"]), "act": String(a["name"]),
					"order": order,
					"s0": t0 + w.x * (t1 - t0), "s1": t0 + w.y * (t1 - t0)}
				items.append(it)
			order += 1
	items.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return float(x["s0"]) < float(y["s0"]) \
			or (float(x["s0"]) == float(y["s0"])
			and (float(x["t0"]) < float(y["t0"]) or (float(x["t0"]) == float(y["t0"]) and int(x["order"]) < int(y["order"])))))
	# What posing found, kept from the plan before ([member _found_before]): a live reading makes a plan a
	# sentence, and each would work out again where every carry so far comes to rest and how it is set
	# down - its room, how far it settles, a pour's plan - on the app's thread. What ends before the first
	# moment this plan is not the last one ([method _same_until]) is posed as it was, and keeps it.
	var same_until := _same_until(_runs_before, runs)
	var c := Time.get_ticks_usec() if profiling else 0
	# Twice: an end can lie where another thing has been moved to by then (a pestle ground round a mortar
	# carried to the middle), and the first pass has not yet laid that thing's later moves down
	for pass_i in 2:
		var now := {}
		var until := {}           # channel -> when what last held it lets it go
		for it: Variant in items:
			var e: Dictionary = it
			var ch := String(e["ch"])
			for key: Variant in FOUND:
				e.erase(key)
			_posed_of.erase(ch)
			# ...and, ended before it, where it began and ended: posed as it was, nothing of it is worked out again
			if float(e["s1"]) < same_until:
				var was: Variant = _found_before.get(_found_key(e))
				if was != null and float((was as Array)[0]) == float(e["t0"]) and float((was as Array)[1]) == float(e["t1"]):
					e.merge((was as Array)[2] as Dictionary, true)
					e["from"] = (was as Array)[3]
					e["end"] = (was as Array)[4]
					_posed_of.erase(ch)
					until[ch] = maxf(float(until.get(ch, -INF)), float(e["s1"]))
					now[ch] = e["end"]
					if pass_i == 0:
						_add(ch, e)
					continue
			e["from"] = now.get(ch, _run_value(ch, float(e["s0"])))
			_posed_of.erase(ch)
			# A loose part begins where its thing has carried it since it was let go in it (or since it was built in it) -
			# one of a set of copies keeps its own place in the set's frame
			if pass_i == 1 and ch.begins_with("w") and ch.ends_with(":pose") \
				and not _group_of.has(int(ch.substr(1, ch.find(":") - 1))) \
					and float(until.get(ch, -INF)) < float(e["s0"]) - CHAIN_GAP:
				e["from"] = _work_world(int(ch.substr(1, ch.find(":") - 1)), float(e["s0"]) - 1e-4)
				_posed_of.erase(ch)
			until[ch] = maxf(float(until.get(ch, -INF)), float(e["s1"]))
			e["end"] = _eval_entry(e, float(e["s1"]) - float(e["t0"]), float(e["s1"]))
			_posed_of.erase(ch)
			now[ch] = e["end"]
			if pass_i == 0:
				_add(ch, e)
	c = _spent("plan: each move's ends", c)
	_chains()
	_posed_of = {}
	_found_before = {}
	for it: Variant in items:
		var found := {}
		for key: Variant in FOUND:
			if (it as Dictionary).has(key):
				found[key] = (it as Dictionary)[key]
		_found_before[_found_key(it)] = [float((it as Dictionary)["t0"]), float((it as Dictionary)["t1"]), found,
			(it as Dictionary)["from"], (it as Dictionary)["end"]]
	_runs_before = runs
	# ...a carry's way over what is in it found again on its run's slopes ([method _clearance])
	for ch: Variant in _chan:
		for e: Variant in _chan[ch]:
			(e as Dictionary).erase("_clear")
			(e as Dictionary).erase("_clear_path")
	_posed_of = {}
	c = _spent("plan: chains", c)
	_planned_own()
	for m in members:
		m.work_planned()
	_spent("plan: the format's own", c)


## One move through its places: a run of carries and paths on one thing or part, each begun as the last
## ended (a vial carried "the low way" past three things, a waypoint a carry), goes on through every place
## it passes and stops only where it holds or turns back, and at the run's ends - each a cubic through
## them all ([method Hands.slopes]), the slope at each of its places kept on its entry as `_m` (meters a
## second). A run of one carry keeps its own ease.
func _chains() -> void:
	for ch: Variant in _chan:
		if not String(ch).ends_with(":pose"):
			continue
		var run: Array = []
		for e: Variant in _chan[ch]:
			var law := String(((e as Dictionary)["track"] as Dictionary)["law"])
			var moving := ((e as Dictionary)["track"] as Dictionary).has("place") \
				or ((e as Dictionary)["track"] as Dictionary).has("from_place")
			if not law in ["carry", "path"] or moving \
				or (not run.is_empty() and absf(float(e["s0"]) - float((run.back() as Dictionary)["s1"])) > CHAIN_GAP):
				_through(run)
				run = []
			if law in ["carry", "path"] and not moving:
				run.append(e)
		_through(run)


## The slopes of run [param run] ([method _chains]) at each of its places, kept on its entries.
func _through(run: Array) -> void:
	if run.is_empty():
		return
	var at := PackedFloat32Array()
	var v := PackedVector3Array()
	var idx: Array = []           # per entry, the index of each of its places in the run's
	for e: Variant in run:
		var tr: Dictionary = (e as Dictionary)["track"]
		var x0: Transform3D = _rest.get(String(tr["_ch"]), Transform3D.IDENTITY)
		var q0 := _pivot(tr)
		var p_from := ((e["from"] as Transform3D) * x0.affine_inverse()) * q0
		var places: Array = []
		if String(tr["law"]) == "carry":
			places = [[float(e["s0"]), p_from], [float(e["s1"]), _carried_to(Law.of(self, tr), q0, float(e["s1"]))]]
		else:
			for k: Variant in tr["keys"]:
				places.append([float(e["t0"]) + float((k as Dictionary)["at"]) * (float(e["t1"]) - float(e["t0"])),
					p_from + ((k as Dictionary).get("by", Vector3.ZERO) as Vector3) * 0.01])
		var mine: Array = []
		for j in places.size():
			# where one ends and the next begins is one place
			if j == 0 and not at.is_empty() and absf(float(places[0][0]) - at[at.size() - 1]) <= CHAIN_GAP:
				mine.append(at.size() - 1)
				continue
			at.append(float(places[j][0]))
			v.append(places[j][1])
			mine.append(at.size() - 1)
		idx.append(mine)
	var m := Hands.slopes(at, v)
	for k in run.size():
		var own := PackedVector3Array()
		for i: Variant in idx[k]:
			own.append(m[int(i)])
		var any := false
		for x in own:
			any = any or x != Vector3.ZERO
		if any:
			(run[k] as Dictionary)["_m"] = own
		else:
			(run[k] as Dictionary).erase("_m")


## A channel's value at show time [param t].
func value(ch: String, t: float) -> Variant:
	var list: Array = _chan.get(ch, [])
	if list.is_empty():
		return _run_value(ch, t)
	var last: Posed = null
	var next: Posed = null
	for p: Variant in _posed_list(ch, list):
		if (p as Posed).s0 <= t:
			last = p
		else:
			next = p
			break
	if last == null:
		return _run_value(ch, t)
	if t >= last.s1:
		# Held at a place that moves, as it moves ([member places])
		if last.law.has_place and last.law.name == "carry":
			var held: Variant = _held_at_place(last, next, t)
			if held != null:
				return held
		var end: Variant = last.end
		# A part that runs goes on running from where an act let it go: a clock set by hand keeps time after
		if end is float and _runs_of.has(ch):
			return float(end) + float(_run_value(ch, t)) - float(_run_value(ch, last.s1))
		if end is Transform3D:
			var next_e: Dictionary = next.e if next != null else {}
			# ...walked on to the next move by a member: a pen a hand keeps holding between two writes ([method _between])
			if next != null:
				var walked: Variant = _between(ch, last.e, next_e, t)
				if walked != null:
					return walked
			# A hand holding a thing up is never still ([method _held_up])
			var up := _held_up(ch, last.e, next_e, t)
			if up > 0.0:
				var dr: Array = Hands.drift(t, last.law.hand, up * Hands.HOLD_SWAY)
				var xe: Transform3D = end
				return Transform3D((dr[1] as Basis) * xe.basis, xe.origin + (dr[0] as Vector3))
		return end
	return _eval(last, t - last.t0, t)


## Channel [param ch]'s entries [param list] as a frame reads them ([Posed]): made once for each entry, and again where the list
## is another (a new plan, a twin's copies) or has grown.
func _posed_list(ch: String, list: Array) -> Array:
	var got: Variant = _posed_of.get(ch)
	if got is Array and is_same((got as Array)[0], list) and ((got as Array)[1] as Array).size() == list.size():
		return (got as Array)[1]
	var out: Array = []
	for e: Variant in list:
		out.append(Posed.of(self, e))
	_posed_of[ch] = [list, out]
	return out


## Entry [param e]'s law at [param tau] seconds into its act (show time [param T]): [method _eval] of an entry as it stands.
func _eval_entry(e: Dictionary, tau: float, T: float) -> Variant:
	return _eval(Posed.of(self, e), tau, T)


## Entry [param p]'s law at [param tau] seconds into its act (show time [param T]).
func _eval(p: Posed, tau: float, T: float) -> Variant:
	var law := p.law
	var d := maxf(p.t1 - p.t0, 1e-3)
	if law.is_pose:
		return _pose(p, tau, d, T)
	var from: Variant = p.from
	if from is Color:
		if law.name == "to":
			return WorkLaws.tint(law.tr, from, tau, d, T)
		var by := member_of(law.name)
		return by.work_color(p.e, tau, d, T) if by != null else (from as Color)
	return WorkLaws.scalar(law.tr, float(from), tau, d, T)


## A pose at [param tau] of [param d] seconds into its act: where the part or the thing is, in the set's
## space - as a held tool goes, from where it was (its entry's `from`). What posing finds is kept on the entry.
func _pose(p: Posed, tau: float, d: float, T: float) -> Transform3D:
	var e := p.e
	var law := p.law
	var tr := law.tr
	var t0 := p.t0
	var from: Transform3D = p.from
	# ...from a place that moves: wherever it is as the move goes ([member places])
	if law.has_from_place:
		var was: Variant = _place_at(law.from_place, T)
		if was is Transform3D:
			from = was
	var x0 := law.x0
	var wi := law.wi
	var q0 := law.q0
	var rel := from * x0.affine_inverse()
	var p_from := rel * q0
	var r_from := rel.basis.orthonormalized()
	var u := clampf(tau / maxf(d, 1e-6), 0.0, 1.0)
	var vars := {"t": tau, "u": u, "d": d, "T": T, "n": 0.0}
	var out := from
	match law.name:
		"carry":
			var w := law.between
			var lin := clampf((u - w.x) / maxf(w.y - w.x, 1e-6), 0.0, 1.0)
			var s := Hands.timing(lin)
			var to := _carried_to(law, q0, T)
			# ...back where it was built, as it was built, unless turned: a stopper laid on its side goes back in upright
			var r_to := law.turn if law.has_turn else (r_from if law.has_to else Basis.IDENTITY)
			if not law.has_to:
				r_to = _home_of(law, t0 + w.y * d).basis.orthonormalized() * r_to
			# ...or to a place that moves, turned as it is there, in the air: no room looked for, nothing set down
			var dest: Variant = _place_at(law.place, T) if law.has_place else null
			if dest is Transform3D:
				var at_place: Transform3D = dest
				r_to = (at_place.basis * x0.basis.inverse()).orthonormalized()
				to = at_place * (x0.affine_inverse() * q0)
				p.keep_room(Vector3.ZERO)
			# ...where there is room for it ([method _room]), as it will stand there - set down on what is under it first
			var pc := Time.get_ticks_usec() if profiling else 0
			if not p.has_room:
				var end0 := _rebuilt(r_to.orthonormalized(), to, q0, x0)
				if law.down:
					end0.origin.y += _settle(tr, end0, t0 + w.y * d)
				p.keep_room(_room(tr, end0, t0 + w.y * d))
				_spent("carry: room and set-down", pc)
			to += p.room
			# ...and laid as it rests where it is set down, never where it would tip or roll once let go ([method _lay])
			if law.down and law.has_to:
				if not p.has_lay:
					pc = Time.get_ticks_usec() if profiling else 0
					var end1 := _rebuilt(r_to.orthonormalized(), to, q0, x0)
					var low := _settle(tr, end1, t0 + w.y * d)
					end1.origin.y += low
					p.keep_lay(_lay(tr, end1, t0 + w.y * d) * Transform3D(Basis.IDENTITY, Vector3(0.0, low, 0.0)))
					_spent("carry: room and set-down", pc)
				var lay := p.lay
				if not lay.is_equal_approx(Transform3D(Basis.IDENTITY, lay.origin)):
					r_to = lay.basis * r_to.orthonormalized()
					to = lay * to
			# on through where the carry before it left it and where the one after takes it up ([method _chains])
			var m := p.m
			var h := (w.y - w.x) * d
			var ma := m[0] * h if m.size() == 2 else Vector3.ZERO
			var mb := m[1] * h if m.size() == 2 else Vector3.ZERO
			# As a hand carries it ([Hands]): minimum jerk, bowed a little to one side, lifted early and lowered late,
			# leaning with the hand's pull, and never quite still while it is off what it rests on
			var seed := law.hand
			var lift := law.lift * 0.01
			# ...and over what stands in its way, however low its lift was written ([method _clearance]) - looked for only once it
			# is on its way: at either end it is where it is set ([method Hands.carried] - no lift, no bow, no lean, no drift),
			# and every plan made works out where each carry ends, on the app's thread, a sentence at a time
			var going := lin > 0.0 and lin < 1.0
			if going:
				if not p.has_clear:
					pc = Time.get_ticks_usec() if profiling else 0
					p.keep_clear(_clearance(tr, p_from, to, ma, mb, r_from, r_to, q0, x0, seed, t0 + (w.x + w.y) * 0.5 * d))
					_spent("carry: way over", pc)
			lift = maxf(lift, p.clear if p.has_clear else 0.0)
			# ...up clear of what stands close round it before it goes, and down among what stands close where it goes last
			# ([method _rise_among], [method Hands.carried])
			if going:
				if not p.has_rise:
					pc = Time.get_ticks_usec() if profiling else 0
					p.keep_rise(Vector2(_rise_among(tr, from, t0 + w.x * d),
						_rise_among(tr, _rebuilt(r_to.orthonormalized(), to, q0, x0), t0 + w.y * d)))
					_spent("carry: rise among", pc)
			var rise := p.rise if p.has_rise else Vector2.ZERO
			lift = maxf(lift, maxf(rise.x, rise.y) + CLEAR_GAP)
			var pt := Hands.carried(p_from, to, ma, mb, lift, lin, seed, rise)
			var r := Basis(Quaternion(r_from).slerp(Quaternion(r_to.orthonormalized()), s))
			var lx := Hands.lean_x(lin)
			r = Hands.lean_of(Hands.carried(p_from, to, ma, mb, lift, lx + Hands.LEAN_DL, seed, rise),
				Hands.carried(p_from, to, ma, mb, lift, lx, seed, rise),
				Hands.carried(p_from, to, ma, mb, lift, lx - Hands.LEAN_DL, seed, rise), lin, h) * r
			var dr: Array = Hands.drift(T, seed, Hands.held(lin))
			out = _rebuilt((dr[1] as Basis) * r, pt + (dr[0] as Vector3), q0, x0)
			# Set down on what is under it: how far is found once, where it ends, and taken over the way there
			if law.down:
				if not p.has_down:
					pc = Time.get_ticks_usec() if profiling else 0
					p.keep_down(_settle(tr, _rebuilt(r_to.orthonormalized(), to, q0, x0), t0 + w.y * d))
					_spent("carry: room and set-down", pc)
				out.origin.y += p.down * s
		"follow":
			# Along a way its format draws ([member paths]), from its start to its end
			var way: Variant = paths.get(law.path)
			if way is Callable:
				out = (way as Callable).call(u, T)
		"buzz":
			# Shaken where it stands while it is on (a phone ringing in its row, rattling against its neighbors), still while it
			# is off; back where it was at the end
			if tau < d and fposmod(tau, maxf(law.on + law.off, 1e-3)) < law.on:
				var j := T * law.rate
				var m := law.shake * 0.01
				out = from.translated(Vector3(sin(j * 1.7) * m, 0.0, cos(j * 2.3) * m))
				out.basis = out.basis * Basis(Vector3.UP, deg_to_rad(sin(j * 3.1) * law.twist))
		"path":
			var keys := law.keys
			var at := law.key_at
			var turns := law.key_turn
			var last := keys.size() - 1
			var seed := law.hand
			var mk := p.m
			var r := r_from
			for i in range(last):
				if u >= at[i] and u <= at[i + 1]:
					var s := Hands.timing((u - at[i]) / maxf(at[i + 1] - at[i], 1e-6))
					var ra: Basis = turns[i] * r_from
					var rb: Basis = turns[i + 1] * r_from
					r = Basis(Quaternion(ra.orthonormalized()).slerp(Quaternion(rb.orthonormalized()), s))
					break
				if u > at[i + 1]:
					r = turns[i + 1] * r_from
			if u < at[0]:
				r = turns[0] * r_from
			# Its place goes on through its keys ([method _chains]: their slopes, a second's, to the act's whole), or eases
			# from each to the next - bowed between them as a hand goes ([method _path_at])
			var ats := law.key_at32
			var bys := law.key_by
			var pt := _path_along(ats, bys, mk, p_from, d, u, seed)
			# ...ending where there is room for it ([method _room]), the whole of its way bent there
			var win := law.window
			if not p.has_room:
				var rl: Basis = turns[last] * r_from
				p.keep_room(_room(tr, _rebuilt(rl, _path_at(keys, mk, p_from, d, win.y, seed), q0, x0), t0 + win.y * d))
			pt += p.room * Hands.timing(clampf((u - win.x) / maxf(win.y - win.x, 1e-6), 0.0, 1.0))
			# ...and over what stands in its way between its keys ([method _path_clearance])
			# ...looked for only between its first key and its last, where it lifts ([method Hands.lift_at] is none at a key)
			if u > at[0] and u < at[last]:
				if not p.has_clear_path:
					var pc := Time.get_ticks_usec() if profiling else 0
					p.keep_clear_path(_path_clearance(e, tr, keys, mk, p_from, r_from, d, q0, x0, seed))
					_spent("path: way over", pc)
			var cl := p.clear_path if p.has_clear_path else PackedFloat32Array()
			for i in range(mini(last, cl.size())):
				if cl[i] > 0.0 and u > at[i] and u < at[i + 1]:
					pt.y += cl[i] * Hands.lift_at((u - at[i]) / maxf(at[i + 1] - at[i], 1e-6))
			# ...leaning with the hand's pull, never quite still while it is held off what it rests on
			var lx := Hands.lean_x(u)
			r = Hands.lean_of(_path_along(ats, bys, mk, p_from, d, lx + Hands.LEAN_DL, seed),
				_path_along(ats, bys, mk, p_from, d, lx, seed), _path_along(ats, bys, mk, p_from, d, lx - Hands.LEAN_DL, seed), u,
				d) * r
			var dr: Array = Hands.drift(T, seed, Hands.held((u - win.x) / maxf(win.y - win.x, 1e-6)))
			out = _rebuilt((dr[1] as Basis) * r, pt + (dr[0] as Vector3), q0, x0)
		"drink":
			out = _drink_at(p, u, d, T, from, x0, q0)
		"circle", "rub":
			var c := place_of(law.around, q0, T)
			var pt := WorkLaws.point_at(tr, c, c if law.name == "rub" else null, q0, tau, d, T)
			if law.has_press:
				pt = _press(law.press, pt, law.gap, T)
			out = _rebuilt(r_from, pt, q0, x0)
		"aim":
			var a0 := x0 * law.tip_l
			var g0 := x0 * law.grip_l
			var A := _end_at(law.tip_end, a0, tau, d, T)
			var G := _end_at(law.grip_end, g0, tau, d, T)
			var v0 := (g0 - a0).normalized()
			var v := (G - A).normalized()
			var r := Basis(Quaternion(v0, v)) if v0.length() > 0.5 and v.length() > 0.5 and v0.dot(v) > -0.999 else Basis.IDENTITY
			var roll := deg_to_rad(WorkLaws.num(law.roll, vars))
			if absf(roll) > 1e-6 and v.length() > 0.5:
				r = Basis(v, roll) * r
			out = Transform3D(r, A - r * a0) * x0
		# A recorded motion: where it has its thing at this moment of it ([method track_at]), in the set's space
		"track":
			out = track_along(law.track_pos, law.track_rot, law.track_rate, tau)
		_:
			var by := member_of(law.name)
			out = by.work_pose(e, tau, d, T, from, x0, q0) if by != null else _pose_own(e, tau, d, T, from, x0, q0)
	if law.blends and tau < BLEND_IN and not _held_on(e):
		# A hand brings it there first: from where it was to where the law has it, over the first moment - lifted
		# in an arc, so it goes over a rim rather than through it, early, as a hand lifts a tool before it reaches
		var lin := tau / BLEND_IN
		var s := Hands.timing(lin)
		# ...lifted as far as what is under its way asks, as a carry is ([method _clearance], [method _entry_lift]) - never a set
		# height: from over its mortar, a pestle goes straight down into it; from beside it, it goes over the rim
		var lift := _entry_lift(p, from, d, x0, q0) * Hands.lift_at(lin) \
			* smoothstep(BLEND_NEAR.x, BLEND_NEAR.y, from.origin.distance_to(out.origin))
		# Resuming work inside one vessel needs no trip over its rim: a ladle left leaning in a pot and taken up to stir
		# is not raised out of it by this generic entry arc.
		var contact := law.tip_l if law.name == "aim" and wi >= 0 else x0.affine_inverse() * q0
		if _same_inside(from * contact, out * contact, T, wi):
			lift = 0.0
		# ...as a carry goes: about the part's own middle, never its node's origin, and lifted before it turns ([method
		# _turn_share])
		# - a big turn with a hand's whole lift. A tool turned about an origin far from its middle and lifted only as the way
		# asked would sweep through what it lies on.
		var rel_from := from * x0.affine_inverse()
		var rel_to := out * x0.affine_inverse()
		var q_from := Quaternion(rel_from.basis.orthonormalized())
		var q_to := Quaternion(rel_to.basis.orthonormalized())
		if lift > 0.0 or not _same_inside(from * contact, out * contact, T, wi):
			lift = maxf(lift, BLEND_LIFT * Hands.lift_at(lin) * smoothstep(BLEND_TURN.x, BLEND_TURN.y, q_from.angle_to(q_to)))
		var r := Basis(q_from.slerp(q_to, Hands.timing(_turn_share(lin))))
		out = _rebuilt(r, (rel_from * q0).lerp(rel_to * q0, s) + Vector3.UP * lift, q0, x0)
	var j := WorkLaws.jitter_of(tr, tau)
	if j != Vector3.ZERO:
		out.origin += j
	return out


## How high a hand lifts a tool it brings to its work (meters, the lift at the middle of the way): entry
## [param p]'s law where it has the tool once it is there ([constant BLEND_IN] in), from [param from] -
## what clearing the way there asks ([method _clearance]), found once an entry. ([param d] its act's length,
## [param x0] and [param q0] the part as built.)
func _entry_lift(p: Posed, from: Transform3D, d: float, x0: Transform3D, q0: Vector3) -> float:
	if not p.has_entry:
		# (kept first: the pose there asks again, and is told the least lift)
		p.keep_entry(BLEND_LIFT)
		var T := p.t0 + BLEND_IN
		var there := _pose(p, BLEND_IN, d, T)
		var rel_from := from * x0.affine_inverse()
		var rel_to := there * x0.affine_inverse()
		var pc := Time.get_ticks_usec() if profiling else 0
		var need := _clearance(p.law.tr, rel_from * q0, rel_to * q0, Vector3.ZERO, Vector3.ZERO,
			rel_from.basis.orthonormalized(), rel_to.basis.orthonormalized(), q0, x0, p.law.hand, p.t0)
		_spent("entry: way over", pc)
		p.keep_entry(need)
	return p.entry


## Whether two contact points are inside the same vessel, in the set's space. Used only for a tool's entry transition;
## a tool coming from outside still lifts over the rim, and collisions still constrain its whole surface.
func _same_inside(a: Vector3, b: Vector3, t: float, own: int) -> bool:
	if _insides_changed():
		_make_insides()
	for v: Variant in _insides:
		var iv := v as InsideView
		if own >= 0 and _within(iv.wi, own) == 1:
			continue
		# Read this work's poses, never the mutable solids' xf: live and a solver's twin run on different threads.
		var pose := (_thing_world(iv.oi, t) if iv.thing else _work_world(iv.oi, t)) * iv.local
		var inv := pose.affine_inverse()
		if _against_inside(iv.vessel, inv * a) and _against_inside(iv.vessel, inv * b):
			return true
	return false


## Whether the solver's vessels are others than [member _insides] was made from.
func _insides_changed() -> bool:
	return not is_same(_insides_of[0], _liquids_ref) or not is_same(_insides_of[1], _solids_ref) \
		or _insides.size() != _liquids_ref.size()


## [member _insides] made from the solver's vessels and solids.
func _make_insides() -> void:
	_insides = []
	for L: Variant in _liquids_ref:
		var sd: Dictionary = _solids_ref[int((L as Dictionary)["solid"])]
		var iv := InsideView.new()
		iv.wi = int(sd["wi"])
		iv.thing = String(sd["owner"]) == "t"
		iv.oi = int(sd["oi"])
		iv.local = sd["local"]
		iv.vessel = (L as Dictionary)["vessel"]
		_insides.append(iv)
	_insides_of = [_liquids_ref, _solids_ref]


## Whether point [param p] (a vessel's own space) is in [param vessel]'s inside - or against its wall, a few millimeters short of
## it ([constant INSIDE_NEAR]): a pestle leaning in its mortar has its tip against the wall, where the inside, inset from it, is
## not.
static func _against_inside(vessel: Vessel, p: Vector3) -> bool:
	if vessel.contains(p):
		return true
	var xz := Vector2(p.x, p.z)
	if xz.length() < 1e-5:
		return false
	var q := xz - xz.normalized() * minf(INSIDE_NEAR, xz.length())
	return vessel.contains(Vector3(q.x, p.y, q.y))


## A drink at [param u] of its act, [param d] seconds long: up off what it rests on and toward the lens until all of it has left
## the frame, held there while what is drunk goes, and back exactly where it stood, turned as it was. It is the hand that knows
## where the mouth is ([method _to_the_mouth]): nothing written says, so a drink is the same one word in any set under any lens.
func _drink_at(pe: Posed, u: float, d: float, T: float, from: Transform3D, x0: Transform3D, q0: Vector3) -> Transform3D:
	var tr := pe.law.tr
	var w := pe.law.between
	var lin := clampf((u - w.x) / maxf(w.y - w.x, 1e-6), 0.0, 1.0)
	var rel := from * x0.affine_inverse()
	var p_from := rel * q0
	var r_from := rel.basis.orthonormalized()
	var seed := pe.law.hand
	var law := pe.law
	if not law.has_box:
		law.keep_box(_box_of_track(tr, x0))
	var mouth := _mouth_for(law.box, q0)
	var r_at := Basis(eye.basis.x.normalized(), deg_to_rad(DRINK_TIP)) * r_from
	# ...over what stands in its way ([method _clearance]), as a carry goes
	if lin > 0.0 and lin < 1.0:
		if not pe.has_clear:
			var clear := _clearance(tr, p_from, mouth, Vector3.ZERO, Vector3.ZERO, r_from, r_at, q0, x0, seed, pe.t0
				+ (w.x + w.y) * 0.5 * d)
			# ...and over what the format has built where nothing an act moves meets it ([method _over_built])
			pe.keep_clear(maxf(clear, _over_built(tr, p_from, mouth, seed, q0, x0)))
	var lift := maxf(DRINK_LIFT, pe.clear if pe.has_clear else 0.0)
	var p := mouth
	var s := 1.0
	if lin < DRINK_UP:
		var x := lin / DRINK_UP
		p = Hands.carried(p_from, mouth, Vector3.ZERO, Vector3.ZERO, lift, x, seed)
		s = Hands.timing(x)
	elif lin > 1.0 - DRINK_UP:
		var x := (lin - (1.0 - DRINK_UP)) / DRINK_UP
		p = Hands.carried(mouth, p_from, Vector3.ZERO, Vector3.ZERO, lift, x, seed + 1)
		s = 1.0 - Hands.timing(x)
	var r := Basis(Quaternion(r_from).slerp(Quaternion(r_at.orthonormalized()), s))
	var dr: Array = Hands.drift(T, seed, Hands.held(lin))
	return _rebuilt((dr[1] as Basis) * r, p + (dr[0] as Vector3), q0, x0)


## How high the foot of what track [param tr] moves stands, where [param x0] builds it (meters).
func _lowest_under(tr: Dictionary, x0: Transform3D) -> float:
	var box: AABB
	if tr.has("_ti"):
		box = _world_rest_thing(int(tr["_ti"])) * ((things[int(tr["_ti"])] as Dictionary)["box"] as AABB)
	else:
		box = x0 * (((works[int(tr["_wi"])] as Dictionary)["w"] as Dictionary)["box"] as AABB)
	return box.position.y


## Where what is drunk from is held, its pivot [param q0] being where [param x0] builds it: close under the lens, all of it past
## the frame's foot however big it is. The lens sees as far down as its field does, so at [constant DRINK_FAR] along its axis the
## thing's middle goes as far below that as it reaches, measured square to the frame's edge.
func _to_the_mouth(tr: Dictionary, x0: Transform3D, q0: Vector3) -> Vector3:
	return _mouth_for(_box_of_track(tr, x0), q0)


## What track [param tr] moves, where [param x0] builds it: its box in the set's space as it stood.
func _box_of_track(tr: Dictionary, x0: Transform3D) -> AABB:
	if tr.has("_ti"):
		return _world_rest_thing(int(tr["_ti"])) * ((things[int(tr["_ti"])] as Dictionary)["box"] as AABB)
	return x0 * (((works[int(tr["_wi"])] as Dictionary)["w"] as Dictionary)["box"] as AABB)


## [method _to_the_mouth] of what fills [param box] (the set's space), its pivot at [param q0].
func _mouth_for(box: AABB, q0: Vector3) -> Vector3:
	var cam: Transform3D = eye
	var k := tan(deg_to_rad(eye_fov * 0.5))
	var reach := box.size.length() * 0.5 + DRINK_CLEAR
	var at := cam.origin + cam.basis * Vector3(0.0, -(DRINK_FAR * k + reach * sqrt(1.0 + k * k)), -DRINK_FAR)
	return at - (box.get_center() - q0)


## Where carry [param law] takes its pivot [param q0] (show time [param T]): its `to`, `by` past it - or by that much
## from where it was built.
func _carried_to(law: Law, q0: Vector3, T: float) -> Vector3:
	# ...one of a thing's parts carried in turn ([method _trips]) goes to its own place in the arrangement, as it stood in its
	# thing, turned as the thing is turned
	var off := Vector3.ZERO
	if law.has_trip and law.has_to:
		var r := law.turn if law.has_turn else Basis.IDENTITY
		off = r * (q0 - _world_rest_thing(law.trip).origin)
	return place_of(law.to, q0, T) + law.by * 0.01 + off if law.has_to else _home_of(law, T) * q0 + law.by * 0.01


## Home, for carry [param law] with no `to` (show time [param T]): for a thing, where it was built; for a
## part, where it was built in its thing, the thing as it stands now - a pestle put back goes into its
## mortar where the mortar is, never into the air or the wall where the mortar had stood. As a move from
## where it was built.
func _home_of(law: Law, T: float) -> Transform3D:
	if law.has_ti:
		return Transform3D.IDENTITY
	var wi := law.home_wi
	if wi < 0:
		return Transform3D.IDENTITY
	var ti := law.home_ti
	var home := _thing_world(ti, T) * _world_rest_thing(ti).affine_inverse()
	# ...on a twin posing for the format's solver, into the part it is a part of where that part really is: a rigid body the
	# format's solver set down a centimeter from where the acts put it ([member posed]) takes its stopper back where it is
	var pw := int(_parent_work.get(wi, -1))
	if pw >= 0 and posed.has(pw):
		var real: Transform3D = posed[pw]
		posed.erase(pw)
		var planned := _work_world(pw, T)
		posed[pw] = real
		home = real * planned.affine_inverse() * home
	return home


## How high a carry must lift to clear what stands under its way (meters, the lift at its highest):
## carry [param tr]'s thing or part, from pivot [param p_from] to [param to] turned from [param r_from] to
## [param r_to] ([param ma], [param mb], [param seed]: its way as [method Hands.carried] has it), looked
## at through the middle of its move where the hand has lifted it - its lowest point kept [constant
## CLEAR_GAP] over the highest thing under it there, at show time [param T]. A hand lifts a thing over
## what is in its way: the written lift is the least it rises, never what it must.
func _clearance(tr: Dictionary, p_from: Vector3, to: Vector3, ma: Vector3, mb: Vector3, r_from: Basis, r_to: Basis, q0: Vector3,
		x0: Transform3D, seed: int, T: float) -> float:
	var skip := int(tr.get("_ti", -1))
	var box: AABB = (things[skip] as Dictionary)["box"] if skip >= 0 \
		else (((works[int(tr["_wi"])] as Dictionary)["w"] as Dictionary).get("box", AABB()) as AABB)
	if box.size == Vector3.ZERO or p_from.distance_to(to) < CLEAR_FROM:
		return 0.0
	var need := 0.0
	var meshes := _meshes_at(skip, T, int(tr.get("_wi", -1)))
	for k in CLEAR_SAMPLES:
		var u := lerpf(CLEAR_SPAN.x, CLEAR_SPAN.y, float(k) / float(CLEAR_SAMPLES - 1))
		var shape := Hands.lift_at(u)
		if shape < CLEAR_SHAPE:
			continue
		var r := Basis(Quaternion(r_from.orthonormalized()).slerp(Quaternion(r_to.orthonormalized()), Hands.timing(u)))
		var x := _rebuilt(r, Hands.carried(p_from, to, ma, mb, 0.0, u, seed), q0, x0)
		var pl := _probes_of(x, box)
		var probes: Array = pl[0]
		var low := float(pl[1])
		var top := _top_under(probes, skip, T, int(tr.get("_wi", -1)), meshes)
		if top > -INF:
			need = maxf(need, (top + CLEAR_GAP - low) / shape)
	return minf(need, CLEAR_MOST)


## How high track [param tr]'s thing or part, posed [param x] at show time [param T], must rise straight before it goes across -
## or come down straight after - to clear what stands close round it (meters, its lowest point over the highest thing within
## [constant AMONG] of what it covers, and [constant CLEAR_GAP] more): a jar in a row, a vial in its rack. Nothing close, none.
func _rise_among(tr: Dictionary, x: Transform3D, T: float) -> float:
	var skip := int(tr.get("_ti", -1))
	var box: AABB = (things[skip] as Dictionary)["box"] if skip >= 0 \
		else (((works[int(tr["_wi"])] as Dictionary)["w"] as Dictionary).get("box", AABB()) as AABB)
	if box.size == Vector3.ZERO:
		return 0.0
	var pl := _probes_of(x, box.grow(AMONG))
	var top := _top_under(pl[0], skip, T, int(tr.get("_wi", -1)))
	var low := float(_probes_of(x, box)[1])
	return maxf(top + CLEAR_GAP - low, 0.0) if top > -INF and top > low + 0.002 else 0.0


## How high each stretch of a path must rise over what stands under its way (meters, at its middle): path
## entry [param e] of track [param tr], its [param keys] from pivot [param p_from] turned [param r_from],
## its slopes [param mk] ([method _chains]), [param d] seconds. A path's keys are where whoever wrote the acts
## sends it, and a hand going from one to the next goes over what is in between, as a carry's does
## ([method _clearance]) - a stretch shorter across than [constant CLEAR_FROM] (a lift, a lowering) is
## its own.
func _path_clearance(e: Dictionary, tr: Dictionary, keys: Array, mk: PackedVector3Array, p_from: Vector3, r_from: Basis, d: float,
		q0: Vector3, x0: Transform3D, seed: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(maxi(keys.size() - 1, 0))
	var skip := int(tr.get("_ti", -1))
	var box: AABB = (things[skip] as Dictionary)["box"] if skip >= 0 \
		else (((works[int(tr["_wi"])] as Dictionary)["w"] as Dictionary).get("box", AABB()) as AABB)
	if box.size == Vector3.ZERO:
		return out
	for i in range(keys.size() - 1):
		var k0: Dictionary = keys[i]
		var k1: Dictionary = keys[i + 1]
		var a := (k0.get("by", Vector3.ZERO) as Vector3) * 0.01
		var b := (k1.get("by", Vector3.ZERO) as Vector3) * 0.01
		if Vector2(b.x - a.x, b.z - a.z).length() < CLEAR_FROM:
			continue
		var need := 0.0
		for k in CLEAR_SAMPLES:
			var s := lerpf(CLEAR_SPAN.x, CLEAR_SPAN.y, float(k) / float(CLEAR_SAMPLES - 1))
			var shape := Hands.lift_at(s)
			if shape < CLEAR_SHAPE:
				continue
			var u := lerpf(float(k0["at"]), float(k1["at"]), s)
			var ra := Basis.from_euler((k0.get("turn", Vector3.ZERO) as Vector3) * (PI / 180.0)) * r_from
			var rb := Basis.from_euler((k1.get("turn", Vector3.ZERO) as Vector3) * (PI / 180.0)) * r_from
			var r := Basis(Quaternion(ra.orthonormalized()).slerp(Quaternion(rb.orthonormalized()), Hands.timing(s)))
			var x := _rebuilt(r, _path_at(keys, mk, p_from, d, u, seed), q0, x0)
			var pl := _probes_of(x, box)
			var probes: Array = pl[0]
			var low := float(pl[1])
			var top := _top_under(probes, skip, float(e["t0"]) + u * d, int(tr.get("_wi", -1)))
			if top > -INF:
				need = maxf(need, (top + CLEAR_GAP - low) / shape)
		out[i] = minf(need, CLEAR_MOST)
	return out


## The highest surface of any thing but [param skip] under any of [param probes] (meters, the set's space) at show time
## [param T], or -INF where nothing is: the set's ground is what a carry goes along, never in its way.
func _top_under(probes: Array, skip: int, T: float, skip_wi := -1, meshes: Variant = null) -> float:
	var top := -INF
	for m: Variant in (meshes if meshes != null else _meshes_at(skip, T, skip_wi)) as Array:
		var tm: TriangleMesh = (m as Array)[0]
		var back: Transform3D = (m as Array)[1]
		var down := (back.basis * Vector3.DOWN).normalized()
		for c: Variant in probes:
			if not _over(m, c):
				continue
			var hit: Dictionary = _ray(tm, back * Vector3((c as Vector3).x, CLEAR_FROM_Y, (c as Vector3).z), down)
			if not hit.is_empty():
				top = maxf(top, (back.affine_inverse() * (hit["position"] as Vector3)).y)
	return top


## What a ray down meets at show time [param T]: `[[its mesh, the set's space back to where it was
## built, its box there]]` - every thing but [param skip], and every free part where it is then ([method
## _part_mesh_of]), but the one moved ([param skip_wi]) and what is in it, or the thing moved whole's own.
## Posed once for all a search's points ([method _top_under], [method _settle]), not once a point of a foot.
func _meshes_at(skip: int, T: float, skip_wi := -1) -> Array:
	var out: Array = []
	for tj in things.size():
		if tj == skip:
			continue
		var tm := _mesh_of(tj)
		if tm != null:
			var back := Transform3D.IDENTITY if _still("t", tj) else _world_rest_thing(tj) * _thing_world(tj, T).affine_inverse()
			out.append([tm, back, back.affine_inverse() * ((things[tj] as Dictionary)["mesh_box"] as AABB)])
	for wi in works.size():
		var tm: Variant = (works[wi] as Dictionary).get("mesh")
		if tm == null or int((works[wi] as Dictionary)["thing"]) == skip or (skip_wi >= 0 and _within(wi, skip_wi) != 0):
			continue
		var back := Transform3D.IDENTITY if _still("w", wi) else (_rest["w%d:pose" % wi] as Transform3D) \
			* _work_world(wi, T).affine_inverse()
		out.append([tm, back, back.affine_inverse() * ((works[wi] as Dictionary)["mesh_box"] as AABB)])
	return out


## Room for it: how far to one side (meters, level) track [param tr]'s thing or part, its move ending at
## [param end] at show time [param T], is set so that it stands in nothing - the nearest place, in rings
## out from where it was sent ([constant ROOM_STEP]), where none of its own surface is [constant
## ROOM_DEEP] into a solid as the plan has that solid then; nothing where it was sent is clear, or
## nothing near is. What it is a part of or was built in is never in its way: a cork goes back into its
## jar, a pestle into its mortar, a ladle onto its rest. Measured on the solids' own fields ([member
## _solids_ref]), so a cup dipped into a bowl's hollow is clear of the bowl, where any box round the bowl
## is not. The acts say where, the hand finds room (next/table_physics.md): two acts
## that send things to the same spot do not hold each other back.
func _room(tr: Dictionary, end: Transform3D, T: float) -> Vector3:
	if _solids_ref.is_empty():
		return Vector3.ZERO
	# ...counted while profiling (a test's: a plan made again keeps what it found, [constant FOUND])
	if profiling:
		profile["rooms found"] = int(profile.get("rooms found", 0)) + 1
	var ch := String(tr["_ch"])
	var moved := end * (_rest.get(ch, Transform3D.IDENTITY) as Transform3D).affine_inverse()
	var own_t := int(tr.get("_ti", -1))
	var own_w := int(tr.get("_wi", -1))
	if tr.has("_gi"):
		own_w = int(((groups[int(tr["_gi"])] as Dictionary)["members"] as Array)[0])
	var home_t := own_t
	if home_t < 0 and own_w >= 0:
		home_t = int((works[own_w] as Dictionary)["thing"])
	var mine := PackedVector3Array()
	var others: Array = []
	for sd: Variant in _solids_ref:
		var d: Dictionary = sd
		if not d.has("field"):
			continue
		var wi := int(d["wi"])
		var is_mine := (own_t >= 0 and int(d["thing"]) == own_t and (wi < 0 or not _moved.has("w%d:pose" % wi))) \
			or (own_w >= 0 and _within(wi, own_w) == 1)
		if is_mine:
			var pose: Transform3D = moved \
				* (_world_rest_thing(int(d["oi"])) if String(d["owner"]) == "t"
				else (_rest["w%d:pose" % int(d["oi"])] as Transform3D)) * (d["local"] as Transform3D)
			var sp := (d["field"] as ShapeField).surface_points()
			for k in range(0, sp.size(), maxi(1, sp.size() / ROOM_POINTS)):
				mine.append(pose * sp[k])
			continue
		# ...never what it is a part of, or was built in: its thing's own body, the parts it hangs from
		if int(d["thing"]) == home_t and (String(d["owner"]) == "t" or (own_w >= 0 and _within(own_w, wi) != 0)):
			continue
		var at: Transform3D = (d["rest"] as Transform3D) if _still(String(d["owner"]), int(d["oi"])) \
			else (_thing_world(int(d["oi"]), T) if String(d["owner"]) == "t" else _work_world(int(d["oi"]), T)) \
				* (d["local"] as Transform3D)
		others.append([d["field"], at.affine_inverse(), at * (d["box"] as AABB)])
	if mine.is_empty() or others.is_empty():
		return Vector3.ZERO
	var reach := AABB(mine[0], Vector3.ZERO)
	for q in mine:
		reach = reach.expand(q)
	var near: Array = []
	for o: Variant in others:
		if ((o as Array)[2] as AABB).intersects(reach.grow(ROOM_MOST)):
			near.append(o)
	var count_in := func(off: Vector3) -> int:
		var n := 0
		for q in mine:
			var p: Vector3 = q + off
			for o: Variant in near:
				if ((o as Array)[2] as AABB).grow(0.001).has_point(p) \
					and ((o as Array)[0] as ShapeField).sample(((o as Array)[1] as Transform3D) * p).x < -ROOM_DEEP:
					n += 1
					break
		return n
	if int(count_in.call(Vector3.ZERO)) == 0:
		return Vector3.ZERO
	var ring := ROOM_STEP
	while ring <= ROOM_MOST + 1e-6:
		var n := maxi(8, int(ceil(TAU * ring / ROOM_STEP)))
		for k in n:
			var off := Vector3(cos(TAU * float(k) / float(n)), 0.0, sin(TAU * float(k) / float(n))) * ring
			if int(count_in.call(off)) == 0:
				# ...and a little further: a hand setting a thing beside another leaves it room, its bow and sway a few
				# millimeters
				return off * ((ring + ROOM_SPARE) / ring)
		ring += ROOM_STEP
	return Vector3.ZERO


## How far a thing set down rises or falls to rest on what is under it (carry's `down`, [constant
## Motions.LAWS]): [param tr]'s thing or part, posed [param x], its lowest point brought onto the set's
## ground or onto the highest thing under it where that thing is at show time [param T] (meters).
func _settle(tr: Dictionary, x: Transform3D, T: float) -> float:
	var skip := int(tr.get("_ti", -1))
	var box: AABB = (things[skip] as Dictionary)["box"] if skip >= 0 \
		else (((works[int(tr["_wi"])] as Dictionary)["w"] as Dictionary).get("box", AABB()) as AABB)
	var low := INF
	var top := -INF
	var probes: Array = [x * box.get_center()]
	for i in 8:
		var c := x * box.get_endpoint(i)
		low = minf(low, c.y)
		top = maxf(top, c.y)
		probes.append(c)
	# Its foot, never its box: what it stands on is what is under its own lowest surface - a round
	# mortar's box corners stand out past its base, over the edge of what is beside it
	var foot := _foot(tr, x)
	if not foot.is_empty():
		probes = foot
		low = INF
		for c: Variant in foot:
			low = minf(low, (c as Vector3).y)
	var under := 0.0
	var own_wi := int(tr.get("_wi", -1))
	# ...each thing, and each free part where it is then ([method _part_mesh_of]: a jar set down beside another fetched on its
	# own), posed once, then met by every point of the foot
	var meshes := _meshes_at(skip, T, own_wi)
	for c: Variant in probes:
		var from := Vector3((c as Vector3).x, top + 0.02, (c as Vector3).z)
		for m: Variant in meshes:
			if not _over(m, c):
				continue
			var back: Transform3D = (m as Array)[1]
			var hit: Dictionary = _ray((m as Array)[0], back * from, (back.basis * Vector3.DOWN).normalized())
			if not hit.is_empty():
				var y := (back.affine_inverse() * (hit["position"] as Vector3)).y
				if y < top:
					under = maxf(under, y)
	return under - low + SET_GAP


## How a thing set down at [param x] (track [param tr]'s thing or part, its lowest point on what is under it, show time [param T])
## comes to rest there: turned about the point or edge it touches until its middle of mass is over what holds it up - a pestle
## laid on its side comes down on its head and the end of its handle, as a careful hand lays it. Only on the set's ground with
## nothing under any of it (what is set on another thing settles as the format's solver has it); the identity where it stands as
## it is.
func _lay(tr: Dictionary, x: Transform3D, T: float) -> Transform3D:
	var pts := _own_points(tr, x)
	if pts.size() < 3:
		return Transform3D.IDENTITY
	var ch := String(tr["_ch"])
	if not _middle_of.has(ch):
		_middle_of[ch] = _middle_built(tr)
	var mid: Variant = _middle_of[ch]
	if mid == null:
		return Transform3D.IDENTITY
	var moved := x * (_rest.get(ch, Transform3D.IDENTITY) as Transform3D).affine_inverse()
	var c: Vector3 = moved * (mid as Vector3)
	var ground := INF
	for p in pts:
		ground = minf(ground, p.y)
	# ...on the set's ground, nothing under any of it: what it would come down on is that one level surface
	if absf(ground - SET_GAP) > LAY_TOUCH:
		return Transform3D.IDENTITY
	var skip := int(tr.get("_ti", -1))
	var meshes := _meshes_at(skip, T, int(tr.get("_wi", -1)))
	var box := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		box = box.expand(p)
	for k in 9:
		var at := Vector3(lerpf(box.position.x, box.end.x, float(k % 3) * 0.5), box.end.y + 0.02,
			lerpf(box.position.z, box.end.z, float(k / 3) * 0.5))
		var under := 0.0
		for m: Variant in meshes:
			if not _over(m, at):
				continue
			var back: Transform3D = (m as Array)[1]
			var hit: Dictionary = _ray((m as Array)[0], back * at, (back.basis * Vector3.DOWN).normalized())
			if not hit.is_empty():
				under = maxf(under, (back.affine_inverse() * (hit["position"] as Vector3)).y)
		if under > LAY_TOUCH:
			return Transform3D.IDENTITY
	var lay := Transform3D.IDENTITY
	for _turn in 8:
		var now := PackedVector3Array()
		for p in pts:
			now.append(lay * p)
		var cc := lay * c
		var touching := PackedVector3Array()
		for p in now:
			if p.y < ground + LAY_TOUCH:
				touching.append(p)
		var axis := _tip_axis(touching, cc)
		if axis.is_empty():
			break
		var a: Vector3 = axis[0]
		var k: Vector3 = axis[1]
		# ...as far as the next of its points comes down onto the surface
		var turn := LAY_MOST
		for p in now:
			var r := p - a
			var along := k * r.dot(k)
			var perp := r - along
			if perp.length() < LAY_TOUCH:
				continue
			# the first turn that brings it down: stepped, then halved
			var step := 0.02
			var th := step
			while th <= LAY_MOST and (a + along + perp.rotated(k, th)).y > ground:
				th += step
			if th > LAY_MOST:
				continue
			var lo := th - step
			var hi := th
			for _h in 10:
				var mid_th := (lo + hi) * 0.5
				if (a + along + perp.rotated(k, mid_th)).y > ground:
					lo = mid_th
				else:
					hi = mid_th
			turn = minf(turn, lo)
		if turn <= 1e-5:
			break
		lay = Transform3D(Basis(k, turn), a - Basis(k, turn) * a) * lay
	return lay


## Points of track [param tr]'s thing's or part's own surfaces ([method _foot]'s), posed [param x]: at most [constant LAY_POINTS].
func _own_points(tr: Dictionary, x: Transform3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	if _solids_ref.is_empty():
		return out
	var ch := String(tr["_ch"])
	var moved := x * (_rest.get(ch, Transform3D.IDENTITY) as Transform3D).affine_inverse()
	var own_t := int(tr.get("_ti", -1))
	var own_w := int(tr.get("_wi", -1))
	if tr.has("_gi"):
		own_w = int(((groups[int(tr["_gi"])] as Dictionary)["members"] as Array)[0])
	for sd: Variant in _solids_ref:
		var d: Dictionary = sd
		if not d.has("field"):
			continue
		var mine := (own_t >= 0 and int(d["thing"]) == own_t
			and (int(d["wi"]) < 0 or not _moved.has("w%d:pose" % int(d["wi"])))) \
			or (own_w >= 0 and _within(int(d["wi"]), own_w) == 1)
		if not mine:
			continue
		var pose: Transform3D = moved \
			* (_world_rest_thing(int(d["oi"])) if String(d["owner"]) == "t"
			else (_rest["w%d:pose" % int(d["oi"])] as Transform3D)) * (d["local"] as Transform3D)
		var sp: PackedVector3Array = (d["field"] as ShapeField).surface_points()
		for k in range(0, sp.size(), maxi(1, sp.size() / 160)):
			out.append(pose * sp[k])
	# ...a few hundred in all, however many parts it has
	if out.size() > LAY_POINTS:
		var few := PackedVector3Array()
		var every := float(out.size()) / float(LAY_POINTS)
		for k in LAY_POINTS:
			few.append(out[int(float(k) * every)])
		return few
	return out


## Track [param tr]'s thing's or part's middle of mass as built (the set's space): its solids' insides, sampled - null where none
## is.
func _middle_built(tr: Dictionary) -> Variant:
	var own_t := int(tr.get("_ti", -1))
	var own_w := int(tr.get("_wi", -1))
	if tr.has("_gi"):
		own_w = int(((groups[int(tr["_gi"])] as Dictionary)["members"] as Array)[0])
	var sum := Vector3.ZERO
	var weight := 0.0
	for sd: Variant in _solids_ref:
		var d: Dictionary = sd
		if not d.has("field"):
			continue
		var mine := (own_t >= 0 and int(d["thing"]) == own_t
			and (int(d["wi"]) < 0 or not _moved.has("w%d:pose" % int(d["wi"])))) \
			or (own_w >= 0 and _within(int(d["wi"]), own_w) == 1)
		if not mine:
			continue
		var pose: Transform3D = (_world_rest_thing(int(d["oi"])) if String(d["owner"]) == "t"
			else (_rest["w%d:pose" % int(d["oi"])] as Transform3D)) * (d["local"] as Transform3D)
		var box: AABB = d["box"]
		var f: ShapeField = d["field"]
		var cell := box.size * pose.basis.get_scale() / 8.0
		var each := absf(cell.x * cell.y * cell.z)
		for i in 8:
			for j in 8:
				for k in 8:
					var q := box.position + box.size \
						* Vector3((float(i) + 0.5) / 8.0, (float(j) + 0.5) / 8.0, (float(k) + 0.5) / 8.0)
					if f.sample(q).x < 0.0:
						sum += pose * q * each
						weight += each
	if weight <= 0.0:
		return null
	return sum / weight


## Where track [param tr]'s thing or part stands, posed [param x]: the points of its own surfaces within [constant FOOT]
## of its lowest ([method ShapeField.surface_points]) - none where the solver's solids are not to hand.
func _foot(tr: Dictionary, x: Transform3D) -> Array:
	if _solids_ref.is_empty():
		return []
	var ch := String(tr["_ch"])
	var moved := x * (_rest.get(ch, Transform3D.IDENTITY) as Transform3D).affine_inverse()
	var own_t := int(tr.get("_ti", -1))
	var own_w := int(tr.get("_wi", -1))
	if tr.has("_gi"):
		own_w = int(((groups[int(tr["_gi"])] as Dictionary)["members"] as Array)[0])
	var pts: Array = []
	var low := INF
	for sd: Variant in _solids_ref:
		var d: Dictionary = sd
		if not d.has("field"):
			continue
		var mine := (own_t >= 0 and int(d["thing"]) == own_t
			and (int(d["wi"]) < 0 or not _moved.has("w%d:pose" % int(d["wi"])))) \
			or (own_w >= 0 and _within(int(d["wi"]), own_w) == 1)
		if not mine:
			continue
		var pose: Transform3D = moved \
			* (_world_rest_thing(int(d["oi"])) if String(d["owner"]) == "t"
			else (_rest["w%d:pose" % int(d["oi"])] as Transform3D)) * (d["local"] as Transform3D)
		for q in (d["field"] as ShapeField).surface_points():
			var p := pose * (q as Vector3)
			pts.append(p)
			low = minf(low, p.y)
	var out: Array = []
	for p: Variant in pts:
		if (p as Vector3).y <= low + FOOT:
			out.append(p)
	return out


## A point of an aim ([param end]) where its law has it: round its middle, at its place, or along its keys
## from [param rest] - pressed onto what it names.
func _end_at(end: AimEnd, rest: Vector3, tau: float, d: float, T: float) -> Vector3:
	var c := place_of(end.around, rest, T) if end.has_around else rest
	var fixed: Variant = place_of(end.at, rest, T) if end.has_at else null
	var p := WorkLaws.point_at(end.src, c, fixed, rest, tau, d, T)
	if end.has_press:
		p = _press(end.press, p, end.gap, T)
	return p


## The members told of the reading's placed schedule [param sched] before the acts are placed in beats under it (a game played
## along: [BeatsPart]).
func before_scheduling(sched: Array) -> void:
	for m in members:
		m.work_before_scheduling(sched)


## The beat a reading's action [param a] begins (its passage's acts run under it): the action's own `beat`, "" for none.
func beat_of(a: Dictionary) -> String:
	for m in members:
		var beat: Variant = m.work_beat_of(a)
		if beat != null:
			return String(beat)
	return String(a.get("beat", ""))


## The event of a session a reading's action [param a] names (its id: a game's dice thrown, a figure moved), as its members say
## ([method WorkMember.work_event_of]); null for none.
func event_of(a: Dictionary) -> Variant:
	for m in members:
		var id: Variant = m.work_event_of(a)
		if id != null:
			return int(id)
	return null


## Whether act [param a]'s hand works alone - one thing at a time, its acts one after another ([constant HAND_ALONE]), and once
## begun never hurried: none.
func _hand_alone(a: Dictionary) -> bool:
	return members.any(func(m: WorkMember) -> bool: return m.work_hand_alone(a))


## How long a hand rests a thing it laid down before its next move (seconds): it lets go and takes it up again, never one curve
## through what it lies on.
func _laid_rest() -> float:
	for m in members:
		var rest: Variant = m.work_laid_rest()
		if rest != null:
			return float(rest)
	return LAID_REST


## A number a person judged for this show by its key ([method WorkMember.work_tuned]), else [param fallback].
func tuned(key: String, fallback: float) -> float:
	for m in members:
		var v: Variant = m.work_tuned(key)
		if v != null:
			return float(v)
	return fallback


## What the set's skins are painted with, as the first member that hands it says ([method WorkMember.work_painting]); {} none.
func painting() -> Dictionary:
	for m in members:
		var v: Variant = m.work_painting()
		if v != null:
			return v
	return {}


## What TeX laid out of what the work writes, and its hand's seed, as the first member that hands it says ([method
## WorkMember.work_ink]); {} none.
func ink() -> Dictionary:
	for m in members:
		var v: Variant = m.work_ink()
		if v != null:
			return v
	return {}


## The stage the air's bursts are drawn on, as the first member that hands it says ([method WorkMember.work_air_stage]); {} none.
func air_stage() -> Dictionary:
	for m in members:
		var v: Variant = m.work_air_stage()
		if v != null:
			return v
	return {}


## The wind over the set, as the first member that hands it says ([method WorkMember.work_wind]); {} still air.
func wind() -> Dictionary:
	for m in members:
		var v: Variant = m.work_wind()
		if v != null:
			return v
	return {}


## The box of what the set stands on, as the first member that hands it says ([method WorkMember.work_ground_box]); null none.
func ground_box() -> Variant:
	for m in members:
		var v: Variant = m.work_ground_box()
		if v != null:
			return v
	return null


## A breath for the app's thread in a long loop of a set built on a worker: each member's ([method WorkMember.work_breathe]).
func breathe() -> void:
	for m in members:
		m.work_breathe()


## What the format lays out from the acts as they now run (what is built, step by step), the plan made at [param now].
func _after_scheduling(now: float) -> void:
	for m in members:
		m.work_after_scheduling(now)


## Whether part [param wi] changes all the time for a reason only the format knows (written on): a member says so.
func _restless_own(wi: int) -> bool:
	for m in members:
		if m.work_restless(wi):
			return true
	return false


## The format's own each frame at [param t]: first what runs beside the work ([param solver] false), then its solver drawn as far
## as this moment ([param solver] true), before any thing is posed.
func _tick_before(t: float, solver: bool) -> void:
	for m in members:
		m.work_tick(t, solver)


## Whether the format's solver moves what [param key] names (-1 - a thing, else a part) whether or not an act does: never.
func _solver_moves(key: int) -> bool:
	for m in members:
		if m.work_moves(key):
			return true
	return false


## Where the format's solver has thing [param ti] at [param t], null where the acts' own pose stands: always theirs.
func _solved_thing(ti: int, t: float) -> Variant:
	for m in members:
		var got: Variant = m.work_solved_thing(ti, t)
		if got != null:
			return got
	return null


## What says the solver's state changed, so every part is posed again: nothing.
func _solver_token() -> Variant:
	for m in members:
		var got: Variant = m.work_token()
		if got != null:
			return got
	return null


## How full the format's solver keeps what is in part [param wi] at [param t], -1 for nothing it keeps.
func _solved_fill(wi: int, t: float) -> float:
	for m in members:
		var got := m.work_fill(wi, t)
		if got >= 0.0:
			return got
	return -1.0


## Where the format's solver has free part [param wi] at [param t], null where the work's own pose stands.
func _solved_part(wi: int, t: float) -> Variant:
	for m in members:
		var got: Variant = m.work_solved_part(wi, t)
		if got != null:
			return got
	return null


## Whether what the format's solver has part [param wi] as is as it was last drawn: every member says so.
func _solver_settled(wi: int, t: float) -> bool:
	for m in members:
		if not m.work_settled(wi, t):
			return false
	return true


## The format's own on part [param wi] as it is posed at [param t] ([param kept]: how full its solver keeps it, -1 none).
func _pose_work_own(_wi: int, _t: float, _kept: float) -> void:
	pass


## The format's own after the things are posed at [param t].
func _tick_after(_t: float) -> void:
	pass


## A frame poses only what can have changed ([method _settled]): every part after a jump in show time
## longer than QUIET_JUMP (seconds - a scrub, a seek), and a part from QUIET_EDGE before a move of it to
## twice that after it, so its last value is drawn.
const QUIET_JUMP := 0.25
const QUIET_EDGE := 0.05
## How heavy what is set down is ([method set_down]): the share of a thing's box that is its stuff - a
## whole thing mostly hollow (a jar, a pot), a part of one mostly solid (a stopper, a pestle).
const HOLLOW := 0.25
const SOLID := 0.6
## The check of an act ([method check]): where its rehearsal begins (seconds; every picture of the work rehearses from there too,
## so what one solved the next takes up), the moments it is looked at, the most points of a moving thing tried, and how far
## through the set's ground a point may go before it is through it (meters).
const REHEARSAL := 10.0
## What a hand lays down rests: before the same thing's next move, LAID_REST seconds - a hand lets go and
## takes it up again, never one curve through what it lies on. Laid: set `down`, or brought by its last move to
## where its lowest point is within LAID_NEAR of the set's ground ([method _laid_by]). A thing lowered in
## the air (a jar coming down over a pot, to pour) goes straight on.
const LAID_REST := 1.2
## While an act is checked ([method check]), a part the work picks up is where the acts put it, never
## where the format's solver stopped it: what whoever wrote the acts is told passes through something is what its acts
## would put through it.
var _planned := false
var _last_t := -INF
var _last_planned := false
var _last_token: Variant = null
var begun := {}               # act name -> [t0, t1]: begun, and never moved again (placed by [BeatsPart])
var last_now := -INF          # when the plan in force was made ([method place_runs])
var _plan_key := ""


## When each act runs, placed by the format itself ([param out]: `[{i, t0, t1}]`, each act's index into [member acts] and when
## it runs) - a desk that acts in the rests its voice leaves, a table's beats under its words ([BeatsPart]). As
## ever: a plan the same as the last changes nothing; [param now], what has begun by then.
func place_runs(out: Array, now: float) -> void:
	var placed := out.duplicate()
	placed.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t0"]) < float(y["t0"]))
	last_now = now
	var key := str(placed.map(func(r: Dictionary) -> Vector3: return Vector3(float(r["i"]), float(r["t0"]), float(r["t1"]))))
	if key == _plan_key:
		return
	_plan_key = key
	runs = placed
	_after_scheduling(now)
	_timelines()


## Place [param name] at show time [param T] ([member places]): its transform, null where no such place is.
func _place_at(name: String, T: float) -> Variant:
	var c: Variant = places.get(name)
	return (c as Callable).call(T) if c is Callable else null


## Held at the place a carry [param e] took its thing to, at [param t] (until [param next] takes it): the place as it is now,
## the hand holding it drifting as it settles there and easing still before the next act - null where the place is gone.
func _held_at_place(e: Posed, next: Posed, t: float) -> Variant:
	var at: Variant = _place_at(e.law.place, t)
	if not (at is Transform3D):
		return null
	if e.law.rests:
		return at
	var up := smoothstep(0.0, PLACE_HOLD_IN, t - e.s1)
	if next != null:
		up *= smoothstep(0.0, PLACE_HOLD_IN, next.s0 - t)
	var dr: Array = Hands.drift(t, e.law.hand, up * Hands.HOLD_SWAY)
	var x: Transform3D = at
	return Transform3D((dr[1] as Basis) * x.basis, x.origin + (dr[0] as Vector3))


## The channels act [param a] works: each track's.
static func _channels_of(a: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for t: Variant in a["tracks"]:
		var tr: Dictionary = t
		# ...one hand on what is being built: its acts go one after another
		var chs: Array = [String(tr.get("_busy", tr.get("_ch", "")))]
		for ch: Variant in chs:
			if not String(ch).is_empty() and not out.has(ch):
				out.append(ch)
	return out


## A schedule of its own, for a picture of the work with no reading under it ([TablePreview]): every act
## one after another from [param from] (seconds), at its own length, beat by beat in the reading's order.
## `{name: [t0, t1]}`.
func rehearse(from: float) -> Dictionary:
	var order: Array = ["intro"]
	var n := 0
	for a: Variant in acts:
		if String((a as Dictionary)["beat"]).is_valid_int():
			n = maxi(n, int((a as Dictionary)["beat"]))
	for k in range(1, n + 1):
		order.append(str(k))
	order.append("close")
	var out: Array = []
	var times := {}
	var t := from
	var rests := {}           # channel -> when what lies there may be taken up again ([constant LAID_REST])
	for beat: Variant in order:
		for i in acts.size():
			var a: Dictionary = acts[i]
			if String(a["beat"]) != String(beat):
				continue
			var len := float(a["_natural"]) if a.has("_natural") else (UNDER_GUESS if bool(a["under"]) else float(a["length"]))
			for ch in _channels_of(a):
				t = maxf(t, float(rests.get(ch, -INF)))
			out.append({"i": i, "t0": t, "t1": t + len})
			times[String(a["name"])] = [t, t + len]
			t += len
			for ch: Variant in _laid_by(i):
				rests[ch] = t + _laid_rest()
	# ...the same rehearsal as stands, nothing made again: each act a call checks would rebuild every channel's timeline
	var key := "rehearsed %f" % from
	if key == _plan_key and out == runs:
		return times
	runs = out
	_plan_key = key
	_after_scheduling(-INF)
	_timelines()
	return times


## The rehearsal every picture of the work is taken on ([method check], [TablePreview]): from [constant REHEARSAL].
func rehearsed() -> Dictionary:
	return rehearse(REHEARSAL)


## Everything the work moves, at show time [param t]: whole things, then their parts, then what smokes and
## pours and bursts, and every liquid's surface.
func tick(t: float) -> void:
	_tick_before(t, false)
	if things.is_empty():
		return
	var c := Time.get_ticks_usec() if profiling else 0
	# What the format's own solver has, as far as this moment - first, since a thing an act moves is drawn where it has it
	_tick_before(t, true)
	c = _spent("physics drawn", c)
	# What moved this frame: -1 - a thing, or a part. A node takes what hangs from it, in the picture, and what the solver has
	# elsewhere is posed against it again (below)
	var stirred := {}
	for ti in things.size():
		var tv := _thing_view(ti)
		var ch := tv.ch_pose
		if not _moved.has(ch) and not _solver_moves(-1 - ti):
			continue
		var node: Node3D = tv.node
		# ...where the solver has it, a rigid body () - the acts' own pose while an act is
		# checked, or where the solver has not got to while the work moves it
		var baked: Variant = _solved_thing(ti, t)
		var x := _parent_world(node).affine_inverse() \
			* ((baked as Transform3D) if baked != null else (value(ch, t) as Transform3D))
		if not node.transform.is_equal_approx(x):
			stirred[-1 - ti] = true
		node.transform = x
	c = _spent("things posed", c)
	# ...and its loose parts and the parts it picks up posed by it ([method _pose_work]) - only what can
	# have changed ([method _settled]): of a set's hundreds of parts a frame finds a few moving. After
	# a jump in time, a new plan or a check, every one.
	var full: bool = _full or absf(t - _last_t) > QUIET_JUMP or _planned != _last_planned or _solver_token() != _last_token
	_full = false
	_last_t = t
	_last_planned = _planned
	_last_token = _solver_token()
	# ...and whatever hangs from what moved: a free part's node hangs from its thing's, and is where the
	# solver has it only as it is posed against that node. [method _settled] asks of the moves written on the
	# thing, and its body moves outside them too - let go and falling, swaying in a hold, catching up - so
	# a part at rest would be dragged along in the picture, the solver never moving it, until the next pose
	# took it back. Parents first, so each is posed against where its parent is now.
	for wi in _order_of_posing():
		var v := _view(wi)
		var pw := int(_parent_work.get(wi, -1))
		var above: bool = stirred.has(-1 - v.ti) or (pw >= 0 and stirred.has(pw))
		if full or (above and v.free) or not _settled(wi, t):
			var node := v.node
			var was: Transform3D = node.transform
			_pose_work(wi, t)
			if above or not node.transform.is_equal_approx(was):
				stirred[wi] = true
		elif above:
			stirred[wi] = true
	c = _spent("parts posed", c)
	# ...what follows show time on its own: a liquid's surface, copies glowing apart ([member _timed])
	for m: Variant in _timed:
		(m as ShaderMaterial).set_shader_parameter("show_time", t)
	_tick_after(t)
	for m in members:
		m.work_tick_after(t)
	_spent("the format's own", c)


## Whether work [param wi] is drawn as it is at [param t] already ([method tick]): no channel it is posed
## by - its own, its copies', the parts it hangs from, its thing's when it is free - has a move at
## [param t] (a little either side, so a move's last value is drawn), none of them runs all the time, it
## swings, hangs from a swing or is written on by no one - and what the format's solver has it as (a body's
## pose, a loose thing's, whether it is whole, a liquid's fill) is what was drawn last.
func _settled(wi: int, t: float) -> bool:
	if not _quiet_spans.has(wi):
		_quiet_spans[wi] = _spans_for(wi)
	var spans: Variant = _quiet_spans[wi]
	if spans == null:
		return false
	for sp in (spans as PackedVector2Array):
		if t >= sp.x and t <= sp.y:
			return false
	return _solver_settled(wi, t)


## The stretches of show time over which work [param wi] may change as the work poses it ([method _settled]) - or null when it may
## at any time (a part that runs, swings, hangs from a swing or is written on).
func _spans_for(wi: int) -> Variant:
	if swings.has(wi) or hung.has(wi) or _restless_own(wi):
		return null
	var wk: Dictionary = works[wi]
	var chans: Array = []
	for k: Variant in ["pose", "fill", "grow", "shown", "tint", "glow", "boil", "written", "angle", "offset"]:
		chans.append("w%d:%s" % [wi, k])
	if _group_of.has(wi):
		chans.append("g%d:pose" % int(_group_of[wi]))
	var c := int(_parent_work.get(wi, -1))
	while c >= 0:
		chans.append_array(["w%d:pose" % c, "w%d:angle" % c, "w%d:offset" % c])
		if swings.has(c):
			return null
		c = int(_parent_work.get(c, -1))
	if String(wk["kind"]) == "free":
		chans.append("t%d:pose" % int(wk["thing"]))
	var out := PackedVector2Array()
	for ch: Variant in chans:
		if _runs_of.has(ch):
			return null
		for e: Variant in _chan.get(ch, []):
			out.append(Vector2(float((e as Dictionary)["s0"]) - QUIET_EDGE, float((e as Dictionary)["s1"]) + QUIET_EDGE * 2.0))
	return out


## Work [param wi] as it is at [param t]: its joint, its fill and growth, whether it shows, its color and glow.
func _pose_work(wi: int, t: float) -> void:
	var v := _view(wi)
	var node := v.node
	var base := v.base
	var fill := float(value(v.ch_fill, t))
	var grow := float(value(v.ch_grow, t))
	# A liquid the format's solver keeps is as full as it is, its surface cut level: never scaled
	var kept := _solved_fill(wi, t)
	if kept >= 0.0:
		fill = 1.0 if kept > 1e-9 else 0.0
	var s := Transform3D.IDENTITY
	if kept < 0.0 and (not is_equal_approx(fill, 1.0) or not is_equal_approx(grow, 1.0)):
		var k := maxf(grow, 0.0005)
		s = Transform3D(Basis.from_scale(Vector3(k, k * maxf(fill, 0.0005), k)), base) * Transform3D(Basis.IDENTITY, -base)
	var j := Transform3D.IDENTITY
	if v.free:
		# moved by the work where the work moved it - a copy as its set is moved, from where the set stood, and a part
		# left in its thing riding it ([method _work_world]) - or where the format's solver has it, held or let go: a LOOSE thing,
		# or a part the work picks up, a rigid body 
		var baked: Variant = _solved_part(wi, t)
		if baked != null:
			j = _parent_world(node).affine_inverse() * (baked as Transform3D)
		elif _part_moves(wi):
			j = _parent_world(node).affine_inverse() * _work_world(wi, t)
	else:
		j = _joint(wi, t)
	node.transform = j * s
	node.visible = float(value(v.ch_shown, t)) > 0.5 and grow > 0.001 and fill > 0.001
	_pose_work_own(wi, t, kept)
	for m in members:
		m.work_pose_part(wi, t, kept)
	var mats := v.mats
	if not mats.is_empty():
		var tint: Variant = value(v.ch_tint, t)
		var glow := float(value(v.ch_glow, t))
		var boil := float(value(v.ch_boil, t))
		for m: Variant in mats:
			var mat := m as ShaderMaterial
			if tint is Color:
				mat.set_shader_parameter("color", tint)
				# ...and how clouded what is in it is, by what is rinsed in it ([method WorkPaint.cloud_at]: the rest of its
				# alpha)
				mat.set_shader_parameter("murk", 1.0 - (tint as Color).a)
			mat.set_shader_parameter("glow", glow)
			mat.set_shader_parameter("boil", boil)


## What is set down from show time [param t0] up to [param t1]: each carry `down` that ends then, `{t, at (the set's
## space), mass (kilograms, about), kind (its material's), size (meters, its widest)}`.
func set_down(t0: float, t1: float) -> Array:
	var out: Array = []
	for ch: Variant in _chan:
		if not String(ch).ends_with(":pose"):
			continue
		for e: Variant in _chan[ch]:
			var tr: Dictionary = (e as Dictionary)["track"]
			var land := float((e as Dictionary)["s1"])
			if land < t0 or land >= t1 or String(tr["law"]) != "carry" or not bool(tr.get("down", false)):
				continue
			out.append(_heft(tr, land))
	return out


## How heavy what track [param tr] moves is, what it is made of and how big, where it is at [param T] ([method set_down]).
## A whole thing is reckoned mostly hollow (a jar, a pot), a part mostly solid (a stopper, a pestle).
func _heft(tr: Dictionary, T: float) -> Dictionary:
	var box: AABB
	var at: Vector3
	var code := 0
	var solid := HOLLOW
	var n := 1
	if tr.has("_ti"):
		var ti := int(tr["_ti"])
		var th: Dictionary = things[ti]
		box = _world_rest_thing(ti) * (th["box"] as AABB)
		at = _thing_world(ti, T) * (th["box"] as AABB).get_center()
		for m: Variant in th["meshes"]:
			var mat := (m as MeshInstance3D).material_override as ShaderMaterial if m is MeshInstance3D else null
			if mat != null and mat.get_shader_parameter("kind") != null:
				code = int(mat.get_shader_parameter("kind"))
				break
	else:
		var wi := int(tr.get("_wi", -1))
		if tr.has("_gi"):
			var members: Array = (groups[int(tr["_gi"])] as Dictionary)["members"]
			wi = int(members[0])
			n = members.size()
		var wk: Dictionary = works[wi]
		box = _work_world(wi, NAN) * ((wk["w"] as Dictionary).get("box", AABB()) as AABB)
		at = _work_world(wi, T) * ((wk["w"] as Dictionary).get("middle", Vector3.ZERO) as Vector3)
		solid = SOLID
		var mats: Array = wk["mats"]
		if not mats.is_empty() and (mats[0] as ShaderMaterial).get_shader_parameter("kind") != null:
			code = int((mats[0] as ShaderMaterial).get_shader_parameter("kind"))
	var kind := "painted"
	for k: Variant in Props.MATERIALS:
		if int((Props.MATERIALS[k] as Dictionary)["code"]) == code:
			kind = String(k)
	var density := float((Props.MATERIALS[kind] as Dictionary)["density"]) * 1000.0
	return {"t": T, "at": at, "kind": kind, "size": maxf(box.size.x, maxf(box.size.y, box.size.z)),
		"mass": box.size.x * box.size.y * box.size.z * density * solid * float(n)}


## What is pressed onto something at show time [param t] - a pestle's tip in its mortar, as an `aim` or a `circle`
## `press`es it: `[{wi, at (its pressed point, the set's space), touch (meters over the surface, past the gap it is
## held at; INF where none of it is under), kind (what it is pressed onto), size (meters, how wide that is)}]`.
func pressed(t: float) -> Array:
	var out: Array = []
	for ch: Variant in _chan:
		if not String(ch).begins_with("w") or not String(ch).ends_with(":pose"):
			continue
		for e: Variant in _chan[ch]:
			var tr: Dictionary = (e as Dictionary)["track"]
			if t < float((e as Dictionary)["s0"]) or t >= float((e as Dictionary)["s1"]):
				continue
			var ends: Array = []
			if String(tr["law"]) == "aim":
				ends = [tr["tip"], tr["grip"]]
			elif String(tr["law"]) in ["circle", "rub"]:
				ends = [tr]
			var wi := int(tr["_wi"])
			var w: Dictionary = (works[wi] as Dictionary)["w"]
			var pts: Dictionary = w.get("points", {})
			for end: Variant in ends:
				var ed: Dictionary = end
				# an aim presses its named point; a circle, the foot of what it carries round
				var local: Variant = pts.get(String(ed.get("point", ""))) if String(tr["law"]) == "aim" \
					else w.get("base", Vector3.ZERO)
				if not ed.has("press") or not (local is Vector3):
					continue
				var found := _named(String(ed["press"]))
				if found.has("why"):
					continue
				var p := _work_world(wi, t) * (local as Vector3)
				var y := _surface_under(String(ed["press"]), p, t)
				var ti := int(found["ti"])
				var pw := int(found["wi"])
				# ...what it is pressed onto: the part named, or the thing
				var code := 0
				for m: Variant in ((works[pw] as Dictionary)["mats"] if pw >= 0 else (things[ti] as Dictionary)["meshes"]):
					var mat: ShaderMaterial = m as ShaderMaterial if m is ShaderMaterial \
						else ((m as MeshInstance3D).material_override as ShaderMaterial if m is MeshInstance3D else null)
					if mat != null and mat.get_shader_parameter("kind") != null:
						code = int(mat.get_shader_parameter("kind"))
						break
				var kind := "stone"
				for k: Variant in Props.MATERIALS:
					if int((Props.MATERIALS[k] as Dictionary)["code"]) == code:
						kind = String(k)
				var tb: AABB = (_rest["w%d:pose" % pw] as Transform3D) \
					* ((((works[pw] as Dictionary)["w"] as Dictionary).get("box", AABB())) as AABB) if pw >= 0 \
					else _world_rest_thing(ti) * ((things[ti] as Dictionary)["box"] as AABB)
				out.append({"wi": wi, "at": p, "touch": INF if is_nan(y)
					else maxf(p.y - y - float(ed.get("gap", 0.15)) * 0.01, 0.0), "kind": kind,
					"size": maxf(tb.size.x, tb.size.z)})
	return out


## The format's own let go as the work is cleared.
func _clear_own() -> void:
	pass


## Thing [param ti] taken ([param t] as written, [param b] as [method Props.build] built it, stood as [param node], its parts from
## [param first]): what the format's own keeps of it.
func _took_own(ti: int, t: Dictionary, b: Dictionary, node: Node3D, first: int) -> void:
	for m: WorkMember in members.duplicate():
		m.work_took_first(ti, t, b, node, first)


## Before the acts are taken ([method build]): the format's own stood, and the set's inputs set ([member set_root], [member eye],
## [member seed]); [param sound] what is heard round the set.
func _build_first(sound: Dictionary) -> void:
	for m: WorkMember in members.duplicate():
		m.work_set_taken(sound)


## The acts [param raw] (`{acts, notes}`) taken for a reading of [param beats] beats: written acts made safe and found on the set
## (each track's channel `_ch`, its members' steps), or a part's own as they are where `found` says they already are.
func _take_acts(raw: Variant, beats: int) -> void:
	# acts a part made already found on the set's channels (`found`: a format's own, [WorkPart]) are taken as they are
	if raw is Dictionary and bool((raw as Dictionary).get("found", false)):
		acts = ((raw as Dictionary).get("acts", []) as Array).duplicate(true)
		notes = PackedStringArray((raw as Dictionary).get("notes", []))
		return
	var made := Motions.sanitize_acts(raw if raw != null else {}, beats)
	notes = made["notes"]
	for m in members:
		notes.append_array(m.work_notes())
	_aloft_of = {}
	_drunk = {}
	acts = []
	for a: Variant in made["acts"]:
		var act: Dictionary = (a as Dictionary).duplicate(true)
		var kept: Array = []
		var tracks_of: Array = act["tracks"]
		for t: Variant in (act["tracks"] as Array).duplicate():
			if String((t as Dictionary)["law"]) == "drink":
				_drunk_from(act, t as Dictionary, tracks_of)
		for t: Variant in tracks_of:
			var tr: Dictionary = t
			# (what a member keeps of a track as it is taken - the painter its act, what is built one hand at a time: the law's
			# own member made first where it is made when asked)
			member_of(String(tr["law"]))
			for m in members:
				m.work_track_taken(act, tr)
			var why := _resolve(tr)
			if not why.is_empty():
				notes.append("%s: %s" % [String(act["name"]), why])
				continue
			# ...a part's copies each worked alike - a move moves them as one, on their group's own channel
			for cw: Variant in tr.get("_copies", []):
				var c := tr.duplicate(true)
				c.erase("_copies")
				c["_wi"] = int(cw)
				c["_ch"] = "w%d:%s" % [int(cw), String(tr["_ch"]).get_slice(":", 1)]
				kept.append(c)
			tr.erase("_copies")
			kept.append(tr)
		if kept.is_empty():
			notes.append("%s: none of its tracks found anything on the table to move" % String(act["name"]))
			continue
		# ...and what its members bring with it (a pen seen writing, the water a brush is rinsed in)
		for m in members:
			kept.append_array(m.work_more_tracks(act, kept.duplicate()))
		act["tracks"] = _trips(act, kept)
		acts.append(act)
	for m in members:
		m.work_acts_read()


## Where [param track]'s law acts, found on the table: its `_ch` (a channel - `w3:angle`, `t1:pose`...) - "" when
## found, else why not. A sprinkle has none: the physics lets its grains fall.
func _resolve(track: Dictionary) -> String:
	var law := String(track["law"])
	# (a law a member resolves itself: what is built's steps, on no channel of the work's)
	for m in members:
		var own: Variant = m.work_resolve(track)
		if own != null:
			return String(own)
	if law == "assemble":
		return "this table has no `assembly` for it to work on"
	# ...every place and surface it names found, or none of the track kept ([method _names_why])
	var unnamed := _names_why(track)
	if not unnamed.is_empty():
		return unnamed
	if law == "sprinkle":
		# grains let fall from a point: the physics' ([WorkPhysics]), on no channel of the work's
		if not String(track.get("thing", "")).is_empty() and _thing_named(String(track["thing"])) < 0:
			return "no thing in the set is called \"%s\"" % String(track["thing"])
		if not track.has("at") and String(track.get("thing", "")).is_empty():
			return "a sprinkle names neither a thing nor where it falls from (`at`)"
		return ""
	var ti := _thing_named(String(track["thing"]))
	if ti < 0:
		return "no thing in the set is called \"%s\"" % String(track["thing"])
	var part := String(track.get("part", ""))
	var pose := law in ["circle", "rub", "aim", "carry", "pour", "dip", "drink", "paint", "pen", "point"] \
		or (law == "path" and _path_moves(track))
	if pose and part.is_empty():
		for m in members:
			var still := m.work_keeps_still(String((things[ti] as Dictionary)["name"]))
			if not still.is_empty():
				return "\"%s\" %s" % [String(track["thing"]), still]
	var state := String(track.get("state", ""))
	if part.is_empty():
		if not pose:
			# a state with no part: every part of the thing that can take it
			return "a %s names no part of \"%s\" - name one (its parts: %s)" % [law, String(track["thing"]), _part_names(ti)]
		if bool((things[ti] as Dictionary)["lit"]):
			return "\"%s\" holds a flame, which stays where it was lit: it is never moved whole" % String(track["thing"])
		track["_ch"] = "t%d:pose" % ti
		track["_ti"] = ti
		return _resolved_by_member(track)
	var found := _part_of(ti, part)
	var wi := int(found["wi"])
	var gi := int(found["gi"])
	if wi < 0:
		return "\"%s\" has no part called \"%s\" that works (its working parts: %s)" \
			% [String(track["thing"]), part, _part_names(ti)]
	var kind := String((works[wi] as Dictionary)["kind"])
	track["_wi"] = wi
	if gi >= 0:
		track["_copies"] = ((groups[gi] as Dictionary)["members"] as Array).slice(1)
	if law == "write" and not ((works[wi] as Dictionary)["w"] as Dictionary).has("sheet"):
		track.erase("_copies")
		return "\"%s\" of \"%s\" is not a sheet: only a sheet (a slip, a label, a page) is written on" \
			% [part, String(track["thing"])]
	# A loose thing's size is its own: ground, it breaks, never shrinks with `grow` while the pestle goes round over it
	if state == "grow" and bool(((works[wi] as Dictionary)["w"] as Dictionary).get("loose", false)):
		track.erase("_copies")
		return ("\"%s\" of \"%s\" is loose: its size is its own, never grown or shrunk - to grind it, bring a tool's point down " +
			"onto it, pressed into what holds it (an `aim` whose point `press`es the mortar, going round over it), and it breaks " +
			"into pieces and powder by itself") % [part, String(track["thing"])]
	if not state.is_empty():
		track["_ch"] = "w%d:%s" % [wi, state]
		return ""
	if pose:
		if kind != "free":
			track.erase("_copies")
			return "\"%s\" of \"%s\" is %s, not free: it cannot be carried, aimed or circled (move the whole thing, or give the part a free joint)" % [part, String(track["thing"]), "a " + kind if not kind.is_empty() else "not jointed"]
		if gi >= 0:
			track.erase("_copies")
			track["_ch"] = "g%d:pose" % gi
			track["_gi"] = gi
		else:
			track["_ch"] = "w%d:pose" % wi
		return _resolved_by_member(track)
	match kind:
		"hinge":
			track["_ch"] = "w%d:angle" % wi
		"slide":
			track["_ch"] = "w%d:offset" % wi
		_:
			return "\"%s\" of \"%s\" has no hinge or slide for a %s to turn, and the track names no `state`" \
				% [part, String(track["thing"]), law]
	return ""


## Pose track [param track] found on what its law's member works ([method WorkMember.work_resolved]: what a paint track
## paints) - "" for a law no member answers.
func _resolved_by_member(track: Dictionary) -> String:
	var by := member_of(String(track["law"]))
	return by.work_resolved(track) if by != null else ""


## Why what a law's names on the table ([param track]'s `around`, `at`, `to` and `press`, its `tip`'s and `grip`'s) name nothing
## there - "" where every one is found. A name not found is never left out by itself: the track is refused and `act` says why, so
## a `press` is never found while the `around` it goes round falls back to where the tool stood.
func _names_why(track: Dictionary) -> String:
	var law := String(track.get("law", ""))
	var ends: Array = []
	var keys: Array = []
	match law:
		"circle":
			ends = [track]
			keys = ["around"]
		"rub":
			ends = [track]
			keys = ["at"]
		"aim":
			ends = [track.get("tip"), track.get("grip")]
			keys = ["around", "at"]
		"carry":
			ends = [track]
			keys = ["to"]
		"sprinkle":
			ends = [track]
			keys = ["at"]
	for k in ends.size():
		if not (ends[k] is Dictionary):
			continue
		var end: Dictionary = ends[k]
		var whose := ("its %s's " % ["tip", "grip"][k]) if law == "aim" else "its "
		for key: Variant in keys:
			if end.get(key) is String:
				var why := _place_why(String(end[key]))
				if not why.is_empty():
					return "%s`%s` - %s" % [whose, key, why]
		if end.get("press") is String:
			var found := _named(String(end["press"]))
			if found.has("why"):
				return "%s`press` - %s" % [whose, String(found["why"])]
	return ""


## Why place [param s] ([method place_of]: a spot, or a point by name) names nothing on the table: its thing, its part or its
## point missing - "" where it names one.
func _place_why(s: String) -> String:
	if spot(s.strip_edges().to_lower()) != null:
		return ""
	var at := s.rfind(".")
	if at < 0:
		return "\"%s\" names no point - write \"thing.point\", or \"thing/part.point\" for a part's own" % s
	var found := _named(s.substr(0, at))
	if found.has("why"):
		return String(found["why"])
	var pt := s.substr(at + 1).strip_edges().to_lower()
	var pw := int(found["wi"])
	var names := PackedStringArray()
	for wi: Variant in ([pw] if pw >= 0 else (things[int(found["ti"])] as Dictionary)["works"]):
		for k: Variant in (((works[wi] as Dictionary)["w"] as Dictionary).get("points", {}) as Dictionary):
			if String(k).to_lower() == pt:
				return ""
			if not names.has(String(k)):
				names.append(String(k))
	if pt in ["top", "middle", "base"]:
		return ""
	names.append_array(["top", "middle", "base"])
	return "\"%s\" has no point called \"%s\" (its points: %s)" % [s.substr(0, at).strip_edges(), pt, ", ".join(names)]


## What drink [param tr] of act [param act] takes: as much of what is in it as it says goes while it is out
## of sight, by a `to` on each liquid's fill, added to [param tracks], one drink after another. A stretch
## too short for a hand to get there and back is made long enough, if the act has a length of its own.
func _drunk_from(act: Dictionary, tr: Dictionary, tracks: Array) -> void:
	var w: Vector2 = tr["between"]
	if act.get("length") is float and float(act["length"]) * (w.y - w.x) < DRINK_LEAST:
		act["length"] = DRINK_LEAST / (w.y - w.x)
	var ti := _thing_named(String(tr.get("thing", "")))
	if ti < 0:
		return
	var liquid := int(Props.MATERIALS["liquid"]["code"])
	var found := false
	for wv: Variant in (things[ti] as Dictionary)["works"]:
		var wi := int(wv)
		var w_d: Dictionary = (works[wi] as Dictionary)["w"]
		var is_liquid := false
		for m: Variant in (works[wi] as Dictionary)["mats"]:
			var kd: Variant = (m as ShaderMaterial).get_shader_parameter("kind")
			if kd != null and int(kd) == liquid:
				is_liquid = true
		if not is_liquid or String(w_d.get("name", "")).is_empty():
			continue
		found = true
		var now: float = float(_drunk.get(wi, float((w_d.get("start", {}) as Dictionary).get("fill", 1.0))))
		_drunk[wi] = now * (1.0 - float(tr["sip"]))
		tracks.append({"thing": tr["thing"], "part": String(w_d["name"]), "law": "to", "state": "fill",
			"value": float(_drunk[wi]), "ease": "both",
			"between": Vector2(lerpf(w.x, w.y, DRINK_UP + 0.03), lerpf(w.x, w.y, 1.0 - DRINK_UP - 0.03))})
	if not found:
		notes.append("%s: \"%s\" has no liquid with a `name` in it: it is drunk from, and nothing goes down"
			% [String(act["name"]), String(tr.get("thing", ""))])


## The acts taken: what the format's own answers for them.
func _acts_taken() -> void:
	pass


## Part [param wi] made ready: what the format's own keeps of it (what it emits).
func _part_own(_wi: int) -> void:
	pass


## The acts fitted ([method _fit_acts]): what the format's own works out from them.
func _fitted_own() -> void:
	pass


## The format's own cues for the acts.
func _cues_own() -> void:
	pass


## Built: the format's own made from it all (its solver).
func _built_own() -> void:
	pass


## Before the acts are taken again ([method rebind]).
func _rebind_first() -> void:
	pass


## The acts bound again: the format's own told.
func _rebound_own() -> void:
	pass


var _timed: Array = []        # every material on the table that follows show time: a liquid's surface, copies glowing apart
var _soft_table := {}         # ...of them, the table's own: what changes from its start, a liquid, what is loose ([method build])


## A new set: everything the last one worked is let go.
func clear() -> void:
	_clear_own()
	for m in members:
		m.work_clear()
	_drop_members()
	things = []
	works = []
	groups = []
	_group_of = {}
	acts = []
	notes = PackedStringArray()
	runs = []
	_chan = {}
	_rest = {}
	_runs_of = {}
	_timed = []
	_soft = {}
	_soft_table = {}
	_quiet_spans = {}
	_full = true
	_moved = {}
	begun = {}
	last_now = -INF
	since = 0.0
	_plan_key = ""
	_depth = 0
	_forget_views()


## Thing [param t], built as [param b] ([method Props.build]) and stood as [param node]: its working
## parts kept, and its liquids, so they can be worked ([method LayoutPlacer.put] hands every thing here)
## - and its shade on the cloth ([param shades]: the contact shade and the slab that casts its foot's),
## which goes with it.
func take(t: Dictionary, b: Dictionary, node: Node3D, shades: Array = []) -> void:
	var ti := things.size()
	var first := works.size()
	var held: Array = []
	for sh: Variant in shades:
		if sh is Node3D:
			held.append({"node": sh, "at": (sh as Node3D).position, "xf": (sh as Node3D).transform})
	var entry := {"name": String(t.get("name", "")), "node": node, "rest": node.transform, "works": [],
		"lit": not (b.get("wicks", []) as Array).is_empty(), "box": b.get("size", AABB()), "mesh": null,
		"meshes": b.get("meshes", []), "shades": held}
	for m: Variant in b.get("meshes", []):
		var mat := (m as MeshInstance3D).material_override as ShaderMaterial if m is MeshInstance3D else null
		var kd: Variant = mat.get_shader_parameter("kind") if mat != null else null
		var apart: Variant = mat.get_shader_parameter("apart") if mat != null else null
		if (kd != null and int(kd) == 13) or (apart != null and float(apart) > 0.0):
			_timed.append(mat)
	for wv: Variant in b.get("works", []):
		var wd: Dictionary = wv
		var w: Dictionary = wd["work"]
		var node_w: Node3D = wd["node"]
		var mats: Array = []
		for mi in node_w.find_children("*", "MeshInstance3D", true, false):
			var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
			if mat != null:
				mats.append(mat)
		var color := Color(0.5, 0.5, 0.5)
		if not mats.is_empty() and (mats[0] as ShaderMaterial).get_shader_parameter("color") is Color:
			color = (mats[0] as ShaderMaterial).get_shader_parameter("color")
		var wi := works.size()
		works.append({"thing": ti, "name": String(w.get("name", "")), "node": node_w, "w": w,
			"kind": String((w.get("joint", {}) as Dictionary).get("kind", "")), "mats": mats, "color": color})
		(entry["works"] as Array).append(wi)
	var by_name := {}
	for wi: Variant in entry["works"]:
		var nm := String((works[wi] as Dictionary)["name"]).to_lower()
		if not nm.is_empty():
			if not by_name.has(nm):
				by_name[nm] = []
			(by_name[nm] as Array).append(wi)
	for nm: Variant in by_name:
		var same: Array = by_name[nm]
		if same.size() > 1:
			for wi: Variant in same:
				_group_of[wi] = groups.size()
			groups.append({"thing": ti, "name": String((works[same[0]] as Dictionary)["name"]), "members": same,
				"middle": Vector3.ZERO})
	things.append(entry)
	_forget_views()
	_took_own(ti, t, b, node, first)
	for m in members:
		m.work_took(ti, t, b, node, first)


## The acts ([param raw], as the format hands them, [method _take_acts]) for a reading of [param beats] beats, taken and found in
## the set - and everything it works by itself: what each part is before anything acts on it and what it follows all the time,
## each thing's body, what a tool goes into, where each stood, and the format's own ([param sound]: what is heard round the set).
## Called once every thing stands.
func build(raw: Variant, beats: int, sound: Dictionary = {}) -> void:
	_build_first(sound)
	for m in members:
		m.work_build_first(sound)
	_take_acts(raw, beats)
	_acts_taken()
	for m in members:
		m.work_acts_taken()
	# What each part is before anything acts on it, and what it follows all the time
	for wi in works.size():
		var wk: Dictionary = works[wi]
		var w: Dictionary = wk["w"]
		var start: Dictionary = w.get("start", {})
		_rest["w%d:fill" % wi] = float(start.get("fill", 1.0))
		_rest["w%d:grow" % wi] = float(start.get("grow", 1.0))
		_rest["w%d:shown" % wi] = float(start.get("shown", 1.0))
		_rest["w%d:glow" % wi] = float(start.get("glow", 0.0))
		_rest["w%d:emit" % wi] = float(start.get("emit", 1.0))
		_rest["w%d:boil" % wi] = float(start.get("boil", 0.0))
		_rest["w%d:written" % wi] = 0.0
		_rest["w%d:angle" % wi] = 0.0
		_rest["w%d:offset" % wi] = 0.0
		_rest["w%d:tint" % wi] = Color.html(String(start["tint"])) if start.has("tint") else wk["color"]
		for law: Variant in w.get("runs", []):
			var ch := _run_channel(wi, law as Dictionary)
			if ch.is_empty():
				continue
			if not _runs_of.has(ch):
				_runs_of[ch] = []
			(_runs_of[ch] as Array).append(law)
		_part_own(wi)
		for m in members:
			m.work_part(wi)
	_fit_acts()
	# Each thing's body, what a loose part of it is in when it is in it: the thing without its loose parts
	# - a mortar's bowl, not the corner its pestle lies in
	for ti in things.size():
		(things[ti] as Dictionary)["body"] = _body_of(ti)
	# What a tool goes into: a part that changes from its start, or a liquid, or what is loose - the set's own, kept apart from
	# what the acts add ([method _fit_acts]), so the acts can be bound again ([method rebind])
	_soft_table = {}
	for wi in works.size():
		var start: Dictionary = ((works[wi] as Dictionary)["w"] as Dictionary).get("start", {})
		# ...and what is loose: a tool pushes it about, never passes through it 
		if start.has("fill") or start.has("grow") or start.has("shown") \
			or bool(((works[wi] as Dictionary)["w"] as Dictionary).get("loose", false)):
			_soft_table[wi] = true
		for m: Variant in (works[wi] as Dictionary)["mats"]:
			var kd: Variant = (m as ShaderMaterial).get_shader_parameter("kind")
			if kd != null and int(kd) == 13:
				_soft_table[wi] = true
	for wi: Variant in _soft_table:
		_soft[wi] = true
	_fitted_own()
	for m in members:
		m.work_fitted()
	for ti in things.size():
		_rest["t%d:pose" % ti] = _world_rest_thing(ti)
	for wi in works.size():
		_rest["w%d:pose" % wi] = _world_of((works[wi] as Dictionary)["node"])
	# A part's copies moved as one, from where the first stands, about the middle of them all
	for gi in groups.size():
		var g: Dictionary = groups[gi]
		var x0 := _world_of((works[int((g["members"] as Array)[0])] as Dictionary)["node"])
		_rest["g%d:pose" % gi] = x0
		var box := AABB()
		for k in (g["members"] as Array).size():
			var wk: Dictionary = works[int((g["members"] as Array)[k])]
			var b: AABB = (x0.affine_inverse() * _world_of(wk["node"])) * ((wk["w"] as Dictionary).get("box", AABB()) as AABB)
			box = b if k == 0 else box.merge(b)
		g["middle"] = box.get_center()
	_cues_own()
	for m in members:
		m.work_cues()
	_plan_key = ""
	# Ready for the solver's own thread: each thing's place as it stood, its surface, which part is in which - nothing it reads
	# may need a node
	for ti in things.size():
		(things[ti] as Dictionary)["rest_world"] = _world_rest_thing(ti)
	_forget_views()
	var of_node := {}
	for wi in works.size():
		of_node[(works[wi] as Dictionary)["node"]] = wi
	for wi in works.size():
		var n: Node = ((works[wi] as Dictionary)["node"] as Node).get_parent()
		while n != null and not of_node.has(n):
			n = n.get_parent()
		_parent_work[wi] = int(of_node[n]) if n != null else -1
	for ti in things.size():
		_mesh_of(ti)
	for wi in works.size():
		_part_mesh_of(wi)
	_built_own()
	for m in members:
		m.work_built()


## The same set, other acts ([param raw]): what the acts decide is made again - the acts, their cues, what the work moves - and
## nothing of the set is; the format's solver keeps what it has solved and is planned again from the first moment the new acts
## change ([method _timelines]). What every `act` an agent writes does, so no set is stood and built again for each.
func rebind(raw: Variant, beats: int) -> void:
	runs = []
	_chan = {}
	# ...and nothing found for the acts before: an act written again keeps its name, and may keep its times (what is made
	# from the plan is forgotten as the acts are fitted, [method _fit_acts])
	_found_before = {}
	_runs_before = []
	_moved = {}
	begun = {}
	last_now = -INF
	_plan_key = ""
	_rebind_first()
	for m in members:
		m.work_rebind_first()
	_take_acts(raw, beats)
	_acts_taken()
	for m in members:
		m.work_acts_taken()
	_fit_acts()
	_fitted_own()
	for m in members:
		m.work_fitted()
	_cues_own()
	for m in members:
		m.work_cues()
	_rebound_own()
	for m in members:
		m.work_rebound()


## What the acts come to in this set: a part that runs never turned again, each move its own hand, what the work moves.
func _fit_acts() -> void:
	_clear_plan_caches()
	# A part that runs is not turned again by an act: a turn on it would run it twice as fast
	for a: Variant in acts:
		var kept: Array = []
		for t: Variant in a["tracks"]:
			var tr: Dictionary = t
			if String(tr["law"]) in ["turn", "clock"] and _runs_of.has(String(tr.get("_ch", ""))):
				notes.append("%s: %s already runs all the time (its `runs`) - its %s is left out"
					% [String(a["name"]), _part_label(int(tr["_wi"])), String(tr["law"])])
				continue
			kept.append(tr)
		a["tracks"] = kept
	acts = acts.filter(func(a: Dictionary) -> bool: return not (a["tracks"] as Array).is_empty())
	# Each move its own hand ([Hands]). Equal animation data is not a physical attachment: two jars can take the same path
	# independently. A seated cork rides its jar through the solver's seat constraint, not a second kinematic weld.
	for a: Variant in acts:
		var tracks: Array = a["tracks"]
		for k in tracks.size():
			var tr: Dictionary = tracks[k]
			var hs := hash([seed, String(a["name"]), k])
			tr["_hand"] = hs
			for end: Variant in ["tip", "grip"]:
				if tr.get(end) is Dictionary:
					(tr[end] as Dictionary)["_hand"] = hs
	# What the work moves, from every act, scheduled or not: a loose part an act will pick up lies where it
	# was put until then - a live reading places an act only as its words are heard, so a part riding its
	# thing until then would jump back to its corner; a hinge turned or a slide slid moves its part too ([method _still])
	for a: Variant in acts:
		for t: Variant in a["tracks"]:
			var ch := String((t as Dictionary).get("_ch", ""))
			if ch.get_slice(":", 1) in ["pose", "angle", "offset"]:
				_moved[ch] = true
	# What a tool goes into: the set's own ([member _soft_table]) and a part an act makes change - fills, grows, comes and goes (a
	# heap of herbs ground down): a pestle pressed into it goes into it, never through it
	_soft = _soft_table.duplicate()
	for a: Variant in acts:
		for t: Variant in a["tracks"]:
			var tr: Dictionary = t
			if String(tr.get("_ch", "")).get_slice(":", 1) in ["fill", "grow", "shown"]:
				_soft[int(tr["_wi"])] = true


# --- recorded motion ------------------------------------------------------------------------------------------------------------

## A recorded motion, a track of law `track` ([method track_at]): each of [param xfs]' places and turns, a sample each 1/[param
## rate] seconds - made once, on a worker, from whatever made the motion (a hand's strokes, a carry), and looked up at show time.
static func sampled(xfs: Array, rate := Gesture.RATE) -> Dictionary:
	var pos := PackedVector3Array()
	var rot := PackedFloat32Array()
	for x: Variant in xfs:
		pos.append((x as Transform3D).origin)
		var q := (x as Transform3D).basis.get_rotation_quaternion()
		rot.append_array(PackedFloat32Array([q.x, q.y, q.z, q.w]))
	return {"law": "track", "pos": pos, "rot": rot, "rate": rate}


## Recorded motion [param track] ([method sampled]: `pos`, `rot` a quaternion's four floats a sample, `rate`) at [param t] seconds
## into it: between its samples, its turn slerped; held at its ends.
static func track_at(track: Dictionary, t: float) -> Transform3D:
	return track_along(track["pos"], track["rot"], float(track.get("rate", Gesture.RATE)), t)


## A recorded track as its places [param pos], turns [param rot] (a quaternion each, four floats) and [param rate] a second, at
## [param t] ([method track_at]).
static func track_along(pos: PackedVector3Array, rot: PackedFloat32Array, rate: float, t: float) -> Transform3D:
	if pos.is_empty():
		return Transform3D()
	var x := clampf(t * rate, 0.0, float(pos.size() - 1))
	var i := int(x)
	var j := mini(i + 1, pos.size() - 1)
	var f := x - float(i)
	var q0 := Quaternion(rot[i * 4], rot[i * 4 + 1], rot[i * 4 + 2], rot[i * 4 + 3])
	var q1 := Quaternion(rot[j * 4], rot[j * 4 + 1], rot[j * 4 + 2], rot[j * 4 + 3])
	return Transform3D(Basis(q0.slerp(q1, f)), pos[i].lerp(pos[j], f))


## AN ACT'S MOTION, MADE BY THE WORK: act [param act] (verb [param verb], on [param thing]) over [param secs] seconds - [param
## open] where it goes on with no end, nothing drawn at its end - its law laid by [param layer] (the script of the layer of what
## it is done to, [HandLayer]) by its way [param way]: `{secs, open, come, go, held_until, come_late, go_late, tracks, touches,
## shake, sound}` - how long its things take to come and to go ([param come], [param go]) and, made whole, where its own putting
## back begins (`held_until`: an act that takes the same things next takes them from there); each thing it moves a recorded track
## ([method sampled], law `track`) and by how long a second hand comes or goes after the first (`come_late`, `go_late`); what it
## draws on its surfaces (`touches`, `shake`) and the lanes its sound is made from (`sound`, [param tail] after it ends). Pure on
## its inputs: a worker's.
static func motion(act: Dictionary, verb: String, thing: String, secs: float, open: bool, come: float, go: float, tail: float,
	layer: Script, way: String, geo: Dictionary) -> Dictionary:
	var out := {"secs": secs, "open": open, "come": come, "go": go, "held_until": (secs - go) if not open else INF,
		"come_late": {}, "go_late": {}, "tracks": {}, "touches": [], "shake": {},
		"sound": {"secs": secs, "tail": 0.0 if open else tail, "lane_rate": Gesture.RATE, "contacts": [], "hits": []}}
	layer.call(way, act, verb, thing, secs, geo, out)
	return out


# --- things handed from act to act ---------------------------------------------------------------------------------------------

## A scene of acts handing things on ([method thing_in]): each act's motion [param made] (`{tracks: {thing: track}, secs, come?,
## go?, come_late?, go_late?, held_until?}`, null until made), its place [param t0] - [param t1] (show time), the acts themselves
## [param acts] (their `timed`, `seed`), where each thing rests [param rests], and how they are handed on [param rules] (`{come,
## go, lift, wait_ease, lag, pair_lift, pair, pair_box, drift, held_drift, held_turn}`: how long a thing takes to come and go, how
## high it lifts, how a waiting one comes into its hand's sway and how far it sways, and the pair handed on by two hands). [param
## from]: where each act takes a thing up from, worked out once and kept ([method _from_in]); [param holding]: each thing's acts
## listed, for [method posed_in]. Pure: a worker's too.
static func handed(made: Array, t0: PackedFloat32Array, t1: PackedFloat32Array, acts: Array, rests: Dictionary, rules: Dictionary,
		from := {}, holding := false) -> Dictionary:
	var s := {"made": made, "t0": t0, "t1": t1, "acts": acts, "rests": rests, "rules": rules, "from": from}
	if holding:
		var by := {}
		for i in made.size():
			if made[i] == null:
				continue
			for k: Variant in ((made[i] as Dictionary)["tracks"] as Dictionary):
				if not by.has(k):
					by[k] = []
				(by[k] as Array).append(i)
		s["holding"] = by
	return s


## Where act [param i] of scene [param s] ([method handed]) has thing [param k] at show time [param t], null where it has it
## nowhere then: along its track; carried back to where it rests once the act ends (unless the act, made whole, does that itself);
## brought from wherever the act before it left it - a thing another act still holds is taken from there, never from where it
## rests ([method _from_in]); and, taken up again by another act soon after, held where its work ended, swaying as the hand
## holding it does, until the next act takes it ([method _awaiting_in]). Lookups: what was worked out once is kept. Pure on [param
## s]: a worker's too.
static func thing_in(s: Dictionary, i: int, k: String, t: float) -> Variant:
	var made: Array = s["made"]
	var r: Dictionary = s["rules"]
	var t0s: PackedFloat32Array = s["t0"]
	if i >= mini(made.size(), t0s.size()) or t0s[i] == INF or made[i] == null:
		return null
	var m: Dictionary = made[i]
	var tracks: Dictionary = m["tracks"]
	if not tracks.has(k):
		return null
	var u := t - t0s[i]
	var end: float = (s["t1"] as PackedFloat32Array)[i]
	var secs := float(m["secs"])
	var come := float(m.get("come", r["come"]))
	var go := float(m.get("go", r["go"]))
	# (two hands take a pair back one after the other: the one whose hand goes later, later)
	var late := float((m.get("go_late", {}) as Dictionary).get(k, 0.0))
	var whole := bool(((s["acts"] as Array)[i] as Dictionary)["timed"]) and end >= t0s[i] + secs - 0.05
	# taken up again by another act soon after: never put back first - held where its work ended, the next act carrying it on from
	# there (whichever poses it later wins)
	var next := _next_in(s, i, k)
	var handed := next >= 0 and t0s[next] <= t0s[i] + secs + 0.5
	if handed:
		whole = false
		end = minf(end, t0s[next])
	if u < 0.0 or t > end + go + late + 0.3 or (whole and u > secs + 0.3):
		return null
	var rests: Dictionary = s["rests"]
	var held_u := u if (whole or end == INF) else minf(u, end - t0s[i])
	var waited := -1.0
	if handed and held_u > float(m.get("held_until", INF)):
		waited = held_u - float(m["held_until"])
		held_u = float(m["held_until"])
	var xf := track_at(tracks[k], minf(held_u, secs))
	if waited >= 0.0:
		xf = _awaiting_in(s, i, k, xf, waited, t)
	if not whole and end < INF and t > end + late and rests.has(k):
		xf = carried(xf, rests[k], Hands.smooth((t - end - late) / go))
	if u < come and rests.has(k):
		var from: Variant = _from_in(s, i, k)
		if from != null:
			# (handed on by two hands, the later a moment after the other and lifted less, so what lies on the other rises clear
			# of it and the two never move as one)
			var lates: Dictionary = m.get("come_late", {})
			var lag := minf(float(lates.get(k, 0.0)), float(r["lag"]))
			var pl: Vector2 = r["pair_lift"]
			var lift := float(r["lift"]) if lates.is_empty() else (pl.y if lates.has(k) else pl.x)
			var span := maxf(come - latest(m, "come_late"), 0.1)
			xf = carried(from, track_at(tracks[k], minf(come, secs)),
				Hands.smooth(clampf((u - lag) / span, 0.0, 1.0)),
				lift)
	return xf

## Where every act of scene [param s] has thing [param k] at show time [param t] - the latest act that has it wins - null where
## none does.
static func posed_in(s: Dictionary, k: String, t: float) -> Variant:
	var out: Variant = null
	for i: Variant in (s["holding"] as Dictionary).get(k, []) if s.has("holding") else range((s["made"] as Array).size()):
		var p: Variant = thing_in(s, i, k, t)
		if p != null:
			out = p
	return out

## The longest of motion [param m]'s hand delays [param of] (`come_late` or `go_late`, s): how much later than the first the
## second hand comes or goes.
static func latest(m: Dictionary, of: String) -> float:
	var out := 0.0
	var d: Variant = m.get(of, {})
	if d is Dictionary:
		for k: Variant in d:
			out = maxf(out, float(d[k]))
	return out

## Where act [param i] of scene [param s] takes thing [param k] up from: where the latest act before it that holds it has it as
## act [param i] begins, null where none does (it is brought from where it rests, as its own track has it). Worked out once and
## kept with [param s] until the acts move.
static func _from_in(s: Dictionary, i: int, k: String) -> Variant:
	var kept: Dictionary = s["from"]
	var key := "%d|%s" % [i, k]
	if kept.has(key):
		return kept[key]
	var from: Variant = null
	for j in i:
		var p: Variant = thing_in(s, j, k, (s["t0"] as PackedFloat32Array)[i])
		if p != null:
			from = p
	kept[key] = from
	return from

## Thing [param k] of act [param i] held where its work ended ([param xf]) while it waits [param waited] seconds for the next act
## to take it, at show time [param t]: swaying as the hand holding it does ([method Gesture.held_of], drawn from the thing's own
## name), coming into it over the rules' `wait_ease` - the blocks as one pair about the held one's middle, so one lying on the
## other stays on it.
static func _awaiting_in(s: Dictionary, i: int, k: String, xf: Transform3D, waited: float, t: float) -> Transform3D:
	var r: Dictionary = s["rules"]
	var w := smoothstep(0.0, float(r["wait_ease"]), waited)
	var seed := int(((s["acts"] as Array)[i] as Dictionary).get("seed", 1))
	var pair: Array = r["pair"]
	if not pair.has(k):
		return Gesture.held_of(k, seed, t, Vector3.ZERO, float(r["drift"]) * w) * xf
	var m: Dictionary = (s["made"] as Array)[i]
	var tracks: Dictionary = m["tracks"]
	var box: AABB = r["pair_box"]
	var held_b := String(pair[1])
	var under: Transform3D = track_at(tracks[held_b], float(m["held_until"])) if tracks.has(held_b) else xf
	return Gesture.held_of(held_b if tracks.has(held_b) else k, seed, t, under * box.get_center(),
		float(r["held_drift"]) * w, float(r["held_turn"]) * w) * xf

## The first act after act [param i] of scene [param s] that takes up thing [param k] too, -1 for none (looked for among the few
## acts after it).
static func _next_in(s: Dictionary, i: int, k: String) -> int:
	var made: Array = s["made"]
	var t0s: PackedFloat32Array = s["t0"]
	for j in range(i + 1, mini(i + 6, mini(made.size(), t0s.size()))):
		if made[j] != null and t0s[j] != INF and ((made[j] as Dictionary)["tracks"] as Dictionary).has(k):
			return j
	return -1

## A thing [param k] of the way carried from [param from] back to [param to] (where it rests): eased along a path that lifts
## [param lift] meters at its middle, turned on the way - what an act that goes on does with what it brought, once it ends.
static func carried(from: Transform3D, to: Transform3D, k: float, lift := 0.04) -> Transform3D:
	var q := from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), k)
	var at := from.origin.lerp(to.origin, k) + Vector3(0.0, lift * sin(PI * k), 0.0)
	return Transform3D(Basis(q).scaled(from.basis.get_scale()), at)


# --- what the acts of a scene hold, posed by law `hand` ([HandsWork]) -----------------------------------------------------

## Whether act [param i] of scene [param s] ([method handed]) reaches show time [param t]: placed, made, begun, and not yet past
## where what it brought is back (its own putting back, made whole, or the rules' `go` and its later hand's after it ends).
static func act_reaches(s: Dictionary, i: int, t: float) -> bool:
	var made: Array = s["made"]
	var t0s: PackedFloat32Array = s["t0"]
	if i >= mini(made.size(), t0s.size()) or t0s[i] == INF or made[i] == null:
		return false
	var m: Dictionary = made[i]
	var u := t - t0s[i]
	var end: float = (s["t1"] as PackedFloat32Array)[i]
	var whole := bool(((s["acts"] as Array)[i] as Dictionary)["timed"]) and end >= t0s[i] + float(m["secs"]) - 0.05
	return not (u < 0.0 or t > end + float(m.get("go", (s["rules"] as Dictionary)["go"])) + latest(m, "go_late") + 0.3
		or (whole and u > float(m["secs"]) + 0.3))


## Everything the acts of scene [param s] hold at show time [param t]: `{held: {thing: Transform3D}, by: {thing: act}}` - each
## thing where the latest act reaching then that has it has it ([method act_reaches], [method thing_in]), and that act.
static func held_at(s: Dictionary, t: float) -> Dictionary:
	var by := {}
	var held := held_by(s, t, by)
	return {"held": held, "by": by}


## What the acts of scene [param s] hold at show time [param t] ([method held_at]): `{thing: Transform3D}`, each thing's act put
## in [param by].
static func held_by(s: Dictionary, t: float, by: Dictionary) -> Dictionary:
	var held := {}
	for i in mini((s["made"] as Array).size(), (s["t0"] as PackedFloat32Array).size()):
		if not act_reaches(s, i, t):
			continue
		for k: Variant in (((s["made"] as Array)[i] as Dictionary)["tracks"] as Dictionary):
			var xf: Variant = thing_in(s, i, String(k), t)
			if xf != null:
				held[k] = xf
				by[k] = i
	return held


# --- telling the agents ---------------------------------------------------------------------------------------------

## The work's parts in words, for the agents that write its acts ([PuppeteerTools]): the work's spot, each thing, whether it may
## be moved whole, and its named parts - their joints, points, states and what they run and emit - and what each member says.
func parts_report() -> String:
	var lines := PackedStringArray()
	var spot_at: Variant = spot("work")
	if spot_at is Vector3:
		lines.append("THE WORK'S SPOT, \"work\" in any place a law takes (`to`, `around`, `at`): [%.0f, 0, %.0f] cm - %s." % [
			(spot_at.x - set_origin.x) * 100.0, (spot_at.z - set_origin.z) * 100.0, String(Motions.SPOTS["work"])])
	for ti in things.size():
		var th: Dictionary = things[ti]
		var box: AABB = _world_rest_thing(ti) * (th["box"] as AABB)
		var mid := box.get_center()
		lines.append("- \"%s\": stands at [%.0f, %.0f] cm, %.0f x %.0f x %.0f cm%s" % [String(th["name"]),
			(mid.x - set_origin.x) * 100.0, (mid.z - set_origin.z) * 100.0, box.size.x * 100.0, box.size.y * 100.0,
				box.size.z * 100.0,
			" - it holds a flame and is never moved whole" if bool(th["lit"]) else ""])
		if not _grippable(ti):
			lines.append("    COLLECTION, with no fixed carrier: name the individual part you need in each move. A whole-collection move takes one trip per part, in sequence.")
		for wi: Variant in th["works"]:
			var gi := int(_group_of.get(wi, -1))
			var members: Array = (groups[gi] as Dictionary)["members"] if gi >= 0 else []
			if gi >= 0 and int(members[0]) != int(wi):
				continue
			var wk: Dictionary = works[wi]
			var w: Dictionary = wk["w"]
			var bits := PackedStringArray()
			# A part with copies: worked as one by its name, a copy alone by its number - each where it is now
			if gi >= 0:
				var nm0 := String(wk["name"])
				var at := PackedStringArray()
				for k in mini(members.size(), 8):
					var mk: Dictionary = works[int(members[k])]
					var c := _work_world(int(members[k]), NAN) \
						* (((mk["w"] as Dictionary).get("box", AABB()) as AABB).get_center())
					at.append("%d [%.1f, %.1f, %.1f]"
						% [k + 1, (c.x - set_origin.x) * 100.0, c.y * 100.0, (c.z - set_origin.z) * 100.0])
				bits.append("%d copies - \"%s\" works them all as one, \"%s 1\" to \"%s %d\" one alone; each copy's middle: %s%s"
					% [members.size(), nm0, nm0, nm0, members.size(),
					", ".join(at), ", ..." if members.size() > 8 else ""])
			if not String(wk["kind"]).is_empty():
				var jt: Dictionary = w["joint"]
				bits.append("%s joint%s" % [String(wk["kind"]), (" range %s" % str(jt["range"])) if jt.has("range") else ""])
			var pts: Dictionary = w.get("points", {})
			if not pts.is_empty():
				var names := PackedStringArray()
				for k: Variant in pts:
					var pw := _work_world(int(wi), NAN) * (pts[k] as Vector3)
					names.append("%s [%.1f, %.1f, %.1f]"
						% [String(k), (pw.x - set_origin.x) * 100.0, pw.y * 100.0, (pw.z - set_origin.z) * 100.0])
				bits.append(("points (of copy 1) " if gi >= 0 else "points ") + ", ".join(names))
			if w.has("start"):
				bits.append("starts " + JSON.stringify(w["start"]))
			if w.has("runs"):
				bits.append("runs " + ", ".join(PackedStringArray((w["runs"] as Array).map(func(l: Dictionary) -> String: return String(l["law"])))))
			if w.has("emits"):
				bits.append("emits " + String((w["emits"] as Dictionary)["kind"]))
				var cold := Motions.steam_stops_at(w["emits"], maxf((w["box"] as AABB).size.x, (w["box"] as AABB).size.z))
				if not is_inf(cold):
					bits.append("left alone it has gone cold and stopped about %d minutes into the video" % roundi(cold / 60.0))
			if w.has("sheet"):
				bits.append("a sheet, blank: words can be written on it (`write`)")
			if bool(w.get("edge", false)):
				bits.append("a BLADE: what soft loose thing it is brought down through, it cuts")
			# ...what its members make of it (a blade cuts it, a pressing tool breaks it)
			# (the work's own members: `members` here is the part's copies)
			for m in self.members:
				bits.append_array(m.work_part_said(int(wi)))
			# On its side as built: a stopper laid down in its tray would otherwise go into its vial's mouth sideways
			if String(wk["kind"]) == "free" and _rest.has("w%d:pose" % wi) \
					and (_rest["w%d:pose" % wi] as Transform3D).basis.y.normalized().angle_to(Vector3.UP) > deg_to_rad(45.0):
				# a carry's `turn` is from as it was built: the one that brings its own up to the world's
				var up := Basis(Quaternion((_rest["w%d:pose" % wi] as Transform3D).basis.y.normalized(),
					Vector3.UP)).get_euler() * (180.0 / PI)
				bits.append("lies on its side as built: a carry's `turn` [%.0f, %.0f, %.0f] stands it upright, as it was made to stand" % [up.x, up.y, up.z])
			if bool(w.get("loose", false)):
				bits.insert(0, "LOOSE")
			var nm := String(wk["name"])
			lines.append("    - %s: %s"
				% [("part \"%s\"" % nm) if not nm.is_empty() else "an unnamed part", "; ".join(bits) if not bits.is_empty()
				else "it only changes (fill, grow, tint, glow, shown)"])
		# ...and what is in it, as its members have it (the physics: what is in it)
		for m in self.members:
			for c in m.work_thing_said(ti):
				lines.append("    - %s" % c)
	# ...and what each member works on the whole (what can be built, what can be painted and what paints)
	for m in self.members:
		lines.append_array(m.work_report())
	return "\n".join(lines)


## What act [param name] does, in numbers, after a rehearsal ([method rehearse]): how long, how far each moving
## thing travels and how fast at the most, and anything passing through anything - a moving thing's points
## inside another thing, or through the table's top - with the moment it happens. `{text, through}`.
func check(name: String) -> Dictionary:
	var times := rehearsed()
	_planned = true
	if not times.has(name):
		_planned = false
		return {"text": "no act called \"%s\" could be played (%s)"
			% [name, "; ".join(notes) if not notes.is_empty() else "none was kept"], "through": 0}
	var span: Array = times[name]
	var t0 := float(span[0])
	var t1 := float(span[1])
	var act: Dictionary = {}
	for a: Variant in acts:
		if String((a as Dictionary)["name"]) == name:
			act = a
	# What moves in it, and the meshes that do not - a part's copies moved as one together
	var movers: Array = []          # [{nodes, label}]
	for tr: Variant in act["tracks"]:
		var ch := String((tr as Dictionary).get("_ch", ""))
		if not ch.ends_with(":pose"):
			continue
		if ch.begins_with("t"):
			var ti := int((tr as Dictionary)["_ti"])
			movers.append({"nodes": [(things[ti] as Dictionary)["node"]], "label": String((things[ti] as Dictionary)["name"]),
				"rest": _world_rest_thing(ti),
				"slot": _world_rest_thing(ti) * ((things[ti] as Dictionary)["box"] as AABB)})
			continue
		var wi := int((tr as Dictionary)["_wi"])
		var of := String((things[(works[wi] as Dictionary)["thing"]] as Dictionary)["name"])
		if ch.begins_with("g"):
			var g: Dictionary = groups[int((tr as Dictionary)["_gi"])]
			var nodes: Array = (g["members"] as Array).map(func(m: int) -> Node3D: return (works[m] as Dictionary)["node"])
			var slot := AABB()
			for k in (g["members"] as Array).size():
				var mk := int((g["members"] as Array)[k])
				var b: AABB = (_rest["w%d:pose" % mk] as Transform3D) \
					* (((works[mk] as Dictionary)["w"] as Dictionary).get("box", AABB()) as AABB)
				slot = b if k == 0 else slot.merge(b)
			movers.append({"nodes": nodes, "label": "%s's %s (all %d, as one)" % [of, String(g["name"]), nodes.size()],
				"rest": _rest["w%d:pose" % int((g["members"] as Array)[0])], "slot": slot})
		else:
			movers.append({"nodes": [(works[wi] as Dictionary)["node"]], "label": "%s's %s" % [of, _part_label(wi)],
				"rest": _rest["w%d:pose" % wi],
				"slot": (_rest["w%d:pose" % wi] as Transform3D)
					* (((works[wi] as Dictionary)["w"] as Dictionary).get("box", AABB()) as AABB)})
	var lines := PackedStringArray()
	lines.append("\"%s\" (beat %s) runs %.1f s%s."
		% [name, String(act["beat"]), t1 - t0, " here (\"under\": as long as its words leave it)" if bool(act["under"]) else ""])
	# ...what its members say of it first (what it paints, and what no act paints yet), and after (what was done with it: what
	# its pours did)
	for m in members:
		lines.append_array(m.work_said_of(act, t0, t1))
	var after := PackedStringArray()
	for m in members:
		after.append_array(m.work_said_after(act, t0, t1))
	if movers.is_empty():
		# ...nothing moved: what a member did with it (what it built), else what it changed
		var did := PackedStringArray()
		for m in members:
			did.append_array(m.work_said_still(act))
		if not did.is_empty():
			lines.append_array(did)
		else:
			lines.append("Nothing in it moves from its place: it changes what things are (their fill, size, color, glow).")
		lines.append_array(after)
		tick(t1)
		_planned = false
		return {"text": "\n".join(lines), "through": 0}
	var still := TriangleMesh.new()
	var faces := PackedVector3Array()
	var by_thing: Array = []     # each thing's faces, as they stand: a painting tool's own `still` leaves out what it goes into
	tick(t0)
	for th: Variant in things:
		var tf := PackedVector3Array()
		for m: Variant in (th as Dictionary)["meshes"]:
			var mi := m as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			var under_mover := false
			for mv: Variant in movers:
				for n: Variant in mv["nodes"]:
					if n == mi or (n as Node).is_ancestor_of(mi):
						under_mover = true
			if under_mover or not mi.visible or _is_soft(mi):
				continue
			var xf := _world_of(mi)
			for q in MeshFaces.of(mi.mesh):
				tf.append(xf * q)
		by_thing.append(tf)
		faces.append_array(tf)
	if not faces.is_empty():
		still = _ray_mesh(faces)
	var through := 0
	for mv: Variant in movers:
		var node: Node3D = (mv["nodes"] as Array)[0]
		var pts := PackedVector3Array()
		var owners: Array = []
		var meshes: Array = []
		# ...never what lies loose in it or stands free in it: a part of its own body (a dish's stone, a jar's cork, a mortar's
		# pestle) goes where the physics takes it, never where the hand does, so it is not counted with the dish
		var apart: Array = []
		for n: Variant in mv["nodes"]:
			for wj in works.size():
				var wn: Node = (works[wj] as Dictionary)["node"]
				if wn != n and (n as Node).is_ancestor_of(wn) and (String((works[wj] as Dictionary)["kind"]) == "free" \
						or bool(((works[wj] as Dictionary)["w"] as Dictionary).get("loose", false))):
					apart.append(wn)
		for n: Variant in mv["nodes"]:
			if n is MeshInstance3D:
				meshes.append(n)
			for c in (n as Node).find_children("*", "MeshInstance3D", true, false):
				var free_of := false
				for a: Variant in apart:
					free_of = free_of or a == c or (a as Node).is_ancestor_of(c)
				if not free_of:
					meshes.append(c)
		var share := maxi(1, meshes.size())
		for mi: Variant in meshes:
			var m := mi as MeshInstance3D
			if m.mesh == null:
				continue
			var f := MeshFaces.of(m.mesh)
			var step := maxi(1, f.size() * share / CHECK_POINTS)
			for i in range(0, f.size(), step):
				pts.append(f[i])
				owners.append(m)
		var travel := 0.0
		var fastest := 0.0
		var last := Vector3.INF
		var first_hit := ""
		var hits := 0
		var below := 0
		# A part that starts seated in something - a vial in its rack, a ladle in its pot, a stopper in its
		# bottle, as the set dresser built it or an earlier act left it - may come out of it: a point inside
		# something as the act begins is not counted until it has once come out, and after that going in
		# anywhere is.
		var seated := PackedByteArray()
		seated.resize(pts.size())
		var seated_n := 0
		# A tool pressed onto a thing meets it, never passes through it: a pestle's head ground round a mortar's
		# floor touches its sloping wall as it goes
		var pressed := _pressed_by(act, mv)
		# ...and what a painting tool goes into, it is never looked for inside at all ([method WorkPaint.touches]): measured by
		# the solids' fields, a palette's cream and the cradle under a face's rim still read points "passing through" where the
		# triangles had it inside and the field did not
		var still_of := still
		var has_faces := not faces.is_empty()
		if not (pressed.get("free", []) as Array).is_empty():
			var kept := PackedVector3Array()
			for ti in by_thing.size():
				if not (pressed["free"] as Array).has(ti):
					kept.append_array(by_thing[ti])
			has_faces = not kept.is_empty()
			still_of = _ray_mesh(kept) if has_faces else TriangleMesh.new()
		for s in CHECK_STEPS + 1:
			var t := lerpf(t0, t1, float(s) / float(CHECK_STEPS))
			tick(t)
			var mid := _world_of(node).origin
			if last != Vector3.INF:
				var step := mid.distance_to(last)
				travel += step
				fastest = maxf(fastest, step / ((t1 - t0) / float(CHECK_STEPS)))
			last = mid
			# Back where it was built it is as the set dresser built it: a vial put back in its rack is home
			var now_xf := _world_of(node)
			var home_xf: Transform3D = mv["rest"]
			var home := now_xf.origin.distance_to(home_xf.origin) < HOME_NEAR \
				and Quaternion(now_xf.basis.orthonormalized()).angle_to(Quaternion(home_xf.basis.orthonormalized())) < HOME_TURN
			var slot: AABB = (mv["slot"] as AABB).grow(SLOT_GROW)
			var cache := {}
			for i in pts.size():
				var m: MeshInstance3D = owners[i]
				if not cache.has(m):
					cache[m] = _world_of(m)
				var p: Vector3 = (cache[m] as Transform3D) * pts[i]
				var in_top := _through_ground(p)
				# ...and the room it stood in as built is its own slot: going back into it is going home
				var in_thing := not in_top and has_faces and not slot.has_point(p) and _inside(still_of, p) \
					and not (not pressed.is_empty() and _pressed_into(pressed, p, t))
				if (s == 0 or home) and (in_top or in_thing):
					if seated[i] == 0 and s == 0:
						seated_n += 1
					seated[i] = 1
				if seated[i] == 1:
					if not (in_top or in_thing):
						seated[i] = 0
					continue
				if in_top:
					below += 1
					if first_hit.is_empty():
						first_hit = "through the table's top %.1f s in" % (t - t0)
				elif in_thing:
					hits += 1
					if first_hit.is_empty():
						first_hit = "inside something else %.1f s in, at [%.1f, %.1f, %.1f] cm" \
							% [t - t0, (p.x - set_origin.x) * 100.0, p.y * 100.0, (p.z - set_origin.z) * 100.0]
		through += hits + below
		lines.append("- %s travels %.0f cm, at most %.0f cm a second. %s%s"
			% [String(mv["label"]), travel * 100.0, fastest * 100.0,
			("PASSES THROUGH: %d of its points at the moments looked at - first %s. Fix it: move it clear, `press` it onto the surface, or lift it." % [hits + below, first_hit])
				if hits + below > 0 else "Nothing passes through anything.",
			(" It starts seated in something (%d of its points, as it was built or left): coming out of it is not counted."
				% seated_n) if seated_n > 0 else ""])
	for m in members:
		lines.append_array(m.work_said_moves(act, t0, t1))
	lines.append_array(after)
	_planned = false
	tick(t1)
	return {"text": "\n".join(lines), "through": through}


## Whether [param p] (the set's space) is through the ground the work stands on: a member's to say ([method
## WorkMember.work_through_ground]: the table's top).
func _through_ground(p: Vector3) -> bool:
	return members.any(func(m: WorkMember) -> bool: return m.work_through_ground(p))


## The things a mover [param mv] of [param act] is pressed onto (a law's `press`, its tip's or its grip's): `{tis: their
## numbers, own: the mover's own works, free: those it meets at any depth, parts: thing -> the parts of it named ("thing/part"),
## where only those are met}` - none pressed, empty.
func _pressed_by(act: Dictionary, mv: Dictionary) -> Dictionary:
	var tis: Array = []
	var own: Array = []
	var free: Array = []
	var parts := {}
	var whole := {}
	for t: Variant in act["tracks"]:
		var tr: Dictionary = t
		if not String(tr.get("_ch", "")).ends_with(":pose") or not tr.has("_wi"):
			continue
		if not (mv["nodes"] as Array).has((works[int(tr["_wi"])] as Dictionary)["node"]):
			continue
		own.append(int(tr["_wi"]))
		for end: Variant in [tr, tr.get("tip", {}), tr.get("grip", {})]:
			if end is Dictionary and (end as Dictionary).has("press"):
				var found := _named(String((end as Dictionary)["press"]))
				if found.has("why"):
					continue
				var ti := int(found["ti"])
				if not tis.has(ti):
					tis.append(ti)
				if int(found["wi"]) >= 0:
					if not parts.has(ti):
						parts[ti] = []
					(parts[ti] as Array).append(int(found["wi"]))
				else:
					whole[ti] = true
		# ...what a member's tool meets at any depth ([method WorkMember.work_meets]: a painting tool, what it paints and the
		# pots, water and towel it goes to): where it goes is the member's law's, which the puppeteer cannot move clear
		for m in members:
			for ti: Variant in m.work_meets(tr):
				if not tis.has(ti):
					tis.append(ti)
				if not free.has(ti):
					free.append(ti)
	# ...a thing pressed whole somewhere is met whole
	for ti: Variant in whole:
		parts.erase(ti)
	return {} if tis.is_empty() else {"tis": tis, "own": own, "free": free, "parts": parts}


## Whether [param p] (the table's space) is no deeper than [constant PRESS_INTO] inside any of the things a tool is
## pressed onto ([param pressed], [method _pressed_by]) at show time [param t] - where it meets them - or inside one it meets
## at any depth (its `free`), the tool's own solids aside.
func _pressed_into(pressed: Dictionary, p: Vector3, t: float) -> bool:
	if _solids_ref.is_empty():
		return false
	var parts: Dictionary = pressed.get("parts", {})
	for sd: Variant in _solids_ref:
		var d: Dictionary = sd
		if not (pressed["tis"] as Array).has(int(d["thing"])) or (pressed["own"] as Array).has(int(d["wi"])) \
			or not d.has("field"):
			continue
		# ...of a thing pressed by a part of it, that part alone
		if parts.has(int(d["thing"])) and not (pressed.get("free", []) as Array).has(int(d["thing"])) \
				and not (parts[int(d["thing"])] as Array).any(func(pw: int) -> bool: return _of_part(int(d["wi"]), pw)):
			continue
		var pose: Transform3D = (_thing_world(int(d["oi"]), t) if String(d["owner"]) == "t" else _work_world(int(d["oi"]), t)) \
			* (d["local"] as Transform3D)
		if not (pose * (d["box"] as AABB)).grow(PRESS_INTO).has_point(p):
			continue
		var f := (d["field"] as ShapeField).sample(pose.affine_inverse() * p).x
		if f < 0.0 and (f > -PRESS_INTO or (pressed.get("free", []) as Array).has(int(d["thing"]))):
			return true
	return false


# --- what is touching, poured into, shaded and heard ------------------------------------------------------------------

## Whether channel [param ch]'s thing or part, posed [param x] at show time [param T], touches nothing:
## no point of its own surface within [constant TOUCHING] of the table's top or of any solid but its own,
## where each is then. Its surface, never its box: a round lid set on its crock has its box's corners out
## in the air past the rim.
func _aloft(ch: String, x: Transform3D, T: float) -> bool:
	var own_t := -1
	var own_w := -1
	var idx := int(ch.substr(1, ch.find(":") - 1))
	if ch.begins_with("t"):
		own_t = idx
	elif ch.begins_with("w"):
		own_w = idx
		if bool(((works[idx] as Dictionary)["w"] as Dictionary).get("loose", false)):
			return false
	else:
		return false
	# its own solids' surfaces where it is posed: the node a solid hangs from carried as the channel's node is
	var rest: Transform3D = _rest.get(ch, Transform3D.IDENTITY)
	var moved := x * rest.affine_inverse()
	var pts: Array = []
	var span := AABB()
	for sd: Variant in _solids_ref:
		var d: Dictionary = sd
		if not d.has("field") or not (int(d["thing"]) == own_t or (own_w >= 0 and _within(int(d["wi"]), own_w) == 1)):
			continue
		var pose: Transform3D = moved \
			* (_thing_world(int(d["oi"]), NAN) if String(d["owner"]) == "t" else _work_world(int(d["oi"]), NAN)) \
			* (d["local"] as Transform3D)
		for q in (d["field"] as ShapeField).surface_points():
			var p := pose * (q as Vector3)
			if p.y < TOUCHING:
				return false
			span = AABB(p, Vector3.ZERO) if pts.is_empty() else span.expand(p)
			pts.append(p)
	if pts.is_empty():
		return false
	for sd: Variant in _solids_ref:
		var d: Dictionary = sd
		if int(d["thing"]) == own_t or (own_w >= 0 and _within(int(d["wi"]), own_w) != 0) or not d.has("field"):
			continue
		var pose: Transform3D = (_thing_world(int(d["oi"]), T) if String(d["owner"]) == "t" else _work_world(int(d["oi"]), T)) \
			* (d["local"] as Transform3D)
		if not (pose * (d["box"] as AABB)).grow(TOUCHING).intersects(span):
			continue
		var inv := pose.affine_inverse()
		for p: Variant in pts:
			if (d["field"] as ShapeField).sample(inv * (p as Vector3)).x < TOUCHING:
				return false
	return true


## The mouth of what a pour names ([param into]: a thing, a part - "vial 1" or "rack/vial 1" - or a point
## "thing.point") at show time [param T]: `{at: the middle of its rim (the table's space), r: its radius
## (meters)}` - a point's, 1 cm across - or empty, naming nothing on the table.
func _mouth_of(into: String, T: float) -> Dictionary:
	var name := into.strip_edges()
	if name.is_empty():
		return {}
	var wi := _work_named(name)
	var ti := -1
	if wi < 0:
		var low := name.to_lower()
		for k in works.size():
			if _part_label(k).to_lower() == low or String((works[k] as Dictionary)["name"]).to_lower() == low:
				wi = k
				break
	if wi < 0:
		ti = _thing_named(name)
	if wi < 0 and ti < 0:
		if name.contains("."):
			var p := place_of(name, Vector3.INF, T)
			return {"at": p, "r": 0.01} if p != Vector3.INF else {}
		return {}
	# ...its inside's rim where it is now: of the part, or of the thing's biggest inside
	var best := -1.0
	var out := {}
	for L: Variant in _liquids_ref:
		var sd: Dictionary = _solids_ref[int((L as Dictionary)["solid"])]
		var mine := _within(int(sd["wi"]), wi) == 1 if wi >= 0 else int(sd["thing"]) == ti
		if not mine or float((L as Dictionary)["full_v"]) <= best:
			continue
		best = float((L as Dictionary)["full_v"])
		var vs: Vessel = (L as Dictionary)["vessel"]
		var xf: Transform3D = (_thing_world(int(sd["oi"]), T) if String(sd["owner"]) == "t" else _work_world(int(sd["oi"]), T)) \
			* (sd["local"] as Transform3D)
		var mid := Vector3.ZERO
		var top := -INF
		for q in vs.rim:
			var p := xf * q
			mid += p
			top = maxf(top, p.y)
		mid /= float(maxi(vs.rim.size(), 1))
		var rad := 0.0
		for q in vs.rim:
			rad = maxf(rad, Vector2((xf * q).x - mid.x, (xf * q).z - mid.z).length())
		out = {"at": Vector3(mid.x, top, mid.z), "r": rad}
	if out.is_empty():
		var p := place_of((String((things[ti] as Dictionary)["name"]) if ti >= 0
			else String((things[int((works[wi] as Dictionary)["thing"])] as Dictionary)["name"])) + ".top", Vector3.INF, T)
		return {"at": p, "r": 0.01} if p != Vector3.INF else {}
	return out


## Each thing's shade on the cloth where the thing is now: gone while it is lifted or tipped, under it
## where it is set down - a thing moved whole, or one whose moving part is most of it, seen from above and
## in height (a pestle that is its own thing; a mortar's pestle leaves the mortar's shade alone, and a sheet
## drawn off a pad or a lid lifted off its box leaves the shade under the thing: the shade's slab, a few
## millimeters tall, would stand over a sheet laid flat and shade it). The one place the work reads back what
## it posed: the shade follows the pose, never the other way. Test: tests/world/sheet_shade_check.gd.
func _tick_shades() -> void:
	for ti in things.size():
		var th: Dictionary = things[ti]
		var shades: Array = th["shades"]
		if shades.is_empty():
			continue
		var rest := _world_rest_thing(ti)
		var now := _world_of(th["node"])
		var box: AABB = th["box"]
		var area := maxf(box.size.x * box.size.z, 1e-8)
		var probe := box.get_center()
		# A free part that is most of the thing carries the shade as the thing would
		for wi: Variant in th["works"]:
			var wk: Dictionary = works[wi]
			if String(wk["kind"]) != "free" or not _part_moves(int(wi)):
				continue
			var wb: AABB = (wk["w"] as Dictionary)["box"]
			if wb.size.x * wb.size.z >= area * SHADE_SHARE and wb.size.y >= box.size.y * SHADE_SHARE:
				now = _world_of(wk["node"])
				rest = _parent_world(wk["node"])
				probe = wb.get_center()
		var p0 := rest * Vector3(probe.x, box.position.y, probe.z)
		var p1 := now * Vector3(probe.x, box.position.y, probe.z)
		var up := (now.basis * Vector3.UP).normalized()
		var shown := p1.y - p0.y < SHADE_LIFT and up.angle_to((rest.basis * Vector3.UP).normalized()) < SHADE_TIP
		var moved := now * rest.affine_inverse()
		var yaw := atan2(moved.basis.z.x, moved.basis.z.z)
		var flat := Transform3D(Basis(Vector3.UP, yaw), Vector3(moved.origin.x, 0.0, moved.origin.z))
		for sh: Variant in shades:
			var n: Node3D = (sh as Dictionary)["node"]
			if not is_instance_valid(n):
				continue
			n.visible = shown
			n.transform = flat * ((sh as Dictionary)["xf"] as Transform3D)


## What boils at show time [param t] ([constant Motions.STATES] `boil`): `[{wi, boil, at (its surface's middle, the
## table's space), size (meters across)}]` - those boiling at all.
func boiling(t: float) -> Array:
	var out: Array = []
	for wi in works.size():
		var ch := "w%d:boil" % wi
		if not _chan.has(ch) and not _runs_of.has(ch) and float(_rest.get(ch, 0.0)) <= 0.0:
			continue
		var b := float(value(ch, t))
		if b <= BOIL_HEARD:
			continue
		var box: AABB = ((works[wi] as Dictionary)["w"] as Dictionary).get("box", AABB())
		var top := _work_world(wi, t) * Vector3(box.get_center().x, box.end.y, box.get_center().z)
		out.append({"wi": wi, "boil": b, "at": top, "size": maxf(box.size.x, box.size.z)})
	return out
