extends VBoxContainer
class_name TopRows

## TopRows - what a note sets of a dressed top ([TopPart], [DressedTop]) and what is on it: which it is by number (0: its format's
## own, [member own_seed]), what is written on what it has to write on, and - ticked on the Props card ([TopProps]) - what is on
## it and which kept props play its things. They are the note's rows of it (the part [constant PART]) on the Format card's generic
## rows ([PartRows]): this reads and sets them there, and draws nothing of its own. Until what is on it is chosen it is what the
## number drew, and the first change of anything on it keeps it ([method _hold]). Built with no generic rows (a test), it keeps
## rows of its own under it.
##
## The part `top` brings it as its format's card ([constant FormatPart.PARTS]); a format whose card sets more than its top
## ([WrittenRows], [EpisodeTopRows]) holds one ([method on_card]).
##
## HOW EACH THING IS TURNED, PLACED AND SIZED IS THE THING'S OWN, its `placed` facet in the store its owner hands it ([member
## things]: the note's, or at a table show the episode's, [method PartRows.things_for]): one entry a thing beside its light, gone
## as the thing is taken off, and laid as the show's `turns`, `places` and `sizes` by name ([constant Things.MAPS]). An older
## note's rows hand theirs to it as it opens ([method apply]).
##
## Its owner hands what draws the top [method picks], touches the note on [signal changed] and dresses a playing one again on
## [signal redress].
##
## WHAT IS ON IT IS WHAT THE SCENE BUILDS ([method standing]): the look drawn as the scene draws it - its number, what its
## definition tells it ([member told]) - and, once the set has stood, what it stood ([method DressedTop.stood_of]).
##
## Test: tests/world/top_rows_check.gd (a kitchen counter), tests/legacy/bespoke/desk_props_check.gd, desk_placed_check.gd.

## What its code holds beside its number ([method code]): everything the Props card sets, each a row of the part
## `desk_look`.
const CODE_KEYS := ["things", "makes", "turns", "places", "sizes", "top"]
## The facet each thing's turn, place and size is ([Things]), and the block a show reads them in by name ([constant Things.MAPS]:
## `turns`, `places` and `sizes`).
const PLACED := "placed"
const PLACED_IN := "parts/desk_look"
## The words any top's code writes as a byte ([BlockCode]), its set's own after them (its `words`, [method code_words]): THEY ONLY
## GROW - append to the set's, never reorder or remove one, nor add one here.
const CODE_WORDS := ["seed", "things", "makes", "turns", "places", "sizes", "top", "kept", "v"]
## The most a rolled number is.
const ROLL_MOST := 99999
## The part whose rows these are (data/parts/desk_look.json).
const PART := "desk_look"
## A row was changed by hand: the note is touched.
signal changed
## How it looks has changed: a playing one is dressed again.
signal redress

## Its format, by key in [member Format.REGISTRY]; the set whose top it is (data/sets/, [member TopPart.FIELDS] `top`); and the
## role a kept prop plays the top itself by, which is its name among the makes ("": it is always drawn).
var key := ""
var top := ""
var role := ""

## Its number when the rows give none (0): the note's own, or at a table show the episode's up now.
var own_seed: Callable
## The note's Environment block (`() -> Variant`), its owner's to hand: its light is the top's mood, which sets what candles
## burn on it ([method DressedTop.picks_of]); none, the number draws the mood.
var environment := Callable()
## Where the shows stand whose things its Choose… offers as seen ([member LibraryProps.seen_root]): its owner's to hand.
var seen_root := ""
## What the format's definition tells its top ([method DressedTop.told_by], its set's `generated`): its owner's to hand, so it is
## drawn as the scene draws it.
var told := {}
## The store each thing's turn, place and size is kept in ([constant PLACED]): its owner's to hand (none: a plain one of its own).
var things: Things = null
var _parts: PartRows             # the Format card's generic rows its own are on (built alone: its own)
var _props: TopProps = null      # what is on it, as the Props card shows it ([method props])
var _drawn_key := ""             # the number and mood [member _drawn_kinds] was drawn for
var _drawn_kinds: Array = []
var _applying := false           # a code is being read in: the number it sets holds nothing of the top before


## The rows of format [param format]'s top, whose number 0 is [param own] (a Callable returning its number), kept on [param parts]
## (the generic rows; null: rows of its own), each thing's turn, place and size in the store they keep it in ([method
## PartRows.things_for]).
func _init(format: String, own := Callable(), parts: PartRows = null) -> void:
	key = format
	top = String(Format.part_settings(format, "top")["top"])
	role = String(DressedTop.row(top)["role"])
	own_seed = own if own.is_valid() else func() -> int: return 1
	_parts = PartRows.or_own(parts, format, self)
	things = _parts.things_for(PLACED)
	_parts.value_changed.connect(func(part: String, field: String, was: Variant) -> void:
		if part != PART:
			return
		# (the first change of anything on it keeps what the number before it drew: the number moves it, never chooses it)
		if field in ["seed", "card_text"] and not _applying and not (_get_knob("things") is Array):
			var before := int(was) if field == "seed" and was != null and int(was) > 0 else (top_seed() if field != "seed"
				else maxi(1, int(own_seed.call())))
			_parts.put(PART, "things", _drawn(before))
		changed.emit()
		redress.emit())


## The card of a format whose top is all its card sets ([method on_card]).
static func for_note(ctx: Dictionary) -> TopRows:
	return on_card(ctx)


## The rows of a format's top on its card, built from [param ctx] (as [FormatCard] hands it), number 0 [param own] (none: as the
## top part numbers it, by the note's title): drawn as the format's definition tells it in the note's Environment light, its own
## light set out as the Environment's entries, what is on it on the Props card ([TopProps]), a change touching the note - where
## the workspace is a reading's ([ReadingPanel]). The panel is asked by name, so a test compiles the rows before the app's
## autoloads stand.
static func on_card(ctx: Dictionary, own := Callable()) -> TopRows:
	var panel: Object = ctx.get("workspace")
	var card := TopRows.new(String(ctx["format"]), own, ctx.get("parts_rows") as PartRows)
	card.seen_root = Episode.root
	card.told = DressedTop.told_for(card.key)
	if panel == null or not panel.has_method(&"block_now"):
		return card
	if not own.is_valid():
		card.own_seed = func() -> int:
			return TopDress.number({}, _title_of(panel.call(&"doc_source")) if is_instance_valid(panel) else "",
				TopDress.salt_of(card.key))
	card.environment = func() -> Variant: return panel.call(&"block_now", "environment") if is_instance_valid(panel) else {}
	panel.set(&"own_lights", card.lights_of)
	(panel.get(&"prop_sections") as Array).append(card.props())
	card.changed.connect(func() -> void:
		if is_instance_valid(panel):
			panel.call(&"touch"))
	return card


## The title of the note [param doc] holds ([DocSource], asked by name as the panel is), "" for none.
static func _title_of(doc: Object) -> String:
	if doc == null:
		return ""
	var title := String(doc.call(&"field", "title"))
	return title if not title.is_empty() else FrontMatter.field_of(String(doc.call(&"shown")), "title")


## What may stand on it.
func stock() -> SetStock:
	return DressedTop.stock(top)


## The words its code writes as a byte: every top's, then its set's.
func code_words() -> Array:
	return CODE_WORDS + (DressedTop.row(top)["words"] as Array)


func _get_knob(k: String) -> Variant:
	return _parts.value(PART, k)


func _put_knob(k: String, v: Variant) -> void:
	_parts.put(PART, k, v)


# --- the block ---------------------------------------------------------------------------------

## What it keeps in the Format card's block: nothing - the generic rows keep it (built alone, its own rows').
func capture() -> Dictionary:
	return _parts.capture() if _parts.get_parent() == self else {}


## ...and back (built alone, taken by its own rows, [method PartRows.apply]): each thing's turn, place and size an older note kept
## on the rows handed to the store ([method _hand_places]).
func apply(cfg: Dictionary) -> void:
	if _parts.get_parent() == self:
		_parts.apply(cfg)
	_hand_places()


## Its number set to [param n] (0: the owner's own) as a hand would, what is on it kept as the number before drew it.
func set_seed(n: int) -> void:
	_parts.put(PART, "seed", n)


## Its number: the rows', or the owner's own ([member own_seed]).
func top_seed() -> int:
	var n := int(_get_knob("seed")) if _get_knob("seed") != null else 0
	return n if n > 0 else maxi(1, int(own_seed.call()))


## What is on it ([member SetStock.things] keys, in its order, a thing it does not know left out): what was ticked, or
## what the number drew.
func things_on() -> Array:
	var v: Variant = _get_knob("things")
	if v is Array:
		return _ordered(v)
	return _drawn(top_seed())


## What number [param n] draws on it as the top itself draws it: in the Environment's light, whose mood sets the
## candles. Worked out once for each number and mood.
func _drawn(n: int) -> Array:
	var picks := DressedTop.picks_of(top, {}, environment.call() if environment.is_valid() else {}, n, told)
	var key := "%d|%s|%s" % [n, String(picks.get("mood", "")), str(told)]
	if key != _drawn_key:
		_drawn_key = key
		_drawn_kinds = DressedTop.kinds(DressedTop.of(top, n, picks, told))
	return _drawn_kinds.duplicate()


## What the scene builds on it, by [member SetStock.things] key in its order, the mat among them where one lies: the
## look drawn from the rows as the scene draws it ([method DressedTop.picks_of] in the Environment's light, [member told]), and
## once its set has stood, what stood ([method DressedTop.stood_of]). Drawn again only when the rows or the light change.
func standing() -> Array:
	var rows := {"makes": kept_makes(), "card_text": card_text(), "top": own_spec(), "places": thing_places(),
		"sizes": thing_sizes()}
	if _get_knob("things") is Array:
		rows["things"] = _get_knob("things")
	var p := DressedTop.picks_of(top, rows, environment.call() if environment.is_valid() else {}, top_seed(), told)
	var key := str([top_seed(), p, told])
	if key != _on_key:
		# (a kept prop refined, or another of its versions used, with nothing else changed: a playing one is dressed again)
		var as_kept: Dictionary = p.get("kept_as", {})
		if not _on_key.is_empty() and as_kept != _on_kept and as_kept.keys() == _on_kept.keys():
			redress.emit.call_deferred()
		_on_kept = as_kept
		_on_key = key
		_on_look = DressedTop.of(top, top_seed(), p, told)
		_on_stood = DressedTop.stood_key(_on_look, top_seed())
	return DressedTop.stood_of(_on_look, top_seed(), _on_stood)


var _on_key := ""
var _on_look := {}
var _on_kept := {}
var _on_stood := ""              # the look's key for what its set stood ([method DressedTop.stood_key]), worked out with the look


## Its own light set out as the Environment's entries ([method DressedTop.lights_of]) for block [param block]: what the
## Environment card lists for a top whose light is the scene's own.
func lights_of(block: Variant) -> Dictionary:
	return DressedTop.lights_of(top, block, top_seed())


## What is written on the index cards, "" for nothing.
func card_text() -> String:
	var v: Variant = _get_knob("card_text")
	return String(v) if v != null else ""


## The props kept in the library that play its things, `{kind: {kept: name, v}}` ([method set_make], [method
## PropMakes.chosen]).
func kept_makes() -> Dictionary:
	var v: Variant = _get_knob("makes")
	return (v as Dictionary).duplicate(true) if v is Dictionary else {}


## What a document hands the top: its number (`desk`), what is on it and what plays it, and the cards' words ([method
## DressedTop.picks_of]).
func picks() -> Dictionary:
	var out := {top: top_seed(), "things": things_on(), "card_text": card_text(), "makes": kept_makes()}
	if not own_spec().is_empty():
		out["top"] = own_spec()
	if not thing_turns().is_empty():
		out["turns"] = thing_turns()
	if not thing_places().is_empty():
		out["places"] = thing_places()
	if not thing_sizes().is_empty():
		out["sizes"] = thing_sizes()
	return out


## What the note set of the top itself ([method DressedTop.top_rows]): `{field: value}`, with its `seed` where it was rolled; {}
## its own.
func own_spec() -> Dictionary:
	var v: Variant = _get_knob("top")
	return (v as Dictionary).duplicate(true) if v is Dictionary else {}


## How each thing on it is turned where the note set it, `{kind: degrees}` (its `placed` facet's `turn`, the part
## `desk_look`'s `turns`).
func thing_turns() -> Dictionary:
	return _store().by_name(PLACED, "turn")


## Thing [param kind] turned [param degrees] about the upright (null: as its number lays it).
func set_turn(kind: String, degrees: Variant) -> void:
	_place([[kind, "turn", null if degrees == null else _kept_as(fposmod(float(degrees), 360.0), 2)]])


## Where each thing on it lies where the note set it (`at`, the part `desk_look`'s `places`): `{kind: [x, z]}`, or `[x, z,
## x0, z0]` with where it was held before a hand moved it (an axis is the hand's where it differs) - and how large, `{kind:
## times}` (`size`, `sizes`).
func thing_places() -> Dictionary:
	return _store().by_name(PLACED, "at").duplicate(true)


func thing_sizes() -> Dictionary:
	return _store().by_name(PLACED, "size")


## Where each thing's turn, place and size is kept: [member things], a plain store of its own where none was handed.
func _store() -> Things:
	if things == null:
		things = Things.new()
	return things


## Each `[kind, property, value]` of [param sets] set on the thing's `placed` facet (a value null: as the top lays it), then
## told to its owner, which touches the note and dresses a playing one again.
func _place(sets: Array) -> void:
	if sets.is_empty():
		return
	for e: Variant in sets:
		_store().set_value(String(e[0]), PLACED, String(e[1]), e[2])
	changed.emit()
	redress.emit()


## What an older note kept of its things' turns, places and sizes on the rows (`turns`, `places`, `sizes`) handed to the store,
## each to a thing that sets none of its own and - where what is on it is held - is on it; the rows keep none of them after
## ([method PartRows.let_go]).
func _hand_places() -> void:
	var maps := {}
	for k: String in Things.MAPS[PLACED_IN]:
		maps[k] = _parts.value(PART, k)
		_parts.let_go(PART, k)
	_store().take_maps(PLACED_IN, _on_top_only(maps))


## [param maps] (`{map: {kind: value}}`) with only the things on it, where what is on it is held; as they are where not.
func _on_top_only(maps: Dictionary) -> Dictionary:
	var on: Variant = _get_knob("things")
	if not (on is Array):
		return maps
	var out := {}
	for k: Variant in maps:
		if not (maps[k] is Dictionary):
			continue
		var kept := {}
		for kind: Variant in maps[k]:
			if (on as Array).has(String(kind)):
				kept[kind] = maps[k][kind]
		out[k] = kept
	return out


## Thing [param kind] set down with its middle at [param at] (meters from the pad's middle; null: where its packer
## lays it, round the rest), both ways by hand ([method set_thing_axis]).
func set_thing_place(kind: String, at: Variant) -> void:
	if at is Vector2:
		set_thing_axis(kind, 0, (at as Vector2).x)
		set_thing_axis(kind, 1, (at as Vector2).y)
		return
	_place([[kind, "at", null]])


## Thing [param kind] set [param value] meters from the pad's middle across ([param axis] 0) or in depth (1), held to where
## things may lie ([method DressedTop.reach_in]) and standing there whatever is beside or under it; null: that way back where it
## was held, the other way kept. THE FIRST THING PLACED BY HAND HOLDS EVERY THING WHERE IT STANDS, turned as it is ([method
## DressedTop.placed_of]): the packer lays a top out as one, so a thing moved would move the rest; held, only what the hand
## moves moves ([method roll] lays out again what no hand moved).
func set_thing_axis(kind: String, axis: int, value: Variant) -> void:
	var p := thing_places()
	var by_hand := value is float or value is int
	if not by_hand and not p.has(kind):
		return
	var t := thing_turns()
	var sets: Array = []
	standing()
	var stood := DressedTop.placed_of(_on_look, top_seed(), _on_stood)
	for k: Variant in stood:
		var row := stock().row_of(String(k))
		if row.is_empty() or bool(row.get("aims", false)) or bool(row.get("layer", false)):
			continue
		var s: Vector3 = stood[k]
		if not t.has(k):
			sets.append([k, "turn", _kept_as(fposmod(rad_to_deg(s.z), 360.0), 2)])
		if not p.has(k):
			p[k] = [_kept_as(s.x, 4), _kept_as(s.y, 4), _kept_as(s.x, 4), _kept_as(s.y, 4)]
			if k != kind:
				sets.append([k, "at", p[k]])
	var reach := DressedTop.reach_in(_on_look)
	var e: Array = (p[kind] as Array).duplicate() if p.get(kind) is Array and (p[kind] as Array).size() >= 2 else []
	if e.is_empty():
		# (a thing the set has not stood: held at the middle of where things may lie)
		var mid := reach.get_center()
		e = [_kept_as(mid.x, 4), _kept_as(mid.y, 4), _kept_as(mid.x, 4), _kept_as(mid.y, 4)]
	if e.size() < 4:
		# (a place with nothing said of where it was held: where the top lays the thing left to it)
		var own: Variant = _laid_free(kind) if not by_hand else null
		if not by_hand and own == null:
			set_thing_place(kind, null)
			return
		e = [e[0], e[1], own.x, own.y] if own is Vector2 else [e[0], e[1], e[0], e[1]]
	var lo := reach.position.x if axis == 0 else reach.position.y
	var hi := reach.end.x if axis == 0 else reach.end.y
	e[axis] = _kept_as(clampf(float(value), lo, hi), 4) if by_hand else e[axis + 2]
	_place(sets + [[kind, "at", e]])


## Which ways thing [param kind] lies by hand (x: across, y: depth; 1 where it does): a place that says where it was held is
## the hand's where it differs, one that does not is the hand's both ways.
func placed_by_hand(kind: String) -> Vector2i:
	var e: Variant = _store().value(kind, PLACED, "at")
	if not (e is Array) or (e as Array).size() < 2:
		return Vector2i.ZERO
	if (e as Array).size() < 4:
		return Vector2i.ONE
	return Vector2i(int(not is_equal_approx(float(e[0]), float(e[2]))), int(not is_equal_approx(float(e[1]), float(e[3]))))


# Where the top lays [param kind] with nothing said of its place (the rest as they are), null where it stands none.
func _laid_free(kind: String) -> Variant:
	var places := thing_places()
	places.erase(kind)
	var rows := {"makes": kept_makes(), "card_text": card_text(), "top": own_spec(), "places": places, "sizes": thing_sizes()}
	if _get_knob("things") is Array:
		rows["things"] = _get_knob("things")
	var look := DressedTop.of(top, top_seed(),
		DressedTop.picks_of(top, rows, environment.call() if environment.is_valid() else {}, top_seed(),
		told), told)
	DressedTop.stood_of(look, top_seed())
	var at: Variant = DressedTop.placed_of(look, top_seed()).get(kind)
	return Vector2(_kept_as((at as Vector3).x, 4), _kept_as((at as Vector3).y, 4)) if at is Vector3 else null


## Thing [param kind] made [param times] its own size (null: its own), within [constant SetDown.SIZED].
func set_thing_size(kind: String, times: Variant) -> void:
	_place([[kind, "size", _kept_as(clampf(float(times), SetDown.SIZED.x, SetDown.SIZED.y), 2) if times is float or times is int
		else null]])


## [param v] as a row keeps it: to [param places] decimals, the number its written digits read back as - so its code
## ([method code]) read back sets the very same value.
static func _kept_as(v: float, places: int) -> float:
	return String.num(v, places).to_float()


## Where each thing on it stands now, by kind (x, z; meters from the pad's middle): where the note set it, else where
## the scene's set stood it ([method DressedTop.placed_of]; nothing before it has stood).
func placed_now() -> Dictionary:
	standing()
	var out := {}
	var stood := DressedTop.placed_of(_on_look, top_seed(), _on_stood)
	for k: Variant in stood:
		out[k] = Vector2((stood[k] as Vector3).x, (stood[k] as Vector3).y)
	var set := thing_places()
	for k: Variant in set:
		if set[k] is Array and (set[k] as Array).size() >= 2:
			out[k] = Vector2(float(set[k][0]), float(set[k][1]))
	return out


## Where things may be set on this top by hand ([method DressedTop.reach_in]).
func reach() -> Rect2:
	standing()
	return DressedTop.reach_in(_on_look)


## THE TOP AS ONE CODE ([BlockCode]: reversible, never a hash): its number and everything the Props card set of it - what is
## on it, what plays each thing, how each is turned, placed and sized, and the top itself. A value set by hand changes the
## code, and the code read back ([method set_code]) sets the same top. What nothing set is not in it: the number draws it.
func code() -> String:
	var out := {"seed": top_seed()}
	var placed := _store().maps_of(PLACED_IN)
	for k: Variant in CODE_KEYS:
		var v: Variant = placed[k] if placed.has(k) else _get_knob(k)
		if v is Array or (v is Dictionary and not (v as Dictionary).is_empty()):
			out[k] = v
	return BlockCode.encode(out, code_words())


## The top set as [param code] says ([method code]): its number and every setting the code holds, what it does not hold
## back to what the number draws. "" done, else what is wrong with the code - and nothing is changed.
func set_code(code: String) -> String:
	var read := BlockCode.decode(code, code_words())
	if not String(read["why"]).is_empty():
		return String(read["why"])
	var d: Variant = read["value"]
	if not (d is Dictionary) or not ((d as Dictionary).get("seed") is int) or int(d["seed"]) < 1:
		return "not a code of %s" % DressedTop.said(top)["it"]
	for k: Variant in CODE_KEYS:
		if (d as Dictionary).has(k) and not ((d[k] is Array) if k == "things" else (d[k] is Dictionary)):
			return "not a code of %s (its %s are not written as one's are)" % [DressedTop.said(top)["it"], k]
	_applying = true
	var placed: Dictionary = Things.MAPS[PLACED_IN]
	for k: Variant in CODE_KEYS:
		var v: Variant = (d as Dictionary).get(k)
		if placed.has(k):
			continue
		if k == "things" and v is Array:
			v = _ordered(v)
		elif k == "makes" and v is Dictionary:
			v = DressedTop.makes_of(top, {"makes": v})
		_put_knob(k, null if v == null or (v is Dictionary and (v as Dictionary).is_empty()) else v)
	# (each thing's turn, place and size as the code says, every other's as the top lays it)
	var sets: Array = []
	var told_maps := _on_top_only(d)
	for k: String in placed:
		var now := _store().by_name(PLACED, String(placed[k][1]))
		var to: Dictionary = told_maps[k] if told_maps.get(k) is Dictionary else {}
		for kind: Variant in now:
			if not to.has(kind):
				sets.append([kind, placed[k][1], null])
		for kind: Variant in to:
			sets.append([kind, placed[k][1], to[kind]])
	_place(sets)
	_put_knob("seed", int(d["seed"]))
	_applying = false
	return ""


## Another top: a new number, which draws again everything nothing set - what is on it kept, each thing's turn, place,
## size and make as set, and its own properties as set. A thing only held where it stood ([method set_thing_axis]) is
## laid out again; one a hand moved stays.
func roll() -> void:
	var held: Array = thing_places().keys().filter(func(k: Variant) -> bool: return placed_by_hand(String(k)) == Vector2i.ZERO)
	if not held.is_empty():
		_place(held.map(func(k: Variant) -> Array: return [k, "at", null]))
	var was := top_seed()
	var n := was
	while n == was:
		n = 1 + Roll.fresh(ROLL_MOST)
	# (a top rolled alone follows its number again)
	var spec := own_spec()
	if spec.has("seed"):
		spec.erase("seed")
		set_spec(spec)
	set_seed(n)


## The top itself set as [param spec] ([method own_spec]; {} back to its own).
func set_spec(spec: Dictionary) -> void:
	_put_knob("top", spec.duplicate(true) if not spec.is_empty() else null)


## What is on it kept as it is now, before anything on it changes: the number moves it, never chooses it.
func _hold() -> void:
	if not (_get_knob("things") is Array):
		_put_knob("things", things_on())


## What is on it as the Props card shows it: the section its owner hands the panel ([member ReadingPanel.prop_sections]).
func props() -> TopProps:
	if _props == null:
		_props = TopProps.new(self)
	return _props


## Thing [param kind] ([member SetStock.things], or a prop kept in the library, [constant SetStock.KEPT]) put on it or
## taken off it - taken off, its turn, place and size let go with it ([constant PLACED]; its light stays its own).
func set_thing(kind: String, on: bool) -> void:
	if stock().row_of(kind).is_empty():
		return
	_hold()
	var had: Array = things_on().filter(func(k: Variant) -> bool: return String(k) != kind)
	if on:
		had.append(kind)
	_put_knob("things", _ordered(had))
	if not on and not _store().facet_block(kind, PLACED).is_empty():
		_place((Things.MAPS[PLACED_IN] as Dictionary).values().map(func(fp: Variant) -> Array: return [kind, fp[1], null]))


## [param kinds] as a top keeps them: each thing it knows once ([method SetStock.row_of]), its own in [member
## SetStock.things]' order, then the props kept in the library ([constant SetStock.KEPT]) in the order they were set out.
func _ordered(kinds: Array) -> Array:
	var out: Array = []
	for k: Variant in stock().things:
		if k in kinds:
			out.append(k)
	for k: Variant in kinds:
		if not stock().things.has(String(k)) \
			and not stock().row_of(String(k)).is_empty() and not out.has(String(k)):
			out.append(String(k))
	return out


## Thing [param kind] played by [param choice] as the Dex's Choose… hands it ([MakeShelf]): "" done, else why not. A thing is
## taken off it by [method set_thing], never by a choice.
func choose(kind: String, choice: Dictionary) -> String:
	if not _plays(kind):
		return "there is no such thing to set out here"
	if choice.has("aside") or not PropMakes.valid_for(kind, choice):
		return "that is not something the thing can be played by"
	set_make(kind, choice)
	return ""


## Thing [param kind] ([member SetStock.things], or the top itself, [member role]) played by [param choice]: `{kept:
## name}`, a prop kept in the library (any that plays its role, [PropMakes]), or {} its role's own.
func set_make(kind: String, choice: Dictionary) -> void:
	if not stock().things.has(kind) and kind != role:
		return
	var makes := kept_makes()
	if choice.get("kept") is String and not String(choice["kept"]).strip_edges().is_empty():
		# (the version a choice already carries is kept, so the library is not read again)
		var c := {"kept": String(choice["kept"])}
		if choice.get("v") is String:
			c["v"] = String(choice["v"])
		makes[kind] = PropMakes.chosen(c)
	else:
		makes.erase(kind)
	_put_knob("makes", makes)
	# (the same prop playing another role on the note - its open book - follows the version used)
	PropMakes.follow(_parts, String(choice.get("kept", "")))
	_parts.made_anew(kind)


## The Format card's generic rows its are on - what each episode keeps of its own and its locks ([EpisodeOwn]).
func parts() -> PartRows:
	return _parts


## Whether [param kind] is a role on this top a kept prop may play: one of its things that is a role, or the top itself.
func _plays(kind: String) -> bool:
	return PropMakes.ROLES.has(kind) and (stock().things.has(kind) or kind == role)

