extends VBoxContainer
class_name SetRows

## SetRows - the Format card's own rows of a format whose set's things are played by makes (the part `set`, [constant
## FormatPart.PARTS]): what the format is, and behind it what a note makes for that set, each kept on the card's generic rows
## ([PartRows]) and handed to the panel where it belongs - its things on the Props card ([SetRoles]), the sounds its hands make on
## the Sound card ([EpisodeSounds]), and every step on the Pipeline card, the rows of data/pipelines/studio.json ([Pipeline],
## [MadeSteps]).
##
## THE STEPS ARE THE FILE'S: a thing for each the set has, the head's phrases where hands work in it, and each sound their acts
## call, made once the things it is done on are designed. A thing is designed by an agent ([SetMakes]), the phrases too
## ([HeadPhrases]), a sound made here from its acts' motion ([HandsHeard]). Generate designs what is not designed, and once
## nothing is wanting makes the sounds.
##
## AN EXPORT PLAYS ONLY WHAT IS MADE, and is held while a sound is still being made ([method made_blocked]).
##
## Test: tests/studio/studio_live_check.gd, tests/world/episode_locks_check.gd, tests/world/kept_plan_check.gd.

## The steps of a set with makes (data/pipelines/).
const STEPS := "studio"

var makes: SetMakes
var moves: SetMoves
var head: HeadPhrases
var hands: HandsHeard
var sounds: EpisodeSounds
var props: SetRoles

var _rows: PartRows                     # the Format card's generic rows (built alone: its own)
var _panel: ReadingPanel = null
var _section: MadeSteps
var _steps := Episode.open("", 0, STEPS)


static func for_note(ctx: Dictionary) -> SetRows:
	var card := SetRows.new()
	card._take(ctx)
	return card


func _take(ctx: Dictionary) -> void:
	var key := String(ctx.get("format", STEPS))
	var path := String(ctx.get("path", ""))
	var folder := String(ctx.get("folder", ""))
	var title := FrontMatter.field_of(FileAccess.get_file_as_string(path), "title") if not path.is_empty() else ""
	var show := "%s%s" % [(title + ": ") if not title.is_empty() else "", Registry.blurb(Format.REGISTRY, key)]
	_panel = ctx.get("workspace") as ReadingPanel
	_rows = PartRows.or_own(ctx.get("parts_rows") as PartRows, key, self)
	makes = SetMakes.new(key, _rows, _panel, show)
	moves = SetMoves.new(makes)
	hands = HandsHeard.new(makes, moves)
	sounds = EpisodeSounds.new(hands, folder)
	head = HeadPhrases.new(HeadBank.key_of(ctx.get("blocks", {}) if ctx.get("blocks") is Dictionary else {}, path), show)
	props = SetRoles.new(makes, moves, folder)
	_section = MadeSteps.of(makes.place_title(), _steps.pipeline.grouped(), self)
	add_child(hands)
	hands.folder_read.connect(_read_adds)
	sounds.told_of.connect(_section.tell)
	head.designed_now.connect(func() -> void:
		if _panel != null and is_instance_valid(_panel):
			_panel.touch())
	_rows.episode_taken.connect(func() -> void:
		makes.errors.clear()
		_retake())
	_rows.value_changed.connect(func(part: String, _field: String, _was: Variant) -> void:
		if part in ["set", "hands"]:
			_hold())
	_hold()
	if _panel != null:
		_panel.prop_sections.append(props)
		_panel.sound_sections.append(sounds)
	var about := String(Registry.field(Format.REGISTRY, key, "about", ""))
	if not about.is_empty():
		var said := Label.new()
		said.text = about
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.custom_minimum_size = Vector2(240, 0)
		add_child(said)


# --- what the note keeps ---------------------------------------------------------------------------------------------------

## What it keeps in the Format card's block: nothing - the generic rows keep it (built alone, its own rows').
func capture() -> Dictionary:
	return _rows.capture() if _rows.get_parent() == self else {}


## ...and back (built alone, taken by its own rows, [method PartRows.apply]).
func apply(cfg: Dictionary) -> void:
	if _rows.get_parent() == self:
		_rows.apply(cfg)
	_retake()


# The rows taken again: the block read, or another episode up.
func _retake() -> void:
	moves.read_again()
	makes.hold()
	hands.retake()
	props.bump()


func _read_adds(dir: String) -> void:
	makes.read_adds(dir)
	props.bump()


func _hold() -> void:
	makes.hold()
	hands.hold()


# --- its steps, as [MadeSteps] asks of them ----------------------------------------------------------------------------------

## What it hands the note's Pipeline card.
func pipeline() -> PipelineSection:
	return _section


# The pipeline asked of the set as it is now: its things, its sounds, and whether hands work in it.
func _told() -> Episode:
	_steps.given = {"things": makes.set_roles(), "sounds": sounds.names(), "hands": hands.has_hands()}
	return _steps


func made_steps() -> Array:
	return _told().steps()


func made_needs(step: String) -> Array:
	return _told().needs(step)


func made_tick() -> void:
	hands.ask_due()


func step_row(step: String, r: PipelineRow) -> void:
	match StepPlan.row_of(step, _steps.pipeline.rows):
		"head":
			head.tell(r)
		"thing:K":
			_thing_row(_of(step), r)
		"sound:K":
			_sound_row(_of(step), r)


func step_redo(step: String) -> void:
	match StepPlan.row_of(step, _steps.pipeline.rows):
		"head":
			head.design()
		"thing:K":
			makes.design(_of(step), makes.designed(_of(step)))
		"sound:K":
			sounds.another(_of(step))


# Which one of its row a step is: what stands for its K.
static func _of(step: String) -> String:
	return step.substr(step.find(":") + 1)


# A sound: made, being made, failed, waiting for its plan or the episode's voice - or carried unlocked, to make again.
func _sound_row(cls: String, r: PipelineRow) -> void:
	var line := sounds.line_of(cls)
	var planned := not sounds.windows_of(cls).is_empty()
	r.label = cls
	r.state = sounds.state_of(cls)
	r.open = planned
	if r.state == "failed":
		r.said = sounds.why_of(cls)
	elif _rows.to_replace(SoundClasses.LOCK + cls, true):
		r.said = "from %s, unlocked: Generate makes another of it for this episode where an act calls it, else takes it off (lock it on the Sound card to keep it)" \
			% makes.carried_from()
	elif r.state == "queued" and not hands.said():
		r.said = "waits for the episode's voice: its calls are made where their words are said - %s" % line
	elif r.state == "queued" and not planned:
		r.said = "being planned on the set as it stands - %s" % line
	else:
		r.said = line


# A thing of the set's: designed, being designed, failed, or not designed yet - or carried unlocked, to design again.
func _thing_row(role: String, r: PipelineRow) -> void:
	var made := makes.designed(role)
	var row: Dictionary = PropMakes.ROLES[PropMakes.role_of_key(role)]
	var running: Dictionary = Designing.running.get(makes.design_key(role), {})
	r.label = PropMakes.name_of(PropMakes.role_of_key(role), makes.make_of(role)) if made else String(row["label"])
	r.vars = {"made": made, "place": makes.place()}
	r.on_card = "props"
	r.entry = role
	# (what was asked for, in the plan's words; the role's blurb is its designer's brief)
	var words := makes.asked_words(role)
	r.about = words if not words.is_empty() else String(row["blurb"])
	r.state = "missing"
	if not running.is_empty():
		r.state = "running"
		r.said = String(running.get("line", ""))
	elif makes.errors.has(role):
		r.state = "failed"
		r.said = String(makes.errors[role])
	elif makes.to_replace(role):
		r.state = "stale"
		r.said = "Carried from %s. Generate designs another." % makes.carried_from()
		r.tip = "Lock it on the Props card to keep this one."
	elif makes.to_drop(role):
		r.state = "left_over"
		r.said = "Carried from %s, not in this one's plan. Generate takes it off." % makes.carried_from()
		r.tip = "Lock it on the Props card to keep it here."
	elif makes.unplaced(role):
		r.state = "unplaced"
		r.said = "In the plan, and nowhere in the place."
	elif makes.adds.has(role):
		r.said = "In the plan. Generate designs it."
	elif made:
		r.state = "made"
	else:
		r.said = String(row["blurb"])


# The sounds the acts call that are not made.
func _unmade() -> int:
	return sounds.called().filter(func(c: Variant) -> bool: return sounds.state_of(String(c)) != "made").size()


# The things still to be designed, one carried unlocked among them.
func _wanting() -> Array:
	return makes.set_roles().filter(func(r: Variant) -> bool: return makes.to_replace(String(r)) or not makes.designed(String(r)))


func made_line() -> String:
	var all := makes.set_roles().size()
	var called := sounds.called().size()
	var out := "%d of %d things designed" % [all - _wanting().size(), all]
	var out_of_it := makes.set_roles().filter(func(r: Variant) -> bool: return makes.unplaced(String(r))).size()
	if out_of_it > 0:
		out += ", %d nowhere in the place" % out_of_it
	return out if hands.keys.is_empty() else "%s, %d of %d sounds made" % [out, called - _unmade(), called]


## Generate: the script as it is now, its acts planned at once (a script written since is made into sounds in this same press);
## the head's phrases and the things first, each by an agent, and once no thing is wanting the sounds not made - each sound
## carried unlocked made anew or taken off ([method EpisodeSounds.anew]).
func made_generate() -> void:
	hands.read_now()
	makes.drop_unasked()
	makes.read_adds(hands.folder())
	sounds.anew()
	if hands.has_hands() and not head.designed():
		head.design()
	var asked := false
	for role: String in _wanting():
		if not Designing.running.has(makes.design_key(role)):
			asked = true
			makes.design(role, makes.to_replace(role))
	if not asked:
		hands.maker.ask_missing()


func made_busy() -> bool:
	return head.busy() or hands.planning() or hands.maker.busy() \
		or makes.set_roles().any(func(r: Variant) -> bool: return Designing.running.has(makes.design_key(String(r))))


func made_blocked() -> String:
	if hands.place_waits():
		return "%s's things were moved: their sounds are made again on where they stand once the show plays - press Play or Generate" % makes.place()
	var waiting := _unmade()
	if waiting > 0 or hands.maker.busy() or hands.planning():
		return "%s's sounds are still being made (%d waiting): an export plays only what is made - wait for the Pipeline's rows for them, or press Generate" % [makes.place(), waiting]
	return ""


func made_missing() -> bool:
	return hands.place_waits() or hands.has_hands() and not head.designed() or not _wanting().is_empty() or _unmade() > 0 \
		or hands.has_hands() and hands.keys.is_empty() and hands.written()


## Regenerate: each thing designed for the episode and not kept by its padlock. The sounds follow by themselves: they are made
## from how a thing is worked.
func made_remakes() -> Array:
	return [] if Settings.is_read_only() else made_steps().filter(func(s: String) -> bool:
		return StepPlan.row_of(s, _steps.pipeline.rows) == "thing:K" and makes.designed(_of(s)) and not makes.locked(_of(s)))


func made_stop() -> void:
	for role: Variant in makes.set_roles():
		if Designing.running.has(makes.design_key(String(role))):
			Designing.stop(makes.design_key(String(role)))
	head.stop()
	hands.maker.stop()
