extends "res://tests/check_case.gd"

## pipeline_check - everything made for a note, one list in one place ([PipelineCard]).
##
##   godot --headless --path . --script tests/ui/pipeline_check.gd
##
## - One place: it stands last among a panel's cards, in the one scroll (control: the footer, which holds Masking's markers
##   alone, stays empty), its list scrolling with the panel however long it grows, with no scroll of its own (control: the
##   list really is longer than the window); with nothing to list it is gone and takes no room. New steps in the list leave a
##   view at the end at the end, the last of them in sight (control: a view anywhere else stays where it is).
## - Each row is counted once, in the number of its own color: made, to look at, being made, not made yet (control: one the app
##   made by itself is in none), and one to look at is opened, told of in parts.
## - One refresh button: a plain Button, never a menu (control: a MenuButton is what the walk would find). Pressed, it does
##   its one thing at once, and opens nothing. What throws other work away says so before it is pressed, in words and in the
##   color of every other refresh button: the tooltip saying what, and it asks a yes or a no - nothing runs until yes, and no
##   runs nothing. A row with no refresh button keeps its place and takes no press; one not open now takes none.
## - One Generate: top to bottom, a section started only once the one before it is done (control: while the first is busy the
##   second is not started), asked at its turn whether it has anything to make (words written by the section before it count), a
##   section with nothing missing passed by; while it walks only owners accepting queued requests keep their refresh buttons
##   available; Stop stops all of it.
##   Carried into a panel built anew over the same note, the walk leaves the section still making what it was asked as it is and
##   makes the next at its turn (control: Generate pressed over the same sections asks the busy one again).
## - One button ([StateButton]): it says where it all stands, under the pointer what a press does, at one width; a press that
##   comes as those words change does nothing (control: one that could be read does); stopped work that has not ended is Stopping
##   (control: work begun since is Active); with all of it made, Regenerate asks first and makes it again once.
## - One list, in order: at work, made by itself, made, to look at, not made yet, failed; a row that goes on to another state
##   moves there as the same control. Each says the group it is of. What is listed is built once: a refresh with the same rows
##   keeps the same controls - a list built again under a press loses it (control: a new row builds it again). A section's card
##   freed under it takes the section along.
## - Followed feeds: a signal it follows asks its rows again, one with no arguments as well as one with them (control: a signal
##   not followed asks nothing).

# What a panel hands the card to follow: a feed with no arguments and one with one.
class Teller extends Object:
	signal plain
	signal said(what: int)
	signal unheard


# loaded once the tree is up: the card reads Settings, an autoload a `--script` test's own compile cannot see
var _Card: GDScript
var Stub: GDScript


func _init() -> void:
	# deferred: a card reads Settings, up once the tree is
	_run.call_deferred()


func _run() -> void:
	var settings := root.get_node_or_null("Settings")
	if settings != null:
		settings.set("_read_only", true)
	_Card = load("res://src/ui/pipeline_card.gd")
	Stub = load("res://tests/ui/pipeline_stub_section.gd")
	await _one_place()
	_one_redo()
	_warned()
	_resume_action()
	_one_generate()
	_staged()
	_carried_on()
	_one_button()
	_locks()
	_groups_and_rebuilds()
	await _opened_rows()
	_gone_with_its_card()
	_followed()
	print("pipeline_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _row(key: String, state := "made", again := "") -> PipelineRow:
	var r := PipelineRow.new(key, key)
	r.state = state
	r.again = again
	return r


func _resume_action() -> void:
	var card: VBoxContainer = _Card.new()
	var section: RefCounted = Stub.new("Resume gate")
	card.call("add", section)
	var calls: Array = []
	var work := _row("work", "missing", "Start work again")
	work.go_text = "Resume"
	work.go = "Continue saved progress"
	work.make = func() -> void: calls.append("resumed")
	section.set("listed", [work])
	card.call("refresh")
	var button: Button = card.call("row", "work")["make"]
	_ok(button != null and button.text == "Resume" and not button.disabled,
		"a resumable row offers a labelled Resume action alongside regenerate")
	button.pressed.emit()
	_ok(calls == ["resumed"] and section.get("made") == 0, "Resume invokes its own continuation, without generating the section")
	work.go_open = false
	card.call("refresh")
	card.call("_press_make", "Resume gate/work")
	_ok(calls.size() == 1 and button.disabled, "a busy or unavailable Resume cannot be pressed")
	work.go = ""
	card.call("refresh")
	_ok(card.call("row", "work")["make"] == null, "a row with no resumable progress has no Resume button")
	card.free()


## One place
func _one_place() -> void:
	var panel: PanelContainer = (load("res://src/ui/side_panel.gd") as GDScript).new()
	root.add_child(panel)
	var usual: VBoxContainer = panel.call("add_card", "usual", "Usual", &"paper")
	var card: VBoxContainer = _Card.new()
	card.call("put_on", panel)
	await process_frame
	card.call("refresh")
	_ok(card.get("card") != null and not (card.get("card") as Container).visible, "with no section it is hidden")
	# Put on a panel already in the tree, as the app does: joining it runs the card's _ready there and then, which must not take
	# the bar for a card never put on a panel
	_ok(((card.get("card") as Container).get("head") as PanelContainer).is_ancestor_of(card.get("_button"))
		and not ((card.get("card") as Container).get("body") as VBoxContainer).is_ancestor_of(card.get("_button")),
		"its button stands on the title bar, not in the list")
	var s: RefCounted = Stub.new("A")
	card.call("add", s)
	card.call("refresh")
	_ok(not (card.get("card") as Container).visible, "a section with nothing listed: still hidden")
	var rows: Array = []
	for i in 4:
		rows.append(_row("r%d" % i))
	s.set("listed", rows)
	card.call("refresh")
	await process_frame
	await process_frame
	_ok((card.get("card") as Container).visible, "a row to list: it stands")
	_ok((panel.get("_scroll") as ScrollContainer).is_ancestor_of(card)
		and (panel.get("_scroll") as ScrollContainer).is_ancestor_of(usual)
		and not (panel.get("_foot_pad") as MarginContainer).visible,
		"it stands in what scrolls, as a card added the usual way does, and the footer stays empty")
	_ok((card.get("card") as Container).get_index() > usual.get_parent().get_parent().get_index(), "...after the note's cards")
	rows = []
	for i in 200:
		rows.append(_row("r%d" % i))
	s.set("listed", rows)
	card.call("refresh")
	await process_frame
	await process_frame
	# (a card that comes opens below its bar first)
	var t0 := Time.get_ticks_msec()
	while not (panel.get("_deck") as PanelDeck).settled() and Time.get_ticks_msec() - t0 < 3000:
		await process_frame
	await process_frame
	_ok(card.find_children("*", "ScrollContainer", true, false).is_empty(), "a long list has no scroll of its own")
	_ok((card.get("_list") as VBoxContainer).get_combined_minimum_size().y > root.get_visible_rect().size.y
		and (panel.get("_scroll") as ScrollContainer).get_v_scroll_bar().max_value
		> (panel.get("_scroll") as ScrollContainer).size.y,
		"the control: the list is longer than the window, and the panel's one scroll takes it (%d px)"
			% int((card.get("_list") as VBoxContainer).get_combined_minimum_size().y))
	var bar: ScrollBar = (panel.get("_scroll") as ScrollContainer).get_v_scroll_bar()
	bar.value = 100.0
	await process_frame
	for i in range(200, 220):
		rows.append(_row("r%d" % i))
	s.set("listed", rows.duplicate())
	card.call("refresh")
	await process_frame
	await process_frame
	_ok(is_equal_approx(bar.value, 100.0), "the control: new steps in the list leave a view short of the end where it is")
	bar.value = bar.max_value
	await process_frame
	var was: float = bar.value
	for i in range(220, 240):
		rows.append(_row("r%d" % i))
	s.set("listed", rows.duplicate())
	card.call("refresh")
	await process_frame
	await process_frame
	var foot: Control = card.call("row", "r239")["line"]
	_ok(bar.value > was and bar.value >= bar.max_value - bar.page - 1.0 and foot.get_global_rect().end.y
		<= (panel.get("_scroll") as ScrollContainer).global_position.y + (panel.get("_scroll") as ScrollContainer).size.y + 1.0,
		"at the end, new steps in the list: it stays at the end, the last of them in sight (%d to %d)"
			% [int(was), int(bar.value)])
	s.set("listed", [])
	card.call("refresh")
	_ok(not (card.get("card") as Container).visible, "nothing left to list: gone again")
	panel.queue_free()
	await process_frame


## One ⟳
func _one_redo() -> void:
	var card: VBoxContainer = _Card.new()
	var s: RefCounted = Stub.new("A")
	card.call("add", s)
	var ran: Array = []
	var plain := _row("plain", "made", "Make it again")
	plain.redo = func() -> void: ran.append("plain")
	var costly := _row("costly", "made", "Make the big thing again")
	costly.asks = "It also throws away: the little thing."
	costly.redo = func() -> void: ran.append("costly")
	var bare := _row("bare")
	var shut := _row("shut", "running", "Make it again")
	shut.open = false
	shut.redo = func() -> void: ran.append("shut")
	s.set("listed", [plain, costly, bare, shut])
	card.call("refresh")
	var a_menu := _a_menu()
	_ok(_menus(card) == 0 and _menus(a_menu) == 1, "no ⟳ is a menu (the control: the walk finds one in a menu)")
	a_menu.free()
	var r: Dictionary = card.call("row", "plain")
	_ok(r["redo"] is Button and (r["redo"] as Button).tooltip_text == "Make it again" and not card.call("asks_first", "plain"),
		"its tooltip says what it does, and it does not ask (the control)")
	(r["redo"] as Button).pressed.emit()
	_ok(ran == ["plain"] and card.get("asking") == null, "pressed, it does its one thing at once, and opens nothing")
	ran.clear()
	var c: Dictionary = card.call("row", "costly")
	var redo: Button = c["redo"]
	_ok(card.call("asks_first", "costly") and redo.tooltip_text.contains("the little thing"),
		"what throws other work away asks first, and says what before it is pressed (%s)" % redo.tooltip_text.replace("\n", " "))
	_ok(redo.modulate == (r["redo"] as Button).modulate,
		"and wears the color every ⟳ does (the user, of the amber: \"it's not clear why\")")
	redo.pressed.emit()
	_ok(ran.is_empty() and card.get("asking") != null
		and (card.get("asking") as ConfirmationDialog).dialog_text.contains("the little thing"),
		"pressed, it runs nothing yet and asks, naming what goes")
	(card.get("asking") as ConfirmationDialog).canceled.emit()
	_ok(ran.is_empty() and card.get("asking") == null, "no: nothing ran")
	redo.pressed.emit()
	(card.get("asking") as ConfirmationDialog).confirmed.emit()
	_ok(ran == ["costly"] and card.get("asking") == null, "yes: it ran, once")
	ran.clear()
	var b: Dictionary = card.call("row", "bare")
	(b["redo"] as Button).pressed.emit()
	_ok((b["redo"] as Button).modulate.a == 0.0 and (b["redo"] as Button).disabled and ran.is_empty(),
		"a row with no ⟳ keeps its place and takes no press")
	var o: Dictionary = card.call("row", "shut")
	(o["redo"] as Button).pressed.emit()
	_ok((o["redo"] as Button).disabled and ran.is_empty(), "one not open now takes none")
	_ok((b["glyph"] as Label).text == "✓" and (o["glyph"] as Label).text.is_empty()
		and (o["working"] as Spinner).visible and (o["working"] as Spinner).turning and not (b["working"] as Spinner).visible,
		"each says where it stands, one being made by arrows going round")
	card.free()


## Each row is counted once, in the color it is listed in, and one to look at is told of in parts.
func _warned() -> void:
	var card: VBoxContainer = _Card.new()
	var s: RefCounted = Stub.new("A")
	card.call("add", s)
	var well := _row("well", "unplaced", "Design it again")
	well.said = "In the plan, and nowhere in the place."
	well.about = "a stone well"
	s.set("listed", [_row("a"), well, _row("gone", "left_over"), _row("warm", "warm")])
	card.call("refresh")
	var said: Dictionary = card.get("_tally")
	var look: Label = said["look"]
	_ok(card.call("tally") == "1/2" and look.tooltip_text.contains("well") and look.tooltip_text.contains("gone"),
		"one not in the place and one left over are both to look at, and neither is made (%s)" % card.call("tally"))
	_ok(not look.tooltip_text.contains("warm"), "CONTROL: one the app made by itself is in no number")
	s.set("listed", [_row("a"), well, _row("b", "missing"), _row("c", "running"), _row("d", "queued"), _row("e", "failed")])
	card.call("refresh")
	_ok(card.call("tally") == "1/1/1/2/1" and (said["look"] as Label).get_theme_color("font_color")
		!= (said["made"] as Label).get_theme_color("font_color"),
		"made, to look at, failed, being made and not made yet, each in a number of its own (%s)" % card.call("tally"))
	_ok(card.call("standing") == ["c", "d", "a", "well", "b", "e"], "listed as they are counted: %s" % [card.call("standing")])
	s.set("listed", [_row("a"), well, _row("gone", "left_over")])
	card.call("refresh")
	var r: Dictionary = card.call("row", "well")
	var plain: Dictionary = card.call("row", "a")
	_ok((r["glyph"] as Label).text == "⚠" and (r["entry"] as EntryCard).tint.a > 0.0 and (plain["entry"] as EntryCard).tint.a
		== 0.0,
		"each wears the color of what is to be looked at; the control: one made does not")
	card.call("_tell_all", "A/well")
	var parts: Array = (r["entry"] as EntryCard).options.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	_ok(parts.size() == 3 and ((parts[1] as Node).get_child(1) as Label).text == "a stone well",
		"opened, it says each thing under a name of its own (%d)" % parts.size())
	s.set("listed", [_row("a")])
	card.call("refresh")
	_ok(card.call("tally") == "1" and not look.visible, "the control: all of it made, one number")
	card.free()


## One generate
func _one_generate() -> void:
	var card: VBoxContainer = _Card.new()
	var first: RefCounted = Stub.new("First")
	var second: RefCounted = Stub.new("Second")
	var third: RefCounted = Stub.new("Third")
	first.set("listed", [_row("a", "missing")])
	second.set("listed", [_row("b", "missing")])
	third.set("listed", [_row("c")])
	first.set("has_missing", true)
	second.set("has_missing", false)         # its words are written by the first
	third.set("has_missing", false)
	for s: Variant in [first, second, third]:
		card.call("add", s)
	card.call("refresh")
	_ok(_action(card) == "generate", "something missing: Generate is offered, Stop is not")
	card.call("generate")
	_ok(first.get("made") == 1 and second.get("made") == 0 and first.get("is_busy"), "Generate starts the first")
	card.call("refresh")
	card.call("refresh")
	_ok(first.get("made") == 1 and second.get("made") == 0 and card.call("walking") and _action(card) == "stop",
		"the control: while it is busy the next is not started, and it is started once")
	var ran: Array = []
	var redo := _row("b", "missing", "Make b")
	redo.redo = func() -> void: ran.append("b")
	second.set("listed", [redo])
	card.call("refresh")
	(card.call("row", "b")["redo"] as Button).pressed.emit()
	_ok((card.call("row", "b")["redo"] as Button).disabled and ran.is_empty(),
		"an owner without queued requests waits during Generate")
	redo.queueable = true
	card.call("refresh")
	(card.call("row", "b")["redo"] as Button).pressed.emit()
	_ok(not (card.call("row", "b")["redo"] as Button).disabled and ran == ["b"] and card.call("walking") and first.get("is_busy"),
		"an owner accepting queued requests keeps its row available during Generate, without interrupting the walk")
	second.set("has_missing", true)          # the first has written its words
	first.set("has_missing", false)          # ...which was all it was missing
	first.set("is_busy", false)
	card.call("refresh")
	_ok(second.get("made") == 1 and third.get("made") == 0,
		"the first done, the second is started: asked at its turn, it has something to make now")
	second.set("is_busy", false)
	second.set("has_missing", false)         # all it was missing is made
	first.set("has_missing", false)
	card.call("refresh")
	_ok(third.get("made") == 0 and not card.call("walking"), "a section with nothing missing is passed by, and the walk is over")
	card.call("refresh")
	first.set("has_missing", false)
	second.set("has_missing", false)
	card.call("refresh")
	_ok(_action(card).is_empty() and _state(card).key == "idle" and (card.get("_button") as Button).disabled,
		"nothing missing, nothing being made and nothing to make again: idle, and a press does nothing")
	first.set("has_missing", true)
	second.set("has_missing", true)
	card.call("generate")
	card.call("stop")
	_ok(not card.call("walking") and first.get("stopped") == 1 and second.get("stopped") == 1 and third.get("stopped") == 1,
		"Stop stops all of it")
	first.set("is_busy", false)
	first.set("made", 0)
	second.set("made", 0)
	card.call("refresh")
	_ok(first.get("made") == 0 and second.get("made") == 0, "...and nothing is started after it")
	card.free()


## Generate runs the whole of it: a section done but still missing what its last ask opened is asked again; one whose work
## opens only once a section below it is made is asked in a round again. Control: one still missing whose ask starts nothing is
## asked no more, and the walk ends.
func _staged() -> void:
	var card: VBoxContainer = _Card.new()
	var things: RefCounted = Stub.new("Things")     # its sounds can be made only once its things are
	var words: RefCounted = Stub.new("Words")       # what the sounds are made from
	things.set("listed", [_row("t", "missing")])
	words.set("listed", [_row("w", "missing")])
	things.set("has_missing", true)
	words.set("has_missing", true)
	card.call("add", things)
	card.call("add", words)
	card.call("refresh")
	card.call("generate")
	_ok(things.get("made") == 1 and words.get("made") == 0, "Generate starts the first")
	things.set("is_busy", false)             # its things made: its sounds still missing
	card.call("refresh")
	_ok(things.get("made") == 2 and things.get("is_busy") and words.get("made") == 0,
		"done but still missing what it opened, it is asked again")
	things.set("is_busy", false)
	things.set("has_missing", false)         # nothing it can make now: the sounds wait for the words
	card.call("refresh")
	_ok(words.get("made") == 1, "...then the next is started")
	things.set("has_missing", true)          # the words written: its sounds can be made
	words.set("is_busy", false)
	words.set("has_missing", false)
	card.call("refresh")
	_ok(things.get("made") == 3 and card.call("walking"), "what a section below opened is made in a round again")
	things.set("is_busy", false)
	things.set("has_missing", false)
	card.call("refresh")
	_ok(not card.call("walking"), "and the walk ends once nothing is missing")
	# the control: missing, but its ask starts nothing
	var stuck: RefCounted = Stub.new("Stuck")
	stuck.set("listed", [_row("s", "missing")])
	var card2: VBoxContainer = _Card.new()
	card2.call("add", stuck)
	card2.call("refresh")
	card2.call("generate")
	stuck.set("is_busy", false)
	for i in 12:
		card2.call("refresh")
		stuck.set("is_busy", false)
	# (read off the card loaded once the tree is up: named here, it would compile with all it names before Settings is)
	var most: Dictionary = _Card.get_script_constant_map()
	_ok(stuck.get("made") <= 1 + int(most["AGAIN_MOST"]) * (1 + int(most["ROUNDS_MOST"])) and not card2.call("walking"),
		"control: a section whose asks start nothing is not asked forever (%d asks)" % stuck.get("made"))
	card.free()
	card2.free()


## Generate's walk carried into the panel built anew over the same note ([method PipelineCard.carry_on]): the section still
## making what it was asked carries on as it is, and the next is made at its turn. Control: Generate pressed over the same
## sections asks the busy one again.
func _carried_on() -> void:
	var card: VBoxContainer = _Card.new()
	var first: RefCounted = Stub.new("First")
	var second: RefCounted = Stub.new("Second")
	first.set("listed", [_row("a", "running")])
	second.set("listed", [_row("b", "missing")])
	first.set("is_busy", true)
	for s: Variant in [first, second]:
		card.call("add", s)
	card.call("carry_on")
	_ok(first.get("made") == 0 and card.call("walking"), "carried on, it walks - from the next refresh")
	card.call("refresh")
	card.call("refresh")
	_ok(first.get("made") == 0 and second.get("made") == 0 and card.call("walking")
		and _action(card) == "stop",
		"the section still making what it was asked carries on as it is, and the next waits")
	first.set("is_busy", false)
	first.set("has_missing", false)
	card.call("refresh")
	_ok(second.get("made") == 1 and first.get("made") == 0, "the first done, the next is made at its turn")
	second.set("is_busy", false)
	second.set("made", 0)
	first.set("is_busy", true)
	first.set("has_missing", true)
	card.call("carry_on")
	first.set("is_busy", false)               # ...its work stopped with the panel before
	card.call("refresh")
	_ok(first.get("made") == 1, "a section no longer making anything is made at its turn")
	card.call("stop")
	card.free()
	var control: VBoxContainer = _Card.new()
	var busy: RefCounted = Stub.new("Busy")
	busy.set("listed", [_row("a", "running")])
	busy.set("is_busy", true)
	control.call("add", busy)
	control.call("generate")
	_ok(busy.get("made") == 1, "control: Generate pressed over the same sections asks the busy one again")
	control.call("stop")
	control.free()


## One button, which says where it all stands and does what it says: nothing a press started is ever the opposite of what was
## read.
func _one_button() -> void:
	var card: VBoxContainer = _Card.new()
	root.add_child(card)
	var s: RefCounted = Stub.new("Episode")
	s.set("listed", [_row("a", "running"), _row("b", "missing")])
	s.set("is_busy", true)
	card.call("add", s)
	card.call("refresh")
	var button: StateButton = card.get("_button")
	_ok(button.text == "Active" and _action(card) == "stop" and button.tooltip_text.contains("a"),
		"at work it says Active, and its tooltip what is being made: %s" % button.tooltip_text)
	var wide := button.get_combined_minimum_size().x
	button.mouse_entered.emit()
	_ok(button.text == "Stop", "under the pointer it says what a press does (%s)" % button.text)
	_ok(is_equal_approx(button.get_combined_minimum_size().x, wide), "...and is as wide")
	# the work ends by itself under the pointer: a press meant as Stop must not start anything
	s.set("is_busy", false)
	s.set("listed", [_row("a"), _row("b", "missing")])
	card.call("refresh")
	_ok(button.text == "Generate", "its work over, it offers what is next (%s)" % button.text)
	button.pressed.emit()
	_ok(s.get("made") == 0, "a press as the words change under it starts nothing")
	button.set("_changed", -10000)
	button.pressed.emit()
	_ok(s.get("made") == 1, "the control: one that could be read does")
	button.mouse_exited.emit()
	# Stop, of work that ends a little after it is told to
	s.set("listed", [_row("a", "running")])
	s.set("is_busy", true)
	card.call("refresh")
	card.call("stop")
	s.set("is_busy", true)
	card.call("refresh")
	_ok(_state(card).key == "stopping" and _action(card).is_empty(), "stopped and not ended yet, it is Stopping")
	var rest := button.text
	button.mouse_entered.emit()
	_ok(button.disabled and button.text == rest, "where a press does nothing it is frozen: the same under the pointer (%s, %s)"
		% [
		rest, button.text])
	button.mouse_exited.emit()
	s.set("listed", [_row("a", "running"), _row("z", "running")])
	card.call("refresh")
	_ok(_state(card).key == "active" and _action(card) == "stop", "the control: work begun since is Active, and can be stopped")
	# at rest with everything made: Regenerate, asked first
	s.set("is_busy", false)
	s.set("has_missing", false)
	s.set("listed", [_row("a")])
	s.set("again", PackedStringArray(["a"]))
	card.call("refresh")
	_ok(button.text == "Idle" and _action(card) == "regenerate", "all made, it is Idle, and a press offers to make it again")
	button.set("_changed", -10000)
	button.pressed.emit()
	var ask: ConfirmationDialog = card.get("asking")
	_ok(ask != null and ask.dialog_text.contains("Episode: a") and s.get("remade") == 0, "...asking first, saying what")
	ask.confirmed.emit()
	_ok(s.get("remade") == 1 and card.call("walking"), "a yes makes it again, as Generate walks")
	s.set("is_busy", false)
	card.call("refresh")
	_ok(s.get("remade") == 1 and not card.call("walking"), "...once")
	card.free()


func _state(card: VBoxContainer) -> PipelineState:
	return (card.get("_button") as StateButton).state


func _action(card: VBoxContainer) -> String:
	return _state(card).action


## A lock beside a refresh button: a made row carries one, open until pressed; pressed, the row is
## kept and its tooltip says Generate passes it by. Control: a row that is not lockable carries none.
func _locks() -> void:
	var card: VBoxContainer = _Card.new()
	var s: RefCounted = Stub.new("Episode")
	var calls: Array = []
	var held := _row("painted", "made", "Paint it again")
	held.lockable = true
	held.lock = func(on: bool) -> void:
		calls.append(on)
		held.locked = on
	var last := _row("tags", "made", "Write them again")
	s.set("listed", [held, last])
	card.call("add", s)
	card.call("refresh")
	var lock_b: Variant = (card.call("row", "painted") as Dictionary).get("lock")
	_ok(lock_b is Button and (lock_b as Button).tooltip_text.begins_with("Press to keep"), "a made row carries a lock, open")
	(lock_b as Button).pressed.emit()
	_ok(calls == [true] and (card.call("row", "painted")["lock"] as Button).tooltip_text.begins_with("Kept"),
		"pressed, it is kept and says so: %s" % str(calls))
	_ok((card.call("row", "tags") as Dictionary).get("lock") == null, "the control: a row that is not lockable carries none")
	card.free()


func _groups_and_rebuilds() -> void:
	var card: VBoxContainer = _Card.new()
	var s: RefCounted = Stub.new("A")
	card.call("add", s)
	var one := PipelineRow.new("one", "One", "Card 3")
	one.state = "made"
	var two := PipelineRow.new("two", "Two", "Card 3")
	two.state = "failed"
	s.set("listed", [one, two])
	card.call("refresh")
	var line: Control = card.call("row", "one")["line"]
	card.call("refresh")
	_ok(card.call("row", "one")["line"] == line, "a refresh with the same rows keeps the same controls")
	s.set("listed", [one, two, _row("three")])
	card.call("refresh")
	_ok(card.call("row", "one")["line"] != line and not (card.call("row", "three") as Dictionary).is_empty(),
		"the control: a new row builds the list again")
	_ok(card.call("standing") == ["One", "three", "Two"] and (card.call("row", "one")["entry"] as EntryCard).tag() == "Card 3"
		and (card.call("row", "three")["entry"] as EntryCard).tag().is_empty(),
			"one list: what failed at the foot, each saying the group it is of")
	# the order a list is in: at work, made by itself, made, to look at, failed
	var kinds: Array = []
	for state: String in ["failed", "missing", "made", "unplaced", "warm", "running"]:
		kinds.append(_row(state, state))
	s.set("listed", kinds)
	card.call("refresh")
	_ok(card.call("standing") == ["running", "warm", "made", "unplaced", "missing", "failed"],
		"in order of what is wanted of a person (%s)"
		% str(card.call("standing")))
	line = card.call("row", "failed")["line"]
	(kinds[0] as PipelineRow).state = "running"
	card.call("refresh")
	_ok(card.call("standing")[0] == "failed" and card.call("row", "failed")["line"] == line,
		"one that is at work again goes up, the same control")
	# ...a group's own ⟳: in an opened row of it where its section offers one, pressed it makes the group again
	s.set("listed", [one, two, _row("three")])
	card.call("refresh")
	var open := func() -> Button:
		card.call("_tell_all", "A/one")
		var found := ((card.call("row", "one")["entry"] as EntryCard).options.get_children()).filter(func(c: Node) -> bool:
			return not c.is_queued_for_deletion() and c.name == &"Group")
		return found[0] if not found.is_empty() else null
	_ok(open.call() == null, "a group whose section offers no ⟳ shows none")
	var pressed := [0]
	var whole := PipelineRow.new("group:Card 3", "Card 3", "Card 3")
	whole.again = "Make everything in Card 3 again"
	whole.open = true
	whole.redo = func() -> void: pressed[0] += 1
	s.set("group_redo", whole)
	var all: Button = open.call()
	_ok(all != null and not all.disabled, "a group whose section offers one shows its ⟳")
	all.pressed.emit()
	_ok(pressed[0] == 1, "...and pressed, makes the whole group again")
	card.free()


## An entry a row, opened to all it says.
func _opened_rows() -> void:
	var panel: PanelContainer = (load("res://src/ui/side_panel.gd") as GDScript).new()
	panel.set("card_prefix", "pipeline_check")
	root.add_child(panel)
	var section := Shelf.new()
	(panel.call("add_card", "props", "Props", &"format") as VBoxContainer).add_child(PropsCard.new(func() -> Array: return [section]))
	var card: VBoxContainer = _Card.new()
	card.call("put_on", panel)
	var s: RefCounted = Stub.new("A")
	card.call("add", s)
	var long := "a narrow jettied gable house of dark timber and pale plaster, leaning over its street"
	var one := PipelineRow.new("one", long)
	one.state = "stale"
	one.said = "made from the words before they were written again, so it no longer says what the episode does, and Generate makes it anew"
	one.about = "A thing of the set."
	one.again = "Design it again"
	one.on_card = "props"
	one.entry = "gable"
	s.set("listed", [one, _row("two")])
	card.call("refresh")
	for i in 3:
		await process_frame
	var r: Dictionary = card.call("row", "one")
	var e: EntryCard = r["entry"]
	_ok(e.name_label.text == long and e.name_label.get_visible_line_count() == e.name_label.get_line_count()
		and e.name_label.get_line_count() > 1,
		"a long name is said whole, over its lines (%d)" % e.name_label.get_line_count())
	_ok(e.line_label.max_lines_visible == 2 and e.options.get_child_count() == 0,
		"CONTROL: closed, two lines of what it says and no more")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	e.call("_pressed", press)
	_ok(e.open and e.line_label.max_lines_visible == -1 and _words_of(e).contains("A thing of the set.")
		and _words_of(e).contains("Design it again"),
		"a press opens it to all of it")
	_ok(not e.options.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text.begins_with("Open on")),
		"...and no button away to another card")
	_ok(_words_of(e).contains("9 m tall") and not e.options.find_children("*", "TextureRect", true, false).is_empty(),
		"...its thing said and shown as that card has it")
	var props: PropsCard = card.call("_props_on", card.call("_home_of", r))
	_ok(props.show_entry("gable") and (props.get("_open") as Dictionary).values() == [true] and not props.show_entry("none"),
		"...and opened there, where there is one")
	one.about = "Another thing."
	card.call("refresh")
	_ok(_words_of(e).contains("Another thing."), "what it says open follows what changes")
	s.set("listed", [one, _row("two"), _row("three")])
	card.call("refresh")
	_ok(card.call("row", "one")["entry"] != e and (card.call("row", "one")["entry"] as EntryCard).open
		and not (card.call("row", "two")["entry"] as EntryCard).open, "built again, the one open is open")
	panel.queue_free()
	await process_frame


class Shelf extends PropSection:
	var _pic := Image.create(8, 8, false, Image.FORMAT_RGB8)

	func rows() -> Array:
		return [{"key": "thing:gable", "name": "Gable house", "line": "9 m tall", "picture": _pic, "group": "things"}]

	func groups() -> Array:
		return [{"key": "things", "label": "Things"}]


func _words_of(e: EntryCard) -> String:
	var out := ""
	for l: Label in e.options.find_children("*", "Label", true, false):
		out += l.text + "\n"
	return out


func _gone_with_its_card() -> void:
	var card: VBoxContainer = _Card.new()
	var held := Node.new()
	var s: RefCounted = Stub.new("A")
	s.set("owner", held)
	s.set("listed", [_row("a")])
	card.call("add", s)
	card.call("refresh")
	var was: bool = not (card.call("row", "a") as Dictionary).is_empty()
	held.free()
	card.call("refresh")
	_ok(was and (card.call("row", "a") as Dictionary).is_empty() and (card.call("sections") as Array).is_empty(),
		"a card freed takes its section along (control: listed while it was up)")
	card.free()


func _followed() -> void:
	var card: VBoxContainer = _Card.new()
	var teller := Teller.new()
	card.call("follow", teller.plain, 0.25)
	card.call("follow", teller.said, 0.5)
	var asked := func(emit: Callable) -> float:
		card.set_process(false)
		card.set("_t", 99.0)
		emit.call()
		return float(card.get("_t")) if card.is_processing() else 99.0
	var plain: float = asked.call(func() -> void: teller.plain.emit())
	var said: float = asked.call(func() -> void: teller.said.emit(3))
	var unheard: float = asked.call(func() -> void: teller.unheard.emit())
	_ok(is_equal_approx(plain, 0.25) and is_equal_approx(said, 0.5),
		"a signal it follows asks its rows again, with no arguments or with them (%.2f, %.2f)" % [plain, said])
	_ok(is_equal_approx(unheard, 99.0), "control: a signal not followed asks nothing")
	teller.free()
	card.free()


## How many MenuButtons stand under [param node].
func _menus(node: Node) -> int:
	var n := 1 if node is MenuButton else 0
	for c in node.get_children():
		n += _menus(c)
	return n


func _a_menu() -> Node:
	var box := Control.new()
	box.add_child(MenuButton.new())
	return box
