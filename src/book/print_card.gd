extends VBoxContainer
class_name PrintCard

## PrintCard - the half the Book card ([BookCard]) and the Paper card ([PaperCard]) share: a card whose note is printed. Its block
## is held here and handed to the panel's autosave, an entry each ([EntryCard]) says how a part of it is set, and what is made, a
## file at a time, is the Pipeline card's ([PrintBake], [method pipeline]): nothing is written until Generate, and a file made
## from words or settings since changed says so.
##
## An heir gives its maker and its block's key ([method _setup]), its entries ([method _build]) and what each says ([method
## line_of]).
##
## Test: tests/book/book_card_check.gd, tests/book/paper_card_check.gd.

## Something to say on the panel's line.
@warning_ignore("unused_signal")
signal noted(msg: String)

var _key := ""
var _maker: PrintBake = null
var _block := {}
var _writer: ScriptWriter = null
var _entries: VBoxContainer


func _setup(key: String, maker: PrintBake) -> void:
	_key = key
	_maker = maker
	_maker.held = _held_blocks
	_maker.changed.connect(_told)
	add_theme_constant_override("separation", 8)
	_entries = Controls.column(4)


## Bound to the note of [param ctx] ([method NoteCards.build]), what is made kept in its folder's [param sub].
func _bind(ctx: Dictionary, sub: String) -> void:
	_writer = ctx.get("copies") as ScriptWriter
	var folder := String(ctx.get("folder", ""))
	_maker.note = String(ctx.get("path", ""))
	_maker.folder = folder.path_join(sub) if not folder.is_empty() else ""
	var blocks: Dictionary = ctx.get("blocks", {})
	if blocks.get(_key) is Dictionary:
		_block = (blocks[_key] as Dictionary).duplicate(true)


func _ready() -> void:
	_build()
	if _writer != null:
		_writer.copies.listed.connect(_maker.look)
		_writer.doc.written.connect(_maker.look)
	_maker.look()


func _process(_dt: float) -> void:
	_maker.tick()


func _exit_tree() -> void:
	_maker.stop()


func capture() -> Dictionary:
	return _block.duplicate(true)


func apply(block: Dictionary) -> void:
	if block == _block:
		return
	_block = block.duplicate(true)
	if is_node_ready():
		_build()
		_maker.look()


## What the note's cards hold now, over what its file says.
func _held_blocks() -> Dictionary:
	var out := {_key: _block}
	var copies: Variant = _writer.copies.capture() if _writer != null else null
	if copies is Dictionary:
		out[NoteCopies.BLOCK] = copies
	return out


# --- the entries -------------------------------------------------------------------------------------

func _build() -> void:
	pass


## What entry [param key] says under its name.
func line_of(_key_of: String) -> String:
	return ""


func _told() -> void:
	_lines()


func _entry(key: String, named: String, tip: String, fill: Callable) -> EntryCard:
	var e := EntryCard.new(named, " ", tip)
	e.set_meta("key", key)
	e.fill_on_open(func() -> void: fill.call(e))
	_entries.add_child(e)
	return e


## Each entry's line as the note stands.
func _lines() -> void:
	for e: EntryCard in _entries.get_children():
		e.line_label.text = line_of(String(e.get_meta("key")))


static func _refill(e: EntryCard, c: Control) -> void:
	for old in e.options.get_children():
		old.queue_free()
	e.options.add_child(c)


# --- the block ----------------------------------------------------------------------------------------

# What the block holds at [param path], null for nothing.
func _at(path: Array) -> Variant:
	var v: Variant = _block
	for step: String in path:
		v = (v as Dictionary).get(step) if v is Dictionary else null
	return v


# [param value] put in the block at [param path], or what is there taken out, with what is left empty by it, where it is nothing
# or [param none].
func _put(path: Array, value: Variant, none: Variant) -> void:
	_block = _set_in(_block, path, null if value == null or value == none else value)
	_maker.look()


static func _set_in(held: Dictionary, path: Array, value: Variant) -> Dictionary:
	var out := held.duplicate(true)
	var key := String(path[0])
	if path.size() > 1:
		var under := _set_in(out[key] if out.get(key) is Dictionary else {}, path.slice(1), value)
		value = under if not under.is_empty() else null
	if value == null:
		out.erase(key)
	else:
		out[key] = value
	return out


# --- what is made --------------------------------------------------------------------------------------

func open_folder() -> void:
	if _maker.folder.is_empty():
		noted.emit("Save the note into a file first: what is made is kept in its folder.")
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_maker.folder))
	OS.shell_open(ProjectSettings.globalize_path(_maker.folder))


func made_steps() -> Array:
	return Array(_maker.steps())


func made_needs(step: String) -> Array:
	return Array(_maker.needs(step))


func step_row(step: String, r: PipelineRow) -> void:
	r.state = _maker.state(step)
	r.said = _maker.said(step)


func step_redo(step: String) -> void:
	_maker.make(step)


func made_busy() -> bool:
	return _maker.busy()


func made_stop() -> void:
	_maker.stop()
