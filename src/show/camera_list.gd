extends VBoxContainer
class_name CameraList

## CameraList - THE CAMERAS ([Cameras]), the panel the Camera card holds below its rows (`data/cards/camera.json`'s `panel`): a
## list, as the Props card lists props, of the cameras the format in use sees through - its sorts alone ([method Cameras.of]),
## and of them only those used ([method Cameras.seen]: kept, or registered by the show) - each an entry with its own settings, a
## Sway among them where it is held by a hand, in priority order (the higher in the list wins a moment both want; ↑ lifts one).
## Unset, the format has every sort of its own; an entry's × takes that sort off the list, save one the format always sees
## through (grayed, saying why). Kept in the card's block as `cameras` ([constant KEY]), every format's entries together: a list
## edited here leaves another format's as they are. The list is the Director's ([member ShowFeed.cameras]).
##
## A format whose cameras take turns ([method Cameras.turns_at]) lists them in no order of priority: each entry is a turn of the
## show, beginning where it says (its line), and "+ Add" offers each such sort again - as many turns as there are entries.

## What a show registers changed what it lists: its card shows itself again.
signal changed

## Its key of the card's block.
const KEY := "cameras"

var _head: Label
var _list: VBoxContainer
var _rows: EntryList
var _add: MenuButton
var _open := {}


func _init() -> void:
	add_theme_constant_override("separation", 4)
	_head = Label.new()
	_head.text = "Cameras"
	_head.tooltip_text = "The cameras this format sees through, the highest in the list winning a moment two of them want. Unset, it has every one of its own."
	_head.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_head)
	# ...+ Add under its heading, over the list: the list grows down
	_add = MenuButton.new()
	_add.text = "+ Add"
	_add.flat = false
	_add.tooltip_text = "Add a camera to the list."
	_add.get_popup().id_pressed.connect(_added)
	add_child(_add)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	add_child(_list)
	_rows = EntryList.new(_list)
	Director.cameras_seen_changed.connect(_seen)
	refresh()


func _seen() -> void:
	changed.emit()


## Whether the format in use has sorts of camera to list.
func shows() -> bool:
	return not Cameras.of(Director.resolved_format()).is_empty()


## The block's `cameras`: every format's entries, null for none.
func capture() -> Variant:
	return Director.cameras.duplicate(true) if not Director.cameras.is_empty() else null


## ...and back: [param v] the list (none where it is no list).
func apply(v: Variant) -> void:
	Director.set_cameras(v as Array if v is Array else [])
	refresh()


## The format in use's list as it stands: the note's, or every sort of the format dimmed where it has none - of the sorts the show
## up sees through.
func _cameras() -> Array:
	return Cameras.seen(Cameras.sanitize(Director.cameras, true, Director.resolved_format()), Director.cameras_seen)


## The sorts of format [param fmt] the show up sees through.
func _sorts(fmt: String) -> Array:
	return Cameras.seen(Cameras.of(fmt), Director.cameras_seen)


## The list drawn again.
func refresh() -> void:
	var fmt := Director.resolved_format()
	var sorts := _sorts(fmt)
	var any := not sorts.is_empty()
	_head.visible = any
	_head.tooltip_text = ("The cameras this format sees through, taking turns over the show, each from where its entry says. "
		+ "Unset, it has every one of its own.") if sorts.any(func(k: String) -> bool: return Cameras.takes_turns(k)) \
		else "The cameras this format sees through, the highest in the list winning a moment two of them want. Unset, it has every one of its own."
	_list.visible = any
	_add.visible = sorts.any(func(k: String) -> bool: return Cameras.kept(k).is_empty())
	var rows: Array[EntryList.Row] = []
	if not any:
		_rows.show_rows(rows)
		return
	var list := _cameras()
	for i in list.size():
		var of: Dictionary = list[i]
		var name := String(of["sort"])
		rows.append(EntryList.Row.new("%d:%s" % [i, name] if Cameras.takes_turns(name) else name,
			[i, of.duplicate(true), list.size(), _turn_line(of), Cameras.kept(name), _rises(list, i)], _entry.bind(list, i)))
	_rows.show_rows(rows)
	var pop := _add.get_popup()
	pop.clear()
	var keys := Cameras.REGISTRY.keys()
	for k in keys.size():
		if sorts.has(String(keys[k])) and (Cameras.rank(list, String(keys[k])) < 0 or Cameras.takes_turns(String(keys[k]))):
			pop.add_item(Registry.label(Cameras.REGISTRY, String(keys[k])), k)
			pop.set_item_tooltip(pop.item_count - 1, Registry.blurb(Cameras.REGISTRY, String(keys[k])))
	_add.disabled = pop.item_count == 0


## Whether camera [param i] of [param list] may be put before the one above it: neither takes turns nor is the format's to keep.
static func _rises(list: Array, i: int) -> bool:
	var sort := String(list[i]["sort"])
	return i > 0 and not Cameras.takes_turns(sort) and Cameras.kept(sort).is_empty() \
		and Cameras.kept(String(list[i - 1]["sort"])).is_empty()


func _entry(list: Array, i: int) -> EntryCard:
	var e: Dictionary = list[i]
	var sort := String(e["sort"])
	var turns := Cameras.takes_turns(sort)
	var en := Entry.new("%d:%s" % [i, sort] if turns else sort, Registry.label(Cameras.REGISTRY, sort),
		_turn_line(e) if turns else "", Registry.blurb(Cameras.REGISTRY, sort))
	var at := i
	en.remove = func() -> void: _set_list(_without(at))
	en.remove_tip = "Take this camera off the list."
	en.remove_off = Cameras.kept(sort)
	if en.remove_off.is_empty() and list.size() <= 1:
		en.remove_off = "A show keeps one camera at least."
	var form := SchemaForm.new()
	var rows := {}
	var values := {}
	var fields: Dictionary = Registry.field(Cameras.REGISTRY, sort, "fields", {})
	for k: Variant in fields:
		rows[k] = (fields[k] as Dictionary).duplicate()
		if e.has(k):
			values[k] = e[k]
	form.show_fields(rows, values)
	form.edited.connect(func(key: String, value: Variant) -> void:
		var l := _cameras()
		var d: Dictionary = l[at]
		if value == null:
			d.erase(key)
		else:
			d[key] = value
		_set_list(l))
	if not rows.is_empty():
		en.opens.append(form)
	if _rises(list, i):
		var up := Button.new()
		up.text = "↑ Before the one above"
		up.tooltip_text = "Give this camera the moments it and the one above both want."
		up.pressed.connect(func() -> void:
			var l := _cameras()
			var d: Variant = l[at]
			l.remove_at(at)
			l.insert(at - 1, d)
			_set_list(l))
		en.opens.append(up)
	return EntryCard.of(en, _open)


## What a turn-taking camera's entry says: where its turn begins, a moment of the show where its length is known, else a share of
## it, and how far either way it is drawn.
static func _turn_line(e: Dictionary) -> String:
	var from := Cameras.value(e, "from")
	var drawn := Cameras.value(e, "drawn")
	var length := Director.show_length()
	var at := Clock.text(from * length) if length > 0.0 else "%d%% in" % roundi(from * 100.0)
	var give := (Clock.text(drawn * length) if length > 0.0 else "%d%%" % roundi(drawn * 100.0)) if drawn > 0.0 else ""
	var line := ("Takes over at " + at) if from > 0.0 else "Sees the show from its start"
	return line + ((" ± " + give) if not give.is_empty() else "") + \
		(", flying in over %s s" % str(snappedf(Cameras.value(e, "glide"), 0.1)) if Cameras.value(e, "glide") > 0.0 else "")


func _without(i: int) -> Array:
	var l := _cameras()
	l.remove_at(i)
	return l


func _added(id: int) -> void:
	var l := _cameras()
	l.append({"sort": String(Cameras.REGISTRY.keys()[id])})
	_set_list(l)


## The format in use's list [param l], every other format's entries kept as they are, and so are its sorts the show up does not
## use (a game's dice, never listed on a reading's note, stay as they stood).
func _set_list(l: Array) -> void:
	var fmt := Director.resolved_format()
	var others := Director.cameras.filter(func(e: Dictionary) -> bool:
		return String(Registry.field(Cameras.REGISTRY, String(e.get("sort", "")), "format", "")) != fmt)
	var unseen := Cameras.sanitize(Director.cameras, true, fmt).filter(func(e: Dictionary) -> bool:
		return Cameras.seen([e], Director.cameras_seen).is_empty())
	Director.set_cameras(others + l + unseen)
	refresh()
