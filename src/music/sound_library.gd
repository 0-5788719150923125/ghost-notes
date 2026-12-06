extends RefCounted
class_name SoundLibrary

## SoundLibrary - sound effects kept to use on any note (next/music.md; [SoundEffects]): the library's `sounds` shelf
## ([Library]), one sound a pair of files - `<slug>.json` (`{name, words, patch}`, the patch as its designer left it, a recipe
## of play `patch`, [method SoundEffects.migrated]) and `<slug>.wav` (it made into sound, to hear on the shelf). Kept by a
## person's choice, never automatically; used on a mark, its patch is copied in as a new version of that mark's sound.

const SHELF := "sounds"
## The shelf: a sound a file, what it sounds like beside it ([Library]).
static var shelf := Library.new(SHELF, _file_entry, PackedStringArray([".wav"]))


## The sound kept in the file at [param path], {} for none (no patch): with `wav`, where its sound is.
static func _file_entry(path: String) -> Dictionary:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (j is Dictionary) or not ((j as Dictionary).get("patch") is Dictionary):
		return {}
	var e: Dictionary = j
	# kept before a patch named its play: brought to the recipe's shape, written back once
	if SoundEffects.migrated(e["patch"]) and Library.writable():
		Files.write_text(path, JSON.stringify(e, "\t"))
	e["wav"] = path.get_basename() + ".wav"
	return e


## [param patch] kept as [param name] (said by [param words]), its sound [param wav] beside it. "" kept, else why not.
static func keep(name: String, words: String, patch: Dictionary, wav: String) -> String:
	var n := name.strip_edges()
	if n.is_empty() or patch.is_empty():
		return "nothing to keep"
	var err := shelf.write(n, {"name": n, "words": words, "patch": patch})
	if err.is_empty() and FileAccess.file_exists(wav):
		Files.copy(wav, shelf.where(shelf.find(n)).get_basename() + ".wav")
	return err


## A name for a sound said by [param words]: its first few words.
static func name_for(words: String) -> String:
	var w := words.split(" ", false)
	var n := " ".join(w.slice(0, mini(w.size(), 6))).trim_suffix(",").trim_suffix(".")
	return n.capitalize() if n.length() < 3 else n[0].to_upper() + n.substr(1)
