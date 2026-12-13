extends "res://tests/unit_ok_case.gd"

## spread_layout_unit - a chapter set a scene to a spread ([SpreadLayout]) by a row of its own: a photo album
## (tests/fixtures/spreads/photo_album.json), against the pop-up book's. No renderer.
##
## - A spread stands as many cut-outs as the row says, and the words begin where it says, the picture over them ending a gap short
##   (control: the pop-up book's row stands them all and begins its words higher).
## - Words that outrun a spread are set a step smaller at a time and kept on it, never under the least (control: a few words are
##   set at the row's size).
## - What follows the unread line is at the back, at the back's size.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=spread_layout_unit`)

const DOC := """<!-- popup: the pier -->
<!-- popup: a gull -->

The pier in June.

<!-- image (floor): the beach -->

%s

%s

<!-- unread -->

Printed by the author.
"""


func _init() -> void:
	var album := Data.read("spreads", "res://tests/fixtures/spreads/photo_album.json")
	var long := "The tide went out past the last post and left the whole of the bay shining. ".repeat(9)
	var doc := DOC % [long, "That was the summer."]
	var shown := _laid(album, doc)
	var other := _laid(Data.read("spreads", "popup"), doc)
	_ok((shown.pieces[0] as Array).size() == 1 and (other.pieces[0] as Array).size() == 2,
		"a spread stands as many as its row says (control: the pop-up book's, both)")
	var highest := func(lay: SpreadLayout) -> float:
		var y := INF
		for w: Dictionary in lay.words:
			if int(w["page"]) < 4:
				y = minf(y, (w["rect"] as Rect2).position.y)
		return y / BookLayout.PAGE.y
	_ok(absf(float(highest.call(shown)) - 0.8) < 0.01 and absf(float(highest.call(other)) - 0.62) < 0.01,
		"the words begin where the row says (%.3f; control %.3f)" % [highest.call(shown), highest.call(other)])
	_ok(is_equal_approx(shown.band().end.y, BookLayout.PAGE.y * 0.8 - 20.0) and shown.band().size.x == BookLayout.PAGE.x,
		"what is shown ends a gap above them")
	var floors: Array = (shown.pages[2]["images"] as Array) + (shown.pages[3]["images"] as Array)
	_ok(floors.size() == 2 and (floors[0]["rect"] as Rect2) == shown.band(), "a floor lies over both pages")
	var sizes := {}
	var last := 0
	for w: Dictionary in shown.words:
		if int(w["page"]) < shown.back_from * 2:
			last = maxi(last, int(w["page"]) / 2)
			sizes[int(w["page"]) / 2] = int(w["fs"])
	_ok(int(sizes[0]) == 30 and int(sizes[1]) < 30 and int(sizes[1]) >= 16 and (30 - int(sizes[1])) % 3 == 0 and last == 1,
		"a long scene is set smaller, by steps, and kept on its spread (%s; control: a short one at its size)" % sizes)
	var back := shown.words.filter(func(w: Dictionary) -> bool: return int(w["page"]) >= shown.back_from * 2)
	_ok(shown.back_from == 2 and back.size() == 4 and back.all(func(w: Dictionary) -> bool: return int(w["fs"]) == 14),
		"what is never read is at the back, at the back's size (%d words from spread %d)" % [back.size(), shown.back_from])
	quit(0 if _fails == 0 else 1)


func _laid(row: Dictionary, doc: String) -> SpreadLayout:
	var lay := SpreadLayout.new(row)
	lay.build(doc, func(_key: String) -> Vector2: return Vector2.ZERO)
	return lay
