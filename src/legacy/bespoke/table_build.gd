extends RefCounted
class_name TableBuild

## TableBuild - the table stood from its set dresser's `table.json` ([TablePart]'s build, cut along its banners):
## the furniture ([Tables]), the cloth's painting, the things built ([Props]) and placed round the deck box
## ([DeckBox], [TableThings]), the light ([SetLight]), the room's reflections, the air ([method TablePart._build_air]) and the
## work over it all (the episode's `acts.json` built by the format's `work` part; its skin and ink [WorkActs]'s). Run inside the
## table's build, on a worker with the whole format out of the tree ([method TablePart._build_away]): nothing here may need the
## tree. What it reads of the table is its owner's, through [member tp].
##
## Test: tests/legacy/bespoke/table_place_check.gd, tests/legacy/bespoke/table_work_live_check.gd,
## tests/legacy/bespoke/table_thread_check.gd.

## The [TablePart] this is a part of: everything read through it is something this part
## is handed, and the list of them is what it depends on.
var tp: TablePart

var _probe_nudge := 1.0

# --- the build -------------------------------------------------------------------------------

## Table [param spec] without its air and what is heard (`effects`, `sound`, what of the environment is set aside), as text: two
## tables the same but for those are one table to build ([method _poll_pictures]).
static func _bare(spec: Dictionary) -> String:
	var t := spec.duplicate(true)
	for k: Variant in ["effects", "sound", SetSurroundings.ASIDE]:
		t.erase(k)
	return JSON.stringify(t, "", true)


func _build_table(spec: Dictionary = {}) -> void:
	for c in tp._props.get_children():
		c.queue_free()
	if spec.is_empty():
		spec = _table_spec()
	tp._built_spec = spec
	if not tp._furniture.is_empty():
		(tp._furniture["node"] as Node).queue_free()
	tp._furniture = Tables.build({"top": spec["top"], "layers": spec["layers"]}, tp._plan.seed_value)
	tp._furniture["spec"] = {"top": spec["top"], "layers": spec["layers"]}
	tp._top = spec["top"]
	tp._top_o = Tables.top_outline(tp._top)
	tp._root3.add_child(tp._furniture["node"])
	tp._apply_painting()
	# its lightness before anything stands on it: a candle looks for dark cloth
	tp._lum = tp._surface_lum()
	tp._lights = []
	tp._work.clear()
	tp._work.materials = spec["materials"]
	tp._tw.assembly_spec = spec.get("assembly", {}) if spec.get("assembly") is Dictionary else {}
	# A game played here ([PlayedTop]): what its session came to, and where what it had painted is
	tp._tw.game_spec = tp._plan.pay.get("game", {}) if tp._plan.pay.get("game") is Dictionary else {}
	tp._tw.game_dir = String(tp._plan.pay.get("dir", ""))
	tp._tw.game_seed = tp._plan.seed_value
	# What the table is aboard, planned before anything stands on it: each thing's moving parts are made ready to
	# answer it as they are put ([method LayoutPlacer.put])
	tp._ride = Rides.plan(spec.get("ride", {}) if spec.get("ride") is Dictionary else {}, hash([tp._plan.seed_value, "ride"]))
	tp._movers = []
	# ...and the light handed what it reads of the table before anything stands on it (the box's shade is its)
	tp._hand_light()
	# the name over this table is printed in the color the set dresser chose to stand out from it
	var name_card: TitleCard = tp.format.asked("opening_title")
	name_card.ink = TableLook.title_ink(spec)
	name_card.queue_redraw()
	# The things stood round the cards by the table's set ([SetPart], its generator [TableSet]): the deck box first, the card
	# table's own
	# ...each moved where the episode's Props card moves it ([constant SetPlaces.FACET], [method TablePart.moved_of]) and rested
	var moved := TablePart.moved_of(tp._plan.pay)
	tp._moved_stood = moved
	tp._moved_shown = moved
	tp._cards_due = false
	(tp.format.part_by("set") as SetPart).stand_now({"spec": spec, "seed": tp._plan.seed_value, "plan": tp._plan, "top": tp._top,
		"top_o": tp._top_o,
		"fov": tp._cam.fov, "root": tp._props, "heat": tp._light_part.heat_cell, "breathe": tp._breathe,
		"placer": tp._things_part, "stand_first": func(things: Array, built: Array, placer: TableThings) -> void:
			placer.box_stood = tp._stand_deck(things, built)}, moved)
	# (what stood followed where the rest moved it, so it is lit, shaded and judged where it stands)
	tp._things_part.placer.follow_moved()
	# ...and the cards gone round what was moved onto their place
	tp.step_cards_clear()
	# ...then each lit, shaded and handed to the work, in the order it stood
	tp._things_part.dress_placed()
	tp._light_part.build(spec.get("light", {}) if spec.get("light") is Dictionary else {}, _set_bounds())
	tp._wind = tp._light_part.wind
	tp._relight()
	_reflect()
	tp._build_air(spec)
	_build_work(spec)


## The table and everything standing on it: where the light stands ([method SetLight.build]; a wall stands past them, a canopy
## over them).
func _set_bounds() -> AABB:
	var bounds: AABB = tp._furniture.get("bounds",
		AABB(Vector3(-TablePart.TABLE.x * 0.5, -TablePart.TABLE.y, TablePart.TABLE_Z - TablePart.TABLE.z * 0.5), TablePart.TABLE))
	for th: Variant in tp._things_part.on_table:
		bounds = bounds.merge((th as Dictionary)["box"] as AABB)
	return bounds


## The work, built over the things as they stand by the format's `work` part: the episode's `acts.json` (read from the file, as
## the table is, so a render stands what the live table stood) - and placed again on the schedule.
func _build_work(spec: Dictionary) -> void:
	var path := String(tp._plan.pay.get("dir", "")).path_join("acts.json")
	tp._acts_mt = FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else -1
	var raw: Variant = null
	if tp._acts_mt >= 0:
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(path)) == OK:
			raw = j.data
	# a beat a card's, or one of a show's that draws none (TableLook.beats)
	var beats := maxi(TableLook.beats(tp._plan.pay.get("plan", {}) if tp._plan.pay.get("plan") is Dictionary else {}),
		(tp._plan.pay.get("cards", []) as Array).size())
	tp._work.since = tp._plan.since
	tp._tw.skin_doc = _skin_json()
	_ink_json()
	tp._tw.tune = WorkTune.sanitize(tp._plan.pay.get("tune", {}))["values"]
	_skin_picture()
	(tp.format.part_by("work") as WorkPart).build_written(raw, beats, spec.get("sound", {}) if spec.get("sound") is Dictionary
		else {})
	for n in tp._work.notes:
		print("ghost: card table - work: %s" % n)
	if not tp._sched.is_empty():
		(tp.format.part_by("work") as WorkPart).place_written(tp._sched, tp._plan.parse, tp._follow.said0, tp._follow.said1,
			tp._est, tp._now)
	tp._acts_raw = raw
	tp.hide_idle(spec)


## The designs painted on this table ([WorkPaint]): the episode's `skin.json` as parsed, read from the file as the acts
## are - and its time noted, so a design that lands live is painted.
## What TeX laid out of what the work writes ([WorkInk]): the episode's `ink.json`, handed to the work with the seed
## its hand is drawn from - `{}` before the ink step, and the writes it lays out are left blank until it lands.
func _ink_json() -> void:
	var path := String(tp._plan.pay.get("dir", "")).path_join(WorkInk.FILE)
	tp._ink_mt = FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else -1
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	tp._tw.ink_doc = got if got is Dictionary else {}
	tp._tw.ink_seed = tp._plan.seed_value


func _skin_json() -> Dictionary:
	var dir := String(tp._plan.pay.get("dir", ""))
	var path := dir.path_join("skin.json")
	tp._skin_mt = FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else -1
	if tp._skin_mt >= 0:
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(path)) == OK and j.data is Dictionary:
			# (never the face painted first that it was copied from: the paint is the tools', the painting only the decorator's
			# guide, skin_paint.gdshader)
			return j.data
	return {}


## The picture the designs were made from ([member WorkActs.skin_ref]): the episode's `face_ref.png` and the surface `face.json`
## says it is of, read from the files as the design is. It says where each operation's paint is still wanted; every mark is still
## a tool's.
func _skin_picture() -> void:
	var dir := String(tp._plan.pay.get("dir", ""))
	var path := dir.path_join("face_ref.png")
	tp._tw.skin_dir = dir
	tp._tw.skin_ref = Image.load_from_file(path) if FileAccess.file_exists(path) else null
	tp._tw.skin_ref_on = ""
	var fj := dir.path_join("face.json")
	if tp._tw.skin_ref != null and FileAccess.file_exists(fj):
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(fj)) == OK and j.data is Dictionary:
			tp._tw.skin_ref_on = String((j.data as Dictionary).get("on", ""))


## What the things reflect: the table and the room, caught once when the table is set (see [method _reflect]). Metal
## with nothing to reflect reads as flat paint. The things alone take it: the cards and the cloth keep the light they
## were tuned under.
func _make_probe() -> void:
	tp._probe = ReflectionProbe.new()
	tp._probe.update_mode = ReflectionProbe.UPDATE_ONCE
	tp._probe.size = Vector3(1.9, 1.0, 1.4)
	tp._probe.position = Vector3(0.0, 0.2, -0.05)
	tp._probe.box_projection = true
	tp._probe.max_distance = 5.0
	tp._probe.enable_shadows = true
	tp._probe.reflection_mask = TablePart.THING_LAYER | Flame.UNDER | (Flame.LAYER * 0xF)
	tp._root3.add_child(tp._probe)


## The reflection probe freed, before the table leaves the world to be built ([method _build_away]) - made again by
## [method _make_probe] as it comes back. ([TablePreview] binds acts with it out of the world too, and keeps it: a table
## it stood has long caught its faces by then.)
func _drop_probe() -> void:
	if tp._probe != null:
		tp._probe.free()
		tp._probe = null


## Catch the table again for the things to reflect: a probe that updates once does so again when
## it moves, so it is moved by a hair.
func _reflect() -> void:
	if tp._probe == null:
		return
	_probe_nudge = -_probe_nudge
	tp._probe.position = Vector3(0.0, 0.2 + 0.0001 * _probe_nudge, -0.05)


## The set dresser's table, made safe - or, before there is one, the look's candles. Read from the
## file, as the pictures are, so a render (a second process) stands what the live table stood.
func _table_spec() -> Dictionary:
	return TablePlan.table_of(_table_json(tp._plan.pay), tp._plan.look, tp._plan.seed_value)


## The set dresser's `table.json` in episode [param pay]'s folder, as parsed - null when there is none
## (or it does not parse) - and its time noted, so a table that lands live is built again.
func _table_json(pay: Dictionary) -> Variant:
	var path := String(pay.get("dir", "")).path_join("table.json")
	tp._table_mt = FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else -1
	if tp._table_mt >= 0:
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(path)) == OK and j.data is Dictionary:
			return j.data
	return null
