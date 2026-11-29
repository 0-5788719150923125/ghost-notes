extends FormatPart

## A part for format_parts_check: counts what the format hands it, vetoes the style to 7 and shows the words.

const FIELDS := {
	"tone": {"label": "Tone", "default": "low", "blurb": "A word it keeps."},
	"count": {"label": "Count", "default": 3, "blurb": "A number it keeps."},
}

var mounted := false
var advanced := 0
var released := false


func mount(_st: SubViewport) -> void:
	mounted = true


func advance(_features, _delta: float, _bookend: float) -> void:
	advanced += 1


func release() -> void:
	released = true


func style_for(style: int) -> int:
	return style + 7


func bind_captions(_subs) -> bool:
	return true
