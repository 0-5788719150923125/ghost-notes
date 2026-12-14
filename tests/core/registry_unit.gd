extends "res://tests/unit_ok_case.gd"

## registry_unit - reading a registry ([Registry]), on a tea shop's leaves:
##
## - a row's label and blurb, the key for one with none, and a type's own field where the row leaves it out;
## - told, each row is a line, its label in it where asked;
## - a word said is read back to its key in any case; one that is no row is what it is told to be otherwise (the control: said
##   right, it is its key); a list keeps its order, each once, what is no row left out.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=registry_unit`)

const LEAVES := {"green": {"label": "Green", "blurb": "Picked young."}, "black": {"label": "Black", "blurb": "Left to wither."},
	"plain": {}}


func _initialize() -> void:
	print("registry_unit")
	_ok(Registry.label(LEAVES, "green") == "Green" and Registry.label(LEAVES, "plain") == "plain"
		and Registry.blurb(LEAVES, "plain").is_empty(),
		"a row's label and blurb, its key where it has none")
	_ok(Registry.told({"green": LEAVES["green"], "black": LEAVES["black"]}) == "green: Picked young.\nblack: Left to wither.",
		"told, a line a row")
	_ok(Registry.told({"green": LEAVES["green"]}, true) == "green: Green - Picked young.", "named, with its label")
	_ok(Registry.key_in(LEAVES, " Green ") == "green" and Registry.key_in(LEAVES, "black", "green") == "black",
		"a word said is its key")
	_ok(Registry.key_in(LEAVES, "oolong", "black") == "black" and Registry.key_in(LEAVES, null).is_empty()
		and Registry.key_in(LEAVES, 4, "green") == "green",
		"one that is no row is what it is otherwise")
	_ok(Registry.keys_in(LEAVES, ["Black", "oolong", "green", "black"]) == ["black", "green"]
		and Registry.keys_in(LEAVES, "green") == ["green"]
		and Registry.keys_in(LEAVES, null).is_empty(), "a list keeps its order, each once, what is no row left out")
	quit(1 if _fails > 0 else 0)
