extends "res://tests/probe_case.gd"

## copies_list_check - a note's copies on its panel ([CopiesList], [CopyEditor], [ScriptWriter]), on a note made in a folder of
## the test's own with copies beside it.
##
##   tests/run_boot_probe.sh tests/ui/copies_list_check.gd 120
##
## - The list has the note's own words first, then each copy beside it, a folder's too; each line says how it is read, and a
##   corpus how many lines it holds. A copy made outside is listed as the folder changes ([FileWatch]).
## - A note that never had a `copies:` block is given none (control: a setting changed gives it one, with that setting).
## - THE DIRECTION IS AN ENTRY TOO, after the copies, marked with its kind in a color of its own, as every entry is (controls:
##   notes are gray, and one voice's and a crowd's differ); it and the rest of the card are selected one at a time. "+ Add" alone
##   adds: a copy, an episode on a show (control: none on a plain note), a direction where there is none, grayed where there is;
##   the panel's own "+" offers no direction. Its × pressed twice takes it off the note (control: once does not).
## - Adding a copy makes a file and opens it; a rename moves the file and its settings, a folder in the name made; a name going
##   out of the folder is refused (control: the file stays where it was).
## - A copy's editor writes its file once the typing rests (control: not before it), takes in a change made outside while
##   nothing waits (control: a change waiting keeps what was typed).
## - On a note's panel, the Contents card lists them, a click on a copy opens a tab of the editor for it, the panel's save carries
##   the block; a copy renamed away closes its tab. The note's own entry is there and selected from the start, with its first
##   lines and its Title, and gives way to a copy selected.
## - ON A SHOW the episodes stand under its copies, on the same card, one entry of them all selected: the open episode's first,
##   with its Title and Hook, written into its plan and no other's; the show's own entry, selected, has its Title and Byline and
##   the episode's lets go (control: no episode's name stands on the show's entry, nor any name on an episode with no plan). An
##   emptied title is refused and put back. No heading
##   stands over them: the ⋯ in the card's title bar takes them off the note and leaves its words.

const ROOT := "user://copies_list_check"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AgentsHere.register()
	get_tree().root.size = Vector2i(1280, 720)
	Files.remove_tree(ROOT)
	var keep := NoteStore.root
	NoteStore.root = ROOT
	var note := NoteStore.create("World", "Hello there.\n")
	var dir := NoteCopies.folder_of(note)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir.path_join("people")))
	Files.write_text(dir.path_join("vendor.md"), "- Fresh fish!\n- Two for one!\n\n# Notes to me\n")
	Files.write_text(dir.path_join("people/guard.md"), "Halt.\n")
	await _list(note, dir)
	await _editor(note, dir)
	await _panel(note, dir)
	var was := Episode.root
	Episode.root = ROOT + "_episodes"
	await _show()
	Files.remove_tree(Episode.root)
	Episode.root = was
	NoteStore.root = keep
	Files.remove_tree(ROOT)
	print("copies_list_check: " + ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _entries(list: CopiesList) -> Array:
	var out: Array = []
	for c in list._box.get_children():
		if c is EntryCard and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _list(note: String, dir: String) -> void:
	print("-- the list")
	var list := CopiesList.new()
	list.note_path = func() -> String: return note
	var opened: Array = []
	list.edit = func(key: String) -> void: opened.append(key)
	var said: Array = []
	list.say = func(line: String) -> void: said.append(line)
	add_child(list)
	await _frames()
	var names: Array = _entries(list).map(func(e: EntryCard) -> String: return e.name_label.text)
	_ok(names.size() == 3 and names[1] == "people/guard" and names[2] == "vendor",
		"the note's own words, then each copy beside it, a folder's too (%s)" % str(names))
	_ok(list.capture() == null, "a note that never had a copies block is given none")
	list.apply({"vendor.md": {"read": "corpus"}})
	await _frames()
	var vendor: EntryCard = _entries(list)[2]
	_ok(vendor.tag() == "one voice" and vendor.line_label.text.contains("2 lines")
		and vendor.line_label.text.contains("8 words"),
		"a corpus says who says it, and how many lines it holds (%s)" % vendor.line_label.text)
	var guard: EntryCard = _entries(list)[1]
	_ok(guard.tag() == "notes" and guard.tint == Card.PAPER and vendor.tint == CopiesList.tint_of("voice"),
		"each is marked with its kind in its kind's color (control: notes are gray)")
	list._setting("vendor.md", "every", 4.0)
	_ok(list.capture() is Dictionary and float(((list.capture() as Dictionary)["vendor.md"] as Dictionary)["every"]) == 4.0,
		"THE CONTROL: a setting changed is in the block")
	Files.write_text(dir.path_join("cook.md"), "Soup.\n")
	await get_tree().create_timer(FileWatch.EVERY + 0.2).timeout
	FileWatch.look()
	await _frames()
	_ok(list.copies().any(func(c: NoteCopies.Copy) -> bool: return c.key == "cook.md"),
		"a copy made outside is listed as the folder changes")
	list._add("Crowd")
	var made: EntryCard = _entries(list).filter(func(e: EntryCard) -> bool: return String(e.get_meta("key")) == "crowd.md")[0]
	var crowd := ((list.capture() as Dictionary)["crowd.md"] as Dictionary)
	_ok(crowd["read"] == "corpus" and Crowd.files().has(crowd["crowd"]) and made.tag() == "crowd" and made.tint
		!= CopiesList.tint_of("voice"),
		"a crowd added is a corpus a crowd says, marked apart from one voice's (%s)" % str(crowd))
	Files.remove(dir.path_join("crowd.md"))
	list.refresh()
	opened.clear()
	list._add("Notes")
	_ok(not (list.capture() as Dictionary).has("notes.md"), "THE CONTROL: notes added are given no settings")
	_ok(FileAccess.file_exists(dir.path_join("notes.md")) and opened == ["notes.md"], "adding a copy makes a file and opens it %s"
		% str(opened))
	list._setting("notes.md", "read", "brief")
	list._rename("notes.md", "people/cook")
	_ok(FileAccess.file_exists(dir.path_join("people/cook.md")) and not FileAccess.file_exists(dir.path_join("notes.md"))
		and String(((list.capture() as Dictionary).get("people/cook.md", {}) as Dictionary).get("read", "")) == "brief",
		"a rename moves the file and its settings, into a folder")
	list._rename("people/cook.md", "../away")
	_ok(FileAccess.file_exists(dir.path_join("people/cook.md")) and said.size() == 1,
		"THE CONTROL: a name going out of the folder is refused, the file where it was (%s)" % str(said))
	list.queue_free()
	await _frames(2)


func _editor(note: String, dir: String) -> void:
	print("-- a copy's editor")
	var copy: NoteCopies.Copy = null
	for c in NoteCopies.read(note, {}):
		if c.key == "people/guard.md":
			copy = c
	var ed := CopyEditor.new(note, copy, "")
	add_child(ed)
	await _frames()
	_ok(ed.text_edit.text == "Halt.\n", "it holds its file")
	ed.text_edit.text = "Halt! Who goes there?\n"
	ed.text_edit.text_changed.emit()
	_ok(FileAccess.get_file_as_string(copy.path) == "Halt.\n", "THE CONTROL: typing is not written while it goes on")
	await get_tree().create_timer(CopyEditor.QUIET_MS / 1000.0 + 0.3).timeout
	_ok(FileAccess.get_file_as_string(copy.path) == "Halt! Who goes there?\n", "written once the typing rests")
	await get_tree().create_timer(1.1).timeout
	Files.write_text(copy.path, "Move along.\n")
	await get_tree().create_timer(FileWatch.EVERY + 0.2).timeout
	FileWatch.look()
	await _frames()
	_ok(ed.text_edit.text == "Move along.\n", "a change made outside is taken in while nothing waits")
	ed.text_edit.text = "Mine.\n"
	ed.text_edit.text_changed.emit()
	await get_tree().create_timer(1.1).timeout
	ed._outside()
	_ok(ed.text_edit.text == "Mine.\n", "THE CONTROL: what is typed is kept while it waits")
	_ok(ed.left().is_empty() and FileAccess.get_file_as_string(copy.path) == "Mine.\n", "left, what waits is written")
	ed.queue_free()
	await _frames(2)


func _panel(note: String, dir: String) -> void:
	print("-- on a note's panel")
	var np := NotePanel.new()
	np.path = note
	add_child(np)
	await _frames(8)
	var writer: ScriptWriter = np._writer
	_ok(writer.copies != null and writer.copies.copies().size() == 5,
		"the Contents card lists the note's copies (%d)" % (writer.copies.copies().size() if writer.copies != null else -1))
	var own := writer.copies.own
	_ok(own.selected and own.open and own.name_label.text == "World" and own.is_ancestor_of(writer._preview)
		and writer.shows_field("title") and not writer.shows_field("byline"),
		"the note's own entry is selected from the start, with its first lines and its Title (control: no Byline on a plain note)")
	var entry: EntryCard = null
	for c in writer.copies.find_children("*", "EntryCard", true, false):
		if (c as EntryCard).name_label.text == "vendor":
			entry = c
	_ok(entry != null and writer._tabs.get_tab_count() == 1, "THE CONTROL: before a click the editor has the note's own alone")
	if entry != null:
		_click(entry)
	await _frames()
	_ok(entry != null and entry.selected and entry.open and writer._tabs.get_tab_count() == 1,
		"a click selects a copy and shows how it is read below, opening no editor")
	await get_tree().create_timer(CopiesList.FOLDS + 0.2).timeout
	_ok(not own.selected and not own.open, "...and the note's own folds, a double click's time after")
	if entry != null:
		_click(entry)
	# (as long as it takes to open, 3 s at most: a loaded machine opens it later than a few frames)
	var until := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < until and writer._tabs.get_tab_count() < 2:
		await get_tree().process_frame
	await _frames()
	var tab := writer._tabs.get_tab_control(writer._tabs.current_tab) as CopyEditor
	_ok(writer._tabs.get_tab_count() == 2 and tab != null and tab.key == "vendor.md" and writer._tabs.tabs_visible,
		"the next opens a tab of the editor for it")
	_ok(not writer._own_find.visible, "...the note's own find stands on its own tab alone")
	writer.copies._setting("vendor.md", "level", -6.0)
	_ok(float(((np._doc_capture().get(NoteCopies.BLOCK, {}) as Dictionary).get("vendor.md", {}) as Dictionary).get("level", 0.0))
		== -6.0, "the panel's save carries the copies block")
	var kept := _entry_of(writer.copies, "people/guard.md")
	Files.write_text(dir.path_join("outside.md"), "Another word or two.\n")
	writer.copies.refresh()
	_ok(kept != null and _entry_of(writer.copies, "people/guard.md") == kept,
		"the list drawn again keeps an entry nothing changed")
	Files.write_text(dir.path_join("people/guard.md"), "Halt there, all of you.\n")
	writer.copies.refresh()
	_ok(_entry_of(writer.copies, "people/guard.md") != kept, "THE CONTROL: one whose words changed is made again")
	var room := Control.new()
	room.set_meta(Comings.ROOM, true)
	writer.copies._box.add_child(room)
	Files.write_text(dir.path_join("people/guard.md"), "Halt there, all of you, at once.\n")
	kept = _entry_of(writer.copies, "people/guard.md")
	writer.copies.refresh()
	_ok(_entry_of(writer.copies, "people/guard.md") != kept and not room.is_queued_for_deletion(),
		"...and drawn again while an entry's room opens, which is left to open")
	room.free()
	writer.copies._rename("vendor.md", "crowd")
	await _frames()
	_ok(writer._tabs.get_tab_count() == 1, "a copy renamed away closes its tab")
	writer._leave()
	_ok(_offered(writer.copies) == {"Notes": true, "Brief": true, "One voice": true, "Crowd": true, "Episode's crowd": false,
		"Direction": Components.cannot_attach("direction", ["copies"]).is_empty()},
		"+ Add offers each kind of copy and a direction (control: no episode on a plain note) %s" % str(_offered(writer.copies)))
	_ok(not Components.offered(["copies"]).has("direction"), "the panel's own + offers no direction")
	np.queue_free()
	await _frames(4)


func _show() -> void:
	print("-- on a show")
	for s: int in [1, 2]:
		var made := Episode.open("world", s, "table")
		made.write_json("plan", {"episode_title": "Night %d" % s, "hook": "Hook %d" % s})
		Files.write_text(made.file_of("script"), "A few words.\n")
	var note := NoteStore.create("Show", "What the show is.\n", {"table": {"show": "world", "seed": 1},
		"direction": {"text": "Make it rain."}})
	var ed := ReadingPanel.new()
	ed.workspace = "table"
	ed.note_path = note
	ed._build_panel()
	ed._doc._on_picked(note)
	ed.remove_child(ed._panel)
	add_child(ed._panel)
	await _frames(8)
	var show: EpisodesCard = ed._block_cards["table"]
	var own := ed._writer.copies.own
	_ok(Card.holding(show) == Card.holding(own) and own.global_position.y < show.global_position.y,
		"the episodes stand under the show's words, on one card")
	var one := _episode(show, 1)
	var names := _names_on(one)
	_ok(one.selected and names != null and (names.boxes["episode"] as LineEdit).text == "Night 1" and not own.selected,
		"the open episode's entry is the one selected, its Title on it")
	_ok(ed._writer.shows_field("title") and ed._writer.shows_field("byline") and not ed._writer.shows_field("episode")
		and not ed._writer.shows_field("hook"), "THE CONTROL: the show's own entry has its Title and Byline, and no episode's")
	var used := one.find_children("*", "UsedList", true, false)
	var plan := (used[0] as UsedList).get_node_or_null("plan") as EntryCard if not used.is_empty() else null
	_ok(plan != null, "the open episode says how it was made, its plan first")
	if plan != null:
		_click(plan)
		await _frames()
		var forms := plan.find_children("*", "SchemaForm", true, false)
		_ok(plan.open and one.open and forms.size() == 1 and (forms[0] as SchemaForm).read_only
			and not (forms[0] as SchemaForm).rows.is_empty(), "...its settings shown, none to be changed")
	var dirn: DirectionCard = ed._block_cards["direction"]
	var says := dirn.entry
	_ok(says != null and says.name_label.text == "Direction" and says.line_label.text.begins_with("3 words")
		and own.global_position.y < says.global_position.y and says.global_position.y < show.global_position.y,
		"the Direction is an entry between the note's words and the episodes (%s)"
			% (says.line_label.text if says != null else ""))
	_ok(says.tint == CopiesList.tint_of("direction") and one.tint == _episode(show, 2).tint and one.tint != says.tint
		and own.tag() == "brief" and own.tint != says.tint and own.tint != one.tint
		and says.tag() == "direction" and one.tag() == "episode",
			"each marked with its kind in its own color, the episodes all in theirs")
	_ok(own.file() == says.file() and own.file().ends_with(".md") and one.file().ends_with("/1/script.md")
		and not EntryCard.new("No file").file().ends_with(".md"),
		"each says the markdown file it is kept in (%s, %s)" % [own.file(), one.file()])
	_click(says)
	await get_tree().create_timer(CopiesList.FOLDS + 0.2).timeout
	_ok(says.selected and says.open and not own.selected and not _episode(show, 1).selected and not dirn._field.editing(),
		"a click selects it alone, opening nothing")
	_click(says)
	_ok(dirn._field.editing(), "the next opens what it is written in")
	dirn._field._leave()
	ed._writer.copies.refresh()
	await _frames()
	_ok(is_instance_valid(says) and says.selected and dirn.text() == "Make it rain.", "the list drawn again leaves it as it is")
	var adds := _offered(ed._writer.copies)
	_ok(adds.keys() == ["Notes", "Brief", "One voice", "Crowd", "Episode's crowd", "Episode", "Direction"]
		and adds["Episode's crowd"] and adds["Episode"]
		and not adds["Direction"]
		and ed._writer.copies.add.get_parent() == ed._writer._row and ed._writer._row.get_index() == 0,
		"one + Add in the row over it all offers each kind a show has (control: no chapter), a second direction grayed %s"
			% str(adds))
	_click(own)
	await get_tree().create_timer(CopiesList.FOLDS + 0.2).timeout
	one = _episode(show, 1)
	_ok(own.selected and own.open and not one.selected and not one.open and one.line_label.text.ends_with("open now"),
		"the show's own selected, the episode's folds and says it is the one open (%s)" % one.line_label.text)
	_click(one)
	await _frames()
	_ok(_episode(show, 1).selected and not own.selected and show._script_window == null,
		"a click selects it again, opening no script")
	_click(_episode(show, 2))
	await _frames()
	_ok(show._episode.seed == 2 and _episode(show, 2).selected and _episode(show, 1).open,
		"a click on another opens that episode, the one left still open a double click's time")
	var left := _names_on(_episode(show, 1))
	(left.boxes["hook"] as LineEdit).text = "Another hook"
	left.commit("hook")
	names = _names_on(_episode(show, 2))
	(names.boxes["episode"] as LineEdit).text = "The Second Night"
	names.commit("episode")
	var first: Dictionary = Episode.open("world", 1, "table").read_json("plan")
	var second: Dictionary = Episode.open("world", 2, "table").read_json("plan")
	_ok(first["hook"] == "Another hook" and first["episode_title"] == "Night 1" and second["episode_title"] == "The Second Night"
		and second["hook"] == "Hook 2" and ed.export_name() == "The Second Night",
		"each entry's names are written into its own episode, and no other's")
	(names.boxes["episode"] as LineEdit).text = " "
	names.commit("episode")
	_ok((names.boxes["episode"] as LineEdit).text == "The Second Night" and ed._writer._note.text.contains("needs a title"),
		"an emptied title is refused, put back, and the card says why")
	show._new_episode()
	await _frames()
	var fresh := _episode(show, show._episode.seed)
	_ok(fresh.selected and _names_on(fresh) == null and fresh.name_label.text == "Not made yet",
		"THE CONTROL: an episode with no plan has no name to edit, and says so")
	var took: Array = []
	ed.reopen = func(p: String) -> void: took.append(p)
	says._x_pressed()
	_ok(took.is_empty() and NoteStore.blocks_of(note).has("direction"),
		"THE CONTROL: the Direction's × pressed once takes nothing")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await _frames(20)
			get_tree().root.get_texture().get_image().save_png(a.trim_prefix("--shot="))
	var bar := ed._panel.find_child("Menu_table", true, false) as MenuButton
	_ok(bar != null and not ed._writer.is_ancestor_of(bar) and ed._writer.find_child("Head_*", true, false) == null,
		"the episodes stand under no heading, what can be done with them in the card's title bar")
	var pop := bar.get_popup()
	pop.about_to_popup.emit()
	_ok(not pop.is_item_disabled(pop.get_item_index(2)), "their menu detaches them")
	pop.id_pressed.emit(2)
	await _frames()
	var asks := ed._panel.get_parent().find_children("*", "ConfirmationDialog", true, false)
	_ok(asks.size() == 1 and took.is_empty(), "which asks first")
	if asks.size() == 1:
		(asks[0] as ConfirmationDialog).confirmed.emit()
	_ok(took == [note] and not NoteStore.blocks_of(note).has("table")
		and FileAccess.get_file_as_string(note).contains("What the show is.")
			and DirAccess.dir_exists_absolute(Episode.folder("world", 1)),
		"then takes them off the note, its words and the episodes' folders left as they are")
	ed._panel.queue_free()
	ed.free()
	await _frames(4)


func _episode(show: EpisodesCard, seed: int) -> EntryCard:
	for e in show._list.get_children():
		if int(e.get_meta("seed")) == seed:
			return e as EntryCard
	return null


func _names_on(e: EntryCard) -> NameRows:
	for c in e.options.get_children():
		if c is NameRows:
			return c as NameRows
	return null


func _click(e: EntryCard) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	e._pressed(ev)


## What "+ Add" lists on [param list]: each -> whether it can be picked.
func _offered(list: CopiesList) -> Dictionary:
	list._list_offers()
	var pop := list.add.get_popup()
	var out := {}
	for i in pop.item_count:
		out[pop.get_item_text(i)] = not pop.is_item_disabled(i)
	return out


func _entry_of(list: CopiesList, key: String) -> EntryCard:
	for c in list._box.get_children():
		if c is EntryCard and String(c.get_meta("key")) == key and not c.is_queued_for_deletion():
			return c
	return null
