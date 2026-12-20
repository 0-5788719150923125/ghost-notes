extends "res://tests/unit_ok_case.gd"

## Whole skies of cloud (src/world/cloudscape.gd): a unit of tests/world/world_units_check.gd (`-- --only=cloudscape_unit`)
##
## - Every kind of sky reads by its schema, and stands at the size it says in life.
## - Several stand at once, each at its own scale, the highest drawn first; one set aside is not drawn (the control).
## - What an episode says of its skies is made elements of, and what it may not say is said.
## - Its noise goes on without a seam and is never flat.


func _init() -> void:
	for key: String in Data.keys("cloudscapes"):
		var row := Data.read("cloudscapes", key)
		_ok(float(row["sees"]) > float(row["size"]) * 3.0 and float(row["tall"]) > 0.0, "%s is a sky" % key)
	var spec := Surroundings.sanitize({"elements": [{"kind": "cloudscape", "seed": 1, "shape": "heaps", "scale": 1.0},
		{"kind": "cloudscape", "seed": 2, "shape": "high"}, {"kind": "cloudscape", "seed": 3, "shape": "heaps", "scale": 4.0},
		{"kind": "cloudscape", "seed": 4, "off": true}]})
	var skies := Cloudscape.of(spec)
	_ok(skies.size() == 3, "three in use, the one set aside left: %d" % skies.size())
	_ok(skies[0].height > 5.0 and String(skies[0].kind["label"]) == "High ice", "the highest first")
	var sizes := skies.map(func(s: Cloudscape.Hung) -> float: return s.size)
	_ok(sizes.has(2.0) and sizes.has(8.0), "two of one kind at two scales: %s" % str(sizes))
	_ok(skies[1].seed != skies[2].seed, "each its own number")
	var said := Cloudscape.said([{"shape": "towers", "cover": 1.2}, {"shape": "high"}], 9)
	_ok(said.size() == 2 and String((said[0] as Dictionary)["kind"]) == "cloudscape" and float((said[0] as Dictionary)["cover"])
		== 1.2,
		"an episode's own are elements")
	_ok(Cloudscape.problems([{"shape": "towers"}]).is_empty(), "CONTROL: nothing wrong with those")
	for wrong: Variant in ["towers", [{"shape": "moon"}], [{"fluff": 2}], [{"scale": "big"}], [{}, {}, {}, {}, {}]]:
		_ok(Cloudscape.problems(wrong).size() == 1, "said: %s" % ", ".join(Cloudscape.problems(wrong)))
	var data := Cloudscape.slices()
	var edge := 0.0
	var apart := 0.0
	var n := Cloudscape.PX
	for y in n:
		edge += absf(data[0].get_pixel(0, y).r - data[0].get_pixel(n - 1, y).r)
		apart += absf(data[0].get_pixel(0, y).r - data[0].get_pixel(n / 2, y).r)
	_ok(edge < apart * 0.5, "no seam at its side: %.2f across it, %.2f to its middle" % [edge, apart])
	var map := Cloudscape.gathered()
	var held := 0
	for y in range(0, Cloudscape.MAP, 16):
		for x in range(0, Cloudscape.MAP, 16):
			held += int(map.get_pixel(x, y).r > 0.5)
	_ok(held > 900 and held < 3200, "clouds gather over some of it and not the rest: %d of 4096" % held)
	quit(1 if _fails > 0 else 0)
