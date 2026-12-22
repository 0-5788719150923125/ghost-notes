extends RefCounted
class_name RenderAudit

## RenderAudit - an audit run's show audit ([AuditSteps]: the export's own invocation, headless, nothing recorded): what its
## format moves sampled each frame after everything has processed it ([RigSamples], [ShowAudit]), what it found kept in a file the
## app reads (`--audit-file`) - written again as it goes, so how far it is shows, and whole at its end. A format that answers no
## audit leaves `{audited: false}`. AN EXPORT NEVER MAKES ONE: its every frame would wait for it, and what it found would come too
## late.
##
## The run ([method watch], [method finish]) and the app ([method read], [method ranked], [method line_of]) share only the file:
## `{audited, frames, from, to, length, done, findings, built}`, `findings` as [method ShowAudit.findings] gives them, `length`
## the show's whole timeline (0 unknown) and `done` once it ended whole; `marks` where each thing stood every [constant
## AuditReuse.EVERY] seconds ([method _mark]).
##
## A RUN MAY GO ON FROM A KEPT ONE ([method onto]): it plays from [constant LEAD_IN] before a mark, and there finds everything
## where the kept run had it - the rest is played and written after what was kept - or says `parted` and stops. Gate:
## tests/export/render_audit_check.gd.

## The least time between two writes while the run goes on (s of the machine's clock).
const WRITE_EVERY := 1.0
## How long before where a run goes on it begins (s): what eases and follows has come to where it would be.
const LEAD_IN := 25.0
## How far from its mark a thing may stand and be in the same place: meters, and the same of its own axes' tips.
const SAME := 0.02

## The show's whole timeline (s), written as `length`: what `to` is a share of.
var length := 0.0

var _format: Node
var _path := ""
var _clock: Callable
var _samples := RigSamples.new()
var _audit := ShowAudit.new()
var _from := INF
var _to := -INF
# when the file was last written (ms of the machine's clock): the first frame is written at once
var _wrote_at := -1000000
var _sampler: Sampler = null
var _marks := {}                 # a moment (whole seconds, as text) -> {thing: [its place, two of its axes]}, and the eye's
var _before := {}                # the audit it goes on from, {} for none
var _on_from := 0.0              # ...and from when
## Whether it found things elsewhere than the audit it was to go on from had them: the show is played whole.
var parted := false
## The run has parted from the kept one ([member parted]).
signal parted_now


## A run of [param format], its findings kept at [param path], its show time read from [param clock] (a Callable giving
## seconds).
func _init(format: Node, path: String, clock: Callable) -> void:
	_format = format
	_path = path
	_clock = clock


## Go on from the audit kept at [param path] at [param from] (one of its marks).
func onto(path: String, from: float) -> void:
	_before = read(path)
	_on_from = from
	var there: Dictionary = (_before.get("marks", {}) as Dictionary).get(str(int(from)), {})
	_audit.goes_on(there.keys().filter(func(k: String) -> bool: return k != "eye"), _before.get("built", []))


## Sample every frame from now on, until [method finish]: under [param host], after everything else has processed it ([Sampler]).
func watch(host: Node) -> void:
	if _sampler == null:
		_sampler = Sampler.new()
		_sampler.audit = self
		host.add_child(_sampler)
	if not RigSamples.answers(_format):
		_write()


## Stop sampling and keep what was found, whole.
func finish() -> void:
	if _sampler != null and is_instance_valid(_sampler):
		_sampler.queue_free()
	_sampler = null
	_write(true)


## What samples a render nothing draws: last of everything each frame, so it reads the show as that frame left it.
class Sampler extends Node:
	var audit: RenderAudit = null

	func _init() -> void:
		process_priority = 1 << 30

	func _process(_dt: float) -> void:
		if audit != null:
			audit._frame()


## Frame [param frame] (a [ShowAudit] frame) audited: for a test, which hands in frames it made.
func add(frame: Dictionary) -> void:
	if parted:
		return
	var t := float(frame.get("t", 0.0))
	_mark(t, frame)
	if parted:
		_write()
		return
	_audit.add(frame)
	_from = minf(_from, t)
	_to = maxf(_to, t)
	if Time.get_ticks_msec() - _wrote_at >= int(WRITE_EVERY * 1000.0):
		_write()


# Where everything shown stands, kept once every EVERY seconds - and held against the audit it goes on from where that begins.
func _mark(t: float, frame: Dictionary) -> void:
	var key := str(int(floorf(t / AuditReuse.EVERY) * AuditReuse.EVERY))
	if key == "0" or _marks.has(key) or t - float(key) > 0.5:
		return
	var there := {}
	var things: Dictionary = frame.get("things", {})
	for k: Variant in things:
		if bool((things[k] as Dictionary)["shown"]):
			there[k] = _stands((things[k] as Dictionary)["xf"])
	if frame.get("eye") is Dictionary and (frame["eye"] as Dictionary).has("xf"):
		there["eye"] = _stands((frame["eye"] as Dictionary)["xf"])
	_marks[key] = there
	if not _before.is_empty() and int(key) == int(_on_from):
		var why := differs((_before["marks"] as Dictionary)[key], there)
		parted = not why.is_empty()
		if parted:
			parted_now.emit()
		print("ghost audit: at %s s %s" % [key, "all stands as it did" if why.is_empty() else "not as it did - " + why])


static func _stands(xf: Transform3D) -> Array:
	var out: Array = []
	for v: Vector3 in [xf.origin, xf.basis.x, xf.basis.y]:
		for i in 3:
			out.append(snappedf(v[i], 0.0001))
	return out


## What stands otherwise in [param now] than in [param was] (two marks), "" for nothing.
static func differs(was: Dictionary, now: Dictionary) -> String:
	for k: Variant in was:
		if not now.has(k):
			return "%s is gone" % k
	for k: Variant in now:
		if not was.has(k):
			return "%s is there" % k
		var a: Array = was[k]
		var b: Array = now[k]
		for i in b.size():
			if absf(float(a[i]) - float(b[i])) > SAME:
				return "%s is elsewhere" % k
	return ""


func _frame() -> void:
	if _format == null or not is_instance_valid(_format) or not RigSamples.answers(_format):
		return
	var f := _samples.frame(_format, float(_clock.call()))
	if not f.is_empty():
		add(f)


func _write(done := false) -> void:
	if _path.is_empty():
		return
	var answers := _format != null and is_instance_valid(_format) and RigSamples.answers(_format)
	var found: Array = []
	for f: Variant in _audit.findings():
		var d: Dictionary = (f as Dictionary).duplicate()
		d["things"] = Array(d.get("things", []))
		if _before.is_empty() or float(d["t1"]) >= _on_from:
			found.append(d)
	var from := _from if _from < INF else 0.0
	var to := _to if _to > -INF else 0.0
	var marks := _marks
	var frames := _audit.frame_count()
	if not _before.is_empty():
		found = (_before["findings"] as Array).filter(func(f: Dictionary) -> bool: return float(f["t1"]) < _on_from) + found
		from = float(_before.get("from", 0.0))
		to = maxf(to, _on_from)
		marks = {}
		for k: String in _before["marks"]:
			if float(k) <= _on_from:
				marks[k] = _before["marks"][k]
		marks.merge(_marks)
	Files.write_json(_path, {"audited": answers, "frames": frames, "from": from, "to": to, "length": length, "done": done,
		"findings": found, "built": _audit.built(), "marks": marks, "parted": parted, "on_from": _on_from})
	_wrote_at = Time.get_ticks_msec()


## What a render left at [param path]; {} where it left nothing.
static func read(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


## Every finding in [param found] (as [method read] gives it), the worst first: none where nothing was audited.
static func ranked(found: Dictionary) -> Array:
	var by: Array = (found.get("findings", []) as Array).duplicate() if bool(found.get("audited", false)) \
		and found.get("findings") is Array else []
	by.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _share(a) > _share(b))
	return by


## Finding [param f] in a line: what did it, when and how much, after its rule's name where [param named].
static func line_of(f: Dictionary, named := true) -> String:
	var rule := String(f["rule"])
	return "%s%s at %s (%s)" % [(Registry.label(ShowAudit.RULES, rule) + ": ") if named else "",
		", ".join(PackedStringArray(f["things"])), Clock.text(float(f["at"])), ShowAudit.amount(rule, float(f["worst"]))]


## How far past what its rule allows finding [param f] went: a share, so wrongs of different kinds are ranked together.
static func _share(f: Dictionary) -> float:
	var row: Dictionary = ShowAudit.RULES.get(String(f["rule"]), {})
	var allow := 0.0
	for k: Variant in ["allow", "clear", "most", "fast", "jump", "longest", "match"]:
		if row.has(k):
			allow = float(row[k])
			break
	return float(f["worst"]) / allow if allow > 0.0 else float(f["worst"])
