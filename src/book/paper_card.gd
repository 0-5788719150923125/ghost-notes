extends PrintCard
class_name PaperCard

## PaperCard - the Paper card: the note printed as one document ([Paper]) - how long it is as an assignment counts it, the style
## it is set in and what of that is changed, and what its title block says beside its title. The words are the note's own; a
## chapter or an appendix is added on the card of its words ([CopiesList]).
##
## What it shares with every card whose note is printed is [PrintCard]'s. Its block is the note's `paper:` ([constant KEY]).
##
## Test: tests/book/paper_card_check.gd.

const KEY := Paper.BLOCK

## What makes its files, and knows the paper as it stands.
var bake := PaperBake.new()

var _said: Label


## The card for the note of [param ctx] ([method NoteCards.build]).
static func for_note(ctx: Dictionary) -> PaperCard:
	var card := PaperCard.new()
	card._bind(ctx, "paper")
	return card


func _init() -> void:
	_setup(KEY, bake)
	_said = Controls.words("…", 12)
	add_child(_said)
	add_child(_entries)
	var row := Controls.row(6)
	row.add_child(Controls.button("Open Word file",
		"The Word file as it was last made, in the program your machine opens it with.",
		open_made.bind("word")))
	row.add_child(Controls.button("Open PDF", "The pages as they were last made.", open_made.bind("pages")))
	row.add_child(Controls.button("Open folder", "Open your file manager at the files made.", open_folder))
	add_child(row)


func _build() -> void:
	# (what the title block takes from the note is typed on the entry of its words)
	if _writer != null:
		for field: String in Paper.OWN_LINES:
			_writer.show_field(field)
	for c in _entries.get_children():
		c.queue_free()
	_entry("style", "Style", "How its pages are set: the style asked for, and anything of it changed.", _fill_style)
	_entry("lines", "Title block", "What stands under the title beside who wrote it. A line with nothing in it is not printed.",
		_fill_lines)
	_lines()


func _told() -> void:
	super()
	_said.text = length_line()


func line_of(key: String) -> String:
	var p := bake.paper
	if p == null:
		return "…"
	if key == "style":
		return "%s · %s, %s pt, %s lines" % [p.style()["label"], (Paper.FACES[String(p.look("face"))] as Dictionary)["label"],
			String.num(float(p.look("size")), 1), _spaced(float(p.look("spacing")))]
	var says := PackedStringArray()
	for line: Array in p.title_lines():
		if not String(line[0]) in Paper.OWN_LINES:
			says.append(String(line[1]))
	return " · ".join(says) if not says.is_empty() else "the title and who wrote it"


static func _spaced(times: float) -> String:
	return "single" if is_equal_approx(times, 1.0) else "double" if is_equal_approx(times, 2.0) else String.num(times, 2) + "×"


## How long the paper is, in the words an assignment asks by.
func length_line() -> String:
	var n := bake.counts
	if n.is_empty():
		return "…"
	var says := PackedStringArray([ScriptWriter.count_of(int(n["words"]), "word")])
	if int(n["citations"]) > 0:
		says.append("%s without its %s"
			% [ScriptWriter.count_of(int(n["bare"])), ScriptWriter.count_of(int(n["citations"]), "citation")])
	if int(n["references"]) > 0:
		says.append("%s in the references" % ScriptWriter.count_of(int(n["references"])))
	if int(n["appendices"]) > 0:
		says.append("%s in what is attached" % ScriptWriter.count_of(int(n["appendices"])))
	if bake.pages_in("pages") > 0:
		says.append(ScriptWriter.count_of(bake.pages_in("pages"), "page")
			+ (" when last made" if bake.state("pages") != "made" else ""))
	return " · ".join(says)



func _fill_style(e: EntryCard) -> void:
	var styles := Paper.styles()
	var key := String(_block.get("style", ""))
	key = key if styles.has(key) else "essay"
	var labels := {}
	for k: String in styles:
		labels[k] = String(styles[k]["label"])
	var column := Controls.column(4)
	column.add_child(SchemaForm.bound({"style": {"label": "Style", "type": "choice", "options": styles.keys(), "labels": labels,
		"default": "essay", "blurb": String(styles[key]["blurb"])}}, func(_f: String) -> Variant: return key,
		func(_f: String, v: Variant) -> void:
			_put(["style"], v, "essay")
			_restyled.call_deferred()))
	var rows := Paper.LOOK.duplicate(true)
	for f: String in rows:
		rows[f]["default"] = Paper.look_of(styles[key], f)
	column.add_child(SchemaForm.bound(rows, func(f: String) -> Variant: return _at(["set", key, f]),
		func(f: String, v: Variant) -> void: _put(["set", key, f], v, rows[f]["default"])))
	_refill(e, column)


# What is open filled again: another style has other settings, and other lines in its title block.
func _restyled() -> void:
	for e: EntryCard in _entries.get_children():
		if e.options.get_child_count() > 0:
			if String(e.get_meta("key")) == "style":
				_fill_style(e)
			else:
				_fill_lines(e)


## The lines the style prints that the note does not have of its own.
func _fill_lines(e: EntryCard) -> void:
	var rows := {}
	var style := String(_block.get("style", ""))
	for f: String in (Paper.styles().get(style, Paper.styles()["essay"]) as Dictionary)["lines"]:
		if f in Paper.OWN_LINES:
			continue
		rows[f] = {"label": Paper.LINES[f]["label"], "type": "text", "default": "", "blurb": Paper.LINES[f]["tip"]}
	_refill(e, SchemaForm.bound(rows, func(f: String) -> Variant: return _at(["lines", f]), func(f: String, v: Variant) -> void:
		_put(["lines", f], String(v).strip_edges(), "")))


## What [param step] last made, opened in the program the machine has for it.
func open_made(step: String) -> void:
	var path := bake.file_of(step)
	if bake.state(step) in ["made", "stale"]:
		OS.shell_open(ProjectSettings.globalize_path(path))
	else:
		noted.emit("%s is not made yet: Generate makes it." % ("The Word file" if step == "word" else "The PDF"))


func pipeline() -> PipelineSection:
	return MadeSteps.of("Paper", PaperBake.ROWS, self)
