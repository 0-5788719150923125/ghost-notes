extends RefCounted
class_name DollMaker

## DollMaker - a character made a paper doll ([Doll], next/animation_study.md): its pieces painted apart on three sheets by the
## note's painter (rules/cartoon/doll.yaml) from the drawing its puppet was cut from - the body first, then its hands and its
## heads from that - and cut and pegged together by the puppet host (rig.py `doll`) into `doll/` in its puppet's folder. A sheet
## already painted is kept unless the doll is made [member again], so a cut changed is cut again without painting.
##
## Start it with [method start] and call [method pump] each frame until [method busy] is false; [member error] says why it
## stopped, or is "".

const SHEETS := ["body", "hands", "heads"]
const SHEET_DIR := "sheets"
const PAINTED := "painted.png"

var name := ""
var painter := {}
var again := false
var error := ""
## Each sheet's state: "", "painting", "painted" or "failed"; and the cut's: "", "cutting", "done", "failed".
var sheets := {}
var cut := ""

var _jobs := {}                  # sheet -> job id


func _init(who: String, paints: Dictionary, anew := false) -> void:
	name = who
	painter = paints
	again = anew
	for s: String in SHEETS:
		sheets[s] = ""


## The drawing the doll is painted from: its puppet's front as painted.
static func source_of(who: String) -> String:
	return PuppetRig.folder_of(who).path_join("front").path_join(PAINTED)


## Where sheet [param sheet] of doll [param who] is kept.
static func sheet_file(who: String, sheet: String) -> String:
	return Doll.folder_of(who).path_join(SHEET_DIR).path_join(sheet + ".png")


## Its making begun: "" or why not.
func start() -> String:
	if not FileAccess.file_exists(source_of(name)):
		return _stop("%s has no front drawing to make a doll from (%s)" % [name, source_of(name)])
	if not again and FileAccess.file_exists(sheet_file(name, "body")):
		sheets["body"] = "painted"
		return _after_body()
	var refs := PackedStringArray([source_of(name)])
	refs.append_array(_original())
	return _paint("body", refs)


## Whether it is still working.
func busy() -> bool:
	return error.is_empty() and cut != "done"


## What it is doing, in a few words.
func activity() -> String:
	if not error.is_empty():
		return "stopped: " + error
	if cut == "cutting":
		return "cutting its pieces"
	var painting := PackedStringArray()
	for s: String in SHEETS:
		if String(sheets[s]) == "painting":
			painting.append(s)
	return "painting its %s" % ", ".join(painting) if not painting.is_empty() else String(cut)


## What ended, landed. Call each frame.
func pump() -> void:
	AgentJobs.pump()
	for s: Variant in _jobs.keys():
		var id := String(_jobs[s])
		if AgentJobs.state(id) in ["queued", "running"]:
			continue
		_jobs.erase(s)
		var res := AgentJobs.result(id)
		AgentJobs.forget(id)
		if not bool(res.get("ok", false)) or not FileAccess.file_exists(sheet_file(name, String(s))):
			sheets[s] = "failed"
			_stop("the painter made no %s sheet: %s" % [s, String(res.get("error", "")).left(200)])
			continue
		sheets[s] = "painted"
		if String(s) == "body":
			_after_body()
		elif String(sheets["hands"]) == "painted" and String(sheets["heads"]) == "painted":
			_cut()


func _after_body() -> String:
	var refs := PackedStringArray([source_of(name), sheet_file(name, "body")])
	for s: String in ["hands", "heads"]:
		if not again and FileAccess.file_exists(sheet_file(name, s)):
			sheets[s] = "painted"
			continue
		var why := _paint(s, refs)
		if not why.is_empty():
			return why
	if String(sheets["hands"]) == "painted" and String(sheets["heads"]) == "painted":
		_cut()
	return ""


func _paint(sheet: String, refs: PackedStringArray) -> String:
	var dir := Doll.folder_of(name).path_join(SHEET_DIR).path_join(sheet)
	DirAccess.make_dir_recursive_absolute(dir)
	var id := AgentJobs.submit({"kind": "image", "backend": String(painter.get("agent", "")), "dir": dir.path_join("paint"),
		"prompt": Rules.say("cartoon/doll." + sheet, {"file": "image.png"}), "refs": refs, "target": sheet_file(name, sheet),
		"lane": "doll:%s:%s" % [name, sheet], "label": "doll %s %s" % [name, sheet], "model": String(painter.get("model", "")),
		"effort": String(painter.get("effort", ""))})
	if id.is_empty():
		return _stop("this session cannot start agents (read-only)")
	_jobs[sheet] = id
	sheets[sheet] = "painting"
	return ""


func _cut() -> void:
	if cut == "cutting":
		return
	cut = "cutting"
	var spec := {"dir": Doll.folder_of(name)}
	for s: String in SHEETS:
		spec[s] = sheet_file(name, s)
	var got := await RiggerTools.host("doll", spec, Doll.folder_of(name).path_join("job"))
	if bool(got.get("ok", false)):
		cut = "done"
	else:
		cut = "failed"
		_stop("its pieces were not cut: %s" % String(got.get("error", "")))


# The original drawing its puppet's sheet came from, where it says (sheet.json `from`).
func _original() -> PackedStringArray:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(PuppetRig.folder_of(name).path_join("sheet.json")))
	var from := String((got as Dictionary).get("from", "")) if got is Dictionary else ""
	return PackedStringArray([from]) if FileAccess.file_exists(from) else PackedStringArray()


func _stop(why: String) -> String:
	error = why
	return why
