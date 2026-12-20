extends "res://tests/probe_case.gd"

## episode_locks_check - what a new episode keeps by its padlocks in a show whose episodes keep their own things ([EpisodeOwn]):
## its environment's elements ([EnvironmentCard]'s [constant EnvironmentCard.OWN_ROW]) and the studio's piece ([SetRows]: a
## thing on the set only once someone describes it) - a studio note's Format card and Environment card on a panel of their own,
## its episodes in folders of the test's (`Episode.root`), its library the test's (`Library.root`).
##
##   tests/run_boot_probe.sh tests/world/episode_locks_check.gd 120
##
## - An episode that keeps none of its own shows the note's elements, each with a padlock, locked.
## - A change made there is the episode's own: the note's block keeps its elements as they were.
## - A new episode begins as the one before stands: a locked element kept as it is, an unlocked one drawn again for it (and still
##   unlocked); the episode it was begun from keeps its own (the control: its unlocked one as it was).
## - An element taken away takes its padlock, and those of its kind after it keep theirs.
## - A thing on the Props card that throws light shows its padlock here too, the Props section's own.
## - A planned episode in a format with a set of its own is read in that format before its plan is made ([member
##   Episode.meant]: never a table's, whose environment would stand in for the note's).
## - The control: a note whose show keeps nothing from one episode to the next draws no padlock, and its block is what it shows.
## - The piece: with no make Generate designs none and the Props card lists none - its add button opens the Dex on its makes,
##   where New… describes one; picked, it is on the set and listed (the add button then offers a thing in the room), kept by a
##   new episode while locked; carried unlocked, Generate takes it off that episode and designs nothing in its place (the
##   control: a locked one stays).
## - What the plan adds: the producer is told what the studio's set takes (the control: told nothing where nothing is offered);
##   a plan's adds land as things offered with words, a thing of one at most once; each is a thing Generate designs, under a
##   key of its own, from the plan's words, said on its Pipeline row; one played keeps its words and is brought once (the
##   control: the other still wanted); it is listed with a × that takes it off; the reader is told of the piece from the plan
##   before it is designed (the control: told nothing of it without the plan's adds).
## - A room's things stand each under its own key, set down where they stand, and one hung is held where it is placed (the
##   control: the same place unhung rests on the floor; a thing of one stands where it is written).

const ROOT := "user://episode_locks_check"

var _made: Array = []            # what the test built off the tree, freed as it ends


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var was_root := Episode.root
	var was_library := Library.root
	Files.remove_tree(ROOT)
	Episode.root = ROOT.path_join("table")
	Library.root = ROOT.path_join("library")
	EpisodeOwn.allow_writes_for_test(Episode.root)
	await _episodes()
	_planless()
	await _control()
	await _piece()
	await _adds()
	_stands()
	for n: Node in _made:
		n.free()
	get_node("/root/Director").call("reset_show")
	EpisodeOwn.allow_writes_for_test("")
	Episode.root = was_root
	Library.root = was_library
	Files.remove_tree(ROOT)
	print("episode_locks_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## An episode's folder of the test's, with a step made in it where [param made] (so leaving it never takes it away).
func _episode(seed: int, made := true) -> String:
	var dir := ProjectSettings.globalize_path(Episode.root.path_join("studio/%d" % seed))
	if made:
		DirAccess.make_dir_recursive_absolute(dir)
		Files.write_text(dir.path_join("plan.json"), "{}")
	return dir


const FOG := {"kind": "fog", "seed": 11}
const HAZE := {"kind": "haze", "seed": 22}


func _episodes() -> void:
	var e1 := _episode(1)
	var at := _note("studio", e1)
	at.env.apply({"elements": [FOG, HAZE], "placed": true})
	await get_tree().process_frame
	var rows := at.env.section.rows()
	_ok(_els(at.env.shown()) == [11, 22] and rows.size() >= 2 and (rows[0] as Dictionary).get("locked") == true
		and (rows[1] as Dictionary).get("locked") == true,
		"an episode keeping none of its own shows the note's elements, each locked (%s)" % str(_els(at.env.shown())))

	print("-- a change is the episode's own")
	_ok(at.env.section.set_locked("el:1", false).is_empty() and at.env.section.set_field("el:0", "density", 0.8).is_empty(),
		"the haze unlocked and the fog thickened")
	var own := EpisodeOwn.read(e1)
	var kept: Array = (own.get("rows", {}) as Dictionary).get(EnvironmentCard.OWN_ROW, [])
	_ok(kept.size() == 2 and is_equal_approx(float((kept[0] as Dictionary).get("density", 0.0)), 0.8)
		and (own.get("unlocked", []) as Array).has("environment:haze:0"),
		"kept in the episode's own, the haze's padlock open (%s)" % str(own.get("unlocked")))
	_ok(not ((at.env.capture()["elements"] as Array)[0] as Dictionary).has("density") and _els(at.env.capture()) == [11, 22],
		"the note's block keeps its elements as they were (%s)" % str(at.env.capture()["elements"]))
	_ok((at.env.section.rows()[1] as Dictionary).get("locked") == false, "the haze's entry shows it unlocked")

	print("-- a new episode")
	var e2 := _episode(2, false)
	at.up.dir = e2
	at.up.number = 2
	at.panel.emit_signal("episode_changed")
	await get_tree().process_frame
	await get_tree().process_frame
	var els2 := (at.env.shown()["elements"] as Array)
	_ok(els2.size() == 2 and int(els2[0]["seed"]) == 11
		and is_equal_approx(float((els2[0] as Dictionary).get("density", 0.0)), 0.8)
		and int(els2[1]["seed"]) != 22,
		"it begins with the last's: the locked fog as it was, the unlocked haze drawn again (%s)" % str(_els(at.env.shown())))
	_ok(at.env.locked(1) == false and at.env.locked(0) == true, "...the haze still unlocked, the fog locked")
	var drawn := int(els2[1]["seed"])
	at.panel.emit_signal("episode_changed")
	await get_tree().process_frame
	_ok(int((at.env.shown()["elements"] as Array)[1]["seed"]) == drawn, "drawn again once, never at every look")

	print("-- taken away")
	at.env.add({"kind": "haze", "seed": 33})
	_ok(at.env.set_locked(2, false).is_empty() and at.env.set_locked(1, true).is_empty(),
		"a second haze unlocked, the first locked")
	_ok(at.env.remove(1).is_empty() and at.env.locked(1) == false and _els(at.env.shown()) == [11, 33],
		"the first taken away, the second keeps its open padlock (%s)" % str(EpisodeOwn.read(e2).get("unlocked")))

	print("-- the episode begun from")
	at.up.dir = e1
	at.up.number = 1
	at.panel.emit_signal("episode_changed")
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(_els(at.env.shown()) == [11, 22], "the control: the one it was begun from keeps its own (%s)" % str(_els(at.env.shown())))

	print("-- a lit thing's padlock")
	var lit := Lit.new()
	at.panel.prop_sections.append(lit)
	var row := {}
	for r: Variant in at.env.section.rows():
		if String((r as Dictionary)["key"]) == "light:lamp":
			row = r
	_ok(row.get("locked") == true and at.env.section.set_locked("light:lamp", false).is_empty() and lit.unlocked == ["role:lamp"],
		"a thing that throws light shows its padlock, pressed as its Props section's own (%s)" % str(lit.unlocked))
	at.panel.prop_sections.erase(lit)


## A Props section of one lamp: its padlock kept here.
class Lit extends PropSection:
	var unlocked: Array = []

	func lit() -> Array:
		return [{"key": "lamp", "row": "role:lamp", "name": "The lamp"}]

	func lock_of(key: String) -> Dictionary:
		return {"locked": not unlocked.has(key), "lock_tip": "its own"}

	func set_locked(key: String, on: bool) -> String:
		unlocked.erase(key)
		if not on:
			unlocked.append(key)
		return ""


func _planless() -> void:
	var ep := Episode.at_dir(_episode(9, false))
	_ok(String(ep.fact("format")) == "table" and not (ep.says("sets_itself") > 0.0),
		"control: an episode with no plan and no format meant is a table's")
	ep.meant = "studio"
	_ok(String(ep.fact("format")) == "studio" and (ep.says("sets_itself") > 0.0) and (ep.says("bare") > 0.0),
		"one with no plan yet, meant for the studio, is read in it: its own set, no cards")


func _control() -> void:
	var at := _note("", _episode(5))
	at.env.apply({"elements": [FOG], "placed": true})
	await get_tree().process_frame
	var rows := at.env.section.rows()
	_ok(not rows.is_empty() and not (rows[0] as Dictionary).has("locked") and at.env.locked(0) == null
		and at.env.set_locked(0, false) != "",
		"control: a show that keeps nothing from one episode to the next draws no padlock")
	at.env.set_field(0, "density", 0.5)
	_ok(is_equal_approx(float(((at.env.capture()["elements"] as Array)[0] as Dictionary).get("density", 0.0)), 0.5),
		"...and a change is the note's")


func _piece() -> void:
	print("-- the piece")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/studio/wood_block.prop.json"))
	ThingLibrary.keep(d["thing"], d["materials"], "a short glass with a finger of whiskey")
	var glass := String((d["thing"] as Dictionary)["name"])
	var e1 := _episode(11)
	var at := _note("studio", e1)
	await get_tree().process_frame
	var world: SetRows = at.card.call("own")
	var props: SetRoles = world.props
	var row := func() -> Dictionary:
		for r: Variant in props.rows():
			if String((r as Dictionary)["key"]) == "role:piece":
				return r
		return {}
	var adds := props.adds()
	var shelf: MakeShelf = adds.get("shelf")
	_ok(not world.makes.set_roles().has("piece") and world.makes.set_roles().has("camera")
		and (row.call() as Dictionary).is_empty()
		and String(adds.get("label", "")) == "+ Add a piece" and shelf != null and shelf.role == "piece"
		and not shelf.designs().is_empty(),
		"with no make, Generate designs no piece and no row lists it: \"+ Add a piece\" opens its makes, New… describing one (%s)"
			% str(adds.get("label")))
	_ok(shelf.add("kept:" + glass).is_empty() and world.makes.set_roles().has("piece") and world.makes.designed("piece")
		and (row.call() as Dictionary).get("locked") == false
		and String(props.adds().get("label", "")) == "+ Add a thing in the room",
		"picked there, it is on the set and listed, unlocked until a hand locks it, and \"+ Add\" offers a thing in the room next (%s)"
			% str(props.adds().get("label")))
	world.makes.set_locked("piece", true)
	var e2 := _episode(12, false)
	at.up.dir = e2
	at.up.number = 12
	at.panel.emit_signal("episode_changed")
	await get_tree().process_frame
	world.makes.drop_unasked()
	_ok(world.makes.designed("piece") and not world.makes.to_drop("piece"),
		"the control: a new episode keeps it while it is locked")
	_ok(world.makes.set_locked("piece", false).is_empty() and world.makes.to_drop("piece") and not world.makes.to_replace("piece")
		and String((row.call() as Dictionary).get("line", "")).contains("Generate takes it off"),
		"unlocked there, carried from the one before: Generate takes it off, designing none in its place")
	world.makes.drop_unasked()
	_ok(not world.makes.designed("piece") and not world.makes.set_roles().has("piece") and not world.makes.to_drop("piece"),
		"...and on Generate it is off this episode, and nothing is designed for it")


func _adds() -> void:
	print("-- what the plan adds")
	var offers := SetPart.adds_of("studio")
	var paper := PaperEpisode.of("table", {}, {"seed": 3})
	paper.known = {"offers": offers}
	var told := {"prompt": paper.asked("plan")}
	var untold := {"prompt": PaperEpisode.of("table", {}, {"seed": 3}).asked("plan")}
	_ok(offers.map(func(o: Dictionary) -> String: return String(o["thing"])) == ["piece", "dressing"]
		and String(told["prompt"]).contains("\"adds\"") and String(told["prompt"]).contains("- dressing: A thing in the room")
		and not String(untold["prompt"]).contains("\"adds\"") and Rules.missing.is_empty(),
		"the producer is told what the studio's set takes; the control: told nothing where nothing is offered")
	var landed: Array = PaperEpisode.planned({"beats": ["one"], "adds": [{"thing": "piece", "words": "a short whiskey glass"},
		{"thing": "piece", "words": "a jar"}, {"thing": "dressing", "words": "gold lights round the window"},
		{"thing": "dressing", "words": "a fern in a pot"}, {"thing": "lamp", "words": "a lamp"},
			{"thing": "dressing", "words": " "}]}, {}, offers)["adds"]
	_ok(landed
		== [{"thing": "piece", "words": "a short whiskey glass"}, {"thing": "dressing", "words": "gold lights round the window"},
		{"thing": "dressing", "words": "a fern in a pot"}]
		and (PaperEpisode.planned({"beats": ["one"], "adds": landed})["adds"] as Array).is_empty(),
		"adds land as things offered with words, a piece once, the room's as many as asked (the control: none where none is offered)")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/studio/wood_block.prop.json"))
	ThingLibrary.keep(d["thing"], d["materials"], "a string of lights")
	var lights := String((d["thing"] as Dictionary)["name"])
	var e := _episode(21)
	Files.write_text(e.path_join("plan.json"), JSON.stringify({"adds": landed}))
	var at := _note("studio", e)
	await get_tree().process_frame
	var world: SetRows = at.card.call("own")
	world.makes.read_adds(world.hands.folder())
	var r := PipelineRow.new()
	world.step_row("thing:dressing_2", r)
	_ok(world.makes.set_roles().has("piece") and world.makes.set_roles().has("dressing")
		and world.makes.set_roles().has("dressing_2")
		and world.makes.asked_words("dressing_2") == "a fern in a pot" and world.made_missing() and r.state == "missing"
		and r.said == "In the plan. Generate designs it." and r.about == "a fern in a pot",
		"each add is a thing Generate designs, under a key of its own, from the plan's words (%s)" % str(world.makes.set_roles()))
	_ok(world.makes.choose("dressing", {"kept": lights}).is_empty()
		and String(world.makes.make_of("dressing").get("asked", "")) == "gold lights round the window",
		"played, it keeps the words it was asked in")
	world.makes.read_adds(world.hands.folder())
	_ok(world.makes.adds.keys() == ["piece", "dressing_2"] and world.makes.designed("dressing"),
		"...and is brought once; the control: the others still wanted (%s)" % str(world.makes.adds.keys()))
	# carried, unlocked, and asked for in the same words by the plan of the episode it came to
	var e2 := _episode(22, false)
	at.up.dir = e2
	at.up.number = 22
	at.panel.emit_signal("episode_changed")
	await get_tree().process_frame
	world.makes.read_adds("")
	var row_of := func() -> PipelineRow:
		var now := PipelineRow.new()
		world.step_row("thing:dressing", now)
		return now
	_ok(world.makes.to_drop("dressing") and (row_of.call() as PipelineRow).state == "left_over",
		"THE CONTROL: carried unlocked and in no plan, it is left over, and said to be")
	Files.write_text(e2.path_join("plan.json"), JSON.stringify({"adds": landed}))
	world.makes.read_adds(e2)
	_ok(not world.makes.to_drop("dressing") and (row_of.call() as PipelineRow).state == "made",
		"asked for by this episode's plan in the words it was made from, it is this episode's")
	world.makes.drop_unasked()
	_ok(world.makes.designed("dressing"), "...and Generate leaves it")
	at.up.dir = e
	at.up.number = 21
	at.panel.emit_signal("episode_changed")
	await get_tree().process_frame
	world.makes.read_adds(e)
	var props: SetRoles = world.props
	var listed := props.rows().filter(func(x: Dictionary) -> bool: return String(x["key"]) == "role:dressing")
	_ok(listed.size() == 1 and (listed[0] as Dictionary).has("remove_tip") and props.remove("role:dressing").is_empty()
		and not world.makes.designed("dressing"),
		"it is listed on the Props card with a × that takes it off")
	var with_adds := HandsPart.reader_rules("studio", {"episode": e, "adds": landed})
	var without := HandsPart.reader_rules("studio", {"episode": e})
	_ok(with_adds.contains("- swirl (") and with_adds.contains("a short whiskey glass") and not without.contains("- swirl ("),
		"the reader is told of the piece from the plan before it is designed; the control: nothing of it without the plan's adds")


func _stands() -> void:
	print("-- a room's things")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/studio/wood_block.prop.json"))
	var name := String((d["thing"] as Dictionary)["name"])
	var many := {"things": [{"key": "dressing", "salt": "s", "asked": true, "many": true, "at": [0.0, 0.8, -1.0]}]}
	var one := {"things": [{"key": "dressing", "salt": "s", "at": [0.0, 0.8, -1.0]}]}
	var makes := {"dressing": {"kept": name}, "dressing_2": {"kept": name}}
	var hung := SetPart.stand(many, 1, makes, {"dressing_2": {"y": 100.0, "hung": true}})
	var rested := SetPart.stand(many, 1, makes, {"dressing_2": {"y": 100.0}})
	var written := SetPart.stand(one, 1, makes, {})
	var foot := func(s: Dictionary, k: String) -> float:
		return SetPlaces.box_of(((s["rigs"] as Dictionary)[k] as PropRig).node).position.y
	var fh: float = foot.call(hung, "dressing_2")
	var fr: float = foot.call(rested, "dressing_2")
	var f0: float = foot.call(hung, "dressing")
	var fw: float = foot.call(written, "dressing")
	var apart := SetPlaces.box_of(((hung["rigs"] as Dictionary)["dressing_2"] as PropRig).node).get_center().x \
		- SetPlaces.box_of(((hung["rigs"] as Dictionary)["dressing"] as PropRig).node).get_center().x
	_ok((hung["rigs"] as Dictionary).has("dressing") and (hung["rigs"] as Dictionary).has("dressing_2") and absf(f0) < 0.01
		and absf(fh - 1.8) < 0.01 and absf(apart - SetPart.MANY_APART) < 0.01,
		"each stands under its own key, beside the other (%.2f m), set down where it stands (%.2f m), one hung held where it is placed (%.2f m)"
			% [apart, f0, fh])
	_ok(absf(fr - 1.0) < 0.01 and absf(fw - 0.8) < 0.01,
		"the control: the same place unhung rests on the floor (%.2f m); a thing of one stands where written (%.2f m)" % [fr, fw])
	for s: Dictionary in [hung, rested, written]:
		(s["root"] as Node).free()


func _els(spec: Dictionary) -> Array:
	return (spec["elements"] as Array).map(func(e: Dictionary) -> int: return int(e["seed"]))


## A note shown in format [param use] ("" none) on a panel of its own, its episode up in [param folder]: its Format card where it
## has one, and its Environment card.
func _note(use: String, folder: String) -> AtNote:
	var at := AtNote.new()
	at.panel = (load("res://src/reading/reading_panel.gd") as GDScript).new()
	at.live = Words.new()
	at.panel.set("subtitles", at.live)
	at.up.dir = folder
	at.up.number = 1
	var shows := GDScript.new()
	shows.source_code = "extends \"res://src/reading/reading_publish.gd\"\nvar up: EpisodeFeed\n" \
		+ "func feed() -> EpisodeFeed:\n\treturn up\n"
	shows.reload()
	var publish: RefCounted = shows.new()
	publish.set("up", at.up)
	at.panel.set("publish", publish)
	_made.append_array([at.panel, at.live])
	if not use.is_empty():
		var fmt := {"use": use}
		at.panel.set("_blocks", {"format": fmt})
		var ctx := {"reading": true, "blocks": {"format": fmt, "things": {}}, "provides": ["episode"], "workspace": at.panel}
		var card: Control = (load("res://src/show/format_card.gd") as GDScript).new(ctx)
		card.call("apply", fmt.duplicate(true))
		at.card = card
		_made.append(card)
	at.env = EnvironmentCard.for_note({"workspace": at.panel})
	_made.append(at.env)
	return at


## What a playing show reads its document from ([LiveDocument]'s holder).
class Words extends Node:
	var document := {}
	var doc_version := 0


class AtNote extends RefCounted:
	var panel: ReadingPanel
	var live: Words
	var card: Control
	var up := Up.new()
	var env: EnvironmentCard


## The episode up, as a table show's card says it: its folder and its number.
class Up extends EpisodeFeed:
	var dir := ""
	var number := 0

	func folder() -> String:
		return dir

	func seed() -> int:
		return number
