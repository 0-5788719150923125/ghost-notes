extends VBoxContainer
class_name ViewCard

## ViewCard - the View: which version of the episode is on the stage, and so in the exported video - the script as it is written,
## or another language's with an actor's recordings kept or without ([Versions]) - and what else an export saves beside it. Picked
## while one plays, the other goes on from the same moment.
##
## Its Frame is what the show is watched in here ([constant Format.VIEWS]: ghosted, vertical, horizontal), the Format card's own
## until picked; an export is framed as the Format card says whatever is watched ([method Director.see_as]).
##
## Its lines are an entry each, the written one over what is said for it, written here by hand or by the note's writer
## ([VersionTake], which keeps them with the episode and makes the takes).
##
## Its block is `view:` (`{use, frame, saves, readers}`, each left out at its default). Test: tests/reading/view_card_check.gd.

const KEY := "view"
const USE := "use"
const FRAME := "frame"
const SAVES := "saves"
const READERS := "readers"
const BOTH := "both"
const NONE := "none"
## Seconds between looks at where its versions stand.
const LOOK_EVERY := 0.5

var _block := {}
var _workspace: ReadingPanel = null
var _form: SchemaForm
var _line: Label
var _write: Button
var _entry: EntryCard
var _seen := "-"
var _wait := 0.0
var _held := {}                 # a line's key -> its field


static func for_note(ctx: Dictionary) -> ViewCard:
	var c := ViewCard.new()
	c._workspace = ctx.get("workspace") as ReadingPanel
	return c


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_line = Controls.words("", 12)
	_line.modulate = Color(1, 1, 1, 0.75)
	_line.visible = false
	add_child(_line)
	var language := String(Versions.LANGUAGES[Versions.LANGUAGE]["label"])
	_write = Controls.button("Write them",
		"The note's writer writes the lines there are none of in %s. Yours are never written over."
		% language, func() -> void: _versions().translate())
	_write.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_write.visible = false
	add_child(_write)
	_entry = EntryCard.new("%s lines" % language, "", "What is said for each line of the script.")
	_entry.fill_on_open(_fill)
	add_child(_entry)
	_draw_form([])


func _enter_tree() -> void:
	_see()


func _exit_tree() -> void:
	Director.unsee(self)


# The show watched in the frame picked.
func _see() -> void:
	if is_inside_tree():
		Director.see_as(String(_block.get(FRAME, "")), self)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK_EVERY
		_look()


## What is saved beside an exported video, the version it shows apart: whether [param kind] is.
func saves(kind: String) -> bool:
	return kind != Versions.WRITTEN and String(_block.get(SAVES, Versions.MIXED)) in [kind, BOTH]


func capture() -> Dictionary:
	return _block.duplicate(true)


func apply(block: Dictionary) -> void:
	if block == _block:
		return
	_block = block.duplicate(true)
	_see()
	_seen = "-"
	_look()


func _versions() -> VersionTake:
	return _workspace.versions if _workspace != null and is_instance_valid(_workspace) else null


# Drawn again where who speaks, the lines or where they stand changed.
func _look() -> void:
	var of := _versions()
	var lines: Array[VersionTake.Line] = []
	if of != null:
		lines = of.lines()
	var said := of.line() if of != null else ""
	_line.text = said
	_line.visible = not said.is_empty()
	_write.visible = of != null and not of.translating() and of.missing(Versions.WHOLE) > 0 and Asking.jobs().closed().is_empty()
	var who: Array = []
	for l in lines:
		if not who.has(l.who):
			who.append(l.who)
	var now := JSON.stringify([_block, who, _views(), lines.map(func(l: VersionTake.Line) -> Array: return [l.key, l.recorded])])
	var done := lines.filter(func(l: VersionTake.Line) -> bool: return not l.said.is_empty()).size()
	_entry.visible = not lines.is_empty()
	_entry.line_label.text = "%d of %d" % [done, lines.size()]
	_entry.line_label.visible = true
	if now != _seen:
		_seen = now
		_draw_form(who)
		if _entry.open:
			_fill()
	for l in lines:
		var f: TextField = _held.get(l.key)
		if f != null and is_instance_valid(f) and not f.editing() and f.text != l.said:
			f.text = l.said


func _draw_form(who: Array) -> void:
	var labels := {}
	var tips := {}
	for kind: String in Versions.KINDS:
		labels[kind] = Versions.label_of(kind)
		tips[kind] = Versions.blurb_of(kind)
	var views := {}
	var views_say := {}
	for v in _views():
		views[v] = String(Format.VIEWS[v]["label"])
		views_say[v] = String(Format.VIEWS[v]["blurb"])
	var rows := {
		FRAME: {"label": "Frame", "control": "choice", "options": views.keys(), "default": views.keys()[0], "labels": views,
			"tips": views_say, "blurb": "What it is watched in here. An exported video is framed as the Format card says."},
		USE: {"label": "Version", "control": "choice", "options": Versions.KINDS.keys(), "default": Versions.WRITTEN,
			"labels": labels, "tips": tips,
				"blurb": "What Play plays and an exported video is heard in. The picture is the same."},
		SAVES: {"label": "Saved beside", "control": "choice", "options": [NONE, Versions.MIXED, Versions.WHOLE, BOTH],
			"default": Versions.MIXED, "labels": labels.merged({NONE: "Nothing", BOTH: "Both"}),
			"blurb": "Saved with an exported video: the version's whole sound, as long as the video, and its subtitles - what YouTube Studio takes for a video in another language."},
	}
	var row: Dictionary = Versions.LANGUAGES[Versions.LANGUAGE]
	var names := {}
	for reader: String in row["readers"]:
		names[reader] = reader.get_slice("_", 1).capitalize()
	for name: String in who:
		rows["reader:" + name] = {"label": "%s, read by" % name, "control": "choice", "options": row["readers"], "labels": names,
			"default": Versions.reader_for(_workspace._cast.cfg_of(name), Versions.LANGUAGE),
			"blurb": "Whose %s it is. A voice with an actor is still heard as the actor." % String(row["label"])}
	if _form != null:
		_form.queue_free()
	_form = SchemaForm.bound(rows, _value, _pick)
	add_child(_form)
	move_child(_form, 0)


# What the show can be watched in: its own frame's view first, then each other its format has the frame of.
func _views() -> PackedStringArray:
	var own := Format.view_of(Director.resolved_frame())
	var out := PackedStringArray([own])
	for v: String in Format.VIEWS:
		if v != own and v != "standard" and Format.supports(Director.resolved_format(), Format.frame_of(v)):
			out.append(v)
	return out


func _value(k: String) -> Variant:
	if k.begins_with("reader:"):
		var who: Variant = _block.get(READERS)
		return (who as Dictionary).get(k.trim_prefix("reader:")) if who is Dictionary else null
	return _block.get(k)


func _pick(k: String, v: Variant) -> void:
	if k.begins_with("reader:"):
		var who: Dictionary = (_block.get(READERS, {}) as Dictionary).duplicate()
		who[k.trim_prefix("reader:")] = v
		_block[READERS] = who
	else:
		_block[k] = v
	if k == FRAME:
		_see()
	if k == USE and _workspace != null:
		_workspace.doc_source().write_now()
		_workspace.follow_view()


# The lines, each over what is said for it.
func _fill() -> void:
	for c in _entry.options.get_children():
		c.queue_free()
	_held = {}
	var of := _versions()
	if of == null:
		return
	for l in of.lines():
		var over := Controls.words(l.line + (" (recorded)" if l.recorded else ""), 12)
		over.modulate = Color(1, 1, 1, 0.6)
		_entry.options.add_child(over)
		var f := TextField.new("", "", "What is said for this line. It may carry the script's own marks.")
		f.window_title = l.line
		f.text = l.said
		var key := l.key
		f.text_changed.connect(func() -> void: of.put(key, f.text))
		_held[key] = f
		_entry.options.add_child(f)
