extends RefCounted
class_name KeptSteps

## KeptSteps - an episode's steps, kept, never deleted, for every show that makes episodes a
## step at a time ([Episode]). Each step made is recorded in `steps.json` - who made it (a role, `code`, or a
## `hand`), when, a digest of its file and of each file it was made from ([method made_from]) - and whatever replaces
## or throws away a step's file first moves it a version back (`versions/<step>/vNNN/`, the newest [constant
## VERSIONS_KEPT]: [method keep_version], [method restore]). A step made from something changed since is stale
## ([method stale]): it still plays, and Generate makes it again unless it is kept ([method kept]) - its row's 🔒, or a
## file changed since it was made (a hand's edit). ⟳ makes one step again and throws nothing away: what was made from
## it goes stale.
##
## An episode made before records has none until it is first worked on ([method adopt]): every made step is recorded
## as it stands, and one whose file changed after its job ended is kept. Nothing is written by reading: a probe or a
## render never writes here.
##
## What an episode says of itself, which a show's episode answers: its folder ([member dir]), its steps in order
## ([method steps]), each one's file ([method file_of]) and the files that go with it ([method files_of]), what each
## is made from ([method needs], [method made_from]) and where its agent's job ran ([method job_dir]).

## The episode's folder, absolute.
var dir := ""


## Every step the episode makes, in the order it makes them.
func steps() -> Array:
	return []


## [param step]'s file, absolute - "" for no such step.
func file_of(_step: String) -> String:
	return ""


## A step exists when its file does: every write lands by rename, so a file that is there is whole.
func has(step: String) -> bool:
	var p := file_of(step)
	return not p.is_empty() and FileAccess.file_exists(p)


## The steps [param step] is made from.
func needs(_step: String) -> Array:
	return []


## The folder a step's agent job runs in - kept, with its prompt.
func job_dir(step: String) -> String:
	return dir.path_join("jobs").path_join(step.replace(":", "_"))


## The files [param step] is: its own, and what comes with it.
func files_of(step: String) -> Array:
	var p := file_of(step)
	return [] if p.is_empty() else [p]


## A version was put back: whatever the episode caches of its steps' files is forgotten.
func _changed() -> void:
	pass


const RECORD_FILE := "steps.json"
const VERSIONS_DIR := "versions"
const VERSIONS_KEPT := 5
## ...and of a step that is text, which takes no room: what Ctrl+Z walks (every state there has been is the history's, [History]).
const TEXT_KEPT := 40
## A file this much newer than its job's last file was changed after the job made it ([method adopt]).
const CHANGED_AFTER_S := 60
## A file modified this recently is hashed again, whatever the cache says ([method _digest_of]).
const FRESH_S := 2.0

var _record_stamp := "-"
var _record := {}
var _digests := {}       # path -> [mtime, size, sha256]


## What [param step]'s file is, as a sha256 - "" with none. Read again only when the file changes.
func digest(step: String) -> String:
	return _digest_of(file_of(step))


func _digest_of(p: String) -> String:
	if p.is_empty() or not FileAccess.file_exists(p):
		return ""
	var mt := FileAccess.get_modified_time(p)
	var size := FileAccess.get_size(p)
	var c: Array = _digests.get(p, [])
	# ...A file changed in the last seconds is read again: a modified time is whole seconds, so an edit within the same
	# second that keeps the size would read as the same file (thing_inspector_check).
	if c.size() == 3 and int(c[0]) == mt and int(c[1]) == size and Time.get_unix_time_from_system() - float(mt) > FRESH_S:
		return String(c[2])
	var sha := FileAccess.get_sha256(p)
	_digests[p] = [mt, size, sha]
	return sha




## What [param step] is made from, as it stands: each made step it needs -> its digest.
func made_from(step: String) -> Dictionary:
	var out := {}
	for n: Variant in needs(step):
		if has(String(n)):
			out[String(n)] = digest(String(n))
	return out


## Every step's record: step -> {by, at, digest, from, kept, versions}. {} before [method adopt].
func records() -> Dictionary:
	var p := dir.path_join(RECORD_FILE)
	var stamp := "%d|%d" % [FileAccess.get_modified_time(p), FileAccess.get_size(p)] if FileAccess.file_exists(p) else ""
	if stamp != _record_stamp:
		_record_stamp = stamp
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p)) if not stamp.is_empty() else null
		_record = (d as Dictionary).get("steps", {}) if d is Dictionary and (d as Dictionary).get("steps") is Dictionary else {}
	return _record


## [param step]'s record, {} for none.
func record(step: String) -> Dictionary:
	var r: Variant = records().get(step, {})
	return r if r is Dictionary else {}


func _write_records(all: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(dir)
	var err := _put(dir.path_join(RECORD_FILE), JSON.stringify({"steps": all}, "\t"))
	_record_stamp = "-"
	return err


## Written atomically: beside it, then renamed over.
static func _put(p: String, text: String) -> String:
	return Files.write_text(p, text)


## Records for an episode made before them: every made step as it stands, made from what stands now - kept where its
## file changed after its job ended. Once: an episode with records keeps them. "" done, else why not.
func adopt() -> String:
	if FileAccess.file_exists(dir.path_join(RECORD_FILE)) or not DirAccess.dir_exists_absolute(dir):
		return ""
	var all := {}
	for st: Variant in steps():
		var s := String(st)
		if has(s):
			all[s] = {"by": "", "at": FileAccess.get_modified_time(file_of(s)), "digest": digest(s), "from": made_from(s),
				"kept": _changed_after_job(s)}
	return _write_records(all)


func _changed_after_job(step: String) -> bool:
	var jd := job_dir(step)
	if not DirAccess.dir_exists_absolute(jd):
		return false
	var newest := 0
	for f in DirAccess.get_files_at(jd):
		newest = maxi(newest, FileAccess.get_modified_time(jd.path_join(f)))
	return newest > 0 and FileAccess.get_modified_time(file_of(step)) > newest + CHANGED_AFTER_S


## [param step] MADE, by [param by] (a role, `code`, `hand`), from [param from] (what it was made from when its making began,
## [method made_from]; now, when empty). Its 🔒 stays as it was. "" recorded, else why not.
func note_made(step: String, by: String, from := {}) -> String:
	adopt()
	var all := records().duplicate(true)
	var was: Dictionary = all.get(step, {}) if all.get(step) is Dictionary else {}
	all[step] = {"by": by, "at": int(Time.get_unix_time_from_system()), "digest": digest(step),
		"from": from if not from.is_empty() else made_from(step), "kept": bool(was.get("kept", false)),
		"versions": was.get("versions", [])}
	return _write_records(all)


## Whether [param step] is made from something that has changed since: a step it was made from stands now with another
## digest. A step with no record, or a need thrown away, is not stale: nothing says what it was made from.
func stale(step: String) -> bool:
	if not has(step):
		return false
	var from: Variant = record(step).get("from")
	if not (from is Dictionary):
		return false
	for n: Variant in from:
		if has(String(n)) and digest(String(n)) != String((from as Dictionary)[n]):
			return true
	return false


## Whether Generate passes [param step] by, stale or not: its 🔒 ([method set_kept]), or its file changed since made.
func kept(step: String) -> bool:
	var r := record(step)
	return bool(r.get("kept", false)) or changed_by_hand(step)


## Whether [param step]'s file is not what was made: changed since, by a hand or a tool outside the producer.
func changed_by_hand(step: String) -> bool:
	var was := String(record(step).get("digest", ""))
	return has(step) and not was.is_empty() and digest(step) != was


## The episode's files changed by [param edit] (`() -> String`, "" done) in a change that is no step's making (a person renamed in
## all of them): each record carried over to the files as they now stand, so a step stale before is stale after and no other
## is, and one changed by a hand still is. With [param whole] false only the steps a step was made from are carried, and what
## else it says it is made from (a page's own picture) is judged as it now stands. Keeping versions is [param edit]'s. "" done,
## else why not.
func carry_over(edit: Callable, whole := true) -> String:
	adopt()
	var digests := {}
	var made := {}
	for st: Variant in steps():
		digests[String(st)] = digest(String(st))
	for s: Variant in records():
		made[s] = made_from(String(s))
	var err := String(edit.call())
	_digests.clear()
	_changed()
	# ...read again: [param edit] may have kept versions, which are records too
	var all := records().duplicate(true)
	for s: Variant in all:
		if not (all[s] is Dictionary):
			continue
		var r: Dictionary = all[s]
		if digests.has(s) and String(r.get("digest", "")) == String(digests[s]):
			r["digest"] = digest(String(s))
		if not (r.get("from") is Dictionary):
			continue
		var from: Dictionary = r["from"]
		var now := made_from(String(s))
		for n: Variant in from.keys():
			# ...a step it was made from by that step's digest; anything else a step says it is made from, by what it says now
			if digests.has(n) and has(String(n)):
				if str(from[n]) == str(digests[n]):
					from[n] = digest(String(n))
			elif whole and made.has(s) and (made[s] as Dictionary).has(n) and str(from[n]) == str(made[s][n]) and now.has(n):
				from[n] = now[n]
	var wrote := _write_records(all)
	return err if not err.is_empty() else wrote


## [param step] kept ([param on]) or given back to Generate - and then, changed by a hand, taken as it is now. "" written.
func set_kept(step: String, on: bool) -> String:
	adopt()
	var all := records().duplicate(true)
	var r: Dictionary = all.get(step, {}) if all.get(step) is Dictionary else {}
	r["kept"] = on
	if not on and has(step):
		r["digest"] = digest(step)
	all[step] = r
	return _write_records(all)


## Whether [param step] is made by hand: a person makes it, never an agent unasked - Generate
## passes it by, made or not, and its row says it waits. A ⟳ still hands it to its agent, and what the agent makes is
## the agent's ([method note_made] drops the mark).
func by_hand(step: String) -> bool:
	return bool(record(step).get("hand", false))


## [param step] marked made by hand ([param on]) or given back to its agent. "" written.
func set_by_hand(step: String, on: bool) -> String:
	adopt()
	var all := records().duplicate(true)
	var r: Dictionary = all.get(step, {}) if all.get(step) is Dictionary else {}
	r["hand"] = on
	all[step] = r
	return _write_records(all)


## [param step]'s files a version back, as they stand - copied, or moved with [param move] (what throws it away). The same as the
## newest version already kept is not kept twice; past [constant VERSIONS_KEPT] ([constant TEXT_KEPT] for text) the oldest goes.
## "" kept or nothing to keep.
func keep_version(step: String, move := false) -> String:
	if not has(step):
		return ""
	adopt()
	var all := records().duplicate(true)
	var r: Dictionary = all.get(step, {}) if all.get(step) is Dictionary else {}
	var list: Array = (r.get("versions", []) as Array).duplicate()
	var now := digest(step)
	var base := dir.path_join(VERSIONS_DIR).path_join(step.replace(":", "_"))
	if not list.is_empty() and String((list.back() as Dictionary).get("digest", "")) == now \
			and DirAccess.dir_exists_absolute(base.path_join(String((list.back() as Dictionary).get("dir", "")))):
		if move:
			for f: Variant in files_of(step):
				Files.remove(String(f))
		return ""
	var n := 1
	for v: Variant in list:
		n = maxi(n, int(String((v as Dictionary).get("dir", "v0")).trim_prefix("v")) + 1)
	var name := "v%03d" % n
	DirAccess.make_dir_recursive_absolute(base.path_join(name))
	for f: Variant in files_of(step):
		var src := String(f)
		if not FileAccess.file_exists(src):
			continue
		var dst := base.path_join(name).path_join(src.get_file())
		var err := ("" if DirAccess.rename_absolute(src, dst) == OK else "could not move it") if move else Files.copy(src, dst)
		if not err.is_empty():
			return "could not keep %s a version back (%s)" % [src.get_file(), err]
	list.append({"dir": name, "digest": now, "by": String(r.get("by", "")), "at": int(r.get("at", 0)), "from": r.get("from", {})})
	while list.size() > (TEXT_KEPT if is_text(step) else VERSIONS_KEPT):
		Files.remove_tree(base.path_join(String((list.pop_front() as Dictionary).get("dir", ""))))
	r["versions"] = list
	all[step] = r
	return _write_records(all)


## Is [param step] words alone, its every state kept by the history ([HistorySources])?
func is_text(step: String) -> bool:
	return file_of(step).get_extension().to_lower() in ["md", "txt", "json"]


## The text step whose file in the episode's folder is [param file] made to say [param text]: what stood goes a version back, the
## new words are kept as a hand's, and nothing made from them goes stale for it alone. Its step's name is [method step_in].
## "" done, else why not.
func put_text(file: String, text: String) -> String:
	var step := step_in(file)
	if step.is_empty() or not is_text(step):
		return "%s is no step of this episode now" % file
	var err := keep_version(step)
	if not err.is_empty():
		return err
	return carry_over(func() -> String: return Files.write_text(dir.path_join(file), text))


## The step whose file in the episode's folder is [param file], "" for none.
func step_in(file: String) -> String:
	for s: Variant in steps() + records().keys():
		if file_of(String(s)).get_file() == file:
			return String(s)
	return ""


## [param step]'s versions kept, oldest first: [{dir, digest, by, at, from}] whose folder is there.
func versions(step: String) -> Array:
	var base := dir.path_join(VERSIONS_DIR).path_join(step.replace(":", "_"))
	return (record(step).get("versions", []) as Array).filter(func(v: Variant) -> bool:
		return v is Dictionary and DirAccess.dir_exists_absolute(base.path_join(String((v as Dictionary).get("dir", "")))))


## Version [param i] of [param step] put back ([method versions]): what stands goes a version back first, and the one
## put back is kept (a person chose it), made from what it was made from. "" done, else why not.
func restore(step: String, i: int) -> String:
	var list := versions(step)
	if i < 0 or i >= list.size():
		return "there is no version %d of %s" % [i + 1, step]
	var v: Dictionary = list[i]
	var src := dir.path_join(VERSIONS_DIR).path_join(step.replace(":", "_")).path_join(String(v["dir"]))
	var err := keep_version(step)
	if not err.is_empty():
		return err
	for f in DirAccess.get_files_at(src):
		var dst := dir.path_join(String(f))
		if not Files.copy(src.path_join(String(f)), dst).is_empty():
			return "could not put %s back" % String(f)
	var all := records().duplicate(true)
	var r: Dictionary = all.get(step, {}) if all.get(step) is Dictionary else {}
	r.merge({"by": String(v.get("by", "")), "at": int(v.get("at", 0)), "digest": digest(step), "from": v.get("from", {}),
		"kept": true}, true)
	all[step] = r
	_changed()
	return _write_records(all)


## Every step's versions, newest first, for a list to put one back from: `[{at, said, key: [step, i], id, text}]` - `id` the
## version's own (`step/vNNN`), the same while older ones go, `text` whether the step is words ([method is_text]) - [param
## name_of] (`(step) -> String`) naming a step as its card does.
func step_versions(name_of := Callable()) -> Array:
	var out: Array = []
	# (every step with a record - what keeps its versions - whether or not the plan lists it now)
	for st: Variant in records():
		var s := String(st)
		var vs := versions(s)
		for i in vs.size():
			var v: Dictionary = vs[i]
			var by := String(v.get("by", ""))
			var who := "yours" if by == "hand" else ("made by the %s" % by if not by.is_empty() and by != "code" else "as it was")
			out.append({"at": float(v.get("at", 0)), "key": [s, i], "id": "%s/%s" % [s, String(v.get("dir", ""))],
				"text": is_text(s),
				"said": "%s, %s" % [String(name_of.call(s)) if name_of.is_valid() else s, who]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) > float(b["at"]))
	return out
