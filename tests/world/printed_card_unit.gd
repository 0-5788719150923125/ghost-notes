extends "res://tests/unit_ok_case.gd"

## printed_card_unit - a small card as it is printed ([PrintedCard]), in a seed packet: wide stock, a deep band for its name, its
## `plain` frame the bare one and its `notes` the written one - a row of its own, and none of a deck's.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=printed_card_unit`)
##
## Its picture's window keeps the packet's bands and gives up its share to the facts; an ornament narrows it; a bare packet's
## picture is the whole of it, its type in the row's bands and its clear window off them; a written one's lines are the words it
## was given. Controls: the same packet as a deck's card is measured otherwise, and what makes one bare or written there does not
## here.

func _init() -> void:
	var row: Dictionary = PrintedCard.row_of("card").duplicate(true)
	row.merge({"label": "Seed packet", "blurb": "A picture over a deep name band.", "px": 400, "border": 0.1,
		"bands": [0.0, 0.25],
		"details": 0.6, "bare": ["plain"], "written": ["notes"], "stock": "#d9c7a0", "reversed": "Sow this way up"}, true)
	(row["over"] as Dictionary)["name"] = [0.7, 0.9]
	(row["type"] as Dictionary)["caps"] = ["deco"]
	_ok(Schema.problems(row, PrintedCard.SCHEMA, "packet").is_empty(), "a packet's row is one of the kind")
	var size := Vector2(0.08, 0.1)
	var made := func(frame := {}, look := {}) -> PrintedCard:
		return PrintedCard.new(row, look.merged({"frame": frame}), size)
	var packet: PrintedCard = made.call()
	_ok(packet.px == Vector2i(400, 500), "its face is its own shape (%s)" % packet.px)
	_ok(PrintedCard.new(row, {}, Vector2(0.1, 0.08)).px == Vector2i(500, 400), "held sideways, its short side is as sharp")
	var win := packet.window()
	_ok(win.is_equal_approx(Rect2(40.0, 40.0, 320.0, 295.0)), "its picture keeps the border and the deep band (%s)" % win)
	_ok(is_equal_approx(packet.front_window(true).size.y, win.size.y * 0.6),
		"with its facts on the front, the picture keeps its share")
	var deck := PrintedCard.new(PrintedCard.row_of("card"), {}, size)
	_ok(not deck.window().is_equal_approx(win), "control: a deck's card of that size keeps other room")
	_ok((made.call({"ornament": "beads"}) as PrintedCard).window().position.x > win.position.x, "an ornament narrows it")
	var bare: PrintedCard = made.call({"style": "plain"})
	var whole := Rect2(0.0, 0.0, 400.0, 500.0)
	_ok(bare.bare and bare.window() == whole, "a bare one's picture is the whole packet")
	_ok(not (made.call({"style": "borderless"}) as PrintedCard).bare, "control: what is bare in a deck is not here")
	var name: Rect2 = bare.type_boxes()["name"]
	_ok(is_equal_approx(name.position.y, 350.0) and bare.clear_window(false, false, true).end.y < name.position.y,
		"its name is set in the row's band, its clear picture above it")
	_ok(bare.clear_window(false, false, false).is_equal_approx(whole), "control: with no name, all of it is clear")
	var notes: PrintedCard = made.call({"style": "notes"})
	var lines := PackedStringArray(["Sow after the last frost.",
		"Thin to a hand apart, and water at the root and never on the leaf."])
	var laid := notes.written_layout("Larkspur", lines, Fonts.face("roman"))
	var said := " ".join(PackedStringArray((laid["rows"] as Array).map(func(r: Dictionary) -> String: return String(r["text"]))))
	_ok(notes.written and said == " ".join(lines), "a written one's lines are the words it was given (%s)" % said)
	_ok(packet.titled("Larkspur") == "Larkspur" and (made.call({}, {"title_face": "deco"}) as PrintedCard).titled("Larkspur")
		== "LARKSPUR", "a name is in capitals only in the row's faces for them")
	_ok(packet.color_of("stock").is_equal_approx(Color("#d9c7a0")) and (made.call({"stock": "#102030"}) as PrintedCard)
		.color_of("stock").is_equal_approx(Color("#102030")), "its stock is the row's until its look names one")
	var over := packet.said({"name": "Larkspur", "reversed": true, "booklet": {"upright": "Blue.", "reversed": "Bluer."}})
	_ok(over["over"] == "Bluer." and over["reversed"] == "Sow this way up" and packet.said({"name": "L"})["reversed"] == "",
		"what is printed of one that lies upside down is the row's")
	_ok(packet.stand_in(7) == packet.stand_in(7) and packet.stand_in(7) != packet.stand_in(8), "a stand-in is its number's")
	print("printed_card_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	quit(1 if _fails > 0 else 0)
