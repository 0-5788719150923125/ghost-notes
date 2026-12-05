extends VBoxContainer
class_name NoteUpload

## NoteUpload - a note read as it is written is its own episode. Nothing on such a note makes episodes (its words
## are the author's, read by a Voice or an Actor), so its YouTube card holds what a show's card holds for its
## episodes: the description its uploads take (the card's own box, [method YouTubeCard.describe]), the note's tags
## as one list (its `tags:` line), and the note as the episode its steps read ([Feed], [EpisodeStep]: the YouTube
## card's tags and painted thumbnail), whose rows are the note's Pipeline card's like any other
## ([method ReadingPanel.episode_feed]).
##
## An export that goes up makes them when they are not made from the words as they are (a painted thumbnail only
## while none is - [method YouTubeThumbnail.owed]): started as the take starts rendering ([method start]) and
## waited for once it is rendered ([method settled], at most [constant SETTLE_MOST]), so the upload takes the tags
## and thumbnail they made. What a step makes is kept in the note's own folder ([method folder_of]).
##
## Built by the [ReadingPanel] on its YouTube card when its publish says the note is its own episode
## ([method ReadingPublish.note_is_episode]); a show's card does all of this for its episodes itself.

const YouTube := preload("res://src/export/youtube.gd")
const TagField := preload("res://src/ui/tag_field.gd")

## How long an export waits for the steps an upload takes, in seconds (a painted thumbnail is a brief, then a
## painting).
const SETTLE_MOST := 360.0
## Where each note's folder is: what the steps made from its words. A gate points it at its own.
const ROOT := "user://readings"
static var root := ROOT

var reading: ReadingPanel
var youtube: YouTubeCard
var _feed: Feed
var _tags_field: TagField
var _tags_count: Label            # how many tags go up, and how much of YouTube's room they take ([method YouTube.count_of])
var _steps: EpisodeSteps          # what the YouTube card makes from the note, as the Pipeline card lists it
var _words := ""
var _words_of := []               # what they were taken from: the words' hash and the walk
var _pictures := PackedStringArray()
var _pictures_of := []            # what they were found for: the words' hash, the format and the library's revision


## The note as the steps read it: its folder, the video's title as it goes up, the description on the YouTube
## card, the note's tags (and a step's to write over them), its words with the marks taken out, and who writes
## for its uploads.
class Feed extends EpisodeFeed:
	var upload: NoteUpload

	func _init(u: NoteUpload) -> void:
		upload = u

	func folder() -> String:
		return NoteUpload.folder_of(upload.reading.note_path)

	func episode_title() -> String:
		return upload.youtube.title_now()

	func description() -> String:
		return upload.youtube.description()

	func tags() -> PackedStringArray:
		return upload.note_tags()

	func replace_tags(tags: PackedStringArray) -> String:
		return upload.write_tags(tags)

	func words() -> String:
		return upload.words()

	func made_by() -> String:
		return "Generate, or an export that goes up"

	func pictures() -> PackedStringArray:
		return upload.pictures()

	func writer() -> Dictionary:
		var w := upload.reading.publish.writer()
		return w if not w.is_empty() else super.writer()


func _init(panel: ReadingPanel, card: YouTubeCard) -> void:
	reading = panel
	youtube = card
	_feed = Feed.new(self)
	add_theme_constant_override("separation", 8)
	youtube.describe()
	_tags_field = TagField.new()
	_tags_field.tooltip_text = ("The note's tags - its `tags:` line - the one list its videos go up with. With "
		+ "\"Write the note's tags\" ticked above, the writer replaces it with tags written from the note's "
		+ "words. × removes one; type in the box and a comma (or Enter) makes it a tag. YouTube takes 500 "
		+ "characters of tags in all; a dimmed tag is past that.")
	_tags_field.changed.connect(_save_tags)
	add_child(_tags_field)
	_tags_count = Label.new()
	_tags_count.add_theme_font_size_override("font_size", 11)
	_tags_count.modulate = Color(1, 1, 1, 0.6)
	_tags_count.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_tags_count)
	_steps = youtube.pipeline()
	# the chips follow the note's `tags:` line as it changes: in its file ([FileWatch]), or in its words where it has none
	FileWatch.watch(reading.note_path, self, func(_p: String) -> void: refresh())
	var box := reading.source_box()
	if box != null:
		box.text_changed.connect(refresh)


## The note as the steps read it.
func feed() -> EpisodeFeed:
	return _feed


func _ready() -> void:
	refresh()


## The note's folder, absolute, for the note at [param note]: named after its file, told apart from another of
## that name by its path. "" for a note with no file.
static func folder_of(note: String) -> String:
	if note.is_empty():
		return ""
	var abs := ProjectSettings.globalize_path(note)
	var base := abs.get_file().get_basename().strip_edges().to_lower().replace(" ", "-").validate_filename()
	return ProjectSettings.globalize_path(root.path_join("%s-%s" % [base, abs.md5_text().substr(0, 8)]))


## A moved note takes what its steps made with it, as [method Sketches.carry] does its sketches: the
## folder of the note at [param from] renamed to the one at [param to]'s, never over one already there, and the
## author's only where the caller [param may] write them (a test's own root always). "" once moved or with
## nothing to move, else why not.
static func carry(from: String, to: String, may: bool) -> String:
	var was := folder_of(from)
	var now := folder_of(to)
	if was.is_empty() or now.is_empty() or was == now or not DirAccess.dir_exists_absolute(was) or (not may and root == ROOT):
		return ""
	if DirAccess.dir_exists_absolute(now):
		return "%s has its own steps' work already, so that of %s is left in %s." % [to.get_file(), from.get_file(), was]
	return "" if DirAccess.rename_absolute(was, now) == OK else "What its steps made could not be moved from %s to %s." \
		% [was, now]


## The note's `tags:` line, as a list.
func note_tags() -> PackedStringArray:
	var doc := reading.doc_source()
	return YouTube.split_tags(doc.field("tags")) if doc != null else PackedStringArray()


## Sets the note's tags to [param tags]: its `tags:` line, and the chips. "" once written, else why not.
func write_tags(tags: PackedStringArray) -> String:
	var doc := reading.doc_source()
	if doc == null or not doc.set_field("tags", ", ".join(tags)):
		return "the tags could not be written into the note"
	refresh()
	return ""


## What an upload of the note says, over the panel's part [param base]: the note's tags, and any the panel
## gives that they do not hold - and the note's folder, where the steps keep what they made of it.
func upload_of(base: Dictionary) -> Dictionary:
	var out := base.duplicate()
	out["folder"] = _feed.folder()
	var tags := note_tags()
	for t in DataPath.strings(base.get("tags", [])):
		if not tags.has(t):
			tags.append(t)
	out["tags"] = Array(tags)
	return out


## The note's own pictures, absolute, in the order it shows them: each its words call for that is painted
## ([Illustrations]) as its presentation shows them, the Pictures card's list ([method Format.pictures_of]), so
## the steps (the thumbnail) see what the video shows. Found again only when the words, the format or the
## library change.
func pictures() -> PackedStringArray:
	var box := reading.source_box()
	var body := box.text if box != null else ""
	var med := Director.resolved_format()
	var key := [body.hash(), med, Illustrations.revision]
	if key != _pictures_of:
		_pictures_of = key
		_pictures = PackedStringArray()
		for im: Variant in Format.pictures_of(med, body):
			var path := Illustrations.path_for(String((im as Dictionary)["key"]))
			var abs := ProjectSettings.globalize_path(path) if not path.is_empty() else ""
			if not abs.is_empty() and not _pictures.has(abs):
				_pictures.append(abs)
	return _pictures


## The note's words as the steps read them, the marks taken out: worked out again only where the words or the walk changed.
func words() -> String:
	var box := reading.source_box()
	var text := box.text if box != null else ""
	var of := [text.hash(), reading.walk.get_instance_id()]
	if of != _words_of:
		_words_of = of
		_words = Manuscript.unspoken(reading.walk.body(text)).strip_edges()
	return _words


## An export starts: each listed step not made from the note's words as they are, made now - only when it
## goes up.
func start() -> void:
	if not youtube.ticked():
		return
	refresh()
	_steps.generate(_feed)


## A coroutine: the take is rendered, and the upload waits for the steps making what it takes (tags, painted
## thumbnail), at most [constant SETTLE_MOST], saying so on the panel's line.
func settled() -> void:
	if not youtube.ticked() or not _steps.busy_on(_feed):
		return
	reading.status("Making the note's %s for the upload…" % ", ".join(_steps.names(_feed, true)))
	var t0 := Time.get_ticks_msec()
	while _steps.busy_on(_feed) and float(Time.get_ticks_msec() - t0) < SETTLE_MOST * 1000.0:
		await get_tree().create_timer(0.25).timeout
	if _steps.busy_on(_feed):
		reading.status("The note's %s were still being made: this upload takes them as they were."
			% ", ".join(_steps.names(_feed, true)))


## The chips follow the note's line, unless they are being typed in.
func refresh() -> void:
	if _tags_field.typing():
		return
	var tags := note_tags()
	if _tags_field.get_tags() != tags:
		_tags_field.set_tags(tags)
	_mark(tags)


## The chips past YouTube's room dimmed, and the count under them.
func _mark(tags: PackedStringArray) -> void:
	_tags_field.mark(YouTube.left_out(tags))
	var said := YouTube.count_of(tags) if not tags.is_empty() else "No tags yet."
	if _tags_count.text != said:
		_tags_count.text = said


## A chip added or removed: the note's `tags:` line, written at once.
func _save_tags() -> void:
	var doc := reading.doc_source()
	if doc == null or not doc.set_field("tags", ", ".join(_tags_field.get_tags())):
		reading.status("The tags could not be saved into the note.")
	_mark(_tags_field.get_tags())
