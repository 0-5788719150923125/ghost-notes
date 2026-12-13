extends RefCounted
class_name Redacted

## Redacted - words hidden in a text (`<!-- redact: ... -->`): held as characters of their own, so a screen types, wraps and
## scrolls them as they are written, and whatever draws it knows which they are.
##
## Test: tests/world/menu_program_unit.gd, tests/legacy/bespoke/dispatch_redact_check.gd.

## A redact mark, and where its words' characters are moved to: a private plane of Unicode, so they are typed, wrapped and
## scrolled as written and drawn back as themselves ([method read]).
const MARK := "<!--\\s*redact\\s*:\\s*([\\s\\S]*?)\\s*-->"
const BASE := 0xF0000


## [param text] with its redact marks as a screen holds them: each mark's words in its place, every character of them
## moved up into the private plane ([constant BASE]) - the same length, so it is typed, wrapped and scrolled as
## written (a redacted space is no place to wrap, so a short redacted span stays on one line).
static func hidden(text: String) -> String:
	var out := ""
	var at := 0
	for m in Manuscript._rx(MARK).search_all(text):
		out += text.substr(at, m.get_start() - at)
		var words := m.get_string(1)
		for i in words.length():
			var c := words.unicode_at(i)
			out += char(BASE + c) if c < 0xFFFE else words[i]
		at = m.get_end()
	return out + text.substr(at)


## Is character [param c] a redacted one ([method hidden])?
static func is_one(c: int) -> bool:
	return c >= BASE and c < BASE + 0xFFFE


## A line as drawn: `{text, spans: [Vector2i(c0, c1)]}` - every redacted character back as itself, and the runs of them,
## by column ([method hidden]).
static func read(line: String) -> Dictionary:
	var out := ""
	var spans: Array = []
	var open := -1
	for i in line.length():
		var c := line.unicode_at(i)
		var held := is_one(c)
		if held and open < 0:
			open = i
		elif not held and open >= 0:
			spans.append(Vector2i(open, i))
			open = -1
		out += char(c - BASE) if held else line[i]
	if open >= 0:
		spans.append(Vector2i(open, line.length()))
	return {"text": out, "spans": spans}
