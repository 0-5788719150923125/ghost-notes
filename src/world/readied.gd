extends RefCounted
class_name Readied

## Readied - a picture that something is made ready for before it is painted: what is being done for each, why one stopped, and
## the asking ([Asking] `turnaround`, `turnaround_read`). With nobody to ask, nothing starts and it is said why.

static var _doing := {}          # key -> what is being done
static var _errors := {}         # key -> why it stopped


## Character [param name]'s turnaround [param image] (a picture row, [method References.pictures_of]) painted over its stand-in,
## what [param words] carry read by [param writer] where they never were. "" once started, else why not.
static func paint(image: Dictionary, name: String, words: String, writer := {}) -> String:
	var why: Variant = Asking.ask("turnaround", [image, name, words, writer])
	return String(why) if why is String else Asking.NOBODY


## What [param words] carry read again by [param writer], kept for them: "" once started, else why not. Done when [method working]
## is false for [param key].
static func read_again(key: String, name: String, words: String, writer := {}) -> String:
	var why: Variant = Asking.ask("turnaround_read", [key, name, words, writer])
	return String(why) if why is String else Asking.NOBODY


## Whether [param key]'s picture is being made ready to paint.
static func working(key: String) -> bool:
	return _doing.has(key)


## What is being done for it, "" when nothing.
static func doing(key: String) -> String:
	return String(_doing.get(key, ""))


## Why it stopped the last time, "" where it did not.
static func error_of(key: String) -> String:
	return String(_errors.get(key, ""))


## [param line] is being done for [param key] now.
static func say(key: String, line: String) -> void:
	_errors.erase(key)
	_doing[key] = line


## Nothing is done for [param key] any more; [param why] it stopped, "" where it ended well.
static func done(key: String, why := "") -> void:
	_doing.erase(key)
	if not why.is_empty():
		_errors[key] = why


## What stopped it for [param key], said while it goes on ending.
static func fail(key: String, why: String) -> void:
	_errors[key] = why
