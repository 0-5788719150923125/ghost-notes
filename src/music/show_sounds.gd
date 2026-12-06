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


## What its sounds are called on the card.
func heading() -> String:
	return "Made by the show"
