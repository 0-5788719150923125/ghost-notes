extends VBoxContainer
class_name RoutinesCard

## RoutinesCard - what the open episode does over and over, one list: each run of a routine ([Routines]) the episode wrote - its
## carts, its smoke, its lamps coming on, its far bells - with whether it runs, which routine does it, and that routine's own
## numbers; and those a hand added. "+ Add" runs another off the shelf, on a row that can run it or in the place itself.
##
## All of it is the open episode's own ([EpisodeOwn], [constant Routines.TUNED]), laid over what the episode wrote, which stays as
## it is; never carried to another. A format is handed it in its document ([method scene_block]), and where the episode is heard
## reads the same ([method SoundField.place_of]), so a change shows and is heard at once.
##
## The card keeps nothing in the note: its block `routines:` is empty.
##
## Test: tests/world/routines_card_unit.gd.

const KEY := "routines"
const FILE := "distributions.json"
const ON := {"label": "On", "type": "toggle", "default": true,
	"blurb": "Whether it runs. What travels is not there while it does not; lights that do not wake are lit throughout."}

var _panel: ReadingPanel = null
var _block := {}
var _list: VBoxContainer
var _entries: EntryList
var _none: Label
var _add: MenuButton
var _choices: Array[Dictionary] = []      # what "+ Add" lists, by its items
var _open := {}
var _seen: Array = []
var _seen_file := {}               # the file and the episode's own it was drawn from, the very ones held ([method Files.held])
var _seen_own := {}


## The card for a note's panel, from [param ctx] ([method NoteCards.make]).
static func for_note(ctx: Dictionary) -> RoutinesCard:
	var c := RoutinesCard.new()
	c._panel = ctx.get("workspace") as ReadingPanel
	if c._panel != null:
		c._panel.document_parts[KEY] = func() -> Dictionary: return {KEY: c.scene_block()}
		c._panel.episode_changed.connect(func() -> void: c._retake.call_deferred())
		c._panel.own_put_back.connect(func() -> void: c._retake.call_deferred())
	return c


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_none = Controls.words("Nothing here repeats yet: an episode seen as a place lists what it does over and over.", 12)
	add_child(_none)
	_list = Controls.column(4)
	add_child(_list)
	_entries = EntryList.new(_list)
	_add = MenuButton.new()
	_add.text = "+ Add"
	_add.tooltip_text = "Run another routine in this episode."
	_add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_add.about_to_popup.connect(_offer)
	_add.get_popup().index_pressed.connect(func(i: int) -> void: _run(_choices[i]))
	add_child(_add)


func _ready() -> void:
	_retake()


func _process(_delta: float) -> void:
	# (an episode's file lands as its step is made)
	if Engine.get_process_frames() % 60 == 0:
		_retake()


func capture() -> Dictionary:
	return _block.duplicate(true)


func apply(block: Dictionary) -> void:
	_block = block.duplicate(true)
	_retake()


## The card's part of the document: how the open episode's routines are run.
func scene_block() -> Dictionary:
	return {"rows": tuning()}


# --- the open episode -----------------------------------------------------------------------------

func _dir() -> String:
	var feed := _panel.episode_feed() if _panel != null and is_instance_valid(_panel) else null
	return feed.folder() if feed != null else ""


## How a hand has the open episode's runs, by their keys ([constant Routines.TUNED]).
func tuning() -> Dictionary:
	var rows: Variant = EpisodeOwn.held(_dir()).get("rows")
	var t: Variant = (rows as Dictionary).get(Routines.TUNED) if rows is Dictionary else null
	return (t as Dictionary).duplicate(true) if t is Dictionary else {}


func _keep(all: Dictionary) -> void:
	var dir := _dir()
	if dir.is_empty():
		return
	var own := EpisodeOwn.read(dir)
	var rows: Dictionary = own.get("rows", {}) if own.get("rows") is Dictionary else {}
	if all.is_empty():
		rows.erase(Routines.TUNED)
	else:
		rows[Routines.TUNED] = all
	own["rows"] = rows
	var err := EpisodeOwn.write(dir, own)
	if not err.is_empty():
		push_warning("ghost: RoutinesCard - %s" % err)
	if _panel != null and is_instance_valid(_panel):
		_panel.publish_live_block(KEY, scene_block())


## Tuning [param all] with field [param k] of run [param run] set to [param v] (null, or as the episode has it: no longer set).
static func tuned_with(all: Dictionary, run: Routines.Run, k: String, v: Variant) -> Dictionary:
	var out := all.duplicate(true)
	var mine: Dictionary = out.get(run.key, {})
	if k == "on":
		if v == null or bool(v):
			mine.erase("on")
		else:
			mine["on"] = false
	elif k == "use":
		# (another routine runs with its own numbers)
		mine.erase("with")
		if v == null:
			mine.erase("use")
		else:
			mine["use"] = String(v)
	else:
		var own: Dictionary = mine.get("with", {})
		if v == null or str(v) == str(run.laid.get(k)):
			own.erase(k)
		else:
			own[k] = v
		if own.is_empty():
			mine.erase("with")
		else:
			mine["with"] = own
	if mine.is_empty():
		out.erase(run.key)
	else:
		out[run.key] = mine
	return out


func _file() -> Dictionary:
	var dir := _dir()
	var d: Variant = Files.held(dir.path_join(FILE), PlacedRows._parsed) if not dir.is_empty() else null
	return d if d is Dictionary else {}


# --- drawing --------------------------------------------------------------------------------------

func _retake() -> void:
	if not is_inside_tree():
		return
	# (each file is held until it changes, so the same one is the very same object: nothing is hashed or compared whole)
	var file := _file()
	var own := EpisodeOwn.held(_dir())
	if _seen == [_dir()] and Files.same_held(file, _seen_file) and Files.same_held(own, _seen_own):
		return
	_seen = [_dir()]
	_seen_file = file
	_seen_own = own
	var runs := Routines.runs_of(file, tuning())
	var scale := TrueLengths.scale_of(file)
	var by := scale / 100.0 if scale > 0.0 else 1.0
	var rows: Array[EntryList.Row] = []
	for run in runs:
		# (a hand sets true lengths, and is shown them)
		run.laid = TrueLengths.routine(run.use, run.laid, by, by * 100.0)
		rows.append(EntryList.Row.new(run.key, [_dir(), scale, run.use, run.label, line_of(run, file), run.added, run.laid,
			tuning().get(run.key)], _entry.bind(run, file)))
	_entries.show_rows(rows)
	_none.visible = runs.is_empty()
	_add.visible = not file.is_empty()


func _entry(run: Routines.Run, file: Dictionary) -> EntryCard:
	var entry := Entry.new(run.key, run.label, line_of(run, file), String(Routines.row(run.use)["blurb"]))
	if run.added:
		entry.remove = func() -> void:
			var all := tuning()
			all.erase(run.key)
			_keep(all)
			_retake()
		entry.remove_tip = "Take this routine away"
	var e := EntryCard.of(entry, _open)
	e.fill_on_open(func() -> void: e.options.add_child(SchemaForm.bound(fields_for(run, TrueLengths.scale_of(file)),
		func(k: String) -> Variant:
			var mine: Dictionary = tuning().get(run.key, {})
			if k in ["on", "use"]:
				return mine.get(k) if k == "on" or not run.added else null
			return (mine.get("with", {}) as Dictionary).get(k),
		func(k: String, v: Variant) -> void:
			_keep(tuned_with(tuning(), run, k, v))
			if k in ["on", "use"]:
				_retake())))
	return e


## The rows of run [param run]'s form: whether it runs, which routine of those that do the same, and its numbers, each at what the
## episode says ([param run]'s `laid` in true lengths), in a place at [param scale].
static func fields_for(run: Routines.Run, scale := 0.0) -> Dictionary:
	var out := {"on": ON.duplicate()}
	var same := Routines.keys(run.does)
	if same.size() > 1 and not run.added:
		var labels := {}
		for k in same:
			labels[k] = String(Routines.row(k)["label"])
		out["use"] = {"label": "Routine", "type": "choice", "default": run.use, "options": Array(same), "labels": labels,
			"blurb": "Which routine does it: another runs with its own numbers."}
	var fields := TrueLengths.shown(Routines.fields_of(run.does), scale)
	for k: String in fields:
		var f: Dictionary = (fields[k] as Dictionary).duplicate()
		f["default"] = run.laid[k]
		if String(f["type"]) == "vec2":
			f["type"] = "pair"
		out[k] = f
	return out


## Run [param run]'s line: what it does and of what.
static func line_of(run: Routines.Run, file: Dictionary) -> String:
	var out := PackedStringArray([String((Routines.DOES[run.does] as Dictionary)["label"]).to_lower()])
	if not run.labeled.is_empty():
		out.append("%s: %s" % [run.labeled.replace("_", " "),
			", ".join(Array(run.rows).map(func(k: String) -> String: return _row_label(k, file)))])
	elif not run.of.is_empty():
		out.append(_row_label(run.of, file))
	if not run.on:
		out.append("off")
	return " · ".join(out)


static func _row_label(key: String, file: Dictionary) -> String:
	for r: Variant in file.get("distributions", []):
		if r is Dictionary and String((r as Dictionary).get("key", "")) == key:
			var label := String((r as Dictionary).get("label", ""))
			return label if not label.is_empty() else key
	return key


## The runs there are to add to [param file] as a hand has it ([param tuned]): `{use, of, key, label}`, every routine of the
## place's own, and every other on each row that can run it and runs none of its kind.
static func offered(file: Dictionary, tuned: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var runs := Routines.runs_of(file, tuned)
	for use in Routines.keys():
		var r := Routines.row(use)
		var does := String(r["does"])
		match String((Routines.DOES[does] as Dictionary)["on"]):
			"place":
				var n := 1
				while tuned.has("%s.%d" % [use, n]):
					n += 1
				out.append({"use": use, "of": "", "key": "%s.%d" % [use, n], "label": String(r["label"])})
			"row":
				for row: Variant in file.get("distributions", []):
					var of := String((row as Dictionary).get("key", ""))
					var taken := runs.any(func(x: Routines.Run) -> bool:
						return x.rows.has(of) and Routines.kind(x.does) == Routines.kind(does))
					# (only what travels is steered)
					if does == "steer" and not runs.any(func(x: Routines.Run) -> bool: return x.rows.has(of) and x.does == "travel"):
						continue
					if taken or not does in ["wake", "grow", "steer", "once"] \
						and not Movers.problems(does, DataPath.record((row as Dictionary).get("layout")), "").is_empty():
						continue
					# (a light's waking is for what shines, and what moves or grows stands by itself: a house would rise)
					if does == "wake" and not PlacedRows.lights(row) or does in ["rise", "turn", "roost", "grow"]:
						continue
					out.append({"use": use, "of": of, "key": "%s.%s" % [of, use],
						"label": "%s: %s" % [r["label"], _row_label(of, file)]})
	return out


func _offer() -> void:
	_choices = offered(_file(), tuning())
	var menu := _add.get_popup()
	menu.clear()
	for c in _choices:
		menu.add_item(String(c["label"]))
		menu.set_item_tooltip(menu.item_count - 1, String(Routines.row(String(c["use"]))["blurb"]))


func _run(choice: Dictionary) -> void:
	var all := tuning()
	all[String(choice["key"])] = {"added": true, "use": choice["use"], "of": choice["of"]}
	_open[String(choice["key"])] = true
	_keep(all)
	_retake()
