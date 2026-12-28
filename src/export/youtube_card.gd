extends VBoxContainer
class_name YouTubeCard

## YouTubeCard - the Upload card: whether an export goes up, where to (YouTube, TikTok or both, [constant TARGETS]), what it
## is called and says, and each target's own rows. Its component, block (`youtube:`) and class keep the name they had when
## YouTube was its only target, so every note's settings stay where they are.
##
## The title and tags are shared: YouTube takes them as they are, TikTok as one caption with the first tags as hashtags ([method
## TikTok.caption]). The description is YouTube's alone. WHAT IS SET MOST IS HIGHEST, where the card opens, and what grows is
## last: under the title, a group per target while it is picked - YouTube's (the rest of this header) and TikTok's
## (tiktok_rows.gd), each with its sign-in - then the description and the tags. A target that cannot take an upload yet (TikTok
## not signed in, a post's privacy not picked) is said under the title and refused before the export renders ([method
## why_not_targets]). An old block names no targets: YouTube.
##
## The title is a template ([method Macros.line]) of the macros in [constant Macros.ROWS], so one note makes many videos; the
## description takes them too, as prose ([method Macros.fill]). Its names are the Contents card's: every panel that shows this
## card binds it to its Contents card ([method name_from]), which shows every field a macro names ([method Macros.fields]), and
## the card reads %title%, %episode%, %author% and %book% from there. A panel adds only what it alone knows ([member values]: a
## show's own name, its episode's seed), and what it hands with an export (the episode rendered) is laid over the note's names.
## The card claims only what the note fills: the title box's tooltip names only those macros, and a title naming one the note does
## not fill is said under it and does not go up, the export refusing before it renders ([method why_not]). The rest of an upload
## only the panel knows (a show's description and tags, its thumbnail's moment) comes through [member extra], a slot under the
## card's rows, and [method meta].
##
## The category is the card's too ([constant YouTube.CATEGORIES]): People & Blogs until changed.
##
## The channel is the note's: a toggle per channel signed in here, named as YouTube names it ([method YouTube.channels]),
## the note's own pressed, and "+" to sign in to another. The block keeps the channel's id and name, so a note whose channel
## is not signed in here still shows it, dimmed; a block that names none takes the first channel kept. A playlist is a
## channel's, so another channel clears it. The account rows below speak for the channel picked.
##
## The client is picked from those kept: a list of [method YouTube.clients], each by its Cloud project and the channels
## signed in through it, showing the client this note's next sign-in goes through ([method _client_key]): the note's
## channel's own until another is picked, which the block keeps by its key, never its id. A channel stays signed in through
## what it signed in with (a refresh token is one client's): picking another offers "Sign in again", and the old sign-in goes
## only once the new one lands. "+" signs in through the one shown. ✕, pressed twice, forgets one no channel holds.
##
## One list of tags: the note's `tags:` line, which the panel shows in [member extra] and every upload takes. With "Write each
## episode's tags" ticked, the card adds a step to the episodes the note makes ([YouTubeTags], an [EpisodeStep], offered by
## [method episode_steps]): the note's Pipeline card lists it, Generate writes it after the episode's words, and what it
## writes replaces that list. A line under the list says what the writer is doing to it.
##
## The thumbnail is chosen here ([constant YouTube.THUMBNAILS]): YouTube's own choice (a new card's), a frame of the title
## screen (asked of the take, which says whether it opened on its title, [method Openings.of_take]), or one painted for the
## episode by the writer and the painter picked under it, a step this card hands the note's Pipeline card
## ([YouTubeThumbnail]). What cannot be had is said under it, and the video goes up with YouTube's. The title screen shows
## under it as the stage had it on the last Play from the top ([TitleScreen], title_screen.gd), a click opening it full size;
## YouTube's own is YouTube's to pick, so nothing shows for it. Every painted one is kept:
## ‹ › under it picks the one that goes up, ✕ pressed twice deletes the one shown, and a click opens it full size in a window
## of its own ([method open_thumbnail]) with what the writer asked of it. Refine…, there and under it, opens the Refine window a
## picture has on the Pictures card ([PropRefine]) beside it: a painter changes only what the author says in the one shown, and
## it lands as a new version that goes up ([method YouTubeThumbnail.refine]). "Match the video's pictures", ticked on a new card,
## paints it in the look of the episode's own pictures.
##
## A note read as it is written is described here: its panel shows the box ([method describe]) when nothing on the note
## writes its episodes' descriptions, and the block keeps what is written; an upload takes it first, then what the panel adds.
##
## NOTHING OPENS A BROWSER OR A FILE DIALOG BUT A PRESS: Sign in (shown while the channel is not signed in, or may not yet see its
## playlists and change its videos), + and Set up…. Ticking "Upload after export" only ticks; what an upload still needs
## is said under the title ([method why_not_signed]), and an export goes on without it, saved, its upload waiting for Sign in
## and Resume. The dialogs are the exporter's (see [method Exporter.youtube_sign_in]).
##
## The playlists load by themselves once the channel's sign-in may see them, as the card opens and again as the list opens
## ([method _look_quietly]); a loaded list's title is the block's.
##
## THE APP'S WORDS ARE ITS VIDEOS' ([YouTubeLive]): the newest upload in the record of the episode shown, whose visibility
## Visibility shows as YouTube has it and changes there the moment it is picked; its title, description and tags, and every
## other episode's video's, follow whatever changes them in the app, by themselves. The panel hands them through
## [member live_base] and [member base_at]. Visibility is the note's own field, never the profile's, and new uploads go up as it
## says. The Management policy stands greyed until Visibility is Public: kept, it runs as a video goes Public - uploaded Public,
## or switched to Public here later - never on an Unlisted or Private one.

const YouTube := preload("res://src/export/youtube.gd")
const Macros := preload("res://src/core/macros.gd")
## The TikTok target's rows.
const TikTokRows := preload("res://src/export/tiktok_rows.gd")
## The title screen caught off the stage, the Title screen thumbnail's preview.
const TitleScreen := preload("res://src/export/title_screen.gd")

## The block this card keeps under a document's `ghost:` key.
const KEY := "youtube"
## The color family its toggles are drawn in: its component's ([constant Components.REGISTRY]).
const FAMILY := &"publish"
## Where an export can go up, in the order the card offers them.
const TARGETS := {"youtube": "YouTube", "tiktok": "TikTok"}
## A new card's block: nothing goes up until the box is ticked, and then privately, to YouTube. TikTok's rows keep their own
## (tiktok_rows.gd's `DEFAULTS`).
const DEFAULTS := {"upload": false, "targets": ["youtube"], "title": YouTube.TITLE_TEMPLATE, "privacy": YouTube.PRIVACY,
	"category": YouTube.CATEGORY, "playlist": "", "playlist_title": "", "channel": "", "channel_name": "", "client": "",
	"management_policy": "none", "write_tags": false, "write_description": true, "description": "",
		"thumbnail": YouTube.THUMBNAIL,
	"thumbnail_match": true}
## The block's fields that are the note's own: whether it goes up, what it is called and says, whether its episodes write their
## tags and descriptions, and the visibility of its new uploads. The rest is its UPLOAD PROFILE - where it goes and how, the same
## in most notes - kept once in the library, named by its channel, and named in the block by version (`profile: {kept, v}`,
## [method Library.refer]); a block from before carries the profile whole, and is read as it is.
const OWN := ["upload", "title", "description", "write_tags", "write_description", "privacy"]
## The note's own fields written only while set: the wide version a portrait export is followed by ([method wide]).
const OWN_SET := ["wide", "wide_length"]
## The name of a profile with no channel.
const PROFILE_NAME := "Upload"

## Upload profiles, kept in the library by version: the shelf, and what a version keeps (the block without the note's own).
static var profiles := Library.versioned("uploads")
static var profile := KeptVersions.new("profile", "", func(b: Dictionary) -> Dictionary: return _profile_of(b))

signal noted(msg: String)
## Who writes the episodes' descriptions was changed.
signal words_chosen
## The wide version was turned on or off, or its length changed ([method wide]).
signal wide_changed

## Set by a panel that adds to the title's macros: () -> Dictionary, laid over the Contents card's names (a show's own name,
## its picked episode's title and seed). Unset, the names alone.
var values: Callable
## Set by a panel whose uploads are recorded: () -> Dictionary, the base ([method meta]) of the episode shown, whose video
## [YouTubeLive] keeps saying what it says. Unset, no video is followed.
var live_base: Callable
## Set by a panel with episodes: (folder) -> Dictionary, the base of the episode kept in that folder, asked for each other episode
## that went up as their videos follow ([method YouTube.recorded_under]).
var base_at: Callable
## Where the panel puts rows of its own (a show's description and tags), under the card's.
var extra: VBoxContainer
## The exporter whose sign-in and upload this card drives: Chrome's, unless a test hands it one.
var exporter: Exporter

var _upload: CheckBox
var _to_yt: Button
var _to_tt: Button
## YouTube's rows, shown while it is a target; TikTok's are [member _tt].
var _yt_box: VBoxContainer
## The description and the tags, last: shown while there is either.
var _words: VBoxContainer
var _tt: TikTokRows
## Where [method _row] puts a row as the card is built.
var _into: Container
var _chips: HFlowContainer
var _chip_group: ButtonGroup
var _add: Button
var _clients: OptionButton
var _client_del: Button
var _title: LineEdit
var _preview: Label
var _privacy: OptionButton
var _wide: CheckBox             # a wide version too, of a portrait show
var _wide_length: LineEdit      # ...this long, "" for the show's own length
var _category: OptionButton
var _playlist: OptionButton
var _management: OptionButton
var _management_note: Label
var _live: YouTubeLive
var _lists_at := -1000.0        # when the playlists were last asked for (seconds since start)
var _account: Label
var _sign: Button
var _remove: Button
var _client: Button
var _resume: Button
var _again: Button               # the note's saved export sent up again ([method Exporter.youtube_upload_again])
var _again_said: Label          # why it was not
var _state: Label
var _write_tags: CheckBox
var _desc: TextField
var _tags_note: Label
## The step that writes each episode's tags, while the box is ticked.
var _tags: YouTubeTags
var _write_desc: CheckBox
var _described: YouTubeDescription
## What this card hands the note's Pipeline card: its tags and its thumbnail, under its own name ([method pipeline]).
var _section: EpisodeSteps
var _thumbnail: OptionButton
var _thumb_match: CheckBox
var _thumb_note: Label
var _thumb_view: TextureRect
var _thumb_steps: HBoxContainer   # ‹ v2/3 › ✕ under the painted one
var _thumb_back: Button
var _thumb_at: Label
var _thumb_on: Button
var _thumb_del: Button
var _thumb_window: PictureWindow = null  # the thumbnail at full size, opened by a click on it
var _thumb_refine: Button       # Refine… under the painted one
var _refine: PropRefine = null  # the Refine window, beside the thumbnail at full size
var _refine_feed: EpisodeFeed = null  # the episode whose thumbnail is being refined, while its painter works
var _refine_from := 0           # the version it is refined from
var _refine_n := 0              # how many versions there were when it was asked
## The step that paints each episode's thumbnail, while the Thumbnail is Painted.
var _thumb: YouTubeThumbnail
var _thumb_seen := []           # what the thumbnail's rows were last drawn for
var _thumb_shown := ""          # the picture the preview holds, with its time
var _title_screen: TitleScreen  # catches the title screen off the stage, for the preview while the Thumbnail is Title screen
var _tags_seen := []            # what the tag rows were last drawn for
## The Contents card the note's names are read from ([method name_from]); null until a panel binds it.
var _names: ScriptWriter
## The channel the note's uploads go to, kept whole even when it is not signed in here: `{id, name}`.
var _chan := {"id": "", "name": ""}
## The key of the client picked on this note, "" for the channel's own.
var _client_pick := ""
## The playlist the block names, kept whole even before the list is loaded: `{id, title}`.
var _list := {"id": "", "title": ""}
## A profile the block named that this library has not: `{ref, shown}` - named again as it was until the card's profile is
## changed from `shown` (what the card showed for it), so a note opened where its profile is not kept loses nothing.
var _unfound := {}
var _lists: Array = []          # the channel's playlists, as last loaded
var _looked := ""               # the channel they were last asked for
var _loading := false
var _poll := 0.0                # until it looks again, while it works
var _seen := []                 # what the account rows were last drawn for
var _tip := ""                  # the title's tooltip as last set


## This card for a note's panel, from what the panel says of itself ([method NoteCards.make]); it asks nothing of it.
static func for_note(_ctx: Dictionary) -> YouTubeCard:
	return YouTubeCard.new()


func _init() -> void:
	_into = self
	add_theme_constant_override("separation", 8)
	_upload = CheckBox.new()
	_upload.text = "Upload after export"
	_upload.add_theme_font_size_override("font_size", 12)
	_upload.tooltip_text = ("Once an export of this note is saved, upload it to where Goes to says. For YouTube, "
		+ "the first time, Set up… below makes the Google client it goes through, then opens "
		+ "the browser to sign in; TikTok's sign-in is under TikTok.")
	_upload.toggled.connect(_on_tick)
	var boxes := HFlowContainer.new()
	boxes.add_theme_constant_override("h_separation", 12)
	add_child(boxes)
	boxes.add_child(_upload)
	_write_desc = CheckBox.new()
	_write_desc.text = "Write each episode's description"
	_write_desc.add_theme_font_size_override("font_size", 12)
	_write_desc.button_pressed = true
	_write_desc.tooltip_text = ("The show's writer reads the show's description against each episode and writes the episode's own from it: "
		+ "what the show promises, and how it is true of this one. It goes up instead of the show's, which stays as it is for the next. "
		+ "The Pipeline card lists it: Generate writes it, and ⟳ on its row writes it again.")
	_write_desc.toggled.connect(func(_on: bool) -> void:
		refresh()
		words_chosen.emit())
	boxes.add_child(_write_desc)
	_write_tags = CheckBox.new()
	_write_tags.text = "Write each episode's tags"
	_write_tags.add_theme_font_size_override("font_size", 12)
	_write_tags.tooltip_text = ("The show's writer writes tags for each episode from what it says - its words, "
		+ "title and description - and they REPLACE the note's tags below (the writer is shown those, and keeps "
		+ "the ones that fit). The Pipeline card lists them: Generate writes them once the words are written, and ⟳ "
		+ "on their row writes them again. A note read as it is written is its own episode: an export that goes up "
		+ "writes its tags from its words too, once they have changed.")
	_write_tags.toggled.connect(func(_on: bool) -> void: refresh())
	boxes.add_child(_write_tags)
	# with the card's other boxes, shown while the Thumbnail is Painted
	_thumb_match = CheckBox.new()
	_thumb_match.text = "Match the video's pictures"
	_thumb_match.add_theme_font_size_override("font_size", 12)
	_thumb_match.button_pressed = true
	_thumb_match.tooltip_text = ("Paint each episode's thumbnail (Thumbnail: Painted, below) in the look of the video's own "
		+ "pictures - a show's paintings, a letter's or a book's pictures - as each picture of a book is matched to the "
		+ "ones before it: the writer is shown them, and the painter is handed a few to paint after. Clear, it is "
		+ "designed and painted free of them.")
	_thumb_match.toggled.connect(func(_on: bool) -> void: refresh())
	boxes.add_child(_thumb_match)
	# where it goes up: each target's rows show while it is picked
	var trow := Controls.row(6)
	_to_yt = _target(TARGETS["youtube"], "Upload each export to the YouTube channel picked below.")
	Card.put_toggle(_to_yt, true)
	trow.add_child(_to_yt)
	_to_tt = _target(TARGETS["tiktok"], ("Send each export to TikTok: posted, or as a draft you finish in the TikTok app. "
		+ "The caption is the title and the first tags as hashtags, %d in all with the title's own: put the tags that matter most "
		+ "first. The description goes to YouTube alone.") % TikTokRows.TikTok.HASHTAGS_MAX)
	trow.add_child(_to_tt)
	_row("Goes to", trow)
	_title = LineEdit.new()
	_title.placeholder_text = YouTube.TITLE_TEMPLATE
	_title.tooltip_text = _title_tip({})
	_title.text = YouTube.TITLE_TEMPLATE
	_title.text_changed.connect(func(_t: String) -> void: refresh())
	_row("Title", _title)
	_preview = _small("")
	add_child(_preview)
	_yt_box = VBoxContainer.new()
	_yt_box.add_theme_constant_override("separation", 8)
	add_child(_yt_box)
	_into = _yt_box
	_into.add_child(HSeparator.new())
	var yhead := Controls.label("YouTube", 12)
	_into.add_child(yhead)
	_chips = HFlowContainer.new()
	_chips.add_theme_constant_override("h_separation", 4)
	_chips.add_theme_constant_override("v_separation", 4)
	_chip_group = ButtonGroup.new()
	_add = Button.new()
	_add.text = "+"
	_add.focus_mode = Control.FOCUS_NONE
	_add.add_theme_font_size_override("font_size", 12)
	_add.tooltip_text = ("Sign in to another channel, through the Client below: the browser opens, and you choose "
		+ "the Google account - and the channel, when Google asks which. It is named here as YouTube names it.")
	_add.pressed.connect(_on_add)
	_chips.add_child(_add)
	_row("Channel", _chips)
	_chan = _first_channel()
	var crow := Controls.row(6)
	_clients = OptionButton.new()
	_clients.fit_to_longest_item = false
	_clients.clip_text = true
	_clients.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clients.tooltip_text = ("The Google Cloud project's client this note signs in through, from those imported here, "
		+ "each with the channels signed in through it. Google asks only that project for its test users. A channel "
		+ "stays signed in through its own client until it signs in again through another.")
	_clients.item_selected.connect(_on_client_picked)
	crow.add_child(_clients)
	_client_del = _armed_delete("✕", _forget_client,
		"Forget this client: Ghost Notes keeps no copy of it. Its file can be imported again.")
	crow.add_child(_client_del)
	_row("Client", crow)
	_privacy = OptionButton.new()
	_privacy.fit_to_longest_item = false
	_privacy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k: Variant in YouTube.PRIVACIES:
		_privacy.add_item(String(YouTube.PRIVACIES[k]))
		_privacy.set_item_metadata(_privacy.item_count - 1, k)
	_privacy.tooltip_text = ("Who may see the video: only you (Private), anyone with the link (Unlisted), "
		+ "or everyone (Public). The video already up for this episode changes on YouTube the moment it is picked. A "
		+ "Google Cloud project YouTube has not audited keeps every upload private whatever this says.")
	_privacy.item_selected.connect(func(_i: int) -> void:
		_live.privacy_set(_privacy_key())
		refresh())
	_row("Visibility", _privacy)
	var wrow := Controls.row(6)
	_wide = CheckBox.new()
	_wide.text = "Also 16:9"
	_wide.add_theme_font_size_override("font_size", 12)
	_wide.tooltip_text = ("For a portrait show: after the portrait export, a 16:9 one is made too - the portrait picture "
		+ "in the middle, the ghost of what lies past its sides beside it - and goes up to YouTube with it, as a video of "
		+ "its own. Saved beside the portrait one, named \"(wide)\".")
	_wide.toggled.connect(func(_on: bool) -> void:
		refresh()
		wide_changed.emit())
	wrow.add_child(_wide)
	_wide_length = LineEdit.new()
	_wide_length.placeholder_text = "same length"
	_wide_length.custom_minimum_size.x = 90
	_wide_length.tooltip_text = ("How long the 16:9 version runs, as m:ss. Longer than the show, the show plays this long, "
		+ "live too: the reading ends where it does and the place goes on until this, the 16:9 video is all of it, and the "
		+ "portrait one is its opening, cut at the show's own length and faded out there. Empty, both are as long as the show.")
	_wide_length.text_changed.connect(func(_t: String) -> void:
		refresh()
		wide_changed.emit())
	wrow.add_child(_wide_length)
	_row("Wide", wrow)
	_live = YouTubeLive.new(self)
	add_child(_live)
	_into.add_child(_live.line)
	_into.add_child(_live.link)
	_into.add_child(_live.keeps)
	_category = OptionButton.new()
	_category.fit_to_longest_item = false
	_category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k: Variant in YouTube.CATEGORIES:
		_category.add_item(String(YouTube.CATEGORIES[k]))
		_category.set_item_metadata(_category.item_count - 1, k)
	_category.tooltip_text = "The category YouTube files the video under, as YouTube Studio lists them."
	_select(_category, YouTube.CATEGORY)
	_row("Category", _category)
	var prow := Controls.row(6)
	_playlist = OptionButton.new()
	_playlist.fit_to_longest_item = false
	_playlist.clip_text = true
	_playlist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_playlist.tooltip_text = ("The playlist the video is added to once it is up: your channel's playlists, loaded as the card "
		+ "opens and again as this list opens, once the channel is signed in below.")
	_playlist.item_selected.connect(_on_playlist)
	_playlist.pressed.connect(func() -> void:
		if Time.get_ticks_msec() / 1000.0 - _lists_at > LISTS_AGAIN:
			load_playlists(true))
	prow.add_child(_playlist)
	_row("Playlist", prow)
	_fill_playlists()
	_management = OptionButton.new()
	_management.fit_to_longest_item = false
	_management.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var policy_tips := PackedStringArray()
	for k: Variant in YouTube.MANAGEMENT_POLICIES:
		_management.add_item(Registry.label(YouTube.MANAGEMENT_POLICIES, k))
		_management.set_item_metadata(_management.item_count - 1, k)
		policy_tips.append("%s: %s"
			% [Registry.label(YouTube.MANAGEMENT_POLICIES, k), Registry.blurb(YouTube.MANAGEMENT_POLICIES, k)])
	_management.tooltip_text = "\n\n".join(policy_tips)
	_management.item_selected.connect(func(_i: int) -> void: refresh())
	_row("Management policy", _management)
	_management_note = _small("")
	_into.add_child(_management_note)
	_build_thumbnail()
	_account = _small("")
	_into.add_child(_account)
	var arow := Controls.row(6)
	_into.add_child(arow)
	_sign = Button.new()
	_sign.focus_mode = Control.FOCUS_NONE
	_sign.add_theme_font_size_override("font_size", 12)
	_sign.pressed.connect(_on_sign)
	arow.add_child(_sign)
	_remove = Button.new()
	_remove.text = "Remove"
	_remove.focus_mode = Control.FOCUS_NONE
	_remove.add_theme_font_size_override("font_size", 12)
	_remove.pressed.connect(_on_remove)
	arow.add_child(_remove)
	_client = Button.new()
	_client.focus_mode = Control.FOCUS_NONE
	_client.add_theme_font_size_override("font_size", 12)
	_client.pressed.connect(_on_client)
	arow.add_child(_client)
	_resume = Button.new()
	_resume.focus_mode = Control.FOCUS_NONE
	_resume.add_theme_font_size_override("font_size", 12)
	_resume.clip_text = true
	_resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resume.tooltip_text = ("An export's upload was cut off - by a quit, a lapsed sign-in or a dropped "
		+ "connection. It carries on from where YouTube says it stopped.")
	_resume.pressed.connect(_on_resume)
	_into.add_child(_resume)
	# the note's saved export sent up again, as the card says now (a file repaired or made again after it went up)
	_again = Button.new()
	_again.focus_mode = Control.FOCUS_NONE
	_again.add_theme_font_size_override("font_size", 12)
	_again.clip_text = true
	_again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_again.pressed.connect(_on_again)
	_state = _small("")
	_into.add_child(_state)
	_into = self
	_tt = TikTokRows.new(self)
	var tsep := HSeparator.new()
	_tt.add_child(tsep)
	_tt.move_child(tsep, 0)
	add_child(_tt)
	# the saved export sent again goes to every target picked, so it stands under all of them
	add_child(_again)
	_again_said = _small("")
	add_child(_again_said)
	# ...and what it says last, under where it goes: the description and the tags, which grow ([member extra])
	_words = VBoxContainer.new()
	_words.add_theme_constant_override("separation", 8)
	add_child(_words)
	_words.add_child(HSeparator.new())
	_words.add_child(Controls.label("Description and tags", 12))
	_desc = TextField.new("Description", "No description yet - click to write one",
		"The video's description, as it goes up. The playlist it joins is named and linked "
		+ "under it, and what the note's cards add (an actor's likeness, said) between the two. "
		+ "It may carry the title's macros (%s), filled as the title's are." % Macros.listed())
	_desc.visible = false
	_words.add_child(_desc)
	extra = VBoxContainer.new()
	extra.add_theme_constant_override("separation", 8)
	_words.add_child(extra)
	extra.child_entered_tree.connect(func(_n: Node) -> void: _owe())
	_build_tags()


## How often it looks while it works - an upload, a sign-in, a playlist loading, a thumbnail painted or refined (seconds). At
## rest it looks only when told something changed ([method _owe]).
const WORKING_EVERY := 0.5
## The playlists are asked for again as the list opens once this long has passed since they last were (seconds).
const LISTS_AGAIN := 15.0


func _ready() -> void:
	# told: work begun or ended ([WorkWatch]: an export, a painter, an upload or a sign-in), the accounts kept on the disk, a
	# title screen caught, a setting written, and the card used
	WorkWatch.follow(_owe)
	for dir: String in [YouTube.root, YouTube.root.path_join(YouTube.CHANNELS), YouTube.root.path_join(YouTube.CLIENTS),
			TikTokRows.TikTok.root]:
		FileWatch.watch(dir, self, _owe.unbind(1))
	_title_screen.caught.connect(_owe)
	set_process_input(true)
	refresh()


## Looked at at the next frame: something it shows may have changed.
func _owe() -> void:
	_poll = 0.0
	set_process(true)


## A press or a key on the card: what it changed is shown at the next frame (a handler that also refreshes is not waited for).
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var pressed := (event is InputEventMouseButton and not (event as InputEventMouseButton).pressed) \
		or (event is InputEventKey and (event as InputEventKey).pressed)
	if pressed and get_global_rect().has_point(get_global_mouse_position()):
		_owe()


## Whether something it shows moves on its own: an upload or a sign-in, a playlist loading, a thumbnail being painted.
func _working() -> bool:
	if _loading or _refine_feed != null or (_tt != null and _tt.working()):
		return true
	var ex := _exporter()
	if ex != null:
		var yt := ex.youtube()
		if ex.youtube_busy() or (yt != null and not yt.phase.is_empty()):
			return true
	var feed := _thumb_feed()
	return feed != null and _thumb.busy(feed)


## The thumbnail's rows: the choice, the writer and the painter of a painted one (shown only then), the line that says what
## goes up, and the painted one itself.
func _build_thumbnail() -> void:
	_thumbnail = OptionButton.new()
	_thumbnail.fit_to_longest_item = false
	_thumbnail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tips := PackedStringArray(["The picture the video is shown by before it is watched."])
	for k: Variant in YouTube.THUMBNAILS:
		_thumbnail.add_item(Registry.label(YouTube.THUMBNAILS, k))
		_thumbnail.set_item_metadata(_thumbnail.item_count - 1, k)
		tips.append("%s: %s" % [Registry.label(YouTube.THUMBNAILS, k), Registry.blurb(YouTube.THUMBNAILS, k)])
	_thumbnail.tooltip_text = "\n\n".join(tips) + ("\n\nA channel YouTube has not verified (youtube.com/verify) "
		+ "cannot set one of its own: YouTube's stays.")
	_select(_thumbnail, YouTube.THUMBNAIL)
	_thumbnail.item_selected.connect(func(_i: int) -> void:
		_title_screen.forget()
		refresh())
	_row("Thumbnail", _thumbnail)
	# (its writer reads the episode and writes what the thumbnail shows, its painter paints that: the note's, [NoteAgents])
	_thumb = YouTubeThumbnail.new(func() -> bool: return thumbnail() == "painted",
		func() -> Dictionary: return Asking.who("writer"), func() -> Dictionary: return Asking.who("painter"),
		func() -> bool: return _thumb_match.button_pressed)
	_title_screen = TitleScreen.new(_episode_folder, _title_moment)
	add_child(_title_screen)
	_thumb_note = _small("")
	_into.add_child(_thumb_note)
	_thumb_view = TextureRect.new()
	_thumb_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_thumb_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_thumb_view.custom_minimum_size = Vector2(0, 126)
	_thumb_view.visible = false
	_thumb_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_thumb_view.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_thumb_view.tooltip_text = "Click to see it full size."
	_thumb_view.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
				and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			open_thumbnail())
	_into.add_child(_thumb_view)
	_thumb_steps = HBoxContainer.new()
	_thumb_steps.alignment = BoxContainer.ALIGNMENT_CENTER
	_thumb_steps.add_theme_constant_override("separation", 4)
	_thumb_steps.visible = false
	_into.add_child(_thumb_steps)
	_thumb_back = _thumb_button("‹", "Show the thumbnail painted before this one: it goes up instead.")
	_thumb_back.pressed.connect(func() -> void: _choose_thumb(-1))
	_thumb_at = Label.new()
	_thumb_at.add_theme_font_size_override("font_size", 11)
	_thumb_at.modulate = Color(1, 1, 1, 0.7)
	_thumb_steps.add_child(_thumb_at)
	_thumb_on = _thumb_button("›", "Show the thumbnail painted after this one: it goes up instead.")
	_thumb_on.pressed.connect(func() -> void: _choose_thumb(1))
	_thumb_refine = _thumb_button("Refine…", REFINE_TIP)
	_thumb_refine.toggle_mode = true
	_thumb_refine.visible = not Asking.painters().is_empty()
	_thumb_refine.pressed.connect(func() -> void: toggle_refine(_thumb_refine))
	_thumb_del = _armed_delete("✕", _delete_thumb)
	_thumb_steps.add_child(_thumb_del)


## The step that writes each episode's tags, and the line that says where it stands (the box that turns it on is at the top,
## beside "Upload after export"; the list it writes is the panel's, above).
func _build_tags() -> void:
	_described = YouTubeDescription.new(writes_description)
	_tags = YouTubeTags.new(func() -> bool: return _write_tags.button_pressed)
	_section = EpisodeSteps.new("Upload", episode_steps, self)
	_tags_note = _small("")
	_words.add_child(_tags_note)


## A target's toggle on the Goes to row, told on and off at a glance ([method Card.toggle_look]).
func _target(text: String, tip: String) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	Card.toggle_look(b, FAMILY, text)
	b.tooltip_text = tip
	b.toggled.connect(func(_on: bool) -> void: refresh())
	return b


## Where an export goes up, in [constant TARGETS]' order.
func targets() -> Array:
	var out := []
	if _to_yt.button_pressed:
		out.append("youtube")
	if _to_tt.button_pressed:
		out.append("tiktok")
	return out


## The targets picked, named: "YouTube", "TikTok" or "YouTube and TikTok".
func _targets_named() -> String:
	var names := PackedStringArray()
	for k: Variant in targets():
		names.append(String(TARGETS[k]))
	return " and ".join(names)


func _row(label: String, field: Control) -> Control:
	var row := Controls.row(8)
	_into.add_child(row)
	var l := Controls.label(label, 12)
	l.custom_minimum_size = Vector2(72, 0)
	row.add_child(l)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(field)
	return row


func _small(text: String) -> Label:
	var l := Controls.words(text, 11)
	l.modulate = Color(1, 1, 1, 0.7)
	return l


## The account rows follow the files by looking, twice a second: a sign-in finishes in the exporter's dialog, an upload waits
## or goes up from any note, and none of it signals this card.
func _process(dt: float) -> void:
	_poll -= dt
	if _poll > 0.0:
		return
	_poll = WORKING_EVERY
	refresh()
	set_process(_working())


## The block for a document: its profile named by version where the library keeps it ([method referred]) - or as the note
## named it, where that profile is not in this library and the card has not changed it.
## What the block holds where it says nothing ([Defaults]): the note's own fields ([constant OWN]), which [method capture]
## always writes. The rest is a profile's, laid under them.
static func note_defaults() -> Dictionary:
	var out := {}
	for k: String in OWN:
		out[k] = DEFAULTS[k]
	return out


func capture() -> Dictionary:
	var out := _block()
	if not _unfound.is_empty() and KeptVersions.what(_profile_of(out)) == String(_unfound["shown"]):
		var kept := {"profile": _unfound["ref"]}
		for k: Variant in OWN:
			kept[k] = out.get(k)
		for k: Variant in OWN_SET:
			if out.has(k):
				kept[k] = out[k]
		return kept
	_unfound = {}
	return referred(out)


## The block whole, every field as the card shows it.
func _block() -> Dictionary:
	var out := {"upload": _upload.button_pressed, "targets": targets(), "title": _title.text, "privacy": _privacy_key(),
		"category": _category_key(), "playlist": String(_list["id"]), "playlist_title": String(_list["title"]),
		"management_policy": management_policy(),
		"channel": String(_chan["id"]), "channel_name": _channel_name(), "client": _client_pick, "write_tags": writes_tags(),
		"write_description": _write_desc.button_pressed,
		"description": _desc.text, "thumbnail": thumbnail(), "thumbnail_match": _thumb_match.button_pressed}
	if _wide.button_pressed or _wide_seconds() > 0.0:
		out["wide"] = _wide.button_pressed
		out["wide_length"] = _wide_seconds()
	out.merge(_tt.capture(), true)
	return out


## Block [param block] with its profile kept in the library and named by version, where the library keeps it ([method
## Library.refer]); else whole.
static func referred(block: Dictionary) -> Dictionary:
	var name := String(block.get("channel_name", "")).strip_edges()
	var ref := profiles.refer(name if not name.is_empty() else PROFILE_NAME, block, profile)
	if ref.is_empty():
		return block
	var out := {"profile": ref}
	for k: Variant in OWN:
		out[k] = block.get(k)
	for k: Variant in OWN_SET:
		if block.has(k):
			out[k] = block[k]
	return out


## Block [param block] whole: the profile it names by version laid under its own fields ({} of it where the library has no such
## version, with [param why] told which). A block that names none is whole already.
static func whole(block: Dictionary, why: Array = []) -> Dictionary:
	if not Library.is_ref(block.get("profile")):
		return block
	var out := profiles.referred(block["profile"], profile, why).duplicate(true)
	for k: Variant in block:
		if k != "profile":
			out[k] = block[k]
	return out


## What a profile keeps of [param block]: every field but the note's own ([constant OWN]).
static func _profile_of(block: Dictionary) -> Dictionary:
	var out := block.duplicate(true)
	out.erase("profile")
	for k: Variant in OWN + OWN_SET:
		out.erase(k)
	return out


## ...and back. A key the block does not name keeps the card's default; a privacy YouTube does not know is Private, a
## category it does not offer is People & Blogs, a thumbnail it does not know is YouTube's choice, and no channel is the first
## one kept here. A profile it names that this library has not is said ([signal noted]), and its fields are the defaults.
func apply(named: Dictionary) -> void:
	var why: Array = []
	var block := whole(named, why)
	if not why.is_empty():
		push_warning("ghost: the upload profile " + String(why[0]))
		noted.emit("⚠  The upload profile " + String(why[0]))
	_unfound = {}
	var b := DEFAULTS.duplicate()
	b.merge(block, true)
	_upload.set_pressed_no_signal(bool(b["upload"]))
	var to: Array = Array(b["targets"]) if b["targets"] is Array or b["targets"] is PackedStringArray else ["youtube"]
	Card.put_toggle(_to_yt, to.has("youtube"))
	Card.put_toggle(_to_tt, to.has("tiktok"))
	_tt.apply(block)
	_write_tags.set_pressed_no_signal(bool(b["write_tags"]))
	_write_desc.set_pressed_no_signal(bool(b["write_description"]))
	_tags_seen = []
	if _title.text != str(b["title"]):
		_title.text = str(b["title"])
	if _desc.text != str(b["description"]):
		_desc.text = str(b["description"])
	var p := str(b["privacy"])
	for i in _privacy.item_count:
		if String(_privacy.get_item_metadata(i)) == p:
			_privacy.select(i)
	if not YouTube.PRIVACIES.has(p):
		_privacy.select(0)
	var cat := str(b["category"])
	_select(_category, cat if YouTube.CATEGORIES.has(cat) else YouTube.CATEGORY)
	var policy := str(b["management_policy"])
	_select(_management, policy if YouTube.MANAGEMENT_POLICIES.has(policy) else "none")
	var th := str(b["thumbnail"])
	_select(_thumbnail, th if YouTube.THUMBNAILS.has(th) else YouTube.THUMBNAIL)
	_thumb_match.set_pressed_no_signal(bool(b["thumbnail_match"]))
	_wide.set_pressed_no_signal(bool(b.get("wide", false)))
	var wl := float(b.get("wide_length", 0.0))
	var wtext := Clock.text(wl) if wl > 0.0 else ""
	if _wide_length.text != wtext and _wide_seconds() != wl:
		_wide_length.text = wtext
	wide_changed.emit()
	_thumb_seen = []
	_chan = {"id": str(b["channel"]), "name": str(b["channel_name"])}
	if String(_chan["id"]).is_empty():
		_chan = _first_channel()
	_client_pick = str(b["client"])
	if String(_chan["id"]) != _looked:      # another channel's playlists are not this one's
		_lists = []
		_looked = ""
	_list = {"id": str(b["playlist"]), "title": str(b["playlist_title"])}
	_fill_playlists()
	_seen = []
	refresh()
	if not why.is_empty():
		_unfound = {"ref": named["profile"], "shown": KeptVersions.what(_profile_of(_block()))}


func _privacy_key() -> String:
	return String(_privacy.get_item_metadata(maxi(0, _privacy.selected))) if _privacy.item_count > 0 else YouTube.PRIVACY


func _category_key() -> String:
	return String(_category.get_item_metadata(_category.selected)) if _category.selected >= 0 else YouTube.CATEGORY


## The policy applied after this upload joins its playlist; None by default, including on older notes.
func management_policy() -> String:
	return String(_management.get_item_metadata(_management.selected)) if _management.selected >= 0 else "none"


## The thumbnail picked ([constant YouTube.THUMBNAILS]).
func thumbnail() -> String:
	return String(_thumbnail.get_item_metadata(_thumbnail.selected)) if _thumbnail.selected >= 0 else YouTube.THUMBNAIL


## Select the item of [param box] whose metadata is [param key].
static func _select(box: OptionButton, key: String) -> void:
	for i in box.item_count:
		if String(box.get_item_metadata(i)) == key:
			box.select(i)


## A wide version of a portrait export, as the card says: `{length}` (seconds, 0 for the portrait one's), {} for none. Made
## whether or not the export goes up; it goes up to YouTube where the portrait one does.
func wide() -> Dictionary:
	return {"length": _wide_seconds()} if _wide.button_pressed else {}


# The wide version's length typed, m:ss or seconds; 0 for none or one that does not read.
func _wide_seconds() -> float:
	var t := _wide_length.text.strip_edges()
	if t.is_empty():
		return 0.0
	return maxf(Clock.parse(t), 0.0)


## Is an export of this note to go up?
func ticked() -> bool:
	return _upload.button_pressed


## Does the writer write each episode's tags over the note's?
func writes_tags() -> bool:
	return _write_tags.button_pressed


## Does the writer write each episode a description of its own? Not for a note that is its own episode ([method describe]), whose
## description is written here.
func writes_description() -> bool:
	return _write_desc.button_pressed and not _desc.visible


## The description an upload from episode folder [param folder] says: its own where it has one ([YouTubeDescription]), else [param
## fallback], the show's.
func description_of(folder: String, fallback: String) -> String:
	var own := YouTubeDescription.written_in(folder) if writes_description() else ""
	return own if not own.is_empty() else fallback


## The note is described here from now on: the box shows, and its words go up first. It is its own episode, so the tags
## written are the note's.
func describe() -> void:
	_desc.visible = true
	_words.visible = true
	_write_tags.text = "Write the note's tags"
	_write_desc.visible = false


## The tags an upload from episode folder [param folder] goes up with: those it wrote for itself while each episode writes its
## own ([YouTubeTags]), else [param fallback], the note's line.
func tags_of(folder: String, fallback: PackedStringArray) -> PackedStringArray:
	var own := YouTubeTags.written_in(folder) if writes_tags() else PackedStringArray()
	return own if not own.is_empty() else fallback


## [param tags], edited by hand, kept as episode folder [param folder]'s own where it wrote some ([method tags_of]).
func keep_tags(folder: String, tags: PackedStringArray) -> void:
	var err := YouTubeTags.rewrite_in(folder, tags) if writes_tags() else ""
	if not err.is_empty():
		noted.emit("The episode's tags could not be saved: " + err)


## The description written here, "" when the box is not shown.
func description() -> String:
	return _desc.text.strip_edges() if _desc.visible else ""


## The steps this card makes from the note's episodes ([EpisodeStep]): each episode's description, while [method
## writes_description], its tags, listed only while [method writes_tags] (see [method YouTubeTags.wanted]), and its thumbnail,
## only while it is Painted.
func episode_steps() -> Array:
	return [_described, _tags, _thumb]


## What it hands the note's Pipeline card: those steps, as a section of its own ([EpisodeSteps]).
func pipeline() -> PipelineSection:
	return _section


## The note's names are [param writer]'s (its Contents card's) from now on: %title% its Title (else the note's file name), and
## each other field a macro names ([method Macros.fields]) as it stands there, every row shown. Every panel that shows this card
## calls it.
func name_from(writer: ScriptWriter) -> void:
	_names = writer
	for k in Macros.fields():
		writer.show_field(k)
	refresh()


## What the title's macros are worth now, and so which this note fills: the Contents card's fields ([method Macros.fields]),
## under what the panel adds ([member values]). {} while no panel has bound the card: it fills nothing, and nothing goes up.
func values_now() -> Dictionary:
	if _names == null:
		return {}
	var v := {}
	for k in Macros.fields():
		v[k] = _names.field_value(k)
	v["title"] = _names.title_or_name()
	var more: Variant = values.call() if values.is_valid() else {}
	if more is Dictionary:
		v.merge(more, true)
	return v


## The macros' values: [param given] (an export's own - the episode it rendered) laid over the note's now.
func _values(given: Dictionary) -> Dictionary:
	var v := values_now()
	v.merge(given, true)
	return v


## Why the title cannot go up as it stands ("" when it can), with the macros' [param given] values laid over the note's now:
## it names a macro the note does not fill ([method Macros.unfilled]), no panel ever said what the note is called, or it is
## longer than YouTube takes ([method YouTube.title_problem]).
func why_not(given := {}) -> String:
	var v := _values(given)
	if v.is_empty():
		return "This panel never says what the note is called, so the title cannot be made here."
	var out := Macros.unfilled(template(), v)
	if out.is_empty():
		return YouTube.title_problem(Macros.line(template(), v))
	var said := PackedStringArray()
	for k in out:
		said.append("%s (%s)" % [Registry.label(Macros.ROWS, k), Registry.blurb(Macros.ROWS, k)])
	return "The title names %s, which this note does not have: take %s out of the title, or nothing goes up." % [
		" and ".join(said), "it" if out.size() == 1 else "them"]


## Why the targets cannot take an upload as they stand ("" when they can): none is picked, or one is not ready
## (tiktok_rows.gd's `why_not`).
func why_not_targets() -> String:
	var to := targets()
	if to.is_empty():
		return "Pick where it goes up (Goes to), or nothing goes up."
	if to.has("tiktok") and not _tt.why_not().is_empty():
		return _tt.why_not()
	return ""


## What YouTube still needs before an upload can go - a client, a channel, its sign-in - "" for nothing. Said under the title
## while the box is ticked; an export goes on without it, its upload waiting for Sign in and Resume.
func why_not_signed() -> String:
	if not ticked() or not targets().has("youtube"):
		return ""
	var id := String(_chan["id"])
	if not YouTube.has_client():
		return "Set up your Google client below (Set up…) to upload to YouTube."
	if id.is_empty():
		return "Sign in to a channel below (+) to upload to YouTube."
	var need := [YouTube.SCOPE, YouTube.PLAYLIST_SCOPE] if not String(_list["id"]).is_empty() else [YouTube.SCOPE]
	if not YouTube.signed_in(id) or not YouTube.missing_scopes(need, id).is_empty():
		return "Sign in below to upload to %s." % _channel_name()
	return ""


## The title box's tooltip: what each macro the note fills stands for - only those.
static func _title_tip(v: Dictionary) -> String:
	return ("The video's title, made of the words written here and these macros: %s What a missing one leaves "
		% Macros.said(v) + "(a dangling \": \") goes, and a name is never said twice. YouTube takes 100 characters.")


## The title as it goes up: the template, its macros filled from [param given] laid over
## [method values_now], the note as it stands now.
func title_now(given := {}) -> String:
	var v := _values(given)
	return YouTube.title_line(Macros.line(template(), v))


## The title's template as it stands: the field's, else the one a new card starts with.
func template() -> String:
	return _title.text if not _title.text.strip_edges().is_empty() else YouTube.TITLE_TEMPLATE


## What an upload of [param take] says (see [member Exporter.upload_provider]): [param base] (the panel's own part: its
## description, tags, the episode's folder and record, and the macros' `values` when they are not the panel's as it stands now)
## with this card's title, privacy, category, playlist (its id and title), channel and thumbnail ([method thumbnail_of]) laid over
## it, and the description written here ([method describe]) before the panel's, the macros in both filled as the title's are. {}
## when nothing is to go up: the box is clear, or the panel has nothing ({}); `{refused: why}` when its title cannot be made
## ([method why_not]) or its words are longer than a target takes. Where the base's tags are a line its episodes share
## (`shared_tags`), an episode's folder that holds tags it wrote for itself goes up with those ([method tags_of]), and `tags_kept`
## says one with none keeps its video's. With [param any] it describes the upload with the box clear too: what a video already up
## says ([YouTubeLive]).
func meta(base: Dictionary, take := "", any := false) -> Dictionary:
	if (not ticked() and not any) or base.is_empty():
		return {}
	var held: Variant = base.get("values", {})
	var why := why_not(held if held is Dictionary else {})
	if why.is_empty():
		why = why_not_targets()
	if not why.is_empty():
		return {"refused": why}
	var out := base.duplicate()
	if bool(base.get("shared_tags", false)):
		var written := tags_of(str(base.get("folder", "")), PackedStringArray())
		if not written.is_empty():
			out["tags"] = Array(written)
		out["tags_kept"] = written.is_empty() and writes_tags()
	out["targets"] = targets()
	if targets().has("tiktok"):
		out["tiktok"] = _tt.part()
	var own := description()
	if not own.is_empty():
		var theirs := str(out.get("description", "")).strip_edges()
		out["description"] = own + ("\n\n" + theirs if not theirs.is_empty() else "")
	var given: Variant = out.get("values", {})
	out.erase("values")
	out["title"] = title_now(given if given is Dictionary else {})
	if out.has("description"):
		out["description"] = Macros.fill(str(out["description"]), _values(given if given is Dictionary else {}))
	out["privacy"] = _privacy_key()
	out["category"] = _category_key()
	out["playlist"] = String(_list["id"])
	out["playlist_title"] = String(_list["title"])
	# words longer than where they go up takes are refused, never cut
	var long := YouTube.description_problem(YouTube.description_of(out)) if targets().has("youtube") else ""
	if long.is_empty() and targets().has("tiktok"):
		long = TikTokRows.TikTok.caption_problem(out)
	if not long.is_empty():
		return {"refused": long}
	out["management_policy"] = management_policy()
	out["channel"] = String(_chan["id"])
	out["channel_name"] = _channel_name()
	out["client"] = _client_key()
	out.merge(thumbnail_of(take, String(out.get("folder", ""))), true)
	out.erase("folder")
	return out


## The thumbnail an upload of [param take] takes, as the card's Thumbnail says: `{thumbnail}` (an image, a painted one in
## [param folder]), `{thumbnail_at}` (a moment of the take, its frame taken there), or neither, with `thumbnail_why` when the
## choice cannot be had; YouTube's goes up then.
func thumbnail_of(take: String, folder: String) -> Dictionary:
	match thumbnail():
		"title":
			var o := Openings.of_take(take, {"opening": Director.opening_shown(), "intro": Director.intro_hold})
			var at := _title_at(String(o["opening"]), float(o["intro"]))
			if at < 0.0:
				return {"thumbnail_why": "the video does not open on its title (Opening, on the Intro & outro card)"}
			return {"thumbnail_at": at}
		"painted":
			if folder.is_empty():
				return {"thumbnail_why": "nothing on this note makes an episode to paint one for"}
			var img := YouTubeThumbnail.image_in(folder)
			if img.is_empty():
				return {"thumbnail_why": "no thumbnail is painted for this episode yet"}
			return {"thumbnail": img}
	return {}


## The line under the title: how it goes up, and where this note's episode already is.
func refresh() -> void:
	if _preview == null:
		return
	_words.visible = _desc.visible or extra.get_child_count() > 0
	var v := values_now()
	# only when it changes
	var tip := _title_tip(v)
	if tip != _tip:
		_tip = tip
		_title.tooltip_text = tip
	var why := why_not(v)
	if why.is_empty() and ticked():
		why = why_not_targets()
	var t := title_now(v) if not v.is_empty() else ""
	if not why.is_empty():
		_preview.text = "⚠  " + why
	else:
		_preview.text = ("Goes up as \"%s\"" % t) if not t.is_empty() else "The title is empty: the export's file name is used."
		if not why_not_signed().is_empty():
			why = why_not_signed()
			_preview.text += "\n⚠  " + why
	if _preview.has_theme_color_override("font_color") == why.is_empty():
		if why.is_empty():
			_preview.remove_theme_color_override("font_color")
		else:
			_preview.add_theme_color_override("font_color", Color(1.0, 0.85, 0.6))
	var to := targets()
	_yt_box.visible = to.has("youtube")
	_tt.visible = to.has("tiktok")
	if _tt.visible:
		_tt.refresh()
	_refresh_account()
	_refresh_tags()
	_refresh_thumbnail()
	_follow_refine()
	var public := _privacy_key() == "public"
	_management.disabled = not public
	_management_note.visible = management_policy() != "none"
	_management_note.text = ("Kept for when the video is Public: switch Visibility to Public and it runs then." if not public
		else "Choose a playlist above to apply this policy." if String(_list["id"]).is_empty()
		else "As the video goes Public, all other Public videos you own in this playlist become Unlisted. Private videos and scheduled publication stay unchanged.")
	_look_quietly()
	_live.look()


func _refresh_account() -> void:
	var ex := _exporter()
	var has_client := YouTube.has_client()
	var all := YouTube.channels()
	var id := String(_chan["id"])
	var kept := YouTube.channel(id)
	var signed := YouTube.signed_in(id)
	var lists := YouTube.granted(YouTube.PLAYLIST_SCOPE, id)
	var own := YouTube.channel_client(id)
	if _client_pick == own:
		_client_pick = ""            # the channel signed in through it since: nothing is left to choose
	var clients := YouTube.clients()
	var through := _client_key()
	var moves := signed and not through.is_empty() and through != own
	var p := YouTube.pending()
	var busy := ex != null and bool(ex.youtube_busy())
	var yt: YouTube = ex.youtube() if ex != null else null
	var phase := String(yt.phase) if yt != null else ""
	var pct := int(round(float(yt.progress) * 100.0)) if yt != null else 0
	var now := [has_client, all, _chan, signed, lists, p.get("file", ""), p.get("channel", ""), busy, phase, pct,
		ex != null, _loading, clients, through, own, targets(),
		String((ex.call("tiktok") as Object).get("phase")) if ex != null and ex.call("tiktok") != null else ""]
	if now == _seen:
		return
	_seen = now
	_fill_channels(all)
	_fill_clients(clients, through)
	var named := _channel_name()
	var via := YouTube.client_name(YouTube.client(through)) if not through.is_empty() else "your Google client"
	var no_client := ("No Google client yet: uploads go through your own Google Cloud project's "
		+ "OAuth client. Set up… makes it, once.")
	if ex == null:
		_account.text = "Uploads are made by the export, which this window does not have."
	elif id.is_empty():
		_account.text = no_client if not has_client \
			else "No channel yet: + signs in to one. The browser opens, and you choose the channel there."
	elif not signed:
		_account.text = ("%s is not signed in here%s. Signing in opens the browser, through %s: choose that channel there."
			% [named, " (its sign-in lapsed)" if not kept.is_empty() else "", via])
	else:
		var title := String(kept.get("title", ""))
		_account.text = "Uploads go to %s%s - signed in through %s%s." \
			% [named, (" (%s)" % title) if not title.is_empty() and title != named else "",
			YouTube.client_name(YouTube.client(own)), ", playlists too" if lists else ", uploads only"]
		if moves:
			_account.text += " Signing in again moves it to %s; until that lands, it stays as it is." % via
	_sign.visible = ex != null and not id.is_empty() and (not signed or moves or not lists)
	_sign.text = "Sign in again" if moves else "Sign in"
	_sign.tooltip_text = ("Open the browser to sign in to %s through %s, to upload, see its playlists and change its videos "
		+ "from here. Choose that channel there.") % [named, via]
	_remove.visible = ex != null and not kept.is_empty()
	_remove.tooltip_text = ("Sign out of %s - Google is asked to revoke the sign-in - and take it off the list. "
		% named + "Notes that upload to it keep its name, to sign in again.")
	_client.visible = ex != null
	_client.text = "Add another…" if has_client else "Set up…"
	_client.tooltip_text = ("Make or import another Google OAuth client - another "
		+ "Cloud project's, for its own quota or test users. It joins the Client list above, and no channel "
		+ "changes the client it signed in with." if has_client else "Make your Google OAuth client in three steps, "
		+ "or import one you have. It stays on this machine, readable only by you.")
	var waiting := not p.is_empty() and FileAccess.file_exists(str(p.get("file", "")))
	_resume.visible = ex != null and waiting and not busy
	var last := String(ex.call("youtube_last_export")) if ex != null and ex.has_method("youtube_last_export") else ""
	var tt_busy := String(now[now.size() - 1]) in ["uploading", "processing"]
	_again.visible = ex != null and not last.is_empty() and not waiting and not busy and not tt_busy and not targets().is_empty()
	_again.text = "Upload %s again to %s…" % [last.get_file(), _targets_named()]
	_again.tooltip_text = ("Send this note's saved export up again to %s as a new video, as the card says now - its title, "
		% _targets_named() + "description, tags, thumbnail and playlist. For a file repaired or made again after it went up, "
		+ "or a target picked after it did; the video before stays where it is.")
	var to := YouTube.name_of(YouTube.channel(str(p.get("channel", ""))))
	_resume.text = "Resume the upload of %s%s" % [str(p.get("file", "")).get_file(), (" to " + to) if not to.is_empty() else ""]
	if busy and phase == "uploading":
		_state.text = "Uploading … %d%%" % pct
	elif busy:
		_state.text = "An upload waits for its sign-in."
	elif _loading:
		_state.text = "Loading your playlists…"
	else:
		_state.text = ""
	_state.visible = not _state.text.is_empty()


func _exporter() -> Exporter:
	if exporter != null:
		return exporter
	return Exporter.of(self)


## Ticked or cleared, simply: what an upload still needs (a client, a sign-in) is said under the title, and Sign in below does
## it - nothing opens a browser but a press of it.
func _on_tick(_on: bool) -> void:
	refresh()


## What the card's sign-in asks for: uploads, and the playlists and changing its videos ([YouTubeLive]).
func _scopes() -> Array:
	return [YouTube.SCOPE, YouTube.PLAYLIST_SCOPE]


func _on_sign() -> void:
	var ex := _exporter()
	if ex == null:
		return
	ex.youtube_sign_in(Callable(), _scopes(), String(_chan["id"]), String(_chan["name"]), _client_key(), true)
	_seen = []


func _on_remove() -> void:
	var ex := _exporter()
	if ex != null and not String(_chan["id"]).is_empty():
		ex.youtube_sign_out(String(_chan["id"]))
	_seen = []


# --- the episode's tags --------------------------------------------------------------------------

## Under the list, while the box is ticked: what the writer is doing to it for the episode the card that makes it shows, or
## that nothing on the note makes an episode. Drawn again only when something it says has changed.
func _refresh_tags() -> void:
	var on := writes_tags()
	var feed: EpisodeFeed = _tags.shown if on else null
	var st := _tags.state(feed) if feed != null else ""
	var words := feed != null and not feed.about().is_empty()
	var stale := feed != null and not _tags.made(feed).is_empty() and not _tags.fresh(feed)
	var now := [on, feed.folder() if feed != null else "", feed.made_by() if feed != null else "", st, words, stale,
		_tags.said(feed) if st == "failed" else ""]
	if now == _tags_seen:
		return
	_tags_seen = now
	var row := "⟳ on its Tags row in the Pipeline"
	var t := ""
	if not on:
		t = ""
	elif feed == null:
		t = "Nothing on this note makes episodes, so nothing writes their tags: the tags above go up as they are."
	elif st == "running" or st == "queued":
		t = "Writing this episode's tags… They replace the tags above when they are in."
	elif st == "failed":
		t = "⚠  This episode's tags could not be written: %s. The tags above go up as they are; %s tries again." % [
			_tags.said(feed), row]
	elif st == "ready":
		t = "This episode's tags are written: they replaced the tags above, which are what goes up. %s writes them again." % row
	elif not words:
		t = "This episode's tags are written once its words are, along with it, replacing the tags above."
	elif stale:
		t = "This episode's words were written again after its tags: %s writes new ones over the tags above, and so does %s." % [
			row, feed.made_by()]
	else:
		t = "No tags are written for this episode yet: %s writes them over the tags above, and so does %s." % [
			row, feed.made_by()]
	_tags_note.text = t
	_tags_note.visible = not t.is_empty()


# --- the thumbnail -------------------------------------------------------------------------------

## Under the thumbnail: the writer and painter rows of a painted one, what goes up as it stands (a frame of the title screen
## and when, or what the painter is doing for the episode shown) and the painted one itself. Drawn again only when something
## it says has changed.
func _refresh_thumbnail() -> void:
	var th := thumbnail()
	var feed := _thumb_feed()
	var st := _thumb.state(feed) if feed != null else ""
	var img := _thumb.image(feed) if feed != null else ""
	var words := feed != null and not feed.about().is_empty()
	var stale := feed != null and not _thumb.made(feed).is_empty() and not _thumb.fresh(feed)
	var n := _thumb.versions(feed).size() if feed != null else 0
	var at := _thumb.chosen(feed) if feed != null else -1
	var none_to_match := feed != null and _thumb.matching() and feed.pictures().is_empty()
	var screen := _title_screen.shown_in(_episode_folder()) if th == "title" else {"path": "", "at": 0}
	var now := [th, Director.opening_shown(), Director.intro_hold, feed.made_by() if feed != null else "", feed.folder() if feed
		!= null else "",
		st, img, FileAccess.get_modified_time(img) if not img.is_empty() else 0, words, stale, n, at, none_to_match,
		_thumb.said(feed) if st in ["failed", "running", "queued"] else "", screen]
	if now == _thumb_seen:
		return
	_thumb_seen = now
	_thumb_steps.visible = th == "painted" and n > 0
	_thumb_back.visible = n > 1
	_thumb_on.visible = n > 1
	_thumb_at.visible = n > 1
	_thumb_at.text = "v%d/%d" % [at + 1, n]
	_thumb_back.disabled = at <= 0
	_thumb_on.disabled = at >= n - 1
	if _thumb_window != null and _thumb_window.visible:
		_fill_thumb_window()
	_thumb_match.visible = th == "painted"
	var row := "⟳ on its Thumbnail row in the Pipeline"
	var t := ""
	match th:
		"title":
			var moment := _title_moment()
			var titled := moment >= 0.0
			if titled and not String(screen["path"]).is_empty():
				t = ("A frame of the title screen, %.1f s in, goes up as the thumbnail - shown here as the stage had it on the "
					+ "last Play from the top, %s.") % [moment, _caught_when(int(screen["at"]))]
			elif titled and _episode_folder().is_empty():
				t = "A frame of the title screen, %.1f s in, goes up as the thumbnail." % moment
			elif titled:
				t = ("A frame of the title screen, %.1f s in, goes up as the thumbnail. Play the note from the top and it shows "
					+ "here as the stage has it then.") % moment
			elif Format.uses(Director.resolved_format(), "opening"):
				t = "⚠  This note does not open on its title (Opening, on the Intro & outro card): YouTube chooses the thumbnail."
			else:
				t = "⚠  This note's picture has no title screen: YouTube chooses the thumbnail."
		"painted":
			if feed == null:
				t = "⚠  Nothing on this note makes episodes, so nothing paints their thumbnails: YouTube chooses."
			elif st == "running" or st == "queued":
				t = "%s this episode's thumbnail: %s…" % ["Refining" if _refine_feed == feed else "Painting", _thumb.said(feed)]
			elif st == "failed":
				t = "⚠  This episode's thumbnail could not be painted: %s. YouTube chooses one until %s tries again." % [
					_thumb.said(feed), row]
			elif not img.is_empty() and stale:
				t = ("This thumbnail was painted before the episode's words were written again: it goes up as it is until "
					+ "%s paints another.") % row
			elif not img.is_empty() and n > 1:
				t = "The thumbnail shown goes up with this episode - ‹ › picks another of the %d painted. %s paints one more." \
					% [n, row]
			elif not img.is_empty():
				t = "This episode's thumbnail goes up with it. %s paints another, and this one is kept." % row
			elif not words:
				t = "This episode's thumbnail is painted once its words are written, along with it."
			else:
				t = "No thumbnail is painted for this episode yet: %s paints one, and so does %s. Until then YouTube chooses." % [
					row, feed.made_by()]
	if th == "painted" and none_to_match and not t.begins_with("⚠"):
		t += " This episode has no pictures of its own yet, so there is no look to match: it is painted free of one."
	_thumb_note.text = t
	_thumb_note.visible = not t.is_empty()
	_show_picture(img if th == "painted" else _title_shown())


func _thumb_button(text: String, tip: String) -> Button:
	var b := Controls.button(text, tip)
	b.add_theme_font_size_override("font_size", 12)
	_thumb_steps.add_child(b)
	return b


## The episode shown, while its thumbnail is Painted; null otherwise.
func _thumb_feed() -> EpisodeFeed:
	return _thumb.shown if thumbnail() == "painted" else null


## ‹ or › ([param step] -1 or 1): the thumbnail painted before or after the one shown goes up instead.
func _choose_thumb(step: int) -> void:
	var feed := _thumb_feed()
	if feed == null:
		return
	var err := _thumb.choose(feed, _thumb.chosen(feed) + step)
	if not err.is_empty():
		noted.emit("The thumbnail could not be chosen: %s." % err)
	# (what was said of the version shown before is not said of this one)
	if _refine_feed == null:
		_say_refine("")
	_refresh_thumbnail()


## ✕, pressed twice: the thumbnail shown is deleted, its painting too.
func _delete_thumb() -> void:
	var feed := _thumb_feed()
	if feed == null:
		return
	var err := _thumb.delete(feed, _thumb.chosen(feed))
	if not err.is_empty():
		noted.emit("The thumbnail could not be deleted: %s." % err)
	_refresh_thumbnail()


## A delete pressed twice ([ArmedDelete]), as a picture's version is deleted on the Pictures card: the first press arms it for
## 3 s ("Delete?"), the second calls [param act].
func _armed_delete(text: String, act: Callable,
	tip := "Delete this thumbnail - its painting too. The one before it goes up instead, or none.") -> Button:
	var b := ArmedDelete.button(text, act, tip)
	b.add_theme_font_size_override("font_size", 12)
	return b


## The thumbnail at full size, in the window a picture opens in on the Pictures card ([PictureWindow]): the one chosen, what
## the writer asked of it, and its versions to step through or delete there. Escape or the window's close hides it.
func open_thumbnail() -> void:
	if (_thumb_feed() == null and _title_shown().is_empty()) or not is_inside_tree():
		return
	_fill_thumb_window()
	_thumb_window.open_over(self)


## What the full-size window holds for the thumbnail chosen now (drawn again whenever the card's is, [method
## _refresh_thumbnail]), hidden once there is none.
func _fill_thumb_window() -> void:
	if _thumb_window == null:
		_thumb_window = PictureWindow.new()
		add_child(_thumb_window)
	var screen := _title_shown()
	if not screen.is_empty():
		var feed_now := _section.current() if _section != null else null
		var named := feed_now.episode_title() if feed_now != null else ""
		_thumb_window.fill("Thumbnail  ·  title screen%s" % ("  ·  " + named if not named.is_empty() else ""), screen,
			("The stage as it stood %.1f s into the last Play from the top, %s, the Look over it, cut to YouTube's shape. What "
			+ "goes up is that moment of the export.") % [Openings.title_moment(Director.intro_hold),
			_caught_when(int(_title_screen.shown_in(_episode_folder())["at"]))], 0, 1)
		return
	var feed := _thumb_feed()
	var vs := _thumb.versions(feed) if feed != null else []
	if vs.is_empty():
		_thumb_window.clear()
		_thumb_window.hide()
		return
	var at := _thumb.chosen(feed)
	var v: Dictionary = vs[at]
	var words := String(v.get("words", ""))
	var asked := String(v.get("refined", ""))
	var refine := Controls.button("Refine…", REFINE_TIP)
	refine.pressed.connect(func() -> void: toggle_refine(refine))
	refine.toggle_mode = true
	refine.visible = not Asking.painters().is_empty()
	refine.set_pressed_no_signal(_refine != null and is_instance_valid(_refine) and RefineDock.is_open(_refine))
	_thumb_window.fill("Thumbnail  ·  %s" % (feed.episode_title() if not feed.episode_title().is_empty() else "this episode"),
		_thumb.image(feed), ("Its words: \"%s\"\n\n" % words if not words.is_empty() else "No words on it.\n\n")
		+ String(v.get("picture", ""))
		+ ("\n\nRefined from version %d: %s" % [int(v.get("refined_from", 0)), asked] if not asked.is_empty() else ""), at,
			vs.size(),
		"(painted before the words were written again)" if not _thumb.fresh(feed) else "", _choose_thumb,
		[refine, _armed_delete("Delete this version", _delete_thumb)])


## What Refine… says of itself, under the thumbnail and in its window.
const REFINE_TIP := ("Have a painter change only what you say in the thumbnail shown - its words, a face, a color - and keep the "
	+ "rest. It makes a new version, which goes up; the one it was made from stays a version before it.")


## The Refine button's toggle: the thumbnail shown at full size with its Refine docked into its window ([method open_refine]), or
## the Refine folded away where it stands open; [param button] pressed while open.
func toggle_refine(button: BaseButton = null) -> void:
	if _refine != null and is_instance_valid(_refine) and RefineDock.is_open(_refine):
		_refine.fold()
	else:
		open_refine()
	RefineDock.show_on(button, _refine)
	RefineDock.show_on(_thumb_refine, _refine)


## Refine…: the thumbnail shown at full size, its Refine ([PropRefine]) docked into its window, repainted by the note's Painter.
func open_refine() -> void:
	var feed := _thumb_feed()
	if feed == null or _thumb.versions(feed).is_empty() or not is_inside_tree():
		return
	if _refine == null or not is_instance_valid(_refine):
		_refine = PropRefine.new("picture")
		add_child(_refine)
		_refine.asked.connect(_refine_asked)
		_refine.stopped.connect(func() -> void:
			if _refine_feed == null:
				return
			_thumb.stop(_refine_feed)
			_refine_feed = null
			_refine.working(false)
			_say_refine("Stopped: nothing was added."))
	if not _thumb_window_open():
		open_thumbnail()
	var v: Dictionary = _thumb.versions(feed)[_thumb.chosen(feed)]
	var words := String(v.get("words", ""))
	_refine.open_for("thumbnail v%d%s" % [_thumb.chosen(feed) + 1, (" \"%s\"" % words) if not words.is_empty() else ""],
		_thumb_window)
	_refine.working(_refine_feed != null)


func _thumb_window_open() -> bool:
	return _thumb_window != null and _thumb_window.visible


## Refining asked for: the thumbnail shown handed to the painter picked, with the author's words.
func _refine_asked(direction: String, pick: Dictionary) -> void:
	var feed := _thumb_feed()
	if _refine_feed != null or feed == null:
		return
	var at := _thumb.chosen(feed)
	var err := _thumb.refine(feed, at, direction, pick)
	if not err.is_empty():
		_refine.say("Not refined: %s." % err)
		return
	_refine_feed = feed
	_refine_from = at
	_refine_n = _thumb.versions(feed).size()
	_refine.working(true)
	_say_refine("Starting…")
	# asked, the words fold away as a prop's do: the painter is followed under the picture, and Refine… opens them again, Stop
	# and all
	_refine.set_direction("")
	_refine.fold()
	RefineDock.show_on(_thumb_refine, _refine)
	_fill_thumb_window()


## While a thumbnail is refined, its painter's line under the picture shown whole and in its Refine, open or folded; once it
## ends, what came of it, the new version shown.
func _follow_refine() -> void:
	if _refine_feed == null:
		return
	var feed := _refine_feed
	if _thumb.busy(feed):
		_say_refine("A painter is refining it: %s…" % _thumb.said(feed).trim_prefix("painter ").strip_edges())
		return
	_refine_feed = null
	if _refine != null and is_instance_valid(_refine):
		_refine.working(false)
	var n := _thumb.versions(feed).size()
	if n > _refine_n:
		_say_refine("Made version %d from version %d. It is shown now and goes up; ‹ previous steps back to the one before."
			% [n, _refine_from + 1])
		_thumb_seen = []
		_refresh_thumbnail()
	else:
		var why := _thumb.lost(feed)
		_say_refine("Not refined: %s." % (why if not why.is_empty() else "the painter made nothing"))


## [param line] said of the thumbnail's refining: under the picture shown whole ([method PictureWindow.say]) and in its Refine.
func _say_refine(line: String) -> void:
	if _refine != null and is_instance_valid(_refine):
		_refine.say(line)
	if _thumb_window != null and is_instance_valid(_thumb_window):
		_thumb_window.say(line)


## The episode's folder, absolute - where its title screen is kept - whatever the Thumbnail is; "" with no episode.
func _episode_folder() -> String:
	var feed := _section.current() if _section != null else null
	return feed.folder() if feed != null else ""


## When the title screen stands whole, seconds into the take ([method Openings.title_moment]); below zero while the note
## does not open on its title.
func _title_moment() -> float:
	return _title_at(Director.opening_shown(), Director.intro_hold)


## Where a show's title screen stands whole, seconds into its take, -1 for none: an opening that titles it ([Openings]), else
## where its format shows its title of its own (a pop-up book's closed cover, [method Format.title_at]), past the intro.
static func _title_at(opening: String, intro: float) -> float:
	if Openings.titled(opening):
		return Openings.title_moment(intro)
	var own := Format.title_at(Director.resolved_format())
	return intro + own if own >= 0.0 else -1.0


## The title screen caught for the episode, while the Thumbnail is Title screen and the note opens on its title; "" otherwise.
func _title_shown() -> String:
	if thumbnail() != "title" or _title_moment() < 0.0:
		return ""
	return String(_title_screen.shown_in(_episode_folder())["path"])


## When a preview was caught ([param at], the file's time) as a line says it: "today at 21:20", "Oct 3 at 9:05".
static func _caught_when(at: int) -> String:
	var local := Time.get_datetime_dict_from_unix_time(at + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	return "%s at %d:%02d" % [NoteTile.when(at), int(local["hour"]), int(local["minute"])]


## The thumbnail at [param path] on the card (a painted one, or the title screen caught), read again only when it changes;
## none for "".
func _show_picture(path: String) -> void:
	var key := ("%s|%d" % [path, FileAccess.get_modified_time(path)]) if not path.is_empty() else ""
	if key == _thumb_shown:
		return
	_thumb_shown = key
	var img := Image.load_from_file(path) if not path.is_empty() else null
	_thumb_view.texture = ImageTexture.create_from_image(img) if img != null and not img.is_empty() else null
	_thumb_view.visible = _thumb_view.texture != null


# --- the channel ---------------------------------------------------------------------------------

## The channel a note with none takes: the first one kept here, else none.
static func _first_channel() -> Dictionary:
	var all := YouTube.channels()
	return {"id": String(all[0]["id"]), "name": String(all[0]["name"])} if not all.is_empty() else {"id": "", "name": ""}


## What the note's channel is called: as kept here, else as the block remembers it, else its id.
func _channel_name() -> String:
	var kept := YouTube.channel(String(_chan["id"]))
	if not kept.is_empty():
		return String(kept["name"])
	return String(_chan["name"]) if not String(_chan["name"]).is_empty() else String(_chan["id"])


## The note's channel is [param id] from now on: its uploads go there. Another channel's playlists are not this one's, so the
## playlist is cleared.
func pick_channel(id: String) -> void:
	if id == String(_chan["id"]):
		return
	var kept := YouTube.channel(id)
	_chan = {"id": id, "name": String(kept.get("name", ""))}
	_client_pick = ""
	_list = {"id": "", "title": ""}
	_lists = []
	_fill_playlists()
	_seen = []
	refresh()


## The toggles: a channel each, in the order they were signed in to, the note's pressed (its own, dimmed, when it is not
## signed in here), and "+" last.
func _fill_channels(all: Array) -> void:
	for c in _chips.get_children():
		if c != _add:
			_chips.remove_child(c)
			c.queue_free()
	var listed := false
	for d: Dictionary in all:
		_chip(String(d["id"]), String(d["name"]), String(d["title"]), bool(d["signed_in"]))
		listed = listed or String(d["id"]) == String(_chan["id"])
	if not String(_chan["id"]).is_empty() and not listed:
		_chip(String(_chan["id"]), _channel_name(), "", false)
	_chips.move_child(_add, _chips.get_child_count() - 1)


## A channel's toggle, told on and off at a glance ([method Card.toggle_look]); dimmed where it is not signed in here.
func _chip(id: String, name: String, title: String, signed: bool) -> void:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = _chip_group
	b.focus_mode = Control.FOCUS_NONE
	b.set_pressed_no_signal(id == String(_chan["id"]))
	Card.toggle_look(b, FAMILY, name)
	b.modulate = Color(1, 1, 1, 1.0 if signed else 0.55)
	b.tooltip_text = ("%s%s\nThis note's uploads go to the channel pressed."
		% [title if not title.is_empty() and title != name else name,
		"" if signed else " - not signed in here"])
	b.pressed.connect(_on_channel.bind(id))
	_chips.add_child(b)


## A toggle pressed: the note's uploads go there. With the box ticked, a channel not signed in (or
## whose sign-in may not do what this card asks) is signed in to at once, while the person is here.
func _on_channel(id: String) -> void:
	pick_channel(id)
	var ex := _exporter()
	if ticked() and ex != null and not YouTube.missing_scopes(_scopes(), id).is_empty():
		ex.youtube_sign_in(Callable(), _scopes(), id, _channel_name(), _client_key())


## "+": sign in to another channel, whichever the person picks, through the client shown, and make it the note's.
func _on_add() -> void:
	var ex := _exporter()
	if ex == null:
		noted.emit("Uploads are made by the export, which this window does not have.")
		return
	var then := func(landed: String) -> void:
		if is_instance_valid(self):
			pick_channel(landed)
			noted.emit("Signed in to %s: this note's uploads go there." % YouTube.name_of(YouTube.channel(landed)))
	ex.youtube_sign_in(then, [YouTube.SCOPE], "", "", _client_key())


# --- the client ----------------------------------------------------------------------------------

## The key of the client this note's next sign-in goes through ([method YouTube.client_for]): "" when none
## is kept here.
func _client_key() -> String:
	return YouTube.client_key(str(YouTube.client_for(_client_pick, String(_chan["id"])).get("client_id", "")))


## The list: each client by its project and the channels signed in through it, [param shown] selected. ✕
## only where no channel holds the one shown, since one that does would keep its copy and stay listed.
func _fill_clients(all: Array, shown: String) -> void:
	_clients.clear()
	var holds := false
	for d: Dictionary in all:
		var on := PackedStringArray(d["channels"])
		_clients.add_item(String(d["name"]) + (" (%s)" % ", ".join(on) if not on.is_empty() else ""))
		_clients.set_item_metadata(_clients.item_count - 1, String(d["key"]))
		if String(d["key"]) == shown:
			_clients.select(_clients.item_count - 1)
			holds = not on.is_empty()
	if all.is_empty():
		_clients.add_item("None yet")
	_clients.disabled = all.is_empty()
	_client_del.visible = not all.is_empty() and not holds


## A client picked: the note signs in through it from now on, and the channel's own is no pick at all.
func _on_client_picked(i: int) -> void:
	var key := String(_clients.get_item_metadata(i))
	_client_pick = "" if key == YouTube.channel_client(String(_chan["id"])) else key
	_seen = []
	refresh()


## ✕, pressed twice: the client shown is forgotten, and the list shows the next.
func _forget_client() -> void:
	var key := _client_key()
	YouTube.forget_client(key)
	if _client_pick == key:
		_client_pick = ""
	_seen = []
	refresh()


## The steps that make a client: the one imported is picked by the note, and their last step signs in to a channel through it.
func _on_client() -> void:
	var ex := _exporter()
	if ex != null:
		ex.youtube_setup(func() -> void:
			_client_pick = YouTube.client_key(str(YouTube.client().get("client_id", "")))
			_seen = [], _on_add)


## The saved export sent up again, asked first: it makes a new video on the channel.
func _on_again() -> void:
	var ex := _exporter()
	if ex == null:
		return
	var file := String(ex.call("youtube_last_export"))
	var ask := ConfirmationDialog.new()
	ask.title = "Upload again?"
	ask.dialog_autowrap = true
	ask.dialog_text = ("%s goes up again to %s as a new video, as this card says now. A video it made before stays where it "
		+ "is - remove or hide it there if this one replaces it.") % [file.get_file(), _targets_named()]
	ask.ok_button_text = "Upload"
	ask.confirmed.connect(func() -> void:
		var why := String(ex.call("youtube_upload_again"))
		_again_said.text = ("⚠  Not sent: " + why) if not why.is_empty() else ""
		_owe()
		ask.queue_free())
	ask.canceled.connect(ask.queue_free)
	add_child(ask)
	ask.popup_centered()


func _on_resume() -> void:
	var ex := _exporter()
	if ex != null:
		ex.youtube_resume()
	_seen = []


# --- the playlist --------------------------------------------------------------------------------

## The channel's playlists, loaded when its sign-in may see them (never a sign-in: Sign in below asks for that). The one the
## block names stays picked; one that has gone from the channel stays listed, marked, until another is picked. [param quiet]:
## nothing said, either way.
func load_playlists(quiet := false) -> void:
	var ex := _exporter()
	var id := String(_chan["id"])
	if ex == null or _loading:
		return
	if id.is_empty():
		if not quiet:
			noted.emit("No channel yet: + signs in to one.")
		return
	if not YouTube.granted(YouTube.PLAYLIST_SCOPE, id):
		if not quiet:
			noted.emit("Sign in below to see the channel's playlists.")
		return
	_loading = true
	_lists_at = Time.get_ticks_msec() / 1000.0
	_owe()
	_looked = id
	_seen = []
	var got: Dictionary = await ex.youtube().playlists(id)
	if not is_instance_valid(self):
		return
	_loading = false
	_seen = []
	if id != String(_chan["id"]):
		return                      # another channel was picked meanwhile: these are not its playlists
	if got.has("error"):
		if not quiet:
			noted.emit("⚠  The playlists could not be loaded: %s" % got["error"])
		return
	_lists = got["playlists"]
	_fill_playlists()
	if not quiet:
		noted.emit("%d playlist%s on the channel." % [_lists.size(), "" if _lists.size() == 1 else "s"])


## The playlists load by themselves: once a channel, as the card opens or its sign-in lands, when that sign-in may see them and
## the card is where the exporter is; again as the list opens. A sign-in that may only upload asks nothing: Sign in shows.
func _look_quietly() -> void:
	var id := String(_chan["id"])
	if not targets().has("youtube") or _loading or id.is_empty() or _looked == id:
		return
	if _exporter() != null and YouTube.granted(YouTube.PLAYLIST_SCOPE, id):
		load_playlists(true)


## The dropdown: None, the loaded playlists, and the block's own when it is not among them (among them, it takes the title
## YouTube gives it now, which the block keeps and the description names).
func _fill_playlists() -> void:
	_playlist.clear()
	_playlist.add_item("None")
	_playlist.set_item_metadata(0, {"id": "", "title": ""})
	var at := 0
	var listed := false
	for d: Dictionary in _lists:
		var extra_words := " (%s)" % String(d.get("privacy", "")) if String(d.get("privacy", "")) not in ["", "public"] else ""
		_playlist.add_item(String(d.get("title", "")) + extra_words)
		_playlist.set_item_metadata(_playlist.item_count - 1, {"id": String(d["id"]), "title": String(d.get("title", ""))})
		if String(d["id"]) == String(_list["id"]):
			at = _playlist.item_count - 1
			listed = true
			_list["title"] = String(d.get("title", ""))
	if not String(_list["id"]).is_empty() and not listed:
		var name := String(_list["title"]) if not String(_list["title"]).is_empty() else String(_list["id"])
		_playlist.add_item(name + ("  (not on the channel)" if not _lists.is_empty() else ""))
		_playlist.set_item_metadata(_playlist.item_count - 1, _list.duplicate())
		at = _playlist.item_count - 1
	_playlist.select(at)


func _on_playlist(i: int) -> void:
	var d: Variant = _playlist.get_item_metadata(i)
	_list = (d as Dictionary).duplicate() if d is Dictionary else {"id": "", "title": ""}
	refresh()


## Visibility [param privacy] shown as the followed video has it on YouTube ([YouTubeLive]), sending nothing.
func show_privacy(privacy: String) -> void:
	_select(_privacy, privacy)
	refresh()


## The playlist picked, by id; "" for none.
func playlist_id() -> String:
	return String(_list["id"])



