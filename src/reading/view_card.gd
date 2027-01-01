extends VBoxContainer
class_name ViewCard

## ViewCard - the View: which version of the episode is on the stage, and so in the exported video - the script as it is written,
## or another language's with an actor's recordings kept or without ([Versions]; its languages are added and taken off here) - and
## what else an export saves beside it. Picked while one plays, the other goes on from the same moment.
##
## Its Frame is what the show is watched in here ([constant Format.VIEWS]: ghosted, vertical, horizontal), the Format card's own
## until picked; an export is framed as the Format card says whatever is watched ([method Director.see_as]).
##
## Each language is an entry, its lines in it: the written one over what is said for it, written here by hand or by the note's
## writer ([VersionTake], which keeps them with the episode and makes the takes).
##
## Its block is `view:` (`{use, frame, languages, saves, readers: {language: {speaker: reader}}}`, each left out at its default).
## Test: tests/reading/view_card_check.gd.

const KEY := "view"
const USE := "use"
const FRAME := "frame"
const SAVES := "saves"
const READERS := "readers"
const LANGUAGES := "languages"
const BOTH := "both"
const NONE := "none"
## Seconds between looks at where its versions stand.
const LOOK_EVERY := 0.5

var _block := {}
var _workspace: ReadingPanel = null
var _form: SchemaForm
var _line: Label
var _write: Button
var _list: VBoxContainer
var _add: MenuButton
var _entries := {}              # a language -> its entry
var _seen := "-"
var _wait := 0.0
var _held := {}                 # a language and a line's key -> its field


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
	_write = Controls.button("Write them",
		"The note's writer writes the lines there are none of. Yours are never written over.",
		func() -> void: _versions().translate())
	_write.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_write.visible = false
	add_child(_write)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	add_child(_list)
	_add = MenuButton.new()
	_add.text = "+ Add"
	_add.flat = false
	_add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_add.get_popup().index_pressed.connect(func(i: int) -> void:
		speak(String(_add.get_popup().get_item_metadata(i)), true))
	add_child(_add)
	_draw_languages()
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


## The languages it can be heard in beside its own, in the order they were added.
func languages() -> PackedStringArray:
	var said: Variant = _block.get(LANGUAGES, [Versions.LANGUAGE])
	return PackedStringArray((said as Array if said is Array else [Versions.LANGUAGE]).filter(func(l: Variant) -> bool:
		return Versions.LANGUAGES.has(l)))


## [param language] added, or taken off ([param on] false): what was written in it stays with the episode, and is there when it
## is added again.
func speak(language: String, on: bool) -> void:
	var now := Array(languages())
	now.erase(language)
	if on:
		now.append(language)
	_block[LANGUAGES] = now
	if now == [Versions.LANGUAGE]:
		_block.erase(LANGUAGES)
	if not Versions.ids(now).has(String(_block.get(USE, Versions.WRITTEN))):
		_block.erase(USE)
		if _workspace != null:
			_workspace.doc_source().write_now()
			_workspace.follow_view()
	_draw_languages()
	_seen = "-"
	_look()


# An entry for each language, and the others offered.
func _draw_languages() -> void:
	var now := languages()
	for l: String in _entries.keys():
		if not now.has(l):
			(_entries[l] as EntryCard).queue_free()
			_entries.erase(l)
	for l in now:
		if _entries.has(l):
			continue
		var e := EntryCard.new("%s lines" % String(Versions.LANGUAGES[l]["label"]), "",
			"What is said for each line of the script.")
		e.fill_on_open(_fill.bind(l))
		e.set_remove(speak.bind(l, false), "Take it off: its lines stay with the episode")
		_list.add_child(e)
		_entries[l] = e
	var menu := _add.get_popup()
	menu.clear()
	for l: String in Versions.LANGUAGES:
		if not now.has(l):
			menu.add_item(String(Versions.LANGUAGES[l]["label"]))
			menu.set_item_metadata(menu.item_count - 1, l)
	_add.visible = menu.item_count > 0


## What is saved beside an exported video, the version it shows apart: whether the one known by [param id] is, its kind in every
## language.
func saves(id: String) -> bool:
	return id != Versions.WRITTEN and languages().has(Versions.language_of(id)) \
		and String(_block.get(SAVES, Versions.MIXED)) in [Versions.kind_of(id), BOTH]


func capture() -> Dictionary:
	return _block.duplicate(true)


func apply(block: Dictionary) -> void:
	if block == _block:
		return
	_block = block.duplicate(true)
	_draw_languages()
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
	_write.visible = of != null and not of.translating() and not of.unwritten().is_empty() and Asking.jobs().closed().is_empty()
	var who: Array = []
	for l in lines:
		if not who.has(l.who):
			who.append(l.who)
	var now := JSON.stringify([_block, who, _views(), lines.map(func(l: VersionTake.Line) -> Array: return [l.key, l.recorded])])
	for language: String in _entries:
		var e: EntryCard = _entries[language]
		e.line_label.text = "%d of %d" % [lines.filter(func(l: VersionTake.Line) -> bool: return not l.wants(language)).size(),
			lines.size()] if not lines.is_empty() else ""
		e.line_label.visible = not lines.is_empty()
	if now != _seen:
		_seen = now
		_draw_form(who)
		for language: String in _entries:
			if (_entries[language] as EntryCard).open:
				_fill(language)
	for language: String in _entries:
		for l in lines:
			var f: TextField = _held.get([language, l.key])
			if f != null and is_instance_valid(f) and not f.editing() and f.text != l.said_in(language):
				f.text = l.said_in(language)


func _draw_form(who: Array) -> void:
	var labels := {}
	var tips := {}
	var all := Versions.ids(Array(languages()))
	for id in all:
		labels[id] = Versions.label_of(id)
		tips[id] = Versions.blurb_of(id)
	var views := {}
	var views_say := {}
	for v in _views():
		views[v] = String(Format.VIEWS[v]["label"])
		views_say[v] = String(Format.VIEWS[v]["blurb"])
	var rows := {
		FRAME: {"label": "Frame", "control": "choice", "options": views.keys(), "default": views.keys()[0], "labels": views,
			"tips": views_say, "blurb": "What it is watched in here. An exported video is framed as the Format card says."},
		USE: {"label": "Version", "control": "choice", "options": Array(all), "default": Versions.WRITTEN,
			"labels": labels, "tips": tips,
				"blurb": "What Play plays and an exported video is heard in. The picture is the same."},
		SAVES: {"label": "Saved beside", "control": "choice", "options": [NONE, Versions.MIXED, Versions.WHOLE, BOTH],
			"default": Versions.MIXED,
				"labels": {NONE: "Nothing", Versions.MIXED: "Recordings kept", Versions.WHOLE: "Every line said", BOTH: "Both"},
			"blurb": "Saved with an exported video, in each language: the version's whole sound, as long as the video, and its subtitles - what YouTube Studio takes for a video in another language."},
	}
	for language in languages():
		var row: Dictionary = Versions.LANGUAGES[language]
		# (one reader is no choice)
		if (row["readers"] as Array).size() < 2:
			continue
		var names := {}
		for reader: String in row["readers"]:
			names[reader] = reader.get_slice("_", 1).capitalize()
		for name: String in who:
			rows["reader:%s:%s" % [language, name]] = {"label": "%s's %s" % [name, String(row["label"])], "control": "choice",
				"options": row["readers"], "labels": names,
				"default": Versions.reader_for(_workspace._cast.cfg_of(name), language),
				"blurb": "Who reads it. A voice with an actor is still heard as the actor."}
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
		return DataPath.at(_block, [READERS, k.get_slice(":", 1), _speaker(k)], null)
	return _block.get(k)


# The speaker a `reader:<language>:<speaker>` row is of.
static func _speaker(k: String) -> String:
	return k.substr(k.find(":", 7) + 1)


func _pick(k: String, v: Variant) -> void:
	if k.begins_with("reader:"):
		var who: Dictionary = (_block.get(READERS, {}) as Dictionary).duplicate(true)
		var language := k.get_slice(":", 1)
		who[language] = (who.get(language, {}) as Dictionary).merged({_speaker(k): v}, true)
		_block[READERS] = who
	else:
		_block[k] = v
	if k == FRAME:
		_see()
	if k == USE and _workspace != null:
		_workspace.doc_source().write_now()
		_workspace.follow_view()


# The lines, each over what is said for it.
func _fill(language: String) -> void:
	var options: Container = (_entries[language] as EntryCard).options
	for c in options.get_children():
		c.queue_free()
	for k: Array in _held.keys():
		if k[0] == language:
			_held.erase(k)
	var of := _versions()
	if of == null:
		return
	for l in of.lines():
		var over := Controls.words(l.line + (" (recorded)" if l.recorded else ""), 12)
		over.modulate = Color(1, 1, 1, 0.6)
		options.add_child(over)
		var f := TextField.new("", "", "What is said for this line. It may carry the script's own marks.")
		f.window_title = l.line
		f.text = l.said_in(language)
		var key := l.key
		f.text_changed.connect(func() -> void: of.put(key, f.text, language))
		_held[[language, key]] = f
		options.add_child(f)
