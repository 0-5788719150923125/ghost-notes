extends Node
class_name YouTubeLive

## YouTubeLive - the Upload card's link to the video it last sent up ([YouTubeCard]): the newest upload in the note's record
## ([method YouTube.uploads_in], the record its panel names), changed on YouTube as the card is changed.
##
## Its Visibility goes up the moment it is picked ([method privacy_set]), and turned Public it runs the card's Management
## policy then (an Unlisted upload ran none). Its title, description and tags go up once they rest ([constant SETTLE]): what
## the card would send now ([method Exporter.youtube_peek]) against what it last sent or found, so a card opened sends nothing.
## As the card finds the video it reads its visibility off YouTube and shows it ([method YouTubeCard.show_privacy]), so a change
## made in YouTube Studio shows here. Nothing goes while an upload runs, and nothing without the playlists' sign-in
## ([constant YouTube.PLAYLIST_SCOPE]), which the card's Sign in asks for.

const YouTube := preload("res://src/export/youtube.gd")

## How long the words rest before they go up (seconds).
const SETTLE := 3.0

var card: YouTubeCard
## The line under Visibility: which video the card changes, and what went wrong last.
var line: Label

var _rec := ""                  # the record path as last looked
var _video := {}                # the newest upload recorded there: {id, url, channel_id, privacy, ...}
var _words := ""                # the words last sent or found, as one value
var _next := {}                 # the snippet waiting to go up
var _settle := Timer.new()     # restarted by each change; the words go when it runs out
var _busy := false
var _said := ""
var _touched := false           # a key or a press on the card since the words were last sent or found


func _init(c: YouTubeCard) -> void:
	card = c
	line = Label.new()
	line.add_theme_font_size_override("font_size", 11)
	line.modulate = Color(1, 1, 1, 0.7)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settle.one_shot = true
	_settle.wait_time = SETTLE
	_settle.timeout.connect(_on_settled)
	add_child(_settle)


## The video the card changes, {} for none.
func video() -> Dictionary:
	return _video


## A key or a press on the card: words that change from now on are the author's, and go up. Until one, they follow along
## unsent (a card opening reads its names in a moment, and that is no edit).
func touched() -> void:
	_touched = true


## Looked at as the card refreshes: the newest upload of the record the note names now, and whether its words changed.
func look() -> void:
	var ex := card._exporter()
	var peek := ex.youtube_peek() if ex != null and card.targets().has("youtube") else {}
	var rec := str(peek.get("record", ""))
	if rec != _rec:
		_rec = rec
		_video = {}
		_words = ""
		_said = ""
		var ups := YouTube.uploads_in(rec) if not rec.is_empty() else []
		for i in range(ups.size() - 1, -1, -1):
			if ups[i] is Dictionary and not str((ups[i] as Dictionary).get("id", "")).is_empty():
				_video = ups[i]
				break
		if not _video.is_empty():
			_find()
	_say()
	if _video.is_empty() or peek.has("refused"):
		return
	var snip: Dictionary = YouTube.video_body(peek)["snippet"]
	var now := JSON.stringify(snip)
	if _words.is_empty() or not _touched:
		_words = now
	elif now != _words and now != JSON.stringify(_next):
		_next = snip
		if _settle.is_inside_tree():
			_settle.start()


func _on_settled() -> void:
	if _busy:
		_settle.start()
		return
	_send_words()


## Visibility [param privacy] picked on the card: sent to the video now, and Public runs the Management policy.
func privacy_set(privacy: String) -> void:
	if _video.is_empty() or not _may():
		return
	_busy = true
	_said = "Changing it to %s on YouTube…" % String(YouTube.PRIVACIES.get(privacy, privacy))
	_say()
	var id := str(_video["id"])
	var ch := str(_video.get("channel_id", ""))
	var yt := card._exporter().youtube()
	var got: Dictionary = await yt.update_video(id, ch, privacy)
	if not is_instance_valid(self):
		return
	_busy = false
	if got.has("error"):
		_said = "⚠  Visibility not changed on YouTube: %s" % got["error"]
		_say()
		return
	_video["privacy"] = privacy
	YouTube.record_change(_rec, id, {"privacy": privacy})
	_said = "%s on YouTube." % String(YouTube.PRIVACIES.get(privacy, privacy))
	var list := card.playlist_id()
	if privacy == "public" and card.management_policy() == "unlist_others" and not list.is_empty():
		var m: Dictionary = await yt.unlist_others(id, list, ch)
		if not is_instance_valid(self):
			return
		_said += (" ⚠  Older videos not all unlisted: %s" % m["error"]) if m.has("error") \
			else " %d older video%s in the playlist unlisted." % [int(m["unlisted"]), "" if int(m["unlisted"]) == 1 else "s"]
	_say()


func _send_words() -> void:
	if _video.is_empty() or _next.is_empty() or not _may():
		return
	_busy = true
	var sent := _next.duplicate(true)
	var got: Dictionary = await card._exporter().youtube().update_video(str(_video["id"]), str(_video.get("channel_id", "")),
		"", sent)
	if not is_instance_valid(self):
		return
	_busy = false
	if got.has("error"):
		_said = "⚠  Title, description and tags not changed on YouTube: %s" % got["error"]
	else:
		_words = JSON.stringify(sent)
		_next = {}
		_touched = false
		YouTube.record_change(_rec, str(_video["id"]), {"title": str(sent.get("title", ""))})
		_said = "Title, description and tags changed on YouTube."
	_say()


## Its visibility as YouTube has it now, shown on the card; a video gone from YouTube is let go.
func _find() -> void:
	if not _may():
		return
	var at := _rec
	var got: Dictionary = await card._exporter().youtube().video_state(str(_video["id"]), str(_video.get("channel_id", "")))
	if not is_instance_valid(self) or at != _rec:
		return
	if got.has("error"):
		_said = "⚠  " + str(got["error"])
	elif YouTube.PRIVACIES.has(str(got["privacy"])):
		_video["privacy"] = str(got["privacy"])
		card.show_privacy(str(got["privacy"]))
	_say()


## Whether the video may be changed from here now: its channel signed in for it, and no upload running.
func _may() -> bool:
	var ex := card._exporter()
	return ex != null and not ex.youtube_busy() and YouTube.granted(YouTube.PLAYLIST_SCOPE, str(_video.get("channel_id", "")))


func _say() -> void:
	var text := ""
	if not _video.is_empty():
		var name := YouTube.name_of(YouTube.channel(str(_video.get("channel_id", ""))))
		if YouTube.granted(YouTube.PLAYLIST_SCOPE, str(_video.get("channel_id", ""))):
			text = "Live: %s - its visibility, title, description and tags follow this card." % str(_video.get("url", ""))
		else:
			text = "Last upload: %s. Sign in%s below to change it from here." \
				% [str(_video.get("url", "")), (" to " + name) if not name.is_empty() else ""]
		if not _said.is_empty():
			text += "\n" + _said
	if line.text != text:
		line.text = text
	line.visible = not text.is_empty()
