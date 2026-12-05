extends OptionButton
class_name ActorPick

## ActorPick - the picker at the head of a card that works on a person of the [Actors] library: the people of its kind, then
## "New…", which asks a name and makes one ([ActorCard], [VoiceTrainingCard]).

## A person picked from the list, or just made: their id.
signal picked(id: String)
## A person made from "New…", after [signal picked] has opened them.
signal made(actor: ActorFolder)

var _kind := "actor"
var _words := {}
var _ids: Array = []              # each item's id: "" for the separator, "+new" for New…
var _filling := false
var _current := ""                # who the list was last filled with picked, and whether anyone was shown ([method fill])
var _shown := false


## Listing the people of [param kind] ([method Actors.list]) with [param words]: `{new, none, title, ask}` - the item that makes
## one, what it says with no one picked, the asking window's title and its question.
func _init(kind := "actor", words := {}) -> void:
	_kind = kind
	_words = words
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fit_to_longest_item = false
	clip_text = true
	focus_mode = Control.FOCUS_NONE
	item_selected.connect(_on_pick)


## The list filled again, [param current] picked where it is on it; nothing picked where [param shown] is false.
func fill(current: String, shown: bool) -> void:
	_current = current
	_shown = shown
	_filling = true
	clear()
	_ids = []
	for a: Variant in Actors.list(_kind):
		add_item(String(a["name"]))
		_ids.append(String(a["id"]))
		if String(a["id"]) == current:
			select(item_count - 1)
	add_separator()
	_ids.append("")
	add_item(String(_words.get("new", "New…")))
	_ids.append("+new")
	if not shown:
		select(-1)
		text = String(_words.get("none", "Pick one"))
	_filling = false


## The ids of the people listed, in order.
func ids() -> Array:
	return _ids.filter(func(id: String) -> bool: return not id.is_empty() and id != "+new")


func _on_pick(i: int) -> void:
	if _filling or i < 0 or i >= _ids.size():
		return
	var id := String(_ids[i])
	if id == "+new":
		_ask_name()
	elif not id.is_empty():
		picked.emit(id)


func _ask_name() -> void:
	var ask := ConfirmationDialog.new()
	ask.title = String(_words.get("title", "New"))
	var box := VBoxContainer.new()
	var l := Label.new()
	l.text = String(_words.get("ask", "Their name:"))
	box.add_child(l)
	var field := LineEdit.new()
	field.custom_minimum_size.x = 320
	box.add_child(field)
	ask.add_child(box)
	ask.ok_button_text = "Make"
	ask.confirmed.connect(func() -> void:
		var a := Actors.create(field.text, _kind)
		ask.queue_free()
		picked.emit(a.id)
		made.emit(a))
	ask.canceled.connect(func() -> void:
		ask.queue_free()
		fill(_current, _shown))
	add_child(ask)
	ask.popup_centered(Vector2i(380, 0))
	field.grab_focus()
