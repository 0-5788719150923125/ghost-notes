extends Node

## Not a test. A text said by a Kokoro reader, and the same take said again in an actor's voice ([VoiceConvert]), as a script's
## line outside the actor's bank is: through the real [VoiceHost], with the request a reading makes.
##
##   tests/run_boot_probe.sh tests/reading/actor_voice_probe.gd 900 --text "What is said." --actor Carol --out <dir>
##       [--reader bf_emma] [--name take] [--plain] [--set '{"tone": 4, "pace": 0.9}']
##
## In --out: `<name>_reader.wav`, `<name>_actor.wav` and `<name>.json` (each word's times, which are the same for both). --text
## may be a file, each of its lines a take of its own (`<name>_1`, `<name>_2`...). --plain says the reader's alone; --set lays its
## fields over the voice's settings. The reference the actor is heard by is made where it is missing and its path printed. The
## author's take cache is never read or written.

var host: VoiceHost


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var told := {"--text": "", "--actor": "", "--out": "", "--reader": "bf_emma", "--name": "take", "--set": "{}"}
	for i in args.size() - 1:
		if told.has(args[i]):
			told[args[i]] = args[i + 1]
	var text := String(told["--text"])
	var lines := PackedStringArray([text])
	if FileAccess.file_exists(text):
		lines = FileAccess.get_file_as_string(text).split("\n", false)
	var out := String(told["--out"])
	DirAccess.make_dir_recursive_absolute(out)
	host = VoiceHost.new()
	add_child(host)
	host.progress.connect(func(stage: String, message: String) -> void: print("  %s: %s" % [stage, message]))
	host.failed.connect(func(stage: String, message: String) -> void: printerr("  FAILED %s: %s" % [stage, message]))
	host.start()
	while not host.is_up():
		await get_tree().process_frame
	var s: Dictionary = ReadingPanel.SLOT_DEFAULTS.duplicate(true)
	s.merge(JSON.parse_string(String(told["--set"])), true)
	var reader := await _reader(String(told["--reader"]))
	if reader < 0:
		printerr("actor_voice_probe: no Kokoro reader named %s" % told["--reader"])
		get_tree().quit(1)
		return
	var who := VoiceConvert.asked_as(String(told["--actor"]))
	if who.is_empty() and not args.has("--plain"):
		printerr("actor_voice_probe: no bank for \"%s\" (there are %s)" % [told["--actor"], ", ".join(SampleBank.shelf.names())])
		get_tree().quit(1)
		return
	if not who.is_empty():
		print("actor_voice_probe: heard from %s" % VoiceConvert.reference_of(who))
	var failed := 0
	for i in lines.size():
		var name := String(told["--name"]) if lines.size() == 1 else "%s_%d" % [told["--name"], i + 1]
		var chunks: Array = ReadingPlan.make(lines[i], "", {"reader": "reader", "bare": 0.0, "outro": 0.0})["chunks"]
		for c in chunks.size():
			var stem := out.path_join(name if chunks.size() == 1 else "%s-%d" % [name, c + 1])
			var a := Delivery.request_args(s, chunks[c], reader, "")
			a["lexicon"] = "off"
			a["inflect"] = true
			var plain := await _asked(a, stem + "_reader.wav")
			failed += 0 if plain.has("wav") else 1
			print("%s: \"%s\" %.2f s" % [stem.get_file(), SampledTake.text_of(chunks[c]), float(plain.get("duration", 0.0))])
			Files.write_text(stem + ".json", JSON.stringify(plain))
			if args.has("--plain"):
				continue
			a["as"] = who
			var began := Time.get_ticks_msec()
			var said := await _asked(a, stem + "_actor.wav")
			failed += 1 if said.is_empty() or said.has("unconverted") else 0
			print("   as %s: %.2f s, made in %.1f s%s" % [told["--actor"], float(said.get("duration", 0.0)),
				float(Time.get_ticks_msec() - began) / 1000.0, "" if not said.has("unconverted") else "  LEFT: "
					+ String(said["unconverted"])])
	host.stop()
	get_tree().quit(1 if failed > 0 else 0)


## Which of Kokoro's readers [param name] is, as the host lists them; -1 for none.
func _reader(name: String) -> int:
	var asked := host.list_voices()
	while true:
		var got: Array = await host.synthesized
		if int(got[0]) != asked:
			continue
		for v: Dictionary in (got[1] as Dictionary).get("voices", []):
			if String(v.get("id", "")) == "kokoro":
				return (v.get("readers", []) as Array).map(
					func(r: Dictionary) -> String: return String(r.get("reader", ""))).find(name)
		break
	return -1


## The host's reply to [param a], its sound at [param to]; {} where it could not.
func _asked(a: Dictionary, to: String) -> Dictionary:
	var box := {}
	var said := func(id: int, r: Dictionary) -> void: box[id] = r
	var not_said := func(id: int, _why: String) -> void: box[id] = {}
	host.synthesized.connect(said)
	host.refused.connect(not_said)
	var id := host.request("", "kokoro", to, a, null)
	while not box.has(id):
		await get_tree().process_frame
	host.synthesized.disconnect(said)
	host.refused.disconnect(not_said)
	return box[id]
