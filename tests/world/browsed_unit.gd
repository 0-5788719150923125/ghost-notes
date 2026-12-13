extends "res://tests/unit_ok_case.gd"

## browsed_unit - a screen browsed by a hand while a voice talks about it ([Browsed]), on a library's catalog: a slow hand, its
## pages brought half way down, keys heard and nothing else. It holds:
##
## - its row reads, and what the voice waits for each way to a page is when the hand has it up and looked at (control: the
##   tablet's is its own, quicker);
## - what is said off a page brings it there and is lit, what is not on it moves nothing, and a page marked for a place goes to
##   that alone; not past what has been heard (control: all of it heard, it goes on);
## - with nothing said it goes down the page no faster than its glide, and stays where it is when left soon;
## - what the finger goes to is brought into view, over the keyboard where it is typed into;
## - a message is keyed as it is said, none before its word.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=browsed_unit`)

const CATALOG := {"label": "Catalog", "blurb": "A library's, on a stand by the stairs.", "key": 0.5, "go": 2.0, "tap": 3.0,
	"look": 4.0,
	"keep": 0.5, "glide": 10.0, "heard": {"key": {"what": "key"}}}
const CHAPTER := "<!-- url: one.test -->\n\n# One\n\nThe keeper wrote that the lamp went out twice before the storm came in.\n\n" \
	+ "A second note says the boats were counted at dawn and one was missing.\n\nSee [the ledger](two.test).\n"


func _init() -> void:
	_ok(Schema.problems(CATALOG, Browsed.SCHEMA, "row").is_empty(), "the catalog's row reads (%s)"
		% [Schema.problems(CATALOG, Browsed.SCHEMA, "row")])
	var c := Browsed.new(CATALOG)
	var tablet := Browsed.of("tablet")
	var by_tap := c.moments(Browsed.How.TAP, "", false, 10.0, 2.0)
	var by_bar := c.moments(Browsed.How.TYPE, "abcd", true, 10.0, 1.0)
	_ok(is_equal_approx(by_tap.shown, 12.5) and is_equal_approx(c.rest(Browsed.How.TAP, "", false), 9.0)
		and by_bar.keys.size() == 4 and is_equal_approx(by_bar.keys[3] - by_bar.keys[2], 0.5) and by_bar.tap == INF
		and is_equal_approx(c.rest(Browsed.How.TYPE, "abcd", true), 8.0)
		and tablet.rest(Browsed.How.TYPE, "abcd", true) < 4.0,
		"each way to a page takes its own hand's time (up at %.2f; control, the tablet's address: %.2f s)"
		% [by_tap.shown, tablet.rest(Browsed.How.TYPE, "abcd", true)])
	_follow(c)
	_scroll(c)
	var starts := PackedFloat32Array([5.0, 6.0, INF])
	var keys := c.said_keys("we go on", [{"c0": 0, "c1": 2}, {"c0": 3, "c1": 5}, {"c0": 6, "c1": 8}], 4.0, starts,
		PackedFloat32Array([5.5, 6.5, INF]))
	_ok(keys[0] >= 5.0 and keys[1] > keys[0] and keys[1] < 5.5 and keys[3] >= 6.0 and keys[6] == INF,
		"a message is keyed as it is said, a word not heard yet not at all (%s)" % [keys])
	print("browsed_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _follow(c: Browsed) -> void:
	var sb := ScreenBrowsing.new()
	var doc := WebScript.parse(CHAPTER)
	sb.begin(doc)
	var on := Browsed.Page.of(sb.page(0), doc, 0)
	_ok(on.page != null and on.words.size() > 20 and on.link_word("two.test") >= 0 and on.link_word("three.test") == -1
		and Browsed.Page.of(null, doc, 7).words.is_empty(), "a page's words and links (%d words)" % on.words.size())
	var said := Browsed.Said.new()
	said.words = PackedStringArray("look here a second note says the boats were counted at dawn and one was missing".split(" "))
	said.end = said.words.size()
	for k in said.words.size():
		said.starts.append(float(k))
	var all := c.follow(on, said, 100.0, 9999.0)
	_ok(all.whole and not all.marks.is_empty() and not all.lit.is_empty() and float((all.marks[0] as Array)[0]) >= 2.0,
		"what is read off it brings it there and is lit (%s)" % [all.marks])
	var part := Browsed.Said.new()
	part.words = said.words
	part.end = said.end
	part.starts = said.starts.slice(0, 2)
	var early := c.follow(on, part, 100.0, 9999.0)
	_ok(not early.whole and early.marks.is_empty() and early.lit.is_empty(),
		"nothing before it is heard (control: heard, it goes)")
	said.places = [{"words": PackedStringArray(["at", "dawn"]), "before": on.own.size()}]
	var marked := c.follow(on, said, 100.0, 9999.0)
	_ok(marked.lit.is_empty() and marked.marks.size() == 1 and float((marked.marks[0] as Array)[0]) == 10.0,
		"a page marked for a place goes to that alone, as its words begin (%s)" % [marked.marks])


func _scroll(c: Browsed) -> void:
	var at := func(t: float, end: float) -> float:
		return ScreenBrowsing.scroll_at(c.scrolled(t, 20.0, 500.0, 10.0, end, false, []), t)
	_ok(is_equal_approx(at.call(9.0, 30.0), 20.0) and at.call(30.0, 30.0) <= 20.0 + 10.0 * 20.0 + 0.01 and at.call(30.0, 30.0)
		> 100.0
		and is_equal_approx(at.call(11.0, 11.5), 20.0),
		"with nothing said it goes no faster than its glide, and stays where it is when left soon (%.0f px)"
			% at.call(30.0, 30.0))
	var low := Rect2(0.0, 250.0, 100.0, 20.0)
	var box := Rect2(0.0, 80.0, 100.0, 10.0)
	_ok(c.reached(low, 0.0, 100.0, 500.0, false) == 250.0 - 100.0 * c.tap_keep and c.reached(box, 0.0, 100.0, 500.0, false) == 0.0
		and c.reached(box, 0.0, 100.0, 500.0, true) > 0.0,
		"what the finger goes to is brought into view, and over the keyboard (control: in view, with none, it stays)")
