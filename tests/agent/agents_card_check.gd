extends Node

## agents_card_check - the Agents card ([AgentsCard]): who does each job agents do for a note, a row a role ([NoteAgents]). It
## holds:
##
## - it is the components row's, keyed by its block ([method NoteCards.make]); it stands beside every component that names roles
##   and nothing else ([method Components.standing]; control: a note of words and a voice has no Agents card), and "+" offers it
##   only where it stands beside nothing (control: not on a Table show, where it stands already);
## - its rows are the roles the note's components hand work to, the Writer (every note's words' Refine…) and the assistant: a
##   Table show's writer, painter and designer, its Sound's composer, and no rigger (shown in a format that names none); the
##   Format's narrowed to the format shown, followed as it changes (control: the Studio's are not the Letter's); the Pictures
##   that come with a format shown with no pictures hand no work, so beside a voice the card stands away (control: a format
##   that shows pictures, the Painter);
## - it writes no block while the note carries none and nothing is chosen (a note it only stands beside keeps none); a row chosen
##   is the note's role at once and its block then names every role whole; a block applied is shown on the rows and given back;
## - with no component handing a role work it stands away, and a block of the note's own stands it (control: a Table show stands
##   it);
## - the assistant's row is every note's, under its own head, on every card.
##
##   tests/run_boot_probe.sh tests/agent/agents_card_check.gd 60

var _fails: Array = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AgentsHere.register()
	Director.reset_show()
	NoteAgents.take(null)
	# (a format of the test's own, never the one the author last chose)
	Director.pin_format("full", self)
	_ok(Components.standing(["table"]).has("agents") and Components.stands_with("agents", ["table"])
		and not Components.standing(["copies", "voice"]).has("agents"),
		"it stands beside a component that names roles (control: not beside words and a voice): %s"
			% str(Components.standing(["copies", "voice"])))
	_ok(Components.offered(["copies", "voice", "direction"]).has("agents") and not Components.offered(["table"]).has("agents"),
		"\"+\" offers it where it stands beside nothing (control: not where it stands already)")

	var card := NoteCards.make("agents", {"attached": ["table"], "blocks": {}}) as AgentsCard
	_ok(card != null and NoteCards.key_of(card) == "agents", "the card is an AgentsCard keyed agents")
	if card == null:
		return _finish()
	add_child(card)
	await get_tree().process_frame
	_ok(card.in_use() == ["writer", "painter", "designer", "composer", "assistant"],
		"a Table show's roles, its Sound's and the assistant (%s)" % str(card.in_use()))
	_ok(card.row("writer").visible and card.row("designer").visible and card.row("composer").visible
		and not card.row("rigger").visible, "its rows are the roles in use, no other")
	_ok(card.row("assistant").visible and card._app_head.visible and card.row("assistant").get_parent() == card
		and card.row("writer").get_parent() == card._list, "the assistant's row is every note's, under its own head")

	# the block
	_ok(card.capture() == null, "nothing chosen and no block of the note's: it writes none")
	var row := card.row("designer")
	var at: int = row._keys.find("codex")
	row.agents.select(at)
	row.agents.item_selected.emit(at)
	_ok(NoteAgents.pick("designer")["agent"] == "codex", "a row chosen is the note's role at once (%s)"
		% NoteAgents.pick("designer"))
	var got: Variant = card.capture()
	_ok(got is Dictionary and (got as Dictionary).keys() == NoteAgents.block().keys()
		and (got as Dictionary)["designer"]["agent"] == "codex" and not (got as Dictionary).has("assistant"),
		"then its block names every role of the note's whole (%s)" % str(got))
	var block := NoteAgents.block()
	block["painter"] = {"agent": "grok", "model": "", "effort": "low"}
	NoteAgents.take(null)
	card.apply(block)
	_ok(card.row("painter").choice() == {"agent": "grok", "model": "", "effort": "low"} and card.capture() == block,
		"a block applied is on the rows and given back (%s)" % str(card.capture()))
	card.free()
	NoteAgents.take(null)

	# the format's roles, followed
	var fmt := NoteCards.make("agents", {"attached": ["format", "voice"], "blocks": {}}) as AgentsCard
	add_child(fmt)
	Director.pin_format("studio", self)
	await get_tree().process_frame
	var studio := fmt.in_use()
	Director.pin_format("letter", self)
	await get_tree().process_frame
	var letter := fmt.in_use()
	_ok(studio.has("designer") and studio.has("composer") and not studio.has("rigger"),
		"the Studio's roles are its parts' (%s)" % str(studio))
	_ok(letter.has("writer") and letter.has("painter") and not letter.has("composer") and letter != studio,
		"control: the Letter's are its own, followed as the format changes (%s)" % str(letter))
	fmt.free()

	# the parts that come with the Format (the Pictures, the Camera), counted through it
	var holder := Card.new("agents", "Agents", &"agents")
	add_child(holder)
	var full := NoteCards.make("agents", {"attached": ["copies", "voice", "format", "scenes", "illustrations", "camera"],
		"blocks": {}}) as AgentsCard
	holder.body.add_child(full)
	Director.pin_format("full", self)
	await get_tree().process_frame
	var plain_frame := full.in_use()
	var stood_full := holder.visible
	Director.pin_format("letter", self)
	await get_tree().process_frame
	_ok(plain_frame == ["writer", "assistant"] and not stood_full and full.in_use().has("painter") and holder.visible,
		"the Pictures that come with a full-frame format hand no work, and beside a voice the card stands away (%s; control: "
			% str(plain_frame) + "the Letter's pictures, the Painter: %s)" % str(full.in_use()))
	holder.queue_free()

	# standing away
	var box := Card.new("agents", "Agents", &"agents")
	add_child(box)
	var plain := NoteCards.make("agents", {"attached": ["direction"], "blocks": {}}) as AgentsCard
	box.body.add_child(plain)
	await get_tree().process_frame
	_ok(not box.visible and plain.in_use() == ["writer", "assistant"] and plain.named().is_empty(),
		"with no component handing a role work it stands away, its rows the Writer and the assistant (%s)" % str(plain.in_use()))
	plain.apply({})
	plain._show()
	_ok(box.visible, "a block of the note's own stands it")
	plain.queue_free()
	var other := Card.new("agents", "Agents", &"agents")
	add_child(other)
	var table := NoteCards.make("agents", {"attached": ["table"], "blocks": {}}) as AgentsCard
	other.body.add_child(table)
	await get_tree().process_frame
	_ok(other.visible, "control: a Table show stands it")
	box.queue_free()
	other.queue_free()
	NoteAgents.take(null)
	Director.unpin_format(self)
	Director.reset_show()
	_finish()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails.append(what)


func _finish() -> void:
	print("agents_card_check: %s" % ("ALL OK" if _fails.is_empty() else "%d FAILED" % _fails.size()))
	get_tree().quit(0 if _fails.is_empty() else 1)
