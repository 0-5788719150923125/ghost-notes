extends Node

## desk_props_check - a desk's Props card ([DeskProps]) lists what the scene builds and changes what it builds, on a pop-up
## book's desk rows ([DeskRows] on the Format card's [PartRows]) and the desk as the scene draws and stands it ([DeskLook]):
##
##   tests/run_boot_probe.sh tests/world/desk_props_check.gd 120
##
## - The card lists the desk itself and then every thing the set stood on the desk, the mat among them, and nothing it did not
##   (control: the card drawn for the desk of an untitled note - the number the pop-up's card once read - lists another desk).
## - The mat's × takes it off: the desk the scene then draws has no mat (control: before, it had).
## - A property of the desk set on the card plays on the desk format: its top made of stone in that color, its picture's prop
##   the same desk (control: Desk's own puts the drawn wood back).

const SEED := 3128

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)
	else:
		print("  ok   " + what)


func _run() -> void:
	var rows := PartRows.for_note({"format": "popup"})
	var desk := DeskRows.new(func() -> int: return SEED, "", rows)
	desk.told = DeskLook.told_for("popup")
	var props := desk.props()
	_listed(rows, desk, props)
	_mat(rows, desk, props)
	_refined(rows, desk, props)
	var untitled := DeskRows.new(func() -> int: return PopupPart.desk_seed({}, ""), "")
	untitled.told = desk.told
	_ok(untitled.on_desk() != desk.on_desk(),
		"control: the desk of an untitled note lists another desk (%s against %s)"
			% [str(untitled.on_desk()), str(desk.on_desk())])
	# (the pictures the rows asked for taken before anything goes: a worker still building one as the test quits brings it down)
	for p in [props, untitled.props()]:
		(p as DeskProps).settle()
		var frames := 0
		while bool((p as DeskProps).library.pictures.get("_pumping")) and frames < 600:
			await get_tree().process_frame
			frames += 1
	untitled.free()
	desk.free()
	rows.free()
	print("desk_props_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## The desk as the pop-up's scene draws it from the note's rows ([method DeskLook.picks_of], its definition's `told`).
func _scene_look(rows: PartRows, desk: DeskRows) -> Dictionary:
	var doc := {}
	for k in ["things", "makes", "card_text", "top"]:
		var v: Variant = rows.value("desk_look", k)
		if v != null and not (v is Dictionary and (v as Dictionary).is_empty()) and not (v is String and String(v).is_empty()):
			doc[k] = v
	return DeskLook.of(desk.desk_seed(), DeskLook.picks_of(doc, {}), desk.told)


## The keys of the card's things, the desk itself left out.
func _listed_keys(props: DeskProps) -> Array:
	return props.rows().map(func(r: Dictionary) -> String: return String(r["key"])).filter(func(k: String) -> bool:
		return k != DeskProps.DESK)


func _listed(rows: PartRows, desk: DeskRows, props: DeskProps) -> void:
	var look := _scene_look(rows, desk)
	var got := DeskLook.generate({"look": look, "seed": desk.desk_seed()}, desk.told)
	var built: Array = (got["things"] as Array).map(func(t: Dictionary) -> String: return String(t["key"]))
	(got["root"] as Node).free()
	var want: Array = []
	for k in DeskLook.THINGS:
		if k in built or (k == "mat" and not (look["layers"] as Array).is_empty()):
			want.append(k)
	var keys := _listed_keys(props)
	_ok(keys == want and "mat" in keys and String((props.rows()[0] as Dictionary)["key"]) == DeskProps.DESK,
		"the card lists the desk itself, then what the set stood, the mat among them (%s; built %s)" % [str(keys), str(built)])


func _mat(rows: PartRows, desk: DeskRows, props: DeskProps) -> void:
	var before := _scene_look(rows, desk)
	_ok(props.remove("mat").is_empty(), "the mat's × takes it off")
	var after := _scene_look(rows, desk)
	_ok((after["layers"] as Array).is_empty() and not ("mat" in _listed_keys(props)),
		"the scene's desk has no mat once it is taken off, nor the card")
	_ok(not (before["layers"] as Array).is_empty(), "control: before, the mat lay on the scene's desk")


func _refined(rows: PartRows, desk: DeskRows, props: DeskProps) -> void:
	_ok(props.set_field(DeskProps.DESK, "made", "stone").is_empty()
		and props.set_field(DeskProps.DESK, "wood", "#7f8a92").is_empty(),
		"the desk's top is set to stone, its color too")
	var m: Dictionary = (_scene_look(rows, desk)["materials"] as Dictionary)[DeskMake.MATERIAL]
	var row: Dictionary = props.rows()[0]
	_ok(String(m["kind"]) == "stone" and String(m["color"]).to_lower() == "#7f8a92"
		and String(row["line"]).begins_with("stone") and String((row["values"] as Dictionary).get("made", "")) == "stone",
		"the desk set on the card plays on the desk format: a stone top in its color (%s, %s)" % [m["kind"], row["line"]])
	_ok(props.act(DeskProps.DESK, "own").is_empty()
		and String(((_scene_look(rows, desk)["materials"] as Dictionary)[DeskMake.MATERIAL] as Dictionary)["kind"]) == "wood",
		"control: Desk's own puts the drawn wood back")
