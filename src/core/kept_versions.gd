extends RefCounted
class_name KeptVersions

## KeptVersions - the versions of one thing kept in a folder of its own, one keeper for every kind (a delivery's spec, an
## environment's element): `versions.json`, `{versions: [{<key>: value, note, by, at}], used}` - each version the thing as it
## was then (under the kind's [member key]), the words that asked for it, who made it ("" a hand) and when. A version is kept,
## never deleted; which one the thing is now is [method of] (a thing changed by hand since is none of them), and the one last
## made or chosen is [method used].
##
## A kind is one keeper, made once where its library is: the key its value is kept under, what a version made by hand is called
## on a picker, and what is kept of a value ([member clean]: two values are the same version where what is kept of them reads
## the same, [method what]).
##
## Read once and held until its file changes ([method entry], [method Files.held]: written by any part, or by another program),
## so a worker may read it too; written whole by rename. The author's folders are written only from a session that may write the
## author's things ([method Files.authors_writable]); a test's own folder ([member root_aside]) from any.

const FILE := "versions.json"
## A test's own folder: what is kept under it is written whatever the session.
static var root_aside := ""
static var _aside := {}           # folder -> fields put where the session could not write them, held instead
static var _hashes := {}          # folder -> [its entry, {hash: index}]
static var _lock := Mutex.new()

## The field a version keeps its value under.
var key: String
## What a version made by hand is called on a picker.
var hand: String
## What is kept of a value: `(value: Dictionary) -> Dictionary`, {} where it is no value of this kind.
var clean: Callable


func _init(key_: String, hand_: String, clean_: Callable = Callable()) -> void:
	key = key_
	hand = hand_
	clean = clean_ if clean_.is_valid() else func(v: Dictionary) -> Dictionary: return v.duplicate(true)


## Whether versions may be written in [param dir].
static func writable(dir: String) -> bool:
	if not root_aside.is_empty() and ProjectSettings.globalize_path(dir).begins_with(ProjectSettings.globalize_path(root_aside)):
		return true
	return Files.authors_writable()


## A value as one text to tell two apart by: its JSON, keys sorted, numbers to the text's rounding.
static func what(value: Dictionary) -> String:
	return JSON.stringify(_rounded(value), "", true)


## What [param value] is, as a short hash of [method what]: what a note names a version by.
static func hash_of(value: Dictionary) -> String:
	return what(value).sha256_text().left(16)


static func _rounded(v: Variant) -> Variant:
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = _rounded(v[k])
		return out
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _rounded(x))
	if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
		return snappedf(float(v), 0.001)
	return v


## The versions kept in [param dir]: `{versions, used}` ({} for none). Read once and held until its file changes: SHARED, a
## caller that would change it duplicates it first.
static func entry(dir: String) -> Dictionary:
	var at := ProjectSettings.globalize_path(dir)
	_lock.lock()
	var aside: Variant = _aside.get(at)
	_lock.unlock()
	return aside if aside is Dictionary else Files.held(at.path_join(FILE), read_file)


## What is held aside let go: fields put where the session could not write them, and each folder's hashes. A test's own, at its
## end.
static func let_go() -> void:
	_lock.lock()
	_aside.clear()
	_hashes.clear()
	_lock.unlock()


## The entry in the file at [param path], {} where it keeps no versions.
static func read_file(path: String) -> Dictionary:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return j if j is Dictionary and (j as Dictionary).get("versions") is Array else {}


## The versions kept in [param dir], the first first: each `{<key>, note, by, at}`.
static func versions(dir: String) -> Array:
	return entry(dir).get("versions", []) as Array


## The version last made or chosen (0-based), -1 for none.
static func used(dir: String) -> int:
	var n := versions(dir).size()
	return clampi(int(entry(dir).get("used", n - 1)), 0, n - 1) if n > 0 else -1


## Version [param i] in a few words, as a picker lists it: its number, what asked for it and who made it.
func label_of(dir: String, i: int) -> String:
	var vs := versions(dir)
	if i < 0 or i >= vs.size():
		return ""
	var v: Dictionary = vs[i]
	var note := String(v.get("note", "")).replace("\n", " ")
	var by := String(v.get("by", ""))
	return "%d  ·  %s%s" % [i + 1, (note.left(48) + ("…" if note.length() > 48 else "")) if not note.is_empty() else hand,
		("  (%s)" % by) if not by.is_empty() else ""]


## What is kept of the version used now, {} for none.
func now(dir: String) -> Dictionary:
	var u := used(dir)
	return clean.call((versions(dir)[u] as Dictionary).get(key, {})) if u >= 0 else {}


## What is kept of the version of [param dir] whose hash is [param h] ([method hash_of]), {} for none. Each version's hash is
## worked out once, as its entry is read.
func by_hash(dir: String, h: String) -> Dictionary:
	var at := ProjectSettings.globalize_path(dir)
	var e := entry(dir)
	_lock.lock()
	var held: Array = _hashes.get(at, [])
	_lock.unlock()
	var vs: Array = e.get("versions", [])
	if held.is_empty() or not is_same(held[0], e):
		var by := {}
		for i in vs.size():
			# ...and by its hash as it was kept: a note names a version by what it was then, before what the shelf now
			# leaves out of one changed (a field moved to each note's own)
			var raw: Dictionary = (vs[i] as Dictionary).get(key, {})
			by[hash_of(clean.call(raw))] = i
			if not by.has(hash_of(raw)):
				by[hash_of(raw)] = i
		held = [e, by]
		_lock.lock()
		_hashes[at] = held
		_lock.unlock()
	var i := int((held[1] as Dictionary).get(h, -1))
	return clean.call((vs[i] as Dictionary).get(key, {})) if i >= 0 else {}


## Which version [param value] is (the one last made or chosen first), -1 where it is none of them.
func of(dir: String, value: Dictionary) -> int:
	var vs := versions(dir)
	var want := what(clean.call(value))
	var u := used(dir)
	if u >= 0 and what(clean.call((vs[u] as Dictionary).get(key, {}))) == want:
		return u
	for i in range(vs.size() - 1, -1, -1):
		if what(clean.call((vs[i] as Dictionary).get(key, {}))) == want:
			return i
	return -1


## [param value] kept as a new version in [param dir], asked for by [param note] and made by [param by] ("" a hand), and the one
## used from now: its index (one it is already is chosen again, not kept twice), -1 where it cannot be written.
func add(dir: String, value: Dictionary, note: String, by: String) -> int:
	var safe: Dictionary = clean.call(value)
	if not writable(dir) or safe.is_empty():
		return -1
	var e := entry(dir).duplicate(true)
	var vs: Array = e.get("versions", [])
	var was := of(dir, safe)
	if was >= 0:
		e["used"] = was
		return was if _write(dir, e) else -1
	vs.append({key: safe, "note": note.strip_edges().left(240), "by": by, "at": int(Time.get_unix_time_from_system())})
	e["versions"] = vs
	e["used"] = vs.size() - 1
	return vs.size() - 1 if _write(dir, e) else -1


## The version used now [param value] in place, as a hand moves its controls: written over while it is a hand's (a run of moves
## is one version), else kept as a new one. Its index, -1 where it cannot be written.
func set_hand(dir: String, value: Dictionary) -> int:
	var safe: Dictionary = clean.call(value)
	if not writable(dir) or safe.is_empty():
		return -1
	var u := used(dir)
	var e := entry(dir).duplicate(true)
	var vs: Array = e.get("versions", [])
	if u >= 0 and u == vs.size() - 1 and String((vs[u] as Dictionary).get("by", "")).is_empty() \
			and String((vs[u] as Dictionary).get("note", "")).is_empty():
		(vs[u] as Dictionary)[key] = safe
		(vs[u] as Dictionary)["at"] = int(Time.get_unix_time_from_system())
		e["versions"] = vs
		return u if _write(dir, e) else -1
	return add(dir, safe, "", "")


## Version [param i] of [param dir] the one used from now: what is kept of it, {} where there is no such version or it cannot be
## written.
func use(dir: String, i: int) -> Dictionary:
	var vs := versions(dir)
	if i < 0 or i >= vs.size() or not writable(dir):
		return {}
	var e := entry(dir).duplicate(true)
	e["used"] = i
	if not _write(dir, e):
		return {}
	return clean.call((vs[i] as Dictionary).get(key, {}))


## [param fields] laid over what [param dir] keeps beside its versions (a sound's words and level), or a whole entry kept before
## elsewhere: held at once, written where the session may write. Whether it was written.
static func put(dir: String, fields: Dictionary) -> bool:
	var e := entry(dir).duplicate(true)
	e.merge(fields, true)
	if not (e.get("versions") is Array):
		return false
	if writable(dir) and _write(dir, e):
		return true
	_lock.lock()
	_aside[ProjectSettings.globalize_path(dir)] = e
	_lock.unlock()
	return false


static func _write(dir: String, e: Dictionary) -> bool:
	var at := ProjectSettings.globalize_path(dir)
	if not Files.write_json(at.path_join(FILE), e).is_empty():
		return false
	_lock.lock()
	_aside.erase(at)
	_lock.unlock()
	return true
