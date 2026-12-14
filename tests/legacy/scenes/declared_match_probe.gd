extends "res://tests/probe_case.gd"

## declared_match_probe - a scene written as data (`data/scenes/<name>.json`) against the coded scene it replaces, its
## script as the last commit that held it, copied into a folder Godot does not scan (one with a `.gdignore`) and renamed so
## it finds no declaration; an elements layer's state is read against that scene's own members (`_mirror`, a case each):
##
##   mkdir -p dist/match && touch dist/match/.gdignore
##   git show <commit>:src/legacy/scenes/<name>.gd > dist/match/coded_<name>.gd
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/legacy/scenes/declared_match_probe.gd 900 \
##       --scene <name> --coded res://dist/match/coded_<name>.gd [--seeds 80] [--run 4] [--size 320x180]
##
## Over every seed, behavior (drift, static) and entry (untold, and told each setting: a choice's option by the seed, a
## number across its range), built and after 45 frames of a made-up track with a moving tonal signature:
##   - params and chosen settings are the same; every layer but the elements is the same class, told the same, and holds
##     the same members; the elements layer holds what the coded scene's own members hold (`_mirror`);
##   - with a GPU, the frame after the 45 is the same to the byte; and `--run N` seeds play 78 frames each, every frame the
##     same to the byte;
##   - every row of every table the declaration chooses from is reached;
##   - the controls: the declaration with its first two steps swapped (one draw moved) differs on every seed, and so does
##     the declaration with every moving value it tells the elements nudged, each `live` value eased 1% slower.
## Without GHOST_PROBE_GPU, pixels are skipped (the dummy renderer reads back nothing).

const Elements := preload("res://src/scene/elements.gd")
const DT := 1.0 / 30.0
const FRAMES := 45
const RUN := 78
const BEHAVIORS := ["drift", "static"]
## The scenes whose elements layer is read against the coded scene's own members (`_mirror`).
const MIRRORED := ["orbits", "voxel_blocks"]

var _name := ""
var _coded := ""
var _seeds := 80
var _runs := 0
var _size := Vector2i(320, 180)
var _gpu := false
var _feed: Feed


## A show for both scenes alike: its clock and a tonal signature that moves.
class Feed:
	extends ShowFeed
	var t := 0.0

	func show_time() -> float:
		return t

	func signature() -> PackedFloat32Array:
		var sig := PackedFloat32Array()
		sig.resize(12)
		for k in 12:
			sig[k] = maxf(0.0, sin(t * 0.37 + float(k) * 0.9) * (0.5 + 0.5 * sin(t * 0.11)))
		return sig


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# a field built on a worker is built where it is drawn, as an export builds it: else the frame looked at is an older one
	FrameForge._sync_known = true
	FrameForge._sync = true
	var args := OS.get_cmdline_user_args()
	for i in args.size() - 1:
		match args[i]:
			"--scene": _name = args[i + 1]
			"--coded": _coded = args[i + 1]
			"--seeds": _seeds = int(args[i + 1])
			"--run": _runs = int(args[i + 1])
			"--size":
				var wh := String(args[i + 1]).split("x")
				_size = Vector2i(int(wh[0]), int(wh[1]))
	_gpu = OS.get_environment("GHOST_PROBE_GPU") not in ["", "0"]
	_feed = Feed.new()
	add_child(_feed)
	var decl := GhostScene.declaration_named(_name)
	var coded := load(_coded) as GDScript
	if decl.is_empty() or coded == null:
		print("declared_match_probe: no declaration '%s' or no script at %s" % [_name, _coded])
		get_tree().quit(1)
		return
	print("%s against %s: %d seeds x %s x untold, told; %d frames%s" % [_name, _coded, _seeds, str(BEHAVIORS), FRAMES,
		", pixels at %dx%d" % [_size.x, _size.y] if _gpu else ", no pixels (no GPU)"])
	var same := 0
	var looked := 0
	var pixels := 0
	var shown := 0
	var reached := {}
	var first_diff := ""
	for s in range(1, _seeds + 1):
		for b: String in BEHAVIORS:
			for told: bool in [false, true]:
				var set := _told(decl, s) if told else {}
				var pair := await _pair(coded, decl, s, b, set, true)
				looked += 1
				var why := _differs(pair[0], pair[1])
				if why.is_empty():
					same += 1
				elif first_diff.is_empty():
					first_diff = "seed %d %s %s: %s" % [s, b, "told" if told else "untold", why]
				if _gpu:
					shown += 1
					pixels += 1 if pair[2] else 0
				for k: Variant in (pair[1] as GhostScene).chosen:
					reached["%s=%s" % [k, str((pair[1] as GhostScene).chosen[k])]] = true
				_free(pair)
	_ok(same == looked, "built and after %d frames, the same: params, chosen, every layer, the elements as the code (%d of %d%s)"
		% [FRAMES, same, looked, "; first: " + first_diff if not first_diff.is_empty() else ""])
	if _gpu:
		_ok(pixels == shown, "the frame after them is the same to the byte (%d of %d)" % [pixels, shown])
	var missing: PackedStringArray = []
	var fields := GhostScene.fields_in(decl)
	for k: String in fields:
		if String((fields[k] as Dictionary).get("type", "")) != "choice":
			continue
		for o: Variant in GhostScene.table_in(decl, String((fields[k] as Dictionary).get("options", ""))):
			if not reached.has("%s=%s" % [k, str(o)]):
				missing.append("%s=%s" % [k, str(o)])
	_ok(missing.is_empty(), "every row of every table chosen from is reached (missing: %s)" % ", ".join(missing))
	if _gpu and _runs > 0:
		var frames := 0
		var equal := 0
		for s in range(1, _runs + 1):
			for b: String in BEHAVIORS:
				var got: Array = await _played(coded, decl, s, b)
				frames += int(got[0])
				equal += int(got[1])
		_ok(frames > 0 and equal == frames, "%d runs of %d frames at %dx%d, every frame the same to the byte (%d of %d)"
			% [_runs * BEHAVIORS.size(), RUN, _size.x, _size.y, equal, frames])
	var moved := decl.duplicate(true)
	var steps: Array = moved["steps"]
	var first: Variant = steps[0]
	steps[0] = steps[1]
	steps[1] = first
	var differ := 0
	for s in range(1, _seeds + 1):
		var pair := await _pair(coded, moved, s, "drift", {}, false)
		differ += 0 if _differs(pair[0], pair[1]).is_empty() else 1
		_free(pair)
	_ok(differ == _seeds, "control: one draw moved (its first two steps swapped), it differs on every seed (%d of %d)"
		% [differ, _seeds])
	var nudged := decl.duplicate(true)
	var what := _nudge(nudged)
	var apart := 0
	var seen_apart := 0
	for s in range(1, _seeds + 1):
		var pair := await _pair(coded, nudged, s, "drift", {}, true)
		apart += 0 if _differs(pair[0], pair[1]).is_empty() else 1
		seen_apart += 0 if pair[2] else 1
		_free(pair)
	_ok(not what.is_empty() and apart == _seeds,
		"control: its moving values nudged (%s, 1%% more), it differs on every seed (%d of %d)"
			% [what, apart, _seeds])
	if _gpu:
		_ok(seen_apart == _seeds, "control: ...and its frame differs on every seed (%d of %d)" % [seen_apart, _seeds])
	print("declared_match_probe: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## The coded scene and the declared one, built from seed [param s] on behavior [param b] told [param set], played
## [constant FRAMES] frames; with [param look] and a GPU, whether the frame after is the same to the byte.
func _pair(coded: GDScript, decl: Dictionary, s: int, b: String, set: Dictionary, look: bool) -> Array:
	var a := _view()
	var d := _view()
	var sa := coded.new() as GhostScene
	var sd := GhostScene.new()
	sd.declaration = decl
	sd.scene_name = _name
	for pair: Array in [[sa, a], [sd, d]]:
		var sc: GhostScene = pair[0]
		sc.feed = _feed
		if not set.is_empty():
			sc.spec = {"set": set}
		(pair[1] as SubViewport).add_child(sc)
		sc.init_with_seed(s, b)
	_feed.t = 0.0
	for i in FRAMES:
		_step(sa, sd)
	var same := false
	if look and _gpu:
		sa.queue_redraw()
		sd.queue_redraw()
		await RenderingServer.frame_post_draw
		same = a.get_texture().get_image().get_data() == d.get_texture().get_image().get_data()
	return [sa, sd, same, a, d]


## Seed [param s] on behavior [param b] played [constant RUN] frames, each drawn: [frames, frames the same to the byte].
func _played(coded: GDScript, decl: Dictionary, s: int, b: String) -> Array:
	var a := _view()
	var d := _view()
	var sa := coded.new() as GhostScene
	var sd := GhostScene.new()
	sd.declaration = decl
	sd.scene_name = _name
	for pair: Array in [[sa, a], [sd, d]]:
		var sc: GhostScene = pair[0]
		sc.feed = _feed
		(pair[1] as SubViewport).add_child(sc)
		sc.init_with_seed(s, b)
	_feed.t = 0.0
	var equal := 0
	for i in RUN:
		_step(sa, sd)
		await RenderingServer.frame_post_draw
		if a.get_texture().get_image().get_data() == d.get_texture().get_image().get_data():
			equal += 1
	_free([sa, sd, false, a, d])
	return [RUN, equal]


func _step(sa: GhostScene, sd: GhostScene) -> void:
	var f := _features(_feed.t)
	sa.update(f, DT)
	sd.update(f, DT)
	_feed.t += DT


func _view() -> SubViewport:
	var vp := SubViewport.new()
	vp.size = _size
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	return vp


func _free(pair: Array) -> void:
	(pair[3] as Node).queue_free()
	(pair[4] as Node).queue_free()


## What a storyboard entry tells, by the seed: each choice an option in turn, each number a point across its range.
func _told(decl: Dictionary, s: int) -> Dictionary:
	var out := {}
	var fields := GhostScene.fields_in(decl)
	for k: String in fields:
		var row: Dictionary = fields[k]
		if String(row.get("type", "")) == "choice":
			var options := GhostScene.table_in(decl, String(row.get("options", "")))
			out[k] = options[s % options.size()]
		else:
			var r: Array = row["range"]
			var at := float((s * 7) % 11) / 10.0
			out[k] = lerpf(float(r[0]), float(r[1]), at)
	return out


## What differs between the coded scene [param a] and the declared [param d]: "" for nothing.
func _differs(a: GhostScene, d: GhostScene) -> String:
	if var_to_str(a.params) != var_to_str(d.params):
		return "params %s / %s" % [var_to_str(a.params), var_to_str(d.params)]
	if var_to_str(a.chosen) != var_to_str(d.chosen):
		return "chosen %s / %s" % [var_to_str(a.chosen), var_to_str(d.chosen)]
	if a.framing != d.framing:
		return "framing %s / %s" % [a.framing, d.framing]
	if var_to_str(a.view.zoom) != var_to_str(d.view.zoom) or var_to_str(a.view.offset) != var_to_str(d.view.offset):
		return "the view"
	var mine: Array = []
	var elements: Layer.Base = null
	for l: Layer.Base in d.layers:
		if l is Elements:
			elements = l
		else:
			mine.append(l)
	if a.layers.size() != mine.size():
		return "%d layers / %d" % [a.layers.size(), mine.size()]
	for i in mine.size():
		var la: Layer.Base = a.layers[i]
		var ld: Layer.Base = mine[i]
		if la.get_script() != ld.get_script() or var_to_str(la.cfg) != var_to_str(ld.cfg):
			return "layer %d told %s / %s" % [i, var_to_str(la.cfg), var_to_str(ld.cfg)]
		if _members(la) != _members(ld):
			return "layer %d holds %s / %s" % [i, _members(la), _members(ld)]
	return _mirror(a, elements)


## Every moving value told the elements layer in [param decl] (either side of an `if`), its `times` made 1% more, and every
## `live` value's `smooth` 1% more: their names, "" for none.
func _nudge(decl: Dictionary) -> String:
	var out: PackedStringArray = []
	for step: Variant in decl["steps"]:
		var st: Dictionary = step
		var live: Dictionary = st.get("live", {})
		for k: String in live:
			if live[k] is Dictionary and (live[k] as Dictionary).has("smooth"):
				live[k]["smooth"] = float(live[k]["smooth"]) * 1.01
				out.append("live " + k)
		if not (String(st.get("layer", "")) == "elements" or st.has("tell")):
			continue
		var set: Dictionary = st.get("set", {})
		for k: String in set:
			var rows: Array = [set[k]]
			if set[k] is Dictionary and (set[k] as Dictionary).has("if"):
				rows = [(set[k] as Dictionary).get("then"), (set[k] as Dictionary).get("else")]
			for row: Variant in rows:
				if row is Dictionary and ((row as Dictionary).has("signal") or (row as Dictionary).has("mix")):
					var times: Variant = (row as Dictionary).get("times", 1.0)
					(row as Dictionary)["times"] = {"if": true, "then": times, "times": 1.01} if times is Dictionary \
						else float(times) * 1.01
					if not out.has(k):
						out.append(k)
	return ", ".join(out)


## A layer's members, written out.
func _members(o: Object) -> String:
	var out: PackedStringArray = []
	for prop in o.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			var v: Variant = o.get(prop["name"])
			out.append("%s=%s" % [prop["name"], "<%s>" % (v as Object).get_class() if v is Object else var_to_str(v)])
	return " ".join(out)


## What the coded scene [param a] holds of its elements against what the elements layer [param e] holds: "" for the same.
func _mirror(a: GhostScene, e: Layer.Base) -> String:
	if e == null:
		return "no elements layer" if MIRRORED.has(_name) else ""
	var pairs: Array = []
	match _name:
		"orbits":
			var curves: Array = a.get("_curves")
			var pens: Array = e.get("_curves")
			pairs.append(["curves", curves.size(), pens.size()])
			for i in mini(curves.size(), pens.size()):
				var cv: Dictionary = curves[i]
				var pen: Object = pens[i]
				for k: String in ["f", "ph", "w", "span", "damp", "amp", "width", "hue", "alpha"]:
					pairs.append(["%d.%s" % [i, k], cv[k], pen.get(k)])
			pairs.append(["phase", a.get("_gphase"), e.get("_phase")])
			pairs.append(["tonal", a.get("_ch"), (e.get("now") as ShowValue.Now).tonal])
		"voxel_blocks":
			pairs.append(["levels", a.get("_h"), e.get("_levels")])
			var act: Object = a.get("_act")
			var gate: Object = e.get("_gate")
			for k: String in ["_thresh", "_gain", "_level"]:
				pairs.append([k, act.get(k), gate.get(k)])
		_:
			return "no mirror of %s's own members" % _name
	for p: Array in pairs:
		if var_to_str(p[1]) != var_to_str(p[2]):
			return "%s %s / %s" % [p[0], var_to_str(p[1]).left(200), var_to_str(p[2]).left(200)]
	return ""


# The track scene_look_probe plays: a swelling loudness, a spectrum whose peak travels, beats on a half-second grid.
func _features(t: float) -> AudioFeatures:
	var f := AudioFeatures.new()
	f.time = t
	var loud := clampf(0.30 + 0.45 * pow(sin(t * 0.55) * 0.5 + 0.5, 1.5), 0.0, 1.0)
	var bands := PackedFloat32Array()
	bands.resize(AudioFeatures.BAND_COUNT)
	for b in AudioFeatures.BAND_COUNT:
		var x := float(b) / float(maxi(1, AudioFeatures.BAND_COUNT - 1))
		var peak := 0.5 + 0.45 * sin(t * 0.37)
		bands[b] = clampf(loud * (1.0 - 0.45 * x) * exp(-8.0 * pow(x - peak, 2.0))
			+ 0.12 * loud * (0.6 + 0.4 * sin(x * 21.0 + t * 2.0)), 0.0, 1.0)
	f.bands = bands
	f.energy = loud
	f.bass = loud * 0.9
	f.low_mid = loud * 0.75
	f.mid = loud * 0.6
	f.high = loud * 0.45
	f.treble = loud * 0.35
	f.flux = 0.02 + 0.03 * absf(sin(t * 1.7))
	f.movement = 0.3 + 0.3 * sin(t * 0.23)
	f.beat = 1.0 if fposmod(t, 0.5) < DT else 0.0
	f.beat_period = 0.5
	return f
