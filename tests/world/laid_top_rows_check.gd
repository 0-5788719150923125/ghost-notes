extends "res://tests/probe_case.gd"

## laid_top_rows_check - what a note sets of a crowded top, and its things on the Props card, for a recipe of another kind
## ([LaidTopRows], [LaidTopProps]): the watchmaker's bench (tests/fixtures/layouts/watch_bench.json).
##
## - The format's card is found by its part, with no row of its own anywhere (CONTROL: without the part, it has none).
## - What is chosen is kept on the part that holds it, handed to the document, and refused for what the bench has not.
## - Its things are entries under the bench's own words: the cup comes off and is set out again, the lamp never; the page stands
##   there only once the script asks for it; what the bench keeps of its clocks is told on their entry (CONTROL: none of it on the
##   lamp's).
## - Nothing it does not keep has an entry: no desk, nothing grown.
## - The Dex on its own offers the things of every recipe the formats lay.
##
##   tests/run_boot_probe.sh tests/world/laid_top_rows_check.gd 120

const KEY := "watch_bench_check"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	FormatPart.use_for_test("bench", "res://tests/fixtures/formats/bench_part.gd")
	var def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/formats/watch_bench.json"))
	(def["parts"] as Array).append({"part": "script", "settings": {"doc": "bench"}})
	(def["parts"] as Array).append({"part": "bench", "settings": {}})
	Format.REGISTRY[KEY] = def
	var card := FormatCard._card_of(KEY)
	_ok(card == (load("res://src/world/laid_top_rows.gd") as GDScript).resource_path, "its card is its part's")
	var bare := def.duplicate(true)
	bare["parts"] = (bare["parts"] as Array).filter(func(p: Dictionary) -> bool: return String(p["part"]) != "laid_top")
	Format.REGISTRY[KEY + "_bare"] = bare
	_ok(FormatCard._card_of(KEY + "_bare").is_empty(), "CONTROL: without the part, it has none")
	Format.REGISTRY.erase(KEY + "_bare")
	_chosen()
	_things()
	var dex := LaidTopProps.new()
	var offered: Array = dex.offers().map(func(o: Dictionary) -> String: return String(o["key"]))
	_ok(dex.rows().is_empty() and offered.has("role:clock") and offered.has("role:radar"),
		"the Dex offers every recipe's things (%d)" % offered.size())
	dex.settle()
	Format.REGISTRY.erase(KEY)
	print("laid_top_rows_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _chosen() -> void:
	var rows := LaidTopRows.for_note({"format": KEY})
	_ok(rows.choose("pencil_cup", {"aside": true}).is_empty() and rows.set_part("brass", {"palette": "bright"}).is_empty()
		and not rows.choose("radar", {}).is_empty() and not rows.set_part("desk", {}).is_empty(),
		"it takes a choice for what the bench has, and refuses one for what it has not")
	var kept: Dictionary = (rows.capture()["parts"] as Dictionary)["bench"]
	var doc := rows.document()
	_ok((kept["things"] as Dictionary).has("pencil_cup") and kept["brass"] == {"palette": "bright"}
		and doc["things"] == rows.things() and doc["brass"] == {"palette": "bright"} and not doc.has("desk"),
		"kept on the part that holds it, and handed to the document")
	_ok(LaidTop.makes_of("res://tests/fixtures/layouts/watch_bench.json", doc)
		== {"pencil_cup": {"aside": true}, "brass": {"palette": "bright"}},
		"...as the bench is laid from it")
	rows.free()


func _things() -> void:
	var rows := LaidTopRows.for_note({"format": KEY})
	var sec := LaidTopProps.new(rows)
	_ok(_keys(sec) == ["role:lamp", "role:clock", "role:pencil_cup", "role:mug"],
		"an entry for each thing standing there, and nothing else (%s)" % [_keys(sec)])
	var clock := _row(sec, "role:clock")
	_ok((clock["fields"] as Dictionary).has("palette") and not _row(sec, "role:lamp").has("fields"),
		"what it keeps of its clocks is told on their entry (CONTROL: none on the lamp's)")
	_ok(sec.set_field("role:clock", "palette", "bright").is_empty() and rows.part("brass") == {"palette": "bright"}
		and sec.act("role:clock", "own").is_empty() and rows.part("brass").is_empty(),
			"set there, it is kept; its own takes it back")
	_ok(String(_row(sec, "role:lamp")["remove_off"]).begins_with("The bench works it")
		and _row(sec, "role:pencil_cup").has("remove_tip")
		and sec.remove("role:lamp") == "the bench works it: it cannot be taken off", "it is called what its recipe calls it")
	_ok(sec.remove("role:pencil_cup").is_empty() and not _keys(sec).has("role:pencil_cup") and sec.offers().size() == 1
		and sec.add("role:pencil_cup").is_empty() and _keys(sec).has("role:pencil_cup"),
			"the cup comes off, and is set out again")
	rows._wants = {"tablet": true}
	_ok(_keys(sec).has("role:tablet"), "the page stands there once the script asks for it")
	_ok(sec.heard().is_empty(), "nothing of it sounds by itself")
	sec.settle()
	rows.free()


static func _keys(sec: LaidTopProps) -> Array:
	return sec.rows().map(func(r: Dictionary) -> String: return String(r["key"]))


static func _row(sec: LaidTopProps, key: String) -> Dictionary:
	for r: Dictionary in sec.rows():
		if String(r["key"]) == key:
			return r
	return {}
