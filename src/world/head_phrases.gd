extends RefCounted
class_name HeadPhrases

## HeadPhrases - how the head a note's world is seen through moves: its show's phrases ([HeadBank]), designed by an agent for the
## show ([method Designing.head]), measured and put right, the ones before kept a version back - and the row of the Pipeline card
## that makes them.
##
## Test: tests/world/episode_locks_check.gd (a show with none has work for Generate).

## They were designed: the takes placed by them are said again.
signal designed_now

## What they are kept by, and the show they are designed for.
var kept_by := ""
var show := ""
## Why they could not be designed, the last time.
var error := ""


func _init(by: String, made_for: String) -> void:
	kept_by = by
	show = made_for


func designed() -> bool:
	return not HeadBank.read(kept_by).is_empty()


func busy() -> bool:
	return Designing.running.has(kept_by)


func stop() -> void:
	if busy():
		Designing.stop(kept_by)


## Designed, again where they were.
func design() -> void:
	if busy() or kept_by.is_empty():
		return
	error = ""
	var got: Dictionary = await Designing.head(kept_by, show, Asking.who("designer"))
	if got.has("error"):
		error = "" if Designing.STOPPED.has(got["error"]) else String(got["error"])
	else:
		designed_now.emit()


## Where they stand, on their row.
func tell(r: PipelineRow) -> void:
	var bank := HeadBank.read(kept_by)
	if busy():
		r.state = "running"
		r.said = String((Designing.running[kept_by] as Dictionary).get("line", ""))
	elif not error.is_empty():
		r.state = "failed"
		r.said = error
	else:
		r.state = "made" if not bank.is_empty() else "missing"
		r.said = "%d habits: %s" % [bank.size(), ", ".join(PackedStringArray(bank.map(func(p: Dictionary) -> String: return String(p["name"]))))] \
			if not bank.is_empty() else "How the creator's head moves: designed by an agent for the show, measured and put right."
	r.vars = {"made": not bank.is_empty()}
