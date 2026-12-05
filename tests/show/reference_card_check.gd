extends SceneTree

## Test for the Reference card ([ReferenceCard]), built out of the tree on an empty picture library in memory (nothing of
## the author's is read or written), from a made block: a character, a place, two beats and an entry of an unknown kind.
##
## - LISTED UNDER ITS KIND'S HEADING, characters before beats, the beats numbered in the story's order; the unknown kind is
##   not listed. CONTROL: an empty block lists nothing.
## - ADDED, EDITED, MOVED, REMOVED: Add reference makes an entry of the kind picked, opened; its name and words written are
##   in the block it hands back ([method ReferenceCard.capture]); a beat moved earlier goes past the place between it and the
##   beat before; one removed is gone and the rest kept. Each change tells the workspace.
## - A PICTURE PER VIEW: an opened character shows a row for its turnaround, faces and mouths, each Not painted yet with
##   Paint grayed in a read-only session; the missing are counted on Paint the missing.
##
##     godot --headless --path . --script tests/show/reference_card_check.gd

var _fails: Array = []
var _touched := 0


func _init() -> void:
	Illustrations.use_for_test({}, true)
	var c := ReferenceCard.for_note({"workspace": self})
	c.apply({})
	_check(_entries(c).is_empty(), "CONTROL: an empty block lists nothing")
	c.apply({"entries": [
		{"id": "beat_a", "kind": "beat", "title": "Arrival", "text": "Wren reaches the mill."},
		{"id": "character_a", "kind": "character", "title": "Wren", "text": "A tall miller."},
		{"id": "place_a", "kind": "place", "title": "The mill", "text": "Stone, by a river."},
		{"id": "beat_b", "kind": "beat", "title": "The sack splits", "text": "Flour everywhere."},
		{"id": "odd_a", "kind": "odd", "title": "Unknown"},
	]})
	var heads := _headings(c)
	_check(heads == ["Characters", "Places", "Beats"], "listed under its kind's heading, characters first: %s" % [heads])
	var names := _entries(c).map(func(e: EntryCard) -> String: return e.name_label.text)
	_check(names == ["Wren", "The mill", "1. Arrival", "2. The sack splits"], "the beats numbered in order: %s" % [names])

	# ADDED, EDITED, MOVED, REMOVED
	c._add("thing")
	var made: Array = References.entries(c.capture()).filter(func(e: Dictionary) -> bool: return String(e["kind"]) == "thing")
	_check(made.size() == 1 and c._open.has(String(made[0]["id"])) and _touched == 1,
		"Add reference makes one of the kind picked, opened, and tells the workspace")
	c._edit("character_a", "text", "A short miller.")
	c._edit("character_a", "title", "Wren Ash")
	var wren := References.entry(c.capture(), "character_a")
	_check(String(wren["text"]) == "A short miller." and String(wren["title"]) == "Wren Ash",
		"its name and words written are in the block it hands back")
	c._move("beat_b", -1)
	var order: Array = References.entries(c.capture()).map(func(e: Dictionary) -> String: return String(e["id"]))
	_check(order.find("beat_b") < order.find("beat_a"), "a beat moved earlier goes before the beat before it: %s" % [order])
	c._remove("place_a")
	var left := References.entries(c.capture())
	_check(left.size() == 4 and References.entry(c.capture(), "place_a").is_empty(), "one removed is gone, the rest kept")

	# A PICTURE PER VIEW
	c._open["character_a"] = true
	c._draw()
	var card: EntryCard = c._cards["character_a"]
	var rows := card.options.get_children().filter(func(n: Node) -> bool: return n is HBoxContainer and n.get_child_count() == 2)
	var said := rows.map(func(r: Node) -> String: return ((r.get_child(1) as VBoxContainer).get_child(1) as Label).text)
	_check(rows.size() == 3 and said.all(func(s: String) -> bool: return s == "Not painted yet"),
		"an opened character shows a row each for its turnaround, faces and mouths, not painted yet: %s" % [said])
	var paint: Button = ((rows[0] as Node).get_child(1) as VBoxContainer).get_child(2).get_child(0)
	_check(paint.disabled, "Paint is grayed in a read-only session")
	_check(c._missing.text == "Paint the missing (6)", "the missing are counted: %s" % c._missing.text)

	c.free()
	Illustrations.use_for_test()
	if _fails.is_empty():
		print("reference_card_check: ALL OK")
		quit(0)
	else:
		for f in _fails:
			print("reference_card_check: FAIL  " + f)
		quit(1)


## The workspace's word that the note changed.
func touch() -> void:
	_touched += 1


func _entries(c: ReferenceCard) -> Array:
	return c._list.get_children().filter(func(n: Node) -> bool: return n is EntryCard and not n.is_queued_for_deletion())


func _headings(c: ReferenceCard) -> Array:
	return c._list.get_children().filter(func(n: Node) -> bool: return n is Label and not n.is_queued_for_deletion()) \
		.map(func(l: Label) -> String: return l.text)


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
