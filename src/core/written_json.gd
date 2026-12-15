extends RefCounted
class_name WrittenJson

## WrittenJson - the JSON in a text somebody wrote, read leniently: one written as a bare object, in a code fence, or with a word
## said before it. Whoever wrote it, a file made by hand and a reply are read the same way.
##
## Test: tests/core/written_json_unit.gd.


## The outermost object (or array) in [param text], a code fence round it ignored; null when none parses.
static func read(text: String) -> Variant:
	var t := text.strip_edges()
	if t.begins_with("```"):
		var nl := t.find("\n")
		t = t.substr(nl + 1) if nl >= 0 else ""
		var close := t.rfind("```")
		if close >= 0:
			t = t.substr(0, close)
	for pair: Variant in [["{", "}"], ["[", "]"]]:
		var a := t.find(String(pair[0]))
		var b := t.rfind(String(pair[1]))
		if a < 0 or b <= a:
			continue
		var j := JSON.new()
		if j.parse(t.substr(a, b - a + 1)) == OK:
			return j.data
	return null
