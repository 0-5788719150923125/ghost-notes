extends "res://tests/check_case.gd"

## build_left_check - a format let go of while a worker builds it ([method Format.release], [method Format.retire]), and the words
## a building format is not handed. It holds:
##
## - THE APP'S THREAD NEVER WAITS FOR A BUILD NOBODY WILL SEE: let go of mid-build, the call is back with the worker still at it,
##   each part told at once (`build_left`), its teardown kept until the worker is done; then each part is let go once and the
##   format frees itself, whoever held it having let go of it twice (controls: one not being built is let go at the call, and one
##   whose build is done);
## - the words heard reach no part while a worker builds it, and all of them once it is back.
##
##   godot --headless --path . --script tests/format/build_left_check.gd


class Told extends FormatPart:
	var log: PackedStringArray = []

	func release() -> void:
		log.append("release")

	func build_left() -> void:
		log.append("left")

	func take_words(words: Array, _again: bool) -> void:
		log.append("words %d" % words.size())


class Heard extends Node:
	var words: Array = [1, 2, 3]
	var document := {}


func _initialize() -> void:
	_run.call_deferred()


func _made() -> Format:
	var f := Format.new()
	var p := Told.new()
	p.format = f
	f.parts.append(p)
	f.add_child(p)
	root.add_child(f)
	return f


func _run() -> void:
	var go := Semaphore.new()
	var f := _made()
	var log: PackedStringArray = (f.parts[0] as Told).log
	f.build_away(func() -> void: go.wait(), "a build held")
	f.release()
	log = (f.parts[0] as Told).log
	_ok(f.building() and not f.built() and f.given_up and log == PackedStringArray(["left"]),
		"let go of mid-build: back with the worker still at it, its parts told, none torn down (%s)" % ", ".join(log))
	f.retire()
	await process_frame
	await process_frame
	_ok(is_instance_valid(f) and (f.parts[0] as Told).log.size() == 1, "...let go of again, it stands until the worker is done")
	var said := [PackedStringArray()]
	(f.parts[0] as Told).tree_exiting.connect(func() -> void: said[0] = (f.parts[0] as Told).log)
	go.post()
	for i in 200:
		await process_frame
		if not is_instance_valid(f):
			break
	_ok(not is_instance_valid(f) and said[0] == PackedStringArray(["left", "release"]),
		"...then each part is let go once and it frees itself (%s)" % ", ".join(said[0]))

	var still := _made()
	still.release()
	_ok(not still.given_up and (still.parts[0] as Told).log == PackedStringArray(["release"]),
		"control: one not being built is let go at the call")
	still.retire()
	await process_frame
	await process_frame
	_ok(not is_instance_valid(still), "...and freed by it")

	var done := _made()
	var heard := Heard.new()
	root.add_child(heard)
	done._words_of = heard
	done.build_away(func() -> void: go.wait(), "a build held")
	done.advance(null, 0.0, 1.0)
	var before := (done.parts[0] as Told).log.duplicate()
	go.post()
	while not done.built():
		await process_frame
	done.settle_away()
	done.advance(null, 0.0, 1.0)
	_ok(before.is_empty() and (done.parts[0] as Told).log == PackedStringArray(["words 3"]),
		"the words heard wait for a build, and come whole once it is back (%s)" % ", ".join((done.parts[0] as Told).log))
	done.build_away(func() -> void: pass, "a build soon done")
	while not done.built():
		await process_frame
	done.retire()
	_ok(not done.given_up, "control: one whose build is done is let go at the call")
	heard.queue_free()
	for i in 5:
		await process_frame
	print("build_left_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)
