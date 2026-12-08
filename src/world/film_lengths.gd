extends RefCounted
class_name FilmLengths

## FilmLengths - how long each film a note plays runs, from what it was handed: what a document's read is keyed by, so a film
## lengthened reads the note again ([FilmsPart], [DispatchPart]). Names nothing that needs the app (a test reads it bare).
##
## Test: tests/legacy/bespoke/dispatch_seek_check.gd.


## How long each thing played runs, as [param films] has them (`what` -> [method ScreenPlays.record_of]): what the voice waits
## for, 0 for one whose length is not known.
static func of(films: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in films:
		out[k] = float((films[k] as Dictionary).get("secs", 0.0))
	return out
