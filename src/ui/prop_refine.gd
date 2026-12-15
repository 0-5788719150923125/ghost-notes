extends PanelContainer
class_name PropRefine

## PropRefine - a Refine handed to one agent at once, docked into the window it is opened from ([RefineDock]: the window widens to
## hold it, or the side panel holding the card does; its Refine button opens and folds it): what to change, in words (in a box as
## tall as they are, [GrowingText]) - then the agent at work: a bar that keeps moving and the line it reports (what it is doing,
## for how long, and how long since it last said anything) until what it makes lands or it is stopped. It stays open, its words
## kept, for the next change. Who changes it is the note's role for the kind of thing ([constant ROLES], [NoteAgents]), chosen on
## its Agents card and said on hover. A prop is refined in a conversation with its designer instead ([PropVersions]).
##
## It refines a picture ([IllustrationPanel]'s Refine…), built with `PropRefine.new("picture")`: its agent the Painter, its words
## a picture's ([constant WORDS]), and what is made a new version of the picture; a table show's table (`PropRefine.new("table")`,
## [method StepAsker.reworked]), whose Designer rewrites its top and cloths; and the Dex's "New prop…" asks for a prop that is
## not yet (`PropRefine.new("new")`, [DexWindow]): what to make, for the Designer to design.

## What to change, and who changes it (`{agent, model, effort}`).
signal asked(direction: String, pick: Dictionary)
## The refining under way given up.
signal stopped


## What the window says for each kind of thing it refines: the line over the words, the words' placeholder, who refines it, and
## the Refine button's tip - and, where it is not a refine, its `title` and its button's `verb`.
const WORDS := {
	"new": {"title": "New prop", "verb": "Design",
		"say": "What to make. The agent designs it as a prop of parts and materials; it is kept in your library and set out here.",
		"hint": "What it is, what it is made of, how large.",
		"go": "Have the agent design it. It is kept in your library and set out where this was opened from."},
	"table": {"say": "What to change in the table: its top, what holds it up, the cloths on it. The agent changes only what you ask; the things on it stay where they are.",
		"hint": "What is wrong with the table or its cloths, and how it should be instead.",
		"go": "Have the agent rewrite the table as you say. The table on the stage follows; the one before is kept a version back."},
	"picture": {"say": "What to change. The painter changes only what you ask; the rest of the picture stays as it is.",
		"hint": "What is wrong in the picture, and how it should be instead.",
		"go": "Have the painter make a new version from the one shown, changed as you say. It is shown at once; the one it was made from stays a version before it."},
}

## The note's role that does each kind ([constant NoteAgents.ROLES]): a picture's painter, a prop's or a table's designer.
const ROLES := {"picture": "painter", "table": "designer", "new": "designer"}

var _what := ""
var _head: Label                  # what it refines, over the words

var _text: GrowingText
var _bar: ProgressBar
var _line: Label
var _go: Button
var _stop: Button
var _working := false


## A window refining a [param what] (a key of [constant WORDS]: an unknown one is an error).
func _init(what: String) -> void:
	_what = what
	var words: Dictionary = WORDS[_what]
	visible = false
	custom_minimum_size = Vector2(0, 300)
	var pad := MarginContainer.new()
	for side: Variant in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	add_child(pad)
	var col := Controls.column(8)
	pad.add_child(col)
	_head = Label.new()
	_head.text = String(words.get("title", "Refine"))
	_head.add_theme_font_size_override("font_size", 14)
	_head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_head)
	var say := Controls.words(String(words["say"]))
	col.add_child(say)
	# (the box over the buttons at its foot, as tall as what is written in it: where every Refine is written in)
	var above := Control.new()
	above.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(above)
	_text = GrowingText.new()
	_text.placeholder_text = String(words["hint"])
	_text.tooltip_text = "Shift+Enter sends; Enter starts a new line."
	_text.sent.connect(_ask)
	col.add_child(_text)
	_bar = ProgressBar.new()
	_bar.indeterminate = true
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 6)
	_bar.visible = false
	col.add_child(_bar)
	_line = Label.new()
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_font_size_override("font_size", 11)
	_line.modulate = Color(1, 1, 1, 0.8)
	col.add_child(_line)
	var row := Controls.row(8)
	col.add_child(row)
	var room := Control.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(room)
	_stop = Button.new()
	_stop.text = "Stop"
	_stop.tooltip_text = "Give this up: nothing is added."
	_stop.visible = false
	_stop.pressed.connect(func() -> void: stopped.emit())
	row.add_child(_stop)
	_go = Button.new()
	_go.text = String(words.get("verb", "Refine"))
	_go.tooltip_text = String(words["go"])
	_go.pressed.connect(_ask)
	row.add_child(_go)


## Opened for the thing called [param name], docked where [param from] is (the window it is shown in, or the card the Refine
## button is on: [method RefineDock.host_of]), whatever it was.
func open_for(name: String, from: Node) -> void:
	var called := String((WORDS[_what] as Dictionary).get("title", "Refine"))
	_head.text = called if name.is_empty() else "%s - %s" % [called, name]
	RefineDock.open(RefineDock.host_of(from), self)
	_go.tooltip_text = "%s\n\n%s" % [String((WORDS[_what] as Dictionary)["go"]), Asking.said("who_said", [String(ROLES[_what])])]
	_text.grab_focus()


## The Refine button's toggle: opened for the thing called [param name] docked where [param from] is, or folded away where it
## stands open; [param button] shown pressed while it is open. Whether it is open now.
func toggle_for(name: String, from: Node, button: BaseButton = null) -> bool:
	if RefineDock.is_open(self):
		RefineDock.close(self)
		RefineDock.show_on(button, self)
		return false
	open_for(name, from)
	RefineDock.show_on(button, self)
	return true


## Folded away ([method RefineDock.close]).
func fold() -> void:
	RefineDock.close(self)


## Whether the agent is at work: the bar moves and Stop shows, and the words wait.
func working(on: bool) -> void:
	_working = on
	_bar.visible = on
	_stop.visible = on
	_go.disabled = on
	_text.editable = not on


## [param line] said under the words: what the agent is doing, or how it went.
func say(line: String) -> void:
	_line.text = line


## The words written, and who does it ([constant ROLES]).
func direction() -> String:
	return _text.text


func pick() -> Dictionary:
	return Asking.who(String(ROLES[_what]))


## The words set (a test's, or a direction to start from).
func set_direction(text: String) -> void:
	_text.text = text


func _ask() -> void:
	if _working:
		return
	if _text.text.strip_edges().is_empty():
		say("Say what to %s first." % ("make" if _what == "new" else "change"))
		return
	asked.emit(_text.text.strip_edges(), pick())
