extends VBoxContainer
class_name CrowdCard

## CrowdCard - the note's Crowd, on its Distributions card ([DistributionsCard]): the people heard round the voices, as the open
## episode drew them ([Crowd], [ChorusBank]) and as they are heard ([CrowdMix]). It says who they are - how many, of which crowd,
## each its own Kokoro reader, tone and pace - and lists its TIERS as entries (each its voices, how loud they were drawn and how
## often they speak). Its dials are heard within a moment and say nothing again: the crowd's Level against the voices, its Spread
## (how far apart its loud voices and its quiet ones are), its Duck under the voices, each tier's level, and how many of its
## voices walk by or come and go and how fast ([CrowdMoves]). Which crowd, and Roll (another crowd for the episode's number), say
## it again in the background ([ChorusBank]), as a corpus changed does.
##
## Its block is `crowd` of the note's `distributions:` (`{level, spread, duck, walk_by, come_go, walk, tiers: {name: dB}, use,
## roll}`, each left out at its default); the reading reads it ([method ReadingPanel.crowd_mix]).

## What is heard of it, or what its episode keeps of it, changed.
signal changed

## Seconds between looks at what the open episode keeps of its crowd.
const LOOK_EVERY := 1.0

var _block := {}
## The reading it is heard in.
var workspace: Object = null
var _voices := 0
var _about: Label
var _pick: OptionButton
var _form: SchemaForm
var _tiers_box: VBoxContainer
var _tiers_shown: EntryList
var _seen := "-"                # what the card was drawn from: drawn again only when it changes
var _wait := 0.0


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_about = Label.new()
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.add_theme_font_size_override("font_size", 12)
	_about.modulate = Color(1, 1, 1, 0.75)
	add_child(_about)
	var row := HBoxContainer.new()
	var name := Label.new()
	name.text = "Crowd"
	name.custom_minimum_size.x = 90
	row.add_child(name)
	_pick = OptionButton.new()
	_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pick.fit_to_longest_item = false
	_pick.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_pick.tooltip_text = "Which crowd the episode's people are drawn from: each a distribution of voices in tiers, far and near. As the episode wrote it, or one picked here; another is said again in the background."
	_pick.item_selected.connect(_picked)
	row.add_child(_pick)
	var roll := Button.new()
	roll.text = "Roll"
	roll.tooltip_text = "Another crowd for the episode's number: other people, other voices, other seats, said again in the background. Its dials are kept."
	roll.pressed.connect(func() -> void:
		_block["roll"] = int(_block.get("roll", 0)) + 1
		_touch())
	row.add_child(roll)
	add_child(row)
	_tiers_box = Controls.column(4)
	add_child(_tiers_box)
	_tiers_shown = EntryList.new(_tiers_box)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOK_EVERY
	_draw()


## How many voices the open episode's crowd has.
func voices() -> int:
	return _voices


## The block as it stands.
func capture() -> Dictionary:
	return _block.duplicate(true)


func apply(block: Dictionary) -> void:
	if block == _block:
		return
	_block = block.duplicate(true)
	_seen = "-"
	_draw()


# Drawn again where what the episode keeps of its crowd, or the block, changed: the line, the pick, the dials and the tiers.
func _draw() -> void:
	var said: Dictionary = workspace.call("crowd_said") if workspace != null and is_instance_valid(workspace) \
		and workspace.has_method("crowd_said") else {}
	var voices := voices_of(said)
	var stamp := str([said.get("sig", ""), voices.size(), _block])
	if stamp == _seen:
		return
	_seen = stamp
	_voices = voices.size()
	var tiers := tiers_of(voices)
	_about.text = about_line(voices, tiers, _readers())
	_fill_pick()
	if _form != null:
		_form.queue_free()
	var names := PackedStringArray()
	for t: String in tiers:
		names.append(t)
	var rows := CrowdMix.ROWS.duplicate(true)
	rows.merge(CrowdMoves.ROWS.duplicate(true))
	rows.merge(CrowdMix.tier_rows(names))
	_form = SchemaForm.bound(rows, _read, _write)
	add_child(_form)
	move_child(_form, _tiers_box.get_index())
	var shown: Array[EntryList.Row] = []
	var middle := middle_of(voices)
	for t: String in tiers:
		var d: Dictionary = tiers[t]
		var called := "%s · %d voice%s" % [t.capitalize(), int(d["n"]), "" if int(d["n"]) == 1 else "s"]
		var line := tier_line(t, d, middle, _block)
		shown.append(EntryList.Row.new("tier:" + t, [called, line], func() -> Control:
			return EntryCard.of(Entry.new("tier:" + t, called, line, "The crowd's %s voices, as the episode drew them." % t)),
			func(c: Control) -> void:
				(c as EntryCard).name_label.text = called
				(c as EntryCard).line_label.text = line
				(c as EntryCard).line_label.visible = not line.is_empty()))
	_tiers_shown.show_rows(shown)
	changed.emit()


func _read(k: String) -> Variant:
	if CrowdMix.ROWS.has(k) or CrowdMoves.ROWS.has(k):
		return _block.get(k)
	var tiers: Variant = _block.get("tiers")
	return (tiers as Dictionary).get(k) if tiers is Dictionary else null


func _write(k: String, v: Variant) -> void:
	if CrowdMix.ROWS.has(k) or CrowdMoves.ROWS.has(k):
		if v == null:
			_block.erase(k)
		else:
			_block[k] = v
	else:
		var tiers: Dictionary = _block.get("tiers", {}) if _block.get("tiers") is Dictionary else {}
		if v == null:
			tiers.erase(k)
		else:
			tiers[k] = v
		if tiers.is_empty():
			_block.erase("tiers")
		else:
			_block["tiers"] = tiers
	_seen = "-"
	_touch()


func _picked(at: int) -> void:
	var use := String(_pick.get_item_metadata(at))
	if use.is_empty():
		_block.erase("use")
	else:
		_block["use"] = use
	_touch()


func _fill_pick() -> void:
	_pick.clear()
	_pick.add_item("As the episode wrote it")
	_pick.set_item_metadata(0, "")
	var all := Crowd.files()
	for k: String in all:
		_pick.add_item(String(all[k]))
		_pick.set_item_metadata(_pick.item_count - 1, k)
		if k == String(_block.get("use", "")):
			_pick.select(_pick.item_count - 1)


# How many readers its people are drawn from: the Voice card's model's, every one.
func _readers() -> int:
	return int(workspace.call("crowd_readers")) if workspace != null and is_instance_valid(workspace) \
		and workspace.has_method("crowd_readers") else 0


func _touch() -> void:
	if workspace != null and is_instance_valid(workspace) and workspace.has_method("touch"):
		workspace.call("touch")
	changed.emit()


## Every voice what an episode keeps of its chorus ([param said], [method ChorusBank.said]) says with, across its copies.
static func voices_of(said: Dictionary) -> Array:
	var out: Array = []
	for c: Variant in said.get("copies", []):
		if c is Dictionary:
			out.append_array((c as Dictionary).get("voices", []))
	return out


## [param voices] by their tier, in the order first met: `{name: {n, low, high, every_low, every_high}}` (levels in dB as kept,
## how often in seconds).
static func tiers_of(voices: Array) -> Dictionary:
	var out := {}
	for v: Variant in voices:
		if not v is Dictionary:
			continue
		var t := String((v as Dictionary).get("tier", ""))
		if t.is_empty():
			t = "voice"
		var level := float((v as Dictionary).get("level", 0.0))
		var every := float(((v as Dictionary).get("speaks", {}) as Dictionary).get("every", 0.0)) \
			if (v as Dictionary).get("speaks") is Dictionary else 0.0
		if not out.has(t):
			out[t] = {"n": 0, "low": level, "high": level, "every_low": every, "every_high": every}
		var d: Dictionary = out[t]
		d["n"] = int(d["n"]) + 1
		d["low"] = minf(float(d["low"]), level)
		d["high"] = maxf(float(d["high"]), level)
		d["every_low"] = minf(float(d["every_low"]), every)
		d["every_high"] = maxf(float(d["every_high"]), every)
	return out


## The middle of [param voices]' levels as kept (dB, [method CrowdMix.middle_of]).
static func middle_of(voices: Array) -> float:
	var levels := PackedFloat32Array()
	for v: Variant in voices:
		if v is Dictionary:
			levels.append(float((v as Dictionary).get("level", 0.0)))
	return CrowdMix.middle_of(levels)


## The card's line: who the crowd is, or that the open episode has none.
static func about_line(voices: Array, tiers: Dictionary, readers: int) -> String:
	if voices.is_empty():
		return ("No crowd in the open episode yet: a city's episode writes one (its step Crowd), and a corpus said by a crowd "
			+ "has one. Its dials wait here for it.")
	var of := (" of %d" % readers) if readers > 0 else ""
	return ("%d voices in %d tier%s, each its own reader%s, its own tone and pace, seat and distance, drawn by the episode's "
		+ "number. The dials are heard as they move.") % [voices.size(), tiers.size(), "" if tiers.size() == 1 else "s", of]


## Tier [param t]'s line ([param d], [method tiers_of]): how loud its voices are heard round the crowd's middle voice (its levels
## as kept round [param middle], as [param mix] has them), and how often they speak.
static func tier_line(t: String, d: Dictionary, middle: float, mix: Dictionary) -> String:
	var low := CrowdMix.db_of(float(d["low"]), t, middle, mix) - middle
	var high := CrowdMix.db_of(float(d["high"]), t, middle, mix) - middle
	var said := "%+.0f to %+.0f dB round the crowd's middle" % [low, high]
	if float(mix.get("level", 0.0)) <= CrowdMix.LEVEL_LEAST:
		said = "off"
	if float(d["every_high"]) > 0.0:
		said += " · speaks every %.0f-%.0f s" % [float(d["every_low"]), float(d["every_high"])]
	return said
