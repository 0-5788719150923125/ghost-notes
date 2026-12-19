extends RefCounted
class_name Asking

## Asking - what can be asked of somebody here who is not the app: words, a picture, a change talked over. The one place the
## framework asks. Whoever can do a thing registers how, by key, as the app starts; with nobody registered each question is
## answered "nobody here does that" and the app goes on: what would have been made so waits, to be filled by hand.
##
##     if Asking.offers("refine"):
##         var box: Control = Asking.ask("refine", [thing])
##
##     var id := Asking.jobs().submit({"kind": "text", "dir": folder, "prompt": words})   # "" where nobody takes it
##
## Test: tests/core/asking_unit.gd; tests/agent/no_agent_check.gd plays and makes a show with nobody registered.

## Why a thing asked for was not begun where nobody does it.
const NOBODY := "nobody here does that"
## The longest edge a picture is looked at (px): one larger is made smaller before it is shown to anybody.
const LOOK_EDGE := 1568


## Who takes jobs, one queue: a job is submitted, has a state until it ends, and its result is held until it is forgotten. This
## one takes none.
class Jobs extends RefCounted:
	## The id of the job [param _spec] began, "" where it was not taken.
	func submit(_spec: Dictionary) -> String:
		return ""

	## "queued", "running", "done", "failed"; "" for a job not held.
	func state(_id: String) -> String:
		return ""

	## `{ok, text, path, error}` of a job that ended; {} until then.
	func result(_id: String) -> Dictionary:
		return {}

	## What a job is doing now, a line.
	func activity(_id: String) -> String:
		return ""

	func cancel(_id: String) -> void:
		pass

	func forget(_id: String) -> void:
		pass

	## Notices what ended and starts what may: once a frame, by whoever waits outside the app's own loop.
	func pump() -> void:
		pass

	## Why no job is taken now, "" where one is.
	func closed() -> String:
		return NOBODY

	## Whether none is taken because this session keeps nothing.
	func read_only() -> bool:
		return true

	## A job under a key of its own, to its end: its result.
	func run(_key: String, _spec: Dictionary, _tools: Object = null, _said := Callable()) -> Dictionary:
		return {"ok": false, "error": NOBODY, "text": ""}

	func at_work(_key: String) -> bool:
		return false

	func line_of(_key: String) -> String:
		return ""

	func error_of(_key: String) -> String:
		return ""

	func give_up(_key: String) -> void:
		pass


static var _does := {}             # what can be asked for -> how (a Callable, or [path, method]: [method register_at])
static var _jobs: Jobs = Jobs.new()


## [param how] answers [param what] from now on ([method ask] hands it its arguments).
static func register(what: String, how: Callable) -> void:
	_does[what] = how


## Static [param method] of the script at [param path] answers [param what], the script compiled the first time it is asked: for
## one that names much of the app, which would otherwise all be compiled before the home screen is drawn.
static func register_at(what: String, path: String, method: StringName) -> void:
	_does[what] = [path, method]


## [param queue] takes the jobs from now on.
static func take_jobs(queue: Jobs) -> void:
	_jobs = queue


## Nobody registered any more, and no jobs taken.
static func clear() -> void:
	_does.clear()
	_jobs = Jobs.new()


## Whether somebody here does [param what]: a control that asks for it is shown only then.
static func offers(what: String) -> bool:
	return _does.has(what)


## What whoever does [param what] answers to [param with]; null where nobody does.
static func ask(what: String, with: Array = []) -> Variant:
	var how: Variant = _does.get(what)
	if how is Array:
		var at: Array = how
		return (load(String(at[0])) as GDScript).callv(at[1] as StringName, with)
	return (how as Callable).callv(with) if how is Callable else null


static func jobs() -> Jobs:
	return _jobs


## Who does the job [param role] for the note open, as a job's spec names them: `{agent, model,
## effort}`, each "" for nobody.
static func who(role: String) -> Dictionary:
	var picked: Variant = ask("who", [role])
	return picked if picked is Dictionary else {"agent": "", "model": "", "effort": ""}


## What whoever does [param what] says of [param with]; [param plain] where nobody does.
static func said(what: String, with: Array, plain := "") -> String:
	var words: Variant = ask(what, with)
	return String(words) if words is String else plain


## Who may be asked for a picture, by key, each as a person reads it; {} for nobody.
static func painters() -> Dictionary:
	var listed: Variant = ask("painters")
	return listed if listed is Dictionary else {}


## The one asked where none is named, "" for nobody.
static func first_painter() -> String:
	return String(painters().keys().front()) if not painters().is_empty() else ""


## Why [param key] paints nothing here, "" where it does.
static func no_painter(key: String) -> String:
	return said("no_painter", [key], NOBODY)


## The tools [param key] made of [param with] (then [param told] set on them) and put where whoever does a job in [param dir]
## reaches them: `{tools, url, looks}`, {} where nobody does. Given back by `put_away`, [tools, url].
static func at_hand(key: String, dir: String, with: Array, told := {}) -> Dictionary:
	var got: Variant = ask("at_hand", [key, dir, with, told])
	return got if got is Dictionary else {}
