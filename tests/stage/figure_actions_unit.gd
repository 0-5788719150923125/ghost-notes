extends "res://tests/unit_ok_case.gd"

## figure_actions_unit - the poses and actions kept for every figure of a class ([FigurePoses], [FigureActions]), in a library
## of the test's own ([member Library.root]).
##
##   a unit of tests/stage/stage_units_check.gd (`-- --only=figure_actions_unit`)
##
## - EVERY SHIPPED ACTION IS WHOLE: its keys name only poses, hand shapes, faces and joints there are (data/figures/actions.json).
## - A POSE MADE ON ONE FIGURE IS KEPT AND FOUND BY NAME: turns written as degrees, the hips' move written for a body 165 cm tall;
##   [method FigureBody.row] finds it where no shipped pose has its name, and an action's key may name it.
## - A SHIPPED NAME IS NEVER TAKEN: keeping a pose or an action under one is refused (CONTROL: under a new name it is kept).
## - AN UNKNOWN NAME IS AN ERROR: an action naming a pose, a hand's shape, a face or a joint there is none of is refused, each
##   named.

const HOME := "user://figure_actions_unit"


func _init() -> void:
	var keep_root := Library.root
	var keep_discard := Library.discard
	Files.remove_tree(HOME)
	Library.root = HOME.path_join("library")
	Library.discard = func(p: String) -> String: return Files.remove_tree(p)

	var whole := true
	var faults: Array = []
	for n: Variant in FigureActions.SHIPPED:
		var f := FigureActions.checked(FigureActions.SHIPPED[n])
		whole = whole and f.is_empty()
		faults.append_array(f)
	_ok(whole and FigureActions.SHIPPED.size() >= 6, "every shipped action is whole (%d): %s"
		% [FigureActions.SHIPPED.size(), str(faults)])

	var turns := {"upper_arm_l": Quaternion.from_euler(Vector3(deg_to_rad(-60), 0, deg_to_rad(10))),
		"head": Quaternion(Vector3.UP, 0.0001)}
	var row := FigurePoses.row_from(turns, {"l": "fist"}, Vector3(0, -33, 0), 330.0)
	_ok((row["turn"] as Dictionary).has("upper_arm_l") and not (row["turn"] as Dictionary).has("head")
		and absf(float((row["root"] as Array)[1]) + 16.5) < 0.01,
			"a figure's turns as a pose: degrees, the slightest left out, its move at 165 cm")
	_ok(FigurePoses.keep("Arm Up", row).is_empty(), "a pose made on one figure is kept")
	var back := FigureBody.row("Arm Up")
	_ok(back.has("turn") and String((back["hands"] as Dictionary)["l"]) == "fist" and FigureBody.has_pose("arm up"),
		"FigureBody finds it by its name, in any case")
	var rest := FigureBody.rest_of({"hips": [0, 90, 0], "chest": [0, 105, 0], "upper_arm_l": [17, 137, 0],
		"forearm_l": [19, 110, -1],
		"hand_l": [20, 85, 0], "thigh_l": [9, 88, 0], "shin_l": [10, 48, 0], "foot_l": [10, 8, 0]})
	var turned := FigureBody.pose("Arm Up", "l", rest)
	_ok((turned["upper_arm_l"] as Quaternion).get_angle() > 0.5, "its turns pose a figure as a shipped pose's do")
	_ok(not FigurePoses.keep("point", row).is_empty(), "a shipped pose's name is refused")

	var action := {"keys": [{"t": 0.0, "pose": "stand"}, {"t": 0.6, "pose": "Arm Up", "face": "grin"}]}
	_ok(FigureActions.keep("Raise", action).is_empty() and FigureActions.names().has("Raise"),
		"an action naming a kept pose is kept")
	_ok(not FigureActions.keep("wave", action).is_empty(), "a shipped action's name is refused")
	var bad := {"keys": [{"t": 0.0, "pose": "stand"}, {"t": 0.5, "pose": "nowhere", "hands": {"l": "paw"}, "face": "glee",
		"turn": {"tail": [0, 10, 0]}}]}
	var said := FigureActions.checked(bad)
	_ok(said.size() == 4 and not FigureActions.keep("Bad", bad).is_empty(),
		"an action naming what there is none of is refused: %s" % str(said))
	_ok(FigureActions.forget("Raise").is_empty() and not FigureActions.names().has("Raise"), "a kept action is taken away")

	Library.root = keep_root
	Library.discard = keep_discard
	Files.remove_tree(HOME)
	quit(1 if _fails > 0 else 0)
