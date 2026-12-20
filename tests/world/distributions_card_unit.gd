extends "res://tests/unit_ok_case.gd"

## What a Distributions card says of a place (src/world/distributions_card.gd, [method Distribution.tuned]), and the small agents
## it makes a flock of: a unit of tests/world/world_units_check.gd (`-- --only=distributions_card_unit`)
##
## - a row half shown stands half its copies, each one of those that stood, where it stood; one larger, brighter; one not shown,
##   none (control: a row nothing is said of is as it was).
## - a part given another set takes its colors, and a set no one has leaves it as made.
## - the note's palette and its own sets stand over the episode's; a set's color taken or added keeps its shares in step.
## - the author's sets are told to the agent and may be named by it (control: without them the same file is refused).
## - an episode begun from another is not begun with how its rows are tuned.

const BOX := AABB(Vector3(-0.02, 0.0, -0.02), Vector3(0.04, 0.04, 0.04))
const FILE := {"colors": {"palette": "limestone_and_thatch"},
	"distributions": [{"key": "houses", "members": [{"thing": "member"}],
	"layout": {"use": "grid", "size": [100, 100], "step": [5, 5]}, "law": [{"name": "glow", "formula": "1"}],
	"colors": {"wall": "walls"}}]}


func _init() -> void:
	_rows()
	_sets()
	_told()
	_carried()
	var flock := SmallAgent.flock([{"name": "A", "seed": 1}, {"name": "B", "seed": 2}], 3)
	var seeds := {}
	for a: Dictionary in flock:
		seeds[a["seed"]] = true
	_ok(flock.size() == 6 and seeds.size() == 6 and SmallAgent.flock([{"seed": 1}], 1) == [{"seed": 1}],
		"a flock of each, every one its own")
	print("distributions_card_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _placed(how: Dictionary, own := {}) -> Distribution.Placed:
	var rows := Distribution.tuned(Distribution.rows_of(FILE), how)
	return Distribution.work(rows, {Distribution.variant_key("member", 0, "houses"): BOX}, 7, null, 0, [],
		ColorSets.of(FILE["colors"], own))[0]


static func _copies(p: Distribution.Placed) -> InstancedProps.Copies:
	return p.copies.values()[0]


func _rows() -> void:
	var all := _placed({})
	var half := _placed({"houses": {"many": 0.5, "size": 2.0, "glow": 3.0}})
	var stood := {}
	for p in all.at:
		stood[p] = true
	var strange := 0
	for p in half.at:
		strange += 0 if stood.has(p) else 1
	_ok(all.count() > 200 and absf(float(half.count()) / all.count() - 0.5) < 0.1 and strange == 0,
		"half of them, where they stood (%d of %d, %d moved)" % [half.count(), all.count(), strange])
	_ok(is_equal_approx(half.size[0].x, all.size[0].x * 2.0) and is_equal_approx(half.glow[0], 3.0),
		"twice as large, three times as bright")
	_ok(_placed({"houses": {"shown": false}}).count() == 0 and _placed({"trees": {"shown": false}}).count() == all.count(),
		"one not shown is gone; what is said of another row says nothing of it")


func _sets() -> void:
	var blue := {"blues": {"colors": ["#0000ff"], "vary": 0.0}}
	var was := _copies(_placed({})).parts
	var now := _copies(_placed({"houses": {"colors": {"wall": "blues"}}}, blue)).parts
	_ok(was.has("wall") and (now["wall"] as Array).all(func(c: Color) -> bool: return c.is_equal_approx(Color.BLUE))
		if was.has("wall") and now["wall"] is Array else Color(now["wall"][0]).is_equal_approx(Color.BLUE),
			"a wall given another set takes it")
	_ok(not _copies(_placed({"houses": {"colors": {"wall": "no such"}}})).parts.has("wall"), "a set no one has leaves it as made")
	var block := {"palette": "brick_and_soot", "sets": {"walls": {"colors": ["#123456"]}}}
	var over := DistributionsCard.sets_in(FILE, DistributionsCard.sets_of(block))
	_ok(over["walls"]["colors"] == ["#123456"] and over.has("iron") and over.has("thatch"),
		"the note's own, over its palette, over the episode's")
	var s := {"colors": ["#111111", "#222222", "#333333"], "shares": [4, 1, 1]}
	_ok(DistributionsCard.without_color(s, 0) == {"colors": ["#222222", "#333333"], "shares": [1, 1]}
		and DistributionsCard.with_color(s, "#444444")["shares"] == [4, 1, 1, 2.0], "its shares in step with its colors")


func _told() -> void:
	var card := {"sets": {"heather": {"colors": ["#8a6f9c"], "blurb": "the moor"}}}
	_ok(DistributedPart.language(card).contains("`heather`: #8a6f9c - the moor")
		and not DistributedPart.language().contains("AUTHOR'S OWN"),
		"the author's sets are told; with none, nothing is said of them")
	var file := FILE.duplicate(true)
	file["distributions"][0]["colors"] = {"wall": "heather"}
	file["world"] = {"scale": 100}
	for r: Dictionary in file["distributions"]:
		r["law"] = r.get("law", []) + [{"name": "h", "formula": "6"}]
	var adds := [{"thing": "member", "words": "a house"}]
	_ok(not DistributedPart.distributions_kept(JSON.stringify(file), adds, card).has("error"), "...and may be named")
	_ok(DistributedPart.distributions_kept(JSON.stringify(file), adds).has("error"), "control: a set no one has is refused")


func _carried() -> void:
	var own := EpisodeOwn.carry({"rows": {"distributions.rows": {"houses": {"many": 0.5}}, "set.makes": {"member": {}}}},
		"before")
	_ok(not (own["rows"] as Dictionary).has("distributions.rows") and (own["rows"] as Dictionary).has("set.makes"),
		"a new episode starts with its rows as they are laid")
