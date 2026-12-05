extends Node

## facet_card_check - a card declared in data ([FacetCard], `data/cards/bookends.json`): the note's Intro & outro drawn from the
## note's store ([Things], its entry [constant Things.NOTE]) and played by the Director as each value changes. It holds:
##
## - the card is the components row's, keyed by its block ([method NoteCards.make], [method NoteCards.key_of]);
## - a block applied reaches the store and the Director; captured, it gives back only what differs from the facet as made;
## - a value set in the store from anywhere (an agent's tool, another card) reaches the Director and the row;
## - the facet's defaults are the show's own ([constant ShowFeed.INTRO_DEFAULT], [constant ShowFeed.OUTRO_DEFAULT]).
## Control: before anything is applied the Director holds the facet's defaults, so a value seen after is the card's doing.
##
## The Look (`data/cards/look.json`) holds:
##
## - its facet is the registries' own: a property per filter, the tonemapper, each tonemapper's adjustments, the subtitles;
## - a property that names `unset` is as made at it, its default only where the form starts it: a filter at its dial's default is
##   on and written, at 0 it is off and unwritten (control: an adjustment, naming none, is unwritten at its default);
## - a `when` naming a sibling's value shows the row only while it holds: a tonemapper's dials while it is chosen, shown again as
##   it changes in the store (control: before, the other's were shown; a row with no `when` always is);
## - an old block (filters and adjustments nested) is read as it is written now, a key it writes itself winning, and the show
##   plays it, each adjustment kept for its tonemapper (control: taken unread, the store keeps none of what was nested);
## - the summary names what the note sets on the rows shown, by label (control: a card declaring none has none).
##
##   tests/run_boot_probe.sh tests/show/facet_card_check.gd 60

var _fails: Array = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Director.reset_show()
	var store := Things.new()
	var card := NoteCards.make("bookends", {"things": store})
	add_child(card)
	_ok(card is FacetCard and NoteCards.key_of(card) == "bookends", "the card is a FacetCard keyed bookends")
	_ok(is_equal_approx(float(Facets.made("bookends", "intro")), ShowFeed.INTRO_DEFAULT)
		and is_equal_approx(float(Facets.made("bookends", "outro")), ShowFeed.OUTRO_DEFAULT),
		"the facet's defaults are the show's")
	_ok(is_equal_approx(Director.intro_hold, ShowFeed.INTRO_DEFAULT) and Director.opening == Openings.DEFAULT,
		"control: before anything is applied the Director holds the defaults (%.1f, %s)"
			% [Director.intro_hold, Director.opening])

	var block := {"intro": 9.0, "outro": 9.0, "opening": "title"}
	card.call(&"apply", block)
	_ok(is_equal_approx(Director.intro_hold, 9.0) and is_equal_approx(Director.outro_hold, 9.0) and Director.opening == "title",
		"a block applied reaches the Director (%.1f, %.1f, %s)" % [Director.intro_hold, Director.outro_hold, Director.opening])
	_ok(card.call(&"capture") == block, "captured, it gives back the block (%s)" % [card.call(&"capture")])

	store.set_value(Things.NOTE, "bookends", "intro", 2.5)
	_ok(is_equal_approx(Director.intro_hold, 2.5), "a value set in the store reaches the Director (%.1f)" % Director.intro_hold)
	store.set_value(Things.NOTE, "bookends", "outro", ShowFeed.OUTRO_DEFAULT)
	var after: Dictionary = card.call(&"capture")
	_ok(not after.has("outro") and is_equal_approx(Director.outro_hold, ShowFeed.OUTRO_DEFAULT),
		"a value set to the facet's default is no value, and the Director takes the default (%s)" % [after])
	_ok(store.capture().is_empty(), "the note's own facets are never written in things: (%s)" % [store.capture()])
	_ok((card as FacetCard)._summary == null, "control: a card that declares no summary has none")

	_look()
	Director.reset_show()
	_finish()


func _look() -> void:
	Director.reset_show()
	var store := Things.new()
	var card := NoteCards.make("look", {"things": store}) as FacetCard
	add_child(card)
	_ok(card != null and NoteCards.key_of(card) == "look", "the Look is a FacetCard keyed look")
	var props := Facets.properties("look")
	var agree: bool = Facets.made("look", "tonemap") == Tonemaps.DEFAULT and Facets.made("look", "subtitles") == "karaoke" \
		and props.size() == Filters.REGISTRY.size() + Tonemaps.REGISTRY.size() * Tonemaps.ADJUSTMENTS.size() + 2
	for k: String in Filters.REGISTRY:
		var row: Dictionary = props.get(k, {})
		agree = agree and row.get("label") == Registry.label(Filters.REGISTRY, k) and Facets.made("look", k) == 0.0 \
			and is_equal_approx(float(row.get("default", -1.0)), float(Filters.REGISTRY[k]["default"]))
	for tm: String in Tonemaps.REGISTRY:
		for a: String in Tonemaps.ADJUSTMENTS:
			var row: Dictionary = props.get("%s_%s" % [tm, a], {})
			var want: Dictionary = Tonemaps.ADJUSTMENTS[a]
			for f: String in ["min", "max", "step", "default"]:
				agree = agree and is_equal_approx(float(row.get(f, -9.0)), float(want[f]))
			agree = agree and row.get("when") == "tonemap=" + tm and row.get("label") == want["label"]
	_ok(agree, "the facet's properties are the registries' own: the filters, the tonemapper and each one's adjustments")

	# a property that names `unset`
	_ok(is_equal_approx(float(card._form.value("noir")), 0.55) and store.value(Things.NOTE, "look", "noir") == null,
		"a filter unset is off, its dial standing where it lands once moved (%s)" % [card._form.value("noir")])
	store.set_value(Things.NOTE, "look", "noir", 0.55)
	_ok(is_equal_approx(float(card.capture().get("noir", 0.0)), 0.55) and is_equal_approx(Director.filter_amount("noir"), 0.55),
		"a filter at its dial's default is on and written (%s)" % [card.capture()])
	store.set_value(Things.NOTE, "look", "noir", 0.0)
	_ok(not card.capture().has("noir") and Director.filter_amount("noir") == 0.0, "a filter at 0 is off and unwritten")
	store.set_value(Things.NOTE, "look", "agx_contrast", 1.0)
	_ok(not card.capture().has("agx_contrast"), "control: an adjustment, naming no unset, is unwritten at its default")

	# a `when` naming a sibling's value
	var shown := func(p: String) -> bool: return (card._form._row_of[p] as Control).visible
	var before: bool = shown.call("filmic_exposure") and not shown.call("agx_exposure")
	store.set_value(Things.NOTE, "look", "tonemap", "agx")
	_ok(shown.call("agx_exposure") and not shown.call("filmic_exposure") and not shown.call("aces_exposure"),
		"a tonemapper chosen in the store shows its own dials alone")
	_ok(before and shown.call("noir"), "control: before, Filmic's were shown; a row with no when always is")
	store.set_value(Things.NOTE, "look", "tonemap", null)

	# an old block
	var old: Dictionary = (MiniYaml.parse("look: {filters: {slip: 0.0, fisheye: 0.0, noir: 0.35, vignette: 0.45}, "
		+ "subtitles: karaoke, tonemap: agx, tonemap_adjust: {agx: {exposure: 0.25, contrast: 0.95, saturation: 1.1}}}")
		.get("data", {}) as Dictionary).get("look", {})
	var unread := Things.new()
	unread.take_facet(Things.NOTE, "look", old)
	_ok(unread.facet_block(Things.NOTE, "look").keys() == ["tonemap"],
		"control: taken unread, the store keeps none of what was nested (%s)" % [unread.facet_block(Things.NOTE, "look")])
	card.apply(old)
	var want := {"noir": 0.35, "vignette": 0.45, "tonemap": "agx", "agx_exposure": 0.25, "agx_contrast": 0.95,
		"agx_saturation": 1.1}
	_ok(_same(card.capture(), want), "an old block is read as it is written now (%s)" % [card.capture()])
	_ok(is_equal_approx(Director.filter_amount("noir"), 0.35) and Director.tonemap == "agx"
		and is_equal_approx(float(Director.tonemap_adjustments()["exposure"]), 0.25), "and the show plays it")
	_ok(is_equal_approx(float(Facets.migrated("look", {"filters": {"noir": 0.35}, "noir": 0.5})["noir"]), 0.5),
		"a key the block writes itself wins over one it nested")
	store.set_value(Things.NOTE, "look", "filmic_exposure", 0.5)
	_ok(is_equal_approx(float(Director.tonemap_adjustments("filmic")["exposure"]), 0.5) and Director.tonemap == "agx"
		and is_equal_approx(float(Director.tonemap_adjustments()["exposure"]), 0.25), "an adjustment is kept for its tonemapper")
	var line := "Film noir 35%, Vignette 45%, Tonemapper AgX, Exposure 0.25, Contrast 0.95, Saturation 1.1"
	_ok(card._summary.text == line, "the summary names what is set on the rows shown, by label (%s)" % card._summary.text)
	card.queue_free()


## [param a] and [param b] hold the same keys and values, numbers by value.
func _same(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for k: Variant in a:
		var x: Variant = a[k]
		var y: Variant = b.get(k)
		if (x is float or x is int) and (y is float or y is int):
			if not is_equal_approx(float(x), float(y)):
				return false
		elif x != y:
			return false
	return true


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails.append(what)


func _finish() -> void:
	print("facet_card_check: %s" % ("ALL OK" if _fails.is_empty() else "%d FAILED" % _fails.size()))
	get_tree().quit(0 if _fails.is_empty() else 1)
