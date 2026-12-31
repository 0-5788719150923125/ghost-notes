extends RefCounted
class_name DubFile

## DubFile - all that is heard in an exported video, with another take of its reading in the place of the one it was rendered
## with: the sound file a site takes as the video in another language. The take is heard as the render heard its own ([Spectrum]:
## its gain, the bookends' ramps, the limiter), with what the show made beside it ([MadeApart]) under it, as long as the video to
## the frame.
##
## Test: tests/export/dub_file_check.gd.

## The rate and the ceiling (the mixer's limiter's) it is written at.
const RATE := 48000
const CEILING_DB := -0.3


## The take at [param take] (laid under, its sidecar beside it) made into [param out], a WAV [param long] seconds long, over what
## the render kept apart at [param made] ("" for none). Awaited; "" done, else why not.
static func make(take: String, made: String, long: float, out: String) -> String:
	var side: Variant = Files.json(take.get_basename() + ".json")
	var apart: Variant = Files.json(made.get_basename() + ".json") if not made.is_empty() else null
	var args := args_of(take, side if side is Dictionary else {}, made, apart if apart is Dictionary else {}, long, out)
	Files.remove(out)
	var pid := Subprocess.start("ffmpeg", args, "dub")
	if pid <= 0:
		return "ffmpeg could not be started"
	while Subprocess.alive(pid):
		await (Engine.get_main_loop() as SceneTree).process_frame
	# (one ffmpeg gave up on is none, or is short of the video)
	var info := HeardWave.wav_info(out) if FileAccess.file_exists(out) else {}
	if absf(float(info.get("frames", 0)) / float(maxi(int(info.get("rate", 1)), 1)) - long) > 0.05:
		Files.remove(out)
		return "ffmpeg could not mix it"
	return ""


## ffmpeg's arguments for [method make]: the take's sidecar [param side], what was kept apart said by [param apart].
static func args_of(take: String, side: Dictionary, made: String, apart: Dictionary, long: float,
	out: String) -> PackedStringArray:
	var ends: Dictionary = side.get("bookend", {}) if side.get("bookend") is Dictionary else {}
	var lead := maxf(float(ends.get("in", 0.0)), 0.0)
	var tail := maxf(float(ends.get("out", 0.0)), 0.0)
	var whole := HeardWave.wav_info(take)
	var said := float(whole.get("frames", 0)) / float(maxi(int(whole.get("rate", 1)), 1))
	var from := float(apart.get("take_from", 0.0))
	# the ramps of [method Spectrum._apply_bookend_gain]: the square root of the way through, on the show's own clock
	var ramps := ""
	if lead > 0.001:
		ramps += ",afade=t=in:st=0:d=%.4f:curve=squ" % lead
	if tail > 0.001:
		ramps += ",afade=t=out:st=%.4f:d=%.4f:curve=squ" % [maxf(said - tail, 0.0), tail]
	var args := PackedStringArray(["-y", "-nostdin", "-loglevel", "error", "-i", take])
	var under := bool(apart.get("heard", false))
	# (one channel is heard whole in both ears, as the mixer plays it: a layout asked for by name would halve its power)
	var wide := "pan=stereo|c0=c0|c1=c0" if int(whole.get("channels", 2)) == 1 else "aformat=channel_layouts=stereo"
	var chain := "[0:a]aresample=%d,aformat=sample_fmts=fltp,%s,volume=%.4fdB%s,adelay=%d:all=1[t]" \
		% [RATE, wide, float(side.get("take_db", 0.0)), ramps, int(roundf(from * 1000.0))]
	if under:
		args.append_array(PackedStringArray(["-f", "f32le", "-ar", str(int(apart.get("rate", RATE))), "-ac", "2", "-i", made]))
		# (its own clock is the video's: from the take's start on it goes out with it)
		var out_at := from + said - tail
		chain += ";[1:a]aresample=%d,aformat=sample_fmts=fltp:channel_layouts=stereo%s[m]" % [RATE,
			",afade=t=out:st=%.4f:d=%.4f:curve=squ" % [maxf(out_at, 0.0), tail] if tail > 0.001 else ""]
		chain += ";[t][m]amix=inputs=2:duration=longest:normalize=0[all]"
	else:
		chain += ";[t]anull[all]"
	chain += ";[all]alimiter=limit=%.5f:level=disabled:attack=1:release=50,apad,atrim=end=%.4f[out]" \
		% [db_to_linear(CEILING_DB), long]
	args.append_array(PackedStringArray(["-filter_complex", chain, "-map", "[out]", "-ar", str(RATE), "-c:a", "pcm_s16le", out]))
	return args
