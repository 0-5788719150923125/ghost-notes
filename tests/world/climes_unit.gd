extends "res://tests/unit_ok_case.gd"

## Stretches of a world with their own hour and weather ([Climes]): a unit of tests/world/world_units_check.gd
## (`-- --only=climes_unit`)
##
## - A clime is whole at its middle, easing at its ends, and nothing past them (control: a world that says none has none).
## - On a ribbon the volume says of a place in the world what the band there has - night in the stretch, day a loop off.
## - A clime's clouds are its own: the sky's others stay where they were, and what falls from its own is snow.

const BAND := {"width": 440.0, "ahead": [{"length": 2900.0, "bend": 350.0, "aside": 560.0},
	{"length": 3600.0, "bend": 345.0, "aside": 620.0}], "behind": [{"length": 2600.0, "bend": 200.0, "aside": 520.0}]}
const WORLD := {"climes": [{"at": [0.0, 4500.0], "long": 2400.0, "ease": 600.0, "night": 0.9, "snow": 0.8, "clouds": 2.0,
	"falls": 1.0}]}


func _init() -> void:
	var list := Climes.of(WORLD)
	_ok(list.size() == 1 and Climes.of({}).is_empty() and Climes.volume([] as Array[Climes.Clime], null).is_empty(),
		"a world has the climes it says (control: none where it says none)")
	var mid := Climes.at(list, Vector2(0, 45.0), true)
	var end := Climes.at(list, Vector2(0, 55.0), true)
	_ok(is_equal_approx(mid.night, 0.9) and end.night > 0.0 and end.night < 0.9
		and Climes.at(list, Vector2(0, 60.0), true).night == 0.0, "whole in its middle, easing out, gone past its end")
	var ribbon := Ribbon.of(BAND)
	var v := Climes.volume(list, ribbon)
	_ok(_read(v, ribbon.frame(4500.0).origin).r > 0.8 and _read(v, ribbon.point(Vector3(1.8, 0.3, 45.0))).g > 0.7
		and _read(v, ribbon.frame(1200.0).origin).r < 0.02 and _read(v, ribbon.frame(0.0).origin).r < 0.02,
		"the volume says what the band has: night there, day a loop off")
	var level := Climes.volume(Climes.of({"climes": [{"at": [300.0, 0.0], "long": 400.0, "ease": 50.0, "snow": 1.0}]}), null)
	_ok(_read(level, Vector3(3.0, 0.4, 0.0)).g > 0.95 and _read(level, Vector3(0.0, 0.4, 0.0)).g < 0.02,
		"on level ground it is round")
	var later := Climes.volume(Climes.of({"climes": [{"at": [0.0, 0.0], "long": 400.0, "ease": 50.0, "snow": 0.5,
		"after": 0.7}]}), null)
	var c := _read(later, Vector3(0.0, 0.4, 0.0))
	_ok(c.g < 0.01 and absf(c.b - 0.5) < 0.01 and absf(c.a - 0.7) < 0.01,
		"snow that comes later says from when, and is not there before")
	var values := {"count": 12, "size": 45.0, "height": 45.0}
	var plain := CumulusBand.places(5, values, ribbon, null)
	var more := CumulusBand.places(5, values, ribbon, null, list)
	var own := more.slice(plain.size())
	_ok(own.size() > 10 and own.all(func(p: CumulusBand.Place) -> bool: return absf(p.at.z - 45.0) <= 12.0)
		and own.any(func(p: CumulusBand.Place) -> bool: return p.falls and p.snow)
		and range(plain.size()).all(func(i: int) -> bool: return plain[i].at == more[i].at),
		"%d clouds of its own, snowing, the others where they were" % own.size())
	var lows := own.filter(func(p: CumulusBand.Place) -> bool: return p.snow)
	var highs := own.filter(func(p: CumulusBand.Place) -> bool: return not p.falls)
	var up := func(of: Array) -> float: return of.reduce(func(a: float, p: CumulusBand.Place) -> float: return a + p.at.y, 0.0) / of.size()
	_ok(float(up.call(lows)) < float(up.call(highs)) * 0.8, "those that snow hang lower (%.2f m to %.2f)"
		% [up.call(lows), up.call(highs)])
	var stood := Climes.Stood.new()
	stood.list = list
	var alone := CumulusPart.brought(stood, {}, 5)
	var only := CumulusBand.places(5, alone, ribbon, null, list)
	_ok(not only.is_empty() and only.size() == own.size() and only.any(func(p: CumulusBand.Place) -> bool: return p.snow),
		"with no clouds on the card a snowing stretch brings its own, and no others (%d)" % only.size())
	_ok(CumulusPart.brought(Climes.Stood.new(), {}, 5).is_empty(), "the control: a world that says nothing brings none")
	quit(1 if _fails > 0 else 0)


func _read(v: Dictionary, p: Vector3) -> Color:
	var slices: Array[Image] = v["slices"]
	var first := slices[0]
	var n := Vector3(first.get_width(), first.get_height(), slices.size())
	var at := Vector3i(((p - (v["from"] as Vector3)) / (v["size"] as Vector3) * n).floor())
	if at.x < 0 or at.y < 0 or at.z < 0 or at.x >= int(n.x) or at.y >= int(n.y) or at.z >= int(n.z):
		return Color.BLACK
	return slices[at.z].get_pixel(at.x, at.y)
