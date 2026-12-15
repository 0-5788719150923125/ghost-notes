extends RefCounted
class_name EpisodeHand

## EpisodeHand - what a person changes of the episode that is open: a step's file written by a hand ([method change]), recorded as
## theirs and locked, so nothing makes it again over them; what their row says follows from it made again ([method follows]); each
## change taken back, last first ([method undo]); and a step's maker asked for a change of one thing in it ([method ask]).
##
## Whoever shows the episode keeps one and hands it to whatever edits a part of it (its things, its air, its timeline), which then
## knows no card: it asks [method open] for the episode, writes through this, and hears [signal landed].
##
## Use: hand.change("acts", func() -> String: return ep.write_json("acts", acts)). Test: tests/note/episode_rows_unit.gd.

## A change of [param step] landed, [param err] "" where it was written, else why not.
signal landed(step: String, err: String)
## [param text] is for the person to read.
signal said(text: String)
## Something picked is to be shown where it can be changed: what it is, as whoever shows it reads it.
signal picked(what: Dictionary)

## How many changes can be taken back.
const UNDO_MOST := 50

## The episode that is open: `() -> Episode`, null while there is none.
var episode: Callable
## What makes it: `() -> ShowProducer`.
var producer: Callable
## Makes steps again: `(steps: Array, remake: bool, note: String)`.
var run: Callable
## Hands what changed of it to the playing show, which follows at once: `(what: Dictionary)`.
var live := func(_what: Dictionary) -> void: pass
## What its show is written from, the note's words: `() -> String`.
var brief := func() -> String: return ""
## The node its windows open over.
var host: Node

var _undo: Array = []            # {episode, step, digest}: the version before each change


func _init(opened: Callable, made_by := Callable(), runs := Callable(), over: Node = null) -> void:
	episode = opened
	producer = made_by
	run = runs
	host = over


## The episode that is open, null while there is none.
func open() -> Episode:
	return episode.call() if episode.is_valid() else null


func _maker() -> ShowProducer:
	return producer.call() if producer.is_valid() else null


## [param step] written by [param by] (`() -> String`, "" written), what stood remembered for [method undo], recorded as a hand's
## and kept. "" done, else why not.
func write(step: String, by: Callable) -> String:
	var ep := open()
	if ep == null:
		return "no episode is open"
	var before := ep.digest(step)
	var err := String(by.call())
	if not err.is_empty() or ep.digest(step) == before:
		return err
	if not before.is_empty():
		_remember(ep, step, before)
	var noted := ep.note_made(step, "hand")
	return noted if not noted.is_empty() else ep.set_kept(step, true)


## [method write], then what follows from it.
func change(step: String, by: Callable) -> String:
	var err := write(step, by)
	land(step, err)
	return err


## [param step] was changed ([param err] "" where it was written): what follows made again, and whoever listens told.
func land(step: String, err := "") -> void:
	if err.is_empty():
		follows(step)
	landed.emit(step, err)


## What [param step]'s row says is made again at once when a hand changes it (its `follows`): each of those made and not locked,
## while nothing is being made.
func follows(step: String) -> void:
	var ep := open()
	var maker := _maker()
	if ep == null or not run.is_valid() or (maker != null and (maker.running or maker.busy())):
		return
	var again := (ep.pipeline.said(step, "follows", []) as Array).filter(func(s: String) -> bool: return ep.has(s) and not ep.kept(s))
	if not again.is_empty():
		run.call(again, true, "")


## The map in [param step]'s file changed by [param how] (`(map: Dictionary) -> String`, "" for a change to keep) and written back
## whole.
func change_map(step: String, how: Callable) -> String:
	return change(step, func() -> String:
		var raw: Variant = open().read_json(step)
		if not (raw is Dictionary):
			return "%s is not made yet" % named(step)
		var of := (raw as Dictionary).duplicate(true)
		var err := String(how.call(of))
		return err if not err.is_empty() else open().write_json(step, of))


## The picture at [param path] over [param step]'s, as a PNG. "" done, else why not.
func picture(step: String, path: String) -> String:
	return change(step, func() -> String:
		var img := Image.load_from_file(path)
		if img == null or img.is_empty():
			return "%s is not a picture this can read" % path.get_file()
		var err := open().keep_version(step)
		if err.is_empty():
			err = Files.save_image(img, open().file_of(step))
		return err)


## What [param step] is called, in a line about it.
func named(step: String) -> String:
	var ep := open()
	return String(ep.pipeline.said(step, "label", step)).to_lower() if ep != null else step


func _remember(ep: Episode, step: String, digest: String) -> void:
	_undo.append({"episode": ep.dir, "step": step, "digest": digest})
	while _undo.size() > UNDO_MOST:
		_undo.pop_front()


## The last change taken back: the version it replaced put back, what it was kept a version back. `{step, error}`, `error` ""
## where done.
func undo() -> Dictionary:
	if _undo.is_empty():
		return {"step": "", "error": "nothing has been changed here yet"}
	var u: Dictionary = _undo.pop_back()
	var ep := open()
	var step := String(u["step"])
	if ep == null or String(u["episode"]) != ep.dir:
		return {"step": step, "error": "that change was made to another episode"}
	var kept := ep.versions(step)
	for i in range(kept.size() - 1, -1, -1):
		if String((kept[i] as Dictionary).get("digest", "")) == String(u["digest"]):
			var err := ep.restore(step, i)
			land(step, err)
			return {"step": step, "error": err}
	return {"step": step, "error": "what %s was is no longer kept" % named(step)}


## [param step]'s maker asked again for a change of [param about] alone, in the words of [param note]: what stands plays until the
## new one lands, and [method undo] puts it back. "" asked, else why not.
func ask(step: String, about: String, note: String) -> String:
	var ep := open()
	if note.strip_edges().is_empty():
		return "write what should change first"
	if ep == null or not ep.has(step):
		return "%s is not made yet" % step
	if Settings.is_read_only():
		return "this session is read-only"
	var before := ep.digest(step)
	if not before.is_empty():
		_remember(ep, step, before)
	var maker := _maker()
	if maker != null and maker.running:
		maker.stop()
	run.call([step], true, "About %s alone - change nothing else in it: %s" % [about, note.strip_edges()])
	return ""
