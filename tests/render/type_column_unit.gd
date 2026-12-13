extends "res://tests/unit_ok_case.gd"

## type_column_unit - printed matter set down a column, as data ([TypeColumn]), with no renderer:
##
## - every column of data/columns/ is as its schema says;
## - a card's four pages and a second thing, a ticket written here: no line runs past the column's sides, none lies on another,
##   and the running text ends over what is set at the foot - for a short entry and for a long one, which is set smaller (control:
##   the long one at the short one's size would run off the page);
## - a row whose words are not there is not set and takes no room: with no numeral the name stands higher (control: with one);
## - a long name is set as large as its width lets it be.
##
##     a unit of tests/render/render_units_check.gd (`-- --only=type_column_unit`)

const TICKET := {"label": "Ticket", "blurb": "A ticket's stub.", "sort": "ticket", "margins": [12, 10, 10], "rows": [
	{"set": "words", "say": "to", "face": "title", "size": 40, "beside": {"say": "fare", "size": 20}, "gap": 6},
	{"set": "rule", "wide": 2, "gap": 6},
	{"set": "list", "say": "stops", "size": 16, "columns": 2, "bullet": 2},
	{"set": "words", "say": "number", "face": "italic", "size": 14, "align": "right", "foot": true}]}
const SHORT := "The fog lifts by inches."
const PAGE := Rect2(0, 0, 660, 940)


func _init() -> void:
	var wrong := PackedStringArray()
	for name: String in Data.keys("columns"):
		wrong.append_array(Schema.problems(JSON.parse_string(FileAccess.get_file_as_string("res://data/columns/%s.json" % name)),
			TypeColumn.SCHEMA, name))
	wrong.append_array(Schema.problems(TICKET, TypeColumn.SCHEMA, "ticket"))
	_ok(wrong.is_empty() and TypeColumn.offered("page").size() >= 4, "the columns are as their schema says (%s)"
		% ", ".join(wrong))
	var faces := {"title": Fonts.face("roman"), "book": Fonts.face(Fonts.BOOK_FACE), "italic": Fonts.face(Fonts.BOOK_ITALIC)}
	var bad := PackedStringArray()
	var sizes := {}
	var long := " ".join(range(60).map(func(_i: int) -> String: return SHORT))
	for name: String in TypeColumn.offered("page"):
		for text: String in [SHORT, long]:
			var lines := TypeColumn.laid(TypeColumn.of(name), PAGE, _say(text), faces)
			var off := _off(lines, PAGE)
			if not off.is_empty():
				bad.append("%s: %s" % [name, off])
			sizes[[name, text == long]] = lines[lines.size() - 1].size
		if int(sizes[[name, true]]) >= int(sizes[[name, false]]):
			bad.append("%s: a long entry set as large as a short one" % name)
	var stub := Rect2(0, 0, 260, 150)
	var ticket := TypeColumn.laid(Schema.filled(TICKET, TypeColumn.SCHEMA), stub,
		{"to": "Harrow on the Hill", "fare": "4s 6d", "stops": ["Quay", "Mill", "Kiln", "Ford"], "number": "No. 0418"}, faces)
	var off := _off(ticket, stub)
	_ok(bad.is_empty() and off.is_empty() and ticket.size() == 7,
		"every page and a ticket keep their lines inside and apart (%s %s)" % [", ".join(bad), off])
	var body: Font = faces["book"]
	_ok(body.get_multiline_string_size(long, HORIZONTAL_ALIGNMENT_LEFT, 528.0, int(sizes[["classic", false]])).y > 940.0,
		"control: the long entry at the short one's size would run off the page")
	_ok(ticket[0].size < 40 and ticket[0].box.end.x < ticket[1].box.position.x,
		"a long name is made smaller to its width, clear of what stands beside it (%d)" % ticket[0].size)
	var bare := _say(SHORT)
	bare["numeral"] = ""
	var without := TypeColumn.laid(TypeColumn.of("classic"), PAGE, bare, faces)
	var with_one := TypeColumn.laid(TypeColumn.of("classic"), PAGE, _say(SHORT), faces)
	_ok(without[0].text == "The Moon" and without[0].box.position.y < with_one[1].box.position.y - 20.0,
		"a row with nothing to say takes no room (control: with a numeral the name stands lower)")
	print("type_column_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


static func _say(text: String) -> Dictionary:
	return {"name": "The Moon", "numeral": "XVIII", "reversed": "Reversed",
		"keywords": PackedStringArray(["illusion", "tides", "the long road", "a wolf"]), "text": text}


## What is wrong with where [param lines] lie on [param sheet], "" for nothing: one past its edges, or two on each other.
static func _off(lines: Array[TypeColumn.Line], sheet: Rect2) -> String:
	for i in lines.size():
		if not sheet.grow(0.5).encloses(lines[i].box):
			return "'%s' at %s leaves the sheet" % [lines[i].text.left(20), lines[i].box]
		for j in i:
			# (a line's box holds its accents' and tails' room: lines set close share a little of it)
			if lines[i].box.grow(-lines[i].size * 0.2).intersects(lines[j].box.grow(-lines[j].size * 0.2)):
				return "'%s' lies on '%s'" % [lines[i].text.left(20), lines[j].text.left(20)]
	return ""
