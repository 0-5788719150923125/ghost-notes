extends Node
class_name SetInspector

## SetInspector - what is picked of an episode, shown to be changed ([member TimelineDock.inspector]): an act of its written acts
## as its rows (data/forms/act.json) and each of its tracks as its law's ([method Motions.track_rows]), a cue and the words it
## stands in, and a thing of its written set: the set from above to move it on ([TopDragged]), its rows (data/forms/thing.json)
## and its parts' (data/forms/thing_part.json). Every change is a hand's version of its step, through whoever keeps the episode's
## hand ([EpisodeHand]), which is also asked to have the step's maker change one thing of it.
##
## In the tree while the timeline is open ([member dock]), it takes a click on the stage for a pick of the thing there, and steers
## the show's eye while that is let go of ([method TripodPart.free_look]).
##
## Use: a set's part answers it ([method SetPart.inspector]). Test: tests/world/thing_inspector_check.gd.

## The steps it reads and writes: the acts, and the set's description.
const ACTS := "acts"
const SET := "table"
## A part that is added: its shape is picked, its size these centimeters each way.
const FRESH := [6.0, 6.0, 6.0]
const DEEPEST := 4

var hand: EpisodeHand
## The timeline whose inspector it fills.
var dock: TimelineDock


func _init(by: EpisodeHand) -> void:
	hand = by


## The one of card [param card].
static func of(card: EpisodesCard) -> SetInspector:
	return SetInspector.new(card.hand)


## [param what] shown in [param box]: `{item}` of the timeline (with `track`, one of its act's), or `{thing, part or path}`.
func show_in(what: Dictionary, box: VBoxContainer) -> void:
	if hand.open() == null:
		return
	if what.has("thing"):
		_thing(String(what["thing"]), what, box)
		return
	var item: Dictionary = what.get("item", {}) if what.get("item") is Dictionary else {}
	var from: Array = item.get("source", []) if item.get("source") is Array else []
	if from.size() == 2 and String(from[0]) == ACTS:
		if what.has("track"):
			_track(int(from[1]), int(what["track"]), item, box)
		else:
			_act(int(from[1]), box)
	elif from.size() == 3 and String(from[1]) == "cue":
		_heading(box, "Cue: %s" % String(item.get("label", "")))
		_line(box,
			"Said in %s. Drag its flag to move it among the words; a cue that names an act or a painted layer starts it there."
			% hand.named(String(from[0])))
		_button(box, "✎ The words it is in", func() -> void: hand.picked.emit({"step": String(from[0])}))
	else:
		_heading(box, String(item.get("label", "?")))
		_line(box, "%s, at %s" % [String(item.get("kind", "")), Clock.text(float(item.get("at", 0.0)))])


# --- the acts -------------------------------------------------------------------------------------------------------------

static func acts_in(written: Variant) -> Array:
	var list: Variant = (written as Dictionary).get("acts", []) if written is Dictionary else written
	return list if list is Array else []


func _acts() -> Array:
	return acts_in(hand.open().read_json(ACTS))


static func _tracks_of(acts: Array, i: int) -> Array:
	var act: Variant = DataPath.at(acts, [i])
	return act["tracks"] if act is Dictionary and (act as Dictionary).get("tracks") is Array else []


func _act(i: int, box: VBoxContainer) -> void:
	var acts := _acts()
	if not (DataPath.at(acts, [i]) is Dictionary):
		_line(box, "This act is no longer in the acts.")
		return
	var act: Dictionary = acts[i]
	_heading(box, "Act: %s" % String(act.get("name", "")))
	_form(box, Data.read("forms", "act"), act, {}, func(key: String, value: Variant) -> void: set_act(i, key, value))
	var tracks := _tracks_of(acts, i)
	if not tracks.is_empty():
		_line(box, "Its tracks:")
		var flow := HFlowContainer.new()
		box.add_child(flow)
		var item := {"source": [ACTS, i], "label": String(act.get("name", "")), "kind": "span"}
		for j in tracks.size():
			_button(flow, "%s · %s" % [str(DataPath.at(tracks, [j, "law"], "?")), str(DataPath.at(tracks, [j, "thing"], ""))],
				func() -> void: dock.inspect({"item": item, "track": j}))
	var worked := {}
	for t: Variant in tracks:
		var thing := str(DataPath.at(t, ["thing"], ""))
		if not thing.is_empty() and not worked.has(thing):
			worked[thing] = true
			_button(box, "→ %s" % thing, func() -> void: dock.inspect({"thing": thing}))
	_ask(box, ACTS, "the act \"%s\"" % String(act.get("name", "")))


func _track(i: int, j: int, item: Dictionary, box: VBoxContainer) -> void:
	var acts := _acts()
	var track: Variant = DataPath.at(_tracks_of(acts, i), [j])
	if not (track is Dictionary):
		_line(box, "This track is no longer in the act.")
		return
	var law := String((track as Dictionary).get("law", ""))
	_heading(box, "%s · track %d: %s"
		% [String((acts[i] as Dictionary).get("name", "")), j + 1, law if not law.is_empty() else "?"])
	if Motions.LAWS.has(law):
		_line(box, String(Registry.blurb(Motions.LAWS, law)))
	_form(box, Motions.track_rows(law), track, {"laws": Motions.act_laws()},
		func(key: String, value: Variant) -> void: set_track(i, j, key, value))
	_button(box, "← The act", func() -> void: dock.inspect({"item": item}))


## Track [param j] of act [param i]: its [param key] set to [param value] (null unsets it), written as the act's tracks. ""
## written.
func set_track(i: int, j: int, key: String, value: Variant) -> String:
	var tracks: Array = _tracks_of(_acts(), i).duplicate(true)
	if not (DataPath.at(tracks, [j]) is Dictionary):
		return "there is no track %d in act %d" % [j + 1, i + 1]
	_put(tracks[j], key, value)
	return set_act(i, "tracks", tracks)


## Act [param i]'s [param key] set to [param value] (null unsets it): refused where the acts would be read otherwise than written
## - a note of [method Motions.sanitize_acts] they did not have before. "" written, else why not.
func set_act(i: int, key: String, value: Variant) -> String:
	return hand.change(ACTS, func() -> String:
		var ep := hand.open()
		var raw: Variant = ep.read_json(ACTS)
		var acts: Array = acts_in(raw).duplicate(true)
		if not (DataPath.at(acts, [i]) is Dictionary):
			return "there is no act %d" % (i + 1)
		_put(acts[i], key, value)
		var beats := int(ep.says("beats"))
		var was := PackedStringArray()
		Motions.sanitize_acts({"acts": acts_in(raw)}, beats, was)
		var notes := PackedStringArray()
		var safe := Motions.sanitize_acts({"acts": acts}, beats, notes)
		var fresh := PackedStringArray(Array(notes).filter(func(n: String) -> bool: return not was.has(n)))
		if safe.size() != acts.size() or not fresh.is_empty():
			return "; ".join(fresh) if not fresh.is_empty() else "the acts would lose one"
		var out: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
		out["acts"] = acts
		return ep.write_json(ACTS, out))


static func _put(of: Dictionary, key: String, value: Variant) -> void:
	if value == null:
		of.erase(key)
	else:
		of[key] = value


## Block or flag [param item] of the timeline stretched or moved to be [param from] to [param to]: an act that long, or a cue said
## then ([member TimelineDock.edit]). "" done, else why not.
func timed(item: Dictionary, from: float, to: float) -> String:
	var source: Array = item.get("source", [])
	if source.size() == 2 and String(source[0]) == ACTS:
		return hand.change(ACTS, func() -> String: return EpisodePlan.set_act_length(hand.open(), int(source[1]), to - from))
	if source.size() == 3 and String(source[1]) == "cue":
		return hand.change(String(source[0]), func() -> String:
			return EpisodePlan.move_cue(hand.open(), String(source[0]), int(source[2]), from
				- float(item.get("passage_at", 0.0))))
	return "this is not something the timeline can change yet"


# --- the things -----------------------------------------------------------------------------------------------------------

# What the show up says of the episode's set ([constant ShowAsked.PLAN]), {} where it is not up or [param under] went meanwhile.
func _set_shown(under: Control) -> Dictionary:
	var got := await ShowAsked.ask(ShowAsked.PLAN, {"dir": hand.open().dir})
	return got if is_instance_valid(under) else {}


func _thing(name: String, what: Dictionary, box: VBoxContainer) -> void:
	var raw: Variant = hand.open().read_json(SET)
	var described: Dictionary = raw if raw is Dictionary else {}
	var at := ThingByName.index_of(described, name)
	var path: Array = what.get("path", []) if what.get("path") is Array else []
	if path.is_empty() and at >= 0:
		path = ThingByName.part_path((described["things"] as Array)[at], String(what.get("part", "")))
	_heading(box, name if not name.is_empty() else "The set")
	_from_above(name, box)
	if at < 0:
		if not name.is_empty():
			_line(box, "%s is not written in the set's data: it comes with the brief or the work." % name)
		_more(box, described)
		return
	var thing: Dictionary = (described["things"] as Array)[at]
	var fields := Data.read("forms", "thing").duplicate()
	fields.erase("parts")
	_form(box, fields, _without_parts(thing), {}, func(key: String, value: Variant) -> void: set_thing(name, [], key, value))
	_parts(name, thing, path, described, box)
	var part: Variant = DataPath.at(thing, path) if not path.is_empty() else null
	if part is Dictionary:
		_form(box, Data.read("forms", "thing_part"), _without_parts(part),
			{"materials": ThingByName.materials_of(described), "shapes": Props.SHAPES.keys()},
			func(key: String, value: Variant) -> void: set_thing(name, path, key, value))
	var row := HFlowContainer.new()
	box.add_child(row)
	_button(row, "✎ In the set's data", func() -> void: hand.picked.emit({"step": SET, "find": "\"%s\"" % name}))
	_button(row, "Take it off", func() -> void:
		if take_off(name).is_empty():
			dock.inspect({}))
	_ask(box, SET, "the %s" % name)
	_more(box, described)


static func _without_parts(of: Dictionary) -> Dictionary:
	var out := of.duplicate()
	out.erase("parts")
	return out


# The set from above, where it stands now: a drag moves a thing by as far as it was dragged, over what its Props card moved it.
func _from_above(name: String, box: VBoxContainer) -> void:
	var at := VBoxContainer.new()
	box.add_child(at)
	var seen: Dictionary = (await _set_shown(at)).get("plan", {})
	if not is_instance_valid(at):
		return
	if seen.is_empty():
		_line(at, "Play the episode to see its set from above and move things on it.")
		return
	var plan := TopDragged.new()
	plan.show_plan(seen)
	plan.selected = name
	plan.picked.connect(func(n: String) -> void: dock.inspect({"thing": n}))
	plan.moved.connect(func(n: String, by: Vector2) -> void:
		var place: Dictionary = (SetPlaces.of_episode(hand.open().dir).get(n, {}) as Dictionary).duplicate()
		place["x"] = snappedf(float(place.get("x", 0.0)) + by.x * 100.0, 0.5)
		place["z"] = snappedf(float(place.get("z", 0.0)) + by.y * 100.0, 0.5)
		var err := move(hand, n, place)
		hand.said.emit("Could not move it: " + err if not err.is_empty() else "%s moved." % n))
	at.add_child(plan)


# Each part a press, the one picked down, and "+ Part": one more, of the set's first material.
func _parts(name: String, thing: Dictionary, picked: Array, described: Dictionary, box: VBoxContainer) -> void:
	var parts := parts_of(thing)
	if not parts.is_empty():
		_line(box, "Its parts:")
		var flow := HFlowContainer.new()
		box.add_child(flow)
		for p: Dictionary in parts:
			var b := _button(flow, String(p["label"]), func() -> void: dock.inspect({"thing": name, "path": p["path"]}))
			b.toggle_mode = true
			b.button_pressed = p["path"] == picked
	var add := MenuButton.new()
	add.text = "+ Part ▾"
	add.flat = false
	add.tooltip_text = "Give the thing another part: a shape from those there are, 6 cm, at its middle - set its size and place in its rows."
	for shape: String in Props.SHAPES:
		add.get_popup().add_item(shape)
	add.get_popup().index_pressed.connect(func(k: int) -> void:
		var have: Array = (thing["parts"] as Array) if thing.get("parts") is Array else []
		var fresh := _fresh_part(add.get_popup().get_item_text(k), described)
		fresh["at"] = [0.0, 0.0, 0.0]
		if set_thing(name, [], "parts", have + [fresh]).is_empty():
			dock.inspect({"thing": name, "path": ["parts", have.size()]}))
	box.add_child(add)


static func _fresh_part(shape: String, described: Dictionary) -> Dictionary:
	var out := {"shape": shape, "size": FRESH.duplicate()}
	var materials := ThingByName.materials_of(described)
	if not materials.is_empty():
		out["material"] = materials[0]
	return out


## The parts of [param node], depth first, each `{label, path}`: named by its name, else its shape.
static func parts_of(node: Dictionary, path: Array = [], depth := 0) -> Array:
	var out: Array = []
	var parts: Array = node.get("parts", []) if node.get("parts") is Array else []
	for i in parts.size():
		if not (parts[i] is Dictionary) or depth > DEEPEST:
			continue
		var p: Dictionary = parts[i]
		var label := String(p.get("name", ""))
		out.append({"label": label if not label.is_empty() else String(p.get("shape", "part")), "path": path + ["parts", i]})
		out.append_array(parts_of(p, path + ["parts", i], depth + 1))
	return out


# "+ New thing", put at the middle to be dragged where it goes, and the show's eye let go of to look the set over.
func _more(box: Container, described: Dictionary) -> void:
	var row := HFlowContainer.new()
	box.add_child(row)
	_button(row, "+ New thing", func() -> void:
		var named := "new thing"
		var n := 2
		while ThingByName.index_of(described, named) >= 0:
			named = "new thing %d" % n
			n += 1
		var err := hand.change_map(SET, func(now: Dictionary) -> String:
			var things: Array = now.get("things", []) if now.get("things") is Array else []
			things.append({"name": named, "at": [0.0, 0.0], "parts": [_fresh_part("box", described)]})
			now["things"] = things
			return "")
		if err.is_empty():
			dock.inspect({"thing": named}))
	var up := await _set_shown(row)
	if bool(up.get("eye", false)):
		var look := CheckButton.new()
		look.text = "Free look"
		look.focus_mode = Control.FOCUS_NONE
		look.button_pressed = _free and bool(up["free"])
		look.tooltip_text = "Look the set over: drag with the right button on the show to turn about it, the wheel to draw in or out. Off, the show's own eye is back."
		look.toggled.connect(_let_go)
		row.add_child(look)


## Thing [param name]'s [param key] (at [param path] inside it: [] for the thing, a part's path for a part) set to [param value],
## null unset. "" written, else why not.
func set_thing(name: String, path: Array, key: String, value: Variant) -> String:
	return hand.change_map(SET, func(now: Dictionary) -> String: return ThingByName.set_field(now, name, path, key, value))


## Thing [param name] taken off the set. "" written, else why not.
func take_off(name: String) -> String:
	return hand.change_map(SET, func(now: Dictionary) -> String:
		var at := ThingByName.index_of(now, name)
		if at < 0:
			return "%s is not on the set" % name
		(now["things"] as Array).remove_at(at)
		return "")


# --- an agent asked, and what the pieces are made of -----------------------------------------------------------------------

# [param step]'s maker asked for a change of [param about] alone ([method EpisodeHand.ask]).
func _ask(box: Container, step: String, about: String) -> void:
	var ep := hand.open()
	var maker := ep.pipeline.by_of(step)
	if maker.is_empty():
		return
	var row := HBoxContainer.new()
	box.add_child(row)
	var note := LineEdit.new()
	note.placeholder_text = "What the %s should change about %s" % [maker, about]
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(note)
	var tip := ("The %s makes this step again from what stands, told your note about %s alone and to change nothing else. "
		+ "Spends the agent's quota; what stands plays until the new one lands.") % [maker, about]
	var rules := ep.pipeline.rules_of(ep, step)
	if not rules.is_empty():
		tip += " What the %s is always told is in rules/%s.md." % [maker, rules]
	row.add_child(Controls.button("Ask the %s" % maker, tip, func() -> void:
		var err := hand.ask(step, about, note.text)
		if err.is_empty():
			note.text = ""
		dock.say(err if not err.is_empty() else "Asked the %s about %s: what stands plays until the new one lands."
			% [maker, about])))


func _form(box: Container, fields: Dictionary, of: Dictionary, with: Dictionary, edited: Callable) -> void:
	var form := SchemaForm.new()
	form.show_fields(fields, of, {"extra": true}.merged(with))
	form.edited.connect(edited)
	box.add_child(form)


func _heading(box: Container, text: String) -> void:
	var l := Controls.label(text, 14)
	l.clip_text = true
	box.add_child(l)


func _line(box: Container, text: String) -> void:
	var l := Controls.words(text, 12)
	l.modulate = Color(1, 1, 1, 0.7)
	box.add_child(l)


func _button(box: Container, text: String, action: Callable) -> Button:
	var b := Controls.button(text, "", action)
	box.add_child(b)
	return b


# --- the stage ------------------------------------------------------------------------------------------------------------

## The timeline closed: the show's own eye back.
func close() -> void:
	dock = null
	if _free:
		_let_go(false)


var _free := false               # the show's eye is let go of, by the timeline's own button


# The show's eye let go of for a free look, or given back.
func _let_go(on: bool) -> void:
	_free = on
	ShowAsked.ask(ShowAsked.FREE, {"on": on})


# A free look turned by a right-drag and drawn in or out by the wheel; while the timeline is open, a click on the stage picks.
func _unhandled_input(event: InputEvent) -> void:
	var drag := event as InputEventMouseMotion
	var press := event as InputEventMouseButton
	if _free and drag != null and (drag.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
		ShowAsked.ask(ShowAsked.TURN, {"yaw": -drag.relative.x * 0.006, "pitch": -drag.relative.y * 0.006, "reach": 1.0})
		get_viewport().set_input_as_handled()
		return
	if press == null or not press.pressed:
		return
	if _free and press.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] \
			and StageLook.on_stage(get_viewport(), press.position):
		ShowAsked.ask(ShowAsked.TURN, {"yaw": 0.0, "pitch": 0.0,
			"reach": 0.9 if press.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1})
		get_viewport().set_input_as_handled()
		return
	if dock == null or press.button_index != MOUSE_BUTTON_LEFT or hand.open() == null:
		return
	var over := get_parent() as CanvasItem
	if over != null and not over.is_visible_in_tree():
		return
	Director.pick_then(press.position, func(hit: Dictionary) -> void:
		if not String(hit.get("thing", "")).is_empty() and is_inside_tree():
			get_viewport().set_input_as_handled()
			pick(String(hit["thing"]), String(hit.get("part", ""))))


## [param thing], and its [param part], shown in the open timeline's inspector. "" shown, else why not.
func pick(thing: String, part := "") -> String:
	if dock == null:
		return "open the timeline to inspect what is on the set"
	hand.said.emit("On the set: %s%s." % [thing, " - its %s" % part if not part.is_empty() and part != thing else ""])
	dock.inspect({"thing": thing, "part": part})
	return ""


## Thing [param thing] of the episode [param hand] holds moved to [param place] ([method SetPlaces.keep_in_episode]), and handed
## to the playing show, which moves it at once. "" done, else why not.
static func move(hand: EpisodeHand, thing: String, place: Dictionary) -> String:
	if hand.open() == null:
		return "no episode is open"
	var err := SetPlaces.keep_in_episode(hand.open().dir, thing, place)
	if err.is_empty():
		hand.live.call({"moved": SetPlaces.of_episode(hand.open().dir)})
	return err
