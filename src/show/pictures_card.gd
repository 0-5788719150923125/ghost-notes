extends VBoxContainer
class_name PicturesCard

## PicturesCard - the note's pictures, one card. Every picture the note's words describe is painted,
## painted again, stepped between, deleted or replaced with a file of the author's here, whatever the
## note is shown in (a novel, notebook, tablet, letter or dispatch desk; the Format card's formats). Its
## list and look are [IllustrationPanel]'s, its pictures [Illustrations]'; the same pictures are rows of
## the Pipeline card.
##
## It comes with the format (the `illustrations` row's `comes_with`), standing while its format shows
## pictures: never attached by itself, no ×; its block, `illustrations:` (the painter, the style, the
## references), goes with the note. Which of the note's marks are pictures is the format's to say
## ([method Format.pictures_of]: a letter's sketches are drawn by its pen, a tablet's pages are captured
## from the web, a dispatch desk shows each on a screen), so no card names another. Under a format that
## shows none (Auto, the comic) the card is not on the panel. It also comes with a show whose agents
## painted pictures: every picture its episode's maker says it made ([method EpisodeFeed.made_pictures],
## [MadePictures]; a table episode's references' sheets and panels among them) is shown under the list, whatever the format,
## and the card stands while there is any, or while the episode has pictures to paint ([method EpisodeFeed.paints]: its
## references, so their style images can be given first), looked at again as the picture library moves ([method
## Illustrations.follow]).
##
## It follows the format as the Director resolves it ([signal Director.resolved_format_changed]: a pick, a pin, a pin let go)
## and the episode as its panel says it moves ([signal ReadingPanel.episode_changed]), never by looking each frame.

const KEY := "illustrations"

## A line for the panel's status (a reference image the note names is not on this machine).
signal noted(msg: String)

var _list: IllustrationPanel
var _body := ""
var _workspace: Object = null   # the panel it is on, for its note's path: what a format makes for the note beyond its words
var _watched := ""               # the file those pictures are kept in, watched ([FileWatch])
var _followed := false         # the list has followed [member _body] as it stands
var _format := ""
var _card: Control = null      # the card it stands on, hidden while the format shows no pictures
var _made: MadePictures        # what the episode's agents painted


static func for_note(ctx: Dictionary) -> PicturesCard:
	var card := PicturesCard.new()
	card._workspace = ctx.get("workspace")
	if card._workspace != null and card._workspace.has_signal(&"episode_changed"):
		card._workspace.connect(&"episode_changed", card._stand)
	return card


func _init() -> void:
	_list = preload("res://src/format/illustration_panel.gd").new()
	_list.noted.connect(func(msg: String) -> void: noted.emit(msg))
	add_child(_list)
	_made = MadePictures.new()
	# (...the episode as the panel hands it to the card's Pipeline section; the cards meet through the feed, never by name)
	_made.follow(_episode)
	add_child(_made)
	Director.resolved_format_changed.connect(_follow)
	Illustrations.follow(_stand)


func _ready() -> void:
	_follow(true)


## The episode as the panel hands it to the card's Pipeline section: a method, so a read past the card's end finds it invalid.
func _episode() -> Variant:
	var cb: Callable = _list.pipeline().episode
	return cb.call() if cb.is_valid() else null


# --- the block ---------------------------------------------------------------------------------------------------------

## The block for a document: the pictures' look ([method Illustrations.look]).
func capture() -> Dictionary:
	return _list.capture()


## ...and back.
func apply(block: Dictionary) -> void:
	_list.apply(block)


## The list and look it holds.
func list() -> IllustrationPanel:
	return _list


## What the episode's agents painted, as it shows them.
func made() -> MadePictures:
	return _made


## What it hands the note's Pipeline card: its pictures, a row each.
func pipeline() -> PipelineSection:
	return _list.pipeline()


# --- what it follows ---------------------------------------------------------------------------------------------------

## The note's words, whenever the reading reads them (on every pause in typing, every Play and every scrub): the
## list follows them where they have changed. Finding a format's pictures is a walk of the whole note, and a list
## built again loses a click on its way to one of its buttons.
func set_script_text(body: String) -> void:
	if _followed and body == _body:
		return
	_body = body
	_follow(true)


## The pictures [member _body] calls for as the format shown now shows them, and the card stood or put away
## by whether it shows any: at once with [param again], else only where the format changed.
func _follow(again := false) -> void:
	var med := Director.resolved_format()
	if med == _format and not again:
		return
	_format = med
	var listed := Format.uses(med, "illustrations")
	_list.visible = listed
	_list.set_pictures(Format.pictures_of(med, _body, _note()) if listed else [])
	_watch_made(Format.pictures_file(med, _note()) if listed else "")
	_followed = true
	_stand()


## The card stood or put away: standing while the format shows pictures (none before it has followed one), the episode's
## agents painted any, or it has pictures to paint.
func _stand() -> void:
	var shows := _made.refresh() or _episode_paints() or (not _format.is_empty() and Format.uses(_format, "illustrations"))
	var card := _own_card()
	if card != null:
		card.visible = shows


## Whether the episode the panel shows has pictures to paint ([method EpisodeFeed.paints]).
func _episode_paints() -> bool:
	var cb: Callable = _list.pipeline().episode
	var feed: Variant = cb.call() if cb.is_valid() else null
	return feed is EpisodeFeed and (feed as EpisodeFeed).paints()


## The card it stands on (a [Card] holds it in its body), found once it has one.
func _own_card() -> Control:
	if _card == null or not is_instance_valid(_card):
		_card = Card.holding(self)
	return _card


## The note's path as its panel has it, "" for none (a card built by hand in a test).
func _note() -> String:
	return String(_workspace.get("note_path")) if _workspace != null and is_instance_valid(_workspace) else ""


## Watch [param path], the file what the format makes for the note is kept in, listing the pictures again when it changes
## (a pop-up's engineer adding layers as it works); "" watches nothing.
func _watch_made(path: String) -> void:
	if path == _watched:
		return
	if not _watched.is_empty():
		FileWatch.unwatch(_watched, self)
	_watched = path
	if not path.is_empty():
		FileWatch.watch(path, self, func(_p: String) -> void: _follow(true))
