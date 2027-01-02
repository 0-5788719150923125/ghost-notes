extends VBoxContainer
class_name PropsCard

## PropsCard - the panel's Props card: what the note's presentation sets down, one entry a prop ([EntryCard]) - its picture, its
## name and size, and a × that takes it off - under the groups its sections give ([PropSection], handed by whatever shows props),
## each section's "+ Add a prop" over its entries, where it opens, which opens the Dex on the section's shelves ([DexWindow]). A
## click on an entry opens it: its Used tick, its verbs and its properties ([PropSection]'s `fields`, [SchemaForm]), each change
## handed to its section. A click on a picture opens the prop whole, in 3D, to be turned ([PropViewer]). Shown only while some
## section has a row or something to add. Looked at again every second (what a section has follows what is shown and made), a
## section a frame, and drawn again only when that changed. The Environment card's list is one of these.
##
## A PROP AN AGENT IS REFINING SAYS SO ON ITS ROW ([PropRefining]): what the agent is doing, said again in place each look, then
## that a new version is ready, or why not, until its 3D view has shown it - so the progress of every prop refined at once is read
## here. A row refined by something other than its versions (a table show's table, [method StepAsker.reworked]) names what it
## is refined as (`refining_as`).
##
## A SECTION WHOSE WHOLE SCENE IS REFINED HAS A Refine… AT ITS TOP ([method PropSection.refines_all]): a conversation with an
## agent that looks at all of it, moves its things, asks for more and takes things off, docked beside the card ([method
## _refine_all]).
##
## A THING THAT THROWS LIGHT OR MAKES A SOUND OF ITS OWN SHOWS ITS FACET ON ITS ENTRY ([method PropSection.lit], [method
## PropSection.heard]): its light, flicker or loudness, the thing's own values in the note's [Things] - the same the Environment
## card shows, one value - set there and never through its section.

## The facet each list of a section's things is shown with ([method _with_facets]).
const FACET_LISTS := {"lit": "light", "heard": "heard"}
## What the card is for, on its title bar and its chip ([member Card.blurb]).
const BLURB := "What the scene uses: untick a prop to set it aside, click a picture to turn it in 3D and refine it, and add props from your library: every prop made is in it."
## The longest the card's entries are built in one frame (ms).
const BUILD_MS := 8
const POLL := 60              # frames between looks
## How large a row's picture is drawn (pixels).
const PICTURE := Vector2(88, 66)
## How many lines an entry's line is always given ([method EntryCard.hold_lines]).
const LINE_LINES := 3

## A probe's: the entries built a few a frame as the app builds them, where any other test has them at once.
static var spreads_in_tests := false

var _sections: Callable       # () -> Array of PropSection
## The note's store of what is set on its things, whose facets the entries show; none, and they show none.
var things: Things = null
var _box: VBoxContainer
var _shown: EntryList
var _status: Label
var _shelf: DexWindow = null
var _viewer: PropViewer = null
var _seen := 0
var _textures := {}           # Image instance id -> its ImageTexture, so a picture is uploaded once
var _open := {}               # "<section id>:<row key>" -> whether its entry is open
var _entries := {}            # "<section id>:<row key>" -> its EntryCard, as last drawn
var _built := {}              # "<section id>:<row key>" -> what its entry was built from ([method _row_sign])
var _rest: Array = []         # what is laid out still, its entries built a few a frame ([method _lay_out]); [] when all stand
var _laid := 0                # how many entries the last layout built
var _refining := {}           # "<section id>:<row key>" -> [its line, what its refining says]: said again in place each look
var _refines := {}            # a section's whole-scene conversation's folder -> its window ([method _refine_all])
var _touched := 0             # when somebody last did something that may have changed a row (ms)
var _paces := not Files.is_probe_launch(OS.get_cmdline_args())    # whether slow sections wait: a test sees each change at once
# a section's instance id -> {ms, at, drawn: [it, groups, rows, adds], sign, said}: as last looked at
var _looks := {}


func _init(sections: Callable, store: Things = null) -> void:
	_sections = sections
	things = store
	add_theme_constant_override("separation", 6)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	add_child(_box)
	_shown = EntryList.new(_box)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 11)
	_status.add_theme_color_override("font_color", Color(0.55, 0.95, 0.75, 0.85))
	_status.visible = false
	add_child(_status)


func _ready() -> void:
	refresh()


## A section looked at each frame, every section once in [constant POLL] frames: a card's look is never all of its sections'
## work in one frame. None is looked at in a panel that is put away whole (the stage's, which nobody sees), one whose rows are
## slow waits while nobody is at the card ([method is_due]), and one whose number is unchanged waits while something of it is
## being made ([method look_paced]).
func _process(_delta: float) -> void:
	var panel := get_canvas_layer_node()
	if panel != null and not panel.visible:
		return
	if not _rest.is_empty():
		_lay_out(_rest, false, BUILD_MS)
		return
	var at := Engine.get_process_frames() % POLL
	if at >= maxi(_looks.size(), 1):
		return
	var secs := sections()
	if at < secs.size():
		var sec: PropSection = secs[at]
		var last: Dictionary = _looks.get(sec.get_instance_id(), {})
		if _look_due(sec, last, Time.get_ticks_msec()):
			_look(sec)
			_show(secs, false)
	elif at == 0:
		_show(secs, false)


## Whether a section is looked at again, whose rows took [param ms] when it was, [param since] ms ago: always where they are
## quick; where they are slow, once somebody has [param touched] the card since, while something of it is being made ([param
## busy]), or after [constant REST_MS]. Rows are read on the thread that shows the picture, and one watching a show feels each
## look.
static func is_due(ms: int, since: int, touched: bool, busy: bool) -> bool:
	return ms < ROWS_MS or touched or busy or since >= REST_MS


## Whether a due look waits: one whose section says what number its rows are at and shows the same number, nobody at the card,
## something of it being made, and looked at lately. A section that says nothing is never waited.
static func look_paced(ver: int, lver: int, touched: bool, busy: bool, since: int) -> bool:
	return ver >= 0 and ver == lver and not touched and busy and since < BUSY_REST_MS


## Whether the section is looked at now, its last look [param last] then: always the first time, else where it is due
## ([method is_due]) and not waited ([method look_paced]).
func _look_due(sec: PropSection, last: Dictionary, now: int) -> bool:
	if last.is_empty():
		return true
	var ms := now - int(last.get("at", now))
	var touched := _touched + SETTLE_MS >= int(last.get("at", 0))
	var busy := sec.busy() or PropRefining.any() or not _paces
	return is_due(int(last.get("ms", ROWS_MS)), ms, touched, busy) \
		and not look_paced(sec.version(), int(last.get("ver", -2)), touched, busy, ms)


# (a key or a press anywhere may have changed a row; a pointer that only moves, one over the card)
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if get_global_rect().has_point((event as InputEventMouseMotion).position):
			_touched = Time.get_ticks_msec()
	elif event is InputEventKey or event is InputEventMouseButton:
		_touched = Time.get_ticks_msec()


## The sections handed now.
func sections() -> Array:
	var out: Array = []
	for s: Variant in (_sections.call() if _sections.is_valid() else []):
		if s is PropSection:
			out.append(s)
	return out


## What is offered, looked at again, every section now: the card shown with rows and hidden without, the rows drawn again where
## they changed ([param force]: drawn again regardless).
func refresh(force := false) -> void:
	var secs := sections()
	for sec: Variant in secs:
		_look(sec)
	_show(secs, force)


## The row of the prop called [param entry] - its key, its key in a section's list (`thing:<it>`) or its name - as `[section,
## row]`, [] for none: what another card shows of it.
func row_called(entry: String) -> Array:
	for named: bool in [false, true]:
		for sec: PropSection in sections():
			if not _looks.has(sec.get_instance_id()):
				_look(sec)
			for r: Dictionary in ((_looks[sec.get_instance_id()] as Dictionary)["drawn"] as Array)[2]:
				var key := String(r["key"])
				if String(r.get("name", "")) == entry if named else (key == entry or key == "thing:" + entry):
					return [sec, r]
	return []


## The entry of the prop called [param entry] ([method row_called]) opened and brought into view: whether there is one.
func show_entry(entry: String) -> bool:
	var got := row_called(entry)
	if got.is_empty():
		return false
	var id := "%d:%s" % [(got[0] as PropSection).get_instance_id(), (got[1] as Dictionary)["key"]]
	if not _entries.has(id):
		refresh(true)
	var e: EntryCard = _entries.get(id)
	var card := Card.holding(self)
	if e == null or card == null:
		return false
	_open[id] = true
	e.open = true
	card.reveal_part(e)
	return true


## Section [param sec] looked at: its groups, its rows (each with how its prop's refining stands) and what it adds, held with
## what tells a change in them ([member _looks]).
func _look(sec: PropSection) -> void:
	var said := {}
	var t0 := Time.get_ticks_usec()
	# (its rows ask the same things of each other's: once a look)
	var glance := Glance.new()
	glance.open()
	var rows: Array = sec.rows()
	glance.close()
	var ms := (Time.get_ticks_usec() - t0) / 1000
	_timed(sec, ms)
	if things != null:
		rows = _with_facets(sec, rows)
	if PropRefining.any():
		rows = rows.map(func(r: Dictionary) -> Dictionary: return _with_refining(sec, r, said))
	var groups := sec.groups()
	var adds := sec.adds()
	var all := sec.refines_all()
	_looks[sec.get_instance_id()] = {"ms": ms, "at": Time.get_ticks_msec(), "ver": sec.version(), "drawn": [sec, groups, rows, adds, all],
		"sign": hash([_signature(groups, rows, adds), String(all.get("what", "")), String(all.get("tip", ""))]), "said": said}


## The most a section's rows may take (ms): they are asked again about once a second, on the app's thread, for as long as the
## card stands. What they are read from is held ([method Files.held]), never read again.
const ROWS_MS := 30
## How long slow rows go unread while nobody is at the card (ms).
const REST_MS := 60000
## How long a slow section's rows rest between looks while something of it is being made (ms): a look that costs a tenth of a
## second runs ten times a second unpaced, and each one is felt.
const BUSY_REST_MS := 10000
## How long what somebody did may take to show in a row (ms).
const SETTLE_MS := 10000
static var _slow := {}            # a section's script -> how many looks running its rows took longer


# Section `sec` whose rows took `ms`, said in the log where they are slow three looks running: a hitch a person feels for as long
# as the card stands, where a first look that reads what is then held is none.
func _timed(sec: PropSection, ms: int) -> void:
	var who := (sec.get_script() as Script).resource_path.get_file().get_basename()
	_slow[who] = int(_slow.get(who, 0)) + 1 if ms >= ROWS_MS else 0
	if _slow[who] == 3:
		print("ghost: slow card - the rows of %s take %d ms each time, asked about once a second" % [who, ms])


## The card as its sections [param secs] were last looked at (one not looked at yet, now): shown with rows and hidden without,
## laid out again where anything changed or [param force] says, and what each prop being refined says, said in place.
func _show(secs: Array, force: bool) -> void:
	var drawn: Array = []
	var signs: Array = []
	var any := false
	var held := {}
	_refining.clear()
	for sec: Variant in secs:
		var id: int = (sec as PropSection).get_instance_id()
		if not _looks.has(id):
			_look(sec)
		var l: Dictionary = _looks[id]
		held[id] = l
		drawn.append(l["drawn"])
		signs.append(l["sign"])
		_refining.merge(l["said"])
		any = any or not ((l["drawn"] as Array)[2] as Array).is_empty() or not ((l["drawn"] as Array)[3] as Dictionary).is_empty()
	_looks = held
	var card := Card.holding(self)
	if card != null:
		card.visible = any
	var h := hash(signs)
	if h != _seen or force:
		_seen = h
		_lay_out(drawn, force, 0 if force or (ShowFeed.render_waits() and not spreads_in_tests) else BUILD_MS)
	for id: Variant in _refining:
		var e: EntryCard = _entries.get(id)
		if e != null and is_instance_valid(e):
			var said: Array = _refining[id]
			e.line_label.text = String(said[1]) if String(said[0]).is_empty() else "%s - %s" % [said[0], said[1]]
			e.line_label.visible = true


## [param rows] of section [param sec] with each thing it says throws light or makes a sound of its own shown with its facet on
## its row: the facet's fields ([method Facets.fields]) and the thing's values in [member things], and `thing` the name it is kept
## by.
func _with_facets(sec: PropSection, rows: Array) -> Array:
	var on := {}
	for list: String in FACET_LISTS:
		for e: Dictionary in (sec.lit() if list == "lit" else sec.heard()):
			on[String(e.get("row", e["key"]))] = [FACET_LISTS[list], e]
	if on.is_empty():
		return rows
	return rows.map(func(r: Dictionary) -> Dictionary:
		if not on.has(String(r["key"])):
			return r
		var facet := String(on[r["key"]][0])
		var e: Dictionary = on[r["key"]][1]
		var out := r.duplicate()
		out["thing"] = String(e["key"])
		out["fields"] = (r.get("fields", {}) as Dictionary).merged(Facets.fields(facet, e))
		out["values"] = (r.get("values", {}) as Dictionary).merged(things.values(String(e["key"]), facet))
		return out)


## Field [param field] of row [param r] of section [param sec] set to [param value]: a facet's on the thing in [member things]
## ([method _with_facets]), else the section's. "" done, else why not.
func _set_field(sec: PropSection, r: Dictionary, field: String, value: Variant) -> String:
	if things != null and r.has("thing") and Facets.all().has(field.get_slice(".", 0)):
		return things.set_field(String(r["thing"]), field, value)
	return sec.set_field(String(r["key"]), field, value)


## Row [param r] of [param sec] with how its prop's refining stands (`refining`: working, ready or failed, which draws it again as
## it changes), what that says put in [param said_of] to be said in place (the card's own where none is handed, [member
## _refining]); the row as it is where nothing refines its prop.
func _with_refining(sec: PropSection, r: Dictionary, said_of: Dictionary = _refining) -> Dictionary:
	var pv := sec.versions_of()
	var name := String(r["refining_as"]) if r.get("refining_as") is String \
		else (pv.name_of(sec.prop_of(String(r.get("key", "")))) if pv != null else "")
	var w := PropRefining.of(name) if not name.is_empty() else {}
	if w.is_empty():
		return r
	var out := r.duplicate()
	out["refining"] = String(w["state"])
	var said := ""
	match String(w["state"]):
		"working":
			said = "an agent is refining it: %s" % String(w["line"])
		"ready":
			said = "a new version is ready: open it to see"
		_:
			said = "not refined: %s" % String(w["error"])
	said_of["%d:%s" % [sec.get_instance_id(), String(r.get("key", ""))]] = [String(r.get("line", "")), said]
	return out


## A section's [param groups], [param rows] and what it [param adds] as one value to tell a change by: every row's fields hashed
## (never written out: a card of a hundred rows is looked at every second), a picture by whether it is there.
static func _signature(groups: Array, rows: Array, adds: Dictionary) -> int:
	var parts: Array = [hash(groups), hash(adds)]
	for r: Variant in rows:
		var row: Dictionary = (r as Dictionary).duplicate()
		row["picture"] = row.get("picture") != null
		parts.append(hash(row))
	return hash(parts)


## One row as a value to tell a change in it by: its fields, and which picture it shows.
static func _row_sign(r: Dictionary) -> int:
	var row := r.duplicate()
	var pic: Variant = row.get("picture")
	row["picture"] = (pic as Image).get_instance_id() if pic is Image else 0
	return hash(row)


## The card laid out as [param drawn] has it. AN ENTRY IS BUILT ONLY WHERE ITS ROW CHANGED: a row as it was keeps the entry it
## had, in its place, and a card of a hundred rows is never built whole for one of them ([param anew]: every entry built again,
## after a press whose answer the rows may not show). Within [param most_ms] (0: all of them now) - what is not built by then
## keeps its old entry, or has none, until a later frame's.
func _lay_out(drawn: Array, anew := false, most_ms := 0) -> void:
	var from := Time.get_ticks_msec()
	_rest = []
	var want: Array[Control] = []
	var keys := PackedStringArray()      # what each of them is known by
	var entries := {}
	var built := {}
	var live := {}
	_laid = 0
	for d: Variant in drawn:
		var sec: PropSection = d[0]
		var rows: Array = d[2]
		# ...what it adds first, over its entries: a section opens at its top, and its list grows down - beside it, where the
		# whole of it is refined in a conversation, its Refine…
		var adds: Dictionary = d[3]
		var all: Dictionary = d[4]
		var top: Array[Control] = []
		if not adds.is_empty():
			top.append(Controls.button(String(adds.get("label", "+ Add a prop")), String(adds.get("tip", "")),
				open_shelf.bind(adds["shelf"] if adds.get("shelf") is PropSection else sec)))
			var clears: Dictionary = adds.get("clears", {}) if adds.get("clears") is Dictionary else {}
			if not clears.is_empty():
				top.append(Controls.button(String(clears.get("label", "Clear unlocked")), String(clears.get("tip", "")),
					func() -> void: _said(sec.clear())))
		if all.get("chat") is TalkedOver:
			var refine := Controls.button("Refine…", String(all.get("tip", "")))
			refine.toggle_mode = true
			refine.set_pressed_no_signal(RefineDock.is_open(_refines.get((all["chat"] as TalkedOver).dir) as Control))
			refine.pressed.connect(func() -> void: _refine_all(sec, refine))
			top.append(refine)
		if not top.is_empty():
			keys.append("top:%d" % sec.get_instance_id())
		if top.size() == 1:
			want.append(top[0])
		elif top.size() > 1:
			var row := HBoxContainer.new()
			for c in top:
				row.add_child(c)
			want.append(row)
		for g: Variant in (d[1] as Array):
			var key := String((g as Dictionary)["key"])
			var mine := rows.filter(func(r: Dictionary) -> bool: return String(r.get("group", "")) == key)
			if mine.is_empty():
				continue
			var head := Controls.label(String((g as Dictionary)["label"]), 12)
			head.tooltip_text = String((g as Dictionary).get("tip", ""))
			head.mouse_filter = Control.MOUSE_FILTER_PASS
			head.modulate = Color(1, 1, 1, 0.75)
			want.append(head)
			keys.append("head:%d:%s" % [sec.get_instance_id(), key])
			for r: Variant in mine:
				var id := "%d:%s" % [sec.get_instance_id(), String((r as Dictionary)["key"])]
				var sign := _row_sign(r)
				var e: EntryCard = _entries.get(id)
				var old := e != null and is_instance_valid(e) and not entries.has(id)
				if most_ms > 0 and _laid > 0 and Time.get_ticks_msec() - from >= most_ms and (not old or _built.get(id) != sign):
					_rest = drawn
					if old:
						entries[id] = e
						built[id] = _built.get(id)
						want.append(e)
						keys.append(id)
					continue
				if anew or not old or _built.get(id) != sign:
					e = _row(sec, r, live)
					_laid += 1
				else:
					_texture((r as Dictionary).get("picture"), live)
				entries[id] = e
				built[id] = sign
				want.append(e)
				keys.append(id if not keys.has(id) else "%s#%d" % [id, want.size()])
	_shown.place(want, keys)
	_entries = entries
	_built = built
	_textures = live


## Section [param sec]'s Refine… as a toggle ([method PropSection.refines_all]): its conversation docked beside the card in its
## panel ([RefineDock], [TextRefine]), or folded away where it stands open; [param button] pressed while it is open. The
## conversation goes on folded, and a card built again takes up the one its folder holds.
func _refine_all(sec: PropSection, button: BaseButton) -> void:
	var all := sec.refines_all()
	if not (all.get("chat") is TalkedOver):
		return
	var chat: TalkedOver = all["chat"]
	var r: TextRefine = _refines.get(chat.dir)
	if r == null or not is_instance_valid(r):
		r = TextRefine.new(chat, String(all.get("what", "the scene")))
		add_child(r)
		_refines[chat.dir] = r
	r.toggle(self, button)


## One prop's entry ([EntryCard]): its picture, name and line, its padlock where it has one (`locked`) and its × - and, opened,
## its tick, its verbs and its properties. A row that is always open (`open`) has no ×; one with nothing to do never opens.
func _row(sec: PropSection, r: Dictionary, live: Dictionary) -> EntryCard:
	var key := String(r["key"])
	var en := Entry.new("%d:%s" % [sec.get_instance_id(), key], String(r.get("name", key)), String(r.get("line", "")),
		String(r.get("tip", r.get("name", key))))
	if r.has("picture"):
		var pic := TextureRect.new()
		pic.custom_minimum_size = PICTURE
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture = _texture(r.get("picture"), live)
		pic.mouse_filter = Control.MOUSE_FILTER_PASS
		if pic.texture == null:
			pic.modulate = Color(1, 1, 1, 0.3)
		if sec.turns():
			look_on_click(pic, sec, key, String(r.get("name", key)))
		en.picture = pic
	en.locked = r.get("locked")
	en.lock = func() -> void: _said(sec.set_locked(key, not bool(r["locked"])))
	en.lock_tip = String(r.get("lock_tip", ""))
	en.fixed = bool(r.get("open", false))
	if not en.fixed:
		en.remove = func() -> void: _said(sec.remove(key))
		en.remove_tip = String(r.get("remove_tip", ""))
		en.remove_off = "" if r.has("remove_tip") else String(r.get("remove_off", "It cannot be taken off here."))
	var verbs := HFlowContainer.new()
	verbs.add_theme_constant_override("h_separation", 4)
	verbs.add_theme_constant_override("v_separation", 4)
	if r.get("on") is bool:
		var tick := CheckBox.new()
		tick.text = "Used"
		tick.focus_mode = Control.FOCUS_NONE
		tick.button_pressed = bool(r["on"])
		tick.tooltip_text = String(r.get("on_tip", "Ticked, the scene uses it; unticked, it is set aside."))
		tick.toggled.connect(func(on: bool) -> void: _said(sec.set_on(key, on)))
		verbs.add_child(tick)
	for vd: Dictionary in (r.get("verbs", []) as Array):
		if vd.has("asks") and not Asking.offers(String(vd["asks"])):
			continue
		if vd.get("choices") is Array:
			verbs.add_child(_choice(sec, key, vd))
			continue
		var b := Controls.button(String(vd.get("label", vd.get("key", ""))), String(vd.get("tip", "")))
		b.disabled = bool(vd.get("off", false))
		if vd.has("pressed"):
			b.toggle_mode = true
			b.button_pressed = bool(vd["pressed"])
		b.add_theme_font_size_override("font_size", 12)
		if bool(vd.get("opens", false)):
			b.pressed.connect(func() -> void:
				var other := sec.choices(key)
				if other != null:
					open_shelf(other))
		else:
			b.pressed.connect(func() -> void: _said(sec.act(key, String(vd["key"]))))
		verbs.add_child(b)
	if verbs.get_child_count() > 0:
		en.opens.append(verbs)
	var fields: Dictionary = r.get("fields", {}) if r.get("fields") is Dictionary else {}
	if not fields.is_empty():
		var form := SchemaForm.new()
		form.family = &"format"
		form.show_fields(fields, r.get("values", {}) if r.get("values") is Dictionary else {})
		form.edited.connect(func(field: String, value: Variant) -> void: _said(_set_field(sec, r, field, value)))
		en.opens.append(form)
	var e := EntryCard.of(en, _open)
	# (its line always three lines tall: what it says - an agent refining it, most of all - never moves the buttons under it)
	e.hold_lines(LINE_LINES)
	return e


## A verb that is a choice ([param vd]: `choices` `[{key, label}]`, `chosen` the key picked now): a picker beside the buttons, its
## label before it, a pick done by the section as `<verb>:<choice>` ([method PropSection.act]). A choice keyed "" stands for how
## it is now and picks nothing.
func _choice(sec: PropSection, key: String, vd: Dictionary) -> Control:
	var row := Controls.row(4)
	var label := Controls.label(String(vd.get("label", vd.get("key", ""))), 12)
	label.tooltip_text = String(vd.get("tip", ""))
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(label)
	var pick := OptionButton.new()
	pick.fit_to_longest_item = false
	pick.clip_text = true
	pick.custom_minimum_size = Vector2(150, 0)
	pick.focus_mode = Control.FOCUS_NONE
	pick.tooltip_text = String(vd.get("tip", ""))
	pick.add_theme_font_size_override("font_size", 12)
	pick.disabled = bool(vd.get("off", false))
	for c: Variant in (vd["choices"] as Array):
		pick.add_item(String((c as Dictionary).get("label", "")))
		pick.set_item_metadata(pick.item_count - 1, String((c as Dictionary).get("key", "")))
		if String((c as Dictionary).get("key", "")) == String(vd.get("chosen", "")):
			pick.select(pick.item_count - 1)
	pick.item_selected.connect(func(i: int) -> void:
		var c := String(pick.get_item_metadata(i))
		if not c.is_empty():
			_said(sec.act(key, "%s:%s" % [String(vd["key"]), c])))
	row.add_child(pick)
	return row


func _texture(img: Variant, live: Dictionary) -> Texture2D:
	if not (img is Image) or (img as Image).is_empty():
		return null
	var id := (img as Image).get_instance_id()
	var tex: Texture2D = _textures.get(id)
	if tex == null:
		tex = ImageTexture.create_from_image(img as Image)
	live[id] = tex
	return tex


## What a press answered, said under the rows ("" said nothing went wrong), and the rows looked at again.
func _said(err: String) -> void:
	_status.text = err
	_status.visible = not err.is_empty()
	refresh(true)


## [param pic] opens the prop of row or offer [param key] of [param sec], called [param name], whole in 3D when it is clicked
## ([method look_at]).
func look_on_click(pic: Control, sec: PropSection, key: String, name: String) -> void:
	pic.mouse_filter = Control.MOUSE_FILTER_STOP
	pic.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if pic.tooltip_text.is_empty():
		pic.tooltip_text = "Click to look at it whole, in 3D."
	pic.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index \
			== MOUSE_BUTTON_LEFT:
			pic.accept_event()
			look_at(sec, key, name))


## The prop of row or offer [param key] of [param sec], called [param name], opened whole in 3D ([PropViewer]).
func look_at(sec: PropSection, key: String, name: String) -> void:
	if _viewer == null or not is_instance_valid(_viewer):
		_viewer = PropViewer.new()
		add_child(_viewer)
	_viewer.open(sec, key, name)


## The Dex opened on [param sec]'s shelves: a prop picked there is added by it.
func open_shelf(sec: PropSection) -> void:
	if _shelf == null or not is_instance_valid(_shelf):
		_shelf = DexWindow.new()
		add_child(_shelf)
	_shelf.open([sec], func(err: String) -> void: _said(err))


## How many rows are shown now.
func row_count() -> int:
	var n := 0
	for sec: Variant in sections():
		n += ((sec as PropSection).rows()).size()
	return n
