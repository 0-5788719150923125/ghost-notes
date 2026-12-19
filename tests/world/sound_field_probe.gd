extends SceneTree

## A probe for listening to the fields of sounds ([SoundField]): renders each named field to a WAV and prints its level and how
## much of real time it took.
##
##   godot --headless --path . --script res://tests/world/sound_field_probe.gd -- <field,field> [seconds] [seed] [out dir]
##
## Defaults: 40 s each, seed 7, into dist/soundscape/.

const SR := 24000


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var seconds := float(args[1]) if args.size() > 1 else 40.0
	var seed := int(args[2]) if args.size() > 2 else 7
	var dir := ProjectSettings.globalize_path("res://").path_join(args[3] if args.size() > 3 else "dist/soundscape")
	DirAccess.make_dir_recursive_absolute(dir)
	for key in args[0].split(",", false):
		var place := Soundscape.place_of({"sound": SoundField.of(key, seed)}, seed)
		var bed: SoundBed = place.bed(SR, 0.0)
		if bed == null:
			print("%s: nothing to hear" % key)
			continue
		bed.set_level(0.8)
		var t0 := Time.get_ticks_msec()
		var quiet := PackedVector2Array()
		quiet.resize(int(seconds * SR))
		var out := bed.mix(quiet)
		var sum := 0.0
		var peak := 0.0
		for v in out:
			sum += v.length_squared() * 0.5
			peak = maxf(peak, maxf(absf(v.x), absf(v.y)))
		Splice.write_wav(dir.path_join(key + ".wav"), out, 2, SR)
		print("%s: %.1f dB, peak %.1f dB, %.2f of real time - %s"
			% [key, linear_to_db(sqrt(sum / out.size())), linear_to_db(peak),
			(Time.get_ticks_msec() - t0) / 1000.0 / seconds, Soundscape.summary(SoundField.of(key, seed))])
	quit(0)
