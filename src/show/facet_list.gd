extends VBoxContainer
class_name FacetList

## FacetList - a card that is a view of one of the note's facets ([Facets]), as a list of what is put on it: an entry an option
## ([EntryCard]), none until one is added. Declared by `entries` in `data/cards/<key>.json` (the Look): each names the
## properties it holds together; a property whose `when` is `<property>=<value>` stands with that property, and any other is an
## option of its own.
##
## TWO SCOPES. SHARED is the note's, shown on every episode: its values are the note's store's ([Things], [constant Things.NOTE])
## and its block's, with the options on the list that set nothing under `listed`. An episode's OVERRIDES are the open one's alone,
## kept in its folder ([EpisodeOwn], the row [method own_row]) and never carried to another. AN OVERRIDE STANDS WHOLE IN PLACE OF
## THE SHARED ONE AND NEVER TOUCHES IT: what it leaves unset is as made, so one at 0 turns a shared one off here.
##
## WITH AN EPISODE OPEN THE SHARED ONES ARE ONLY READ, grayed: "+ Add" makes an override, as does an entry's button or a drag, as
## the shared one stands ([method override]), and an override's × brings the shared one back. What every episode has changes by
## one act alone, an override given to all of them ([method share]; one that sets nothing takes it off them). With no episode open
## there is one list, the shared, and it is edited there. The order is the facet's, which is the order the picture goes through
## them.
##
## The show plays what stands now ([method Director.take_facet]), each property as it changes.
##
## Test: tests/show/facet_list_check.gd.

## The key of the block that names the options listed with nothing set.
const LISTED := "listed"
const SHARED := "shared"
const OWN := "local"
const TITLES := {SHARED: "Shared", OWN: "Overrides"}
const TIPS := {SHARED: "On every episode of this note, only shown here. To have one otherwise on this episode, override it.",
	OWN: "On this episode alone, each in place of the shared one. The shared ones stay as they are."}


## One thing that can be put on the list.
class Option:
	extends RefCounted
	var key := ""
	var label := ""
	var blurb := ""
	## The properties it sets, the one it is named for first.
	var of: Array[String] = []


## The block this card keeps under a document's `ghost:` key ([method NoteCards.key_of]).
var block_key := ""
## The facet it lists.
var facet := ""

var _store: Things
var _panel: Object = null        # the workspace, asked for the episode open
var _rows := {}                  # property -> its row
var _options: Array[Option] = []
var _option_of := {}             # property -> its option
var _listed := {}                # option key -> true: on the shared list, setting nothing
var _own := {}                   # option key -> {property: value}, the open episode's
var _dir := ""                   # its folder, "" with none open
var _playing := {}               # property -> what the show was last handed
var _played := false
var _busy := false               # a move of several values, played and drawn once
var _open := {}                  # which entries are open, by "<scope>/<option>"
var _drawn: Array = []           # what the lists were drawn from
var _sections := {}              # scope -> its Section
var _entries := {}               # "<scope>/<option>" -> [EntryCard, SchemaForm]
var _add: MenuButton


## This card for a note's panel ([method NoteCards.make]): `card` (its key), `things` (the panel's store; one of its own
## without) and `workspace`, where there is one.
static func for_note(ctx: Dictionary) -> FacetList:
	return FacetList.new(String(ctx.get("card", "")), ctx.get("things") as Things, ctx.get("workspace") as Object)


func _init(key := "", store: Things = null, panel: Object = null) -> void:
	block_key = key
	var said := FacetCard.declaration(key)
	facet = String(said.get("facet", ""))
	_rows = FacetCard.rows_of(facet)
	_lay_options(said.get("entries", {}) as Dictionary)
	_store = store if store != null else Things.new()
	_store.changed.connect(_on_changed)
	_panel = panel
	add_theme_constant_override("separation", 6)
	for scope: String in [SHARED, OWN]:
		var s := Section.new(scope, _take)
		_sections[scope] = s
		add_child(s)
	_add = MenuButton.new()
	_add.text = "+ Add %s" % String((Facets.all().get(facet, {}) as Dictionary).get("label", "")).to_lower()
	_add.flat = false
	_add.tooltip_text = String((Facets.all().get(facet, {}) as Dictionary).get("blurb", ""))
	_add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_add.about_to_popup.connect(_offer)
	_add.get_popup().index_pressed.connect(func(i: int) -> void: add(_options[i].key))
	add_child(_add)
	for s: StringName in [&"episode_changed", &"own_put_back"]:
		if _panel != null and _panel.has_signal(s):
			_panel.connect(s, _episode_moved)
	_list()


## The row of an episode's own that keeps its overrides ([EpisodeOwn]).
func own_row() -> String:
	return facet + "." + OWN


func _lay_options(groups: Dictionary) -> void:
	for g: String in groups:
		var o := Option.new()
		o.key = g
		o.label = String(groups[g]["label"])
		o.blurb = String(groups[g]["blurb"])
		for p: Variant in groups[g]["of"]:
			o.of.append(String(p))
			_option_of[String(p)] = o
	for p: String in _rows:
		var when := String((_rows[p] as Dictionary).get("when", ""))
		var o: Option = _option_of.get(p)
		if o == null and when.contains("="):
			o = _option_of.get(when.get_slice("=", 0))
			if o != null:
				o.of.append(p)
		if o == null:
			o = Option.new()
			o.key = p
			o.label = String(_rows[p]["label"])
			o.blurb = String(_rows[p]["blurb"])
			o.of.append(p)
		_option_of[p] = o
		if not _options.has(o):
			_options.append(o)


# --- what stands ----------------------------------------------------------------------------------

func _option(key: String) -> Option:
	for o in _options:
		if o.key == key:
			return o
	return null


## What option [param o] sets in [param scope]: property -> value, what is as made left out.
func _values(scope: String, o: Option) -> Dictionary:
	if scope == OWN:
		return (_own.get(o.key, {}) as Dictionary).duplicate(true)
	var out := {}
	for p in o.of:
		var v: Variant = _store.value(Things.NOTE, facet, p)
		if v != null:
			out[p] = DataPath.copy(v)
	return out


## Whether option [param key] is on the list of [param scope].
func has(scope: String, key: String) -> bool:
	return _own.has(key) if scope == OWN else _listed.has(key) or not _values(SHARED, _option(key)).is_empty()


## What the show is at for [param property] now: the open episode's where its option is on the local list, else the note's.
func standing(property: String) -> Variant:
	var o: Option = _option_of[property]
	if not _own.has(o.key):
		return _store.value_or_made(Things.NOTE, facet, property)
	var v: Variant = (_own[o.key] as Dictionary).get(property)
	return v if v != null else Facets.made(facet, property)


## Each property handed to the show where what stands is not what it was last handed; [param whole] every one.
func _play(whole := false) -> void:
	for p: String in _rows:
		var v: Variant = standing(p)
		if whole or not _playing.has(p) or not DataPath.same(_playing[p], v):
			_playing[p] = DataPath.copy(v)
			Director.take_facet(facet, p, v)


func _on_changed(thing: String, of_facet: String, property: String) -> void:
	if thing != Things.NOTE or of_facet != facet:
		return
	if _store.value(thing, facet, property) != null:
		_listed.erase((_option_of[property] as Option).key)
	_sync()


func _sync() -> void:
	if _busy:
		return
	_play()
	_list()


# --- changing it ----------------------------------------------------------------------------------

## Option [param key] put on the list: over the shared one on the open episode, or, with none open, on every episode.
func add(key: String) -> void:
	var o := _option(key)
	var scope := _adds_to()
	if has(scope, key):
		return
	_open[scope + "/" + key] = true
	if scope == OWN and has(SHARED, key):
		_put(OWN, o, _values(SHARED, o))
		return
	var starts := {}
	for p in o.of:
		if (_rows[p] as Dictionary).has("start"):
			starts[p] = _rows[p]["start"]
	_put(scope, o, starts)


## Where "+ Add" puts an option.
func _adds_to() -> String:
	return SHARED if _dir.is_empty() else OWN


## Option [param key] taken off the list of [param scope].
func remove(scope: String, key: String) -> void:
	_put(scope, _option(key), null)


## Shared option [param key] had otherwise on the open episode: an override that starts as it stands.
func override(key: String) -> void:
	if not _dir.is_empty() and has(SHARED, key):
		add(key)


## The open episode's override [param key] given to every episode, in place of the shared one; one that sets nothing takes that
## off.
func share(key: String) -> void:
	if _dir.is_empty() or not has(OWN, key):
		return
	var o := _option(key)
	var values := _values(OWN, o)
	_busy = true
	_put(SHARED, o, null if values.is_empty() else values)
	_put(OWN, o, null)
	_busy = false
	_sync()


## Option [param o] on the list of [param scope] setting [param values]; null takes it off.
func _put(scope: String, o: Option, values: Variant) -> void:
	if scope == OWN:
		if values == null:
			_own.erase(o.key)
		else:
			_own[o.key] = values
		_keep_own()
		_sync()
		return
	var was := _busy
	_busy = true
	for p in o.of:
		var v: Variant = (values as Dictionary).get(p) if values != null else null
		if not DataPath.same(v, _store.value(Things.NOTE, facet, p)):
			_store.set_value(Things.NOTE, facet, p, v)
	_list_bare(o, values != null)
	_busy = was
	_sync()


## Option [param o] kept on the shared list by name while it sets nothing, or not ([param on]).
func _list_bare(o: Option, on: bool) -> void:
	if on and _values(SHARED, o).is_empty():
		_listed[o.key] = true
	else:
		_listed.erase(o.key)
	if _panel != null and is_instance_valid(_panel) and _panel.has_method(&"touch"):
		_panel.call(&"touch")


## Property [param p] of the option listed in [param scope] set by hand: it stays listed, whatever it is set to.
func _set_by_hand(scope: String, p: String, v: Variant) -> void:
	var o: Option = _option_of[p]
	if scope == OWN:
		if not _own.has(o.key):
			return
		var held: Variant = Facets.held(facet, p, v)
		if Facets.as_made(facet, p, held):
			(_own[o.key] as Dictionary).erase(p)
		else:
			_own[o.key][p] = held
		_keep_own()
		_sync()
		return
	_busy = true
	_store.set_value(Things.NOTE, facet, p, v)
	_list_bare(o, true)
	_busy = false
	_sync()


# --- the open episode -----------------------------------------------------------------------------

func _episode_moved() -> void:
	_take_episode()
	# (an episode up before the note's block is read is played with it)
	if _played:
		_play()
	_list()


## The open episode and its overrides, as its folder holds them.
func _take_episode() -> void:
	_dir = ""
	if _panel != null and is_instance_valid(_panel) and _panel.has_method(&"episode_feed"):
		var feed: EpisodeFeed = _panel.call(&"episode_feed")
		# (a note with no episodes has a feed too, with no number)
		if feed != null and feed.seed() != 0:
			_dir = feed.folder()
	_own = {}
	var rows: Variant = EpisodeOwn.held(_dir).get("rows")
	var kept: Variant = (rows as Dictionary).get(own_row()) if rows is Dictionary else null
	for key: Variant in kept if kept is Dictionary else {}:
		if _option(String(key)) != null and kept[key] is Dictionary:
			_own[String(key)] = (Facets.clean({Things.NOTE: {facet: kept[key]}}).get(Things.NOTE, {}) as Dictionary).get(facet,
				{})


func _keep_own() -> void:
	var own := EpisodeOwn.read(_dir)
	var rows: Dictionary = own.get("rows", {}) if own.get("rows") is Dictionary else {}
	if _own.is_empty():
		rows.erase(own_row())
	else:
		rows[own_row()] = _own.duplicate(true)
	own["rows"] = rows
	var err := EpisodeOwn.write(_dir, own)
	if not err.is_empty():
		push_warning("ghost: FacetList - %s" % err)


# --- the block ------------------------------------------------------------------------------------

## The block for a document: what the note sets of the facet, and the options listed that set nothing.
func capture() -> Dictionary:
	var out := _store.facet_block(Things.NOTE, facet)
	var bare := _options.filter(func(o: Option) -> bool: return _listed.has(o.key)).map(func(o: Option) -> String: return o.key)
	if not bare.is_empty():
		out[LISTED] = bare
	return out


## ...and back: the block taken as all the note sets of the facet (an older shape read as it is now). The first is played whole:
## the show may still hold what another note set.
func apply(block: Dictionary) -> void:
	_busy = true
	_store.take_facet(Things.NOTE, facet, Facets.migrated(facet, block))
	_listed.clear()
	for key: Variant in block[LISTED] if block.get(LISTED) is Array else []:
		var o := _option(String(key))
		if o != null and _values(SHARED, o).is_empty():
			_listed[o.key] = true
	_take_episode()
	_busy = false
	_play(not _played)
	_played = true
	_list()


# --- drawing --------------------------------------------------------------------------------------

## The lists drawn again where what is on them changed, else each entry's line and form brought up to what it is at.
func _list() -> void:
	var now: Array = [_dir]
	for scope: String in _sections:
		now.append(_options.filter(func(o: Option) -> bool: return has(scope, o.key)).map(func(o: Option) -> String: return o.key))
	if now != _drawn:
		_drawn = now
		var stand := {}
		for scope: String in _sections:
			var rows: Array[EntryList.Row] = []
			for o in _options:
				if has(scope, o.key):
					rows.append(EntryList.Row.new(scope + "/" + o.key, _dir.is_empty(), _entry.bind(scope, o)))
					stand[scope + "/" + o.key] = true
			(_sections[scope] as Section).show_rows(rows, not _dir.is_empty())
		for at: String in _entries.keys():
			if not stand.has(at):
				_entries.erase(at)
	for at: String in _entries:
		_refresh(at.get_slice("/", 0), _option(at.get_slice("/", 1)), _entries[at][0], _entries[at][1])


## The entry of option [param key] on the list of [param scope], and the form inside it: null where it is not there.
func entry_of(scope: String, key: String) -> EntryCard:
	return _entries[scope + "/" + key][0] if _entries.has(scope + "/" + key) else null


func form_of(scope: String, key: String) -> SchemaForm:
	return _entries[scope + "/" + key][1] if _entries.has(scope + "/" + key) else null


func _entry(scope: String, o: Option) -> EntryCard:
	var rows := {}
	for p in o.of:
		var row: Dictionary = (_rows[p] as Dictionary).duplicate()
		row.erase("when")
		if o.of.size() == 1 and row["label"] == o.label:
			row["label"] = "Amount"
		rows[p] = row
	var form := SchemaForm.bound(rows, _read.bind(scope), func(p: String, v: Variant) -> void: _set_by_hand(scope, p, v))
	var shown_only := _shown_only(scope)
	form.read_only = shown_only
	var e := Entry.new(scope + "/" + o.key, o.label, " ", o.blurb)
	e.opens = [form] as Array[Control]
	if not shown_only:
		e.remove = remove.bind(scope, o.key)
		e.remove_tip = "Take it off the note." if scope == SHARED else "Take this override off: the shared one is back." \
			if has(SHARED, o.key) else "Take it off this episode."
	if scope == OWN:
		e.opens.append(Controls.button("Use on every episode",
			"Make this the shared one, on every episode of the note. At what turns it off, it is taken off them all.",
				share.bind(o.key)))
	elif shown_only and not has(OWN, o.key):
		e.opens.append(Controls.button("Override here", "Have it otherwise on this episode alone. The shared one stays as it is.",
			override.bind(o.key)))
	var card := EntryCard.of(e, _open)
	if shown_only and not has(OWN, o.key):
		card.drags = {"facet": facet, "option": o.key, "from": scope}
	_entries[e.key] = [card, form]
	return card


## Whether what is on the list of [param scope] is only shown: the shared, while an episode is open.
func _shown_only(scope: String) -> bool:
	return scope == SHARED and not _dir.is_empty()


func _read(p: String, scope: String) -> Variant:
	if scope == SHARED:
		return _store.value_or_made(Things.NOTE, facet, p)
	var v: Variant = (_own.get((_option_of[p] as Option).key, {}) as Dictionary).get(p)
	return v if v != null else Facets.made(facet, p)


## Entry [param card] of option [param o] as it stands in [param scope]: the rows its choices show, and its line. One only shown
## is gray, and one overridden grayer, saying so.
func _refresh(scope: String, o: Option, card: EntryCard, form: SchemaForm) -> void:
	form.refresh()
	var said: Array[String] = []
	for p in o.of:
		var when := String((_rows[p] as Dictionary).get("when", ""))
		var on := when.is_empty() or str(_read(when.get_slice("=", 0), scope)) == when.get_slice("=", 1)
		form.show_row(p, on)
		var v: Variant = _read(p, scope)
		if not on or (p != o.of[0] and Facets.as_made(facet, p, v)):
			continue
		var words := FacetCard.shown_as(_rows[p], v)
		said.append(words if p == o.of[0] and o.of.size() == 1 or _rows[p]["label"] == o.label
			else "%s %s" % [_rows[p]["label"], words])
	var aside := scope == SHARED and _own.has(o.key)
	card.line_label.text = ", ".join(said) + (" - overridden here" if aside else "")
	card.line_label.visible = true
	card.modulate.a = 0.4 if aside else 0.65 if _shown_only(scope) else 1.0


func _offer() -> void:
	var pop := _add.get_popup()
	pop.clear()
	var to := _adds_to()
	for o in _options:
		var here := has(to, o.key)
		pop.add_item(o.label)
		pop.set_item_disabled(-1, here)
		pop.set_item_tooltip(-1, "It is here already." if here
			else "Shared by every episode: this overrides it on this one, from how it stands.\n\n" + o.blurb if to == OWN
				and has(SHARED, o.key)
			else "On this episode alone.\n\n" + o.blurb if to == OWN else o.blurb)


## A shared entry dropped on the overrides.
func _take(what: Dictionary) -> void:
	# (the entry dragged is drawn again elsewhere, and the drop is still being handed round)
	override.call_deferred(String(what["option"]))


## One list: what it is called, its entries, and over the overrides, while a shared entry is dragged, where it may be dropped.
class Section:
	extends PanelContainer

	var _scope := ""
	var _box: VBoxContainer
	var _shown: EntryList
	var _title: Label
	var _none: Label
	var _over: Control
	var _taken := Callable()

	func _init(scope: String, taken: Callable) -> void:
		_scope = scope
		_taken = taken
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var col := Controls.column(4)
		add_child(col)
		_title = Controls.label(String(TITLES[scope]), 13)
		_title.tooltip_text = String(TIPS[scope])
		_title.mouse_filter = Control.MOUSE_FILTER_STOP
		col.add_child(_title)
		_none = Controls.label("none", 11)
		_none.modulate.a = 0.5
		col.add_child(_none)
		_box = Controls.column(4)
		col.add_child(_box)
		_shown = EntryList.new(_box)
		_over = Panel.new()
		_over.add_theme_stylebox_override("panel", Controls.box(Color(1, 1, 1, 0.08), 4, Color(1, 1, 1, 0.6), 1))
		_over.visible = false
		_over.set_drag_forwarding(Callable(), takes, func(_at: Vector2, what: Variant) -> void: _taken.call(what))
		add_child(_over)

	## Its entries [param rows]: beside another list ([param split]), or the only one.
	func show_rows(rows: Array[EntryList.Row], split: bool) -> void:
		visible = split or _scope == SHARED
		_title.visible = split
		_none.visible = split and rows.is_empty()
		_shown.show_rows(rows)

	## Whether [param what] is a shared entry and this the overrides.
	func takes(_at: Vector2, what: Variant) -> bool:
		var list := get_parent() as FacetList
		return _scope == OWN and what is Dictionary and list != null and (what as Dictionary).get("facet") == list.facet \
			and (what as Dictionary).get("from") != _scope

	func _notification(what: int) -> void:
		if _over == null:
			return
		if what == NOTIFICATION_DRAG_BEGIN:
			_over.visible = takes(Vector2.ZERO, get_viewport().gui_get_drag_data())
		elif what == NOTIFICATION_DRAG_END:
			_over.visible = false
