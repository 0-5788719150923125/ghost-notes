extends VBoxContainer
class_name FacetCard

## FacetCard - a card that is a view (next/small_core.md, "View: every card"): declared in `data/cards/<key>.json`
## (`{facet}`), it draws that facet of the note itself by the one form ([SchemaForm]), a row a property of the facet
## ([Facets]), and keeps nothing of its own. The values are the note's store's ([Things], its entry [constant Things.NOTE]),
## written in the card's block of the document, only what differs from the facet as made; the show plays each as it changes
## ([method Director.take_facet]), whoever changed it.
##
## A property's `when` names what the format in use draws ([method Format.uses]), or is `<property>=<value>`, a sibling's value
## (a tonemapper's own adjustments): its row shows only while it holds. A choice's `options_of` names the registry its options are
## ([constant OPTIONS]; a registry whose rows are each a sentence names an option by its key). A workspace words a property its
## own way by handing `<property>_tip` ([method for_note]). A declaration's `summary` puts a line at the head of the card,
## what the note sets of the facet by label (the rows shown), with that `summary` leading its tooltip. A block written in an
## older shape is read as the facet says ([method Facets.migrated]), and the next save writes it as it is now.
##
## A row the show makes at a value of its own, differing by what plays ([method Director.made_of]: a camera's follow at the
## format's own), stands at it while unset; the store still keeps only what the note sets. A declaration's `panel` names a panel
## of [constant Facets.PANELS] by the key of the block it keeps (its script's `KEY`: the Camera's list of cameras), drawn below
## the rows: handed that key on [method apply] (`apply(value)`) and asked it on [method capture] (`capture()`, null for none),
## drawn again with the card (`refresh()`), asked whether it has anything to list (`shows()`), and raising `changed` when what it
## lists changes. With no row shown and nothing in its panel, the card stands away.
##
## Test: tests/show/facet_card_check.gd.

## The registries a choice's options are, by the name its `options_of` gives.
static var OPTIONS: Dictionary = {"openings": Openings.ROWS, "tonemaps": Tonemaps.REGISTRY, "reveals": Subtitles.REVEALS}

## The block this card keeps under a document's `ghost:` key ([method NoteCards.key_of]).
var block_key := ""
## Whether the show has been handed every property of a block yet ([method apply]).
var _played := false
var _facet := ""
var _store: Things
var _form: SchemaForm
var _when := {}                 # property -> what must hold for its row to show
var _siblings := {}             # the properties a `when` names by value
var _off := {}                  # the properties whose rows are hidden now
var _summary: Label             # what the note sets, by label (a declaration's `summary`), else null
var _panel: Control = null      # a declaration's `panel`, else null
var _panel_key := ""
var _card: Control = null       # the card it stands on, put away while it has nothing to show
var _stood := true

static var _declared := {}


## This card for a note's panel ([method NoteCards.make]): `card` (its key), `things` (the panel's store; one of its own
## without), and any `<property>_tip`.
static func for_note(ctx: Dictionary) -> FacetCard:
	return FacetCard.new(String(ctx.get("card", "")), ctx.get("things") as Things, ctx)


## The note itself as [ThingsTools] lists it, with each facet a card among [param cards] (block key -> card) shows: `[{key,
## name, facets: {facet: {}}}]`, empty where none is a facet's.
static func shown_in(cards: Dictionary) -> Array:
	var own := {}
	for key: Variant in cards:
		if cards[key] is FacetCard:
			own[String(declaration((cards[key] as FacetCard).block_key).get("facet", ""))] = {}
	return [] if own.is_empty() else [{"key": Things.NOTE, "name": Things.NOTE, "facets": own}]


## The declaration of the card keyed [param key]: {} and an error where there is none.
static func declaration(key: String) -> Dictionary:
	if not _declared.has(key):
		var j: Dictionary = Data.read("cards", key, Facets.CARD) if Data.keys("cards").has(key) else {}
		_declared[key] = j
		if not Facets.all().has(String(j.get("facet", ""))):
			push_error("FacetCard: data/cards/%s.json declares no facet" % key)
	return _declared[key]


func _init(key := "", store: Things = null, ctx := {}) -> void:
	block_key = key
	_facet = String(declaration(key).get("facet", ""))
	_store = store if store != null else Things.new()
	_store.changed.connect(_on_changed)
	var rows := {}
	var props := Facets.properties(_facet)
	for p: String in props:
		var row: Dictionary = (props[p] as Dictionary).duplicate(true)
		var when := String(row.get("when", ""))
		if not when.is_empty():
			_when[p] = when
			if when.contains("="):
				_siblings[when.get_slice("=", 0)] = true
		var of := String(row.get("options_of", ""))
		if not of.is_empty():
			if not OPTIONS.has(of):
				push_error("FacetCard: no registry of options is named %s" % of)
			var reg: Dictionary = OPTIONS.get(of, {})
			row.merge({"options": reg.keys(), "labels": {}, "tips": {}})
			for k: String in reg:
				row["labels"][k] = k.capitalize() if reg[k] is String else Registry.label(reg, k)
				row["tips"][k] = String(reg[k]) if reg[k] is String else Registry.blurb(reg, k)
		row.erase("when")
		row.erase("options_of")
		if ctx.get(p + "_tip") is String:
			row["blurb"] = ctx[p + "_tip"]
		rows[p] = row
	_lay_made(rows)
	if not String(declaration(key).get("summary", "")).is_empty():
		_summary = Label.new()
		_summary.add_theme_font_size_override("font_size", 11)
		_summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_summary.modulate = Color(1, 1, 1, 0.6)
		_summary.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(_summary)
	_form = SchemaForm.bound(rows, func(p: String) -> Variant: return _store.value_or_made(Things.NOTE, _facet, p),
		func(p: String, v: Variant) -> void: _store.set_value(Things.NOTE, _facet, p, v))
	add_child(_form)
	var panel := String(Facets.PANELS.get(String(declaration(key).get("panel", "")), ""))
	if not panel.is_empty():
		var script := load(panel) as GDScript
		_panel = script.new() as Control
		_panel_key = String(script.get_script_constant_map().get("KEY", ""))
		if _panel.has_signal(&"changed"):
			_panel.connect(&"changed", refresh)
		add_child(_panel)
	_show_when()


func _enter_tree() -> void:
	if not Director.format_changed.is_connected(refresh):
		Director.format_changed.connect(refresh)
	refresh()


func _exit_tree() -> void:
	if Director.format_changed.is_connected(refresh):
		Director.format_changed.disconnect(refresh)


## Drawn again for the format in use: each row at what the show makes it with now and shown by its `when`, the panel too.
func refresh() -> void:
	_lay_made(_form.rows)
	_form.refresh()
	if _panel != null:
		_panel.call(&"refresh")
	_show_when()


## Each of [param rows] the show makes at a value of its own now ([method Director.made_of]) at it while unset, and unset at
## the facet's own made value.
func _lay_made(rows: Dictionary) -> void:
	for p: String in rows:
		var made: Variant = Director.made_of(_facet, p)
		if made != null:
			rows[p]["default"] = made
			rows[p]["unset"] = Facets.made(_facet, p)


## A value of the note's facet changed, here or anywhere: the show plays it and the row shows it.
func _on_changed(thing: String, facet: String, property: String) -> void:
	if thing != Things.NOTE or facet != _facet:
		return
	Director.take_facet(facet, property, _store.value_or_made(thing, facet, property))
	_form.refresh()
	if _siblings.has(property):
		_show_when()
	else:
		_summarize()


## Each row whose `when` holds shown, the rest hidden.
func _show_when() -> void:
	_off.clear()
	for p: String in _when:
		var when := String(_when[p])
		var on := Format.uses(Director.resolved_format(), when) if not when.contains("=") \
			else str(_store.value_or_made(Things.NOTE, _facet, when.get_slice("=", 0))) == when.get_slice("=", 1)
		_form.show_row(p, on)
		if not on:
			_off[p] = true
	_summarize()
	_stand()


## The card it stands on put away while no row shows and the panel has nothing to list, and stood again once one has.
func _stand() -> void:
	var shows := _off.size() < _form.rows.size() or (_panel != null and bool(_panel.call(&"shows")))
	var card := _own_card()
	if card == null or shows == _stood:
		return
	_stood = shows
	card.visible = shows
	# ...and its chip, at once: the chips only look once a frame
	var at := card.get_parent()
	while at != null and not (at is SidePanel):
		at = at.get_parent()
	if at != null and (at as SidePanel).card_row != null:
		(at as SidePanel).card_row.follow()


## The card it stands on (a [Card] holds it in its body), found once it has one.
func _own_card() -> Control:
	if _card == null or not is_instance_valid(_card):
		_card = Card.holding(self)
	return _card


## The line at the head ([member _summary]): each value the note sets of the facet on a row shown, by label, in the facet's
## order; "none" for none.
func _summarize() -> void:
	if _summary == null:
		return
	var said: Array = []
	for p: String in _form.rows:
		var v: Variant = _store.value(Things.NOTE, _facet, p)
		if v == null or _off.has(p):
			continue
		var row := Types.resolve(_form.rows[p])
		var shown := str(v)
		if (row.get("labels", {}) as Dictionary).has(v):
			shown = String(row["labels"][v])
		elif String(row.get("type", "")) in ["fraction", "signed"]:
			shown = "%d%%" % roundi(float(v) * 100.0)
		elif v is float or v is int:
			shown = String.num(float(v), 2) + String(row.get("suffix", ""))
		said.append("%s %s" % [row.get("label", p), shown])
	_summary.text = ", ".join(said) if not said.is_empty() else "none"
	_summary.tooltip_text = String(declaration(block_key)["summary"]) + "\n\nSet now: " + _summary.text


## The block for a document: what the note sets of the facet, and the panel's key where it holds anything.
func capture() -> Dictionary:
	var out := _store.facet_block(Things.NOTE, _facet)
	var held: Variant = _panel.call(&"capture") if _panel != null else null
	if held != null:
		out[_panel_key] = held
	return out


## ...and back: the block taken as all the note sets of the facet (an older shape read as it is now), the show playing what
## changed (all of it, the first time), and the panel handed its key.
func apply(block: Dictionary) -> void:
	_store.take_facet(Things.NOTE, _facet, Facets.migrated(_facet, block))
	# The first block is played whole: the store announces only what changed in it, and the show may still hold what another
	# note set (a filter this note never names would stay on).
	if not _played:
		_played = true
		for p: String in Facets.properties(_facet):
			Director.take_facet(_facet, p, _store.value_or_made(Things.NOTE, _facet, p))
	if _panel != null:
		_panel.call(&"apply", block.get(_panel_key))
	_form.refresh()
	_show_when()
