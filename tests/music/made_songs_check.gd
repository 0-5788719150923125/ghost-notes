extends "res://tests/probe_case.gd"

## made_songs_check - a song composed for the episode on the Sound card ([MadeSongs], [SoundCard]), the card built by hand with a
## note and episode folders of the test's own. No agent, no renderer.
##
##   tests/run_boot_probe.sh tests/music/made_songs_check.gd 120
##
## - Beside a voice reading the note, "+ Add" offers it (the control: a composed song is not offered there). Added, it is an
##   entry asking what it is to be, a row of the Pipeline card's once it has words, and Generate owes it.
## - It is laid under the reading only once its mix is made from the version used (the control: with no mix, nothing).
## - CARRIED UNLOCKED into a new episode, it is the same song, its words and id, to be made again in the new episode's folder;
##   locked, it is the same song where it was made (the control).
## - A stream a hand adds to an episode begun from another is that episode's own: the episode opened again still has it, as it was
##   set, and so has one unlocked by a hand (the control: a stream carried unlocked is let go of).
## - A sound written into the note while an episode keeps its own list (by an agent, say) is listed on the card at once; the
##   note read again with nothing added changes nothing (the control). An episode that keeps its own list shows only its own: a
##   note's muted stream an actor is sampled from is not put in it (the control: the note's own list shows it).

const ROOT := "user://made_songs_check"


func _ready() -> void:
	var root := ProjectSettings.globalize_path(ROOT)
	Files.remove_tree(root)
	DirAccess.make_dir_recursive_absolute(root)
	var note := root.path_join("song.md")
	Files.write_text(note, "---\ntitle: song\n---\nSome words read by a voice.\n")
	var folder := root.path_join("folder")
	var c := SoundCard.for_note({"blocks": {"voice": {}, "sound": {"songs": []}}, "path": note, "folder": folder})
	add_child(c)
	await _frames(2)
	_offered(c)
	_added(c)
	_laid(c)
	_carried(c, root)
	_by_hand(c, root)
	_hot(c, root)
	c.queue_free()
	Files.remove_tree(root)
	_end()


func _offered(c: SoundCard) -> void:
	c._offer_songs()
	var popup := c._add_song.get_popup()
	var off := {}
	for i in popup.item_count:
		off[popup.get_item_text(i)] = popup.is_item_disabled(i)
	_ok(off.get(Registry.label(SoundCard.KINDS, "made")) == false, "beside a reading, a song composed for the episode is offered")
	_ok(off.get(Registry.label(SoundCard.KINDS, "composed")) == true, "THE CONTROL: a composed song is not")


func _added(c: SoundCard) -> void:
	c._add_kind("made")
	var song: Dictionary = c.songs()[-1]
	_ok(MadeSongs.holds(song) and not String(song.get("id", "")).is_empty()
		and String(song.get("dir", "")).begins_with(c._songs_base()), "added, it has an id and a folder of its own")
	_ok(String(c._said_of(c.songs().size() - 1)[1]).begins_with("Say what it is"), "it asks what it is to be")
	song["words"] = "a slow, damp song for a forest floor after rain, nobody singing"
	_ok(c.made_steps().has(MadeSongs.ROW + String(song["id"])), "with words, it is a row of the Pipeline card's")
	_ok(c.made_missing(), "and Generate owes it")


func _laid(c: SoundCard) -> void:
	var song: Dictionary = c.songs()[-1]
	var laid := func() -> bool: return c.under_voice().any(func(u: Dictionary) -> bool: return int(u["index"]) == c.songs().size() - 1)
	_ok(not laid.call(), "THE CONTROL: with no mix, it is laid under nothing")
	var dir := String(song["dir"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	Files.write_json(dir.path_join(SongDesign.VERSIONS), {"used": 0, "mixed": 0,
		"versions": [{"settings": {"words": "", "parts": {"pad": {}}}, "at": 0}]})
	Files.write_text(SongBake.mix_of(dir), "RIFF")
	_ok(laid.call(), "its mix made from the version used, it is laid under the reading")
	_ok(not c.made_missing(), "and Generate owes nothing")


func _carried(c: SoundCard, root: String) -> void:
	var song: Dictionary = (c.songs()[-1] as Dictionary).duplicate(true)
	var key := SoundCard.lock_key(song)
	for locked: bool in [false, true]:
		var ep := root.path_join("episode_%s" % ("locked" if locked else "unlocked"))
		DirAccess.make_dir_recursive_absolute(ep)
		var own := {"rows": {SoundCard.OWN_ROW: [song]}, "from": "1", "anew": []}
		if locked:
			own = EpisodeOwn.with_lock(own, key, true)
		EpisodeOwn.write(ep, own)
		c.keep_episode(ep)
		var now: Dictionary = c.songs()[-1] if not c.songs().is_empty() else {}
		if locked:
			_ok(String(now.get("dir", "")) == String(song["dir"]), "THE CONTROL: locked, it is the same song where it was made")
		else:
			_ok(String(now.get("id", "")) == String(song["id"]) and String(now.get("words", "")) == String(song["words"])
				and String(now.get("dir", "")).begins_with(ep),
					"carried unlocked, it is the same song, made again in the new episode")
	c.keep_episode("")


func _by_hand(c: SoundCard, root: String) -> void:
	var ep := root.path_join("episode_by_hand")
	DirAccess.make_dir_recursive_absolute(ep)
	var carried := {"kind": "stream", "address": "https://example.invalid/carried"}
	var locked := {"kind": "stream", "address": "https://example.invalid/locked"}
	EpisodeOwn.write(ep, EpisodeOwn.with_lock({"rows": {SoundCard.OWN_ROW: [carried, locked]}, "from": "1", "anew": []},
		SoundCard.lock_key(locked), true))
	c.keep_episode(ep)
	var has := func(address: String) -> bool:
		return c.songs().any(func(sg: Dictionary) -> bool: return String((sg as Dictionary).get("address", "")) == address)
	_ok(not has.call(carried["address"]) and has.call(locked["address"]),
		"THE CONTROL: a stream carried unlocked is let go of, a locked one kept")
	c._add_kind("stream")
	var added := "https://example.invalid/by_hand"
	c.songs()[-1]["address"] = added
	c.songs()[-1]["start"] = 33.0
	c._changed()
	c.set_locked(0, false)
	c.keep_episode("")
	c.keep_episode(ep)
	_ok(has.call(added) and float((c.songs()[-1] as Dictionary).get("start", 0.0)) == 33.0,
		"a stream added by a hand is there, as it was set, when the episode is opened again")
	_ok(has.call(locked["address"]), "...and so is one unlocked by a hand: only the next episode starts without it")
	c.keep_episode("")


func _hot(c: SoundCard, root: String) -> void:
	var ep := root.path_join("episode_hot")
	DirAccess.make_dir_recursive_absolute(ep)
	EpisodeOwn.write(ep, {"rows": {SoundCard.OWN_ROW: []}, "from": "1", "anew": []})
	c.keep_episode(ep)
	var noted := {"songs": []}
	c.apply(noted)
	c.apply(noted)
	_ok(c.songs().is_empty(), "THE CONTROL: the note read again with nothing added lists nothing new")
	var stream := {"kind": "stream", "address": "https://example.invalid/a", "mute": true, "actor": "Someone"}
	c.apply({"songs": [stream]})
	_ok(c.songs().any(func(sg: Dictionary) -> bool: return String(sg.get("address", "")) == stream["address"]),
		"a stream written into the note is listed on the card while the episode keeps its own")
	c.keep_episode("")
	var quiet := {"kind": "stream", "address": "https://example.invalid/b"}
	c.apply({"songs": [stream, quiet]})
	c.keep_episode(ep)
	var listed := func(a: String) -> bool: return c.songs().any(func(sg: Dictionary) -> bool: return String(sg.get("address", "")) == a)
	EpisodeOwn.write(ep, {"rows": {SoundCard.OWN_ROW: []}, "from": "1", "anew": []})
	c.keep_episode("")
	c.keep_episode(ep)
	_ok(not listed.call(stream["address"]) and not listed.call(quiet["address"]),
		"an episode that keeps its own list shows none of the note's, an actor's muted recording among them")
	c.keep_episode("")
	_ok(listed.call(stream["address"]), "THE CONTROL: the note's own list shows the actor's recording")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _end() -> void:
	print("made_songs_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)
