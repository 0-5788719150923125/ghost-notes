extends VBoxContainer
class_name EpisodesCard

## EpisodesCard - the card of a show nobody writes by hand: its note is the brief, and agents make its episodes, step by step, as
## its [Pipeline] says (data/pipelines/, by the component's key). What the show is, and what is done in it, are the brief's and
## the pipeline's to say; this names no kind of show.
##
## The note's title is the show's, its body the brief, and its block (`ghost:`, by the same key) holds the knobs: which folder the
## episodes are kept in and which is open. An episode is one seed ([Episode]), made by [ShowProducer] and kept on disk. ITS
## EPISODES ARE LISTED ON THE NOTE'S COPIES CARD, under its copies and as they are ([CopiesList]; its row in [Components] says
## `card: copies`): an entry each, every one, newest first, named by its title with its
## seed and how many words its script has under it. Under its names an episode says HOW IT WAS MADE ([UsedList]): what each step
## chose and every setting it used, grayed, as its pipeline's `card` lists them (`used`). One entry of the card is selected, a
## copy or the episode open: a click on an
## episode opens it and shows its Title and its Hook to edit ([NameRows]; one with no plan yet has neither), the next its script
## in the editor ([MadeText]), its × (pressed twice) puts it in the trash, and the card's + Add begins another. What is the show's
## own - how its hands are paced, what its brief counts - is on the show's own entry.
##
## A CARD ON THE READING, NOT A MODE OF IT: it hands the [ReadingPanel] what is read ([EpisodeWalk]: the episode's script, never
## the brief), where it is heard ([Bed]), how it goes out ([ShowPublish]), and pins the format it is shown in. What else its
## pipeline's `card` names - what a brief gives its agents, where the set is heard, the numbers it is paced by - is read through
## the gatherers it names ([constant Pipeline.ASKS]); the sections its things and its air are listed in, and what is picked on its
## timeline shown to be changed, are made by the scripts its component's row names (`shown_by`).
##
## NOTHING IS MADE UNTIL IT IS ASKED FOR, on the note's Pipeline card ([EpisodeRows]): it spends the author's quota. Only the take
## is said on its own ([KeptTake]).
##
## Test: tests/reading/episode_rows_check.gd, producer_reopen_check.gd, producer_handover_check.gd.

## What its block keeps, and what a value of the wrong kind falls back to.
const KNOBS := {"show": "", "seed": 1}
## What beginning an episode with nobody asked says on hover.
const BY_HAND := "Begin it with nobody asked: its set drawn from its number where its format has one to draw, and an empty script to write in."
## Seconds between looks while something is being made.
const EVERY := 0.25

## The component's key: its block's under `ghost:`, its pipeline's, and what its part of a document is handed under.
var block_key := ""
## The reading it serves; null for a card nobody handed one, which is then inert.
var reading: ReadingPanel
var made_by: Pipeline
var hand: EpisodeHand
var rows: EpisodeRows
var take: KeptTake
## The note's corpus copies said, kept with the episode beside its take.
var chorus: ChorusBank
## The episode in another language, kept beside its take.
var versions: VersionTake
var publish: ShowPublish
## Where its episodes are heard; the reading's own may stand over it.
var bed: Bed
## What the show tells of how its hands are paced, {} for none.
var tune := {}
## The set's sound and air, listed on the Environment card while it is at its set; null for a show with none.
var air: PropSection = null

var _knobs := KNOBS.duplicate(true)
var _held := 0                 # the episode [method hold_episode] keeps, 0 for the note's
var _episode: Episode = null
var _producer: ShowProducer = null
var _feed: MadeFeed = null
var _section: MadeSteps = null
var _doc: DocSource              # the show's document: its brief and its blocks
var _text: TextEdit              # the brief, as its box holds it
var _brief_changed := false      # ...since what is made was begun
var _next := 0.0                 # until it looks again
var _moving := false             # a file of the episode changed, and it is told at the end of the frame
var _list: VBoxContainer         # an entry an episode
var _listed_as := []             # what the open episode's entry was drawn from
var _exported_as := ""           # the folder of the episode being exported as the list was drawn
var _copies: CopiesList          # the entries over them: the show's own words and the copies beside it
var _folding := 0                # the episode just left, its entry open until a double click would be over; 0 for none
var _pacing: OfferedForm         # on the show's own entry
var _paced_of := "-"             # the episode and the step its pacing rows were read from
var _paced := {}
var _script_window: MadeText = null
var _opens_script := false          # the episode a person began: its script opens as it lands
var _source_window: SourceWindow = null
var _design_window: DesignWindow = null
var _dock: TimelineDock = null
var _inspector: Node = null


## A card for component [param ctx] `card`, on the panel `workspace` ([NoteCards]).
static func for_note(ctx: Dictionary) -> EpisodesCard:
	var made := EpisodesCard.new(String(ctx["card"]))
	made.serve(ctx.get("workspace") as ReadingPanel)
	return made


## What a block holds where it says nothing ([Defaults]).
static func note_defaults() -> Dictionary:
	return KNOBS


func _init(key: String) -> void:
	block_key = key
	made_by = Pipeline.of(key)


## Serves [param panel]. The episode opens once the panel has read its document.
func serve(panel: ReadingPanel) -> void:
	add_theme_constant_override("separation", 6)
	reading = panel
	if reading == null:
		return
	_doc = reading.doc_source()
	_text = reading.source_box()
	_copies = reading.writer().copies
	_copies.episode_crowd = func() -> String: return _crowd_heard(_episode)
	hand = EpisodeHand.new(open_episode, func() -> ShowProducer: return _producer, _run, self)
	hand.brief = func() -> String: return brief_written(_text.text if _text != null else "")
	hand.live = func(what: Dictionary) -> void:
		if reading != null and is_instance_valid(reading):
			reading.publish_live(block_key, what, true)
	hand.said.connect(tell)
	hand.landed.connect(_landed)
	hand.picked.connect(_show_picked)
	publish = ShowPublish.new(self)
	reading.publish = publish
	var walk := EpisodeWalk.new(open_episode, func() -> Dictionary: return FormatWalk._parts_of(reading) if is_instance_valid(reading) else {},
		block_key)
	walk.renamed = _on_renamed
	reading.walk = walk
	var was := reading.bed
	bed = Bed.new(self)
	if was.get_script() != ReadingBed:
		bed.under = was
	reading.bed = bed
	take = KeptTake.new(reading, open_episode, func() -> bool: return making() or chorus.busy() or versions.busy())
	take.ended.connect(func(said: String) -> void:
		if not said.is_empty():
			tell(said)
		_mark_stale())
	chorus = ChorusBank.new(reading, open_episode, func() -> bool: return making() or take.busy() or versions.busy())
	chorus.ended.connect(func(said: String) -> void:
		if not said.is_empty():
			tell(said)
		_mark_stale())
	versions = VersionTake.new(reading, open_episode, take, func() -> bool: return making() or take.busy() or chorus.busy())
	versions.ended.connect(func(said: String) -> void:
		if not said.is_empty():
			tell(said)
		_owe())
	reading.versions = versions
	rows = EpisodeRows.new(made_by)
	rows.beside["take"] = take
	rows.beside["chorus"] = chorus
	rows.beside["versions"] = versions
	rows.run = _run
	rows.resume = _resume
	rows.edit = edit_step
	rows.tell = tell
	rows.moved = _mark_stale
	rows.line_more = func() -> String:
		return " The brief has changed since this episode was made; New episode uses it." if _brief_changed \
			and _episode.has(made_by.listed) else ""
	var things := _made("things")
	if things != null:
		reading.prop_sections.append(things)
	air = _made("air") as PropSection
	if air != null:
		reading.environment = func() -> PropSection: return air if bool(air.call(&"owns")) else null
	_inspector = _made("picked") as Node
	if _inspector != null:
		add_child(_inspector)
	_follow_panel()
	_build()
	_take_knobs(Settings.read(reading.section(), "knobs", {}))


# What its component's row says makes part [param named] of what it shows (`shown_by`: a script whose static `of(card)` does),
# null for none.
func _made(named: String) -> Object:
	var by: Dictionary = Registry.field(Components.REGISTRY, block_key, "shown_by", {})
	return (load(String(by[named])) as GDScript).call(&"of", self) if by.has(named) else null


# Looked at again as what it shows moves, never on a clock of its own at rest.
func _follow_panel() -> void:
	Director.frame_changed.connect(_frame_episode)
	Director.resolved_format_changed.connect(_frame_episode)
	Director.resolved_format_changed.connect(_owe)
	WorkWatch.follow(_owe)
	Settings.changed.connect(_owe.unbind(4))
	_doc.opened.connect(_on_opened)
	_doc.mode_changed.connect(func(sync: bool) -> void:
		if not sync:
			_fresh_show())
	_doc.written.connect(_owe)
	reading.source_edited.connect(func() -> void:
		_brief_changed = true
		_owe())
	reading.briefs_changed.connect(func() -> void:
		_brief_changed = true
		_owe())
	reading.persisted.connect(func() -> void: Settings.write(reading.section(), "knobs", _knobs.duplicate(true)))
	reading.episode_changed.connect(_owe)
	reading.testing_changed.connect(_owe.unbind(1))
	reading.things.changed.connect(_owe.unbind(3))
	if _text != null:
		_text.text_changed.connect(_owe)
	reading.came_up.connect(func() -> void:
		if _doc.is_sync() and not _has_block():
			_knobs = KNOBS.duplicate(true)
		_open_episode(), CONNECT_ONE_SHOT)


# Pinned as it enters the tree, before anything attaches: the stage is built on the first reading, with whatever format resolves
# then. A panel built by hand and freed leaves no pin behind.
func _enter_tree() -> void:
	if reading != null:
		Director.pin_format(shown_in(), self)


# What it is making stops - unless the note is being opened again, when the card it comes up with takes it up ([method
# ShowProducer.hand_over]).
func _exit_tree() -> void:
	if _producer != null and _producer.holder == self:
		if reading != null and reading.reopening:
			_producer.hand_over()
		else:
			_producer.stop()
	if reading != null:
		Director.unpin_format(self)


func _process(delta: float) -> void:
	if reading == null:
		set_process(false)
		return
	publish.wait(delta)
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY
	if _producer != null and _producer.holder == self:
		_producer.tick()
	take.look()
	chorus.look()
	versions.look()
	_refresh()
	# (a process that may not write takes nothing into the show)
	if not Settings.is_read_only():
		publish.seed_from_plan()
	set_process(making() or publish.waits > 0.0 or take.waits or versions.waits)


# Looked at at the next frame.
func _owe() -> void:
	_next = 0.0
	set_process(true)


# --- what the pieces ask of it --------------------------------------------------------------------------------------------

func open_episode() -> Episode:
	return _episode


func feed() -> EpisodeFeed:
	return _feed


func doc() -> DocSource:
	return _doc


## Field [param field] of the show's document, as it is written.
func line(field: String) -> String:
	return _doc.field(field).strip_edges() if _doc != null else ""


func show_title() -> String:
	var t := line("title")
	return t if not t.is_empty() else "Untitled show"


## Whether work is under way: a run going, or a job or a program out.
func making() -> bool:
	return _producer != null and (_producer.running or _producer.busy())


## What it hands the note's Pipeline card.
func pipeline() -> PipelineSection:
	return _section


func tell(text: String) -> void:
	if reading != null:
		reading.status(text)


func _mark_stale() -> void:
	if reading != null:
		reading.mark_stale()


func _touch() -> void:
	if reading != null:
		reading.touch()


## What the episode up now is shown in - before it has a plan, what the note's Format card says.
func shown_in() -> String:
	return String(_episode.fact("format")) if _episode != null and _episode.has(made_by.listed) else _note_format()


# What the note's Format card shows a show in now: one of this show's formats, its own where it names none of them.
func _note_format() -> String:
	var block: Variant = reading.block_now("format") if reading != null else {}
	var named := String((block as Dictionary).get("use", block_key)) if block is Dictionary else block_key
	return named if Format.mode_of(named) == block_key else block_key


## The reading's document [param d], for [param body]: the show's title and byline, and the episode as its set draws it - for an
## export's own reading, the one held for it.
func book(d: Dictionary, body: String) -> Dictionary:
	var held := not publish.pin.is_empty() and body.strip_edges() == String(publish.pin["body"])
	d["title"] = String(publish.pin["title"]) if held else show_title()
	d["byline"] = String(publish.pin["byline"]) if held else publish.byline_of(_episode)
	d[block_key] = publish.pin["doc"] if held else (drawn_from(_episode) if _episode != null else {})
	var block: Variant = reading.block_now("format") if reading != null else {}
	d["format"] = (block as Dictionary).duplicate(true) if block is Dictionary else {}
	return d


## Episode [param ep] as its set draws it: its `document`, and over it what its pipeline's `card` adds (`drawn_with`) of the take
## kept, where it was said from the script as it stands, how the show is paced, and the brief.
func drawn_from(ep: Episode) -> Dictionary:
	var out := ep.copied("document")
	var more := ep.read_with(made_by.card.get("drawn_with", {}),
		{"document_now": out, "brief_written": brief_written(_text.text if _text != null else ""),
		"take": ep.take_file() if ep.take_matches(take.sig()) else null, "tune": tune.duplicate(true) if not tune.is_empty()
			else null})
	for named: String in more:
		if more[named] != null:
			out[named] = more[named]
	return out


## Where the reading is: the episode's set, heard ([method ReadingBed.of]), as the gatherer its pipeline's `card` names (`bed`)
## makes it of the step that describes the set. One with no set gives way to the bed under it. The episode's chorus is heard over
## either ([method ChorusBank.under]).
class Bed extends ReadingBed:
	var card: EpisodesCard
	var _gave_way := false
	var _held := []
	var _place: ReadingBed.Place = null
	var _chorus_for := []
	var _chorus := {}

	func _init(of_card: EpisodesCard) -> void:
		card = of_card

	func of(export := false) -> ReadingBed.Place:
		var ep: Episode = card.publish.pin["episode"] if export and not card.publish.pin.is_empty() else card.open_episode()
		var own := place_of(ep)
		_gave_way = own.none() and under != null
		var place := under.of(export) if _gave_way else own
		return ChorusBank.under(place, chorus_of(ep), ep.dir, ep.seed, card.reading.crowd_mix, export,
			card.chorus.alone_levels()) if ep != null else place

	## What episode [param ep] keeps of its chorus ([method ChorusBank.said]), read again as it changes.
	func chorus_of(ep: Episode) -> Dictionary:
		var now := [ep.dir, EpisodeRows.stamp(ep.dir.path_join(ChorusBank.FILE)), EpisodeOwn.crowdless(ep.dir)]
		if now != _chorus_for:
			_chorus_for = now
			_chorus = ChorusBank.said(ep.dir)
			# its takes read on a worker now, so Play never waits on them
			ChorusBank.warm(_chorus, ep.dir, card.reading._sr)
		return _chorus

	## Where episode [param ep] is heard, worked out again as its set changes: the bed's step's place, else its `else`'s where the
	## episode has not made the first or it makes none (a city, heard from its distributions).
	func place_of(ep: Episode) -> ReadingBed.Place:
		var bed: Dictionary = card.made_by.card.get("bed", {})
		if ep == null or bed.is_empty():
			return ReadingBed.Place.new()
		var beds: Array = [bed] + ([bed["else"]] if bed.get("else") is Dictionary else [])
		var now := [ep.dir, ep.seed, EpisodeRows.stamp(ep.dir.path_join(EpisodeOwn.FILE)), EpisodeRows.stamp(ep.take_file()),
			Director.video_length]
		for b: Dictionary in beds:
			now.append(EpisodeRows.stamp(ep.file_of(String(b["step"]))) if ep.has(String(b["step"])) else 0)
		if now != _held:
			_held = now
			_place = ReadingBed.Place.new()
			var own: Variant = EpisodeOwn.held(ep.dir).get("rows")
			var take := HeardWave.wav_info(ep.take_file())
			# (the show's own length, where the note sets that: what is heard by the camera keeps the picture's own time, and is
			# cut where it is)
			var length := Director.video_length
			if length <= 0.0 and not take.is_empty():
				length = float(take.get("frames", 0)) / float(take["rate"])
			for b: Dictionary in beds:
				if not ep.has(String(b["step"])):
					continue
				var got: ReadingBed.Place = Pipeline.gathered(String(b["asks"]), [ep.read_json(String(b["step"])), ep.seed,
					own if own is Dictionary else {}, length])
				if not got.none():
					_place = got
					break
		return _place

	func level() -> float:
		return under.level() if _gave_way else SoundBed.LEVEL

	func gain_db() -> float:
		return under.gain_db() if under != null else 0.0


# --- the show's block -----------------------------------------------------------------------------------------------------

func capture() -> Dictionary:
	var out := _knobs.duplicate(true)
	if not publish.description.is_empty():
		out["description"] = publish.description
	if not tune.is_empty():
		out["tune"] = tune.duplicate(true)
	return out


## The block arrives at every read of the document, so the episode is opened again only where it names another: opening one reads
## the document again, and stops what is being made. Laid over the defaults, never over the knobs held: those may be the last
## show's.
func apply(block: Dictionary) -> void:
	var was := _knobs.duplicate(true)
	_knobs = KNOBS.duplicate(true)
	_take_knobs(block)
	publish.description = str(block.get("description", ""))
	tune = (block["tune"] as Dictionary).duplicate(true) if block.get("tune") is Dictionary else {}
	if _episode == null or _knobs != was:
		_open_episode()
	elif _pacing != null:
		_pacing.refresh()
	publish.fill(true)


func _take_knobs(from: Variant) -> void:
	if from is Dictionary and (from as Dictionary).has("show"):
		_knobs["show"] = String(from["show"])
	if from is Dictionary and (from as Dictionary).has("seed"):
		_knobs["seed"] = maxi(1, int(from["seed"])) if _held == 0 else _held


# A document with no block of this show's is a new show, and starts from the defaults; nothing is written into it until something
# is changed.
func _on_opened(_path: String) -> void:
	if not _has_block():
		_fresh_show()


func _fresh_show() -> void:
	_knobs = KNOBS.duplicate(true)
	publish.description = ""
	_open_episode()
	publish.fill(true)


func _has_block() -> bool:
	if _doc == null or not _doc.is_sync():
		return false
	var read: Variant = FrontMatter.read_block(FileAccess.get_file_as_string(_doc.doc_path())).get("data")
	return read is Dictionary and (read as Dictionary).get(block_key) is Dictionary


## What the show tells of number [param key] of its pacing: [param value], null for its row's own.
func set_tune(key: String, value: Variant) -> void:
	var kept: Variant = Pipeline.gathered(String(made_by.card["paced"]["keeps"]), [key, value]) if value != null else null
	if value != null and kept == null:
		return
	if value == null:
		tune.erase(key)
	else:
		tune[key] = kept
	_touch()
	tell("Paced for this show: the set is worked with it the next time it stands.")


## The rows the episode is paced by: those of what it uses, {} for none.
func pacing_rows() -> Dictionary:
	var paced: Dictionary = made_by.card.get("paced", {})
	if _episode == null or paced.is_empty() or not _episode.has(String(paced["step"])):
		return {}
	var now := _episode.dir + "|" + _episode.digest(String(paced["step"]))
	if now != _paced_of:
		_paced_of = now
		_paced = Pipeline.gathered(String(paced["asks"]), [_episode.read_json(String(paced["step"]))])
	return _paced


# What the producer works from, read fresh: the show's lines, what its pipeline takes from the brief (`given`), the voices and
# their deliveries, who writes and who paints, where to take the next episode, and what it is shown in.
func _spec() -> Dictionary:
	var body := Manuscript.strip_frontmatter(_doc.pull())
	var out := {"title": show_title(), "byline": line("byline"), "names": publish.names_of(null),
		"uploads_as": publish.uploads_as(), "hooks_as": publish.hooks_as(),
		"voices": reading.cast_names(), "seats": reading.cast_seats(), "said_word": reading.reader_said_word(),
		"deliveries": reading.delivery_told(), "direction": Direction.text_of(reading.block_now(Direction.KEY)),
			"format": _note_format(), "distributions": reading.many(),
			"by_hand": not Capabilities.missing_roles(["writer"]).is_empty(),
			"read_most": maxf(Director.video_length - Director.intro_hold - Director.outro_hold, 0.0)}
	for who: String in ["writer", "painter"]:
		var pick := Asking.who(who)
		out.merge({who: pick["agent"], who + "_model": pick["model"], who + "_effort": pick["effort"]})
	# (a brief is read the same with none open)
	var ep := _episode if _episode != null else Episode.open("", 0, block_key)
	out.merge(ep.read_with(made_by.card.get("given", {}), {"brief_written": brief_written(body)}))
	return out


## The brief as the show's agents are handed it: the note's own words [param own], then each copy beside the note read as a
## brief, under its title ([method NoteCopies.brief_with]).
func brief_written(own: String) -> String:
	if reading == null or reading.note_path.is_empty():
		return own
	return NoteCopies.brief_with(own, NoteCopies.briefs_of(reading.note_path, reading.copies_block()))


# --- the episodes ---------------------------------------------------------------------------------------------------------

func _build() -> void:
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	add_child(_list)
	_copies.offer("Episode",
		("A new episode: a fresh seed and a new plan, made when you press Generate, or a part at a time with ⟳ "
		+ "on the Pipeline card."), _new_episode)
	if made_by.card.has("paced"):
		_pacing = OfferedForm.new(made_by.card["paced"]["head"], pacing_rows, func() -> Dictionary: return tune.duplicate(), set_tune)
		_copies.own.options.add_child(_pacing)
	if made_by.card.has("says"):
		reading.writer().counted = _counted
	_copies.chose.connect(_mark_open)
	_copies.leave()
	_copies.own.open = false
	tree_entered.connect(func() -> void: Transport.offer_timeline(self, 3, _toggle_dock, _docked,
		"The episode's timeline: its beats, each act in the lane of the thing it works, each cue where it is said - and one inspector for what is picked."))
	tree_exiting.connect(func() -> void: Transport.withdraw_timeline(self))
	_section = MadeSteps.of("Episode", rows.step_rows, rows, self)


# What the pipeline counts in the brief, for the line of the show's own entry, "" for nothing.
func _counted() -> String:
	var said := String(_episode.read_with({"said": made_by.card["says"]},
		{"brief_written": brief_written(_text.text)})["said"]).strip_edges() if _episode != null else ""
	_copies.own.line_label.tooltip_text = Rules.say(String(made_by.card["tip"])) if not said.is_empty() else ""
	return said


# The folder its episodes are kept in: the title's, until the first is made, then fixed in the document - renaming the show must
# not lose them, and a new one is not keyed by the title it had as it was opened.
func _show_key() -> String:
	var fixed := String(_knobs["show"])
	return fixed if not fixed.is_empty() else Manuscript.slug(show_title())


## Episode [param seed] opened and kept open, whichever the note says at each read of it: for a process that writes no note
## ([StillTaker]).
func hold_episode(seed: int) -> void:
	_held = seed
	_go_to(seed)


func _go_to(seed: int) -> void:
	_opens_script = false
	_copies.leave()
	_knobs["seed"] = seed
	_touch()
	_open_episode()


# The episode its knobs name, made or not, opened, and what is making it taken up ([method ShowProducer.of]). What was being made
# of the one left stops.
func _open_episode() -> void:
	if _list == null:
		return
	var ep := Episode.open(_show_key(), int(_knobs["seed"]), block_key)
	ep.meant = _note_format()
	if making() and (_episode == null or _episode.dir != ep.dir):
		_producer.stop()
	take.leave(ep.dir)
	chorus.leave(ep.dir)
	versions.leave(ep.dir)
	reading.episode_left(_feed)
	publish.keep_description()      # (one still waiting was typed under the episode left)
	_episode = ep
	if not Settings.is_read_only():
		_episode.adopt()
	_feed = _feed_of(_episode)
	_producer = ShowProducer.of(_episode)
	_producer.holder = self
	rows.show(_episode, _producer)
	_frame_episode()
	FileWatch.unwatch("", self)
	if is_inside_tree():
		Director.pin_format(shown_in(), self)
	_brief_changed = false
	_fill_list()
	publish.fill(true)
	_mark_stale()
	_episode_moved()


func _feed_of(ep: Episode) -> MadeFeed:
	return MadeFeed.new(ep, hand, doc, func() -> String: return publish.description, func() -> void: publish.refresh())


# The frame the episode's pages are painted for, told to the one shown and to the one its producer makes, which may be another of
# it.
func _frame_episode() -> void:
	if _episode == null:
		return
	var frame := Director.resolved_frame()
	_episode.frame = frame
	if _producer != null and _producer.made is Episode:
		_producer.made.frame = frame


# The episode shown moved - opened, or files of it changed on the disk, those of one look together: the cameras its set is seen
# through registered, before anything plays, and the cards that show what it holds told.
func _episode_moved() -> void:
	_moving = false
	for step: String in _episode.steps() + (made_by.card.get("read_from", []) as Array):
		FileWatch.watch(_episode.file_of(step), self, _episode_file.bind(step))
	# (its own settings changed by another program - an agent, an editor - taken up as they are; never the cards' own writes)
	FileWatch.watch(_episode.dir.path_join(EpisodeOwn.FILE), self, func(_p: String) -> void:
		if EpisodeOwn.from_outside(_episode.dir) and not _moving:
			_moving = true
			_episode_moved.call_deferred())
	if made_by.card.has("cameras"):
		Director.see_cameras(PackedStringArray(DataPath.strings(_episode.fact(String(made_by.card["cameras"])))))
	if made_by.card.has("shots"):
		Director.see_shots(Cuts.filmed(DataPath.record(_episode.fact(String(made_by.card["shots"]))), _episode.seed,
			_episode.dir))
	if _pacing != null:
		_pacing.refresh()
	if reading != null and is_instance_valid(reading):
		reading.episode_changed.emit()


func _episode_file(_path: String, step: String) -> void:
	_follow_live(step)
	if not _moving:
		_moving = true
		_episode_moved.call_deferred()


# What the playing show follows as [param step] changes: the pipeline's `card` `live`, each a name of the episode's.
func _follow_live(step: String) -> void:
	var what := {}
	for named: String in (made_by.card.get("live", {}) as Dictionary).get(step, []):
		what[named] = _episode.fact(named)
	if not what.is_empty():
		hand.live.call(what)


# The list drawn again: its episodes newest first (a seed says nothing of when its episode was made), the open one first where it
# is not made yet.
func _fill_list() -> void:
	NameRows.settle(_list)
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var now := int(_knobs["seed"])
	var listed: Array = []
	for h: Dictionary in Episode.history(_show_key(), block_key):
		listed.append([int(h["seed"]), String((h["plan"] as Dictionary).get("episode_title",
			Direction.opening(String(h.get("direction", "")))))])
	if not listed.any(func(e: Array) -> bool: return int(e[0]) == now):
		listed.push_front([now, ""])
	for e: Array in listed:
		_list.add_child(_episode_entry(int(e[0]), String(e[1])))
	_listed_as = _drawn_from()
	_exported_as = _exported_dir()


# What the open episode's entry is drawn from, so it is drawn again as that changes: its folder, the file its title is in and its
# script. Stamps only: it is asked four times a second while something is made.
func _drawn_from() -> Array:
	if _episode == null:
		return []
	var out := [_episode.dir, EpisodeRows.stamp(_episode.dir.path_join(made_by.file_named(made_by.listed))),
		EpisodeRows.stamp(_episode.file_of("script")), EpisodeRows.stamp(_episode.dir.path_join(ChorusBank.FILE))]
	for step in _used_steps():
		out.append(EpisodeRows.stamp(_episode.file_of(step)))
	return out


# The steps whose making its entry shows.
func _used_steps() -> PackedStringArray:
	var out := PackedStringArray()
	for part: Variant in made_by.card.get("used", []):
		for read: Variant in (part as Dictionary).get("with", []):
			if read is Dictionary and (read as Dictionary).has("of"):
				out.append(String((read as Dictionary)["of"]))
	return out


# The folder of the episode being exported, "" for none: its entry's × stands grayed.
func _exported_dir() -> String:
	return (publish.pin["episode"] as Episode).dir if not publish.pin.is_empty() else ""


# The open episode's entry drawn again where it is listed, the list whole where it is not.
func _redraw_open() -> void:
	_listed_as = _drawn_from()
	for c in _list.get_children():
		if int(c.get_meta("seed", -1)) == _episode.seed:
			if NameRows.typed_in(_list) != null:
				_label(c as EntryCard)          # (never drawn again under the hand typing)
				return
			var e := _episode_entry(_episode.seed, "" if _episode.has(made_by.listed) else String(c.get_meta("title")))
			_list.add_child(e)
			_list.move_child(e, c.get_index())
			_list.remove_child(c)
			c.queue_free()
			return
	_fill_list()


# Episode [param seed]'s entry, called [param title] (its plan's; the open one's as it stands), the open one selected unless a
# copy is. A click on another opens that episode, one on the one selected its script; its × puts it in the trash.
func _episode_entry(seed: int, title: String) -> EntryCard:
	var here := _is_open(seed)
	var dir := Episode.folder(_show_key(), seed)
	var e := EntryCard.new(title, "#%d" % seed, ("The episode open now. " if here else "")
		+ "Click to select it, again for its script: every word, and each mark saying what it is, to edit or talk over with a writer.")
	e.name = "Episode%d" % seed
	e.set_meta("seed", seed)
	e.set_meta("title", title)
	CopiesList.mark(e, "episode")
	e.selected = here and not _copies.chosen()
	_label(e)
	if DirAccess.dir_exists_absolute(dir):
		var off := "It is being exported - delete it once the export is done." if _exported_dir() == dir else ""
		e.set_remove(_delete_seed.bind(seed), ("Delete this episode: everything made of it goes to the system trash (restore it "
			+ "from there). Exported videos and the show's other episodes are not touched."), off, "Delete?")
	if here or seed == _folding:
		var ep := _episode if here else Episode.open(_show_key(), seed, block_key)
		if ep.has(made_by.listed):
			e.fill_on_open(_fill_entry.bind(e, ep))
			e.open = e.selected or seed == _folding
		elif here:
			e.fill_on_open(func() -> void: e.options.add_child(Controls.button("Write it yourself", BY_HAND, begin_by_hand)))
			e.open = e.selected
	e.on_select = _select.bind(seed)
	e.on_open = open_script
	return e


func _is_open(seed: int) -> bool:
	return _episode != null and seed == _episode.seed


# Entry [param e] said as its episode stands: its title, its seed and how many words its script has, and that it is the one open
# where a copy is selected.
func _label(e: EntryCard) -> void:
	var seed := int(e.get_meta("seed"))
	var here := _is_open(seed)
	var titled := String(_episode.fact("titled")) if here else ""
	var title := titled if not titled.is_empty() else String(e.get_meta("title"))
	var dir := Episode.folder(_show_key(), seed)
	var script := dir.path_join(made_by.file_named("script"))
	var said := "no script yet" if DirAccess.dir_exists_absolute(dir) else "nothing made yet"
	if FileAccess.file_exists(script):
		var n := Manuscript.word_count(FileAccess.get_file_as_string(script))
		said = "%d word%s" % [n, "" if n == 1 else "s"]
	# (one with no script yet: the direction it is to be made from, once it has one)
	var told := dir.path_join(made_by.file_named("direction"))
	e.set_file(script if FileAccess.file_exists(script) else told if FileAccess.file_exists(told) else "")
	e.name_label.text = title if not title.is_empty() else "Not made yet"
	e.line_label.text = "#%d · %s%s" % [seed, said, " · open now" if here and not e.selected else ""]


# What the entry of episode [param ep] shows once open: its title and its hook, each written into its plan.
func _fill_entry(e: EntryCard, ep: Episode) -> void:
	var names := NameRows.new({"episode": {"label": "Title", "tip": ScriptWriter.tip_of("episode")},
		"hook": {"label": "Hook", "tip": ScriptWriter.tip_of("hook")}},
		func(key: String) -> String: return String(ep.fact("titled" if key == "episode" else "hooked")),
		func(key: String, text: String) -> String:
			_owe()
			return publish.name_episode(ep, text) if key == "episode" else publish.hook_episode(ep, text))
	names.refused.connect(func(why: String) -> void: _doc.tell("⚠  " + why))
	e.options.add_child(names)
	e.options.add_child(UsedList.new(_used(ep)))


# How episode [param ep] was made: every part its pipeline's `card` names ([Used]), read off what its steps kept.
func _used(ep: Episode) -> Array[Used]:
	var out: Array[Used] = []
	var own: Variant = EpisodeOwn.read(ep.dir).get("rows")
	var handed := {"crowd_mix": reading.crowd_mix(), "own": own if own is Dictionary else {}}
	for part: Variant in made_by.card.get("used", []):
		var got: Variant = ep.read_with({"part": part}, handed)["part"]
		if got is Array:
			out.append_array(got as Array)
	return out


# The crowd episode [param ep] is heard in, "" for none ([method Crowd.heard]).
func _crowd_heard(ep: Episode) -> String:
	if ep != null and EpisodeOwn.crowdless(ep.dir):
		return ""
	var kept: Variant = ep.read_json(ChorusBank.STEP) if ep != null else null
	return Crowd.heard(kept if kept is Dictionary else {}, reading.crowd_mix())


# Episode [param seed] selected, opened where another is.
func _select(seed: int) -> void:
	NameRows.settle(_list)
	if _is_open(seed):
		_copies.leave()
		_mark_open()
		return
	_folding = _episode.seed
	_go_to(seed)
	await CopiesList.fold(_list)
	_folding = 0


# The open episode's entry selected, or not while a copy is.
func _mark_open() -> void:
	NameRows.settle(_list)
	for c in _list.get_children():
		var e := c as EntryCard
		e.selected = _is_open(int(e.get_meta("seed"))) and not _copies.chosen()
		e.open = e.open or (e.selected and e.opens())
		_label(e)
	CopiesList.fold(_list)


# Episode [param seed] to the trash: the open one, or another of the show's.
func _delete_seed(seed: int) -> void:
	if _episode != null and _episode.seed == seed:
		_delete_episode(_episode)
	else:
		_delete_episode(Episode.open(_show_key(), seed, block_key))


# A seed from the system's own randomness, and kept: what it draws is nobody's choice, and is drawn the same again.
func _new_episode() -> void:
	var used := Episode.history(_show_key(), block_key).map(func(h: Dictionary) -> int: return int(h["seed"]))
	var seed := Listed.true_seed()
	while used.has(seed):
		seed = Listed.true_seed()
	_go_to(seed)


# What is making it stops, and a reading of it; its folder goes to the trash, and the newest left opens, or a fresh seed where
# none is.
func _delete_episode(ep: Episode) -> void:
	if ep == null or publish.exporting(ep):
		return
	var open := _episode != null and _episode.dir == ep.dir
	if open:
		_producer.stop()
		take.leave()
		chorus.leave()
		versions.leave()
	reading.episode_left(_feed_of(ep))
	if reading.episode_shown() == ep.dir:
		reading.stop_speaking()
	var err := ep.trash()
	if not err.is_empty():
		tell("Could not delete episode #%d: %s" % [ep.seed, err])
		return
	print("ghost: %s - episode %s #%d moved to the trash" % [block_key, ep.show, ep.seed])
	if open:
		var left := Episode.history(_show_key(), block_key)
		_go_to(int((left[0] as Dictionary)["seed"]) if not left.is_empty() else Listed.true_seed())
	else:
		_fill_list()
	tell("Episode #%d is in the system trash." % ep.seed)


func _refresh() -> void:
	if _episode == null or _list == null:
		return
	if _opens_script and not making():
		_opens_script = false
		open_script()
	if _exported_dir() != _exported_as:
		_fill_list()
	elif _drawn_from() != _listed_as:
		_redraw_open()
	publish.fill()


# --- making ---------------------------------------------------------------------------------------------------------------

# [param steps] made, all that is missing for none ([method ShowProducer.begin]). A run keeps what it began with; a request made
# meanwhile joins it.
func _run(steps: Array, remake := false, note := "", follow := false, part := 0, by_hand := false) -> void:
	if _episode == null:
		return
	if Settings.is_read_only():
		_section.tell("This session is read-only (a render or a probe) - nothing is generated here.")
		return
	if steps.is_empty():
		take.allow()
		versions.allow()
	if String(_knobs["show"]).is_empty():
		_knobs["show"] = _show_key()
		_touch()
		_open_episode()
	if not making():
		_producer.spec = _spec()
		if by_hand:
			_producer.spec["by_hand"] = true
		_brief_changed = false
	_producer.begin(steps, remake, note, follow, part)
	var refused := _producer.error_of("direction")
	if not refused.is_empty():
		_section.tell(refused)


func _resume(step: String) -> void:
	if _producer == null or Settings.is_read_only():
		return
	_producer.spec = _spec()
	var err := _producer.asker.resume(step)
	if not err.is_empty():
		_section.tell(err)
	_mark_stale()


# --- changed by hand ------------------------------------------------------------------------------------------------------

func _landed(step: String, err: String) -> void:
	if not err.is_empty():
		tell("Could not change it: " + err)
	else:
		_follow_live(step)
		_mark_stale()
	if _docked():
		_dock.say("Could not change it: " + err if not err.is_empty() else "")
		if err.is_empty():
			_dock.reload(_episode.copied("timeline"))


## The open episode begun by the person writing it, nobody asked: what stands in place of its plan and its set ([method
## ShowProducer.standing]), and what is worked out from them - its script, a silence to write over, opened as it lands.
func begin_by_hand() -> void:
	if _episode == null or making() or Settings.is_read_only():
		return
	# (a show's first episode is numbered as every show's is until something is made of it: what is drawn is this one's alone)
	if _episode.seed == int(KNOBS["seed"]) and not _episode.has(made_by.listed):
		_new_episode()
	_opens_script = true
	_run(_producer.standing(), false, "", false, 0, true)


## The episode's script, read and edited: what a click on its entry, once it is the open one, and its row's ✎ open.
func open_script() -> void:
	if _episode == null or not _episode.has("script"):
		tell("This episode has no script yet: Generate makes it.")
		return
	var parts := Format.parts_of(shown_in())
	if _script_window != null and _script_window.parts != parts:
		_script_window.queue_free()
		_script_window = null
	if _script_window == null:
		_script_window = MadeText.new("script", parts)
		_script_window.saved = func() -> void:
			_mark_stale()
			tell("The script is saved: its words are yours, and each picture changed waits for Generate.")
		add_child(_script_window)
	_script_window.open_on(_episode, _producer, self)


func _on_renamed() -> void:
	_mark_stale()
	if _script_window != null and _script_window.visible and _episode != null:
		_script_window.open_on(_episode, _producer, self)


## What made [param step], opened to be changed as its row says it can be (`changed`), at [param find] in it.
func edit_step(step: String, find := "") -> void:
	if _episode == null:
		return
	var kind := String(made_by.said(step, "changed", ""))
	if kind == "script":
		open_script()
	elif kind == "picture":
		_pick_picture(step)
	elif _episode.read_with({"rowed": made_by.said(step, "rowed")}, {})["rowed"] == true:
		_edit_rows(step)
	else:
		_edit_source(step, kind == "data", find)


# Its words, or its data as JSON, with every version there has been, and its maker asked again with a note.
func _edit_source(step: String, data: bool, find: String) -> void:
	if _source_window == null:
		_source_window = SourceWindow.new()
	var w := _source_window
	var ep := _episode
	var read := func() -> String: return JSON.stringify(ep.read_json(step), "\t") if data else ep.read_text(step)
	w.versions = func() -> PackedStringArray: return PackedStringArray(ep.versions(step).map(_version_said))
	w.restore = func(i: int) -> String:
		var err := ep.restore(step, i)
		hand.land(step, err)
		return err
	var maker := made_by.by_of(step)
	w.ask_who = "the " + maker if not maker.is_empty() else ""
	w.ask = Callable() if maker.is_empty() else func(note: String) -> String:
		_run([step] + (made_by.said(step, "brings", []) as Array), true, note)
		_mark_stale()
		return ""
	w.reread = read
	w.notes = Callable() if made_by.said(step, "noted") == null else func() -> PackedStringArray:
		return PackedStringArray(DataPath.strings(ep.read_with({"noted": made_by.said(step, "noted")}, {})["noted"]))
	w.take = func(text: String) -> String:
		if not data:
			return hand.change(step, func() -> String: return ep.write_text(step, text.strip_edges()))
		var j := JSON.new()
		if j.parse(text) != OK:
			return "it is not JSON: %s (line %d)" % [j.get_error_message(), j.get_error_line()]
		if not (j.data is Dictionary):
			return "it must be a map, as it was"
		return hand.change(step, func() -> String: return ep.write_json(step, j.data))
	w.open_on(rows.named(step), String(read.call()), self)
	if not find.is_empty():
		w.find_text(find)


static func _version_said(v: Dictionary) -> String:
	var by := String(v.get("by", ""))
	var at := int(v.get("at", 0))
	return ("yours" if by == "hand" else ("made by the " + by if not by.is_empty() else "as it was")) \
		+ (", " + Time.get_datetime_string_from_unix_time(at, true).substr(5, 11) if at > 0 else "")


# A step whose elements are rows ([DesignWindow]), in the beats its passages name; worked out again from them at once.
func _edit_rows(step: String) -> void:
	if _design_window == null:
		_design_window = DesignWindow.new()
	var said: Array = made_by.card.get("passages", [])
	var beats := _episode.steps().filter(func(s: String) -> bool: return StepPlan.row_of(s, made_by.rows) in said).map(
		func(s: String) -> String: return str(StepPlan.k_of(s)))
	_design_window.take = func(of: Dictionary) -> String:
		var err := hand.change(step, func() -> String: return _episode.write_json(step, of))
		var after := (made_by.said(step, "worked_out", []) as Array).filter(func(s: String) -> bool:
			return _episode.has(s) and not _episode.kept(s))
		if err.is_empty() and not after.is_empty() and not making():
			_run(after, true)
		return err
	_design_window.open_on(_episode.read_json(step), beats, self)


func _pick_picture(step: String) -> void:
	var fd := FileDialog.new()
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Pictures"])
	fd.title = "A picture for %s" % rows.named(step)
	fd.file_selected.connect(func(path: String) -> void:
		if hand.picture(step, path).is_empty():
			tell("%s is your picture now." % rows.named(step))
		fd.queue_free())
	fd.canceled.connect(fd.queue_free)
	add_child(fd)
	fd.popup_centered_ratio(0.6)


# --- the timeline ---------------------------------------------------------------------------------------------------------

# What was picked, shown where it is changed: a step in its window, anything on the set in the timeline's inspector.
func _show_picked(what: Dictionary) -> void:
	if what.has("step"):
		edit_step(String(what["step"]), String(what.get("find", "")))
		return
	var dock := open_dock()
	if dock != null:
		dock.inspect(what)


func _docked() -> bool:
	return _dock != null and is_instance_valid(_dock)


func _toggle_dock() -> void:
	if _docked():
		close_dock()
	else:
		open_dock()


## The episode's timeline, docked under the show: its beats, acts and cues as its files have them, and what is picked shown to be
## changed. Null without an episode.
func open_dock() -> TimelineDock:
	if _docked() or _episode == null:
		return _dock
	_dock = TimelineDock.new()
	var titled := String(_episode.fact("titled"))
	_dock.open(_episode.copied("timeline"), titled if not titled.is_empty() else "Episode")
	_dock.closed.connect(close_dock)
	if _inspector != null:
		_inspector.set("dock", _dock)
		_dock.edit = Callable(_inspector, &"timed")
		_dock.inspector = Callable(_inspector, &"show_in")
	_dock.undo = func() -> String:
		var took := hand.undo()
		if String(took["error"]).is_empty():
			tell("Taken back: %s as it was." % rows.named(String(took["step"])))
		return took["error"]
	# (a kept take carries its intro as held silence, and the timeline begins at the first word)
	var begins := func() -> float: return Spectrum.lead_in if reading.take_playing() else 0.0
	_dock.clock = func() -> float: return Spectrum.scrub_position() - float(begins.call()) if Spectrum.timed() else -1.0
	_dock.seek = func(t: float) -> void: Spectrum.seek(t + float(begins.call()))
	add_child(_dock)
	return _dock


func close_dock() -> void:
	if _inspector != null:
		_inspector.call(&"close")
	if _docked():
		_dock.queue_free()
	_dock = null
