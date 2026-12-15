extends "res://tests/check_case.gd"

## own_lights_check - the lights a format has of its own, as rows ([OwnLightsPart]), and a crowded top as a whole format from its
## definition alone (tests/fixtures/formats/watch_bench.json: a watchmaker's bench, its window and the light off its walls).
##
## - Its top stands through its set part for the labels a script names, its parts handed it, and the eye is its home spot's.
## - With no light chosen each of its lights is as written; moonlit, the window is the moon's color and strength and the bounce,
##   which names neither, is as written (CONTROL: it has not moved).
## - Shafts chosen put its own out; none again, they are back.
## - A mark dimming the format's own shafts dims the window, and no other light.
## - What its note chooses stands the top again, the same choice twice only once.
## - Told to follow the document, it stands by that alone, its number and where a hand put a thing read from the note's rows,
##   again only where those change (CONTROL: following the script, the same document stands nothing).
##
##   godot --headless --path . --script tests/world/own_lights_check.gd

const DEF := "res://tests/fixtures/formats/watch_bench.json"


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var f := Format.assemble(Format.read_definition(DEF))
	f.key = "watch_bench"
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	vp.own_world_3d = true
	root.add_child(vp)
	f.feed = ShowFeed.new()
	f.mount(vp)
	var laid := f.part_by("top") as TopPart
	laid.took({"phones": PackedStringArray(["A", "B", "C"]), "wants": {}}, 5, true)
	await _stands(f, laid, null)
	var first := laid.top
	_ok(first != null and first.copies.size() == 3 and first.root.is_inside_tree(), "its top stands for the labels named")
	var home: Dictionary = LaidTop.home_of("res://tests/fixtures/layouts/watch_bench.json")
	_ok((laid.environment_inputs()["camera"] as Transform3D).origin.is_equal_approx(home["eye"]), "the air is laid for its seat")
	var own := f.part_by("own_lights") as OwnLightsPart
	var window := own.standing()[0]
	var bounce := own.standing()[1]
	_dress(f, {})
	var lit := [window.light_color, window.light_energy, bounce.light_color, bounce.light_energy]
	_ok((lit[0] as Color).is_equal_approx(Color("#c0d0ff")) and is_equal_approx(lit[1], 3.0) and window.visible,
		"with no light chosen each is as written")
	_dress(f, {"elements": [{"kind": "light", "preset": "moonlight"}]})
	var moon: Dictionary = Surroundings.LIGHTS["moonlight"]
	_ok(window.light_color.is_equal_approx(Color.html(String(moon["key_color"])))
		and is_equal_approx(window.light_energy, 3.0 * float(moon["key_strength"]))
		and bounce.light_color.is_equal_approx(lit[2]) and is_equal_approx(bounce.light_energy, lit[3]),
		"moonlit, the window is the moon's (CONTROL: the bounce, told neither, is as written)")
	_dress(f, {"elements": [{"kind": "shafts"}]})
	var out := not window.visible and bounce.visible
	_dress(f, {})
	_ok(out and window.visible, "shafts chosen put its own out; none again, they are back")
	var dims := DimsPart.new()
	var by := f.part_by("environment")
	f.parts[f.parts.find(by)] = dims
	dims.name = "environment"
	own.pose(0.0)
	var dimmed := window.light_energy
	f.parts[f.parts.find(dims)] = by
	own.pose(0.0)
	_ok(is_equal_approx(dimmed, 0.75) and is_equal_approx(window.light_energy, 3.0)
		and is_equal_approx(bounce.light_energy, lit[3]),
		"its shafts dimmed, the window is, and nothing else (%.2f)" % dimmed)
	dims.free()
	laid.given({"things": {"pencil_cup": {"aside": true}}}, true)
	await _stands(f, laid, first)
	var second := laid.top
	laid.given({"things": {"pencil_cup": {"aside": true}}}, true)
	for _i in 10:
		await process_frame
	_ok(first != second and second.copies.size() == 3 and not second.rigs.has("tools") and laid.top == second,
		"what its note chooses stands it again; the same choice twice, once")
	var rows := {"format": {"seed": 8, "places": {"tea": [0.05, 0.2]}}}
	laid.took_document(rows, PackedStringArray())
	for _i in 10:
		await process_frame
	_ok(laid.top == second, "CONTROL: following the script, a document stands nothing")
	laid.settings["follows"] = "document"
	laid.took_document(rows, PackedStringArray())
	await _stands(f, laid, second)
	var third := laid.top
	_ok(third != second and third.seed == 8 and third.on.at_of("tea").is_equal_approx(Vector2(0.05, 0.2)),
		"following the document, it stands by its number and where a hand put the tea")
	laid.took_document(rows, PackedStringArray())
	for _i in 10:
		await process_frame
	_ok(laid.top == third, "...once for one document")
	vp.queue_free()
	await process_frame
	print("own_lights_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## Format [param f] run until a top other than [param was] stands, or ten seconds.
func _stands(f: Format, laid: TopPart, was: LaidTop) -> void:
	var until := Time.get_ticks_msec() + 10000
	while (laid.top == null or laid.top == was) and Time.get_ticks_msec() < until:
		f.advance(null, 1.0 / 30.0, 1.0)
		await process_frame


static func _dress(f: Format, spec: Dictionary) -> void:
	(f.part_by("environment") as EnvironmentPart).dress(Surroundings.sanitize(spec))


## The Environment's part with its own shafts at a quarter.
class DimsPart extends FormatPart:
	func levels_at(_t: float) -> Dictionary:
		return {-1: 0.25}
