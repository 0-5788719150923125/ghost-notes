extends Node
class_name LinkedProcess

## LinkedProcess - a process of Ghost Notes started by this one, spoken with by events ([ProcessLink]) and looked after: whether it
## answers, let go at once when asked, and started again when it ends or hangs. THIS ONE NEVER WAITS FOR IT, whatever it does.
##
##   var p := LinkedProcess.new()
##   p.program = OS.get_executable_path()
##   p.args = PackedStringArray([...])
##   p.said.connect(func(word: StringName, what: Dictionary) -> void: ...)
##   add_child(p)
##   p.start()                       # "" on its way, else why not
##   p.send(&"open", {"note": path})
##   p.picture()                     # the newest it drew, null for none since the last
##   p.stop()
##
## THE PROCESS STARTED SAYS [constant BEAT] FROM ITS OWN FRAMES ([method beat]), never from a thread, so one whose frames have
## stopped is heard to have stopped. Quiet for [constant QUIET_S] it is [signal quiet] (said, nothing done); for
## [constant HUNG_S] it is let go and another started, as one that ended by itself is - [constant TRIES] times in
## [constant TRIES_S], then it is left ([signal lost]). What is to be told to each new one is the listener's, on [signal started].
##
## Where the system starts no processes (a phone, a browser) [method possible] is false, and the work stays in this one.
##
## Test: tests/platform/process_link_check.gd.

const BEAT := &"beat"
const BEAT_MS := 250
const QUIET_S := 2.0
const HUNG_S := 45.0
## How long one may take to say its first word.
const FIRST_S := 60.0
const TRIES := 3
const TRIES_S := 300.0

## One was started, the [param again]th after the first.
signal started(again: int)
## It said [param word], with [param what].
signal said(word: StringName, what: Dictionary)
## Its frames stopped coming ([param on]), or came again.
signal quiet(on: bool)
## It ended or hung, [param why], and another takes its place.
signal fell(why: String)
## ...and none does any more.
signal lost(why: String)

var program := ""
var args := PackedStringArray()
## What it is called where children are listed, and the log it writes.
var called := "a process of ghost"
var log_path := "user://logs/linked.log"
## How long it may be quiet before it is let go (a test's is short).
var hung_s := HUNG_S

var _link: ProcessLink = null
var _pid := -1
var _heard_ms := 0
var _spoke := false
var _quiet := false
var _again := 0
var _falls: Array[int] = []

static var _beat_ms := 0


## Whether this system starts processes for one that asks.
static func possible() -> bool:
	return OS.get_name() in ["Linux", "Windows", "macOS", "FreeBSD", "NetBSD", "OpenBSD", "BSD"]


## The process started, one already running let go first: "" on its way, else why not.
func start() -> String:
	if not possible():
		return "this system starts no other process"
	stop()
	_falls.clear()
	_again = 0
	return _begin()


func _begin() -> String:
	_link = ProcessLink.new()
	var err := _link.listen()
	if not err.is_empty():
		_link.close()
		_link = null
		return err
	# (by the environment, never the command line, which anybody on the machine may read; forgotten here at once)
	OS.set_environment(ProcessLink.AT, _link.address())
	_pid = Subprocess.start_logged(program, args, log_path, called)
	OS.unset_environment(ProcessLink.AT)
	if _pid <= 0:
		_let_go()
		return "%s did not start" % called
	_heard_ms = Time.get_ticks_msec()
	_spoke = false
	_quiet = false
	started.emit(_again)
	return ""


## It is let go now, mid-work or hung, and none takes its place.
func stop() -> void:
	_let_go()


## Whether one is there, answering or not.
func running() -> bool:
	return _pid > 0


## Whether it has spoken and is not quiet.
func answers() -> bool:
	return _pid > 0 and _spoke and not _quiet


func pid() -> int:
	return _pid


func send(word: StringName, what: Dictionary = {}) -> void:
	if _link != null:
		_link.send(word, what)


func picture() -> Image:
	return _link.picture() if _link != null else null


## Said by the one started, once a frame: its frames go on ([param link], the one it [method ProcessLink.joined]).
static func beat(link: ProcessLink) -> void:
	var now := Time.get_ticks_msec()
	if now - _beat_ms >= BEAT_MS:
		_beat_ms = now
		link.send(BEAT)


func _process(_delta: float) -> void:
	if _link == null:
		return
	var now := Time.get_ticks_msec()
	for e: Array in _link.take():
		_heard_ms = now
		_spoke = true
		if e[0] != BEAT:
			said.emit(e[0], e[1])
			# (a listener may have stopped it, or started another)
			if _link == null:
				return
	var silent := float(now - _heard_ms) * 0.001
	var still := _spoke and silent > QUIET_S
	if still != _quiet:
		_quiet = still
		quiet.emit(still)
		if _link == null:
			return
	if _link.has_ended() or not Subprocess.alive(_pid):
		_fall("it ended by itself")
	elif silent > (hung_s if _spoke else maxf(FIRST_S, hung_s)):
		_fall("it stopped answering" if _spoke else "it never answered")


func _fall(why: String) -> void:
	_let_go()
	var now := Time.get_ticks_msec()
	_falls.append(now)
	# (in order, the oldest first)
	while now - _falls[0] > int(TRIES_S * 1000.0):
		_falls.remove_at(0)
	if _falls.size() > TRIES:
		lost.emit(why)
		return
	fell.emit(why)
	_again += 1
	var err := _begin()
	if not err.is_empty():
		lost.emit(err)


# The process first: the link's threads look up between their pieces, and nothing here asks it anything.
func _let_go() -> void:
	if _pid > 0:
		Subprocess.let_go(_pid)
	_pid = -1
	if _link != null:
		_link.close()
	_link = null


func _exit_tree() -> void:
	_let_go()
