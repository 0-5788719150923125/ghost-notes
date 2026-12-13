extends TextWalk
class_name ActsWalk

## ActsWalk - the reading of a note whose parts act in the voice's silences ([ScriptWalk]): the voice is handed the script with
## its acts' rests in it and every turn heard through something marked so; typed blocks are said as typed, shown ones never. A
## [TextWalk] a format's card hands its reading. No title is announced: the opening shows it.
##
## What the voice reads is a walk of the whole note (a tenth of a second for a long one) and a function of its text, the lengths
## of the films it plays and the sounds made for it (the voice waits for each), so the last answer is kept: Play, a scrub and an
## export ask about the same text again and again.
##
## Test: tests/legacy/bespoke/dispatch_script_unit.gd, tests/world/script_part_unit.gd.

## The format's key in [member Format.REGISTRY].
var key := ""
## () -> Dictionary: what each film the script plays is ([FilmLengths]), whose lengths the voice waits for.
var films := Callable()
## (text: String) -> Dictionary: the sounds made for its sound marks ([method SoundEffects.made_in]), whose lengths the voice
## waits for; unset, none.
var sounds := Callable()


func _init(format_key: String, of_films := Callable()) -> void:
	key = format_key
	films = of_films


func spoken(text: String, _title: String) -> Dictionary:
	var f: Dictionary = films.call() if films.is_valid() else {}
	var s: Dictionary = sounds.call(text) if sounds.is_valid() else {}
	var said := String(memo([text, JSON.stringify(FilmLengths.of(f)), JSON.stringify(s)],
		func() -> String: return String(ScriptWalk.read(text, f, s, key)["speakable"])))
	return {"body": said, "title": ""}
