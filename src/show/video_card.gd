extends VBoxContainer
class_name VideoCard

## VideoCard - the note's videos, each from an address or a file, seen over the whole frame ([FilmOver]): a list of entries, "+
## Add" offering the two. AN ADDRESS IS PASTED AND PLAYS: fetched once and kept as a Sound's stream is ([MediaFeed], [FilmFiles]),
## nothing here knowing one site from another; the card moves a fetch along as it draws, and an export waits for it.
##
## WHAT TIMES THE NOTE IS WORKED OUT FROM WHAT IS ATTACHED: with no voice and no song ([param ctx]'s `clock_by`) its first video
## does, with its own sound ([method playable]); beside one, every video is laid over the show from its Shift by, its sound heard
## with it. A note with videos and no Format is shown in the `video` format, which has nothing of its own in the frame.
##
## Its block is `video:`, `{videos: [{address | path, into, play, start, loop, fit, level}]}`. What is ready is handed to the
## Director as it stands ([member Director.videos]), so a change is seen as it plays and an export has what was seen.
##
## Test: tests/show/film_over_check.gd.

const KEY := "video"
## The format a note with videos and no Format is shown in.
const ALONE := "video"
## What "+ Add" offers.
const KINDS := {
	"address": {"label": "From an address",
		"blurb": "A video's page (YouTube and the many sites like it), a stream's address, or a video file's on the web. Fetched once and kept, so the show always has the same picture, even with the page gone. A live one keeps its first ten minutes."},
	"path": {"label": "From a file", "blurb": "A video on this computer, played where it lies."},
}
## A video's sound beside a voice or a song until its Level is set (dB over its own); alone, as it is.
const UNDER := -12.0
const ROWS := {
	"fit": {"type": "choice", "label": "Frame", "options": ["whole", "fill"], "default": "whole",
		"labels": {"whole": "All of it", "fill": "Fills the frame"},
		"blurb": "How a picture of another shape than the frame meets it: all of it, black beside it, or the frame filled and what is past it cut off."},
	"level": {"type": "level", "label": "Level", "default": 0.0,
		"blurb": "How loud its own sound is, in dB, all the way down to off."},
	"loop": {"type": "toggle", "label": "Loop", "default": false,
		"blurb": "It plays again from its Start at each time it ends, to the end of the show."},
}
const STEPS := {"video:K": {"label": "Video", "blurb": "A video fetched once and kept, its sound taken out.", "local": true}}
## Seconds between looks at what is being fetched or read.
const LOOK_S := 0.5

## The video that times the note is there, or is another: the panel opens the note again around it.
signal made(track: String)
signal noted(text: String)

var _block := {"videos": []}
var _clock_by := ""
var _alone := false                # nothing else shows the note: it is shown in [constant ALONE]
var _open := {}
var _section: MadeSteps
var _list: VBoxContainer
var _none: Label
var _entries: Array[EntryCard] = []
var _stamp := "-"
var _look_in := 0.0
var _track := ""                   # what timed the note as the panel came up
var _dialog: FileDialog = null


static func for_note(ctx: Dictionary) -> VideoCard:
	var card := VideoCard.new()
	card._clock_by = String(ctx.get("clock_by", ""))
	card._alone = Components.holder("presentation", ctx.get("attached", [])).is_empty()
	var blocks: Dictionary = ctx.get("blocks", {})
	if blocks.get(KEY) is Dictionary:
		card.apply(blocks[KEY] as Dictionary)
	card._track = card.playable()
	return card


func _init() -> void:
	add_theme_constant_override("separation", 6)
	var add := MenuButton.new()
	add.text = "+ Add"
	add.flat = false
	add.tooltip_text = "A video over the frame: from an address, or a file."
	for k: String in KINDS:
		add.get_popup().add_item(Registry.label(KINDS, k))
		add.get_popup().set_item_tooltip(-1, Registry.blurb(KINDS, k))
	add.get_popup().id_pressed.connect(func(id: int) -> void: _add(String(KINDS.keys()[id])))
	add_child(add)
	_none = Controls.words("Nothing added: + Add takes a video's address, or a file.", 12)
	add_child(_none)
	_list = Controls.column(4)
	add_child(_list)
	_section = MadeSteps.of("Video", STEPS, self)


func _enter_tree() -> void:
	if _alone:
		Director.pin_format(ALONE, self)
	_hand()
	# (a read-only process, the stage's, fetches nothing and is told the videos as any of the show's values)
	set_process(not Settings.is_read_only())


func _exit_tree() -> void:
	Director.unpin_format(self)


func capture() -> Dictionary:
	return _block.duplicate(true)


func apply(block: Dictionary) -> void:
	var now := block.duplicate(true)
	now["videos"] = (now.get("videos", []) as Array).filter(func(v: Variant) -> bool: return v is Dictionary) \
		if now.get("videos") is Array else []
	if now == _block:
		return
	_block = now
	_show()
	_hand()


func videos() -> Array:
	return _block["videos"]


func pipeline() -> PipelineSection:
	return _section


# --- what plays ---------------------------------------------------------------------------------------

## What video [param v] plays: its address, or its file.
static func what_of(v: Dictionary) -> String:
	return String(v.get("address", v.get("path", ""))).strip_edges()


## Whether video [param i] times the note: the first, where nothing else does.
func times(i: int) -> bool:
	return i == 0 and _clock_by.is_empty()


## What times the note: its first video's sound (as long a silence, for one with none), "" where another thing does or it is not
## there yet.
func playable() -> String:
	if videos().is_empty() or not _clock_by.is_empty():
		return ""
	return String(FilmFiles.record_of(what_of(videos()[0])).get("track", "")) if not what_of(videos()[0]).is_empty() else ""


func ready_to_play() -> bool:
	return not playable().is_empty()


## The videos that are there, as the Director plays them ([FilmOver]).
func rows() -> Array:
	var out: Array = []
	for i in videos().size():
		var v: Dictionary = videos()[i]
		var film := FilmFiles.record_of(what_of(v)) if not what_of(v).is_empty() else {}
		if not bool(film.get("ready", false)):
			continue
		out.append({"video": film["video"], "sound": film["sound"], "secs": film["secs"], "size": film["size"],
			"fps": film["fps"], "start": float(v.get("start", 0.0)), "into": float(v.get("into", 0.0)),
			"play": float(v.get("play", 0.0)), "loop": bool(v.get("loop", false)), "fit": String(v.get("fit", "whole")),
			"level": level_of(v), "clock": times(i)})
	return out


func level_of(v: Dictionary) -> float:
	return float(v.get("level", 0.0 if _clock_by.is_empty() else UNDER))


func _hand() -> void:
	if is_inside_tree():
		Director.set_videos(rows())


func _process(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_S
	FilmFiles.pump()
	_hand()
	_say_lines()
	var track := playable()
	if track != _track and (not track.is_empty() or videos().is_empty()):
		_track = track
		made.emit(track)


# --- the card -----------------------------------------------------------------------------------------

## Video [param i]'s name and line as it stands.
func said_of(i: int) -> Array[String]:
	var v: Dictionary = videos()[i]
	var what := what_of(v)
	if what.is_empty():
		return ["A video", "No address yet: paste one." if v.has("address") else "No file yet: Choose… one."]
	var film := FilmFiles.record_of(what)
	var title := "▶  " + String(film["title"])
	if not bool(film["ready"]):
		var why := String(film["why"])
		return [title, ("Not fetched: %s." if bool(film["failed"]) else "%s") % why.trim_suffix(".")]
	var size: Array = film["size"]
	var parts := PackedStringArray(["%s%s"
		% ["The first " if bool(film.get("cut", false)) else "", Clock.text(float(film["secs"]))],
		"%d x %d" % [int(size[0]), int(size[1])]])
	if times(i):
		parts.append("times the show")
	else:
		var start := float(v.get("start", 0.0))
		var into := float(v.get("into", 0.0))
		parts.append("over the frame from %s" % TimeField.said(start))
		if into > 0.0:
			parts.append("starting %s in" % TimeField.said(into))
		if bool(v.get("loop", false)):
			parts.append("looped")
	return [title, " · ".join(parts)]


func _say_lines() -> void:
	for i in mini(_entries.size(), videos().size()):
		var said := said_of(i)
		if _entries[i].name_label.text != said[0] or _entries[i].line_label.text != said[1]:
			_entries[i].name_label.text = said[0]
			_entries[i].line_label.text = said[1]
			WorkWatch.moved()


## The entries drawn where what they are of changed, else their lines said again.
func _show() -> void:
	var stamp := JSON.stringify(videos().map(func(v: Dictionary) -> Array: return [what_of(v), v.has("address")]))
	_none.visible = videos().is_empty()
	if stamp == _stamp:
		_say_lines()
		return
	_stamp = stamp
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_entries = []
	for i in videos().size():
		var v: Dictionary = videos()[i]
		var said := said_of(i)
		var en := Entry.new(str(i), said[0], said[1], Registry.blurb(KINDS, "address" if v.has("address") else "path"))
		en.remove = _take_off.bind(i)
		en.remove_tip = "Take this video off the note."
		en.opens.append(_from_row(i))
		if not times(i):
			en.opens.append(_when_rows(i))
		en.opens.append(_form(i))
		if videos().size() == 1 and not _open.has(en.key):
			_open[en.key] = true
		var e := EntryCard.of(en, _open)
		_entries.append(e)
		_list.add_child(e)


func _changed() -> void:
	_show()
	_hand()


func _add(kind: String) -> void:
	if kind == "path":
		_choose(func(path: String) -> void:
			videos().append({"path": path})
			_changed())
		return
	_open[str(videos().size())] = true
	videos().append({"address": ""})
	_changed()
	var line := _entries[_entries.size() - 1].find_child("Address", true, false) as LineEdit
	if line != null and line.is_inside_tree():
		line.grab_focus.call_deferred()


func _take_off(i: int) -> void:
	if i < videos().size():
		videos().remove_at(i)
		_open = {}
		_stamp = "-"
		_changed()


func _row(label: String, box: VBoxContainer, what: Control) -> void:
	var r := Controls.row(6)
	var l := Controls.label(label, 12)
	l.custom_minimum_size = Vector2(72, 0)
	r.add_child(l)
	r.add_child(what)
	box.add_child(r)


func _from_row(i: int) -> Control:
	var box := Controls.column(4)
	if (videos()[i] as Dictionary).has("path"):
		box.add_child(Controls.button("Choose…", "Choose the video file.", func() -> void:
			_choose(func(path: String) -> void: _put(i, "path", path))))
		return box
	var line := LineEdit.new()
	line.name = "Address"
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.placeholder_text = "https://..."
	line.select_all_on_focus = true
	line.text = what_of(videos()[i])
	line.tooltip_text = Registry.blurb(KINDS, "address")
	line.text_submitted.connect(func(_t: String) -> void: line.release_focus())
	line.focus_exited.connect(func() -> void: take_address(i, line.text))
	_row("Address", box, line)
	return box


## Address [param t] taken for video [param i], and fetched; why not said where it is none.
func take_address(i: int, t: String) -> void:
	var a := t.strip_edges()
	if i >= videos().size() or a == what_of(videos()[i]):
		return
	if not a.is_empty() and MediaFeed.opened_by(a).is_empty():
		noted.emit("That is no address of a video: paste a page's (https://...), a stream's, or a file's path.")
		return
	_put(i, "address", a)


func _put(i: int, key: String, value: Variant) -> void:
	if i < videos().size():
		videos()[i][key] = value
		_changed()


func _when_rows(i: int) -> Control:
	var box := Controls.column(4)
	for row: Array in [
		["Start at", "into", "0:00", "How far into itself it starts: minutes and seconds (1:30), or seconds (90)."],
		["Play for", "play", "to its end", "How much of it plays: minutes and seconds, or seconds. Empty, to its end."],
		["Shift by", "start", "0:00", "How long after the show's first frame it comes in, the opening hold counted."]]:
		var key := String(row[1])
		var field := TimeField.new(String(row[3]), func() -> float:
				return float((videos()[i] as Dictionary).get(key, 0.0)) if i < videos().size() else 0.0,
			func(at: float) -> void:
				if at > 0.0:
					_put(i, key, at)
				else:
					(videos()[i] as Dictionary).erase(key)
					_changed(), String(row[2]))
		field.name = key
		field.refused.connect(func() -> void: noted.emit("%s reads a time as 1:30 or 90 seconds." % String(row[0])))
		_row(String(row[0]), box, field)
	return box


func _form(i: int) -> Control:
	var rows_of := ROWS.duplicate(true)
	if times(i):
		# (its sound is the show's own, and it runs as long as the show does)
		rows_of.erase("loop")
		rows_of.erase("level")
	else:
		rows_of["level"]["default"] = level_of({})
	return SchemaForm.bound(rows_of, func(k: String) -> Variant:
			return (videos()[i] as Dictionary).get(k) if i < videos().size() else null,
		func(k: String, v: Variant) -> void:
			if i >= videos().size():
				return
			if v == null:
				(videos()[i] as Dictionary).erase(k)
			else:
				videos()[i][k] = v
			_changed())


func _choose(done: Callable) -> void:
	if _dialog != null and is_instance_valid(_dialog):
		return
	_dialog = FileDialog.new()
	_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_dialog.access = FileDialog.ACCESS_FILESYSTEM
	# in the window, never the system's: the portal shows nothing on a Linux without one
	_dialog.use_native_dialog = false
	_dialog.title = "Choose a video"
	_dialog.filters = PackedStringArray([", ".join(FilmFiles.EXTS.map(func(e: String) -> String: return "*." + e)) + " ; Video"])
	var home := OS.get_system_dir(OS.SYSTEM_DIR_MOVIES)
	if not home.is_empty():
		_dialog.current_dir = home
	_dialog.size = Vector2i(820, 560)
	_dialog.file_selected.connect(done)
	_dialog.visibility_changed.connect(func() -> void:
		if not _dialog.visible:
			_dialog.queue_free())
	add_child(_dialog)
	_dialog.popup_centered()


# --- the Pipeline card ---------------------------------------------------------------------------------

func made_steps() -> Array:
	var out: Array = []
	for i in videos().size():
		if not what_of(videos()[i]).is_empty():
			out.append("video:%d" % i)
	return out


func step_row(step: String, r: PipelineRow) -> void:
	var i := int(StepPlan.k_of(step))
	if i >= videos().size():
		return
	var film := FilmFiles.record_of(what_of(videos()[i]))
	r.label = String(film["title"])
	r.state = "made" if bool(film["ready"]) else "failed" if bool(film["failed"]) else "running"
	r.said = said_of(i)[1]


func step_make(step: String) -> void:
	var i := int(StepPlan.k_of(step))
	if i < videos().size():
		FilmFiles.again(what_of(videos()[i]))


# A fetch is left to end: what it has is kept, and the next note that asks for the address finds it.
func made_stops() -> bool:
	return false


func made_stop() -> void:
	pass


func made_blocked() -> String:
	for i in videos().size():
		var what := what_of(videos()[i])
		if not what.is_empty() and not bool(FilmFiles.record_of(what)["ready"]):
			return "a video laid over the show is not there yet - %s" % said_of(i)[1].trim_suffix(".")
	return ""
