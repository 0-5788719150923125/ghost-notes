extends "res://tests/check_case.gd"

## figure_viewer_check - the 3D figure's view ([FigureViewer]) built out of the tree, holding a small figure of the plain body's
## joints (data/figures/plain.json), its keeps in a library of the test's own.
##
## - A POSE CHOSEN IS STOOD IN: pointing turns the arm and closes the hand as the pose says.
## - A HAND DRAGGED IS REACHED FOR: its wrist where it was taken; MIRRORED, the other wrist is there across the middle (CONTROL:
##   without Mirror the other arm is left as it was). Undo steps back to before the drag.
## - A JOINT DRAGGED TURNS THE ONE ABOVE IT: the head's tip taken forward turns the head.
## - A FACE IS WORN AND ITS SLIDERS FOLLOW: wearing a grin sets the grin's shapes on the figure.
## - AN ACTION IS PLAYED AS TAKES: a take is made for it; Another take is another (CONTROL: the same seed is the same take).
## - A KEY IS MADE FROM THE POSE BY HAND: Key here adds a key holding the pose shown, and the action keeps the pose written in it.
## - KEPT: the pose, the action and the figure are each kept in the library, the figure as a version of itself.
## - WHAT IT WEARS IS A PROP OF THE LIBRARY: a thing written on it is kept as a prop under its own name (its wearer's taken off)
##   and worn by name; written again changed, a new version of that prop, used (CONTROL: written as it was, none added, that one
##   used).
## - ON THE DEX ([FigureShelf]): each on its own shelf, and Remove takes one away (CONTROL: a shipped action is not listed).
##
##     godot --headless --path . --script tests/world/figure_viewer_check.gd

const HOME := "user://figure_viewer_check"


func _init() -> void:
	var keep_root := Library.root
	var keep_aside := KeptVersions.root_aside
	var keep_discard := Library.discard
	Files.remove_tree(HOME)
	Library.root = HOME.path_join("library")
	KeptVersions.root_aside = HOME
	Library.discard = func(p: String) -> String: return Files.remove_tree(p)

	var plain := FigureLibrary.plain()
	var spec := {"name": "Small", "joints": plain["joints"], "face": plain["face"], "cut": false, "pieces": [
		{"name": "torso", "color": "#c0a080", "bones": ["hips", "spine", "chest"], "strokes": [{"points": [[0, 100, 0, 9],
			[0, 128, 0, 9]]}]}]}
	var v := FigureViewer.new()
	v.open_built("Small", spec, false, FigureBuild.build(spec, ""))
	var rest: Dictionary = v.state()["fig"]["rest"]

	v.use_pose("point")
	var turns: Dictionary = v.state()["turns"]
	_ok(turns.has("upper_arm_l") and String((v.state()["hands"] as Dictionary)["hand_l"]) == "point",
		"pointing turns the arm and shapes the hand as the pose says")

	var f0 := FigureBody.frames(rest, v.state()["turns"])
	var shoulder: Vector3 = (f0["upper_arm_l"] as Transform3D).origin
	var to := shoulder + Vector3(12, -18, 28)
	var right_before: Quaternion = (v.state()["turns"] as Dictionary).get("upper_arm_r", Quaternion.IDENTITY)
	v.drag_joint("hand_l", to)
	var f1 := FigureBody.frames(rest, v.state()["turns"])
	_ok((f1["hand_l"] as Transform3D).origin.distance_to(to) < 0.05, "a hand dragged is reached for")
	_ok(((v.state()["turns"] as Dictionary).get("upper_arm_r", Quaternion.IDENTITY) as Quaternion).is_equal_approx(right_before),
		"CONTROL: without Mirror the other arm is left as it was")
	v.undo()
	var f2 := FigureBody.frames(rest, v.state()["turns"])
	_ok((f2["hand_l"] as Transform3D).origin.distance_to((f0["hand_l"] as Transform3D).origin) < 0.01,
		"Undo steps back to before the drag")
	v.use_pose("stand")
	v._mirror.button_pressed = true
	var fs := FigureBody.frames(rest, v.state()["turns"])
	var sh: Vector3 = (fs["upper_arm_l"] as Transform3D).origin
	var to2 := sh + Vector3(10, -20, 25)
	v.drag_joint("hand_l", to2)
	var f3 := FigureBody.frames(rest, v.state()["turns"])
	var l: Vector3 = (f3["hand_l"] as Transform3D).origin
	var r: Vector3 = (f3["hand_r"] as Transform3D).origin
	_ok(absf(l.x + r.x) < 0.1 and absf(l.y - r.y) < 0.1 and absf(l.z - r.z) < 0.1,
		"mirrored, the other wrist is there across the middle")
	v._mirror.button_pressed = false

	var head: Vector3 = (f3["head"] as Transform3D).origin
	v.drag_joint("head_tip", head + Vector3(0, 8, 8))
	var f4 := FigureBody.frames(rest, v.state()["turns"])
	_ok(((f4["head_tip"] as Transform3D).origin - head).normalized().dot(Vector3(0, 1, 1).normalized()) > 0.999,
		"the head's tip taken forward turns the head")

	v.use_face("grin")
	var head_mesh: MeshInstance3D = null
	for n: Variant in (v.state()["fig"]["shaped"] as Array):
		head_mesh = n as MeshInstance3D
	_ok(float((v.state()["face"] as Dictionary).get("mouthSmileLeft", 0.0)) > 0.3
		and float(v._sliders.value("mouthSmileLeft")) > 0.3, "wearing a grin sets the grin's shapes, and its slider follows")

	v.use_action("wave")
	var t1: FigureTake = v.state()["take"]
	v.another_take()
	var t2: FigureTake = v.state()["take"]
	_ok(t1 != null and t2 != null and _apart(t1, t2) > 0.5, "an action is played as takes; another take is another (%.1f degrees)"
		% _apart(t1, t2))
	_ok(_apart(t2, FigureTake.make(v.state()["action"], 2, rest)) < 0.1, "CONTROL: the same seed is the same take")

	v._t = 0.8
	v.key_here()
	var keys: Array = (v.state()["action"] as Dictionary)["keys"]
	var made: Dictionary = {}
	for k: Variant in keys:
		if absf(float((k as Dictionary)["t"]) - 0.8) < 0.01:
			made = k
	_ok(made.get("pose") is Dictionary and ((made["pose"] as Dictionary)["turn"] as Dictionary).has("head")
		and FigureActions.checked(v.state()["action"]).is_empty(), "Key here adds a key holding the pose shown, written in it")

	_ok(v.keep_pose("Head Up").is_empty() and FigurePoses.names().has("Head Up"), "the pose is kept")
	_ok(v.keep_action("Wave Twice").is_empty() and FigureActions.names().has("Wave Twice"), "the action is kept")
	_ok(v.keep_figure().is_empty() and FigureLibrary.versions_of("Small").size() == 1 and bool(v.state()["kept"]),
		"the figure is kept, a version of itself")

	# WHAT IT WEARS IS A PROP OF THE LIBRARY
	var hat := func(tall: float) -> Dictionary:
		return {"slot": "head", "thing": {"thing": {"name": "Wren's felt hat", "parts": [{"shape": "box", "size": [20, tall, 20],
			"material": "felt"}]}, "materials": {"felt": {"color": "#55443a"}}}}
	var worn := FigureLibrary.spec_of("Small")
	worn["wears"] = [hat.call(8.0)]
	var why := FigureLibrary.keep("Small", worn, "a hat", "designer")
	var row: Dictionary = (FigureLibrary.spec_of("Small")["wears"] as Array)[0]
	_ok(why.is_empty() and row.get("prop") == "felt hat" and not row.has("thing")
		and ThingLibrary.versions(ThingLibrary.read("felt hat").get("name", "")).size() == 1,
		"a thing written on it is kept in the library under its own name, never its wearer's, and worn by it (%s, %s)"
			% [why, row])
	worn["wears"] = [hat.call(14.0)]
	FigureLibrary.keep("Small", worn, "a taller hat", "designer")
	var held := ThingLibrary.read("felt hat")
	_ok(ThingLibrary.versions_of(held).size() == 2 and ThingLibrary.used_of(held) == 1
		and ((FigureLibrary.spec_of("Small")["wears"] as Array)[0] as Dictionary).get("prop") == "felt hat",
		"written again changed, it is a new version of that prop, used")
	worn["wears"] = [hat.call(8.0)]
	FigureLibrary.keep("Small", worn, "the first hat", "designer")
	held = ThingLibrary.read("felt hat")
	_ok(ThingLibrary.versions_of(held).size() == 2 and ThingLibrary.used_of(held) == 0,
		"CONTROL: written as it was, no version is added: the one it was is used again")

	# a thing written straight on the row, its materials beside it, and its other side naming it, is read as the wrapped form
	var flat := FigureWear.resolved([{"slot": "foot", "materials": {"m": {"kind": "leather"}}, "thing": {"name": "a short boot",
		"parts": [{"shape": "ball", "material": "m", "size": [8, 8, 8]}]}},
			{"slot": "foot", "side": "r", "prop": "a short boot"}])
	_ok(not FigureWear.source_of(flat[0]).is_empty() and ((flat[0]["thing"] as Dictionary)["materials"] as Dictionary).has("m")
		and not FigureWear.source_of(flat[1]).is_empty(), "a thing written flat, and its other side named after it, both build")
	_ok(FigureWear.source_of({"slot": "foot", "thing": {"name": "a short boot"}}).is_empty(),
		"CONTROL: a thing with no parts is no thing to build")

	# a draft the designer renders is kept and told, so a view shows it as it works (props' and figures' designs alike)
	var design := FigureDesign.of("Small")
	var told := [0]
	design.changed.connect(func() -> void: told[0] += 1)
	_ok(design.shown.is_empty(), "CONTROL: before any render, no draft is shown")
	design.show_draft({"name": "Small", "pieces": []})
	_ok(told[0] == 1 and String(design.shown.get("name", "")) == "Small", "a rendered draft is kept and told")
	FigureDesign.forget("Small")
	var dressed := {"wears": [{"slot": "head", "prop": "a hat"}, {"slot": "foot", "prop": "a boot"}]}
	var hatless := FigureTools.without(dressed, ["head"])
	_ok((hatless["wears"] as Array).size() == 1 and (dressed["wears"] as Array).size() == 2,
		"a render without the head leaves the hat out of its copy alone")
	_ok((FigureTools.without(dressed, ["all"])["wears"] as Array).is_empty(), "without all, the body is bare")
	_ok(FigureTools.without(dressed, ["hat"]).has("error"), "CONTROL: a name that is no slot is refused")
	var framing := FigureTools.frames_of({"joints": plain["joints"],
		"wears": [{"slot": "shoulder", "side": "r", "prop": "a plate"}]})
	_ok(framing.has("hand_l") and framing.has("hand_r") and framing.has("shoulder_r"),
		"a render can frame either hand, and a worn thing by its slot's key")
	_ok(not framing.has("shoulder_plate"), "CONTROL: a name that is neither a joint nor a worn thing cannot be framed")
	var wrote := {"look": "clean", "pieces": []}
	FigureDesign.own_look(wrote, {"look": "lit"})
	_ok(String(wrote["look"]) == "lit", "the look the author chose stands over the one the designer wrote")
	var unset := {"look": "clean"}
	FigureDesign.own_look(unset, {})
	_ok(not unset.has("look"), "CONTROL: a figure with no look chosen takes none from its designer either")

	# THE LOOK IS THE FIGURE'S: chosen in its view, it stands whichever version is used, and no version is made for it
	var cel := FigureLibrary.spec_of("Small")
	cel["look"] = "clean"
	FigureLibrary.keep("Small", cel, "drawn clean", "designer")
	var at := FigureLibrary.folder_of("Small")
	var last: Dictionary = (KeptVersions.versions(at).back() as Dictionary)["figure"]
	_ok(String(last.get("look", "")) == "clean" and String(FigureLibrary.spec_of("Small").get("look", "")) == "lit",
		"CONTROL: a version kept with another look is drawn in the one chosen when the figure was kept")
	var count := FigureLibrary.versions_of("Small").size()
	v._look = "woodcut"
	v._keep_look()
	var stands := FigureLibrary.versions_of("Small").size() == count
	for i in count:
		stands = stands and String(FigureLibrary.use("Small", i).get("look", "")) == "woodcut" \
			and String(FigureLibrary.spec_of("Small").get("look", "")) == "woodcut"
	_ok(stands, "the look chosen stands on every version stepped to, and no version is made for it")

	var asked := []
	var wear := WearShelf.new("Head", func(prop: String) -> String:
		asked.append(prop)
		return "")
	var names: Array = wear.offers().map(func(o: Dictionary) -> String: return String(o["key"]))
	_ok(names.has("kept:felt hat") and wear.adds().get("label") == "Wear" and wear.add("kept:felt hat").is_empty()
		and asked == ["felt hat"], "the Dex opened from Wears offers the library's props, and Wear wears the one picked (%s)"
			% [names])
	_ok(not wear.add("seen:x").is_empty() and asked.size() == 1, "CONTROL: what is not a kept prop is not worn")

	var shelf := FigureShelf.new()
	var on := {}
	for o: Variant in shelf.offers():
		on[String((o as Dictionary)["key"])] = String((o as Dictionary)["shelf"])
	_ok(on.get("kept:Small") == "kept" and on.get("pose:Head Up") == "poses" and on.get("action:Wave Twice") == "actions",
		"on the Dex: the figure, the pose and the action each on its shelf (%s)" % on)
	_ok(not on.has("action:wave"), "CONTROL: an action the app ships is not listed as kept")
	_ok(shelf.act("pose:Head Up", "forget").is_empty() and not FigurePoses.names().has("Head Up"),
		"Remove on the Dex takes the pose away")

	(v.state()["fig"]["node"] as Node).free()
	v.free()
	Library.root = keep_root
	KeptVersions.root_aside = keep_aside
	Library.discard = keep_discard
	Files.remove_tree(HOME)
	quit(1 if _fails > 0 else 0)


func _apart(a: FigureTake, b: FigureTake) -> float:
	var most := 0.0
	var t := 0.0
	while t < minf(a.length, b.length):
		var ta := a.turns_at(t)
		var tb := b.turns_at(t)
		for j: Variant in ta:
			if tb.has(j):
				most = maxf(most, rad_to_deg((ta[j] as Quaternion).angle_to(tb[j])))
		t += 0.25
	return most
