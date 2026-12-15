extends RefCounted
class_name StepAsker

## StepAsker - how the steps of a show ([ShowProducer]) that somebody else makes are asked of them: words, or a picture. This one
## has nobody to ask: such a step waits, said on its row, until a person writes its file, and everything made from it goes on
## from that. Whoever can be asked registers as `steps` ([Asking]).
##
## Test: tests/agent/no_agent_check.gd.

var _of: WeakRef
## The show it asks for.
var show: ShowProducer:
	get: return _of.get_ref()


func _init(of: ShowProducer) -> void:
	_of = weakref(of)


## The one for [param of]: whoever is registered, else nobody.
static func for_show(of: ShowProducer) -> StepAsker:
	var here: Variant = Asking.ask("steps", [of])
	return here if here is StepAsker else StepAsker.new(of)


## Whether anybody here makes a step asked for.
func takes() -> bool:
	return false


## [param step] asked of a writer; what its row says `stands` in its place is kept, whoever is here.
func ask_for(step: String) -> void:
	show._hand(step)
	if not show._stood(step):
		show.left(step)


## Picture [param _prompt] asked of a painter for [param _step], beside [param _refs]; [param _target]: where it goes, the step's
## own file unless given.
func paint(step: String, _prompt: String, _refs: Array, _target := "") -> void:
	show.left(step)


## Where a painter asked for [param _step] is told to leave its picture.
func left_at(_step: String) -> String:
	return ""


## A job of [param _step] ended with [param _res]: whether what came of it was kept.
func land(_step: String, _res: Dictionary) -> bool:
	return false


## What whoever makes [param _step] is doing.
func activity(_step: String) -> String:
	return ""


## The pictures whoever makes [param _step] has looked at, and may in all: `[used, most]`, [] for none.
func looks_of(_step: String) -> Array:
	return []


## Whether a draft of [param _step] left part way can be gone on with ([method resume]).
func can_resume(_step: String) -> bool:
	return false


## What there is of it to go on with, {} for nothing.
func resumes(_step: String) -> Dictionary:
	return {}


func resume(_step: String) -> String:
	return Asking.NOBODY


## [param _step]'s making begins afresh: "" or why it cannot.
func begins(_step: String) -> String:
	return ""


## [param _step] is made: nothing of its draft is kept.
func ended(_step: String) -> void:
	pass


## The run stopped: nothing is asked any more.
func stop() -> void:
	pass


## [param _step], made already, changed as [param _words] say by who [param _pick] chooses; [param _said] (`(line, id)`) hears how
## it goes. "" kept, else why not.
func reworked(_step: String, _words: String, _pick: Dictionary, _said := Callable()) -> String:
	return Asking.NOBODY
