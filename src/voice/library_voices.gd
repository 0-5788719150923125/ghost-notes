extends KeptShelf
class_name LibraryVoices

## LibraryVoices - the voices kept for every note on the Dex's shelves ([KeptShelf], [VoiceLibrary]): each heard from its sample
## (the opening of the Test passage said once in it), renamed in place, exported to a `.voice.json` to hand on, or removed to the
## trash; Import takes such a file in. A voice with no sample yet is said once on asking, by whatever can say it ([member
## VoiceLibrary.maker], the Voice card).


func _init(on_pick: Callable = Callable()) -> void:
	super(VoiceLibrary.shelf, on_pick)


func title() -> String:
	return "Voices"


func kept_shelf() -> Dictionary:
	return {"key": "kept", "label": "Kept voices",
		"tip": "The voices in your library, kept from any note's Voice card: every note can read in one by name."}


func file_kind() -> Dictionary:
	return {"ext": VoiceLibrary.EXPORT, "label": "Voices"}


func offer(e: Dictionary) -> Dictionary:
	var voice: Dictionary = e["voice"]
	var sound := heard(VoiceLibrary.sample_path(voice))
	var verbs: Array = []
	if sound.is_empty():
		verbs.append({"key": "say", "label": "Say it", "tip": "Have it say a few lines once, to hear it from here on."})
	return {"line": String(e.get("line", "")) if not String(e.get("line", "")).is_empty() else _said(voice),
		"tip": _said(voice), "sound": sound, "verbs": verbs}


func forget_tip(_e: Dictionary) -> String:
	return "Take it out of your library, to the trash. Notes that read in it keep their copy."


func forget(name: String) -> String:
	return VoiceLibrary.remove(name)


func act_on(name: String, verb: String) -> String:
	if verb != "say":
		return "nothing here does that"
	if not VoiceLibrary.maker.is_valid():
		return "open a note's Voice card to have it said"
	VoiceLibrary.sample(name)
	return "saying it - Hear is ready once it has been said"


func renames() -> bool:
	return true


func renamed(name: String, to: String) -> String:
	return VoiceLibrary.rename(name, to, String(VoiceLibrary.read(name).get("line", "")))


func exportable(key: String) -> bool:
	return key.begins_with(KEPT)


func export_to(key: String, path: String) -> String:
	if not key.begins_with(KEPT):
		return "only a kept voice can be exported"
	return VoiceLibrary.export_to(key.substr(KEPT.length()), path)


func import_from(path: String) -> String:
	var why: Array = []
	var name := VoiceLibrary.import_from(path, why)
	return "" if not name.is_empty() else "; ".join(PackedStringArray(why))


## What [param voice] is, in a few words: its model and reader, and its pace where it is not even.
static func _said(voice: Dictionary) -> String:
	var bits := PackedStringArray()
	var model := String(voice.get("voice", ""))
	if not model.is_empty():
		bits.append(model)
	if String(voice.get("blend", "")).length() > 0:
		bits.append("blended")
	if voice.get("formant") is Dictionary and not (voice["formant"] as Dictionary).is_empty():
		bits.append("formant")
	var pace := float(voice.get("pace", 1.0))
	if absf(pace - 1.0) > 0.02:
		bits.append("pace %.2f" % pace)
	return ", ".join(bits)
