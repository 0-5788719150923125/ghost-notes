extends KeptShelf
class_name SampledActors

## SampledActors - the actors whose samples the library keeps, on the Dex's shelves under Voices ([KeptShelf], [SampleBank]): each
## with how many lines it holds, how long they run and from how many streams, its lines listed in its tip, heard from its first
## line, or removed to the trash. A bank grows from the Sound card: a stream that names its actor, sampled there.

## How many of an actor's lines its tip lists before saying how many more there are.
const LISTED := 24


func _init(on_pick: Callable = Callable()) -> void:
	super(SampleBank.shelf, on_pick)


func title() -> String:
	return "Actors"


func category() -> String:
	return "Voices"


func kept_shelf() -> Dictionary:
	return {"key": "kept", "label": "Sampled actors",
		"tip": "Each actor's samples: the lines Whisper cut from every stream that names them on a Sound card, kept for every note."}


func offer(e: Dictionary) -> Dictionary:
	var lines := SampleBank.lines_of(e)
	var listed := PackedStringArray()
	for l: Dictionary in lines.slice(0, LISTED):
		listed.append("%s  %s" % [Clock.text(float(l["t0"])), String(l["text"])])
	if lines.size() > LISTED:
		listed.append("…and %d more" % (lines.size() - LISTED))
	return {"line": SampleBank.said(e), "tip": "\n".join(listed) if not listed.is_empty() else "No lines yet.",
		"sound": SampleBank.line_sound(lines[0]) if not lines.is_empty() else ""}


func forget_tip(_e: Dictionary) -> String:
	return "Take this actor's samples out of your library, to the trash. The streams stay where they are, and can be sampled again."
