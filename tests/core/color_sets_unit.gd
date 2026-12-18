extends "res://tests/unit_ok_case.gd"

## Sets of colors (src/core/color_sets.gd, data/palettes/): a unit of tests/core/core_units_check.gd (`-- --only=color_sets_unit`)
##
## - a color is drawn as often as its share says, and strays no farther than its set (control: a set that strays none gives its
##   colors exactly).
## - the sets in force: the palette's, the file's over it, the author's over both.
## - a set's part is matched to a material by its words, the longest first, a plural the same; no part takes a stranger.
## - every palette kept reads, each of its sets with colors and as many shares; a block that does not read is said.


func _init() -> void:
	_drawn()
	_in_force()
	_parts()
	_kept()
	print("color_sets_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _drawn() -> void:
	var exact := ColorSets.made({"colors": ["#ff0000", "#00ff00"], "shares": [3, 1], "vary": 0.0})
	var red := 0
	var other := 0
	for i in 1000:
		var c := exact.drawn((i + 0.5) / 1000.0, 0.1, 0.9, 0.3)
		red += 1 if c.is_equal_approx(Color.RED) else 0
		other += 1 if not c.is_equal_approx(Color.RED) and not c.is_equal_approx(Color("#00ff00")) else 0
	_ok(red == 750 and other == 0, "three of four as their shares say, each exactly (%d, %d strays)" % [red, other])
	var loose := ColorSets.made({"colors": ["#a08060"], "vary": 0.1})
	var far := 0.0
	var least := 1.0
	var most := 0.0
	for i in 200:
		var c := loose.drawn(0.5, fposmod(i * 0.618, 1.0), fposmod(i * 0.414, 1.0), fposmod(i * 0.732, 1.0))
		far = maxf(far, absf(c.ok_hsl_l - Color("#a08060").ok_hsl_l))
		least = minf(least, c.ok_hsl_l)
		most = maxf(most, c.ok_hsl_l)
	_ok(far > 0.02 and far < 0.12 and most - least > 0.08, "one that strays gives each its own, near its color (%.3f off)" % far)
	_ok(ColorSets.made({"colors": []}) == null and ColorSets.made(null) == null, "no colors, no set")


func _in_force() -> void:
	var key := "limestone_and_thatch"
	var block := {"palette": key, "sets": {"thatch": {"colors": ["#111111"], "vary": 0.0}, "flags": {"colors": ["#222222"]}}}
	var sets := ColorSets.of(block, {"flags": {"colors": ["#333333"], "vary": 0.0}})
	_ok(sets.has("walls") and (sets["thatch"] as ColorSets.ColorSet).colors[0].is_equal_approx(Color("#111111")),
		"the palette's sets, the file's over them")
	_ok((sets["flags"] as ColorSets.ColorSet).colors[0].is_equal_approx(Color("#333333")), "the author's over both")
	_ok(ColorSets.of(null).is_empty(), "nothing named, none")


func _parts() -> void:
	var asked := {"wall": "a", "wing wall": "b", "roof": "c", "leaf": "d"}
	_ok(ColorSets.part_for("walls", asked) == "wall" and ColorSets.part_for("stone wall", asked) == "wall"
		and ColorSets.part_for("Wing walls", asked) == "wing wall" and ColorSets.part_for("leaves", asked) == "leaf",
		"a part by its words, the longest first, a plural the same")
	_ok(ColorSets.part_for("wallpaper", asked).is_empty() and ColorSets.part_for("door", asked).is_empty(), "never a stranger's")


func _kept() -> void:
	var wrong := PackedStringArray()
	for key: String in ColorSets.files():
		wrong.append_array(ColorSets.problems({"palette": key, "sets": Data.read("palettes", key)["sets"]}, key))
	_ok(ColorSets.files().size() >= 6 and wrong.is_empty(), "every palette reads (%s)" % ", ".join(wrong))
	_ok(not ColorSets.problems({"palette": "no such"}).is_empty()
		and not ColorSets.problems({"sets": {"a": {"colors": ["#fff"], "shares": [1, 2]}}}).is_empty(),
			"one that does not is said")
