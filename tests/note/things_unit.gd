extends "res://tests/unit_ok_case.gd"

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
##
## A thing's place on a desk (`placed`): a turn of 0 is kept (the desk lays it otherwise) and a size of 1 is its own; a place is
## two or four numbers (the controls: three, or a word, are refused). The store lays each block's maps into a document by name -
## the desk's `turns`, `places` and `sizes` under the Format block's parts, beside what the block holds, and made where it has
## none - and leaves a block whose maps it sets nothing of as it is (the control). An older block's maps are handed to each thing
## that has none of its own (the control: one that has keeps it).
##
## A thing's place in a studio (`moved`): a map of a whole facet lays each thing's block by name (the set's `places`), a value
## past its bounds held and one as made left out; an older map hands each property to a thing that sets none of it (the control:
## the camera's own height kept), a name with no block and a property of no facet's left out.
##
## Its own history: each value set is a step, put back in the store and announced - undone to what it was, redone to what it
## became - with no step of its own; a value set again soon after joins its step, and changes after a settle are steps of their
## own. A block a hand sets is one step of each property it changes; a block read, a map handed over and a value set to what it
## is are no step (the controls). A note's save that changed only what the store keeps is told from one that changed its
## words or another setting (the controls).


func _init() -> void:
	_run()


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
	_ok(t.maps_of("environment") == {"lights": {"lamp": 0.5}, "flicker": {}, "heard": {"radio": 0.25}},
		"a scene reads each thing's light and loudness by name (%s)" % str(t.maps_of("environment")))
	_placed()
	_moved()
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
	_history()
	print("things_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## A thing's place on a desk, and the maps a show reads it by name in.
func _placed() -> void:
	var t := Things.new()
	_ok(t.set_value("mug", "placed", "turn", 0.0).is_empty() and t.value("mug", "placed", "turn") == 0.0
		and t.set_value("mug", "placed", "size", 1.0).is_empty() and t.value("mug", "placed", "size") == null,
		"a turn of 0 is kept (the desk lays it otherwise), a size of 1 is its own")
	_ok(t.set_value("mug", "placed", "at", [0.1, -0.2]).is_empty()
		and t.set_value("cup", "placed", "at", [0.3, 0.1, 0.25, 0.1]).is_empty()
		and t.set_value("cup", "placed", "size", 9.0).is_empty()
			and is_equal_approx(float(t.value("cup", "placed", "size")), 2.5),
		"a place is two or four numbers, and a size is held to the desk's bounds")
	var before := t.capture()
	_ok(not t.set_value("mug", "placed", "at", [0.1, 0.2, 0.3]).is_empty()
		and not t.set_value("mug", "placed", "at", [0.1, "left"]).is_empty()
		and not t.set_value("mug", "placed", "at", 0.1).is_empty() and t.capture() == before,
		"the controls: three numbers, a word among them, or one number, are refused and change nothing")
	var doc := t.laid({"parts": {"desk_look": {"seed": 7}}, "title": "x"})
	_ok(doc["parts"]["desk_look"]
		== {"seed": 7, "turns": {"mug": 0.0}, "places": {"mug": [0.1, -0.2], "cup": [0.3, 0.1, 0.25, 0.1]},
		"sizes": {"cup": 2.5}} and doc["title"] == "x" and not doc.has("environment"),
		"laid into a document by name, beside what its block holds (%s)" % str(doc))
	_ok((t.laid({})["parts"] as Dictionary).has("desk_look"), "a block the document has none of is made")
	_ok(not doc.has("environment") and t.laid({"environment": {"level": 2.0}})["environment"] == {"level": 2.0},
		"the control: a block whose maps the store sets nothing of is left as it is")
	var old := Things.new()
	old.set_value("mug", "placed", "turn", 45.0)
	old.take_maps("parts/desk_look", {"turns": {"mug": 90.0, "pen": 10.0}, "places": {"pen": [0.0, 0.1]}, "sizes": "big"})
	_ok(old.capture() == {"mug": {"placed": {"turn": 45.0}}, "pen": {"placed": {"turn": 10.0, "at": [0.0, 0.1]}}},
		"an older block's maps handed to each thing, one entry a thing - the mug's own turn kept (the control) (%s)"
			% str(old.capture()))


## A thing's place in a studio, and the map of whole blocks a show reads it by name in.
func _moved() -> void:
	var t := Things.new()
	t.set_value("camera", "moved", "y", 4.0)
	t.set_value("camera", "moved", "x", 25000.0)
	t.set_value("camera", "moved", "scale", 1.0)
	t.set_value("lamp", "light", "strength", 0.5)
	_ok(t.facet_block("camera", "moved") == {"y": 4.0, "x": 20000.0} and t.blocks_by_name("moved") == {"camera": {"y": 4.0,
		"x": 20000.0}}, "a place past its bounds is held, a size of 1 is its own (%s)" % str(t.blocks_by_name("moved")))
	var doc := t.laid({"parts": {"set": {"makes": {"camera": {"kept": "box"}}}}})
	_ok(doc["parts"]["set"] == {"makes": {"camera": {"kept": "box"}}, "places": {"camera": {"y": 4.0, "x": 20000.0}}}
		and t.maps_of("parts/set") == {"places": {"camera": {"y": 4.0, "x": 20000.0}}},
		"each thing's whole block laid by name, beside what the set's block holds (%s)" % str(doc))
	_ok(not (Things.new().laid({"parts": {}})["parts"] as Dictionary).has("set"),
		"the control: a store placing nothing leaves the set's block as it is")
	t.take_maps("parts/set", {"places": {"camera": {"y": 9.0, "z": 2.0}, "tripod": {"turn": 20.0, "nope": 1.0}, "bag": "x"}})
	_ok(t.blocks_by_name("moved") == {"camera": {"y": 4.0, "x": 20000.0, "z": 2.0}, "tripod": {"turn": 20.0}},
		"an older map hands each property to a thing that sets none of it - the camera's own height kept (the control) (%s)"
			% str(t.blocks_by_name("moved")))


## The store's own steps, put back in it.
func _history() -> void:
	var t := Things.new()
	var said: Array = []
	t.changed.connect(func(thing: String, facet: String, property: String) -> void: said.append([thing, facet, property]))
	t.apply({"lamp": {"light": {"strength": 0.5}}})
	t.take_maps("environment", {"heard": {"radio": 0.25}})
	t.take_facet(Things.NOTE, "bookends", {"intro": 4.0})
	_ok(t.steps().is_empty(), "the controls: a block read, a map handed over and a block taken are no step")
	t.set_value("lamp", "light", "strength", 0.8)
	t.set_value("lamp", "light", "strength", 0.9)
	_ok(t.steps().size() == 1 and (t.steps()[0]["changes"] as Array).size() == 1
		and is_equal_approx(float(t.steps()[0]["changes"][0]["before"]), 0.5)
		and is_equal_approx(float(t.steps()[0]["changes"][0]["after"]), 0.9),
		"a value set is a step, and set again soon after joins it (%s)" % str(t.steps()))
	t.settle()
	t.set_value("lamp", "light", "strength", 0.9)
	_ok(t.steps().size() == 1, "the control: a value set to what it is is no step")
	t.set_value(Things.NOTE, "bookends", "intro", 7.0)
	_ok(t.steps().size() == 2 and int(t.steps()[0]["n"]) == 2, "after a settle, a change is a step of its own, newest first")
	said.clear()
	_ok(t.put_step(1, true).is_empty() and is_equal_approx(float(t.value("lamp", "light", "strength")), 0.5)
		and said == [["lamp", "light", "strength"]] and t.steps().size() == 2,
		"a step undone puts the value back in the store, announced, and is no step of its own")
	_ok(t.put_step(1, false).is_empty() and is_equal_approx(float(t.value("lamp", "light", "strength")), 0.9),
		"redone, it is what it became")
	_ok(t.put_step(2, true).is_empty() and float(t.value(Things.NOTE, "bookends", "intro")) == 4.0
		and not t.put_step(99, true).is_empty(), "the note's own facet the same, and a step not kept is said")
	t.settle()
	t.take_facet("chair", "moved", {"x": 10.0, "turn": 30.0}, true)
	var st: Dictionary = t.steps()[0]
	_ok(t.steps().size() == 3 and (st["changes"] as Array).size() == 2,
		"a block a hand sets is one step of each property it changes")
	_ok(t.put_step(int(st["n"]), true).is_empty() and t.facet_block("chair", "moved").is_empty(), "...undone whole")
	_ok(Things.place_of(st["changes"][0]) == "chair.moved.x" and Things.place_of({"thing": Things.NOTE, "facet": "look",
		"property": "noir"}) == "look.noir", "a change is said by its place")
	var head := ("---\nghost:\n  things:\n    lamp:\n      light:\n        strength: %s\n"
		+ "  look:\n    noir: %s\n    lut: %s\n---\nWords.\n")
	var a := head % ["0.5", "0.2", "warm"]
	_ok(Things.held_alone(a, head % ["0.8", "0.4", "warm"]), "a save that changed only what the store keeps is told")
	_ok(not Things.held_alone(a, head % ["0.5", "0.2", "cold"]), "the control: another setting of the block changed")
	_ok(not Things.held_alone(a, a.replace("Words.", "Other words.")), "the control: the words changed")
