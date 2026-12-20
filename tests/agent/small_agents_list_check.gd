extends Node

## small_agents_list_check - the note's small agents on its Agents card ([SmallAgentsList], [AgentsCard], [SmallAgent]). It
## holds:
##
## - a note whose Environment keeps dragons opens with them as its small agents, one each, and is told once that it changed; its
##   block then keeps them as `small`, and the shows read them in the document's `agents` (control: a note with none moves none
##   and is told nothing);
## - the block the note opened with, applied again before it is saved, keeps them; the block saved with them gives them as they
##   are, and nothing is moved again (control: the saved block with one taken away keeps it away);
## - "+ Add" adds one drawn inside its safe ranges, the playing show handed the list and the note told;
## - "Roll unlocked" draws every unlocked agent again and keeps a locked one whole (control: the unlocked one changes);
## - its form sets a value held to its bounds, and ↺ hands it back to its number;
## - its Refine is told every value with its bounds, every routine and every body; its words, changed, land on the agent held to
##   their bounds, and what was held is said (control: words it cannot read are said and change nothing);
## - the list shows where the format shown flies small agents (control: a format that flies none, with none kept, shows none);
## - beside episodes it lists those of the open one and every episode's, another's as that one is opened, the whole list kept
##   either way; one added is the open one's, "Every episode" ticked lets it fly in all, and Roll unlocked reaches only those
##   shown (control: with no episode said, all are listed);
## - an entry stays the same node, open, as others come and go round it, and as it is rolled, locked and renamed.
##
##   tests/run_boot_probe.sh tests/agent/small_agents_list_check.gd 60

var _fails: Array = []


## A panel as the card sees it: its document's parts, told it changed, handing the playing show a block.
class Workspace:
	extends Node
	var document_parts := {}
	var touched := 0
	var live: Array = []
	var feed := EpisodeFeed.new()

	signal episode_changed

	func episode_feed() -> EpisodeFeed:
		return feed

	func touch() -> void:
		touched += 1

	func publish_live_block(key: String, block: Dictionary) -> void:
		live.append([key, block])


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AgentsHere.register()
	Director.reset_show()
	NoteAgents.take(null)
	Director.pin_format("city", self)
	var opened := {"table": {}, "environment": {"elements": [{"kind": "city_lights", "seed": 7},
		{"kind": "dragons", "seed": 5}], "placed": true}}
	var ws := Workspace.new()
	add_child(ws)
	var card := NoteCards.make("agents", {"attached": ["table"], "blocks": opened, "workspace": ws}) as AgentsCard
	ws.add_child(card)
	await get_tree().process_frame
	await get_tree().process_frame
	var list := card.small_agents()
	var got: Variant = card.capture()
	var small: Array = (got as Dictionary).get("small", []) if got is Dictionary else []
	var doc: Dictionary = (ws.document_parts["agents"] as Callable).call() if ws.document_parts.get("agents") is Callable else {}
	_ok(list.list.size() == 3 and small.size() == 3 and ws.touched == 1
		and ((doc.get("agents", {}) as Dictionary).get("small", []) as Array).size() == 3,
		"a note's Environment dragons open as its three small agents, the note told once, its block and the document keeping them (%d, told %d)"
		% [small.size(), ws.touched])
	var plain_ws := Workspace.new()
	add_child(plain_ws)
	var plain := NoteCards.make("agents", {"attached": ["table"], "blocks": {"table": {}}, "workspace": plain_ws}) as AgentsCard
	plain_ws.add_child(plain)
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(plain.small_agents().list.is_empty() and plain_ws.touched == 0 and plain.capture() == null,
		"control: a note with none moves none, is told nothing and keeps no block")

	# the block applied again
	card.apply({})
	var kept := list.list.size()
	var saved: Dictionary = card.capture()
	card.apply(saved)
	var again := list.list.size()
	var fewer := saved.duplicate(true)
	(fewer["small"] as Array).remove_at(1)
	card.apply(fewer)
	_ok(kept == 3 and again == 3,
		"the block it opened with, applied again before a save, keeps them; the saved one gives them as they are")
	_ok(list.list.size() == 2, "control: the saved block with one taken away keeps it away")
	card.apply(saved)

	# + Add
	var told := ws.touched
	ws.live.clear()
	list.add()
	var added: Dictionary = list.list.back()
	var v := SmallAgent.values_of(added)
	_ok(list.list.size() == 4 and float(v["length"]) >= 28.0 and float(v["length"]) <= 36.0 and ws.touched == told + 1
		and not ws.live.is_empty() and ws.live.back()[0] == "agents"
		and ((ws.live.back()[1] as Dictionary)["small"] as Array).size() == 4,
		"+ Add adds one drawn inside its safe ranges, the playing show handed the list and the note told (%s)" % str(added))

	# Roll unlocked
	list.set_value(0, "color", "#9b55d6")
	list.set_locked(1, true)
	var locked: Dictionary = (list.list[1] as Dictionary).duplicate(true)
	var free: Dictionary = (list.list[0] as Dictionary).duplicate(true)
	list.roll_unlocked()
	_ok(list.list[1] == locked and (list.list[0] as Dictionary)["color"] == "#9b55d6",
		"Roll unlocked keeps a locked agent whole and a value set")
	_ok(int(list.list[0]["seed"]) != int(free["seed"]) and SmallAgent.values_of(list.list[0]) != SmallAgent.values_of(free),
		"control: the unlocked one is drawn again")

	# its form
	var e: EntryCard = list.card_of(0)
	e.open = true
	await get_tree().process_frame
	var form: SchemaForm = list.form_of(0)
	form.edit("length", 1.0e7)
	await get_tree().process_frame
	var long := float((list.list[0] as Dictionary).get("length", 0.0))
	form.edit("length", null)
	await get_tree().process_frame
	_ok(form != null and is_equal_approx(long, 100000.0) and not (list.list[0] as Dictionary).has("length"),
		"its form sets a value held to its bounds (%.0f m), and ↺ hands it back to its number" % long)

	# its Refine's words
	var name := String(list.list[2]["name"])
	var chat := list.chat_for(name)
	var text := String(chat.read_text.call())
	var at := text.find("\nhorns: ") + 1
	var end := text.find("\n", at)
	chat.apply.call(at, end - at, "horns: 7")
	var fault := String(chat.check.call(String(chat.read_text.call()).replace("\nhorns: 2", "\nhorns: 7")))
	_ok(is_equal_approx(float((list.list[2] as Dictionary).get("horns", -1.0)), 2.0) and fault.contains("horns is held"),
		"its Refine's words land held to their bounds, and what was held is said (%s)" % fault)
	var info: Dictionary = chat.about.call()
	var prompt := WriterChat.system_of(info, true, chat.rules) + WriterChat.first_message(info, text, "longer horns", "", "",
		chat.rules) + WriterChat.turn_message(text, text + "\nglow: 2", "brighter", chat.rules)
	var named := SmallAgent.fields().keys().all(func(k: String) -> bool: return prompt.contains("- %s (" % k))
	_ok(named and prompt.contains("tumble") and prompt.contains("Serpent dragon") and prompt.contains("longer horns")
		and prompt.contains("glow: 2") and Rules.missing.is_empty(),
		"its Refine is told every value with its bounds, every routine's tracks and every body, its words and the author's")
	var before: Dictionary = (list.list[2] as Dictionary).duplicate(true)
	chat.apply.call(0, 0, "wings: 2\n")
	var said := String(chat.check.call("wings: 2"))
	_ok(list.list[2] == before and said.contains("wings is no value"),
		"control: words it cannot read are said and change nothing")

	await _by_episode()

	# where it shows
	var shown := list.visible
	plain.small_agents().show_list([])
	Director.pin_format("letter", self)
	await get_tree().process_frame
	var letter := plain.small_agents().visible
	Director.pin_format("city", self)
	await get_tree().process_frame
	_ok(shown and plain.small_agents().visible, "the list shows where the format shown flies small agents")
	_ok(not letter, "control: a format that flies none, with none kept, shows none")

	ws.queue_free()
	plain_ws.queue_free()
	NoteAgents.take(null)
	Director.unpin_format(self)
	Director.reset_show()
	_finish()


class Numbered:
	extends EpisodeFeed
	var number := 0

	func seed() -> int:
		return number


func _by_episode() -> void:
	var ws := Workspace.new()
	var feed := Numbered.new()
	feed.number = 7
	ws.feed = feed
	add_child(ws)
	var kept: Array = [{"name": "Dragon", "seed": 1, "only": 8}, {"name": "Eagle", "seed": 2, "only": 7, "maker": "raptor"},
		{"name": "Gull", "seed": 3, "maker": "raptor"}]
	var card := NoteCards.make("agents", {"attached": ["table"], "blocks": {"table": {}, "agents": {"small": kept}},
		"workspace": ws}) as AgentsCard
	ws.add_child(card)
	await get_tree().process_frame
	var list := card.small_agents()
	var names := func() -> Array: return list._entries.cards().map(func(c: Control) -> String:
		return (c as EntryCard).name_label.text)
	_ok(names.call() == ["Eagle", "Gull"] and list.list.size() == 3, "the open episode's and every episode's are listed (%s)"
		% str(names.call()))
	var eagle := list.card_of(1)
	eagle.open = true
	await get_tree().process_frame
	feed.number = 8
	ws.episode_changed.emit()
	await get_tree().create_timer(0.5).timeout
	_ok(names.call() == ["Dragon", "Gull"] and not is_instance_valid(eagle) and ws.touched == 0,
		"another opened, its own come and the last one's are gone, nothing said to the note (%s)" % str(names.call()))
	feed.number = 7
	ws.episode_changed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	eagle = list.card_of(1)
	eagle.open = true
	var other: Dictionary = (list.list[0] as Dictionary).duplicate(true)
	list.add()
	_ok(int((list.list.back() as Dictionary)["only"]) == 7 and (names.call() as Array).size() == 3, "one added is the open one's")
	list.roll_unlocked()
	list.set_locked(1, true)
	list.set_value(1, "name", "Great eagle")
	list.remove(2)
	_ok(list.list[0] == other, "Roll unlocked leaves another episode's as it is")
	_ok(is_instance_valid(eagle) and list.card_of(1) == eagle and eagle.open and eagle.name_label.text == "Great eagle"
		and list.form_of(1) != null, "an entry is the same node, open, as one after it goes and it is rolled, locked and renamed")
	list.set_every(1, true)
	_ok(not (list.list[1] as Dictionary).has("only") and list.card_of(1) == eagle, "Every episode ticked, it flies in all")
	list.set_every(1, false)
	_ok(int((list.list[1] as Dictionary)["only"]) == 7, "unticked, in the open one alone")
	var has := func() -> bool: return list._shown.values().all(func(s: SmallAgentsList.Shown) -> bool: return s.picture.texture != null)
	var waited := 0
	while not has.call() and waited < 200:
		waited += 1
		await get_tree().create_timer(0.1).timeout
	_ok(has.call(), "each has its picture, drawn off the app's thread")
	list.episode = SmallAgent.ANY
	await get_tree().process_frame
	_ok(list.count() == list.list.size() and (names.call() as Array).size() == list.list.size(),
		"control: with no episode said, all are listed")
	ws.queue_free()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails.append(what)


func _finish() -> void:
	print("small_agents_list_check: %s" % ("ALL OK" if _fails.is_empty() else "%d FAILED" % _fails.size()))
	get_tree().quit(0 if _fails.is_empty() else 1)
