extends KeptShelf
class_name SoundClassShelf

## SoundClassShelf - the Studio's sounds kept for every show on the Dex's shelves ([KeptShelf], [SoundClasses]): each a sound a
## show's acts were heard through, its knobs as its version used now says, or removed to the trash. Opened from the Sound card's
## "+ Add from the Dex…", "Use it" puts the one picked on the episode up now ([member picked], [method WorldRows.attach_sound]).


func _init(on_pick: Callable = Callable()) -> void:
	super(SoundClasses.shelf, on_pick)


func title() -> String:
	return "Show sounds"


func kept_shelf() -> Dictionary:
	return {"key": "kept", "label": "Show sounds",
		"tip": "The sounds a show's hands were heard through, each a generator every act that calls it plays: any show can use one again."}


func offer(e: Dictionary) -> Dictionary:
	var at := String(e.get("folder", SoundClasses.shelf.path_of(String(e["name"]))))
	var v := SoundClasses.kept.now(at)
	var words := String(v.get("words", ""))
	var n := KeptVersions.versions(at).size()
	return {"line": "%s  ·  %d version%s" % [words.left(60) if not words.is_empty() else "as made", n, "" if n == 1 else "s"],
		"tip": words if not words.is_empty() else "As made: no knob turned."}


func forget_tip(_e: Dictionary) -> String:
	return "Take it out of your library, to the trash. An episode that has it hears it as made from then on."


func uses() -> Dictionary:
	return {"label": "Use it", "verb": "Use it",
		"tip": "Put this sound on the episode up now: every act that calls it is heard through it, and its writer is told of it."}
