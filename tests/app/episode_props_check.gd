extends Node

## episode_props_check - a table show's props on the Props card ([SetProps], [PropsCard]) and in 3D ([PropViewer]), and the
## library reaching its set dresser ([SetDresserTools]), on an episode, a library and episodes of its own.
##
##   tests/run_boot_probe.sh tests/app/episode_props_check.gd 90
##
## - The section's rows are the table's things, ticked; unticked, a thing moves to the table's `aside` (a hand's version, kept)
##   and the table stood from it stands it no more - the control, before, it does; ticked again it stands again. The card draws a
##   row for each. What throws light on the table is told to the Environment card ([method PropSection.lit]), by its name.
## - The place a take is heard in is what the table sounds ([method EpisodesCard.Bed.place_of]): setting a thing aside leaves it
##   as it was (the control: a wind written into the table changes it).
## - An entry's × takes a thing off the table for good, from Used or Set aside (the control: one not there cannot be).
## - Each thing on the table has a padlock, open until a hand locks it, kept in the episode's own ([EpisodeOwn]); the table itself
##   has none (control). A new episode not yet set lists the things of the one it was begun from, each locked or not, and the
##   locked one stands fixed on its table ([method CarriedProps.carried]); an episode with its own table lists nothing carried
##   (control). A carried thing's × takes it off that episode: listed no more and still not carried (control: listed before).
##   Before its table is set, "+ Add a prop" is offered and puts a kept prop on it, listed under Used and standing in its fixed
##   things, its × taking it off again. Clear unlocked, offered beside it while an unlocked thing is carried, takes every one off
##   the list, the locked staying (control: nothing unlocked offers none). A set table offers Clear all, which takes every thing
##   off it and out of Set aside, the rest of the table kept (control: an empty table offers none).
## - The table itself and its cloth are rows under The table: the table's line says its size, its rows stand at what
##   it is, and it offers Refine…; a property set is written into `table.json` as a hand's version, the things on it kept, its row
##   then saying it is yours and offering Set dresser's, and unset it goes back to the set dresser's; a cloth's property is
##   written the same, its × takes it off, and the table's own × cannot (control). Built whole, it stands on the floor to be
##   turned.
## - The groups are The table, Used and Set aside, and a game's land and figures (empty for a show with no game), and no row
##   offers Always. A thing's row has the place every format moves a thing by ([constant SetPlaces.FACET]: across, up, toward
##   you, its turn, tip, lean and size), each set kept as the episode's own and handed to the show, the set dresser's table left
##   as it was (control: never its parts). No row has Keep, nor says it is in the library
##   (every prop is); only a used thing offers
##   Select. A row's prop whole is its table's thing and materials ([method SetProps.prop_of]), built whole to be turned
##   ([method SetProps.model_of]); the viewer holds it, a drag turns it and Set straight puts it back (the control: a key with
##   no prop builds nothing). A part that runs (a hinge's `turn`) moves in the viewer as the seconds pass, as the video moves it
##   (control: a prop with none is never posed). With no table yet there is nothing to add to.
## - Landing a table, a brief's fixed thing written with no `at` stays where the set dresser put it and as the brief built it,
##   whatever was written of it; the control, one with an `at`, stays where the brief puts it.
## - The set dresser starts with a fixed thing to place, places it with blueprint (its size never changed) and can neither put it
##   again nor take it away; the control, a thing of its own, is put again. `library` finds a kept prop by words (the control:
##   words it shares none of find nothing), and put's `{kept}` stands one on the draft with its materials.
## - The Seen shelf reads every episode's things once each by what it is; Add puts a kept prop on the open episode's table; a kept
##   prop is exported to a file and imported again.
## - A prop's picture kept on the shelf is read, never taken again. The pictures wanted are taken before those only made ready, in
##   the order wanted; made ready ones stop when the shelf asks for none (the control: not stopped, every one is taken).

const ROOT := "user://episode_props_check"

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _run() -> void:
	AgentsHere.register()
	var was_root := Episode.root
	var was_library := Library.root
	Episode.root = ROOT.path_join("table")
	Library.root = ROOT.path_join("library")
	Library.discard = Files.remove_tree
	Files.remove_tree(ROOT)
	var ed := ReadingPanel.new()
	ed.workspace = "table"
	ed._build_panel()
	ed._doc._sync = false
	var show: EpisodesCard = ed._block_cards["table"]
	show.set_process(false)
	show._knobs["show"] = "props"
	show._knobs["seed"] = 2
	show._open_episode()
	var ep := show._episode
	ep.write_json("plan", {"episode_title": "Props", "staging": {"source": "none"}, "spread": {"positions": [{"name": "One"}]},
		"look": PrintedFace.look_safe({})})
	ep.write_json("table", {"things": [
		{"name": "cup", "at": [10.0, -20.0], "why": "tea",
			"parts": [{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 8], [0, 8]], "material": "clay"}]},
		{"name": "candle", "at": [-20.0, -25.0],
			"parts": [{"shape": "lathe", "profile": [[0, 0], [2, 0], [2, 12], [0, 12]], "material": "wax", "wick": true}]}],
		"materials": {"clay": {"kind": "clay", "color": "#b5651d"}, "wax": {"kind": "wax", "color": "#f2e8c9"}}})
	var sec: SetProps = null
	for s: Variant in ed.prop_sections:
		if s is SetProps:
			sec = s
	_ok(sec != null, "the episode card hands the panel its props")
	if sec == null:
		_finish(ed, was_root, was_library)
		return

	# What stands, and set aside
	var rows := sec.rows().filter(func(r: Dictionary) -> bool: return String(r["group"]) != "top")
	_ok(rows.size() == 2 and rows.all(func(r: Dictionary) -> bool: return r["on"] == true and String(r["group"]) == "used"),
		"the rows are the table's things, ticked (%s)" % str(rows.map(func(r: Dictionary) -> String: return String(r["key"]))))
	_ok(sec.lit().size() == 1 and String(sec.lit()[0]["name"]) == "candle" and bool(sec.lit()[0]["burns"]),
		"the Environment is told of the candle and its flame, and not of the cup (control) (%s)" % str(sec.lit()))
	_ok(_stands(ep, "cup"), "the control: before it is set aside, the cup stands")
	_ok(sec.set_on("thing:cup", false).is_empty(), "the cup is set aside")
	var t: Dictionary = ep.read_json("table")
	_ok((t["things"] as Array).size() == 1 and (t.get("aside", []) as Array).size() == 1
		and String((t["aside"] as Array)[0]["name"]) == "cup",
		"set aside, it moves to the table's aside list")
	_ok(not _stands(ep, "cup"), "and the table stood from it stands it no more")
	_ok(ep.kept("table"), "the table is a hand's version, kept")
	var aside_row: Array = sec.rows().filter(func(r: Dictionary) -> bool: return String(r["key"]) == "aside:cup")
	_ok(aside_row.size() == 1 and aside_row[0]["on"] == false and String(aside_row[0]["group"]) == "aside",
		"its row is unticked, under Set aside")
	_ok(sec.set_on("aside:cup", true).is_empty() and _stands(ep, "cup")
		and not (ep.read_json("table") as Dictionary).has("aside"),
		"ticked again, it stands again and the aside list goes")
	# the place the take is heard in is what the table sounds, never its file: a write that changes nothing heard says no take
	# again
	var bed_key := show.bed.place_of(show._episode).key
	sec.set_on("thing:cup", false)
	var set_aside_key := show.bed.place_of(show._episode).key
	sec.set_on("aside:cup", true)
	var loud: Dictionary = (ep.read_json("table") as Dictionary).duplicate(true)
	loud["sound"] = {"wind": {"level": 0.4}}
	ep.write_json("table", loud)
	var windy_key := show.bed.place_of(show._episode).key
	_ok(Soundscape.place_of(loud, 2).key == Soundscape.place_of(loud, 2).key and Soundscape.place_of(loud, 2).key
		!= Soundscape.place_of(loud, 3).key,
		"worked out again from the same set, a windy place is the same place (control: from another seed, another)")
	loud.erase("sound")
	ep.write_json("table", loud)
	_ok(not bed_key.is_empty() and set_aside_key == bed_key and windy_key != bed_key,
		"the take's place stays as a thing is set aside, and changes as the table's sound does (the control)")

	# Each thing's padlock, and what a new episode carries
	var locks := _locks(sec, "thing:")
	_ok(locks == {"cup": false, "candle": false}, "each thing on the table has its padlock, open until locked (%s)" % [locks])
	_ok(sec.set_locked("thing:candle", true).is_empty() and EpisodeOwn.locked(EpisodeOwn.read(ep.dir), "candle", false),
		"locked by a hand, the episode keeps it so")
	_ok(sec.set_locked("thing:cup", false).is_empty() and not EpisodeOwn.locked(EpisodeOwn.read(ep.dir), "cup")
		and _locks(sec, "thing:") == {"cup": false, "candle": true}, "unlocked, the episode keeps it so and its row says it")
	_ok(not sec.set_locked("top:itself", false).is_empty(), "control: the table itself has no padlock")
	var next := Episode.open("props", 3)
	EpisodeOwn.write(next.dir, EpisodeOwn.carry(EpisodeOwn.read(ep.dir), ep.dir.get_file()))
	show._episode = next
	var carried := _locks(sec, "carried:")
	_ok(carried == {"cup": false, "candle": true},
		"a new episode not yet set lists the things of the one before, each locked or not (%s)" % [carried])
	_ok(CarriedProps.names(CarriedProps.carried({}, next.dir)) == ["candle"],
		"...and the locked one stands fixed on its table, the unlocked one left to its set dresser")
	_ok(sec.adds().has("clears"), "with an unlocked thing carried, Clear unlocked is offered beside the add button")
	_ok(sec.remove("carried:cup").is_empty() and _locks(sec, "carried:") == {"candle": true}
		and CarriedProps.names(CarriedProps.carried({}, next.dir)) == ["candle"],
		"a carried thing's × takes it off the new episode: listed no more, and not carried")
	_ok(not sec.adds().has("clears"), "control: with every carried thing locked, there is nothing to clear")
	show._episode = ep
	_ok(_locks(sec, "carried:").is_empty(), "control: an episode with its own table lists nothing carried")
	sec.set_locked("thing:cup", true)

	# The table itself
	await _furniture(sec, ep)

	# The card draws them
	var card := PropsCard.new(func() -> Array: return ed.prop_sections)
	add_child(card)
	card.refresh(true)
	_ok(card.row_count() == 4, "the card draws a row for each, the table and its cloth among them (%d)" % card.row_count())

	# Used, Keep, Select
	_ok(sec.groups().map(func(g: Dictionary) -> String: return String(g["label"])) == ["The table", "Used", "Set aside", "The land", "Figures", "Characters", "Sets", "Surfaces worn"],
		"the groups are The table, Used and Set aside, a game's land and figures, and its sticker book's characters and sets")
	_ok(sec.rows().filter(func(r: Dictionary) -> bool: return String(r["group"]) in ["board", "figures", "cast", "sets"]).is_empty(),
		"a show with no game lists nothing under the land, figures, characters or sets")
	var verbs_of := func(key: String) -> Array:
		var row: Array = sec.rows().filter(func(r: Dictionary) -> bool: return String(r["key"]) == key)
		return (row[0]["verbs"] as Array).map(func(v: Dictionary) -> String: return String(v["key"])) if not row.is_empty() else []
	_ok(not (verbs_of.call("thing:cup") as Array).has("always") and (verbs_of.call("thing:cup") as Array).has("select"),
		"a used row offers Select, never Always")
	_ok(not (verbs_of.call("thing:cup") as Array).has("keep"), "a row has no Keep")
	var cup_row: Dictionary = sec.rows().filter(func(r: Dictionary) -> bool: return String(r["key"]) == "thing:cup")[0]
	_ok((cup_row.get("fields", {}) as Dictionary).keys() == SetPlaces.fields().keys()
		and (cup_row["values"] as Dictionary).is_empty(),
		"a thing's row has the place every format moves a thing by (%s), nothing moved yet"
		% str((cup_row.get("fields", {}) as Dictionary).keys()))
	var kept_before := ep.kept("table")
	var table_before := JSON.stringify(ep.read_json("table"))
	_ok(sec.set_field("thing:cup", "y", 12.0).is_empty() and sec.set_field("thing:cup", "x", -8.0).is_empty()
		and SetPlaces.of_pay({"dir": ep.dir}) == {"cup": {"x": -8.0, "y": 12.0}}
		and show.drawn_from(ep).get("moved") == {"cup": {"x": -8.0, "y": 12.0}},
		"a place set is the episode's own, handed to the show (%s)" % str(SetPlaces.of_pay({"dir": ep.dir})))
	_ok(JSON.stringify(ep.read_json("table")) == table_before and ep.kept("table") == kept_before,
		"and the set dresser's table is left as it was: no hand's version, nothing made from it blocked")
	var cup_row2: Dictionary = sec.rows().filter(func(r: Dictionary) -> bool: return String(r["key"]) == "thing:cup")[0]
	_ok(cup_row2["values"] == {"x": -8.0, "y": 12.0}, "its row shows where it is moved (%s)" % str(cup_row2["values"]))
	_ok(not sec.set_field("thing:cup", "parts", []).is_empty(), "control: its parts are not set from its row")
	sec.set_field("thing:cup", "y", null)
	sec.set_field("thing:cup", "x", null)
	_ok(SetPlaces.of_pay({"dir": ep.dir}).is_empty(), "each set back, it stands where the table stands it")
	_ok(sec.versions_of().keep(sec.prop_of("thing:cup"), sec.keep_line("thing:cup")).has("name") and ThingLibrary.names()
		== ["cup"],
		"kept, it is in the library (%s)" % str(ThingLibrary.names()))
	sec.library.refresh()
	var kept_row: Dictionary = sec.rows().filter(func(r: Dictionary) -> bool: return String(r["key"]) == "thing:cup")[0]
	_ok(not String(kept_row["line"]).contains("library"), "and its row does not say so: every prop is in the library (%s)"
		% String(kept_row["line"]))
	sec.set_on("thing:candle", false)
	_ok(not (verbs_of.call("aside:candle") as Array).has("select"), "the control: a thing set aside offers no Select")
	sec.set_on("aside:candle", true)

	# A prop whole, in 3D
	var whole := sec.prop_of("thing:candle")
	_ok(String(whole.get("name", "")) == "candle" and ((whole["thing"] as Dictionary)["parts"] as Array).size() == 1
		and (whole["materials"] as Dictionary).has("wax") and not String(whole["hash"]).is_empty(),
			"a row's prop whole is its thing and materials")
	var model: Dictionary = await sec.model_of("thing:candle")
	_ok(model.get("node") is Node3D and (model["box"] as AABB).size.y > 0.1 and String(model["size"]).ends_with(" cm"),
		"built whole, it is a node with its bounds and size (%s)" % str(model.get("size", "")))
	if model.get("node") is Node:
		(model["node"] as Node).free()
	_ok((await sec.model_of("thing:nothing")).is_empty(), "the control: a key with no prop builds nothing")
	var viewer := PropViewer.new()
	card.add_child(viewer)
	await viewer.open(sec, "thing:cup", "cup")
	_ok(viewer.held() != null and viewer.title == "cup", "the viewer holds the prop it was opened on")
	var straight := viewer.turned()
	viewer.turn_by(Vector2(120, -40))
	_ok(not viewer.turned().is_equal_approx(straight), "a drag turns it")
	viewer.turn_by(Vector2(80, 0), true)
	var rolled := viewer.turned()
	viewer.set_straight()
	_ok(not rolled.is_equal_approx(straight) and viewer.turned().is_equal_approx(straight),
		"a roll turns it too, and Set straight puts it back")
	_ok(viewer._rig == null, "control: a prop with no part that runs is never posed")
	var spinner := {"name": "spinner", "parts": [{"name": "arm", "shape": "box", "size": [6, 1, 1], "material": "clay",
		"joint": {"kind": "hinge", "at": [0, 0, 0], "axis": [0, 1, 0]}, "runs": {"law": "turn", "rate": 10.0}}]}
	viewer.hold(await PropStudio.model(spinner, {"clay": {"kind": "clay", "color": "#b5651d"}}, "spinner"), "spinner")
	var arm: Node3D = (viewer._rig as PropRig).part("arm") if viewer._rig != null else null
	viewer._process(0.0)
	var start := arm.global_basis if arm != null else Basis()
	viewer._process(1.5)
	_ok(arm != null and not arm.global_basis.is_equal_approx(start),
		"a part that runs moves in the viewer as the video moves it, by the seconds since it opened")
	viewer._close()
	_ok(viewer.held() == null, "closed, it lets the prop go")


	# Landing a table
	var both := {"things": [{"name": "stand", "at": [0.0, -30.0], "parts": [{"shape": "box", "size": [5, 5, 5]}]},
		{"name": "candle", "parts": [{"shape": "lathe", "profile": [[0, 0], [2, 0], [2, 12], [0, 12]], "material": "wax"}]}],
			"materials": {}}
	var written := {"things": [{"name": "candle", "at": [33.0, -12.0], "turn": 45.0, "scale": 2.0,
		"parts": [{"shape": "box", "size": [1, 1, 1]}]},
		{"name": "stand", "at": [50.0, 50.0], "parts": []}]}
	var landed := CarriedProps.given(written, both)
	var lc: Dictionary = {}
	var ls: Dictionary = {}
	for x: Variant in landed["things"]:
		if String((x as Dictionary)["name"]) == "candle":
			lc = x
		elif String((x as Dictionary)["name"]) == "stand":
			ls = x
	_ok(lc.get("at") == [33.0, -12.0] and float(lc.get("turn", 0.0)) == 45.0 and not lc.has("scale")
		and String(((lc["parts"] as Array)[0] as Dictionary)["shape"]) == "lathe",
		"a fixed thing with no place stays where the set dresser put it, built and sized as the brief writes it (%s)" % str(lc))
	_ok(ls.get("at") == [0.0, -30.0], "the control: a brief's fixed thing stays where the brief puts it")

	# The set dresser
	ep.known["fixed"] = both
	var tools := PaperEpisode.tools_of(ep, "table")
	_ok(_place_of(tools, "candle") >= 0, "the set dresser starts with the fixed thing to place")
	var r: Dictionary = await tools.call_tool("put",
		{"things": [{"name": "candle", "parts": [{"shape": "box", "size": [3, 3, 3]}]},
		{"name": "bowl", "parts": [{"shape": "lathe", "profile": [[0, 0], [6, 0], [6, 4], [0, 4]]}]}]})
	_ok(String(r["text"]).contains("own props") and _shape_of(tools, "candle") == "lathe", "it cannot put a fixed thing again")
	r = await tools.call_tool("put", {"things": [{"name": "bowl", "parts": [{"shape": "box", "size": [6, 3, 6]}]}]})
	_ok(_shape_of(tools, "bowl") == "box", "the control: a thing of its own is put again")
	r = await tools.call_tool("blueprint",
		{"things": [{"name": "candle", "at": [-30.0, -20.0], "turn": 10.0, "scale": 1.7}, {"name": "stand", "at": [9.0, 9.0]}]})
	var cd: Dictionary = tools.draft()["things"][_place_of(tools, "candle")]
	_ok(cd.get("at") == [-30.0, -20.0] and float(cd.get("turn", 0.0)) == 10.0 and not cd.has("scale")
		and String(r["text"]).contains("size the brief writes"),
		"it places a fixed thing with no place, its size never changed (%s)" % str(cd))
	var sd: Dictionary = tools.draft()["things"][_place_of(tools, "stand")]
	_ok(sd.get("at") == [0.0, -30.0], "the control: a brief's fixed thing is not placed")
	r = await tools.call_tool("remove", {"names": ["candle"]})
	_ok(_place_of(tools, "candle") >= 0, "it cannot take a fixed thing away")
	ThingLibrary.keep({"name": "brass bell",
		"parts": [{"shape": "lathe", "profile": [[0, 0], [4, 0], [2, 6], [0, 6]], "material": "brass"}]},
		{"brass": {"kind": "metal", "color": "#b08d57"}}, "a small hand bell")
	r = await tools.call_tool("library", {"need": "a bell to ring"})
	_ok(String(r["text"]).contains("brass bell") and String(r["text"]).contains(" cm"),
		"library finds a kept prop by words, with its size")
	r = await tools.call_tool("library", {"need": "velvet umbrella"})
	_ok(String(r["text"]).begins_with("Nothing kept"), "the control: words it shares none of find nothing")
	r = await tools.call_tool("put", {"things": [{"kept": "brass bell", "at": [20.0, -30.0]}]})
	var bi := _place_of(tools, "brass bell")
	_ok(bi >= 0 and (tools.draft()["things"][bi] as Dictionary).get("at") == [20.0, -30.0]
		and (tools.draft()["materials"] as Dictionary).has("brass"),
		"put's kept stands one on the draft with its materials")
	r = await tools.call_tool("put", {"things": [{"kept": "no such prop"}]})
	_ok(String(r["text"]).contains("nothing called \"no such prop\""), "a kept name not in the library says so")
	tools.release()

	# The shelves
	var other := Episode.open("elsewhere", 7)
	other.write_json("table",
		{"things": [{"name": "teapot", "parts": [{"shape": "ball", "size": [10, 8, 10], "material": "glaze"}]},
		{"name": "teapot again", "at": [5, 5], "parts": [{"shape": "ball", "size": [10, 8, 10], "material": "glaze"}]}],
		"materials": {"glaze": {"kind": "ceramic", "color": "#336699"}}})
	var seen := LibraryProps.seen_in(ProjectSettings.globalize_path(Episode.root))
	var names := seen.map(func(x: Dictionary) -> String: return String(x["name"]))
	_ok(names.has("teapot") and not names.has("teapot again") and names.has("cup"),
		"the Seen shelf has every thing once by what it is (%s)" % str(names))
	sec.library.refresh()
	var before := ((ep.read_json("table") as Dictionary)["things"] as Array).size()
	_ok(sec.add("kept:brass bell").is_empty() and ((ep.read_json("table") as Dictionary)["things"] as Array).size() == before + 1,
		"Add puts a kept prop on the open episode's table")
	var unset := Episode.open("props", 4)
	EpisodeOwn.write(unset.dir, EpisodeOwn.carry(EpisodeOwn.read(ep.dir), ep.dir.get_file()))
	show._episode = unset
	var added := func() -> Array: return sec.rows().filter(func(r: Dictionary) -> bool: return String(r["key"]).begins_with("added:"))
	_ok(not sec.adds().is_empty() and sec.add("kept:brass bell").is_empty() and (added.call() as Array).size() == 1
		and String((added.call() as Array)[0]["group"]) == "used"
			and CarriedProps.names(CarriedProps.carried({}, unset.dir)).has("brass bell"),
		"before its table is set, Add puts a kept prop on the episode: listed under Used, standing among its own")
	_ok(sec.remove("added:brass bell").is_empty() and (added.call() as Array).is_empty()
		and not CarriedProps.names(CarriedProps.carried({}, unset.dir)).has("brass bell"), "...and its × takes it off again")
	sec.set_locked("carried:cup", false)
	var listed := func() -> Array: return sec.rows().filter(func(r: Dictionary) -> bool: return String(r["key"]).begins_with("carried:")) \
		.map(func(r: Dictionary) -> String: return String(r["name"]))
	_ok((listed.call() as Array).has("cup") and sec.clear().is_empty() and not (listed.call() as Array).has("cup")
		and (listed.call() as Array).has("candle"),
			"Clear unlocked takes every unlocked carried thing off the list; a locked one stays")
	# The show's own props, as any other
	var was_brief := show._text.text
	show._text.text = "# A Show\n\n## The show's props\n\n```json\n{\"things\": [{\"name\": \"Cup\", \"at\": [0, 0], \"parts\": [{\"shape\": \"box\", \"size\": [4, 4, 4], \"material\": \"tin\"}]}, {\"name\": \"spoon\", \"at\": [9, 0], \"parts\": [{\"shape\": \"box\", \"size\": [9, 1, 2], \"material\": \"tin\"}]}], \"materials\": {\"tin\": {\"kind\": \"metal\", \"color\": \"#aaaaaa\"}}}\n```\n"
	EpisodeOwn.write(unset.dir, EpisodeOwn.carry(EpisodeOwn.read(ep.dir), ep.dir.get_file()))
	var own_rows := func() -> Dictionary:
		var out := {}
		for row: Dictionary in sec.rows():
			if String(row["key"]).begins_with("show:"):
				out[row["name"]] = row["on"]
		return out
	var fixed := CarriedProps.fixed_of(show._text.text)
	_ok(own_rows.call() == {"Cup": true, "spoon": true} and not (listed.call() as Array).has("cup"),
		"an episode not yet set lists the show's own props, ticked, and none of them twice (%s)" % [own_rows.call()])
	_ok(sec.set_on("show:spoon", false).is_empty() and own_rows.call() == {"Cup": true, "spoon": false}
		and not CarriedProps.names(CarriedProps.carried(fixed, unset.dir)).has("spoon"), "unticked, Generate stands it no more")
	_ok(not sec.prop_of("show:spoon").is_empty() and sec.set_on("show:spoon", true).is_empty()
		and CarriedProps.names(CarriedProps.carried(fixed, unset.dir)).has("spoon"), "control: ticked again, it does")
	show._episode = ep
	var stood_doc: Dictionary = (ep.read_json("table") as Dictionary).duplicate(true)
	(stood_doc["things"] as Array).append((fixed["things"] as Array)[1])
	ep.write_json("table", stood_doc)
	var carries := func() -> bool: return CarriedProps.names(CarriedProps.carried(fixed, ep.dir)).has("spoon")
	_ok(carries.call() and sec.set_on("thing:spoon", false).is_empty() and not carries.call()
		and sec.set_on("aside:spoon", true).is_empty() and carries.call(),
		"set aside on a set table, setting it again leaves it out; ticked again, it stands")
	_ok(sec.remove("thing:spoon").is_empty() and not carries.call(), "...and its × leaves it out however often the table is set")
	EpisodeOwn.set_lock(ep.dir, "spoon", true)
	show._text.text = was_brief
	_ok(String((sec.adds().get("clears", {}) as Dictionary).get("label", "")) == "Clear all",
		"an episode with its own table offers Clear all")
	var file := ProjectSettings.globalize_path(ROOT).path_join("bell.prop.json")
	_ok(sec.exportable("kept:brass bell") and not sec.exportable("seen:x/1/0")
		and sec.export_to("kept:brass bell", file).is_empty(),
		"a kept prop is exported to a file to hand on (the control: a Seen one is not offered)")
	ThingLibrary.remove("brass bell")
	_ok(sec.import_from(file).is_empty() and not ThingLibrary.read("brass bell").is_empty(),
		"and imported into the library again")

	# The Dex: the library on its own adds nothing, and the card's section offers its shelves to Use
	var lib := LibraryProps.seeing(Episode.root)
	_ok(lib.adds().is_empty() and lib.shelves() == [PropSection.SHELF] and lib.turns(),
		"the library's props stand on the one props shelf, add nothing, and turn in 3D")
	var kept_offers: Array = lib.offers().filter(func(o: Dictionary) -> bool: return String(o["shelf"]) == "kept")
	_ok(kept_offers.map(func(o: Dictionary) -> String: return String(o["name"])).has("brass bell"), "the props kept are among them, said to be kept")
	var dex := DexWindow.new()
	card.add_child(dex)
	dex.open([sec])
	_ok(String(dex.adds_label()) == "Use", "opened from the card, the Dex offers Use (%s)" % dex.adds_label())
	dex.open([lib, LibraryVoices.new()])
	_ok(dex.adds_label().is_empty() and dex.shelf_labels().size() == 2 and String(dex.shelf_labels()[0]).begins_with("Props ("),
		"opened on its own, it has one props shelf beside the voices and adds nothing (%s)" % str(dex.shelf_labels()))
	# ...and as the app opens it (Chrome's): the library's props and a desk's own on that one shelf, with nothing between them
	var desk := SetThings.new()
	# (...every episode's things read first: the Seen shelf reads them on a worker, and a count taken mid-read is short)
	lib.settle()
	dex.open([ShelfUnion.new([lib, desk], {}), LibraryVoices.new()])
	var every := lib.offers().size() + desk.offers().size()
	_ok(dex.shelf_labels() == ["Props (%d)" % every, "Kept voices (0)"] and desk.offers().size() > 0,
		"as the app opens it, every prop, kept, seen or a desk's own, is on one shelf (%s, %d)"
			% [str(dex.shelf_labels()), every])
	desk.library.settle()
	dex.free()
	lib.settle()
	sec.library.settle()
	await _pictures()
	show._episode = null
	_ok(sec.adds().is_empty() and not sec.add("kept:brass bell").is_empty(), "with no table yet there is nothing to add to")
	show._episode = ep
	# Taken off: an entry's × takes a thing off the table for good, from either list
	var used: Array = sec.rows().filter(func(r: Dictionary) -> bool: return String(r["key"]).begins_with("thing:"))
	_ok(used.size() >= 2 and sec.rows().all(func(r: Dictionary) -> bool: return r.has("remove_tip") or String(r["key"]) == "top:itself"),
		"every entry has its ×, but the table's own")
	if used.size() >= 2:
		var first := String(used[0]["name"])
		var second := String(used[1]["name"])
		var nowhere := func(n: String) -> bool:
			var tab: Dictionary = ep.read_json("table")
			return not ((tab.get("things", []) as Array) + (tab.get("aside", []) as Array)).any(func(x: Dictionary) -> bool: return String(x["name"]) == n)
		_ok(sec.remove("thing:" + first).is_empty() and nowhere.call(first) and not sec.rows().any(func(r: Dictionary) -> bool: return String(r["name"]) == first),
			"its × takes %s off the table for good - not set aside" % first)
		sec.set_on("thing:" + second, false)
		_ok(sec.remove("aside:" + second).is_empty() and nowhere.call(second), "and a thing set aside, off its list")
	_ok(not sec.remove("thing:nothing").is_empty(), "the control: a thing not on the table cannot be taken off")
	var full: Dictionary = ep.read_json("table")
	full["things"] = [{"name": "cup", "at": [0.0, 0.0], "parts": [{"shape": "box", "size": [4, 4, 4], "material": "clay"}]}]
	full["aside"] = [{"name": "jar", "at": [5.0, 0.0], "parts": [{"shape": "box", "size": [3, 3, 3], "material": "clay"}]}]
	ep.write_json("table", full)
	_ok(sec.clear().is_empty() and ((ep.read_json("table") as Dictionary)["things"] as Array).is_empty()
		and not (ep.read_json("table") as Dictionary).has("aside") and (ep.read_json("table") as Dictionary).has("materials")
		and not sec.adds().has("clears"),
		"Clear all takes every thing off the table and none is left set aside, the rest of the table kept (control: then nothing to clear)")
	card.free()
	_finish(ed, was_root, was_library)


## The table itself and its cloth on the Props card: set, unset, a cloth taken off, built whole.
func _furniture(sec: SetProps, ep: Episode) -> void:
	var row_of := func(key: String) -> Dictionary:
		for r: Variant in sec.rows():
			if String(r["key"]) == key:
				return r
		return {}
	var top: Dictionary = row_of.call("top:itself")
	_ok(not top.is_empty() and String(top["group"]) == "top" and String(top["line"]).contains("190 x 85")
		and float((top["fields"] as Dictionary)["width"]["default"]) == 190.0 and top.has("picture")
		and (top["verbs"] as Array).any(func(v: Dictionary) -> bool: return String(v["key"]) == "refine"),
		"the table is a row under The table: its size said, its rows at what it is, Refine… offered (%s)"
			% str(top.get("line", "")))
	_ok(not (row_of.call("top:cloth:0") as Dictionary).is_empty(), "the cloth the cards are read on is a row of its own")
	_ok(sec.set_field("top:itself", "width", 220.0).is_empty(), "the table's width is set")
	var t: Dictionary = ep.read_json("table")
	_ok(float((t["top"] as Dictionary)["size"][0]) == 220.0 and (t["things"] as Array).size() == 2 and ep.kept("table")
		and String(ep.record("table").get("by", "")) == "hand", "it is written as a hand's version of the table, its things kept")
	top = row_of.call("top:itself")
	_ok(float((top["values"] as Dictionary).get("width", 0.0)) == 220.0 and not (top["values"] as Dictionary).has("depth")
		and (top["verbs"] as Array).any(func(v: Dictionary) -> bool: return String(v["key"]) == "own"),
		"its row says the width is yours, the rest the set dresser's, and offers Set dresser's (%s)" % str(top.get("values", {})))
	_ok(sec.set_field("top:itself", "width", null).is_empty()
		and float(((ep.read_json("table") as Dictionary)["top"] as Dictionary)["size"][0]) == 190.0,
		"unset, the width goes back to the set dresser's")
	_ok(sec.set_field("top:cloth:0", "fabric", "velvet").is_empty()
		and String(((ep.read_json("table") as Dictionary)["layers"] as Array)[0]["fabric"]) == "velvet",
			"a cloth's fabric is set")
	var model: Dictionary = await sec.model_of("top:itself")
	_ok(model.get("node") is Node3D and absf((model["box"] as AABB).position.y) < 0.002 and (model["box"] as AABB).end.y > 0.7,
		"built whole, the table stands on the floor to be turned")
	if model.get("node") is Node:
		(model["node"] as Node).free()
	_ok(not sec.remove("top:itself").is_empty(), "the control: the table's own × cannot take it off")
	_ok(sec.remove("top:cloth:0").is_empty() and ((ep.read_json("table") as Dictionary)["layers"] as Array).is_empty()
		and (row_of.call("top:cloth:0") as Dictionary).is_empty(), "a cloth's × takes it off the table")
	_ok(sec.act("top:itself", "own").is_empty() and not (ep.read_json("table") as Dictionary).has("layers")
		and ((ep.read_json("table") as Dictionary)["things"] as Array).size() == 2,
		"Set dresser's puts the table and its cloths back as the set dresser laid them, the things as they are")
	_ok(not (row_of.call("top:itself")["verbs"] as Array).any(func(v: Dictionary) -> bool: return String(v["key"]) == "own"),
		"the control: a table as the set dresser laid it offers no Set dresser's")


## The pictures of props ([PropPictures]) on a taker of the test's own, which records the order and takes a frame each.
func _pictures() -> void:
	var pics := PropPictures.new()
	var order: Array = []
	pics.take = func(_t: Dictionary, _m: Dictionary, h: String, _store: bool) -> Dictionary:
		order.append(h)
		await get_tree().process_frame
		return {"image": Image.create(4, 3, false, Image.FORMAT_RGB8), "size": "1 cm"}
	var kept := "0f0f0f"
	DirAccess.make_dir_recursive_absolute(Library.shelf(PropStudio.SHELF))
	Image.create(8, 6, false, Image.FORMAT_RGB8).save_png(PropStudio.kept_path(kept))
	var f := FileAccess.open(PropStudio.kept_path(kept).get_basename() + ".txt", FileAccess.WRITE)
	f.store_string("3 cm")
	f.close()
	_ok(pics.of(kept, {}, {}) == null, "a kept picture is read on a worker, not on the asking frame")
	for i in 120:
		if pics.image(kept) != null:
			break
		await get_tree().process_frame
	_ok(pics.image(kept) is Image and pics.size_of(kept) == "3 cm" and order.is_empty(),
		"a kept picture is read with its size, never taken again (%s, %s)" % [pics.size_of(kept), str(order)])
	pics.prepare([["r1", {}, {}], ["r2", {}, {}], ["r3", {}, {}]])
	pics.want([["w1", {}, {}], ["r3", {}, {}], [kept, {}, {}]])
	await _drained(pics)
	_ok(order == ["r1", "w1", "r3", "r2"], "the pictures wanted are taken first, then those made ready (%s)" % str(order))
	order.clear()
	pics.prepare([["s1", {}, {}], ["s2", {}, {}], ["s3", {}, {}]])
	pics.prepare([])
	await _drained(pics)
	_ok(order == ["s1"], "made ready ones stop when none are asked for (%s)" % str(order))
	order.clear()
	pics.prepare([["t1", {}, {}], ["t2", {}, {}]])
	await _drained(pics)
	_ok(order == ["t1", "t2"], "the control: made ready and not stopped, every one is taken (%s)" % str(order))


## Until [param pics] has no picture left to take, and the one being taken is in.
func _drained(pics: PropPictures) -> void:
	for i in 240:
		if pics.waiting() == 0 and not pics._pumping:
			return
		await get_tree().process_frame


func _finish(ed: ReadingPanel, was_root: String, was_library: String) -> void:
	ed.free()
	Episode.root = was_root
	Library.root = was_library
	Library.discard = Callable()
	Files.remove_tree(ROOT)
	print("episode_props_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## Whether thing [param name] stands on [param ep]'s table as the table would stand it ([method SetPart.described]).
func _stands(ep: Episode, name: String) -> bool:
	var t: Variant = ep.read_json("table")
	if not (t is Dictionary):
		return false
	for x: Variant in SetPart.described(t as Dictionary, PrintedFace.palette_of(PrintedFace.look_safe({})), "table")["things"]:
		if String((x as Dictionary).get("name", "")) == name:
			return true
	return false


func _place_of(tools: DraftTools, name: String) -> int:
	return (tools.draft()["things"] as Array).find_custom(func(t: Dictionary) -> bool: return String(t["name"]) == name)


func _shape_of(tools: DraftTools, name: String) -> String:
	var i := _place_of(tools, name)
	return String((((tools.draft()["things"][i] as Dictionary)["parts"] as Array)[0] as Dictionary).get("shape", "")) if i >= 0 \
		else ""


## The padlocks of [param sec]'s rows whose keys begin [param prefix]: name -> locked (each with words on hover).
func _locks(sec: SetProps, prefix: String) -> Dictionary:
	var out := {}
	for r: Dictionary in sec.rows():
		if String(r["key"]).begins_with(prefix) and not String(r.get("lock_tip", "")).is_empty():
			out[String(r["name"])] = r.get("locked")
	return out
