extends "res://tests/unit_case.gd"

## screen_browsing_unit - the browsing engine ([ScreenBrowsing]) replays a hand's steps into one screen, on a small fixture of
## three pages. It holds:
##
## - typing into the bar: nothing before the field is taken (the control), then each key as it is struck and shown under the
##   finger, Enter before it is entered, the keyboard up for it and down after; the bar says the address loading, the load line
##   runs, the page comes up in its tab;
## - a link tapped where it stands on the page as it is scrolled, the link shaded under the finger; Back on its arrow, how many
##   pages are behind the one up deciding whether Back can be pressed (the control: the first page, none);
## - a new tab: blank, its bar taken and the keyboard up, the tab saying so;
## - a search typed into the page's own box keeps its words while its results load, and they are gone once the results are up;
## - a reply typed into a message box and sent stands with the page, and goes with it when another page comes up;
## - it wakes to its home screen and opens the browser from its icon, or wakes on a blank tab - a setting;
## - a screen laid down stays lit, dims, then locks dark;
## - a page's scroll: a drag eased, a fling fast at once, an even glide, a jump.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=screen_browsing_unit`)

const CHAPTER := "<!-- url: one.test -->\n\n# One\n\nThe first page reads on to [the second](two.test) and stops.\n\n" \
	+ "<!-- url: two.test -->\n\n# Two\n\nThe second page.\n\n<!-- search: three words -->\n\nThe results.\n"

var fails := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: ", what)


func _init() -> void:
	var sb := ScreenBrowsing.new()
	sb.begin(WebScript.parse(CHAPTER))
	_typing(sb)
	_links(sb)
	_tabs(sb)
	_box(sb)
	_reply(sb)
	_waking(sb)
	_locking()
	_moves()
	print("screen_browsing_unit: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)


func _none(_p: int, _t: float) -> float:
	return 0.0


## The steps of an address typed into the bar of a blank tab, then the page it names up.
func _typed_steps() -> Array:
	return [{"t0": 0.0, "on": Vector2(0.0, 0.1)},
		{"t0": 0.5, "pace": 1.0, "field": "bar", "text": "one", "edit": 0.8, "keys": PackedFloat32Array([1.0, 1.2, 1.4]),
			"go": 2.0, "load": Vector2(2.1, 3.0), "show": 2.5, "page": 0, "tab": 0, "behind": 0}]


func _typing(sb: ScreenBrowsing) -> void:
	sb.home = false
	var steps := _typed_steps()
	var before := sb.state_at(steps, 0.6, 0, _none)
	var mid := sb.state_at(steps, 1.25, 0, _none)
	var enter := sb.state_at(steps, 1.9, 0, _none)
	var loading := sb.state_at(steps, 2.2, 0, _none)
	var up := sb.state_at(steps, 2.6, 0, _none)
	var down := sb.state_at(steps, 2.0 + ScreenBrowsing.KEYBOARD + 0.01, 0, _none)
	_check(String(before["typed"]).is_empty() and String(before["field"]).is_empty() and float(before["kb"]) == 0.0,
		"nothing is typed before the field is taken (the control)")
	_check(String(mid["typed"]) == "on" and bool(mid["editing"]) and String(mid["field"]) == "bar" and String(mid["key"]) == "n"
		and float(mid["kb"]) > 0.9, "each key typed as it is struck, shown under the finger, the keyboard up: %s" % str(mid))
	_check(String(enter["key"]) == "\n" and String(enter["typed"]) == "one", "Enter shown before the address is entered")
	_check(not bool(loading["editing"]) and String(loading["url"]) == "one.test" and float(loading["load"]) > 0.0
		and int(loading["page"]) == -2, "entered: the bar says the address loading, the load line runs: %s" % str(loading))
	_check(int(up["page"]) == 0 and up["tabs"] == [0] and float(down["kb"]) == 0.0,
		"the page comes up in its tab and the keyboard goes down")


func _links(sb: ScreenBrowsing) -> void:
	sb.home = false
	var lp := sb.page(0)
	var word := -1
	for wi in lp.word_rect.keys():
		if String((sb.doc["words"][int(wi)] as Dictionary)["link"]) == "two.test":
			word = int(wi) if word < 0 else mini(word, int(wi))
	var steps := _typed_steps()
	steps.append({"t0": 4.0, "pace": 1.0, "taps": [{"t": 4.5, "at": "link", "from": 0, "word": word}], "load": Vector2(4.6, 5.4),
		"show": 5.0, "page": 1, "tab": 0, "behind": 1})
	steps.append({"t0": 7.0, "pace": 1.0, "taps": [{"t": 7.3, "at": "back"}], "show": 7.6, "page": 0, "tab": 0, "behind": 0})
	var scrolled := func(_p: int, _t: float) -> float: return 40.0
	var tapped := sb.state_at(steps, 4.55, 0, scrolled)
	var r: Rect2 = lp.word_rect[word]
	_check(word >= 0 and tapped.get("touch") == r.get_center() + Vector2(0.0, ScreenBrowsing.TOP - 40.0)
		and int(tapped.get("press_word", -1)) == word, "a link is tapped where it stands as the page is scrolled, shaded: %s"
		% str(tapped.get("touch")))
	var on_two := sb.state_at(steps, 6.0, 0, _none)
	var back_tap := sb.state_at(steps, 7.35, 0, _none)
	var back := sb.state_at(steps, 8.0, 0, _none)
	_check(int(on_two["page"]) == 1 and bool(on_two["can_back"]) and back_tap.get("touch") == BrowserChrome.back_at()
		and int(back["page"]) == 0 and not bool(back["can_back"]),
		"back on its arrow to the page before, nothing behind it then (the control: from the second page, Back can be pressed)")
	_check(not sb.state_at(steps, 6.0, 0, _none).has("touch"), "no finger once a tap is done")


func _tabs(sb: ScreenBrowsing) -> void:
	sb.home = false
	var steps := _typed_steps()
	steps.append({"t0": 4.0, "pace": 1.0, "taps": [{"t": 4.3, "at": "plus"}], "adds": 4.6, "adds_page": -1})
	var st := sb.state_at(steps, 4.6 + ScreenBrowsing.KEYBOARD, 0, _none)
	_check(st["tabs"] == [0, -1] and int(st["tab"]) == 1 and int(st["page"]) == -1 and String(st["field"]) == "bar"
		and bool(st["editing"]) and float(st["kb"]) == 1.0 and sb.titles(st) == [sb.page(0).title, "New Tab"],
		"a new tab: blank beside the first, its bar taken, the keyboard up: %s" % str(sb.titles(st)))


func _box(sb: ScreenBrowsing) -> void:
	sb.home = false
	var steps := _typed_steps()
	steps.append({"t0": 4.0, "pace": 1.0, "taps": [{"t": 4.2, "at": "search", "from": 0}], "field": "search",
		"text": "three", "edit": 4.4, "keys": PackedFloat32Array([4.5, 4.6, 4.7, 4.8, 4.9]), "go": 5.2,
		"load": Vector2(5.3, 6.0), "show": 5.8, "page": 2, "tab": 0, "behind": 1})
	var loading := sb.state_at(steps, 5.5, 0, _none)
	var up := sb.state_at(steps, 6.1, 0, _none)
	_check(String(loading["field"]) == "search" and String(loading["typed"]) == "three" and not bool(loading["editing"]),
		"a page's box keeps what was searched for while the results load")
	_check(String(up["field"]).is_empty() and int(up["page"]) == 2 and String(up["url"]) == "three words",
		"the results come up under what was searched for, the box empty: %s" % String(up["url"]))


func _reply(sb: ScreenBrowsing) -> void:
	sb.home = false
	var steps := _typed_steps()
	steps.append({"t0": 4.0, "pace": 1.0, "field": "reply", "text": "hi", "edit": 4.2, "keys": PackedFloat32Array([4.3, 4.4]),
		"go": 4.8})
	steps.append({"t0": 6.0, "pace": 1.0, "field": "bar", "text": "x", "edit": 6.0, "keys": PackedFloat32Array([6.1]), "go": 6.3,
		"load": Vector2(6.4, 7.0), "show": 6.8, "page": 1, "tab": 0, "behind": 1})
	var typing := sb.state_at(steps, 4.35, 0, _none)
	var sent := sb.state_at(steps, 5.0, 0, _none)
	var next := sb.state_at(steps, 7.0, 0, _none)
	_check(String(typing["field"]) == "reply" and String(typing["typed"]) == "h" and bool(typing["posting"]),
		"a reply typed into its message box")
	_check(String(sent["field"]).is_empty() and (sent["sent"] as Array).size() == 1 and bool(sent["posting"])
		and (next["sent"] as Array).is_empty() and not bool(next["posting"]),
		"sent, it stands with its page, and goes with it (the control: the next page has none)")


func _waking(sb: ScreenBrowsing) -> void:
	sb.home = true
	var steps: Array = [{"t0": 0.0, "on": Vector2(0.0, 0.5)},
		{"t0": 1.0, "pace": 1.0, "taps": [{"t": 1.3, "at": "icon"}], "opens": Vector2(1.5, 2.0), "load": Vector2(2.0, 2.8),
			"show": 2.5, "page": -1, "tab": 0, "behind": 0}]
	var home := sb.state_at(steps, 1.0, 0, _none)
	var opening := sb.state_at(steps, 1.75, 0, _none)
	var open := sb.state_at(steps, 3.0, 0, _none)
	_check(String(home["app"]) == "home" and int(home["page"]) == -3 and float(home["on"]) == 1.0
		and home.get("touch") == null, "it wakes to its home screen")
	_check(String(opening["app"]) == "browser" and float(opening["open"]) > 0.0 and float(opening["open"]) < 1.0
		and int(open["page"]) == -1, "the browser opens out of its icon onto a blank tab")
	sb.home = false
	var plain := sb.state_at([{"t0": 0.0, "on": Vector2(0.0, 0.5)}], 1.0, 0, _none)
	_check(String(plain["app"]) == "browser" and int(plain["page"]) == -1 and plain["tabs"] == [-1],
		"a screen set to wake on the browser wakes on a blank tab (the control of the home screen)")


func _locking() -> void:
	var lit := ScreenBrowsing.locking(0.5)
	var dim := ScreenBrowsing.locking(ScreenBrowsing.LOCK - 1.0)
	var dark := ScreenBrowsing.locking(ScreenBrowsing.LOCK + ScreenBrowsing.OFF + 0.1)
	_check(lit == 1.0 and dim > 0.0 and dim < 0.5 and dark == 0.0, "laid down: lit, dimmed, then dark (%.2f %.2f %.2f)"
		% [lit, dim, dark])


func _moves() -> void:
	var moves: Array = []
	ScreenBrowsing.jump(moves, -INF, 100.0)
	ScreenBrowsing.move(moves, 1.0, 300.0, 2.0)
	var fling: Array = []
	ScreenBrowsing.move(fling, 0.0, 200.0, 1.0, "fling")
	var even: Array = []
	ScreenBrowsing.move(even, 0.0, 200.0, 1.0, "even")
	_check(ScreenBrowsing.scroll_at(moves, 0.5) == 100.0 and is_equal_approx(ScreenBrowsing.scroll_at(moves, 2.0), 200.0)
		and ScreenBrowsing.scroll_at(moves, 1.2) < 110.0 and ScreenBrowsing.scroll_at(moves, 9.0) == 300.0,
		"a drag eased from where the page was, in and out")
	_check(ScreenBrowsing.scroll_at(fling, 0.25) > 120.0 and is_equal_approx(ScreenBrowsing.scroll_at(even, 0.25), 50.0),
		"a fling fast at once, an even glide at one speed (%.0f, %.0f)" % [ScreenBrowsing.scroll_at(fling, 0.25),
		ScreenBrowsing.scroll_at(even, 0.25)])
