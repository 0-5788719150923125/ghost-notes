extends Node
class_name QuietSave

## QuietSave - the autosave for words kept anywhere but a note's own file: what [member read] gives is written by [member write]
## a quiet period after it last changed ([constant QUIET_MS], the note's own words' too, [constant DocSource.AUTOSAVE_MS]), and a
## [SaveMark] shows it: turning while a change waits, a flash once it is written, amber where the write was refused (its reason
## the tooltip, and [member refused]). A refusal waits for the next change. [method flush] writes what waits at once: a window
## closing.
##
## Polled, as [DocSource] polls: its owner sets [member read] and [member write], and [method took] once what is on screen is
## what is kept (as it is opened, and after a write that changed it).

## A change is in, verified by its writer.
signal written
## [method save_state] changed.
signal save_changed

## () -> String: the words as they stand on screen.
var read := Callable()
## (text: String) -> String: the words written where they are kept, "" when they were, else why not.
var write := Callable()
## Where they are kept, for the tooltip ("the episode's script").
var where := ""
## Why the last write was refused, "" for none.
var refused := ""

## How long the words must stop changing before they are written (ms); how often they are looked at.
const QUIET_MS := 1200
const POLL_MS := 250

var _kept := ""
var _seen := ""
var _settled_ms := 0
var _polled_ms := 0
var _failed_on := ""
var _said := ""
var _written_clock := ""


## [param text] is what is kept now: nothing waits.
func took(text: String) -> void:
	_kept = text
	_seen = text
	_failed_on = ""
	refused = ""
	_moved()


## "pending" (a change waits for its quiet period), "failed" (its write was refused) or "saved" - the [SaveMark]'s.
func save_state() -> String:
	if not refused.is_empty():
		return "failed"
	return "pending" if read.is_valid() and String(read.call()) != _kept else "saved"


## [method save_state] in a sentence: the [SaveMark]'s tooltip.
func save_tip() -> String:
	match save_state():
		"pending":
			return "Saving %s a moment after you stop." % where
		"failed":
			return "Not saved: %s" % refused
	if _written_clock.is_empty():
		return "Saved: %s holds what is here." % where.capitalize()
	return "Saved in %s - last written at %s." % [where, _written_clock]


## What waits written now, without its quiet period: true where nothing waits after.
func flush() -> bool:
	if not read.is_valid():
		return true
	var text := String(read.call())
	if text == _kept:
		return true
	_write(text)
	return refused.is_empty()


func _process(_delta: float) -> void:
	if not read.is_valid() or not write.is_valid():
		return
	var now := Time.get_ticks_msec()
	if now - _polled_ms < POLL_MS:
		return
	_polled_ms = now
	var text := String(read.call())
	if text != _seen:
		_seen = text
		_settled_ms = now
		if not refused.is_empty() and text != _failed_on:
			refused = ""
		_moved()
		return
	if text == _kept or text == _failed_on or now - _settled_ms < QUIET_MS:
		return
	_write(text)


func _write(text: String) -> void:
	var err := String(write.call(text))
	if err.is_empty():
		_kept = text
		_failed_on = ""
		refused = ""
		_written_clock = Time.get_time_string_from_system().left(5)
		_moved()
		written.emit()
		return
	_failed_on = text
	refused = err
	_moved()


func _moved() -> void:
	var s := save_state()
	if s != _said:
		_said = s
		save_changed.emit()
