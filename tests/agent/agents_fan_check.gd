extends "res://tests/probe_case.gd"

## agents_fan_check - the Agents panel's entries as the back of the note's cards ([AgentsAtWork], its [UnderFan]).
##
##   tests/run_boot_probe.sh tests/agent/agents_fan_check.gd 60
##
## - A role at work or open is out, whole, one running over one waiting; every other is in the fan, the last role on top, each
##   lower and drawn under the one before it (control: one opened comes out, and goes back as it is closed).
## - One that made something stands over every one at rest, and one that failed over that (control: at rest again, it goes back).
## - The Assistant with no note is its name in the fan, with no line; its first note brings it out (control: with one, it is out).
##   With no assistant installed it is out, saying so. Both are made so here, whatever this machine has.
## - The open one stands over all that are out, one at work under it. The panel comes up with whoever is at work open, and with
##   nobody at work none is (control: one finished had been left open).
## - One opened in a panel with no room left for it is scrolled to, whole (control: it is out of view as it opens).
## - Turned round, every rib stands on the other edge, those that never did anything too.


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _fanned()
	await _noteless()
	await _in_view()
	print("agents_fan_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _fanned() -> void:
	var roles: Array = NoteAgents.ROLES.keys()
	var w := AgentsAtWork.new(PackedStringArray(roles))
	w.size = Vector2(400, 600)
	add_child(w)
	await _frames(2)
	w.tell(roles[0], "running", "x")
	w.tell(roles[2], "queued", "y")
	_ok(_in(w) == [roles[0], roles[2]], "those at work are out, one running over one waiting (%s)" % str(_in(w)))
	# (the builder's, first of all, lies deepest)
	var rest := [PipelineRow.BUILDER] + roles.filter(func(r: String) -> bool: return not r in [roles[0], roles[2]])
	_ok(_in(w.fan) == rest, "every other is in the fan, the last role on top (%s)" % str(_in(w.fan)))
	w.tell(rest[0], "done", "made")
	w.tell(rest[1], "failed", "why")
	_ok(_in(w.fan) == rest.slice(2) + [rest[0], rest[1]], "those with something to say stand over those at rest (%s)"
		% str(_in(w.fan)))
	w.tell(rest[1], "", "")
	w.tell(rest[0], "", "")
	_ok(_in(w.fan) == rest, "THE CONTROL: at rest again, each goes back to its place")
	await _frames(60)
	var ribs := w.fan.get_children().filter(func(n: Node) -> bool: return (n as Control).visible)
	var top: Control = ribs[-1]
	var next: Control = ribs[-2]
	_ok(is_equal_approx(top.position.y + top.size.y - next.position.y, UnderFan.OVER) and next.get_index() < top.get_index()
		and is_equal_approx((ribs[0] as Control).position.y + (ribs[0] as Control).size.y, w.fan.size.y),
		"each lies under the one before it, the deepest on the foot")
	var was := AgentJobs.lately_path
	AgentJobs.lately_path = "user://agents_fan_check_none.json"
	var by_owner := w.told
	w.told = PackedStringArray()
	w.look()
	w.told = by_owner
	var shown := w.fan.get_children().filter(func(n: Node) -> bool: return (n as Control).visible)
	_ok(shown.is_empty(), "with no job to show, no role is shown (%d are)" % shown.size())
	_ok(ribs.size() > 1, "THE CONTROL: told, they were")
	AgentJobs.lately_path = was
	for r: Control in w.fan.get_children():
		r.visible = true
	w.tell(roles[0], "running", "x")
	w.tell(roles[2], "queued", "y")
	w.open(rest[0])
	_ok(_in(w) == [rest[0], roles[0], roles[2]] and not _in(w.fan).has(rest[0]),
		"opened, it comes out, over those at work (%s)" % str(_in(w)))
	w.open_active()
	_ok(_open(w) == [roles[0]], "coming up, the one at work is open and no other (%s)" % str(_open(w)))
	w.tell(roles[0], "done", "x")
	w.tell(roles[2], "done", "y")
	_ok(_open(w) == [roles[0]], "THE CONTROL: finished, it is left open")
	w.open_active()
	_ok(_open(w).is_empty(), "...and with nobody at work, coming up, none is")
	w.tell(roles[0], "running", "x")
	w.tell(roles[2], "queued", "y")
	_ok(_in(w.fan) == rest, "closed, it goes back to its place")
	var edge := func() -> Array: return w._ribs.values().map(func(r: Control) -> int:
		return ((r.get_child(0) as Control).get_theme_stylebox("panel") as StyleBoxFlat).border_width_right)
	_ok(not (edge.call() as Array).has(AgentsAtWork.SPINE), "THE CONTROL: none stands on the right edge")
	w.layout_direction = Control.LAYOUT_DIRECTION_RTL
	await _frames(3)
	_ok((edge.call() as Array).all(func(b: int) -> bool: return b == AgentsAtWork.SPINE), "turned round, every one does")
	w.queue_free()


# The Assistant with no note, then one: where its program is there, and where no assistant's is.
func _noteless() -> void:
	var keep := Deps._resolved.duplicate()
	var cfg: ConfigFile = Files.settings().get("_cfg")
	var chose: Variant = cfg.get_value("assistant", "backend", "")
	cfg.set_value("assistant", "backend", "claude_cli")
	for id: String in AssistantBackends.REGISTRY:
		Deps._resolved[AssistantBackends.dep(id)] = "/nowhere/" + id
	var dir := "user://agents_fan_check_none"
	Files.remove_tree(ProjectSettings.globalize_path(dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	Assistant.root = dir
	var a: Assistant = preload("res://src/app/assistant.gd").new()
	a.hold = true
	add_child(a)
	await _frames(2)
	a._set_expanded(true)
	await _frames(5)
	var own := a._work.card("assistant")
	_ok(_in(a._work.fan).has("assistant") and not own.line_label.visible and not own.open,
		"with no note, its name alone is in the fan")
	a._work.open("assistant")
	await _frames(2)
	_ok(_in(a._work).has("assistant") and a._list_col.get_child_count() == 1, "opened, it says what it is for")
	a._work.open("assistant", false)
	var f := FileAccess.open(dir.path_join("0001.assistant.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"index": 1, "query": "a note", "status": "done", "response": "done", "backend": "claude_cli"}))
	f.close()
	a._load_existing()
	a._work.open("assistant")
	_ok(own.open and _in(a._work).has("assistant"), "THE CONTROL: with a note, opened, it is out")
	a._entries.clear()
	a._refresh_list()
	_ok(not own.open and _in(a._work.fan).has("assistant"), "and with its last one gone it is a name again")
	for id: String in AssistantBackends.REGISTRY:
		Deps._resolved[AssistantBackends.dep(id)] = ""
	a._refresh_backend_pick()
	a._refresh_list()
	a._work.look()
	_ok(_in(a._work).has("assistant") and own.line_label.visible and own.line_label.text.containsn("no AI assistant"),
		"with no assistant installed it is out, saying so (%s)" % own.line_label.text)
	Deps._resolved = keep
	cfg.set_value("assistant", "backend", chose)
	a.queue_free()
	Files.remove_tree(ProjectSettings.globalize_path(dir))


# The Assistant's panel, more in it than it can show.
func _in_view() -> void:
	var dir := "user://agents_fan_check"
	Files.remove_tree(ProjectSettings.globalize_path(dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	# (more than the tallest panel a probe has shows)
	for i in range(1, 80):
		var f := FileAccess.open(dir.path_join("%04d.assistant.json" % i), FileAccess.WRITE)
		f.store_string(JSON.stringify({"index": i, "query": "note %d" % i, "status": "done", "response": "done",
			"backend": "claude_cli"}))
		f.close()
	Assistant.root = dir
	var a: Assistant = preload("res://src/app/assistant.gd").new()
	a.hold = true
	add_child(a)
	await _frames(2)
	a._set_expanded(true)
	a._work.open("assistant")
	await _frames(5)
	var hidden := func(c: Control) -> float: return c.global_position.y + c.size.y - a._scroll.global_position.y - a._scroll.size.y
	for role: String in ["rigger", "painter"]:
		a._scroll.scroll_vertical = 0
		await _frames(2)
		var under := float(hidden.call(a._work))
		a._work.open(role)
		var c := a._work.card(role)
		if role == "rigger":
			_ok(under > 20.0, "THE CONTROL: where %s goes as it opens is out of view (%d px)" % [role, under])
		else:
			_ok(not a._work.card("rigger").open, "one entry open at a time: opening %s closes rigger" % role)
		await get_tree().create_timer(1.2).timeout
		_ok(float(hidden.call(c)) <= 1.0 and c.global_position.y >= a._scroll.global_position.y - 1.0 and c.size.y > 60.0,
			"and is brought in, whole (%d px of %d)" % [hidden.call(c), c.size.y])
	a.queue_free()
	Files.remove_tree(ProjectSettings.globalize_path(dir))


static func _open(w: AgentsAtWork) -> Array:
	return AgentsAtWork.roles().keys().filter(func(role: String) -> bool: return w.card(role).open)


static func _in(home: Node) -> Array:
	return home.get_children().filter(func(n: Node) -> bool: return n.has_meta(AgentsAtWork.ROLE)).map(
		func(n: Node) -> String: return n.get_meta(AgentsAtWork.ROLE))


func _frames(k: int) -> void:
	for _i in k:
		await get_tree().process_frame
