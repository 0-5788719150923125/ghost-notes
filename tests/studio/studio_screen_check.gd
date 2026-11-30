extends Node

## studio_screen_check - the flip screen in pixels, on a real renderer ([FlipScreen], [ViewReady]): what the lens sees is part of
## the frame, so the show is held until it has drawn. It holds:
##
## - once the studio stands and the show is let go on, the lens's picture is the studio (its pixels vary), and the camera's
##   `screen` face shows the screen's picture;
## - across a stop and a play the screen is built again: the instant it is bound its lens has drawn nothing (the control - the
##   blank a render recorded while nothing held it), the show is held, and by the frame it is let go on the lens's picture is the
##   studio again.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/studio/studio_screen_check.gd 180

## How much a picture's light must vary (the standard deviation of its luminance over a grid, 0-1) to be a picture, not a blank.
const VARIES := 0.02
const WHO := "the flip screen"


## A feed whose pause the test holds, and which keeps what the show is held for.
class HeldFeed extends ShowFeed:
	var waits := {}

	func paused() -> bool:
		return true

	func show_time() -> float:
		return 4.0

	func wait_for(who: String, on: bool) -> void:
		waits[who] = on


var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	if RenderingServer.get_rendering_device() == null and DisplayServer.get_name() == "headless":
		print("studio_screen_check: needs a real renderer (GHOST_PROBE_GPU=1)")
		get_tree().quit(1)
		return
	Library.root = "user://studio_screen_check"
	var makes := {}
	for pair in [["camera", "vlog_camera"], ["tripod", "tripod"], ["microphone", "microphone"], ["ring_light", "ring_light"]]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/studio/%s.prop.json" % pair[1]))
		ThingLibrary.keep(d["thing"], d["materials"], String(d.get("line", "")), true)
		makes[pair[0]] = {"kept": String((d["thing"] as Dictionary)["name"])}
	var stage := SubViewport.new()
	stage.size = Vector2i(320, 180)
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	var format := Format.make("studio") as Format
	var feed := HeldFeed.new()
	format.mount(stage)
	format.feed = feed
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	subs.words = [{"text": "Hello.", "t0": 1.0, "t1": 1.4, "sentence": 0, "emph": 0, "speaker": ""}]
	subs.document = {"source": "Hello.", "title": "Screen", "format": {"makes": makes}}
	add_child(subs)
	format.bind_captions(subs)
	var stood: bool = await _until(format, 600, func() -> bool:
		return format.part(ScreenPart)._screen != null and not format.world_set.is_empty() \
			and not bool(feed.waits.get(WHO, false)))
	_ok(stood, "the studio stands, its flip screen built and the show let go on")
	if not stood:
		_end(format)
		return
	var first := _varies(format.part(ScreenPart)._screen._see.get_texture())
	var face := ((format.world_set["rigs"] as Dictionary)["camera"] as PropRig).face("screen")
	_ok(first > VARIES and face != null and (face.material_override as StandardMaterial3D).albedo_texture
		== format.part(ScreenPart)._screen.texture(),
		"the lens's picture is the studio (its light varies %.3f), shown on the camera's screen face" % first)
	# a stop and a play: built again
	format.release()
	format.bind_captions(subs)
	feed.waits = {}
	format.advance(null, 0.0, 1.0)
	var bound := _varies(format.part(ScreenPart)._screen._see.get_texture()) if format.part(ScreenPart)._screen != null else 0.0
	var held := bool(feed.waits.get(WHO, false))
	_ok(format.part(ScreenPart)._screen != null and bound <= VARIES and held,
		"the control: the instant it is bound again its lens has drawn nothing (%.3f) - and the show is held" % bound)
	var let_go: bool = await _until(format, 60, func() -> bool: return not bool(feed.waits.get(WHO, true)))
	var after := _varies(format.part(ScreenPart)._screen._see.get_texture()) if format.part(ScreenPart)._screen != null else 0.0
	_ok(let_go and after > VARIES, "by the frame the show is let go on, the lens's picture is the studio again (%.3f)" % after)
	_end(format)


## How much [param tex]'s light varies over a 24 x 16 grid: 0 for none drawn.
static func _varies(tex: Texture2D) -> float:
	if tex == null:
		return 0.0
	var img := tex.get_image()
	if img == null or img.is_empty():
		return 0.0
	var sum := 0.0
	var sq := 0.0
	var n := 0
	for y in 16:
		for x in 24:
			var c := img.get_pixel(int((x + 0.5) * img.get_width() / 24.0), int((y + 0.5) * img.get_height() / 16.0))
			var l := c.get_luminance()
			sum += l
			sq += l * l
			n += 1
	var mean := sum / n
	return sqrt(maxf(sq / n - mean * mean, 0.0))


## Up to [param n] frames of [param format] advanced, paused, until [param done] says so.
func _until(format: Format, n: int, done: Callable) -> bool:
	for i in n:
		format.advance(null, 0.0, 1.0)
		await get_tree().process_frame
		if done.call():
			return true
	return false


func _end(format: Format) -> void:
	format.release()
	for f in DirAccess.get_files_at(ThingLibrary.dir()):
		DirAccess.remove_absolute(ThingLibrary.dir().path_join(f))
	Library.root = Library.ROOT
	print("studio_screen_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	get_tree().quit(1 if _fails > 0 else 0)
