extends RefCounted
class_name KeptStages

## KeptStages - slow work written as a chain of stages, each kept on the disk under a key of what it was made from, so that what
## has not changed is opened and only what has, with all that reads it, is worked again: whatever opened it last, this start of
## the app or another, for this thing or one that shares a piece with it.
##
##   var g := KeptStages.new("user://cache/things", code)            # code: CodeStamp's, "" where nothing may be kept
##   g.add("land", ["land", spec, seed], [], func(_v: Dictionary) -> Variant: return Land.of(spec, seed))
##   g.add("trees", ["trees", row], ["land"], func(v: Dictionary) -> Variant: return plant(row, v["land"]))
##   var got := g.run(["trees"])                                     # a worker's: {"trees": ...}, {} where it was given up
##   if KeptStages.writable():                                       # the app's thread's to ask, once what it made is shown
##       WorkerThreadPool.add_task(g.keep)
##
## A STAGE'S KEY IS WHAT IT SAYS IT IS MADE FROM ([param from], plain data: name its kind in it), the code, and the keys of the
## stages it reads: its name is this graph's own, so two things that share a stage share its file. A stage may read nothing it
## does not say: what cannot be told for sure is said whole.
##
## Only what is asked for is made, and what it reads only if it must be: a stage found on the disk asks for none of its own. They
## run side by side as what they read is ready, on as many threads as there is room for ([method room]: half the cores at most,
## for all of them together), so a stage is a pure function: it changes nothing it reads, and what it makes is the same whatever
## ran first. One cheaper to make than to open is added with `kept` false.
##
## The file is whole or not there ([method Files.write_with]), its bytes' digest before them: one that does not match is made
## again. Nobody waits for another: two that want one stage at once both make it, and the last written stands. The files used last
## are kept, up to [member most]. A read-only session may read them and keeps none ([method writable]).
##
## A value is plain data, or is told as plain data by [member told] and made again by [member made_again].
##
## Test: tests/platform/kept_stages_unit.gd.

const TAIL := ".kept"
const MAGIC := 0x5350544B
## How a file is written: a change here leaves every one kept before unread.
const VERSION := 1
## How long after its file was written or used one is not said to be used again (s).
const USED_S := 43200
## Said last in what a stage is made from where the code that makes it cannot be told ([CodeStamp]): it is made each time, and so
## is all that reads it.
const UNSURE := &"unsure"

## Where the folders of every store are moved to, beneath it: a test's own ("" the author's).
static var moved := ""
## Not 0: of the stages ready, any is taken next, by this seed (a test's, to run them in every order).
static var shuffled := 0
## Whether each stage is kept as it is made, by the thread that made it, where [method keep] is told the same of all of them at
## the end: for a process that may be ended at any moment, so that the next goes on from there.
static var at_once := false
static var _lock := Mutex.new()
static var _busy := 0

## The most its folder holds (bytes): past it the oldest go.
var most := 1024 * 1024 * 1024
## `(value) -> [plain, later]`, run by the thread that made the value before anyone has it: `later` is called by [method keep]
## and answers the plain data, null to keep nothing.
var told := Callable()
## `(plain) -> value`, null where it cannot be.
var made_again := Callable()
## Whether it is no longer wanted: asked between stages.
var given_up := Callable()
## The most threads of its own (0: as many as there is room for).
var threads := 0
## Each stage made, opened, or neither, by name, after [method run]; and how long each took (ms).
var made: Array[String] = []
var opened: Array[String] = []
var took := {}
## Called as [method run] begins where nothing is to be made but what is made every time: nobody reads what the opened ones are
## made of.
var only_opens := Callable()
## Those asked for and not come to: given up, or their maker failed.
var undone := PackedStringArray()

var _dir := ""
var _code := ""
var _stages := {}                  # name -> Stage
var _order: Array[String] = []
var _used := PackedStringArray()
var _keeps: Array = []             # [key, later]
var _own := Mutex.new()
var _left := 0
var _damaged := {}


class Stage:
	var name := ""
	var key := ""
	var needs: Array[String] = []
	var make := Callable()
	var kept := true
	## Whether what it is made by is known, and all it reads too: one that is not is neither opened nor kept.
	var sure := true
	var value: Variant = null
	## 0 not asked for, 1 to open, 2 to make, 3 under way, 4 done.
	var state := 0


func _init(dir := "", code := "") -> void:
	_dir = dir
	_code = code


## Stage [param name], made of [param from] and the stages [param needs] (added before it) by [param make] (`(values by name) ->
## value`).
func add(name: String, from: Variant, needs: Array, make: Callable, kept := true) -> void:
	var s := Stage.new()
	s.name = name
	s.needs.assign(needs)
	s.make = make
	s.sure = not (from is Array and not (from as Array).is_empty() and is_same((from as Array)[-1], UNSURE)) \
		and s.needs.all(func(n: String) -> bool: return (_stages[n] as Stage).sure)
	s.kept = kept and s.sure
	var keys := PackedStringArray()
	for n: String in s.needs:
		keys.append((_stages[n] as Stage).key)
	s.key = digest([VERSION, _code, from, keys])
	_stages[name] = s
	_order.append(name)


func has(name: String) -> bool:
	return _stages.has(name)


func key_of(name: String) -> String:
	return (_stages[name] as Stage).key


## What [param v] (plain data) is, in a word of 64.
static func digest(v: Variant) -> String:
	return sum(var_to_bytes(v)).hex_encode()


static func sum(bytes: PackedByteArray) -> PackedByteArray:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty():
		ctx.update(bytes)
	return ctx.finish()


# --- running them ------------------------------------------------------------------------------------

## The stages [param wanted], by name, each opened or made; {} where it was given up. A worker's, or the app's thread where
## nothing is drawn till it is done (what its threads ask of the rendering server is answered meanwhile).
func run(wanted: Array) -> Dictionary:
	_left = 0
	for n: String in wanted:
		_want(n)
	if only_opens.is_valid() and not _order.any(func(n: String) -> bool:
			var s: Stage = _stages[n]
			return s.state == 2 and (s.kept or not s.sure)):
		only_opens.call()
	var n := room(threads if threads > 0 else 64)
	var running: Array[Thread] = []
	for _i in maxi(n, 1):
		var t := Thread.new()
		t.start(_work, Thread.PRIORITY_LOW)
		running.append(t)
	for t in running:
		joined(t)
	leave(n)
	var out := {}
	for w: String in wanted:
		var s: Stage = _stages[w]
		if s.state != 4 or s.value == null:
			undone.append(w)
		out[w] = s.value
	return out if undone.is_empty() else {}


## What [param t] answers once it is done. On the app's thread the rendering server's queue is flushed meanwhile ([method
## Workers.wait]).
static func joined(t: Thread) -> Variant:
	while OS.get_thread_caller_id() == OS.get_main_thread_id() and t.is_alive():
		RenderingServer.force_sync()
		OS.delay_usec(1000)
	return t.wait_to_finish()


## As many threads as [param asked] and there is room for, taken: half the machine's cores are left alone. [method leave] gives
## them back.
static func room(asked: int) -> int:
	_lock.lock()
	var n := clampi(asked, 0, maxi(OS.get_processor_count() / 2 - _busy, 0))
	_busy += n
	_lock.unlock()
	return n


static func leave(n: int) -> void:
	_lock.lock()
	_busy -= n
	_lock.unlock()


## What was made and opened let go, but for what is still to be kept: once nothing more is asked of it.
func forget() -> void:
	_stages.clear()
	_order.clear()


func _want(name: String) -> void:
	var s: Stage = _stages[name]
	if s.state != 0:
		return
	_left += 1
	if s.kept and not _code.is_empty() and FileAccess.file_exists(path_of(s.key)):
		s.state = 1
		return
	s.state = 2
	for n in s.needs:
		_want(n)


func _next() -> Stage:
	var order := _order
	if shuffled != 0:
		order = _order.duplicate()
		for i in order.size():
			shuffled = hash([shuffled, i]) | 1
			var j := shuffled % order.size()
			var was := order[i]
			order[i] = order[j]
			order[j] = was
	for name in order:
		var s: Stage = _stages[name]
		if s.state == 1:
			return s
		if s.state == 2 and s.needs.all(func(n: String) -> bool: return (_stages[n] as Stage).state == 4):
			return s
	return null


func _work() -> void:
	while true:
		if Workers.quitting or given_up.is_valid() and bool(given_up.call()):
			return
		_own.lock()
		var s := _next()
		var opening := s != null and s.state == 1
		if s != null:
			s.state = 3
		var left := _left
		_own.unlock()
		if left == 0:
			return
		if s == null:
			OS.delay_usec(1000)
			continue
		var t := Time.get_ticks_usec()
		var v: Variant = null
		if opening:
			v = open(s.key)
			if v == null:
				# (damaged, or taken away since: made, with what it reads)
				_own.lock()
				s.state = 0
				_left -= 1
				_damaged[s.key] = true
				s.kept = false
				_want(s.name)
				s.kept = true
				_own.unlock()
				continue
		else:
			var read := {}
			for n in s.needs:
				read[n] = (_stages[n] as Stage).value
			v = s.make.call(read)
			if s.kept and not _code.is_empty():
				var later: Variant = [v, Callable()] if not told.is_valid() else told.call(v)
				if at_once:
					_keep_one(s.key, later)
				else:
					_own.lock()
					_keeps.append([s.key, later])
					_own.unlock()
		_own.lock()
		s.value = v
		s.state = 4
		_left -= 1
		(opened if opening else made).append(s.name)
		if opening:
			_used.append(s.key)
		took[s.name] = (Time.get_ticks_usec() - t) / 1000
		_own.unlock()


# --- the files -----------------------------------------------------------------------------------------

func folder() -> String:
	return ProjectSettings.globalize_path(_dir if moved.is_empty() else moved.path_join(_dir.trim_prefix("user://")))


func path_of(key: String) -> String:
	return folder().path_join(key + TAIL)


## Whether this process may keep any: the author's app, or a test with a folder of its own. The app's thread's to ask.
static func writable() -> bool:
	return Files.made_writable() or not moved.is_empty()


## That what is kept under [param keys] was used now: the last taken away of all there is. Where [method writable] said so.
func used(keys: PackedStringArray) -> void:
	var now := Time.get_unix_time_from_system()
	for key in keys:
		var path := path_of(key)
		if now - FileAccess.get_modified_time(path) < USED_S:
			continue
		# (no call sets a file's time: its first word written again does)
		var f := FileAccess.open(path, FileAccess.READ_WRITE)
		if f != null and f.get_length() >= 44:
			f.store_32(MAGIC)


## What is kept under [param key], null for nothing whole.
func open(key: String) -> Variant:
	var f := FileAccess.open(path_of(key), FileAccess.READ)
	if f == null or f.get_length() < 44 or f.get_32() != MAGIC:
		return null
	var size := f.get_64()
	var of_them := f.get_buffer(32)
	var bytes := f.get_buffer(f.get_length() - f.get_position())
	f.close()
	if sum(bytes) != of_them:
		print("ghost: a kept stage is damaged: it is made again")
		return null
	# (each form of it is let go as the next is had: the largest are gigabytes together, and several are opened at once)
	var plain := bytes.decompress(size, FileAccess.COMPRESSION_ZSTD)
	bytes = PackedByteArray()
	var v: Variant = bytes_to_var(plain)
	plain = PackedByteArray()
	return made_again.call(v) if made_again.is_valid() else v


## Each stage made by [method run] kept, one after the other: how many were. A worker's, once what was made of them is shown, and
## only where [method writable] said so.
func keep() -> int:
	var n := 0
	for k: Array in _keeps:
		if Workers.quitting:
			break
		if _keep_one(String(k[0]), k[1]):
			n += 1
	_keeps.clear()
	used(_used)
	if n > 0 or at_once:
		prune(most)
	return n


func _keep_one(key: String, told_of: Array) -> bool:
	if FileAccess.file_exists(path_of(key)) and not _damaged.has(key):
		return false
	var plain: Variant = (told_of[1] as Callable).call() if (told_of[1] as Callable).is_valid() else told_of[0]
	return plain != null and write(key, plain).is_empty()


## How many stages [method keep] has still to keep.
func to_keep() -> int:
	return _keeps.size()


## Plain data [param v] kept under [param key]: "" done, else why not.
func write(key: String, v: Variant) -> String:
	var plain := var_to_bytes(v)
	var bytes := plain.compress(FileAccess.COMPRESSION_ZSTD)
	var size := plain.size()
	return Files.write_with(path_of(key), func(f: FileAccess) -> String:
		f.store_32(MAGIC)
		f.store_64(size)
		f.store_buffer(sum(bytes))
		f.store_buffer(bytes)
		return "" if f.get_error() == OK else "the disk would not take it")


## The oldest taken away until the rest come to no more than [param bytes].
func prune(bytes: int) -> void:
	var all: Array = []
	for f in DirAccess.get_files_at(folder()):
		if f.ends_with(TAIL):
			var path := folder().path_join(f)
			all.append([FileAccess.get_modified_time(path), FileAccess.get_size(path), path])
	all.sort()
	all.reverse()
	var so_far := 0
	for row: Array in all:
		so_far += int(row[1])
		# (another process may have taken it already)
		if so_far > bytes and FileAccess.file_exists(String(row[2])):
			Files.remove(String(row[2]))
