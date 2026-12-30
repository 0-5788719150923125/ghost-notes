extends RefCounted
class_name ReadingCast

## ReadingCast - the voices a reading is read in, a part of [ReadingPanel]: one per speaker the script cues ([method refresh]),
## each a whole settings page (the voice, the reader within it, the tone, the pace and pauses and hesitations, the delivery dials,
## the room, the ink) - and the rows that edit the one on screen, with the Turn and Level rows that belong to no one voice. On the
## Voice card each voice is an entry ([EntryCard]), the one open the voice on screen: its model, Test, who reads and its ink;
## everything else of its sound is in its Lab ([ReaderBrowser]), whose rows this builds and reads. Its block is the document's
## `voice:` ([method capture], [method apply]): the Voice card's.
##
## EVERY VOICE IS ONE OF THE LIBRARY'S ([VoiceLibrary], [VoiceKeep]): its row names it (`kept:`) and holds a copy of what it last
## read. A note read in takes, for each voice its words cue that names none, the library's of its speaker's name where it sounds
## the same, else a numbered one of its own ([method VoiceLibrary.adopt]); a new speaker starts as a copy of the first voice and
## takes its own once a dial of it moves; a speaker renamed reads a voice of the new name ([method rename_voice]). Read in
## ([method apply], [method load_stored]) and whenever the library changes ([method follow_library]), the row takes the kept
## voice's fields over its own, its room left as it is; with no such voice in the library it reads its copy. The voice picker
## lists the kept voices under the models. A control that edits a kept field calls [method voice_edited], so a change to a voice
## read by name reaches the library.
##
## A part of its panel: it asks the panel for the text the cast is read from, the
## reading on the stream (a voice changed, a pace changed, a dial moved) and the status line, and is asked a
## voice's settings by name ([method cfg_of]) by everything that reads one - the stream, the audition and the
## export.

## The [ReadingPanel] this is a part of: everything read through it is something this part is handed.
var panel: ReadingPanel

# Voices, plural and named. One tab per reader, and the tabs are whoever the script says is speaking - a line of
# its own hands the text after it to that name:
#
#     <!-- speaker: Emily White -->     (what a chapter file carries)
#     [speaker: Emily White]            (the same thing, typeable)
#
# The script is the cast list. There is no + and no x: the tabs are derived from the cues ([method refresh]) every
# time the text changes or a document is read. Text before the first cue is [constant Manuscript.NARRATOR]'s.
# A tab is a whole settings page: the voice, the reader, the tone, the pace, the pauses, the delivery dials and the
# room are all per-tab.
#
# A name that leaves the script keeps its voice ([member _stash]): it is hidden, not forgotten, and comes back
# exactly as it was.
#
# Only the note's own words add a voice to the note. A name cued by words that are not the note's (an episode's script, made
# before a person was renamed by hand) and kept by none of its voices is BORROWED ([member _borrowed]): its tab reads it in a
# copy of the first voice, and nothing of it is written into the note, stashed or handed to a show as one of its voices. A
# hand that changes it (any row, the voice picked, the Actor) makes it the note's under its name ([method _own_shown]); a
# rename gives it a name of its own, and with it a voice the note keeps.
#
# A voice is renamed on the card ([method rename_voice]: Rename…): every cue naming it in
# the note's words is rewritten to the new name (one undo), and its settings go with it. The reader, who has the words
# before the first cue, is renamed without a cue: it is whichever voice the block lists first. Where the words read are not
# the note's (an episode's script), the walk renames where they come from ([method TextWalk.rename_read],
# [method TextWalk.renamed_words]) or refuses.
#
# The cue must own its line (see [constant Manuscript.SPEAKER]): a mis-parsed cue silently reads the rest of the
# chapter in the wrong voice.
#
# Hesitations. `<!-- hesitation -->` anywhere in the text, mid-sentence included, is a longer rest at that point;
# `<!-- hesitation: 2.5 -->` names its own length in seconds. Each voice's Hesitation (in its Lab, under Pause) is how
# long a bare one rests when it speaks: 0 reads straight through them. The rest is spliced into the take where the host
# reports the gap after a word, so it lands between two words and never inside one (see [method Splice.chunk]).
## The voices' Level, least (off) and most (dB).
const LEVEL_LEAST := -60.0
const LEVEL_MOST := 18.0
## The rows above the tabs, which belong to no one voice: the extra rest at a handover (the silence between two voices, spliced in
## as the chunks are joined, so it takes effect at the next one) and the voices' level against what is laid under them (the
## crowd, a song, the place: [method voice_gain], applied to the voices before those are mixed in).
const CAST_ROWS := {
	"turn": {"type": "times", "label": "Turn", "min": 0.0, "max": Delivery.MAX_TURN_SCALE,
		"blurb": "EXTRA rest when the script CHANGES SPEAKER, on top of the ordinary rest between sentences. 1 is a little over half a second - enough to hear one reader stop and another begin; 0 hands over on the same beat as any other sentence, which reads as one person changing their mind rather than as two people. The whole rest is capped at four seconds however far this is pushed. It applies to every tab, because the pause belongs to the boundary and not to either voice, and it takes effect at the next handover - nothing has to be generated again."},
	"level": {"type": "level", "label": "Level", "min": LEVEL_LEAST, "max": LEVEL_MOST,
		"blurb": "How loud the voices are, in decibels, against everything laid under them and beside them - the crowd, a song, a stream, the place, the show's own sounds. 0 is as they were made; +6 about twice as loud, -6 about half, and all the way down is off: the voices gone, the rest heard as it is. A reading said live hears it within a moment; a kept take is joined again with it. Presence is distance, not loudness: this is the loudness."},
}
## The voice's own rows, in the Lab, each a key of a tab's settings (its default [constant ReadingPanel.SLOT_DEFAULTS]'s): the
## tone, the pace and the delivery dials, the pauses, the room, and how it sings. `heard` says how a change reaches the reading:
## `live` at once ([method ReadingStream.live_fx]), `again` from the next chunk (one re-plan a gesture, as a pace change takes).
## `voice` marks a dial of who speaks and how (a kept voice's, [method voice_edited]), never of the room.
const SLOT_ROWS := {
	"tone": {"type": "choice", "label": "Tone", "heard": "tone", "voice": true,
		"blurb": "The reading's overall manner: pace, pitch, how much the model varies itself, how evenly it divides the words, and whether it is whispered or muffled - all of it the VOICE, and none of it the dials below, which stay yours. The pitch shift moves the formants with it, so the reader reads as a different SIZE - which is what makes Spooky larger and lower, Excited smaller and higher. A kokoro voice takes the pace, pitch, whisper and muffle; it has no variation to set, so that part does nothing there. Regenerates the un-played chunks."},
	"pace": {"type": "times", "label": "Pace", "min": 0.4, "max": 1.6, "heard": "again", "voice": true,
		"blurb": "Speaking rate. Takes effect from the next chunk - already-generated audio keeps its pace. Shown where the voice can change its pace."},
	"dynamics": {"type": "fraction", "label": "Dynamics", "heard": "live", "voice": true,
		"blurb": "How much the READING's timing follows its own structure: a sentence at the end of a paragraph is drawn out, a short one after a long one lands harder, a question runs a little quicker. 0 reads every sentence at the same rate. At the top a closing sentence runs about a third longer than an opening one, which is deliberately more than any reader would do - if a chapter seems to be getting slower and slower as it goes, this is the dial, not Arc."},
	"effort": {"type": "fraction", "label": "Effort", "heard": "live", "voice": true,
		"blurb": "Vocal effort across a paragraph - which is not the same as volume. A louder voice has a brighter source spectrum, not just a higher level, so this moves the two together: opening a paragraph with a little more push and easing off toward the end. Level alone reads as the reader standing further away; the brightness is what makes it read as them easing off instead. 0 is off, 1 is about 6dB up at the top and 6dB down at the end; the brightness stops well short of a muffled voice however far it is turned."},
	"arc": {"type": "fraction", "label": "Arc", "heard": "live", "voice": true,
		"blurb": "Pitch shape ACROSS a paragraph, in semitones. A speaker opens a new paragraph in a higher register and settles as it goes, then resets on the next - it is what makes a paragraph land rather than just stop. 0 is off, 0.15 is half a semitone top to bottom, 0.4 is one and a half, and 1 is four. The whole travel is usable now: the shift holds the reader's own formants, so the register moves without the speaker changing SIZE, and the ceiling is set by what a speaker would actually do rather than by the DSP."},
	"double": {"type": "fraction", "label": "Double", "heard": "live", "voice": true,
		"blurb": "The voice read twice, once for each ear, from one voice to two: 0 is one take in both ears, a little is that voice made a hair wider, and the top is two different performances of the same reader, double-tracked - each a little apart in color, heard mostly in its own ear, on one clock: what is heard between the ears in time is where the voice is placed (a Lean, a Seat, the head), never the Double. The dial is exponential: fine at the bottom, wide at the top. A phone's single speaker hears the two averaged. Anything above 0 makes each sentence twice. On the voices that can (Kokoro's)."},
	"pause": {"type": "times", "label": "Commas", "min": 0.0, "max": Delivery.MAX_PAUSE_SCALE, "heard": "again", "voice": true,
		"section": "Pause",
		"blurb": "How long to rest at a comma, a semicolon or a colon. It scales the WHOLE rest, the model's own included, so the rest keeps its share of the reading at every setting. 1 is the natural rest; 0 runs straight through; 10 is five times natural, and 25, the most, about nine and a half. A quicker Tone rests proportionally less at the same setting, so a fast reading wants a higher number here than a slow one. Takes effect from the next chunk; already-generated audio keeps its pauses."},
	"pause_sentence": {"type": "times", "label": "Sentences", "min": 0.0, "max": Delivery.MAX_PAUSE_SCALE, "heard": "again",
		"voice": true,
		"blurb": "How long to rest at the end of a sentence - a full stop, a question or an exclamation. It scales the WHOLE rest, the model's own included, so the rest keeps its share of the reading at every setting. 1 is the natural rest; 0 runs straight through; 10 is five times natural, and 25, the most, about nine and a half. Takes effect from the next chunk; already-generated audio keeps its pauses."},
	"pause_paragraph": {"type": "times", "label": "Paragraphs", "min": 0.0, "max": Delivery.MAX_PAUSE_SCALE, "heard": "again",
		"voice": true,
		"blurb": "How long to rest at the end of a paragraph, where the text leaves a blank line. It scales the WHOLE rest, the model's own included, so the rest keeps its share of the reading at every setting. 1 is the natural rest; 0 runs straight through; 10 is five times natural, and 25, the most, about nine and a half. Takes effect from the next chunk; already-generated audio keeps its pauses."},
	"hesitate": {"type": "seconds", "label": "Hesitations", "max": Delivery.MAX_HESITATE, "heard": "again",
		"voice": true,
		"blurb": "How long this voice rests at a bare <!-- hesitation --> in the script, in seconds, on top of whatever pause the text already has there: 0 reads straight through them. A marker that names its own length - <!-- hesitation: 2.5 --> - keeps it whatever this says, and a delivery may draw it longer or shorter. Takes effect from the next chunk; nothing already made is regenerated, because the rest is spliced in rather than asked of the voice."},
	"echo": {"type": "fraction", "label": "Echo", "heard": "live", "section": "Space",
		"blurb": "The room the voice is in. Low settings are a small close room - the repeat is short enough to fuse with the voice rather than be heard as a separate sound. It opens out into a distinct slapback with a long tail as you raise it, so this changes the SIZE of the space, not just how loud it is."},
	"room": {"type": "fraction", "label": "Room", "heard": "live",
		"blurb": "The size of the space around the reader. Where Echo is a repeat you can hear arrive, this is the diffuse tail behind it - no countable events, just the room answering. Low is a small studio whose tail is gone before the next word; the top is a hall that rings for seconds. Resonance sets its color, exactly as it does in Masking: dark and swallowed at 0, bright and ringing at 1. It is baked into the exported take, so what you hear here is what renders."},
	"resonance": {"type": "fraction", "label": "Resonance", "heard": "live",
		"blurb": "Sympathetic tones tuned to the reader's own pitch, ringing when the voice rings and dying when it stops - the room answering, rather than a chord played over the top. It follows the speaking register, so it moves with the voice instead of fighting it."},
	"presence": {"type": "fraction", "label": "Presence", "heard": "live",
		"blurb": "How close the reader is. 1 is right here; lower moves them away, dulling the high end first the way air does and only then dropping the level. Distance is a filter before it is a volume, which is why this is not a master gain."},
	"lean": {"type": "fraction", "label": "Lean", "heard": "live",
		"blurb": "The reader leaning toward one side of a microphone in the middle and back, the way an ASMR recording moves between your ears. Only the voice moves; the room and the bed stay put. 0 is still. Low settings rest at center and lean now and then, holding a side for a while; higher, the rests and holds get shorter and the reader crosses straight to the other side more often, until at 1 it is a slow, constant sway. The voice's highs go further over than its body does, as a head shades them, and the far ear always keeps at least 30% of the body. It is in the exported take as well."},
	"near": {"type": "fraction", "label": "Near", "heard": "live",
		"blurb": "The reader coming in close to the microphone, or backing off, a sentence at a time. Closer, the voice gains warmth and the room falls away; backed off, the reverse. Often the reader drops their voice to come in, softer and quieter, so closer is not always louder. 0 is still. Low settings make occasional, subtle moves; higher settings move farther and more often, with shorter rests, until at 1 the reader is always moving in or out. With Lean up too, an approach often goes toward one side, and a lean reaches furthest up close. The softer voice is chosen when a sentence is made, so a move takes effect from the sentences not yet made."},
	"seat": {"type": "angle", "label": "Seat", "heard": "live",
		"blurb": "Where this voice sits, in degrees round the table: 0 at the far side, 90 at its right, -90 at its left, 180 at your elbow. It says which ear the voice is heard in, and, in a game played at a table, where its dice come from. The room stays where it is."},
	"ambience": {"type": "fraction", "label": "Ambience", "heard": "live",
		"blurb": "A sustained ambient bed underneath, in the reader's own key - long tones that keep sounding through the pauses, rather than reverb of the voice. It ducks under speech and swells in the gaps, and it is what plays alone through the Intro hold. Any setting plays the bed at full level; the dial is SEVERITY - how often a low bass swell answers the reader's pitch moving. Low is the bed alone; higher, the bass comes more often."},
	"vibrato": {"type": "fraction", "label": "Vibrato", "heard": "live", "voice": true, "section": "Singing",
		"blurb": "How far a held note's pitch sways, in semitones, once it has held a while - when this voice sings a song's part."},
	"vibrato_rate": {"type": "hertz", "label": "Rate", "heard": "live", "voice": true,
		"blurb": "How fast the vibrato sways, in sways a second."},
	"drift": {"type": "number", "label": "Drift", "heard": "live", "voice": true,
		"blurb": "The slow wander under every sung note, in semitones: a person, never a machine, holding a pitch."},
}
## The ink, on the card: which pen this voice writes in where the format writes by hand (the Notebook). Not a sound, so changing
## it restarts nothing; it reaches the page at the next Play.
const INK_ROWS := {
	"ink": {"type": "choice", "label": "Ink", "default": "black",
		"blurb": "The pen this voice writes in, in the Notebook: a color per speaker tells the voices apart on the page without naming them. Black unless set. Saved on the voice as `ink:` - a hex color written there works too."},
}
## The actor, on the card: whose own recordings say this voice's lines ([SampledTake]), an actor of the Dex's banks.
const ACTOR_ROWS := {
	"actor": {"type": "choice", "label": "Actor", "default": "", "heard": "tone",
		"blurb": "Someone whose own recordings say this voice's lines: each line of the script is found among what they said, a few words out of a longer sentence too, so write their lines from their bank (the Dex, Voices). Echo, Room, Resonance and Double are heard on them as on any voice. None for the voice itself. Saved on the voice as `actor:`."},
	"gaps": {"type": "choice", "label": "Other lines", "default": "", "heard": "tone", "options": [SampledTake.LEFT,
		SampledTake.READER, SampledTake.ACTOR], "labels": SampledTake.GAPS,
		"blurb": "A line the Actor never recorded: the nearest they did, or silence; said by this voice's own reader; or said by that reader and given the Actor's voice, from a few clean seconds of their recordings. Said either way, only a line in their very words plays a recording. Saved on the voice as `gaps:`."},
	"recorded_right": {"type": "number", "label": "Recorded, right ear", "min": 0.0, "max": 100.0, "step": 1.0, "suffix": "%",
		"default": SampledTake.RIGHT["recorded_right"], "heard": "tone",
		"blurb": "How much of the Actor's own recordings the right ear hears, the left having the rest: 0 is the left ear alone, 50 the middle, 100 the right alone. The room round them stays in the middle. Saved on the voice as `recorded_right:`."},
	"gaps_right": {"type": "number", "label": "Others, right ear", "min": 0.0, "max": 100.0, "step": 1.0, "suffix": "%",
		"default": SampledTake.RIGHT["gaps_right"], "heard": "tone",
		"blurb": "The same of the Other lines, those made for the Actor: 30 and 70 lean the two apart, a side each. Saved on the voice as `gaps_right:`."},
}
var voice_pick: OptionButton
var _test: Button
## The rows above the tabs ([constant CAST_ROWS]) of a new cast.
const CAST_DEFAULTS := {"turn": 1.0, "level": 0.0}
## The Hesitate rows a voice block kept for every voice before each voice had its own, as a new cast held them: a block that
## says otherwise gives its voices that rest ([method apply]).
const WAS_HESITATE := {"hesitate": 1.5, "hesitate_on": true}
## The rows above the tabs, as the voice block keeps them.
var _cast := CAST_DEFAULTS.duplicate()
var _cast_form: SchemaForm
## The tab on screen's rows, by section of the Lab ([constant SLOT_ROWS]), and its ink on the card ([constant INK_ROWS]).
var _slot_forms: Array = []
var voice_meta: Array = []
var _want_voice := ""          # remembered selection, applied once voices load
var _made_voice := ""          # a voice made while the note is open, the reader's once the list has it
var _sing_id := -1             # the Lab's sung phrase being made
var _sing_player: AudioStreamPlayer
## The reader on screen, by its number in its voice (`speaker:`): picked in the Lab.
var _speaker := 0
var _speaker_top := 100000       # the voice's last reader, once the host has listed it
var _many := false               # whether the voice on screen holds more than one reader
var _speaker_about: Label        # who reads (VoiceReaders), or the blend
var _lab: ReaderBrowser          # the Voice row's Lab… (ReaderBrowser)
## A blend of readers ([VoiceBlend]): the tab on screen's, "" for its one reader alone. Ticked in the Lab on a
## voice whose readers blend; another voice ends it.
var _blend := ""
var _blending := {}              # the backends whose readers blend, as the host said ([method offer_blends])
var _leading := {}               # the backends that read a sentence's words before ([method offer_before])
var _inflecting := {}            # the backends that inflect words from the text ([method offer_inflect])
var _doubling := {}              # backend -> the make it reads a take for both ears in ([method offer_double])
## Ghost Notes' own voice as the tab on screen has it ([FormantVoice], the row's `formant:`): bred in the Lab's
## fishing game, read where the tab's voice is the formant one.
var _formant := {}
var _lines_told := {}         # voice -> which of the reading's lines its actor recorded ([method tell_lines])
var _sampling: ActorSampling  # a recording added to an actor's bank from the card
var _telling := 0             # which asking of them is the latest
var _tabs: VBoxContainer      # an entry ([EntryCard]) per speaker the script names
var _shown: EntryList
var _editor: VBoxContainer    # the rows that edit a voice, in the open entry ([method _seat_editor])
var _parked: VBoxContainer    # ...and where they wait, out of sight
var _opened := false          # whether the voice on screen stands open
var _closed := false          # whether it was closed by hand: a cast of one stands open until it is
var _cast_head: Label
var _rename: Button
var _names := PackedStringArray()  # the tabs, in order of first appearance in the script
var _slots: Array = []         # [SLOT_DEFAULTS-shaped Dictionary], one per tab, beside _names
var _stash := {}               # name -> settings, for voices the script no longer cues
var _order := PackedStringArray()  # every voice's name in the order the document lists them - the first is the reader's
var _borrowed := {}            # name -> true, for a name cued by words not the note's that no voice of the note's keeps
var slot := 0                 # which tab the controls are currently showing
var _picked := ""              # the tab a person last opened: shown again whenever its name is in the tabs
var _cast_timer: Timer         # re-derives the tabs once typing pauses
var _syncing := false          # writing controls from a slot must not re-plan
var _repace_timer: Timer       # one re-plan per slider gesture, not one per pixel

## The kept voice the tab on screen reads by name (its row's `kept:`), "" for a voice of its own.
var _kept_name := ""
## The library's voices the picker lists, in order, under the models and a heading.
var _pick_kept: Array = []
## The library's voices written as dials rest, and the samples ([VoiceKeep]).
var keep: VoiceKeep
## GPU on the Voice row: every voice made on the graphics card ([method VoiceHost.set_gpu]), a setting of the machine's, not the
## note's.
var _gpu: Button
const GPU_TIP := ("Make the voices on the graphics card (NVIDIA, CUDA) in place of the processor: Kokoro about ten times faster, the "
	+ "same voice. The first time, its environment is installed (about 1.5 GB) while the voice goes on reading on the processor. "
	+ "A setting of this machine's, for every note. Switching stops what is playing.")
## The deliveries the note says its own way (the Voice card's list, [DeliverySection]), by name: `{off, strength, always, tuned,
## added, about}` - set aside, said stronger or weaker, said as its Lab's version used (kept in its folder, [method
## delivery_folder]), put on the list by hand (a script that never says it keeps it), said without a mark by the voice `always`
## names ([constant EVERY_VOICE] all of them), and what a name of the note's own is. Kept in the voice block's `deliveries`.
var deliveries := {}
## A delivery's `always` where every voice says it unmarked.
const EVERY_VOICE := "*"


func _init(owner: ReadingPanel) -> void:
	panel = owner


# --- the Voice card's rows ------------------------------------------------------------------------


func build_cast(box: VBoxContainer) -> void:
	_cast_form = SchemaForm.bound(CAST_ROWS, func(k: String) -> Variant: return _cast[k], func(k: String, v: Variant) -> void:
		_cast[k] = v
		panel.touch())
	box.add_child(_cast_form)

		# An entry a name the script cues, derived rather than managed (see the note on the speaker cues above), opened to the
		# rows that edit its voice.
	_cast_head = Label.new()
	_cast_head.add_theme_font_size_override("font_size", 12)
	_cast_head.mouse_filter = Control.MOUSE_FILTER_STOP
	_cast_head.tooltip_text = ("The voices are the speakers the script names - a line of its "
		+ "own reading <!-- speaker: Emily --> hands the text after it to Emily - and the "
		+ "list follows the script as it changes. Open one to edit its voice; "
		+ "Test hears it on its own. A name that drops out of the script keeps its settings "
		+ "for when it comes back. Play still reads the whole script.")
	var head := Controls.row(6)
	_cast_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_cast_head)
	_gpu = Button.new()
	_gpu.toggle_mode = true
	_gpu.focus_mode = Control.FOCUS_NONE
	_gpu.button_pressed = VoiceHost.gpu()
	Card.toggle_look(_gpu, &"voice", "GPU")
	_gpu.tooltip_text = GPU_TIP
	_gpu.toggled.connect(_gpu_toggled)
	head.add_child(_gpu)
	box.add_child(head)
	_tabs = Controls.column(4)
	box.add_child(_tabs)
	_shown = EntryList.new(_tabs)
	_parked = Controls.column(0)
	_parked.visible = false
	box.add_child(_parked)
	_cast_timer = Timer.new()
	_cast_timer.one_shot = true
	_cast_timer.wait_time = 0.4
	_cast_timer.timeout.connect(func() -> void: refresh(panel._cast_text()))
	panel.add_child(_cast_timer)


## The voice: the model, Test and Lab… on the card, with who reads under them and the ink; the tone, the pace and
## pauses, the delivery dials and the room in the Lab ([ReaderBrowser]). Every one of them belongs to the tab that
## is showing.
func build_voice(box: VBoxContainer) -> void:
	_editor = Controls.column(6)
	_parked.add_child(_editor)
	var vrow := Controls.row(8)
	_editor.add_child(vrow)
	var vl := Controls.label("Voice", 12)
	vl.custom_minimum_size = Vector2(72, 0)
	vrow.add_child(vl)
	voice_pick = OptionButton.new()
	voice_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Sized by the row, not by its longest voice: a picker as wide as "libritts high (downloads)" pushes the whole
		# panel out (see HeldWidth)
	voice_pick.fit_to_longest_item = false
	voice_pick.clip_text = true
	voice_pick.tooltip_text = "Which voice model reads: a Piper model, kokoro, or formant - Ghost Notes' own synthesizer, no model at all, its voice bred in Lab…'s fishing game; Morse keys the words instead of saying them. A model that holds more than one reader (libritts, kokoro) picks who reads in Lab…. Under Your voices, every voice a note has, by name: the one picked is read by name, so a change to it is heard in every note that reads it, and a different voice is a different name (Rename… the speaker). Each model has its own license - it appears under the panel when you pick one. Changing this regenerates whatever has not been played yet."
	voice_pick.item_selected.connect(func(i: int) -> void:
		if _syncing:
			return
		var j := i - voice_meta.size() - 1
		if j >= 0 and j < _pick_kept.size():
			_kept_picked(String(_pick_kept[j]))
		else:
			_voice_picked())
	vrow.add_child(voice_pick)
	# Play and stop are the transport's, along the bottom of the stage (Space plays and pauses).

		# Audition one voice, without the chapter: reads a fixed passage (ReadingAudition.PASSAGE) in the voice on the
		# selected tab, with no stage, subtitles or Director.
	_test = Button.new()
	_test.text = "Test"
	_test.tooltip_text = ("Hear the selected tab's voice on its own: a short fixed passage, "
		+ "read with every setting on this tab and played without any visuals. The same "
		+ "words every time, so two voices - or two settings of one - can be compared by "
		+ "ear. Press again to stop. Starting a test ends a reading in progress.")
	_test.disabled = true
	_test.pressed.connect(press_test)
	vrow.add_child(_test)
	var lab := Button.new()
	lab.text = "Lab…"
	lab.focus_mode = Control.FOCUS_NONE
	lab.tooltip_text = ("The selected tab's voice, worked on in one place with Test at its top: its Tone, Pace, Pause, "
		+ "delivery dials and room, and on a voice of many readers who reads - each with their gender and a description "
		+ "(libritts: how they sound, from LibriTTS-P; kokoro: accent and Kokoro's own grade), filtered and searched. On "
		+ "kokoro, tick two or more to blend them into a new voice, and shape it across each paragraph (each reader's "
		+ "share, breath, push, noise). On formant, the fishing game that breeds its voices: every voice cast or held "
		+ "is this tab's. Every change reaches the reading as it is made.")
	lab.pressed.connect(_open_lab)
	vrow.add_child(lab)
	keep = VoiceKeep.new(self)

	_speaker_about = Label.new()
	_speaker_about.add_theme_font_size_override("font_size", 11)
	_speaker_about.modulate = Color(1, 1, 1, 0.75)
	_speaker_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speaker_about.visible = false
	_speaker_about.mouse_filter = Control.MOUSE_FILTER_STOP
	_speaker_about.tooltip_text = "Who reads, on a voice of more than one reader: perceived gender and a description - for libritts how the voice sounds (LibriTTS-P, LINE Corporation, CC BY 4.0), for kokoro its accent and Kokoro's own grade of its training data - or the blend made in Lab…; on formant, the seed the tab reads in and the traits it leans on."
	_editor.add_child(_speaker_about)

		# The rest of the voice is the Lab's: built once, hung on the card and never on a row that moves between entries, which
		# would close its window.
	_lab = ReaderBrowser.new(self)
	var sound := _lab.build(box)
	sound.add_child(ReaderBrowser._heading("Delivery"))
	_build_sound(sound)
	_build_ink_row(_editor)
	_build_actor_row(_editor)
	_rename = Button.new()
	_rename.text = "Rename…"
	_rename.focus_mode = Control.FOCUS_NONE
	_rename.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_rename.add_theme_font_size_override("font_size", 12)
	_rename.pressed.connect(func() -> void: ask_rename(slot))
	_editor.add_child(_rename)


## The voice's own rows, in the Lab's column [param box] ([constant SLOT_ROWS]): a form a section, each under its heading (Sing
## beside Singing's), the pace and Double hidden until the voice can take them ([method show_pace], [method _show_double]).
func _build_sound(box: VBoxContainer) -> void:
	var rows := {}
	for k: Variant in SLOT_ROWS:
		var row: Dictionary = (SLOT_ROWS[k] as Dictionary).merged({"default": ReadingPanel.SLOT_DEFAULTS[k]})
		if row.has("section"):
			_slot_form(box, rows)
			rows = {}
			box.add_child(_section_head(String(row["section"])))
		if k == "tone":
			row.merge({"options": Delivery.TONE_PRESETS.keys(), "default": Delivery.TONE_PRESETS.keys()[0]}, true)
		if VoiceLibrary.SINGING.has(k):
			row["range"] = VoiceLibrary.SINGING[k]
		rows[k] = row
	_slot_form(box, rows)
	for k: Variant in ["pace", "double"]:
		_show_slot_row(k, false)
		# Shown where the script can carry the mark, by its Contents card's mode (never its settings section: a table's is
		# "cards", which offers nothing): a panel whose palette has no hesitation mark keeps the value on the voice and
		# shows no row.
	_show_slot_row("hesitate", ScriptMarks.for_mode(panel.script_mode()).has("hesitation"))
		# Debounced: each change throws away work in flight.
	_repace_timer = Timer.new()
	_repace_timer.wait_time = 0.3
	_repace_timer.one_shot = true
	_repace_timer.timeout.connect(func() -> void:
		capture_slot()
		panel._stream.repace()
		panel._persist())
	panel.add_child(_repace_timer)


## A section's heading in the Lab: Singing's with Sing beside it, a short phrase sung in the voice as a composed Sound casting it
## would - its Tone a change of size, the notes held.
func _section_head(title: String) -> Control:
	if title != "Singing":
		return ReaderBrowser._heading(title)
	var head := HBoxContainer.new()
	var l := ReaderBrowser._heading(title)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	var sing := Controls.button("Sing",
		"This voice sings a short phrase as a composed Sound casting it would: its Tone moves its size and leaves the notes where they are, with the vibrato and drift below. A Kokoro voice sings; the others cannot.",
		sing_test)
	head.add_child(sing)
	return head


## A form of the tab on screen's rows [param rows] on [param box].
func _slot_form(box: Container, rows: Dictionary) -> SchemaForm:
	var form := SchemaForm.bound(rows, _slot_read, _slot_write)
	box.add_child(form)
	_slot_forms.append(form)
	return form


## Row [param k] of the tab on screen shown ([param on]) or hidden, in whichever form has it.
func _show_slot_row(k: String, on: bool) -> void:
	for f: Variant in _slot_forms:
		if (f as SchemaForm).rows.has(k):
			(f as SchemaForm).show_row(k, on)


## A row of the tab on screen as its settings hold it: the tone by its name, the ink a name of [constant HandLayout.INKS]
## ("black" for none) or the hex it is written as.
func _slot_read(k: String) -> Variant:
	var v: Variant = slot_cfg(slot)[k]
	if k == "tone":
		return Delivery.TONE_PRESETS.keys()[clampi(int(v), 0, Delivery.TONE_PRESETS.size() - 1)]
	if k == "ink":
		var named := String(v).strip_edges().to_lower()
		return "black" if named.is_empty() else (named if HandLayout.INKS.has(named) else String(v))
	return v


## ...and moved by a hand: kept on the tab, and the reading told as the row's `heard` says (the ink restarts nothing).
func _slot_write(k: String, v: Variant) -> void:
	if slot < 0 or slot >= _slots.size():
		return
	capture_slot()
	_own_shown()
	var row: Dictionary = SLOT_ROWS.get(k, ACTOR_ROWS.get(k, {}))
	if k == "tone":
		_slots[slot][k] = maxi(0, Delivery.TONE_PRESETS.keys().find(v))
	elif k == "ink":
		_slots[slot][k] = "" if String(v) == "black" else String(v)
	else:
		_slots[slot][k] = v
	if k in VoiceLibrary.SPEAKERS:
		_show_actor_rows(slot_cfg(slot))
	if bool(row.get("voice", k == "ink")):
		voice_edited()
	match String(row.get("heard", "")):
		"again":
			_repace_timer.start()
		"live":
			panel._stream.live_fx()
			panel.touch()
		"tone":
			if panel._stream.has_reading():
				panel._stream.repace()
			panel.touch()


## The voice on screen sings a short phrase - a climb and a held note - near where it sits, as a composed Sound casting
## it would ([method Delivery.sung_params], [method Delivery.sung_style]); heard as soon as it is made.
func sing_test() -> void:
	capture_slot()
	var cfg := slot_cfg(slot)
	if not Singers.sings(cfg):
		panel.status("Only a Kokoro voice or the formant voice sings.")
		return
	var host: VoiceHost = panel._host
	if host == null or not host.is_up():
		panel.status("The voice is still starting - Sing again in a moment.")
		return
	if not host.synthesized.is_connected(_on_sung):
		host.synthesized.connect(_on_sung)
	var low := 52 if Delivery.sings_low(cfg, _speaker_names()) else 60
	if String(cfg["voice"]) == FormantVoice.ID:
		low = Singers.formant_center(cfg.get("formant", {}) if cfg.get("formant") is Dictionary else {}) - 5
	var words: Array = []
	var at := 0.0
	var steps := [0, 2, 4, 5, 7, 9, 7]
	var said := ["Hold", "this", "note", "and", "let", "it", "ring"]
	for i in said.size():
		var held := 2.4 if i == said.size() - 1 else 0.42
		words.append({"text": said[i], "notes": [{"t": at, "len": held, "midi": low + int(steps[i])}]})
		at += held + 0.04
	if _sing_id >= 0:
		host.cancel([_sing_id])
	panel._stream.yield_host()
	_sing_id = host.sing(words, String(cfg["voice"]), ProjectSettings.globalize_path("user://lab_sung.wav"),
		Delivery.sung_params(cfg), Delivery.sung_style(cfg))
	panel.status("Singing…")


func _on_sung(id: int, msg: Dictionary) -> void:
	if id != _sing_id:
		return
	_sing_id = -1
	var path := String(msg.get("wav", ""))
	if not bool(msg.get("ok", true)) or not FileAccess.file_exists(path):
		panel.status("The voice could not sing: %s" % String(msg.get("error", "")))
		return
	if _sing_player == null:
		_sing_player = Mixer.player(&"alone", panel)
	_sing_player.stream = AudioStreamWAV.load_from_file(path)
	_sing_player.play()
	panel.status("")


## Kokoro's readers by speaker number, as the host listed them.
func _speaker_names() -> Array:
	return VoiceReaders.all("kokoro").map(func(r: Dictionary) -> String: return String(r.get("reader", "")))


func _build_ink_row(box: VBoxContainer) -> void:
	var labels := {}
	for k: Variant in HandLayout.INKS:
		labels[k] = String(k).capitalize()
	var ink := _slot_form(box, {"ink": (INK_ROWS["ink"] as Dictionary).merged({"options": HandLayout.INKS.keys(),
		"labels": labels})})
		# Only where the format inks a voice's words (the Notebook's `ink`); a Letter is written in its pens' inks.
	(panel._format_rows.get_or_add("ink", []) as Array).append(ink)


func _build_actor_row(box: VBoxContainer) -> void:
	var names: Array = [""]
	var labels := {"": "None"}
	for n: Variant in SampleBank.shelf.names():
		names.append(String(n))
		labels[String(n)] = String(n)
	_slot_form(box, {"actor": (ACTOR_ROWS["actor"] as Dictionary).merged({"options": names, "labels": labels}),
		"gaps": ACTOR_ROWS["gaps"], "recorded_right": ACTOR_ROWS["recorded_right"], "gaps_right": ACTOR_ROWS["gaps_right"]})
	_sampling = ActorSampling.new()
	_sampling.whose = func() -> String:
		var has := String(slot_cfg(slot)["actor"])
		return has if not has.is_empty() else tab_name()
	_sampling.sampled.connect(_on_sampled)
	box.add_child(_sampling)


## A recording is in [param actor]'s bank: the Actor lists them, and voice [param of] of the script, whose recording it was added
## for, is said by them.
func _on_sampled(actor: String, of: String) -> void:
	for f: SchemaForm in _slot_forms:
		if f.rows.has("actor"):
			var row := f.rows["actor"] as Dictionary
			if not (row["options"] as Array).has(actor):
				(row["options"] as Array).append(actor)
				(row["labels"] as Dictionary)[actor] = actor
			f.refresh()
	var i := _names.find(of)
	if i < 0 or String(slot_cfg(i)["actor"]) == actor:
		panel._stream.mark_stale()
		return
	if i == slot:
		_slot_write("actor", actor)
		_apply_slot(slot)
	else:
		_slots[i]["actor"] = actor
		panel._stream.mark_stale()
		panel.touch()


## The script is being typed: the tabs follow it once the typing pauses.
func follow_text() -> void:
	if _cast_timer != null:
		_cast_timer.start()


## The Test button says what pressing it does now: stop the audition ([param on]), or start one.
func show_testing(on: bool) -> void:
	if _test != null:
		_test.text = "Test ■" if on else "Test"
	if _lab != null:
		_lab.show_testing(on)


## Test, the Voice card's and the Lab's: a press while a test plays always stops it, whatever was
## changed meanwhile, and only the next press starts one, in what is picked then.
func press_test() -> void:
	if _lab != null:
		_lab.hush()
	panel._on_test()


## A backend that can change its pace was found: the Pace row is shown.
func show_pace() -> void:
	_show_slot_row("pace", true)


# --- where the voices are made ----------------------------------------------------------------------


## GPU pressed or let go: what plays stopped (the host is started again, and what it was making is dropped), and the voices moved.
func _gpu_toggled(on: bool) -> void:
	if _syncing:
		return
	panel.stop_testing()
	panel.stop_speaking()
	VoiceHost.set_gpu(on)
	panel._set_status("Moving the voices to the %s…" % ("graphics card" if on else "processor"))


## Where the host says the voices are made ([param device] "gpu" or "cpu"), and why not on the card where it was asked for and
## could not be ([param why]): said on GPU's tooltip and the status line.
func show_device(device: String, why: String) -> void:
	if _gpu == null:
		return
	var on := device == "gpu"
	_gpu.tooltip_text = GPU_TIP + ("\n\nNow: on the graphics card." if on else ("\n\nNow: on the processor."
		+ ((" The card was asked for and not used: " + why) if not why.is_empty() else "")))
	if not why.is_empty():
		panel._set_status("The voices are made on the processor: %s" % why)


# --- the deliveries the note says its own way -------------------------------------------------------


## The folder delivery [param name]'s Lab keeps its versions and its designer's conversation in, beside the note.
func delivery_folder(name: String) -> String:
	return TextRefine.folder_for(NoteUpload.folder_of(panel.note_path), "delivery-" + name.replace(" ", "-").validate_filename())


## What the note says of its deliveries, as a plan reads it ([method DeliveryBank.defs_for]): those kept in the library, then the
## note's own versions over them, their strengths, those set aside, what each name of its own is, and those said unmarked
## (`always`, `{voice: [name]}`, "" every voice).
func delivery_tuning() -> Dictionary:
	var tuned: Dictionary = DeliveryLibrary.tuned().duplicate(true)
	var strength := {}
	var off: Array = []
	var always := {}
	var about: Dictionary = DeliveryLibrary.about()
	for name: Variant in deliveries:
		var e: Dictionary = deliveries[name] if deliveries[name] is Dictionary else {}
		if bool(e.get("tuned", false)):
			var spec := DeliveryLibrary.versions.now(delivery_folder(String(name)))
			if not spec.is_empty():
				tuned[String(name)] = spec
		if e.has("strength") and not is_equal_approx(float(e["strength"]), 1.0):
			strength[String(name)] = float(e["strength"])
		if bool(e.get("off", false)):
			off.append(String(name))
		elif not String(e.get("always", "")).is_empty():
			var who := String(e["always"]).replace(EVERY_VOICE, "")
			if not always.has(who):
				always[who] = []
			(always[who] as Array).append(String(name))
		if not DeliveryBank.is_named(String(name)):
			about[String(name)] = String(e.get("about", ""))
			if not tuned.has(String(name)):
				tuned[String(name)] = {}    # named, nothing shaped yet: it moves nothing, and is no unknown word
	return {"tuned": tuned, "strength": strength, "off": off, "about": about, "always": always}


## The deliveries changed (a tick, a strength, a version, one added or taken off): kept in the block, and the reading planned
## again.
func deliveries_changed() -> void:
	panel.touch()
	panel.mark_stale()


# --- the voice block, and what is kept between sessions -------------------------------------------


## The whole cast: every voice, keyed by the name the script cues it with, including names the text no longer
## uses (so rewriting a scene does not lose a character's voice), the reader's first ([method reader]). The
## controls are captured first, since they, not [member _slots], are the truth for the tab on screen. Which voice
## is on screen is not the document's.
func capture() -> Dictionary:
	capture_slot()
	var out := {"turn": float(_cast["turn"]), "voices": cast_dict()}
	if absf(float(_cast["level"])) > 0.001:
		out["level"] = float(_cast["level"])
	if not deliveries.is_empty():
		out["deliveries"] = deliveries.duplicate(true)
	return out


## What the voice block holds where it says nothing ([Defaults]): the rows above the tabs [method capture] always writes, as a
## new cast holds them, and every voice's [constant ReadingPanel.SLOT_DEFAULTS].
static func note_defaults() -> Dictionary:
	var out := CAST_DEFAULTS.duplicate()
	out.erase("level")
	out["voices"] = {Defaults.EACH: ReadingPanel.SLOT_DEFAULTS}
	return out


## The voice block, to the cast. A block with no cast changes nothing: `_merge` gives every row every key, so a
## voice written by an older build arrives with defaults, but a block with no `voices` is a document never given
## a voice, and blanking the panel's cast for it would be wrong. A list of voices is the numbered tabs this
## replaced, read the way the settings are.
func apply(cfg: Dictionary) -> void:
	if keep != null:
		keep.settle()
	deliveries = (cfg.get("deliveries", {}) as Dictionary).duplicate(true) if cfg.get("deliveries") is Dictionary else {}
	var rows: Variant = cfg.get("voices", {})
	var cast: Dictionary = _merge_cast(rows as Dictionary) if rows is Dictionary \
		else _cast_from_rows(rows if rows is Array else [], panel._cast_text())
	if cast.is_empty():
		return
	_hesitate_each(cast, rows if rows is Dictionary else {}, cfg)
	for k: Variant in cast:
		cast[k] = _resolved(cast[k] as Dictionary)
		# The reader is the first voice listed, whatever its name. A voice named for the reader's cue
		# ([constant Manuscript.NARRATOR]) listed after it can never be spoken, so it goes.
	var first := String(cast.keys()[0])
	if first != Manuscript.NARRATOR:
		cast.erase(Manuscript.NARRATOR)
	_stash = cast
	_order = PackedStringArray(cast.keys())
	_borrowed = {}
	_names = PackedStringArray()
	_slots = []
	_take_cast(cfg.get("turn", _cast["turn"]), cfg.get("level", 0.0))
	refresh(panel._cast_text())
	_adopt_all()
		# The room, once, exactly as [method _load_persisted] does it: the chain is stateful and a tab switch alone does
		# not re-dial it.
	panel._stream.dial(slot_cfg(slot))
		# Whatever is on the stream was cut against the previous cast.
	panel._stream.mark_stale()
	panel.touch()


## The cast's own state, written to [Settings] beside the draft: every voice, the Turn and Level rows, and which voice is on
## screen.
func persist() -> void:
		# The controls are the truth for the tab on screen; capture before writing, or the tab being edited saves
		# what it held when last switched away from.
	capture_slot()
	Settings.write(panel.section(), "cast", cast_dict())
	Settings.write(panel.section(), "turn", float(_cast["turn"]))
	Settings.write(panel.section(), "level", float(_cast["level"]))
		# A new key, not "tab" (an int index): Settings' no-op guard compares the stored value with the new one, and
		# an int against a String is a script error.
	Settings.write(panel.section(), "tab_name", tab_name())


## ...and read back: the rows, the cast (from an older build's numbered tabs, or its single voice,
## when that is what is stored) and the tabs from the stored draft - before a document is bound.
##
## A panel opened on a note starts from nothing instead: one reader in the default voice and the rows at their
## defaults, until the note's own block brings its cast ([method apply]). A Voice just attached has no cast in its block,
## and reads in that one voice, never in the cast of whatever note was read last; voices kept for every note are picked
## from the Dex. What is stored here is the memory of a panel opened on no note (the command line, a test).
func load_stored() -> void:
	if not panel.note_path.is_empty():
		_take_cast(1.0, _cast["level"])
		_stash = {Manuscript.NARRATOR: _merge({})}
		_order = PackedStringArray(_stash.keys())
		_borrowed = {}
		_names = PackedStringArray()
		_slots = []
		refresh("", "")
		return
	_take_cast(Settings.read(panel.section(), "turn", 1.0), Settings.read(panel.section(), "level", 0.0))
	var cast: Variant = Settings.read(panel.section(), "cast", {})
	if cast is Dictionary and not (cast as Dictionary).is_empty():
		_stash = _merge_cast(cast as Dictionary)
	else:
				# Migration from the numbered tabs: tab N was cued `<!-- speaker: N -->`, and tab 1 also read everything
				# before the first cue, so it becomes both "1" and the narrator.
		var rows: Variant = Settings.read(panel.section(), "slots", [])
		_stash = _cast_from_rows(rows if rows is Array else [],
			str(Settings.read(panel.section(), "text", "")))
		if _stash.is_empty():
			# ...and from the single-voice file before that, read exactly once.
			_stash[Manuscript.NARRATOR] = _merge({
				"voice": str(Settings.read(panel.section(), "voice", "")),
				"speaker": int(Settings.read(panel.section(), "speaker", 0)),
				"tone": int(Settings.read(panel.section(), "tone", 0)),
				"pace": float(Settings.read(panel.section(), "pace", 1.0)),
				"pause": float(Settings.read(panel.section(), "pause", 1.0)),
			})
	for k: Variant in _stash:
		_stash[k] = _resolved(_stash[k] as Dictionary)
	_order = PackedStringArray(_stash.keys())
	_borrowed = {}
	var tab: Variant = Settings.read(panel.section(), "tab_name", "")
	_names = PackedStringArray()
	_slots = []
	# From the stored draft first, so the tabs exist before the box is bound below.
	refresh(str(Settings.read(panel.section(), "text", "")), str(tab) if tab is String else "")


## The rows above the tabs ([constant CAST_ROWS]) as a block or the stored panel has them, each held to its range, and shown.
func _take_cast(turn: Variant, level: Variant) -> void:
	_cast = {"turn": clampf(float(turn), 0.0, Delivery.MAX_TURN_SCALE), "level": clampf(float(level), LEVEL_LEAST, LEVEL_MOST)}
	if _cast_form != null:
		_cast_form.refresh()


## The voices of [param cast] that keep no Hesitation of their own in the block's [param rows] given the rest its old rows said
## for every voice ([param cfg]'s `hesitate` and `hesitate_on`), where they said other than a new cast held ([constant
## WAS_HESITATE]): off, none; else its length. Written on each voice from then on, the old rows gone.
static func _hesitate_each(cast: Dictionary, rows: Dictionary, cfg: Dictionary) -> void:
	var on := bool(cfg.get("hesitate_on", WAS_HESITATE["hesitate_on"]))
	var secs := float(cfg.get("hesitate", WAS_HESITATE["hesitate"])) if cfg.get("hesitate") is float \
		or cfg.get("hesitate") is int else float(WAS_HESITATE["hesitate"])
	if on and is_equal_approx(secs, float(WAS_HESITATE["hesitate"])):
		return
	for k: Variant in cast:
		if not (rows.get(k) is Dictionary and (rows[k] as Dictionary).has("hesitate")):
			(cast[k] as Dictionary)["hesitate"] = clampf(secs, 0.0, Delivery.MAX_HESITATE) if on else 0.0


# --- the cast: voices, plural and named -----------------------------------------------------------


## Every voice the panel knows, shown or not: name -> settings, in the order the document lists
## them (a new one last) - so the reader stays first ([method reader]).
func cast_dict() -> Dictionary:
	var out := {}
	for k in _order:
		var i := _names.find(k)
		if i >= 0:
			out[k] = slot_cfg(i)
		elif _stash.has(k):
			out[k] = _merge(_stash[k] as Dictionary)
	for k: Variant in _stash:
		if not out.has(k):
			out[k] = _merge(_stash[k] as Dictionary)
	for i in _names.size():
		if not out.has(_names[i]) and not _borrowed.has(_names[i]):
			out[_names[i]] = slot_cfg(i)
	return out


## The names cued by words not the note's that no voice of the note's keeps, in the order the tabs show them.
func borrowed() -> PackedStringArray:
	var out := PackedStringArray()
	for n in _names:
		if _borrowed.has(n):
			out.append(n)
	return out


## The reader's voice: the first one the document lists, whatever it is called. Those words, and a cue naming
## [constant Manuscript.NARRATOR] (as a table show hands a line back to its reader), are the reader's; a cast with
## no voice yet starts with one of that name.
func reader() -> String:
	return _order[0] if not _order.is_empty() else Manuscript.NARRATOR


## The voice a script's [param name] is: the reader's for [constant Manuscript.NARRATOR], else its own.
func _who(name: String) -> String:
	return reader() if name == Manuscript.NARRATOR else name


func _merge_cast(d: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in d:
		if d[k] is Dictionary and not str(k).strip_edges().is_empty():
			out[str(k).strip_edges()] = _merge(d[k] as Dictionary)
	return out


## The numbered tabs this replaced, as names: row i was cued `<!-- speaker: i+1 -->`, and the first row read
## everything before the first cue, so it becomes the NARRATOR, and also "1" only when the script cues `1`.
func _cast_from_rows(rows: Array, body := "") -> Dictionary:
	var cued := Manuscript.speakers(body)
	var out := {}
	for i in rows.size():
		if not (rows[i] is Dictionary):
			continue
		if i == 0:
			out[Manuscript.NARRATOR] = _merge(rows[i] as Dictionary)
			if cued.has("1"):
				out["1"] = _merge(rows[i] as Dictionary)
		else:
			out[str(i + 1)] = _merge(rows[i] as Dictionary)
	return out


## The tabs follow the script. Re-derive them from [param body]: every name it cues, in order of first appearance, each with its
## own settings (kept if it had a tab, restored if stashed, otherwise a copy of the first voice, sampling the actor of its name
## where the Dex has one). Names that left the script go to [member _stash]. The tab on screen stays on the same name when it
## survives, since its index means nothing once names come and go. A new name in words not the note's is borrowed, never the
## note's ([member _borrowed]).
##
## Cheap and idempotent (it runs on every pause in typing) and it touches nothing when the cast is unchanged, so a
## reading in progress is only marked stale by a real change.
func refresh(body: String, want := "") -> void:
	# The cards that follow the text (the book's pictures) follow it on the same beat.
	panel._script_text_changed(body)
	if not _slot_forms.is_empty():
		capture_slot()
		if keep != null:
			keep.settle()
	var names := PackedStringArray()
	for n in Manuscript.speakers(body):
		if not names.has(_who(n)):
			names.append(_who(n))
		# Nothing written yet is not a cast of one: a show's new episode, not yet made, hands an empty script. Until
		# there are words, the tabs are every voice the note keeps; words with no cue are the reader's.
	if body.strip_edges().is_empty() and not _order.is_empty():
		names = _order.duplicate()
	if names.is_empty():
		names = PackedStringArray([reader()])
	var own := panel.walk == null or panel.walk.reads_source()
	for n in names:
		if not _order.has(n):
			if own:
				_order.append(n)
			else:
				_borrowed[n] = true
	var showing := want if not want.is_empty() else _picked if names.has(_picked) else tab_name()
	if names == _names and not _slots.is_empty():
		if names.has(showing) and names.find(showing) != slot:
			_select_tab(names.find(showing))
		return
	var old := {}
	for i in _names.size():
		old[_names[i]] = _slots[i]
	for k: Variant in old:
		if not _borrowed.has(k):
			_stash[k] = old[k]
	var seed_row: Dictionary = ReadingPanel.SLOT_DEFAULTS.duplicate(true)
	if not _slots.is_empty():
		seed_row = slot_cfg(0)
	elif not _stash.is_empty():
		seed_row = _merge(_stash[_stash.keys()[0]] as Dictionary)
		# a new speaker starts as a copy of the first voice, never reading a kept one by name: a dial moved for them would
		# move every note's
	seed_row.erase("kept")
	var slots: Array = []
	for n in names:
		if _stash.has(n):
			slots.append(_merge(_stash[n] as Dictionary))
			_stash.erase(n)
		else:
			# ...and one cued by an actor's name says their own recordings ([SampledTake])
			var row := seed_row.duplicate()
			var bank := SampleBank.shelf.find(n, false)
			row["actor"] = String(bank["name"]) if not bank.is_empty() else ""
			row["gaps"] = ""
			slots.append(row)
	var changed := _names.size() > 0 and names != _names
	_names = names
	_slots = slots
	slot = maxi(0, _names.find(showing))
	_rebuild_tabs()
	_apply_slot(slot)
	var lent := borrowed()
	if not lent.is_empty():
		panel.status(("%s: cued by this episode's script, with no voice in the note. Read in a copy of %s's voice and kept "
			+ "nowhere until you change one (it is then the note's), or rename it.") % [", ".join(lent), reader()])
	if changed:
		panel._stream.mark_stale()
		panel.touch()


func tab_name() -> String:
	return _names[slot] if slot >= 0 and slot < _names.size() else ""


## The tab on screen, where it is borrowed, made a voice the note keeps under its name: a hand changed it, so what it changed is
## written into the note and heard in the take, never held on a copy that a refresh throws away.
func _own_shown() -> void:
	var name := tab_name()
	if not _borrowed.has(name):
		return
	_borrowed.erase(name)
	if not _order.has(name):
		_order.append(name)
	_refresh_tab_labels()
	panel.touch()


## Why voice [param old] cannot be called [param new], "" where it can (or already is).
func rename_refused(old: String, new: String) -> String:
	var name := new.strip_edges()
	if not _names.has(old):
		return "there is no voice called %s" % old
	if name.is_empty():
		return "a voice needs a name"
	if name == old:
		return ""
	if name.contains("\n") or name.contains("[") or name.contains("]") or name.contains("<!--") or name.contains("-->"):
		return "a name cannot hold brackets or a comment's marks"
	if name == Manuscript.NARRATOR and old != reader():
		return "%s is the reader's: the words before the first cue are theirs" % Manuscript.NARRATOR
	if _names.has(name) or _order.has(name) or _stash.has(name):
		return "%s is a voice in this note already" % name
	return panel.walk.rename_refused(old, name, panel._text.text) if panel.walk != null else ""


## Voice [param old] called [param new]: every cue naming it in the note's words rewritten (one undo), its settings kept under
## the new name - read from the library under that name from here, the voice of the old name left as it is. "" done, else why not.
func rename_voice(old: String, new: String) -> String:
	var name := new.strip_edges()
	var why := rename_refused(old, name)
	if not why.is_empty() or name == old:
		return why
	var err := panel.walk.rename_read(old, name) if panel.walk != null else ""
	if not err.is_empty():
		return err
	capture_slot()
	if keep != null:
		keep.settle()
	var at := _names.find(old)
	_names[at] = name
	_borrowed.erase(old)
	# ...and it reads a voice of its new name: a copy of the one it read, which stays as it is for the notes that read it
	var s: Dictionary = _slots[at]
	if s.has("kept"):
		s.erase("kept")
		var to := VoiceLibrary.adopt(s, name)
		if not to.is_empty():
			s["kept"] = to
		if at == slot:
			_kept_name = to
	var oi := _order.find(old)
	if oi >= 0:
		_order[oi] = name
	else:
		_order.append(name)
	for e: Variant in deliveries.values():
		if e is Dictionary and (e as Dictionary).get("always") == old:
			e["always"] = name
	var body := panel._text.text
	var renamed := panel.walk.renamed_words(body, old, name) if panel.walk != null else Manuscript.rename_speaker(body, old, name)
	if renamed != body:
		var was := body.split("\n")
		var now := renamed.split("\n")
		panel._text.begin_complex_operation()
		for i in mini(was.size(), now.size()):
			if was[i] != now[i]:
				panel._text.set_line(i, now[i])
		panel._text.end_complex_operation()
	_rebuild_tabs()
	if voice_pick != null:
		_fill_picker()
		_select_pick()
	panel.touch()
	return ""


## The rename asked for of voice [param i]: a name, checked as it is typed, in a dialog beside the panel.
func ask_rename(i: int) -> void:
	if i < 0 or i >= _names.size():
		return
	var old := _names[i]
	var dlg := ConfirmationDialog.new()
	dlg.title = "Rename %s" % old
	dlg.ok_button_text = "Rename"
	var col := Controls.column(6)
	var edit := LineEdit.new()
	edit.text = old
	edit.max_length = 80
	edit.tooltip_text = "Every cue in the words that hands a line to %s will name this instead; the voice keeps its settings." \
		% old
	col.add_child(edit)
	var why := Label.new()
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.add_theme_font_size_override("font_size", 11)
	why.modulate = Color(1, 0.8, 0.6, 0.9)
	col.add_child(why)
	dlg.add_child(col)
	dlg.register_text_enter(edit)
	var checked := func(t: String) -> void:
		var err := rename_refused(old, t)
		why.text = err
		why.visible = not err.is_empty()
		dlg.get_ok_button().disabled = not err.is_empty() or t.strip_edges() == old
	edit.text_changed.connect(checked)
	checked.call(edit.text)
	dlg.confirmed.connect(func() -> void:
		var err := rename_voice(old, edit.text)
		var own := panel.walk == null or panel.walk.reads_source()
		panel.status(("Renamed %s to %s, %s."
			% [old, edit.text.strip_edges(), "in every cue" if own else "in the brief and every episode"])
			if err.is_empty() else "Not renamed: " + err)
		dlg.queue_free())
	dlg.canceled.connect(dlg.queue_free)
	panel.add_child(dlg)
	dlg.popup_centered(Vector2i(380, 0))
	Shell.center_beside(dlg, panel)
	edit.grab_focus()
	edit.select_all()


## A stored slot merged onto [constant SLOT_DEFAULTS]: every key present, every value the right type, and an
## index that cannot be out of range. Everything downstream reads settings through here, so a tab that vanished
## while its passages are queued degrades to the first voice rather than to a null.
func slot_cfg(i: int) -> Dictionary:
	if _slots.is_empty():
		return ReadingPanel.SLOT_DEFAULTS.duplicate(true)
	return _merge(_slots[clampi(i, 0, _slots.size() - 1)] as Dictionary)


## Which ear [param who] is heard in ([method Delivery.pan_of_seat]): what a voice over the line is placed by ([method
## ReadingJoin.side_between]).
func pan_of(who: String) -> float:
	return Delivery.pan_of_seat(float(cfg_of(who).get("seat", 0.0)))


## Seconds a word each engine says at pace 1, its rests counted in ([method said_word]).
const SAID_AT_PACE_ONE := {"piper": 0.52, "kokoro": 0.463, "morse": 3.0}


## How long a word takes voice [param cfg] (a cast entry: its `voice`, the engine, and its `pace`) to say, in
## seconds, its sentences' rests counted in: the pace each engine was measured at, quickened by its own. What a
## show's passages are written to cover.
static func said_word(cfg: Dictionary) -> float:
	var engine := String(cfg.get("voice", ""))
	var base := float(SAID_AT_PACE_ONE.get(engine, SAID_AT_PACE_ONE["piper"]))
	return base / clampf(float(cfg.get("pace", 1.0)), 0.25, 4.0)


## The settings of the voice named [param who] - how a chunk asks, since a tab's index moves whenever the script
## gains or loses a speaker, and a reading in flight must not change voice when a name is typed further down.
func cfg_of(who: String) -> Dictionary:
	who = _who(who)
	var i := _names.find(who)
	if i >= 0:
		return slot_cfg(i)
	if _stash.has(who):
		return _merge(_stash[who] as Dictionary)
	return slot_cfg(0)


func _merge(row: Dictionary) -> Dictionary:
	var out := ReadingPanel.SLOT_DEFAULTS.duplicate(true)
	for k: Variant in out:
		if not row.has(k):
			continue
				# The defaults double as the schema: an int key stays an int through a ConfigFile round trip.
		match typeof(out[k]):
			TYPE_INT: out[k] = int(row[k])
			TYPE_FLOAT: out[k] = float(row[k])
			TYPE_DICTIONARY: out[k] = (row[k] as Dictionary).duplicate(true) if row[k] is Dictionary else {}
			_: out[k] = str(row[k])
		# the kept voice it reads by name: on a row only when it has one, so a row of its own is written as it always was
	if row.get("kept") is String and not String(row["kept"]).strip_edges().is_empty():
		out["kept"] = String(row["kept"]).strip_edges()
	return out


## [param row] reading the kept voice it names: that voice's fields over its own, its room as it is, and the name the voice
## answers to now (one renamed is followed). With no such voice in the library, the row as it is: its copy.
func _resolved(row: Dictionary) -> Dictionary:
	var name := String(row.get("kept", "")).strip_edges()
	if name.is_empty():
		return row
	var e := VoiceLibrary.read(name)
	if e.is_empty():
		return row
	var out := row.duplicate(true)
	var v: Dictionary = e["voice"]
	for k: Variant in v:
		out[k] = (v[k] as Dictionary).duplicate(true) if v[k] is Dictionary else v[k]
	out["kept"] = String(e["name"])
	return out


## The library changed: every row that reads a kept voice takes it again ([method _resolved]), the tab on screen shown
## as it is now, and a reading made in what changed made again. The picker lists the kept voices as they are.
func follow_library() -> void:
	var shown := false
	var any := false
	var voice_was := String(slot_cfg(slot)["voice"]) if not _slots.is_empty() else ""
	for i in _slots.size():
		var r := _resolved(_slots[i] as Dictionary)
		if not DocSource.same_value(r, _slots[i]):
			_slots[i] = r
			any = true
			shown = shown or i == slot
	for k: Variant in _stash:
		var r := _resolved(_stash[k] as Dictionary)
		if not DocSource.same_value(r, _stash[k]):
			_stash[k] = r
			any = true
	if voice_pick != null:
		_fill_picker()
		_select_pick()
	if not any:
		return
	if shown and not _slot_forms.is_empty():
		_apply_slot(slot)
		panel._stream.dial(slot_cfg(slot))
	if panel._stream.has_reading():
		if shown and String(slot_cfg(slot)["voice"]) != voice_was:
			panel._stream.restart()
		else:
			panel._stream.repace()
	else:
		panel._stream.mark_stale()
	_refresh_tab_labels()
	panel.touch()


## What the tab on screen holds outside its rows (its voice, its reader, its blend and bred voice, the kept voice it reads) ->
## its slot; its rows write their own ([method _slot_write]).
func capture_slot() -> void:
	if slot < 0 or slot >= _slots.size() or _slot_forms.is_empty():
		return
	var s: Dictionary = _slots[slot]
	s.merge({"voice": _selected_voice_id(), "speaker": _speaker, "blend": _blend, "formant": _formant.duplicate(true)}, true)
	if _kept_name.is_empty():
		s.erase("kept")
	else:
		s["kept"] = _kept_name
	_refresh_tab_labels()


## A slot -> the controls. Every write is inside `_syncing`, because each of these controls answers a change by
## throwing away work in flight; unguarded, showing a tab would restart the reading at the previous tab's settings.
func _apply_slot(i: int) -> void:
	var s := slot_cfg(i)
	_syncing = true
	_want_voice = String(s["voice"])
	_kept_name = String(s.get("kept", ""))
	_blend = String(s["blend"])
	_formant = (s["formant"] as Dictionary).duplicate(true)
	_select_pick()
	for f: Variant in _slot_forms:
		(f as SchemaForm).refresh()
	_show_actor_rows(s)
		# After the voice, because it sets how many readers there are (a speaker id only means something against its model).
	_show_voice_license()
	_speaker = clampi(int(s["speaker"]), 0, _speaker_top)
	_describe_speaker()
	_syncing = false


func _rebuild_tabs() -> void:
	if _tabs == null:
		return
	_park_editor()
	if _names.size() == 1 and not _closed:
		_opened = true
	var rows: Array[EntryList.Row] = []
	for who in _names:
		rows.append(EntryList.Row.new(who, who, _voice_entry.bind(who)))
	_shown.show_rows(rows)
	_refresh_tab_labels()
	_seat_editor()


## The entry of voice [param who]: opened, it is the voice on screen, and the rows that edit one stand in it.
func _voice_entry(who: String) -> EntryCard:
	var e := EntryCard.new(who)
	e.options.add_child(Controls.column(6))
	e.toggled.connect(func(open: bool) -> void:
		_opened = open
		_closed = not open
		if open and _names.has(who):
			_on_tab_selected(_names.find(who))
		_seat_editor())
	return e


## The rows that edit a voice put in the entry of the one on screen, the only one that stands open.
func _seat_editor() -> void:
	if _tabs == null or _editor == null:
		return
	var entries := _shown.cards()
	for i in entries.size():
		(entries[i] as EntryCard).open = _opened and i == slot
	if slot < entries.size():
		_move_editor((entries[slot] as EntryCard).options.get_child(0))


## ...and put by, out of an entry about to go.
func _park_editor() -> void:
	if _editor != null:
		_move_editor(_parked)


func _move_editor(to: Node) -> void:
	if _editor.get_parent() == to:
		return
	if _editor.get_parent() != null:
		_editor.get_parent().remove_child(_editor)
	to.add_child(_editor)


## Each row: the name, then the voice it has now (model, reader, tone), so the whole cast reads at a glance and two
## people left on the same voice are obvious.
## Which lines of a reading's [param chunks] each sampled voice's actor recorded, worked out away from this thread
## ([method SampledTake.told]) and said on its entry.
func tell_lines(chunks: Array) -> void:
	_lines_told = {}
	_telling += 1
	var round_ := _telling
	var texts := {}
	for c: Dictionary in chunks:
		var who := String(c.get("speaker", ""))
		if not c.has("still") and not String(cfg_of(who).get("actor", "")).is_empty():
			(texts.get_or_add(who, []) as Array).append(SampledTake.text_of(c))
	for who: String in texts:
		var s := cfg_of(who).duplicate(true)
		var lines := PackedStringArray(texts[who] as Array)
		var got: Dictionary = await Workers.away(func() -> Dictionary: return SampledTake.told(s, lines), "an actor's lines", {})
		if round_ != _telling:
			return
		_lines_told[_who(who)] = got
	if not texts.is_empty():
		_refresh_tab_labels()


## An Actor's rows, where they have anything to say: its Other lines, and which ear each kind is in while others are said.
func _show_actor_rows(s: Dictionary) -> void:
	var acted := not String(s.get("actor", "")).is_empty()
	_show_slot_row("gaps", acted)
	for k: String in SampledTake.RIGHT:
		_show_slot_row(k, acted and not String(s.get("gaps", "")).is_empty())


## What [method tell_lines] found of voice [param who], settings [param s]: `[its line, the lines it is not a recording of]`.
func _lines_line(who: String, s: Dictionary) -> PackedStringArray:
	var got: Dictionary = _lines_told.get(who, {})
	if got.is_empty() or String(s.get("actor", "")).is_empty():
		return PackedStringArray(["", ""])
	var other: PackedStringArray = got["other"]
	var how := {SampledTake.ACTOR: "made", SampledTake.READER: "in this voice"}
	return PackedStringArray(["  ·  %d recorded%s" % [int(got["recorded"]), "" if other.is_empty() else
		", %d %s" % [other.size(), how.get(String(s.get("gaps", "")), "not")]],
		"" if other.is_empty() else "\n\nNot %s's own recording:\n%s" % [String(s["actor"]), "\n".join(other)]])


func _refresh_tab_labels() -> void:
	if _tabs == null:
		return
	if _cast_head != null:
		_cast_head.text = "Voices (%d)  -  from the script's cues" % _names.size()
	if _rename != null:
		var own := panel.walk == null or panel.walk.reads_source()
		_rename.disabled = _names.is_empty()
		_rename.tooltip_text = ("Rename the voice on screen: every cue in the words that hands a line to it names the new name, "
			+ "and the voice keeps its settings.") if own else \
			("Rename the person on screen: the brief, every episode made from it (its script, what was played and what is still to "
			+ "be painted) and the voice all name the new name, and the voice keeps its settings. Only lines that say the name are "
			+ "read again; nothing else goes stale.")
	var tones := Delivery.TONE_PRESETS.keys()
	var entries := _shown.cards()
	for i in mini(entries.size(), _names.size()):
		var s := slot_cfg(i)
		var model := String(s["voice"])
		var multi := false
		for v: Variant in voice_meta:
			if String((v as Dictionary).get("id", "")) == model:
				model = String((v as Dictionary).get("name", model))
				multi = int((v as Dictionary).get("speakers", 1)) > 1
				break
		if model.is_empty():
			model = "default voice"
		var desc := model + ((" #%d" % int(s["speaker"])) if multi else "")
		if not blend_of(s).is_empty():
			desc = model + " " + VoiceBlend.line(blend_of(s), true)
		if not String(s.get("kept", "")).is_empty():
			desc = "%s (kept)" % String(s["kept"])
		desc += "  ·  " + String(tones[clampi(int(s["tone"]), 0, tones.size() - 1)])
		var lines := _lines_line(_names[i], s)
		desc += lines[0]
		var e := entries[i] as EntryCard
		e.line_label.text = desc
		e.line_label.visible = true
		e.set_tip("%s - %s. Open it to edit this voice.%s" % [_names[i], desc, lines[1]])
		if _borrowed.has(_names[i]):
			e.line_label.text = desc + "  ·  not in the note"
			e.set_tip(("%s is cued by this episode's script, and no voice of the note's is called that: read in a copy of "
				+ "%s's voice, never written into the note until you change it: then it is the note's own.")
					% [_names[i], reader()])


func _select_tab(i: int) -> void:
	_on_tab_selected(i)
	_seat_editor()


func _on_tab_selected(i: int) -> void:
	if _syncing or i == slot:
		return
	capture_slot()
	if keep != null:
		keep.settle()
	slot = clampi(i, 0, _slots.size() - 1)
	_picked = tab_name()
	_apply_slot(slot)


func _selected_voice_id() -> String:
	var i := voice_pick.selected
	if i < 0 or i >= voice_meta.size():
		return _want_voice
	return String((voice_meta[i] as Dictionary).get("id", ""))


# --- the voices the host has: the picker, the readers, the license --------------------------------


func fill_voices(voices: Array) -> void:
	var picked := _selected_voice_id()  # asked again ([method voice_made]): what is picked stays picked
	voice_meta = voices
	# a voice whose speakers the host describes itself (kokoro's voicepacks): the Lab reads them
	for v: Dictionary in voices:
		if (v as Dictionary).has("readers"):
			VoiceReaders.offer(String(v.get("id", "")), v["readers"], String(v.get("readers_about", "")))
	_fill_picker()
	if voices.is_empty():
		panel._set_status("No voices available - see the >_ log.")
		return
	var want := picked if not picked.is_empty() else ReadingPanel.DEFAULT_VOICE
	for i in voices.size():
		if String((voices[i] as Dictionary).get("id", "")) == want:
			voice_pick.select(i)
			break
	if _pick_kept.has(_kept_name):
		_select_pick()
	_test.disabled = false
	_refresh_tab_labels()           # model names are known now, not just ids
	panel._can_play = true            # from here on Play is always live
	_show_voice_license()
	panel.warm_voice(_selected_voice_id())
	if not _made_voice.is_empty():
		_read_in(_made_voice)


## A voice made while the note is open (an actor's own, trained on the Actor card): the reader's from the moment
## the list asked again holds it ([method ReadingPanel.voice_made]).
func voice_made(id: String) -> void:
	_made_voice = id


func _read_in(id: String) -> void:
	var tab := _names.find(reader())
	for k in voice_meta.size():
		if String((voice_meta[k] as Dictionary).get("id", "")) != id:
			continue
		_made_voice = ""
		if tab >= 0 and tab != slot:
			_select_tab(tab)
		voice_pick.select(k)
		_voice_picked()
		return


## The voice picked: the slot keeps it, and what was read in the old one is read again. A model picked is the voice's the tab
## reads by name, in every note that reads it ([method voice_edited]).
func _voice_picked() -> void:
	if keep != null:
		keep.settle(false)           # a dial moved on the voice before this, as it was taken: never the model picked
	_blend = ""                      # a blend is of one voice's readers
	_show_voice_license()
	panel.warm_voice(_selected_voice_id())
	capture_slot()
	voice_edited()
		# A voice change is not a re-pace: _repace keeps the stream and appends at the new setting, which for a voice
		# would splice a second speaker mid-narration, and old requests left in flight would keep both models loaded.
		# So: kill the session and read again in the new voice.
	if panel._stream.has_reading():
		panel._stream.restart()
	panel.touch()


# --- kept voices: the library's, read by name -----------------------------------------------------


## The picker's items: the models the host lists, then under a heading the voices kept for every note ([VoiceLibrary]).
## Selects nothing.
func _fill_picker() -> void:
	voice_pick.clear()
	for v: Variant in voice_meta:
		var mark := "" if bool((v as Dictionary).get("installed", false)) else "  (downloads)"
		voice_pick.add_item("%s%s" % [String((v as Dictionary).get("name", (v as Dictionary).get("id", "?"))), mark])
	_pick_kept = VoiceLibrary.names()
	if voice_meta.is_empty() or _pick_kept.is_empty():
		_pick_kept = []
		return
	voice_pick.add_separator("Your voices")
	for n: Variant in _pick_kept:
		voice_pick.add_item(String(n))


## The picker shows the tab on screen: its kept voice where it reads one the picker lists, else its model.
func _select_pick() -> void:
	if voice_pick == null:
		return
	var j := _pick_kept.find(_kept_name) if not _kept_name.is_empty() else -1
	if j >= 0:
		voice_pick.select(voice_meta.size() + 1 + j)
		return
	for k in voice_meta.size():
		if String((voice_meta[k] as Dictionary).get("id", "")) == _want_voice:
			voice_pick.select(k)
			return


## A kept voice picked: the tab on screen reads it by name - its fields over the tab's own, its room as it was - and what
## was read in the old voice is read again.
func _kept_picked(name: String) -> void:
	var e := VoiceLibrary.read(name)
	if e.is_empty():
		_select_pick()
		return
	if keep != null:
		keep.settle(false)
	capture_slot()
	_own_shown()
	var s := slot_cfg(slot)
	s["kept"] = String(e["name"])
	_slots[slot] = _resolved(s)
	_apply_slot(slot)
	panel.warm_voice(_selected_voice_id())
	_refresh_tab_labels()
	if panel._stream.has_reading():
		panel._stream.restart()
	panel.touch()


## The kept voice the tab on screen reads by name, "" for a voice of its own.
func kept_shown() -> String:
	return _kept_name


## The tab on screen reading a voice of the library by name where it reads none yet: the library's of the speaker's name where it
## sounds the same, else a numbered one of its own ([method VoiceLibrary.adopt]). Whether it reads one now.
func adopt_shown() -> bool:
	if not _kept_name.is_empty():
		return true
	if _slots.is_empty() or _borrowed.has(tab_name()):
		return false
	capture_slot()
	var name := VoiceLibrary.adopt(slot_cfg(slot), tab_name())
	if name.is_empty():
		return false
	_kept_name = name
	capture_slot()
	if voice_pick != null:
		_fill_picker()
		_select_pick()
	return true


## Every voice the note's words cue reading a voice of the library by name ([method VoiceLibrary.adopt]) where it reads none yet;
## a borrowed one never.
func _adopt_all() -> void:
	for i in _slots.size():
		var s: Dictionary = _slots[i]
		if not String(s.get("kept", "")).is_empty() or _borrowed.has(_names[i]):
			continue
		var name := VoiceLibrary.adopt(s, _names[i])
		if not name.is_empty():
			s["kept"] = name
			if i == slot:
				_kept_name = name


## A dial of who speaks and how was moved on the tab on screen: the voice it reads by name (one taken now where it reads none,
## [method adopt_shown]) is told once the hand rests ([method VoiceKeep.edited]).
func voice_edited() -> void:
	_own_shown()
	if keep != null and adopt_shown():
		keep.edited()


## Whether the host lists voice [param id].
func listed(id: String) -> bool:
	return not _meta_of(id).is_empty()


func _meta_of(id: String) -> Dictionary:
	for v: Variant in voice_meta:
		if String((v as Dictionary).get("id", "")) == id:
			return v
	return {}


## Under the Voice row: who reads, or the blend. Hidden on a single-speaker voice, or when nothing is known about
## the reader.
func _describe_speaker() -> void:
	if _speaker_about == null:
		return
	if _selected_voice_id() == FormantVoice.ID:
		_speaker_about.text = FormantVoice.line(FormantVoice.voice_of(_formant))
		_speaker_about.visible = not _speaker_about.text.is_empty()
		return
	var d := VoiceReaders.describe(_selected_voice_id(), _speaker)
	var mixed := VoiceBlend.line(_blend) if blends(_selected_voice_id()) else ""
	_speaker_about.text = mixed if not mixed.is_empty() else VoiceReaders.line(d, 8)
	_speaker_about.visible = _many and (not d.is_empty() or not mixed.is_empty())


## The Lab ([ReaderBrowser]): the voice on screen's readers, picked - or ticked and blended - and its own rows.
func _open_lab() -> void:
	if _lab != null:
		_lab.open()


## The reader on screen, by its number.
func speaker_now() -> int:
	return _speaker


## The formant voice on screen ([member _formant]).
func formant_now() -> Dictionary:
	return _formant.duplicate(true)


## The Lab's fishing game, to the tab on screen: Ghost Notes' own voice [param voice] ([method FormantVoice.kept]),
## regenerating what has not played.
func pick_formant(voice: Dictionary) -> void:
	if voice == _formant:
		return
	_formant = voice.duplicate(true)
	capture_slot()
	voice_edited()
	_describe_speaker()
	if panel._stream.has_reading():
		panel._stream.repace()
	panel.touch()


## The blend on screen ([member _blend]).
func blend_now() -> String:
	return _blend


## The host says backend [param backend]'s readers blend (its `describe`): never a voice's row, whose every field
## keys the takes kept in it ([TakeCache]).
func offer_blends(backend: String) -> void:
	_blending[backend] = true


## The host says backend [param backend] reads the words said before a sentence (a chunk's `before`) first and
## cuts them away: sent to its voices alone, so no other voice's takes are keyed by them.
func offer_before(backend: String) -> void:
	_leading[backend] = true


## Whether voice [param id] is sent the words said before its sentence ([method offer_before]).
func reads_before(id: String) -> bool:
	for v: Variant in voice_meta:
		if String((v as Dictionary).get("id", "")) == id:
			return _leading.has(String((v as Dictionary).get("backend", "")))
	return false


## The host says backend [param backend] inflects words from the text (a question rises, a leaned-on word is accented;
## hosts/voice/inflection.py): asked of its voices alone, so no other voice's takes are keyed by it.
func offer_inflect(backend: String) -> void:
	_inflecting[backend] = true


## The host says backend [param backend] reads a take for both ears (a request's `double`, hosts/voice/twin.py) in make
## [param make]: its voices show Double, and only they are asked it.
func offer_double(backend: String, make: int) -> void:
	_doubling[backend] = make
	_show_double()


## Whether voice [param id] can be read for both ears ([method offer_double]).
func doubles(id: String) -> bool:
	return double_make(id) > 0


## The make voice [param id]'s backend reads both ears in ([method offer_double]), 0 for one that cannot.
func double_make(id: String) -> int:
	for v: Variant in voice_meta:
		if String((v as Dictionary).get("id", "")) == id:
			return int(_doubling.get(String((v as Dictionary).get("backend", "")), 0))
	return 0


## Double shown on a voice that can be read for both ears, hidden elsewhere.
func _show_double() -> void:
	_show_slot_row("double", doubles(_selected_voice_id()))


## Whether voice [param id] is asked to inflect ([method offer_inflect]).
func inflects(id: String) -> bool:
	for v: Variant in voice_meta:
		if String((v as Dictionary).get("id", "")) == id:
			return _inflecting.has(String((v as Dictionary).get("backend", "")))
	return false


## Whether voice [param id]'s readers blend: its backend's do ([method offer_blends]) and it has more than one.
func blends(id: String) -> bool:
	for v: Variant in voice_meta:
		if String((v as Dictionary).get("id", "")) == id:
			return _blending.has(String((v as Dictionary).get("backend", ""))) \
				and int((v as Dictionary).get("speakers", 1)) > 1
	return false


## How many readers voice [param id] holds, as the host listed it (1 for a voice it has not listed).
func readers_of(id: String) -> int:
	for v: Variant in voice_meta:
		if String((v as Dictionary).get("id", "")) == id:
			return int((v as Dictionary).get("speakers", 1))
	return 1


## Voice [param id]'s name, as the host listed it.
func voice_name(id: String) -> String:
	for v: Variant in voice_meta:
		if String((v as Dictionary).get("id", "")) == id:
			return String((v as Dictionary).get("name", id))
	return id if not id.is_empty() else "default voice"


## The Lab's pick, to the tab on screen: reader [param speaker] and [param blend] ("" for that reader alone),
## regenerating what has not played. The same pick again changes nothing.
func pick(speaker: int, blend: String) -> void:
	if speaker == _speaker and blend == _blend:
		return
	_blend = blend
	_speaker = clampi(speaker, 0, _speaker_top)
	capture_slot()
	voice_edited()
	_describe_speaker()
	if panel._stream.has_reading():
		panel._stream.repace()
	panel.touch()


## Always shown: these checkpoints are licensed individually and the terms are inherited through fine-tuning.
func _show_voice_license() -> void:
	var v := _meta_of(_selected_voice_id())
	if v.is_empty():
		return
	var n := int(v.get("speakers", 1))
		# a voice made here keeps its own prosody: the host's paragraph dials are not its
	for k: Variant in ["dynamics", "effort", "arc"]:
		_show_slot_row(k, not VoiceHost.MADE_HERE.has(String(v.get("id", ""))))
	_show_double()
	_many = n > 1
	_speaker_top = n - 1 if n > 1 else 100000      # a voice of one keeps the number as it is
	_speaker = clampi(_speaker, 0, _speaker_top)
	_describe_speaker()
	panel._set_status("%s - %s%s" % [String(v.get("id", "")), String(v.get("license", "unknown")),
		("  (%d speakers)" % n) if n > 1 else ""])


# --- what a request reads of a voice --------------------------------------------------------------


## Which checkpoint a slot reads with. A tab may name a voice this install does not have (a config copied between
## machines, a model deleted): it reads in whatever is selected rather than falling silent.
func voice_id_of(s: Dictionary) -> String:
	var want := String(s["voice"])
	if listed(want):
		return want
	if voice_pick.selected < 0 or voice_meta.is_empty():
		return ""
	var picked := _selected_voice_id()
	return picked if listed(picked) else String((voice_meta[0] as Dictionary).get("id", ""))


## A slot's reader id, clamped to what its own model holds (slots are copied when a tab is added, so a speaker
## id chosen on libritts can outlive a switch to a single-speaker voice).
func speaker_of(s: Dictionary) -> int:
	var vid := voice_id_of(s)
	for v: Variant in voice_meta:
		if String((v as Dictionary).get("id", "")) == vid:
			return clampi(int(s["speaker"]), 0, maxi(0, int((v as Dictionary).get("speakers", 1)) - 1))
	return maxi(0, int(s["speaker"]))


## A slot's blend ([VoiceBlend]) as the host is asked it: "" where its voice's readers do not blend, so a
## blend left on a slot whose voice was changed in the note by hand is never sent to a model it means nothing to.
func blend_of(s: Dictionary) -> String:
	var spec := String(s.get("blend", ""))
	return spec if not spec.is_empty() and blends(voice_id_of(s)) and not VoiceBlend.parse(spec).is_empty() else ""


## The Turn dial: the extra rest at a handover, as a multiple of [constant Delivery.TURN_GAP].
func turn_scale() -> float:
	return float(_cast["turn"])


## How long each voice rests at a bare hesitation, for the plan ([method ReadingPlan.make]): `bare_of` by the name the script
## cues it with, and `bare` the reader's (a name no voice has reads in it).
func hesitation() -> Dictionary:
	var each := {}
	var all := cast_dict()
	for k: Variant in all:
		each[k] = float((all[k] as Dictionary).get("hesitate", Delivery.HESITATE_DEFAULT))
	return {"bare_of": each, "bare": float(cfg_of(reader()).get("hesitate", Delivery.HESITATE_DEFAULT))}


## How loud the reading is heard (dB): its Level, 0 as it was made.
func level_db() -> float:
	return float(_cast["level"])


## The voices' gain against what is laid under them, from their Level: none at its least.
func voice_gain() -> float:
	return gain_of(level_db())


## Level [param db] as the voices' gain: none at [constant LEVEL_LEAST].
static func gain_of(db: float) -> float:
	return 0.0 if db <= LEVEL_LEAST else db_to_linear(db)
