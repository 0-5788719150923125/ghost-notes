extends VBoxContainer
class_name EpisodeDeskRows

## EpisodeDeskRows - the Desk's own rows on the Format card: a table show's episodes at the desk ([EpisodeDeskPart];
## next/desk.md). They are the Letter's desk rows ([DeskRows]): which desk by number, its light, what is on it (ticked on the
## Props card, [DeskProps]) and the index cards' words, kept in the note's `format:` block, which the reading's document carries
## to the desk ([method EpisodeCard.book]). Every episode shown at the desk is dressed so; a number of 0 is each episode's own,
## the desk up now placed from the episode's number ([method EpisodeFeed.seed]). Changed while an episode plays, the desk is
## dressed again at once.

## How often the rows look at which episode is up (seconds): the desk they show is its own while the number is 0.
const LOOK_EVERY := 0.5

## Its format, by key in [constant Format.REGISTRY].
const FORMAT_KEY := "desk"
var _desk: DeskRows
var _panel: ReadingPanel = null
var _shown_seed := -1
var _look_t := 0.0


static func for_note(ctx: Dictionary) -> EpisodeDeskRows:
	var card := EpisodeDeskRows.new()
	card._panel = ctx.get("workspace") as ReadingPanel
	card._desk = DeskRows.new(card._episode_seed, "", ctx.get("parts_rows") as PartRows)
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
