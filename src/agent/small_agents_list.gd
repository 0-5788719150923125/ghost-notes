extends VBoxContainer
class_name SmallAgentsList

## SmallAgentsList - the note's small agents on its Agents card ([AgentsCard], [SmallAgent]), listed as Props are: each an entry
## ([EntryCard]) with its picture, its name, a line of what it is and flies, its padlock and its ×. Opened, it shows Used (set
## aside, it flies none), Every episode (unticked, it is the open one's alone), Roll (every value it does not set drawn again
## from its safe range; a locked agent keeps all of it), Refine… (where somebody talks a text over: its values as words, changed
## by a designer as the person asks, read back held to their bounds) and its properties in one form ([method SchemaForm.bound]),
## each value it does not set shown at what its number draws (↺ hands it back to its number). "+ Add" adds one drawn from safe
## values for the open episode; "Roll unlocked" draws every unlocked one shown again.
##
## IT HOLDS EVERY AGENT OF THE NOTE ([member list]) AND SHOWS THOSE THAT FLY IN THE OPEN EPISODE ([member episode]): its own and
## every episode's. What is kept, saved and handed to the shows is the whole list; what a hand does here reaches only what is
## shown. Its owner keeps it in the note as it says each change ([signal changed]).
##
## Each agent is known by a number of its own while the list stands ([member _ids]), so an entry stays its agent's as others
## come and go round it ([EntryList]) and as it is renamed. Its picture is drawn on a worker and kept by what it is drawn from.
##
## Test: tests/agent/small_agents_list_check.gd.

## The list changed: its owner keeps it.
signal changed

const PICTURE := Vector2(88, 66)
## How many times finer than it stands a picture is drawn.
const FINER := 2
## How many lines an entry's line is held to, so what it says never moves the buttons under it.
const LINE_LINES := 2
const ADD_TIP := "Add a small agent from your Dex - or describe a new one with New agent…: a designer clones the nearest agent and changes what differs."

## Every agent of the note, each a spec ([method SmallAgent.clean]).
var list: Array = []
## The number of the open episode: [constant SmallAgent.ANY] where the note has no episodes, and all are shown; 0 with none open.
var episode := SmallAgent.ANY:
	set(v):
		if episode != v:
			episode = v
			_entries.owe()
## The note's folder, where each agent's Refine keeps its conversation ([method TextRefine.folder_for]); "" for none.
var folder := ""
## The open episode's folder, where a creature's body is made ([method PropBody.kept_picture]); "" for none.
var dir := ""
## The note's title, for what its Refine is told.
var title := ""


## What an agent's entry is made of, to be shown as the agent is now.
class Shown:
	extends RefCounted
	var card: EntryCard
	var picture: TextureRect
	var drawn := 0               # what its picture was last asked of
	var form: SchemaForm = null  # null until it is opened, as the rest
	var used: CheckBox = null
	var every: CheckBox = null
	var again: Button = null


static var _pictures := {}       # what a picture is drawn from -> its texture

var _ids: Array[int] = []        # each agent's number, in the list's order
var _next := 1
var _head: HBoxContainer
var _add: Button
var _dex: DexWindow
var _roll_all: Button
var _box: VBoxContainer
var _entries: EntryList
var _open := {}                  # an agent's key -> whether its entry is open
var _shown := {}                 # an agent's key -> its [Shown]
var _refines := {}               # conversation folder -> TextRefine


func _init() -> void:
	add_theme_constant_override("separation", 4)
	_head = Controls.row(6)
	var label := Controls.label("Small agents", 11)
	label.modulate = Color(1, 1, 1, 0.6)
	label.tooltip_text = "Small 3D agents that live in this episode's world - creatures, birds, dragons - each its body and the routines it flies. Another episode's are listed while it is open."
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(label)
	_add = Controls.button("+ Add", ADD_TIP, open_dex)
	_add.add_theme_font_size_override("font_size", 12)
	_head.add_child(_add)
	_roll_all = Controls.button("Roll unlocked",
		"Every unlocked agent listed here drawn again: each value you have not set drawn anew from its safe range.",
			roll_unlocked)
	_roll_all.add_theme_font_size_override("font_size", 12)
	_head.add_child(_roll_all)
	add_child(_head)
	_box = Controls.column(4)
	add_child(_box)
	_entries = EntryList.new(_box)
	_entries.source = _rows_shown


## The list shown as [param specs] (each made safe), with nothing said. An agent it had by the same name, or else the same number,
## is the same one.
func show_list(specs: Array) -> void:
	var now := SmallAgent.clean_list(specs)
	if now == list:
		return
	var was := list
	var had := _ids.duplicate()
	_ids = []
	for a: Dictionary in now:
		_ids.append(0)
	for by: String in ["name", "seed"]:
		for i in now.size():
			for j in was.size() if _ids[i] == 0 else 0:
				if had[j] != 0 and (was[j] as Dictionary).get(by) == (now[i] as Dictionary).get(by):
					_ids[i] = had[j]
					had[j] = 0
					break
	for i in _ids.size():
		if _ids[i] == 0:
			_ids[i] = _number()
	list = now
	_draw()


func _number() -> int:
	_next += 1
	return _next - 1


## Whether agent [param i] flies in the open episode, set aside or not.
func here(i: int) -> bool:
	return episode == SmallAgent.ANY or int((list[i] as Dictionary).get("only", episode)) == episode


## How many agents are shown.
func count() -> int:
	return range(list.size()).filter(here).size()


# --- what a hand does -----------------------------------------------------------------------------------------------

## One more agent for the open episode, a copy of [param from] (a Dex agent, `{name, agent}`, [AgentLibrary]) named as it is - or,
## given none, drawn from safe values by a fresh number; none past [constant SmallAgent.MOST].
func add(from: Dictionary = {}) -> void:
	var of := _adds_to()
	if not SmallAgent.room(list, of):
		return
	var spec := SmallAgent.drawn(Roll.fresh(), list, of)
	if not from.is_empty():
		var named := String(from.get("name", spec["name"]))
		spec = SmallAgent.clean((from.get("agent", {}) as Dictionary).merged({"seed": spec["seed"], "only": spec.get("only"),
			"name": SmallAgent.free_name(list, named) if list.any(func(a: Dictionary) -> bool: return a.get("name") == named)
				else named, "from": named}, true))
	list.append(spec)
	_ids.append(_number())
	_open[_key(list.size() - 1)] = true
	_draw()
	changed.emit()


## The Dex opened on its agents ([AgentsShelf]): one picked there added here, as is one its New agent… designs.
func open_dex() -> void:
	if _dex == null or not is_instance_valid(_dex):
		_dex = DexWindow.new()
		add_child(_dex)
	var shelf := AgentsShelf.new(func(name: String) -> void:
		var e := AgentLibrary.shelf.find(name)
		if not e.is_empty():
			add(e))
	shelf.show = title
	_dex.open([shelf])


# The episode one more is for: the open one, or every one where none is.
func _adds_to() -> int:
	return episode if episode > 0 else SmallAgent.ANY


## Every agent shown that is not locked drawn again ([method SmallAgent.rolled]).
func roll_unlocked() -> void:
	var any := false
	for i in list.size():
		if here(i) and (list[i] as Dictionary).get("locked") != true:
			list[i] = SmallAgent.rolled(list[i], Roll.fresh())
			any = true
	if any:
		_draw()
		changed.emit()


## Agent [param i] drawn again, unless it is locked.
func roll(i: int) -> void:
	if i < 0 or i >= list.size() or (list[i] as Dictionary).get("locked") == true:
		return
	_becomes(i, SmallAgent.rolled(list[i], Roll.fresh()))


## Agent [param i] locked ([param on]) or not: locked, Roll keeps it as it is.
func set_locked(i: int, on: bool) -> void:
	_flag(i, "locked", true if on else null)


## Agent [param i] flying ([param on]) or set aside, everything set on it kept.
func set_used(i: int, on: bool) -> void:
	_flag(i, "off", null if on else true)


## Agent [param i] flying in every episode ([param on]), or in the open one alone. Refused where an episode it would join has no
## place for it.
func set_every(i: int, on: bool) -> void:
	if i < 0 or i >= list.size() or episode <= 0:
		return
	var rest := list.duplicate()
	rest.remove_at(i)
	if on and not SmallAgent.room(rest):
		_freshen(_key(i))
		return
	_flag(i, "only", null if on else episode)


func _flag(i: int, key: String, value: Variant) -> void:
	if i < 0 or i >= list.size():
		return
	var now: Dictionary = (list[i] as Dictionary).duplicate(true)
	if value == null:
		now.erase(key)
	else:
		now[key] = value
	_becomes(i, now)


func _becomes(i: int, now: Dictionary) -> void:
	if now == list[i]:
		return
	list[i] = now
	_draw()
	changed.emit()


## Agent [param i] taken away.
func remove(i: int) -> void:
	if i < 0 or i >= list.size():
		return
	_open.erase(_key(i))
	list.remove_at(i)
	_ids.remove_at(i)
	_draw()
	changed.emit()


## Agent [param i]'s value [param key] set to [param value] (null: drawn by its number again).
func set_value(i: int, key: String, value: Variant) -> void:
	if i < 0 or i >= list.size():
		return
	var now := SmallAgent.with_value(list[i], key, value)
	if key == "name" and now.get("name") != (list[i] as Dictionary).get("name"):
		now["name"] = _unique(String(now["name"]), i)
	_becomes(i, now)


## [param name] as agent [param i]'s, numbered where another has it already.
func _unique(name: String, i: int) -> String:
	var others := list.duplicate()
	others.remove_at(i)
	return name if not others.any(func(a: Dictionary) -> bool: return a.get("name") == name) \
		else SmallAgent.free_name(others, name)


## The place in the list of the agent named [param name], -1 for none.
func find(name: String) -> int:
	for i in list.size():
		if String((list[i] as Dictionary).get("name", "")) == name:
			return i
	return -1


# --- the entries ------------------------------------------------------------------------------------------------------

## What agent [param i]'s entry is known by.
func _key(i: int) -> String:
	return "agent:%d" % _ids[i]


## The place in the list of the agent known by [param key], -1 once it is gone.
func _at(key: String) -> int:
	return _ids.find(int(key.get_slice(":", 1)))


## Agent [param i]'s entry, and the form inside it: null where it is not shown, or not opened yet.
func card_of(i: int) -> EntryCard:
	return _entries.card(_key(i)) as EntryCard


func form_of(i: int) -> SchemaForm:
	var s: Shown = _shown.get(_key(i))
	return s.form if s != null else null


func _draw() -> void:
	_entries.show_rows(_rows_shown())


## The entries to show: an agent of the open episode each.
func _rows_shown() -> Array[EntryList.Row]:
	var rows: Array[EntryList.Row] = []
	var keys := {}
	for i in list.size():
		if here(i):
			var key := _key(i)
			keys[key] = true
			rows.append(EntryList.Row.new(key, [(list[i] as Dictionary).duplicate(true), episode], _entry.bind(key),
				func(_e: Control) -> void: _freshen(key)))
	for key: String in _shown.keys():
		if not keys.has(key):
			_shown.erase(key)
	_add.disabled = not SmallAgent.room(list, _adds_to())
	_add.tooltip_text = ADD_TIP if not _add.disabled else "An episode has at most %d small agents." % SmallAgent.MOST
	_roll_all.visible = not rows.is_empty()
	return rows


## The entry of the agent known by [param key]: its picture, name, line, padlock and ×; opened, its verbs and its form, built as
## it first opens.
func _entry(key: String) -> EntryCard:
	var spec: Dictionary = list[_at(key)]
	var s := Shown.new()
	var en := Entry.new(key, String(spec.get("name", "")), _line(spec), SmallAgent.line_of(spec))
	s.picture = TextureRect.new()
	s.picture.custom_minimum_size = PICTURE
	s.picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s.picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	s.picture.mouse_filter = Control.MOUSE_FILTER_PASS
	en.picture = s.picture
	en.locked = spec.get("locked") == true
	en.lock = func() -> void: set_locked(_at(key), (list[_at(key)] as Dictionary).get("locked") != true)
	en.remove = func() -> void: remove(_at(key))
	en.remove_tip = "Take this agent away, with everything set on it."
	s.card = EntryCard.of(en, _open)
	s.card.hold_lines(LINE_LINES)
	_shown[key] = s
	s.card.fill_on_open(func() -> void: _fill(key, s))
	_freshen(key)
	return s.card


## [param spec]'s line: what it is, and that it is set aside.
func _line(spec: Dictionary) -> String:
	return ("Set aside - " if spec.get("off") == true else "") + SmallAgent.line_of(spec)


## What the agent known by [param key] can do put in its entry [param s]: Used, Every episode, Roll, Refine… and its form.
func _fill(key: String, s: Shown) -> void:
	var verbs := HFlowContainer.new()
	verbs.add_theme_constant_override("h_separation", 4)
	verbs.add_theme_constant_override("v_separation", 4)
	s.used = _tick("Used", "Ticked, it lives in the world it is in; unticked, it is set aside, with everything set on it.",
		func(on: bool) -> void: set_used(_at(key), on))
	verbs.add_child(s.used)
	s.every = _tick("Every episode", "Ticked, it lives in every episode's world; unticked, in this episode's alone.",
		func(on: bool) -> void: set_every(_at(key), on))
	verbs.add_child(s.every)
	s.again = Controls.button("Roll", "", func() -> void: roll(_at(key)))
	s.again.add_theme_font_size_override("font_size", 12)
	verbs.add_child(s.again)
	if TalkedOver.offered():
		var refine := Controls.button("Refine…",
			"Talk it over with a designer: say what to change - its body, its colors, how it flies - and its values change to match, inside their bounds.")
		refine.toggle_mode = true
		refine.add_theme_font_size_override("font_size", 12)
		refine.pressed.connect(func() -> void: _refine(String((list[_at(key)] as Dictionary).get("name", "")), refine))
		verbs.add_child(refine)
	s.card.options.add_child(verbs)
	s.form = SchemaForm.bound(_rows(list[_at(key)]), func(k: Variant) -> Variant: return _read(_at(key), String(k)),
		func(k: Variant, value: Variant) -> void: set_value(_at(key), String(k), value))
	s.form.family = &"format"
	s.card.options.add_child(s.form)
	_freshen(key)


static func _tick(text: String, tip: String, act: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.focus_mode = Control.FOCUS_NONE
	c.tooltip_text = tip
	c.toggled.connect(act)
	return c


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
	# (what it is cloned from is no menu of kinds: a designer changes it, by Refine…)
	drawn.erase("maker")
	for k: String in drawn:
		var row: Dictionary = (drawn[k] as Dictionary).duplicate()
		row["unset"] = null
		out[k] = row
	return out


## The entry of the agent known by [param key] brought up to it as it is now: its name, line, picture and padlock, what it can do
## and its form.
func _freshen(key: String) -> void:
	var s: Shown = _shown.get(key)
	var i := _at(key)
	if s == null or i < 0 or not is_instance_valid(s.card):
		return
	var spec: Dictionary = list[i]
	s.card.name_label.text = String(spec.get("name", ""))
	s.card.line_label.text = _line(spec)
	var locked: bool = spec.get("locked") == true
	s.card.set_lock(locked,
		"Locked: Roll keeps it as it is. Press to unlock it, and Roll draws every value you have not set anew." if locked
			else "Unlocked: Roll draws every value you have not set anew. Press to lock it and keep it.",
		func() -> void: set_locked(_at(key), (list[_at(key)] as Dictionary).get("locked") != true))
	_pictured(s, spec, dir)
	if s.form == null:
		return
	s.used.set_pressed_no_signal(spec.get("off") != true)
	s.every.visible = episode > 0
	s.every.set_pressed_no_signal(not spec.has("only"))
	s.again.disabled = locked
	s.again.tooltip_text = "It is locked: unlock it to roll it." if locked \
		else "Another of it: every value you have not set drawn again, inside its safe range."
	var rows := _rows(spec)
	if rows != s.form.rows:
		s.form.rows = rows
	s.form.refresh()


## [param s]'s picture of [param spec]: the one kept of what it is drawn from, else drawn on a worker and put in as it is done,
## the last one standing until then.
static func _pictured(s: Shown, spec: Dictionary, in_dir := "") -> void:
	var body := String(SmallAgent.values_of(spec).get("body", "")) if SmallAgent.kind_key(spec) == Creatures.KIND else ""
	var at := in_dir
	var from := hash([SmallAgent.values_of(spec), int(spec.get("seed", 0)), body, at])
	if s.drawn == from:
		return
	s.drawn = from
	if not _pictures.has(from):
		var what := spec.duplicate(true)
		var img: Variant = await Workers.away(func() -> Image:
			# (a creature shows the prop it wears, as the Props card pictured it)
			var worn := PropBody.kept_picture(body, at, Vector2i(PICTURE) * FINER)
			return worn if worn != null else SmallAgent.picture(what, Vector2i(PICTURE) * FINER),
			"a small agent's picture")
		if not (img is Image):
			return
		_pictures[from] = ImageTexture.create_from_image(img as Image)
	if s.drawn == from and is_instance_valid(s.picture):
		Comings.picture(s.picture, _pictures[from])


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
	_becomes(i, now)
