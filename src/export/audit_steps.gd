extends RefCounted
class_name AuditSteps

## AuditSteps - the show audit before the export: the episode played as its export will play it and every frame checked against
## what must always hold ([ShowAudit]), as a row of the note's Pipeline card ([MadeSteps]), with each thing it finds a row whose ▶
## takes the stage there. The reading's panel adds it to its Pipeline card after every card's; it is listed where the format
## showing the note answers the audit ([RigSamples]) and the note has an episode, and made last, once nothing holds an export
## back. Its frames a second are the export's at its usual quality ([method fps]): what moves frame by frame is only the export's
## at its rate.
##
## AN AUDIT RUN IS THE EXPORT'S RENDER WITH NOTHING RECORDED: the same invocation ([method Exporter.show_args]) with `--headless`
## and `--audit-run` in place of Movie Maker, its clock counted from frames as fast as they come ([member Spectrum.free_clock]),
## sampled after each frame ([RenderAudit]) - so what it finds is what the export would
## show, and an export audits nothing itself. It plays a copy of the
## episode's take whose sidecar holds the note as it stands now, as an export's copy does ([method ReadingPanel.audit_take]); its
## spectrum is the take's, baked once and kept for the next run (`--bake-from`). It runs beside the app at the lowest priority.
##
## What it found is the episode's: `audit.json` in its folder ([constant FILE], as [RenderAudit] writes it) and what it was made
## from beside it ([constant OF], [AuditReuse]) - STALE once something that moves a thing is other than it was. IT BRINGS ITSELF
## UP TO DATE: missing, stale or ended short, it is played by itself once what it is made from has settled and nothing else is
## running (never in a test), from the moment that changed, or where it stopped, all before it kept ([method RenderAudit.onto]).
## What is running is kept by the episode's folder ([member _runs]), so a panel built anew over the note takes up a run under way.
## Stop ends it; what it found so far is kept, said as stopped.
##
## Test: tests/export/audit_steps_check.gd.

## Its one step, and a row for each thing it found.
const STEPS := {
	"audit": {"label": "Show audit",
		"blurb": "The episode played as its export plays it, nothing drawn, each frame checked against what must always hold.",
		"rules": "export/audit", "again": true, "local": true, "lasts": "a few minutes, beside the app"},
	"found:K": {"label": "Found", "blurb": "Something the show audit found, worst first: its ▶ takes the stage to it.",
		"group": "Found", "each": "found_keys"},
}
## What it found, and what that was made from, in the episode's folder.
const FILE := "audit.json"
const OF := "audit_of.json"
## The episode's files an audit is made from, besides its note and the take's sidecar.
const READS := ["own.json", "plan.json", "table.json", "game.json", "acting.json"]
## Where a run's scratch is kept (the take's copy, the show's settings, the storyboard), a folder for each episode.
const SCRATCH := "user://audit"
## What is made from goes unchanged this long before a run begins by itself (ms).
const SETTLED_MS := 15000
## How far before what it found the ▶ takes the stage (s).
const LEAD := 1.0

## The section it hands the Pipeline card.
var section: MadeSteps
## What it asks of the panel: `feed` () -> EpisodeFeed, `note` () -> String (the note's path), `blocked` () -> String (why an
## export may not be made yet), `quiet` () -> bool (nothing else is running), `take` () -> Dictionary (the take an export plays
## now: `{take, side}`, or `{error}`), `plan` () -> Dictionary (the show's plan, [method Exporter.board_arg]).
var host := {}

## Each episode folder's run under way: `{pid, scratch}`, or `{preparing: true}` while its take is copied.
static var _runs := {}
## Why each episode folder's last run could not start or ended short, until another starts.
static var _why := {}
## What each episode folder's last run was of, where it was stopped, failed or could not start: none begins by itself until that
## changes.
static var _left := {}

var _read_at := {}               # a file -> the time it changed when last read ([method _json])
var _read := {}                  # ...and what it held
var _from := {}                  # what an audit is made from as it stands ([method made_from])
var _from_files := PackedStringArray()   # ...the files it was read from
var _from_at := PackedInt64Array()       # ...and the time each changed
var _owed := {}                  # what was owed an audit when last looked at ([method _look])
var _owed_at := 0                # ...and since when (ms)


## Asking [param asks] of the panel ([member host]).
static func of(asks: Dictionary) -> AuditSteps:
	var a := AuditSteps.new()
	a.host = asks
	a.section = MadeSteps.of("Show audit", STEPS, a)
	return a


# --- what the panel hands -------------------------------------------------------------------------------------------------

func _feed() -> EpisodeFeed:
	var f: Callable = host.get("feed", Callable())
	return f.call() as EpisodeFeed if f.is_valid() else null


## The episode's folder, "" for none.
func folder() -> String:
	var feed := _feed()
	return feed.folder() if feed != null else ""


func _take() -> String:
	var feed := _feed()
	var t := feed.take() if feed != null else ""
	return t if not t.is_empty() and FileAccess.file_exists(t) else ""


func _blocked() -> String:
	var f: Callable = host.get("blocked", Callable())
	return String(f.call()) if f.is_valid() else ""


# --- where it stands --------------------------------------------------------------------------------------------------------

## What the episode's last audit wrote ([RenderAudit]'s file), {} for none.
func found() -> Dictionary:
	var d := folder()
	return _json(d.path_join(FILE)) if not d.is_empty() else {}


## Whether an audit of the episode is running (or its take being made ready for one).
func running() -> bool:
	var run: Dictionary = _runs.get(folder(), {})
	if run.is_empty():
		return false
	if bool(run.get("preparing", false)):
		return true
	return Subprocess.alive(int(run["pid"]))


## What an audit of the episode is made from as it stands ([method AuditReuse.made_of]), worked out again only when a file of it
## changed: its note, [constant READS] and its take's sidecar.
func made_from() -> Dictionary:
	var d := folder()
	var note: Callable = host.get("note", Callable())
	var take := _take()
	var files := PackedStringArray([String(note.call()) if note.is_valid() else "",
		"" if take.is_empty() else take.get_basename() + ".json"])
	for f: String in READS:
		files.append(d.path_join(f))
	var at := PackedInt64Array()
	for f: String in files:
		at.append(FileAccess.get_modified_time(f) if not f.is_empty() and FileAccess.file_exists(f) else 0)
	if _from_files != files or _from_at != at:
		_from_files = files
		_from_at = at
		var whole: Array = [AuditReuse.told(FrontMatter.read_block(FileAccess.get_file_as_string(files[0])).get("data", {})
			as Dictionary, AuditReuse.IDLE) if at[0] > 0 else {}]
		for i in READS.size():
			var got := _json(files[i + 2])
			whole.append(AuditReuse.told(got, AuditReuse.UNSEEN) if READS[i] == "plan.json" else got)
		_from = AuditReuse.made_of(whole, _json(files[1]))
	return _from


## The moment up to which the last audit holds: INF all of it.
func holds_to() -> float:
	return AuditReuse.holds_to(_json(folder().path_join(OF)), made_from())


## Whether what the last audit was made from has changed since.
func stale() -> bool:
	return holds_to() < INF


## What it found, worst first ([method RenderAudit.ranked]).
func ranked() -> Array:
	return RenderAudit.ranked(found())


func found_keys() -> Array:
	var out: Array = []
	for i in ranked().size():
		out.append(str(i))
	return out


## The audit, then each thing it found, worst first ([StepPlan]).
func made_steps() -> Array:
	return ["audit"] + StepPlan.each("found:K", found_keys())


# --- the steps' maker: what [MadeSteps] asks ----------------------------------------------------------------------------------

func made_shown() -> bool:
	return RigSamples.answers(Director.shown_format()) and not folder().is_empty()


func step_row(step: String, r: PipelineRow) -> void:
	if step == "audit":
		_audit_row(r)
		return
	var all := ranked()
	var i := int(StepPlan.k_of(step))
	if i < 0 or i >= all.size():
		r.state = "none"
		return
	var f: Dictionary = all[i]
	var rule := String(f["rule"])
	r.state = "found"
	r.label = Registry.label(ShowAudit.RULES, rule)
	r.said = RenderAudit.line_of(f, false) + ((" - " + String(f["say"])) if not String(f.get("say", "")).is_empty() else "")
	r.tip = "%s\n\n%s" % [r.said, Registry.blurb(ShowAudit.RULES, rule)]
	var at := maxf(float(f.get("t0", f.get("at", 0.0))) - LEAD, 0.0)
	r.go = "Show it on the stage: the show goes to %s, a moment before it begins." % Clock.text(at)
	r.make = func() -> void: Spectrum.seek(at)


func _audit_row(r: PipelineRow) -> void:
	var d := folder()
	var got := found()
	var why := String(_why.get(d, ""))
	var length := float(got.get("length", 0.0))
	var n := ranked().size()
	if running():
		r.state = "running"
		var run: Dictionary = _runs.get(d, {})
		if bool(run.get("preparing", false)) or got.is_empty():
			r.said = "Making the take ready to play beside the app…"
		else:
			var to := float(got.get("to", 0.0))
			r.said = "Playing the episode as its export will, nothing drawn: %s%s" % [
				("%d%% (%s of %s)" % [int(100.0 * to / length), Clock.text(to), Clock.text(length)]) if length > 0.0
					else Clock.text(to),
				(" - %d found so far" % n) if n > 0 else ""]
		return
	if not why.is_empty():
		r.state = "failed"
		r.said = why
		return
	if got.is_empty() or not bool(got.get("audited", false)):
		r.state = "missing"
		if _take().is_empty():
			r.said = "Waits for the episode's take (its Voice)."
		elif not _blocked().is_empty():
			r.said = "Waits for: " + _blocked()
		else:
			r.said = "Not run yet: it plays the episode as its export will and says what is wrong - " + _waits()
		return
	r.state = "stale" if stale() else "made"
	var counts := {}
	for f: Variant in ranked():
		var label := Registry.label(ShowAudit.RULES, String((f as Dictionary)["rule"]))
		counts[label] = int(counts.get(label, 0)) + 1
	var parts := PackedStringArray()
	for k: String in counts:
		parts.append("%d %s" % [counts[k], k])
	r.said = ("Clean over %s" % Clock.text(length)) if n == 0 \
		else "%d found over %s: %s" % [n, Clock.text(length), ", ".join(parts)]
	if not bool(got.get("done", false)):
		r.said += " - stopped at %s" % Clock.text(float(got.get("to", 0.0)))
	if r.state == "stale":
		var to := holds_to()
		r.said += " - the show has changed since%s: %s" % [(" from " + Clock.text(to)) if to > 0.0 else "", _waits()]
	elif not bool(got.get("done", false)):
		r.said += ": " + _waits()
	var cut := Episode.cut_said(int(_json(_take().get_basename() + ".json").get("cut", 0)))
	if not cut.is_empty():
		r.said = "⚠  %s  %s" % [cut, r.said]


# What an audit owed waits for, in words.
func _waits() -> String:
	return "Generate plays it" if _left.get(folder(), {}) == made_from() else "played on its own once nothing else is running"


func made_missing() -> bool:
	if running() or _take().is_empty() or not _blocked().is_empty():
		return false
	var got := found()
	return got.is_empty() or not bool(got.get("done", false)) or stale() or not String(_why.get(folder(), "")).is_empty()


func made_busy() -> bool:
	return running()


## Regenerate: played again, once there is something for it to play.
func made_remakes() -> Array:
	return ["audit"] if not found().is_empty() and not _take().is_empty() and _blocked().is_empty() else []


## While its take is being copied there is no run to stop yet.
func made_stops() -> bool:
	return (_runs.get(folder(), {}) as Dictionary).has("pid")


func made_generate() -> void:
	if made_missing():
		step_redo("audit")


func made_stop() -> void:
	var d := folder()
	var run: Dictionary = _runs.get(d, {})
	if run.has("pid"):
		Subprocess.stop(int(run["pid"]))
		_left[d] = made_from()
		_end(d)


func made_tick() -> void:
	# (a run that ended: its scratch taken away, and why it ended short said where it did)
	for d: String in _runs.keys():
		var run: Dictionary = _runs[d]
		if run.has("pid") and not Subprocess.alive(int(run["pid"])):
			_end(d)
	_look()


## An audit owed begun by itself, where it may be: one at a time.
func _look() -> void:
	# (what runs on its own is the author's app's, never a test's)
	if Settings.is_read_only() or Settings.is_probe_launch(OS.get_cmdline_args()) or not _runs.is_empty() or not made_shown():
		return
	var quiet: Callable = host.get("quiet", Callable())
	if not quiet.is_valid() or not bool(quiet.call()) or not made_missing():
		_owed = {}
		return
	var now := made_from()
	if _left.get(folder(), {}) == now:
		return
	if _owed != now:
		_owed = now
		_owed_at = Time.get_ticks_msec()
	elif Time.get_ticks_msec() - _owed_at >= SETTLED_MS:
		_owed = {}
		step_redo("audit")
		# (not started: the take is not of the words yet, and is said again by itself, which changes what is owed)
		if not running():
			_left[folder()] = now
			_why.erase(folder())


func step_redo(step: String) -> void:
	if step != "audit":
		return
	var d := folder()
	if d.is_empty() or running():
		return
	_why.erase(d)
	_left.erase(d)
	var blocked := _blocked()
	if not blocked.is_empty():
		_why[d] = "Not yet - " + blocked
		return
	var take: Callable = host.get("take", Callable())
	var got: Dictionary = take.call() if take.is_valid() else {"error": "nothing hands it the take"}
	if got.has("error"):
		_why[d] = String(got["error"])
		return
	_start(d, String(got["take"]), got["side"] as Dictionary)


# --- a run ----------------------------------------------------------------------------------------------------------------

## A run of the episode in [param d] started: its take [param take] copied into its scratch with [param side] as its sidecar (off
## the app's thread), what it is made from noted, and the render launched headless at the lowest priority.
func _start(d: String, take: String, side: Dictionary) -> void:
	var scratch := ProjectSettings.globalize_path(SCRATCH).path_join(str(absi(hash(d))))
	_runs[d] = {"preparing": true}
	WorkWatch.moved()
	var copy := scratch.path_join("take.wav")
	var why: String = await Workers.away(func() -> String:
		var err := Files.copy(take, copy)
		return err if not err.is_empty() else Files.write_text(copy.get_basename() + ".json", JSON.stringify(side)),
		"an audit's take", "the take could not be copied")
	if not why.is_empty():
		_runs.erase(d)
		_why[d] = "⚠  " + why
		WorkWatch.moved()
		return
	var show := scratch.path_join("show.cfg")
	if Director.write_show_settings(show) != OK:
		_runs.erase(d)
		_why[d] = "⚠  The show's settings could not be written for the audit."
		WorkWatch.moved()
		return
	var plan: Callable = host.get("plan", Callable())
	var board := Exporter.board_arg(plan.call() if plan.is_valid() else {}, scratch.path_join("storyboard.yaml"))
	var cache := SpectrumBake.cache_path(take)
	var out := d.path_join(FILE)
	# what still holds of the last audit is kept, and the run goes on from there - but where one that went on found things
	# elsewhere
	var was := found()
	var before := scratch.path_join("before.json")
	var at := 0.0 if bool(was.get("parted", false)) or not bool(was.get("audited", false)) \
		else AuditReuse.begin_at(was, holds_to())
	if at > 0.0 and not Files.copy(out, before).is_empty():
		at = 0.0
	Files.remove(out)
	Files.write_json(d.path_join(OF), made_from())
	var args := args_of(copy, cache if FileAccess.file_exists(cache) else "", take, show, board, out, before, at)
	var exe := OS.get_executable_path()
	var nice := "/usr/bin/nice"
	var pid := Subprocess.start(nice, PackedStringArray(["-n", "19", exe]) + args, "audit") \
		if OS.get_name() == "Linux" and FileAccess.file_exists(nice) else Subprocess.start(exe, args, "audit")
	if pid <= 0:
		_runs.erase(d)
		_why[d] = "⚠  The audit could not be started."
		WorkWatch.moved()
		return
	_runs[d] = {"pid": pid, "scratch": scratch}
	print("ghost: auditing %s (pid %d) -> %s" % [d.get_file(), pid, out])
	WorkWatch.moved()


## The frames a second an audit run counts: the export's own at its usual quality for the show's frame, since what moves on the
## frames (a step of physics, a thing eased frame by frame) is only the export's at its rate.
static func fps() -> int:
	return int((Exporter.qualities_for(Director.resolved_frame())[Exporter.DEFAULT_QUALITY] as Dictionary)["fps"])


## The words an audit run is launched with: the export's render of the take's copy [param copy] ([method Exporter.show_args]),
## its spectrum [param cache] ("" baked by the run from [param take] and kept), the show's settings at [param show], the
## storyboard [param board], headless, as fast as its frames come, its findings written at [param out] - on from the audit kept at
## [param before] at [param at], where that is past the start.
static func args_of(copy: String, cache: String, take: String, show: String, board: String, out: String,
		before := "", at := 0.0) -> PackedStringArray:
	var args := Subprocess.own_log("audit") + PackedStringArray(["--headless"]) + Boot.project_args() \
		+ PackedStringArray(["--fixed-fps", str(fps()), "--"])
	args.append_array(Exporter.show_args(copy, cache, show, board))
	if cache.is_empty():
		args.append_array(PackedStringArray(["--use-bake", "--bake-from", take]))
	args.append_array(PackedStringArray(["--audit-run", "--audit-file", out]))
	if at > 0.0:
		args.append_array(PackedStringArray(["--audit-onto", before, "--audit-from", "%.3f" % at,
			"--from", "%.3f" % maxf(at - RenderAudit.LEAD_IN, 0.0)]))
	return args


## The run of the episode in [param d] ended (or was stopped): its scratch taken away, and where it ended short, said so.
func _end(d: String) -> void:
	var run: Dictionary = _runs.get(d, {})
	_runs.erase(d)
	# (its last words may have come within the second of the ones before: read again whatever the file's time says)
	_read_at.erase(d.path_join(FILE))
	var scratch := String(run.get("scratch", ""))
	if not scratch.is_empty():
		for f: String in ["take.wav", "take.json", "show.cfg", "storyboard.yaml", "before.json"]:
			if FileAccess.file_exists(scratch.path_join(f)):
				Files.remove(scratch.path_join(f))
	var got := found()
	if bool(got.get("parted", false)) and d == folder():
		print("ghost: the audit of %s plays the whole show: what came before is not as it was" % d.get_file())
		step_redo.call_deferred("audit")
	elif got.is_empty():
		_left[d] = _json(d.path_join(OF))
		_why[d] = "⚠  The audit ended before it wrote anything: its log is user://logs/audit.log."
	elif not bool(got.get("done", false)):
		print("ghost: the audit of %s ended at %s, short of the end" % [d.get_file(), Clock.text(float(got.get("to", 0.0)))])
	WorkWatch.moved()


## Every file read again at the next ask, whatever its time says (a file's time is whole seconds: one written twice within a
## second reads as unchanged).
func forget() -> void:
	_read_at.clear()
	_from_at.clear()


## The JSON at [param path], read again only when it changed: {} for none.
func _json(path: String) -> Dictionary:
	var at := FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0
	if at == 0:
		return {}
	if int(_read_at.get(path, -1)) != at:
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		_read[path] = v if v is Dictionary else {}
		_read_at[path] = at
	return _read[path]
