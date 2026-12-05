extends VBoxContainer
class_name CartoonCard

## CartoonCard - the Cartoon's card (next/cartoon.md): the characters a cartoon is made of, each from its maker's drawing; the
## places it is set in, each a line saying what is there; and how long it runs. What is made of them is the Pipeline card's
## ([PipelineSection]): each character rigged by the rigger, each set painted in the cast's own drawing style, and the storyboard
## the director writes from the note's words, its direction and all of those ([CartoonProducer]). The note's show plays that
## storyboard in its Format, silent.
##
## It keeps the note's `cartoon:` block: `cast` [{name, picture, about, height}], `sets` [{name, place}], `seconds`, `silent`, and
## who writes ([constant KNOBS]). A character's puppet and a set's picture are named on the library's shelves (`puppets`, `sets`),
## so any note can use them.
##
## WHO DOES IT is on the card ([AgentPick]): the Painter paints each set and each character's model sheet, and is the note's
## painter, the Pictures card's too ([method Illustrations.painter_row]); the Writer rigs, traces where they walk and writes the
## storyboard. A press of Generate stops at the first job that fails and says why, rather than starting it again.

## Its storyboard was written anew: the panel opens the note again around it, its silent track as long as it now is.
signal made(what: String)

const KEY := "cartoon"
## The drawings a character may come from.
const PICTURES := ["*.png", "*.jpg", "*.jpeg", "*.webp"]
## How long it runs, kept in the block's `seconds`.
const ROWS := {
	"seconds": {"type": "whole", "label": "Seconds", "min": 10, "max": 300, "step": 5, "default": CartoonProducer.SECONDS,
		"blurb": "About how long the director makes it."},
}
## Who writes - rigs, traces and writes the storyboard - as the block keeps it.
const KNOBS := {"writer": "claude", "writer_model": "", "writer_effort": ""}

var _workspace: Object = null
var _note_path := ""
var _folder := ""
var _block := {}
var _has_bookends := false
var _producer: CartoonProducer = null
var _walking := false
var _cast_box: VBoxContainer
var _sets_box: VBoxContainer
var _place: LineEdit
var _seconds: SchemaForm
var _status: Label
var _writer: AgentPick
var _syncing := false
var _dialog: FileDialog = null
var _section := Section.new()


## The card for a note's panel. From [param ctx]: `workspace` (told of a change), `path` (the note's file) and `folder` (its own).
static func for_note(ctx: Dictionary) -> CartoonCard:
	var c := CartoonCard.new()
	c._workspace = ctx.get("workspace")
	c._note_path = String(ctx.get("path", ""))
	c._folder = String(ctx.get("folder", ""))
	c._has_bookends = ctx.get("blocks") is Dictionary and (ctx["blocks"] as Dictionary).has("bookends")
	return c


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_section.card = self
	_section.owner = self
	_section.title = "Cartoon"
	add_child(_heading("Characters", "Each is a puppet made from its maker's drawing: cut off the paper, a skeleton placed on it, its jaw, eyes and what it holds marked, by the rigger."))
	_cast_box = VBoxContainer.new()
	add_child(_cast_box)
	var add_char := Button.new()
	add_char.text = "+ Character…"
	add_char.tooltip_text = "A character from a drawing on plain paper: picked here, rigged by Generate."
	add_char.pressed.connect(_pick_drawing)
	add_child(add_char)
	add_child(_heading("Sets",
		"Each is a painted backdrop, made in the characters' own drawing style: say what the place has in it."))
	_sets_box = VBoxContainer.new()
	add_child(_sets_box)
	var row := HBoxContainer.new()
	_place = LineEdit.new()
	_place.placeholder_text = "A place: what is in it"
	_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_place.text_submitted.connect(func(_t: String) -> void: _add_set())
	row.add_child(_place)
	var add_set := Button.new()
	add_set.text = "+ Set"
	add_set.tooltip_text = "A set the cartoon can play in, painted by Generate."
	add_set.pressed.connect(_add_set)
	row.add_child(add_set)
	add_child(row)
	_seconds = SchemaForm.bound(ROWS, func(k: String) -> Variant: return _block.get(k), func(k: String, v: Variant) -> void:
		_block[k] = int(v)
		_touch())
	add_child(_seconds)
	add_child(Illustrations.painter_row(("Who paints each set, in the cast's own drawing style, and each character's drawings "
		+ "for its model sheet. The note's painter, the same as the Pictures card's. Takes effect at the next picture painted.")))
	_writer = AgentPick.writer(("Who rigs each character, traces where they walk on each set and writes the storyboard. Takes "
		+ "effect at the next Generate or ⟳."))
	_writer.changed.connect(func() -> void:
		if _syncing:
			return
		var c := _writer.choice()
		_block["writer"] = String(c["agent"])
		_block["writer_model"] = String(c["model"])
		_block["writer_effort"] = String(c["effort"])
		_touch())
	add_child(_writer)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 12)
	_status.modulate = Color(1, 1, 1, 0.7)
	add_child(_status)


func _heading(text: String, tip: String) -> Label:
	var l := Label.new()
	l.text = text
	l.tooltip_text = tip
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	return l


func capture() -> Dictionary:
	return _block.duplicate(true)


func apply(block: Dictionary) -> void:
	_block = block.duplicate(true)
	if not _block.has("silent"):
		_block["silent"] = true
	if not TextGen.has(String(_block.get("writer", ""))):
		_block.erase("writer")
	_seconds.refresh()
	var w := _writer_choice()
	_syncing = true
	_writer.set_choice(String(w["agent"]), String(w["model"]), String(w["effort"]))
	_syncing = false
	producer().block = _block
	# a cartoon starts on its first frame and ends on its last (it may loop, or play on a screen): no holds unless a Bookends card
	# asks
	if not _has_bookends:
		Director.set_intro_hold(0.0)
		Director.set_outro_hold(0.0)
	_list()


func pipeline() -> PipelineSection:
	return _section


## Whether the cartoon can play: its storyboard is written.
func ready_to_play() -> bool:
	return producer().boarded()


## What the show is timed by: a silent track as long as the storyboard, kept in the note's folder (made where it is missing or
## another length).
func playable() -> String:
	return producer().silence()


## The producer of this note's cartoon, kept while the card is, painting with the note's painter and writing with the card's.
func producer() -> CartoonProducer:
	if _producer == null:
		_producer = CartoonProducer.new(_note_path, _folder, _block)
	_producer.painter = Illustrations.painter_choice()
	_producer.writer = _writer_choice()
	return _producer


# Who writes, as the block says (`{agent, model, effort}`), [constant KNOBS] where it says nothing.
func _writer_choice() -> Dictionary:
	return {"agent": String(_block.get("writer", KNOBS["writer"])), "model": String(_block.get("writer_model", "")),
		"effort": String(_block.get("writer_effort", ""))}


# The first of the cartoon's jobs whose last run failed, as a line; "" for none.
func _failed() -> String:
	var p := producer()
	var keys := PackedStringArray()
	for c: Variant in p.cast():
		keys.append("rig:" + String((c as Dictionary)["name"]))
	for s: Variant in p.sets():
		keys.append("set:" + String((s as Dictionary)["name"]))
		keys.append("ground:" + String((s as Dictionary)["name"]))
	keys.append("board")
	for k: String in keys:
		if not p.error_of(k).is_empty():
			return p.error_of(k)
	return ""


func _process(_delta: float) -> void:
	if _producer == null:
		return
	var was := _producer.busy()
	var had := _producer.boarded_stamp()
	_producer.pump()
	if _producer.boarded_stamp() != had:
		made.emit(_producer.silence())
	if _walking and not _producer.busy():
		# a job of this press failed: said, never started again until Generate is pressed again
		var why := _failed()
		if why.is_empty():
			why = producer().make_missing()
		if not _producer.busy() or not _failed().is_empty():
			_walking = false
			if not why.is_empty():
				_section.tell(why)
	if was != _producer.busy() or Engine.get_process_frames() % 30 == 0:
		_status.text = _section.line()
		_list()


## Generate: everything not made yet, in order - rigs and sets at once, then the storyboard once they stand.
func generate() -> void:
	_walking = true
	var why := producer().make_missing()
	if not producer().busy():
		_walking = false
		_section.tell(why if not why.is_empty() else "Everything is made; ⟳ on a row makes that one again.")


# --- the lists -------------------------------------------------------------------------------------------------------------

func _list() -> void:
	for c in _cast_box.get_children():
		c.queue_free()
	for c in _sets_box.get_children():
		c.queue_free()
	var p := producer()
	for c: Variant in p.cast():
		var name := String(c["name"])
		var line := "Rigged" if CartoonProducer.rigged(name) else "Not rigged yet"
		if p.busy("rig:" + name):
			line = "The rigger is at work: " + p.activity("rig:" + name)
		elif not p.error_of("rig:" + name).is_empty():
			line = p.error_of("rig:" + name)
		var e := EntryCard.new(name, line, String((c as Dictionary).get("picture", "")))
		e.set_remove(_remove.bind("cast", name), "Take %s out of this cartoon (its puppet stays on the library's shelf)." % name)
		_cast_box.add_child(e)
	for s: Variant in p.sets():
		var name := String(s["name"])
		var line := String((s as Dictionary).get("place", ""))
		if p.busy("set:" + name):
			line = "Being painted: " + line
		elif not p.error_of("set:" + name).is_empty():
			line = p.error_of("set:" + name)
		elif not CartoonProducer.painted(name):
			line = "Not painted yet: " + line
		var e := EntryCard.new(name, line, String((s as Dictionary).get("place", "")))
		e.set_remove(_remove.bind("sets", name), "Take this set out of the cartoon (its picture stays on the library's shelf).")
		_sets_box.add_child(e)


func _remove(list: String, name: String) -> void:
	_block[list] = (_block.get(list, []) as Array).filter(func(x: Variant) -> bool: return not (x is Dictionary and String((x as Dictionary).get("name", "")) == name))
	producer().block = _block
	_touch()
	_list()


func _pick_drawing() -> void:
	if _dialog == null:
		_dialog = FileDialog.new()
		_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_dialog.filters = PackedStringArray([", ".join(PICTURES) + " ; Drawings"])
		_dialog.title = "A character's drawing"
		_dialog.file_selected.connect(_add_character)
		add_child(_dialog)
	_dialog.popup_centered_ratio(0.6)


func _add_character(path: String) -> void:
	var name := slug(path.get_file().get_basename())
	var cast: Array = _block.get("cast", [])
	for c: Variant in cast:
		if c is Dictionary and String((c as Dictionary).get("name", "")) == name:
			return
	cast.append({"name": name, "picture": path})
	_block["cast"] = cast
	producer().block = _block
	_touch()
	_list()


func _add_set() -> void:
	var place := _place.text.strip_edges()
	if place.is_empty():
		return
	var sets: Array = _block.get("sets", [])
	var name := slug(" ".join(place.split(" ", false).slice(0, 4)))
	while sets.any(func(s: Variant) -> bool: return s is Dictionary and String((s as Dictionary).get("name", "")) == name):
		name += "_2"
	sets.append({"name": name, "place": place})
	_block["sets"] = sets
	_place.text = ""
	producer().block = _block
	_touch()
	_list()


## A name a shelf keeps: lower case, words joined by underscores.
static func slug(text: String) -> String:
	var out := ""
	for ch in text.to_lower():
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	return out.strip_edges().trim_prefix("_").trim_suffix("_")


func _touch() -> void:
	if _workspace != null and is_instance_valid(_workspace) and _workspace.has_method("touch"):
		_workspace.call("touch")


# --- what it hands the Pipeline card ---------------------------------------------------------------------------------------

## The cartoon's rows: each character's rig, each set's painting (and its ground line, where it says where they walk), and the
## storyboard.
class Section extends PipelineSection:
	var card: CartoonCard = null

	func shown() -> bool:
		return card != null and is_instance_valid(card)

	func rows() -> Array:
		var out: Array = []
		var p := card.producer()
		for c: Variant in p.cast():
			var name := String(c["name"])
			out.append(_row("rig:" + name, "%s rigged" % name, CartoonProducer.rigged(name),
				"Rig %s again from its drawing: cut, skeleton and all." % name,
				"Throws %s's puppet away and makes it again." % name if CartoonProducer.rigged(name) else "",
				func() -> void: p.make(c)))
		for s: Variant in p.sets():
			var name := String(s["name"])
			out.append(_row("set:" + name, "%s painted" % name, CartoonProducer.painted(name), "Paint this set again.",
				"Throws the set's picture away and paints it again." if CartoonProducer.painted(name) else "",
				func() -> void: p.paint(s)))
			if CartoonProducer.grounded(s):
				out.append(_row("ground:" + name, "%s ground traced" % name, CartoonProducer.traced(name),
					"Trace where they walk across this set again, by looking.",
					"Throws the set's ground line away and traces it again." if CartoonProducer.traced(name) else "",
					func() -> void: p.trace(s)))
		out.append(_row("board", "Storyboard written", p.boarded(),
			"Write the storyboard again from the note, its cast and its sets.",
			"Writes over the storyboard (Restore… on its timeline brings it back)." if p.boarded() else "",
			func() -> void: p.direct()))
		return out

	func _row(key: String, label: String, made: bool, again: String, asks: String, redo: Callable) -> PipelineRow:
		var p := card.producer()
		var r := PipelineRow.new(key, label)
		r.group = "Cartoon"
		r.state = "running" if p.busy(key) else ("failed" if not p.error_of(key).is_empty() else ("made" if made else "missing"))
		r.said = p.activity(key) if p.busy(key) else p.error_of(key)
		r.again = again
		r.asks = asks
		r.open = not p.busy(key)
		r.redo = redo
		return r

	func line() -> String:
		if not told.is_empty():
			return told
		var p := card.producer()
		return "Agents at work on the cartoon." if p.busy() else ""

	func make() -> void:
		told = ""
		card.generate()

	func make_tip() -> String:
		return "Rig each character, paint each set and trace where they walk on it, then write the storyboard: whatever is not made yet."

	func busy() -> bool:
		return card.producer().busy()
