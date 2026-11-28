extends Node

## studio_track_check - one motion, seen and heard, worked out one way for the card and the scene ([StudioFormat], [StudioPlan],
## [StudioActs]), on the fixture show (studio_audit_probe.gd's). It holds:
##
## - what is heard is where it is drawn: at moments through the brush's strokes on the windscreen each contact lane's place is the brush's
##   tip as drawn, and each knock is heard where the held block's face is drawn as it lands - within 1 cm;
## - the lanes are made from the corrected motion: a brush whose hard parts are kept out of a wider fur is heard where its corrected tip
##   is (control: one made with nothing kept out is heard elsewhere where the push acts);
## - the card plans what the scene plays ([method StudioPlan.of_take] on the take's words): every act begins and ends where the scene
##   places it, and every window the scene plays is one the card makes (control: the take said a second later is placed otherwise);
## - [method StudioFormat.advance] costs a lookup a thing: its cost is said (the thread's own clock, [code]tests/work_clock.gd[/code]).
##
## OPEN, said and not held: what keeps the held blocks clear of the eye is worked out ahead ([ThingTrack]) and laid on as they are drawn,
## never on their sound - where it pushes them, they are heard where they were (the fixture's head leaning in pushes them some 12 cm:
## said as it is measured).
##
##   tests/run_boot_probe.sh tests/studio/studio_track_check.gd 300

const PROBE := preload("res://tests/studio/studio_audit_probe.gd")
const WorkClock := preload("res://tests/work_clock.gd")
const HOME := "res://dist/studio_track_check"
## How near what is heard must be to where it is drawn (m).
const NEAR := 0.01

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	var was_root := Library.root
	var home := ProjectSettings.globalize_path(HOME)
	DirAccess.make_dir_recursive_absolute(home)
	if not FileAccess.file_exists(home.path_join(".gdignore")):
		FileAccess.open(home.path_join(".gdignore"), FileAccess.WRITE).close()
	var show := PROBE.fixture_show(home.path_join("library"))
	var st := PROBE.mount(self, show)
	var studio: StudioFormat = st["studio"]
	var stood: bool = await PROBE.stand(st, get_tree())
	_ok(stood, "the studio stands and its acts are made")
	if not stood:
		await _end(st, was_root)
		return
	var brushing := _act_of(studio, "brush", "fur")
	var knock := _act_of(studio, "knock", "blocks")
	var rigs: Dictionary = studio._set["rigs"]
	var geo: Dictionary = studio._set["geo"]
	var lis: Transform3D = geo["listener"]
	var tip_raw: Variant = (rigs["brush"] as PropRig).point_in_thing("tip")
	var face: Vector3 = StudioActs._block_face(geo)
	var worst := {"brush": 0.0, "knock": 0.0, "brush_n": 0, "knock_n": 0, "pushed": 0.0}
	var hits: Array = []
	var m_knock: Dictionary = studio._made[knock]
	for h in (m_knock["sound"] as Dictionary)["hits"]:
		hits.append(studio._t0[knock] + float((h as Dictionary)["t"]))
	var cost := [0.0]
	var ok: bool = await PROBE.drive(st, 0.0, PROBE.end_of(st), 30.0, get_tree(), func(t: float) -> void:
		worst["pushed"] = maxf(float(worst["pushed"]), studio._clear_at("block_b", t).length())
		# the brush heard where its tip is drawn, through its strokes
		var m: Dictionary = studio._made[brushing]
		var u := t - studio._t0[brushing]
		var lanes: Dictionary = ((m["sound"] as Dictionary)["contacts"] as Array)[0]["lanes"]
		var worked := float((lanes["x"] as PackedFloat32Array).size()) / Gesture.RATE
		if u > StudioActs.COME + 0.5 and u < worked - 0.3 and t < studio._t1[brushing] - 0.5 and tip_raw is Vector3:
			var j := clampi(int(u * Gesture.RATE), 0, (lanes["x"] as PackedFloat32Array).size() - 1)
			var heard := lis * Vector3(lanes["x"][j], lanes["y"][j], lanes["z"][j])
			var drawn := (rigs["brush"] as PropRig).node.transform * (tip_raw as Vector3)
			worst["brush"] = maxf(float(worst["brush"]), heard.distance_to(drawn))
			worst["brush_n"] = int(worst["brush_n"]) + 1
		# each knock heard where the held block's face is drawn as it lands
		for k in hits.size():
			if absf(float(hits[k]) - t) <= 0.5 / 30.0:
				var h: Dictionary = ((m_knock["sound"] as Dictionary)["hits"] as Array)[k]
				var heard := lis * Vector3(float(h["at"][0]), float(h["at"][1]), float(h["at"][2]))
				var drawn := (rigs["block_b"] as PropRig).node.transform * face
				worst["knock"] = maxf(float(worst["knock"]), heard.distance_to(drawn))
				worst["knock_n"] = int(worst["knock_n"]) + 1
		if absf(t - (studio._t0[knock] + 4.0)) < 0.5 / 30.0:
			cost[0] = WorkClock.cost_ms(func() -> void:
				for _i in 20:
					studio.advance(null, 0.0, 1.0), Callable(), 5) / 20.0)
	_ok(ok, "the fixture show plays to its end")
	_ok(int(worst["brush_n"]) > 30 and float(worst["brush"]) < NEAR,
		"the brush is heard where its tip is drawn (%.2f cm at worst over %d moments)" % [float(worst["brush"]) * 100.0, int(worst["brush_n"])])
	_ok(int(worst["knock_n"]) >= 2 and float(worst["knock"]) < NEAR,
		"each knock is heard where the held block is drawn (%.2f cm at worst over %d knocks)" % [float(worst["knock"]) * 100.0, int(worst["knock_n"])])
	print("  open  the blocks pushed clear of the eye are heard where they were; here the push is %.1f cm at most" % (float(worst["pushed"]) * 100.0))
	print("  cost  advance with the blocks held: %.3f ms a frame (%s)" % [cost[0], "the thread's own clock" if WorkClock.is_thread_clock() else "the wall clock"])
	_check_lanes(studio, brushing, geo)
	_check_plan(studio, show)
	await _end(st, was_root)


## The lanes are made from the corrected motion: the brush on the windscreen with its hard parts kept out of a fur wider by 3 cm.
func _check_lanes(studio: StudioFormat, i: int, geo: Dictionary) -> void:
	var act: Dictionary = studio._acts[i]
	var wide := geo.duplicate()
	wide["fur_out"] = float(geo["fur_out"]) + 0.03
	var kept := StudioActs.make(act, wide, 30.0)
	var loose := wide.duplicate()
	loose["brush_hard"] = []
	var free := StudioActs.make(act, loose, 30.0)
	var lis: Transform3D = geo["listener"]
	var tip_v: Vector3 = geo["brush_tip_v"]
	var own := 0.0
	var apart := 0.0
	var lanes: Dictionary = ((kept["sound"] as Dictionary)["contacts"] as Array)[0]["lanes"]
	var other: Dictionary = ((free["sound"] as Dictionary)["contacts"] as Array)[0]["lanes"]
	for j in range(int(StudioActs.COME * Gesture.RATE) + 30, (lanes["x"] as PackedFloat32Array).size() - 30, 30):
		var drawn := StudioActs.pose_at((kept["tracks"] as Dictionary)["brush"], float(j) / Gesture.RATE) * tip_v
		own = maxf(own, (lis * Vector3(lanes["x"][j], lanes["y"][j], lanes["z"][j])).distance_to(drawn))
		apart = maxf(apart, (lis * Vector3(other["x"][j], other["y"][j], other["z"][j])).distance_to(drawn))
	_ok(own < 0.002, "a brush kept out of a wider fur is heard where its corrected tip is (%.2f mm)" % (own * 1000.0))
	_ok(apart > NEAR, "control: one made with nothing kept out is heard %.1f cm from it where the push acts" % (apart * 100.0))


## The card plans what the scene plays: placed alike on the same words, every window the scene plays one the card makes.
func _check_plan(studio: StudioFormat, show: Dictionary) -> void:
	var words: Array = show["words"]
	var plan := StudioPlan.of_take(String((show["doc"] as Dictionary)["source"]), {}, {}, words, float(show["intro"]), float(show["outro"]))
	var t0: PackedFloat32Array = plan["t0"]
	var t1: PackedFloat32Array = plan["t1"]
	var same := t0.size() == studio._t0.size()
	for i in mini(t0.size(), studio._t0.size()):
		same = same and absf(t0[i] - studio._t0[i]) < 1e-3 and absf(t1[i] - studio._t1[i]) < 1e-3
	var made := StudioSounds.make_all(plan["acts"], studio._set["geo"], plan["horizons"])
	var missing := 0
	for ks in studio._keys:
		for k in (ks if ks != null else PackedStringArray()):
			if not (made["specs"] as Dictionary).has(k):
				missing += 1
	_ok(same and missing == 0, "the card places every act where the scene does, and makes every window it plays (%d missing)" % missing)
	# (the control: the same take said a second later places the acts a second later - the comparison sees a plan that differs)
	var late_words: Array = words.map(func(w: Dictionary) -> Dictionary: return w.merged({"t0": float(w["t0"]) + 1.0, "t1": float(w["t1"]) + 1.0}, true))
	var later := StudioPlan.of_take(String((show["doc"] as Dictionary)["source"]), {}, {}, late_words, float(show["intro"]), float(show["outro"]))
	var moved := 0
	for i in mini(t0.size(), studio._t0.size()):
		if absf((later["t0"] as PackedFloat32Array)[i] - studio._t0[i]) > 1e-3:
			moved += 1
	_ok(moved > 0, "control: the take said a second later is placed otherwise (%d acts moved)" % moved)


## The first act of verb [param verb] on [param thing].
static func _act_of(studio: StudioFormat, verb: String, thing: String) -> int:
	for i in studio._acts.size():
		if String((studio._acts[i] as Dictionary)["verb"]) == verb and String((studio._acts[i] as Dictionary)["thing"]) == thing:
			return i
	return -1


func _end(st: Dictionary, was_root: String) -> void:
	PROBE.release(st)
	for f in DirAccess.get_files_at(ThingLibrary.dir()):
		DirAccess.remove_absolute(ThingLibrary.dir().path_join(f))
	Library.root = was_root
	for _i in 3:
		await get_tree().process_frame
	print("studio_track_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	get_tree().quit(1 if _fails > 0 else 0)
