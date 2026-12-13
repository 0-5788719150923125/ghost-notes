extends Node

## prop_refine_check - a prop refined and its versions ([ThingLibrary], [LibraryVersions], [PropDesign], [PropViewer]), on a
## library and an episode of its own; each turn of its designer is a stand-in that ends at once, never a real agent:
##
##   tests/run_boot_probe.sh tests/legacy/bespoke/prop_refine_check.gd 300
##
## - A kept prop's versions are kept in its folder: a new version is added beside it and not used until it is chosen; chosen, its
##   parts and hash are the prop's; it is found kept by the hash of any version; it is handed on as the version used alone. An
##   entry never refined is one version, itself. The control: a revision that builds nothing adds none.
## - A turn that leaves the prop changed is a version: the prop as `{thing, materials}` or bare parts, the refined version's scale
##   kept where it leaves it out; the controls: a draft that is no prop, or has no parts, adds nothing, nor does a turn that
##   changed nothing, nor one stopped whatever it had changed. A prop first designed and looked at as built
##   ([method LibraryVersions.put_right]) keeps what its designer puts right under the name it first gave (the controls: built as
##   meant, or no answer, the first is kept), told what touches nothing. Refining waits for words.
## - The designer is told the prop as the version it begins from reads, this ask alone (never the one that made that version) and
##   the prop language; rendering, a scene that dresses the prop tells it what it works on it, and what the draft lacks of that,
##   and offers no place (the control: a prop in no scene is told of none).
## - In the 3D view: a seen prop refined is kept with its versions - the library lists it, the Dex shows one jug (the seen one not
##   again), an agent's search finds it, and there is no Keep - and the version made is shown, 2 of 2, not yet used; using a seen
##   prop for a desk's part keeps it too; stepping back shows the first; the version
##   shown when the view is left (closed, or opened on another prop) is the prop - only opened and closed, nothing changes (the
##   control). There is no button for it. The Dispatch desk's terminal offers Refine; the control, a prop with
##   no parts, offers none.
## - A refine under way: the view opens on the version it began from (control: none under way, the version used), and the
##   draft it shows is the version being made, one past the last ("3 / 3"), ‹ showing the last made.
## - Named: a draft that gives a name and a line puts them on its version, the prop keeping its own until that version is used;
##   used, the prop takes them, its folder moves, and its former name still finds it (a desk choosing it by that name); the first
##   version used again takes its own name back; a name another prop has is passed over (the control); a new prop is never kept
##   under a former name. A person renames the version shown in the 3D view: one not used is only named, the one used renames the
##   prop. The designer is told it may rename.
## - Together: Refine… opens a conversation docked into the view, open while its designer works and folded when the view closes;
##   a second prop refined meanwhile runs beside it (the control: the same prop again is refused while one is at it); the view on
##   a prop says what its designer is doing, with Stop; a Props card row says it too, then that a new version is ready while
##   nobody has looked, and the view opened on it shows the version made (seen, so said once); Stop gives one up and the view
##   says so, adding nothing.
## - What uses it follows: a table's thing takes the version used, where it stands and why kept (the control: the same version
##   again writes nothing); a Dispatch desk's part refined is played by the prop kept from it, its terminal too, and a version
##   used that has lost its screen is said to (the desk's own plays it); a Letter desk's thing refined is played by the version
##   used, and its Desk's own puts its role's own prop back (the control); its Choose… offers its own and the props kept, Use
##   playing one (the control: the mat, no role, offers none); every thing a desk sets out is handed to its picture
##   as written and builds (the control: as the desk built it, made safe once already, some come back empty).

const ROOT := "user://prop_refine_check"
const CUP := {"name": "cup", "parts": [{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, 8], [0, 8]], "material": "clay"}]}
const CLAY := {"clay": {"kind": "ceramic", "color": "#b5651d"}}
const TALLER := "{\"thing\": {\"parts\": [{\"shape\": \"lathe\", \"profile\": [[0, 0], [3, 0], [3, 12], [0, 12]], \"material\": \"clay\"}]}, \"materials\": {\"clay\": {\"kind\": \"ceramic\", \"color\": \"#3355aa\"}}}"


## A section whose one prop has no parts: nothing to refine.
class Bare extends PropSection:
	func prop_of(_key: String) -> Dictionary:
		return {"name": "bare", "thing": {"name": "bare"}, "materials": {}, "hash": "bare"}

	func versions_of() -> PropVersions:
		return LibraryVersions.new(LibraryProps.new())


var _fails := 0


func _ready() -> void:
	_run.call_deferred()


## What [param lib] has seen of the episodes, once its worker's read is done: the wait is the read's, never a count of frames.
func _seen_now(lib: LibraryProps) -> Array:
	lib.seen_list()
	while lib._seen_task >= 0 and not WorkerThreadPool.is_task_completed(lib._seen_task):
		await get_tree().process_frame
	return lib.seen_list()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


## A turn of [param name]'s designer begun, from version [param from] where one is given: what it begins from read, and it at
## work ([PropRefining] told, as a real turn tells it).
func _begin(name: String, from := -1) -> PropDesign:
	var d := PropDesign.of(name)
	if from >= 0:
		d.open_on(from, {})
	d.call("_read")
	d.set("_working", true)
	d.doing = "drawing it"
	d.changed.emit()
	return d


## The turn of [param name]'s designer ended, asked as [param you], its draft left as [param text] (null: as it began), with
## [param error] ("stopped" where it was given up): what came of it.
func _end(name: String, you: String, text: Variant, error := "") -> Dictionary:
	var d := PropDesign.of(name)
	if text is String:
		d.draft = String(text)
	d.chat.turns.append({"you": you, "agent": "codex", "model": "", "effort": "", "at": 0, "events": [], "reply": "done",
		"usage": {}, "error": error, "running": false})
	d.set("_working", true)
	d.call("_on_chat")
	return d.came


## One whole turn of [param name]'s designer from version [param from] ([method _begin], [method _end]).
func _turn(name: String, you: String, text: Variant, from := -1, error := "") -> Dictionary:
	_begin(name, from)
	return _end(name, you, text, error)


func _run() -> void:
	var was_root := TableEpisode.root
	var was_library := Library.root
	Files.remove_tree(ROOT)
	TableEpisode.root = ROOT.path_join("table")
	Library.root = ROOT.path_join("library")
	Library.discard = Files.remove_tree
	_versions()
	_land()
	_named()
	await _viewer()
	await _together()
	await _scenes()
	TableEpisode.root = was_root
	Library.root = was_library
	Library.discard = Callable()
	Files.remove_tree(ROOT)
	print("prop_refine_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _versions() -> void:
	ThingLibrary.keep(CUP, CLAY, "a clay cup")
	var first := ThingLibrary.read("cup")
	_ok(ThingLibrary.versions("cup").size() == 1 and ThingLibrary.used_of(first) == 0,
		"a prop never refined is one version, itself")
	var taller := CUP.duplicate(true)
	(taller["parts"] as Array)[0]["profile"] = [[0, 0], [3, 0], [3, 12], [0, 12]]
	var i := ThingLibrary.add_version("cup", taller, CLAY, "taller", "claude")
	var now := ThingLibrary.read("cup")
	_ok(i == 1 and ThingLibrary.versions("cup").size() == 2 and String(now["hash"]) == String(first["hash"])
		and ThingLibrary.used_of(now) == 0,
		"a new version is added beside it, the first still used")
	_ok(String(ThingLibrary.versions("cup")[1]["note"]) == "taller" and String(ThingLibrary.versions("cup")[1]["by"]) == "claude",
		"it says what made it and who")
	_ok(ThingLibrary.use_version("cup", 1).is_empty() and String(ThingLibrary.read("cup")["hash"])
		== String(ThingLibrary.versions("cup")[1]["hash"])
		and ThingLibrary.used_of(ThingLibrary.read("cup")) == 1, "chosen, the new version is the prop")
	_ok(ThingLibrary.kept_as(String(first["hash"])) == "cup" and ThingLibrary.names() == ["cup"],
		"it is found kept by its first version's hash, one prop")
	var file := ProjectSettings.globalize_path(ROOT).path_join("cup.prop.json")
	ThingLibrary.export_to("cup", file)
	var handed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	_ok(not handed.has("versions") and String(handed["hash"]) == String(ThingLibrary.versions("cup")[1]["hash"]),
		"it is handed on as the version used alone")
	var none := ThingLibrary.add_version("cup", {"name": "cup", "parts": []}, CLAY, "nothing", "claude")
	_ok(none == -1 and ThingLibrary.versions("cup").size() == 2, "the control: a revision that builds nothing adds no version")
	ThingLibrary.use_version("cup", 0)


func _land() -> void:
	var got := _turn("cup", "taller and blue", "```json\n" + TALLER + "\n```", 0)
	_ok(int(got.get("index", -1)) == 2 and String(ThingLibrary.versions("cup")[2]["note"]) == "taller and blue"
		and String(ThingLibrary.versions("cup")[2]["by"]) == "codex" and ThingLibrary.used_of(ThingLibrary.read("cup")) == 0,
		"a turn that leaves the prop changed is a version, not used, saying what asked for it and who (%s)" % str(got))
	var bare := _turn("cup", "wider", "{\"parts\": [{\"shape\": \"lathe\", \"profile\": [[0, 0], [4, 0], [4, 8], [0, 8]], \"material\": \"clay\"}], \"materials\": {\"clay\": {\"kind\": \"ceramic\", \"color\": \"#aa3333\"}}}", 0)
	_ok(int(bare.get("index", -1)) == 3, "bare parts are a version too (%s)" % str(bare))
	_ok(is_equal_approx(float((LibraryVersions.answered("{\"parts\": []}", {"scale": 1.5})["thing"] as Dictionary).get("scale",
		1.0)), 1.5), "...the scale of the one refined kept where it leaves it out")
	var no_prop := _turn("cup", "x", "I could not do that.", 0)
	var no_parts := _turn("cup", "x", "{\"materials\": {}}", 0)
	var same := _turn("cup", "x", null, 0)
	var stopped := _turn("cup", "x", TALLER.replace("#3355aa", "#112233"), 0, "stopped")
	_ok(no_prop.has("error") and no_parts.has("error") and same.is_empty() and String(stopped.get("error", "")) == "stopped"
		and ThingLibrary.versions("cup").size() == 4,
		"the controls: a draft that is no prop, or has no parts, adds nothing, nor a turn that changed nothing, nor one stopped (%s)"
			% str([no_prop, no_parts, same, stopped]))
	# a prop first designed, looked at as built: what its designer puts right is the answer kept, with the name the first gave
	var named := "{\"name\": \"a tall cup\", \"line\": \"A cup, taller.\", \"thing\": {\"parts\": []}, \"materials\": {}}"
	var right: Variant = JSON.parse_string(LibraryVersions.put_right(named, TALLER))
	_ok(right is Dictionary and String((right as Dictionary).get("name", "")) == "a tall cup"
		and float(right["thing"]["parts"][0]["profile"][2][1]) == 12.0 and (right["materials"] as Dictionary).has("clay"),
		"what the agent puts right once it has seen its version built is the answer kept, under the name it first gave")
	_ok(LibraryVersions.put_right(TALLER, "{}") == TALLER and LibraryVersions.put_right(TALLER, "It is as I meant.") == TALLER
		and LibraryVersions.put_right(TALLER, "") == TALLER,
		"the controls: built as meant, or no answer, the first answer is kept as it was")
	var asked_of := LibraryVersions.made_prompt("cup", CUP, CLAY, "taller", false,
		PackedStringArray(["\"rim\" touches no other part"]))
	_ok(String(asked_of["prompt"]).contains("- \"rim\" touches no other part")
		and String(asked_of["prompt"]).contains("\"profile\"")
		and not String(asked_of["prompt"]).contains("The pictures show it"),
		"shown what it made, the agent is told what touches nothing and the prop as it answered it (no pictures, none promised)")
	var lib := LibraryProps.seeing(TableEpisode.root)
	var pv := lib.versions_of()
	var empty: Dictionary = await pv.refine("cup", 0, "  ", {}, Callable())
	_ok(empty.has("error"), "refining waits for words")
	# what the designer is told
	Rules.missing.clear()
	ThingLibrary.add_version("cup", CUP, CLAY, "paint it in zebra stripes", "codex")
	var d := PropDesign.of("cup")
	d.open_on(ThingLibrary.versions("cup").size() - 1, {})
	var text: String = d.call("_read")
	var first := WriterChat.first_message(d.about(), text, "make the rim thicker", "", "", PropDesign.RULES)
	var sys := WriterChat.system_of(d.about(), true, PropDesign.RULES)
	_ok(first.contains("make the rim thicker") and first.contains("\"lathe\"") and not first.contains("zebra")
		and sys.contains("PARTS") and not sys.contains("{{") and not first.contains("{{") and Rules.missing.is_empty(),
		"the designer is told the prop as its version reads, this ask alone and the prop language (%s)"
			% ", ".join(Rules.missing))
	# rendered, a scene that dresses the prop and places nothing: told what it works on it and what the draft lacks, never a place
	var tools := PropTools.new()
	tools.text = TextTools.new()
	tools.text.read_text = func() -> Variant: return TALLER
	tools.name = "cup"
	var worn := {"wears": func(_t: Dictionary) -> String: return "THE SHOW LAYS A SAUCER UNDER IT.", "needs": "- a part named \"rim\"",
		"lacks": func(_t: Dictionary) -> PackedStringArray: return PackedStringArray(["a part named \"rim\""])}
	tools.scene = func() -> Dictionary: return worn
	var rendered: Dictionary = await tools.call_tool("render", {})
	var offered: Array = tools.list_tools().map(func(t: Dictionary) -> String: return String(t["name"]))
	_ok(String(rendered.get("text", "")).contains("WHAT THE SCENE WORKS ON IT") and String(rendered["text"]).contains("lacks")
		and not offered.has("place") and offered.has("render"),
		"rendered, a scene that dresses a prop tells its designer what it works on it and what the draft lacks, and offers no place")
	tools.scene = func() -> Dictionary: return {}
	var plain: Dictionary = await tools.call_tool("render", {})
	_ok(not String(plain.get("text", "")).contains("WHAT THE SCENE WORKS ON IT"), "control: a prop in no scene is told of none")


## A refinement that makes it something else names its version, and the prop takes the name when that version is used.
func _named() -> void:
	ThingLibrary.keep({"name": "bowl",
		"parts": [{"shape": "lathe", "profile": [[0, 0], [4, 0], [5, 3], [0, 3]], "material": "clay"}]}, CLAY, "a bowl")
	var renaming := "{\"name\": \"vase\", \"line\": \"a tall clay vase\", \"thing\": {\"parts\": [{\"shape\": \"lathe\", \"profile\": [[0, 0], [3, 0], [4, 14], [0, 14]], \"material\": \"clay\"}]}, \"materials\": {\"clay\": {\"kind\": \"ceramic\", \"color\": \"#b5651d\"}}}"
	var had := ThingLibrary.versions("cup").size()
	var got := _turn("cup", "make it a vase", renaming, 0)
	var i := int(got.get("index", -1))
	var vs := ThingLibrary.versions("cup")
	_ok(i == had and String(got.get("name", "")) == "vase" and String(vs[i]["name"]) == "vase" and String(vs[i]["line"])
		== "a tall clay vase"
		and String(vs[0]["name"]) == "cup" and ThingLibrary.names().has("cup"),
			"an answer's name and line are its version's, the prop keeping its own (%s)" % str(got))
	var h := String(vs[i]["hash"])
	_ok(ThingLibrary.use_version("cup", i).is_empty() and ThingLibrary.kept_as(h) == "vase" and ThingLibrary.names().has("vase")
		and not ThingLibrary.names().has("cup") and String(ThingLibrary.read("vase")["line"]) == "a tall clay vase",
		"used, the prop takes the version's name and line, its file moved (%s)" % str(ThingLibrary.names()))
	_ok(String(ThingLibrary.read("cup").get("name", "")) == "vase" and String(ThingLibrary.read("cup").get("hash", "")) == h,
		"its former name still finds it, as a desk choosing it by that name reads it")
	_ok(ThingLibrary.use_version("vase", 0).is_empty() and ThingLibrary.names().has("cup")
		and not ThingLibrary.names().has("vase"),
		"the first version used again takes its own name back")
	var bowl := _turn("cup", "a bowl", renaming.replace("\"vase\"", "\"bowl\""), 0)
	_ok(ThingLibrary.use_version("cup", int(bowl["index"])).is_empty() and ThingLibrary.names().has("cup")
		and ThingLibrary.names().has("bowl")
		and ThingLibrary.kept_as(String(ThingLibrary.versions("cup")[int(bowl["index"])]["hash"])) == "cup",
		"the control: a name another prop has is passed over, the prop keeping its own")
	ThingLibrary.use_version("cup", 0)
	var lib := LibraryProps.seeing(TableEpisode.root)
	lib.keep({"name": "vase", "parts": [{"shape": "lathe", "profile": [[0, 0], [2, 0], [2, 5], [0, 5]], "material": "clay"}]},
		CLAY, "")
	_ok(ThingLibrary.names().has("vase 2") and not ThingLibrary.names().has("vase"),
		"a new prop is never kept under a former name: %s" % str(ThingLibrary.names()))
	ThingLibrary.remove("vase 2")
	ThingLibrary.remove("bowl")
	var sys := WriterChat.system_of(PropDesign.of("cup").about(), true, PropDesign.RULES)
	_ok(sys.contains("write a new `name`") and sys.contains("a `line`"), "the designer is told it may rename the prop")


## The 3D view: a seen prop refined.
func _viewer() -> void:
	var seen_ep := TableEpisode.open("elsewhere", 4)
	seen_ep.write_json("table",
		{"things": [{"name": "jug",
		"parts": [{"shape": "lathe", "profile": [[0, 0], [4, 0], [3, 14], [0, 14]], "material": "tin"}]}],
		"materials": {"tin": {"kind": "metal", "color": "#bbbbbb"}}})
	var lib := LibraryProps.seeing(TableEpisode.root)
	var seen_key := String((await _seen_now(lib))[0]["key"])
	var before := ThingLibrary.names().size()
	var viewer := PropViewer.new()
	add_child(viewer)
	viewer.open(lib, seen_key, "jug")
	_ok(not viewer._refine_btn.disabled and not viewer._steps.visible and not "_use" in viewer,
		"a seen prop offers Refine, no versions yet, and no button to use one")
	viewer.open_refine()
	var made := _turn(viewer._kept, "make it taller", TALLER)
	for i in 30:
		await get_tree().process_frame
	_ok(ThingLibrary.names().size() == before + 1 and ThingLibrary.versions("jug").size() == 2
		and int(made.get("index", -1)) == 1 and PropDesign.open_now("jug"),
		"refined in a conversation docked into the view, it is kept in the library with its versions (%s)"
			% str(ThingLibrary.names()))
	_ok(viewer._steps.visible and viewer._ver.text == "2 / 2" and ThingLibrary.used_of(ThingLibrary.read("jug")) == 0,
		"the version made is shown, 2 of 2, not yet used (%s)" % viewer._ver.text)
	lib.refresh()
	var seen_offer: Array = lib.offers().filter(func(o: Dictionary) -> bool: return String(o["key"]) == seen_key)
	var jug_tiles := func() -> Array:
		return lib.offers().filter(func(o: Dictionary) -> bool: return String(o["shelf"]) == "kept" and String(o["name"]).begins_with("jug"))
	_ok(seen_offer.is_empty() and (jug_tiles.call() as Array).size() == 1 and not ThingLibrary.search("jug").is_empty()
		and not "_keep_btn" in viewer,
		"the Dex shows one jug, the library's (the seen one is not shown again), an agent's search finds it, and there is no Keep")
	viewer.step(-1)
	_ok(viewer._shown == 0 and viewer._ver.text == "1 / 2" and ThingLibrary.used_of(ThingLibrary.read("jug")) == 0,
		"stepping back shows the first, the one used; a step uses nothing")
	viewer.step(1)
	_ok(ThingLibrary.used_of(ThingLibrary.read("jug")) == 0, "stepping on to the second uses nothing yet")
	viewer._close()
	_ok(ThingLibrary.used_of(ThingLibrary.read("jug")) == 1, "the version shown when the view closes is the prop")
	var kept_key := String(((jug_tiles.call() as Array)[0] as Dictionary)["key"])
	# a refine under way: the view opens on the version it began from, and its draft is the version being made
	await viewer.open(lib, kept_key, "jug")
	_ok(viewer._shown == 1, "control: with no refine under way, it opens on the version used (%d)" % viewer._shown)
	viewer._close()
	_begin("jug", 0)
	await viewer.open(lib, kept_key, "jug")
	_ok(viewer._shown == 0 and viewer._ver.text == "1 / 2", "with a refine under way, it opens on the version it began from (%s)"
		% viewer._ver.text)
	var first: Dictionary = ThingLibrary.versions("jug")[0]
	await viewer._show_draft({"thing": first["thing"], "materials": first["materials"], "hash": "draft-of-jug"})
	_ok(viewer._steps.visible and viewer._ver.text == "3 / 3" and viewer._next.disabled and not viewer._prev.disabled,
		"its draft shown is the version being made, one past the last (%s)" % viewer._ver.text)
	viewer.step(-1)
	_ok(viewer._shown == 1 and viewer._ver.text == "2 / 2", "‹ from the draft shows the last version made (%s)"
		% viewer._ver.text)
	_end("jug", "anything", null, "stopped")
	viewer._close()
	viewer.open(lib, kept_key, "jug")
	viewer.step(-1)
	var dp := LaidTopProps.new()
	viewer.open(dp, "role:terminal", "terminal")
	_ok(ThingLibrary.used_of(ThingLibrary.read("jug")) == 0, "and the one shown when it opens another prop")
	var other_ep := TableEpisode.open("yet another", 5)
	other_ep.write_json("table",
		{"things": [{"name": "bowl of salt",
		"parts": [{"shape": "lathe", "profile": [[0, 0], [5, 0], [5, 3], [0, 3]], "material": "tin"}]}],
		"materials": {"tin": {"kind": "metal", "color": "#bbbbbb"}}})
	var shelf_lib := LibraryProps.seeing(TableEpisode.root)
	var bowl_key := ""
	for e: Variant in await _seen_now(shelf_lib):
		if String((e as Dictionary)["name"]) == "bowl of salt":
			bowl_key = String((e as Dictionary)["key"])
	var chose := {}
	var makes := MakeShelf.new("mug", 1, shelf_lib, func(c: Dictionary) -> String:
		chose.merge(c, true)
		return "", func() -> Dictionary: return {})
	_ok(not bowl_key.is_empty() and makes.add(bowl_key).is_empty() and String(chose.get("kept", "")) == "bowl of salt"
		and ThingLibrary.names().has("bowl of salt"),
		"a seen prop chosen for a desk's part plays it, kept in the library (%s)" % str(chose))
	shelf_lib.settle()
	viewer.open(lib, kept_key, "jug")
	viewer.step(1)
	viewer.open(lib, seen_key, "jug")
	_ok(ThingLibrary.used_of(ThingLibrary.read("jug")) == 1 and viewer._shown == 0,
		"the table's jug opens on the version it stands, the first")
	viewer.open(dp, "role:terminal", "terminal")
	_ok(ThingLibrary.used_of(ThingLibrary.read("jug")) == 1, "the control: only opened and left, nothing changes")
	# named: a refinement that makes it something else, and a person typing over the name
	var pitcher := "{\"name\": \"pitcher\", \"line\": \"a tin pitcher\", \"thing\": {\"parts\": [{\"shape\": \"lathe\", \"profile\": [[0, 0], [4, 0], [4, 16], [0, 16]], \"material\": \"tin\"}]}, \"materials\": {\"tin\": {\"kind\": \"metal\", \"color\": \"#bbbbbb\"}}}"
	lib.refresh()
	viewer.open(lib, kept_key, "jug")
	viewer.open_refine()
	_turn("jug", "make it a pitcher", pitcher)
	for i in 30:
		await get_tree().process_frame
	_ok(viewer._named.text == "pitcher" and viewer._named.editable and ThingLibrary.names().has("jug"),
		"the version a refinement renamed shows its name at the top, the prop still the jug (%s)" % viewer._named.text)
	viewer.step(-1)
	_ok(viewer._named.text == "jug", "stepping back shows the jug's own name")
	viewer.name_shown("tin jug")
	_ok(ThingLibrary.names().has("tin jug") and not ThingLibrary.names().has("jug") and viewer._kept == "tin jug",
		"typed over on the version used, the prop is renamed and the view follows (%s)" % str(ThingLibrary.names()))
	viewer.step(1)
	viewer.name_shown("tall pitcher")
	_ok(ThingLibrary.names().has("tin jug") and String(ThingLibrary.versions("tin jug")[2]["name"]) == "tall pitcher",
		"typed over on a version not used, only the version is named")
	viewer._close()
	_ok(ThingLibrary.names().has("tall pitcher") and not ThingLibrary.names().has("tin jug")
		and String(ThingLibrary.read("jug").get("name", "")) == "tall pitcher",
		"closed on it, the prop takes its name, and its former names still find it (%s)" % str(ThingLibrary.names()))
	viewer.open(dp, "role:terminal", "terminal")
	var terminal_refines := not viewer._refine_btn.disabled
	viewer.open(Bare.new(), "bare", "bare")
	_ok(terminal_refines and viewer._refine_btn.disabled,
		"the desk's terminal offers Refine; the control, a prop with no parts, does not")
	viewer._close()
	viewer.queue_free()
	lib.settle()
	dp.settle()


## Two props refined at once, the view closed and turned from one to the other while their agents work.
func _together() -> void:
	PropRefining.clear()
	for n: Variant in ["lamp", "kettle"]:
		var tall := 6 if n == "lamp" else 9
		ThingLibrary.keep({"name": n,
			"parts": [{"shape": "lathe", "profile": [[0, 0], [3, 0], [3, tall], [0, tall]], "material": "clay"}]}, CLAY, "")
	var lib := LibraryProps.seeing(TableEpisode.root)
	var viewer := PropViewer.new()
	add_child(viewer)
	var ask := func(key: String, name: String) -> void:
		viewer.open(lib, key, name)
		viewer.open_refine()
		_begin(name)
	viewer.open(lib, "kept:lamp", "lamp")
	for i in 5:
		await get_tree().process_frame
	var quiet_size := viewer._view.size
	ask.call("kept:lamp", "lamp")
	for i in 5:
		await get_tree().process_frame
	_ok(viewer._status_box.visible and viewer._view.size == quiet_size and viewer._status_box.get_parent()
		== viewer._view.get_parent(),
		"what the view says lies over the foot of the 3D view: the view keeps its size (%s, was %s)"
			% [viewer._view.size, quiet_size])
	_ok(PropDesign.open_now("lamp") and PropRefining.busy("lamp") and viewer._status.text.contains("drawing it")
		and viewer._stop_btn.visible and not viewer._refine_btn.disabled,
			"its conversation stays open as its designer works, and the view says what it is doing, with Stop (%s)"
				% viewer._status.text)
	viewer._close()
	_ok(not PropDesign.open_now("lamp") and PropRefining.busy("lamp"), "the view closed, its conversation folds and works on")
	ask.call("kept:kettle", "kettle")
	for i in 5:
		await get_tree().process_frame
	_ok(PropRefining.busy("lamp") and PropRefining.busy("kettle"), "closed and turned to another prop, both are refined at once")
	var again: Dictionary = await lib.versions_of().refine("kettle", 0, "again", {}, Callable())
	_ok(String(again.get("error", "")).contains("already"), "the control: the same prop again is refused while one is at it")
	var card := PropsCard.new(func() -> Array: return [lib])
	var row := card._with_refining(lib, {"key": "kept:lamp", "line": "6 cm"})
	var said: Array = card._refining.get("%d:kept:lamp" % lib.get_instance_id(), [])
	_ok(String(row.get("refining", "")) == "working" and not said.is_empty() and String(said[1]).contains("drawing it"),
		"a Props card row says what its designer is doing (%s)" % str(said))
	_ok(not card._with_refining(lib, {"key": "kept:cup", "line": ""}).has("refining"),
		"the control: a row nothing refines is as it was")
	_end("lamp", "give it a shade", TALLER)
	for i in 5:
		await get_tree().process_frame
	card._refining.clear()
	card._with_refining(lib, {"key": "kept:lamp", "line": ""})
	_ok(String(PropRefining.of("lamp").get("state", "")) == "ready"
		and String((card._refining.values()[0] as Array)[1]).contains("new version is ready"),
		"its version made while nobody looks, the row says a new version is ready")
	viewer.open(lib, "kept:lamp", "lamp")
	for i in 5:
		await get_tree().process_frame
	_ok(viewer._ver.text == "2 / 2" and viewer._shown == 1 and PropRefining.of("lamp").is_empty()
		and viewer._status.text.contains("Version 2 is new"),
		"the view opened on it shows the version made, said once (%s)" % viewer._ver.text)
	viewer.open(lib, "kept:kettle", "kettle")
	viewer.stop_refining()
	_end("kettle", "give it a spout", TALLER, "stopped")
	for i in 5:
		await get_tree().process_frame
	_ok(not PropRefining.busy("kettle") and ThingLibrary.versions("kettle").size() == 1
		and viewer._status.text.contains("stopped"),
		"Stop gives it up, adding nothing, and the view says so (%s)" % viewer._status.text)
	card.free()
	viewer._close()
	viewer.queue_free()
	lib.settle()
	PropRefining.clear()


## What uses a refined prop follows.
func _scenes() -> void:
	var ed := ReadingPanel.new()
	ed.workspace = "table"
	ed._build_panel()
	ed._doc._sync = false
	var show: EpisodeCard = ed._block_cards["table"]
	show.set_process(false)
	show._knobs["show"] = "refine"
	show._knobs["seed"] = 2
	show._open_episode()
	var ep := show._episode
	ep.write_json("plan", {"episode_title": "Refine", "staging": {"source": "none"}, "spread": {"positions": [{"name": "One"}]},
		"look": TableLook.sanitize_look({})})
	ep.write_json("table", {"things": [{"name": "bowl", "at": [10.0, -20.0], "why": "fruit",
		"parts": [{"shape": "lathe", "profile": [[0, 0], [5, 0], [6, 5], [0, 5]], "material": "clay"}]}],
			"materials": CLAY.duplicate(true)})
	var sec: EpisodeProps = null
	for s: Variant in ed.prop_sections:
		if s is EpisodeProps:
			sec = s
	var pv := sec.versions_of()
	var k := pv.keep(sec.prop_of("thing:bowl"))
	var name := String(k.get("name", ""))
	var deeper := {"name": "bowl", "parts": [{"shape": "lathe", "profile": [[0, 0], [5, 0], [6, 9], [0, 9]], "material": "clay"}]}
	ThingLibrary.add_version(name, deeper, {"clay": {"kind": "ceramic", "color": "#225588"}}, "deeper", "claude")
	_ok(pv.use(name, 1).is_empty() and sec.refined("thing:bowl", name).is_empty(), "the bowl's second version is used")
	var t: Dictionary = ep.read_json("table")
	var bowl: Dictionary = (t["things"] as Array)[0]
	var mat := String(((bowl["parts"] as Array)[0] as Dictionary)["material"])
	_ok(str(((bowl["parts"] as Array)[0]["profile"] as Array)[2]) == str([6.0, 9.0]) and bowl["at"] == [10.0, -20.0]
		and String(bowl["why"]) == "fruit"
		and String((t["materials"] as Dictionary)[mat]["color"]) == "#225588" and ep.kept("table"),
		"the table's thing takes the version used, where it stands and why kept, as a hand's version (%s)" % str(bowl))
	var digest := ep.digest("table")
	_ok(sec.refined("thing:bowl", name).is_empty() and ep.digest("table") == digest,
		"the control: the same version again writes nothing")
	var fmt := LaidTopRows.for_note({"format": "dispatch"})
	var dp := LaidTopProps.new(fmt)
	var dk := dp.versions_of().keep(dp.prop_of("role:mug"))
	_ok(dp.refined("role:mug", String(dk.get("name", ""))).is_empty() and fmt.things().get("mug")
		== PropMakes.chosen({"kept": String(dk.get("name", ""))}),
		"a desk's part refined is played by the prop kept from it (%s)" % str(fmt.things()))
	var tk := String(dp.versions_of().keep(dp.prop_of("role:terminal")).get("name", ""))
	_ok(not tk.is_empty() and dp.refined("role:terminal", tk).is_empty() and fmt.things().get("terminal")
		== PropMakes.chosen({"kept": tk}),
		"the desk's terminal refined is played by the prop kept from it (%s)" % str(fmt.things()))
	var blind: Dictionary = (ThingLibrary.read(tk)["thing"] as Dictionary).duplicate(true)
	blind["parts"] = (blind["parts"] as Array).slice(0, 7)
	ThingLibrary.add_version(tk, blind, ThingLibrary.read(tk)["materials"], "no screen", "claude")
	ThingLibrary.use_version(tk, 1)
	_ok(not dp.refined("role:terminal", tk).is_empty() and not PropMakes.fits("terminal", ThingLibrary.read(tk)["thing"]),
		"a version used that has lost its screen is said to: the desk's own plays it")
	dp.settle()
	fmt.free()
	# a Letter desk's thing refined
	var rows := TopRows.new("letter")
	rows.seen_root = TableEpisode.root
	rows.apply({"seed": 7, "things": ["cards", "pencil"], "card_text": "Send letters to:"})
	var dsec := rows.props()
	var own: Dictionary = dsec.prop_of("cards")
	var ck := String(dsec.versions_of().keep(own).get("name", ""))
	var blue: Dictionary = (ThingLibrary.read(ck)["materials"] as Dictionary).duplicate(true)
	for m: Variant in blue:
		(blue[m] as Dictionary)["color"] = "#2244aa"
	ThingLibrary.add_version(ck, ThingLibrary.read(ck)["thing"], blue, "blue cards", "claude")
	ThingLibrary.use_version(ck, 1)
	_ok(dsec.refined("cards", ck).is_empty() and rows.kept_makes() == {"cards": PropMakes.chosen({"kept": ck})}
		and String(dsec.prop_of("cards").get("name", "")) == ck, "a desk's thing refined is played by the prop kept from it (%s)"
			% str(rows.kept_makes()))
	var on_desk := _desk_thing(rows, "cards")
	_ok(String((on_desk.get("materials", {}) as Dictionary).values()[0]["color"]) == "#2244aa" and String(on_desk.get("kind", ""))
		== "cards"
		and String((on_desk.get("writing", {}) as Dictionary).get("text", "")) == "Send letters to:",
		"the desk draws it as the version used, the words on its cards its own (%s)" % str(on_desk.get("writing", {})))
	var shipped_color := String((PropMakes.own_of("cards")["materials"] as Dictionary).values()[0]["color"])
	_ok(dsec.act("cards", "own").is_empty() and rows.kept_makes().is_empty() and String(dsec.prop_of("cards").get("hash", ""))
		== String(own["hash"])
		and String((_desk_thing(rows, "cards").get("materials", {}) as Dictionary).values()[0]["color"]).to_lower()
			== shipped_color.to_lower(),
		"the control: Desk's own puts back its role's own prop")
	# every thing a desk sets out is pictured: handed to its picture as written, it is made safe and built - the control, the
	# thing as the desk built it, made safe once already, comes back empty for some
	var all_rows := TopRows.new("letter")
	all_rows.seen_root = TableEpisode.root
	all_rows.apply({"seed": 7, "things": DressedTop.stock("desk").things.keys().filter(func(k: String) -> bool: return PropMakes.ROLES.has(k))})
	var all_sec := all_rows.props()
	var pictured := 0
	var offered := 0
	for r: Variant in all_sec.rows():
		# (the desk itself is no prop: its top is the card's own fields, data/forms/desk.json)
		if String(r["key"]) == TopProps.ITSELF:
			continue
		var p: Dictionary = all_sec.prop_of(String(r["key"]))
		offered += 1
		pictured += int(not p.is_empty()
			and not (Props.sanitize({"things": [p["thing"]], "materials": p["materials"]}, [])["things"] as Array).is_empty())
	var built_empty := 0
	for built: Variant in DressedTop.of("desk", 7, DressedTop.picks_of("desk", all_rows.picks()))["things"]:
		built_empty += int((Props.sanitize({"things": [(built as Dictionary)["thing"]],
			"materials": (built as Dictionary)["materials"]}, [])["things"] as Array).is_empty())
	_ok(offered >= 13 and pictured == offered and built_empty > 0,
		"every thing a desk sets out is handed to its picture as written and builds (%d of %d) - the control, as the desk built it, %d come back empty"
		% [pictured, offered, built_empty])
	all_sec.settle()
	all_rows.free()
	# a desk thing is a role: Choose… offers its own and any prop kept, and Use plays the one picked
	var pick := dsec.choices("pencil")
	var keys: Array = pick.offers().map(func(o: Dictionary) -> String: return String(o["key"])) if pick != null else []
	var kept_keys := keys.filter(func(k: String) -> bool: return k.begins_with("kept:"))
	var other := String(kept_keys[0]) if not kept_keys.is_empty() else ""
	_ok(pick is MakeShelf and keys.has("own") and not other.is_empty()
		and pick.add(other).is_empty()
		and rows.kept_makes().get("pencil") == PropMakes.chosen({"kept": other.substr(5)}) and dsec.choices("mat") == null,
		"a desk's thing's Choose… offers its own and the props kept, Use playing one (the control: the mat, no role, has none) (%s)" % str(keys))
	dsec.settle()
	rows.free()
	ed.free()


## Thing [param kind] as desk [param rows] draws it ([method DressedTop.of]).
static func _desk_thing(rows: TopRows, kind: String) -> Dictionary:
	for t: Variant in DressedTop.of("desk", rows.top_seed(),
		DressedTop.picks_of("desk", rows.picks()))["things"]:
		if String((t as Dictionary)["kind"]) == kind:
			return t
	return {}
