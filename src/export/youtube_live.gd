extends Node
class_name YouTubeLive

## YouTubeLive - the Upload card's link to the videos it sent up ([YouTubeCard]): the newest upload in the record of the episode
## shown ([method YouTube.uploads_in], the record its panel names, [member YouTubeCard.live_base]), and the newest of every other
## episode that went up ([member YouTubeCard.base_at]), changed on YouTube as the app changes what they say.
##
## WHAT THE APP SAYS GOES UP BY ITSELF, from any card or window. The card's Visibility shows the video's as YouTube has it and is
## sent the moment it is picked ([method privacy_set]); turned Public it runs the card's Management policy then. The video's
## title, description and tags go up once they rest ([constant SETTLE]): what the card would send now against what was last sent
## or found this session, so a card opened sends nothing. The other episodes' videos follow once the words rest longer
## ([constant ALL_SETTLE]), each with its own title, chapters and tags; one whose tags are not its own keeps its video's
## (`tags_kept`, [method YouTubeCard.meta]). [method YouTube.update_video] sends only what differs, so a look that changes nothing
## costs one read of the day's quota.
##
## A video may keep the words it has ([constant KEEPS] in its record, the tick [member keeps]): nothing the app says of its title,
## description or tags goes to it, shown or not, so a show renamed leaves what is already out as it was. Its visibility still
## follows.
##
## The record is read again whenever its file changes (its time or size), so a video uploaded a moment ago is followed at once. An
## upload recorded without its channel finds the signed-in channel that owns it ([method YouTube.owner_of]) and keeps it in the
## record. A video uploaded elsewhere is followed by pasting its link into [member link]: it joins the record as its newest. A
## visibility picked while an upload or another change runs goes once that is done. What cannot go says why on [member line], and
## every change sent is logged (`ghost: YouTube - ...`). Nothing goes without the playlists' sign-in
## ([constant YouTube.PLAYLIST_SCOPE]).

const YouTube := preload("res://src/export/youtube.gd")

## How long the words rest before the shown video takes them (seconds).
const SETTLE := 3.0
## How long they rest before every other episode's video follows (seconds).
const ALL_SETTLE := 20.0
## What an upload's record says of a video that keeps the words it has.
const KEEPS := "keeps_words"

var card: YouTubeCard
## The line under Visibility: which video the card changes, and what went wrong last.
var line: Label
## A YouTube link pasted here is the video followed from then on.
var link: LineEdit
## Ticked, the video shown keeps the words it has ([constant KEEPS]).
var keeps: CheckBox

var _rec := ""                  # the record path as last looked
var _rec_at := ""               # its file's modified time and size as last read
var _video := {}                # the newest upload recorded there: {id, url, channel_id, privacy, ...}
var _words := ""                # the words last sent or found, as one value
var _next := {}                 # the snippet waiting to go up
var _settle := Timer.new()      # restarted by each change; the words go when it runs out
var _all := Timer.new()         # restarted by each change; every other episode's video follows when it runs out
var _busy := false
var _said := ""
var _want := ""                 # a visibility picked while it could not go yet


func _init(c: YouTubeCard) -> void:
	card = c
	line = Label.new()
	line.add_theme_font_size_override("font_size", 11)
	line.modulate = Color(1, 1, 1, 0.7)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	link = LineEdit.new()
	link.placeholder_text = "Paste a YouTube link to follow that video"
	link.tooltip_text = ("A video of yours this episode went up as, uploaded elsewhere or before it was recorded here: pasted "
		+ "and Enter, it is the video this card follows and changes.")
	link.add_theme_font_size_override("font_size", 11)
	link.text_submitted.connect(_link)
	keeps = CheckBox.new()
	keeps.text = "Keep this video's words as they are"
	keeps.tooltip_text = ("Ticked, this video's title, description and tags on YouTube stay as they are whatever the note says from "
		+ "now on. Unticked, they follow the note. Its visibility follows this card either way.")
	keeps.add_theme_font_size_override("font_size", 11)
	keeps.toggled.connect(_keep)
	for t: Timer in [_settle, _all]:
		t.one_shot = true
		add_child(t)
	_settle.wait_time = SETTLE
	_settle.timeout.connect(_on_settled)
	_all.wait_time = ALL_SETTLE
	_all.timeout.connect(_sync_others)


## The video the card changes, {} for none.
func video() -> Dictionary:
	return _video


## Its visibility as last found or set, "" with none.
func shown_privacy() -> String:
	return str(_video.get("privacy", "")) if not _video.is_empty() else ""


## Looked at as the card refreshes: the newest upload of the record the note names now, and whether its words changed.
func look() -> void:
	var b: Variant = card.live_base.call() if card.live_base.is_valid() and card.targets().has("youtube") else {}
	var base: Dictionary = b if b is Dictionary else {}
	var rec := str(base.get("record", ""))
	if rec != _rec:
		_rec = rec
		_rec_at = "-"
		_video = {}
		_forget_words()
		_said = ""
		_want = ""
	var stamp := "%d:%d" % [FileAccess.get_modified_time(rec), FileAccess.get_size(rec)] \
		if not rec.is_empty() and FileAccess.file_exists(rec) else ""
	if stamp != _rec_at:
		_rec_at = stamp
		var was := str(_video.get("id", ""))
		_video = _newest(rec)
		if str(_video.get("id", "")) != was:
			_forget_words()
			_said = ""
			if not _video.is_empty():
				_find()
	_show()
	if _video.is_empty():
		return
	if not _want.is_empty() and not _busy and _free():
		var w := _want
		_want = ""
		privacy_set(w)
	var meta := card.meta(base, "", true) if not base.is_empty() else {}
	if meta.is_empty() or meta.has("refused"):
		return
	if bool(_video.get(KEEPS, false)):
		_next = {}
		_settle.stop()
		# the others still follow: the words are watched, and only this video is passed over
		var said := JSON.stringify(YouTube.video_body(meta)["snippet"])
		if not _words.is_empty() and said != _words and _all.is_inside_tree() and card.base_at.is_valid():
			_all.start()
		_words = said
		return
	var now := JSON.stringify(YouTube.video_body(meta)["snippet"])
	if _words.is_empty():
		_words = now
	elif now == _words:
		_next = {}
		_settle.stop()
	elif now != JSON.stringify(_next):
		_next = YouTube.video_body(meta)["snippet"]
		if _settle.is_inside_tree():
			_settle.start()
			if card.base_at.is_valid():
				_all.start()


## The shown video's words kept as they are ([param on]), or following the note again: what it says now goes up then.
func _keep(on: bool) -> void:
	if _video.is_empty() or bool(_video.get(KEEPS, false)) == on:
		return
	_video[KEEPS] = on
	YouTube.record_change(_rec, str(_video["id"]), {KEEPS: on})
	_said = ""
	if not on:
		_words = "-"
	look()


func _forget_words() -> void:
	_words = ""
	_next = {}
	_settle.stop()


## The newest upload recorded in [param rec] that names its video, {} for none.
static func _newest(rec: String) -> Dictionary:
	var ups := YouTube.uploads_in(rec) if not rec.is_empty() else []
	for i in range(ups.size() - 1, -1, -1):
		if ups[i] is Dictionary and not str((ups[i] as Dictionary).get("id", "")).is_empty():
			return (ups[i] as Dictionary).duplicate()
	return {}


func _on_settled() -> void:
	if _busy:
		_again(_settle)
		return
	_send_words()


## Visibility [param p] picked for the shown video: sent now (once a running upload or change is done), and Public runs the
## Management policy.
func privacy_set(p: String) -> void:
	if _video.is_empty() or p == shown_privacy():
		return
	var name := String(YouTube.PRIVACIES.get(p, p))
	if _busy or not _free():
		_want = p
		_said = "Turns %s on YouTube once what runs now is done." % name
		_say()
		return
	var ch := str(_video.get("channel_id", ""))
	if not YouTube.granted(YouTube.PLAYLIST_SCOPE, ch):
		_said = "⚠  Visibility not changed: %s" % _why_not_signed()
		_show_privacy()
		_say()
		return
	_busy = true
	_said = "Changing it to %s on YouTube…" % name
	_say()
	var id := str(_video["id"])
	var yt := card._exporter().youtube()
	var got: Dictionary = await yt.update_video(id, ch, p)
	if not is_instance_valid(self):
		return
	_busy = false
	if got.has("error"):
		push_warning("ghost: YouTube - %s not turned %s: %s" % [id, p, got["error"]])
		_said = "⚠  Visibility not changed on YouTube: %s" % got["error"]
		_show_privacy()
		_say()
		return
	print("ghost: YouTube - %s turned %s" % [id, p])
	_video["privacy"] = p
	YouTube.record_change(_rec, id, {"privacy": p})
	_said = "%s on YouTube." % name
	var list := card.playlist_id()
	if p == "public" and card.management_policy() == "unlist_others" and not list.is_empty():
		var m: Dictionary = await yt.unlist_others(id, list, ch)
		if not is_instance_valid(self):
			return
		_said += (" ⚠  Older videos not all unlisted: %s" % m["error"]) if m.has("error") \
			else " %d older video%s in the playlist unlisted." % [int(m["unlisted"]), "" if int(m["unlisted"]) == 1 else "s"]
	_say()
	_after()


func _send_words() -> void:
	if _video.is_empty() or _next.is_empty():
		return
	if not _free():
		_again(_settle)
		return
	var ch := str(_video.get("channel_id", ""))
	if not YouTube.granted(YouTube.PLAYLIST_SCOPE, ch):
		_said = "⚠  Title, description and tags not changed: %s" % _why_not_signed()
		_say()
		return
	_busy = true
	var sent := _next.duplicate(true)
	var id := str(_video["id"])
	var got: Dictionary = await card._exporter().youtube().update_video(id, ch, "", sent)
	if not is_instance_valid(self):
		return
	_busy = false
	if got.has("error"):
		push_warning("ghost: YouTube - %s's words not changed: %s" % [id, got["error"]])
		_said = "⚠  Title, description and tags not changed on YouTube: %s" % got["error"]
	else:
		_words = JSON.stringify(sent)
		if JSON.stringify(_next) == _words:
			_next = {}
		if bool(got.get("changed", false)):
			print("ghost: YouTube - %s: title, description and tags changed" % id)
			YouTube.record_change(_rec, id, {"title": str(sent.get("title", ""))})
		_said = "Title, description and tags are on YouTube."
	_say()
	_after()


## Every other episode's newest video, changed to what the app says of it now, one after another.
func _sync_others() -> void:
	if _busy or not _free():
		_again(_all)
		return
	var others := _others()
	if others.is_empty():
		return
	_busy = true
	var yt := card._exporter().youtube()
	var changed := 0
	var failed := PackedStringArray()
	for base: Variant in others:
		if not (base is Dictionary):
			continue
		var meta := card.meta(base as Dictionary, "", true)
		var rec := str((base as Dictionary).get("record", ""))
		var v := _newest(rec)
		if meta.is_empty() or meta.has("refused") or v.is_empty() or bool(v.get(KEEPS, false)):
			continue
		var id := str(v["id"])
		var who: Dictionary = await _channel_of(v, rec)
		if not is_instance_valid(self):
			return
		if who.has("error"):
			failed.append("%s: %s" % [id, who["error"]])
			continue
		var snip: Dictionary = YouTube.video_body(meta)["snippet"]
		if bool(meta.get("tags_kept", false)):
			snip.erase("tags")
		var got: Dictionary = await yt.update_video(id, str(who["channel_id"]), "", snip)
		if not is_instance_valid(self):
			return
		if got.has("error"):
			failed.append("%s: %s" % [id, got["error"]])
		elif bool(got.get("changed", false)):
			changed += 1
			print("ghost: YouTube - %s: title, description and tags changed" % id)
			YouTube.record_change(rec, id, {"title": str(snip.get("title", ""))})
	_busy = false
	for f in failed:
		push_warning("ghost: YouTube - not changed: " + f)
	var s := "" if changed == 1 else "s"
	_said = "%d other episode%s' video%s changed on YouTube." % [changed, s, s] if changed > 0 else ""
	if not failed.is_empty():
		_said += ("\n" if not _said.is_empty() else "") + "⚠  %d other video%s not changed: %s" \
			% [failed.size(), "" if failed.size() == 1 else "s", failed[0]]
	_say()
	_after()


## The base of every other episode whose upload is recorded: the folders beside the shown one's.
func _others() -> Array:
	var b: Variant = card.live_base.call() if card.live_base.is_valid() and card.base_at.is_valid() else {}
	var folder := str((b as Dictionary).get("folder", "")) if b is Dictionary else ""
	if folder.is_empty():
		return []
	return YouTube.recorded_under(folder.get_base_dir(), folder).map(func(at: String) -> Variant: return card.base_at.call(at))


## The channel that may change upload [param v] recorded in [param rec]: `{channel_id}` - its record's, or the signed-in channel
## that owns it, kept in the record then - or `{error}`.
func _channel_of(v: Dictionary, rec: String) -> Dictionary:
	var ch := str(v.get("channel_id", ""))
	if not ch.is_empty():
		return {"channel_id": ch} if YouTube.granted(YouTube.PLAYLIST_SCOPE, ch) \
			else {"error": "its channel is not signed in here"}
	var got: Dictionary = await card._exporter().youtube().owner_of(str(v["id"]))
	if got.has("error"):
		return got
	YouTube.record_change(rec, str(v["id"]), {"channel_id": str(got["channel_id"])})
	return {"channel_id": str(got["channel_id"])}


## Its channel (found and kept when its record names none) and its visibility as YouTube has it now, shown on the card; a video
## gone from YouTube says so.
func _find() -> void:
	# (a show with no window has nobody to say it to, and nothing that uploads)
	if card._exporter() == null:
		return
	var at := _rec
	var id := str(_video["id"])
	var who: Dictionary = await _channel_of(_video, _rec)
	if not is_instance_valid(self) or at != _rec or str(_video.get("id", "")) != id:
		return
	if who.has("error"):
		_said = "⚠  " + str(who["error"])
		_say()
		return
	_video["channel_id"] = str(who["channel_id"])
	var got: Dictionary = await card._exporter().youtube().video_state(id, str(who["channel_id"]))
	if not is_instance_valid(self) or at != _rec or str(_video.get("id", "")) != id:
		return
	if got.has("error"):
		_said = "⚠  " + str(got["error"])
	elif YouTube.PRIVACIES.has(str(got["privacy"])):
		_video["privacy"] = str(got["privacy"])
		_show_privacy()
	_say()


## A pasted link: its video, when a channel signed in here owns it, recorded as the episode's newest upload.
func _link(text: String) -> void:
	var id := YouTube.video_id_of(text)
	if id.is_empty():
		_said = "⚠  That is not a YouTube link."
		_say()
		return
	if _rec.is_empty():
		_said = "⚠  This note keeps no record of uploads to follow a video in."
		_say()
		return
	var rec := _rec
	_said = "Looking for %s on your channels…" % id
	_say()
	var got: Dictionary = await card._exporter().youtube().owner_of(id)
	if not is_instance_valid(self):
		return
	if got.has("error"):
		_said = "⚠  Not followed: %s" % got["error"]
		_say()
		return
	var ch := str(got["channel_id"])
	var err := YouTube.record_upload(rec, {"id": id, "url": "https://youtu.be/" + id, "privacy": str(got["privacy"]),
		"title": str(got["title"]), "channel": YouTube.name_of(YouTube.channel(ch)), "channel_id": ch,
		"at": Time.get_datetime_string_from_system(), "linked": true})
	if not err.is_empty():
		_said = "⚠  Not followed: %s" % err
		_say()
		return
	print("ghost: YouTube - following %s in %s" % [id, rec])
	link.clear()
	_said = "Following it now."
	card.refresh()


## [param t] run again, when the card is shown (a timer out of the tree cannot run).
func _again(t: Timer) -> void:
	if t.is_inside_tree():
		t.start()


## What waited for a change to end: a visibility picked meanwhile.
func _after() -> void:
	if not _want.is_empty():
		var w := _want
		_want = ""
		privacy_set(w)


## Whether nothing else is sending: no upload running.
func _free() -> bool:
	var ex := card._exporter()
	return ex != null and not ex.youtube_busy()


func _why_not_signed() -> String:
	var name := YouTube.name_of(YouTube.channel(str(_video.get("channel_id", ""))))
	return "sign in%s below to change it from here" % ((" to " + name) if not name.is_empty() else "")


func _show_privacy() -> void:
	if YouTube.PRIVACIES.has(shown_privacy()):
		card.show_privacy(shown_privacy())


func _show() -> void:
	if link.visible == _rec.is_empty():
		link.visible = not _rec.is_empty()
	if keeps.visible == _video.is_empty():
		keeps.visible = not _video.is_empty()
	keeps.set_pressed_no_signal(bool(_video.get(KEEPS, false)))
	_say()


func _say() -> void:
	var text := ""
	if not _video.is_empty():
		var url := str(_video.get("url", ""))
		if YouTube.granted(YouTube.PLAYLIST_SCOPE, str(_video.get("channel_id", ""))):
			text = ("Live: %s - its words stay as they are." if bool(_video.get(KEEPS, false))
				else "Live: %s - what the app says of it goes up by itself, and so does every other episode's video.") % url
		elif str(_video.get("channel_id", "")).is_empty():
			text = "Last upload: %s. Finding the channel signed in here that owns it…" % url
		else:
			var why := _why_not_signed()
			text = "Last upload: %s. %s." % [url, why.substr(0, 1).to_upper() + why.substr(1)]
		if not _said.is_empty():
			text += "\n" + _said
	elif not _said.is_empty():
		text = _said
	if line.text != text:
		line.text = text
	line.visible = not text.is_empty()
