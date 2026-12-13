extends "res://tests/probe_case.gd"

## studio_track_check - one motion, seen and heard, worked out one way for the card and the scene (the studio
## (data/formats/studio.json), [HandsWork], [VerbLaws]), on the fixture show (studio_audit_probe.gd's). It holds:
##
## - WHAT IS HEARD IS WHERE IT IS DRAWN, THE PUSH THAT KEEPS THE HELD THINGS CLEAR INCLUDED: at every moment an act that holds a
##   thing kept clear sounds (the knock, the scrape, the brush on the windscreen and the lens), each contact's place in the window
##   the host is handed for it is where the thing is drawn then (the brush's tip, its hairs lying on the hard face they are
##   pressed past; the point of the block the act's own motion
##   hears), and each knock is heard where the held block is drawn as it lands, posed at that very moment - within [constant NEAR]
##   everywhere, and where the push acts (control: the act's lanes as made, with no push, stand off where it is drawn by the
##   push's own size - the fixture's head leaning in pushes the blocks some 12 cm);
## - the lanes are made from the corrected motion: a brush whose hard parts are kept out of a wider fur is heard where its
##   corrected tip is (control: one made with nothing kept out is heard elsewhere where the push acts);
## - the card plans what the scene plays ([method HandsWork.of_take], [method HandsWork.made_of] on the take's words and the
##   show's head): the head performed alike, every act begins and ends where the scene places it, and every window the scene
##   plays, pushed as it is, is one the card makes (control: the take said a second later is placed otherwise);
## - a window is made again where its push changed and only there: the scene's push worked out afresh keeps every key, and the eye
##   put back in the chair (another push) keys anew windows a push moved, never one of an act that holds nothing kept clear;
## - [method Format.advance] costs a lookup a thing: its cost is said (the thread's own clock, [code]tests/work_clock.gd[/code]).
##
##   tests/run_boot_probe.sh tests/studio/studio_track_check.gd 300

const PROBE := preload("res://tests/studio/studio_audit_probe.gd")
const WorkClock := preload("res://tests/work_clock.gd")
const HOME := "res://dist/studio_track_check"
## How near what is heard must be to where it is drawn (m): the host's lanes keep a tenth of a millimeter.
const NEAR := 0.003
## A push this long or longer acts (m); a contact pressed this hard or harder is heard (N).
const PUSHED := 0.005
const TOUCHING := 0.01


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var was_root := Library.root
	var home := ProjectSettings.globalize_path(HOME)
	DirAccess.make_dir_recursive_absolute(home)
	if not FileAccess.file_exists(home.path_join(".gdignore")):
		FileAccess.open(home.path_join(".gdignore"), FileAccess.WRITE).close()
	var show := PROBE.fixture_show(home.path_join("library"))
	var st := PROBE.mount(self, show)
	var studio: Format = st["studio"]
	var stood: bool = await PROBE.stand(st, get_tree())
	_ok(stood, "the studio stands and its acts are made")
	if not stood:
		await _end(st, was_root)
		return
	var knock := _act_of(studio, "knock", "blocks")
	var rigs: Dictionary = studio.world_set["rigs"]
	var geo: Dictionary = studio.world_set["geo"]
	var lis: Transform3D = geo["listener"]
	var tip_raw: Variant = (rigs["brush"] as PropRig).point_in_thing("tip")
	# per kind of act: moments, worst off where it is drawn; where the push acts: moments, worst, the most push, and the control's
	# worst difference from the push's size
	var by := {}
	var all := {"n": 0, "worst": 0.0, "pn": 0, "pworst": 0.0, "pmost": 0.0, "ctrl": 0.0, "ctrl_least": INF}
	var hits_seen := {}
	var cost := [0.0]
	var ok: bool = await PROBE.drive(st, 0.0, PROBE.end_of(st), 30.0, get_tree(), func(t: float) -> void:
		var hits: Array = []
		for i in mini((studio.part(HandsPart) as HandsPart)._made.size(), (studio.part(HandsPart) as HandsPart)._t0.size()):
			if (studio.part(HandsPart) as HandsPart)._made[i] == null or (studio.part(HandsPart) as HandsPart)._t0[i] == INF \
				or i >= (studio.part(HandsPart) as HandsPart)._keys.size() or (studio.part(HandsPart) as HandsPart)._keys[i] \
				== null:
				continue
			var m: Dictionary = (studio.part(HandsPart) as HandsPart)._made[i]
			var k := _frame_of(m)
			var u := t - (studio.part(HandsPart) as HandsPart)._t0[i]
			if k.is_empty() or u < 0.0 or t > (studio.part(HandsPart) as HandsPart)._t1[i]:
				continue
			var verb := String(((studio.part(HandsPart) as HandsPart)._acts[i] as Dictionary)["verb"])
			var push := (studio.part(HandsPart) as HandsPart).clear_at(k, t)
			# each contact where the host hears it, against where it is drawn now
			var heard := _heard_at(studio, i, u)
			var own: Array = (m["sound"] as Dictionary)["contacts"]
			var lr := float((m["sound"] as Dictionary).get("lane_rate", Gesture.RATE))
			for c in mini(heard.size(), own.size()):
				var h: Variant = heard[c]
				var o: Variant = _lane_at((own[c] as Dictionary)["lanes"], u * lr)
				if h == null or o == null or float((h as Dictionary)["force"]) < TOUCHING:
					continue
				var at0: Vector3 = lis * ((o as Dictionary)["at"] as Vector3)
				var drawn := _laid(m, u, (rigs["brush"] as PropRig).node.transform * (tip_raw as Vector3), push) \
					if k == "brush" and tip_raw is Vector3 \
					else _drawn(rigs, m, k, u, at0)
				_count(by, all, verb, (lis * ((h as Dictionary)["at"] as Vector3)).distance_to(drawn), at0.distance_to(drawn),
					push.length())
			hits.append_array(_hits_near(studio, i, t, hits_seen))
		# each knock where the held block is drawn as it lands: the studio posed at that very moment
		for hv: Variant in hits:
			var hd: Dictionary = hv
			var i := int(hd["i"])
			var m: Dictionary = (studio.part(HandsPart) as HandsPart)._made[i]
			var k := _frame_of(m)
			(studio.part(WorkPart) as WorkPart).pose(float(hd["t"]))
			var at0: Vector3 = lis * (hd["own"] as Vector3)
			var drawn := _drawn(rigs, m, k, float(hd["u"]), at0)
			_count(by, all, String(((studio.part(HandsPart) as HandsPart)._acts[i] as Dictionary)["verb"]) + " hit",
				(lis * (hd["at"] as Vector3)).distance_to(drawn),
				at0.distance_to(drawn), (studio.part(HandsPart) as HandsPart).clear_at(k, float(hd["t"])).length())
		if not hits.is_empty():
			(studio.part(WorkPart) as WorkPart).pose(t)
		if absf(t - ((studio.part(HandsPart) as HandsPart)._t0[knock] + 4.0)) < 0.5 / 30.0:
			cost[0] = WorkClock.cost_ms(func() -> void:
				for _i in 20:
					studio.advance(null, 0.0, 1.0), Callable(), 5) / 20.0)
	_ok(ok, "the fixture show plays to its end")
	var kinds := PackedStringArray()
	for v: Variant in by:
		kinds.append("%s %.2f mm over %d" % [v, float(by[v]["worst"]) * 1000.0, int(by[v]["n"])])
	_ok(int(all["n"]) > 100 and float(all["worst"]) < NEAR and by.has("brush") and by.has("scrape") and by.has("knock hit")
		and int(by["knock hit"]["n"]) >= 2,
		"every act holding a thing kept clear is heard where it is drawn: %.2f mm at worst over %d moments (%s)"
			% [float(all["worst"]) * 1000.0,
		int(all["n"]), ", ".join(kinds)])
	_ok(int(all["pn"]) > 30 and float(all["pmost"]) > 0.05 and float(all["pworst"]) < NEAR,
		"...where the push acts too: %.2f mm at worst over %d moments, the push up to %.1f cm"
			% [float(all["pworst"]) * 1000.0, int(all["pn"]),
		float(all["pmost"]) * 100.0])
	_ok(int(all["pn"]) > 30 and float(all["ctrl"]) < NEAR and float(all["ctrl_least"]) >= PUSHED - NEAR,
		"control: its lanes as made, with no push, stand off where it is drawn by the push's size (%.2f mm from it at worst; %.1f cm off at least)" \
		% [float(all["ctrl"]) * 1000.0, float(all["ctrl_least"]) * 100.0])
	print("  cost  advance with the blocks held: %.3f ms a frame (%s)"
		% [cost[0], "the thread's own clock" if WorkClock.is_thread_clock() else "the wall clock"])
	_check_lanes(studio, _act_of(studio, "brush", "fur"), geo)
	_check_groups(studio, _act_of(studio, "brush", "fur"), geo)
	_check_plan(studio, show)
	await _check_keys(studio)
	await _end(st, was_root)


## The brush's tip [param tip] (drawn, pushed clear by [param push]) as its hairs are seen at moment [param u] of motion [param
## m]: pressed past the hard face under them (its `hards` and `normals` as made, moved by the push), they lie on it.
static func _laid(m: Dictionary, u: float, tip: Vector3, push: Vector3) -> Vector3:
	var hards: PackedVector3Array = (m.get("hards", {}) as Dictionary).get("brush", PackedVector3Array())
	var nrms: PackedVector3Array = (m.get("normals", {}) as Dictionary).get("brush", PackedVector3Array())
	if hards.is_empty() or nrms.size() != hards.size():
		return tip
	var j := clampi(int(u * Gesture.RATE), 0, hards.size() - 1)
	var n := nrms[j].normalized()
	if n.is_zero_approx():
		return tip
	return tip - n * minf((tip - push - hards[j]).dot(n), 0.0)


## A moment's measure counted: under kind [param kind] and in [param all] - how far what is heard is from where it is drawn
## ([param off]), and, where the push ([param push] long) acts, how far the lanes as made are ([param ctrl]) beside the push's
## size.
static func _count(by: Dictionary, all: Dictionary, kind: String, off: float, ctrl: float, push: float) -> void:
	if not by.has(kind):
		by[kind] = {"n": 0, "worst": 0.0}
	by[kind]["n"] = int(by[kind]["n"]) + 1
	by[kind]["worst"] = maxf(float(by[kind]["worst"]), off)
	all["n"] = int(all["n"]) + 1
	all["worst"] = maxf(float(all["worst"]), off)
	if push < PUSHED:
		return
	all["pn"] = int(all["pn"]) + 1
	all["pworst"] = maxf(float(all["pworst"]), off)
	all["pmost"] = maxf(float(all["pmost"]), push)
	all["ctrl"] = maxf(float(all["ctrl"]), absf(ctrl - push))
	all["ctrl_least"] = minf(float(all["ctrl_least"]), ctrl)


## The thing motion [param m]'s sound is heard on, "" for none kept clear: the brush, else the held block (the one under), else
## the other.
static func _frame_of(m: Dictionary) -> String:
	var tracks: Dictionary = m["tracks"]
	for k: Variant in ["brush", "block_b", "block_a"]:
		if tracks.has(k) and not HandsWork.held_of(m, {"hands": HandsPart.of("studio")}).is_empty():
			return k
	return ""


## Where a point heard at [param at0] by the act's own motion [param m] (as made, at [param u] s into it) is drawn: carried with
## thing [param k] where its rig stands now (its place and turn: a track carries no size).
static func _drawn(rigs: Dictionary, m: Dictionary, k: String, u: float, at0: Vector3) -> Vector3:
	var node := (rigs[k] as PropRig).node.transform
	var own := Work.track_at((m["tracks"] as Dictionary)[k], u)
	return Transform3D(node.basis.orthonormalized(), node.origin) * (own.affine_inverse() * at0)


## Each contact of act [param i] as the host is handed it at [param u] seconds into the act - `{at, force}` (the listener's
## frame), null for one it has no lane for then - in the window sounding then.
static func _heard_at(studio: Format, i: int, u: float) -> Array:
	var ks: PackedStringArray = (studio.part(HandsPart) as HandsPart)._keys[i]
	var st: PackedFloat32Array = (studio.part(HandsPart) as HandsPart)._starts[i]
	var j := -1
	for w in ks.size():
		if float(st[w]) <= u:
			j = w
	if j < 0 or not (studio.part(HandsPart) as HandsPart)._specs.has(ks[j]):
		return []
	var spec: Dictionary = (studio.part(HandsPart) as HandsPart)._specs[ks[j]]
	var lr := float(spec.get("lane_rate", Gesture.RATE))
	var i0 := int(floor((float(st[j]) - float(spec.get("skip", 0.0))) * lr))
	var out: Array = []
	for c: Variant in spec.get("contacts", []):
		out.append(_lane_at((c as Dictionary)["lanes"], u * lr - float(i0)))
	return out


## Lanes [param lanes] (as made or as handed to the host) at sample [param x], between samples: `{at, force}`, null outside them.
static func _lane_at(lanes: Dictionary, x: float) -> Variant:
	var xs: Variant = lanes["x"]
	var ys: Variant = lanes["y"]
	var zs: Variant = lanes["z"]
	var fs: Variant = lanes["force"]
	var n: int = len(xs)
	if x < 0.0 or x > float(n - 1):
		return null
	var a := int(x)
	var b := mini(a + 1, n - 1)
	var f := x - float(a)
	var p0 := Vector3(float(xs[a]), float(ys[a]), float(zs[a]))
	var p1 := Vector3(float(xs[b]), float(ys[b]), float(zs[b]))
	return {"at": p0.lerp(p1, f), "force": lerpf(float(fs[a]), float(fs[b]), f)}


## Act [param i]'s hits the host is handed that land within half a frame of show time [param t], each once ([param seen]): `{i, t,
## u, at, own}` - when (show time, and s into the act), where the host hears it and where the act's own motion as made has it (the
## listener's).
static func _hits_near(studio: Format, i: int, t: float, seen: Dictionary) -> Array:
	var out: Array = []
	var m: Dictionary = (studio.part(HandsPart) as HandsPart)._made[i]
	var own: Array = (m["sound"] as Dictionary)["hits"]
	if own.is_empty():
		return out
	var ks: PackedStringArray = (studio.part(HandsPart) as HandsPart)._keys[i]
	var st: PackedFloat32Array = (studio.part(HandsPart) as HandsPart)._starts[i]
	for j in ks.size():
		var spec: Dictionary = (studio.part(HandsPart) as HandsPart)._specs.get(ks[j], {})
		for hv: Variant in spec.get("hits", []):
			var h: Dictionary = hv
			var u := float(h["t"]) + float(st[j]) - float(spec.get("skip", 0.0))
			var th := (studio.part(HandsPart) as HandsPart)._t0[i] + u
			var key := "%d:%.3f" % [i, u]
			if absf(th - t) > 0.5 / 30.0 + 1e-6 or seen.has(key):
				continue
			for ov: Variant in own:
				if absf(float((ov as Dictionary)["t"]) - u) < 1e-3:
					seen[key] = true
					var oa: Array = (ov as Dictionary)["at"]
					out.append({"i": i, "t": th, "u": u, "at": Vector3(float(h["at"][0]), float(h["at"][1]), float(h["at"][2])),
						"own": Vector3(float(oa[0]), float(oa[1]), float(oa[2]))})
					break
	return out


## The lanes are made from the corrected motion: the brush on the windscreen with its hard parts kept out of a fur wider by 3 cm.
func _check_lanes(studio: Format, i: int, geo: Dictionary) -> void:
	var act: Dictionary = (studio.part(HandsPart) as HandsPart)._acts[i]
	var wide := geo.duplicate(true)
	wide["ball"]["out"] = float(geo["ball"]["out"]) + 0.03
	var kept := HandsWork.made(act, wide, 30.0)
	var loose := wide.duplicate(true)
	loose["tools"]["brush"]["hard"] = []
	var free := HandsWork.made(act, loose, 30.0)
	var lis: Transform3D = geo["listener"]
	var tip_v: Vector3 = HandLayer.tip_at(geo, "brush")
	var own := 0.0
	var apart := 0.0
	var lanes: Dictionary = ((kept["sound"] as Dictionary)["contacts"] as Array)[0]["lanes"]
	var other: Dictionary = ((free["sound"] as Dictionary)["contacts"] as Array)[0]["lanes"]
	for j in range(int(HandsWork.COME * Gesture.RATE) + 30, (lanes["x"] as PackedFloat32Array).size() - 30, 30):
		var drawn := Work.track_at((kept["tracks"] as Dictionary)["brush"], float(j) / Gesture.RATE) * tip_v
		own = maxf(own, (lis * Vector3(lanes["x"][j], lanes["y"][j], lanes["z"][j])).distance_to(drawn))
		apart = maxf(apart, (lis * Vector3(other["x"][j], other["y"][j], other["z"][j])).distance_to(drawn))
	_ok(own < 0.002, "a brush kept out of a wider fur is heard where its corrected tip is (%.2f mm)" % (own * 1000.0))
	_ok(apart > 0.01, "control: one made with nothing kept out is heard %.1f cm from it where the push acts" % (apart * 100.0))


## Each act heard moved by its own thing's push alone ([method HandsWork.heard]): the brush on the windscreen's every lane moved
## by a push on the brush (2 cm up over all of it, as one handed on is pushed), and left as made by one on the blocks.
func _check_groups(studio: Format, i: int, geo: Dictionary) -> void:
	var m: Dictionary = (studio.part(HandsPart) as HandsPart)._made[i]
	var t0 := (studio.part(HandsPart) as HandsPart)._t0[i]
	var up := Vector3(0.0, 0.02, 0.0)
	var track := ThingTrack.new()
	track.rate = HandsWork.CLEAR_RATE
	track.t0 = t0 - 1.0
	var n := int(ceil((float(m["secs"]) + 3.0) * track.rate)) + 1
	track.pos.resize(n)
	track.push.resize(n)
	track.push.fill(up)
	var on_brush := {"sig": "brush", "group": "brush", "roles": ["brush"], "from": track.t0, "to": track.t1(), "track": track}
	var on_blocks := on_brush.merged({"sig": "blocks", "group": "blocks", "roles": ["block_a", "block_b"]}, true)
	var moved := HandsWork.heard(m, t0, [on_brush], geo)
	var left := HandsWork.heard(m, t0, [on_blocks], geo)
	var want := (geo["listener"] as Transform3D).basis.inverse() * up
	var worst := 0.0
	var samples := 0
	for c in ((m["sound"] as Dictionary)["contacts"] as Array).size():
		var own: Dictionary = (((m["sound"] as Dictionary)["contacts"] as Array)[c] as Dictionary)["lanes"]
		var got: Dictionary = (((moved["contacts"] as Array)[c]) as Dictionary)["lanes"]
		for j in (own["x"] as PackedFloat32Array).size():
			var a := Vector3(own["x"][j], own["y"][j], own["z"][j]) + want
			worst = maxf(worst, a.distance_to(Vector3(got["x"][j], got["y"][j], got["z"][j])))
			samples += 1
	var open := bool(m.get("open", false))
	_ok(samples > 0 and worst < 1e-5,
		"the brush is heard moved by the brush's own push, every lane sample (%.4f mm at worst over %d)"
		% [worst * 1000.0, samples])
	_ok(ContactSounds.keyed(left, open)["keys"] == ContactSounds.keyed(m["sound"], open)["keys"]
		and ContactSounds.keyed(moved, open)["keys"] != ContactSounds.keyed(m["sound"], open)["keys"],
		"control: a push on the blocks leaves the brush as made, its windows' keys and all; its own push keys them anew")


## The card plans what the scene plays: the head performed alike, placed alike on the same words, every window the scene plays -
## pushed as it is - one the card makes.
func _check_plan(studio: Format, show: Dictionary) -> void:
	var words: Array = show["words"]
	var doc: Dictionary = show["doc"]
	var source := String(doc["source"])
	var geo: Dictionary = studio.world_set["geo"]
	var plan := HandsWork.of_take(ActMarks.new(HandsPart.of("studio")), source, {}, {}, words, float(show["intro"]),
		float(show["outro"]))
	var t0: PackedFloat32Array = plan["t0"]
	var t1: PackedFloat32Array = plan["t1"]
	var same := t0.size() == (studio.part(HandsPart) as HandsPart)._t0.size()
	for i in mini(t0.size(), (studio.part(HandsPart) as HandsPart)._t0.size()):
		same = same and absf(t0[i] - (studio.part(HandsPart) as HandsPart)._t0[i]) < 1e-3 \
			and absf(t1[i] - (studio.part(HandsPart) as HandsPart)._t1[i]) < 1e-3
	var head := HeadPart.head_of(source, words, doc.get("head", []), geo,
		HeadPlan.feel_of([], {}, HeadMarks.reach_rows("studio")))
	var made := HandsWork.made_of(plan, geo, head)
	var missing := 0
	var played := 0
	for ks: Variant in (studio.part(HandsPart) as HandsPart)._keys:
		for k: Variant in (ks if ks != null else PackedStringArray()):
			played += 1
			if not (made["specs"] as Dictionary).has(k):
				missing += 1
	_ok(same and not head.is_empty() and head == (studio.part(HeadPart) as HeadPart)._head and played > 0 and missing == 0,
		"the card performs the head and places every act as the scene does, and makes every window it plays (%d of %d missing)"
			% [missing, played])
	# (the control: the same take said a second later places the acts a second later - the comparison sees a plan that differs)
	var late_words: Array = words.map(func(w: Dictionary) -> Dictionary: return w.merged({"t0": float(w["t0"]) + 1.0, "t1": float(w["t1"]) + 1.0}, true))
	var later := HandsWork.of_take(ActMarks.new(HandsPart.of("studio")), source, {}, {}, late_words, float(show["intro"]),
		float(show["outro"]))
	var moved := 0
	for i in mini(t0.size(), (studio.part(HandsPart) as HandsPart)._t0.size()):
		if absf((later["t0"] as PackedFloat32Array)[i] - (studio.part(HandsPart) as HandsPart)._t0[i]) > 1e-3:
			moved += 1
	_ok(moved > 0, "control: the take said a second later is placed otherwise (%d acts moved)" % moved)


## A window is made again where its push changed and only there: the scene's push worked out afresh (the same push) keeps every
## key; with the eye back in the chair (another push) the windows a push moved are keyed anew and every window of an act holding
## nothing kept clear keeps its key. Last: it changes the scene.
func _check_keys(studio: Format) -> void:
	var before := _keys_of(studio)
	(studio.part(HandsPart) as HandsPart)._clear = []
	(studio.part(HandsPart) as HandsPart)._heard = {}
	(studio.part(HandsPart) as HandsPart).moved()
	var again_ok: bool = await _settle(studio)
	var again := _keys_of(studio)
	var kept := 0
	var total := 0
	for i: Variant in before:
		for j in (before[i] as PackedStringArray).size():
			total += 1
			if j < (again[i] as PackedStringArray).size() and (again[i] as PackedStringArray)[j] \
				== (before[i] as PackedStringArray)[j]:
				kept += 1
	_ok(again_ok and total > 0 and kept == total, "the same push worked out afresh keeps every window's key (%d of %d)"
		% [kept, total])
	# the control: another push - the eye in the chair, never leaning in - keys anew the windows it moves, and only windows a push
	# moves
	var head: Dictionary = (studio.part(HeadPart) as HeadPart)._head
	(studio.part(HeadPart) as HeadPart)._head = {}
	(studio.part(HandsPart) as HandsPart).moved()
	var chair_ok: bool = await _settle(studio)
	var chair := _keys_of(studio)
	var anew := 0
	var stray := 0
	var held := 0
	for i: Variant in before:
		var free := HandsWork.held_of((studio.part(HandsPart) as HandsPart)._made[i], studio.world_set["geo"]).is_empty()
		for j in (before[i] as PackedStringArray).size():
			held += 0 if free else 1
			var was: String = (before[i] as PackedStringArray)[j]
			var now: String = (chair[i] as PackedStringArray)[j] if j < (chair[i] as PackedStringArray).size() else ""
			if now != was:
				anew += 1
				stray += 1 if free else 0
	_ok(chair_ok and anew > 0 and stray == 0,
		"control: the eye in the chair keys anew %d of the %d windows of acts holding a thing kept clear, and none of the others (%d)" \
		% [anew, held, stray])
	(studio.part(HeadPart) as HeadPart)._head = head
	(studio.part(HandsPart) as HandsPart).moved()
	await _settle(studio)


## Each act's windows' keys as the scene holds them now: `{act: keys}`.
static func _keys_of(studio: Format) -> Dictionary:
	var out := {}
	for i in (studio.part(HandsPart) as HandsPart)._keys.size():
		out[i] = ((studio.part(HandsPart) as HandsPart)._keys[i] as PackedStringArray).duplicate() \
			if (studio.part(HandsPart) as HandsPart)._keys[i] != null else PackedStringArray()
	return out


## The scene advanced until what keeps the held things clear, and the sounds made from it, are worked out again. False where that
## never comes.
func _settle(studio: Format) -> bool:
	var began := Time.get_ticks_msec()
	studio.advance(null, 0.0, 1.0)
	while not (studio.part(HandsPart) as HandsPart).clear_ready():
		if Time.get_ticks_msec() - began > PROBE.MOTION_WAIT:
			return false
		await get_tree().process_frame
		studio.advance(null, 0.0, 1.0)
	return true


## The first act of verb [param verb] on [param thing].
static func _act_of(studio: Format, verb: String, thing: String) -> int:
	for i in (studio.part(HandsPart) as HandsPart)._acts.size():
		if String(((studio.part(HandsPart) as HandsPart)._acts[i] as Dictionary)["verb"]) == verb \
			and String(((studio.part(HandsPart) as HandsPart)._acts[i] as Dictionary)["thing"]) == thing:
			return i
	return -1


func _end(st: Dictionary, was_root: String) -> void:
	PROBE.release(st)
	Files.remove_tree(ThingLibrary.dir())
	Library.root = was_root
	for _i in 3:
		await get_tree().process_frame
	print("studio_track_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	get_tree().quit(1 if _fails > 0 else 0)
