extends RefCounted
class_name JsonLayout

## JsonLayout - JSON written in data/'s layout (scripts/autodoc/data_layout.py): a value on one line where the line fits [constant
## WIDTH] columns (a tab counted as four); else its members packed onto lines of WIDTH, the first on its opening line and the rest
## a tab deeper, an object or a list of lists starting a line of its own, and a member too wide for a line broken the same way.
## Keys keep their order.
##
## What an agent reads and edits as text is written so ([method text]): a point or a size is one short line, so the part it
## changes is quick to find and to copy back exactly. Parsed, it is the same value as any other JSON of it.
##
## Test: tests/core/json_layout_unit.gd.

## The widest line, a tab counted as four columns.
const WIDTH := 130


## [param v] (dictionaries, arrays and plain values) as JSON in the layout, with no line break at its end.
static func text(v: Variant) -> String:
	return "\n".join(_lines(v, 0, "", ""))


static func _flat(v: Variant) -> String:
	if v is Dictionary:
		var parts := PackedStringArray()
		for k: Variant in v:
			parts.append("%s: %s" % [JSON.stringify(str(k)), _flat((v as Dictionary)[k])])
		return "{" + ", ".join(parts) + "}"
	if v is Array:
		var parts := PackedStringArray()
		for x: Variant in v:
			parts.append(_flat(x))
		return "[" + ", ".join(parts) + "]"
	return JSON.stringify(v)


# Whether [param v] starts a line of its own in a container broken over lines: an object, or a list holding a list.
static func _big(v: Variant) -> bool:
	if v is Dictionary:
		return not (v as Dictionary).is_empty()
	if v is Array:
		for x: Variant in v:
			if x is Array and not (x as Array).is_empty():
				return true
	return false


static func _width(line: String) -> int:
	return line.replace("\t", "    ").length()


# [param v] at [param depth] tabs, after [param head] (its key) and before [param tail] (a comma or nothing).
static func _lines(v: Variant, depth: int, head: String, tail: String) -> PackedStringArray:
	var pad := "\t".repeat(depth)
	var one := pad + head + _flat(v) + tail
	var obj := v is Dictionary
	if _width(one) <= WIDTH or not (obj or v is Array) or (obj and (v as Dictionary).is_empty()) \
			or (v is Array and (v as Array).is_empty()):
		return PackedStringArray([one])
	var heads: Array[String] = []
	var values: Array = []
	if obj:
		for k: Variant in v:
			heads.append(JSON.stringify(str(k)) + ": ")
			values.append((v as Dictionary)[k])
	else:
		for x: Variant in v:
			heads.append("")
			values.append(x)
	var close := ("}" if obj else "]") + tail
	var out := PackedStringArray()
	var cur := pad + head + ("{" if obj else "[")
	var fresh := true
	var inner := "\t".repeat(depth + 1)
	for i in values.size():
		var token := heads[i] + _flat(values[i])
		var end := close if i == values.size() - 1 else ","
		if not (_big(values[i]) and not fresh) and _width(cur + ("" if fresh else ", ") + token + end) <= WIDTH:
			cur += ("" if fresh else ", ") + token
			fresh = false
			continue
		out.append(cur if fresh else cur + ",")
		if _width(inner + token + end) <= WIDTH:
			cur = inner + token
		else:
			var block := _lines(values[i], depth + 1, heads[i], "")
			out.append_array(block.slice(0, block.size() - 1))
			cur = block[block.size() - 1]
		fresh = false
	out.append(cur + close)
	return out
