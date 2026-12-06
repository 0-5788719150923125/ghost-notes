extends RefCounted
class_name DesignChat

## DesignChat - a thing tuned with a designer in a conversation kept in a folder ([WriterChat]): the draft the designer changes
## through its tools, what it is doing now as a line, and each turn that ends landed by what is designed ([method _land]) - a
## delivery's ([DeliveryDesign]), a heard element's ([EnvironmentSoundDesign]), a sound effect's ([SoundDesign]), an ornament's
## or a texture's ([OrnamentDesign]). A design says what the designer sees ([method _read]) and is told ([method about]); this
## holds the conversation and the turn, which ends whoever holds it (the conversation follows its own turn, [method
## WriterChat.poll]): nothing polls a design.

## Something to show: a turn begun or ended, the designer at work, a version made.
signal changed

## The folder its conversation and versions are kept in.
var dir := ""
## The note's title, for what the designer is told.
var title := ""
var chat: WriterChat
## What is designed as the designer works on it, as text.
var draft := ""
## What the last turn went wrong with, "" for nothing.
var error := ""
## What the designer is doing now, as a line ("" between turns).
var doing := ""

var _from := {}                   # what is designed as it stood when the turn began
var _working := false


## The conversation kept in [param folder], told [param rules] (a `rules/` name), its tools made by [param tools]
## (`func(t: TextTools) -> Object`).
func _bind(folder: String, rules: String, tools: Callable) -> void:
	dir = folder
	chat = WriterChat.at(folder)
	chat.rules = rules
	chat.read_text = _read
	chat.apply = func(at: int, gone: int, s: String) -> void: draft = draft.substr(0, at) + s + draft.substr(at + gone)
	chat.about = about
	chat.toolset = tools
	chat.changed.connect(_on_chat)
	_working = chat.busy()


## Whether a turn is under way.
func busy() -> bool:
	return chat.busy() or _working


## The text the designer sees: the draft while a turn is under way, else what is designed as it stands. A design's own.
func _read() -> String:
	return draft


## What the designer is told it works on. A design's own.
func about() -> Dictionary:
	return {}


## The turn that ended landed: its draft, where it changed what is designed, kept. A design's own.
func _land() -> void:
	pass


func _on_chat() -> void:
	if chat.busy():
		_working = true
		var a := chat.activity()
		doing = a if not a.is_empty() else "the designer is at work"
		changed.emit()
		return
	if not _working:
		return
	_working = false
	doing = ""
	_land()
	changed.emit()


## The conversation's last turn, {} before the first.
func last_turn() -> Dictionary:
	return chat.turns.back() if not chat.turns.is_empty() else {}


## Who made a turn's change, in a few words: the agent and its model.
static func by_of(turn: Dictionary) -> String:
	var agent := String(turn.get("agent", ""))
	var model := String(turn.get("model", ""))
	return agent if model.is_empty() else "%s %s" % [agent, model]


## A bound as it is read: a whole number without its point.
static func _num(x: Variant) -> String:
	return str(int(x)) if float(x) == roundf(float(x)) else str(snappedf(float(x), 0.001))
