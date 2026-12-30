extends Node

## assistant_pick_check - which assistant runs, gated on what is installed. It is chosen on a note's Agents card ([AgentsCard],
## its row the app's: `[assistant]`, [NoteAgents]) and the 💬 Assistant's panel says who runs it; the rules are
## [AssistantBackends]'.
##
##   tests/run_boot_probe.sh tests/app/assistant_pick_check.gd 90
##
## Through the real main scene, in two states worked out from the registry: this machine as it is, and no
## assistant CLI at all (every CLI's program hidden in `Deps._resolved`, the cache a launch reads, and the
## Setup panel's `probed` signal re-asked). In each: Off and every assistant listed on the card's row, Off always
## choosable, a CLI choosable exactly when installed and "(not installed)" when not; the panel's line naming who
## runs a note or why none can, its tooltip paragraphs intact through Boot's re-flow; and for every possible
## choice the choice kept, the assistant that would actually run, and the reason it would not. With none
## installed the line says so, its tooltip lists every supported assistant and suggests installing one, and it
## shows on hover, the Assistant's entry open. The choice is set in memory only.
##
## The row: for each installed assistant the model and level pickers list exactly its writer's models and
## levels; a choice is stored in `[assistant] backend`, `model` and `effort`, and the panel's line follows it;
## Off has neither list; a Claude chosen before there was a model to choose still runs Sonnet; and a run takes
## what the row says, while a follow-up on a conversation pinned to another CLI keeps what that one last ran
## on (control: the same entry on the CLI the row names takes the row's).

const App := preload("res://tests/app_reach.gd")

var _fails: Array = []
var _line: Label
var _assistant: Assistant
var _card: AgentsCard
var _pick: AgentPick


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var main := App.made()
	add_child(main)
	for _i in 20:
		await get_tree().process_frame
	var chrome: Chrome = main._chrome
	var env: DepsPanel = chrome.environment
	await App.probed(main)
	_assistant = chrome.assistant
	_line = (chrome.assistant as Assistant)._backend_row
	(chrome.assistant as Assistant)._set_expanded(true)
	# (with no note it is only its name, and the line is what it opens to)
	(chrome.assistant as Assistant)._work.open("assistant")
	_card = AgentsCard.for_note({"attached": [], "blocks": {}})
	add_child(_card)
	_pick = _card.row("assistant")
	for _i in 4:
		await get_tree().process_frame
	_ok(_line != null and _line.is_visible_in_tree() == not AssistantBackends.gap().is_empty(),
		"the Assistant's panel has a line where none runs a note, and only there")
	_ok(_pick != null and _pick.is_visible_in_tree(), "the Agents card has the assistant's row")
	if _line == null or _pick == null:
		return _report()
	_state("as installed")
	await _row(chrome.assistant)
	# --- no assistant at all
	var keep := Deps._resolved.duplicate()
	for k: Variant in AssistantBackends.REGISTRY:
		Deps._resolved[AssistantBackends.dep(k)] = ""
	env.probed.emit()
	await get_tree().process_frame
	_state("no assistant")
	var tip := _line.tooltip_text
	_ok(_line.text.contains("No AI assistant is installed"), "the line says no AI assistant is installed")
	for k: Variant in AssistantBackends.REGISTRY:
		_ok(tip.contains(AssistantBackends.label(k).replace(" ", "\u00a0")), "the tooltip lists the supported %s"
			% AssistantBackends.label(k))
	_ok(tip.contains("Install one or several of them"), "the tooltip suggests installing one or several")
	_ok(_line.is_visible_in_tree(), "...and it is there to see")
	var own: EntryCard = (chrome.assistant as Assistant)._work.card("assistant")
	_ok(own.line_label.text == _line.text or (chrome.assistant as Assistant)._entries.is_empty(),
		"...and so does the Assistant's own entry, at the foot")
	(chrome.assistant as Assistant)._scroll.ensure_control_visible(_line)
	for _i in 3:
		await get_tree().process_frame
	_ok(await _hover(_line) == Boot.wrap_tip(_line.tooltip_text), "the line shows its tooltip on hover")
	await _hover(null)
	Deps._resolved = keep
	env.probed.emit()
	await get_tree().process_frame
	_state("back as installed")
	_card.queue_free()
	_report()


## The row against the CLIs worked out here: each listed, choosable only when installed; and for every possible choice, the
## assistant that would actually run and the panel's line saying so.
func _state(label: String) -> void:
	var have := AssistantBackends.REGISTRY.keys().filter(func(k: String) -> bool: return Deps.has(AssistantBackends.dep(k)))
	var keys: Array = AssistantBackends.picker_keys()
	_pick.mark_available()
	_ok(_pick.agents.item_count == keys.size(), "%s: the row lists Off and every assistant" % label)
	_ok(not _pick.agents.is_item_disabled(0), "%s: Off can always be chosen" % label)
	for i in range(1, mini(keys.size(), _pick.agents.item_count)):
		var k := String(keys[i])
		var here := have.has(k)
		_ok(_pick.agents.is_item_disabled(i) == not here, "%s: %s is %s" % [label, k, "choosable" if here else "not choosable"])
		_ok(_pick.agents.get_item_text(i).contains("(not installed)") == not here,
			"%s: %s says whether it is installed" % [label, k])
	var was: Variant = Settings.read("assistant", "backend", "")
	for k: Variant in keys:
		Settings.write("assistant", "backend", k)
		var usable := have.has(k)
		_ok(AssistantBackends.choice() == k, "%s: the choice '%s' is kept as chosen" % [label, k])
		_ok(AssistantBackends.runnable() == (k if usable else ""),
			"%s: chosen '%s', the assistant that runs is '%s'" % [label, k, AssistantBackends.runnable()])
		_ok(_line.visible != usable and (_assistant._work.card("assistant") as EntryCard)._head.tooltip_text
			== _line.tooltip_text,
			"%s: chosen '%s', the line shows only where none runs, and the name says it on hover" % [label, k])
		_ok(AssistantBackends.gap().is_empty() == usable, "%s: chosen '%s', the reason is '%s'"
			% [label, k, AssistantBackends.gap()])
		_ok(_line.text.contains(AssistantBackends.label(k)) == usable, "%s: chosen '%s', the line says '%s'"
			% [label, k, _line.text])
		var paras := _line.tooltip_text.split("\n\n")
		_ok(Boot.wrap_tip(_line.tooltip_text).split("\n\n").size() == paras.size(),
			"%s: the tooltip keeps its paragraphs through Boot's re-flow" % label)
	Settings.write("assistant", "backend", was)


## The agent, model and level row, for every assistant this machine has (each forced present, so every one is checked).
func _row(a: Assistant) -> void:
	var pick := _pick
	var kept := {}
	for k: Variant in ["backend", "model", "effort"]:
		kept[k] = Settings._cfg.get_value("assistant", k) if Settings._cfg.has_section_key("assistant", k) else null
	var resolved := Deps._resolved.duplicate()
	for k: Variant in AssistantBackends.REGISTRY:
		Deps._resolved[AssistantBackends.dep(k)] = OS.get_executable_path()
	pick.mark_available()
	a._refresh_backend_pick()
	for k: Variant in AssistantBackends.REGISTRY:
		var i := pick._keys.find(k)
		pick.agents.select(i)
		pick.agents.item_selected.emit(i)
		var backend: GDScript = Registry.field(TextGen.REGISTRY, AssistantBackends.writer(k), "backend")
		var want_m: Array = (backend.call("models") as Array).map(func(m: Dictionary) -> String: return String(m["label"]))
		var got_m: Array = range(pick.models.item_count).map(func(j: int) -> String: return pick.models.get_item_text(j))
		var want_e: Array = (backend.call("efforts", "") as Array).map(func(e: Dictionary) -> String: return String(e["label"]))
		var got_e: Array = range(pick.efforts.item_count).map(func(j: int) -> String: return pick.efforts.get_item_text(j))
		_ok(got_m == want_m and got_e == want_e, "%s: the model and level lists are its writer's (%s / %s)" % [k, got_m, got_e])
		_ok(Settings.read("assistant", "backend", "") == k and Settings.read("assistant", "model", "x") == ""
			and Settings.read("assistant", "effort", "x") == "", "%s: chosen, it is stored with its Defaults" % k)
		_ok(_line.text.contains(AssistantBackends.label(k)), "%s: the panel's line follows the choice (%s)" % [k, _line.text])
		if pick.models.item_count > 1:
			pick.models.select(1)
			pick.models.item_selected.emit(1)
			_ok(Settings.read("assistant", "model", "") == String(pick.models.get_item_metadata(1)),
				"%s: a model chosen is stored (%s)" % [k, Settings.read("assistant", "model", "")])
		# A run takes what the row says - on the CLI it is pinned to
		var entry := {"backend": k, "session_id": ""}
		var run: Dictionary = a._run_for(entry, "/f/p.txt")
		_ok(String(run["model"]) == pick.model and String(run["effort"]) == pick.effort,
			"%s: a run takes the row's model and level ('%s', '%s')" % [k, run["model"], run["effort"]])
		_ok((k == "grok_cli") == run.has("fresh"), "%s: %s handed a fresh session id"
			% [k, "is" if k == "grok_cli" else "is not"])
	var other := {"backend": "codex_cli", "session_id": "th-1", "model": "gpt-old", "effort": "low"}
	NoteAgents.choose("assistant", {"agent": "claude_cli", "model": "sonnet", "effort": "high"})
	var run2: Dictionary = a._run_for(other, "/f/p.txt")
	_ok(String(run2["model"]) == "gpt-old" and String(run2["effort"]) == "low",
		"a follow-up pinned to another CLI keeps what it last ran on")
	NoteAgents.choose("assistant", {"agent": "codex_cli", "model": "gpt-new", "effort": "medium"})
	run2 = a._run_for(other, "/f/p.txt")
	_ok(String(run2["model"]) == "gpt-new", "the control: on the CLI the row names, it takes the row's")
	_ok(pick.agent == "codex_cli" and pick.model == "gpt-new", "the row follows a choice written under it")
	# OFF: no model, no level
	pick.agents.select(0)
	pick.agents.item_selected.emit(0)
	_ok(pick.models.item_count == 0 and pick.models.disabled and pick.efforts.disabled
		and Settings.read("assistant", "backend", "x") == "", "Off has no model and no level, and is stored as Off")
	# A Claude chosen before there was a model to choose: it reads Sonnet
	Settings.write("assistant", "backend", "claude_cli")
	for k: Variant in ["model", "effort"]:
		if Settings._cfg.has_section_key("assistant", k):
			Settings._cfg.erase_section_key("assistant", k)
	var legacy := NoteAgents.pick("assistant")
	_ok(legacy["agent"] == "claude_cli" and legacy["model"] == "sonnet" and legacy["effort"] == "",
		"a Claude chosen before the model could be still runs Sonnet (%s)" % str(legacy))
	await get_tree().process_frame
	Deps._resolved = resolved
	for k: Variant in kept:
		if kept[k] == null:
			if Settings._cfg.has_section_key("assistant", k):
				Settings._cfg.erase_section_key("assistant", k)
		else:
			Settings._cfg.set_value("assistant", k, kept[k])
	_card._show()
	a._refresh_backend_pick()


## Point at [param c] (null: move off everything) and return the tooltip that comes up, "" if none.
func _hover(c: Control) -> String:
	var at := c.get_global_rect().get_center() if c != null else Vector2(2, 2)
	for i in 4:
		var mm := InputEventMouseMotion.new()
		mm.position = at + Vector2(i, 0)
		mm.global_position = mm.position
		get_viewport().push_input(mm, true)
		await get_tree().process_frame
	if c == null:
		return ""
	var over := get_viewport().gui_get_hovered_control()
	_ok(over == c, "the pointer is over the %s at %s (it is over %s)" % [c.get_class(), c.get_global_rect(),
		over.get_path() if over != null else "nothing"])
	await get_tree().create_timer(float(ProjectSettings.get_setting("gui/timers/tooltip_delay_sec", 0.5)) + 0.7).timeout
	return _tooltip_text(get_tree().root)


## The text of a tooltip on screen, "" when none is.
func _tooltip_text(n: Node) -> String:
	for c in n.get_children(true):
		if c is PopupPanel and (c as PopupPanel).visible:
			for l in c.get_children(true):
				if l is Label:
					return (l as Label).text
		var t := _tooltip_text(c)
		if not t.is_empty():
			return t
	return ""


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)
		print("  FAIL  " + msg)


func _report() -> void:
	if _fails.is_empty():
		print("assistant_pick_check: ALL OK")
		get_tree().quit(0)
		return
	print("assistant_pick_check: %d FAILURE(S)" % _fails.size())
	get_tree().quit(1)
