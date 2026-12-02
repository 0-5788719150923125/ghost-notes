extends "res://tests/unit_case.gd"

## prop_makes_unit - what plays a role ([method PropMakes.spec]), on a ten-line fixture, with no scene:
##
## - a role with no make chosen plays its own, the shipped prop its row names;
## - a make kept in the library that fits the role plays it instead (control: a kept name the library has not got falls back to
##   the role's own);
## - a kept make lacking what the role works on - a face the scene shows something on - never plays it (control: the same make
##   plays a role that asks for no face);
## - a role no row has plays nothing;
## - a role's needs name a part by its whole name, spaces and all (control: the legal pad without its `sheet 10` misses it).
##
## The library is a scratch one ([member Library.root]); the author's is never read or written.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=prop_makes_unit`)

const ROOT := "user://prop_makes_unit"
const CUP := {"name": "cup", "parts": [{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 8], [0, 8]], "material": "clay"}]}
const CLAY := {"clay": {"kind": "ceramic", "color": "#b5651d"}}

var _fails := 0


func _init() -> void:
	var was_root := Library.root
	_clean(ProjectSettings.globalize_path(ROOT))
	Library.root = ROOT
	Library.discard = func(path: String) -> int: return DirAccess.remove_absolute(path)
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
	_ok(PropMakes.spec("no such role", {}, 1).is_empty(), "a role no row has plays nothing")
	var pad: Dictionary = PropMakes.own_of("legal_pad")["thing"]
	var torn: Dictionary = pad.duplicate(true)
	torn["parts"] = (torn["parts"] as Array).filter(func(p: Dictionary) -> bool: return String(p.get("name", "")) != "sheet 10")
	_ok(PropMakes.fits("legal_pad", pad) and PropMakes.missing("legal_pad", torn) == PackedStringArray(["part sheet 10"]),
		"a role's needs name a part by its whole name, spaces and all: the legal pad's own has its sheet 10, and the control, a pad "
			+ "without it, cannot play the role (%s)" % str(PropMakes.missing("legal_pad", torn)))
	Library.root = was_root
	Library.discard = Callable()
	_clean(ProjectSettings.globalize_path(ROOT))
	print("prop_makes_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _clean(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		_clean(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)
