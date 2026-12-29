extends Node

## first_picture_check - the first picture of a place is drawn as every later one is, so a show begun anywhere (a stretch of a
## render, a share of a film, a place just built again) has no frame of its own at its start. A small town is stood by the City
## format as the show stands it and advanced once, in the middle of its show. It holds, after that one frame:
##
## - what it stands on is told how far its sun's shadows reach and where the sun is ([ShowState]);
## - what is drawn one way near and another far is told where the eye was ([EyeTrail]);
## - its fog stands ([FogLayers]);
## - and each is as it is a frame later, the show held where it is.
##
## Control: before that frame it is told none of them.
##
##   tests/run_boot_probe.sh tests/world/first_picture_check.gd 120

const DIR := "user://first_picture_check"
const SEED := 7

var _fails := 0


## A show's clock, set by hand, whose show is waited for as a render's is.
class HandClock:
	extends ShowFeed
	var t := 12.0

	func show_time() -> float:
		return t

	func show_length() -> float:
		return 30.0


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _ready() -> void:
	_run.call_deferred()


## A drift of flowers and a few stones on a low land, its air and its sky a valley's in the evening.
static func _place() -> Dictionary:
	return {"distributions": [
			{"key": "flowers", "members": [{"thing": "open_blooms"}],
				"layout": {"use": "grid", "size": [4000, 4000], "step": [1000, 1000]}, "law": [{"name": "h", "formula": "60"}]}],
		"seen": {"air": "air_valley", "sky": "sky_golden_hour", "land": {"shape": "ridges", "height": 20.0, "size": 300.0,
			"flat": 60.0, "reach": 400.0, "color": "#765770"}},
		"world": {"scale": 100.0, "passes": {"only": true, "ways": [
			{"key": "over", "from": 0.0, "lens": 45.0, "look": [0.0, 2.0, 0.0], "over": "ground",
				"path": [[120.0, 20.0, -20.0], [90.0, 20.0, 40.0], [20.0, 20.0, 90.0]], "transition": "fly"}]}}}


func _run() -> void:
	var dir := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	Files.write_json(dir.path_join("distributions.json"), _place())
	Files.write_json(dir.path_join("plan.json"), {"adds": []})
	var stage := SubViewport.new()
	stage.size = Vector2i(480, 270)
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(stage)
	var clock := HandClock.new()
	add_child(clock)
	var city := Format.make("city")
	city.feed = clock
	city.mount(stage)
	var subs := Subtitles.new()
	subs.document = {"title": "", "format": {"use": "city", "frame": "landscape"}, "table": {"dir": dir, "seed": SEED,
		"plan": {"adds": []}}, "parts": {"set": {"makes": {}}}, "environment": {"elements": [], "placed": true}}
	add_child(subs)
	city.bind_captions(subs)
	city.on_stage_resized(Vector2(stage.size))
	var part := city.part(DistributedPart) as DistributedPart
	var air := city.part_by("environment") as EnvironmentPart
	_ok(part._state == null and part._trail == null, "CONTROL: before its first frame nothing stands to be told")
	city.advance(AudioFeatures.new(), 0.04, 1.0)
	_ok(part._state != null and part.stood.get("problems", PackedStringArray()).is_empty(), "the place stands in one frame (%s)"
		% ", ".join(part.stood.get("problems", PackedStringArray())))
	if part._state != null:
		var first := _told(part)
		var fog := _fog(air)
		_ok(part._state._told[22] > 0.0, "...told how far its sun's shadows reach (%.2f m)" % part._state._told[22])
		_ok(part._trail._told[7] > 0.0, "...where the eye was")
		_ok(fog > 0, "...and its fog stands")
		city.advance(AudioFeatures.new(), 0.04, 1.0)
		_ok(_told(part) == first and _fog(air) == fog, "the same moment a frame later is told the same")
	city.release()
	Files.remove_tree(DIR)
	print("first_picture_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


static func _told(part: DistributedPart) -> Array:
	return [part._state._told.duplicate(), part._trail._told.duplicate()]


static func _fog(air: EnvironmentPart) -> int:
	return air.rig().air.layers.size() if air.rig() != null and air.rig().air != null else 0
