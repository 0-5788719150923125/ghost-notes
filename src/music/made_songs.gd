extends RefCounted
class_name MadeSongs

## MadeSongs - the Sound card's songs composed for the episode (the kind `made`, [constant SoundCard.KINDS]): each written by the
## note's Composer from words the author gives ([SongDesign]), kept in its own folder - the episode's `songs/<id>/` where the
## note makes episodes, else the card's - and laid under the reading as a file is, or played as the note's song. An entry
## says what it is asked to be, where it stands, and opened: its words, Refine… (a conversation with the composer,
## [TextRefine]), Compose again and its versions (the one picked is mixed). Each is a row of the Pipeline card's ([method
## rows]); Generate writes those never written ([method make_missing]), an agent's step, so only on a press.
##
## A song entry is `{kind: "made", id, words, dir}`: `id` stays with it from episode to episode, so its padlock does
## ([method SoundCard.lock_key]); `dir` is the folder it is made in, a new one in each episode that composes it again.
##
## A part of the Sound card: the card hands it the songs and calls back as they change. Test: tests/music/made_songs_check.gd.

## The kind of song it holds.
const KIND := "made"
## A row's key on the Pipeline card: its song's id after it.
const ROW := "song:"

## Something to say on the card's line.
signal noted(text: String)
## A song changed where it stands (a turn, a mix): its entry is said again.
signal changed

## The note's title, for what the composer is told.
var title := ""

var _host: Node
var _tester: AudioStreamPlayer   # what a Test plays through, made at the first
var _testing := ""               # the song folder a Test is playing, "" for none
var _live: SongStream = null     # a Test heard as it is made, where the version used is not mixed yet
var _live_of := ""               # the settings it was handed, as JSON
var _test_ended := Callable()    # the pressed Test let go, when its song stops
var _refines := {}               # dir -> TextRefine
var _bound := {}                 # dir -> true: a design whose changes are told


func _init(host: Node) -> void:
	_host = host


## A new song's entry, asked as [param words], made in [param base] (the episode's folder, or the card's).
static func entry(words: String, base: String) -> Dictionary:
	var id := "%d" % (Time.get_unix_time_from_system() * 1000.0)
	return {"kind": KIND, "id": id, "words": words, "dir": base.path_join("songs").path_join(id), "loop": true}


## [param song] carried into a new episode whose folder is [param base], unlocked: the same words and id, made again there.
static func anew(song: Dictionary, base: String) -> Dictionary:
	var out := song.duplicate(true)
	out["dir"] = base.path_join("songs").path_join(String(song.get("id", "")))
	return out


## Whether [param song] is one of its kind.
static func holds(song: Dictionary) -> bool:
	return String(song.get("kind", "")) == KIND


## The mix of [param song] as it is made, "" for none yet.
static func mix_of(song: Dictionary) -> String:
	var dir := String(song.get("dir", ""))
	var path := SongBake.mix_of(dir) if not dir.is_empty() else ""
	return path if not path.is_empty() and FileAccess.file_exists(path) else ""


## The design of [param song].
func design(song: Dictionary) -> SongDesign:
	var dir := String(song.get("dir", ""))
	var d := SongDesign.at(dir, String(song.get("words", "")), title, _host)
	if not _bound.has(dir):
		_bound[dir] = true
		d.changed.connect(func() -> void: changed.emit())
	return d


## What [param song]'s entry says: its name, and where it stands.
func said(song: Dictionary) -> Array:
	var words := String(song.get("words", "")).strip_edges()
	var name := "♪  " + (words.left(48) + ("…" if words.length() > 48 else "")) if not words.is_empty() \
		else "A song composed for the episode"
	if words.is_empty():
		return [name, "Say what it is to be, and Generate has the Composer write it."]
	var d := design(song)
	if d.busy():
		return [name, d.doing if not d.doing.is_empty() else "the Composer is at work"]
	if not d.error.is_empty():
		return [name, "⚠  " + d.error]
	if d.versions().is_empty():
		return [name, "Not written yet: Generate has the Composer write it."]
	if mix_of(song).is_empty() or d.mix().is_empty():
		return [name, "Version %d written, not mixed yet." % (d.used() + 1)]
	return [name, "Version %d of %d" % [d.used() + 1, d.versions().size()]]


## What [param song]'s entry shows open, its words changed through [param set_words].
func opens(song: Dictionary, set_words: Callable) -> Array[Control]:
	var out: Array[Control] = []
	var asked := TextField.new("What it is to be",
		"Nothing yet - click to say: its mood, its instruments, whether anyone sings and "
		+ "what about", "What the Composer writes the song from. Generate writes it once it says something.")
	asked.text = String(song.get("words", ""))
	asked.text_changed.connect(func() -> void: set_words.call(asked.text.strip_edges()))
	out.append(asked)
	var row := Controls.row(6)
	var d := design(song)
	var refine := Controls.button("Refine…", "Talk the song over with the Composer: say what to change (slower, no drums, a "
		+ "warmer pad, someone singing), and each change is a new version.", func() -> void: pass)
	refine.toggle_mode = true
	refine.visible = TalkedOver.offered()
	var open: TextRefine = _refines.get(String(song.get("dir", "")))
	refine.set_pressed_no_signal(open != null and is_instance_valid(open) and RefineDock.is_open(open))
	refine.pressed.connect(func() -> void: _refine(song, refine))
	row.add_child(refine)
	var again := Controls.button("Compose again", "Ask the Composer to write the song again from its words: a new version, the "
		+ "ones before it kept.", func() -> void: compose(song))
	again.disabled = String(song.get("words", "")).strip_edges().is_empty()
	row.add_child(again)
	var test := _test_button(song)
	row.add_child(test)
	var pick := OptionButton.new()
	pick.tooltip_text = "Which version plays. Every version is kept."
	pick.item_selected.connect(func(i: int) -> void: d.use(i))
	row.add_child(pick)
	var freshen := func() -> void:
		if not is_instance_valid(pick):
			return
		_pick_versions(pick, d)
		test.disabled = d.settings().is_empty()
		_follow(song)
	freshen.call()
	d.changed.connect(freshen)
	pick.tree_exiting.connect(func() -> void:
		if d.changed.is_connected(freshen):
			d.changed.disconnect(freshen))
	out.append(row)
	return out


## [param pick] listing [param d]'s versions, the one used picked; shown once there are two.
static func _pick_versions(pick: OptionButton, d: SongDesign) -> void:
	var n := d.versions().size()
	if pick.item_count != n:
		pick.clear()
		for i in n:
			pick.add_item("Version %d" % (i + 1))
	if n > 0 and pick.selected != d.used():
		pick.select(d.used())
	pick.visible = n > 1


## Its Test: the version used heard from its start, pressed again to stop - its mix where that is made, else heard as it is
## made ([SongStream], alone on the Test's player); off with nothing written yet. Heard at the song's Level ([method level_set]).
func _test_button(song: Dictionary) -> Button:
	var dir := String(song.get("dir", ""))
	var d := design(song)
	var b := Controls.button("Test", "Hear the song as it stands now - played as it is made where its mix is not made yet. "
		+ "Press again to stop.", func() -> void: pass)
	b.toggle_mode = true
	b.disabled = d.settings().is_empty()
	b.set_pressed_no_signal(_testing == dir and not dir.is_empty())
	b.toggled.connect(func(on: bool) -> void:
		if not on:
			_stop_test()
			return
		_ended()
		_testing = dir
		_test_ended = func() -> void:
			if is_instance_valid(b):
				b.set_pressed_no_signal(false)
		var mix := d.mix()
		if mix.is_empty():
			_play_live(song, d)
			return
		var stream: Variant = await Workers.away(func() -> AudioStreamWAV: return AudioStreamWAV.load_from_file(mix),
			"a song heard")
		if _testing != dir or not (stream is AudioStreamWAV) or not is_instance_valid(_host):
			if is_instance_valid(b) and _testing != dir:
				b.set_pressed_no_signal(false)
			return
		_player().stream = stream
		level_set(song)
		_tester.play())
	return b


func _player() -> AudioStreamPlayer:
	if _tester == null or not is_instance_valid(_tester):
		_tester = Mixer.player(&"alone", _host)
		_tester.finished.connect(func() -> void:
			if _live == null:
				_ended())
	return _tester


## The version used of [param song] heard as it is made, from its start.
func _play_live(song: Dictionary, d: SongDesign) -> void:
	var s := d.settings()
	if s.is_empty() or d.bake() == null:
		_ended()
		return
	_live = SongStream.new()
	_live.alone(_player())
	_host.add_child(_live)
	_live.said.connect(func(t: String) -> void:
		if not t.is_empty():
			noted.emit(t))
	_live.stopped.connect(func() -> void:
		if _live != null:
			_ended())
	_live_of = JSON.stringify(s)
	_live.setup(SongDesign.score_of(s), d.dir, d.bake())
	level_set(song)
	_live.play()


## A version used changed while [param song] is heard live: the stream handed the new score, heard a few seconds on.
func _follow(song: Dictionary) -> void:
	if _live == null or _testing != String(song.get("dir", "")):
		return
	var s := design(song).settings()
	if s.is_empty() or JSON.stringify(s) == _live_of:
		return
	_live_of = JSON.stringify(s)
	_live.update(SongDesign.score_of(s))


## The Test of [param song], if one plays, heard at the song's Level as the reading mixes it ([method SongBed.gain_of]).
func level_set(song: Dictionary) -> void:
	if _tester == null or not is_instance_valid(_tester) or _testing != String(song.get("dir", "")):
		return
	var gain := SongBed.gain_of(clampf(float(song.get("level", SoundCard.UNDER_LEVEL)), SoundCard.UNDER_LEVELS.x,
		SoundCard.UNDER_LEVELS.y))
	_tester.volume_db = linear_to_db(gain) if gain > 0.0 else -80.0


func _ended() -> void:
	var f := _test_ended
	_stop_test()
	if f.is_valid():
		f.call()


func _stop_test() -> void:
	_testing = ""
	_test_ended = Callable()
	var live := _live
	_live = null
	_live_of = ""
	if live != null and is_instance_valid(live):
		live.stop_song()
		live.queue_free()
	if _tester != null and is_instance_valid(_tester):
		_tester.stop()


## Its Refine… as a toggle: the conversation docked beside the card ([RefineDock]); [param button] pressed while it is open.
func _refine(song: Dictionary, button: BaseButton = null) -> void:
	var dir := String(song.get("dir", ""))
	var r: TextRefine = _refines.get(dir)
	if r == null or not is_instance_valid(r):
		r = TextRefine.new(design(song).chat, "the song \"%s\"" % String(song.get("words", "")).left(40))
		_host.add_child(r)
		_refines[dir] = r
	r.toggle(_host, button)


## [param song] asked of the Composer from its words.
func compose(song: Dictionary) -> void:
	if String(song.get("words", "")).strip_edges().is_empty():
		noted.emit("⚠  Say what the song is to be first.")
		return
	var why := design(song).generate(Asking.who("composer"))
	if not why.is_empty():
		noted.emit("⚠  " + why)


# --- what the Pipeline card shows -------------------------------------------------------------------

## A row for each song of [param songs] ([PipelineRow]): written and mixed, missing, or being made; its ⟳ asks the Composer
## for it again.
func rows(songs: Array) -> Array:
	var out: Array = []
	for sg: Variant in songs:
		var song: Dictionary = sg
		if not holds(song):
			continue
		var d := design(song)
		var r := PipelineRow.new(ROW + String(song.get("id", "")), "Song: " + String(said(song)[0]).trim_prefix("♪  "))
		r.state = "running" if d.busy() else ("failed" if not d.error.is_empty() and d.versions().is_empty()
			else ("made" if not d.mix().is_empty() else "missing"))
		r.said = String(said(song)[1])
		r.again = Rules.job("sound/songwriter")
		r.redo = func() -> void: compose(song)
		r.on_card = "sound"
		out.append(r)
	return out


## Whether a song of [param songs] is not written or not mixed.
func missing(songs: Array) -> bool:
	return songs.any(func(sg: Dictionary) -> bool:
		return holds(sg) and not String(sg.get("words", "")).strip_edges().is_empty() and design(sg).mix().is_empty())


## Whether a song is being made.
func busy(songs: Array) -> bool:
	return songs.any(func(sg: Dictionary) -> bool: return holds(sg) and design(sg).busy())


## Every song of [param songs] not written asked of the Composer, and every one written and not mixed mixed.
func make_missing(songs: Array) -> void:
	for sg: Variant in songs:
		var song: Dictionary = sg
		if not holds(song) or String(song.get("words", "")).strip_edges().is_empty():
			continue
		var d := design(song)
		if d.busy() or not d.mix().is_empty():
			continue
		if d.versions().is_empty():
			compose(song)
		else:
			d.make()


## Every song of [param songs] being made stopped.
func stop(songs: Array) -> void:
	for sg: Variant in songs:
		if holds(sg as Dictionary):
			design(sg as Dictionary).stop_all()
