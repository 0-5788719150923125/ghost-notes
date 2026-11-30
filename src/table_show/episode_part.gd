extends FormatPart
class_name EpisodePart

## EpisodePart - what a table show's episode brings to the format it is shown in, beside the note's (next/formats_as_data.md): its
## own table's air and sound, handed to what is round the format's world ([method environment_inputs], [EnvironmentPart]) - read
## from the episode the document carries (`table`: its `elements` where the walk handed them in, else its folder's table and
## plan).
##
## Test: tests/table/environment_rig_check.gd (a show's own elements dressed beside the note's).

## The episode's own elements beside the note's ([EnvironmentPart]): its table's air and sound ([TableSurroundings]), read once an
## episode folder.
func environment_inputs(doc: Dictionary = {}) -> Dictionary:
	var ep: Dictionary = doc.get("table", {}) if doc.get("table") is Dictionary else {}
	if ep.get("elements") is Array:
		return {"elements": ep["elements"]}
	var dir := String(ep.get("dir", ""))
	if dir.is_empty():
		return {}
	if not _table_read.has(dir):
		var table: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("table.json"))) \
			if FileAccess.file_exists(dir.path_join("table.json")) else null
		var plan: Dictionary = ep.get("plan", {}) if ep.get("plan") is Dictionary else {}
		var look: Variant = plan.get("look", {})
		var palette: Array = CardTable.sanitize_look(look if look is Dictionary else {}).get("palette", [])
		_table_read[dir] = TableSurroundings.elements_of(table, int(ep.get("seed", 0)), palette) if table is Dictionary else []
	return {"elements": _table_read[dir]}


var _table_read := {}
