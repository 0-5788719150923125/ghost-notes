extends KeptShelf
class_name SoundShelf

## SoundShelf - the sound effects kept for every note on the Dex's shelves ([KeptShelf], [SoundLibrary]): each heard from its
## sound, or removed to the trash. Opened from a sound on the Sound card, "Use it" puts a kept sound's patch on that sound as a
## new version ([member picked]).


func _init(on_pick: Callable = Callable()) -> void:
	super(SoundLibrary.shelf, on_pick)


func title() -> String:
	return "Sounds"


func kept_shelf() -> Dictionary:
	return {"key": "kept", "label": "Kept sounds",
		"tip": "The sound effects in your library, kept from any note's Sound card: any sound a note asks for can use one."}


func offer(e: Dictionary) -> Dictionary:
	var p: Dictionary = e["patch"]
	var secs := float(p.get("secs", 0.0)) + float(p.get("tail", 0.0))
	return {"line": "%s  ·  %.1f s" % [String(e.get("words", "")).left(60), secs], "tip": String(e.get("words", "")),
		"sound": heard(String(e["wav"]))}


func uses() -> Dictionary:
	return {"label": "Use it", "verb": "Use it",
		"tip": "This kept sound is this sound's new version, heard from now on (the versions before it stay)."}
