extends LibraryVoices
class_name SingerShelf

## SingerShelf - the voices kept in the library that can sing ([Singers]), on the Dex's shelves for a composed Sound's Voice
## part (the Sound card's Choose… beside its Singer): each heard from its sample as the Voices shelf has it, and "Sings it"
## casts it in the part ([member picked]). A voice that cannot sing (a Piper reader) is not offered.

func title() -> String:
	return "Singers"


func category() -> String:
	return "Voices"


func offers() -> Array:
	var singers := Singers.kept()
	return super.offers().filter(func(o: Dictionary) -> bool: return singers.has(String(o["key"]).substr(KEPT.length())))


func uses() -> Dictionary:
	return {"label": "Sings it", "verb": "Sings it",
		"tip": "This voice sings the part: its size from its Tone, its vibrato and drift from its Lab."}
