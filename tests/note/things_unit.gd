extends "res://tests/unit_case.gd"

## things_unit - what a note sets on its things, one entry a thing by facet ([Things], [Facets]).
##
##   a unit of tests/note/note_units_check.gd (`-- --only=things_unit`)
##
## A value set is read back by the thing's name, and by name across every thing that sets it; one set to null is as made again, as
## is one set to its default (the thing as made), and a thing that sets nothing leaves no entry. A form's field (`facet.property`)
## sets the same value. A number past its bounds is held to them. The controls: an unknown facet, an unknown property and a value
## that is no number are refused and change nothing, and a block read with them keeps only what may be. A facet's fields carry a
## property whose `when` the thing has (a flame's flicker) and leave it out for a thing that has not (a lamp). A scene reads each
## thing's light and loudness by name.

var _fails := 0


func _init() -> void:
	_run()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	var t := Things.new()
	var heard: Array = []
	t.changed.connect(func(thing: String, facet: String, property: String) -> void: heard.append([thing, facet, property]))
	_ok(t.set_value("lamp", "light", "strength", 0.65).is_empty() and is_equal_approx(float(t.value("lamp", "light", "strength")),
		0.65) and heard == [["lamp", "light", "strength"]],
			"a value set is read back by the thing's name, and the change is said")
	_ok(t.set_field("candle", "light.flicker", 0.4).is_empty() and t.values("candle", "light") == {"light.flicker": 0.4},
		"a form's field sets the same value, read back as the form shows it")
	_ok(t.by_name("light", "strength") == {"lamp": 0.65} and t.by_name("light", "flicker") == {"candle": 0.4},
		"by name across every thing that sets it")
	_ok(t.set_value("lamp", "light", "strength", 9.0).is_empty() and is_equal_approx(float(t.value("lamp", "light", "strength")),
		3.0), "a number past its bounds is held to them")
	_ok(t.set_value("lamp", "light", "strength", 1.0).is_empty() and t.value("lamp", "light", "strength") == null
		and not t.capture().has("lamp"), "a value as the thing is made (its default) is no value")
	t.set_value("lamp", "light", "strength", 3.0)
	t.set_value("candle", "light", "flicker", null)
	_ok(t.value("candle", "light", "flicker") == null and not t.capture().has("candle"),
		"unset, it is as made, and a thing that sets nothing leaves no entry")
	var before := t.capture()
	_ok(not t.set_value("lamp", "glow", "strength", 1.0).is_empty() and not t.set_value("lamp", "light", "glow", 1.0).is_empty()
		and not t.set_value("lamp", "light", "strength", "bright").is_empty()
			and not t.set_field("lamp", "strength", 1.0).is_empty()
		and t.capture() == before, "the controls: an unknown facet, property, a word for a number and a field with no facet")
	t.apply({"lamp": {"light": {"strength": 0.5, "glow": 2.0}, "glow": {"x": 1}}, "fan": "loud",
		"desk": {"light": {"strength": 1}},
		"radio": {"heard": {"loudness": 0.25}}})
	_ok(t.capture() == {"lamp": {"light": {"strength": 0.5}}, "radio": {"heard": {"loudness": 0.25}}},
		"a block read keeps only what may be (%s)" % str(t.capture()))
	_ok(t.scene_maps() == {"lights": {"lamp": 0.5}, "flicker": {}, "heard": {"radio": 0.25}},
		"a scene reads each thing's light and loudness by name (%s)" % str(t.scene_maps()))
	var lamp := Facets.fields("light", {"key": "lamp"})
	var candle := Facets.fields("light", {"key": "candle", "burns": true})
	_ok(candle.has("light.strength") and candle.has("light.flicker") and not (candle["light.flicker"] as Dictionary).has("when"),
		"a flame's light has its flicker")
	_ok(lamp.has("light.strength") and not lamp.has("light.flicker"), "the control: a lamp's has none")
	_ok(Facets.properties("nothing").is_empty() and not Facets.wrong("nothing", "x", 1).is_empty(), "no such facet")
	# the note's own facets: kept on its own entry, announced as they change, never written in things:
	var n := Things.new()
	var said: Array = []
	n.changed.connect(func(thing: String, facet: String, property: String) -> void: said.append([thing, facet, property]))
	n.take_facet(Things.NOTE, "bookends", {"intro": 9.0, "outro": 6.0, "dial": 3})
	_ok(n.facet_block(Things.NOTE, "bookends") == {"intro": 9.0}, "a note's facet keeps only what differs and what it has")
	_ok(said == [[Things.NOTE, "bookends", "intro"]], "only the property that changed is announced (%s)" % [said])
	said.clear()
	n.take_facet(Things.NOTE, "bookends", {"intro": 9.0})
	_ok(said.is_empty(), "control: the same block again announces nothing")
	n.apply({"taper_1": {"light": {"strength": 0.5}}})
	_ok(n.facet_block(Things.NOTE, "bookends") == {"intro": 9.0} and not n.capture().has(Things.NOTE),
		"things: applied keeps the note's own entry, and is written without it")
	_ok(float(n.value_or_made(Things.NOTE, "bookends", "outro")) == 6.0, "a property not set is as made")
	print("things_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
