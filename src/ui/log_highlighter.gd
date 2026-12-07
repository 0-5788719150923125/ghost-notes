extends SyntaxHighlighter
class_name LogHighlighter

## LogHighlighter - a log's lines colored by what they say ([method kind_of]): an error red, a warning amber, the rest as the text
## is. A line is an error where the engine says so (`ERROR:`, `SCRIPT ERROR:`, `USER ERROR:`, `Parse Error`) or where it says
## something failed (failed, error, exception, traceback, fatal - never "0 errors" or "no failures"), a warning where the engine
## says so or it warns; a line indented under one (the engine's `at:` and its backtrace) is as its head is.
##
## Pure per line: a line is read with the lines above it only as far as its head ([constant LOOK_BACK]). Test:
## tests/ui/log_highlighter_unit.gd.

const ERROR := Color(1.0, 0.47, 0.43)
const WARNING := Color(1.0, 0.78, 0.36)
## How far up an indented line looks for the line it belongs to.
const LOOK_BACK := 16

static var _engine_error := RegEx.create_from_string("^\\s*(SCRIPT ERROR|USER ERROR|ERROR|Parse Error)\\b")
static var _engine_warning := RegEx.create_from_string("^\\s*(USER WARNING|WARNING)\\b")
static var _failed := RegEx.create_from_string("(?i)\\b(failed|fails|failure|error|errors|exception|traceback|fatal)\\b")
static var _none_failed := RegEx.create_from_string("(?i)\\b(0|no|zero) (errors?|failures?|failed)\\b")
static var _warns := RegEx.create_from_string("(?i)\\b(warn|warns|warning|warnings)\\b")


## What line [param line] is: "error", "warning" or "" (plain), by itself.
static func kind_of(line: String) -> String:
	if _engine_error.search(line) != null:
		return "error"
	if _engine_warning.search(line) != null:
		return "warning"
	if _failed.search(line) != null and _none_failed.search(line) == null:
		return "error"
	if _warns.search(line) != null and _none_failed.search(line) == null:
		return "warning"
	return ""


## What line [param i] of [param lines] (a function of an index to its text, and how many there are) is: its own kind, or where it
## is indented, its head's - the nearest line above that is not, within [constant LOOK_BACK].
static func kind_at(i: int, line_of: Callable) -> String:
	var line := String(line_of.call(i))
	var own := kind_of(line)
	if not own.is_empty() or not _indented(line):
		return own
	for j in range(i - 1, maxi(i - LOOK_BACK, 0) - 1, -1):
		var above := String(line_of.call(j))
		if not _indented(above):
			return kind_of(above)
	return ""


static func _indented(line: String) -> bool:
	return not line.is_empty() and (line[0] == " " or line[0] == "\t")


func _get_line_syntax_highlighting(line: int) -> Dictionary:
	var edit := get_text_edit()
	if edit == null:
		return {}
	match kind_at(line, edit.get_line):
		"error":
			return {0: {"color": ERROR}}
		"warning":
			return {0: {"color": WARNING}}
	return {}
