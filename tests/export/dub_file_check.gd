extends SceneTree

## The sound of a video with another take in it (src/export/dub_file.gd).
## Run: godot --headless --path . --script tests/export/dub_file_check.gd
##
## - as long as the video to the frame, the take where the render put it, what the show made under it all along.
## - CONTROL: where the show made nothing, silence before the take.

var _bad := 0


func _init() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	print("  ok   " if good else "  FAIL ", what)
	_bad += 0 if good else 1


func _run() -> void:
	var dir := OS.get_temp_dir().path_join("ghost_dub_check_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var pcm := PackedVector2Array()
	pcm.resize(48000)
	for i in pcm.size():
		pcm[i] = Vector2.ONE * 0.5 * sin(TAU * 440.0 * i / 24000.0)
	var take := Splice.write_wav(dir + "/take.wav", pcm, 1, 24000)
	Files.write_json(dir + "/take.json", {"take_db": 0.0})
	var under := PackedFloat32Array()
	under.resize(48000 * 2 * 4)
	for i in under.size():
		under[i] = 0.1 * sin(TAU * 110.0 * float(i / 2) / 48000.0)
	var f := FileAccess.open(dir + "/made.f32", FileAccess.WRITE)
	f.store_buffer(under.to_byte_array())
	f.close()
	for heard: bool in [true, false]:
		Files.write_json(dir + "/made.json", {"rate": 48000, "take_from": 1.0, "heard": heard})
		var out := dir + "/dub.wav"
		var err: String = await DubFile.make(take, dir + "/made.f32", 4.5, out)
		_ok(err.is_empty(), "it is mixed (%s)" % err)
		var info := HeardWave.wav_info(out)
		_ok(absf(float(info.get("frames", 0)) / 48000.0 - 4.5) < 0.001, "as long as the video (%s)" % info)
		var before := _level(out, 0.2, 0.8)
		var during := _level(out, 1.3, 2.7)
		if not heard:
			_ok(before < 0.0001, "CONTROL: nothing before the take (%.4f)" % before)
			_ok(absf(during - 0.3535) < 0.02, "the take at its own level (%.4f)" % during)
		else:
			_ok(absf(before - 0.0707) < 0.01, "what the show made is there before it (%.4f)" % before)
			_ok(during > 0.33, "and the take over it from where it began (%.4f)" % during)
	_ok(not String(await DubFile.make(dir + "/none.wav", "", 1.0, dir + "/no.wav")).is_empty(), "no take is said to be a failure")
	Files.remove_tree(dir)
	print("dub_file: ", "OK" if _bad == 0 else "%d FAILED" % _bad)
	quit(1 if _bad > 0 else 0)


# How loud a 16-bit stereo WAV is between two times.
func _level(path: String, from: float, to: float) -> float:
	var b := FileAccess.get_file_as_bytes(path)
	var at := b.size() - int(4.5 * 48000.0) * 4
	var sum := 0.0
	var n := 0
	for i in range(int(from * 48000.0), int(to * 48000.0), 7):
		var v := b.decode_s16(at + i * 4) / 32768.0
		sum += v * v
		n += 1
	return sqrt(sum / n)
