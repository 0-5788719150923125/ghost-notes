extends "res://tests/probe_case.gd"

## accessibility_check - the interface turned to the person at it ([Accessibility]), on the app's own shell with a side panel.
##
##   tests/run_boot_probe.sh tests/platform/accessibility_check.gd 90
##
## - For the right hand (THE CONTROL) the cards stand at the left, the row and what it opens at the right.
## - For the left hand each stands where its mirror image was, to a pixel (a closed panel's height is not settled, so it is its
##   sides that are asked), and the show is fitted beside the cards; nothing is added to them or taken away (counted against the
##   parts turned back). Turned back, all stands where
##   it did.
## - The panel, made wider, stays against its edge; its words and those of the Agents panel lie from the outer edge either way
##   (the writer's entry there opened, so it stands: one with no job to show is not shown).
## - Read right to left, words start at the right on both sides and nothing else moves; read left to right again, every
##   label is as it was.

const App := preload("res://tests/app_reach.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_window().size = Vector2i(1600, 900)
	var main := App.made()
	add_child(main)
	for _i in 20:
		await get_tree().process_frame
	var ch: Chrome = main._chrome
	var panel := SidePanel.new()
	add_child(panel)
	panel.pin_title_row(self)
	var words := Controls.words("Words on a card.")
	panel.add_card("one", "One", &"paper").add_child(words)
	await App.probed(main)
	(ch.assistant as Assistant)._set_expanded(true)
	(ch.assistant as Assistant)._work.card("writer").open = true
	await _shown(panel, words, _name(ch))
	var wide := get_viewport().get_visible_rect().size.x
	var parts := {"the cards": panel, "the row": ch.row, "the Agents": (ch.assistant as Assistant)._panel,
		"the Setup": ch.environment, "the Graphics": ch.graphics}
	var right := _where(parts)
	var show := main._frame_rect() as Rect2
	_ok((right["the cards"] as Rect2).position.x < 40.0 and (right["the row"] as Rect2).end.x > wide - 40.0,
		"for the right hand the cards are at the left and the row at the right")
	_ok(_outer(words, false) and _outer(_name(ch), true), "words lie from the outer edges (%s; %s)"
		% [_lies(words), _lies(_name(ch))])

	Settings.write(Accessibility.SECTION, Accessibility.HAND, "left")
	await _shown(panel, words, _name(ch))
	var left := _where(parts)
	for k: String in parts:
		var want := Accessibility.turned(right[k], wide)
		_ok(_near(left[k], want), "%s in the mirror (%s)" % [k, left[k]])
	_ok(_near(main._frame_rect(), Accessibility.turned(show, wide)), "the show beside the cards (%s)" % main._frame_rect())
	# (the Agents panel is not counted: its opened entry loads its past jobs on a clock of its own)
	var counted := parts.keys().filter(func(k: String) -> bool: return k != "the Agents")
	var after := await _still(counted.map(func(k: String) -> Node: return parts[k]))
	var each := counted.map(func(k: String) -> String: return "%s %d" % [k, _nodes_in(parts[k])])
	_ok(_outer(words, true) and _outer(_name(ch), false), "words lie from the outer edges there too (%s; %s)"
		% [_lies(words), _lies(_name(ch))])
	panel.custom_minimum_size.x += 90.0
	panel._fit()
	await _settle()
	var grown := panel.get_global_rect()
	_ok(absf(grown.end.x - (left["the cards"] as Rect2).end.x) < 1.0 and grown.size.x > (left["the cards"] as Rect2).size.x
		+ 80.0,
		"a wider panel stays against its edge (%s)" % grown)
	panel.custom_minimum_size.x -= 90.0
	panel._fit()
	await _settle()

	Settings.write(Accessibility.SECTION, Accessibility.HAND, "right")
	await _settle()
	var back := _where(parts)
	for k: String in parts:
		_ok(_near(back[k], right[k]), "%s back where it stood (%s)" % [k, back[k]])
	# (counted mirrored and turned back, each once all that loads on its own clock - an opened entry's past jobs - is in)
	var count := await _still(counted.map(func(k: String) -> Node: return parts[k]))
	_ok(absi(after - count) <= 2, "nothing added or taken away (%d mirrored, %d turned back: %s, then %s)" % [after, count,
		", ".join(each), ", ".join(counted.map(func(k: String) -> String: return "%s %d" % [k, _nodes_in(parts[k])]))])

	Settings.write(Accessibility.SECTION, Accessibility.READING, "left")
	await _settle()
	var read := _where(parts)
	for k: String in parts:
		_ok(_near(read[k], right[k]), "%s not moved by the reading" % k)
	var late := Controls.words("Made after.")
	words.add_sibling(late)
	await _settle()
	_ok(_outer(words, true) and _outer(late, true) and _outer(_name(ch), true), "words start at the right everywhere (%s; %s; %s)"
		% [_lies(words), _lies(late), _lies(_name(ch))])
	Settings.write(Accessibility.SECTION, Accessibility.READING, "right")
	await _settle()
	_ok(_outer(words, false) and _outer(late, false) and words.text_direction == Control.TEXT_DIRECTION_AUTO,
		"and as they were again")
	print("accessibility_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _name(ch: Chrome) -> Label:
	return (ch.assistant as Assistant)._work.card("writer").name_label


## Whether [param l]'s words start at the right of it ([param right]), else at the left.
func _outer(l: Label, right: bool) -> bool:
	var from := INF
	var to := 0.0
	for i in l.text.length():
		var b := l.get_character_bounds(i)
		from = minf(from, b.position.x)
		to = maxf(to, b.end.x)
	return l.size.x - to < 3.0 and from > 3.0 if right else from < 3.0 and l.size.x - to > 3.0


## How [param l] lies, for a line of this test: its words, its width, where its first letter is and whether it shows.
func _lies(l: Label) -> String:
	return "\"%s\" %.0f wide, first letter %s, %s" \
		% [l.text, l.size.x, l.get_character_bounds(0), "seen" if l.is_visible_in_tree() else "hidden"]


func _where(parts: Dictionary) -> Dictionary:
	var out := {}
	for k: String in parts:
		out[k] = (parts[k] as Control).get_global_rect()
	return out


func _near(a: Rect2, b: Rect2) -> bool:
	return absf(a.position.x - b.position.x) < 1.5 and absf(a.end.x - b.end.x) < 1.5


# How many nodes [param parts] hold once that number holds for 60 frames (at most 10 s, measured): the mirrored parts only, so
# what the rest of the app builds as it settles is not counted.
func _still(parts: Array) -> int:
	var held := func() -> int:
		var k := 0
		for p: Node in parts:
			k += _nodes_in(p)
		return k
	var n: int = held.call()
	var same := 0
	var t0 := Time.get_ticks_msec()
	while same < 60 and Time.get_ticks_msec() - t0 < 10000:
		await get_tree().process_frame
		var now: int = held.call()
		same = same + 1 if now == n else 0
		n = now
	return n


static func _nodes_in(n: Node) -> int:
	var k := 1
	for c in n.get_children():
		k += _nodes_in(c)
	return k


## Until the cards have come and opened ([method PanelDeck.settled]) and [param labels] are laid out where they show: the Agents
## panel shows an opened entry at its next look, on a clock of its own. At most 3 s, measured.
func _shown(panel: SidePanel, ...labels: Array) -> void:
	await _settle()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3000 and (not panel._deck.settled() or labels.any(func(l: Label) -> bool:
			return not l.is_visible_in_tree() or l.size.x < 1.0 or l.get_character_bounds(0).size.x <= 0.0)):
		await get_tree().process_frame
	await _settle()


func _settle() -> void:
	for _i in 30:
		await get_tree().process_frame
