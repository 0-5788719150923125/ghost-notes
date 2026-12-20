extends VBoxContainer
class_name VoiceCard

## VoiceCard - the Voice: the note's cast and the speaker picked in it, a card [NoteCards] builds from
## the `voice` row like every other component's.
##
## Its insides are the reading's ([ReadingCast]): Turn and Level are the cast's, and under them EVERY VOICE IS AN ENTRY of one
## list ([EntryCard]), opened to its own rows - the Voice row (the model, Test, Lab…), who reads, the ink, Rename… - with the rest
## of its sound in its Lab ([ReaderBrowser]). A RECORDING THAT IS A VOICE stands in the list after them: a stream of the Sound
## card's heard among the crowd or with its words shown ([method SoundCard.voices]), with the rows it has there; it is the Sound
## card's still, so what is set on either card is set on both ([method hear]), and it is in no block of this one. The reading
## plays what the cast holds, so the cast stays the panel's and the card is where it is shown and kept - the panel hands it over
## in `ctx` (`cast`), as a producer is handed the panel itself.
##
## Under them, THE DELIVERIES the note's script says ([DeliverySection], drawn as the Props card draws props, [PropsCard]): each
## set aside or said stronger, opened in its Lab to be heard, shaped, refined and kept, and more added from the Dex.
##
## Its block is `voice:` ([method ReadingCast.capture], [method ReadingCast.apply]): every voice by the
## name the script cues it with, the reader's first, and what the note says of its deliveries (`deliveries`).

## The block this card keeps under a document's `ghost:` key.
const KEY := "voice"

var _cast: ReadingCast
var _kept := {}     # with no cast, the block as it was handed over, so a capture never blanks it
var _deliveries: DeliverySection
var _sound: SoundCard = null
var _recorded: VBoxContainer       # the recordings' entries
var _recordings: EntryList
var _open_recordings := {}         # entry key -> whether it stands open


## This card for a reading's panel, from what the panel says of itself ([method NoteCards.make]): the
## cast it shows (`cast`). A panel with no reading has no cast, and its card says so.
static func for_note(ctx: Dictionary) -> VoiceCard:
	return VoiceCard.new(ctx.get("cast") as ReadingCast)


func _init(cast: ReadingCast) -> void:
	_cast = cast
	add_theme_constant_override("separation", 8)
	if cast == null:
		var l := Controls.words("A voice reads a note's words on a reading's panel.", 11)
		add_child(l)
		return
	cast.build_cast(self)
	cast.build_voice(self)
	_recorded = Controls.column(4)
	_recorded.visible = false
	add_child(_recorded)
	_recordings = EntryList.new(_recorded)
	_recordings.source = _recording_rows
	var head := Label.new()
	head.text = "Deliveries"
	head.add_theme_font_size_override("font_size", 12)
	head.tooltip_text = ("How the script's words are said: every delivery and act it says ([words]{terms}, <!-- delivery: -->), each "
		+ "heard, shaped and refined in its Lab, set aside or said stronger here, and kept for every note.")
	head.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(head)
	_deliveries = DeliverySection.new(cast)
	add_child(PropsCard.new(func() -> Array: return [_deliveries]))


## The recordings of the note's Sound card [param sound] that are voices listed here too, as they change there.
func hear(sound: SoundCard) -> void:
	if _recordings == null or sound == null or sound == _sound:
		return
	_sound = sound
	sound.songs_changed.connect(_recordings.owe)
	_recordings.owe()


func _recording_rows() -> Array[EntryList.Row]:
	var out: Array[EntryList.Row] = []
	if is_instance_valid(_sound):
		for i in _sound.voices():
			out.append(EntryList.Row.new(_sound.voice_key(i), _sound.voice_sign(i), _recording.bind(i), func(e: Control) -> void:
				_sound.freshen_voice(i, e.get_meta(&"rows"))))
	_recorded.visible = not out.is_empty()
	return out


func _recording(i: int) -> EntryCard:
	var rows := {}
	var e := _sound.voice_entry(i, _open_recordings, rows)
	e.set_meta(&"rows", rows)
	return e


## The cast's block - or, on a panel with no cast, the block exactly as it came: a card that cannot
## edit the voices must never write an empty cast over them.
func capture() -> Dictionary:
	return _cast.capture() if _cast != null else _kept.duplicate(true)


func apply(block: Dictionary) -> void:
	if _cast != null:
		_cast.apply(block)
	else:
		_kept = block.duplicate(true)
