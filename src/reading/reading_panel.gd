extends CanvasLayer
class_name ReadingPanel

## ReadingPanel - a reading of a document in its voices: the script, the cast, the voice, the stream, the
## transport's hooks and the export. It runs two workspaces, a note read aloud and a show at a table, and is the
## same panel for both: what differs is the note's components, each a card ([method _note_cards]) keeping its
## block in the document ([method _doc_blocks]).
##
## A voice is a neural one the host makes, or Ghost Notes' own formant voice ([FormantVoice]) made in-process and
## answered the same way. Everything downstream is shared, because a take is a WAV: [Spectrum], the scenes, the
## exporter, the subtitles and the feedback console work unchanged.
##
## Made of: the voices and the Voice card's rows are [ReadingCast] (the `voice`
## block); the reading on the stream is [ReadingStream] (the sliding window: a chapter is too long to synthesize
## up front, so only a sentence or two is in flight); Test is [ReadingAudition]; what a reading will say is
## [ReadingPlan] (pure: the words in, the chunks out); every take - live, exported, auditioned - is joined by one
## [ReadingJoin]. What is left here is the panel: its rows and the note's cards, the document's blocks, the
## host, the transport's hooks and the export's render.

## A reading of a document, whoever wrote it: what is read comes from the document a [ScriptWriter] holds, and
## what it is seen in is the cards of the note's components. Nothing extends it: the
## workspace it runs is a row ([member workspace]: its section, title and the cards a panel without a note has),
## and a component that changes the reading hands it the part - what is read ([member walk]), where it is heard
## ([member bed]) and how it goes out ([member publish]). A show's [EpisodesCard] hands all three, so the
## voice pipeline, the cast, the export and the scrubbing exist once.

## Set by main: open one generator session for the whole chapter.
var begin_stream: Callable     # begin_stream.call(fp, sample_rate, words) -> playback

## The other half of begin_stream: closes the stream, detaches the Director from the stage and
## frees the subtitle overlay. Optional - an owner that does not set it simply cannot Stop.
var end_stream: Callable

## Set by main: play a take kept whole as the session's audio, as a render plays it - `begin_take.call(path) ->
## bool`, false when it would not load ([method kept_take]). Optional: without it a reading
## is always said live.
var begin_take: Callable
## Set by main: the reading is said and shown in another process ([StageFront]), `(word: StringName, what: Dictionary) -> int`
## what is sent there; invalid where it is said here. Then this panel puts nothing on its own stream, and conducts nothing.
var away := Callable()

var _marks_dock: TimelineDock = null
var _marks_btn: Button = null
var _kept: NoteKept = null

## The dates a note's words carry, filled as they are read ([method _reading_body]).
const Macros := preload("res://src/core/macros.gd")

const TAKE_DIR := "user://generative"
## Where an export's take is written, [constant TAKE_DIR] (a test's seam: a test writes nothing of the author's).
var take_dir := TAKE_DIR

# Persisted through [Settings], which owns the one file the whole app shares.
const AUTOSAVE_DELAY_MS := 800


## The voice a new tab reads in, and the one picked when a tab names none: 904 readers under one checkpoint, so
## a cast can be voiced from one model.
const DEFAULT_VOICE := "en_US-libritts-high"

## One tab's worth of settings, and the schema: [method ReadingCast.slot_cfg] merges a stored slot onto this, so
## a slot saved by an older build is missing keys rather than broken.
const SLOT_DEFAULTS := {
	"voice": DEFAULT_VOICE, "speaker": 0, "tone": 0, "pace": 1.0, "pause": 1.0, "pause_sentence": 1.0, "pause_paragraph": 1.0,
	# how long a bare hesitation rests (s): 0 reads straight through them
	"hesitate": Delivery.HESITATE_DEFAULT,
	# a new voice made of the voice's readers (VoiceBlend: "mix: af_heart 2, bf_emma 1"); "" is the Speaker alone
	"blend": "",
	# Ghost Notes' own voice as the Lab's fishing game bred it (FormantVoice.kept), read where `voice` is formant
	"formant": {},
	"dynamics": 0.5, "arc": 0.4, "effort": 0.35,
	# the take read for both ears, a hair apart (hosts/voice/twin.py): asked only above 0, of a voice that can
	"double": 0.0,
	"echo": 0.0, "room": 0.0, "resonance": 0.0, "presence": 1.0, "ambience": 0.0,
	"lean": 0.0, "near": 0.0, "seat": 0.0,
	# how this voice sings, where a composed Sound casts it (Composer, singing.py): a held note's vibrato (semitones deep,
	# and how fast) and the slow drift under every note
	"vibrato": 0.15, "vibrato_rate": 5.4, "drift": 0.03,
		# the pen this voice writes in, in a format that writes by hand - a name from HandLayout.INKS or a hex
		# color; "" is the default black
	"ink": "",
	# the actor whose own recordings say this voice's lines ([SampledTake]), "" for the voice itself
	"actor": "",
	# ...and what is done with a line they never recorded ([constant SampledTake.GAPS])
	"gaps": "",
	# ...and which ear each is heard in, the right one's share in percent ([constant SampledTake.RIGHT])
	"recorded_right": 30.0, "gaps_right": 70.0,
}

var _host: VoiceHost
var _panel: SidePanel
var _writer: ScriptWriter
var _doc: DocSource
var _text: TextEdit

## The panel's play and stop are the transport's: this panel conducts the clock (see
## [method transport_hooks]) and the bar along the stage plays, pauses, stops and seeks the reading. True once a
## voice has loaded, so Play can do something.
var _can_play := false
var _unspoken_of := ""              # the script [method nobody_speaks] was last worked out from, and what it came to
var _unspoken := false

## The cast ([ReadingCast]): the voices the script names, and the Voice card's rows - its `voice` block.
var _cast := ReadingCast.new(self)

## The reading on the stream ([ReadingStream]): the sliding window, the ring, the take being joined.
var _stream := ReadingStream.new(self)

## The audition ([ReadingAudition]): Test's voice heard on its own, with its own state.
var _audition := ReadingAudition.new(self)
## Host replies a part asked for itself (a delivery heard in its Lab, [DeliveryHearing]): request id -> `func(result:
## Dictionary)`, handed `{error}` where the host failed.
var _asked := {}
var _status: Label

## The voice's sample rate, as the host last reported it: the stream's, the audition's and the export's.
var _sr := VoiceHost.STILL_RATE
var subtitles: Node            # set by main; its clock is re-based by the stream

# What the last plan noticed about the script (a speaker cue with no tab, a macro with no default). Not written
# straight to the status line, which is overwritten by "Planned N chunk(s)..." a moment later and would keep a
# warning after the text is fixed. Rebuilt by every plan ([method _plan_of]), and read by whoever reports it.
var _plan_note := ""

## A script of at least this many characters is planned on a worker when Play finds no plan kept for it ([method
## plan_ahead]): the plan is a pass over every word, about a hundredth of a millisecond a character, and a shorter
## one costs this thread less than the frame a worker's would wait.
const PLAN_AWAY := 1200
## The plan kept ([method _plan_made]) and what it was made of ([method _plan_asked]): while the words, the title and
## what is asked stand, a scrub, a voice changed, an export and Play again plan nothing.
var _plan_for: Array = []
var _plan_kept := {}
## The plan a worker is making: {box, task, of} ([method plan_ahead]).
var _plan_task := {}
var _plans_left: Array = []     # workers on plans no longer wanted, waited for as they finish

## This panel's own rows that belong to a format feature (the Ink): tag -> the Controls to show
## or hide together, by [method _sync_format_rows]. A card keeps its own (see [FormatCard]).
var _format_rows := {}

## The note this panel is (set by main before it is added), "" when started without one.
var note_path := ""

## Set by main: (from: String, to: String) -> String - the note was saved into another file (its
## Contents card's Save…), which is the note from here on; returns what became of the file it left.
var note_moved: Callable

## Set by main: (path: String) -> void - open the note again, as what a component attached to it
## or taken off it made it.
var reopen: Callable
## Whether it is going because its note is being opened again ([method _rewrite]): what a card is making carries on into the
## panel built anew, never stopped by this one going.
var reopening := false

## The note whose Generate was walking as it was opened again: the panel built anew over it walks on ([method
## PipelineCard.carry_on]).
static var _walk_carried := ""
## Where a note's Generate under way is written down, so it walks on when the app starts again ([member PipelineCard.kept_at]).
const WALKS := "user://pipeline_walks"
## ...and what Regenerate had yet to reach ([method PipelineCard.still_remaking]).
static var _remake_carried := PackedStringArray()

## The components the note has ([method Components.attached_of]), read as the panel is built: the cards it shows
## and what "+" offers follow them. [] when started without a note (the command line, a test), which is every
## card the workspace has.
var _attached: Array = []
var _blocks := {}             # the note's blocks, as it opened
## The cards that keep a block of the document's frontmatter, by block (see [method _add_block_card]): each
## answers `capture() -> Dictionary` and `apply(block)`. The voice is this panel's own.
var _block_cards := {}
## The note's storyboard, on a reading shown in a Format ([NoteStoryboard]); null otherwise.
var _story: NoteStoryboard = null
var _youtube: YouTubeCard
## The note as its own episode on the YouTube card ([NoteUpload]): its description, tags and the steps made from
## its words, when [member publish] says it is one; null otherwise.
var _note_upload: NoteUpload

## Everything agents and tools make for the note, one list ([PipelineCard]): every card built here that has
## anything to make hands it a section ([method _offer_pipeline]). No card names another.
var _pipeline: PipelineCard
var _audit: AuditSteps          # the show audit's rows on it
var _dirty := false
var _last_edit_ms := 0
## How long nothing is touched after an edit before the reading is put up again at its top ([method _cue_tick]), ms.
const CUE_SETTLE_MS := 1200
var _cue_tried: Array = []               # the edit, the Stop and the episode the last cue was tried after
var _episodes_up := 0                    # each episode put up counts one: a cue is tried again for it

## The [Settings] section this panel's own state lives in (its draft, remembered document, an unsynced script's
## cast): the workspace's (its row's `section`). A synced document's settings are not per mode: its blocks are
## the components' ([method _doc_blocks]), so two panels reading one chapter share its voice.
var _section := "generative"
## The mode its Contents card works in - its rows, wording and marks ([method Components.script_mode]): a table's
## is "table", though its settings keep the section "cards".
var _mode := "generative"

## The workspace this panel runs, a key of [constant Components.WORKSPACES] - `reading` (a note read aloud),
## `table` (a show at a table) or `proof` - set by main before the panel is added. Its row says the panel's section
## and title, which of a note's cards it can show (`hosts`) and every card a panel started without a note has
## (`classic`).
var workspace := "reading":
	set(key):
		workspace = key
		_section = String(Registry.field(Components.WORKSPACES, key, "section", "generative"))
		_mode = Components.script_mode(key)

## Where the reading is heard ([ReadingBed]): no place, unless a component hands one (a table show hands the
## episode's table), and a Sound's song laid over it ([SongUnder]).
var bed: ReadingBed = ReadingBed.new()
var _song_card: SoundCard = null   # the note's Sound, whose song is laid under the reading ([SongUnder])
## What the note has many of, as its Distributions card keeps it (`() -> Dictionary`, its block `distributions`): the crowd it is
## heard with ([method crowd_mix]) and its sets of colors. None, as each episode drew it.
var distributions := Callable()

## What each card adds to the document a format is drawn from, beside the format's ([member publish]): a card's block key ->
## `() -> Dictionary`, merged in ([method book_document]) - the Environment card's `environment`. A card hands its own; none
## names another.
var document_parts := {}
## What the note sets on its things, by facet ([Things]): one store every card that shows a thing's light, loudness or place reads
## and sets, kept as the note's block `things:`.
var things := Things.new()
var _things_due := false         # a value set on a thing, the blocks a show reads them by name in not yet handed it again
## How the reading goes out ([ReadingPublish]): what its export is called, what is held while the take renders,
## what an upload says. A note's own, unless a component's card hands another.
var publish: ReadingPublish = ReadingPublish.new()

## What the note's presentation sets down ([PropSection]): each component that stands props hands one; the Props card shows
## their rows, and none when none has any ([PropsCard]).
var prop_sections: Array = []
var sound_sections: Array = []   # the sounds each show makes on its own ([ShowSounds]), listed on the Sound card
## The phrases the show's head performs ([HeadBank]: its Table block's `show`, else its file), [] for a show with none - and
## for one whose format has no head (its definition names no `head` part): A VOICE IS PLACED BY A HEAD ONLY WHERE THE FORMAT
## PERFORMS ONE, never by phrases a show kept from another format; without one it is where its Lean, Near and Seat put it.
func head_bank() -> Array:
	return head_of(_blocks, note_path)


## ...of a note with the blocks [param blocks] kept at [param path].
static func head_of(blocks: Dictionary, path: String) -> Array:
	var fmt: Dictionary = blocks.get("format", {}) if blocks.get("format") is Dictionary else {}
	if not Format.names_part(String(fmt.get("use", "")), "head"):
		return []
	return HeadBank.read(HeadBank.key_of(blocks, path))


## How gently the show's head is performed: the Camera card's head camera ([method HeadPlan.feel_of], the note's `camera` block),
## and where it rests seen from the microphone where the note or its episode places it (the set's `places` as the playing show is
## handed them, each thing's own laid in by name, [method Things.laid]) - and what its format's hands work that only a near head
## reaches ([method HeadMarks.reach_rows], the note's Format block's `use`), so the voice keeps the head the camera keeps.
func head_feel() -> Dictionary:
	var cam: Dictionary = _blocks.get("camera", {}) if _blocks.get("camera") is Dictionary else {}
	var got: Variant = (document_parts["parts"] as Callable).call() if document_parts.get("parts") is Callable else {}
	var doc := things.laid(got if got is Dictionary else {})
	var parts: Dictionary = doc.get("parts", {}) if doc.get("parts") is Dictionary else {}
	var set_block: Dictionary = parts.get("set", {}) if parts.get("set") is Dictionary else {}
	var places: Dictionary = set_block.get("places", {}) if set_block.get("places") is Dictionary else {}
	var fmt: Dictionary = _blocks.get("format", {}) if _blocks.get("format") is Dictionary else {}
	return HeadPlan.feel_of(cam.get("cameras", []) if cam.get("cameras") is Array else [],
		places.get("microphone", {}) if places.get("microphone") is Dictionary else {},
		HeadMarks.reach_rows(String(fmt.get("use", ""))))


## Whether the show's head is performed ([HeadBank], [HeadMarks]): its voice is heard from where the mouth is, never by the Lean
## and Near dials.
var _head_placed := false

## What is round the scene where a component's show makes it (`() -> PropSection`, null where it makes none): a table show hands
## its episode's sound and air, which the Environment card lists in place of the note's own while the episode is shown at its
## table.
var environment := func() -> PropSection: return null

## The note's Environment block with the scene's own light set out as entries, its show's to hand (`(block) -> Dictionary`; a
## desk's rows hand the light its number draws, [method TopRows.lights_of]): what the Environment card lists. None, as it is.
var own_lights := Callable()

## What the episode up now keeps of its own taken again as its folder holds it (`() -> void`, a state of it put back on the
## Contents card, [NoteKept]): the Format card's rows hand it ([method PartRows.retake_own]). None, as it is.
var own_retaken := Callable()
## ...and said to every card that shows something the episode keeps of its own (the Environment card's elements).
signal own_put_back

## The author changed the script by hand (never a document arriving): for a component that keeps count of what
## an edit changes (a table show's brief changes the next episode, not this one).
signal source_edited
## What the note's copies read as a brief say changed ([signal CopiesList.briefs_changed]).
signal briefs_changed

## The panel's own state was written to [Settings] ([method _persist]): a component that keeps
## some there writes its own beside it.
signal persisted

## The episode what is made from one reads ([method episode_feed]) changed: another shown, or a step of it made, put back or
## changed on the disk. Raised by whoever makes the note's episodes; a card that shows what an episode holds follows it.
signal episode_changed

## A test began or ended (the Voice card's, or a delivery's Lab's).
signal testing_changed(on: bool)

## The scrub's settle: a drag on the transport's rail restarts the reading once it stops.
var _seek_timer: Timer

## A drag restarts the reading once, when it settles - not once per pixel.
const SEEK_SETTLE := 0.4


func _ready() -> void:
	_spread = Spread.new(away.is_valid())
	episode_changed.connect(func() -> void: _episodes_up += 1)
	up = false
	set_process(false)
	layer = 10
	DirAccess.make_dir_recursive_absolute(TAKE_DIR)
	_block_cards[Things.KEY] = things
	# (what the note sets on its pictures is kept here: one value wherever it is set)
	Illustrations.use_store(things)
	things.changed.connect(func(_t: String, _f: String, _p: String) -> void:
		touch()
		if not _things_due:
			_things_due = true
			_publish_things.call_deferred())
	await _build_panel()
		# Nothing to render without something to be seen in: a voice alone has no export button, as a song alone has
		# none (released on the way out, keyed - see Chrome._export_claims)
	var ch := Shell.of(self)
	if ch != null and not bool(show_plan()["picture"]):
		ch.suppress_export(&"reading")
	_host = VoiceHost.new()
	add_child(_host)
	_host.host_ready.connect(_on_host_ready)
	_host.failed.connect(_on_failed)
	_host.progress.connect(func(_s: String, m: String) -> void: _set_status(m))
	_host.synthesized.connect(_on_synthesized)
	_host.refused.connect(func(id: int, _why: String) -> void:
		if _stream.live() and _stream.owns(id):
			_stream.refused(id))
	await _load_persisted()
	# ...deferred: the cards open what they show on this panel's `ready`, which ends any walk on the episode shown
	var kept: Variant = PipelineCard.kept_walk(_pipeline.kept_at)
	if not _walk_carried.is_empty():
		if _walk_carried == note_path:
			_pipeline.carry_on.call_deferred(_remake_carried)
		_walk_carried = ""
	elif kept is PackedStringArray:
		_pipeline.carry_on.call_deferred(kept)        # a Generate pressed before the app last closed walks on
	_set_status("Starting the voice host…")
	_host.start()
		# The reading conducts: registered while the panel is up, so the transport shows a Play before anything has
		# been read, and released in _exit_tree.
	if not away.is_valid():
		Spectrum.conduct(self, transport_hooks())
	set_process(true)
	up = true
	came_up.emit()


## Whether the panel stands whole, every card told what the note says of it, and said once as it comes to ([method _ready]).
var up := true
signal came_up

var _spread := Spread.new(false)
var _laid := {}          # block key -> true, told its card ahead of the document being taken in


## Every frame: the autosave, the audition, and the reading's ring ([method ReadingStream.tick]).
func _process(delta: float) -> void:
	_process_persist()
	_plan_landed()
	_cue_tick()
	# the take heard at its input gain and the voices' Level, against what is laid under them ([UnderTake])
	var heard_db := take_gain() + (maxf(linear_to_db(_cast.voice_gain()), -80.0) if take_playing() else 0.0)
	if not is_equal_approx(Spectrum.take_db, heard_db):
		Spectrum.take_db = heard_db
		# the audition whether or not a reading plays: it is not part of one, and would otherwise never be noticed to
		# have finished
	_audition.tick()
	_stream.tick(delta)
		# the kept voices: the library followed, a kept voice's dial written to it, a sample made
	if _cast.keep != null:
		_cast.keep.tick()


func _exit_tree() -> void:
	Director.played_past = 0.0
	Illustrations.let_go(things)
	if _cast.keep != null:
		_cast.keep.release()
	_plans_finish()
	Spectrum.release_conductor(self)
	var ch := Shell.of(self)
	if ch != null:
		ch.release_export(&"reading")
	if _dirty and up:
		_persist()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _dirty and up:
		_persist()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_F2:
		_panel.visible = not _panel.visible


## What the transport drives (see Spectrum's `_conductor`). Space is the transport's too, taken before a focused
## button could.
func transport_hooks() -> Dictionary:
	return {
		"play": _transport_play,
		"pause": _transport_pause,
		"stop": _stream.stop,
		"playing": func() -> bool: return _stream.live() and not Spectrum.paused,
		"can_play": func() -> bool: return _can_play or nobody_speaks(),
		"can_stop": func() -> bool: return not _stream.at_top() \
			and (_stream.has_reading() or _stream.playback != null or _stream.planning()),
				# A stopped reading has nothing on the rail: the sentence scale is the last plan's, and a seek there would
				# start a reading.
		"position": func() -> float: return _stream.position() if _stream.has_reading() else 0.0,
		"length": func() -> float: return _stream.length() if _stream.has_reading() else 0.0,
		"seek": _transport_seek,
		"stale": func() -> bool: return _stream.stale and _stream.has_reading(),
		# ...and how far ahead of the playhead the voice is made ([method ReadingStream.ahead]): the transport's buffered stretch
		"ahead": func() -> float: return _stream.ahead() if _stream.live() else -1.0,
	}


## Play: let a cued reading go, carry on a paused one, or read the script from the top. A cue of words since changed is
## read again as they stand.
func _transport_play() -> void:
	if _stream.cued and _stream.stale:
		_stream.stop()
	if _stream.live():
		if Spectrum.paused:
			Spectrum.set_paused(false)
			_set_status("Playing." if _stream.cued else "Resumed.")
		_stream.cued = false
		return
	_stream.play()


## The reading put up at its top, paused, whenever nothing is on the stream ([method ReadingStream.cue]): as the voice is ready,
## after Stop, and once an edit has settled ([constant CUE_SETTLE_MS] with nothing touched) - a cue of words since changed is put
## up again. Tried once for each edit and each Stop, so words with nothing to say are not planned every frame.
func _cue_tick() -> void:
	if away.is_valid():
		return
	var cued := _stream.cued
	if not cued and (_stream.has_reading() or _stream.playback != null or _stream.planning()):
		return
	if cued and not _stream.stale:
		return
	if not can_say() or _test_busy():
		return
	if Time.get_ticks_msec() - _last_edit_ms < CUE_SETTLE_MS:
		return
	if [_last_edit_ms, _stream.stops, _episodes_up] == _cue_tried:
		return
	# (words not in hand yet - an episode still being read in - are no try: the cue waits for them)
	if not _has_reading():
		return
	if cued:
		_stream.stop()
	_cue_tried = [_last_edit_ms, _stream.stops, _episodes_up]
	_stream.cue()


func _transport_pause() -> void:
	if _stream.live() and not Spectrum.paused:
		Spectrum.set_paused(true)
		_set_status("Paused. Space or ▶ carries on; ■ ends the reading.")


func _transport_seek(t: float) -> void:
	if _stream.has_reading():
		_stream.seek(t)


# --- the panel: its rows and the note's cards -----------------------------------------------------


func _build_panel() -> void:
		# A [SidePanel] rather than a bare PanelContainer, so rows past the bottom edge are reachable (see side_panel.gd).
	_panel = preload("res://src/ui/side_panel.gd").new(380.0)
	_panel.title = _row("label")
	if not note_path.is_empty():
		_blocks = NoteStore.blocks_of(note_path)
		_attached = Components.attached_of(_blocks, _note_words())
		# a note's components come off again: each card's × (see SidePanel.add_card)
		_panel.detach = _detach
		_panel.detach_blocker = func(key: String) -> String: return Components.detach_blocker(key, _has())
	add_child(_panel)
	var box: VBoxContainer = _panel.body
	box.add_theme_constant_override("separation", 8)
	_build_header(box)
	# made before the cards, which hand it what they make; pinned once they are, its chip after theirs
	_pipeline = PipelineCard.new()
	_pipeline.builds = not Settings.is_read_only()
	if not note_path.is_empty():
		_pipeline.kept_at = Files.note_folder(WALKS, note_path).path_join("walk.json")
		# The cards: each section a colored card that folds, its chip in the row under the
		# heading, in the families' order: the text, what produces it, the voice, the picture, the Look.
	_panel.card_prefix = _section
	_panel.add_component_row(_has, _attach)
	await _spread.breath()
	_build_source(_panel.add_card("copies", Components.contents_title(_components()), &"producer"))
	# the transport's rail seeks by sentence, once a drag settles (see ReadingStream.seek)
	_seek_timer = Timer.new()
	_seek_timer.one_shot = true
	_seek_timer.wait_time = SEEK_SETTLE
	_seek_timer.timeout.connect(_stream.seek_now)
	add_child(_seek_timer)
		# what produces the text comes before the voice that reads it (a table show's episodes, on the Contents card)
	await _note_cards(true)
		# the rest are the note's: the Voice ([VoiceCard], the cast this panel reads), the Format, the
		# Look, the bookends...
	await _note_cards(false)
		# ...a Sound's song laid under the reading, over whichever bed the cards handed ([SongUnder])
	if _song_card != null:
		bed = SongUnder.new(_song_card, bed)
		# ...the storyboard, kept in the note's folder and opened from beside Play: a reading shown in a Format
	if workspace == "reading" and not note_path.is_empty() and _voiced().has("format"):
		_add_story()
	# ...and where the video goes, when the note says so
	if _attached.has("youtube"):
		_add_youtube()
		# ...what it sets down ([PropsCard]): a card only while some component stands props
	await _spread.breath()
	_panel.add_card("props", "Props", &"format", "", PropsCard.BLURB).add_child(PropsCard.new(func() -> Array: return prop_sections, things))
		# ...the timeline open, as a list ([TimelineList]): a card shown only while a timeline editor is open
	await _spread.breath()
	_panel.add_card("timeline", "Timeline", &"picture", "", TimelineList.BLURB).add_child(TimelineList.new())
	# ...and what is made for all of it, last of them: found in one place on every note, asked again as what it shows moves
	await _spread.breath()
	_pipeline.put_on(_panel)
	await _spread.breath()
	# ...the show audit last in it, once what an export plays is made ([AuditSteps])
	_audit = AuditSteps.of({"feed": episode_feed, "note": func() -> String: return note_path, "blocked": export_blocked,
		"quiet": _audit_may, "take": audit_take, "plan": show_plan})
	_audit.section.episode = episode_feed
	_pipeline.add(_audit.section)
	# ...and what the app makes by itself so Play never waits ([WarmUp]), the voice ahead first
	_pipeline.add(WarmUpRows.section())
	WarmUp.offer("voice", _stream.warming, _stream.hold_ahead)
	WarmUp.offer("show", func() -> String: return "being built" if Spectrum.being_built() else "", Callable(),
		func() -> String: return "" if Spectrum.timed() and Spectrum.scrub_length() > 0.0 else "not built yet: Play builds it")
	WarmUp.offer("model", func() -> String: return "starting" if _host != null and _host.is_starting() else "")
	_pipeline.follow_note(_doc, things)
	_pipeline.follow(Settings.changed)
	_pipeline.follow(episode_changed, PipelineCard.EVERY)
	_pipeline.follow(source_edited)
	Illustrations.follow(_pipeline.owe.bind(PipelineCard.EVERY))
	Films.follow(_pipeline.owe.bind(PipelineCard.EVERY))
	# rows only some media use (the Ink) follow the format the moment it changes
	_sync_format_rows()
	Director.format_changed.connect(_sync_format_rows)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 11)
	_status.add_theme_color_override("font_color", Color(0.55, 0.95, 0.75, 0.85))
	box.add_child(_status)


## What the workspace's row says ([member workspace]): its `label`.
func _row(field: String) -> String:
	return String(Registry.field(Components.WORKSPACES, workspace, field, ""))


## The note's cards ([method NoteCards.build]): one for each component it has - or, started without a note, each
## the workspace has ([method _components]). [param producers]: the cards of what produces the text, which stand
## above the voice that reads it; otherwise the rest, the Voice first. YouTube is this panel's own to build
## ([method _add_youtube]: a component adds rows of its own to it). Each card is handed what it may need of this
## panel in `ctx`: `workspace` (this panel), `cast` (the voices the reading plays), `reading` (a voice is
## attached, so every format of the Format is offered), `provides` (what the note's components give: a table show's
## Format offers Table's formats, [method Format.offered]), `blocks` and `reshape` (the Format card's format, and the note
## written and opened again when it picks one with rows of its own) and the bookends' tooltips in the words of
## what the show is presented on (its row's `intro_tip` / `outro_tip`, or its Format format's).
func _note_cards(producers: bool) -> void:
	var have := _voiced()
	var with := {"reading": true, "workspace": self, "clock_by": "Voice", "cast": _cast, "blocks": _blocks, "reshape": _reshape,
		"attached": have,
		"provides": Components.provided(have), "path": note_path, "folder": NoteUpload.folder_of(note_path),
		"brought": Components.brought_by(_note_words()), "show_sounds": func() -> Array: return sound_sections,
		"song_of": NoteSong.of_title, "things": things, "copies": _writer}
	var fmt: Variant = _blocks.get("format")
	var rows: Array = []
	for key: Variant in have:
		rows.append(Components.REGISTRY.get(key, {}))
	if have.has("format") and fmt is Dictionary:
		rows.append(Format.REGISTRY.get(String((fmt as Dictionary).get("use", "")), {}))
	for row: Variant in rows:
		for tip: Variant in ["intro_tip", "outro_tip"]:
			var said := String((row as Dictionary).get(tip, ""))
			if not said.is_empty():
				with[tip] = said
	var only: Array = []
	for key: Variant in _hosted():
		if (StringName(Registry.field(Components.REGISTRY, key, "family", &"")) == &"producer") == producers:
			only.append(key)
	with["only"] = only
	var built := await NoteCards.build_over(_spread, _panel, have, with)
	for key: Variant in built:
		_add_block(built[key])
		if built[key] is SoundCard:
			_song_card = built[key]
			_song_card.keep_episode(_own_episode())
			episode_changed.connect(func() -> void:
				if is_instance_valid(_song_card):
					_song_card.keep_episode.call_deferred(_own_episode()))
			# the words of each stream under the reading, for subtitles that show more than the reading's ([Subtitles] `voices`)
			var sound: SoundCard = built[key]
			document_parts["captions"] = func() -> Dictionary:
				return {"captions": sound.captions()} if is_instance_valid(sound) else {}
	var voice := _block_cards.get(VoiceCard.KEY) as VoiceCard
	if voice != null:
		voice.hear(_song_card)
	# the words each corpus said by one voice alone says in the open episode, for the voices reveal ([Subtitles] `said`)
	document_parts["said"] = func() -> Dictionary:
		var f := publish.feed()
		var alone := ChorusBank.alone_in(f.folder(), f.seed()) if f != null else []
		return {"said": alone} if not alone.is_empty() else {}


## The folder of the episode up now where its format keeps each episode's own things ([method Format.episode_own]), "" for none.
func _own_episode() -> String:
	var fb: Variant = block_now("format")
	var shown_in := String((fb as Dictionary).get("use", "")) if fb is Dictionary else ""
	if shown_in.is_empty() or not Format.makes_episodes(shown_in) or Format.episode_own(shown_in).is_empty():
		return ""
	var feed := episode_feed()
	return feed.folder() if feed != null else ""


## How the note's crowd is heard and drawn, as its Distributions card has it ([CrowdMix]'s `{level, spread, duck, tiers}`, and its
## `use` and `roll`): {} where it has none, as drawn.
func crowd_mix() -> Dictionary:
	var c: Variant = many().get("crowd")
	return c if c is Dictionary else {}


## What the note's Distributions card keeps ([member distributions]), {} with none.
func many() -> Dictionary:
	return distributions.call() if distributions.is_valid() else {}


## How many readers the crowd's voices are drawn from: every one of the first voice's model ([method VoiceReaders.all]).
func crowd_readers() -> int:
	var names := cast_names()
	var base: Dictionary = _cast.cfg_of(String(names[0])) if not names.is_empty() else {}
	return VoiceReaders.all(_cast.voice_id_of(base)).size() if not base.is_empty() else 0


## What the open episode keeps of its chorus ([method ChorusBank.said]), {} for none.
func crowd_said() -> Dictionary:
	var f := publish.feed()
	return ChorusBank.said(f.folder()) if f != null and not f.folder().is_empty() else {}


## Which of a note's component cards this workspace shows, of [constant NoteCards.KEYS]: its row's
## `hosts`. (YouTube is this panel's own to build.)
func _hosted() -> Array:
	return Registry.field(Components.WORKSPACES, workspace, "hosts", []) as Array


## The components this panel is made of: the note's, or, started without one, every one its workspace has (the
## row's `classic`).
func _components() -> Array:
	if not note_path.is_empty():
		return _attached
	return Registry.field(Components.WORKSPACES, workspace, "classic", ["copies", "voice"]) as Array


## ...and its voice, always, for the cards and the blocks they keep: a reading is the voice's workspace, and a
## table show requires one before its note carries the block. And what its components bring
## ([method Components.with_required]): a Likeness brings an Actor, whose card stands beside it from the first
## open. And what comes with them ([method Components.with_parts]): the Pictures card beside the Format.
func _voiced() -> Array:
	var have: Array = Components.with_parts(Components.with_required(_components()))
	if not have.has("voice"):
		have.append("voice")
	return have


## Put [param card] - a node with `KEY`, `capture()` and `apply(block)` - on a card of its own,
## and keep its block in the document. A card with a `noted` signal speaks on the status line.
func _add_block_card(title: String, family: StringName, card: Control) -> Control:
	var body: VBoxContainer = _panel.add_card(NoteCards.key_of(card), title, family)
	body.add_child(card)
	_add_block(card)
	return card


## The components this note has, for "+" and for what may be detached: what its blocks say, and what has been
## attached since the panel came up. Without a note, the workspace's own.
func _has() -> Array:
	var have: Array = _components().duplicate()
	if _youtube != null and not have.has("youtube"):
		have.append("youtube")
	return have


## What the note's show is, for main ([method main._attach_show]): whether it has something to be seen in (a
## Format, a table; a voice alone is heard, its words over an empty frame) and the storyboard it walks. Without a
## note, the workspace's show.
func show_plan() -> Dictionary:
	if note_path.is_empty():
		return {"picture": true}
	var plan := {"picture": not Components.holder("presentation", _attached).is_empty() or _attached.has("video"), "board": {},
		"source": ""}
	if _story != null:
		plan.merge(_story.plan(), true)
	return plan


## What the cards hold, written into the note, and the note opened again around it: a format with rows of its own
## picked on the Format card, or one left ([member FormatCard._reshape]).
func _reshape() -> void:
	_rewrite(func(held: Dictionary) -> String:
		var ghost := NoteStore.blocks_of(note_path)
		ghost.merge(held, true)
		return FrontMatter.write_block(note_path, ghost))


## The note's storyboard ([NoteStoryboard]), kept in its folder, and its states on Restore….
func _add_story() -> void:
	_story = NoteStoryboard.new()
	_story.folder = func() -> String: return NoteUpload.folder_of(note_path)
	_story.noted.connect(_note)
	add_child(_story)
	if _kept != null:
		_kept.board_history = func() -> String: return NoteUpload.folder_of(note_path).path_join(NoteStoryboard.HISTORY)
		_kept.board_restore = _story.restore


## A component picked from "+". YouTube's card is added at once (the autosave writes its block into the note).
## Anything else changes what the note is made of: its block is written and the note opened again
## ([method NoteCards.attach]).
func _attach(key: String) -> void:
	if key == "youtube" and _youtube == null:
		_add_youtube()
		_set_status("YouTube attached: tick \"Upload after export\" to send this note's exports to your channel.")
		return
	_rewrite(func(held: Dictionary) -> String: return NoteCards.attach(note_path, key, held))


## A card's ×, once asked: its blocks out of the note, and the note opened again without it.
func _detach(key: String) -> void:
	_rewrite(func(held: Dictionary) -> String: return NoteCards.detach(note_path, key, held))


## Change what the note is made of, then open it again (see [method NotePanel._rewrite]): what is waiting to be
## saved goes into the file first, [param write] makes the change, and this panel stops saving before the next
## one is built.
func _rewrite(write: Callable) -> void:
	if note_path.is_empty() or not reopen.is_valid():
		_set_status("⚠  That needs a note - this panel was opened without one.")
		return
	if not up:
		_set_status("The note is still opening.")
		return
	if not _doc.settle():
		return
	var err := String(write.call(_doc_capture()))
	if not err.is_empty():
		push_warning("ghost: could not change what %s is made of - %s" % [note_path.get_file(), err])
		_set_status("⚠  " + err)
		return
	_doc.set_process(false)
	_doc.capture = Callable()
	reopening = true
	_walk_carried = note_path if _pipeline != null and _pipeline.walking() else ""
	_remake_carried = _pipeline.still_remaking() if _pipeline != null else PackedStringArray()
	reopen.call(note_path)


## The YouTube card, last of the note's cards. One attached while the panel is up is moved above the Pipeline
## card, where a card built with the panel stands.
func _add_youtube() -> void:
	_youtube = YouTubeCard.new()
	_youtube.values = func() -> Dictionary: return publish.upload_values()
	_youtube.live_base = _live_base
	_youtube.name_from(_writer)
	_panel.add_card(YouTubeCard.KEY, "Upload", &"publish", "youtube").add_child(_youtube)
	_block_cards[YouTubeCard.KEY] = _youtube
	_youtube.noted.connect(_set_status)
	_youtube.wide_changed.connect(_follow_wide)
	_youtube.tree_exiting.connect(func() -> void: Director.played_past = 0.0)
	_offer_pipeline(_youtube)
	var card := Card.holding(_youtube)
	if card != null and _pipeline.card != null and _pipeline.card.get_parent() == card.get_parent():
		card.get_parent().move_child(card, _pipeline.card.get_index())
	publish.youtube_built(_youtube)
	_panel.follow_detach()
	if publish.note_is_episode():
		_note_upload = NoteUpload.new(self, _youtube)
		_youtube.extra.add_child(_note_upload)


## Keep [param card]'s block in the document without a card of its own (one shown inside another).
func _add_block(card: Object) -> void:
	_block_cards[NoteCards.key_of(card)] = card
	if card.has_signal("noted"):
		card.connect(&"noted", _note)
	_offer_pipeline(card)


## What [param card] makes for the note, if it makes anything (`pipeline()`), on the one list. A card attached
## while the panel is up adds its own at once.
func _offer_pipeline(card: Object) -> void:
	if not card.has_method("pipeline") or _pipeline == null:
		return
	var section: PipelineSection = card.call("pipeline")
	if section != null:
		section.episode = episode_feed
		_pipeline.add(section)


## The note's Pipeline card.
func pipeline() -> PipelineCard:
	return _pipeline


## The episode what is made from one reads ([EpisodeFeed]): the one the note's show picked, else the note itself,
## which is then its own ([NoteUpload]); null while the note has neither.
func episode_feed() -> EpisodeFeed:
	var shown := publish.feed()
	if shown != null:
		return shown
	return _note_upload.feed() if _note_upload != null else null


## The episode in [param feed] is being left or thrown away: what is being made of it stops.
func episode_left(feed: EpisodeFeed) -> void:
	if _pipeline != null:
		_pipeline.episode_left(feed, episode_feed())


func _build_header(_box: VBoxContainer) -> void:
		# pinned over the scrolling body, so "?" and "‹" never scroll away (SidePanel.pin_title_row)
	(_panel as SidePanel).pin_title_row(self)


## The script: a card here, the writing in the editor window it opens. Where the words come from (a draft, or a
## file on disk re-read at every Play) is the DocSource inside it. The card's section, blocks and mode are this
## panel's own (see [member _section], [member _mode]).
func _build_source(box: VBoxContainer) -> void:
	_writer = preload("res://src/ui/script_writer.gd").new()
	_writer.setup(_section, _doc_blocks(), _mode)
	_writer.refine_folder = func() -> String: return NoteUpload.folder_of(note_path)
	_writer.refine_parts = func() -> Array: return _attached
	_writer.refine_tools = func(t: Object) -> Object:
			return Asking.ask("tools", ["things", {"text": t, "store": things, "shown": things_shown}])
	if not note_path.is_empty():
		_writer.bind_note()
		_writer.doc.moved.connect(_on_note_moved)
		_block_cards[NoteCopies.BLOCK] = _writer.copies
		_writer.copies.briefs_changed.connect(briefs_changed.emit)
		_writer.copies.voices = func() -> PackedStringArray: return PackedStringArray(cast_names())
		_writer.copies.episode = func() -> int:
			var f := episode_feed()
			return f.seed() if f != null else 0
	_doc = _writer.doc
	_doc.capture = _doc_capture
	_doc.apply = _doc_apply
	_text = _writer.text_edit
	_text.text_changed.connect(func() -> void:
				# The cast follows the text whoever changed it: a document arriving brings a whole new set of names.
		_cast.follow_text()
		if _doc.is_quiet():
			return          # the document being shown, not the author typing
		touch()
		_on_source_edited())
	box.add_child(_writer)
	_writer.doc.default_text = _starter()
		# ...and its marks on the voice's clock: docked under the show, read-only
	var tl := Button.new()
	tl.text = "Timeline…"
	tl.toggle_mode = true
	tl.focus_mode = Control.FOCUS_NONE
	tl.tooltip_text = ("The words' marks as a timeline, under the show: each mark - a pause, a voice heard through a phone, a strike, "
		+ "a sketch - a flag where it comes in the words as the reader says them, each heading a group. Move a mark in the words.")
	tl.toggled.connect(func(on: bool) -> void:
		if on:
			if open_marks() == null:
				tl.set_pressed_no_signal(false)
		else:
			close_marks())
	box.add_child(tl)
	_marks_btn = tl
		# ...opened from beside Play, as every note's timeline is ([method Transport.offer_timeline]), below a show's own
	tl.visible = false
	tree_entered.connect(_offer_marks)
	tree_exiting.connect(func() -> void: Transport.withdraw_timeline(self))
	# (the panel builds its cards from its _ready, already in the tree: offered now)
	if is_inside_tree():
		_offer_marks()
		# ...and what is kept of the note ([NoteKept]): its cache (the picked episode's folder, else its own) and every state to
		# go back to
	var kept := NoteKept.new()
	kept.doc = _doc
	kept.things = things
	kept.cache_dir = func() -> String:
		var f := episode_feed()
		return f.folder() if f != null and not f.folder().is_empty() else NoteUpload.folder_of(note_path)
	kept.history_dir = func() -> String: return NoteUpload.folder_of(note_path).path_join("history") if not note_path.is_empty() else ""
	kept.feed = episode_feed
	kept.after = func() -> void: _stream.mark_stale()
	kept.say = _set_status
	kept.own_taken = func() -> void:
		if own_retaken.is_valid():
			own_retaken.call()
		own_put_back.emit()
	_writer.add_button(kept)
	_kept = kept


func _offer_marks() -> void:
	Transport.offer_timeline(self, 1, func() -> void:
		if _marks_dock != null and is_instance_valid(_marks_dock):
			close_marks()
		else:
			open_marks(), func() -> bool: return _marks_dock != null and is_instance_valid(_marks_dock),
		"The words' timeline: each mark - a pause, a voice heard through a phone, a strike, a sketch - where the reader comes to it.")


## The words' marks, docked ([ReadingTimeline]): each where the reader comes to it, a mark picked shown as
## written and found in the words. The dock, null for words with no marks.
func open_marks() -> TimelineDock:
	if _marks_dock != null and is_instance_valid(_marks_dock):
		return _marks_dock
	var body := walk.body(_doc.shown() if _doc != null else "")
	var tl := ReadingTimeline.of(body, ReadingCast.said_word(_cast.cfg_of(_cast.reader())))
	if tl.is_empty():
		_set_status("There are no marks in the words yet: the timeline is where each comes as the reader says them.")
		return null
	_marks_dock = TimelineDock.new()
	_marks_dock.open(tl, "The words' marks")
	_marks_dock.closed.connect(close_marks)
	_marks_dock.inspector = func(what: Dictionary, box: VBoxContainer) -> void:
		var it: Dictionary = what.get("item", {}) if what.get("item") is Dictionary else {}
		var key := String((it.get("text", "") as String)).trim_prefix("<!--").strip_edges().get_slice(":",
			0).strip_edges().get_slice(" ", 0)
		var head := Controls.words(String(it.get("text", "")))
		box.add_child(head)
		var about := Label.new()
		about.text = "%s\nAt %s as the reader says it." \
			% [ScriptMarks.blurb(key) if ScriptMarks.REGISTRY.has(key) else "", Clock.text(float(it.get("at", 0.0)))]
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		about.add_theme_font_size_override("font_size", 12)
		about.modulate = Color(1, 1, 1, 0.7)
		box.add_child(about)
		var src: Array = it.get("source", []) if it.get("source") is Array else []
		var find := Button.new()
		find.text = "Find it in the words"
		find.focus_mode = Control.FOCUS_NONE
		find.pressed.connect(func() -> void:
			var at := _text.text.find(String(it.get("text", "")), maxi(0, int(src[2]) - 64) if src.size() == 3 else 0)
			if at < 0:
				return
			var line := _text.text.substr(0, at).count("\n")
			var col := at - (_text.text.rfind("\n", at - 1) + 1) if at > 0 else 0
			_text.select(line, col, line, col + String(it.get("text", "")).length())
			_text.set_caret_line(line)
			_text.center_viewport_to_caret()
			_text.grab_focus())
		box.add_child(find)
	add_child(_marks_dock)
	if _marks_btn != null:
		_marks_btn.set_pressed_no_signal(true)
	return _marks_dock


func close_marks() -> void:
	if _marks_dock != null and is_instance_valid(_marks_dock):
		_marks_dock.queue_free()
	_marks_dock = null
	if _marks_btn != null:
		_marks_btn.set_pressed_no_signal(false)


## The note was saved into another file ([signal DocSource.moved]): this panel is that file's now, and main
## makes it the note everywhere else (or the next open would read the file it was opened from).
func _on_note_moved(from: String, to: String) -> void:
	note_path = to
	var said := String(note_moved.call(from, to)) if note_moved.is_valid() else ""
	_doc.tell("✓  This note is %s now - every change is saved there. %s" % [to.get_file(), said])


## The first draft of a panel with no draft of its own yet: the starter of a component it has (a table show's
## bundled brief - the row's `starter`), an editable unsynced draft; "" for none.
func _starter() -> String:
	for key: Variant in _components():
		var path := String((Components.REGISTRY.get(key, {}) as Dictionary).get("starter", ""))
		if not path.is_empty():
			return FileAccess.get_file_as_string(path)
	return ""


## The author changed the document by hand. Where the document is the reading ([method TextWalk.reads_source]),
## what is on the stream no longer matches it.
func _on_source_edited() -> void:
	if walk.reads_source() and _stream.has_reading():
		_stream.stale = true            # the reading no longer matches the box
	source_edited.emit()


## Show only what the format can use - the panel's own rows (the Ink); a card keeps its own. Asked
## of the Director, so a run launched with `--format` shows what that format uses.
func _sync_format_rows() -> void:
	Format.show_rows(_format_rows, Director.resolved_format())


func _set_status(msg: String) -> void:
	StatusLog.say("status", msg)
	if _status != null:
		_status.text = msg


## One finding about the script, for the line that reports the plan.
func _note(msg: String) -> void:
	_plan_note += ("  " if _plan_note.is_empty() else "; ") + msg


# --- what a component's card asks of the reading --------------------------------------------------
# A card that changes the reading ([EpisodesCard]) hands it a walk, a bed and a publish, and asks it
# these few things by name - never its own members.


## A block as it stands now, for a card that reads another component's without naming its card (a show's episodes
## reads the Direction, [method Direction.text_of]): the card's own as it is (what [method _doc_capture] would
## write) where that card is up, else the note's as it was opened, else {}.
func block_now(key: String) -> Dictionary:
	var got: Variant = _capture_block(key)
	if got is Dictionary:
		return got
	var stored: Variant = _blocks.get(key)
	return stored if stored is Dictionary else {}


## The note's Contents card: its words, and the entries listed on it.
func writer() -> ScriptWriter:
	return _writer


## The document the Contents card holds (the note, or a draft).
func doc_source() -> DocSource:
	return _doc


## The note's own number, what it draws where nothing sets one: its file's, the same each time (a draft with no file: the first).
func note_number() -> int:
	var path := _doc.doc_path() if _doc != null else ""
	return 1 if path.is_empty() else 1 + absi(hash(path)) % 99999


## The script's box: the text as it is being written.
func source_box() -> TextEdit:
	return _text


## The [Settings] section this panel keeps its own state in.
func section() -> String:
	return _section


## The mode its Contents card works in ([member _mode]): what marks its words may carry.
func script_mode() -> String:
	return _mode


## A line on the panel's status row.
func status(text: String) -> void:
	_set_status(text)


## What is on the stream no longer matches what would be read now: the next Play reads it again.
func mark_stale() -> void:
	_stream.mark_stale()
	if away.is_valid():
		away.call(&"stale", {})


## Something of the panel's changed: it is written to [Settings] once the typing stops.
func touch() -> void:
	_dirty = true
	_last_edit_ms = Time.get_ticks_msec()


## A card's [param part] handed to the playing show at once, laid over the document's block [param key] (made where it has none,
## unless [param only_present]): every card's one way to a show that plays ([method LiveDocument.publish]). Nothing where nothing
## plays.
func publish_live(key: String, part: Dictionary, only_present := false) -> void:
	if away.is_valid():
		away.call(&"live", {"key": key, "part": part, "how": &"present" if only_present else &"over"})
	elif subtitles != null and is_instance_valid(subtitles):
		LiveDocument.publish(subtitles, key, part, only_present)


## Every thing the note's cards show that an agent may set as a card does ([ThingsTools]): `[{key, name, facets: {facet: has}}]` -
## the note itself with each facet a card of it shows ([FacetCard]), and each thing a component sets down that throws light or
## makes a sound of its own ([method PropSection.lit], [method PropSection.heard]), its episode's among them.
func things_shown() -> Array:
	var out: Array = FacetCard.shown_in(_block_cards)
	var sections := prop_sections.duplicate()
	var round: PropSection = environment.call()
	if round != null:
		sections.append(round)
	for sec: Variant in sections:
		for e: Dictionary in (sec as PropSection).lit():
			out.append({"key": String(e["key"]), "name": String(e.get("name", e["key"])), "facets": {"light": e}})
		for e: Dictionary in (sec as PropSection).heard():
			out.append({"key": String(e["key"]), "name": String(e.get("name", e["key"])), "facets": {"heard": e}})
	return out


## The document's block [param key] replaced whole for the playing show ([method LiveDocument.publish_block]), with the maps of
## each thing's values a show reads by name in it laid over it ([method Things.laid]).
func publish_live_block(key: String, block: Dictionary) -> void:
	var laid: Dictionary = things.laid({key: block}).get(key, {})
	if away.is_valid():
		away.call(&"live", {"key": key, "part": laid, "how": &"whole"})
	elif subtitles != null and is_instance_valid(subtitles):
		LiveDocument.publish_block(subtitles, key, laid)


## The folder of the episode the reading on the stage is of, wherever it plays, "" for none.
func episode_shown() -> String:
	if away.is_valid():
		return String(Director.away.state.get("episode", "")) if Director.away != null else ""
	var shown: Variant = subtitles.get("document") if reading_live() and is_instance_valid(subtitles) else null
	return str(DataPath.at(shown, ["table", "dir"], ""))


## What another process's panel published ([member away]), handed to the show playing here: [param how] is `whole` (the block
## replaced), `over` (laid over it) or `present` (only where there is one).
func publish_laid(key: String, part: Dictionary, how: StringName) -> void:
	if subtitles == null or not is_instance_valid(subtitles):
		return
	if how == &"whole":
		LiveDocument.publish_block(subtitles, key, part)
	else:
		LiveDocument.publish(subtitles, key, part, how == &"present")


## The note's file was written by another process ([StageMain]): read as it is now, its cards' parts handed to the playing show,
## and words that changed read anew.
func taken_up() -> void:
	var was := _doc.held_body()
	_doc.reload()
	if _doc.held_body() != was:
		mark_stale()
		_last_edit_ms = Time.get_ticks_msec()
	freshen_document()
	follow_view()


## Each block a show reads the things' values by name in ([constant Things.MAPS]) handed to the playing show again as the
## document is made ([method book_document]): what the card that hands the block under its key hands of it, the store's maps
## over it. Once a frame, however many values changed.
func _publish_things() -> void:
	_things_due = false
	var tops := {}
	for block: String in Things.MAPS:
		tops[block.get_slice("/", 0)] = true
	for top: String in tops:
		var got: Variant = (document_parts[top] as Callable).call() if document_parts.get(top) is Callable else {}
		publish_live_block(top, (got as Dictionary).get(top, {}) if got is Dictionary else {})


## Whether a reading is on the stream now.
func reading_live() -> bool:
	return _stream.live() or (away.is_valid() and Spectrum.scrub_length() > 0.0)


## End the reading on the stream.
func stop_speaking() -> void:
	if away.is_valid():
		away.call(&"stop", {})
	_stream.stop()


## The deliveries a script of this note may say, as an agent writing it is told them ([method DeliveryBank.listed]): the bank's
## and the library's, the note's own, what the Voice card sets aside, and the speaker's own ([method DeliverySection.speaker_of]).
func delivery_told() -> String:
	return DeliveryBank.listed(_cast.delivery_tuning().merged(DeliverySection.speaker_of(_cast), true).merged(
		{"words": AlwaysWords.in_text(_text.text if _text != null else "")}))


## Every voice the cast has, by the name the script cues it with - the reader's first.
func cast_names() -> Array:
	return _cast.cast_dict().keys()


## The note's `copies:` block as its Contents card holds it ({} where it has none, or no note: [NoteCopies]).
func copies_block() -> Dictionary:
	var block: Variant = _writer.copies.capture() if _writer != null and _writer.copies != null else null
	return block if block is Dictionary else {}


## How long a word takes the reader's voice to say, seconds ([method ReadingCast.said_word]).
func reader_said_word() -> float:
	return ReadingCast.said_word(_cast.cfg_of(_cast.reader()))


## Where each voice sits, by name, in degrees round a table ([member VoiceFX.seat]).
func cast_seats() -> Dictionary:
	var out := {}
	for who: Variant in cast_names():
		out[who] = float(_cast.cfg_of(String(who)).get("seat", 0.0))
	return out


# --- what is handed: what the reading reads -------------------------------------------------------

## What this reading reads ([TextWalk]): the note's own words, unless the mode hands another (a table show hands
## the episode it produced, [EpisodeWalk]). Handed, not overridden; the methods below only ask the walk.
var walk: TextWalk = TextWalk.new()


## The words to read, fresh: what Play, a scrub and an export read. Here the document's own body - in sync mode
## the file as it is on disk right now (see [method DocSource.pull]) - with its dates filled ([method Macros.dated]): the
## voice says, and the format shows, the night it is made on.
## The note's words as its file holds them (its frontmatter apart), "" for no note: what its marks bring is read from them
## ([method Components.brought_by]).
func _note_words() -> String:
	if note_path.is_empty() or not FileAccess.file_exists(note_path):
		return ""
	return String(FrontMatter.split(FileAccess.get_file_as_string(note_path)).get("body", ""))


func _reading_body() -> String:
	return Macros.dated(walk.body(_doc.pull()))


## What the note's book is read from as it stands - its words as the box shows them, and its `title`, `book`, `subtitle` and
## `author` - with NOTHING READ ANEW, FLUSHED OR APPLIED ([method DocSource.shown]): what a card asks as it refreshes.
## [method book_document] is the show's own, and writes what waits before it reads.
func book_words() -> Dictionary:
	var src := Macros.dated(walk.body(_doc.shown())) if _doc != null else ""
	var out := {"source": src}
	for key: Variant in ["title", "book", "subtitle", "author"]:
		out[key] = _doc_field(src, key)
	return out


## What the voice reads of [param body] and the title it announces first: `{body, title}`. A tablet chapter is
## read off the screen and nothing else.
func _reading_of(body: String) -> Dictionary:
	# words said a way (`[words]{terms}`) reach every format's walk as the delivery round them that it already passes on
	return walk.spoken(Manuscript.delivered_as_marks(body), _doc_field(body, "title").strip_edges())


## The text the cast is derived from - the speaker cues in it are the tabs.
func _cast_text() -> String:
	return walk.cast_text(_text.text)


## The marks of the note's own text that say words one way wherever they come ([constant Manuscript.ALWAYS]).
func always_marks() -> PackedStringArray:
	var out := PackedStringArray()
	for m in Manuscript._rx(Manuscript.ALWAYS).search_all(_text.text if _text != null else ""):
		out.append(m.get_string())
	return out


## The text the live session is fingerprinted by (its scenes' seed, the pad's notes).
func _fingerprint_text() -> String:
	return walk.cast_text(_text.text)


## The seed the live session of this reading is drawn from ([method Director.seed_of] of what it is fingerprinted by): known
## before its stream begins, so a walk sizes its rests for the show the session draws.
func session_seed() -> int:
	return Director.seed_of(hash(_fingerprint_text()))


## Whether there is anything to read (and so to export).
func _has_reading() -> bool:
	return not _cast_text().strip_edges().is_empty()


## Whether nobody speaks in the reading as it stands ([method ReadingPlan.unspoken]). Asked every frame: worked out again only as
## its script changes.
func nobody_speaks() -> bool:
	var text := _cast_text() if _text != null else ""
	if text != _unspoken_of:
		_unspoken_of = text
		_unspoken = ReadingPlan.unspoken(text)
	return _unspoken


## Whether the reading can be said now: the voices are up and one is picked, or it needs none, for its silence is made here
## ([method VoiceHost.request]) with no voice installed.
func can_say() -> bool:
	return _host != null and ((_can_play and _host.is_up() and _cast.voice_pick.selected >= 0) or nobody_speaks())


## The passage every voice is auditioned with by Test, in every kind of note: the one shared passage
## ([constant ReadingAudition.PASSAGE]), long enough to work a voice's dials while it reads.
func _test_passage() -> String:
	return ReadingAudition.PASSAGE


# --- persistence -----------------------------------------------------------------------------------


## Debounced: a keystroke marks the draft dirty, and the write happens once the typing stops.
func _process_persist() -> void:
	if _dirty and Time.get_ticks_msec() - _last_edit_ms >= AUTOSAVE_DELAY_MS:
		_persist()


func _persist() -> void:
	_dirty = false
	Settings.write(_section, "text", _doc.draft())
	_cast.persist()
	persisted.emit()


func _load_persisted() -> void:
	_cast.load_stored()
		# Last, and once: every dial the chain reads is now in the slot, so this is where the loaded session's room is
		# applied.
	_stream.dial(_cast.slot_cfg(_cast.slot))
		# ...and now the box is filled, after the cast is loaded, because an open document overrules what was loaded
		# above: in sync mode the file is the source of truth for both the words and the voice (see
		# DocSource.bind_text). The text arriving re-derives the tabs.
	var raw := _doc.show_words(_text) if _spread.on else ""
	if raw.is_empty():
		_doc.bind_text(_text)
	else:
		var blocks := _doc.blocks_in(raw)
		for key in _doc_blocks():
			var card: Object = _block_cards.get(key)
			if key != VoiceCard.KEY and card != null and blocks.get(key) is Dictionary:
				await _spread.breath()
				card.call(&"apply", blocks[key] as Dictionary)
				_laid[key] = true
		await _spread.breath()
		_doc.take_in(raw)
		_laid.clear()
	_cast.refresh(_cast_text())


# --- the document's own settings ------------------------------------------------------------------


## The blocks this panel keeps under the document's `ghost:` key, one per card with settings, in the panel's
## order (the order a fresh document gets them in; see [DocSource]). A block is the component's, not the panel's:
## every panel reads and writes the same `voice:`, `look:` and `bookends:`, so a chapter's voices are there
## whichever panel opens it.
func _doc_blocks() -> PackedStringArray:
		# asked before the cards are built (the script's source is set up first), so read off what the note has
		# attached, never off the cards - in the order the cards stand: what produces the text, the voice, the rest
	var have := _voiced()
	# (the things first: a card applied after may hand them what its block named before they kept their own)
	var out := PackedStringArray([Things.KEY, NoteCopies.BLOCK])
	for producers: Variant in [true, false]:
		for key: Variant in _hosted():
			var producer := StringName(Registry.field(Components.REGISTRY, key, "family", &"")) == &"producer"
			if producer != producers or not have.has(key):
				continue
			for b: Variant in Components.blocks_of(key):
				if not out.has(String(b)):
					out.append(String(b))
	if not out.has("youtube"):
		out.append("youtube")
	return out


## Every block this panel keeps, for [DocSource] to store in a document's frontmatter.
func _doc_capture() -> Dictionary:
	var out := {}
	for key in _doc_blocks():
		var block: Variant = _capture_block(key)
		if block is Dictionary:
			out[key] = block
	return out


## One block as it is now, or null for one this panel does not keep: each is a card's.
func _capture_block(key: String) -> Variant:
	var card: Object = _block_cards.get(key)
	return card.call(&"capture") if card != null else null


## ...and back the other way: the blocks a document carries, each to its card. A block the
## document does not carry changes nothing.
func _doc_apply(blocks: Dictionary) -> void:
		# The other cards first, on their own: a document may carry a look and no cast yet; then the voice, whose cast
		# reads the script's speakers as the rest stand
	for key in _doc_blocks():
		var card: Object = _block_cards.get(key)
		if key != VoiceCard.KEY and card != null and blocks.get(key) is Dictionary and not _laid.has(key):
			card.call(&"apply", blocks[key] as Dictionary)
	var voice: Object = _block_cards.get(VoiceCard.KEY)
	if voice != null and blocks.get(VoiceCard.KEY) is Dictionary:
		voice.call(&"apply", blocks[VoiceCard.KEY] as Dictionary)


## The script's text, whenever the cast is read from it: the cards that follow the words follow it.
func _script_text_changed(body: String) -> void:
	for key: Variant in _block_cards:
		var card: Object = _block_cards[key]
		if card != null and card.has_method("set_script_text"):
			card.call("set_script_text", body)


## What [method export_take] hands the book format, and what main gives a live one: the chapter as the author
## wrote it, so pages can be typeset from the same words being read. The title, the book's name, its author and its byline
## (the title screen's second line, [method _byline_of]) are carried separately because in sync mode the body arrives without
## its frontmatter; `night` is the date its words were
## filled for ([method Macros.tonight]), which a take's sidecar carries to the export's render.
func book_document(body := "") -> Dictionary:
	var src := body if not body.is_empty() else _reading_body()
		# Each voice's pen, beside the text for the reason the title is: in sync mode the voices live in the frontmatter.
	var inks := {}
	var cast := _cast.cast_dict()
	for who: Variant in cast:
		var v := String((cast[who] as Dictionary).get("ink", ""))
		if not v.is_empty():
			inks[who] = v
	var d := publish.book({"source": src, "title": _doc_field(src, "title"), "book": _doc_field(src, "book"),
		"subtitle": _doc_field(src, "subtitle"), "author": _doc_field(src, "author"), "byline": _byline_of(src), "inks": inks,
		"night": Macros.written(Macros.tonight()),
			"start_words": _stream.start_words(),
		"start_index": _stream.start_index(), "start_time": _stream.start_time()}, body)
	# the head's phrases, where the show performs one ([HeadBank]): a format whose camera is the head moves by them
	var bank := head_bank()
	if not bank.is_empty():
		d["head"] = bank
	for k: Variant in document_parts:
		d.merge((document_parts[k] as Callable).call(), true)
	# each thing's light, loudness and place, where a show reads them by name ([method Things.laid])
	return things.laid(d)


## The playing take's document ([member subtitles]'s, its sidecar's book as it was when the take was made) brought to the note as
## it stands: every card's part now ([method book_document]: the format's places, makes and levels, the environment, the head's
## phrases, the table) over it, the take's own kept - its words and the night they were filled for, where it starts, and the voice
## as the microphone received it ([constant TAKE_OWN]). Without it a show stood again would stand as it did when the take was
## made.
func freshen_document() -> void:
	if subtitles == null or not is_instance_valid(subtitles) or not (subtitles.get("document") is Dictionary):
		return
	var was: Dictionary = subtitles.get("document")
	var now := book_document()
	for k: Variant in TAKE_OWN:
		if was.has(k):
			now[k] = was[k]
		else:
			now.erase(k)
	subtitles.set("document", now)


## What of a take's document is the take's own, never the note's as it stands ([method freshen_document]).
const TAKE_OWN := ["source", "night", "start_words", "start_index", "start_time", MIC_VOICE, MIC_GAIN]


## The line under the title on the title screen: the note's Byline, its macros filled from its own names ([method Macros.line]),
## else its Author. A show hands its own ([method ReadingPublish.book]).
func _byline_of(src: String) -> String:
	var names := {}
	for k in Macros.fields():
		names[k] = _doc_field(src, k)
	var line := Macros.line(_doc_field(src, "byline"), names)
	return line if not line.is_empty() else String(names["author"])


## A top-level frontmatter field (`title:`, `book:`): what the source says (the synced file,
## or the panel's own fields for an unsynced script), else [param src]'s own frontmatter.
func _doc_field(src: String, key: String) -> String:
	var v := _doc.field(key) if _doc != null else ""
	return v if not v.is_empty() else FrontMatter.field_of(src, key)


# --- what a reading asks of the host: its plan and its requests -----------------------------------


## What the plan is asked ([method ReadingPlan.make]): whose voice the reader's cue is (the cast's first), how long each voice
## rests at a bare hesitation, and the Outro's length.
func _plan_ask(body := "") -> Dictionary:
	var ask := _cast.hesitation()
	ask["reader"] = _cast.reader()
	ask["outro"] = Director.outro_hold
	# how the note says its words ([constant Manuscript.SAY]), read off its own text as well as the words read: a format's walk
	# hands on only what is said, and an episode's script (a walk that reads something else) has none of the note's
	ask["said"] = ReadingPlan.said_in(_text.text if _text != null else "").merged(ReadingPlan.said_in(body), true)
	# ...and the words it says one way wherever they come ([AlwaysWords]), told the same way
	ask["words"] = AlwaysWords.in_text(_text.text if _text != null else "").merged(AlwaysWords.in_text(body), true)
	# how the note says its deliveries: those kept, tuned, said stronger or weaker, set aside (the Voice card's list)
	ask["deliveries"] = _cast.delivery_tuning()
	return ask


## [param body] planned ([method ReadingPlan.make]) as the walk reads it (the title announced first, a tablet
## chapter off its screen, [method _reading_of]). What the plan noticed goes on the line that reports it
## ([member _plan_note]).
func _plan_of(body: String) -> Dictionary:
	_head_placed = not head_bank().is_empty()
	var plan := _plan_made(_plan_asked(body))
	_plan_note = ""
	if not String(plan["note"]).is_empty():
		_note(String(plan["note"]))
	return plan


## What a plan of [param body] is made of: the words as the walk reads them, the title announced first and what is
## asked ([method _plan_ask]). The plan is a function of these three and nothing else.
func _plan_asked(body: String) -> Array:
	var read := _reading_of(body)
	return [String(read["body"]), String(read["title"]), _plan_ask(body)]


## The plan of [param of] ([method _plan_asked]): the one kept when it was made of the same, else made here and
## kept. Each asker gets chunks of its own, so an export made while a reading plays cannot disturb it; the words
## and tokens within are shared, and nothing writes to them.
func _plan_made(of: Array) -> Dictionary:
	if _plan_for != of:
		_plan_for = of
		_plan_kept = ReadingPlan.make(of[0], of[1], of[2])
	var chunks: Array = []
	for c: Variant in _plan_kept["chunks"]:
		chunks.append((c as Dictionary).duplicate())
	return {"chunks": chunks, "note": _plan_kept["note"], "fade": _plan_kept["fade"], "sentences": _plan_kept["sentences"]}


## Have the plan of [param body] in hand before it is asked for: true while a worker is making it ([method
## _plan_landed] keeps it, and tells the reading that waits on it), false when it is kept already or short enough
## to make where it is asked ([constant PLAN_AWAY]). The worker is high priority, as the voice's are ([ReadingStream]).
func plan_ahead(body: String) -> bool:
	var of := _plan_asked(body)
	if _plan_for == of or String(of[0]).length() + String(of[1]).length() < PLAN_AWAY:
		return false
	if not _plan_task.is_empty():
		if _plan_task["of"] == of:
			return true
		# other words were asked about first: that plan is no longer wanted, and its worker is waited for when done
		_plans_left.append(int(_plan_task["task"]))
	var box := [{}]
	var work := func() -> void:
		box[0] = ReadingPlan.make(of[0], of[1], of[2])
	_plan_task = {"box": box, "of": of, "task": WorkerThreadPool.add_task(work, true, "a reading's plan")}
	return true


## Every frame: the plan a worker has finished is kept, and the reading that waits on it carries on.
func _plan_landed() -> void:
	for k in range(_plans_left.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(int(_plans_left[k])):
			WorkerThreadPool.wait_for_task_completion(int(_plans_left[k]))
			_plans_left.remove_at(k)
	if _plan_task.is_empty() or not WorkerThreadPool.is_task_completed(int(_plan_task["task"])):
		return
	WorkerThreadPool.wait_for_task_completion(int(_plan_task["task"]))
	_plan_for = _plan_task["of"]
	_plan_kept = (_plan_task["box"] as Array)[0]
	_plan_task = {}
	_stream.planned()


## Let go of the workers still planning: waited for, so none outlives the panel unclaimed.
func _plans_finish() -> void:
	if not _plan_task.is_empty():
		WorkerThreadPool.wait_for_task_completion(int(_plan_task["task"]))
	_plan_task = {}
	for t: Variant in _plans_left:
		WorkerThreadPool.wait_for_task_completion(int(t))
	_plans_left = []


## The chunks of [param body] ([method _plan_of]): what playback, the scrub and the export read.
func _build_chunks(body: String) -> Array:
	return _plan_of(body)["chunks"]


## [param body]'s passages by speaker, as the walk reads it ([method ReadingPlan.passages]).
func _split_speakers(body: String) -> Array:
	var read := _reading_of(body)
	return ReadingPlan.passages(String(read["body"]), String(read["title"]), _plan_ask(body))


## Where the reader is, sentence by sentence, in [param chunks] from [param from] on
## ([method ReadingPlan.near]), from each voice's Near dial as it is now.
func _plan_near(chunks: Array, from: int, voice := "") -> void:
	# (a show whose head is performed places the voice: no approach of the dial's own, [HeadMarks])
	var placed := _head_placed
	ReadingPlan.near(chunks, from, func(name: String) -> float: return 0.0 if placed else float(_cast.cfg_of(name)["near"]), voice)


## [method Delivery.request_args] for slot [param s], with the reader this install's voice holds - and how the host
## may look up a word eSpeak would guess at (lexicon.py): from Wiktionary, kept in its cache; never in a process
## that must not write the user's things, so a test is the same on every machine.
## The key a sentence is kept under ([TakeCache]): voice config [param s]'s voice, that voice's own record, and
## the request's [param args].
func take_key(s: Dictionary, args: Dictionary) -> String:
	var id := _cast.voice_id_of(s)
	var record := {}
	for v: Variant in _cast.voice_meta:
		if String((v as Dictionary).get("id", "")) == id:
			record = v
	return TakeCache.key_of(id, record, args)


func _request_args(s: Dictionary, ch: Dictionary) -> Dictionary:
	# (a stretch nobody speaks in asks for its length alone)
	if ch.has("still"):
		return {"still": ch["still"]}
	var a := Delivery.request_args(s, ch, _cast.speaker_of(s), _cast.blend_of(s))
	a["lexicon"] = "fetch" if Settings.keeps_made() else "off"
	# the words said before it in its paragraph ([method ReadingPlan.lead_ins]), to a voice that reads them
	if ch.has("before") and _cast.reads_before(_cast.voice_id_of(s)):
		a["before"] = ch["before"]
	# a question rises, a leaned-on word is accented (hosts/voice/inflection.py), to a voice that inflects
	if _cast.inflects(_cast.voice_id_of(s)):
		a["inflect"] = true
	# read for both ears (hosts/voice/twin.py), asked only above 0 so every take kept in one ear keeps its key, with the
	# make it is read in, so a take kept under another is made again
	# (said as an actor, a take is made once, and doubled as it is read: [method SampledTake.made_twice])
	var who := VoiceConvert.asked_as(String(s.get("actor", ""))) if String(s.get("gaps", "")) == SampledTake.ACTOR else {}
	if not who.is_empty():
		a["as"] = who
	elif float(s.get("double", 0.0)) > 0.0 and _cast.doubles(_cast.voice_id_of(s)):
		a["double"] = snappedf(float(s["double"]), 0.01)
		a["double_make"] = _cast.double_make(_cast.voice_id_of(s))
	if _cast.voice_id_of(s) == FormantVoice.ID:
		a["formant"] = (s["formant"] as Dictionary).duplicate(true)
	return a


## [method Delivery.gap_before], with the Turn dial as it stands.
func _gap_before(chunks: Array, idx: int, s: Dictionary) -> float:
	return Delivery.gap_before(chunks, idx, s, _cast.turn_scale())


# --- a take a part asks for itself ------------------------------------------------------------------


## Chunk [param chunk] said in voice settings [param s] into [param to], [param done] (`func(result)`) handed the host's reply -
## or at once, a take kept when it was said before in this voice as it is now ([TakeCache]) - with `wav` where it landed, or
## `{error}`. A take the host makes is kept, where this process may keep the author's things.
func hear_take(s: Dictionary, chunk: Dictionary, to: String, done: Callable) -> void:
	var args: Dictionary = _request_args(s, chunk)
	var key: String = take_key(s, args)
	var kept := TakeCache.find(key)
	var copy := TakeCache.copy_out(key, to) if not kept.is_empty() else ""
	if not copy.is_empty():
		var out: Dictionary = (kept["out"] as Dictionary).duplicate()
		out["wav"] = copy
		done.call(out)
		return
	if _host == null or not _host.is_up():
		done.call({"error": "the voice host is not up"})
		return
	var id := _host.request("", _cast.voice_id_of(s), to, args, null)
	_asked[id] = func(result: Dictionary) -> void:
		if not result.has("error") and Settings.keeps_made():
			TakeCache.put(key, String(result.get("wav", "")), result)
		done.call(result)


## What the takes at [param wavs] sound like as numbers ([method VoiceHost.measure]), handed to [param done] (`func(result)`,
## `measured` or `error`).
func hear_measured(wavs: Array, done: Callable) -> void:
	if _host == null or not _host.is_up():
		done.call({"error": "the voice host is not up"})
		return
	_asked[_host.measure(wavs)] = done


## Chunks [param chunks] (a plan's, [method ReadingPlan.make]) auditioned in voice [param name] as the Voice card's Test is - a
## test playing stopped first - as a delivery's Lab plays what it tunes.
func audition_chunks(chunks: Array, name: String) -> void:
	if _test_busy():
		_stop_test()
	if _host == null or not _host.is_up() or _cast.voice_meta.is_empty():
		return
	if Spectrum.transport_playing():
		Spectrum.transport_pause()
	_cast.capture_slot()
	_stream.yield_host()
	_audition.start_chunks(chunks, name)
	_show_testing(true)
	_set_status("Testing %s…" % name)


## Whether a test (the Voice card's, or a delivery's Lab's) is being made or heard.
func testing() -> bool:
	return _test_busy()


## A test playing, stopped.
func stop_testing() -> void:
	_stop_test()


# --- the audition ---------------------------------------------------------------------------------


## Test: the selected tab's voice on its own ([ReadingAudition]), or stop the one playing. One sound at a time:
## a show playing is paused where it is (a reading, a song, an episode), never stopped, so Play carries on from there.
func _on_test() -> void:
	if _test_busy():
		_stop_test()
		return
	if _host == null or not _host.is_up() or _cast.voice_meta.is_empty():
		return
	if Spectrum.transport_playing():
		Spectrum.transport_pause()
	_cast.capture_slot()
	_stream.yield_host()
	_audition.start(_test_passage(), _cast.tab_name())
	_show_testing(true)
	_set_status("Testing %s…" % _cast.tab_name())


func _test_busy() -> bool:
	return _audition.busy()


func _stop_test() -> void:
	_audition.stop()
	_show_testing(false)


## The Test button says what pressing it does now.
func _show_testing(on: bool) -> void:
	_cast.show_testing(on)
	testing_changed.emit(on)


# --- the host -------------------------------------------------------------------------------------


func _on_host_ready(backends: PackedStringArray) -> void:
	_set_status("Voice host up (%s). Loading voices…" % ", ".join(backends))
	_host.capabilities()
	_host.list_voices()


## A voice made while this note is open (an actor's own, from the Actor card): the voices asked for again, and
## the reader reads in it ([method ReadingCast.voice_made]).
func voice_made(id: String) -> void:
	_cast.voice_made(id)
	if _host != null and _host.is_up():
		_host.list_voices()


func _on_failed(stage: String, message: String) -> void:
	_set_status("%s failed: %s" % [stage, message])
	if not _asked.is_empty() and stage in ["synthesize", "measure"]:
		var waiting := _asked.values()
		_asked.clear()
		for done: Variant in waiting:
			if (done as Callable).is_valid():
				(done as Callable).call({"error": message})
		if stage == "measure" or not _stream.live():
			return
	if stage != "synthesize":
		return
	if _cast.keep != null:
		_cast.keep.failed()
	_can_play = true
	_stream.failed()


## Have the host prepare [param voice] before it is asked to read in it ([method VoiceHost.ensure]):
## the voice the list opens on and every voice picked after.
func warm_voice(voice: String) -> void:
	if not voice.is_empty() and _host != null and _host.is_up():
		_host.ensure(voice)


func _on_synthesized(id: int, result: Dictionary) -> void:
	if result.has("backends"):
		_cast.show_device(String(result.get("device", "")), String(result.get("device_why", "")))
		var caps: Dictionary = result["backends"]
		for name: Variant in caps:
			if bool((caps[name] as Dictionary).get("duration_control", false)):
				_cast.show_pace()
			if bool((caps[name] as Dictionary).get("blend", false)):
				_cast.offer_blends(String(name))
			if bool((caps[name] as Dictionary).get("before", false)):
				_cast.offer_before(String(name))
			if bool((caps[name] as Dictionary).get("inflect", false)):
				_cast.offer_inflect(String(name))
			if int((caps[name] as Dictionary).get("double", 0)) > 0:
				_cast.offer_double(String(name), int((caps[name] as Dictionary)["double"]))
		return
	if result.has("voices"):
		_cast.fill_voices(result["voices"])
		return
	if _asked.has(id):
		var done: Callable = _asked[id]
		_asked.erase(id)
		if done.is_valid():
			done.call(result)
		return
	if _cast.keep != null and _cast.keep.owns(id):
		_cast.keep.take(id, result)
		return
	if _audition.owns(id):
		_audition.take(id, result)
		return
	if _stream.owns(id):
		_stream.arrived(id, result)


# --- export ---------------------------------------------------------------------------------------


## What an export of this reading is called, without an extension; "" keeps the exporter's own name (see
## [member Exporter.name_provider]). The reading's [member publish] says; a note read as it is written is named
## after itself: its Episode, else its Title, else the file it is kept in.
func export_name() -> String:
	var named := publish.name()
	if named.is_empty() and publish.note_is_episode() and _writer != null:
		named = _writer.field_value("episode")
		if named.is_empty():
			named = _writer.title_or_name()
	var shows := String(view().get(ViewCard.USE, Versions.WRITTEN))
	return named if shows == Versions.WRITTEN or named.is_empty() else "%s (%s)" % [named, Versions.label_of(shows)]


## What an upload of the take at [param take] says (see [member Exporter.upload_provider]): the YouTube card's
## title, visibility, playlist and thumbnail over what [member publish] adds, and for a note that is its own
## episode its tags and the description written on the card; {} without a card, or with its box clear.
func upload_meta(take: String) -> Dictionary:
	if _youtube == null:
		return {}
	var base := publish.upload_base(take)
	if _note_upload != null and not base.is_empty():
		base = _note_upload.upload_of(base)
	return _youtube.meta(base, take)


## What the Upload card's video says now ([member YouTubeCard.live_base]): the shown episode's upload, as an export's would.
func _live_base() -> Dictionary:
	var base := publish.upload_base("")
	if _note_upload != null and not base.is_empty():
		base = _note_upload.upload_of(base)
	return base


## What the Upload card says of a wide version ([method YouTubeCard.wide]); {} for none.
func wide_export() -> Dictionary:
	return _youtube.wide() if _youtube != null and is_instance_valid(_youtube) else {}


## The show played to the Upload card's wide version's length where it is longer than its own, a portrait show's
## ([member Director.played_past]): the live player plays the whole of it, the portrait export the show's own length of it.
func _follow_wide() -> void:
	var w := wide_export()
	Director.played_past = float(w.get("length", 0.0)) if Director.resolved_frame() == "portrait" else 0.0


## Gate for the export button: text and a loaded voice.
func can_export_take() -> bool:
	return _has_reading() and ((not _cast.voice_meta.is_empty() and _host != null and _host.is_up()) or nobody_speaks())


## Render the whole text to one WAV, independent of whatever is playing, with what the take is of held by
## [member publish] while it renders and what goes with it written after. A note that is its own episode has what
## its upload takes made from its words meanwhile, and waits for it ([NoteUpload]).
func export_take() -> String:
	if not publish.before_take():
		return ""
	if _note_upload != null:
		_note_upload.start()
		# A take kept for these words in these voices is the export's, nothing said again
	var body := _reading_body().strip_edges()
	var kept := written_take(body)
	var path: String = _kept_copy(kept, body) if not kept.is_empty() else ""
	if path.is_empty():
		path = await _render_take()
	path = await _versions_laid(path, body)
	if _note_upload != null and not path.is_empty():
		await _note_upload.settled()
	var said := publish.after_take(path)
	if not said.is_empty():
		_set_status(said)
	return path


# What the export beside the video takes of the note's versions, as [method _versions_laid] laid them: `{name, take, srt}` each.
var _beside: Array = []


# The written take at [param path] laid under for the export - or, where the View card picks a version in another language, that
# one in its place - and each version the card has saved beside the video laid the same way, for [method beside_files]. A version
# not made yet is made now. The path the video is rendered from, "" where it could not be.
func _versions_laid(path: String, body: String) -> String:
	_beside = []
	var card := view_card()
	var feed := episode_feed()
	if path.is_empty() or card == null or feed == null or feed.folder().is_empty():
		return await _lay_under(path) if not path.is_empty() else ""
	var shows := String(view().get(ViewCard.USE, Versions.WRITTEN))
	var sig := take_sig(body)
	var out := ""
	for kind: String in Versions.KINDS:
		if kind != shows and not card.saves(kind):
			continue
		var take := path
		var of: Versions.Wanted = null
		if kind != Versions.WRITTEN:
			of = version_wanted(sig, feed.folder(), kind)
			if of.lines.is_empty():
				_set_status("No lines are written in %s yet: the View card has them." % Versions.LANGUAGES[of.language]["label"])
				if kind == shows:
					return ""
				continue
			var kept := version_take(feed.folder().path_join(Episode.TAKE), kind)
			take = _kept_copy(kept, body) if not kept.is_empty() else await render_version(of)
		take = await _lay_under(take) if not take.is_empty() else ""
		if take.is_empty():
			if kind == shows:
				return ""
			continue
		if kind == shows:
			out = take
		if of != null:
			var side: Variant = Files.json(take.get_basename() + ".json")
			var said: Array = (side as Dictionary).get("said", []) if side is Dictionary else []
			_beside.append({"name": Versions.label_of(kind), "take": take if kind != shows else "",
				"srt": Versions.srt(Versions.shown(said, of.lines))})
	return out


## What goes beside the video just saved at [param video]: each version the View card has saved as a sound file as long as the
## video and all that is heard in it ([method DubFile.make], from what the render kept apart at [param made]), and its subtitles.
## What was written, as a sentence; "" for nothing.
func beside_files(video: String, made: String, long: float) -> String:
	var wrote := PackedStringArray()
	var failed := PackedStringArray()
	var all := _beside
	_beside = []
	for v: Dictionary in all:
		var stem := "%s (%s)" % [video.get_basename(), String(v["name"])]
		if not String(v["take"]).is_empty():
			var err: String = await DubFile.make(String(v["take"]), made, long, stem + ".wav")
			if err.is_empty():
				wrote.append((stem + ".wav").get_file())
			else:
				failed.append("%s: %s" % [(stem + ".wav").get_file(), err])
		if Files.write_text(stem + ".srt", String(v["srt"])).is_empty():
			wrote.append((stem + ".srt").get_file())
		else:
			failed.append("%s could not be written" % (stem + ".srt").get_file())
	if not failed.is_empty():
		push_warning("ghost export: " + "; ".join(failed))
	return ("with " + ", ".join(wrote) if not wrote.is_empty() else "") + \
		(("; " if not wrote.is_empty() else "") + "not saved - " + "; ".join(failed) if not failed.is_empty() else "")


## Whether the export has anything to go beside its video ([method beside_files]): asked once its take is rendered.
func has_beside() -> bool:
	return _beside.any(func(v: Dictionary) -> bool: return not String(v["take"]).is_empty())


## How much louder the place is heard in a reading nobody speaks in (dB): it is all there is to hear.
const ALONE_GAIN := 14.0


## The place's gain over its level as this reading hears it ([method ReadingBed.gain_db]), brought up where no word is said.
func bed_gain() -> float:
	var chunks: Array = _plan_kept.get("chunks", [])
	return bed.gain_db() + (ALONE_GAIN if not chunks.is_empty() and (chunks[0] as Dictionary).has("still") else 0.0)


## What is laid under the reading as it stands, the voices at their Level, laid into the export's own take at [param path]
## ([method UnderTake.lay]). Its path, "" where it could not be.
func _lay_under(path: String) -> String:
	var env := bed.of(true).bed(int(HeardWave.wav_info(path).get("rate", _sr)), 0.0)
	var gain := _cast.voice_gain()
	if env == null and is_equal_approx(gain, 1.0):
		return path
	if env != null:
		env.set_level(bed.level())
		env.gain_db = bed_gain()
	_set_status("Mixing in the place's sound...")
	var box := [""]
	var thread := Thread.new()
	_take_threads.append(thread)
	var played := Director.played_length()
	thread.start(func() -> void: box[0] = UnderTake.lay(path, env, gain, played), Thread.PRIORITY_LOW)
	while thread.is_alive():
		await get_tree().process_frame
	thread.wait_to_finish()
	_take_threads.erase(thread)
	if not String(box[0]).is_empty():
		_set_status("No take for the export: %s." % box[0])
		return ""
	return path


## The take kept at [param kept], as an export's own: copied beside the takes an export renders, its sidecar's
## book and opening as they stand now ([method _render_take] writes both at render time). The copy's absolute path,
## "" when it could not be made (and then the take is rendered).
func _kept_copy(kept: String, body: String) -> String:
	var side := _export_side(kept, body)
	if side.is_empty():
		return ""
	var path := ProjectSettings.globalize_path(take_dir + "/take_%d.wav" % Time.get_ticks_msec())
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if not Files.copy(kept, path).is_empty():
		return ""
	if not Files.write_text(path.get_basename() + ".json", JSON.stringify(side)).is_empty():
		return ""
	_set_status("The take kept is the export's: nothing is said again.")
	return path


## The sidecar a copy of the take kept at [param kept] plays with as an export's own: its book and opening as they stand now, the
## voice as the microphone received it kept from the book it was rendered with, heard at the Level as it is now. {} where the
## take has none. Writes what waits into the note first ([method book_document]): asked on a press, never as a card refreshes.
func _export_side(kept: String, body: String) -> Dictionary:
	var side: Variant = JSON.parse_string(FileAccess.get_file_as_string(kept.get_basename() + ".json"))
	if not (side is Dictionary):
		return {}
	(side as Dictionary)["opening"] = Director.opening_shown()
	var was: Variant = (side as Dictionary).get("book")
	(side as Dictionary)["book"] = book_document(body)
	for k: Variant in [MIC_VOICE, MIC_GAIN]:
		if was is Dictionary and (was as Dictionary).has(k):
			(side as Dictionary)["book"][k] = (was as Dictionary)[k]
	(side as Dictionary)["take_db"] = float((side as Dictionary).get("gain_db", 0.0))
	return side


# Whether a show audit may begin by itself ([AuditSteps]): nothing plays, is made or is exported.
func _audit_may() -> bool:
	var shell := Shell.of(self)
	var exporting := shell != null and shell.exporter != null \
		and not String(shell.exporter.get(&"_state")) in ["idle", "done", "failed"]
	return not exporting and not Spectrum.transport_playing() and can_export_take() and not _pipeline.busy()


## The take a show audit plays ([AuditSteps]), as an export would play it now: `{take, side}` - the episode's take kept for the
## words as they stand and the sidecar its copy plays with ([method _export_side]) - or `{error}`. Asked on a press.
func audit_take() -> Dictionary:
	var body := _reading_body().strip_edges()
	var kept := written_take(body)
	if kept.is_empty():
		return {"error": "The episode's take is not of the words as they stand: Generate makes it again first."}
	var side := _export_side(kept, body)
	if side.is_empty():
		return {"error": "The episode's take has no sidecar to play it with."}
	return {"take": kept, "side": side}


## What a take of [param body] (the words to read, by default) is said from, as a digest: the words, every voice's settings and
## the record of the voice each is said in and the bookend - everything [method _render_take] reads, the note's own `say:` marks
## among them, and nothing that is mixed as the take is heard ([UnderTake]: what is under the voices, and every Level). Written in
## every take's sidecar (`sig`): a take kept whose `sig` is this one is the reading as it would be said now. A voice read by name
## counts as what it says (the kept voice's fields, [method ReadingCast.follow_library]), never by its name: a kept voice changed
## changes it, one renamed or made a note's own does not.
func take_sig(body := "") -> String:
		# ...the words as they stand, never pulled: a pull reads the file and lays its blocks over every card, and a row
		# asks this at every refresh (panel_fit_check)
	var b := (Macros.dated(walk.body(_doc.shown() if _doc != null else "")) if body.is_empty() else body).strip_edges()
	var cast := _cast.capture()
	cast.erase("level")
	var records := {}
	var voices: Dictionary = cast.get("voices", {}) if cast.get("voices") is Dictionary else {}
	# (where nobody speaks, no voice's record is asked: a take made before the voices were up is still the one)
	var spoken := not ReadingPlan.unspoken(b)
	for name: Variant in voices:
		(voices[name] as Dictionary).erase("kept")
		# (at its default it says nothing new of a take, so one kept is still the one; said as the actor, who they are heard as)
		if String((voices[name] as Dictionary).get("gaps", "")).is_empty():
			(voices[name] as Dictionary).erase("gaps")
			for k: Variant in SampledTake.RIGHT:
				(voices[name] as Dictionary).erase(k)
		elif String((voices[name] as Dictionary)["gaps"]) == SampledTake.ACTOR:
			(voices[name] as Dictionary)["as"] = VoiceConvert.asked_as(String((voices[name] as Dictionary).get("actor", "")))
		if not spoken:
			continue
		var id := _cast.voice_id_of(voices[name])
		for v: Variant in _cast.voice_meta:
			if String((v as Dictionary).get("id", "")) == id:
				records[id] = v
	var parts := [b, cast, records, Director.intro_hold, Director.outro_hold, "voices alone"]
	# ...and how an actor's lines are found and cut, where a voice samples one ([SampledTake])
	if voices.values().any(func(v: Variant) -> bool: return v is Dictionary and not String((v as Dictionary).get("actor", "")).is_empty()):
		parts.append(["sampled", SampledTake.MADE])
	# ...and the length it is held to, where the Intro and outro set one
	if Director.video_length > 0.0:
		parts.append(["length", Director.video_length])
	# ...and the longer one it is played past to, its words still ending as above
	if Director.played_length() > Director.video_length:
		parts.append(["played", Director.played_length()])
	# ...and the fade its sound goes out by at the end of an outro hold ([method ShowFeed.end_gain])
	if Director.outro_hold > 0.0:
		parts.append(["end fade", ShowFeed.END_FADE])
	# ...and how the note says its words where the words read do not say them (an episode's script is read with its brief's `say:`
	# marks, [method _plan_ask]): a mark added to the brief says the take again
	var told := ReadingPlan.said_in(_text.text if _text != null else "")
	var own := ReadingPlan.said_in(b)
	for w: Variant in told.keys():
		if own.has(w) and JSON.stringify(own[w]) == JSON.stringify(told[w]):
			told.erase(w)
	if not told.is_empty():
		parts.append(told)
	# ...and, the same way, the words said one way wherever they come
	var ways := AlwaysWords.in_text(_text.text if _text != null else "")
	var own_ways := AlwaysWords.in_text(b)
	for w: Variant in ways.keys():
		if own_ways.has(w):
			ways.erase(w)
	if not ways.is_empty():
		parts.append(["always", ways])
	# ...and what else the voice is told of the words by the pages they are read from ([method TextWalk.told_beyond])
	var beyond := walk.told_beyond(b)
	if not beyond.is_empty():
		parts.append(beyond)
	# ...and the head's phrases it is placed by ([HeadBank])
	var bank := HeadBank.hash_of(head_bank())
	if not bank.is_empty():
		parts.append(bank)
		# ...by the head that hears the mouth where it is (its front toward the chair), as gently as the Camera card's head camera
		# has it performed
		parts.append([VoiceFX.PLACE_SHARE, VoiceFX.EAR_HEAD, VoiceFX.EAR_BACK_DARK, VoiceFX.EAR_ALPHA_LEAST, "front: chair",
			HeadPlan.MOTION])
		if head_feel() != HeadPlan.FEEL:
			parts.append(head_feel())
	_sig_parts = parts.map(func(p: Variant) -> String: return JSON.stringify(p).sha256_text().left(10))
	return JSON.stringify(parts).sha256_text()


## The input gain of the take playing (its sidecar's `gain_db`; 0 for none, or for one made before takes had one), read once a
## take.
func take_gain() -> float:
	var path := _stream.take_path if _stream != null else ""
	if path != _gain_of:
		_gain_of = path
		_gain = 0.0
		var side: Variant = Files.json(path.get_basename() + ".json") if not path.is_empty() else null
		if side is Dictionary and ((side as Dictionary).get("gain_db") is float or (side as Dictionary).get("gain_db") is int):
			_gain = float((side as Dictionary)["gain_db"])
	return _gain

var _gain_of := "-"
var _gain := 0.0


## Why an export of this note may not be made yet ([method PipelineCard.export_blocked]): "" where nothing holds it back.
func export_blocked() -> String:
	return _pipeline.export_blocked() if _pipeline != null else ""


## The key of a take's book ([method book_document], in its sidecar) holding the voice as the microphone received it: each ear's
## level [constant VoiceFX.METER_RATE] times a second ([member VoiceFX.meter], base64), what a format's meters show of the voice.
const MIC_VOICE := "mic_voice"
## ...and the take's input gain (dB), what a format brings what it records beside the voice up by.
const MIC_GAIN := "mic_gain"
## How loud a take's voice is brought, as a recorder's input gain brings it (dBFS, [method loudness_of]), and the least and most
## gain that may take (dB). Set hot: a Level turns down what is too loud.
const VOICE_LOUDNESS := -16.0
const GAIN_LEAST := -12.0
const GAIN_MOST := 18.0

## Each part of the last [method take_sig] worked out, as a short digest - written in a take's sidecar (`sig_parts`) so a take
## found changed can say which of them did ([method sig_changes]).
var _sig_parts: Array = []

## Which parts of [param body]'s take signature differ from those a take kept at [param side_path] was made with: their names, for
## the log.
func sig_changes(body: String, side_path: String) -> PackedStringArray:
	var names := ["words", "voices", "voice records", "intro hold", "outro hold", "what it holds", "said", "head phrases",
		"ears", "head feel"]
	take_sig(body)
	var side: Variant = JSON.parse_string(FileAccess.get_file_as_string(side_path)) if FileAccess.file_exists(side_path) else null
	var was: Array = (side as Dictionary).get("sig_parts", []) if side is Dictionary \
		and (side as Dictionary).get("sig_parts") is Array else []
	var out := PackedStringArray()
	if was.is_empty():
		out.append("(a take from before its parts were kept)")
		return out
	for i in maxi(was.size(), _sig_parts.size()):
		if i >= was.size() or i >= _sig_parts.size() or String(was[i]) != String(_sig_parts[i]):
			out.append(String(names[i]) if i < names.size() else "part %d" % i)
	return out


## The take kept for [param body]: the episode's ([method EpisodeFeed.take]) where it was said from these words in the voices as
## they stand ([method take_sig]), every line in the voice it is meant for; "" for none, and then the reading is said live. Where
## the View card picks a version in another language ([Versions]) it is that one's, or the written one's until it is made.
func kept_take(body: String) -> String:
	var written := written_take(body)
	var said := version_take(written, String(view().get(ViewCard.USE, Versions.WRITTEN)))
	return said if not said.is_empty() else written


## The take kept of version [param kind] of the take kept at [param written], made from its lines as they stand; "" for none (the
## words as written among them).
func version_take(written: String, kind: String) -> String:
	if written.is_empty() or kind == Versions.WRITTEN or not Versions.KINDS.has(kind) or view_card() == null:
		return ""
	var side: Variant = Files.json(written.get_basename() + ".json")
	var path := Versions.take_of(written.get_base_dir(), kind)
	if not side is Dictionary or not FileAccess.file_exists(path):
		return ""
	var got: Variant = Files.json(path.get_basename() + ".json")
	return path if got is Dictionary and String((got as Dictionary).get("sig", "")) == \
		version_wanted(String((side as Dictionary).get("sig", "")), written.get_base_dir(), kind).sig else ""


## What version [param kind] of the episode in [param dir], whose written take is signed [param written], is made from now.
func version_wanted(written: String, dir: String, kind: String) -> Versions.Wanted:
	var of := Versions.Wanted.new()
	of.kind = kind
	of.lines = Versions.lines_in(Versions.file_of(dir, of.language))
	var chosen: Variant = view().get(ViewCard.READERS)
	of.readers = chosen if chosen is Dictionary else {}
	of.sig = Versions.sig_of(written, kind, of.language, of.lines, of.readers)
	return of


## The note's View card, null without one; and what it keeps, {} without.
func view_card() -> ViewCard:
	return _block_cards.get(ViewCard.KEY) as ViewCard


func view() -> Dictionary:
	var card := view_card()
	return card.capture() if card != null else {}


## The version the View card picks heard in the place of the one playing, from where it is: the show is the same, so nothing of it
## is begun again. With the show in another process, that one is told the note has changed.
func follow_view() -> void:
	if away.is_valid():
		away.call(&"written", {})
		return
	var now := _stream.take_path
	if now.is_empty():
		return
	var want := kept_take(_reading_body().strip_edges())
	if want.is_empty() or want == now or want.get_base_dir() != now.get_base_dir():
		return
	await Spectrum.read_ahead(want)
	if is_inside_tree() and _stream.take_path == now:
		_stream.swap(want)


## The take kept for [param body] as it is written ([method kept_take]).
func written_take(body: String) -> String:
	var feed := episode_feed()
	var path := feed.take() if feed != null else ""
	if path.is_empty() or not FileAccess.file_exists(path):
		return ""
	var side: Variant = Files.json(path.get_basename() + ".json")
	return path if side is Dictionary and String((side as Dictionary).get("sig", "")) == take_sig(body) \
		and not VoiceConvert.owed(String((side as Dictionary).get("unconverted", ""))) else ""


## Whether the reading heard now is a take kept, playing as a file ([method kept_take]).
func take_playing() -> bool:
	return not _stream.take_path.is_empty()


## The take kept has played to its end ([signal Spectrum.song_finished]): the reading is over, as a reading said
## live ends, and Play plays it again from the top.
func take_ended() -> void:
	_stream.take_done = true


## Whether the voice is being heard now, or made to be: a reading playing, or a test.
func _voice_heard() -> bool:
	return _test_busy() or (Spectrum.transport_playing() and _stream.take_path.is_empty() and _stream.live())


## The whole take, rendered as an export renders it and nothing else done (no upload notes, no publish): what a
## show's "Voice" row keeps. Every sentence said before comes from the [TakeCache]. The
## take's path, "" for none. [param stop] is the caller's to stop it by (`stop: true`): it ends after the sentence being
## said, keeping what is cached and nothing else - a take whose episode is left or thrown away. It never takes the voice from
## what is heard: while a reading plays or a test is made it asks the host for nothing, and what the reading says meanwhile it
## takes from the cache.
func render_take(stop: Dictionary = {}) -> String:
	return await _render_take(stop, true)


## The take of a version of the episode, [param of] ([Versions.Wanted]), rendered as [method render_take] renders the written one
## and as long as it, each line begun when its written line begins. Its path, "" for none.
func render_version(of: Versions.Wanted, stop: Dictionary = {}) -> String:
	return await _render_take(stop, true, of)


## What makes the open episode's versions in another language ([ViewCard]); null where nothing makes episodes.
var versions: VersionTake = null

## The lines of the last take an actor's recordings had nothing to say with, left out of it: "Speaker (Actor): \"line\"".
var unsampled := PackedStringArray()
## ...and why any meant for an actor's voice were left in their reader's ([VoiceConvert]), "" for none.
var unconverted := ""


## A coroutine, because the host answers asynchronously and the exporter awaits this. It does not reuse the
## playback queue: an export captures the entire reading and must not disturb a reading in progress.
##
## [param of] is the version said ([Versions]), null for the words as they are written: the written lines are gathered and laid
## out first, since they say when each of its own begins and which of them are an actor's recordings.
func _render_take(stop: Dictionary = {}, yields := false, of: Versions.Wanted = null) -> String:
	var body := _reading_body().strip_edges()
	if body.is_empty() or (_cast.voice_pick.selected < 0 and not ReadingPlan.unspoken(body)):
		return ""
	var frames := Engine.get_main_loop() as SceneTree
	_cast.refresh(body)
		# A plan of its own, fade and all: an export made while a reading plays must not change what that one fades by
	var plan := _plan_of(body)
	var chunks: Array = plan["chunks"]
	var fade_len := float(plan["fade"])
	if chunks.is_empty():
		return ""
	var stamp := Time.get_ticks_msec()
		# The bookend, written into the take itself: held silence at the head and tail, so the video opens and closes
		# on something. It goes in before the effects chain: VoiceFX is a filter, so given real samples the ambience
		# pad (an independent instrument on its own clock) swells through the intro and decays through the outro;
		# padding the PCM afterwards would leave both ends digital silence.
	var intro := maxf(0.0, Director.intro_hold)
	var outro := maxf(0.0, Director.outro_hold)
	_plan_near(chunks, 0)
		# Each chunk's voice: from the cache where it was said before ([TakeCache]: the same request is the same performance),
		# else asked of the host and awaited. Only this half is on this thread, and it lets a frame through every few
		# milliseconds; decoding, joining and the effects over the whole take are a worker's ([method _join_take]).
	unsampled = PackedStringArray()
	unconverted = ""
	var parts: Array = []
	var made: Array = []             # every part gathered, for what is thrown away after
	if not await _gather(chunks, parts, made, stop, yields, "%d" % stamp):
		return _take_stopped(made, stop)
	var cfgs := {}
	for who: Variant in join_speakers(chunks):
		if not cfgs.has(who):
			cfgs[who] = _cast.cfg_of(who)
	if bool(stop.get("stop", false)):
		return _take_stopped(made, stop)
	# (the take is at the rate its readers speak at, and what is at another is brought to it as they are joined)
	for i in chunks.size():
		var one: Dictionary = parts[i]
		if not one.has("sampled") and not (chunks[i] as Dictionary).has("still") and not String(one["wav"]).is_empty():
			_sr = int((one["out"] as Dictionary).get("sample_rate", _sr))
			break
	var head := int(intro * float(_sr))
	var box := {"at": 0}
	var job := {"chunks": chunks, "parts": parts, "cfgs": cfgs, "turn": _cast.turn_scale(), "head": head, "intro": intro,
		"outro": outro,
		"length": Director.video_length, "played": Director.played_length(),
		"fade": fade_len, "seed": _pad_seed(chunks), "path": take_dir + "/take_%d.wav" % stamp, "sr": _sr, "body": body,
			"bank": head_bank(), "feel": head_feel(), "placed_before": _placed_last, "stop": stop}
	if of != null:
		if not await _turned(job, of, made, stop, yields, stamp):
			return _take_stopped(made, stop)
		# ...on a thread of its own, never the pool's: minutes of work in one of the pool's few low-priority places leave what the
		# table and the reading queue there, and whatever waits on it, waiting as long
	var thread := Thread.new()
	_take_threads.append(thread)
	thread.start(func() -> void: _join_take(job, box), Thread.PRIORITY_LOW)
	while thread.is_alive():
		# (the sentences are joined quickly; the voice placed in its room is the long part, told in the take's own time)
		var placed := float(box.get("placed", -1.0))
		var kept := float(box.get("kept_from", 0.0))
		_set_status(("Placing the voice: %s of %s…%s" % [Clock.text(placed), Clock.text(float(box.get("whole", 0.0))),
			"" if kept <= 0.0 else " (the first %s kept as it was placed)" % Clock.text(kept)]) if placed >= 0.0 else
			"Joining the take: %d of %d…" % [mini(int(box["at"]) + 1, chunks.size()), chunks.size()])
		await frames.process_frame
	thread.wait_to_finish()
	_take_threads.erase(thread)
	if of == null:
		_placed_last = box.get("placing", {}) if box.has("abs_path") else _placed_last
	for part: Variant in made:
		if bool((part as Dictionary).get("temp", false)) and not String((part as Dictionary).get("wav", "")).is_empty():
			Files.remove(String(part["wav"]))
	var abs_path := String(box.get("abs_path", ""))
	if abs_path.is_empty():
		return ""
	var path := String(job["path"])
	var words: Array = box["words"]
	var phones: Array = box["phones"]
	outro = float(box["outro"])
	var spoken := float(box["spoken"])
	# Always written, words or not: the book format reads the chapter from it.
	# Word timings are in the take's seconds, the bookend included (the join started on it), so the karaoke
	# overlay, the live session and the export render all read this file without knowing a bookend exists.
	# The book rides along: a format that typesets pages needs the chapter those words came from (see BookPagesPart).
	# ...and the phones, each sound timed as the words are, for a format whose mouth says them
	# ...and the opening it was rendered with ([Openings]): a thumbnail of its title screen asks the take
	# ...and the voice as the microphone received it ([member VoiceFX.meter]), in the book: what a format's meters show
	# ...and its input gain ([constant VOICE_LOUDNESS]): in the book for a format (what it records beside the voice is
	# brought up as the voice is) and, with the Level, as the take is heard (`take_db`, [member Spectrum.take_db])
	var book := book_document(body)
	var gain := float(box.get("gain_db", 0.0))
	if not String(box.get("meter", "")).is_empty():
		book[MIC_VOICE] = String(box["meter"])
	book[MIC_GAIN] = gain
	# ...and, of a version in another language, the written take's words, which the show is timed on, with its own under `said`
	var timed_on: Array = words if of == null else (job["like"] as Dictionary)["said"]
	var sig := take_sig(body) if of == null else of.sig
	Files.write_text(path.get_basename() + ".json", JSON.stringify({
		"words": timed_on, "phones": phones, "bookend": {"in": intro, "out": outro}, "sig": sig,
			"sig_parts": _sig_parts.duplicate(),
		"opening": Director.opening_shown(), "book": book, "gain_db": gain, "take_db": gain, "cut": int(box.get("cut", 0)),
		"fade": box.get("fade", [])}.merged({"unconverted": unconverted} if not unconverted.is_empty()
			else {}).merged({"said": words} if of != null else {})))
	var cut := Episode.cut_said(int(box.get("cut", 0)))
	_set_status("Rendered %.1fs for export (%.0fs intro, %.0fs outro).%s" % [spoken, intro, outro,
		"" if cut.is_empty() else "  ⚠ " + cut])
	return abs_path


# What [param chunks] are said with, a part each on [param parts] and [param made] (one that has its `part` is that): from the
# recordings, the cache or the voice host, in the voice each is given (`cfg`) or its speaker's, files of this take's own named by
# [param stamp]. False where it was stopped.
func _gather(chunks: Array, parts: Array, made: Array, stop: Dictionary, yields: bool, stamp: String) -> bool:
	var frames := Engine.get_main_loop() as SceneTree
	var t0 := Time.get_ticks_msec()
	for i in chunks.size():
				# The same arguments the preview used, from the same builder: an export that re-derived its own would be
				# a different performance from the one auditioned.
		var who := String((chunks[i] as Dictionary).get("speaker", ""))
		if (chunks[i] as Dictionary).has("part"):
			parts.append(chunks[i]["part"])
			continue
		var in_other: Dictionary = (chunks[i] as Dictionary).get("cfg", {})
		var s := in_other if not in_other.is_empty() else _cast.cfg_of(who)
		var args := _request_args(s, chunks[i])
		var key := take_key(s, args)
		# (a speaker an actor samples says it in their own recording, cut on a worker: [SampledTake])
		if not String(s.get("actor", "")).is_empty() and not (chunks[i] as Dictionary).has("still") and in_other.is_empty():
			var box := {}
			var ch: Dictionary = chunks[i]
			var to := ProjectSettings.globalize_path(take_dir + "/export_%s_%d.wav" % [stamp, i])
			var task := WorkerThreadPool.add_task(func() -> void: box.merge(SampledTake.reply(s, ch, _sr, to)),
				false, "a sampled line")
			while not WorkerThreadPool.is_task_completed(task):
				await frames.process_frame
			WorkerThreadPool.wait_for_task_completion(task)
			# (a line they never recorded goes on to the voice's reader, where its Other lines are said)
			var said := not String(box.get("wav", "")).is_empty()
			if said or String(s.get("gaps", "")).is_empty():
				if not said:
					unsampled.append("%s (%s): \"%s\"" % [who, String(s["actor"]), SampledTake.text_of(ch)])
				parts.append({"wav": String(box.get("wav", "")), "out": box, "temp": true, "s": s, "sampled": true})
				made.append(parts[-1])
				continue
		var hit := TakeCache.find(key)
		while hit.is_empty() and yields and _voice_heard() and not bool(stop.get("stop", false)):
			await frames.process_frame
			hit = TakeCache.find(key)
		if not hit.is_empty():
			parts.append({"wav": String(hit["wav"]), "out": hit["out"], "temp": false, "s": s})
			made.append(parts[-1])
		elif bool(stop.get("stop", false)):
			return false
		else:
			_set_status("Saying the take: sentence %d of %d, each said before kept…" % [i + 1, chunks.size()])
			var id := _host.request("", _cast.voice_id_of(s), take_dir + "/export_%s_%d.wav" % [stamp, i], args, null)
			var res: Array = []
			while true:
				res = await _host.synthesized
				if int(res[0]) == id:
					break
			var out: Dictionary = res[1]
			var wav := String(out.get("wav", ""))
			unconverted = String(out.get("unconverted", unconverted))
			if not wav.is_empty() and Settings.keeps_made():
				TakeCache.put(key, wav, out)
			parts.append({"wav": wav, "out": out, "temp": true, "s": s})
			made.append(parts[-1])
		if bool(stop.get("stop", false)):
			return false
		if Time.get_ticks_msec() - t0 > 8:
			_set_status("Gathering the take: %d of %d…" % [i + 1, chunks.size()])
			await frames.process_frame
			t0 = Time.get_ticks_msec()
	return true


## A take stopped part way ([method render_take]'s `stop`): the sentences said for it alone thrown away (the cached keep), said
## so. "".
func _take_stopped(parts: Array, stop: Dictionary) -> String:
	for part: Variant in parts:
		if bool((part as Dictionary).get("temp", false)) and not String((part as Dictionary).get("wav", "")).is_empty():
			Files.remove(String(part["wav"]))
	var why := String(stop.get("why", ""))
	_set_status("Stopped saying the take: %s." % (why if not why.is_empty() else "its episode was left"))
	return ""


## The take joins under way ([method _join_take]), held here so a panel freed mid-join never frees a running thread.
static var _take_threads: Array = []

## How long a piece of a take is as it is placed in its room (seconds): a take placed again resumes at the first piece that
## differs from the one placed before.
const PLACED_BLOCK := 2.0

## The last take placed in its room ([method _join_take]): what each stretch was known by, where it ended, the chain as it came
## to it and what was placed, so the next take places again only from where it differs. This process's alone, never kept.
static var _placed_last: Dictionary = {}


## What a take's ambience is seeded by: its first words, so the same reading has the same music and a change after them keeps
## the music before it as it was.
static func _pad_seed(chunks: Array) -> int:
	for ch: Variant in chunks:
		var words: Variant = (ch as Dictionary).get("words", [])
		if words is Array and not (words as Array).is_empty():
			return hash(JSON.stringify(words))
	return 0


## [param parts] digested after [param trail] (what came before them), as hex.
static func _fingerprint(parts: Array, trail: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	if not trail.is_empty():
		ctx.update(trail.to_utf8_buffer())
	ctx.update(var_to_bytes(parts))
	return ctx.finish().hex_encode()


## Every speaker a chunk names, in order: whose settings the take's effects are dialed to.
static func join_speakers(chunks: Array) -> Array:
	var out: Array = []
	for ch: Variant in chunks:
		var who := String((ch as Dictionary).get("speaker", ""))
		if not out.has(who):
			out.append(who)
	return out


## A take's chunks joined, before its room ([method _line_up]).
class LinedUp extends RefCounted:
	var join: ReadingJoin = null       # null for nothing said
	var pcm := PackedFloat32Array()
	var outro := 0.0
	var fade_end := -1
	var spoken := 0.0
	var starts := PackedFloat32Array() # when each chunk's audio begins, and its first word (seconds; -1 for one not said)
	var firsts := PackedFloat32Array()

	func of(joined: ReadingJoin, frames: PackedFloat32Array, out: float, ends: int, said: float) -> LinedUp:
		join = joined
		pcm = frames
		outro = out
		fade_end = ends
		spoken = said
		return self


# The written take of [param job] laid out ([method _line_up]) and turned into version [param of] of it: its chunks and parts the
# version's, gathered, and those of its lines that would run late said a little faster ([method Versions.hurried]); `like` what
# its end is held to. False where it was stopped.
func _turned(job: Dictionary, of: Versions.Wanted, made: Array, stop: Dictionary, yields: bool, stamp: int) -> bool:
	var box := {"at": 0}
	var line: LinedUp = await Workers.away(func() -> LinedUp: return _line_up(job, box), "the written lines laid out", null)
	if line == null or line.join == null:
		return false
	var like := {"frames": line.pcm.size(), "fade_at": line.join.fade_at, "fade_end": line.fade_end, "outro": line.outro,
		"said": line.join.words}
	var ask := _plan_ask("")
	# (how the note says its English words is no other language's)
	ask["said"] = {}
	ask["words"] = {}
	var chunks := Versions.chunks(job["chunks"], job["parts"], {"starts": line.starts, "words": line.firsts}, of, ask,
		_cast.cfg_of)
	var parts: Array = []
	if not await _gather(chunks, parts, made, stop, yields, "%d_v" % stamp):
		return false
	var rows: Array = []
	for i in chunks.size():
		var ch: Dictionary = chunks[i]
		var out: Dictionary = (parts[i] as Dictionary).get("out", {})
		var spans: Array = out.get("tokens", []) if out.get("tokens") is Array else []
		var first := float((spans[0] as Dictionary).get("t0", 0.0)) if ch.has("cfg") and not spans.is_empty() else 0.0
		var info := HeardWave.wav_info(String((parts[i] as Dictionary).get("wav", "")))
		# (one over the last is on no line of its own)
		if ReadingJoin.overlaps(ch):
			rows.append({"on": -1.0, "rest": 0.0, "long": 0.0})
			continue
		rows.append({"on": maxf(float(ch["on"]) - first, 0.0) if ch.has("on") else -1.0, "said": ch.has("cfg"),
			"rest": Delivery.gap_before(chunks, i, (parts[i] as Dictionary)["s"], float(job["turn"])) if i > 0 else 0.0,
			"long": float(info.get("frames", 0)) / float(maxi(int(info.get("rate", 1)), 1))})
	var faster := Versions.hurried(rows, float(like["frames"]) / float(job["sr"]))
	var again: Array = []
	for i in chunks.size():
		if faster[i] > 1.005:
			var cfg: Dictionary = (chunks[i]["cfg"] as Dictionary).duplicate(true)
			cfg["pace"] = float(cfg["pace"]) * snappedf(faster[i], 0.01)
			chunks[i]["cfg"] = cfg
			again.append(i)
	if not again.is_empty():
		var said: Array = []
		if not await _gather(again.map(func(i: int) -> Dictionary: return chunks[i]), said, made, stop, yields, "%d_w" % stamp):
			return false
		for k in again.size():
			parts[int(again[k])] = said[k]
	job["chunks"] = chunks
	job["parts"] = parts
	job["like"] = like
	return true


## The first half of a take ([method _join_take]): each chunk decoded and joined ([ReadingJoin]) and its end laid, on a worker,
## from [param job] alone.
static func _line_up(job: Dictionary, box: Dictionary) -> LinedUp:
	var got_up := LinedUp.new()
	var sr := int(job["sr"])
	var chunks: Array = job["chunks"]
	var parts: Array = job["parts"]
	var head := int(job["head"])
	var outro := float(job["outro"])
	var fade_len := float(job["fade"])
	var pcm := PackedFloat32Array()
	pcm.resize(head)
	var words: Array = []
		# One join, the live reading's too ([ReadingJoin]): the seams, the hesitations, where the room changes voice and
		# distance and every word, in frames and seconds of the take, the intro included
	var join := ReadingJoin.new(sr, words, head)
	var phones: Array = []
	join.phones = phones
	join.label = "export chunk"
	got_up.starts.resize(chunks.size())
	got_up.starts.fill(-1.0)
	got_up.firsts = got_up.starts.duplicate()
	for i in chunks.size():
		box["at"] = i
		var got: Dictionary = parts[i]
		if String(got.get("wav", "")).is_empty():
			continue
		var out: Dictionary = got["out"]
		var take := Splice.decode_take(String(got["wav"]))
		SampledTake.at_rate(take, int(out.get("sample_rate", sr)), sr)
		if not got.has("sampled"):
			AutoTune.onto(take, sr, chunks[i], out.get("tokens", []), out.get("phones", []))
			SampledTake.placed(take, sr, got["s"], false)
		var part: PackedFloat32Array = take[0]
		if part.is_empty():
			continue
		var before := words.size()
		pcm.append_array(join.add(chunks, i, part, out.get("tokens", []), got["s"], float(job["turn"]), out.get("phones", []),
			take[1]))
		got_up.starts[i] = float(join.chunk_at[i]) / float(sr)
		got_up.firsts[i] = float((words[before] as Dictionary)["t0"]) if words.size() > before else got_up.starts[i]
	if join.frames <= head:
		return got_up
	var spoken := float(join.frames - head) / float(sr)
	# a version in another language ends as the take it is timed on does, to the frame
	var like: Dictionary = job.get("like", {})
	if not like.is_empty():
		var whole := int(like["frames"])
		var had := words.size()
		if join.frames > whole:
			join.end_at(whole)
			pcm.resize(whole)
		else:
			pcm.append_array(join.pad(whole - join.frames))
		box["cut"] = had - words.size()
		join.fade_at = int(like["fade_at"])
		return got_up.of(join, pcm, float(like["outro"]), int(like["fade_end"]), spoken)
		# The outro mark: the reading ends where its fade does (cut there, or filled out with silence if the text ran
		# out first); the fade is the outro, so none is added after
	# ...and a length set (the Intro and outro's): the take ends there, its Outro fading over the seconds before, unless a mark
	# fades it sooner
	var length := float(job.get("length", 0.0))
	if length > 0.0:
		var fade := minf(outro, length)
		var cap := int(maxf(length - fade, 0.0) * float(sr))
		if join.fade_at < 0 or join.fade_at + int(fade_len * float(sr)) > cap + int(fade * float(sr)):
			join.fade_at = cap
			fade_len = fade
	var fade_end := join.fade_end(fade_len)
	if fade_end >= 0:
		var said := words.size()
		join.end_at(fade_end)
		box["cut"] = said - words.size()
		pcm.resize(join.frames)
		outro = fade_len
	else:
		pcm.append_array(join.pad(int(outro * float(sr))))
	# ...and a show played past its own length ([member ShowFeed.played_past]): the words and their outro end as above, and the
	# take runs on to the longer length, the place heard on under it
	var played := int(float(job.get("played", 0.0)) * float(sr))
	if played > pcm.size():
		pcm.append_array(join.pad(played - pcm.size()))
	return got_up.of(join, pcm, outro, fade_end, spoken)


## The take made from its chunks' voices ([method _render_take] gathered them): each decoded and joined ([ReadingJoin]), faded or
## padded, run through one effects chain dialed passage by passage, the place mixed under it, and written - ON A WORKER, from
## [param job] alone (its speakers' settings read before, never the cast; static, so a panel freed meanwhile is never touched);
## [param box] says how far it is (`at`, `mixing`) and takes what it made (`abs_path`, `words`, `phones`, `spoken`, `outro`), no
## `abs_path` for nothing said.
static func _join_take(job: Dictionary, box: Dictionary) -> void:
	var line := _line_up(job, box)
	if line.join == null:
		return
	var sr := int(job["sr"])
	var cfgs: Dictionary = job["cfgs"]
	var cfg_of := func(who: String) -> Dictionary: return cfgs.get(who, cfgs.values()[0] if not cfgs.is_empty() else {})
	var pan_of := func(who: String) -> float: return Delivery.pan_of_seat(float((cfg_of.call(who) as Dictionary).get("seat", 0.0)))
	var intro := float(job["intro"])
	var join: ReadingJoin = line.join
	var pcm := line.pcm
	var words: Array = join.words
	var phones: Array = join.phones
	var outro := line.outro
	var fade_end := line.fade_end
	var spoken := line.spoken

		# the ambience belongs in the render, so the export matches the audition - a fresh chain, since the live one is
		# mid-reading and carries its own tails
	var fx := VoiceFX.new()
	fx.pad_seed = int(job["seed"])
	fx.setup(sr)
	fx.metering = true
		# Seed the key, or the intro is silent anyway: the pad picks its tonic from the voice's tracked pitch, which is 0
		# on silence, so during a leading pad of zeros `_start_tone` refuses to schedule anything and the bed would only
		# begin after the narration. Measuring the voice first and handing the chain its key up front lets the bed play
		# before the first word.
	if intro > 0.0:
		fx.prime_key(pcm)
		# One chain, re-dialed per passage, never one per voice: the effects are stateful, so a second chain would start
		# each speaker in a dead room and cut the previous tail off. The first voice's mark is at 0: it owns the intro.
	var marks := join.marks
	# where the show's head is performed, the voice is heard from where the mouth is ([HeadMarks]): on the take's own words
	var on_words: Array = (job.get("like", {}) as Dictionary).get("said", join.words)
	var head_plan := HeadMarks.plan(String(job.get("body", "")), on_words, job.get("bank", []) as Array, {},
		job.get("feel", {}) as Dictionary)
		# Stereo only when somebody leans: a take where nobody moves is the same mono file, at half the size.
	var leans := not head_plan.is_empty()
	var wet := PackedVector2Array()
	var cfg: Dictionary = cfg_of.call(marks[0].speaker)
	# Placed again only from the first stretch whose inputs differ from the take placed before ([member _placed_last]): each
	# stretch is known by what reaches the chain in it and by every stretch before, and the chain resumes from the state it was
	# in there ([method VoiceFX.held]), the samples before it kept as they were placed.
	var was: Dictionary = job.get("placed_before", {})
	var was_known: PackedStringArray = was.get("known", PackedStringArray())
	var known := PackedStringArray()
	var ends := PackedInt32Array()
	var helds: Array = []
	var sr_f := float(job["sr"])
	var block := int(PLACED_BLOCK * sr_f)
	var trail := _fingerprint([fx.held(), int(job["sr"])], "")
	var start := trail
	var same := not was.is_empty() and String(was.get("start", "")) == trail
	for k in marks.size():
		var m := marks[k]
		if m.dials:
			cfg = cfg_of.call(m.speaker)
			leans = leans or float(cfg["lean"]) > 0.0 or absf(float(cfg.get("seat", 0.0))) > 0.5
		var a := m.at
		var b := pcm.size() if k == marks.size() - 1 else marks[k + 1].at
		# the mark's stretch in blocks on a grid from its start, each a piece the chain may resume at
		var c := a
		while true:
			var d := mini(b, c + block)
			var side := PackedVector2Array()
			var spread := PackedFloat32Array()
			var place := PackedVector3Array()
			var ears := PackedVector3Array()
			if d > c:
				# ...the voices over this line, each where it sits ([ReadingJoin])
				side = join.side_between(c, d, pan_of)
				spread = join.spread_between(c, d)
				leans = leans or not side.is_empty() or not spread.is_empty()
				place = HeadMarks.lane(head_plan, c, d, int(job["sr"]))
				ears = HeadMarks.mouths(head_plan, c, d, int(job["sr"]))
			var first := c == a
			trail = _fingerprint([VoiceFX._state_of(m) if first else {}, cfg if first and m.dials else {}, side, spread, place,
				ears, pcm.slice(c, d) if d > c else PackedFloat32Array()], trail)
			var i := known.size()
			known.append(trail)
			if same and i < was_known.size() and was_known[i] == trail:
				helds.append((was["helds"] as Array)[i])
				ends.append((was["ends"] as PackedInt32Array)[i])
			else:
				if same:
					# the first piece that differs: the chain as it was when it came to it, and what was placed before it
					same = false
					fx.resume((was["helds"] as Array)[i])
					wet = (was["wet"] as PackedVector2Array).slice(0, (was["ends"] as PackedInt32Array)[i - 1] if i > 0 else 0)
					box["kept_from"] = float(c) / sr_f
				helds.append(fx.held())
				if first:
					# every mark is applied, even one with no audio before the next: a distance and a voice can change at the
					# same frame
					if m.dials:
						fx.heard = m.heard
						Delivery.apply_fx(fx, cfg)
					m.move(fx)
				if d > c:
					fx.side = side
					fx.spread = spread
					fx.place = place
					fx.ears_at = ears
					wet.append_array(fx.process_stereo(pcm.slice(c, d)))
				ends.append(wet.size())
				box["whole"] = float(pcm.size()) / sr_f
				box["placed"] = float(d) / sr_f
				if bool((job.get("stop", {}) as Dictionary).get("stop", false)):
					return
			c = d
			if c >= b:
				break
	if same:
		# every piece as it was: the take placed before, whole
		if was_known.size() == known.size():
			wet = was["wet"]
			fx.resume(was["end"])
			box["kept_from"] = float(pcm.size()) / sr_f
		else:
			fx.resume((was["helds"] as Array)[known.size()] if known.size() < (was["helds"] as Array).size() else was["end"])
			wet = (was["wet"] as PackedVector2Array).slice(0, ends[ends.size() - 1] if not ends.is_empty() else 0)
	box["placing"] = {"start": start, "known": known, "ends": ends, "helds": helds, "wet": wet, "end": fx.held()}
	# the recorder's input gain: the voice brought to [constant VOICE_LOUDNESS] as a microphone's gain would bring it (what is
	# laid under it after is not what it is set by)
	box["gain_db"] = clampf(VOICE_LOUDNESS - loudness_of(wet, int(job["sr"])), GAIN_LEAST, GAIN_MOST)
	# faded after the effects, so the room and the ambience bed go down with the voice
	if fade_end >= 0:
		var f0 := join.fade_at
		var fade_n := fade_end - f0
		box["fade"] = [float(f0) / float(sr), float(fade_n) / float(sr)]
		for i in range(f0, wet.size()):
			var u := float(i - f0) / maxf(1.0, float(fade_n))
			wet[i] *= 0.0 if u >= 1.0 else 0.5 + 0.5 * cos(PI * u)
	elif outro > 0.0:
		# ...and with no mark, everything heard goes out over the last of the outro hold, as the picture does
		var from := maxi(0, wet.size() - int(ShowFeed.END_FADE * float(sr)))
		for i in range(from, wet.size()):
			wet[i] *= ShowFeed.end_gain(float(wet.size() - i) / float(sr), outro)

	var abs_path := Splice.write_wav(String(job["path"]), wet, 2 if leans else 1, sr)
	box.merge({"abs_path": abs_path, "words": words, "phones": phones, "spoken": spoken, "outro": outro,
		"meter": Marshalls.raw_to_base64(fx.meter)}, true)


## How loud [param frames] (at [param sr]) are over all, as a meter of programme loudness reads it: the mean power of its 400 ms
## blocks, the silent ones and those far under the rest left out (an absolute gate at -70 dB, then one 10 dB under the mean) -
## dBFS. Pure; a worker's.
static func loudness_of(frames: PackedVector2Array, sr: int) -> float:
	var n := maxi(int(0.4 * float(sr)), 1)
	var blocks := PackedFloat32Array()
	var i := 0
	while i + n <= frames.size():
		var e := 0.0
		for j in range(i, i + n):
			var v := frames[j]
			e += (v.x * v.x + v.y * v.y) * 0.5
		blocks.append(e / float(n))
		i += n
	var gate := func(floor_ms: float) -> Array:
		var sum := 0.0
		var k := 0
		for b in blocks:
			if b > floor_ms:
				sum += b
				k += 1
		return [sum, k]
	var g1: Array = gate.call(db_to_linear(-70.0) ** 2)
	if int(g1[1]) == 0:
		return -70.0
	var mean := float(g1[0]) / float(g1[1])
	var g2: Array = gate.call(mean * db_to_linear(-10.0) ** 2)
	return 10.0 * log(maxf(float(g2[0]) / float(maxi(int(g2[1]), 1)), 1e-12)) / log(10.0)
