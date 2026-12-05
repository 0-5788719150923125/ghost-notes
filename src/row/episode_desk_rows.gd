extends VBoxContainer
class_name EpisodeDeskRows

## EpisodeDeskRows - the Desk's own rows on the Format card: a table show's episodes at the desk ([EpisodeDeskPart];
## next/desk.md). They are the Letter's desk rows ([DeskRows]): which desk by number, its light, what is on it (ticked on the
## Props card, [DeskProps]) and the index cards' words, on the Format card's generic rows ([PartRows]). Every episode shown at
## the desk is dressed so; a number of 0 is each episode's own, the desk up now placed from the episode's number ([method
## EpisodeFeed.seed]). Changed while an episode plays, the desk is dressed again at once.
##
## WHAT IS ON THE DESK IS EACH EPISODE'S OWN ([EpisodeOwn], the format's `episode_own`), how each thing is turned, placed and
## sized with it: a new episode begins with the desk of the one before, its number with it; a thing a role plays that was carried
## unlocked is designed anew by an agent on Generate (its [method pipeline] section, [RoleDesign]), and the make it designs plays
## it in this episode, laid out by the desk again.

## How often the rows look at which episode is up (seconds): the desk they show is its own while the number is 0.
const LOOK_EVERY := 0.5

## Its format, by key in [constant Format.REGISTRY].
const FORMAT_KEY := "desk"
var _desk: DeskRows
var _panel: ReadingPanel = null
var _section: Section = null
var _title := ""                 # the note's title, the show its designer is told of
var _errors := {}                # kind -> why its design failed
var _shown_seed := -1
var _look_t := 0.0


static func for_note(ctx: Dictionary) -> EpisodeDeskRows:
	var card := EpisodeDeskRows.new()
	card._panel = ctx.get("workspace") as ReadingPanel
	card._title = FrontMatter.field_of(FileAccess.get_file_as_string(String(ctx.get("path", ""))), "title") \
		if not String(ctx.get("path", "")).is_empty() else ""
	var parts := ctx.get("parts_rows") as PartRows
	card._desk = DeskRows.new(card._episode_seed, "", parts)
	# each thing's turn, place and size, the episode up now's ([method PartRows.things_for])
	card._desk.things = parts.things_for(DeskRows.PLACED) if parts != null else null
	card._desk.seen_root = TableEpisode.root
	card._desk.told = DeskLook.told_for(FORMAT_KEY)
	# its light sets the candles the Props card lists, as it sets the desk's
	card._desk.environment = func() -> Variant: return card._panel.block_now("environment") if card._panel != null and is_instance_valid(card._panel) else {}
	# the desk's own light set out as the Environment's entries, the light its number draws
	if card._panel != null:
		card._panel.own_lights = func(block: Variant) -> Dictionary: return card._desk.lights_of(block)
	card._desk.changed.connect(card._touch)
	card._desk.redress.connect(card._redress_live)
	# what is on the desk, on the Props card ([DeskProps])
	if card._panel != null:
		card._panel.prop_sections.append(card._desk.props())
	return card


func _process(delta: float) -> void:
	_look_t -= delta
	if _look_t > 0.0:
		return
	_look_t = LOOK_EVERY
	var s := _episode_seed()
	if s != _shown_seed:
		_shown_seed = s
		_desk.show_desk()


func capture() -> Dictionary:
	return _desk.capture()


func apply(cfg: Dictionary) -> void:
	_desk.apply(cfg)


## The episode up now's number, 1 while there is none.
func _episode_seed() -> int:
	var feed: EpisodeFeed = _panel.episode_feed() if _panel != null and is_instance_valid(_panel) else null
	var s := feed.seed() if feed != null else 0
	return s if s > 0 else 1


func _touch() -> void:
	if _panel != null:
		_panel.touch()


## The desk dressed again while an episode plays: the rows as they stand, in the reading's live document's `format`.
func _redress_live() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.publish_live("format", _desk.capture())


# --- what each episode designs anew ----------------------------------------------------------------------------------

## What it hands the note's Pipeline card: another make of each thing carried unlocked from the episode before.
func pipeline() -> PipelineSection:
	if _section == null:
		_section = Section.new(self)
	return _section


## The things on the desk a role plays that the episode up now carried unlocked from the one before ([method
## PartRows.to_replace]): another of each is designed on Generate.
func to_replace() -> Array:
	var parts := _desk.parts()
	if parts == null or not parts.keeps_own():
		return []
	return _desk.desk_things().filter(func(k: Variant) -> bool: return PropMakes.ROLES.has(k) and parts.to_replace(String(k)))


func _design_key(kind: String) -> String:
	return "%s|desk|%s" % [_title, kind]


## Another make of the desk's thing [param kind] designed by an agent ([RoleDesign]) for the episode up now, told the one it
## replaces, and played by it ([method DeskRows.set_make]).
func design(kind: String) -> void:
	if RoleDesign.running.has(_design_key(kind)):
		return
	_errors.erase(kind)
	var make: Dictionary = _desk.desk_makes().get(kind, {})
	var e := ThingLibrary.read(String(make.get("kept", "")))
	var was := {"name": PropMakes.name_of(kind, make),
		"line": String(e.get("line", "")) if not e.is_empty() else String((PropMakes.ROLES[kind] as Dictionary)["blurb"])}
	var pick := AgentPick.last_for("refine_prop")
	if String(pick.get("agent", "")).is_empty():
		pick = {"agent": "claude"}
	var show := "%s%s" % [(_title + ": ") if not _title.is_empty() else "", Registry.blurb(Format.REGISTRY, FORMAT_KEY)]
	var got: Dictionary = await RoleDesign.design(_design_key(kind), kind, show, pick, [], was)
	if not is_instance_valid(self):
		return
	if not got.has("name"):
		_errors[kind] = String(got.get("error", "it could not be designed"))
		return
	_desk.set_make(kind, {"kept": String(got["name"])})


class Section extends PipelineSection:
	var card: EpisodeDeskRows

	func _init(c: EpisodeDeskRows) -> void:
		card = c
		owner = c
		title = "The desk"

	func shown() -> bool:
		return not card.to_replace().is_empty()

	func rows() -> Array:
		var out: Array = []
		for k: Variant in card.to_replace():
			var kind := String(k)
			var r := PipelineRow.new()
			r.key = "thing:" + kind
			r.group = "Things"
			r.label = String((PropMakes.ROLES[kind] as Dictionary)["label"])
			var running: Dictionary = RoleDesign.running.get(card._design_key(kind), {})
			if not running.is_empty():
				r.state = "running"
				r.said = String(running.get("line", ""))
			elif card._errors.has(kind):
				r.state = "failed"
				r.said = String(card._errors[kind])
			else:
				r.state = "missing"
				r.said = "from episode #%s, unlocked: Generate designs another for this episode (lock it on the Props card to keep it)" \
					% card._desk.parts().carried_from()
			r.again = Rules.job("table/prop_designer", "another")
			r.open = running.is_empty()
			r.redo = func() -> void: card.design(kind)
			out.append(r)
		return out

	func line() -> String:
		var n := card.to_replace().size()
		return "%d thing%s unlocked from the episode before, to design again" % [n, "" if n == 1 else "s"]

	func make() -> void:
		for k: Variant in card.to_replace():
			card.design(String(k))

	func make_tip() -> String:
		return "Design another of each thing unlocked from the episode before, each by an agent."

	func busy() -> bool:
		for k: Variant in card.to_replace():
			if RoleDesign.running.has(card._design_key(String(k))):
				return true
		return false

	func missing() -> bool:
		return not card.to_replace().is_empty()
