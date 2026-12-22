extends RefCounted
class_name TalkedOver

## TalkedOver - a conversation about a text: a person says what to change, and whoever is on the other end changes it. What the
## text is, how a change lands in it and what it is told are its owner's; who answers is whoever registered as `talk` ([Asking]).
## Where nobody did it is silent: nothing sent is taken, and a card shows no button for it ([method offered]).
##
##     var talk := TalkedOver.at(folder)
##     talk.read_text = text
##     talk.apply = splice

## A turn begun, gone on or ended.
signal changed

## The conversation's folder.
var dir := ""
## The text as it stands: `func() -> String`.
var read_text: Callable
## A change to land in it: `func(at: int, gone: int, put: String)`.
var apply: Callable
## The note's words, for a text beside them: `func() -> String`; unset for the words themselves.
var read_note: Callable
## What is worked on: `func() -> Dictionary`.
var about: Callable
## The rules it is told by (a `rules/` name).
var rules := "agents/refine"
## The note's role that answers it.
var role := "writer"
## What it works with beside the text: `func(text) -> Object`; unset, the text alone.
var toolset: Callable
## What is wrong with the text as it stands: `func(text: String) -> String`; unset, nothing is checked.
var check: Callable
## The most characters the text holds: a change past it is refused, never cut ([member TextTools.most]); 0 for no limit.
var most := 0
## Whether it may look things up on the web.
var web := false
var turns: Array = []
## The text as it was last seen on the other end, to tell it what a hand changed since.
var seen := ""
## Who was picked last for it: `{agent, model, effort}`, {} for nobody yet.
var pick := {}


## Whether somebody here talks a text over.
static func offered() -> bool:
	return Asking.offers("talk")


## The conversation kept in [param folder]; a silent one where nobody answers.
static func at(folder: String) -> TalkedOver:
	var here: Variant = Asking.ask("talk", [folder])
	if here is TalkedOver:
		return here
	var silent := TalkedOver.new()
	silent.dir = folder
	return silent


## The one going on in [param folder] now, null for none.
static func live(folder: String) -> TalkedOver:
	var here: Variant = Asking.ask("talk_live", [folder])
	return here if here is TalkedOver else null


## Every one going on now.
static func going_on() -> Array:
	var here: Variant = Asking.ask("talks")
	return here if here is Array else []


func busy() -> bool:
	return false


## What is being done for it now, a line.
func activity() -> String:
	return ""


## [param _message] said, to who [param _chosen] picks: "" or why it was not taken.
func send(_message: String, _chosen: Dictionary, _noted := "") -> String:
	return Asking.NOBODY


func stop() -> void:
	pass


func clear() -> void:
	pass


func poll() -> void:
	pass


## Kept in its folder: "" once written, else why not. A silent one has nothing to keep.
func save() -> String:
	return ""


func let_go() -> void:
	pass


## The app's own conversation beside a person's, never shown.
func aside() -> TalkedOver:
	return TalkedOver.new()


## The app's own turns in it, those [param _of] says, moved to its [method aside]: whether any were.
func set_aside(_of: Callable) -> bool:
	return false
