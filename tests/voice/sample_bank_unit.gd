extends "res://tests/unit_ok_case.gd"

## sample_bank_unit - an actor's samples ([SampleBank]). It holds:
##
## - words are cut into lines where a sentence ends, before a long rest and once a line runs long, each line from its first word's
##   start to its last's end; control: words said on with no rest and no sentence's end stay one line;
## - a line shorter than the shortest kept is left out;
## - a piece of a WAV is that stretch of its sound, as a WAV of its own of the same rate and channels; control: a file that is
##   no WAV gives none.
##
##   a unit of tests/voice/voice_units_check.gd (`-- --only=sample_bank_unit`)


func _init() -> void:
	var words := [_w("Hello", 0.0, 0.4), _w("there.", 0.4, 0.9), _w("How", 1.0, 1.2), _w("are", 1.2, 1.4),
		_w("you", 1.4, 1.6), _w("doing", 3.0, 3.5), _w("today", 3.5, 4.0)]
	var lines := SampleBank.cut(words)
	_ok(lines.size() == 3, "a sentence's end and a rest each end a line (%s)" % [lines])
	_ok(lines.size() == 3 and String(lines[0]["text"]) == "Hello there." and is_equal_approx(float(lines[0]["t1"]), 0.9)
		and String(lines[1]["text"]) == "How are you" and is_equal_approx(float(lines[1]["t0"]), 1.0),
		"each line from its first word's start to its last's end, its words in it")
	var on: Array = []
	for k in 6:
		on.append(_w("word", k * 0.3, k * 0.3 + 0.3))
	_ok(SampleBank.cut(on).size() == 1, "CONTROL: words said on with no rest and no end are one line")
	var long: Array = []
	for k in 60:
		long.append(_w("word", k * 0.4, k * 0.4 + 0.4))
	_ok(SampleBank.cut(long).size() >= 2, "a line that runs long is ended")
	_ok(SampleBank.cut([_w("Hm.", 0.0, 0.2)]).is_empty(), "a line too short to keep is left out")

	var dir := "user://sample_bank_unit"
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("tone.wav")
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.stereo = true
	stream.mix_rate = 8000
	var pcm := PackedByteArray()
	pcm.resize(8000 * 4 * 2)
	for k in 8000 * 2:
		pcm.encode_s16(k * 4, k % 1000)
		pcm.encode_s16(k * 4 + 2, -(k % 1000))
	stream.data = pcm
	stream.save_to_wav(path)
	var piece := SampleBank.wav_piece(path, 0.5, 1.0)
	var back := AudioStreamWAV.load_from_buffer(piece) if not piece.is_empty() else null
	_ok(back != null and back.mix_rate == 8000 and back.stereo and back.data.size() == 4000 * 4
		and back.data.decode_s16(0) == 4000 % 1000, "a piece is that stretch, as a WAV of its own")
	var not_wav := dir.path_join("words.txt")
	var f := FileAccess.open(not_wav, FileAccess.WRITE)
	f.store_string("no sound here")
	f.close()
	_ok(SampleBank.wav_piece(not_wav, 0.0, 1.0).is_empty(), "CONTROL: a file that is no WAV gives none")
	print("sample_bank_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(0 if _fails == 0 else 1)


func _w(text: String, t0: float, t1: float) -> Dictionary:
	return {"text": text, "t0": t0, "t1": t1}
