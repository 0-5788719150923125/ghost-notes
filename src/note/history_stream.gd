extends RefCounted
class_name HistoryStream

## HistoryStream - what goes to git and comes back, as git reads and writes it: commits as a stream `git fast-import` takes whole
## ([method write]), and the texts `git cat-file --batch` answers with ([method read_batch]). Pure but for the one file written;
## both may be large, so call them on a worker.
##
## Test: tests/note/history_roll_unit.gd.

const BRANCH := "refs/heads/main"
## Who a commit is by, as git lists it, for each `by`.
const NAMES := {"hand": "You", "outside": "Another program", "generate": "Generate", "before": "Kept before"}


## [param commits] (`{at, by, said, kept, files: [{place, bytes}]}`, oldest first) written to the file [param path] as one stream,
## on what the branch holds where it [param grown] (there is something there already). "" done, else why not.
static func write(path: String, commits: Array, grown: bool) -> String:
	return Files.write_with(path, func(f: FileAccess) -> String:
		var first := true
		for c: Dictionary in commits:
			put(f, c, first and grown)
			first = false
		f.store_string("done\n")
		return "" if f.get_error() == OK else "the disk refused it")


## Commit [param c] written to [param f], on the branch as it stands where [param onto].
static func put(f: FileAccess, c: Dictionary, onto: bool) -> void:
	var by := String(c["by"])
	var at := float(c["at"])
	var words := message(String(c["said"]), String(c["kept"]), by, at).to_utf8_buffer()
	var name := String(NAMES.get(by, by.get_slice(" ", 1).get_slice("-", 0).capitalize()))
	f.store_string("commit %s\nauthor %s <%s> %d +0000\ncommitter Ghost Notes <%s> %d +0000\ndata %d\n" % [BRANCH, name,
		Git.ADDRESS, int(at), Git.ADDRESS, int(at), words.size()])
	f.store_buffer(words)
	if onto:
		f.store_string("from %s^0\n" % BRANCH)
	for s: Dictionary in c["files"]:
		var bytes: PackedByteArray = s["bytes"]
		f.store_string("M 100644 inline %s\ndata %d\n" % [quoted(String(s["place"])), bytes.size()])
		f.store_buffer(bytes)
		f.store_string("\n")
	f.store_string("\n")


## What a commit says: [param said] in a line, then the facts the lists are made of ([method HistoryRoll.facts_of]).
static func message(said: String, kept: String, by: String, at: float) -> String:
	return "%s\n\nKept: %s\nBy: %s\nAt: %d\n" % [line(said), kept, by, int(at * 1000.0)]


## [param text] as a commit's first line: one line, not long.
static func line(text: String) -> String:
	var t := " ".join(text.split("\n", false)).strip_edges()
	return t if t.length() <= 200 else t.left(199) + "…"


## [param place] as the stream names a file: as it is, or quoted where a character in it would end it.
static func quoted(place: String) -> String:
	if not (place.contains("\n") or place.contains("\"") or place.contains("\\")):
		return place
	return "\"%s\"" % place.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n")


## What `cat-file --batch` answered, [param bytes]: the name of each text it had -> the text.
static func read_batch(bytes: PackedByteArray) -> Dictionary:
	var out := {}
	var at := 0
	while at < bytes.size():
		var to := bytes.find(10, at)
		if to < 0:
			break
		var head := bytes.slice(at, to).get_string_from_ascii().split(" ")
		at = to + 1
		if head.size() != 3 or not head[2].is_valid_int():
			continue
		var n := int(head[2])
		out[head[0]] = bytes.slice(at, at + n).get_string_from_utf8()
		at += n + 1
	return out
