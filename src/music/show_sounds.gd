extends RefCounted
class_name ShowSounds

## ShowSounds - the sounds a show makes for the note on its own, as the Sound card lists them beside the sound effects the words
## ask for ([MadeSounds]): a show hands one to the panel it stands on (the reading's `sound_sections`) and says its sounds here,
## so the card names no show. Making one again is its row's, on the Pipeline card (docs.py "one pipeline"). It is only ever a
## show's own subclass: one that does not say its sounds ([method sounds]) is reported.

## Its sounds changed - one planned, made, begun or failed: whatever lists them reads them again ([MadeSounds]). Work begun or
## ended is told by [WorkWatch] as well.
signal changed

static var _told := {}           # the scripts reported for not saying their sounds, once each


## The sounds made and to be made, in the order they are heard: `[{key, name, line, tip, path}]` - `line` what it is now (made and
## how long, being made, why it failed), `tip` what it is in words, `path` its sound file (absolute; "" while it is not made). A
## subclass says them; this one, not overridden, is reported and lists none.
func sounds() -> Array:
	var s: Script = get_script()
	var k := str(s.get_instance_id()) if s != null else ""
	if not _told.has(k):
		_told[k] = true
		var where := s.resource_path if s != null and not s.resource_path.is_empty() else str(self)
		push_error("ShowSounds: \"%s\" (%s) does not say its sounds - sounds() is not overridden" % [heading(), where])
	return []


## Whether a ShowSounds of script [param s] has been reported for not saying its sounds.
static func told(s: Script) -> bool:
	return s != null and _told.has(str(s.get_instance_id()))


## The conversation that changes sound [param key] ([WriterChat], opened by its Refine… on the card), null where it has none.
func chat_of(_key: String) -> WriterChat:
	return null


## How loud and how muffled sound [param key] is heard (`""`: all of them): `{db, muffle}` - `db` its level (0 as made), `muffle`
## 0 (as made) to 1 (through thick cloth); {} where the show sets no level.
func level_of(_key: String) -> Dictionary:
	return {}


## Sound [param key] (`""`: all of them) heard [param db] louder and [param muffle] muffled from now, at once.
func set_level(_key: String, _db: float, _muffle: float) -> void:
	pass


## Whether the next episode keeps sound [param key]: null where the show keeps no list of its own per episode, else whether it is
## locked ([member Entry.locked]).
func locked_of(_key: String) -> Variant:
	return null


## Sound [param key] locked ([param on]) or unlocked for the next episode. "" done, else why not.
func set_locked(_key: String, _on: bool) -> String:
	return "the show keeps no sounds of its own per episode"


## What sound [param key]'s padlock says on hover.
func lock_tip(_key: String) -> String:
	return ""


## Why sound [param key] cannot be taken off, said on its grayed × ("" where it can: [method remove]).
func remove_off(_key: String) -> String:
	return "Made by the show, and kept. To make it again, use its row on the Pipeline card."


## Sound [param key] taken off. "" done, else why not.
func remove(_key: String) -> String:
	return "the show makes it"


## What sound [param key]'s × says on hover, where it can be taken off.
func remove_tip(_key: String) -> String:
	return ""


## The Dex's shelves a sound is brought back from ([KeptShelf], each handing the one picked to the show): [] where none is.
func dex() -> Array:
	return []


## What its sounds are called on the card.
func heading() -> String:
	return "Made by the show"
