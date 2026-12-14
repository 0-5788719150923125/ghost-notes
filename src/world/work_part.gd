extends FormatPart
class_name WorkPart

## WorkPart - what a hand carries in a world, moved by the one act engine (next/formats_as_data.md; [Work]): the set's things a
## hand carries (`things`, by role; each standing in the node its generator's `work_nodes` names, else its rig's) and each part's
## (its `work_things()`), carried by every part's acts along the ways and to the places the parts lay ([method Format.part_work],
## their `work_paths()` and `work_places()`) or by the laws of the members a part brings (its `work_members()`, [WorkMember]),
## placed at their times once the eye's looks are laid ([method looked]) and posed each
## frame, told where the eye is ([method pose]). Built as the set stands; bound again only where the acts themselves change, else
## told their times.
##
## Or THE FORMAT'S WRITTEN ACTS (`written`: a table's `acts.json`, read through its own member's hooks, [WorkMember]): the work
## held from the first time it is asked, its first member the format's own; built over the set as the format builds it ([method
## build_written], on the format's worker), placed in beats under the words by the format's `beats` part once its placing part has
## placed the reading ([method place_written]) and played where the format's frame asks ([method tick]), the format keeping its
## frame's order; the set standing, the eye looking and the parts posing leave it be. Where the frame asks next, the show's time
## is held while a member is behind it ([method waits]: [method WorkMember.work_behind], what the transport sees it waiting for
## the part's `waits_as`), a member's work reaching on while the show is paused and the feed told how far ahead it is ready
## ([method WorkMember.work_reach], [method WorkMember.work_ready_to]); then the work is heard ([method heard]: what a member
## brings to play its sounds, [method WorkMember.work_heard], on the host the format hands it).
##
## Test: tests/world/dispatch_check.gd (what a hand carries on the desk), tests/studio/studio_track_check.gd (the
## studio's things), tests/world/table_work_check.gd (a table's written acts).

const FIELDS := {
	"things": {"label": "Carried", "type": "list", "of": {"type": "ref", "to": "roles"}, "default": [],
		"blurb": "The set's things a hand carries, by role (each part adds its own)."},
	"written": {"label": "Written acts", "type": "toggle", "default": false,
		"blurb": "The format's own written acts in place of the parts': built as the format builds, placed in beats under the words, played where the format's frame asks."},
	"waits_as": {"label": "Waits as", "type": "text", "default": "the work",
		"blurb": "What the transport sees the show's time wait for while the work is behind it, and how far ahead it is ready."},
}
## How far ahead a paused show's work is made, at the most (seconds): to its end, for any show a note makes.
const PAUSED_AHEAD := 1800.0

## The work, and each thing's index in it by its name (null before the set stands; the format's written acts' made the first time
## it is asked).
var work: Work:
	get:
		if _work == null and bool(setting("written")):
			_work = Work.new()
		return _work
	set(v):
		_work = v
var things := {}
var _work: Work = null
var _root: Node3D = null
var _acts_key := ""
var _seed := 1
var _waiting := false              # the show's time held for the work ([method waits])
var _ready_said := false           # the feed told how far ahead the work is ready
var _heard: Object = null          # what plays the work's sounds ([method heard])
var _heard_of: Work = null         # ...the work it was asked of


## The settings its frame reads, read once into typed fields (again as a note sets one, [method settings_changed]).
func _take_settings() -> void:
	_settings_taken = true
	_written = bool(setting("written"))
	_waits_as = String(setting("waits_as"))


func settings_changed() -> void:
	_settings_taken = false


var _settings_taken := false
var _written := false
var _waits_as := ""


func took(_parsed: Dictionary, seed: int, _fresh: bool) -> void:
	_seed = seed


func reseed(seed: int) -> void:
	_seed = seed


## The set stood: the work built on it, its things taken in, its places the parts'.
func stood(on: Dictionary) -> void:
	if bool(setting("written")):
		return
	var made: Dictionary = on.get("generated", {})
	_root = made.get("desk_root", on.get("root"))
	work = Work.new()
	work.set_root = _root
	work.seed = _seed
	# (what each part brings to the work: the members that pose its own laws, [WorkMember])
	for p in format.parts:
		if p != self and p.has_method("work_members"):
			for m: Variant in p.call("work_members"):
				work.join(m)
	things = {}
	for p in format.parts:
		if p != self and p.has_method("work_things"):
			for th: Variant in p.call("work_things"):
				_take(String((th as Dictionary)["name"]), (th as Dictionary)["rig"], (th as Dictionary)["node"])
	var nodes: Dictionary = made.get("work_nodes", {})
	var rigs: Dictionary = on.get("rigs", {})
	for role: Variant in setting("things"):
		var rig: Variant = rigs.get(String(role))
		if rig is PropRig:
			var node: Variant = nodes.get(String(role), (rig as PropRig).node)
			if node is Node3D:
				_take(String(role), rig, node)
	var places := {}
	for p in format.parts:
		if p != self and p.has_method("work_places"):
			places.merge(p.call("work_places"))
	work.places = places
	work.build({"acts": [], "notes": [], "found": true}, 0)
	_acts_key = ""
	# (acts that do not wait for the plan, a thing's whole-show way, bound at once)
	looked()


func _take(name: String, rig: PropRig, node: Node3D) -> void:
	if rig == null or node == null:
		return
	var b := rig.built
	things[name] = work.things.size()
	work.take({"name": name}, {"size": b.get("size", AABB()), "meshes": b.get("meshes", []), "works": [], "wicks": []}, node)


## The acts placed and the eye's looks laid ([method SpinePart.plan_after]): every part's acts made the work's, each placed at
## its time, along the ways the parts lay.
func looked() -> void:
	if work == null or bool(setting("written")):
		return
	var written: Array = []
	var out: Array = []
	for x: Variant in format.part_work(func(name: String) -> int: return int(things.get(name, -1))):
		var t0 := float(x["t0"])
		var t1 := float(x["t1"])
		if t0 == INF or not (t1 > t0):
			continue
		out.append({"i": written.size(), "t0": t0, "t1": t1})
		written.append([String(x["name"]), x["tracks"]])
	var paths := {}
	for p in format.parts:
		if p.has_method("work_paths"):
			paths.merge(p.call("work_paths"))
	work.paths = paths
	# (...the parts' tracks as they wrote them say whether anything changed; only a change makes them records again)
	var key := str(written)
	if key != _acts_key:
		_acts_key = key
		var acts: Array[Act] = []
		for nt: Variant in written:
			var list: Array[ActTrack] = []
			for t: Variant in (nt as Array)[1]:
				list.append(ActTrack.of(t as Dictionary))
			acts.append(Act.found(String((nt as Array)[0]), list))
		work.rebind({"acts": acts, "notes": [], "found": true}, 0)
	work.place_runs(out, format.now())


## What a hand carries at [param t], told where the eye is (in the set's own space).
func pose(t: float) -> void:
	if not _settings_taken:
		_take_settings()
	if work == null or _written:
		return
	var cam := format.world_camera
	if cam != null:
		var inv := _root.global_transform.affine_inverse() if _root != null and _root.is_inside_tree() else Transform3D.IDENTITY
		work.eye = inv * cam.global_transform
		work.eye_fov = cam.fov
	work.tick(t)


# --- the format's written acts --------------------------------------------------------------------

## The format's written acts [param raw] (as its file holds them) built over the set as it stands ([method Work.build]), the
## reading's [param beats] and what is heard of the set [param sound]: inside the format's build, off the tree.
func build_written(raw: Variant, beats: int, sound: Dictionary = {}) -> void:
	work.build(raw, beats, sound)


## ...other acts [param raw] bound to the same set, nothing built again ([method Work.rebind]).
func rebind_written(raw: Variant, beats: int) -> void:
	work.rebind(raw, beats)


## ...placed in beats under the words by the format's `beats` part, from the reading's placed actions [param sched], its walk
## [param parse], when each word was said ([param said0], [param said1]), each word's estimate [param est] and the time [param
## now] (`place` of that part).
func place_written(sched: Array, parse: Dictionary, said0: PackedFloat32Array, said1: PackedFloat32Array,
		est: PackedFloat32Array, now: float) -> void:
	(format.part_by("beats")).call(&"place", work, sched, parse, said0, said1, est, now)


## ...and played at show time [param t] at the point in its frame the format asks it ([method Work.tick]).
func tick(t: float) -> void:
	work.tick(t)


## ...then the show's time held while a member is behind it at [param t] ([method WorkMember.work_behind]; each asked, only of a
## work on the stage), each member's work reaching on while the show is paused - to the show's end, its own clock [param offset]
## ahead of the show's - and the feed told how far ahead the work is ready ([method WorkMember.work_reach], [method
## WorkMember.work_ready_to]): what was made while nobody watched plays with nothing making beside it, and the transport shows it
## as a video player shows what it has buffered.
func waits(t: float, offset: float) -> void:
	var feed := format.feed
	if feed == null:
		return
	if not _settings_taken:
		_take_settings()
	var behind := false
	for m in work.members:
		if m.work_behind(t):
			behind = true
	if behind != _waiting:
		_waiting = behind
		feed.wait_for(_waits_as, behind)
	var left := feed.show_length() + offset - t + 2.0 if feed.show_length() > 0.0 else PAUSED_AHEAD
	var ahead := minf(left, PAUSED_AHEAD) if feed.paused() else 0.0
	var ready: Variant = null
	for m in work.members:
		m.work_reach(ahead)
		var to: Variant = m.work_ready_to(t)
		if to != null:
			ready = float(to) if ready == null else minf(float(ready), float(to))
	if ready != null:
		feed.ready_ahead(_waits_as, maxf(float(ready) - t, 0.0))
		_ready_said = true


## ...then the work heard at [param t]: what a member brings to play its sounds ([method WorkMember.work_heard]), asked once a
## work, kept ahead of the show in a player under [param host].
func heard(t: float, host: Node) -> void:
	if _heard_of != work:
		if _heard != null:
			_heard.call("stop")
		_heard = null
		_heard_of = work
		for m in work.members:
			var h: Variant = m.work_heard()
			if h != null:
				_heard = h
				break
	if _heard != null:
		_heard.call("tick", t, host)


## Whether a hand has thing [param key] now - an act running that moves it ([member Work.runs]): what the show audit never faults a thing
## for ([method SetPart.audit_things]).
func holds(key: String) -> bool:
	if _work == null:
		return false
	var now := format.now()
	for r: Dictionary in _work.runs:
		if float(r["t0"]) <= now and now < float(r["t1"]):
			for tr in _work.acts[int(r["i"])].tracks:
				if tr.thing == key:
					return true
	return false


## Its sounds stopped (each taken off its host), to begin again the next time it is heard.
func hush() -> void:
	if _heard != null:
		_heard.call("stop")


## The show's time held for the work whatever its members say (the format building it away); the next [method waits] lets it go.
func hold_show() -> void:
	if format.feed != null and not _waiting:
		_waiting = true
		format.feed.wait_for(String(setting("waits_as")), true)


## The format off the stage: its sounds stopped, the show's time never held for it, the feed told it is ready for nothing.
func let_go() -> void:
	hush()
	if _waiting and format.feed != null:
		_waiting = false
		format.feed.wait_for(String(setting("waits_as")), false)
	if _ready_said and format.feed != null:
		format.feed.ready_ahead(String(setting("waits_as")), -1.0)


## The session's end: the show's hold let go with it (the session's own stop clears it); a work making on is not waited for again.
func release() -> void:
	_waiting = false
