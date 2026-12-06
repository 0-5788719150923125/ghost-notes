extends Node

## Smoke test for the picture settings in the Generative panel - the Format card's Format picker, the film controls and the Look
## filters: builds the whole panel and reads the controls back. A table show's Format card offers Table's formats alone and keeps
## its pick in its block, never the remembered format (the control: a reading's offers neither); at the desk the Desk's own rows
## stand and keep its things in the block, its light the Environment's (the control: at its table, none), and a pick from one to
## the other opens the note again around its rows. Restores the setting it found and flushes that restore to disk (the debounce
## would not land before the check quits).
##
## Run: tests/run_boot_probe.sh tests/format/format_pick_check.gd 90

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var fails := 0
	# The Director must hold what the file says, not whatever it happens to hold. Asked before the panel is built:
	# the panel applies the last chapter's format block, and every note resets the show, so the file holds the last
	# note's format.
	var on_disk := ConfigFile.new()
	if on_disk.load(Settings.PATH) == OK:
		var want := String(on_disk.get_value("director", "format", on_disk.get_value("director", "vehicle", "full")))
		if Director.format != want:
			print("format_pick_check: FAILED - file says '%s' but Director holds '%s' (autoload order?)"
				% [want, Director.format])
			fails += 1
	var ed := ReadingPanel.new()
	add_child(ed)
	await get_tree().process_frame
	# The format is a card (next/notes.md step 5): its controls, and the rows that follow the format - the card's
	# and the panel's own (the Ink) - asked of both
	var pic: FormatCard = ed._block_cards.get("format")
	var rows := {}
	for owner_rows: Variant in [ed._format_rows, pic._format_rows]:
		for tag: Variant in owner_rows:
			(rows.get_or_add(tag, []) as Array).append_array(owner_rows[tag])
	var opt: OptionButton = pic._format_pick
	if opt == null:
		print("format_pick_check: FAILED - the picker was never built")
		fails += 1
	else:
		# what a picker offers: every format no component owns (a row's `mode`; the table is the Table's, pinned for
		# its sessions) - the Letter and the Dispatch desk among them
		var keys: Array = Format.pickable()
		print("format_pick_check: %d items, selected %d (%s)" % [
			opt.item_count, opt.selected, opt.get_item_text(maxi(0, opt.selected))])
		if opt.item_count != keys.size():
			print("format_pick_check: FAILED - %d items for %d pickable media" % [
				opt.item_count, keys.size()])
			fails += 1
		if opt.get_item_text(maxi(0, opt.selected)) != Registry.label(Format.REGISTRY, Director.format):
			print("format_pick_check: FAILED - selection does not show the live setting '%s'" % Director.format)
			fails += 1
		# and that choosing one actually reaches the Director
		var was := Director.format
		var other := ""
		for k: Variant in keys:
			if String(k) != was:
				other = String(k)
				break
		opt.item_selected.emit(keys.find(other))
		if Director.format != other:
			print("format_pick_check: FAILED - selecting '%s' left Director.format at '%s'" % [other, Director.format])
			fails += 1
		else:
			print("format_pick_check: selecting '%s' set Director.format" % other)
		# Leave the author's setting alone, and flush it: set_format only marks the config dirty and the write lands
		# 400 ms later, after this check has quit.
		Director.set_format(was)
		Director._save_pacing()
	# The film controls are built and show the stored value. Only reads here: the frequency dial is the author's.
	var films: SchemaForm = pic._forms.get("films")
	if films == null or films.find_children("*", "HSlider", true, false).is_empty():
		print("format_pick_check: FAILED - the film frequency slider was never built")
		fails += 1
	elif not is_equal_approx(float(films.value("film_frequency")), Films.frequency()):
		print("format_pick_check: FAILED - the film slider shows %.2f, the library says %.2f"
			% [float(films.value("film_frequency")), Films.frequency()])
		fails += 1
	else:
		print("format_pick_check: film frequency %.2f, %d clip(s) in the library"
			% [Films.frequency(), Films.clips().size()])
	if pic._film_list == null or pic._film_list.get_child_count() == 0:
		print("format_pick_check: FAILED - the film list was never built (it shows a row either way)")
		fails += 1
	# Only the settings this format can use are shown, asserted as a property of the registry rather than of a list.
	if rows.is_empty():
		print("format_pick_check: FAILED - no rows are tagged with a format feature at all")
		fails += 1
	else:
		var cam := Director.format
		for key: Variant in Format.pickable():
			var vk := String(key)
			# select() and the signal: a real click does both, and emitting alone leaves `selected` on the previous item.
			pic._format_pick.select(Format.pickable().find(vk))
			pic._format_pick.item_selected.emit(Format.pickable().find(vk))
			for tag: Variant in rows:
				var want: bool = Format.uses(vk, String(tag))
				for row: Variant in rows[tag] as Array:
					if (row as Control).visible != want:
						print("format_pick_check: FAILED - on '%s' the '%s' rows are %s, want %s"
							% [vk, tag, "shown" if (row as Control).visible else "hidden",
								"shown" if want else "hidden"])
						fails += 1
						break
			print("format_pick_check: '%s' shows %s" % [vk, str(Registry.field(Format.REGISTRY, vk, "uses", []))])
		# The control: at least one tag must differ between two media, or the sweep is satisfied by every row being
		# visible everywhere.
		var differs := false
		for tag: Variant in rows:
			var seen := {}
			for key: Variant in Format.pickable():
				seen[Format.uses(String(key), String(tag))] = true
			if seen.size() > 1:
				differs = true
		if not differs:
			print("format_pick_check: FAILED - the control is wrong: no tagged group is hidden on any "
				+ "format, so the sweep proves nothing")
			fails += 1
		Director.set_format(cam)
		Director._save_pacing()
		pic._format_pick.select(maxi(0, Format.pickable().find(cam)))
		ed._sync_format_rows()
		pic.sync_format()
	# A table show's Format ([FormatCard] handed `provides` an episode): Table's formats alone, a pick its block and never the
	# remembered format; a block naming another format kept as it was until one of Table's is picked. The control: a reading's
	# card offers none of Table's.
	var reading_keys := Format.offered(["audio", "reading"])
	if Format.offered(["audio", "reading", "episode"]) != ["table", "desk", "studio"] or reading_keys.has("table") \
		or reading_keys.has("desk") or reading_keys.has("studio"):
		print("format_pick_check: FAILED - a table show is offered %s, a reading %s"
			% [str(Format.offered(["audio", "reading", "episode"])), str(reading_keys)])
		fails += 1
	var remembered := Director.format
	var at_table := FormatCard.new({"reading": true, "provides": ["text", "audio", "reading", "episode"], "blocks": {}})
	at_table._pick(at_table._keys.find("desk"))
	if at_table._keys != ["table", "desk", "studio"] or String(at_table.capture().get("use", "")) != "desk" or Director.format \
		!= remembered:
		print("format_pick_check: FAILED - a table show's pick: keys %s, block %s, remembered '%s' (was '%s')"
			% [str(at_table._keys), str(at_table.capture()), Director.format, remembered])
		fails += 1
	at_table.free()
	var held := {"use": "comic", "camera": 1.4}
	var kept := FormatCard.new({"reading": true, "provides": ["text", "audio", "reading", "episode"], "blocks": {"format": held}})
	var before := str(kept.capture())
	kept._pick(kept._keys.find("desk"))
	if before != str(held) or String(kept.capture().get("use", "")) != "desk":
		print("format_pick_check: FAILED - a block naming another format on a table show: %s, then %s"
			% [before, str(kept.capture())])
		fails += 1
	else:
		print("format_pick_check: a table show offers its table and a desk; another format's block is kept until one is picked")
	kept.free()
	var episodic := ["text", "audio", "reading", "episode"]
	var two: Array = DeskLook.THINGS.keys().slice(0, 2)
	var desk_block := {"use": "desk", "mood": "dusk", "things": two}
	var at_desk := FormatCard.new({"reading": true, "provides": episodic, "blocks": {"format": desk_block}})
	at_desk.apply(desk_block)
	var own := at_desk.own()
	var desk_kept := at_desk.capture()
	var reshaped := [false]
	var at_its_table := FormatCard.new({"reading": true, "provides": episodic, "blocks": {"format": {"use": "table"}},
		"reshape": func() -> void: reshaped[0] = true})
	var bare := at_its_table.own() == null
	at_its_table._pick(at_its_table._keys.find("desk"))
	await get_tree().process_frame
	if not (own is EpisodeDeskRows) or String(desk_kept.get("use", "")) != "desk" \
			or desk_kept.has("mood") \
				or ((desk_kept.get("parts", {}) as Dictionary).get("desk_look", {}) as Dictionary).get("things") != two \
			or not bare or not reshaped[0]:
		print("format_pick_check: FAILED - a table show at the desk: rows %s, block %s; at its table bare %s; a pick opened it again %s"
			% [str(own), str(desk_kept), str(bare), str(reshaped[0])])
		fails += 1
	else:
		print("format_pick_check: at the desk, its desk's rows keep its things in the block's parts (its light is the Environment's: a mood there is dropped); at the table none; a pick opens the note again")
	at_desk.free()
	at_its_table.free()
	# A table show in portrait (TikTok, next/cards.md): its table takes the frame, its block keeps it and gives it back; a
	# landscape one writes none, so every other table show's block stays as it was. The control: the desk has no portrait frame.
	var frame_was := Director.frame
	var tall := FormatCard.new({"reading": true, "provides": episodic, "blocks": {"format": {"use": "table"}}})
	tall.apply({"use": "table", "frame": "portrait"})
	var tall_block := tall.capture()
	var took := Director.frame
	Director.set_frame("landscape")
	var flat_block := tall.capture()
	if took != "portrait" or String(tall_block.get("frame", "")) != "portrait" or flat_block.has("frame") \
			or not Format.supports("table", "portrait") or Format.supports("desk", "portrait"):
		print("format_pick_check: FAILED - a table show in portrait: took '%s', block %s; in landscape %s"
			% [took, str(tall_block), str(flat_block)])
		fails += 1
	else:
		print("format_pick_check: a table show takes portrait from its block and keeps it there; landscape writes no frame")
	Director.set_frame(frame_was)
	tall.free()
	# The look filters, and the same three questions: a row per registry entry, each showing the live setting (an off one
	# unset, with no ↺, where its dial lands once moved), and a dial moved that actually reaches the Director.
	var look: SchemaForm = (ed._block_cards["look"] as FacetCard)._form
	if not Filters.REGISTRY.keys().all(func(k: Variant) -> bool: return look.rows.has(k)):
		print("format_pick_check: FAILED - the Look draws %d rows for %d registered filters"
			% [look.rows.size(), Filters.REGISTRY.size()])
		fails += 1
	else:
		for key: Variant in Filters.REGISTRY:
			var k := String(key)
			var live := Director.filter_amount(k)
			var shown := float(look.value(k))
			var want := live if live > 0.0 else float(Filters.REGISTRY[k]["default"])
			if not is_equal_approx(shown, want):
				print("format_pick_check: FAILED - '%s' shows %.2f, the Director holds %.2f" % [k, shown, live])
				fails += 1
			# An off filter's row has no ↺ and an on one has, or an inert control looks live.
			var reset := ((look._row_of[k] as Node).get_child(2) as Control).modulate.a > 0.0
			if reset != (live > 0.0):
				print("format_pick_check: FAILED - '%s' row %s ↺ while the filter is %s"
					% [k, "has its" if reset else "has no", "on" if live > 0.0 else "off"])
				fails += 1
		# One round trip through the first filter, then put it back: moved, it is on at that amount; its reset turns it off.
		var first := String(Filters.REGISTRY.keys()[0])
		var was_amount := Director.filter_amount(first)
		look.edit(first, 0.3)
		if not is_equal_approx(Director.filter_amount(first), 0.3):
			print("format_pick_check: FAILED - moving '%s' to 0.30 applied %.2f" % [first, Director.filter_amount(first)])
			fails += 1
		else:
			print("format_pick_check: moving '%s' set the Director to %.2f" % [first, Director.filter_amount(first)])
		look.edit(first, null)
		if Director.filter_amount(first) != 0.0:
			print("format_pick_check: FAILED - resetting '%s' left it at %.2f" % [first, Director.filter_amount(first)])
			fails += 1
		# Leave the author's look alone, flushed as above.
		Director.set_filter(first, was_amount)
		Director._save_pacing()
		Settings.flush()
	print("format_pick_check: %s" % ("ALL OK" if fails == 0 else "%d FAILURE(S)" % fails))
	for _i in 3:
		await get_tree().process_frame
	get_tree().quit(fails)
