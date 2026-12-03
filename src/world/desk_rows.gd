extends VBoxContainer
class_name DeskRows

## DeskRows - what is on a desk and which desk it is, as a letter's, an episode's and a pop-up book's cards and the Props card
## ([DeskProps]) ask it: the number (0: the owner's own, [member own_seed]), what is written on its index cards, and - ticked on
## the Props card - what is on it and which kept props play its things. They are the note's rows of its desk ([DeskLookPart]) on
## the Format card's generic rows ([PartRows], `desk_look`): this reads and sets them there, and draws nothing of its own. Until
## what is on the desk is chosen it is what the number drew, and the first change of anything on it keeps it ([method _hold]).
## Built with no generic rows (a test), it keeps them itself.
##
## Its owner hands what draws the desk [method picks], touches the note on [signal changed] and dresses a playing desk again on
## [signal redress].
## Its keys, kept on the generic rows' `desk_look` (or here, with none): the desk's number (0: the owner's own), the index cards'
## words, and, once chosen, `things` ([constant DeskLook.THINGS] keys), `makes` (`{kind: {kept: name}}`) and the desk itself
## (`desk`, [DeskMake]).
##
## WHAT IS ON THE DESK IS WHAT THE SCENE BUILDS ([method on_desk]): the look drawn as the scene draws it - its number, what its
## definition tells the desk ([member told]) - and, once the set has stood, what it stood ([method DeskLook.stood_of]: nothing
## under an open book).
const KNOBS := {"seed": 0, "card_text": ""}
## The part whose rows these are ([DeskLookPart]).
const PART := "desk_look"
## A row was changed by hand: the note is touched.
signal changed
## How the desk looks has changed: a playing desk is dressed again.
signal redress

## The desk's number when the rows give none (0): the note's own for a letter, the episode's up now at a table show.
var own_seed: Callable
## The note's Environment block (`() -> Variant`), its owner's to hand: its light is the desk's mood, which sets what candles
## burn on it ([method DeskLook.picks_of]); none, the number draws the mood.
var environment := Callable()
## Where the shows stand whose things the desk's Choose… offers as seen ([member LibraryProps.seen_root]): its owner's to hand.
var seen_root := ""
## What the format's definition tells its desk ([method DeskLook.told_by], its set's `generated`): its owner's to hand, so the
## desk is drawn as the scene draws it.
var told := {}
var _parts: PartRows = null      # the Format card's generic rows the desk's are on, null for none
var _knobs := KNOBS.duplicate(true)
var _props: DeskProps = null     # what is on it, as the Props card shows it ([method props])
var _drawn_key := ""             # the number and mood [member _drawn_kinds] was drawn for
var _drawn_kinds: Array = []


## Rows whose number 0 is [param own] (a Callable returning the desk's number), kept on [param parts] (the generic rows; null:
## here). [param _own_said] is what the Seed row says of 0 ([DeskLookPart]'s row says it now).
func _init(own: Callable = Callable(), _own_said := "", parts: PartRows = null) -> void:
	own_seed = own if own.is_valid() else func() -> int: return 1
	_parts = parts
	if _parts != null:
		_parts.value_changed.connect(func(part: String, field: String, was: Variant) -> void:
			if part != PART:
				return
			# (the first change of anything on the desk keeps what the number before it drew: the number moves it, never
			# chooses it)
			if field in ["seed", "card_text"] and not (_get_knob("things") is Array):
				var before := int(was) if field == "seed" and was != null and int(was) > 0 else (desk_seed() if field != "seed"
					else maxi(1, int(own_seed.call())))
				_parts.put(PART, "things", _drawn(before))
			changed.emit()
			redress.emit())


func _get_knob(k: String) -> Variant:
	if _parts != null:
		return _parts.value(PART, k)
	return _knobs.get(k)


func _put_knob(k: String, v: Variant) -> void:
	if _parts != null:
		_parts.put(PART, k, v)
		return
	if v == null:
		_knobs.erase(k)
	else:
		_knobs[k] = v
	changed.emit()
	redress.emit()


# --- the block ---------------------------------------------------------------------------------

## What it keeps in the Format card's block: nothing where the generic rows keep it; else its own.
func capture() -> Dictionary:
	return {} if _parts != null else _knobs.duplicate(true)


## ...and back, where it keeps its own: each key it knows, a thing it does not know dropped.
func apply(cfg: Dictionary) -> void:
	if _parts != null:
		return
	_knobs = KNOBS.duplicate(true)
	for k in KNOBS:
		if cfg.has(k):
			_knobs[k] = int(cfg[k]) if k == "seed" else String(cfg[k])
	if cfg.get("things") is Array:
		var kinds: Array = []
		for k in DeskLook.THINGS:
			if k in (cfg["things"] as Array):
				kinds.append(k)
		_knobs["things"] = kinds
	var makes := DeskLook.makes_of(cfg)
	if not makes.is_empty():
		_knobs["makes"] = makes


## The desk's number set to [param n] (0: the owner's own) as a hand would, what is on the desk kept as the number before drew it.
func set_seed(n: int) -> void:
	if _parts != null:
		_parts.put(PART, "seed", n)
		return
	_hold()
	_put_knob("seed", n)


## The desk's number: the rows', or the owner's own ([member own_seed]).
func desk_seed() -> int:
	var n := int(_get_knob("seed")) if _get_knob("seed") != null else 0
	return n if n > 0 else maxi(1, int(own_seed.call()))


## What is on the desk ([constant DeskLook.THINGS] keys, in its order): what was ticked, or what the number drew.
func desk_things() -> Array:
	var v: Variant = _get_knob("things")
	if v is Array:
		return (v as Array).duplicate()
	return _drawn(desk_seed())


## What desk number [param n] draws on the desk as the desk itself draws it: in the Environment's light, whose mood sets the
## candles. Worked out once for each number and mood.
func _drawn(n: int) -> Array:
	var picks := DeskLook.picks_of({}, environment.call() if environment.is_valid() else {}, n, told)
	var key := "%d|%s|%s" % [n, String(picks.get("mood", "")), str(told)]
	if key != _drawn_key:
		_drawn_key = key
		_drawn_kinds = DeskLook.kinds(DeskLook.of(n, picks, told))
	return _drawn_kinds.duplicate()


## What the scene builds on the desk, by [constant DeskLook.THINGS] key in its order, the mat among them where one lies: the
## look drawn from the rows as the scene draws it ([method DeskLook.picks_of] in the Environment's light, [member told]), and
## once its set has stood, what stood ([method DeskLook.stood_of]). Drawn again only when the rows or the light change.
func on_desk() -> Array:
	var rows := {"makes": desk_makes(), "card_text": card_text(), "top": desk_spec()}
	if _get_knob("things") is Array:
		rows["things"] = _get_knob("things")
	var p := DeskLook.picks_of(rows, environment.call() if environment.is_valid() else {}, desk_seed(), told)
	var key := str([desk_seed(), p, told])
	if key != _on_key:
		_on_key = key
		_on_look = DeskLook.of(desk_seed(), p, told)
	return DeskLook.stood_of(_on_look, desk_seed())


var _on_key := ""
var _on_look := {}


## The desk's own light set out as the Environment's entries ([method DeskLook.lights_of]) for block [param block]: what the
## Environment card lists for a desk whose light is the scene's own.
func lights_of(block: Variant) -> Dictionary:
	return DeskLook.lights_of(block, desk_seed())


## What is written on the index cards, "" for nothing.
func card_text() -> String:
	var v: Variant = _get_knob("card_text")
	return String(v) if v != null else ""


## The props kept in the library that play the desk's things, `{kind: {kept: name, v}}` ([method set_make], [method
## PropMakes.chosen]).
func desk_makes() -> Dictionary:
	var v: Variant = _get_knob("makes")
	return (v as Dictionary).duplicate(true) if v is Dictionary else {}


## What a document hands the desk: its number (`desk`), what is on it and what plays it, and the cards' words ([method
## DeskLook.picks_of]).
func picks() -> Dictionary:
	var out := {"desk": desk_seed(), "things": desk_things(), "card_text": card_text(), "makes": desk_makes()}
	if not desk_spec().is_empty():
		out["top"] = desk_spec()
	if not thing_turns().is_empty():
		out["turns"] = thing_turns()
	return out


## What the note set of the desk itself ([DeskMake]): `{field: value}`, with its `seed` where it was rolled; {} its own.
func desk_spec() -> Dictionary:
	var v: Variant = _get_knob("top")
	return (v as Dictionary).duplicate(true) if v is Dictionary else {}


## How each thing on the desk is turned where the note set it, `{kind: degrees}` ([DeskLookPart]'s `turns`).
func thing_turns() -> Dictionary:
	var v: Variant = _get_knob("turns")
	return (v as Dictionary).duplicate() if v is Dictionary else {}


## Thing [param kind] turned [param degrees] about the upright (null: as the desk's number lays it).
func set_turn(kind: String, degrees: Variant) -> void:
	var t := thing_turns()
	if degrees == null:
		t.erase(kind)
	else:
		t[kind] = fposmod(float(degrees), 360.0)
	_put_knob("turns", t if not t.is_empty() else null)


## The desk itself set as [param spec] ([method desk_spec]; {} back to the desk's own).
func set_desk(spec: Dictionary) -> void:
	_put_knob("top", spec.duplicate(true) if not spec.is_empty() else null)


## What is on the desk kept as it is now, before anything on the desk changes: the number moves it, never chooses it.
func _hold() -> void:
	if not (_get_knob("things") is Array):
		_put_knob("things", desk_things())


## The rows as they stand (drawn by the generic rows: nothing here to show).
func show_desk() -> void:
	pass


## What is on the desk as the Props card shows it: the section its owner hands the panel ([member ReadingPanel.prop_sections]).
func props() -> DeskProps:
	if _props == null:
		_props = DeskProps.new(self)
	return _props


## Thing [param kind] ([constant DeskLook.THINGS]) put on the desk or taken off it.
func set_thing(kind: String, on: bool) -> void:
	if not DeskLook.THINGS.has(kind):
		return
	_hold()
	var had: Array = desk_things()
	var kinds: Array = []
	for k in DeskLook.THINGS:
		if (k == kind and on) or (k != kind and k in had):
			kinds.append(k)
	_put_knob("things", kinds)


## Thing [param kind] played by [param choice] as the Dex's Choose… hands it ([MakeShelf]): "" done, else why not. A thing is
## taken off the desk by [method set_thing], never by a choice.
func choose(kind: String, choice: Dictionary) -> String:
	if not DeskLook.THINGS.has(kind) or not PropMakes.ROLES.has(kind):
		return "a desk sets out no such thing"
	if choice.has("aside") or not PropMakes.valid_for(kind, choice):
		return "that is not something the thing can be played by"
	set_make(kind, choice)
	return ""


## Thing [param kind] ([constant DeskLook.THINGS]) played by [param choice]: `{kept: name}`, a prop kept in the library (any that
## plays its role, [PropMakes]), or {} its role's own.
func set_make(kind: String, choice: Dictionary) -> void:
	if not DeskLook.THINGS.has(kind):
		return
	var makes := desk_makes()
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


## A thing's name on the Props card: its label without its article, capitalized ("a cup of pencils": "Cup of pencils").
static func thing_name(label: String) -> String:
	for a in ["a ", "an "]:
		if label.begins_with(a):
			label = label.substr(a.length())
	return label.substr(0, 1).to_upper() + label.substr(1)
