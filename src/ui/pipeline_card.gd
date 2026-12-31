extends VBoxContainer
class_name PipelineCard

## PipelineCard - everything agents and tools make for a note, and the one button that makes it.
##
## ON THE APP'S PANEL IT IS NO CARD ([method put_on]): it stands unseen, and the Agents panel ([AgentsAtWork]) shows its rows,
## each in the entry of the role whose agent makes it ([member PipelineRow.role], [method list_of]) and what no agent makes in
## the Builder's, with its bar - the tally - at that panel's foot ([method bar]), and its button over the row of the window's own
## buttons, in sight wherever the person is ([method Shell.over_row]). What no agent makes is made with
## no press once it settles ([method _build_by_itself]). Put on nothing (a test), its bar and its one list stand in it.
##
## One way in: a card hands a [PipelineSection] ([method add]). The list is made of what those say
## ([PipelineRow]); nothing here knows what a card, a sketch or a tag is.
##
## A ROW IS AN ENTRY AS EVERY CARD'S ARE ([EntryCard]): lit under the pointer, its name whole, opened by a click to all it says,
## what it is, and its thing as that thing's own card shows it ([member PipelineRow.on_card], else the card its section is of).
##
## One refresh button per row, all one color: it starts its one thing at once - unless that throws other
## finished work away, when it says so on hover and asks once, a yes or a no, naming it
## ([member PipelineRow.asks]). Never a list.
##
## ONE BUTTON, WHICH SAYS WHERE IT ALL STANDS AND MOVES ON WHEN PRESSED ([StateButton], [PipelineState]): Generate, Generating,
## Stopping, Resume, Try again, Regenerate, with nothing said on hover. What the app makes by itself is listed too ([WarmUpRows])
## and is no state of the button's.
##
## THE TALLY ON ITS BAR COUNTS EACH ROW ONCE, in the color it is listed in ([constant PipelineRow.TALLY]): made, to look at,
## failed, being made, not made yet; one there is none of is left out, and each says under the pointer which rows it is.
##
## ONE LIST, with no headings in it, BY COLOR ([constant ORDER]): what is at work at the foot, over it what failed, what is made,
## what there is to look at, what is not made yet, and what waits for nothing at the top; of one color, what came to it last is
## lowest, and what has stood so all along is in the order it is made in. What the app makes by itself, on and off, waits beside
## what is at work ([member PipelineRow.stays]). Which section or group a row is of is said on it,
## small, where there is more than one. It is never put in order again under the pointer.
##
## Generate: every section's missing work, top to bottom, each waiting for the one before ([method generate]): the words first,
## then what is made from them. Regenerate ([method regenerate]) is the same walk with each section's own made again at its turn,
## asked first. While either walks, rows whose owners accept queued requests remain available. A note opened again while it walks
## (a format picked, a card attached) walks on in the panel built anew ([method carry_on]).
##
## A PRESS OF GENERATE OUTLIVES THE APP: while the walk has further to go it is written down ([member kept_at]), what Regenerate
## has yet to reach with it, and taken off once the walk ends or Stop is pressed, so the app started again (an update, a crash)
## walks on where it was ([method carry_on]).

## What the card is for, on its title bar and its chip ([member Card.blurb]).
const BLURB := "Everything agents and tools make for this note, in one list. The big button over the corner makes all of it, stops it and goes on. A row's ⟳ makes that one thing again."
## Where a row stands in the list by its state, the lower first, one color to each: gray, white, yellow, green, red, blue. One not
## here is with those that are made.
const ORDER := {"none": 0, "on_demand": 0, "idle": 0, "missing": 1, "stale": 2, "unplaced": 2, "left_over": 2, "found": 2,
	"made": 3, "warm": 3, "failed": 4, "queued": 5, "running": 6}
## How tall the picture of an opened row's thing is.
const PICTURE := 150.0
## What a row's glyph is drawn in by its state, and the frame of one with something to be done about it.
const GLYPHS := {"made": OpenPipeline.MADE, "warm": OpenPipeline.MADE, "running": OpenPipeline.RUNNING,
	"queued": OpenPipeline.QUEUED, "failed": OpenPipeline.FAILED, "stale": OpenPipeline.STALE,
		"found": WARNS, "unplaced": WARNS, "left_over": WARNS, "missing": Color.WHITE}
## What each number of the tally is drawn in.
const TALLIES := {"made": Color(0.5, 0.85, 0.55), "look": WARNS, "failed": Color(1.0, 0.5, 0.45),
	"working": Color(0.55, 0.75, 1.0), "missing": Color.WHITE}
const WARNS := Color(0.95, 0.8, 0.4)
const TINTS := {"failed": Color(0.9, 0.4, 0.35), "stale": Color(0.75, 0.62, 0.28), "found": Color(0.75, 0.62, 0.28),
	"unplaced": Color(0.75, 0.62, 0.28), "left_over": Color(0.75, 0.62, 0.28)}
## How often the sections are asked for their rows while something is being made (seconds): four times a second, so a
## step's progress is seen as it moves. At rest they are asked only when told something changed ([method owe]): work began
## or ended ([WorkWatch]), or what the note's panel hands it ([method follow]: a setting written among them).
const EVERY := 0.25
## The most of a frame a look at the rows takes (ms): the rest of it waits for the next.
const PIECE_MS := 2.0
## How long a change a person makes rests before the rows are asked again: a drag asks once a second at most, as a list of
## thirty rows made again is most of a frame of the app's thread.
const SETTLE := 1.0
## How long a builder's step waits, not made or stale and ready to be made, before it is made with no press (seconds): edits
## settle first, so typing does not set it going again and again.
const BUILDS_AFTER := 20.0

## How many times Generate asks one section again within a round, and how many rounds it goes again for what is still missing.
const AGAIN_MOST := 3
const ROUNDS_MOST := 3

## The [Card] it is on, where it is put on one by hand; the app's panel holds none ([method put_on]).
var card: Card = null
## Its rows by who makes them ([member PipelineRow.role]): set, each role's stand in a list of their own ([method list_of]) for
## whoever shows them, the Agents panel ([AgentsAtWork]); unset, all in one under its bar.
var by_role := false
## Whether a builder's step is made with no press ([method _build_by_itself]): set by the note's panel, never where nothing may
## be written.
var builds := false
## Where everything stands, as last read ([PipelineState]); null before the first look.
var state: PipelineState = null
## The one of the open note, for what shows it from elsewhere ([OpenPipeline]); null where there is none.
static var open_one: PipelineCard = null:
	set(v):
		open_one = v
		OpenPipeline.card = v
## What a person's question looks like while it is up: for a test to answer.
var asking: ConfirmationDialog = null

## The file a walk under way is written to, set by the note's panel; "" keeps none.
var kept_at := ""

var _kept_on := false            # whether a walk is written at [member kept_at]
var _sections: Array = []        # [PipelineSection], top to bottom
var _queue: Array = []           # the sections Generate has still to walk
var _begun := false              # ...and whether the first of them was started
var _remaking := []              # the sections whose own is made again at their turn ([method regenerate])
var _halted := false             # whether Generate was stopped before its end, until it is pressed again or all is made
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

var _bar: HBoxContainer          # the tally, and the button where there is no row for it to stand over
var _tally := {}                 # a key of [constant PipelineRow.TALLY] -> its number's label
var _between := {}               # ...and the stroke before it
var _button: StateButton
var _line: Label
var _list: VBoxContainer
var _lists := {}                 # a role -> the list of its rows, where [member by_role]
var _panel: SidePanel = null     # the panel it was put on: the cards a row's thing is worked on are there
var _built := ""                 # what the list was built for
var _rows := {}                  # "<section>/<key>" -> {section, row, glyph, name, text, redo, make, line}
var _came := {}                  # a row's key -> the color it stands in ([constant ORDER]) and its turn in coming to it
var _turns := 0
var _waits := false              # whether the list is to be put in order once the pointer is off it
var _opened := {}                # "<section>/<key>" -> whether its row is open
var _wanted := {}                # a builder's row that wants making, by "<section>/<key>" -> since when (ms)


func _init() -> void:
	add_theme_constant_override("separation", 4)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 4)
	var counts := Controls.row(0)
	for key: String in PipelineRow.TALLY:
		var stroke := Controls.label("/", 11)
		stroke.modulate.a = 0.5
		counts.add_child(stroke)
		_between[key] = stroke
		var l := Controls.label("", 11)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.add_theme_color_override("font_color", TALLIES[key])
		counts.add_child(l)
		_tally[key] = l
	# (a number and its words read the same way round in a panel turned to the other side)
	counts.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_bar.add_child(counts)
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
	_list.add_theme_constant_override("separation", 3)
	add_child(_list)


## How many rows stand where, as the title bar says it: "35/13/1", made, to look at and being made.
func tally() -> String:
	var out := PackedStringArray()
	for l: Label in _tally.values():
		if l.visible:
			out.append(l.text)
	return "/".join(out)


## The tally as lights: the color of each number shown, in its order ([StatusLights]).
func lit() -> Array[Color]:
	var out: Array[Color] = []
	for key: String in _tally:
		if (_tally[key] as Label).visible:
			out.append(TALLIES.get(key, Color.WHITE))
	return out


# [param of]: a key of [constant PipelineRow.TALLY] -> the rows in it, each a line.
func _show_tally(of: Dictionary) -> void:
	var first := true
	for key: String in _tally:
		var rows: PackedStringArray = of.get(key, PackedStringArray())
		var l: Label = _tally[key]
		l.visible = not rows.is_empty()
		(_between[key] as Label).visible = l.visible and not first
		first = first and not l.visible
		l.text = str(rows.size())
		l.tooltip_text = "%d %s" % [rows.size(), Registry.label(PipelineRow.TALLY, key)]
		if key != "made":
			l.tooltip_text += ":\n" + "\n".join(rows)


## On [param panel], after the cards there, its button on the card's title bar so it stays
## wherever it lies. Hidden until something on the note has something to make.
##
## The card and its bar come first, and it joins last: the app's panel is in the tree as it is built, so
## joining runs [method _ready] there and then, and with no card yet that takes the bar into the list.
##
## On the app's panel it is no card: it stands unseen, its rows shown by role in the Agents panel ([member by_role], [member
## open_one]) and its bar at that panel's foot ([method bar]).
func put_on(panel: SidePanel) -> void:
	_panel = panel
	by_role = true
	visible = false
	panel.add_child(self)
	open_one = self


## Its tally, for whoever shows them where it is not seen itself.
func bar() -> HBoxContainer:
	return _bar


## The list of role [param role]'s rows, made where there is none ([member by_role]).
func list_of(role: String) -> VBoxContainer:
	# (one freed with the panel that showed it can't be read into a typed name)
	if not is_instance_valid(_lists.get(role)):
		var l := VBoxContainer.new()
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_constant_override("separation", 3)
		_lists[role] = l
	return _lists[role]


## The roles with rows now, in the order they were first listed.
func roles() -> PackedStringArray:
	var out := PackedStringArray()
	for r: Dictionary in _rows.values():
		var role := role_of(r["section"], r["row"])
		if not out.has(role):
			out.append(role)
	return out


## The rows of role [param role] now.
func rows_of(role: String) -> Array[PipelineRow]:
	var out: Array[PipelineRow] = []
	for r: Dictionary in _rows.values():
		if role_of(r["section"], r["row"]) == role:
			out.append(r["row"])
	return out


## Who makes [param it], a row of [param section]: its own role, else its section's, else the builder's.
static func role_of(section: PipelineSection, it: PipelineRow) -> String:
	if not it.role.is_empty():
		return it.role
	return section.role if not section.role.is_empty() else PipelineRow.BUILDER


func _ready() -> void:
	if card == null and _bar.get_parent() == null:
		add_child(_bar)
		move_child(_bar, 0)
	WorkWatch.follow(owe.bind(EVERY))
	visibility_changed.connect(owe.bind(0.0))
	var shell := Shell.of(self) if by_role else null
	if shell != null:
		shell.over_row(_button)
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
	if open_one == self:
		open_one = null
	# (what stands elsewhere answers to this one: it goes with it)
	if by_role:
		for l: Variant in _lists.values():
			if is_instance_valid(l):
				if (l as Node).get_parent() != null:
					(l as Node).get_parent().remove_child(l)
				(l as Node).queue_free()
		_lists = {}
		_rows = {}
		_built = ""
		var shell := Shell.of(self)
		if shell != null:
			shell.leave_row(_button)
		# (as the app closes, what stood elsewhere may have gone before this)
		if is_instance_valid(_button) and is_instance_valid(_bar) and _button.get_parent() == null:
			_bar.add_child(_button)
		if is_instance_valid(_bar) and _bar.get_parent() != null and _bar.get_parent() != self:
			_bar.get_parent().remove_child(_bar)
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
	_halted = false
	_stopping = {}
	_fresh_walk()
	_keep(true)
	refresh()


## The button pressed: [param action], one of [constant PipelineState.ACTIONS].
func act(action: String) -> void:
	match action:
		"stop":
			stop()
		"generate", "retry":
			generate()
		"regenerate":
			_ask_regenerate()
	refresh()


# Regenerate asked first, saying what it makes again.
func _ask_regenerate() -> void:
	var lines := PackedStringArray()
	for s: PipelineSection in listed():
		var names := s.remakes()
		if not names.is_empty():
			lines.append("%s: %s" % [s.title, PipelineState.some(names)])
	if lines.is_empty():
		return
	_ask("Regenerate",
		"Made again, spending the agents' quota:\n\n%s\n\nLocked steps are kept, and what stands plays until the new one lands."
		% "\n".join(lines), "Regenerate", regenerate)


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
	_kept_on = true
	owe(0.0)


# The walk written down while it has further to go ([param on]), or taken off.
func _keep(on: bool) -> void:
	if kept_at.is_empty() or not Files.authors_writable() or (not on and not _kept_on):
		return
	_kept_on = on
	if on:
		Files.write_json(kept_at, {"still": Array(still_remaking())})
	elif FileAccess.file_exists(kept_at):
		Files.remove(kept_at)


## What the walk written at [param path] had yet to remake ([method still_remaking]), or null where none was written.
static func kept_walk(path: String) -> Variant:
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return PackedStringArray((got as Dictionary).get("still", []) as Array) if got is Dictionary else PackedStringArray()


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
			if again and _kept_on:
				_keep(true)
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
	_keep(false)


## Stop: all of it. What is finished is kept.
func stop() -> void:
	_halted = _halted or walking()
	_queue = []
	_begun = false
	_carried = false
	_remaking = []
	_fresh_walk()
	_keep(false)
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


## The names of the rows as they stand on the list, top to bottom. For a test.
func standing() -> Array:
	var out: Array = _rows.values()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["line"] as Node).get_index() < (b["line"] as Node).get_index())
	return out.map(func(r: Dictionary) -> String: return (r["row"] as PipelineRow).label)


## The groups its rows are of, by name. For a test.
func group_names() -> Array:
	var out: Array = []
	for r: Dictionary in _rows.values():
		var group := (r["row"] as PipelineRow).group
		if not group.is_empty() and not out.has(group):
			out.append(group)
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
				% [it.key, it.group, it.label, not it.again.is_empty(), not it.go.is_empty(), it.lockable and it.locked,
				not it.edit_tip.is_empty()])
	var key := "\n".join(plan)
	if key != _built:
		_built = key
		_build(shown, of)
	_show(shown, of)


func _build(shown: Array, of: Dictionary) -> void:
	for l: VBoxContainer in [_list] + _lists.values().filter(is_instance_valid):
		for c in l.get_children():
			l.remove_child(c)
			c.queue_free()
	_rows = {}
	for section: PipelineSection in shown:
		var groups := {}
		for r: PipelineRow in of[section]:
			groups[r.group] = true
		for r: PipelineRow in of[section]:
			_add_row(section, r, r.group if groups.size() > 1 and not r.group.is_empty() else section.title if shown.size() > 1
				else "")
	_put_in_order(true)


# The rows as their states say ([constant ORDER]), of one color the last to come to it lowest. Left for later while the pointer is
# over them, so that none moves under a press: [param now] for a list just built, which nobody has reached for.
func _put_in_order(now := false) -> void:
	var at := {}                         # a row's line -> where it stands: its color, when it came to it, its place as made
	var by_list := {}
	for key: String in _rows:
		var line: Control = _rows[key]["line"]
		var row: PipelineRow = _rows[key]["row"]
		var place := int(ORDER.get(row.state, ORDER["made"]))
		if row.stays:
			place = maxi(place, int(ORDER["made"]))
		var was: Vector2i = _came.get(key, Vector2i(-1, 0))
		if was.x != place:
			# (what is listed for the first time has stood so all along, but for what is listed as it starts)
			_turns += 1
			was = Vector2i(place, _turns if was.x >= 0 or place >= int(ORDER["queued"]) else 0)
			_came[key] = was
		if line.get_parent() != null:
			at[line] = Vector3i(place, was.y, at.size())
			if not by_list.has(line.get_parent()):
				by_list[line.get_parent()] = []
			(by_list[line.get_parent()] as Array).append(line)
	for l: Node in by_list:
		(by_list[l] as Array).sort_custom(func(a: Control, b: Control) -> bool: return (at[a] as Vector3i) < (at[b] as Vector3i))
	var moved := false
	for l: Node in by_list:
		moved = moved or by_list[l] != l.get_children()
	if not moved:
		return
	var under := false
	for l: Node in by_list:
		under = under or ((l as Control).is_visible_in_tree() and (l as Control).get_global_rect().has_point(
			(l as Control).get_global_mouse_position()))
	if not now and under:
		if not _waits:
			_waits = true
			await get_tree().create_timer(1.0).timeout
			_waits = false
			if is_inside_tree():
				_put_in_order()
		return
	for l: Node in by_list:
		var want: Array = by_list[l]
		for i in want.size():
			if (want[i] as Node).get_index() != i:
				l.move_child(want[i], i)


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


## One entry ([EntryCard]): its glyph, its name whole, what it says under it, and its ▶ and ⟳; opened, all there is to know of it
## ([method _tell_all]). [param of] is what it is said to belong to, "" for nothing.
func _add_row(section: PipelineSection, it: PipelineRow, of: String) -> void:
	var e := EntryCard.new(it.label)
	(list_of(role_of(section, it)) if by_role else _list).add_child(e)
	var glyph := Label.new()
	glyph.custom_minimum_size.x = 14.0
	glyph.add_theme_font_size_override("font_size", 12)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	glyph.mouse_filter = Control.MOUSE_FILTER_PASS
	var working := Spinner.new(16, GLYPHS["running"])
	working.position = Vector2(-1.0, 1.0)
	glyph.add_child(working)
	e.set_picture(glyph)
	var name_l := e.name_label
	name_l.add_theme_font_size_override("font_size", 12)
	e.wrap_name()
	if not of.is_empty():
		e.set_tag(of, Card.family_color(&"producer"))
		e.tint = Color.TRANSPARENT
	var text := e.line_label
	var at := "%s/%s" % [section.title, it.key]
	var make: Button = null
	if not it.go.is_empty():
		make = _small_button(it.go_text, it.go)
		make.pressed.connect(_press_make.bind(at))
		e.add_button(make)
	# (no lock to set: a step a hand changed keeps itself until its ⟳, and what a person keeps is locked on the thing itself - a
	# prop, a sound. One kept with no ⟳ to let it go is let go here.)
	var lock_b: Button = null
	if it.lockable and it.locked and it.again.is_empty() and it.lock.is_valid():
		var free_b := _small_button("", "Kept as a hand left it: Generate passes it by. Press to let Generate make it again.")
		free_b.icon = Icons.padlock(true)
		free_b.pressed.connect(func() -> void:
			it.lock.call(false)
			refresh())
		e.add_button(free_b)
		lock_b = free_b
	# An edit button beside them ([member PipelineRow.edit]): what it made, changed by hand
	var edit_b: Button = null
	if not it.edit_tip.is_empty():
		edit_b = _small_button("✎", it.edit_tip)
		edit_b.pressed.connect(_press_edit.bind(at))
		e.add_button(edit_b)
	var redo := _small_button("⟳", it.again)
	redo.pressed.connect(_press_redo.bind(at))
	# A row with no refresh button keeps its place: the column stays straight down the list
	if it.again.is_empty():
		redo.modulate.a = 0.0
		redo.disabled = true
		redo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e.add_button(redo)
	e.fill_on_open(_tell_all.bind(at))
	e.open = bool(_opened.get(at, false))
	e.toggled.connect(func(on: bool) -> void:
		_opened[at] = on
		_show_line(at))
	_rows[at] = {"section": section, "row": it, "glyph": glyph, "working": working, "name": name_l, "text": text, "redo": redo,
		"make": make,
		"line": e, "lock": lock_b,
		"edit": edit_b, "entry": e}
	if e.open:
		_tell_all(at)


## What row [param at] says under its name: closed, a line of it (two while something is to be done about it, all of it while it
## is being made), opened, the whole.
func _show_line(at: String) -> void:
	var r: Dictionary = _rows[at]
	var it: PipelineRow = r["row"]
	var text: Label = r["text"]
	var most := -1 if it.wraps or (r["entry"] as EntryCard).open else 1 if it.state == "made" else 2
	text.visible = not it.said.is_empty()
	if text.max_lines_visible != most:
		text.max_lines_visible = most
		text.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if most < 0 else TextServer.OVERRUN_TRIM_ELLIPSIS


## Row [param at] opened: its thing as its own card shows it, with the way there, what the step is and where it stands, and what
## its ⟳ does. Written again as any of that changes.
func _tell_all(at: String) -> void:
	var r: Dictionary = _rows.get(at, {})
	if r.is_empty():
		return
	var it: PipelineRow = r["row"]
	var e: EntryCard = r["entry"]
	r["told"] = _telling(it)
	for c in e.options.get_children():
		e.options.remove_child(c)
		c.queue_free()
	var home := _home_of(r)
	var props := _props_on(home)
	var shown: Array = props.row_called(it.entry) if props != null and not it.entry.is_empty() else []
	var parts: Array = []
	parts.append([Registry.field(PipelineRow.STATES, it.state, "label", it.state),
		"%s %s" % [Registry.field(PipelineRow.STATES, it.state, "blurb", ""), it.tip if it.tip != it.said else ""]])
	if not it.about.is_empty():
		parts.append(["What it is", it.about])
	if not shown.is_empty():
		var thing: Dictionary = shown[1]
		var img := thing.get("picture") as Image
		if img != null and not img.is_empty():
			var pic := TextureRect.new()
			pic.texture = ImageTexture.create_from_image(img)
			pic.custom_minimum_size.y = PICTURE
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			e.options.add_child(pic)
			if (shown[0] as PropSection).turns():
				props.look_on_click(pic, shown[0], String(thing["key"]), String(thing.get("name", it.label)))
		# (what its own card says of it besides what was asked for)
		var made := String(thing.get("line", "")).get_slice(" - asked for:", 0).strip_edges()
		if not made.is_empty() and made != it.about:
			parts.append(["As it is", made])
	if not it.again.is_empty():
		parts.append(["⟳ does this", it.again + (". " + it.asks if not it.asks.is_empty() else "")])
	var whole := (r["section"] as PipelineSection).group_again(it.group) if not it.group.is_empty() else null
	var said := (r["section"] as PipelineSection).group_said(it.group) if not it.group.is_empty() else ""
	if not said.is_empty():
		parts.append([it.group, said])
	for part: Array in parts:
		_tell_part(e.options, String(part[0]), String(part[1]).strip_edges(), GLYPHS.get(it.state) if part == parts[0] else null)
	if whole != null and not whole.again.is_empty():
		var all := Controls.button("⟳ All of %s" % it.group, whole.again
			+ ("\n\n" + whole.asks if not whole.asks.is_empty() else ""),
			_press_group.bind(r["section"], it.group))
		all.name = "Group"
		all.disabled = not whole.open or walking()
		all.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		all.add_theme_font_size_override("font_size", 12)
		e.options.add_child(all)


# One thing said of an opened row: what it is about, small and over it, [param color] where it has one, then the words.
func _tell_part(box: Container, name: String, text: String, color: Variant = null) -> void:
	var one := Controls.column(1)
	var head := Controls.label(name, 10)
	head.add_theme_color_override("font_color", color if color is Color else Card.family_color(&"producer").lightened(0.35))
	one.add_child(head)
	var words := Controls.words(text, 11)
	words.modulate = Color(1, 1, 1, 0.8)
	one.add_child(words)
	box.add_child(one)


# What an opened row is written from.
static func _telling(it: PipelineRow) -> Array:
	return [it.state, it.about, it.tip, it.again, it.asks, it.entry]


## The card what row [param r] makes is worked on: the one it names, else the one its section is of; null where that is none, or
## this one.
func _home_of(r: Dictionary) -> Card:
	var it: PipelineRow = r["row"]
	var found: Card = null
	var cards: Node = card.get_parent() if card != null else _panel.body if _panel != null else null
	if cards != null and not it.on_card.is_empty():
		for c in cards.get_children():
			if c is Card and ((c as Card).key == it.on_card or (c as Card).key.ends_with("." + it.on_card)):
				found = c
	elif (r["section"] as PipelineSection).owner is Control:
		found = Card.holding((r["section"] as PipelineSection).owner as Control)
	return found if found != card and found != null and found.visible else null


static func _props_on(home: Card) -> PropsCard:
	if home != null:
		for c in home.body.get_children():
			if c is PropsCard:
				return c
	return null


## Where everything stands: read off what the sections said this refresh, on the list as it is built.
func _show(shown: Array, of: Dictionary) -> void:
	var walking_now := walking()
	var tallied := {}
	var lines := PackedStringArray()
	var parts: Array = []
	for section: PipelineSection in shown:
		var part := [section, of[section]]
		parts.append(part)
		var said := section.told if not section.told.is_empty() else section.line()
		if not said.is_empty():
			lines.append(said)
		for r: Variant in of[section]:
			var it := r as PipelineRow
			if PipelineRow.counted(it.state):
				var at := PipelineRow.tally(it.state)
				var those: PackedStringArray = tallied.get(at, PackedStringArray())
				those.append("%s - %s" % [it.label, Registry.field(PipelineRow.STATES, it.state, "label", "")])
				tallied[at] = those
			_show_row(section, it, walking_now)
	_put_in_order()
	_build_by_itself()
	_show_tally(tallied)
	var now := PipelineState.read(parts, walking_now, _ending(parts), _halted)
	state = now
	if now.going.is_empty():
		_stopping = {}
	if now.key == "idle":
		_halted = false
	_button.stand(now)
	StatusLog.say("pipeline state", now.key + (": " + PipelineState.some(now.going) if not now.going.is_empty() else ""))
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
	var working: Spinner = r["working"]
	working.visible = (PipelineRow.STATES[it.state] as Dictionary).has("icon")
	if working.turning != (it.state == "running"):
		working.turning = it.state == "running"
	var text: Label = r["text"]
	if text.text != it.said:
		text.text = it.said
	GhostWave.on(text, it.state == "running")
	var e: EntryCard = r["entry"]
	_show_line("%s/%s" % [section.title, it.key])
	if TINTS.has(it.state) != (e.tint.a > 0.0) or (TINTS.has(it.state) and e.tint != TINTS[it.state]):
		e.tint = TINTS.get(it.state, Color.TRANSPARENT)
	(r["glyph"] as Label).modulate = GLYPHS.get(it.state, Color(1, 1, 1, 0.7))
	if e.open and r.get("told") != _telling(it):
		_tell_all("%s/%s" % [section.title, it.key])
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


## WHAT NO AGENT MAKES IS MADE WITH NO PRESS ([member by_role]): a builder's step not made or stale, ready to be made and throwing
## nothing else away, is made once it has wanted it [constant BUILDS_AFTER] seconds, one at a time, never while Generate walks
## or another builder's step is at work. It costs the computer's time and no tokens; one that failed waits for a press.
func _build_by_itself() -> void:
	if not by_role or not builds:
		return
	var now := Time.get_ticks_msec()
	var wanting := {}
	var busy_here := false
	var due := ""
	for at: String in _rows:
		var r: Dictionary = _rows[at]
		var it: PipelineRow = r["row"]
		if role_of(r["section"], it) != PipelineRow.BUILDER:
			continue
		busy_here = busy_here or it.state in ["running", "queued"]
		var wants := it.state == "missing" or it.state == "stale" and not it.keeps_stale and not it.locked
		if wants and it.open and it.asks.is_empty() and it.redo.is_valid():
			wanting[at] = _wanted.get(at, now)
			if due.is_empty() and now - int(wanting[at]) >= BUILDS_AFTER * 1000.0:
				due = at
	_wanted = wanting
	if due.is_empty() or busy_here or walking():
		# (looked at again when the first of them is due)
		if not wanting.is_empty() and not is_processing():
			var first: int = wanting.values().min()
			owe(maxf(BUILDS_AFTER - (now - first) / 1000.0, EVERY))
		return
	_wanted.erase(due)
	((_rows[due] as Dictionary)["row"] as PipelineRow).redo.call()
	owe(EVERY)


## A row's edit button pressed: what it made, opened to be changed by hand ([member PipelineRow.edit]).
func _press_edit(at: String) -> void:
	var r: Dictionary = _rows.get(at, {})
	if r.is_empty():
		return
	var it: PipelineRow = r["row"]
	if it.edit.is_valid():
		it.edit.call()


## All of group [param group] of [param section] made again: as a row's ⟳, asking first where it throws finished work away.
func _press_group(section: PipelineSection, group: String) -> void:
	var it := section.group_again(group) if section.alive() else null
	if it == null or not it.open or walking() or not it.redo.is_valid():
		return
	section.told = ""
	if it.asks.is_empty():
		it.redo.call()
		refresh()
		return
	_ask(it.again, "%s?\n\n%s" % [it.again, it.asks], "Make again", it.redo)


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
	# (where it is not seen itself, from its button, which is)
	(_button if not is_visible_in_tree() and _button.is_inside_tree() else self as Node).add_child(ask)
	asking = ask
	if is_inside_tree():
		ask.popup_centered(Vector2i(480, 0))
