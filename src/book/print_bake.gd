extends RefCounted
class_name PrintBake

## PrintBake - what a note is printed as, made a file at a time in the note's own folder ([member folder]): the half a book
## ([BookBake]) and a paper ([PaperBake]) share. Each file made is kept with what it was made from ([member _stamps]), so one made
## from words since changed says so, and pages are set by ghost's own TeX, one set at a time ([method _begin_tex]).
##
## What it knows of the note is looked up on a worker ([method look], asked as the note changes) and kept: a row asked where it
## stands reads nothing. Its owner ticks it ([method tick]) and hears [signal changed]. A step's name begins with `pages` where
## TeX makes it.
##
## An heir says what is looked up ([method _reader], [method _took], [method ready]), the steps and what each is made from
## ([method steps], [method needs], [method _stamp]), makes one ([method _begin]) and names the pages TeX set ([method
## _named_pages]).
##
## Test: tests/book/book_card_check.gd, tests/book/paper_card_check.gd.

const KEPT := "made.json"
## The most times TeX runs over one set of pages: again while its list of chapters is not yet numbered as it stands.
const RUNS := 3

## Something made, begun, failed or looked up.
signal changed

## The note's file, and the folder what is made is kept in, "" for a note in no file.
var note := ""
var folder := ""
## The note's blocks as its cards hold them now, over what its file has: `() -> Dictionary`.
var held := Callable()

var _stamps := {}                # step -> what it would be made from now
var _made := {}                  # step -> {stamp, file, pages, said}
var _made_in := ""
var _doing := {}                 # step -> what is being done, a line
var _why := {}                   # step -> why it failed
var _tex := {}                   # the pages being set: {step, pid, dir, run, stamp, aux}
var _looking := false
var _again := false


# --- an heir's ------------------------------------------------------------------------------------

## What reads the note at [param at] with the blocks [param over] in place of its file's, on a worker: `() -> Dictionary`.
func _reader(_at: String, _over: Dictionary) -> Callable:
	return Callable()


## What the reader found, kept.
func _took(_got: Dictionary) -> void:
	pass


## Whether the note has been read.
func ready() -> bool:
	return false


## Every step there is, in the order they are made.
func steps() -> PackedStringArray:
	return PackedStringArray()


## The steps [param step] is made from.
func needs(_step: String) -> PackedStringArray:
	return PackedStringArray()


func _stamp(_step: String) -> String:
	return ""


## [param step] begun: "" or why not.
func _begin(_step: String) -> String:
	return ""


## What the PDF of [param step] is called.
func _named_pages(_step: String) -> String:
	return "pages.pdf"


# --- looked up -------------------------------------------------------------------------------------

## The note looked up again on a worker, what is asked meanwhile once more after it.
func look() -> void:
	if _looking:
		_again = true
		return
	_looking = true
	_again = true
	# (held while it waits: what is awaited comes back to this one, whatever became of its card)
	var _me := self
	while _again:
		_again = false
		var at := note
		if at.is_empty() or not FileAccess.file_exists(at):
			break
		var over: Dictionary = held.call() if held.is_valid() else {}
		var got: Variant = await Workers.away(_reader(at, over.duplicate(true)), "print looked up")
		if got is Dictionary:
			_took(got)
	_looking = false
	_read_made()
	_restamp()
	changed.emit()


## Whether it is still being looked up.
func looking() -> bool:
	return _looking


func _read_made() -> void:
	var dir := folder
	if dir == _made_in:
		return
	_made_in = dir
	var was: Variant = Files.json(dir.path_join(KEPT)) if not dir.is_empty() else null
	_made = (was as Dictionary).duplicate(true) if was is Dictionary else {}


func _restamp() -> void:
	_stamps = {}
	if not ready():
		return
	for step in steps():
		_stamps[step] = _stamp(step)


## Where [param step] stands: a state of [constant PipelineRow.STATES].
func state(step: String) -> String:
	if _doing.has(step):
		return "running"
	if _why.has(step):
		return "failed"
	if not _made.has(step) or not FileAccess.file_exists(file_of(step)):
		return "missing"
	return "made" if String(_made[step]["stamp"]) == String(_stamps.get(step, "")) else "stale"


## What it says of [param step]: what is being done, why it failed, or what was made.
func said(step: String) -> String:
	if _doing.has(step):
		return String(_doing[step])
	return String(_why[step]) if _why.has(step) else String((_made.get(step, {}) as Dictionary).get("said", ""))


## The file [param step] made, whether or not it is there.
func file_of(step: String) -> String:
	return folder.path_join(String((_made.get(step, {}) as Dictionary).get("file", "")))


## How many pages [param step] set, 0 for none.
func pages_in(step: String) -> int:
	return int((_made.get(step, {}) as Dictionary).get("pages", 0))


# --- made ------------------------------------------------------------------------------------------

func busy() -> bool:
	return not _doing.is_empty()


## What stands in the way of making anything, "" for nothing.
func blocked() -> String:
	if not ready():
		return "The note is still being read."
	return "" if not folder.is_empty() else "Save the note into a file first."


## [param step] made: "" once begun, else why not (kept, and said on its row).
func make(step: String) -> String:
	if _doing.has(step):
		return ""
	_why.erase(step)
	var why := blocked()
	if why.is_empty():
		why = _begin(step)
	if not why.is_empty():
		_why[step] = why
	changed.emit()
	return why


## All that is being made let go of; what is finished is kept.
func stop() -> void:
	if not _tex.is_empty():
		Subprocess.stop(int(_tex["pid"]))
		_tex = {}
	for step: String in _doing.keys():
		if step.begins_with("pages"):
			_doing.erase(step)
	changed.emit()


# [param step] over: what it made kept, or why it was not.
func _ended(step: String, why: String, made: Dictionary) -> void:
	_doing.erase(step)
	if why.is_empty():
		_made[step] = made
		why = Files.write_json(folder.path_join(KEPT), _made)
	if not why.is_empty():
		_why[step] = why
	_restamp()
	changed.emit()


# --- pages, by TeX ----------------------------------------------------------------------------------

## The pages of [param step] begun: [param files], `() -> Dictionary` run on a worker, is what TeX is given by file name - text or
## bytes, `pages.tex` the source. "" or why not.
func _begin_tex(step: String, files: Callable) -> String:
	if not _tex.is_empty():
		_doing[step] = "waiting for the pages before it"
		return ""
	if not Provision.ensure("tex"):
		var why := Provision.unsupported("tex")
		if why.is_empty() and Provision.failed("tex").is_empty():
			_doing[step] = "installing TeX, which sets the pages"
			return ""
		return why if not why.is_empty() else "TeX could not be installed: " + Provision.failed("tex")
	_doing[step] = "setting the pages"
	var dir := ProjectSettings.globalize_path(folder).path_join("setting")
	_tex = {"step": step, "pid": 0, "dir": dir, "run": 0, "stamp": String(_stamps.get(step, "")), "aux": ""}
	_set_pages(step, files, dir)
	return ""


func _set_pages(step: String, files: Callable, dir: String) -> void:
	var _me := self
	var why := String(await Workers.away(_written.bind(files, dir), "pages written", "the pages could not be written"))
	if _tex.is_empty() or String(_tex["step"]) != step:
		return
	if why.is_empty():
		why = _run_tex()
	if not why.is_empty():
		_tex = {}
		_ended(step, why, {})


static func _written(files: Callable, dir: String) -> String:
	for ext: String in ["aux", "toc", "out", "pdf", "log"]:
		Files.remove(dir.path_join("pages." + ext))
	var all: Dictionary = files.call()
	for name: String in all:
		var why := Files.write_bytes(dir.path_join(name), all[name]) if all[name] is PackedByteArray \
			else Files.write_text(dir.path_join(name), String(all[name]))
		if not why.is_empty():
			return why
	return ""


func _run_tex() -> String:
	var dir := String(_tex["dir"])
	var null_in := dir.path_join("nothing.txt")
	Files.write_text(null_in, "")
	_tex["run"] = int(_tex["run"]) + 1
	# (a build of TeX keeps every program of it in one folder; the one that reads a font's own file is beside the one ghost names)
	var latex := Provision.tool_path("tex", "latex")
	_tex["pid"] = Subprocess.start_redirected(latex.get_base_dir().path_join(latex.get_file().replace("latex", "xelatex")),
		PackedStringArray(["-interaction=nonstopmode", "-halt-on-error", "-no-shell-escape", "pages.tex"]),
		{"cwd": dir, "stdin": null_in, "out": dir.path_join("out.txt"), "err": dir.path_join("err.txt")}, "pages set")
	return "" if int(_tex["pid"]) > 0 else "TeX could not be started"


## What ended, landed; what waited its turn, begun.
func tick() -> void:
	if _tex.is_empty():
		for step: String in _doing:
			if step.begins_with("pages"):
				var failed := Provision.failed("tex")
				if Provision.tool_ok("tex") or not failed.is_empty():
					_doing.erase(step)
					make(step)
				return
		return
	if int(_tex["pid"]) <= 0 or Subprocess.alive(int(_tex["pid"])):
		return
	var dir := String(_tex["dir"])
	var told := BookTex.told(FileAccess.get_file_as_string(dir.path_join("pages.log")))
	var step := String(_tex["step"])
	var list := FileAccess.get_file_as_string(dir.path_join("pages.toc")) if FileAccess.file_exists(dir.path_join("pages.toc")) \
		else ""
	var why := String(told["error"])
	if why.is_empty() and int(told["pages"]) == 0:
		why = "TeX set no pages: " + FileAccess.get_file_as_string(dir.path_join("err.txt")).strip_edges().right(200)
	if why.is_empty() and list != String(_tex["aux"]) and int(_tex["run"]) < RUNS:
		_tex["aux"] = list
		why = _run_tex()
		if why.is_empty():
			return
	var stamp := String(_tex["stamp"])
	_tex = {}
	var name := _named_pages(step)
	if why.is_empty():
		why = Files.copy(dir.path_join("pages.pdf"), folder.path_join(name))
	var pages := int(told["pages"])
	var missing: PackedStringArray = told["missing"]
	_ended(step, why, {"stamp": stamp, "file": name, "pages": pages, "said": "%d page%s" % [pages, "" if pages == 1 else "s"]
		+ (", and its type has no %s" % ", ".join(missing) if not missing.is_empty() else "")})
