extends RefCounted
class_name NoteDefaults

## NoteDefaults - the values the code falls back on where a note says nothing, as a defaults snapshot holds them ([Defaults]):
## each block's from the card that writes it (its `note_defaults`), each facet's properties as made ([method Facets.made]).
## `--defaults-snapshot` writes them as a new snapshot once they change ([method write_snapshot]);
## tests/app/note_defaults_check.gd fails while [constant Defaults.CURRENT] is not theirs.

## What heads a snapshot's file.
const HEAD := "# A defaults snapshot (src/core/defaults.gd): what a note naming it holds where it says nothing. Never edited.\n"


## The snapshot the code makes now: `{blocks, facets}`.
static func current() -> Dictionary:
	var facets := {}
	for f: String in Facets.all():
		var props := {}
		for p: String in Facets.properties(f):
			var v: Variant = Facets.made(f, p)
			if v != null:
				props[p] = v
		facets[f] = props
	var blocks := {VoiceCard.KEY: ReadingCast.note_defaults(), EpisodeCard.KEY: EpisodeCard.note_defaults(),
		YouTubeCard.KEY: YouTubeCard.note_defaults(), IllustrationPanel.KEY: Illustrations.note_defaults(),
		EnvironmentCard.KEY: EnvironmentCard.note_defaults()}
	return {"blocks": blocks, "facets": facets}


## `--defaults-snapshot` (main.gd): the defaults now written as a new snapshot where none holds them (`data/defaults/<hash>.yaml`,
## never written again once there), its name said for [constant Defaults.CURRENT]. 0 done.
static func write_snapshot() -> int:
	var data := current()
	var hash := Defaults.hash_of(data)
	var path := Defaults.FOLDER.path_join(hash + ".yaml")
	var tail := "" if hash == Defaults.CURRENT else " - set Defaults.CURRENT to it"
	if FileAccess.file_exists(path):
		print("ghost/defaults: %s is kept already%s" % [hash, tail])
		return 0
	var err := Files.write_text(path, HEAD + Defaults.text_of(data), true)
	if not err.is_empty():
		printerr("ghost/defaults: ", err)
		return 1
	print("ghost/defaults: %s written to %s%s" % [hash, path, tail])
	return 0
