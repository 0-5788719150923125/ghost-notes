extends RefCounted
class_name ShowAway

## ShowAway - the show as it stands in another process, for the [Director] of one that plays none itself ([member Director.away]):
## what was last heard of it, and what is asked of it sent on. NOTHING HERE WAITS: a question whose answer is there alone
## ([method ask]) is answered when it comes, or never.
##
## Test: tests/app/stage_front_check.gd.

## The last heard: `attached`, `entry`, `elapsed`, `look`, `seed`, `scene` ([StageMain] says them all).
var state := {}
## `(word: StringName, what: Dictionary) -> int` - sent, its number back.
var send := Callable()
## The picture of it last shown here, null before the first: its own, to be copied by who keeps it.
var picture: Image = null
var _asked := {}


func attached() -> bool:
	return bool(state.get("attached", false))


## [param word] asked with [param what], [param done] (`(answer: Dictionary) -> void`) called once the answer comes.
func ask(word: StringName, what: Dictionary, done: Callable) -> void:
	_asked[int(send.call(word, what))] = done


## ...awaited: the answer, {} where none is to come.
func asked(word: StringName, what: Dictionary) -> Dictionary:
	var of := _One.new()
	ask(word, what, of.take)
	if not of.come:
		await of.came
	return of.answer


class _One:
	signal came
	var come := false
	var answer := {}

	func take(a: Dictionary) -> void:
		answer = a
		come = true
		came.emit()


## The answer to question [param n] came.
func answered(n: int, answer: Dictionary) -> void:
	var done: Callable = _asked.get(n, Callable())
	_asked.erase(n)
	if done.is_valid():
		done.call(answer)


## The other process is gone: what was asked of it is answered with nothing.
func lost() -> void:
	state = {}
	picture = null
	var left := _asked
	_asked = {}
	for done: Callable in left.values():
		if done.is_valid():
			done.call({})
