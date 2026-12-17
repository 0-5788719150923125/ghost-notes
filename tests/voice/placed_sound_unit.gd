extends "res://tests/unit_ok_case.gd"

## A sound heard from where a voice would be (src/voice/placed_sound.gd): a unit of tests/voice/voice_units_check.gd
## (`-- --only=placed_sound_unit`)
##
## - kept as a 16-bit WAV of both ears at the rate it is heard at, a finer sound resampled to it, as long as the sound and its
##   room's tail, read and written a chunk at a time (a sound longer than a chunk comes out whole).
## - heard from its seat: seated to the right, the right ear hears it louder (control: seated straight ahead, both ears alike).
## - a place says what it leaves out with the crowd speaker's own.

const SR := 48000
const LENGTH := 2.0


func _init() -> void:
	var dir := OS.get_user_data_dir().path_join("placed_sound_unit")
	DirAccess.make_dir_recursive_absolute(dir)
	var src := dir.path_join("in.wav")
	_write(src)
	var right := dir.path_join("right.wav")
	var ahead := dir.path_join("ahead.wav")
	var why := PlacedSound.placed(src, {"seat": 90.0, "lean": 0.0, "near": 0.0, "echo": 0.0}, right)
	var info := HeardWave.wav_info(right)
	_ok(why.is_empty() and not info.is_empty() and not bool(info["float"]) and int(info["channels"]) == 2
		and int(info["rate"]) == PlacedSound.RATE, "kept as a 16-bit WAV of both ears at the rate it is heard at (%s)" % why)
	var want := int(LENGTH * PlacedSound.RATE) + int(PlacedSound.TAIL * PlacedSound.RATE)
	_ok(absi(int(info.get("frames", 0)) - want) <= 2, "as long as the sound and its tail, whole past a chunk (%d of %d)"
		% [int(info.get("frames", 0)), want])
	var ears := _ears(right)
	_ok(ears.y > ears.x * 1.3, "seated to the right, the right ear hears it louder (%.3f, %.3f)" % [ears.x, ears.y])
	PlacedSound.placed(src, {"seat": 0.0, "lean": 0.0, "near": 0.0, "echo": 0.0}, ahead)
	var even := _ears(ahead)
	_ok(absf(even.x - even.y) < 0.05 * maxf(even.x, 0.0001), "control: seated straight ahead, both ears alike (%.3f, %.3f)"
		% [even.x, even.y])
	var s := PlacedSound.settings_of({"seat": 10.0})
	_ok(float(s["seat"]) == 10.0 and float(s["near"]) == float(PlacedSound.PLACE["near"]) and s.has("ambience"),
		"a place says what it leaves out with the crowd speaker's own")
	Files.remove_tree(dir)
	print("placed_sound_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


# Each ear's loudness (root mean square) over the 16-bit WAV at [param path].
func _ears(path: String) -> Vector2:
	var info := HeardWave.wav_info(path)
	var f := FileAccess.open(path, FileAccess.READ)
	if info.is_empty() or f == null:
		return Vector2.ZERO
	f.seek(int(info["offset"]))
	var raw := f.get_buffer(int(info["frames"]) * 4)
	var l := 0.0
	var r := 0.0
	for i in raw.size() / 4:
		var a := float(raw.decode_s16(i * 4)) / 32768.0
		var b := float(raw.decode_s16(i * 4 + 2)) / 32768.0
		l += a * a
		r += b * b
	var n := maxf(float(raw.size() / 4), 1.0)
	return Vector2(sqrt(l / n), sqrt(r / n))


# Two seconds of a tone, both ears, 16-bit, at [constant SR].
func _write(path: String) -> void:
	var frames := int(LENGTH * SR)
	var data := PackedByteArray()
	data.resize(frames * 4)
	for i in frames:
		var v := int(0.4 * sin(TAU * 300.0 * float(i) / SR) * 32767.0)
		data.encode_s16(i * 4, v)
		data.encode_s16(i * 4 + 2, v)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(36 + data.size())
	f.store_buffer("WAVEfmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(2)
	f.store_32(SR)
	f.store_32(SR * 4)
	f.store_16(4)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(data.size())
	f.store_buffer(data)
	f.close()
