extends RefCounted
class_name FeedbackFile

## FeedbackFile - the one writer of feedback records: `NNNN.json` (the record, its `query` the words) and its pictures
## (`NNNN.png`, then `NNNN.2.png`...) in `res://feedback/` in the editor, `user://feedback/` in an exported app ([method dir]).
## The feedback console writes what a person says through it, and an agent's `report` tool what an agent could not do
## ([AgentTools]); each record written is told on [method feed], so the feedback browser lists it at once.
##
## What agents would have had different ([method suggest]) is one list beside the records, SUGGESTIONS, a paragraph each, the
## newest last: read together, what many of them say is what to change.
##
## EVERY TEST IS READ-ONLY: a process that may not write the author's files writes no record unless a test has pointed [member
## root] at a folder of its own.
##
## Test: tests/agent/agent_tools_check.gd (an agent's report), tests/app/feedback_ask_check.gd (the console's).

## The most pictures one record keeps.
const PICTURES_MOST := 4
const SUGGESTIONS := "suggestions.md"

## Where records are written, for a test: a folder of its own. "" is the app's.
static var root := ""
static var _feed: Feed = null


## Tells that a record was written ([signal written]).
class Feed extends RefCounted:
	## Record [param index] written, [param query] its words, [param stem] its path without an extension.
	signal written(index: int, query: String, stem: String)


## The feed that says a record was written.
static func feed() -> Feed:
	if _feed == null:
		_feed = Feed.new()
	return _feed


## The folder records are written in.
static func dir() -> String:
	if not root.is_empty():
		return root
	return "res://feedback" if OS.has_feature("editor") else "user://feedback"


## Whether records may be written in [param folder] ("" the app's, [method dir]): a folder of a test's own, or a process that may
## write the author's files.
static func writable(folder := "") -> bool:
	return not root.is_empty() or (not folder.is_empty() and folder != dir()) or Files.authors_writable()


## [param record] (JSON-ready, its `query` the words) kept as the next record in [param folder] ("" the app's, [method dir]) with
## [param pictures] (the first [constant PICTURES_MOST]): its number, -1 where it could not be written. The record is given its
## `index` and its pictures' file names (`screenshot`, the first, and `screenshots`, every one). Told on [method feed] where
## [param tell]: the console tells of its own.
static func write(record: Dictionary, pictures: Array = [], folder := "", tell := true) -> int:
	if not writable(folder):
		return -1
	var into := folder if not folder.is_empty() else dir()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(into))
	var n := next_index(into)
	var stem := "%s/%04d" % [into, n]
	var shots := PackedStringArray()
	for im: Variant in pictures:
		if shots.size() >= PICTURES_MOST or not (im is Image) or (im as Image).is_empty():
			continue
		var file := "%04d.png" % n if shots.is_empty() else "%04d.%d.png" % [n, shots.size() + 1]
		if Files.save_image(im as Image, "%s/%s" % [into, file]).is_empty():
			shots.append(file)
	var out := record.duplicate(true)
	out["index"] = n
	if not shots.is_empty():
		out["screenshot"] = shots[0]
		out["screenshots"] = Array(shots)
	if not Files.write_text(stem + ".json", JSON.stringify(out, "\t")).is_empty():
		return -1
	if tell:
		feed().written.emit(n, String(out.get("query", "")), stem)
	return n


## [param what] kept in the list of suggestions, said by the job of [param by] (its toolset) in folder [param job] after [param
## calls] calls. Whether it was.
static func suggest(what: String, by: String, job: String, calls: int, folder := "") -> bool:
	if not writable(folder):
		return false
	var into := folder if not folder.is_empty() else dir()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(into))
	var path := into.path_join(SUGGESTIONS)
	var kept := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) \
		else "# What agents would have had different\n"
	return Files.write_text(path, "%s\n**%s**, %s, %d calls, `%s`: %s\n" % [kept, by if not by.is_empty() else "an agent",
		Time.get_datetime_string_from_system(false, true).left(16), calls, ProjectSettings.globalize_path(job), what]).is_empty()


## The number the next record in [param folder] ("" the app's) takes: one past the highest `NNNN.json` kept (1 for none), so
## records add up across sessions.
static func next_index(folder := "") -> int:
	var best := 0
	for fn: String in DirAccess.get_files_at(folder if not folder.is_empty() else dir()):
		if fn.ends_with(".json") and fn.get_basename().is_valid_int():
			best = maxi(best, int(fn.get_basename()))
	return best + 1


## Every file of record [param stem] (its path without an extension) beside the record itself: its extra pictures
## (`NNNN.2.png`...) and their import files.
static func pictures_of(stem: String) -> PackedStringArray:
	var out := PackedStringArray()
	for i in range(2, PICTURES_MOST + 1):
		out.append("%s.%d.png" % [stem, i])
		out.append("%s.%d.png.import" % [stem, i])
	return out
