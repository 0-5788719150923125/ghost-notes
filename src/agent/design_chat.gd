extends RefCounted
class_name DesignChat

## DesignChat - a thing tuned with a designer in a conversation kept in a folder ([WriterChat]): the draft the designer changes
## through its tools, what it is doing now as a line, and each turn that ends landed by what is designed ([method _land]) - a
## delivery's ([DeliveryDesign]), a heard element's ([EnvironmentSoundDesign]), a sound effect's ([SoundDesign]), an ornament's
## or a texture's ([OrnamentDesign]). A design says what the designer sees ([method _read]) and is told ([method about]); this
## holds the conversation and the turn, which ends whoever holds it (the conversation follows its own turn, [method
## WriterChat.poll]): nothing polls a design.
##
## What the app asks of the designer of its own (a check once a thing is designed, a sound made from its words) goes to the quiet
## conversation beside the person's ([member aside], [method ask]), never shown in the Refine… a person opens.

## Something to show: a turn begun or ended, the designer at work, a version made.
signal changed

## The folder its conversation and versions are kept in.
var dir := ""
## The note's title, for what the designer is told.
var title := ""
## The conversation a person has with the designer (its Refine…).
var chat: WriterChat
## The app's quiet conversation beside it ([method WriterChat.aside]).
var aside: WriterChat
## What is designed as the designer works on it, as text.
var draft := ""
## What the last turn went wrong with, "" for nothing.
var error := ""
## What the designer is doing now, as a line ("" between turns).
var doing := ""
## The draft the designer last rendered to look at ({} before its first): its view shows it as it works ([method show_draft]).
var shown := {}

var _from := {}                   # what is designed as it stood when the turn began
var _working := false
var _talking: WriterChat = null   # the conversation whose turn is under way or ended last


## Draft [param d] rendered for the designer to look at: kept as [member shown], and [signal changed] told, so its view shows it.
func show_draft(d: Dictionary) -> void:
	shown = d.duplicate(true)
	changed.emit()


## The conversation kept in [param folder], told [param rules] (a `rules/` name), its tools made by [param tools]
## (`func(t: TextTools) -> Object`), answered by the note's [param role] ([NoteAgents]: its Designer, or for what is heard its
## Sound designer).
func _bind(folder: String, rules: String, tools: Callable, role := "designer") -> void:
	dir = folder
	chat = WriterChat.at(folder)
	chat.rules = rules
	chat.role = role
	chat.read_text = _read
	chat.apply = func(at: int, gone: int, s: String) -> void: draft = draft.substr(0, at) + s + draft.substr(at + gone)
	chat.about = about
	chat.toolset = tools
	chat.changed.connect(_on_chat)
	aside = chat.aside()
	aside.changed.connect(_on_chat)
	_talking = aside if aside.busy() else chat
	_working = chat.busy() or aside.busy()


## Whether a turn is under way, in either conversation.
func busy() -> bool:
	return chat.busy() or aside.busy() or _working


## [param message] the app sends of its own to [param pick] (`{agent, model, effort}`), in the quiet conversation ([member
## aside]): never in the one a person talks in, nor told what was said there. [param noted]: what a person reads of what asked
## for it where its work is kept. "" once sent, else why not.
func ask(message: String, pick: Dictionary, noted := "") -> String:
	return aside.send(message, pick, noted)


## The turn under way in either conversation given up.
func stop() -> void:
	chat.stop()
	aside.stop()


## Both conversations let go, as the design is ([method WriterChat.let_go]).
func let_go() -> void:
	chat.let_go()
	aside.let_go()


## The conversation whose turn is under way or ended last: the person's or the app's.
func talking() -> WriterChat:
	return _talking if _talking != null else chat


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
	var at: WriterChat = chat if chat.busy() else aside if aside.busy() else null
	if at != null:
		_talking = at
		_working = true
		var a := at.activity()
		doing = a if not a.is_empty() else "the designer is at work"
		changed.emit()
		return
	if not _working:
		return
	_working = false
	doing = ""
	_land()
	changed.emit()


## The last turn of the conversation that ran last ([method talking]), {} before the first.
func last_turn() -> Dictionary:
	var c := talking()
	return c.turns.back() if not c.turns.is_empty() else {}


## Who made a turn's change, in a few words: the agent and its model.
static func by_of(turn: Dictionary) -> String:
	var agent := String(turn.get("agent", ""))
	var model := String(turn.get("model", ""))
	return agent if model.is_empty() else "%s %s" % [agent, model]


## A bound as it is read: a whole number without its point.
static func _num(x: Variant) -> String:
	return str(int(x)) if float(x) == roundf(float(x)) else str(snappedf(float(x), 0.001))
