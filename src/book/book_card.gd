extends PrintCard
class_name BookCard

## BookCard - the Book card: the book a note's chapters make ([Book]), an entry each ([EntryCard]) for how its pages are set, how
## its cover is drawn, and every binding it comes in ([Binding]) - how many pages, how thick a spine, what a printer would refuse.
## Over them the cover of the binding selected as the book stands, drawn again as anything on it changes; a click shows it whole.
##
## What it shares with every card whose note is printed is [PrintCard]'s. Its block is the note's `book:` ([constant KEY],
## [constant Book.FIELDS]). The words are the Chapters card's ([CopiesList]).
##
## Test: tests/book/book_card_check.gd.

const KEY := Book.BLOCK
const PICTURES := ["png", "jpg", "jpeg", "webp"]
## How tall the cover stands on the card (px).
const TALL := 300.0
## Seconds nothing changes before the cover is drawn again.
const SETTLE := 0.25

## What makes its files, and knows the book as it stands.
var bake := BookBake.new()

var _picture: TextureRect
var _said: Label
var _design_form: VBoxContainer
var _shown := ""                 # the binding whose cover is over the entries
var _drawn := ""                 # what the picture shown was drawn from
var _drawing := false
var _settle: Timer
var _window: PictureWindow = null
var _dialog: FileDialog = null


## The card for the note of [param ctx] ([method NoteCards.build]).
static func for_note(ctx: Dictionary) -> BookCard:
	var card := BookCard.new()
	card._bind(ctx, "book")
	return card


func _init() -> void:
	_setup(KEY, bake)
	_picture = TextureRect.new()
	_picture.custom_minimum_size = Vector2(0, TALL)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_STOP
	_picture.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_picture.tooltip_text = "The cover as the book stands. Click to see it whole."
	_picture.gui_input.connect(func(e: InputEvent) -> void:
		var b := e as InputEventMouseButton
		if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
			show_whole())
	add_child(_picture)
	_said = Controls.words("", 11)
	_said.modulate = Color(1, 1, 1, 0.65)
	add_child(_said)
	add_child(_entries)
	var row := Controls.row(6)
	row.add_child(Controls.button("Open folder",
		"Open your file manager at the files made: the ebook, and each binding's pages and cover.",
		open_folder))
	add_child(row)
	_settle = Timer.new()
	_settle.one_shot = true
	_settle.wait_time = SETTLE
	_settle.timeout.connect(_draw_cover)
	add_child(_settle)


# --- the entries -------------------------------------------------------------------------------------

func _build() -> void:
	for c in _entries.get_children():
		c.queue_free()
	_entry("text", "Pages", "How the book's pages are set: their size, their type, and how paragraphs and scenes are told apart.",
		_fill_text)
	_entry("cover", "Cover", "How the cover is drawn: its design, and that design's colors and measures.", _fill_cover)
	var labels := Binding.labels()
	for k: String in labels:
		var row: Dictionary = Binding.all()[k]
		_entry(k, String(labels[k]), String(row["blurb"]), _fill_binding.bind(k))
	if _shown.is_empty() and not labels.is_empty():
		_shown = "paperback" if labels.has("paperback") else String(labels.keys()[0])
	_mark()
	_lines()


func _entry(key: String, named: String, tip: String, fill: Callable) -> EntryCard:
	var e := super(key, named, tip, fill)
	if not key in ["text", "cover"]:
		e.on_select = _select.bind(key)
		e.on_open = func() -> void: e.open = not e.open
	return e


## Binding [param key]'s cover shown, and its settings under it.
func _select(key: String) -> void:
	_shown = key
	_mark()
	for e in _entries.get_children():
		if String(e.get_meta("key")) == key:
			(e as EntryCard).open = true
	_draw_cover()


func _mark() -> void:
	for e in _entries.get_children():
		(e as EntryCard).selected = String(e.get_meta("key")) == _shown


## What entry [param key] says under its name.
func line_of(key: String) -> String:
	var b := bake.book
	if b == null:
		return "…"
	match key:
		"text":
			return "%s · %s, %s pt" \
				% [String((Binding.TRIMS.get(b.setting("trim"), {}) as Dictionary).get("label", b.setting("trim"))),
				String((Book.FIELDS["face"]["labels"] as Dictionary).get(b.setting("face"), "")),
					String.num(float(b.setting("size")), 1)]
		"cover":
			return String((bake.design() as Dictionary).get("label", b.design_key()))
	if bool(b.bound(key, "off")):
		return "not made"
	var wrong := wrong_of(key)
	if not wrong.is_empty():
		return "⚠ " + wrong
	if bake.on_screen(key):
		return "for a screen"
	var pages := bake.pages_of(key)
	if pages == 0:
		return "its pages are not made yet"
	return "%d pages · a spine of %s in" % [pages, String.num(bake.sheet(key, pages).spine.size.x / PrintSheet.PT, 3)]


## What a printer would refuse of binding [param key] as it stands, "" for nothing.
func wrong_of(key: String) -> String:
	var b := bake.book
	if b == null or bake.on_screen(key):
		return ""
	var typed := String(b.bound(key, "sheet"))
	var said := Binding.size_said(typed)
	if not typed.is_empty() and said == Vector2.ZERO:
		return "a sheet's size is written 12.572 x 9.25"
	var why := Binding.size_wrong(bake.binding(key), String(b.setting("trim")), said)
	var pages := bake.pages_of(key)
	if why.is_empty() and pages > 0:
		why = Binding.pages_wrong(bake.binding(key), pages)
	var made := bake.pages_made(key)
	if why.is_empty() and made > 0 and made != pages:
		why = "its cover is cut for %d pages, and the pages made here are %d: print it round the file those %d are in" \
			% [pages, made, pages]
	return why


func _fill_text(e: EntryCard) -> void:
	var rows := {}
	for f: String in Book.FIELDS:
		rows[f] = (Book.FIELDS[f] as Dictionary).duplicate(true)
	for pair: Array in [["trim", Binding.TRIMS], ["paper", Binding.PAPERS]]:
		rows[pair[0]]["options"] = (pair[1] as Dictionary).keys()
		var labels := {}
		for k: String in pair[1]:
			labels[k] = String((pair[1][k] as Dictionary)["label"])
		rows[pair[0]]["labels"] = labels
	_refill(e, SchemaForm.bound(rows, func(f: String) -> Variant: return _block.get(f), func(f: String, v: Variant) -> void:
		_put([f], v, (Book.FIELDS[f] as Dictionary)["default"])))


func _fill_binding(e: EntryCard, key: String) -> void:
	var rows := Book.BINDING_FIELDS.duplicate(true)
	if (Binding.all()[key] as Dictionary).get("screen") is Array:
		rows.erase("pages")
		rows.erase("sheet")
	_refill(e, SchemaForm.bound(rows, func(f: String) -> Variant: return _at(["bindings", key, f]), func(f: String, v: Variant) -> void:
		_put(["bindings", key, f], v, (Book.BINDING_FIELDS[f] as Dictionary)["default"])))


func _fill_cover(e: EntryCard) -> void:
	_design_form = Controls.column(4)
	_refill(e, _design_form)
	_fill_design()


## The design chosen, a picture where it has room for one, and what of it may be set.
func _fill_design() -> void:
	if _design_form == null or not is_instance_valid(_design_form):
		return
	for c in _design_form.get_children():
		c.queue_free()
	var designs := CoverArt.all()
	var key := _design()
	var labels := {}
	for k: String in designs:
		labels[k] = String(designs[k]["label"])
	_design_form.add_child(SchemaForm.bound({"design": {"label": "Design", "type": "choice", "options": designs.keys(),
		"labels": labels,
		"default": "split", "blurb": String(designs[key]["blurb"])}}, func(_f: String) -> Variant: return key,
		func(_f: String, v: Variant) -> void:
			_put(["cover", "design"], v, "split")
			_fill_design.call_deferred()))
	if (designs[key] as Dictionary).get("picture") is Dictionary:
		var row := Controls.row(6)
		var file := String(_at(["cover", "picture"]) if _at(["cover", "picture"]) != null else "")
		var pick := Controls.button(file.get_file() if not file.is_empty() else "Choose a picture…",
			"The picture on the cover, a file of yours.",
			_pick_picture)
		pick.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(pick)
		if not file.is_empty():
			row.add_child(Controls.button("×", "Take the picture off the cover; the file stays where it is.", func() -> void:
				_put(["cover", "picture"], null, null)
				_fill_design.call_deferred()))
		_design_form.add_child(row)
	var rows := CoverArt.rows_of(designs[key])
	_design_form.add_child(SchemaForm.bound(rows, func(f: String) -> Variant: return _at(["cover", "set", key, f]),
		func(f: String, v: Variant) -> void: _put(["cover", "set", key, f], v, (rows[f] as Dictionary)["default"])))


func _design() -> String:
	var key := String(_at(["cover", "design"]) if _at(["cover", "design"]) != null else "")
	return key if Data.has("covers", key) else "split"


func _pick_picture() -> void:
	if _dialog != null and is_instance_valid(_dialog):
		return
	_dialog = FileDialog.new()
	_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_dialog.access = FileDialog.ACCESS_FILESYSTEM
	# in the window, never the system's: the portal shows nothing on a Linux without one
	_dialog.use_native_dialog = false
	_dialog.title = "Choose the cover's picture"
	_dialog.filters = PackedStringArray([", ".join(PICTURES.map(func(x: String) -> String: return "*." + x)) + " ; Pictures"])
	var home := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if not home.is_empty():
		_dialog.current_dir = home
	_dialog.size = Vector2i(820, 560)
	_dialog.file_selected.connect(set_picture)
	_dialog.visibility_changed.connect(func() -> void:
		if not _dialog.visible:
			_dialog.queue_free())
	add_child(_dialog)
	_dialog.popup_centered()


## The picture at [param path] on the cover: kept as its name where it is in the note's own folder.
func set_picture(path: String) -> void:
	var dir := ProjectSettings.globalize_path(NoteCopies.folder_of(bake.note)) + "/" if not bake.note.is_empty() else ""
	_put(["cover", "picture"], path.trim_prefix(dir) if not dir.is_empty() else path, null)
	_fill_design.call_deferred()


# --- the cover, shown -----------------------------------------------------------------------------------

func _told() -> void:
	super()
	if _settle.is_inside_tree():
		_settle.start()


func _draw_cover() -> void:
	if bake.book == null or not is_inside_tree():
		return
	var key := _shown
	var pages := bake.pages_of(key)
	var made_of := key + bake.cover_stamp(key)
	_said.text = "%s%s" % [Binding.labels().get(key, key), "" if bake.on_screen(key) or pages > 0
		else ", its spine a guess until its pages are made"]
	if made_of == _drawn or _drawing:
		return
	_drawing = true
	var img: Image = await bake.preview(key)
	if not is_instance_valid(self) or not is_inside_tree():
		return
	_drawing = false
	_drawn = made_of
	_picture.texture = ImageTexture.create_from_image(img) if img != null else null
	if _shown != key or key + bake.cover_stamp(key) != made_of:
		_settle.start()


## The cover shown, whole, in a window over the panel.
func show_whole() -> void:
	if _picture.texture == null or bake.folder.is_empty():
		return
	var path := bake.folder.path_join("shown.jpg")
	var why := Files.save_image(_picture.texture.get_image(), path, 0.95)
	if not why.is_empty():
		noted.emit("⚠  " + why)
		return
	if _window == null:
		_window = PictureWindow.new()
		add_child(_window)
	_window.fill("Cover", path, _said.text, 0, 1)
	_window.open_over(self)


# --- the Pipeline card ---------------------------------------------------------------------------------

func pipeline() -> PipelineSection:
	return MadeSteps.of("Book", BookBake.ROWS, self)


func step_row(step: String, r: PipelineRow) -> void:
	super(step, r)
	r.group = String(bake.binding(String(StepPlan.k_of(step))).get("label", ""))
