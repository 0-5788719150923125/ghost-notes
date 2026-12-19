extends RefCounted
class_name NoteDefaults

## NoteDefaults - the values the code falls back on where a note says nothing, as `data/defaults.yaml` holds them ([Defaults]):
## each block's from the card that writes it (its `note_defaults`), each facet's properties as made ([method Facets.made]).
## `--write-defaults`, run by every development launch ([AutoDocs]), writes the file again where it differs from them
## ([method write]); tests/app/note_defaults_check.gd fails while it does.

## What heads the file.
const HEAD := "# What a note holds where it says nothing (src/core/defaults.gd). Written from the code by a development launch.\n"


## The defaults the code has now: `{blocks, facets}`.
static func current() -> Dictionary:
	var facets := {}
	for f: String in Facets.all():
		var props := {}
		for p: String in Facets.properties(f):
			var v: Variant = Facets.made(f, p)
			if v != null:
				props[p] = v
		facets[f] = props
	var blocks := {VoiceCard.KEY: ReadingCast.note_defaults(), "table": EpisodesCard.note_defaults(),
		YouTubeCard.KEY: YouTubeCard.note_defaults(), IllustrationPanel.KEY: Illustrations.note_defaults(),
		EnvironmentCard.KEY: EnvironmentCard.note_defaults(), NoteAgents.KEY: NoteAgents.note_defaults()}
	return {"blocks": blocks, "facets": facets}


## `--write-defaults` (main.gd; every development launch, [AutoDocs]): the file written again where the code's defaults are not
## what it holds. Quiet when nothing changed, and no note is touched. 0 done.
static func write() -> int:
	var text := HEAD + Defaults.text_of(current())
	if FileAccess.file_exists(Defaults.PATH) and FileAccess.get_file_as_string(Defaults.PATH) == text:
		return 0
	var err := Files.write_text(Defaults.PATH, text, true)
	if not err.is_empty():
		printerr("ghost/defaults: ", err)
		return 1
	print("ghost/defaults: %s written" % Defaults.PATH)
	return 0
