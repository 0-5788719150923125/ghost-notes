extends "res://tests/unit_ok_case.gd"

## Which of an episode's rows live, and are the Agents card's (src/world/placed_rows.gd, living_rows.gd): a unit of
## tests/world/world_units_check.gd (`-- --only=placed_rows_unit`)
##
## - a row played by a figure that acts, one that roosts and one that beats its wings live; a house, a boat and a mill do not
##   (the control), and every row is on one card and only one.
## - each says what it does, and the list has an entry for each; none where nothing lives.

const FILE := {"distributions": [
	{"key": "houses", "members": [{"thing": "member"}], "layout": {"use": "one"}},
	{"key": "boats", "members": [{"thing": "member"}], "layout": {"use": "one"}},
	{"key": "crows", "members": [{"thing": "member"}], "layout": {"use": "one"}},
	{"key": "gulls", "members": [{"thing": "member"}], "layout": {"use": "one"}},
	{"key": "deer", "members": [{"thing": "figure_room"}], "layout": {"use": "one"},
		"acts": {"figure": "deer", "does": {"grazes": 2}}}],
	"routines": [{"use": "river_traffic", "of": "boats"}, {"use": "birds_roosting", "of": "crows"},
		{"use": "birds_wheeling", "of": "gulls"}]}


func _init() -> void:
	var key := func(r: Dictionary) -> String: return String(r["key"])
	var living := PlacedRows.of(FILE, true).map(key)
	var rest := PlacedRows.of(FILE, false).map(key)
	_ok(living == ["crows", "gulls", "deer"], "what lives (%s)" % [living])
	_ok(rest == ["houses", "boats"], "CONTROL: what does not (%s)" % [rest])
	var does := PlacedRows.of(FILE, true).map(func(r: Dictionary) -> String: return PlacedRows.doing(r, FILE))
	_ok(does == ["Birds on the roofs", "Birds wheeling", "grazes"], "each says what it does (%s)" % [does])
	var list := LivingRows.on(null)
	list.show_file(FILE)
	_ok(list.count() == 3 and list.visible, "an entry each")
	list.show_file({"distributions": [FILE["distributions"][0]]})
	_ok(list.count() == 0 and not list.visible, "none where nothing lives")
	list.free()
	var made := {"distributions": [{"key": "cars", "label": "Cars", "members": [{"thing": "member"}, {"thing": "street_walker"}],
		"layout": {"use": "one"}}, FILE["distributions"][4]]}
	var shipped := SetRoles.shipped_in(made, {})
	_ok(shipped.keys() == ["street_walker"] and shipped["street_walker"] == PackedStringArray(["Cars"]),
		"the everyday things it copies are the Props card's to show, a figure's stand-in none (%s)" % [shipped])
	_ok(SetRoles.shipped_in(made, {"street_walker": {"kept": "x"}}).is_empty(), "CONTROL: none where a make plays it")
	print("placed_rows_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
