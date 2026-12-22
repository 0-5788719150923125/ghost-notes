extends VBoxContainer
class_name LivingRows

## LivingRows - what lives in the open episode's place, listed on the Agents card ([AgentsCard]): its birds, its animals, its
## people, each row of them an entry saying what they do ([method PlacedRows.lives]), opened to show them or not, how many, how
## large and in which colors. They are the episode's own, as laid out with it; nothing is listed, not even the heading, where
## nothing lives.
##
## Each has its PICTURE, and a click on it opens it whole ([PropViewer]): a figure acting, a bird as the prop it is. Refine… talks
## a figure over with a designer, who changes it for this episode alone ([LivingDesign]): what it makes of it is kept as each
## change can be read, and shown on the card, in the view and in the playing show once the designer is done. A bird is refined
## as any prop is, in its view.
##
## Test: tests/world/placed_rows_unit.gd.

const DISTRIBUTIONS := "distributions"

## Hands the playing show the rows as they are tuned now.
var teller := _tell
var _rows := PlacedRows.new()
var _list: EntryList
var _seen: Array = []
var _seen_file := {}               # the file it was drawn from, the very one held ([method Files.held])
var _shown := {}                     # row key -> Shown
var _viewer: PropViewer = null
var _looked := ""                    # the row whose figure the view holds
var _refines := {}                   # a conversation's folder -> its TextRefine

const PICTURE := Vector2(88, 66)

## What the designer wrote that cannot be read yet, by its conversation's folder.
static var _drafts := {}


## An entry as it stands: its row, its picture and the figure they show.
class Shown:
	extends RefCounted
	var row := {}
	var picture: TextureRect
	var back: Button
	var figure := ""                  # the one the picture is of and the show was told, "" for a bird
	var told := false
	var from: PropSection = null      # a bird's prop: the section it is on, and its row there
	var at := ""


## The figures as a 3D view opens them: each with its Refine…, kept in no library.
class Figures:
	extends PropSection
	var list: WeakRef

	func _init(of: LivingRows) -> void:
		list = weakref(of)

	func model_of(key: String) -> Dictionary:
		var l: LivingRows = list.get_ref()
		return await LivingDesign.model(l.figure_now(key)) if l != null else {}

	func refines(_key: String) -> bool:
		return TalkedOver.offered()

	func act(key: String, _verb: String) -> String:
		var l: LivingRows = list.get_ref()
		if l != null:
			l.refine(key, l._viewer)
		return ""


static func on(panel: ReadingPanel) -> LivingRows:
	var l := LivingRows.new()
	l._rows.panel = panel
	l._rows.tell = l._tell
	if panel != null:
		panel.episode_changed.connect(func() -> void: l._retake.call_deferred())
		panel.own_put_back.connect(func() -> void: l._retake.call_deferred())
	return l


func _init() -> void:
	add_theme_constant_override("separation", 4)
	var head := Controls.label("Living in this episode", 11)
	head.modulate = Color(1, 1, 1, 0.6)
	head.tooltip_text = "The birds, animals and people laid out with this episode's place."
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(head)
	var box := Controls.column(4)
	add_child(box)
	_list = EntryList.new(box)
	visible = false


func _ready() -> void:
	_retake()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PROCESS and Engine.get_process_frames() % 60 == 0:
		_retake()


func _enter_tree() -> void:
	set_process(true)


## Those of [param file] shown.
func show_file(file: Dictionary) -> void:
	var sets := DistributionsCard.sets_in(file, DistributionsCard.sets_of(_note_block()))
	var scale := TrueLengths.scale_of(file)
	var shown: Array[EntryList.Row] = []
	for row in PlacedRows.of(file, true):
		var line := PlacedRows.doing(row, file)
		shown.append(EntryList.Row.new("row:" + String(row["key"]), [_rows.dir(), scale, row, line, sets.keys()],
			_entry.bind(row, sets, scale, line)))
	_list.show_rows(shown)
	var stay := shown.map(func(r: EntryList.Row) -> String: return r.key.trim_prefix("row:"))
	for key: String in _shown.keys():
		if not stay.has(key):
			_shown.erase(key)
	visible = not shown.is_empty()


func count() -> int:
	return _list.size()


func _retake() -> void:
	if not is_inside_tree():
		return
	# (the file is held until it changes, so the same one is the very same object: never hashed whole)
	var file := _rows.file()
	var now := [_rows.dir(), _note_block().hash()]
	if now != _seen or not Files.same_held(file, _seen_file):
		_seen = now
		_seen_file = file
		show_file(file)
	for key: String in _shown:
		_freshen(key)


func _note_block() -> Dictionary:
	var b: Variant = _rows.panel.block_now(DISTRIBUTIONS) if _rows.panel != null and is_instance_valid(_rows.panel) else null
	return b if b is Dictionary else {}


# The playing show handed the rows as they are tuned now, with the rest of what the Distributions card says.
func _tell() -> void:
	if _rows.panel == null or not is_instance_valid(_rows.panel):
		return
	var said: Variant = _rows.panel.document_parts.get(DISTRIBUTIONS)
	var block: Dictionary = DataPath.record(((said as Callable).call() as Dictionary).get(DISTRIBUTIONS)) \
		if said is Callable and (said as Callable).is_valid() else {}
	block["rows"] = _rows.tuning()
	_rows.panel.publish_live_block(DISTRIBUTIONS, block)


# --- what each looks like ------------------------------------------------------------------------

func _entry(row: Dictionary, sets: Dictionary, scale: float, line: String) -> EntryCard:
	var key := String(row["key"])
	var s := Shown.new()
	s.row = row
	s.picture = TextureRect.new()
	s.picture.custom_minimum_size = PICTURE
	s.picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s.picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	s.picture.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	s.picture.tooltip_text = "Click to look at it whole, in 3D."
	s.picture.gui_input.connect(func(e: InputEvent) -> void:
		var b := e as InputEventMouseButton
		if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
			s.picture.accept_event()
			look_at_row(key))
	_shown[key] = s
	var e := _rows.entry(row, sets, scale, line, _verbs.bind(key) if row.get("acts") is Dictionary else Callable())
	e.set_picture(s.picture)
	_freshen(key)
	return e


## The figure that plays row [param key] now, the episode's own where it was redrawn; "" for a bird.
func figure_now(key: String) -> String:
	var s: Shown = _shown.get(key)
	return LivingDesign.figure_of(s.row, DataPath.record(_rows.tuning().get(key))) if s != null else ""


# What can be done to a figure: Refine…, and put back once it was.
func _verbs(key: String) -> Control:
	var s: Shown = _shown[key]
	var out := HFlowContainer.new()
	if TalkedOver.offered():
		var b := Controls.button("Refine…", "Talk it over with a designer: say what to change - its shape, its colors, what it does - and it is redrawn for this episode.")
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void: refine(key, self, b))
		out.add_child(b)
	s.back = Controls.button("As it was", "Put back the one it was before it was refined.", func() -> void: put_back(key))
	s.back.add_theme_font_size_override("font_size", 12)
	s.back.visible = DataPath.record(_rows.tuning().get(key)).has("figure")
	out.add_child(s.back)
	return out


## Row [param key]'s figure as it came, what a designer made of it let go.
func put_back(key: String) -> void:
	_drafts.erase(_folder(_rows.dir(), key))
	PlacedRows.tune(_rows.dir(), key, "figure", null)
	_freshen(key)


# Row `key` brought up to its figure as it is now: its picture, the view open on it, and the playing show.
func _freshen(key: String) -> void:
	var s: Shown = _shown.get(key)
	if s == null:
		return
	if is_instance_valid(s.back):
		s.back.visible = DataPath.record(_rows.tuning().get(key)).has("figure")
	var figure := figure_now(key)
	if figure.is_empty():
		_freshen_bird(s)
		return
	if figure == s.figure or not _quiet(key):
		return
	s.figure = figure
	if s.told:
		teller.call()
		if _viewer != null and is_instance_valid(_viewer) and _viewer.visible and _looked == key:
			_look_again(key)
	s.told = true
	var img := await LivingDesign.picture(figure)
	if img != null and is_instance_valid(s.picture) and s.figure == figure:
		Comings.picture(s.picture, ImageTexture.create_from_image(img))


# Whether nobody is at work on row `key`'s figure.
func _quiet(key: String) -> bool:
	var talk := TalkedOver.live(_folder(_rows.dir(), key))
	return talk == null or not talk.busy()


func _freshen_bird(s: Shown) -> void:
	if s.picture.texture != null or not is_visible_in_tree() or not _found(s):
		return
	var img: Variant = s.from.picture(s.at)
	if img is Image:
		Comings.picture(s.picture, ImageTexture.create_from_image(img as Image))
	else:
		s.from.want_pictures([s.at])


# The prop a bird is, where the Props card has it: whether it was found.
func _found(s: Shown) -> bool:
	if s.from != null or _rows.panel == null or not is_instance_valid(_rows.panel):
		return s.from != null
	var members: Array = s.row["members"]
	var thing := String((members[0] as Dictionary)["thing"]) if not members.is_empty() else ""
	for sec: Variant in _rows.panel.prop_sections:
		if not sec is PropSection:
			continue
		for r: Dictionary in (sec as PropSection).rows():
			if String(r["key"]).get_slice(":", 1) == thing:
				s.from = sec
				s.at = String(r["key"])
				return true
	return false


## Row [param key]'s figure, or the prop a bird is, opened whole in 3D.
func look_at_row(key: String) -> void:
	var s: Shown = _shown.get(key)
	if s == null:
		return
	if _viewer == null or not is_instance_valid(_viewer):
		_viewer = PropViewer.new()
		add_child(_viewer)
	if s.row.get("acts") is Dictionary and not figure_now(key).is_empty():
		_looked = key
		_viewer.open(Figures.new(self), key, _name(s.row))
	elif _found(s):
		_looked = ""
		_viewer.open(s.from, s.at, _name(s.row))


func _look_again(key: String) -> void:
	var got := await LivingDesign.model(figure_now(key))
	if is_instance_valid(_viewer) and _viewer.visible and _looked == key and _shown.has(key) and not got.is_empty():
		_viewer.hold(got, _name((_shown[key] as Shown).row))
	elif got.get("node") is Node:
		(got["node"] as Node).queue_free()


static func _name(row: Dictionary) -> String:
	var label := String(row.get("label", ""))
	return label if not label.is_empty() else String(row["key"])


# --- Refine… -------------------------------------------------------------------------------------

static func _folder(dir: String, key: String) -> String:
	return TextRefine.folder_for(dir, "living-" + key.validate_filename())


## Row [param key]'s Refine… docked where [param from] is, or folded away where it stands open.
func refine(key: String, from: Node, button: BaseButton = null) -> void:
	var chat := chat_for(key)
	if chat == null:
		return
	var r: TextRefine = _refines.get(chat.dir)
	if r == null or not is_instance_valid(r):
		r = TextRefine.new(chat, _name((_shown[key] as Shown).row))
		add_child(r)
		_refines[chat.dir] = r
	r.toggle(from, button)


## The conversation about row [param key]'s figure: its text ([method LivingDesign.text_of]), each change kept for the episode
## it was begun in once it reads as a figure ([method LivingDesign.read]), whether or not this list still stands. Null for none.
func chat_for(key: String) -> TalkedOver:
	var s: Shown = _shown.get(key)
	var at := _rows.dir()
	if s == null or at.is_empty() or figure_now(key).is_empty():
		return null
	var row := s.row
	var folder := _folder(at, key)
	var now := func() -> String: return LivingDesign.figure_of(row, DataPath.record(PlacedRows.tuning_in(at).get(key)))
	var from := LivingDesign.figure_of(row, {})
	var needs: Array = DataPath.record(DataPath.record(row["acts"]).get("does")).keys()
	var look := func(dir: String) -> Array: return await LivingDesign.views(now.call(), dir)
	var made: Variant = Asking.ask("living_talk", [folder, look])
	var chat: TalkedOver = made if made is TalkedOver else TalkedOver.at(folder)
	chat.read_text = func() -> String: return chat_text(folder, now.call())
	chat.apply = func(start: int, gone: int, put: String) -> void:
		var was := chat_text(folder, now.call())
		var text := was.substr(0, start) + put + was.substr(start + gone)
		var read := LivingDesign.read(text, from, needs)
		if String(read["fault"]).is_empty():
			_drafts.erase(folder)
			PlacedRows.tune(at, key, "figure", read["kept"])
		else:
			_drafts[folder] = text
	chat.check = func(text: String) -> String: return String(LivingDesign.read(text, from, needs)["fault"])
	chat.about = func() -> Dictionary:
		var figure: String = now.call()
		var said := LivingFigures.said(figure)
		return {"what": _name(row), "blurb": String(said["label"]), "modeled": not LivingDesign.is_made(said),
			"needs": ", ".join(PackedStringArray(needs)), "pieces": LivingDesign.pieces_of(figure)}
	return chat


## What the conversation kept in [param folder] is about as it stands: what its designer wrote last, read or not, else figure
## [param key]'s text.
static func chat_text(folder: String, key: String) -> String:
	return String(_drafts[folder]) if _drafts.has(folder) else LivingDesign.text_of(key)
