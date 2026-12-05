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
## Test: tests/show/facet_card_check.gd.

const DIR := "res://data/cards"
## The registries a choice's options are, by the name its `options_of` gives.
const OPTIONS := {"openings": Openings.ROWS, "tonemaps": Tonemaps.REGISTRY, "reveals": Subtitles.REVEALS}

## The block this card keeps under a document's `ghost:` key ([method NoteCards.key_of]).
var block_key := ""
var _facet := ""
var _store: Things
var _form: SchemaForm
var _when := {}                 # property -> what must hold for its row to show
var _siblings := {}             # the properties a `when` names by value
var _off := {}                  # the properties whose rows are hidden now
var _summary: Label             # what the note sets, by label (a declaration's `summary`), else null

static var _declared := {}


## This card for a note's panel ([method NoteCards.make]): `card` (its key), `things` (the panel's store; one of its own
## without), and any `<property>_tip`.
static func for_note(ctx: Dictionary) -> FacetCard:
	return FacetCard.new(String(ctx.get("card", "")), ctx.get("things") as Things, ctx)


## The declaration of the card keyed [param key]: {} and an error where there is none.
static func declaration(key: String) -> Dictionary:
	if not _declared.has(key):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(key + ".json")))
		_declared[key] = j if j is Dictionary else {}
		if not (j is Dictionary) or not Facets.all().has(String((j as Dictionary).get("facet", ""))):
			push_error("FacetCard: %s/%s.json declares no facet" % [DIR, key])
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
	_show_when()


func _enter_tree() -> void:
	if not Director.format_changed.is_connected(_show_when):
		Director.format_changed.connect(_show_when)


func _exit_tree() -> void:
	if Director.format_changed.is_connected(_show_when):
		Director.format_changed.disconnect(_show_when)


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
		elif String(row.get("type", "")) == "fraction":
			shown = "%d%%" % roundi(float(v) * 100.0)
		elif v is float or v is int:
			shown = String.num(float(v), 2) + String(row.get("suffix", ""))
		said.append("%s %s" % [row.get("label", p), shown])
	_summary.text = ", ".join(said) if not said.is_empty() else "none"
	_summary.tooltip_text = String(declaration(block_key)["summary"]) + "\n\nSet now: " + _summary.text


## The block for a document: what the note sets of the facet.
func capture() -> Dictionary:
	return _store.facet_block(Things.NOTE, _facet)


## ...and back: the block taken as all the note sets of the facet (an older shape read as it is now), the show playing what
## changed.
func apply(block: Dictionary) -> void:
	_store.take_facet(Things.NOTE, _facet, Facets.migrated(_facet, block))
	_form.refresh()
	_show_when()
