extends VBoxContainer
class_name PipelineCard

## PipelineCard - everything agents and tools make for a note, one list in one place.
##
## Last in the deck, always one click away: a card like any other, its list scrolling with the panel,
## and its title bar lies on the panel's bottom pile until it is scrolled to ([PanelDeck]). Its one button and
## how far along it is are on that bar. There is no component and no "+": it stands while
## anything on the note has something to make.
##
## One way in: a card hands a [PipelineSection] ([method add]). The list is made of what those say
## ([PipelineRow]); nothing here knows what a card, a sketch or a tag is.
##
## One refresh button per row, all one color: it starts its one thing at once - unless that throws other
## finished work away, when it says so on hover and asks once, a yes or a no, naming it
## ([member PipelineRow.asks]). Never a list.
##
## ONE BUTTON, WHICH SAYS WHERE IT ALL STANDS ([StateButton], [PipelineState]: Idle, Active, Stale, Unfinished, Failed) and, under
## the pointer, what a press does from there (Regenerate, Stop, Generate, Try again). Each heading has one of its own, of its
## section alone. What the app makes by itself is listed too ([WarmUpRows]), so Active never goes unexplained.
##
## Generate: every section's missing work, top to bottom, each waiting for the one before ([method generate]): the words first,
## then what is made from them. Regenerate ([method regenerate]) is the same walk with each section's own made again at its turn,
## asked first. While either walks, rows whose owners accept queued requests remain available. A note opened again while it walks
## (a format picked, a card attached) walks on in the panel built anew ([method carry_on]).

## What the card is for, on its title bar and its chip ([member Card.blurb]).
const BLURB := "Everything agents and tools make for this note, in one list. The button says what is going on, and what a press does when you point at it. A row's ⟳ makes that one thing again."
## The widest a row's name stands: a longer one is clipped, whole in its tooltip.
const NAME_MOST := 124.0
## How far a group's rows stand in.
const INDENT := 12.0
## How often the sections are asked for their rows while something is being made (seconds): four times a second, so a
## step's progress is seen as it moves. At rest they are asked only when told something changed ([method owe]): work began
## or ended ([WorkWatch]), or what the note's panel hands it ([method follow]: a setting written among them).
const EVERY := 0.25
## The most of a frame a look at the rows takes (ms): the rest of it waits for the next.
const PIECE_MS := 2.0
## How long a change a person makes rests before the rows are asked again: a drag asks once a second at most, as a list of
## thirty rows made again is most of a frame of the app's thread.
const SETTLE := 1.0
## The [Settings] section its groups' folds are kept in: the viewer's, never the note's.
const FOLDS := "folds"
## How many times Generate asks one section again within a round, and how many rounds it goes again for what is still missing.
const AGAIN_MOST := 3
const ROUNDS_MOST := 3

## The [Card] it is on, once [method put_on] a panel.
var card: Card = null
## What a person's question looks like while it is up: for a test to answer.
var asking: ConfirmationDialog = null

var _sections: Array = []        # [PipelineSection], top to bottom
var _queue: Array = []           # the sections Generate has still to walk
var _begun := false              # ...and whether the first of them was started
var _remaking := []              # the sections whose own is made again at their turn ([method regenerate])
var _stopping := {}              # what was at work as Stop was pressed, by name, while it has not ended ([method _ending])
var _carried := false            # ...and whether the walk came from the panel before ([method carry_on])
var _again := {}                 # a section -> how many times the walk asked it again ([constant AGAIN_MOST])
var _moved := {}                 # a section -> whether its last ask started work
var _rounds := 0                 # how many times the walk went round again ([constant ROUNDS_MOST])
var _started := false            # whether this round started anything
var _t := 0.0
var _looking := false            # whether a look is under way, over several frames ([method _look_again])
var _turn := 0                   # ...and which one
var _owed := INF                 # how soon another was asked for meanwhile

var _bar: HBoxContainer          # the tally and the button: on the card's title bar
var _tally: Label
var _button: StateButton
var _line: Label
var _list: VBoxContainer
var _built := ""                 # what the list was built for
var _rows := {}                  # "<section>/<key>" -> {section, row, glyph, name, text, redo, make, line}
var _heads := {}                 # a section -> its button
var _groups := {}                # "<section>/<group>" -> {section, group, head, rows: [row controls]}
var _folds := {}                 # "<section>/<group>" -> folded
var _fold_prefix := ""


## [param prefix] names the panel in its groups' stored folds, as a [Card]'s key names it.
func _init(prefix := "") -> void:
	_fold_prefix = prefix
	add_theme_constant_override("separation", 4)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 4)
	_tally = Label.new()
	_tally.add_theme_font_size_override("font_size", 11)
	_tally.modulate = Color(1, 1, 1, 0.75)
	_tally.mouse_filter = Control.MOUSE_FILTER_STOP
	_bar.add_child(_tally)
	_button = StateButton.new()
	_button.acted.connect(act)
	_bar.add_child(_button)
	_line = Label.new()
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_font_size_override("font_size", 11)
	_line.modulate = Color(1, 1, 1, 0.7)
	_line.visible = false
	add_child(_line)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 1)
	add_child(_list)


## On [param panel], after the cards there, its button on the card's title bar so it stays
## wherever it lies. Hidden until something on the note has something to make.
##
## The card and its bar come first, and it joins last: the app's panel is in the tree as it is built, so
## joining runs [method _ready] there and then, and with no card yet that takes the bar into the list.
func put_on(panel: SidePanel) -> void:
	var box := panel.add_card("pipeline", "Pipeline", &"producer", "", BLURB)
	card = Card.holding(box)
	if card != null:
		card.add_title_bar_control(_bar)
		card.visible = false
	box.add_child(self)


func _ready() -> void:
	if card == null and _bar.get_parent() == null:
		add_child(_bar)
		move_child(_bar, 0)
	WorkWatch.follow(owe.bind(EVERY))
	visibility_changed.connect(owe.bind(0.0))
	refresh()
	_rest()


## The rows asked again within [param after] seconds: something they show may have changed.
func owe(after := 0.0) -> void:
	if _looking:
		_owed = minf(_owed, after)
		return
	_t = minf(_t, after) if is_processing() else after
	set_process(true)


## [param told] (any signal; its arguments are not read) makes the rows asked again: what the note's panel hands it - its file
## written, its things set, an episode shown or made, the pictures or films moving.
func follow(told: Signal, after := SETTLE) -> void:
	var n := 0
	for s: Dictionary in told.get_object().get_signal_list():
		if StringName(s["name"]) == told.get_name():
			n = (s["args"] as Array).size()
	# (unbind takes one or more: a signal with no arguments is connected as it is, or never at all)
	told.connect(owe.bind(after).unbind(n) if n > 0 else owe.bind(after))


## The note's own feeds followed: its file written ([signal DocSource.written]) and a value set on its things ([signal
## Things.changed]).
func follow_note(doc: DocSource, things: Things) -> void:
	if doc != null:
		follow(doc.written)
	if things != null:
		follow(things.changed)


## Asked again while something is being made; at rest, only when told.
func _rest() -> void:
	_t = EVERY
	set_process(busy())


## A bar never put on a title bar or the card has no one to free it (a card built by hand, and never shown).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_bar) and _bar.get_parent() == null:
		_bar.free()


func _exit_tree() -> void:
	_queue = []
	_begun = false
	_carried = false
	_remaking = []
	for s: Variant in _sections:
		if (s as PipelineSection).alive():
			(s as PipelineSection).leave()


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or _looking:
		return
	_look_again()


## The rows asked again over as many frames as they take, [constant PIECE_MS] of each: the sections ticked and the walk taken on
## at once, then each section's answers worked out a piece at a time ([method PipelineSection.pieces]), and all shown together. A
## [method refresh] meanwhile shows them itself, and this one is dropped.
func _look_again() -> void:
	_looking = true
	_turn += 1
	var turn := _turn
	for s: Variant in sections():
		(s as PipelineSection).tick()
	_walk()
	var look := Glance.new()
	var began := Time.get_ticks_usec()
	for s: PipelineSection in sections():
		var pieces: Array[Callable] = []
		if s.alive():
			look.open()
			pieces = s.pieces()
			look.close()
		for piece in pieces:
			if Time.get_ticks_usec() - began > PIECE_MS * 1000.0:
				await get_tree().process_frame
				if turn != _turn or not is_inside_tree():
					return
				began = Time.get_ticks_usec()
			if not s.alive():
				break
			look.open()
			piece.call()
			look.close()
	_looking = false
	_shown_by(look)
	look.open()
	_rest()
	look.close()
	if _owed < INF:
		var after := _owed
		_owed = INF
		owe(after)


## A section, under the ones handed before it - the order of the note's cards, so what writes the words
## stands above what is made from them.
func add(section: PipelineSection) -> void:
	if section != null and not _sections.has(section):
		_sections.append(section)
		if is_inside_tree():
			owe(0.0)


## The sections still here.
func sections() -> Array:
	return _sections.filter(func(s: PipelineSection) -> bool: return s.alive())


# The sections Generate's walk stops at, top to bottom.
func _walked() -> Array:
	return sections().filter(func(s: PipelineSection) -> bool: return s.walked())


## The sections listed now.
func listed() -> Array:
	return sections().filter(func(s: PipelineSection) -> bool: return s.shown())


## Whether anything is being made, or Generate has further to go.
func busy() -> bool:
	if not _queue.is_empty():
		return true
	for s: Variant in sections():
		if (s as PipelineSection).busy():
			return true
	return false


## Why an export may not be made yet: each section's reason ([method PipelineSection.export_blocked]), "" where none holds it
## back.
func export_blocked() -> String:
	for s: Variant in sections():
		var why := (s as PipelineSection).export_blocked()
		if not why.is_empty():
			return why
	return ""


## Whether Generate is walking: only rows whose owners accept queued requests can be refreshed.
func walking() -> bool:
	return not _queue.is_empty()


## Whether Generate would make anything.
func missing() -> bool:
	for s: Variant in listed():
		if (s as PipelineSection).missing():
			return true
	return false


## Generate: every section's missing work, top to bottom, each started once the one before it is done
## ([method _walk]), asked at its turn, so a step made from the words answers once they are written - and asked again while it
## still misses work its last ask opened, the walk going round again while a round starts anything: Generate runs the whole of it.
func generate() -> void:
	_remaking = []
	_go()


## Regenerate: the same walk, each section making its own again at its turn ([method PipelineSection.remake]), and after it
## whatever it is missing.
func regenerate() -> void:
	_remaking = listed().filter(func(s: PipelineSection) -> bool: return not s.remakes().is_empty())
	_go()


func _go() -> void:
	for s: Variant in sections():
		(s as PipelineSection).told = ""
	_queue = _walked()
	_begun = false
	_carried = false
	_stopping = {}
	_fresh_walk()
	refresh()


## The button pressed: [param action], a key of [constant PipelineState.ACTIONS], on everything or on [param section] alone.
func act(action: String, section: PipelineSection = null) -> void:
	if section != null and not section.alive():
		return
	match action:
		"stop":
			if section == null or walking():
				stop()
			else:
				_stopped([section])
		"generate", "retry":
			if section == null:
				generate()
			else:
				section.told = ""
				section.make()
		"regenerate":
			_ask_regenerate(section)
	refresh()


# Regenerate asked first, saying what it makes again, of every section or of [param section] alone.
func _ask_regenerate(section: PipelineSection) -> void:
	var of := [section] if section != null else listed()
	var lines := PackedStringArray()
	for s: PipelineSection in of:
		var names := s.remakes()
		if not names.is_empty():
			lines.append("%s: %s" % [s.title, PipelineState.some(names)])
	if lines.is_empty():
		return
	_ask(String(PipelineState.ACTIONS["regenerate"]["label"]) + ("" if section == null else " " + section.title),
		"Made again, spending the agents' quota:\n\n%s\n\nLocked steps are kept, and what stands plays until the new one lands."
		% "\n".join(lines), String(PipelineState.ACTIONS["regenerate"]["label"]),
		regenerate if section == null else section.remake)


## The walk's counts begun again.
func _fresh_walk() -> void:
	_again = {}
	_moved = {}
	_rounds = 0
	_started = false


## Generate's walk taken up by the panel built anew over the same note: a section still making what Generate asked of it
## carries on as it is, with the settings Generate was pressed with, and what comes after it is made at its turn. Called
## once every card has opened what it shows; walks from the next refresh. [param still] is what Regenerate had yet to reach
## ([method still_remaking]).
func carry_on(still := PackedStringArray()) -> void:
	_queue = _walked()
	_begun = false
	_carried = true
	_remaking = sections().filter(func(s: PipelineSection) -> bool: return still.has(s.title))
	_fresh_walk()
	owe(0.0)


## The sections Regenerate has yet to reach, by title: what a panel built anew carries on with.
func still_remaking() -> PackedStringArray:
	return PackedStringArray(_remaking.map(func(s: PipelineSection) -> String: return s.title))


## Walks as far as it can: a section is started, and the walk waits while it is busy. Done and still missing something, it is
## asked again where its last ask started work - what it made may open the rest (a thing designed before the sounds made on it),
## at most [constant AGAIN_MOST] times. One that fails is passed; what comes after it is made regardless, and says so if it needs
## what failed. At the end, a round again for every section still missing, while the last round started anything (a section made
## from one below it: the studio's sounds from the script the episode writes), at most [constant ROUNDS_MOST].
func _walk() -> void:
	while not _queue.is_empty():
		var s: PipelineSection = _queue[0]
		if not s.alive():
			_queue.pop_front()
			_begun = false
			continue
		if not _begun:
			_begun = true
			var again := _remaking.has(s)
			_remaking.erase(s)
			if s.shown() and (again or s.missing()) and not (_carried and s.busy()):
				if again:
					s.remake()
				else:
					s.make()
				_moved[s] = s.busy()
				_started = _started or s.busy()
			elif _carried and s.busy():
				_moved[s] = true
		if s.busy():
			return
		if s.alive() and s.shown() and s.missing() and bool(_moved.get(s, false)) and int(_again.get(s, 0)) < AGAIN_MOST:
			_again[s] = int(_again.get(s, 0)) + 1
			s.make()
			_moved[s] = s.busy()
			if s.busy():
				_started = true
				return
		_queue.pop_front()
		_begun = false
	if _started and _rounds < ROUNDS_MOST:
		var still: Array = sections().filter(func(x: PipelineSection) -> bool: return x.alive() and x.shown() and x.missing())
		if not still.is_empty():
			_rounds += 1
			_started = false
			_moved = {}
			_queue = still
			_begun = false
			_walk()
			return
	_carried = false


## Stop: all of it. What is finished is kept.
func stop() -> void:
	_queue = []
	_begun = false
	_carried = false
	_remaking = []
	_fresh_walk()
	_stopped(sections())
	refresh()


# [param of] stopped, and what was at work in them held as ending until it has.
func _stopped(of: Array) -> void:
	for s: PipelineSection in of:
		for r: PipelineRow in s.rows() if s.shown() else []:
			if r.state == "running" or r.state == "queued":
				_stopping["%s/%s" % [s.title, r.key]] = true
		s.stop()


# Whether all that is at work in [param parts] was told to stop and has not ended yet: anything begun since is work again.
func _ending(parts: Array) -> bool:
	var any := false
	for part: Array in parts:
		for r: PipelineRow in part[1]:
			if r.state == "running" or r.state == "queued":
				if not _stopping.has("%s/%s" % [(part[0] as PipelineSection).title, r.key]):
					return false
				any = true
	return any


## The episode in [param feed] is being left or thrown away: what is being made of it stops, and - when it
## is the one shown ([param shown]) - so does Generate's walk, which would go on into the next one's.
func episode_left(feed: EpisodeFeed, shown: EpisodeFeed = null) -> void:
	if feed == null or shown == null or feed.folder() == shown.folder():
		_queue = []
		_begun = false
		_carried = false
	for s: Variant in sections():
		(s as PipelineSection).episode_left(feed)


## The row of the thing called [param key] in [param section] (a title; "" for any): `{section, row, glyph, name, text,
## redo, make}`, {} while there is none. For a test.
func row(key: String, section := "") -> Dictionary:
	for k: Variant in _rows:
		var r: Dictionary = _rows[k]
		if (r["row"] as PipelineRow).key == key and (section.is_empty() or (r["section"] as PipelineSection).title == section):
			return r
	return {}


## Whether the row's ⟳ asks before it runs, naming what it throws away (its tooltip says what). For a test.
func asks_first(key: String, section := "") -> bool:
	var r := row(key, section)
	return not r.is_empty() and not (r["row"] as PipelineRow).asks.is_empty()


## The names of the rows listed, top to bottom. For a test.
func names() -> Array:
	var out: Array = []
	for k: Variant in _rows:
		out.append(((_rows[k] as Dictionary)["row"] as PipelineRow).label)
	return out


## The groups listed, by name, top to bottom. For a test.
func group_names() -> Array:
	var out: Array = []
	for at: Variant in _groups:
		out.append(String((_groups[at] as Dictionary)["group"]))
	return out


## Each refresh: what ended is landed, Generate walks on, and the list says where everything stands -
## built again only when what it lists has changed, since a rebuild under a press loses the press.
func refresh() -> void:
	_turn += 1
	_looking = false
	for s: Variant in sections():
		(s as PipelineSection).tick()
	_walk()
	_shown_by(Glance.new())
	if not is_processing() and busy():
		owe(EVERY)


# The rows shown as [param look] finds them.
func _shown_by(look: Glance) -> void:
	look.open()
	_show_all()
	look.close()


func _show_all() -> void:
	var all := sections()
	var shown := all.filter(func(s: PipelineSection) -> bool: return s.shown())
	# (what is made by itself joins a list there is, and raises no card of its own)
	if not shown.any(func(s: PipelineSection) -> bool: return s.walked()):
		shown = []
	if card != null:
		card.visible = not shown.is_empty()
	var of := {}
	var plan := PackedStringArray()
	for s: Variant in shown:
		var rows: Array = (s as PipelineSection).rows()
		of[s] = rows
		plan.append((s as PipelineSection).title)
		for r: Variant in rows:
			var it := r as PipelineRow
			plan.append("%s|%s|%s|%s|%s|%s|%s"
				% [it.key, it.group, it.label, not it.again.is_empty(), not it.go.is_empty(), it.lockable,
				not it.edit_tip.is_empty()])
	var key := "\n".join(plan)
	if key != _built:
		_built = key
		_build(shown, of)
	_show(shown, of)


func _build(shown: Array, of: Dictionary) -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_rows = {}
	_heads = {}
	_groups = {}
	for section: PipelineSection in shown:
		_add_head(section)
		var named: Array = []
		for r: Variant in of[section]:
			named.append(_add_row(section, r as PipelineRow))
		# their names one column wide in a section, whatever a producer called a beat, up to the most a name takes
		var wide := 0.0
		for n: Variant in named:
			wide = maxf(wide, (n as Label).get_minimum_size().x + (INDENT if (n as Label).has_meta("grouped") else 0.0))
		wide = minf(wide, NAME_MOST)
		for n: Variant in named:
			var l := n as Label
			l.custom_minimum_size.x = wide - (INDENT if l.has_meta("grouped") else 0.0)
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_apply_folds()


func _add_head(section: PipelineSection) -> void:
	var row := Controls.row(4)
	_list.add_child(row)
	var l := Controls.label(section.title, 13)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A heading, not a row: in the card's own hue, a little apart from the section above it
	l.add_theme_color_override("font_color", Card.family_color(&"producer").lightened(0.35))
	if row.get_index() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = 6.0
		_list.add_child(gap)
		_list.move_child(gap, row.get_index())
	row.add_child(l)
	var go := StateButton.new(10)
	go.flat = true
	go.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for side: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		go.add_theme_stylebox_override(side, _tight())
	go.acted.connect(act.bind(section))
	row.add_child(go)
	_heads[section] = go


func _small_button(text: String, tip: String) -> Button:
	var b := Controls.button(text, tip)
	b.flat = true
	# no taller than its text: the more rows stand in the card's share of the window, the less is scrolled
	b.add_theme_font_size_override("font_size", 12)
	for side: Variant in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(side, _tight())
	return b


func _tight() -> StyleBoxEmpty:
	var box := StyleBoxEmpty.new()
	box.content_margin_left = 7.0
	box.content_margin_right = 7.0
	box.content_margin_top = 3.0
	box.content_margin_bottom = 3.0
	return box


func _group_of(section: PipelineSection, group: String) -> Dictionary:
	var at := "%s/%s" % [section.title, group]
	if _groups.has(at):
		return _groups[at]
	var head := Button.new()
	head.flat = true
	head.focus_mode = Control.FOCUS_NONE
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.clip_text = true
	head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_theme_font_size_override("font_size", 12)
	head.pressed.connect(func() -> void: _toggle(at))
	# ...and its own ⟳, where the section makes the whole group again (PipelineSection.group_again)
	var line := Controls.row(4)
	line.add_child(head)
	var redo := _small_button("⟳", "")
	redo.visible = false
	redo.pressed.connect(func() -> void: _press_group(at))
	line.add_child(redo)
	_list.add_child(line)
	var g := {"section": section, "group": group, "head": head, "redo": redo, "rows": []}
	_groups[at] = g
	if not _folds.has(at):
		var st := Files.settings()
		_folds[at] = bool(st.call("read", FOLDS, _fold_key(group), false)) if st != null else false
	return g


## One line: its glyph, its name, what it says, and its ▶ and ⟳. Returns the name, for its column.
func _add_row(section: PipelineSection, it: PipelineRow) -> Label:
	var row := Controls.row(4)
	var grouped := not it.group.is_empty()
	if grouped:
		(_group_of(section, it.group)["rows"] as Array).append(row)
	_list.add_child(row)
	if grouped:
		var pad := Control.new()
		pad.custom_minimum_size.x = INDENT
		row.add_child(pad)
	var glyph := Label.new()
	glyph.custom_minimum_size.x = 14.0
	glyph.add_theme_font_size_override("font_size", 12)
	row.add_child(glyph)
	var name_l := Controls.label(it.label, 12)
	name_l.mouse_filter = Control.MOUSE_FILTER_STOP
	if grouped:
		name_l.set_meta("grouped", true)
	row.add_child(name_l)
	var text := Label.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_size_override("font_size", 11)
	text.modulate = Color(1, 1, 1, 0.7)
	text.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(text)
	var at := "%s/%s" % [section.title, it.key]
	var make: Button = null
	if not it.go.is_empty():
		make = _small_button(it.go_text, it.go)
		make.pressed.connect(_press_make.bind(at))
		row.add_child(make)
	# A lock beside its refresh button ([member PipelineRow.locked]): locked, it is kept - Generate passes it by, stale or not
	var lock_b: Button = null
	if it.lockable:
		lock_b = _small_button("", "")
		lock_b.icon = Icons.padlock(true)
		lock_b.pressed.connect(_press_lock.bind(at))
		row.add_child(lock_b)
	# An edit button beside them ([member PipelineRow.edit]): what it made, changed by hand
	var edit_b: Button = null
	if not it.edit_tip.is_empty():
		edit_b = _small_button("✎", it.edit_tip)
		edit_b.pressed.connect(_press_edit.bind(at))
		row.add_child(edit_b)
	var redo := _small_button("⟳", it.again)
	redo.pressed.connect(_press_redo.bind(at))
	# A row with no refresh button keeps its place: the column stays straight down the list
	if it.again.is_empty():
		redo.modulate.a = 0.0
		redo.disabled = true
		redo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(redo)
	_rows[at] = {"section": section, "row": it, "glyph": glyph, "name": name_l, "text": text, "redo": redo, "make": make,
		"line": row, "lock": lock_b,
		"edit": edit_b}
	return name_l


## Where everything stands: read off what the sections said this refresh, on the list as it is built.
func _show(shown: Array, of: Dictionary) -> void:
	var walking_now := walking()
	var made := 0
	var all := 0
	var lines := PackedStringArray()
	var parts: Array = []
	for section: PipelineSection in shown:
		var part := [section, of[section]]
		parts.append(part)
		var said := section.told if not section.told.is_empty() else section.line()
		if not said.is_empty():
			lines.append(said)
		var head: StateButton = _heads.get(section)
		if head != null:
			var here := PipelineState.read([part], false, _ending([part]))
			# (while Generate walks, a section's own turn is coming: only what is at work can be pressed)
			if walking_now and here.action != "stop":
				here.action = ""
			head.stand(here, section.make_tip() if here.action in ["generate", "retry"] else "")
		for r: Variant in of[section]:
			var it := r as PipelineRow
			if PipelineRow.counted(it.state):
				all += 1
				if it.state == "made":
					made += 1
			_show_row(section, it, walking_now)
	for at: Variant in _groups:
		_show_group(at)
	_tally.text = "%d/%d" % [made, all]
	_tally.tooltip_text = "%d of %d made here." % [made, all]
	var now := PipelineState.read(parts, walking_now, _ending(parts))
	if now.going.is_empty():
		_stopping = {}
	_button.stand(now)
	StatusLog.say("pipeline state", now.said() + (": " + PipelineState.some(now.going) if not now.going.is_empty() else ""))
	if not now.unsaid.is_empty():
		StatusLog.say("pipeline contract", "at work with no row that says so: " + ", ".join(now.unsaid))
	var line := "\n".join(lines)
	StatusLog.say("pipeline", line)
	if _line.text != line:
		_line.text = line
	_line.visible = not line.is_empty()


func _show_row(section: PipelineSection, it: PipelineRow, walking_now: bool) -> void:
	var r: Dictionary = _rows.get("%s/%s" % [section.title, it.key], {})
	if r.is_empty():
		return
	r["row"] = it
	# to the log as well, where it can be copied: where it stands and what it says, once each time that changes (a row
	# at work only as it starts, not each word of its progress)
	var at := String(Registry.field(PipelineRow.STATES, it.state, "label", it.state))
	var busy := it.state == "running" or it.state == "queued"
	StatusLog.say("pipeline: %s / %s" % [section.title, it.label], at if busy or it.said.is_empty() else "%s - %s"
		% [at, it.said])
	(r["glyph"] as Label).text = PipelineRow.glyph(it.state)
	(r["glyph"] as Label).tooltip_text = String(Registry.field(PipelineRow.STATES, it.state, "label", ""))
	var text: Label = r["text"]
	if text.text != it.said:
		text.text = it.said
	# What is being done comes whole: a running row wraps to say all of it
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if it.wraps else TextServer.AUTOWRAP_OFF
	text.clip_text = not it.wraps
	text.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if it.wraps else TextServer.OVERRUN_TRIM_ELLIPSIS
	var tip := it.tip if not it.tip.is_empty() else it.said
	text.tooltip_text = tip
	(r["name"] as Label).tooltip_text = it.tip if not it.tip.is_empty() else it.label
	var redo: Button = r["redo"]
	if not it.again.is_empty():
		redo.disabled = (walking_now and not it.queueable) or not it.open
		redo.tooltip_text = it.again + ("\n\n" + it.asks if not it.asks.is_empty() else "")
	var make: Variant = r["make"]
	if make is Button:
		(make as Button).text = it.go_text
		(make as Button).disabled = walking_now or not it.go_open
		(make as Button).tooltip_text = it.go
	var edit_b: Variant = r.get("edit")
	if edit_b is Button:
		(edit_b as Button).disabled = walking_now
		(edit_b as Button).tooltip_text = it.edit_tip
	var lock_b: Variant = r.get("lock")
	if lock_b is Button:
		(lock_b as Button).icon = Icons.padlock(it.locked)
		(lock_b as Button).disabled = walking_now
		(lock_b as Button).tooltip_text = ("Kept: Generate passes this by, even once what it was made from has changed. "
			+ ("Its ⟳ still makes it again. " if not it.again.is_empty() else "")
			+ "Press to let Generate make it again when it goes stale." if it.locked
			else "Press to keep this: Generate passes a kept part by, even once what it was made from has changed.")


## A row's edit button pressed: what it made, opened to be changed by hand ([member PipelineRow.edit]).
func _press_edit(at: String) -> void:
	var r: Dictionary = _rows.get(at, {})
	if r.is_empty():
		return
	var it: PipelineRow = r["row"]
	if it.edit.is_valid():
		it.edit.call()


## A row's lock pressed: locked becomes unlocked and back ([member PipelineRow.lock]), its refresh button's words read again.
func _press_lock(at: String) -> void:
	var r: Dictionary = _rows.get(at, {})
	if r.is_empty():
		return
	var it: PipelineRow = r["row"]
	if it.lock.is_valid():
		it.lock.call(not it.locked)
	refresh()


func _show_group(at: String) -> void:
	var g: Dictionary = _groups[at]
	var section: PipelineSection = g["section"]
	var states := {}
	for k: Variant in _rows:
		var r: Dictionary = _rows[k]
		if r["section"] == section and (r["row"] as PipelineRow).group == String(g["group"]):
			states[(r["row"] as PipelineRow).state] = true
	var lead := "·"
	if states.has("failed"):
		lead = "✗"
	elif states.has("running") or states.has("queued"):
		lead = "◌"
	elif states.has("stale"):
		lead = "⚠"
	elif states.has("made") and not states.has("missing"):
		lead = "✓"
	var said := section.group_said(String(g["group"]))
	var head: Button = g["head"]
	var text := "%s %s  %s%s" % ["▸" if bool(_folds.get(at, false)) else "▾", lead, String(g["group"]),
		(" - " + said) if not said.is_empty() else ""]
	if head.text != text:
		head.text = text
		head.tooltip_text = text
	var it := section.group_again(String(g["group"]))
	var redo: Button = g["redo"]
	redo.visible = it != null and not it.again.is_empty()
	if redo.visible:
		redo.disabled = not it.open or walking()
		redo.tooltip_text = it.again + ("\n\n" + it.asks if not it.asks.is_empty() else "")


## A group's ⟳: as a row's, asking first where it throws finished work away.
func _press_group(at: String) -> void:
	var g: Dictionary = _groups.get(at, {})
	if g.is_empty():
		return
	var section: PipelineSection = g["section"]
	var it := section.group_again(String(g["group"]))
	if it == null or not it.open or walking() or not it.redo.is_valid():
		return
	section.told = ""
	if it.asks.is_empty():
		it.redo.call()
		refresh()
		return
	_ask(it.again, "%s?\n\n%s" % [it.again, it.asks], "Make again", it.redo)


func _toggle(at: String) -> void:
	var folded := not bool(_folds.get(at, false))
	_folds[at] = folded
	var g: Dictionary = _groups.get(at, {})
	if not g.is_empty():
		var st := Files.settings()
		if st != null:
			st.call("write", FOLDS, _fold_key(String(g["group"])), folded)
	_apply_folds()


## A group's fold's key: "<panel>.pipeline.<group>".
func _fold_key(group: String) -> String:
	return ("%s.pipeline.%s" % [_fold_prefix, group]) if not _fold_prefix.is_empty() else "pipeline.%s" % group


func _apply_folds() -> void:
	for at: Variant in _groups:
		var folded := bool(_folds.get(at, false))
		for row: Variant in (_groups[at] as Dictionary)["rows"]:
			(row as Control).visible = not folded
		_show_group(at)


## Refresh pressed: what it says, at once - or, where it throws other finished work away, once that is
## answered. The row is read now, since it changes four times a second.
func _press_redo(at: String) -> void:
	var r: Dictionary = _rows.get(at, {})
	if r.is_empty():
		return
	var it: PipelineRow = r["row"]
	if not it.open or (walking() and not it.queueable) or not it.redo.is_valid():
		return
	(r["section"] as PipelineSection).told = ""
	if it.asks.is_empty():
		it.redo.call()
		refresh()
		return
	_ask(it.again, "%s?\n\n%s" % [it.again, it.asks], "Make again", it.redo)


func _press_make(at: String) -> void:
	var r: Dictionary = _rows.get(at, {})
	if r.is_empty():
		return
	var it: PipelineRow = r["row"]
	if not it.go_open or walking() or not it.make.is_valid():
		return
	(r["section"] as PipelineSection).told = ""
	it.make.call()
	refresh()


## A yes or a no, naming what is thrown away - never a list of what else could be done.
func _ask(title: String, words: String, yes: String, go: Callable) -> void:
	if asking != null and is_instance_valid(asking):
		asking.queue_free()
	var ask := ConfirmationDialog.new()
	ask.title = title
	ask.dialog_text = words
	ask.dialog_autowrap = true
	ask.ok_button_text = yes
	ask.confirmed.connect(func() -> void:
		ask.queue_free()
		asking = null
		go.call()
		refresh())
	ask.canceled.connect(func() -> void:
		ask.queue_free()
		asking = null)
	add_child(ask)
	asking = ask
	if is_inside_tree():
		ask.popup_centered(Vector2i(480, 0))
