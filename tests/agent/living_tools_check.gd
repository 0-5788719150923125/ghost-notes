extends Node

## living_tools_check - what lives in an episode, pictured, looked at and refined from its entry ([LivingRows], [LivingDesign],
## [LivingTools]), with an episode of its own:
##
## - its designer is told the figure and what its row has it do, and offered the text's tools and a look;
## - a change that reads as a figure is kept for that row and the playing show told once its conversation is quiet, the other row
##   of the same figure as it was (control); one that does not is said, kept as a draft and changes nothing (control), and put
##   right, it lands;
## - "As it was" gives the row its own figure back;
## - a bird shows the picture of the prop it is, off the section that has it.
##
## With a renderer (GHOST_PROBE_GPU=1) it also writes what it shows to dist/living_look: `list.png`, `whole.png` (its 3D view) and
## the designer's look, and holds that each is drawn.
##
##   tests/run_boot_probe.sh tests/agent/living_tools_check.gd 60

const ROOT := "user://living_tools_check"
const OUT := "dist/living_look"
const FILE := {"distributions": [
	{"key": "deer", "label": "Deer at the wood", "members": [{"thing": "figure_room"}], "layout": {"use": "one"},
		"acts": {"figure": "deer", "does": {"grazes": 2}}},
	{"key": "more", "label": "More deer", "members": [{"thing": "figure_room"}], "layout": {"use": "one"},
		"acts": {"figure": "deer"}},
	{"key": "rabbits", "label": "Rabbits", "members": [{"thing": "figure_room"}], "layout": {"use": "one"},
		"acts": {"figure": "rabbit"}},
	{"key": "squirrels", "label": "Squirrels", "members": [{"thing": "figure_room"}], "layout": {"use": "one"},
		"acts": {"figure": "squirrel"}},
	{"key": "stags", "label": "Stags", "members": [{"thing": "figure_room"}], "layout": {"use": "one"},
		"acts": {"figure": "stag"}},
	{"key": "walkers", "label": "Out walking", "members": [{"thing": "figure_room"}], "layout": {"use": "one"},
		"acts": {"figure": "man_in_boots"}},
	{"key": "gulls", "label": "Gulls", "members": [{"thing": "member_32"}], "layout": {"use": "one"}}],
	"routines": [{"use": "birds_wheeling", "of": "gulls"}]}

var _fails := 0


class Rows:
	extends PlacedRows

	func dir() -> String:
		return ProjectSettings.globalize_path(ROOT)


class Bird:
	extends PropSection

	func rows() -> Array:
		return [{"key": "role:member_3"}, {"key": "role:member_32"}]

	func picture(key: String) -> Variant:
		return Image.create_empty(4, 4, false, Image.FORMAT_RGB8) if key == "role:member_32" else null


func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	_fails += 0 if good else 1


func _ready() -> void:
	AgentsHere.register()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	EpisodeOwn.allow_writes_for_test(ROOT)
	var list := LivingRows.on(null)
	var told := [0]
	var rows := Rows.new()
	rows.tell = func() -> void: told[0] += 1
	list._rows = rows
	list.teller = rows.tell
	var held := ScrollContainer.new()
	held.size = Vector2(460, 900)
	add_child(held)
	held.add_child(list)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.show_file(FILE)
	await get_tree().process_frame

	var chat := list.chat_for("deer")
	var tools: AgentToolset = chat.toolset.call(TextTools.new())
	var offered := tools.list_tools().map(func(t: Dictionary) -> String: return String(t["name"]))
	var prompt := WriterChat.system_of(chat.about.call(), true, chat.rules) + WriterChat.first_message(chat.about.call(),
		String(chat.read_text.call()), "paler", "", "", chat.rules)
	_ok(offered.has("edit") and offered.has("look") and prompt.contains("Deer at the wood")
		and prompt.contains("has it do: grazes") and prompt.contains("\"strokes\"") and prompt.contains("paler")
		and Rules.missing.is_empty(),
		"the designer is told the figure, what it has to do, and offered its tools (%s %s)" % [offered, Rules.missing])
	var made := WriterChat.system_of(list.chat_for("walkers").about.call(), true, chat.rules)
	_ok(made.contains("ITS PIECES") and not made.contains("\"joints\""), "a figure the figure tools made is told by its pieces")

	var was: int = told[0]
	_put(chat, "\"color\": \"#", "\"color\": \"~")
	var fault := String(chat.check.call(String(chat.read_text.call())))
	_ok(fault.contains("color") and list.figure_now("deer") == "deer" and String(chat.read_text.call()).contains("~"),
		"CONTROL: a change that is no figure is said, kept as a draft, and changes nothing (%s)" % fault)
	_put(chat, "\"color\": \"~", "\"color\": \"#")
	var at := String(chat.read_text.call()).find("\"color\": \"#") + 10
	chat.apply.call(at, 7, "#f4f4f4")
	list._freshen("deer")
	_ok(list.figure_now("deer").begins_with("own-") and told[0] == was + 1,
		"put right and changed, it is the row's and the show is told (%s)" % [told])
	_ok(list.figure_now("more") == "deer", "CONTROL: the other row of the same figure is as it was")
	_ok(String(EpisodeOwn.read(rows.dir())["rows"][PlacedRows.OWN_ROW]["deer"]["figure"]["text"]).contains("#f4f4f4")
		and LivingFigures.said(list.figure_now("deer"))["skin"][0]["color"] == "#f4f4f4", "kept with the episode")

	await _looked(list, tools)
	list.put_back("deer")
	_ok(list.figure_now("deer") == "deer" and not rows.tuning().has("deer"), "As it was: its own figure again")

	var s: LivingRows.Shown = list._shown["gulls"]
	_ok(s.picture.texture == null, "CONTROL: a bird no section has shows none")
	var panel := ReadingPanel.new()
	panel.prop_sections = [Bird.new()]
	rows.panel = panel
	list._freshen("gulls")
	_ok(s.at == "role:member_32" and s.picture.texture != null, "a bird shows the prop it is (%s)" % s.at)
	rows.panel = null
	panel.free()

	EpisodeOwn.allow_writes_for_test("")
	Files.remove_tree(ProjectSettings.globalize_path(ROOT))
	print("living_tools_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _put(chat: TalkedOver, old: String, new: String) -> void:
	var text := String(chat.read_text.call())
	chat.apply.call(text.find(old), old.length(), new)


# What is drawn, where there is a renderer.
func _looked(list: LivingRows, tools: AgentToolset) -> void:
	if not PropStudio.can_see():
		return
	DirAccess.make_dir_recursive_absolute(OUT)
	# (a person is half a minute in the building, and is not waited for)
	var till := Time.get_ticks_msec() + 45000
	while Time.get_ticks_msec() < till:
		await get_tree().process_frame
		if list._shown.keys().all(func(k: String) -> bool: return k in ["gulls", "walkers"] or (list._shown[k] as LivingRows.Shown).picture.texture != null):
			break
	for k: String in list._shown:
		_ok(k in ["gulls", "walkers"] or (list._shown[k] as LivingRows.Shown).picture.texture != null, "%s is pictured" % k)
	for i in 40:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OUT.path_join("list.png"))
	var got: Dictionary = await tools.call_tool("look", {})
	_ok((got.get("images", []) as Array).size() == 3, "the designer sees it from three sides")
	for i in (got.get("images", []) as Array).size():
		(got["images"][i] as Image).save_png(OUT.path_join("look_%d.png" % i))
	list.look_at_row("stags")
	for i in 120:
		await get_tree().process_frame
	_ok(list._viewer.held() != null and list._viewer.visible, "a click opens it whole")
	list._viewer._vp.get_texture().get_image().save_png(OUT.path_join("whole.png"))
	list._viewer.hide()
