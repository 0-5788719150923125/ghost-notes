extends "res://tests/unit_ok_case.gd"

## figure_library_unit - the 3D figures kept in the library ([FigureLibrary]), in a library of the test's own, and a character's
## figure made from the plain body fitted to its build ([FigureFit]).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=figure_library_unit`)
##
## - A CHARACTER'S FIGURE IS THE PLAIN BODY AT ITS BUILD: a bigger head grows its face with it - a tint's place from the head's
##   joint, the eyes, a shape's move - by as much as the head (CONTROL: at no build it is the plain body as written).
## - A FIGURE IS KEPT BY VERSION: kept, found by name and its spec read back; a hand's changes one after another are one version,
##   a designer's each a version of its own; an older one used again (CONTROL: before it is kept, it is none).
## - AN UNKNOWN NAME IS SAID: a joint the class has none of, a piece following a joint there is none of, are each refused.

const HOME := "user://figure_library_unit"


func _init() -> void:
	var keep_root := Library.root
	var keep_aside := KeptVersions.root_aside
	var keep_discard := Library.discard
	Files.remove_tree(HOME)
	Library.root = HOME.path_join("library")
	KeptVersions.root_aside = HOME
	Library.discard = func(p: String) -> String: return Files.remove_tree(p)

	var plain := FigureLibrary.plain()
	var eye := float((plain["measured"] as Dictionary)["eye"])
	var big := FigureLibrary.made_for("Big Head", {"girth": (plain["measured"] as Dictionary)["girth"], "eye": eye * 1.3})
	var k := float((big["fitted"] as Dictionary)["head"])
	var h0 := FigureBody.v3((plain["joints"] as Dictionary)["head"])
	var h1 := FigureBody.v3((big["joints"] as Dictionary)["head"])
	var t0 := FigureBody.v3((_head(plain)["tints"] as Array)[0]["at"])
	var t1 := FigureBody.v3((_head(big)["tints"] as Array)[0]["at"])
	var r0 := float(((plain["face"] as Dictionary)["eyes"] as Dictionary)["r"])
	var r1 := float(((big["face"] as Dictionary)["eyes"] as Dictionary)["r"])
	var m0 := FigureBody.v3((((plain["face"] as Dictionary)["shapes"] as Dictionary)["mouthSmile"]["moves"] as Array)[0]["move"])
	var m1 := FigureBody.v3((((big["face"] as Dictionary)["shapes"] as Dictionary)["mouthSmile"]["moves"] as Array)[0]["move"])
	_ok(k > 1.2 and absf(t1.distance_to(h1) / t0.distance_to(h0) - k) < 0.01 and absf(r1 / r0 - k) < 0.01
		and absf(m1.length() / m0.length() - k) < 0.01,
		"a bigger head grows its face with it (head %.2f: tint %.2f, eyes %.2f, smile %.2f)"
		% [k, t1.distance_to(h1) / t0.distance_to(h0), r1 / r0, m1.length() / m0.length()])
	var as_written := FigureLibrary.made_for("Plain", {})
	_ok(FigureBody.v3((_head(as_written)["tints"] as Array)[0]["at"]).is_equal_approx(t0),
		"CONTROL: at no build it is the plain body as written")

	_ok(FigureLibrary.spec_of("Big Head").is_empty() and not bool(FigureLibrary.of_character("Big Head", {})[1]),
		"CONTROL: before it is kept, it is none")
	_ok(FigureLibrary.keep("Big Head", big).is_empty() and FigureLibrary.names().has("Big Head")
		and (FigureLibrary.spec_of("Big Head")["joints"] as Dictionary).size() == (big["joints"] as Dictionary).size(),
		"kept, found by name and its spec read back")
	var moved := big.duplicate(true)
	(moved["joints"] as Dictionary)["head"] = [0, 152, 0]
	FigureLibrary.keep("Big Head", moved)
	_ok(FigureLibrary.versions_of("Big Head").size() == 1, "a hand's changes one after another are one version (%d)"
		% FigureLibrary.versions_of("Big Head").size())
	var designed := big.duplicate(true)
	designed["ink"] = "#101010"
	_ok(FigureLibrary.keep("Big Head", designed, "a darker ink", "designer").is_empty()
		and FigureLibrary.versions_of("Big Head").size() == 2 and FigureLibrary.used_of("Big Head") == 1,
		"a designer's is a version of its own, used from then")
	var back := FigureLibrary.use("Big Head", 0)
	_ok(not back.is_empty() and FigureLibrary.used_of("Big Head") == 0
		and String(FigureLibrary.spec_of("Big Head").get("ink", "")) != "#101010",
		"an older version used again")
	_ok(bool(FigureLibrary.of_character("Big Head", {})[1]), "kept, a character's figure is its kept one")

	var bad := big.duplicate(true)
	(bad["joints"] as Dictionary)["tail_1"] = [0, 90, -10]
	(bad["pieces"] as Array).append({"name": "fin", "bones": ["fin"], "strokes": []})
	var said := FigureLibrary.checked(bad)
	_ok(said.size() == 2 and not FigureLibrary.keep("Bad", bad).is_empty(), "a joint and a bone there are none of are refused: %s"
		% str(said))

	Library.root = keep_root
	KeptVersions.root_aside = keep_aside
	Library.discard = keep_discard
	Files.remove_tree(HOME)
	quit(1 if _fails > 0 else 0)


func _head(spec: Dictionary) -> Dictionary:
	for p: Variant in (spec["pieces"] as Array):
		if String((p as Dictionary).get("fit", "")) == "head":
			return p
	return {}
