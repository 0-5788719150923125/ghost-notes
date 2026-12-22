extends VBoxContainer
class_name PartRows

## PartRows - what a note may set of its format's parts, on the Format card ([FormatCard]): each settings row a part marks `note`
## ([method Format.note_rows]) drawn by the one form ([SchemaForm]) at the definition's value, by its type's control:
## a number its slider over its `range`, a toggle its box, a `choice` its picker of `options`, a `seed` its number and Roll (0:
## the note's own), and a `text` its words ([TextField]); a `list` or a `map` kept and not drawn (another card's hand sets it,
## [method put]). Kept in the card's block as `parts` (`{part: {setting: value}}`, only what differs from the definition) and
## handed to the playing show as the document's `parts`, which the format lays over the definition's settings at once ([method
## Format.take_note]). A format whose parts mark no row has none.
##
## WHAT EACH EPISODE KEEPS OF ITS OWN is the episode's, never the note's: the settings the format names so ([method
## Format.episode_own]: the studio's and the desk's things) are read from the episode up now ([method
## ReadingPanel.episode_feed], [EpisodeOwn]) and kept there as they change, the note's block holding none of them. A new
## episode (nothing of it made) begins as the episode shown before it stands, carried with its locks ([method EpisodeOwn.carry]) -
## a `seed` row left at 0 (the episode's own number) carried as the number it stood for; one made before keeps none yet takes
## them as the note held them (the first looked at) or as the episode before shows them. Every format that makes episodes
## carries, whether or not it names a setting (a table's things are its set dresser's, [method CarriedProps.carried]).
##
## A FACET OF THE THINGS IT NAMES SO (`things.placed`, the desk's turns, places and sizes; `things.moved`, the studio's places) is
## kept the same way in [member own_things], a plain store ([Things]) whose entries are the episode up now's ([method
## EpisodeOwn.things_of]) - swapped as the episode changes, each change kept there - and the note's while none is up (the first
## looked at takes them, and the note's store then holds none of them, each change a step of its history, followed back here as
## one is put back). A card that sets the facet is handed this store ([method things_for]); the show is handed its maps laid into
## `parts` ([method shown]).
##
## Test: tests/format/format_parts_check.gd (a note's settings of its parts); tests/world/desk_placed_check.gd and
## tests/world/set_moved_check.gd (a facet each episode keeps).

signal noted(text: String)
## A setting changed by a hand, here or through [method put]: what it [param was] before.
signal value_changed(part: String, field: String, was: Variant)
## Another episode up (or none), or its own settings taken again ([member _episode_rows]): what they are has changed.
signal episode_taken

var _key := ""
var _rows: Array = []
var _set := {}                          # what the note set: {part: {field: value}}, only where it differs from the definition
var _form: SchemaForm = null            # the drawn rows, keyed "part.field"
var _texts := {}                        # "part.field" -> its TextField
var _panel: Object = null               # the reading's panel (`document_parts`, `publish_live_block`), null in a test
var _episode_rows: Array = []           # "part.field", the episode's key of each setting it keeps ([method Format.episode_own])
var _episode_facets: Array = []         # ...and each facet of the things it keeps
var _episodic := false                  # the format makes episodes ([method Format.makes_episodes])
var _episode := "-"                     # the folder of the episode whose own settings are shown ("" none, "-" not looked at yet)
var _episode_seed := 0                  # ...and its number
var _applied := false                   # the note's block taken once: an episode is looked at only after it


## The card for format [param ctx]`.format`, the reading's panel its `workspace`; null where its parts mark no row.
static func for_note(ctx: Dictionary) -> PartRows:
	var key := String(ctx.get("format", ""))
	if Format.note_rows(key).is_empty():
		return null
	var card := PartRows.new()
	card._key = key
	card._panel = ctx.get("workspace")
	for e: Dictionary in Format.episode_own(key):
		if e.has("facet"):
			card._episode_facets.append(String(e["facet"]))
		else:
			card._episode_rows.append("%s.%s" % [e["part"], e["field"]])
	card._episodic = Format.makes_episodes(key)
	if card._episodic and card._panel != null and card._panel.has_signal(&"episode_changed"):
		card._panel.connect(&"episode_changed", card._episode_moved)
	card._settle.one_shot = true
	card._settle.timeout.connect(card._publish)
	card.add_child(card._settle)
	card.own_things.changed.connect(func(_t: String, _f: String, _p: String) -> void:
		if not card._things_due:
			card._things_due = true
			card._keep_things.call_deferred())
	if card._note_things() != null and not card._episode_facets.is_empty():
		card._note_things().changed.connect(card._note_changed)
	card._build()
	if card._panel != null and card._panel.get("document_parts") is Dictionary:
		(card._panel.get("document_parts") as Dictionary)["parts"] = func() -> Dictionary:
			return card.shown() if is_instance_valid(card) else {}
	# (a state of the episode's own put back, taken again: [method retake_own])
	if card._panel != null and &"own_retaken" in card._panel:
		card._panel.set(&"own_retaken", func() -> void:
			if is_instance_valid(card):
				card.retake_own())
	return card


## [param rows] (the Format card's, handed to a format's own rows), else rows of format [param key] kept under [param owner]: rows
## built alone (a test's) keep their own.
static func or_own(rows: PartRows, key: String, owner: Node) -> PartRows:
	if rows == null:
		rows = PartRows.for_note({"format": key})
		owner.add_child(rows)
	return rows


func _build() -> void:
	add_theme_constant_override("separation", 6)
	_rows = Format.note_rows(_key)
	var shown := {}
	for r: Variant in _rows:
		var part := String((r as Dictionary)["part"])
		var field := String((r as Dictionary)["field"])
		var row: Dictionary = (r as Dictionary)["row"]
		# (a row another card sets - its `set_on` - is kept here and drawn there; a list or a map is no control)
		if row.has("set_on"):
			continue
		if String(row.get("type", "")) == "text":
			var tf := TextField.new(String(row.get("label", field)), String(row.get("empty", "")), String(row.get("blurb", "")))
			tf.text_changed.connect(func() -> void: _put(part, field, tf.text, TEXT_SETTLE))
			_texts[part + "." + field] = tf
			continue
		var drawn := row.duplicate()
		drawn["default"] = (r as Dictionary)["defined"]
		if not ["data", ""].has(String(Types.resolve(SchemaForm.normalize(drawn)).get("control", ""))):
			shown[part + "." + field] = drawn
	_form = SchemaForm.bound(shown, func(k: String) -> Variant: return (_set.get(k.get_slice(".", 0), {}) as Dictionary).get(
		k.get_slice(".", 1)), func(k: String, v: Variant) -> void: _put(k.get_slice(".", 0), k.get_slice(".", 1), v))
	add_child(_form)
	for k: Variant in _texts:
		add_child(_texts[k])


## Whether setting [param field] of [param part] is drawn here.
func drawn(part: String, field: String) -> bool:
	return _form.rows.has(part + "." + field) or _texts.has(part + "." + field)


## How long a text row's words rest unchanged before the playing show is handed them (seconds).
const TEXT_SETTLE := 0.6


## Setting [param field] of [param part] set to [param value] by a hand: kept where it differs from the definition, and handed to
## the playing show.
func _put(part: String, field: String, value: Variant, settle := 0.0) -> void:
	var was: Variant = value(part, field)
	var defined: Variant = _defined(part, field)
	var mine: Dictionary = _set.get(part, {})
	if typeof(value) == typeof(defined) and value == defined \
			or (value is float and (defined is float or defined is int) and is_equal_approx(float(value), float(defined))):
		mine.erase(field)
	else:
		mine[field] = value
	if mine.is_empty():
		_set.erase(part)
	else:
		_set[part] = mine
	# (one the episode keeps of its own, kept there)
	if keeps_own() and _episode_rows.has(part + "." + field):
		var own := EpisodeOwn.read(_episode)
		var rows: Dictionary = own.get("rows", {})
		if mine.has(field):
			rows[part + "." + field] = mine[field]
		else:
			rows.erase(part + "." + field)
		own["rows"] = rows
		_keep_own(own)
	value_changed.emit(part, field, was)
	if _panel != null and _panel.has_method("touch"):
		_panel.call("touch")
	if settle > 0.0:
		_settle.start(settle)
	else:
		_publish()
	noted.emit("%s: %s" % [Registry.label(Format.REGISTRY, _key), _label_of(part, field)])


## What the note set handed to the playing show ([method Format.take_note]).
func _publish() -> void:
	_settle.stop()
	if _panel != null and _panel.has_method("publish_live_block"):
		_panel.call("publish_live_block", "parts", _shown_set())


## What the note and the episode up now set, the maps of [member own_things] laid in ([method Things.laid]).
func _shown_set() -> Dictionary:
	return (own_things.laid({"parts": _set}).get("parts", {}) as Dictionary).duplicate(true)


## The episode up now moved ([signal ReadingPanel.episode_changed]): its own settings looked at once the note's block is taken.
func _episode_moved() -> void:
	if _applied:
		_sync_episode()


var _settle := Timer.new()              # a dragged setting handed to the show once it rests


## Setting [param field] of [param part] as the note has it (the definition's where it set none): what another card shows of a
## row this card keeps but does not draw (a desk's things, ticked on the Props card).
func value(part: String, field: String) -> Variant:
	var mine: Dictionary = _set.get(part, {})
	return mine[field] if mine.has(field) else _defined(part, field)


## ...and set by another card's hand ([method _put]).
func put(part: String, field: String, v: Variant) -> void:
	_put(part, field, v)
	_form.refresh.call_deferred()


## Setting [param field] of [param part] let go of where the note set it, said to no one: another keeps it now (a desk's places,
## each its thing's, [Things]). The note is written again without it.
func let_go(part: String, field: String) -> void:
	var mine: Dictionary = _set.get(part, {})
	if not mine.has(field):
		return
	mine.erase(field)
	if mine.is_empty():
		_set.erase(part)
	if _panel != null and _panel.has_method("touch"):
		_panel.call_deferred("touch")


func _defined(part: String, field: String) -> Variant:
	for r: Variant in _rows:
		if String((r as Dictionary)["part"]) == part and String((r as Dictionary)["field"]) == field:
			return (r as Dictionary)["defined"]
	return null


func _label_of(part: String, field: String) -> String:
	for r: Variant in _rows:
		if String((r as Dictionary)["part"]) == part and String((r as Dictionary)["field"]) == field:
			return String(((r as Dictionary)["row"] as Dictionary).get("label", field))
	return field


## The block's `parts`: what the note set ({} where it set nothing) - what an episode keeps of its own left to it.
func capture() -> Dictionary:
	var out := _set.duplicate(true)
	if keeps_own():
		for k: Variant in _episode_rows:
			var mine: Dictionary = out.get(String(k).get_slice(".", 0), {})
			mine.erase(String(k).get_slice(".", 1))
			if mine.is_empty():
				out.erase(String(k).get_slice(".", 0))
	return {"parts": out} if not out.is_empty() else {}


## What the note and the episode up now set, as the playing show's document has it ([member ReadingPanel.document_parts]).
func shown() -> Dictionary:
	if _applied:
		_sync_episode(false)
	var out := _shown_set()
	return {"parts": out} if not out.is_empty() else {}


## ...and back: each setting the block's `parts` names shown on its control; one no row of the card has is left out.
func apply(block: Dictionary) -> void:
	_set = {}
	var told: Dictionary = (block.get("parts", {}) as Dictionary).duplicate(true) if block.get("parts") is Dictionary else {}
	# (a setting a note kept in its block before it was a part's row - the row's `was` - taken into `parts` once, the note
	# written so)
	var moved := false
	for r: Variant in _rows:
		var was := String(((r as Dictionary)["row"] as Dictionary).get("was", ""))
		var part := String((r as Dictionary)["part"])
		if was.is_empty() or not block.has(was):
			continue
		var mine: Dictionary = told.get(part, {}) if told.get(part) is Dictionary else {}
		if not mine.has(String((r as Dictionary)["field"])):
			mine[String((r as Dictionary)["field"])] = block[was]
			told[part] = mine
			moved = true
	for r: Variant in _rows:
		var part := String((r as Dictionary)["part"])
		var field := String((r as Dictionary)["field"])
		var mine: Dictionary = told.get(part, {}) if told.get(part) is Dictionary else {}
		var v: Variant = mine.get(field, (r as Dictionary)["defined"])
		if mine.has(field):
			if not _set.has(part):
				_set[part] = {}
			(_set[part] as Dictionary)[field] = v
		var tf: TextField = _texts.get(part + "." + field)
		if tf != null:
			tf.text = String(v)
	# (and what the episode up now keeps of its own laid over what the block says: it is the episode's)
	_applied = true
	if keeps_own():
		_lay_own(EpisodeOwn.read(_episode))
	else:
		own_things.apply(_note_entries())
	_form.refresh()
	if moved and _panel != null and _panel.has_method("touch"):
		_panel.call_deferred("touch")
	_sync_episode()


# --- what each episode keeps of its own --------------------------------------------------------------------------------

## Whether an episode up now keeps its own (the format makes episodes, and one is up).
func keeps_own() -> bool:
	return _episodic and not _episode.is_empty() and _episode != "-"


## The episode up now ([method ReadingPanel.episode_feed]) looked at: once it is another, the settings it keeps of its own are its
## own - read from its folder, or, where it keeps none yet, carried from the episode shown before it if nothing of it is made
## ([method EpisodeOwn.carry], from the one that was begun from where that one too was left unmade, which is then taken away -
## [method EpisodeOwn.drop]), else as that one shows them or, where none was, the note's as they stand (what the note's block
## held moves into it) - and kept in its folder; said to the playing show where [param publish], and to whoever shows them
## ([signal episode_taken]).
func _sync_episode(publish := true) -> void:
	if not _episodic or _panel == null or not is_instance_valid(_panel) or not _panel.has_method("episode_feed"):
		return
	var feed: EpisodeFeed = _panel.call("episode_feed")
	var dir := feed.folder() if feed != null else ""
	if dir == _episode:
		return
	_keep_things()
	var was := _episode if _episode != "-" else ""
	if not was.is_empty():
		EpisodeOwn.settle(was)
	var before := EpisodeOwn.read(was)
	var before_seed := _episode_seed
	_episode = dir
	_episode_seed = feed.seed() if feed != null else 0
	var left_unmade := not was.is_empty() and EpisodeOwn.unmade(was)
	if left_unmade:
		EpisodeOwn.drop(was)
	if dir.is_empty():
		own_things.apply(_note_entries())
		episode_taken.emit()
		return
	if was.is_empty():
		EpisodeOwn.sweep(dir)
	var own := EpisodeOwn.read(dir)
	if own.is_empty():
		var held := _episode_values()
		if not before.is_empty() and EpisodeOwn.unmade(dir):
			own = EpisodeOwn.carry(before, String(before.get("from", "")) if left_unmade else was.get_file())
			own["rows"] = _numbered(own["rows"], before_seed)
		elif not before.is_empty():
			own = EpisodeOwn.with_things({"rows": EpisodeOwn.rows_for_another(before)},
				EpisodeOwn.things_of(before))
		else:
			own = EpisodeOwn.with_things({"rows": held}, _note_entries())
			# an episode nothing is made of yet takes the note's as carried, so Generate makes its own of what is unlocked
			if not held.is_empty() and EpisodeOwn.unmade(dir):
				own["from"] = EpisodeOwn.FROM_NOTE
			# (the note written again without what moved into the episode)
			if not held.is_empty() and _panel.has_method("touch"):
				_panel.call_deferred("touch")
		_keep_own(own)
	_lay_own(own)
	_form.refresh()
	if publish:
		_publish()
	episode_taken.emit()


## What the episode up now keeps of its own taken again as its folder holds it now (a state of it put back, [NoteKept]): laid into
## what is shown, handed to the playing show and said to whoever shows it ([signal episode_taken]), as another episode coming up
## is.
func retake_own() -> void:
	if not keeps_own():
		return
	_things_due = false
	_lay_own(EpisodeOwn.read(_episode))
	_form.refresh()
	_publish()
	episode_taken.emit()


func _exit_tree() -> void:
	if keeps_own():
		EpisodeOwn.settle(_episode)


## [param rows] (an episode's own) with each `seed` row left at 0 - the episode's own number - set to [param number], the number
## it stood for in the episode it is carried from.
func _numbered(rows: Dictionary, number: int) -> Dictionary:
	var out := rows.duplicate(true)
	for r: Variant in _rows:
		var k := "%s.%s" % [String((r as Dictionary)["part"]), String((r as Dictionary)["field"])]
		if _episode_rows.has(k) and String(((r as Dictionary)["row"] as Dictionary).get("type", "")) == "seed" \
				and (out.get(k) == null or int(out[k]) <= 0) and number > 0:
			out[k] = number
	return out


## The settings each episode keeps of its own, as this card has them now: `"part.field" -> value`, where one is set.
func _episode_values() -> Dictionary:
	var out := {}
	for k: Variant in _episode_rows:
		var mine: Dictionary = _set.get(String(k).get_slice(".", 0), {})
		if mine.has(String(k).get_slice(".", 1)):
			out[String(k)] = mine[String(k).get_slice(".", 1)]
	return out.duplicate(true)


## The episode's own settings ([param own]) laid into what is shown: each it keeps set, each it does not back to the
## definition's; its entries of each facet it keeps taken into [member own_things], and the note's store left with none of them.
func _lay_own(own: Dictionary) -> void:
	own_things.apply(EpisodeOwn.things_of(own))
	var note := _note_things()
	for t: Variant in _note_entries():
		for f: Variant in _episode_facets:
			note.take_facet(String(t), String(f), {})
	var rows: Dictionary = own.get("rows", {}) if own.get("rows") is Dictionary else {}
	for k: Variant in _episode_rows:
		var part := String(k).get_slice(".", 0)
		var mine: Dictionary = _set.get(part, {})
		if rows.has(String(k)):
			mine[String(k).get_slice(".", 1)] = (rows[k] as Variant)
		else:
			mine.erase(String(k).get_slice(".", 1))
		if mine.is_empty():
			_set.erase(part)
		else:
			_set[part] = mine


## [param own] kept as the episode up now's ([EpisodeOwn]).
func _keep_own(own: Dictionary) -> void:
	if not keeps_own():
		return
	var err := EpisodeOwn.write(_episode, own)
	if not err.is_empty():
		push_warning("ghost: what the episode keeps of its own was not kept: " + err)


## Whether a new episode keeps [param thing] ([EpisodeOwn]): as a hand locked or unlocked it, else [param by_default] (a prop is
## unlocked until locked; a sound class passes true); every thing is kept where no episode keeps its own.
func locked(thing: String, by_default := false) -> bool:
	return not keeps_own() or EpisodeOwn.locked(EpisodeOwn.held(_episode), thing, by_default)


## [param thing] locked ([param on]: the next episode keeps it) or unlocked in the episode up now. "" done, else why not.
func set_locked(thing: String, on: bool) -> String:
	if not keeps_own():
		return "no episode keeps its own things here"
	return EpisodeOwn.set_lock(_episode, thing, on)


## Whether [param thing] is to be made anew for the episode up now: carried from the one before, unlocked
## ([method EpisodeOwn.to_replace]; [param by_default] as [method locked] has it).
func to_replace(thing: String, by_default := false) -> bool:
	return keeps_own() and EpisodeOwn.to_replace(EpisodeOwn.held(_episode), thing, by_default)


## [param thing] made anew for the episode up now (another chosen, designed or refined): nothing carried is to replace it, and
## its entries go with the make it replaces ([method EpisodeOwn.made_anew]).
func made_anew(thing: String, by_default := false) -> void:
	if to_replace(thing, by_default):
		_keep_things()
		var own := EpisodeOwn.made_anew(EpisodeOwn.read(_episode), thing)
		_keep_own(own)
		if own_things.capture().has(thing):
			own_things.apply(EpisodeOwn.things_of(own))
			_publish()


## What the episode up now was begun from, as a line says it ("episode #130507", "the note"), "" for nothing carried.
func carried_from() -> String:
	return EpisodeOwn.from_said(String(EpisodeOwn.held(_episode).get("from", ""))) if keeps_own() else ""


# --- the facets of the things each episode keeps of its own -------------------------------------------------------------

## Where each facet of the things the format names each episode's ([member _episode_facets]) is kept: the episode up now's
## entries while one is up, the note's while none is. A card that sets one sets it here ([method things_for]).
var own_things := Things.new()
var _things_due := false                # [member own_things] changed since it was last kept


## Where facet [param facet] of the things is kept for this format: [member own_things] where each episode keeps it of its own,
## else the note's store (null with no panel).
func things_for(facet: String) -> Things:
	return own_things if _episode_facets.has(facet) else _note_things()


## The note's store ([member ReadingPanel.things]), null with no panel.
func _note_things() -> Things:
	return _panel.get("things") as Things if _panel != null and is_instance_valid(_panel) else null


## The note's entries of each facet each episode keeps: `{thing: {facet: block}}`.
func _note_entries() -> Dictionary:
	var note := _note_things()
	var out := {}
	var all: Dictionary = note.capture() if note != null else {}
	for t: Variant in all:
		for f: Variant in _episode_facets:
			if (all[t] as Dictionary).has(f):
				if not out.has(t):
					out[t] = {}
				out[t][f] = all[t][f]
	return out


## [member own_things] as it stands kept where it belongs - the episode up now's own, else the note's store - and handed to the
## playing show. Once a frame, however many values changed.
func _keep_things() -> void:
	if not _things_due:
		return
	_things_due = false
	var note := _note_things()
	if keeps_own():
		_keep_own(EpisodeOwn.with_things(EpisodeOwn.read(_episode), own_things.capture()))
	elif note != null:
		for t: Variant in own_things.capture().keys() + _note_entries().keys():
			for f: Variant in _episode_facets:
				note.take_facet(String(t), String(f), own_things.facet_block(String(t), String(f)), true)
	_publish()


## A value of the note's store changed (a step of its history put back): one of a facet each episode keeps, while none is up,
## taken into [member own_things] as the store now holds it.
func _note_changed(thing: String, facet: String, _property: String) -> void:
	var note := _note_things()
	if note != null and not keeps_own() and _episode_facets.has(facet):
		own_things.take_facet(thing, facet, note.facet_block(thing, facet))

