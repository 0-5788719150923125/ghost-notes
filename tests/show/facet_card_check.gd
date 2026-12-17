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
## - its facet is the registries' own, named by where they are kept and never copied: a property per filter (`data/filters.json`),
##   the tonemapper, each tonemapper's adjustments (`data/tonemaps.json`), the subtitles and how many voices they show, in that
##   order, and none of them written
##   in the facet itself (control: the facet with its filters' source naming the adjustments is caught, as is a filter in it);
## - a filter's dial says what plays: unset, it stands at 0 and the filter is off; moved off 0 it is on and written, at 0 off and
##   unwritten (control: an adjustment is unwritten at its default);
## - a `when` naming a sibling's value shows the row only while it holds: a tonemapper's dials while it is chosen, shown again as
##   it changes in the store (control: before, the other's were shown; a row with no `when` always is);
## - an old block (filters and adjustments nested) is read as it is written now, a key it writes itself winning, and the show
##   plays it, each adjustment kept for its tonemapper (control: taken unread, the store keeps none of what was nested);
## - the summary names what the note sets on the rows shown, by label (control: a card declaring none has none);
## - a card's first block is played whole, so a filter another note left on goes off (control: the store announces only what
##   changed in the block).
##
## The Camera (`data/cards/camera.json`) holds:
##
## - a row the show makes at a value of its own ([method Director.made_of]) stands at it while unset, with no ↺: a follow row at
##   the format in use's own, drawn again as the format changes, while the store keeps nothing; a value set is kept whatever it
##   is, its row's own default among them (control: Severity, made by the facet alone, stands at the facet's 1, and a value
##   unset leaves the block and the Director's follow);
## - its panel ([CameraList]) stands below the rows and keeps the block's `cameras`: applied, the Director takes them, and
##   captured they come back beside what the store sets (control: a block without them clears them and captures none; a card
##   declaring no panel has none), each panel named by the block's key it keeps;
## - an old block (`{severity, <follow>, cameras}`) is the same shape: at its defaults it writes as before, Severity 1 left out;
## - with no row shown and nothing in its panel the card stands away, and back once the format has a camera to steer (control:
##   the Intro & outro, whose rows always show, stands in the same format).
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
	_camera()
	Director.reset_show()
	_finish()


func _look() -> void:
	Director.reset_show()
	var store := Things.new()
	var card := NoteCards.make("look", {"things": store}) as FacetCard
	add_child(card)
	_ok(card != null and NoteCards.key_of(card) == "look", "the Look is a FacetCard keyed look")
	var wrong := _not_registries(Facets.properties("look"))
	_ok(wrong.is_empty() and Facets.made("look", "noir") == 0.0,
		"the facet's properties are the registries' own: the filters, the tonemapper and each one's adjustments (%s)" % wrong)
	var declared: Dictionary = Data.read("facets", "look")
	_ok(_copies(declared).is_empty(), "the facet writes none of them itself (%s)" % [_copies(declared)])
	var swapped := declared.duplicate(true)
	((swapped["properties_of"] as Array)[0] as Dictionary)["rows"] = "tonemap_adjustments"
	var copied := declared.duplicate(true)
	(copied["properties"] as Dictionary)["noir"] = Filters.REGISTRY["noir"]
	var caught := _not_registries(Facets.laid(swapped))
	_ok(not caught.is_empty() and _copies(copied) == ["noir"],
		"control: a source naming other rows is caught (%s), and so is a filter written in (%s)" % [caught, _copies(copied)])

	# a filter's dial says what plays: at 0 while unset
	_ok(is_equal_approx(float(card._form.value("noir")), 0.0) and store.value(Things.NOTE, "look", "noir") == null
		and Director.filter_amount("noir") == 0.0,
		"a filter unset is off, its dial at 0 (%s)" % [card._form.value("noir")])
	store.set_value(Things.NOTE, "look", "noir", 0.55)
	_ok(is_equal_approx(float(card.capture().get("noir", 0.0)), 0.55) and is_equal_approx(Director.filter_amount("noir"), 0.55),
		"a filter moved off 0 is on and written (%s)" % [card.capture()])
	store.set_value(Things.NOTE, "look", "noir", 0.0)
	_ok(not card.capture().has("noir") and Director.filter_amount("noir") == 0.0, "a filter at 0 is off and unwritten")
	# a signed dial goes either way from 0, and a fraction does not (the control)
	store.set_value(Things.NOTE, "look", "vignette", -0.4)
	_ok(is_equal_approx(float(card.capture().get("vignette", 0.0)), -0.4)
		and is_equal_approx(Director.filter_amount("vignette"), -0.4)
		and card._summary.text == "Vignette -40%"
			and is_equal_approx(float(Filters.from_args(["--filter", "vignette=-0.4"])["vignette"]), -0.4),
		"a vignette under 0 is kept, played and said (%s, %s)" % [card.capture(), card._summary.text])
	var least := func(p: String) -> float:
		return ((card._form._row_of[p] as Node).find_children("*", "HSlider", true, false)[0] as HSlider).min_value
	_ok(float(least.call("vignette")) == -1.0 and float(least.call("noir")) == 0.0
		and Filters.sanitize({"vignette": -3.0, "noir": -0.4}) == {"vignette": -1.0},
		"its dial runs from -1, and control: another filter's from 0, under which it is off")
	store.set_value(Things.NOTE, "look", "vignette", 0.0)
	store.set_value(Things.NOTE, "look", "agx_contrast", 1.0)
	_ok(not card.capture().has("agx_contrast"), "control: an adjustment is unwritten at its default")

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

	# A note opened while the show still plays another's look: what this one leaves unset is off.
	Director.set_filter("fisheye", 0.3)
	var said: Array[String] = []
	var plain := Things.new()
	plain.changed.connect(func(_t: String, _f: String, p: String) -> void: said.append(p))
	plain.take_facet(Things.NOTE, "look", {"noir": 0.2})
	_ok(said == ["noir"], "control: a store taking a block announces only what changed in it (%s)" % [said])
	var next := NoteCards.make("look", {"things": Things.new()}) as FacetCard
	add_child(next)
	next.apply({"noir": 0.2})
	_ok(Director.filter_amount("fisheye") == 0.0 and is_equal_approx(Director.filter_amount("noir"), 0.2),
		"a card's first block is played whole: a filter it leaves unset goes off (fisheye %.2f)"
			% Director.filter_amount("fisheye"))
	next.queue_free()


func _camera() -> void:
	Director.reset_show()
	Director.set_format("letter")
	var store := Things.new()
	var card := NoteCards.make("camera", {"things": store}) as FacetCard
	add_child(card)
	var own := CameraFollow.settings(Format.follow_of("letter"), {})
	var settle := float(own["settle"])
	var dial := func(key: String) -> HSlider:
		return (card._form._row_of[key] as Node).find_children("*", "HSlider", true, false)[0]

	# a row the show makes
	_ok(not is_equal_approx(settle, float(CameraFollow.FIELDS["settle"]["default"]))
		and is_equal_approx(float(Director.made_of("camera", "settle")), settle)
		and is_equal_approx(float(card._form.value("settle")), settle)
		and is_equal_approx((dial.call("settle") as HSlider).value, settle) and card.capture().is_empty()
		and ((card._form._row_of["settle"] as Node).get_child(2) as Control).modulate.a == 0.0,
		"a follow row unset stands at the Letter's own %.2f, the store keeping nothing (%s, %s)"
			% [settle, card._form.value("settle"), card.capture()])
	_ok(Director.made_of("camera", "severity") == null and is_equal_approx(float(card._form.value("severity")), 1.0),
		"control: Severity, made by the facet alone, stands at its 1 (%s)" % [card._form.value("severity")])
	var at := float(CameraFollow.FIELDS["settle"]["default"])
	store.set_value(Things.NOTE, "camera", "settle", at)
	_ok(_same(card.capture(), {"settle": at}) and is_equal_approx(float(Director.camera_follow.get("settle", 0.0)), at),
		"a follow value set at its row's own default is kept and played (%s, %s)" % [card.capture(), Director.camera_follow])
	store.set_value(Things.NOTE, "camera", "settle", null)
	_ok(card.capture().is_empty() and not Director.camera_follow.has("settle"),
		"control: unset, it leaves the block and the Director's follow (%s)" % [Director.camera_follow])
	var before := float(card._form.value("ease_in"))
	Director.set_format("dispatch")
	var dispatch := CameraFollow.settings(Format.follow_of("dispatch"), {})
	_ok(is_equal_approx(float(card._form.value("ease_in")), float(dispatch["ease_in"]))
		and is_equal_approx((dial.call("ease_in") as HSlider).value, float(dispatch["ease_in"]))
		and not is_equal_approx(before, float(dispatch["ease_in"])),
		"the format changed, a row stands at the new one's own (%.2f, before %.2f)" % [card._form.value("ease_in"), before])

	# the panel
	var list := card._panel as CameraList
	_ok(list != null and list.get_index() > card._form.get_index(), "the card holds its list of cameras below its rows")
	var block := {"severity": 1.4, "settle": 2.5, "cameras": [{"sort": "behind", "height": 120.0}]}
	card.apply(block)
	_ok(is_equal_approx(float(Cameras.entry_of(Director.cameras, "behind").get("height", 0.0)), 120.0)
		and is_equal_approx(Director.camera, 1.4), "a block applied hands the Director its cameras (%s)" % [Director.cameras])
	var back := card.capture()
	_ok(_same(back, {"severity": 1.4, "settle": 2.5, "cameras": back.get("cameras")})
		and str(back.get("cameras")) == str(Director.cameras), "captured, the cameras come back beside the facet (%s)" % [back])
	card.apply({})
	_ok(Director.cameras.is_empty() and card.capture().is_empty(),
		"control: a block without cameras clears them and captures none (%s)" % [card.capture()])
	var ends := NoteCards.make("bookends", {"things": store}) as FacetCard
	_ok(ends._panel == null, "control: a card declaring no panel has none")
	_ok(Facets.PANELS.keys().all(func(k: String) -> bool:
		return (load(String(Facets.PANELS[k])) as GDScript).get_script_constant_map().get("KEY") == k),
		"each panel is named by the key of the block it keeps")

	# an old block, at its defaults
	card.apply({"severity": 1.0, "settle": 1.7})
	_ok(_same(card.capture(), {"settle": 1.7}), "an old block at its defaults writes Severity 1 left out (%s)" % [card.capture()])
	card.apply({})

	# standing away
	var box := Card.new("camera", "Camera", &"camera")
	var other := Card.new("bookends", "Intro & outro", &"paper")
	add_child(box)
	add_child(other)
	card.reparent(box.body)
	other.body.add_child(ends)
	Director.set_format("full")
	_ok(not box.visible and other.visible, "a card with nothing to show stands away (control: the Intro & outro stands)")
	Director.set_format("dispatch")
	_ok(box.visible, "a format with a camera to steer stands it again")
	box.queue_free()
	other.queue_free()


## What of [param props] (a look facet's properties) is not the registries' own, "" where all is: the filters in pipeline order,
## each off at 0 with its row's type, label and blurb; the tonemapper, whose default is the registry's; each
## tonemapper's adjustments, every field its row's, shown while it is chosen; the subtitles.
func _not_registries(props: Dictionary) -> String:
	var keys: Array = Filters.REGISTRY.keys() + ["tonemap"]
	for tm: String in Tonemaps.REGISTRY:
		keys += Tonemaps.ADJUSTMENTS.keys().map(func(a: String) -> String: return "%s_%s" % [tm, a])
	keys.append("subtitles")
	keys.append("voices")
	if props.keys() != keys:
		return "properties %s" % [props.keys()]
	for k: String in Filters.REGISTRY:
		var row: Dictionary = props[k]
		var reg: Dictionary = Filters.REGISTRY[k]
		if row.get("type") != reg["type"] or row.has("unset") or row.get("label") != reg["label"] \
				or row.get("default") != 0.0 or not String(row.get("blurb", "")).begins_with(String(reg["blurb"])):
			return "%s is %s" % [k, row]
	for tm: String in Tonemaps.REGISTRY:
		for a: String in Tonemaps.ADJUSTMENTS:
			var row: Dictionary = props["%s_%s" % [tm, a]]
			var reg: Dictionary = Tonemaps.ADJUSTMENTS[a]
			if row.get("type") != "number" or row.get("when") != "tonemap=" + tm \
					or not reg.keys().all(func(f: String) -> bool: return row.get(f) == reg[f]):
				return "%s_%s is %s" % [tm, a, row]
	if (props["tonemap"] as Dictionary).get("default") != Tonemaps.DEFAULT:
		return "the tonemapper starts at %s" % (props["tonemap"] as Dictionary).get("default")
	return ""


## The properties the look facet as declared ([param declared]) writes itself that are a registry's: a filter or an adjustment.
func _copies(declared: Dictionary) -> Array:
	return (declared.get("properties", {}) as Dictionary).keys().filter(func(k: String) -> bool:
		return Filters.REGISTRY.has(k) or Tonemaps.ADJUSTMENTS.has(k.get_slice("_", 1)))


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
