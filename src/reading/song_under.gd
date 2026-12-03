extends ReadingBed
class_name SongUnder

## SongUnder - a Sound card's song laid under a reading ([method SoundCard.under_voice]: a file, or another note's song, from a
## moment of the show, once or looped), over the bed the reading had (the Environment's place, a table's): each of the reading's
## questions handed to that bed, its place made with the song over it ([SongBed]). Put on a [ReadingPanel] once its cards are
## built, so it is laid over whichever bed they handed. While a reading plays, the song's level is the card's as it is set
## ([member SongBed.level_of]).

var card: SoundCard
## The bed it is laid over.
var laid: ReadingBed


func _init(c: SoundCard, over: ReadingBed) -> void:
	card = c
	laid = over


func of(export := false) -> Dictionary:
	var place := laid.of(export)
	var song: Dictionary = card.under_voice() if is_instance_valid(card) else {}
	if song.is_empty():
		return place
	var inner: Variant = place.get("make")
	var path := String(song["path"])
	var start := float(song["start"])
	var loop := bool(song["loop"])
	var level := float(song["level"])
	# the level is heard as it is set while a reading plays, so a dial dragged never makes the bed again; an export's take is
	# joined at the level as it stands, and made again when it changes
	var key := "%s|%s" % [String(place.get("key", "")), String(song["key"])]
	if export:
		key += "|%.1f dB" % level
	var c := card
	return {"key": key,
		"make": func(rate: int, t0: float) -> SoundBed:
			var under: SoundBed = (inner as Callable).call(rate, t0) if inner is Callable else null
			if under != null and not under.active():
				under = null
			var made := SongBed.new(path, start, loop, level, rate, t0, under)
			if not export:
				made.level_of = func() -> float: return c.under_level() if is_instance_valid(c) else level
			return made}


func level() -> float:
	return laid.level()


func gain_db() -> float:
	return laid.gain_db()
