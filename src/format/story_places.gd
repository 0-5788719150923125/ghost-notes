extends RefCounted
class_name StoryPlaces

## StoryPlaces - where an episode's story goes: its plan may say who is heard in each beat and where they are (a beat's `cast`,
## a few words), and where that changes from one beat to the next the story has moved to other people, somewhere else. Each
## cast has a place of its own, numbered in the order they are first heard, and one heard again is back at its place.
##
## A cast is known by its names (its words with a capital; with none, all its words): two that share most of them are the same
## people, however they are written. Trap: the same people said to be somewhere else are still at their place.
##
## Pure. Test: tests/format/story_places_unit.gd.

## The share of the shorter one's names two casts share to be the same people.
const SAME := 0.6

static var _word := RegEx.create_from_string("[\\p{L}\\p{N}]+")


## The place of each of [param beats] (a plan's, in order), counted from 0: none where fewer than two casts are told. A beat
## that says nobody stays with the one before it; before any, with the first told.
static func of(beats: Array) -> PackedInt32Array:
	var known: Array[Dictionary] = []
	var out := PackedInt32Array()
	for raw: Variant in beats:
		var told: Variant = (raw as Dictionary).get("cast") if raw is Dictionary else null
		var names := _names(told if told is String else JSON.stringify(told) if told != null else "")
		if names.is_empty():
			out.append(out[out.size() - 1] if not out.is_empty() else 0)
			continue
		var at := -1
		for k in known.size():
			if _same(known[k], names):
				at = k
				break
		if at < 0:
			at = known.size()
			known.append(names)
		out.append(at)
	return out if known.size() > 1 else PackedInt32Array()


## When the story comes to each place: x the moment the last word before them ends (s), y
## the place, z when their first word begins ([member ShowFeed.story]), the first at 0 - the opening is
## the first beat's people's and the close the last's. [param places] each beat's ([method of]), [param parse] the script's walk
## by [param moves] ([method MarkedScript.parse]), [param heard] its words as followed: a beat not heard yet is left out.
static func moments(places: PackedInt32Array, parse: Dictionary, moves: Moves, heard: ReadingFollower) -> PackedVector3Array:
	if places.is_empty():
		return PackedVector3Array()
	var out := PackedVector3Array([Vector3(0.0, places[0], 0.0)])
	for a: Dictionary in parse.get("actions", []):
		if moves.move(String(a["kind"])).names != "beat":
			continue
		var beat := int(a[moves.thing]) - 1
		var after := int(a["after"])
		if beat < 0 or beat >= places.size() or places[beat] == int(out[out.size() - 1].y) or after < 1:
			continue
		# (once the word after it is heard too, the one before it stays where it is)
		if after > heard.known_last() or heard.said1[after - 1] == ReadingFollower.NO_TIME:
			break
		var ended := maxf(heard.said1[after - 1], 0.0)
		out.append(Vector3(ended, places[beat], maxf(heard.said0[after], ended)))
	return out


static func _names(said: String) -> Dictionary:
	var names := {}
	var all := {}
	for m in _word.search_all(said):
		var w := m.get_string()
		all[w.to_lower()] = true
		if w.left(1) != w.left(1).to_lower():
			names[w.to_lower()] = true
	return names if not names.is_empty() else all


static func _same(a: Dictionary, b: Dictionary) -> bool:
	var shared := 0
	for w: String in a:
		shared += int(b.has(w))
	return float(shared) >= SAME * float(mini(a.size(), b.size()))
