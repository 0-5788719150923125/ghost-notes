extends VBoxContainer
class_name SmallAgentsList

## SmallAgentsList - the note's small agents on its Agents card ([AgentsCard], [SmallAgent]), listed as Props are: each an entry
## ([EntryCard]) with its picture, its name, a line of what it is and flies, its padlock and its ×. Opened, it shows Used (set
## aside, it flies none), Roll (every value it does not set drawn again from its safe range; a locked agent keeps all of it),
## Refine… (where somebody talks a text over: its values as words, changed by a designer as the person asks, read back held to
## their bounds) and its properties in one form ([method SchemaForm.bound]), each value it does not set shown at what its number
## draws (↺ hands it back to its number). "+ Add" adds one drawn from safe values; "Roll unlocked" draws every unlocked one again.
##
## It holds the list ([member list]) and says each change ([signal changed]); its owner keeps it in the note.
##
## Test: tests/agent/small_agents_list_check.gd.

## The list changed: its owner keeps it.
signal changed

const PICTURE := Vector2(88, 66)
## How many lines an entry's line is held to, so what it says never moves the buttons under it.
const LINE_LINES := 2

## The agents, each a spec ([method SmallAgent.clean]).
var list: Array = []
## The note's folder, where each agent's Refine keeps its conversation ([method TextRefine.folder_for]); "" for none.
var folder := ""
## The note's title, for what its Refine is told.
var title := ""

var _head: HBoxContainer
var _add: Button
var _roll_all: Button
var _box: VBoxContainer
var _open := {}                  # entry key -> whether it is open
var _cards: Array = []           # an EntryCard an agent
var _pictures: Array = []        # each agent's picture
var _forms: Array = []           # each agent's form, null until it is opened
var _refines := {}               # conversation folder -> TextRefine


func _init() -> void:
	add_theme_constant_override("separation", 4)
	_head = Controls.row(6)
	var label := Controls.label("Small agents", 11)
	label.modulate = Color(1, 1, 1, 0.6)
	label.tooltip_text = "Small 3D agents that live in the note's world, each its body and the routines it flies."
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(label)
	_add = Controls.button("+ Add", "Add a small agent, every value drawn from its safe range.", add)
	_add.add_theme_font_size_override("font_size", 12)
	_head.add_child(_add)
	_roll_all = Controls.button("Roll unlocked",
		"Every unlocked agent drawn again: each value you have not set drawn anew from its safe range.", roll_unlocked)
	_roll_all.add_theme_font_size_override("font_size", 12)
	_head.add_child(_roll_all)
	add_child(_head)
	_box = Controls.column(4)
	add_child(_box)


## The list shown as [param specs] (each made safe), with nothing said.
func show_list(specs: Array) -> void:
	var now := SmallAgent.clean_list(specs)
	if now == list:
		return
	list = now
	_build()


# --- what a hand does -----------------------------------------------------------------------------------------------

## One more agent, drawn from safe values by a fresh number; none past [constant SmallAgent.MOST].
func add() -> void:
	if list.size() >= SmallAgent.MOST:
		return
	list.append(SmallAgent.drawn(Roll.fresh(), list))
	_open["a:%d" % (list.size() - 1)] = true
	_build()
	changed.emit()


## Every agent that is not locked drawn again ([method SmallAgent.rolled]).
func roll_unlocked() -> void:
	var any := false
	for i in list.size():
		if (list[i] as Dictionary).get("locked") != true:
			list[i] = SmallAgent.rolled(list[i], Roll.fresh())
			any = true
	if any:
		_build()
		changed.emit()


## Agent [param i] drawn again, unless it is locked.
func roll(i: int) -> void:
	if i < 0 or i >= list.size() or (list[i] as Dictionary).get("locked") == true:
		return
	list[i] = SmallAgent.rolled(list[i], Roll.fresh())
	_build()
	changed.emit()


## Agent [param i] locked ([param on]) or not: locked, Roll keeps it as it is.
func set_locked(i: int, on: bool) -> void:
	if i < 0 or i >= list.size():
		return
	if on:
		list[i]["locked"] = true
	else:
		(list[i] as Dictionary).erase("locked")
	_build()
	changed.emit()


## Agent [param i] flying ([param on]) or set aside, everything set on it kept.
func set_used(i: int, on: bool) -> void:
	if i < 0 or i >= list.size():
		return
	if on:
		(list[i] as Dictionary).erase("off")
	else:
		list[i]["off"] = true
	_shown(i)
	changed.emit()


## Agent [param i] taken away.
func remove(i: int) -> void:
	if i < 0 or i >= list.size():
		return
	list.remove_at(i)
	_open.clear()
	_build()
	changed.emit()


## Agent [param i]'s value [param key] set to [param value] (null: drawn by its number again).
func set_value(i: int, key: String, value: Variant) -> void:
	if i < 0 or i >= list.size():
		return
	var now := SmallAgent.with_value(list[i], key, value)
	if key == "name" and now.get("name") != (list[i] as Dictionary).get("name"):
		now["name"] = _unique(String(now["name"]), i)
	if now == list[i]:
		return
	list[i] = now
	_shown(i)
	changed.emit()


## [param name] as agent [param i]'s, numbered where another has it already.
func _unique(name: String, i: int) -> String:
	var others := list.filter(func(a: Dictionary) -> bool: return a != list[i])
	return name if not others.any(func(a: Dictionary) -> bool: return a.get("name") == name) \
		else SmallAgent.free_name(others, name)


## The place in the list of the agent named [param name], -1 for none.
func find(name: String) -> int:
	for i in list.size():
		if String((list[i] as Dictionary).get("name", "")) == name:
			return i
	return -1


# --- the entries ------------------------------------------------------------------------------------------------------

## Every agent's entry drawn again, open as it was.
func _build() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_cards.clear()
	_pictures.clear()
	_forms.clear()
	for i in list.size():
		# (an entry open fills itself as it is made, its form in its place)
		_forms.append(null)
		_cards.append(_entry(i))
		_box.add_child(_cards[i])
	_add.disabled = list.size() >= SmallAgent.MOST
	_add.tooltip_text = "Add a small agent, every value drawn from its safe range." if not _add.disabled \
		else "A note keeps at most %d small agents." % SmallAgent.MOST
	_roll_all.visible = not list.is_empty()


## Agent [param i]'s entry: its picture, name, line, padlock and ×; opened, its verbs and its form, built as it first opens.
func _entry(i: int) -> EntryCard:
	var spec: Dictionary = list[i]
	var en := Entry.new("a:%d" % i, String(spec.get("name", "")), _line(spec), SmallAgent.line_of(spec))
	var pic := TextureRect.new()
	pic.custom_minimum_size = PICTURE
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture = ImageTexture.create_from_image(SmallAgent.picture(spec, Vector2i(PICTURE)))
	pic.mouse_filter = Control.MOUSE_FILTER_PASS
	en.picture = pic
	_pictures.append(pic)
	var locked: bool = spec.get("locked") == true
	en.locked = locked
	en.lock = func() -> void: set_locked(_index_of(en.key), not locked)
	en.lock_tip = "Locked: Roll keeps it as it is. Press to unlock it, and Roll draws every value you have not set anew." \
		if locked else "Unlocked: Roll draws every value you have not set anew. Press to lock it and keep it."
	en.remove = func() -> void: remove(_index_of(en.key))
	en.remove_tip = "Take this agent away, with everything set on it."
	var e := EntryCard.of(en, _open)
	e.hold_lines(LINE_LINES)
	e.fill_on_open(func() -> void: _fill(e, _index_of(en.key)))
	return e


## The place in the list of the entry keyed [param key] (`a:N`).
func _index_of(key: String) -> int:
	return int(key.substr(2))


## [param spec]'s line: what it is, and that it is set aside.
func _line(spec: Dictionary) -> String:
	return ("Set aside - " if spec.get("off") == true else "") + SmallAgent.line_of(spec)


## Agent [param i]'s entry [param e] given what it can do: Used, Roll, Refine… and its form.
func _fill(e: EntryCard, i: int) -> void:
	if i < 0 or i >= list.size():
		return
	var spec: Dictionary = list[i]
	var verbs := HFlowContainer.new()
	verbs.add_theme_constant_override("h_separation", 4)
	verbs.add_theme_constant_override("v_separation", 4)
	var tick := CheckBox.new()
	tick.text = "Used"
	tick.focus_mode = Control.FOCUS_NONE
	tick.button_pressed = spec.get("off") != true
	tick.tooltip_text = "Ticked, it lives in the note's world; unticked, it is set aside, with everything set on it."
	tick.toggled.connect(func(on: bool) -> void: set_used(i, on))
	verbs.add_child(tick)
	var again := Controls.button("Roll", "Another of it: every value you have not set drawn again, inside its safe range.",
		func() -> void: roll(i))
	again.add_theme_font_size_override("font_size", 12)
	again.disabled = spec.get("locked") == true
	if again.disabled:
		again.tooltip_text = "It is locked: unlock it to roll it."
	verbs.add_child(again)
	if TalkedOver.offered():
		var refine := Controls.button("Refine…",
			"Talk it over with a designer: say what to change - its body, its colors, how it flies - and its values change to match, inside their bounds.")
		refine.toggle_mode = true
		refine.add_theme_font_size_override("font_size", 12)
		refine.pressed.connect(func() -> void: _refine(String((list[i] as Dictionary).get("name", "")), refine))
		verbs.add_child(refine)
	e.options.add_child(verbs)
	var form := SchemaForm.bound(_rows(spec), func(key: Variant) -> Variant: return _read(i, String(key)),
		func(key: Variant, value: Variant) -> void: set_value(i, String(key), value))
	form.family = &"format"
	e.options.add_child(form)
	_forms[i] = form


## Agent [param i]'s value [param key] as it sets it, null where it does not (shown at what its number draws).
func _read(i: int, key: String) -> Variant:
	if i < 0 or i >= list.size():
		return null
	return (list[i] as Dictionary).get(key)


## The form's rows for [param spec]: its name, then every value ([method SmallAgent.fields]), each it does not set at what its
## number draws and unset (↺) back to it.
func _rows(spec: Dictionary) -> Dictionary:
	var out := {"name": {"label": "Name", "type": "text", "default": String(spec.get("name", "")),
		"blurb": "What it is called on this card."}}
	var drawn := SmallAgent.shown(spec)
	for k: String in drawn:
		var row: Dictionary = (drawn[k] as Dictionary).duplicate()
		row["unset"] = null
		out[k] = row
	return out


## Agent [param i]'s entry shown as it is now: its name, line and picture, and its form at its values.
func _shown(i: int) -> void:
	if i < 0 or i >= _cards.size() or not is_instance_valid(_cards[i]):
		return
	var spec: Dictionary = list[i]
	var e: EntryCard = _cards[i]
	e.name_label.text = String(spec.get("name", ""))
	e.line_label.text = _line(spec)
	var pic: TextureRect = _pictures[i]
	if is_instance_valid(pic):
		pic.texture = ImageTexture.create_from_image(SmallAgent.picture(spec, Vector2i(PICTURE)))
	var form: SchemaForm = _forms[i]
	if form != null and is_instance_valid(form):
		var rows := _rows(spec)
		if rows != form.rows:
			form.rows = rows
		form.refresh()


# --- Refine… ----------------------------------------------------------------------------------------------------------

## The agent named [param name]'s Refine… as a toggle, docked beside the card ([TextRefine], [RefineDock]); [param button]
## pressed while it is open.
func _refine(name: String, button: BaseButton) -> void:
	var chat := chat_for(name)
	if chat == null:
		return
	var r: TextRefine = _refines.get(chat.dir)
	if r == null or not is_instance_valid(r):
		r = TextRefine.new(chat, "the small agent \"%s\"" % name)
		add_child(r)
		_refines[chat.dir] = r
	r.toggle(self, button)


## The conversation about the agent named [param name] ([TalkedOver]): a designer who changes its values as words ([method
## SmallAgent.text_of]), each change read back onto it held to its bounds ([method SmallAgent.read_text]). Null for no such agent.
func chat_for(name: String) -> TalkedOver:
	if find(name) < 0:
		return null
	var chat := TalkedOver.at(TextRefine.folder_for(folder, "small-agent-"
		+ name.to_lower().replace(" ", "-").validate_filename()))
	chat.role = "designer"
	chat.rules = "agents/small_agent"
	# (held weakly, so a list let go is never kept alive by its conversation; followed by name as a change renames it)
	var me: WeakRef = weakref(self)
	var held := {"name": name}
	chat.read_text = func() -> String:
		var l: SmallAgentsList = me.get_ref()
		var j := l.find(String(held["name"])) if l != null else -1
		return SmallAgent.text_of(l.list[j]) if j >= 0 else ""
	chat.apply = func(at: int, gone: int, put: String) -> void:
		var l: SmallAgentsList = me.get_ref()
		var j := l.find(String(held["name"])) if l != null else -1
		if j < 0:
			return
		var was := SmallAgent.text_of(l.list[j])
		var read := SmallAgent.read_text(l.list[j], was.substr(0, at) + put + was.substr(at + gone))
		l.take(j, read["spec"])
		held["name"] = String((l.list[j] as Dictionary).get("name", held["name"]))
	chat.check = func(text: String) -> String:
		var l: SmallAgentsList = me.get_ref()
		var j := l.find(String(held["name"])) if l != null else -1
		return String(SmallAgent.read_text(l.list[j], text)["faults"]) if j >= 0 else "the agent was taken away"
	chat.about = func() -> Dictionary:
		var l: SmallAgentsList = me.get_ref()
		var j := l.find(String(held["name"])) if l != null else -1
		var spec: Dictionary = l.list[j] if j >= 0 else {}
		return {"what": "the small agent \"%s\"" % String(held["name"]), "title": l.title if l != null else "",
			"rows": SmallAgent.told_rows(spec), "kinds": SmallAgent.told_routines(spec), "makers": SmallAgent.told_makers(),
			"flies": SmallAgent.flies(spec), "parts": [], "marks": [], "has_parts": false, "has_marks": false}
	return chat


## Agent [param i] become [param spec] (a Refine's change, made safe), its name kept apart from the others'.
func take(i: int, spec: Dictionary) -> void:
	if i < 0 or i >= list.size():
		return
	var now := SmallAgent.clean(spec)
	if now.get("name") != (list[i] as Dictionary).get("name"):
		now["name"] = _unique(String(now["name"]), i)
	if now == list[i]:
		return
	list[i] = now
	_shown(i)
	changed.emit()
