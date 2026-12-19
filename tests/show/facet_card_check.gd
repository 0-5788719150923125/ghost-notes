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
## The Look is a list ([FacetList], tests/show/facet_list_check.gd).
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

	_camera()
	Director.reset_show()
	_finish()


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
