extends "res://tests/unit_ok_case.gd"

## voice_convert_unit - a take given an actor's voice ([VoiceConvert]), up to the host that converts it. It holds:
##
## - what a request carries names the actor's bank by a digest: the same bank the same, a line more another; control: an actor with
##   no bank, or none in it, asks for nothing;
## - who is heard is a file named for that digest, so a bank grown is heard again;
## - a take left in its reader's voice says why and keeps the rest of its reply, and is never kept under its key; control: the same
##   take converted is.
##
##   a unit of tests/voice/voice_units_check.gd (`-- --only=voice_convert_unit`)

const ROOT := "user://voice_convert_unit"


func _init() -> void:
	var library := Library.root
	var takes := TakeCache.root
	Library.root = ROOT.path_join("library")
	TakeCache.root = ROOT.path_join("takes")
	Files.remove_tree(ROOT)
	_asked()
	_left()
	Library.root = library
	TakeCache.root = takes
	Files.remove_tree(ROOT)
	print("voice_convert_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _bank(lines: Array) -> void:
	SampleBank.shelf.write("Ada", {"name": "Ada", "sources": {"https://a.example/v": {"title": "v", "lines": lines}}})


func _asked() -> void:
	var one := {"t0": 0.0, "t1": 2.0, "text": "One line."}
	_ok(VoiceConvert.asked_as("Ada").is_empty(), "CONTROL: an actor with no bank asks for nothing")
	_bank([one])
	var first := VoiceConvert.asked_as("Ada")
	_ok(not first.is_empty() and first == VoiceConvert.asked_as("ada"), "the bank named, in any case: %s" % [first])
	_bank([one, {"t0": 3.0, "t1": 5.0, "text": "And another."}])
	var grown := VoiceConvert.asked_as("Ada")
	_ok(String(grown.get("bank", "")) != String(first.get("bank", "")), "a line more is another bank")
	_ok(VoiceConvert.reference_of(first) != VoiceConvert.reference_of(grown)
		and VoiceConvert.reference_of(grown).begins_with(Library.shelf(SampleBank.SHELF)), "and is heard again, beside the banks")
	_bank([])
	_ok(VoiceConvert.asked_as("Ada").is_empty(), "CONTROL: nor does one with nothing in it")


func _left() -> void:
	var wav := ProjectSettings.globalize_path(ROOT.path_join("said.wav"))
	Files.write_text(wav, "RIFF")
	var said := {"ok": true, "wav": wav, "tokens": [{"t0": 0.0, "t1": 1.0}]}
	var left := VoiceConvert.unconverted(said, "no card")
	_ok(String(left["unconverted"]) == "no card" and left["tokens"] == said["tokens"] and not said.has("unconverted"),
		"left as it was said, saying why")
	TakeCache.put("k1", wav, left)
	_ok(not TakeCache.has("k1"), "and never kept")
	TakeCache.put("k1", wav, said)
	_ok(TakeCache.has("k1"), "CONTROL: converted, it is")
