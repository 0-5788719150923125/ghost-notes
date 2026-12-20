extends "res://tests/probe_case.gd"

## The note's videos over the whole frame (src/show/film_over.gd, src/show/screen_film.gd), in pixels, on a real Director:
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/show/film_over_check.gd 90
##
## - A video's own colors are in the frame, each at its moment, sought to either way (control: before it comes in the frame is
##   what it was).
## - One of another shape has black beside it, or fills the frame as it says.
## - It goes down with the show's own fade (control: whole in the middle of it).
## - Where its picture ends before its length says, the last frame there is is held (control: before it, the frame due).
## - `--keep <dir>` writes each frame looked at there.

const FixtureAudio := preload("res://tests/fixture_audio.gd")
const DIR := "user://fixtures"
const RED := Color8(192, 32, 64)
const BLUE := Color8(32, 96, 192)
const SIZE := Vector2i(640, 360)

var _stage: SubViewport


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var video := _fixture()
	if video.is_empty():
		_ok(false, "the fixture was written (ffmpeg)")
		get_tree().quit(1)
		return
	_stage = SubViewport.new()
	_stage.size = SIZE
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_stage)
	Director.pin_format("video", self)
	Director.intro_hold = 0.0
	Spectrum.lead_in = 0.0
	Spectrum.tail = 0.0
	Spectrum.begin(FixtureAudio.silence(30.0))
	Spectrum.transport_stop()
	var format := Format.make("video")
	format.mount(_stage)
	Director.attach(_stage, format)
	var row := {"video": video, "sound": "", "secs": 4.0, "size": [320, 240], "fps": 25.0, "start": 13.0}
	Director.set_videos([row])
	_ok(_near(await _at(11.0), Color.BLACK), "CONTROL: before it comes in, the frame is the format's own black")
	_ok(_near(await _at(14.0), RED), "its first half's color a second in")
	_ok(_near(await _at(16.0), BLUE), "its second half's further on")
	_ok(_near(await _at(14.5), RED), "sought back, the first again")
	var seen := await _shot(14.5)
	_ok(_near(seen.get_pixel(20, 180), Color.BLACK) and _near(seen.get_pixel(620, 180), Color.BLACK), "black beside a 4:3 one")
	_ok(_near(seen.get_pixel(90, 180), RED) and _near(seen.get_pixel(320, 4), RED), "...which is whole, top to bottom")
	Director.set_videos([row.merged({"fit": "fill"})])
	seen = await _shot(14.5)
	_ok(_near(seen.get_pixel(4, 180), RED) and _near(seen.get_pixel(636, 180), RED), "filling the frame, edge to edge")
	_ok(_near(await _at(18.0), Color.BLACK), "gone after its end")
	Director.set_videos([row.merged({"start": 27.0, "fit": "fill"}, true)])
	seen = await _shot(29.0)
	_ok(seen.get_pixel(320, 180).b < BLUE.b * 0.6, "dimmed with the show as it ends")
	_ends(video)
	Director.detach()
	Spectrum.stop()
	Director.unpin_format(self)
	Director.set_videos([])
	print("film_over_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


# One whose length says more than its picture has (its sound goes on): the last frame there is, at once, where one not there is
# waited for [constant ScreenFilm.WAIT_MOST] ms.
func _ends(video: String) -> void:
	var told := {"video": video, "sound": "", "secs": 9.0, "size": [320, 240], "fps": 25.0}
	for from: float in [3.9, 8.5]:
		var film := ScreenFilm.new(told, Vector2i(64, 48))
		film.frame_at(from, true)
		var t0 := Time.get_ticks_msec()
		for t: float in [8.5, 8.6, 8.7]:
			film.frame_at(t, true)
		_ok(film._shown == 99 and Time.get_ticks_msec() - t0 < ScreenFilm.WAIT_MOST,
			"past its picture's end its last frame is held, never waited for (asked first at %.1f s)" % from)
		film.frame_at(1.0, true)
		_ok(film._shown == 25, "CONTROL: before it, the frame due")
		film.stop()
	var none := ScreenFilm.new(told.merged({"video": FixtureAudio.silence(10.0)}, true))
	_ok(none.frame_at(1.0, true) == null and none._broken, "one with no picture is given up, not waited for")
	none.stop()


func _at(t: float) -> Color:
	return (await _shot(t)).get_pixel(320, 180)


func _shot(t: float) -> Image:
	Spectrum.seek(t)
	for i in 6:
		await RenderingServer.frame_post_draw
	var img := _stage.get_texture().get_image()
	var args := OS.get_cmdline_user_args()
	if args.has("--keep"):
		img.save_png(args[args.find("--keep") + 1].path_join("at_%.1f_%d.png" % [t, Time.get_ticks_msec()]))
	return img


func _near(a: Color, b: Color) -> bool:
	var off := maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))
	if off > 0.03:
		print("        %s where %s was due" % [a.to_html(false), b.to_html(false)])
	return off <= 0.03


# Two seconds of one color and two of another, 4:3, its absolute path; "" where it could not be made.
func _fixture() -> String:
	var dir := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var out := dir.path_join("two_colors.mp4")
	if FileAccess.file_exists(out):
		return out
	OS.execute(Deps.resolve("ffmpeg"), PackedStringArray(["-y", "-loglevel", "error",
		"-f", "lavfi", "-i", "color=c=0x%s:s=320x240:r=25:d=2,format=rgb24" % RED.to_html(false),
		"-f", "lavfi", "-i", "color=c=0x%s:s=320x240:r=25:d=2,format=rgb24" % BLUE.to_html(false),
		"-filter_complex", "[0][1]concat=n=2,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p", "-c:v", "libx264",
		"-qp", "4", "-colorspace", "bt709", "-color_range", "tv", out]))
	return out if FileAccess.file_exists(out) else ""
