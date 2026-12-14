extends RefCounted
class_name References

## References - what a note's agents and author plan from and come back to (next/animation_study.md): the story's beats, its
## characters, its places and anything else worth keeping on model, each an entry with words and painted pictures. Kept in
## the note's `ghost: references:` block by the Reference card ([ReferenceCard]); whatever runs agents for the note reads
## it through this ([method text_of]), never naming the card.
##
## An entry is `{id, kind, title, text}`, its kind a [constant KINDS] row. The block's `entries` keep their order: a story's
## beats are told in it. An id is the entry's for good (made once, [method new_id]): its pictures are named by it, so words
## edited keep their pictures' versions.
##
## What an entry asks to be painted is its kind's `views`, each a picture ([method pictures_of]): the row the picture library
## paints ([Illustrations]: `key`, `prompt`, `placement`, and `after` - the pictures it waits for and is painted from: its own
## first sheet, and the sheets of the characters and places it names, so a character is the same in every sheet and a beat's
## panel draws its people as their sheets do). Names are found in the words as whole words, any case.
##
## A SHOW THAT MAKES EPISODES KEEPS THEM IN EACH EPISODE, never the note: its folder's [constant EPISODE_FILE], the block's shape,
## the step [constant STEP] (written from the guide by the show's writer, or by hand). An episode with none of its own shows those
## of the episode it was begun from ([method of_episode], [method EpisodeOwn.carry]); a new episode keeps each one locked there
## ([method EpisodeOwn.locked], by its id) and has the rest written anew. WHAT IS LOCKED OUTLIVES ITS EPISODE: a deleted episode's
## locked entries are kept beside the show ([constant KEPT_FILE], [method keep_locked]), and an episode with none of its own and
## no episode to carry from stands on them, ids and so pictures and all. With no episode, no history and nothing kept, none.
##
## Test: tests/note/references_unit.gd.

## The block it keeps under `ghost:`.
const KEY := "references"
## Where an episode keeps its own, in its folder, and the step that makes them.
const EPISODE_FILE := "references.json"
## Where a show keeps the locked entries of its deleted episodes, in its folder beside them ([method keep_locked]).
const KEPT_FILE := "references_kept.json"
const STEP := "references"
## A number a title opens with ("2. ", "3) "), which a beat's place in the story gives it already.
static var _numbered := RegEx.create_from_string("^\\d+\\s*[.):]\\s*")

## The kinds of reference, listed under their `heading`. `views` are its pictures, each painted from the entry's words by `ask`
## (the title and the words follow it) on a `placement` of [Illustrations]; `names` whether other entries may draw on its
## pictures by naming it; `takes` the kinds whose sheets its pictures are painted from where its words name one ([method
## pictures_of]) - none for a look, a character or a thing, each painted alone whatever its words name, so nobody they mention
## is guessed at.
const KINDS := {
	"look": {"label": "Look", "heading": "The look", "names": false, "takes": [],
		"blurb": "How every picture of the show is drawn - its line, light and color - painted as a sample of the style alone.",
		"views": [{"view": "sample", "label": "Sample", "placement": "inline",
			"ask": ("A sample of a look and nothing else, for every painter after to match: a plain figure who is no one in any "
				+ "story, a table with a cup on it and a doorway, drawn as these words say pictures are drawn. No character, "
				+ "place or thing of the story is in it. The look:")}]},
	"beat": {"label": "Beat", "heading": "Beats", "names": false, "takes": ["character", "place", "thing"],
		"blurb": "A moment of the story, as a storyboard panel: what happens and who is in it, in the order the story tells it.",
		"views": [{"view": "panel", "label": "Panel", "placement": "panel",
			"ask": "A storyboard panel of this moment of the story, staged so it reads at a glance:"}]},
	"character": {"label": "Character", "heading": "Characters", "names": true, "takes": [],
		"blurb": "Someone in the story: their looks, build, clothes and manner, painted as model sheets.",
		"views": [
			{"view": "turnaround", "label": "Turnaround", "placement": "sheet",
				"ask": ("A turnaround of this character, standing relaxed, arms at the sides, five drawings in a row: from "
					+ "the front, three-quarter front, from the side, three-quarter back and from the back. The character:")},
			{"view": "faces", "label": "Faces", "placement": "sheet",
				"ask": ("Six heads of this character from three-quarter front, in a row of three over three: calm, glad, "
					+ "cross, unsure, startled and bored. The character:")},
			{"view": "mouths", "label": "Mouths", "placement": "sheet",
				"ask": ("This character's mouth chart for lip sync: their head from the front eight times, in two rows of "
					+ "four, alike in everything but the mouth - closed (m, b, p), slightly open (most sounds), open wide (ah), "
					+ "wide with teeth (ee), round (oh), small round (oo), lower lip under the top teeth (f, v), tongue behind "
					+ "the teeth (l, th). The character:")}]},
	"place": {"label": "Place", "heading": "Places", "names": true, "takes": ["thing"],
		"blurb": "Where the story happens: what is there, its light, where people stand.",
		"views": [{"view": "wide", "label": "Wide", "placement": "screen",
			"ask": "This place as a wide establishing shot, with no people in it, room left where they stand:"}]},
	"thing": {"label": "Other", "heading": "Other", "names": true, "takes": [],
		"blurb": "Anything else to plan from or keep on model: a prop, a creature, a building.",
		"views": [{"view": "picture", "label": "Picture", "placement": "inline",
			"ask": ("This alone, on a plain ground, to keep it on model: nobody holding, wearing or carrying it and nothing "
				+ "else of the story with it. Whoever its words mention is not in the picture. It:")}]},
}


## The entries of [param block] (the note's `references:` block), in order: each `{id, kind, title, text}`, one of an unknown
## kind left out.
static func entries(block: Variant) -> Array:
	var out: Array = []
	if not block is Dictionary:
		return out
	for e: Variant in (block as Dictionary).get("entries", []):
		if e is Dictionary and KINDS.has(String((e as Dictionary).get("kind", ""))) \
				and not String((e as Dictionary).get("id", "")).is_empty():
			out.append(e)
	return out


## The entry of [param block] with [param id], or `{}`.
static func entry(block: Variant, id: String) -> Dictionary:
	for e: Variant in entries(block):
		if String((e as Dictionary)["id"]) == id:
			return e
	return {}


## An id for a new entry: a word for its kind and a few hex digits, made from [param seed_text] and the clock so two notes
## never share one (a picture is named by it in a library every note shares).
static func new_id(kind: String, seed_text: String) -> String:
	var h := ("%s|%s|%d|%d" % [kind, seed_text, Time.get_ticks_usec(), int(Time.get_unix_time_from_system())]).sha256_text()
	return "%s_%s" % [kind, h.substr(0, 8)]


## [param block] with a new entry of [param kind] at its end (or after [param after]'s, an id): its id in `made`, the block in
## `block`. An unknown kind adds nothing (`made` "").
static func added(block: Variant, kind: String, title: String, text := "", after := "") -> Dictionary:
	var b: Dictionary = (block as Dictionary).duplicate(true) if block is Dictionary else {}
	if not KINDS.has(kind):
		return {"block": b, "made": ""}
	var list: Array = b.get("entries", [])
	var id := new_id(kind, title)
	var at := list.size()
	for i in list.size():
		if list[i] is Dictionary and String((list[i] as Dictionary).get("id", "")) == after:
			at = i + 1
	list.insert(at, {"id": id, "kind": kind, "title": title.strip_edges(), "text": text.strip_edges()})
	b["entries"] = list
	return {"block": b, "made": id}


## [param block] with entry [param id]'s [param field] (`title`, `text`, or `called`: names split at commas) set to [param value].
static func edited(block: Variant, id: String, field: String, value: String) -> Dictionary:
	var b: Dictionary = (block as Dictionary).duplicate(true) if block is Dictionary else {}
	if not field in ["title", "text", "called"]:
		return b
	for e: Variant in b.get("entries", []):
		if e is Dictionary and String((e as Dictionary).get("id", "")) == id:
			(e as Dictionary)[field] = Array(called_of({"called": value})) if field == "called" else value.strip_edges()
	return b


## [param block] without entry [param id] (its pictures stay in the library).
static func removed(block: Variant, id: String) -> Dictionary:
	var b: Dictionary = (block as Dictionary).duplicate(true) if block is Dictionary else {}
	b["entries"] = (b.get("entries", []) as Array).filter(func(e: Variant) -> bool:
		return not (e is Dictionary and String((e as Dictionary).get("id", "")) == id))
	return b


## [param block] with entry [param id] moved [param by] places (one earlier is -1) among the entries of its own kind - a beat
## past the beat before or after it, whatever lies between - kept within them.
static func moved(block: Variant, id: String, by: int) -> Dictionary:
	var b: Dictionary = (block as Dictionary).duplicate(true) if block is Dictionary else {}
	var list: Array = b.get("entries", [])
	var at := -1
	for i in list.size():
		if list[i] is Dictionary and String((list[i] as Dictionary).get("id", "")) == id:
			at = i
	if at < 0:
		return b
	var kind := String((list[at] as Dictionary).get("kind", ""))
	var same: Array[int] = []
	for i in list.size():
		if list[i] is Dictionary and String((list[i] as Dictionary).get("kind", "")) == kind:
			same.append(i)
	var k := same.find(at)
	var to := same[clampi(k + by, 0, same.size() - 1)]
	if to == at:
		return b
	var e: Variant = list[at]
	list.remove_at(at)
	list.insert(to, e)
	b["entries"] = list
	return b


## The picture library's key for [param id]'s [param view].
static func key_of(id: String, view: String) -> String:
	return "ref_%s_%s" % [id, view]


## The entries of [param block] that [param e] names in its words (a character, a place or a thing, by its title or a name it
## is [method called_of], as whole words in any case), in the block's order; never itself.
static func named_in(block: Variant, e: Dictionary) -> Array:
	var out: Array = []
	var words := _plain(" %s %s " % [String(e.get("title", "")), String(e.get("text", ""))])
	for other: Dictionary in entries(block):
		if String(other["id"]) == String(e.get("id", "")) \
				or not bool((KINDS[String(other["kind"])] as Dictionary).get("names", false)):
			continue
		for name: String in [String(other.get("title", ""))] + Array(called_of(other)):
			var plain := _plain(name).strip_edges()
			if not plain.is_empty() and words.contains(" %s " % plain):
				out.append(other)
				break
	return out


## The character of [param block] named [param name]: by its title or a name it is [method called_of], any case; {} for none.
static func character_named(block: Variant, name: String) -> Dictionary:
	return kind_named(block, "character", name)


## The entry of [param kind] of [param block] named [param name], as [method character_named] finds one; {} for none.
static func kind_named(block: Variant, kind: String, name: String) -> Dictionary:
	var want := _plain(name).strip_edges()
	for e: Dictionary in entries(block):
		if String(e["kind"]) != kind or want.is_empty():
			continue
		for n: String in [String(e.get("title", ""))] + Array(called_of(e)):
			if _plain(n).strip_edges() == want:
				return e
	return {}


## The shorter names entry [param e] is called by in the words of the others (`called`; a character by its first name), beside
## its title.
static func called_of(e: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var given: Variant = e.get("called", [])
	for n: Variant in (given if given is Array else String(given).split(",")):
		if not String(n).strip_edges().is_empty():
			out.append(String(n).strip_edges())
	return out


## What entry [param e] of [param block] asks to be painted: one row per view of its kind, `{key, id, view, label, prompt,
## placement, after, names}` (`id` the entry's; `names` what each picture of `after` is, by its key, as its painter is told).
## `after` holds the pictures it is painted after ([method Illustrations.request_of]): a view after the first, its entry's first
## view, so a character is the same in every sheet; and the first view of each entry it names of a kind it `takes`, so a panel
## shows who and where it names as their sheets do. What names nobody is painted side by side.
static func pictures_of(block: Variant, e: Dictionary) -> Array:
	var out: Array = []
	var kind: Dictionary = KINDS.get(String(e.get("kind", "")), {})
	var named: Array = []
	var shown := PackedStringArray()
	# ...each picture it is painted from named, so its painter knows whose sheet each is
	var names := {}
	for o: Variant in named_in(block, e):
		var k := first_key(o)
		if (kind.get("takes", []) as Array).has(String((o as Dictionary)["kind"])) and not k.is_empty():
			named.append(k)
			names[k] = _sheet_name(o)
			shown.append("- %s: %s" % [title_of(o), String((o as Dictionary).get("text", "")).strip_edges()])
	# (whoever it shows told as their words have them - their heights and builds set against each other - beside their sheets)
	var whom := "\n\n" + Rules.say("table/references.shows", {"shown": shown}) if not shown.is_empty() else ""
	var views: Array = kind.get("views", [])
	for i in views.size():
		var view: Dictionary = views[i]
		var words := "%s\n%s: %s%s" % [String(view["ask"]), String(e.get("title", "")), String(e.get("text", "")), whom]
		var after: Array = ([key_of(String(e["id"]), String((views[0] as Dictionary)["view"]))] if i > 0 else []) + named
		var own := names.duplicate()
		if i > 0:
			own[after[0]] = _sheet_name(e)
		out.append({"key": key_of(String(e["id"]), String(view["view"])), "id": String(e["id"]), "view": String(view["view"]),
			"label": String(view["label"]), "prompt": words.strip_edges(), "placement": String(view["placement"]),
			"after": after, "names": own})
	return out


# Entry [param e]'s first picture as a painter is told it: its title and which picture it is ("Wren: turnaround").
static func _sheet_name(e: Dictionary) -> String:
	var views: Array = (KINDS.get(String(e.get("kind", "")), {}) as Dictionary).get("views", [])
	var what := String((views[0] as Dictionary)["label"]).to_lower() if not views.is_empty() else "picture"
	return "%s: %s" % [title_of(e), what]


## The key of entry [param e]'s first view, its model sheet: "" for a kind with none.
static func first_key(e: Dictionary) -> String:
	var views: Array = (KINDS.get(String(e.get("kind", "")), {}) as Dictionary).get("views", [])
	return key_of(String(e["id"]), String((views[0] as Dictionary)["view"])) if not views.is_empty() else ""


## Entry [param e]'s title as it is shown: a beat's without a number of its own (its place in the story numbers it).
static func title_of(e: Dictionary) -> String:
	var t := String(e.get("title", "")).strip_edges()
	return _numbered.sub(t, "") if String(e.get("kind", "")) == "beat" else t


## What [param block] carries to an agent: each entry's kind, title and words, a beat numbered in the story's order, and
## the pictures of it [param picture_of] finds (a Callable from a key to a path); "" for none.
static func text_of(block: Variant, picture_of := Callable()) -> String:
	var lines := PackedStringArray()
	var beat := 0
	for d: Dictionary in entries(block):
		var kind := String(d["kind"])
		var head := "%s: %s" % [String((KINDS[kind] as Dictionary)["label"]), String(d.get("title", ""))]
		if kind == "beat":
			beat += 1
			head = "Beat %d: %s" % [beat, title_of(d)]
		if not called_of(d).is_empty():
			head += " (called %s)" % ", ".join(called_of(d))
		lines.append("- " + head.strip_edges())
		var words := String(d.get("text", "")).strip_edges()
		if not words.is_empty():
			lines.append("  " + words.replace("\n", "\n  "))
		if picture_of.is_valid():
			for p: Variant in pictures_of(block, d):
				var path := String(picture_of.call(String((p as Dictionary)["key"])))
				if not path.is_empty():
					lines.append("  %s: %s" % [String((p as Dictionary)["label"]), path])
	return "\n".join(lines)


## The references the episode in folder [param folder] stands on: `{block, from}` - its own ([constant EPISODE_FILE]; `from` ""),
## else those of the episode it was begun from ([method EpisodeOwn.read]'s `from`, named in `from`), else those its show kept from
## deleted episodes ([constant KEPT_FILE]; `from` "", `kept` true), else none. Read once and held until the file changes ([method
## Files.held]).
static func of_episode(folder: String) -> Dictionary:
	if folder.is_empty():
		return {"block": {}, "from": ""}
	var own: Variant = Files.held(folder.path_join(EPISODE_FILE), _block_at)
	if own is Dictionary:
		return {"block": (own as Dictionary).duplicate(true), "from": ""}
	var from := String(EpisodeOwn.read(folder).get("from", ""))
	var was: Variant = Files.held(folder.get_base_dir().path_join(from).path_join(EPISODE_FILE), _block_at) \
		if not from.is_empty() else null
	if was is Dictionary:
		return {"block": (was as Dictionary).duplicate(true), "from": from}
	var kept: Variant = Files.held(folder.get_base_dir().path_join(KEPT_FILE), _block_at)
	return {"block": (kept as Dictionary).duplicate(true) if kept is Dictionary else {}, "from": "", "kept": kept is Dictionary}


## What stands as the references of the episode in folder [param folder] with nothing asked: `{"entries"}` where every one it
## stands on is locked, its [constant STEP] not among [param again]; else null. Of a deleted episode's, only what was locked is
## left, so the rest is written anew.
static func standing(folder: String, again: Array) -> Variant:
	var of := of_episode(folder)
	var kept := locked_of(of["block"], EpisodeOwn.read(folder))
	return {"entries": kept} if not again.has(STEP) and not bool(of.get("kept", false)) and not kept.is_empty() \
		and kept.size() == entries(of["block"]).size() else null


## What the writer of them is told (rules/table/references.md): the kinds there are, the entries locked as they are, and how many
## pictures of the look are attached.
static func told(folder: String, shown: Array) -> Dictionary:
	var kinds := PackedStringArray()
	for k: String in KINDS:
		kinds.append("- %s: %s" % [k, String((KINDS[k] as Dictionary)["blurb"])])
	return {"kinds": "\n".join(kinds),
		"kept": text_of({"entries": locked_of(of_episode(folder)["block"], EpisodeOwn.read(folder))}),
		"shown": shown.size()}


## The references as their writer's [param reply] gives them, for the episode in folder [param folder]: the locked ones as they
## stood, then each one written, a new entry (one of an unknown kind, or named as a kept one of its kind is, left out) - or
## `{"error": why}`.
static func landed(folder: String, reply: String) -> Dictionary:
	var d: Variant = TextGen.extract_json(reply)
	var wrote: Variant = (d as Dictionary).get("references") if d is Dictionary else d
	if not (wrote is Array):
		return {"error": "the references were not JSON"}
	var kept := locked_of(of_episode(folder)["block"], EpisodeOwn.read(folder))
	var block := {"entries": kept}
	var named := {}
	for e: Dictionary in kept:
		named["%s|%s" % [String(e["kind"]), String(e.get("title", "")).strip_edges().to_lower()]] = true
	for w: Variant in wrote:
		var r: Dictionary = w if w is Dictionary else {}
		var kind := String(r.get("kind", ""))
		var title := String(r.get("title", "")).strip_edges()
		var at := "%s|%s" % [kind, title.to_lower()]
		if not KINDS.has(kind) or title.is_empty() or named.has(at):
			continue
		named[at] = true
		var made := added(block, kind, title, String(r.get("text", "")))
		block = edited(made["block"], String(made["made"]), "called", ", ".join(Array(called_of(r))))
	return block


## Whether the episode in folder [param folder] is made with references: its own, or any it stands on ([method of_episode]). A
## show whose author never asked for any keeps none.
static func stands_on(folder: String) -> bool:
	return FileAccess.file_exists(folder.path_join(EPISODE_FILE)) or not entries(of_episode(folder)["block"]).is_empty()


## The references the episode in folder [param folder] stands on, as an agent is told them ([method text_of]); "" for none.
static func standing_text(folder: String) -> String:
	return text_of(of_episode(folder)["block"]) if stands_on(folder) else ""


## The entries locked in the episode in folder [param folder], kept beside its show before it is deleted ([constant KEPT_FILE]):
## added to what is kept there already, an entry of the same id replaced. "" done or nothing locked, else why not; nothing is
## written in a session that may not write the author's things ([method EpisodeOwn.writable]).
static func keep_locked(folder: String) -> String:
	var locked := locked_of(of_episode(folder)["block"], EpisodeOwn.read(folder))
	if locked.is_empty() or not EpisodeOwn.writable(folder):
		return ""
	var path := folder.get_base_dir().path_join(KEPT_FILE)
	var ids := {}
	for e: Dictionary in locked:
		ids[String(e["id"])] = true
	var out: Array = entries(_block_at(path)).filter(func(e: Dictionary) -> bool: return not ids.has(String(e["id"])))
	out.append_array(locked)
	return Files.write_json(path, {"entries": out})


## The entries of [param block] the episode whose own is [param own] keeps as they are ([method EpisodeOwn.locked], by id).
static func locked_of(block: Variant, own: Dictionary) -> Array:
	return entries(block).filter(func(e: Dictionary) -> bool: return EpisodeOwn.locked(own, String(e["id"])))


## [param block] kept as the episode's in folder [param folder], by a hand. "" done, else why not: never in a session that may not
## write the author's things ([method EpisodeOwn.writable]).
static func write_episode(folder: String, block: Dictionary) -> String:
	if folder.is_empty():
		return "there is no episode to keep them in"
	if not EpisodeOwn.writable(folder):
		return "this session is read-only: nothing is kept"
	return Files.write_json(folder.path_join(EPISODE_FILE), block)


static func _block_at(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else null


# Words lower-cased, everything but letters and digits a space.
static func _plain(s: String) -> String:
	var out := ""
	for ch in s.to_lower():
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch.unicode_at(0) > 127 else " "
	return out
