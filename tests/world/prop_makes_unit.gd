extends "res://tests/unit_ok_case.gd"

## prop_makes_unit - what plays a role ([method PropMakes.spec]), on a ten-line fixture, with no scene:
##
## - a role with no make chosen plays its own, the shipped prop its row names;
## - a make kept in the library that fits the role plays it instead (control: a kept name the library has not got falls back to
##   the role's own);
## - a kept make lacking what the role works on - a face the scene shows something on - never plays it (control: the same make
##   plays a role that asks for no face);
## - a draft of a kept prop ([method PropMakes.drafting]) plays every key that prop plays, the words it was asked for in kept
##   (control: another prop's key plays what it did), the makes handed unchanged and the library's own untouched;
## - a role no row has plays nothing;
## - a role's needs name a part by its whole name, spaces and all (control: the legal pad without its `sheet 10` misses it).
##
## A thing's line too long to keep ends at a whole word and says so (control: one that fits is kept as it is); a city's set stands
## none of its things, another part drawing them, and a studio's stands its camera ([method SetPart.stands_it]).
##
## The library is a scratch one ([member Library.root]); the author's is never read or written.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=prop_makes_unit`)

const ROOT := "user://prop_makes_unit"
const CUP := {"name": "cup", "parts": [{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 8], [0, 8]], "material": "clay"}]}
const CLAY := {"clay": {"kind": "ceramic", "color": "#b5651d"}}


func _init() -> void:
	var was_root := Library.root
	Files.remove_tree(ROOT)
	Library.root = ROOT
	Library.discard = Files.remove_tree
	var long := "a tower of glass and brass ".repeat(60)
	var cut := ThingLibrary.line_of(long)
	_ok(cut.length() <= ThingLibrary.LINE_MOST and cut.ends_with("...") and long.begins_with(cut.trim_suffix("...") + " "),
		"a line too long ends at a whole word (%s)" % cut.right(20))
	_ok(ThingLibrary.line_of(" a round tower ") == "a round tower", "CONTROL: one that fits is kept whole")
	_ok(not SetPart.stands_it("city", "member_7") and not SetPart.stands_it("city", "creature"),
		"a city's set stands none of its things")
	_ok(SetPart.stands_it("studio", "camera"), "CONTROL: a studio's stands its camera")
	var own: Dictionary = PropMakes.own_of("mug")
	var played := PropMakes.spec("mug", {}, 1)
	_ok(not own.is_empty() and played.get("thing") == own["thing"], "a role with no make chosen plays its own, the shipped mug")
	var err := ThingLibrary.keep(CUP.duplicate(true), CLAY.duplicate(true))
	var kept := String(CUP["name"])
	var as_mug := PropMakes.spec("mug", {"kept": kept}, 1)
	_ok(err.is_empty() and not ThingLibrary.read(kept).is_empty()
		and str((as_mug.get("thing", {}) as Dictionary).get("parts")) == str(ThingLibrary.read(kept)["thing"]["parts"]),
		"a kept make that fits the role plays it" + ("" if err.is_empty() else " (%s)" % err))
	_ok(PropMakes.spec("mug", {"kept": "no such make"}, 1).get("thing") == own["thing"],
		"the control: a kept name the library has not got falls back to the role's own")
	var as_terminal := PropMakes.spec("terminal", {"kept": kept}, 1)
	_ok(not PropMakes.fits("terminal", ThingLibrary.read(kept)["thing"])
		and as_terminal.get("thing") == PropMakes.own_of("terminal")["thing"],
		"a kept make with no screen never plays the terminal: the terminal's own does (%s)"
			% str(PropMakes.missing("terminal", ThingLibrary.read(kept)["thing"])))
	_ok(PropMakes.fits("mug", ThingLibrary.read(kept)["thing"]), "the control: the same make plays a role that asks for no face")
	var tall: Dictionary = CUP.duplicate(true)
	((tall["parts"] as Array)[0] as Dictionary)["profile"] = [[0, 0], [3, 0], [3, 12], [0, 12]]
	var makes := {"mug": {"kept": kept, "asked": "a cup"}, "desk_thing": {"kept": kept}, "desk_thing_2": {"kept": "a jar"}}
	var was := makes.duplicate(true)
	var drafted := PropMakes.drafting(makes, "mug", {"name": kept, "thing": tall, "materials": CLAY})
	var told := [PropMakes.spec("mug", drafted["mug"], 1), PropMakes.spec("desk_thing", drafted["desk_thing"], 1)].map(
		func(s: Dictionary) -> bool: return str((s.get("thing", {}) as Dictionary).get("parts")) == str(tall["parts"]))
	_ok(told == [true, true] and String((drafted["mug"] as Dictionary)["asked"]) == "a cup"
		and drafted["desk_thing_2"] == makes["desk_thing_2"] and makes == was
		and str(PropMakes.spec("mug", makes["mug"], 1)) == str(as_mug),
		"a draft plays every key its prop plays, the control another's none, and nothing is kept of it (%s)" % str(told))
	_ok(PropMakes.spec("no such role", {}, 1).is_empty(), "a role no row has plays nothing")
	var asked: Array = [["mug", {"kept": kept}], ["terminal", {"kept": kept}], ["mug", {}], ["mug", {"kept": "nothing kept so"}],
		["legal_pad", {}], ["member", {}], ["member", {"shipped": "barrel"}], ["member", {"shipped": "no such thing"}],
		["desk_thing", drafted["desk_thing"]], ["no such role", {}]]
	var answers := asked.map(func(a: Array) -> bool: return PropMakes.plays(a[0], a[1]))
	_ok(answers == asked.map(func(a: Array) -> bool: return not PropMakes.spec(a[0], a[1], 1).is_empty())
		and answers.has(true) and answers.has(false), "whether a make is there is said as its spec has it (%s)" % str(answers))
	_ok(PropMakes.now_key({"shipped": "barrel"}) != PropMakes.now_key({"shipped": "crate"}),
		"two everyday things are never held as one")
	var pad: Dictionary = PropMakes.own_of("legal_pad")["thing"]
	var torn: Dictionary = pad.duplicate(true)
	torn["parts"] = (torn["parts"] as Array).filter(func(p: Dictionary) -> bool: return String(p.get("name", "")) != "sheet 10")
	_ok(PropMakes.fits("legal_pad", pad) and PropMakes.missing("legal_pad", torn) == PackedStringArray(["part sheet 10"]),
		"a role's needs name a part by its whole name, spaces and all: the legal pad's own has its sheet 10, and the control, a pad "
			+ "without it, cannot play the role (%s)" % str(PropMakes.missing("legal_pad", torn)))
	Library.root = was_root
	Library.discard = Callable()
	Files.remove_tree(ROOT)
	print("prop_makes_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
