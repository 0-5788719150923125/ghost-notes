extends "res://tests/probe_case.gd"

## top_rows_check - what a note sets of a dressed top that is no desk, and the top on the Props card ([TopRows], [TopProps]): the
## kitchen counter (tests/fixtures/sets/counter.json), which no kept prop may play and which says nothing of what it is called.
##
## - A format with a top has its rows for a card; one whose script is written on it has the written script's, which holds them
##   (CONTROL: without the top's part, none).
## - What is on it is what its number draws, an entry each after the top itself, under the words any top is called by; nothing
##   offers another counter (CONTROL: the writing desk's entry does).
## - One taken off is kept in the note and offered again; one turned and placed is kept on the thing.
## - Its code read back by another counter sets the same one; the desk's words are not among its own (CONTROL: they are among the
##   desk's), and a code with no number is refused and changes nothing.
## - A script written there goes out in the block its part reads, with what is on its top, and no drawer named draws nothing.
##
##   tests/run_boot_probe.sh tests/world/top_rows_check.gd 120

const KEY := "counter_check"
const WRITTEN := "counter_written_check"
const SET := "res://tests/fixtures/sets/counter.json"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/formats/counter_reader.json"))
	(def["parts"] as Array).push_front({"part": "desk_look"})
	Format.REGISTRY[KEY] = def
	var written := def.duplicate(true)
	(written["parts"] as Array).append({"part": "written", "settings": {"rows": "recipe"}})
	Format.REGISTRY[WRITTEN] = written
	_cards(def)
	_things()
	_code()
	_written()
	for key: String in [KEY, WRITTEN]:
		Format.REGISTRY.erase(key)
	print("top_rows_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _cards(def: Dictionary) -> void:
	_ok(FormatCard._card_of(KEY).ends_with("/top_rows.gd") and FormatCard._card_of(WRITTEN).ends_with("/written_rows.gd"),
		"a top's format has its rows, a written one the written script's")
	var bare := def.duplicate(true)
	bare["parts"] = (bare["parts"] as Array).filter(func(p: Dictionary) -> bool: return String(p["part"]) != "top")
	Format.REGISTRY[KEY + "_bare"] = bare
	_ok(FormatCard._card_of(KEY + "_bare").is_empty(), "CONTROL: without the top's part, none")
	Format.REGISTRY.erase(KEY + "_bare")


func _things() -> void:
	var rows := TopRows.for_note({"format": KEY})
	var props := rows.props()
	var on := rows.standing()
	var look := DressedTop.of(SET, 1, {}, rows.told)
	var keys := _keys(props)
	_ok(rows.top == SET and rows.role.is_empty() and not on.is_empty() and on == DressedTop.stood_of(look, 1),
		"what is on it is what its number draws (%s)" % str(on))
	_ok(keys[0] == TopProps.ITSELF and keys.slice(1).all(func(k: String) -> bool: return on.has(k)) and keys.size() == on.size() + 1,
		"an entry each, after the top itself")
	var itself: Dictionary = props.rows()[0]
	var desk := TopRows.new("letter")
	var said: Dictionary = DressedTop.said(SET)
	_ok(String(itself["name"]) == "The top" and String(props.groups()[1]["label"]) == String(said["things"])
		and not _verbs(itself).has("choose") and props.choices(TopProps.ITSELF) == null
			and _verbs(desk.props().rows()[0]).has("choose"),
		"called as any top is, and nothing plays it but itself (CONTROL: a kept prop may play the writing desk)")
	var first := String(on[0])
	var off := props.remove(first)
	var offered: Array = props.offers().map(func(o: Dictionary) -> String: return String(o["key"]))
	_ok(off.is_empty() and not _keys(props).has(first) and offered.has(first)
		and rows.parts().value(TopRows.PART, "things") == rows.things_on(), "one taken off is kept so, and offered again")
	props.add(first)
	var turned := props.set_field(first, "turn", 40.0)
	var put := props.set_field(first, "x", 0.2)
	_ok(turned.is_empty() and put.is_empty() and float(rows.thing_turns()[first]) == 40.0
		and rows.placed_by_hand(first) == Vector2i(1, 0) and is_equal_approx(float(rows.thing_places()[first][0]), 0.2),
		"one turned and placed is kept on the thing (%s)" % str(rows.thing_places().get(first)))
	props.settle()
	desk.props().settle()
	desk.free()
	rows.free()


func _code() -> void:
	var rows := TopRows.for_note({"format": KEY})
	rows.set_seed(12)
	rows.set_turn(String(rows.things_on()[0]), 25.0)
	var other := TopRows.for_note({"format": KEY})
	var why := other.set_code(rows.code())
	_ok(why.is_empty() and other.code() == rows.code() and other.picks() == rows.picks() and int(other.picks()[SET]) == 12,
		"its code read back sets the same counter")
	var before := other.code()
	var refused := other.set_code(BlockCode.encode({"things": ["mug"]}, other.code_words()))
	_ok(refused.contains("the top") and other.code() == before, "a code with no number is refused, and changes nothing (%s)"
		% refused)
	var desk := TopRows.new("letter")
	_ok(other.code_words() == TopRows.CODE_WORDS and desk.code_words().has("cactus"),
		"it writes only every top's words as a byte (CONTROL: the desk's has its own after them)")
	for r: TopRows in [rows, other, desk]:
		r.free()


func _written() -> void:
	var card := WrittenRows.for_note({"format": WRITTEN})
	var doc := card.document()
	_ok(String(card.get("_block")) == "recipe" and int(doc["seed"]) == card.hand_seed() and doc["things"]
		== (card.get("_top") as TopRows).things_on()
		and doc.has(SET), "a script written there goes out in the block its part reads, with what is on its top")
	_ok(card.pipeline() == null and (doc["svgs"] as Dictionary).is_empty(), "no drawer named, nothing is drawn")
	card.free()


static func _keys(props: TopProps) -> Array:
	return props.rows().map(func(r: Dictionary) -> String: return String(r["key"]))


static func _verbs(row: Dictionary) -> Array:
	return (row["verbs"] as Array).map(func(v: Dictionary) -> String: return String(v["key"]))
