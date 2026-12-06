extends RefCounted
class_name NoteSong

## NoteSong - another note's song, found by the note's title: the file its Sound plays, or its composed mix. A composed mix is
## made again first, here, where the song changed since it was made or it was never made: nobody opens that note to make it
## ([method mix_now]). A Dispatch screen plays a note's song with it ([ScreenPlays]); a Sound card plays one, or lays one under a
## reading, with it (a song of the kind `note`, [method of_title]).
##
## A note whose own Sound plays another note's song is followed to that song, at most [constant FOLLOW_MOST] notes deep.

## How often the notes' titles are read again while a title is not found (s).
const RESCAN := 5.0
## How many notes deep a song played from another note is followed.
const FOLLOW_MOST := 4

static var _titles := {}
static var _titles_at := -INF
static var _songs := {}        # a note's path -> {key, score, hash, current}: its composed song as it stands ([method _song_now])
static var _making := {}       # a note's path -> true while its mix is made again
static var _failed := {}       # a note's path -> why its mix could not be made


## The note titled [param title] (in any case), its path; "" where there is none.
static func note_of(title: String) -> String:
	var want := title.strip_edges().to_lower()
	var now := Time.get_ticks_msec() / 1000.0
	if not _titles.has(want) and now - _titles_at > RESCAN:
		_titles_at = now
		_titles = {}
		for n: Variant in NoteStore.list():
			var t := String((n as Dictionary)["title"]).strip_edges().to_lower()
			if not _titles.has(t):
				_titles[t] = String((n as Dictionary)["path"])
	var p := String(_titles.get(want, ""))
	return p if not p.is_empty() and FileAccess.file_exists(p) else ""


## The song of the note at [param note] as its Sound card made it, its first ([method SoundCard.songs_in]): the composed mix, the
## file it plays, or the song of the note it plays from; "" where none is made.
static func song_of(note: String, depth := 0) -> String:
	var songs := SoundCard.songs_in(NoteStore.blocks_of(note))
	var song: Dictionary = songs[0] if not songs.is_empty() else {}
	var path := ""
	match String(song.get("kind", "")):
		"composed":
			path = SongBake.mix_of(NoteUpload.folder_of(note).path_join(SoundCard.FOLDER))
		"note":
			var other := note_of(String(song.get("note", "")))
			return song_of(other, depth + 1) if not other.is_empty() and other != note and depth < FOLLOW_MOST else ""
		"file":
			path = String(song.get("path", ""))
	if path.is_empty():
		return ""
	path = ProjectSettings.globalize_path(path)
	return path if FileAccess.file_exists(path) else ""


## The song of the note titled [param title], for a Sound card: `{path, why, watch}` - its song where it is there and made
## from the song as it stands, else `path` "" and `why` what stands in the way (its mix made again is begun here) and `watch`
## what decides it, to be watched until it is there ([method decided_by]).
static func of_title(title: String) -> Dictionary:
	if title.strip_edges().is_empty():
		return {"path": "", "why": "No note is chosen.", "watch": PackedStringArray()}
	var note := note_of(title)
	if note.is_empty():
		return {"path": "", "why": "There is no note titled %s." % title, "watch": decided_by(title)}
	var at := _played_from(note)
	var making := mix_now(at)
	if not making.is_empty():
		return {"path": "", "why": "%s: %s." % [title, making], "watch": decided_by(title)}
	var path := song_of(note)
	if path.is_empty():
		return {"path": "", "why": "%s has no song made (Generate on its own Sound card)." % title, "watch": decided_by(title)}
	return {"path": path, "why": "", "watch": PackedStringArray()}


## The note whose own song the note at [param note] plays: itself, or the note its Sound plays from, followed.
static func _played_from(note: String) -> String:
	var at := note
	for _i in FOLLOW_MOST:
		var songs := SoundCard.songs_in(NoteStore.blocks_of(at))
		var song: Dictionary = songs[0] if not songs.is_empty() else {}
		if String(song.get("kind", "")) != "note":
			return at
		var next := note_of(String(song.get("note", "")))
		if next.is_empty() or next == at:
			return at
		at = next
	return at


## What decides the song of the note titled [param title] ([method of_title]), to be watched while it is not there ([FileWatch]):
## the notes' folder (a note given the title), the note's file and each it plays from, and the folder its composed mix lands in.
static func decided_by(title: String) -> PackedStringArray:
	var out := PackedStringArray([NoteStore.root])
	var note := note_of(title)
	if note.is_empty():
		return out
	var at := note
	for _i in FOLLOW_MOST:
		out.append(at)
		var songs := SoundCard.songs_in(NoteStore.blocks_of(at))
		var song: Dictionary = songs[0] if not songs.is_empty() else {}
		var next := note_of(String(song.get("note", ""))) if String(song.get("kind", "")) == "note" else ""
		if next.is_empty() or next == at or out.has(next):
			break
		at = next
	out.append(NoteUpload.folder_of(at).path_join(SoundCard.FOLDER))
	return out


## Whether the mix of the note at [param note] is being made again.
static func making(note: String) -> bool:
	return _making.has(note)


## What stands in the way of the composed song of the note at [param note] as it stands: "" where its mix is made from the song
## as it is now, where it has no composed song, or where this process writes nothing (a render, a test: it plays what is there);
## else the mix is made again ([method _make]), and this says so.
static func mix_now(note: String) -> String:
	var blocks := NoteStore.blocks_of(note)
	var snd: Dictionary = SoundCard.listed(blocks["sound"]) if blocks.get("sound") is Dictionary else {}
	var songs: Array = snd.get("songs", [])
	if songs.is_empty() or String((songs[0] as Dictionary).get("kind", "")) != "composed" or Settings.is_read_only():
		return ""
	if _making.has(note):
		return "its song is being made, as it stands now"
	if _failed.has(note):
		return String(_failed[note])
	var folder := NoteUpload.folder_of(note).path_join(SoundCard.FOLDER)
	var now := _song_now(note, snd, folder)
	if bool(now["current"]):
		return ""
	_make(note, now, folder)
	return "its song is being made, as it stands now" if _making.has(note) else String(_failed.get(note, ""))


## The composed song [param snd] of the note at [param note] as it stands (`{key, score, hash, current}`: its score, its stamp
## ([method SoundCard.stamp]), and whether the mix in [param folder] was made from it): worked out again only when the note, its
## reference, the mix, what the mix was made from or the kept voices change.
static func _song_now(note: String, snd: Dictionary, folder: String) -> Dictionary:
	var dir := ProjectSettings.globalize_path(folder)
	var mix := SongBake.mix_of(folder)
	var key := "%d|%d|%d|%d|%d" \
		% [FileAccess.get_modified_time(note), FileAccess.get_modified_time(dir.path_join(SongBake.REFERENCE)),
		FileAccess.get_modified_time(dir.path_join(SongBake.MADE)), FileAccess.get_modified_time(mix), VoiceLibrary.version]
	var kept: Dictionary = _songs.get(note, {})
	if String(kept.get("key", "")) == key:
		return kept
	var r: Variant = snd.get("reference")
	var ref := SongBake.reference_of(folder) if r is Dictionary and not String((r as Dictionary).get("path", "")).is_empty() \
		else {}
	var words := String(FrontMatter.split(FileAccess.get_file_as_string(note)).get("body", ""))
	var score := SoundCard.score_of(snd, words, ref, Singers.kept())
	var hash := SoundCard.stamp(score)
	var made_path := dir.path_join(SongBake.MADE)
	var made: Variant = JSON.parse_string(FileAccess.get_file_as_string(made_path)) if FileAccess.file_exists(made_path) else null
	var current := FileAccess.file_exists(mix) and made is Dictionary and String((made as Dictionary).get("hash", "")) == hash
	kept = {"key": key, "score": score, "hash": hash, "current": current}
	_songs[note] = kept
	return kept


## The mix of a composed song made again from [param now] ([method _song_now]) into [param folder], as its Sound card's Generate
## makes it ([SongBake]: the lines not kept sung, the parts rendered, its words' sidecar beside it), and marked made from it.
static func _make(note: String, now: Dictionary, folder: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		_failed[note] = "its song is out of date, and there is nothing here to make it again"
		return
	var bake := SongBake.new()
	var score: Dictionary = now["score"]
	var hash := String(now["hash"])
	bake.done.connect(func(job: String, ok: bool, _path: String, why: String) -> void:
		if job != "bake":
			return
		if ok:
			SoundCard.mark_made(folder, hash)
		else:
			_failed[note] = "its song could not be made: %s" % why
		_making.erase(note)
		bake.queue_free())
	bake.ready.connect(func() -> void: bake.bake(score, folder), CONNECT_ONE_SHOT)
	_making[note] = true
	tree.root.add_child.call_deferred(bake)
