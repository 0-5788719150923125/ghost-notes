extends "res://tests/unit_case.gd"

## flame_size_unit - how tall a flame burns, where it stands on a thing made larger, and what stands close under it ([Props],
## [PropMakes], [Flame]), with no tree:
##
## - a part's `flame` is how tall its flame burns, in centimeters: built, it is told in candle flames (control: a part that says
##   none burns a candle's), and the language tells an agent of it;
## - a thing made larger carries its wicks: a flame placed through its node stands on its wick (control: the wick scaled again
##   stands off it);
## - a taller flame is drawn taller, its light standing higher, reaching farther and brighter (control: a candle's);
## - a part close under a flame throws no shadow from it - a cord round a torch's burning head - while what rises beside the flame
##   and what lies low under it do (controls: a cage past the flame, the foot).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=flame_size_unit`)

const MATS := {"iron": {"kind": "metal", "color": "#2a2826"}, "wrap": {"kind": "fabric", "color": "#3a3026"}}
const TORCH := [
	{"shape": "lathe", "name": "foot", "material": "iron", "profile": [[0, 0], [7, 0], [7, 1.5], [0, 1.5]]},
	{"shape": "lathe", "name": "head", "material": "wrap", "at": [0, 19, 0], "profile": [[0, 0], [2, 0], [2, 8], [0, 8]],
		"wick": true, "flame": 15},
	{"shape": "ring", "name": "cord", "material": "wrap", "at": [0, 25, 0], "radius": 2.0, "thickness": 0.3},
	{"shape": "tube", "name": "cage", "material": "iron", "path": [[3.5, 1.5, 0], [3.5, 45, 0]], "radius": 0.2}]

var _fails := 0


func _init() -> void:
	var torch := _built(TORCH)
	var candle := _built([{"shape": "lathe", "material": "wrap", "profile": [[0, 0], [1, 0], [1, 10], [0, 10]], "wick": true}])
	_ok((torch["flames"] as Array).size() == 1 and is_equal_approx(float(torch["flames"][0]), 5.0)
		and is_equal_approx(float(candle["flames"][0]), 1.0),
		"a part's `flame` of 15 cm burns five candle flames tall (control: one that says none, a candle's): %s, %s"
			% [str(torch["flames"]), str(candle["flames"])])
	_ok(Props.describe().contains("`flame`: how tall it burns"), "the language tells an agent how tall a flame may burn")
	# made larger
	var wick: Vector3 = candle["wicks"][0]
	var big := PropMakes.fitted(candle, 2.0, [])
	var node: Node3D = big["node"]
	var stands: Vector3 = node.transform * (big["wicks"][0] as Vector3)
	_ok(stands.is_equal_approx(wick * 2.0),
		"a thing made twice as large carries its wick: a flame placed through its node stands on it (%s of %s)"
			% [stands, wick * 2.0])
	_ok(not (node.transform * (wick * 2.0)).is_equal_approx(wick * 2.0), "control: the wick scaled again stands off it")
	# drawn and lit by its size
	var small: Array = Flame.nodes(Vector3.ZERO, Flame.LAYER, true)
	var tall: Array = Flame.nodes(Vector3.ZERO, Flame.LAYER, true, 5.0)
	var l1 := Flame.light((small[1] as Node3D).position, Flame.LAYER)
	var l5 := Flame.light((tall[1] as Node3D).position, Flame.LAYER, 5.0)
	_ok((tall[1] as Node3D).position.y > 4.0 * (small[1] as Node3D).position.y and l5.position.y > 4.0 * l1.position.y
		and l5.omni_range > l1.omni_range and Flame.bright_of(5.0) > Flame.bright_of(1.0),
		"a flame five times as tall is drawn so, its light higher, farther and brighter (control: a candle's)")
	_ok((l5.shadow_caster_mask & Flame.UNDER) == 0 and (l5.light_cull_mask & Flame.UNDER) != 0,
		"a flame's light lights what stands close under it and takes no shadow from it")
	for n: Variant in small + tall + [l1, l5]:
		(n as Node).free()
	# close under the flame
	var under := {}
	for sd: Variant in torch["solids"]:
		var nm := String(((sd["part"] as Dictionary).get("work", {}) as Dictionary).get("name", "head"))
		var mesh: MeshInstance3D = (sd["meshes"] as Array)[0]
		under[nm] = Flame.under(mesh, torch["wicks"], torch["flames"])
	_ok(under.get("cord") == true, "a cord round a torch's burning head stands close under its flame (%s)" % str(under))
	_ok(under.get("cage") == false and under.get("foot") == false,
		"controls: a cage rising past the flame and the foot throw their shadows (%s)" % str(under))
	for b: Variant in [torch, candle]:
		((b as Dictionary)["node"] as Node).free()
	print("flame_size_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _built(parts: Array) -> Dictionary:
	var safe := Props.sanitize({"things": [{"name": "a test light", "parts": parts}], "materials": MATS}, [])
	return Props.build((safe["things"] as Array)[0], safe["materials"], 7)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL  " + what)
