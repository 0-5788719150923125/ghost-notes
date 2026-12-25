extends Node

## panel_fit_check - that a mode's control panel cannot put a control where nobody can reach it.
##
##   tests/run_boot_probe.sh tests/ui/panel_fit_check.gd 120
##
## Holds, on every panel and at every window height in a sweep:
## - the panel is inside the window, and scrolled to the bottom the last row is inside the panel's own
##   rectangle (either half alone passes on a broken panel);
## - its title row stays pinned: "?" and "‹" are in view scrolled to the bottom;
## - a panel that fits is unchanged: it does not stretch to fill the window;
## - it keeps its declared width: checked on every panel, the Cards one holding real long titles;
## - nothing on a card scrolls of its own ([TextField]): what would take the wheel from the panel, found
##   by walking what is on the cards (a window is a place of its own);
## - a show lists its episodes as entries: a click on one opens it and its script, and its × pressed twice takes it away
##   (control: pressed once, it is still there); the trash is a plain delete here, so the author's never fills;
## - a Refine opened from one of its cards docks beside the cards, inside the panel ([RefineDock]): the panel widens by it and
##   stands the window's height, and folded it narrows back to its own width and its short height (control: a three-row panel
##   with none docked is short).
##
## Controls that must fail: a bare PanelContainer holding the same VBox must overflow at a height where
## the SidePanel does not; an episode's entry sized to its whole title must ask for more
## than the panel has; a box planted on a panel must be found.

const SidePanel_ := preload("res://src/ui/side_panel.gd")

## Window heights to sweep. The viewport is 1.5x these (the project stretches content), so assertions
## are made against the viewport's own rect.
const HEIGHTS := [1920, 1080, 720]

var _fails: Array = []
var _ed: ReadingPanel
var _cards: ReadingPanel
var _show: EpisodesCard        # the Cards panel's episode
var _letter: ReadingPanel     # a Letter note's panel: its sketches' long words, its pictures


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# Built by hand and reparented: _ready would start the voice host, and the panel has to be in the tree to have a viewport.
	_ed = ReadingPanel.new()
	_ed._build_panel()
	_ed.remove_child(_ed._panel)
	add_child(_ed._panel)
	_ed.remove_child(_ed._cast._repace_timer)
	add_child(_ed._cast._repace_timer)

	_cards = ReadingPanel.new()
	_cards.workspace = "table"
	_cards._build_panel()
	_show = _cards._block_cards["table"]
	_cards.remove_child(_cards._panel)
	add_child(_cards._panel)
	_cards.remove_child(_cards._cast._repace_timer)
	add_child(_cards._cast._repace_timer)
	_cards_episodes()
	# A Letter's, read off a note that has one (a fixture, read and never written)
	_letter = ReadingPanel.new()
	_letter.note_path = "res://tests/fixtures/letter_note.md"
	_letter._build_panel()
	_letter.remove_child(_letter._panel)
	add_child(_letter._panel)
	_letter.remove_child(_letter._cast._repace_timer)
	add_child(_letter._cast._repace_timer)
	var format_card: Object = _letter._block_cards.get("format")
	var letter_card: Object = format_card.call("own") if format_card != null else null
	if letter_card != null:
		# (the Letter's sketches are its sketch step's: the script it last listed them from, and the list)
		var step: Object = letter_card.get("_step")
		step.set("_seen", FileAccess.get_file_as_string(_letter.note_path))
		step.set("listed", WrittenScript.sketches(String(step.get("_seen"))))
		# The note's pictures are a card of their own beside it ([PicturesCard]): its list, as the reading hands it the words
		var pictures: Object = _letter._block_cards.get("illustrations")
		if pictures != null:
			pictures.call("set_script_text", FileAccess.get_file_as_string(_letter.note_path))
	_ok(letter_card != null, "a Letter note's panel has the Format card, the Letter's rows on it")
	# a voice list as the host fills it - its longest name is what a picker sized to its items
	# would be as wide as
	for e: Variant in [_ed, _cards, _letter]:
		(e as ReadingPanel)._cast.voice_pick.add_item("libritts high  (downloads)")
		(e as ReadingPanel)._cast.voice_pick.add_item("en_GB southern english female format  (downloads)")

	await _check_fits("Generative", _ed._panel)
	await _check_fits("Cards", _cards._panel)
	await _check_fits("Letter", _letter._panel)
	await _check_width("Generative", _ed._panel)
	await _check_width("Cards", _cards._panel)
	await _check_width("Letter", _letter._panel)
	await _check_long_items_would_widen()
	await _check_episode_entry_follows()
	await _check_episode_entries()
	await _check_rows_named()
	await _check_short_panel_is_not_stretched()
	await _check_refine_docks()
	await _check_the_old_arrangement_overflows()
	await _check_wheel_skips_sliders(_ed._panel)
	for pair: Variant in [["Generative", _ed._panel], ["Cards", _cards._panel],
			["Letter", _letter._panel]]:
		var found := _scrollers_in((pair[1] as SidePanel).body)
		_ok(found.is_empty(), "the %s panel has %d thing(s) scrolling on a card: %s" % [pair[0], found.size(), found.slice(0, 5)])
	var planted := TextEdit.new()
	(_ed._panel as SidePanel).body.add_child(planted)
	_ok(_scrollers_in((_ed._panel as SidePanel).body) == [planted], "CONTROL: a box planted on a panel was not found")
	planted.free()

	_ed._panel.queue_free()
	_cards._panel.queue_free()
	_letter._panel.queue_free()
	_ed.free()
	_cards.free()
	_letter.free()
	if _fails.is_empty():
		print("panel_fit_check: ALL OK")
		get_tree().quit()
		return
	for f: Variant in _fails:
		print("panel_fit_check: FAIL - ", f)
	print("panel_fit_check: %d FAILED" % _fails.size())
	get_tree().quit(1)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails.append(what)


## The wheel is the panel's: every slider on a real panel, and one added after the panel is built (as a
## voice tab adds them), is drag-only. Asserted on the flag the engine reads, since a wheel event pushed
## through the viewport in a headless probe never reaches a slider.
func _check_wheel_skips_sliders(panel: SidePanel_) -> void:
	var late := HSlider.new()
	late.max_value = 100.0
	late.value = 50.0
	panel.body.add_child(late)
	await _settle()
	var sliders: Array = panel.find_children("*", "Slider", true, false)
	_ok(sliders.size() > 5, "found only %d sliders on the panel" % sliders.size())
	var loose: Array = []
	for sl: Variant in sliders:
		if (sl as Slider).scrollable:
			loose.append((sl as Slider).name)
	_ok(loose.is_empty(), "%d slider(s) still take the wheel: %s" % [loose.size(), loose.slice(0, 5)])
	late.queue_free()


## What would scroll of its own under [param root], a window of its own left out.
func _scrollers_in(root: Node) -> Array:
	var out: Array = []
	for c in root.get_children():
		if c is Window:
			continue
		if c is ScrollContainer or c is TextEdit or c is ItemList or c is Tree \
				or (c is RichTextLabel and (c as RichTextLabel).scroll_active and not (c as RichTextLabel).fit_content):
			out.append(c)
		out.append_array(_scrollers_in(c))
	return out


## Six frames, then until every panel's cards have come and opened ([method PanelDeck.settled]): a card opens downward over a
## moment, so a panel measured sooner is still growing. At most 3 s, measured.
func _settle() -> void:
	for i in 6:
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3000 and get_tree().root.find_children("*", "SidePanel", true, false).any(
			func(n: Node) -> bool: return not (n as SidePanel)._deck.settled()):
		await get_tree().process_frame


## The two halves, at every height: the panel is inside the window, and every row can be scrolled into it.
func _check_fits(name: String, panel: SidePanel_) -> void:
	var overflowed := false
	for h: Variant in HEIGHTS:
		get_tree().root.size = Vector2i(1280, int(h))
		await _settle()
		var vp := get_viewport().get_visible_rect().size
		var bottom: float = panel.position.y + panel.size.y
		_ok(bottom <= vp.y + 1.0,
			"%s at window %d: the panel ends at %.0f in a %.0f-tall viewport - %.0f px of it "
			% [name, h, bottom, vp.y, bottom - vp.y] + "is off the bottom")

		var bar: ScrollBar = panel._scroll.get_v_scroll_bar()
		var hidden: float = maxf(0.0, bar.max_value - bar.page)
		var wants: float = panel.body.get_combined_minimum_size().y
		if wants <= vp.y - panel.position.y - SidePanel_.MARGIN:
			continue        # it fits outright at this height; nothing to reach for
		overflowed = true
		_ok(hidden > 0.0,
			"%s at window %d: the content wants %.0f px in %.0f of room and the panel "
			% [name, h, wants, vp.y] + "cannot scroll at all - those rows are unreachable")
		# ...and scrolling really brings the last row in: the row has to end up inside the panel's own rectangle. From the top: a
		# panel at its end as the window shrinks follows the end ([PanelDeck]).
		panel._scroll.scroll_vertical = 0
		await _settle()
		var first_was: float = (panel.body.get_child(0) as Control).global_position.y
		panel._scroll.scroll_vertical = int(bar.max_value)
		await _settle()
		var last: Control = panel.body.get_child(panel.body.get_child_count() - 1)
		var row: Rect2 = last.get_global_rect()
		var view: Rect2 = panel._scroll.get_global_rect()
		_ok(row.position.y >= view.position.y - 1.0 and row.end.y <= view.end.y + 1.0,
			"%s at window %d: scrolled to the bottom, the last row sits at %.0f..%.0f "
			% [name, h, row.position.y, row.end.y]
			+ "outside the %.0f..%.0f the panel shows" % [view.position.y, view.end.y])
		# The bar has clear space beside it: clearance is measured rather than non-overlap, since a
		# ScrollContainer reserves the bar's width and the content already stops at the bar's left edge.
		# The header stays: scrolled to the bottom, the title row with its "?" and "‹" is still inside the
		# panel, above the scrolled body - and the body's first row, the control, has moved under it
		var head: Control = panel._head.get_child(0) if panel._head.get_child_count() > 0 else null
		_ok(head != null, "%s: no title row is pinned over the body" % name)
		if head != null:
			var hr: Rect2 = head.get_global_rect()
			_ok(hr.position.y >= panel.get_global_rect().position.y - 1.0 and hr.end.y <= view.position.y + 1.0
				and head.is_visible_in_tree(),
				"%s at window %d: scrolled down, the title row is at %.0f..%.0f, not over the body at %.0f"
					% [name, h, hr.position.y, hr.end.y, view.position.y])
			_ok(head.find_children("*", "Button", true, false).any(func(b: Node) -> bool: return (b as Button).text == "?"),
				"%s: the pinned row has no \"?\"" % name)
		# by all there was to scroll, not out of view: a panel only a little too tall has its first row still showing at the
		# bottom
		var top_row: Control = panel.body.get_child(0)
		_ok(absf(first_was - top_row.global_position.y - hidden) < 2.0,
			"control: %s at window %d: scrolled to the bottom, the body's first row moved %.0f px of the %.0f there were"
			% [name, h, first_was - top_row.global_position.y, hidden])
		var bar_rect: Rect2 = bar.get_global_rect()
		var content: Rect2 = panel.body.get_global_rect()
		_ok(bar.visible, "the control is wrong - the bar is not showing, so there is nothing "
			+ "for the content to be crowded by")
		var gap: float = bar_rect.position.x - content.end.x
		_ok(gap >= SidePanel_.GUTTER - 1.0,
			"%s at window %d: only %.0f px between the last column of text and the scrollbar "
			% [name, h, gap] + "(want at least %.0f)" % SidePanel_.GUTTER)
		panel._scroll.scroll_vertical = 0
		await _settle()
	if not overflowed:
		print("panel_fit_check: note - %s fitted at every height swept; only the containment "
			% name + "half was exercised")


## A panel that fits is unchanged: it must not become a full-height sidebar.
func _check_short_panel_is_not_stretched() -> void:
	get_tree().root.size = Vector2i(1280, 1920)
	await _settle()
	var panel: SidePanel_ = SidePanel_.new(380.0)
	add_child(panel)
	for i in 3:
		var l := Label.new()
		l.text = "row %d" % i
		l.custom_minimum_size = Vector2(0, 24)
		panel.body.add_child(l)
	await _settle()
	var vp := get_viewport().get_visible_rect().size
	_ok(panel.size.y < vp.y * 0.5,
		"a three-row panel was stretched to %.0f px in a %.0f-tall viewport - the fit is "
		% [panel.size.y, vp.y] + "filling the window instead of bounding it")
	_ok(panel.size.y >= SidePanel_.MIN_HEIGHT - 1.0,
		"a three-row panel collapsed to %.0f px, below the %.0f floor"
		% [panel.size.y, SidePanel_.MIN_HEIGHT])
	panel.queue_free()


func _check_refine_docks() -> void:
	get_tree().root.size = Vector2i(1280, 1920)
	await _settle()
	var panel: SidePanel_ = SidePanel_.new(380.0)
	add_child(panel)
	var row := Button.new()
	row.text = "Refine…"
	panel.body.add_child(row)
	await _settle()
	var short := panel.size
	var refine := TextRefine.new(WriterChat.at(TextRefine.folder_for("", "panel_fit_dock")), "a sound")
	panel.body.add_child(refine)
	_ok(refine.toggle(row, row), "a Refine on one of the panel's cards opens docked")
	await _settle()
	var vp := get_viewport().get_visible_rect().size
	_ok(refine.get_parent() != panel.body and panel.is_ancestor_of(refine) and refine.global_position.x
		>= panel.body.global_position.x + panel.body.size.x - 1.0,
		"it stands beside the cards, inside the panel (refine at %s, cards end at %.0f)"
			% [refine.global_position, panel.body.global_position.x + panel.body.size.x])
	_ok(absf(panel.size.x - (short.x + RefineDock.WIDTH + 10.0)) < 2.0 and panel.size.y > vp.y * 0.8,
		"the panel widens by it and stands the window's height (%s, was %s)" % [panel.size, short])
	_ok(not refine.toggle(row, row), "pressed again it folds away")
	await _settle()
	_ok(absf(panel.size.x - short.x) < 1.0 and panel.size.y < vp.y * 0.5,
		"folded, the panel is its own width and short again (%s, was %s)" % [panel.size, short])
	panel.queue_free()


## The control: the retired arrangement (a bare PanelContainer) given the same content, at the same
## height. It must overflow, or the sweep above runs in a window that was always big enough.
func _check_the_old_arrangement_overflows() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	await _settle()
	var old := PanelContainer.new()
	old.position = Vector2(16, 16)
	old.custom_minimum_size = Vector2(380, 0)
	add_child(old)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	old.add_child(box)
	# The same number of rows the Generative panel carries, at a representative height - the rows inside its cards counted as
	# rows.
	var rows := 0
	for c in _ed._panel.body.get_children():
		rows += _rows_in((c as Card).body) if c is Card else 1
	for i in rows:
		var l := Label.new()
		l.text = "row %d" % i
		l.custom_minimum_size = Vector2(360, 30)
		box.add_child(l)
	old.size = old.get_combined_minimum_size()
	await _settle()
	var vp := get_viewport().get_visible_rect().size
	var bottom := old.position.y + old.size.y
	_ok(bottom > vp.y,
		"the control is wrong - a bare PanelContainer with %d rows ended at %.0f inside a "
		% [box.get_child_count(), bottom] + "%.0f-tall viewport, so it never overflowed and "
		% vp.y + "the sweep above proves nothing")
	print("panel_fit_check: control - the retired arrangement ends at %.0f in a %.0f viewport"
		% [bottom, vp.y])
	old.queue_free()


## A card's rows as a flat list: a shared card's own node (the Look, the Format, the bookends, the Voice)
## counts its rows, not itself.
func _rows_in(body: Control) -> int:
	var n := 0
	for r in body.get_children():
		n += _rows_of(r) if (r is FormatCard or r is FacetCard or r is FacetList or r is VoiceCard) else 1
	return n


## A card's rows, each row of a form on it counted ([SchemaForm]).
func _rows_of(card: Node) -> int:
	var n := 0
	for c in card.get_children():
		n += c.get_child_count() if c is SchemaForm else 1
	return n


## Two episodes on disk, under a root of the test's own, with titles as long as a writer makes them, and
## the Cards panel pointed at them - its episode list and its rows then hold them.
func _cards_episodes() -> void:
	Episode.root = "user://panel_fit_check_cards"
	for seed: Variant in [11, 12]:
		var ep := Episode.open("fit-check", seed)
		ep.write_json("plan", {"episode_title": "Why You Keep Waking Up At 4AM (And What The Universe Is "
			+ "Trying To Tell You - It Is Usually Your Bladder) #%d" % seed,
			"spread": {"positions": [{"name": "Past"}, {"name": "Present"}, {"name": "Future"}]}})
	_show._knobs["show"] = "fit-check"
	_show._knobs["seed"] = 11
	_show._open_episode()


## At its declared width, whatever its rows hold and whatever its buttons say (Play is "Resume ●" while a
## stale reading is paused, the widest it gets). A failure names what is too wide.
func _check_width(name: String, panel: SidePanel_) -> void:
	get_tree().root.size = Vector2i(1280, 1080)
	var go: Button = null
	for b in panel.find_children("*", "Button", true, false):
		if (b as Button).text == "Play":
			go = b
	if go != null:
		go.text = "Resume ●"
	await _settle()
	var w := panel.get_combined_minimum_size().x
	var names := PackedStringArray()
	for c: Variant in SidePanel_.overwide(panel):
		names.append("%s (%d px)" % [SidePanel_.describe(c as Control), int((c as Control).get_combined_minimum_size().x)])
	_ok(w <= panel.custom_minimum_size.x + 0.5, "%s: the panel is %.0f px wide, not %.0f - %s"
		% [name, w, panel.custom_minimum_size.x, ", ".join(names)])
	if go != null:
		go.text = "Play"


## The episode's entry follows its plan: an episode made while it was open shows as made, not "Not made yet",
## and stands out as the one open. The control is the entry before the panel looks again - the stale one.
func _check_episode_entry_follows() -> void:
	var fresh := Episode.open("fit-check", 13)
	Files.remove(fresh.file_of("plan"))       # a run before this one made it
	_show._knobs["seed"] = 13
	_show._open_episode()
	var entry := _episode_entry(13)
	_ok(entry != null and entry.name_label.text == "Not made yet" and entry.selected,
		"a fresh episode is listed as not made yet, the one open (%s)" % (entry.name_label.text if entry != null else "missing"))
	Episode.open("fit-check", 13).write_json("plan", {"episode_title": "Made While You Watched",
		"spread": {"positions": [{"name": "Past"}]}})
	_ok(_episode_entry(13).name_label.text == "Not made yet", "control: the entry is stale until the panel looks again")
	_show._refresh()
	entry = _episode_entry(13)
	_ok(entry != null and entry.name_label.text == "Made While You Watched" and entry.selected
		and entry.line_label.text.begins_with("#13"),
		"its entry takes the title once the plan lands (%s)" % (entry.name_label.text if entry != null else "missing"))
	Files.remove(fresh.file_of("plan"))
	_show._knobs["seed"] = 11
	_show._open_episode()


## A click on an episode's entry opens that episode, and the next its script; its × pressed twice takes it off the list and the
## disk.
func _check_episode_entries() -> void:
	for s: int in [21, 22]:
		var ep := Episode.open("fit-check", s)
		ep.write_json("plan", {"episode_title": "Listed %d" % s, "spread": {"positions": [{"name": "Past"}]}})
		Files.write_text(ep.file_of("script"), "Words of episode %d.\n" % s)
	_show._fill_list()
	var entry := _episode_entry(21)
	_ok(entry != null and _show._episode.seed != 21, "CONTROL: episode 21 is listed, and another is open")
	if entry == null:
		return
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	entry._pressed(press)
	await _settle()
	entry = _episode_entry(21)
	_ok(_show._episode.seed == 21 and entry != null and entry.selected
		and (_show._script_window == null or not _show._script_window.visible),
		"a click on its entry opens episode 21, selected, and no editor")
	if entry == null:
		return
	entry._pressed(press)
	await _settle()
	_ok(_show._episode.seed == 21 and _show._script_window != null and _show._script_window.visible,
		"the next opens its script")
	if _show._script_window != null:
		_show._script_window.hide()
	Episode.discard = Files.remove_tree
	var doomed := Episode.folder("fit-check", 22)
	entry = _episode_entry(22)
	_ok(entry != null and entry.line_label.text == "#22 · 4 words", "its entry counts its script's words (%s)"
		% (entry.line_label.text if entry != null else "missing"))
	if entry != null:
		entry._x_pressed()
		_ok(DirAccess.dir_exists_absolute(doomed) and _episode_entry(22) != null,
			"CONTROL: its × pressed once takes nothing away")
		entry._x_pressed()
		await _settle()
	_ok(not DirAccess.dir_exists_absolute(doomed) and _episode_entry(22) == null and _show._episode.seed == 21,
		"pressed again, episode 22 is gone from the disk and the list, and the open one stays")
	Episode.discard = Callable()
	Files.remove_tree(Episode.folder("fit-check", 21))
	_show._knobs["seed"] = 11
	_show._open_episode()


## The entry of episode [param seed], null where it lists none.
func _episode_entry(seed: int) -> EntryCard:
	for e: Node in _show._list.get_children():
		if e is EntryCard and int(e.get_meta("seed", -1)) == seed:
			return e
	return null


## The rows are what the episode has, called what its producer calls them: the plan's own word names each
## beat's row, with the beat's name beside it; the draw's row is there only where cards are drawn, and the
## work's only where there is work - and the panel keeps its width with a long word. The control: a plan
## that names no word has its cards' rows called Card.
func _check_rows_named() -> void:
	var pipe: PipelineCard = _cards.pipeline()
	var titles := func() -> Array:
		pipe.refresh()
		return pipe.names() + pipe.group_names()
	var text_of := func(title: String) -> String:
		pipe.refresh()
		for s: Variant in pipe.listed():
			if title in (s as PipelineSection).rows().map(func(r: PipelineRow) -> String: return r.group):
				return (s as PipelineSection).group_said(title)
		return ""
	var ep := Episode.open("fit-check", 14)
	ep.write_json("plan", {"episode_title": "Brewed", "beat_word": "Ingredient",
		"spread": {"positions": [{"name": "The Last-Light Base"}, {"name": "The Heart of the Brew"}]}})
	_show._knobs["seed"] = 14
	_show._open_episode()
	var got: Array = titles.call()
	_ok(got.has("Ingredient 1") and got.has("Ingredient 2") and got.has("Draw") and not got.has("Card 1") and not got.has("Work"),
		"a plan's word names its beats' rows, and no work has no Work row: %s" % str(got))
	_ok(String(text_of.call("Ingredient 1")).begins_with("The Last-Light Base"), "a beat's row shows its name: %s"
		% text_of.call("Ingredient 1"))
	await _check_width("Cards (rows named by the plan)", _cards._panel)
	ep.write_json("plan", {"episode_title": "Painted", "staging": {"source": "none"},
		"spread": {"positions": [{"name": "The Base Coat", "work": "the white goes on"}]}})
	got = titles.call()
	_ok(got.has("Beat 1") and got.has("Work") and not got.has("Draw"),
		"a show with no cards has no Draw row, and its work a Work row: %s" % str(got))
	ep.write_json("plan", {"episode_title": "Read", "spread": {"positions": [{"name": "Past"}]}})
	got = titles.call()
	_ok(got.has("Card 1") and not got.has("Ingredient 1") and not got.has("Beat 1"),
		"the control: a plan of cards naming no word has Card rows: %s" % str(got))
	Files.remove(ep.file_of("plan"))
	_show._knobs["seed"] = 11
	_show._open_episode()


## An episode's entry sized to its whole title pushes no panel out ([HeldWidth]). The control: it asks for more than the panel
## has.
func _check_long_items_would_widen() -> void:
	var longest: EntryCard = null
	for e: Node in _show._list.get_children():
		if e is EntryCard and (longest == null or (e as EntryCard).name_label.text.length() > longest.name_label.text.length()):
			longest = e
	_ok(_show._list.get_child_count() >= 2 and longest != null and longest.name_label.text.length() > 80,
		"the control is wrong - the Cards episode list holds %d entries, not the long titles" % _show._list.get_child_count())
	if longest == null:
		return
	longest.name_label.clip_text = false
	longest.name_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	var asks := longest.get_combined_minimum_size().x
	var wide := _cards._panel.custom_minimum_size.x
	_ok(asks > wide + 50.0, "the control is wrong - an episode's entry sized to its whole title asks for %.0f px" % asks)
	await _settle()
	var w := _cards._panel.get_combined_minimum_size().x
	_ok(w < wide + 0.5, "an episode's entry that asks for %.0f px made the Cards panel %.0f px" % [asks, w])
	longest.name_label.clip_text = true
	longest.name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	await _settle()
