extends ReadingBed
class_name SongUnder

## SongUnder - a Sound card's songs laid under a reading ([method SoundCard.under_voice]: each a file, or another note's song,
## from a moment of the show and a moment of its own, once or looped, at its own level), over the bed the reading had (the
## Environment's place, a table's): each of the reading's questions handed to that bed, its place made with the songs over it, one
## [SongBed] over another - tracks of the one mix the reading is heard and exported in ([Mixer]); a stream heard in the crowd goes
## down while the voice speaks, as the crowd does (its `duck`). Put on a [ReadingPanel] once its cards are built, so it is laid
## over whichever bed they handed. While a reading plays, each song's level is the card's as it is set ([member
## SongBed.level_of]).

var card: SoundCard
## The bed it is laid over.
var laid: ReadingBed


func _init(c: SoundCard, over: ReadingBed) -> void:
	card = c
	laid = over


func of(export := false) -> ReadingBed.Place:
	var place := laid.of(export)
	var songs: Array = card.under_voice() if is_instance_valid(card) else []
	if songs.is_empty():
		return place
	var inner := place.make
	# a level is heard as it is set while a reading plays, so a dial dragged never makes the bed again; an export's take is
	# joined at the levels as they stand, and made again when one changes
	var key := place.key
	for song: Variant in songs:
		key += "|" + String((song as Dictionary)["key"]) + ("|%.1f dB" % float(song["level"]) if export else "")
	var c := card
	return ReadingBed.Place.new(key,
		func(rate: int, t0: float) -> SoundBed:
			var made: SoundBed = inner.call(rate, t0) if inner.is_valid() else null
			if made != null and not made.active():
				made = null
			for s: Dictionary in songs:
				var bed := SongBed.new(String(s["path"]), float(s["start"]), bool(s["loop"]), float(s["level"]), rate, t0, made)
				bed.duck = float(s.get("duck", 0.0))
				bed.into = float(s.get("into", 0.0))
				if not export:
					var i := int(s["index"])
					var level := float(s["level"])
					bed.level_of = func() -> float: return c.under_level(i) if is_instance_valid(c) else level
				made = bed
			return made)


func level() -> float:
	return laid.level()


func gain_db() -> float:
	return laid.gain_db()
