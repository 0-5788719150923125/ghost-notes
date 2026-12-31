extends RefCounted
class_name KeptTake

## KeptTake - an episode's whole reading, kept with it as one take: said on its own whenever the script or a voice changes, while
## nothing is being made and nothing plays, so it never takes the voice from a reading or a run; sentences said before are not
## said again. Play then plays it as the export will, and what plans on the words plans on when each is really said.
##
## One under way when what it is said from changes is let go at once, and the next is said once the script has been still for
## [constant STILL] seconds: an edit made in a few saves is said once, never once a save. One that failed, or that Stop ended, is
## not tried again until what it is said from changes or it is asked for; one with a line meant for an actor left in its reader's
## voice ([VoiceConvert]) is kept to be heard, and has failed. NEVER ON ITS OWN in a read-only session, a test or a probe.
##
## Use: hand it the reading, the episode open and whether work is under way; call [method look] as they move ([member waits]: look
## again), and list it beside the episode's steps ([member EpisodeRows.beside]). Test: tests/reading/episode_rows_check.gd.

## A take landed, was stopped or failed: [param line] for the person, "" for nothing to say.
signal ended(line: String)

## The longest its state stands before it is worked out again with nothing else changed (seconds): a voice's settings change no
## file.
const EVERY := 5.0
## How long the script stays unchanged before a take is said from it (seconds).
const STILL := 3.0

var reading: ReadingPanel
## The episode that is open: `() -> Episode`.
var episode: Callable
## Whether its steps are being made: `() -> bool`.
var making: Callable
## It could not be looked at (a show playing, a run making): look again.
var waits := false

var _saying := ""                # the folder of the episode whose take is being said, "" for none
var _saying_from := ""           # what it is being said from ([method sig])
var _stop := {}                  # what stops it ([method ReadingPanel.render_take])
var _now := {}                   # its state as last worked out ([method state])
var _failed := ""                # what the last one that failed was said from
var _stopped := ""               # what the one Stop ended was said from


func _init(panel: ReadingPanel, opened: Callable, works: Callable) -> void:
	reading = panel
	episode = opened
	making = works


func _open() -> Episode:
	return episode.call()


## What a take of the reading as it stands is said from ([method ReadingPanel.take_sig]): "" without a reading, and then only the
## script decides whether the take kept is the episode's.
func sig() -> String:
	return reading.take_sig() if reading != null else ""


## Whether the take kept is the one the script and voices make now, and what they make it from: `{sig, matches}`. Worked out again
## only when the script, the take or its record change, or [constant EVERY] has passed: it lays out the whole script and cast.
func state() -> Dictionary:
	var ep := _open()
	var at := Time.get_ticks_msec()
	var key := [ep.dir, EpisodeRows.stamp(ep.take_file().get_basename() + ".json"), EpisodeRows.stamp(ep.take_file()),
		EpisodeRows.stamp(ep.file_of("script"))]
	if not _now.is_empty() and _now["key"] == key and at - int(_now["at"]) < int(EVERY * 1000.0):
		return _now
	var said_from := sig()
	_now = {"at": at, "key": key, "sig": said_from, "matches": ep.take_matches(said_from)
		and not VoiceConvert.owed(ep.take_left())}
	return _now


func _owed() -> bool:
	var now := state()
	return not bool(now["matches"]) and not String(now["sig"]) in [_failed, _stopped]


## Looked at: said now where it is owed and may be.
func look() -> void:
	waits = false
	var ep := _open()
	if not _saying.is_empty() and ep != null and _saying == ep.dir and reading != null:
		# what is being said was changed under it: let go, and said again from the changed one once it is still
		if String(state()["sig"]) != _saying_from:
			_stop["why"] = "its script changed: it is said again from the new one"
			_stop["stop"] = true
		return
	if not _saying.is_empty() or ep == null or reading == null or Settings.is_read_only() or not ep.has("script"):
		return
	# (what runs on its own is the author's app's, never a test's, even one let to write)
	if Settings.is_probe_launch(OS.get_cmdline_args()):
		return
	if bool(making.call()) or Spectrum.transport_playing() or not reading.can_export_take():
		waits = true
		return
	if not _owed():
		return
	if Time.get_unix_time_from_system() - float(FileAccess.get_modified_time(ep.file_of("script"))) < STILL:
		waits = true
		return
	# (worked out again before it is said: the state held may be from before the voices' records came)
	_now = {}
	if not _owed():
		return
	var what: PackedStringArray = reading.sig_changes("", ep.take_file().get_basename() + ".json") if ep.take_matches() \
		else PackedStringArray(["the script"])
	print("ghost: take - %s changed, the take is said again" % ", ".join(what))
	say()


## Said now, and kept with its episode.
func say() -> void:
	var ep := _open()
	if reading == null or ep == null or not _saying.is_empty():
		return
	if Settings.is_read_only():
		ended.emit("This session is read-only (a render or a probe) - nothing is said here.")
		return
	_saying = ep.dir
	_saying_from = String(state()["sig"])
	# (every key there from the start: a worker reads it while it is set)
	_stop = {"stop": false, "why": ""}
	var stopped := _stop
	var path: String = await reading.render_take(stopped)
	_saying = ""
	_now = {}
	if bool(stopped.get("stop", false)):
		ended.emit("")
		return
	var err := "the voice made no take" if path.is_empty() else ep.keep_take(path)
	var still := ep == _open()
	_failed = String(state()["sig"]) if (not err.is_empty() or VoiceConvert.owed(reading.unconverted)) and still else ""
	ended.emit("" if not still else ("Could not keep the take: " + err if not err.is_empty()
		else "The take is kept (%s): Play plays it, and the show plans on its times." % Clock.text(ep.take_length())
			+ _unsampled()))


## What the take left out for want of an actor's recording ([member ReadingPanel.unsampled]), as a sentence; "" for nothing.
func _unsampled() -> String:
	var missed := reading.unsampled
	var left := "" if reading.unconverted.is_empty() else \
		" Lines meant for an actor's voice are in their reader's own: %s." % reading.unconverted
	if missed.is_empty():
		return left
	return left + " %d line%s %s no recording of %s, so %s left out - write %s from the actor's own lines: %s." % [missed.size(),
		"" if missed.size() == 1 else "s", "has" if missed.size() == 1 else "have", "it" if missed.size() == 1 else "them",
		"it is" if missed.size() == 1 else "they are", "it" if missed.size() == 1 else "them", "; ".join(missed)]


## Whether the open episode's take is being said.
func busy() -> bool:
	var ep := _open()
	return ep != null and _saying == ep.dir


## Stopped, and not begun again on its own until what it is said from changes or [method allow].
func stop() -> void:
	if _open() != null and reading != null:
		_stopped = String(state()["sig"])
	if not _saying.is_empty():
		_stop["stop"] = true


## One stopped, or that failed, may be said again.
func allow() -> void:
	_stopped = ""
	_failed = ""


## Whether Generate has it to say: not said from the script and voices as they stand, and it could be said now - whether or not it
## would be said by itself.
func owes() -> bool:
	var ep := _open()
	return ep != null and reading != null and not Settings.is_read_only() \
		and not Settings.is_probe_launch(OS.get_cmdline_args()) and ep.has("script") and reading.can_export_take() \
		and not bool(state()["matches"])


## Only episode folder [param dir]'s may go on ("" none): a take is said only while its episode is open.
func leave(dir := "") -> void:
	if not _saying.is_empty() and _saying != dir:
		_stop["stop"] = true


## Its row beside the episode's steps ([member EpisodeRows.beside]). Its ⟳ says it now.
func step_row(_step: String, r: PipelineRow) -> void:
	var ep := _open()
	var there := FileAccess.file_exists(ep.take_file())
	var now := state()
	var held := String(now["sig"]) in [_failed, _stopped] and not String(now["sig"]).is_empty()
	r.state = "running" if busy() \
		else ("made" if bool(now["matches"]) else ("stale" if there else ("missing" if owes() else "none")))
	r.said = "being said, a sentence at a time" if busy() else (Clock.text(ep.take_length()) if there else "")
	if not busy() and not bool(now["matches"]):
		var failed := held and String(now["sig"]) == _failed
		var left := ep.take_left() if failed and there else ""
		if failed:
			r.state = "failed"
		r.said += " - " if there else ""
		if not left.is_empty():
			r.said += "some lines are not in their actor's voice (%s): Generate tries again" % left
			r.wraps = true
		elif failed:
			r.said += "the voice made no take: Generate tries again"
		else:
			r.said += "stopped: Generate says it" if held else "said on its own once nothing else is running"
	r.tip = Rules.job("voice/reading", "kept")
	r.open = not bool(making.call()) and _saying.is_empty() and ep.has("script") and reading != null and reading.can_export_take()


func step_redo(_step: String) -> void:
	allow()
	say()
