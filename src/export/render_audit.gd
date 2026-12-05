extends RefCounted
class_name RenderAudit

## RenderAudit - every export is audited as it is recorded: the render samples what its format moves each frame, after everything
## is posed and before it is drawn ([RigSamples], [ShowAudit]), and keeps what it found in a file the exporter reads (the render's
## `--audit-file`) - written again as findings come, so the progress line says them while the render goes on, and whole at its
## end. A format that answers no audit leaves `{audited: false}`.
##
## The render ([method watch], [method finish]) and the exporter ([method read], [method line], [method lines]) share only the
## file: `{audited, frames, from, to, findings, built}`, `findings` as [method ShowAudit.findings] gives them. Gate:
## tests/export/render_audit_check.gd.

## The least time between two writes while the render goes on (s of the machine's clock): a finding is said within it.
const WRITE_EVERY := 1.0
## How many findings [method line] names, the worst first; the rest are counted.
const NAMED := 3

var _format: Node
var _path := ""
var _clock: Callable
var _samples := RigSamples.new()
var _audit := ShowAudit.new()
var _from := INF
var _to := -INF
var _written := 0                # how many findings the file holds (none until the first is written)
# when the file was last written (ms of the machine's clock): the first finding is written at once
var _wrote_at := -1000000


## A render of [param format], its findings kept at [param path], its show time read from [param clock] (a Callable giving
## seconds).
func _init(format: Node, path: String, clock: Callable) -> void:
	_format = format
	_path = path
	_clock = clock


## Sample every frame from now on, until [method finish].
func watch() -> void:
	if not RenderingServer.frame_pre_draw.is_connected(_frame):
		RenderingServer.frame_pre_draw.connect(_frame)
	if not RigSamples.answers(_format):
		_write()


## Stop sampling and keep what was found.
func finish() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_frame):
		RenderingServer.frame_pre_draw.disconnect(_frame)
	_write()


## Frame [param frame] (a [ShowAudit] frame) audited: for a test, which hands in frames it made.
func add(frame: Dictionary) -> void:
	_audit.add(frame)
	var t := float(frame.get("t", 0.0))
	_from = minf(_from, t)
	_to = maxf(_to, t)
	var n := _audit.findings().size()
	if n != _written and Time.get_ticks_msec() - _wrote_at >= int(WRITE_EVERY * 1000.0):
		_write()


func _frame() -> void:
	if _format == null or not is_instance_valid(_format) or not RigSamples.answers(_format):
		return
	var f := _samples.frame(_format, float(_clock.call()))
	if not f.is_empty():
		add(f)


func _write() -> void:
	if _path.is_empty():
		return
	var answers := _format != null and is_instance_valid(_format) and RigSamples.answers(_format)
	var found: Array = []
	for f: Variant in _audit.findings():
		var d: Dictionary = (f as Dictionary).duplicate()
		d["things"] = Array(d.get("things", []))
		found.append(d)
	Files.write_json(_path, {"audited": answers, "frames": _audit.frame_count(), "from": _from if _from < INF else 0.0,
		"to": _to if _to > -INF else 0.0, "findings": found, "built": _audit.built()})
	_written = found.size()
	_wrote_at = Time.get_ticks_msec()


## What a render left at [param path]; {} where it left nothing.
static func read(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


## Whether [param found] (as [method read] gives it) holds anything the audit found.
static func found_any(found: Dictionary) -> bool:
	return bool(found.get("audited", false)) and not (found.get("findings", []) as Array).is_empty()


## Every finding in [param found] (as [method read] gives it), a line each, the worst first: the rule, what did it, when and how
## much.
static func lines(found: Dictionary) -> PackedStringArray:
	var by: Array = (found.get("findings", []) as Array).duplicate() if bool(found.get("audited", false)) else []
	by.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _share(a) > _share(b))
	var out := PackedStringArray()
	for f: Variant in by:
		var rule := String(f["rule"])
		out.append("%s: %s at %s (%s)" % [Registry.label(ShowAudit.RULES, rule), ", ".join(PackedStringArray(f["things"])),
			Clock.text(float(f["at"])), ShowAudit.amount(rule, float(f["worst"]))])
	return out


## [param found] (as [method read] gives it) in a line for the exporter: "" where nothing was audited; else clean, or how many
## were found, the worst [constant NAMED] named ([method lines]).
static func line(found: Dictionary) -> String:
	if not bool(found.get("audited", false)):
		return ""
	var all := lines(found)
	if all.is_empty():
		return "Show audit: clean over %d frames" % int(found.get("frames", 0))
	var more := all.size() - NAMED
	return "Show audit: %d found - %s%s" \
		% [all.size(), "; ".join(all.slice(0, NAMED)), (" and %d more" % more) if more > 0 else ""]


## How far past what its rule allows finding [param f] went: a share, so wrongs of different kinds are ranked together.
static func _share(f: Dictionary) -> float:
	var row: Dictionary = ShowAudit.RULES.get(String(f["rule"]), {})
	var allow := 0.0
	for k: Variant in ["allow", "clear", "most", "fast", "jump", "longest", "match"]:
		if row.has(k):
			allow = float(row[k])
			break
	return float(f["worst"]) / allow if allow > 0.0 else float(f["worst"])
