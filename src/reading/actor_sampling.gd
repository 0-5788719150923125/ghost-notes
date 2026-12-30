class_name ActorSampling
extends VBoxContainer

## ActorSampling - the Voice card's Add recordings, under a voice's Actor: who speaks and the address of a recording of them, its
## sound fetched, its words taken from its captions or heard by Whisper, and its lines cut into that actor's bank ([method
## SampleBank.sampled]), which the voice is then said by ([signal sampled]). It goes on while the card shows another voice, one
## recording at a time, and says where it is. The recording is the library's, never the note's: nothing of it is written in the
## note but the voice's Actor.
##
## Test: tests/reading/actor_gaps_check.gd.

## Lines from the recording are in [param actor]'s bank, added for the script's voice [param of]; again when they are cut anew.
signal sampled(actor: String, of: String)

## How often the recording is brought along (seconds).
const EVERY := 0.5

## Whose recording it would be: a name for the open voice.
var whose := Callable()

var _open: Button
var _rows: VBoxContainer
var _name: LineEdit
var _address: LineEdit
var _add: Button
var _said: Label
var _at := {}                  # the recording being brought along: {actor, address, of, again}
var _lines := ""               # what was last said of its lines
var _wait := 0.0


func _init() -> void:
	add_theme_constant_override("separation", 4)
	_open = Controls.button("+ Add recordings", "Sample somebody's voice from a recording: a video, a stream or a file on this "
		+ "machine. Its words come from its captions, or from Whisper, and are cut into lines kept in that actor's bank in the "
		+ "library, for every note. Another recording under the same name adds to it.", _toggled)
	_open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(_open)
	_rows = Controls.column(4)
	_rows.visible = false
	add_child(_rows)
	_name = _line("Whose voice", "Who speaks in it: the bank its lines go to.")
	_address = _line("Paste a link, or a file's path", "Where it is: a page a video is on, a stream's own address, or a file.")
	_address.text_submitted.connect(func(_t: String) -> void: add(_name.text, _address.text))
	_add = Controls.button("Sample", "Fetch it and cut its words into lines.", func() -> void: add(_name.text, _address.text))
	_add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_rows.add_child(_add)
	_said = Controls.words("", 11)
	_said.modulate.a = 0.7
	_said.visible = false
	add_child(_said)


# (the engine turns a node's processing on as it enters the tree)
func _ready() -> void:
	set_process(not _at.is_empty())


func _line(placeholder: String, tip: String) -> LineEdit:
	var l := LineEdit.new()
	l.placeholder_text = placeholder
	l.tooltip_text = tip
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_child(l)
	return l


func _toggled() -> void:
	_rows.visible = not _rows.visible
	if _rows.visible:
		_name.text = String(whose.call()) if whose.is_valid() else ""
		if _address.is_inside_tree():
			_address.grab_focus()


## The recording at [param address] sampled into [param actor]'s bank, for the open voice.
func add(actor: String, address: String) -> void:
	actor = actor.strip_edges()
	address = address.strip_edges()
	if actor.is_empty() or address.is_empty():
		_say("Name who speaks in it." if actor.is_empty() else "Say where the recording is.")
		return
	_at = {"actor": actor, "address": address, "of": String(whose.call()) if whose.is_valid() else "", "again": true}
	_lines = ""
	_wait = 0.0
	_rows.visible = false
	_address.text = ""
	set_process(true)
	_step()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_step()


func _step() -> void:
	_wait = EVERY
	var actor := String(_at["actor"])
	var got := SampleBank.sampled(actor, String(_at["address"]), bool(_at["again"]))
	_at["again"] = false
	_say(String(got["said"]))
	var bank := SampleBank.digest(actor)
	if bank != _lines and SampleBank.holds(actor, String(_at["address"])):
		_lines = bank
		sampled.emit(actor, String(_at["of"]))
	if bool(got["done"]):
		_at = {}
		set_process(false)


func _say(what: String) -> void:
	_said.text = what
	_said.visible = not what.is_empty()
