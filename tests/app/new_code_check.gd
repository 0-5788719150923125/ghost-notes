extends "res://tests/probe_case.gd"

## new_code_check - changed code noticed by the open app ([NewCode]), on a small checkout of its own and a copier that only
## counts:
##
##   tests/run_boot_probe.sh tests/app/new_code_check.gd 60
##
## - CONTROLS: nothing changed, or lines only broken another way, asks for no copy; nor does what the upkeep writes.
## - New code is copied once, after it has been left alone, and not while something holds it; code changed again after that is
##   copied again, and no sooner than some minutes after the last.
## - An app run from the checkout itself counts what was written since it began.
## - Asked for at once, it is copied at once; and the bar shown of it is never over before it is.
## - This checkout is read on a worker in little time (its work measured by what it reads: each file once, then none).

const ROOT := "user://new_code_check"

var _copies := 0
var _why := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	Files.remove_tree(ROOT)
	for at: String in ["/copy", "/checkout"]:
		Files.write_text(ROOT + at + "/src/app/a.gd", "## A thing that\n## does this.\nvar a := 1\n")
		Files.write_text(ROOT + at + "/data/b.json", "{\"b\": 1}")
	var code := _code("/copy")
	await _stands(code)
	_ok(_copies == 0, "CONTROL: the same code asks for nothing")
	Files.write_text(ROOT + "/checkout/src/app/a.gd", "## A thing that does\n## this.\nvar a := \\\n\t1\n")
	Files.write_text(ROOT + "/checkout/data/defaults.yaml", "a: 1\n")
	await _stands(code)
	_ok(_copies == 0, "CONTROL: nor do lines broken another way, or what the upkeep wrote")
	Files.write_text(ROOT + "/checkout/src/app/browser.gd", "var b := 1\n")
	await code._look()
	await code._look()
	_ok(_copies == 0, "new code is left alone first")
	_why = "an export"
	await _stands(code)
	_ok(_copies == 0, "...and waits while something holds it")
	_why = ""
	await _stands(code)
	await _stands(code)
	_ok(_copies == 1, "...then is copied, once (%d)" % _copies)
	Files.write_text(ROOT + "/checkout/data/b.json", "{\"b\": 22}")
	code.apart = 60.0
	await _stands(code)
	_ok(_copies == 1, "changed again so soon, it waits")
	code.apart = 0.0
	await _stands(code)
	_ok(_copies == 2, "changed again, it is copied again (%d)" % _copies)
	_ok(await code.take_up() and _copies == 3, "asked for at once, it is copied at once (%d)" % _copies)
	code.free()
	_copies = 0
	Files.write_text(ROOT + "/checkout/src/app/late.gd", "var c := 1\n")
	code = _code("/checkout")
	await _stands(code)
	_ok(_copies == 1, "run from the checkout, what was written since it began is new (%d)" % _copies)
	code.free()
	var a := ProgressNotice.share(10.0, 20.0)
	_ok(a > 0.5 and a < 0.8 and absf(ProgressNotice.share(20.0, 20.0) - 0.9) < 0.001 and ProgressNotice.share(60.0, 20.0) < 1.0
		and ProgressNotice.share(60.0, 20.0) > 0.99,
			"the bar is nine tenths along when it usually ends, and never over before it is")
	var notice := ProgressNotice.new()
	add_child(notice)
	notice.say(Successor.line(80.0, 133.0), 0.5)
	for i in 3:
		await get_tree().process_frame
	var box: Control = notice.get(&"_panel")
	_ok(absf(box.get_rect().get_center().x - get_viewport().get_visible_rect().size.x * 0.5) < 2.0 and box.position.x > 0.0,
		"it stands whole, in the middle at the top (%s)" % box.get_rect())
	notice.free()
	Files.remove_tree(ROOT)
	var t0 := Time.get_ticks_msec()
	var all := NewCode.look(ProjectSettings.globalize_path("res://"), {})
	var t1 := Time.get_ticks_msec()
	var again := NewCode.look(ProjectSettings.globalize_path("res://"), all)
	print("    this checkout: %d files in %d ms, again in %d ms" % [all.size(), t1 - t0, Time.get_ticks_msec() - t1])
	var read := 0
	for path: String in again:
		if not is_same(again[path], all[path]):
			read += 1
	_ok(all.size() > 1000 and read < 20, "a second look reads only what changed (%d of %d)" % [read, all.size()])
	print("new_code_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _code(from: String) -> NewCode:
	var code := NewCode.new()
	code.checkout = ProjectSettings.globalize_path(ROOT + "/checkout")
	code.running = ProjectSettings.globalize_path(ROOT + from)
	code.apart = 0.0
	code.held = func() -> String: return _why
	code.copy = func() -> int:
		_copies += 1
		return 0
	add_child(code)
	return code


# Looked at until what it sees has stood for long enough.
func _stands(code: NewCode) -> void:
	while code._mine.is_empty():
		await get_tree().process_frame
	await code._look()
	code._since -= int(NewCode.STILL_S * 1000.0)
	await code._look()
