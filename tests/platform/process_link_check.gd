extends "res://tests/check_case.gd"

## process_link_check - A PROCESS THIS ONE STARTED NEVER HOLDS IT UP ([ProcessLink], [LinkedProcess]): this script again,
## headless, in the other's part (`--child`), told what to do by events.
##
##   godot --headless --path . --script res://tests/platform/process_link_check.gd
##
## - events arrive every one and in order, both ways, the data as it was; pictures whole, and of many at once the newest alone.
## - hung (its frames stopped for good), it is heard to be quiet, and this one's frames go on meanwhile and as it is let go
##   (CONTROL: the same wait made here stops them).
## - let go by itself once hung too long, or ended by itself, another takes its place; ending over and over, none does any more.
## - one that does not know the word is shut out, and the one that does still gets in (CONTROL).

const WIDE := 720
const HIGH := 1280

var _p: LinkedProcess
var _heard: Array = []
var _starts := 0
var _fell: Array[String] = []
var _lost := ""
var _quiets: Array[bool] = []
var _gap := 0
var _last := 0
# the other's part
var _link: ProcessLink = null


func _init() -> void:
	if OS.get_cmdline_user_args().has("--child"):
		_link = ProcessLink.joined()
		if _link == null:
			quit(3)
		return
	_run.call_deferred()


func _process(_delta: float) -> bool:
	var now := Time.get_ticks_usec()
	_gap = maxi(_gap, now - _last) if _last > 0 else 0
	_last = now
	if _link != null:
		_child()
	return false


func _child() -> void:
	LinkedProcess.beat(_link)
	if _link.has_ended():
		_link.close()
		_link = null
		quit()
		return
	for e: Array in _link.take():
		match e[0] as StringName:
			&"say":
				_link.send(&"said", e[1])
			&"draw":
				for i: int in int((e[1] as Dictionary)["times"]):
					var im := Image.create(WIDE, HIGH, false, Image.FORMAT_RGBA8)
					im.fill(Color8(i, 2, 3, 255))
					_link.send_picture(im)
				_link.send(&"drew")
			&"hang":
				OS.delay_msec(60000)
			&"end":
				OS.kill(OS.get_process_id())


func _run() -> void:
	create_timer(80.0).timeout.connect(func() -> void:
		print("process_link_check: TIMED OUT")
		quit(1))
	_word()
	_p = LinkedProcess.new()
	_p.program = OS.get_executable_path()
	_p.args = PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy",
		"--log-file", ProjectSettings.globalize_path("res://dist/process_link_child.log"),
		"--script", "res://tests/platform/process_link_check.gd", "--", "--child"])
	_p.log_path = "res://dist/process_link_child.txt"
	_p.called = "the other's part"
	_p.started.connect(func(_again: int) -> void: _starts += 1)
	_p.said.connect(func(word: StringName, what: Dictionary) -> void: _heard.append([word, what]))
	_p.fell.connect(func(why: String) -> void: _fell.append(why))
	_p.lost.connect(func(why: String) -> void: _lost = why)
	_p.quiet.connect(func(on: bool) -> void: _quiets.append(on))
	root.add_child(_p)
	# (sent before it is there: kept for it)
	var err := _p.start()
	for i in 200:
		_p.send(&"say", {"n": i, "at": Vector2(i, 0.5), "words": "line %d - ü" % i})
	_ok(err.is_empty() and await _until(func() -> bool: return _heard.size() == 200, 30.0), "what was sent before it came is kept (%d)"
		% _heard.size())
	_ok(range(200).all(func(i: int) -> bool: return i < _heard.size() and _heard[i] == [&"said",
		{"n": i, "at": Vector2(i, 0.5), "words": "line %d - ü" % i}]), "every event in order, its data as it was")
	_heard.clear()
	_p.send(&"draw", {"times": 12})
	var seen: Array[Image] = []
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 8000 and (seen.is_empty() or seen[-1].get_pixel(5, 5).r8 != 11):
		var im := _p.picture()
		if im != null:
			seen.append(im)
		await process_frame
	_ok(not seen.is_empty() and seen[-1].get_size() == Vector2i(WIDE, HIGH) and seen[-1].get_pixel(WIDE - 1, HIGH - 1)
		== Color8(11, 2, 3, 255) and seen.size() < 12,
			"the newest picture arrives whole, those passed on the way dropped (%d of 12)"
			% seen.size())

	_p.send(&"hang")
	_gap = 0
	_ok(await _until(func() -> bool: return _quiets == [true], 10.0) and _p.running() and not _p.answers(), "one hung is heard to be quiet")
	await create_timer(1.0).timeout
	var hung_gap := _gap
	t = Time.get_ticks_usec()
	_p.stop()
	var let_go := Time.get_ticks_usec() - t
	_ok(hung_gap < 250000 and let_go < 500000 and not _p.running(),
		"...this one's frames going on (%d ms at most), and let go in %d ms" % [hung_gap / 1000, let_go / 1000])
	await process_frame
	_gap = 0
	OS.delay_msec(400)
	await process_frame
	await process_frame
	_ok(_gap > 250000, "CONTROL: a wait made here does stop them (%d ms)" % (_gap / 1000))

	_p.hung_s = 3.0
	_starts = 0
	_heard.clear()
	_p.start()
	_p.send(&"say", {"n": 1})
	await _until(func() -> bool: return _heard.size() == 1, 20.0)
	_p.send(&"hang")
	_ok(await _until(func() -> bool: return _starts == 2, 12.0) and _fell == ["it stopped answering"], "hung too long, another takes its place %s"
		% str(_fell))
	_p.send(&"say", {"n": 2})
	_ok(await _until(func() -> bool: return _heard.size() == 2, 20.0), "...and answers")
	for i in 3:
		_p.send(&"end")
		var had := _starts
		await _until(func() -> bool: return _starts > had or not _lost.is_empty(), 12.0)
	_ok(_lost == "it ended by itself" and _starts == 4 and not _p.running(),
		"ending over and over, none is started any more (%d, %s)"
		% [_starts, _lost])
	_p.queue_free()
	print("process_link_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _word() -> void:
	var here := ProcessLink.new()
	here.listen()
	var right := here.address()
	OS.set_environment(ProcessLink.AT, right.get_slice(":", 0) + ":" + "0".repeat(32))
	var wrong := ProcessLink.joined()
	wrong.send(&"hello")
	OS.delay_msec(300)
	_ok(not here.is_open() and here.take().is_empty(), "one that does not know the word is shut out")
	OS.set_environment(ProcessLink.AT, right)
	var known := ProcessLink.joined()
	known.send(&"hello")
	OS.delay_msec(500)
	_ok(here.is_open() and here.take() == [[&"hello", {}]] and OS.get_environment(ProcessLink.AT).is_empty(),
		"CONTROL: one that does gets in, and the word is forgotten")
	for l: ProcessLink in [wrong, known, here]:
		l.close()


func _until(cond: Callable, most: float) -> bool:
	var t := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t > int(most * 1000.0):
			return false
		await process_frame
	return true
