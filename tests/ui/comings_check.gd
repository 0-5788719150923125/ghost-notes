extends "res://tests/probe_case.gd"

## comings_check - what comes onto a side panel comes softly ([Comings], [method PanelDeck._bring]).
##
##   tests/run_boot_probe.sh tests/ui/comings_check.gd 60
##
## - A card is clear with its bar until it and those above it have stopped growing, and then comes, the upper ones no later than
##   the lower; one that never stops growing keeps the rest waiting no longer than it may.
## - A row given to a card that stands fades in, wherever in it, as one thing (control: what is inside it is not clear itself),
##   and ends as dim as who made it wanted.
## - What takes the place of something stands at once, and so does what nobody sees. One whose look is set as it comes keeps it.
## - A picture fades in where there was none (control: one in place of another does not).


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	var panel := SidePanel.new(380.0)
	add_child(panel)
	var first := panel.add_card("first", "First", &"producer")
	var second := panel.add_card("second", "Second", &"picture")
	first.add_child(_row("a"))
	second.add_child(_row("b"))
	var a := Card.holding(first)
	var b := Card.holding(second)
	_ok(a.modulate.a == 0.0 and a.head.modulate.a == 0.0, "a card is clear as it is put up, and its bar")
	var t0 := Time.get_ticks_msec()
	var b_before_a := false
	while Time.get_ticks_msec() - t0 < 350:
		# (the upper one grows all the while)
		first.add_child(_row("more"))
		await get_tree().process_frame
		b_before_a = b_before_a or b.modulate.a > 0.0
	_ok(a.modulate.a == 0.0 and not b_before_a, "while the upper one grows, neither is shown")
	await _wait(0.8)
	_ok(a.modulate.a == 1.0 and b.modulate.a == 1.0 and b.head.modulate.a == 1.0, "standing, both are, and their bars")

	# on a card that stands
	var box := VBoxContainer.new()
	first.add_child(box)
	await _wait(0.4)
	var inner := _row("inside")
	var come := HBoxContainer.new()
	come.add_child(inner)
	come.modulate.a = 0.6
	box.add_child(come)
	await get_tree().process_frame
	_ok(not come.visible and inner.modulate.a == 1.0, "a row that comes waits unseen, as one thing")
	var room := box.get_child(come.get_index() - 1) as Control
	_ok(room != null and room.has_meta(Comings.ROOM) and room.custom_minimum_size.y < come.get_combined_minimum_size().y,
		"...while its room opens where it stands")
	await _wait(Comings.OPENS + 0.03)
	_ok(come.visible and come.modulate.a < 0.5 and (not is_instance_valid(room) or room.get_parent() == null),
		"its room open, it is shown in it, clear (%.2f)" % come.modulate.a)
	await _wait(0.4)
	_ok(is_equal_approx(come.modulate.a, 0.6), "...and ends as it was made (%.2f)" % come.modulate.a)

	come.queue_free()
	var again := _row("again")
	box.add_child(again)
	await get_tree().process_frame
	_ok(again.modulate.a == 1.0, "what takes the place of another stands at once")
	box.remove_child(again)
	box.add_child(_row("third"))
	await get_tree().process_frame
	_ok((box.get_child(box.get_child_count() - 1) as Control).modulate.a == 1.0, "...also where that was taken out first")
	again.free()
	box.visible = false
	var unseen := _row("unseen")
	await get_tree().process_frame
	box.add_child(unseen)
	await get_tree().process_frame
	_ok(unseen.modulate.a == 1.0, "what nobody sees stands at once")
	box.visible = true

	var set_since := _row("set")
	box.add_child(set_since)
	await get_tree().process_frame
	set_since.modulate.a = 0.35
	await _wait(0.4)
	_ok(is_equal_approx(set_since.modulate.a, 0.35), "one whose look is set as it comes keeps it")

	var rect := TextureRect.new()
	first.add_child(rect)
	await _wait(0.4)
	var tex := ImageTexture.create_from_image(Image.create_empty(8, 8, false, Image.FORMAT_RGB8))
	Comings.picture(rect, tex)
	_ok(rect.modulate.a == 0.0, "a picture where there was none fades in")
	await _wait(0.4)
	Comings.picture(rect, tex.duplicate() as Texture2D)
	_ok(rect.modulate.a == 1.0, "CONTROL: one in place of another does not")

	# one that never stops growing
	var third := panel.add_card("third", "Third", &"paper")
	var fourth := panel.add_card("fourth", "Fourth", &"paper")
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500:
		third.add_child(_row("more"))
		await get_tree().process_frame
	_ok(Card.holding(fourth).modulate.a == 1.0, "one that never stops growing is not waited for")
	print("comings_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _row(text: String) -> Label:
	var l := Label.new()
	l.text = text
	return l


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
