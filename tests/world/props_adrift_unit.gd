extends "res://tests/unit_case.gd"

## props_adrift_unit - what a designer is told of a thing built whose parts touch nothing ([method Props.adrift]), with no tree:
##
## - a ring of beads written where its first bead goes, a radius off the vessel's axis, lies off the vessel: the copies that
##   touch nothing are told, by the part's name (control: written at the axis, its ring's middle, nothing is told);
## - a part hanging in the air by itself is told (control: the same part resting where the thing stands is not; one heaped or
##   strewn is where it is meant);
## - the language says where a ring's middle is.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=props_adrift_unit`)

const CLAY := {"clay": {"kind": "ceramic", "color": "#b5651d"}}
const DRUM := {"shape": "lathe", "name": "drum", "profile": [[0, 0], [6, 0], [6, 10], [0, 10]], "material": "clay"}

var _fails := 0


func _init() -> void:
	var off := _told([DRUM, _beads(Vector3(0.0, 5.0, 6.0))])
	_ok(off.size() == 1 and off[0].begins_with("\"bead row\": ") and off[0].contains(" of its 16 copies touch no other part"),
		"a ring written where its first bead goes lies off the vessel, and its copies adrift are told (%s)" % str(off))
	var on := _told([DRUM, _beads(Vector3(0.0, 5.0, 0.0))])
	_ok(on.is_empty(), "control: written at the vessel's axis, the ring's middle, nothing is told (%s)" % str(on))
	var ball := {"shape": "ball", "name": "knob", "size": [1, 1, 1], "material": "clay"}
	var hung := _told([DRUM, ball.merged({"at": [12, 6, 0]})])
	_ok(hung.size() == 1 and hung[0] == "\"knob\" touches no other part and stands on nothing",
		"a part hanging in the air by itself is told (%s)" % str(hung))
	_ok(_told([DRUM, ball.merged({"at": [12, 0, 0]})]).is_empty(), "control: resting where the thing stands, it is not")
	_ok(_told([DRUM, ball.merged({"at": [14, 0, 0], "copies": {"heap": {"count": 6, "radius": 2}}})]).is_empty(),
		"control: a heap beside it is where it is meant")
	_ok(Props.describe().contains("which is the ring's MIDDLE"), "the language says where a ring's middle is")
	print("props_adrift_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _beads(at: Vector3) -> Dictionary:
	return {"shape": "ball", "name": "bead row", "size": [0.5, 0.5, 0.5], "material": "clay", "at": [at.x, at.y, at.z],
		"copies": {"ring": {"count": 16, "radius": 6.0}}}


## What is told of a thing of [param parts], built.
func _told(parts: Array) -> PackedStringArray:
	var safe := Props.sanitize({"things": [{"name": "a test vessel", "parts": parts}], "materials": CLAY}, [])
	var built := Props.build((safe["things"] as Array)[0], safe["materials"], 7)
	var out := Props.adrift(built)
	(built["node"] as Node).free()
	return out


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL  " + what)
