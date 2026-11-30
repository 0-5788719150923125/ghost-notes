extends RefCounted
class_name Colors

## Colors - a color as data says it and how two stand apart: `#rrggbb` read (anything else its fallback), and WCAG's contrast
## ratio and relative luminance - what a title's shade, a card's text and a set dresser's palette are held to.

static var _HEX := RegEx.create_from_string("^#[0-9a-fA-F]{6}$")


## Whether [param s] is a color as data writes one (`#rrggbb`).
static func is_color(s: String) -> bool:
	return _HEX.search(s.strip_edges()) != null


## [param s] as a color (`#rrggbb`), [param fallback] where it is not one.
static func color(s: String, fallback := Color(0.5, 0.5, 0.5)) -> Color:
	return Color.html(s.strip_edges()) if is_color(s) else fallback


## Wcag's contrast ratio between two colors: 1 is the same, 21 is black on white.
static func contrast(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## Wcag's relative luminance of [param c] (0 black, 1 white).
static func luminance(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
