extends RefCounted
class_name FormatDesk

## FormatDesk - the desk a desk family's own rows stand on the Format card (the Letter's, the desk's, the pop-up book's:
## [DeskRows]): kept on the card's generic rows, drawn as the format's definition tells its desk in the note's Environment light,
## its own light set out as the Environment's entries, what is on it on the Props card ([DeskProps]), a change touching the note.


## The desk rows of format [param format] for the rows built from [param ctx] (as [FormatCard] hands it), whose number 0 is
## [param own] (a Callable returning the desk's number).
static func rows(ctx: Dictionary, format: String, own: Callable) -> DeskRows:
	var panel := ctx.get("workspace") as ReadingPanel
	var desk := DeskRows.new(own, ctx.get("parts_rows") as PartRows)
	desk.seen_root = TableEpisode.root
	desk.told = DeskLook.told_for(format)
	if panel == null:
		return desk
	desk.environment = func() -> Variant: return panel.block_now("environment") if is_instance_valid(panel) else {}
	panel.own_lights = desk.lights_of
	panel.prop_sections.append(desk.props())
	desk.changed.connect(func() -> void:
		if is_instance_valid(panel):
			panel.touch())
	return desk
