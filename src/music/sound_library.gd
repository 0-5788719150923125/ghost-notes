extends RefCounted
class_name SoundLibrary

## SoundLibrary - sound effects kept to use on any note ([SoundEffects]): the library's `sounds` shelf
## ([Library]), one sound a pair of files - `<slug>.json` (`{name, words, patch}`, the patch as its designer left it, a recipe
## of play `patch`, [method SoundEffects.migrated]) and `<slug>.wav` (it made into sound, to hear on the shelf). Every sound
## made is kept, under its name: a sound made again under a name replaces it, the newest kept ([method SoundDesign.make]). Used on
## a mark, its patch is copied in as a new version of that mark's sound.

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


## The sounds that best fit [param words] (what is needed), best first, [param most] at most: each as the shelf holds it
## (`{name, words, patch, wav}`). A sound is matched by the words of its name and what it was made from; one sharing none is never
## offered.
static func search(words: String, most := 4) -> Array:
	var want := _words(words)
	var scored: Array = []
	for e: Variant in shelf.entries():
		var have := _words("%s %s" % [String((e as Dictionary).get("name", "")), String((e as Dictionary).get("words", ""))])
		var score := 0
		for w: Variant in want:
			score += int(have.has(w))
		if score > 0:
			scored.append([score, e])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	return scored.slice(0, most).map(func(s: Array) -> Dictionary: return s[1])


## The words of [param text] three letters long or more, lowercase, as a set.
static func _words(text: String) -> Dictionary:
	var out := {}
	for w in text.to_lower().replace(",", " ").replace(".", " ").split(" ", false):
		if w.length() >= 3:
			out[w.trim_suffix("s")] = true
	return out


## A name for a sound said by [param words]: its first few words.
static func name_for(words: String) -> String:
	var w := words.split(" ", false)
	var n := " ".join(w.slice(0, mini(w.size(), 6))).trim_suffix(",").trim_suffix(".")
	return n.capitalize() if n.length() < 3 else n[0].to_upper() + n.substr(1)
