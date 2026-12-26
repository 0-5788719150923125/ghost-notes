extends "res://tests/probe_case.gd"

## facet_list_check - the Look card, a list of what is put on the picture ([FacetList], `data/cards/look.json`), over a store and
## a workspace with two episodes of the test's own. It holds:
##
## - its facet is the registries' own, named by where they are kept and never copied (control: the facet with its filters' source
##   naming the adjustments is caught, as is a filter written in it), and every property is one option's;
## - a note starts with no look on it; one added is on at its dial's landing, an agent's listed as it is set (control: before,
##   nothing is listed), and its × turns it off;
## - an option that sets nothing (a tonemapper at Filmic, a dial taken to 0) stays listed, kept by name in the block, and read
##   back so (control: one taken off is not);
## - a tonemapper's dials show while it is chosen, an old nested block is read as it is written now, and the first block is played
##   whole, so what another note left on goes off;
## - with no episode open there is one list, the shared, edited there. With one open the shared are only shown (control: an
##   override is edited), and one added or overridden is the episode's: it stands whole in place of the shared one, at 0 turning
##   it off, and never changes it; another episode has the shared one (the control). It is in the episode's folder and not in the
##   note's block, and is not carried to an episode begun from it (control: another row is); taken off, the shared one is back;
## - used on every episode, an override takes the shared one's place, or takes it off where it sets nothing, the show playing it
##   all the while;
## - A DRAG of a shared entry onto the overrides overrides it and opens nothing; a click opens it, and a drag let go on its own
##   list does nothing (the controls).
##
##   tests/run_boot_probe.sh tests/show/facet_list_check.gd 60
##
## With GHOST_PROBE_GPU=1 and `-- --shot=PATH` after it, the card is drawn to a picture.

const ROOT := "user://facet_list_check"
const LIST := preload("res://src/show/facet_list.gd")
const G := LIST.SHARED
const L := LIST.OWN


## The Camera card holds a list too, its profiles ([CameraProfile]): kept in the card's own block, shared, or the open episode's
## alone, and read back (control: a note that says nothing of one has none, whatever the last had).
func _in_a_card() -> void:
	Director.reset_show()
	var space := Workspace.new()
	var card := NoteCards.make("camera", {"things": Things.new(), "workspace": space}) as FacetCard
	add_child(card)
	card.apply({})
	space.up(1)
	var list := card.find_children("*", "FacetList", true, false)
	_ok(list.size() == 1 and (list[0] as FacetList).facet == "profile", "the Camera card lists its profiles")
	if list.is_empty():
		return
	var profiles := list[0] as FacetList
	profiles.add("tilt")
	_ok(is_equal_approx(float(Director.camera_profile["tilt_shift"]), 0.7) and CameraProfile.on(), "one added is played")
	_ok(not card.capture().has("profile"), "an override is not in the card's block (%s)" % card.capture())
	profiles.add("macro")
	profiles.share("macro")
	_ok(_same(card.capture().get("profile", {}), {"macro": 0.6}), "one used on every episode is (%s)" % card.capture())
	space.up(2)
	_ok(float(Director.camera_profile["tilt_shift"]) == 0.0 and is_equal_approx(float(Director.camera_profile["macro"]), 0.6),
		"another episode has the note's alone (%s)" % Director.camera_profile)
	space.up(1)
	_ok(is_equal_approx(float(Director.camera_profile["tilt_shift"]), 0.7), "and back, its own")
	var block := card.capture()
	card.queue_free()
	var again := NoteCards.make("camera", {"things": Things.new(), "workspace": Workspace.new()}) as FacetCard
	add_child(again)
	again.apply(block)
	_ok(is_equal_approx(float(Director.camera_profile["macro"]), 0.6) and _same(again.capture(), block),
		"read back it is as it was")
	again.apply({})
	_ok(not CameraProfile.on(), "CONTROL: a note that says nothing of one has none")
	again.queue_free()


## An episode up, as a table's card says it: its folder and its number.
class Feed extends EpisodeFeed:
	var dir := ""
	var number := 0

	func folder() -> String:
		return dir

	func seed() -> int:
		return number


## The reading's panel as the card asks it.
class Workspace extends RefCounted:
	signal episode_changed
	var feed := Feed.new()

	func episode_feed() -> EpisodeFeed:
		return feed

	func touch() -> void:
		pass

	func up(n: int) -> void:
		feed.number = n
		feed.dir = ROOT.path_join(str(n)) if n > 0 else ""
		episode_changed.emit()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().root.size = Vector2i(900, 900)
	Files.remove_tree(ROOT)
	for n: int in [1, 2]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT.path_join(str(n))))
	EpisodeOwn.allow_writes_for_test(ROOT)
	Director.reset_show()
	_facet()
	_one_list()
	await _scopes()
	_in_a_card()
	EpisodeOwn.allow_writes_for_test("")
	Files.remove_tree(ROOT)
	Director.reset_show()
	print("facet_list_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _card(store: Things, workspace: Object = null) -> FacetList:
	var card := NoteCards.make("look", {"things": store, "workspace": workspace}) as FacetList
	var holder := Card.new("look", "Look", &"look")
	holder.custom_minimum_size.x = 420
	holder.position = Vector2(40, 40)
	add_child(holder)
	holder.body.add_child(card)
	return card


func _listed(card: FacetList, scope: String) -> Array:
	return card._options.filter(func(o: FacetList.Option) -> bool: return card.entry_of(scope, o.key) != null).map(
		func(o: FacetList.Option) -> String: return o.key)


func _facet() -> void:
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


func _one_list() -> void:
	var store := Things.new()
	var card := _card(store)
	card.apply({})
	var held: Array[String] = []
	for o in card._options:
		held.append_array(o.of)
	var props := Facets.properties("look").keys()
	held.sort()
	props.sort()
	_ok(NoteCards.key_of(card) == "look" and held == props, "every property of the facet is one option's (%d)" % held.size())
	_ok(_listed(card, G).is_empty() and card.capture().is_empty(), "a note starts with no look on it")
	_ok(not (card._sections[L] as Control).visible and not ((card._sections[G] as LIST.Section)._title).visible,
		"with no episode open there is one list")
	card.add("noir")
	var start := float(Filters.REGISTRY["noir"]["default"])
	_ok(_listed(card, G) == ["noir"] and is_equal_approx(Director.filter_amount("noir"), start)
		and card.entry_of(G, "noir").line_label.text == "%d%%" % roundi(start * 100.0),
		"one added is on where its dial lands (%.2f, %s)"
			% [Director.filter_amount("noir"), card.entry_of(G, "noir").line_label.text])
	store.set_value(Things.NOTE, "look", "vignette", -0.4)
	_ok(_listed(card, G) == ["vignette", "noir"] or _listed(card, G) == ["noir", "vignette"],
		"one set in the store by an agent is listed (%s)" % [_listed(card, G)])
	_ok(FacetCard.shown_in({"look": card})[0]["facets"] == {"look": {}}, "an agent may set the look")
	store.set_value(Things.NOTE, "look", "vignette", null)
	card.form_of(G, "noir").edit("noir", 0.0)
	_ok(_listed(card, G) == ["noir"] and card.capture() == {"listed": ["noir"]} and Director.filter_amount("noir") == 0.0,
		"a dial taken to 0 stays listed, by name (%s)" % [card.capture()])
	card.form_of(G, "noir").edit("noir", 0.55)
	_ok(not card.capture().has("listed") and is_equal_approx(float(card.capture()["noir"]), 0.55),
		"control: one that is set is kept by its value alone (%s)" % [card.capture()])
	card.remove(G, "noir")
	_ok(_listed(card, G).is_empty() and card.capture().is_empty() and Director.filter_amount("noir") == 0.0,
		"taken off, it is off and nothing is kept of it")

	card.add("tonemap")
	var form := card.form_of(G, "tonemap")
	var shown := func(p: String) -> bool: return (form._row_of[p] as Control).visible
	_ok(shown.call("filmic_exposure") and not shown.call("agx_exposure"), "control: at Filmic its own dials show")
	form.edit("tonemap", "agx")
	_ok(shown.call("agx_exposure") and not shown.call("filmic_exposure"), "a tonemapper chosen shows its own dials alone")
	card.remove(G, "tonemap")

	var old: Dictionary = (MiniYaml.parse("look: {filters: {slip: 0.0, noir: 0.35}, subtitles: karaoke, tonemap: agx, "
		+ "tonemap_adjust: {agx: {exposure: 0.25}}, listed: [bloom, nothing_so_named]}").get("data", {}) as Dictionary)["look"]
	Director.set_filter("fisheye", 0.3)
	card._played = false
	card.apply(old)
	_ok(_same(card.capture(), {"noir": 0.35, "tonemap": "agx", "agx_exposure": 0.25, "listed": ["bloom"]}),
		"an old block is read as it is written now, what it lists by name with it (%s)" % [card.capture()])
	_ok(is_equal_approx(Director.filter_amount("noir"), 0.35) and Director.tonemap == "agx"
		and is_equal_approx(float(Director.tonemap_adjustments()["exposure"]), 0.25), "and the show plays it")
	_ok(Director.filter_amount("fisheye") == 0.0, "the first block is played whole: what another note left on goes off")
	Card.holding(card).free()


func _scopes() -> void:
	var store := Things.new()
	var space := Workspace.new()
	var card := _card(store, space)
	card.apply({"noir": 0.3})
	space.up(1)
	_ok((card._sections[L] as Control).visible and _listed(card, L).is_empty(), "with an episode open there are two lists")
	card.add("noir")
	_ok(_listed(card, L) == ["noir"] and is_equal_approx(Director.filter_amount("noir"), 0.3),
		"one on every episode already is added to this one, as it stands")
	card.add("noir")
	_ok(_listed(card, L) == ["noir"] and _listed(card, G) == ["noir"], "and on both lists there is nothing to add")
	card.form_of(L, "noir").edit("noir", 0.0)
	_ok(Director.filter_amount("noir") == 0.0 and card.capture() == {"noir": 0.3},
		"at 0 here it is off, and the note keeps its own (%s)" % [card.capture()])
	_ok(card.entry_of(G, "noir").line_label.text.contains("overridden"), "the shared one says it stands aside (%s)"
		% card.entry_of(G, "noir").line_label.text)
	space.up(2)
	_ok(_listed(card, L).is_empty() and is_equal_approx(Director.filter_amount("noir"), 0.3),
		"control: another episode has the shared one")
	space.up(1)
	_ok(_listed(card, L) == ["noir"] and Director.filter_amount("noir") == 0.0, "and back on the first, its own")
	var own := EpisodeOwn.read(space.feed.dir)
	own["rows"]["part.field"] = 1
	_ok(EpisodeOwn.carry(own, "1")["rows"] == {"part.field": 1},
		"an episode begun from it has none of its looks (control: it has another row)")

	_ok(card.form_of(G, "noir").read_only and not card.form_of(L, "noir").read_only,
		"a shared one is only shown while an episode is open (control: its own is not)")
	card.remove(L, "noir")
	_ok(is_equal_approx(Director.filter_amount("noir"), 0.3) and _listed(card, G) == ["noir"],
		"its override off, the shared one is back")
	card.add("vignette")
	_ok(_listed(card, L) == ["vignette"] and card.capture() == {"noir": 0.3}, "one no episode has is added to this one alone (%s)"
		% [card.capture()])
	card.remove(L, "vignette")

	card.override("noir")
	card.form_of(L, "noir").edit("noir", 0.7)
	var heard: Array[float] = []
	var hear := func() -> void: heard.append(Director.filter_amount("noir"))
	Director.filters_changed.connect(hear)
	card.share("noir")
	Director.filters_changed.disconnect(hear)
	_ok(_listed(card, L).is_empty() and card.capture() == {"noir": 0.7} and heard.is_empty(),
		"used on every episode it takes the shared one's place, the show at the same look throughout (%s, %s)"
			% [card.capture(), heard])
	_ok(not (EpisodeOwn.read(space.feed.dir).get("rows", {}) as Dictionary).has("look.local"), "and the episode keeps none of it")
	card.override("noir")
	card.form_of(L, "noir").edit("noir", 0.0)
	card.share("noir")
	_ok(_listed(card, G).is_empty() and _listed(card, L).is_empty() and card.capture().is_empty(),
		"one that turns it off, used on every episode, takes it off them all (%s)" % [card.capture()])
	space.up(0)
	card.add("noir")
	card.form_of(G, "noir").edit("noir", 0.7)
	_ok(card.capture() == {"noir": 0.7}, "control: with no episode open the shared one is edited (%s)" % [card.capture()])
	space.up(1)

	# by hand
	card.entry_of(G, "noir").open = false
	await _frames()
	var head := card.entry_of(G, "noir")._head
	await _drag(_mid(head), _mid(head) + Vector2(30, 4))
	_ok(_listed(card, G) == ["noir"] and not card.entry_of(G, "noir").open, "control: let go on its own list, it stays, unopened")
	_press(_mid(head), true)
	_press(_mid(head), false)
	await _frames()
	_ok(card.entry_of(G, "noir").open, "control: a click opens it")
	_press(_mid(head), true)
	_press(_mid(head), false)
	await _frames()
	_ok(not card.entry_of(G, "noir").open, "and another closes it")
	var over := (card._sections[L] as LIST.Section)._over
	var seen := [over.visible]
	await _drag(_mid(head), _mid(card._sections[L] as Control), func() -> void: seen.append(over.visible))
	_ok(_listed(card, G) == ["noir"] and _listed(card, L) == ["noir"] and card.capture() == {"noir": 0.7}
		and is_equal_approx(Director.filter_amount("noir"), 0.7),
			"dragged to the overrides it is overridden, the shared one as it was (%s)"
			% [_listed(card, L)])
	_ok(seen == [false, true] and not over.visible, "the list it may be dropped on shows so while it is dragged (%s)" % [seen])
	card.add("bloom")
	card.add("tonemap")
	card.share("bloom")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			card._open["shared/bloom"] = true
			card.entry_of(G, "bloom").open = true
			await _frames()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--shot="))
	Card.holding(card).free()


func _frames() -> void:
	for i in 4:
		await get_tree().process_frame


func _mid(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _press(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0 as MouseButtonMask
	e.pressed = down
	e.position = at
	e.global_position = at
	get_viewport().push_input(e, true)


## The pointer pressed at [param from], moved to [param to] and let go there, [param half] called before it is.
func _drag(from: Vector2, to: Vector2, half := Callable()) -> void:
	_press(from, true)
	var was := from
	for i in 8:
		var e := InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		e.position = from.lerp(to, (i + 1) / 8.0) if i < 7 else to
		if i == 0 and from.distance_to(to) > 24.0:
			e.position = from + from.direction_to(to) * 16.0
		e.global_position = e.position
		e.relative = e.position - was
		was = e.position
		get_viewport().push_input(e, true)
		await get_tree().process_frame
	if half.is_valid():
		half.call()
	_press(to, false)
	await _frames()


## What of [param props] (a look facet's properties) is not the registries' own, "" where all is: the filters in pipeline order,
## each off at 0 with its row's type, label and blurb; what a 3D world is drawn in, as made; the tonemapper, whose default is the
## registry's; each tonemapper's adjustments, every field its row's, shown while it is chosen; the subtitles.
func _not_registries(props: Dictionary) -> String:
	var keys: Array = WorldLook.MADE.keys() + Filters.REGISTRY.keys() + ["tonemap"]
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
	for k: String in WorldLook.MADE:
		if (props[k] as Dictionary).get("default") != WorldLook.MADE[k]:
			return "a world is made with %s at %s, the card has %s" % [k, WorldLook.MADE[k], props[k]]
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
