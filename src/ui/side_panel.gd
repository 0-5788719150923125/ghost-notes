extends PanelContainer
class_name SidePanel

## SidePanel - a mode's control panel, bound to the window rather than to its contents.
##
## It takes the smaller of what its contents want and what the window has room for, and scrolls the
## difference. A panel that fits is unchanged (it does not stretch to fill the window). Two signals keep
## it true: the window resizing, and the content changing height (a tab added, a status line wrapping).
##
## Add rows to [member body], never to the panel: the panel's own child is the scroll view.
##
## A header is pinned over the scrolling body ([method pin_header]): the panel's title row - "?" and
## "‹" - stays in view however far the body is scrolled, and goes with the panel when it is hidden.
## A note's panel names no mode there ([method pin_title_row]).
##
## Its cards are a deck ([PanelDeck]): one scroll, and the title bars of the cards
## out of view lie in piles at the scroll's top and bottom, so every card is one click away.
##
## A footer can be pinned under the scrolling body ([method add_footer_card]): a card that stays in view
## however far the body is scrolled, taken off the room the body has (Masking's marker list).
##
## Open, it takes its width from the show ([method Shell.claim_stage_side]): the frame is fitted to its
## right, never under it, and has the whole window back once the panel is hidden ("‹", F2).
##
## ITS WIDTH IS ITS OWN, never what stands on it asks for ([method _hold_width]). One thing widens it, and is all that may:
## a Refine opened from one of its cards stands beside the cards, inside the panel ([method dock], [RefineDock]): the panel widens
## by it and stands the window's height, the show fitted beside it; folded, the panel narrows back.

## Distance from the window's edge, and the gap left at the bottom. The panel is placed here, so "how
## much room is there" has one answer.
const MARGIN := 16.0
## Never collapse below this, however small the window gets.
const MIN_HEIGHT := 140.0
## Clear space kept to the right of the content, beside the scrollbar rather than under it: a
## [ScrollContainer] lays its child out at full width and draws the bar on top, over the value
## readouts. Held whether the bar shows or not, so rows do not move sideways when the bar appears.
const GUTTER := 4.0

## The container to fill. Everything a panel shows goes in here.
var body: VBoxContainer
## The chips for this panel's cards, under its heading ([CardRow]); null until
## [method add_card_row] is called.
var card_row: CardRow
## The meter of everything heard, over a note's panel ([method add_component_row]); null on a panel without one.
var meter: LevelMeter
## The "+" before the chips ([method add_component_row]); null on a panel without one.
var plus: MenuButton
## The panel's own name in its cards' keys ("<prefix>.<card>", see [Card]).
var card_prefix := ""
## The panel's own name in the log ([method _hold_width]) - never shown.
var title := ""
## How a component comes off the note: `(component: String) -> void`, set by a panel that shows a note
## before its cards are added - a card added with a component then carries an x that asks and calls
## it ([method add_card]). Unset, cards have none.
var detach := Callable()
## Attaches a component to the note, as "+" does: `(component: String) -> void` ([method add_component_row]).
var attach := Callable()
## Why a component cannot be detached this moment: `(component: String) -> String`, "" when it can. Asked as it is set, as a ×
## is added, as the pointer comes over a ×, and whenever the panel's owner says what it answers changed ([method follow_detach]).
var detach_blocker := Callable():
	set(by):
		detach_blocker = by
		follow_detach()
var _detach_buttons: Array = []     # [Button, component, tooltip]
## The way back: a small "›" in the corner the panel occupied, shown while the panel is hidden
## ([method pin_title_row]). A sibling, not a child, which would be hidden with the panel.
var _restore: HBoxContainer
var _hide: Button                   # "‹", on the title row
var _open: Button                   # "›", in the corner

var _col: VBoxContainer
var _scroll: ScrollContainer
var _pad: MarginContainer
var _footer: VBoxContainer
var _head: VBoxContainer
var _head_pad: MarginContainer      # the header's own margin, matched to the body's (see _apply)
var _foot_pad: MarginContainer      # the footer's own margin, matched to the body's (see _apply)
var _deck: PanelDeck                # the title bars of the body's cards
## Controls already named for making the panel too wide (see [method _hold_width]).
var _warned := {}
var _claimed: WeakRef = null        # the shell it claimed the show's room from, while it holds a claim
var _row: HBoxContainer             # the cards' column, and beside it...
var _dock: VBoxContainer            # ...a Refine opened from one of them ([method dock]), hidden while none is
var _width := 380.0                 # its own width, without a Refine
var _dock_x: Control                # the Refine's own ×, over it ([method _dock_bar])


func _init(width := 380.0) -> void:
	position = Vector2(MARGIN, MARGIN)
	Accessibility.place(self, null, false)
	_width = width
	custom_minimum_size = Vector2(width, 0)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 10)
	add_child(_row)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 6)
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.add_child(_col)
	_dock = VBoxContainer.new()
	_dock.visible = false
	_row.add_child(_dock)
	_dock.add_child(_dock_bar())
	_scroll = ScrollContainer.new()
	# Horizontal scrolling off: with it on, the scroll view's minimum width collapses and the panel
	# narrows to nothing rather than staying as wide as its widest row.
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Tabbing to a control below the fold scrolls to it.
	_scroll.follow_focus = true
	_head_pad = MarginContainer.new()
	_head_pad.visible = false
	_col.add_child(_held(_head_pad))
	_head = VBoxContainer.new()
	_head.add_theme_constant_override("separation", 6)
	_head_pad.add_child(_head)
	_col.add_child(_scroll)
	# The content sits inside a margin so the scrollbar has somewhere of its own to be.
	_pad = MarginContainer.new()
	_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_held(_pad))
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pad.add_child(body)
	_foot_pad = MarginContainer.new()
	_foot_pad.visible = false
	_col.add_child(_held(_foot_pad))
	_footer = VBoxContainer.new()
	_footer.add_theme_constant_override("separation", 6)
	_foot_pad.add_child(_footer)
	_deck = PanelDeck.new(_scroll, body, room)
	add_child(_deck)
	add_child(Comings.new(_col, _deck.is_coming))


# [param rows] in a box that asks for no width ([HeldWidth]), hidden with them until they hold something ([method _open_held]).
static func _held(rows: MarginContainer) -> Held:
	var held := Held.new()
	held.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	held.add_child(rows)
	held.visible = rows.visible
	return held


static func _open_held(rows: MarginContainer) -> void:
	rows.visible = true
	(rows.get_parent() as Control).visible = true


## What other furniture keeps clear of: the scrub bar starts to the right of an open panel.
const GROUP := Shell.PANELS

const CardScript := preload("res://src/ui/card.gd")
const CardRowScript := preload("res://src/ui/card_row.gd")
const Held := preload("res://src/ui/held_width.gd")


## The chip row, added to [member body] where the panel is in its build - under the heading.
func add_card_row() -> CardRow:
	card_row = CardRowScript.new()
	body.add_child(card_row)
	return card_row


## The component row: "+", then the chips ([CardRow]), under the heading. "+" offers what a note with
## [param attached] - `() -> Array`, asked as the menu opens - can take next
## ([method Components.attach_menu]: the impossible left out; the not-ready, the unmet and what there is
## no room for grayed with the reason), and hands the key of the one picked to [param to_attach].
func add_component_row(attached: Callable, to_attach: Callable) -> CardRow:
	attach = to_attach
	# what is heard, metered over everything on a note's panel, pinned where it never scrolls away ([LevelMeter])
	if meter == null:
		meter = LevelMeter.new()
		pin_header(meter)
	var row := Controls.row(6)
	body.add_child(row)
	plus = MenuButton.new()
	plus.text = "+"
	plus.flat = false
	plus.tooltip_text = ("Attach what this note should have next - each one grayed, with the reason, "
		+ "when it cannot be had yet.")
	plus.about_to_popup.connect(func() -> void:
		var pop := plus.get_popup()
		Components.attach_menu(pop, attached.call())
		if pop.item_count == 0:
			pop.add_item("Nothing else can be attached here")
			pop.set_item_metadata(0, "")
			pop.set_item_disabled(0, true))
	plus.get_popup().id_pressed.connect(func(id: int) -> void:
		var pop := plus.get_popup()
		var i := pop.get_item_index(id)
		if i >= 0 and not pop.is_item_disabled(i):
			attach.call(String(pop.get_item_metadata(i))))
	# drawn as a chip, the row's own shape (see CardRow._paint), in no family's color
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.add_theme_font_size_override("font_size", 13)
	var chip := Controls.box(Color(1, 1, 1, 0.08), 9, Color(1, 1, 1, 0.4), 1)
	chip.content_margin_left = 9
	chip.content_margin_right = 9
	chip.content_margin_top = 0
	chip.content_margin_bottom = 1
	for st: Variant in ["normal", "hover", "pressed", "focus"]:
		plus.add_theme_stylebox_override(st, chip)
	row.add_child(plus)
	card_row = CardRowScript.new()
	card_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(card_row)
	return card_row


## A new card at the end of [member body], with a chip in [member card_row]; returns the card's body,
## where its rows go. [param key] names it on the panel. A component's card ([param component], its key
## in [constant Components.REGISTRY]) can be taken off the note from its title bar ([member detach]).
## [param about] is the title bar's and the chip's tooltip; when empty, a component's card says its
## row's blurb ([method Components.card_blurb]).
func add_card(key: String, card_title: String, family: StringName, component := "", about := "") -> VBoxContainer:
	var card: Card = CardScript.new(("%s.%s" % [card_prefix, key]) if not card_prefix.is_empty() else "",
		card_title, family)
	card.blurb = about if not about.is_empty() else Components.card_blurb(key, component)
	body.add_child(card)
	_deck.adopt(card)
	if card_row != null:
		card_row.track(card)
	if not component.is_empty() and detach.is_valid():
		card.add_title_bar_control(detach_button(component,
			Components.title_of(component) if Components.REGISTRY.has(component) else card_title))
	return card.body


## The × that takes [param component], called [param label], off the note, for its card's title bar ([method ask_detach]).
## Grayed, with the reason, while it cannot ([member detach_blocker]: a component another one
## brings stays with it).
func detach_button(component: String, label: String) -> Button:
	var x := Controls.button("×")
	x.flat = true
	x.add_theme_font_size_override("font_size", 14)
	# No taller than the title beside it, or in a pile the next bar cuts through its words.
	var snug := StyleBoxEmpty.new()
	snug.content_margin_left = 4
	snug.content_margin_right = 4
	for st: Variant in ["normal", "hover", "pressed", "disabled", "focus"]:
		x.add_theme_stylebox_override(st, snug)
	var tip := "Detach %s from this note. Its settings here are removed with it." % label
	x.tooltip_text = tip
	x.pressed.connect(func() -> void:
		if x.disabled:
			return
		ask_detach(component, label))
	_detach_buttons.append([x, component, tip])
	x.mouse_entered.connect(_say_detach.bind(_detach_buttons.back()))
	_say_detach(_detach_buttons.back())
	return x


## [param component], called [param label], taken off the note once the person says so: its settings in the note go with it.
func ask_detach(component: String, label: String) -> void:
	var ask := ConfirmationDialog.new()
	ask.title = "Detach %s?" % label
	ask.dialog_autowrap = true
	ask.dialog_text = ("This takes %s off the note, and removes its settings there. "
		+ "The note's words, and everything else attached, stay as they are.") % label
	ask.ok_button_text = "Detach"
	ask.confirmed.connect(func() -> void:
		ask.queue_free()
		detach.call(component))
	ask.canceled.connect(ask.queue_free)
	add_sibling(ask)
	ask.popup_centered(Vector2i(480, 0))


## A card pinned under the scrolling body, with a chip in [member card_row]; returns the card's body.
## It stays in view however far the body is scrolled. [param about] as [method add_card]'s.
func add_footer_card(key: String, card_title: String, family: StringName, about := "") -> VBoxContainer:
	var card: Card = CardScript.new(("%s.%s" % [card_prefix, key]) if not card_prefix.is_empty() else "",
		card_title, family)
	card.blurb = about if not about.is_empty() else Components.card_blurb(key)
	_footer.add_child(card)
	if not _foot_pad.visible:
		_open_held(_foot_pad)
		_footer.minimum_size_changed.connect(_fit)
	if card_row != null:
		card_row.track(card)
	_fit()
	return card.body


## [param row] pinned over the scrolling body (taken out of wherever it was). Rows pinned later go
## under the first.
func pin_header(row: Control) -> void:
	if row.get_parent() != null:
		row.get_parent().remove_child(row)
	_head.add_child(row)
	if not _head_pad.visible:
		_open_held(_head_pad)
		_head.minimum_size_changed.connect(_fit)
	_fit()


## The title row of a note's panel, pinned ([method pin_header]): "?" and - where [param hides] - "‹"
## at its right. "?" opens the keyboard shortcuts ([KeysWindow], with [param owner]'s own first where it has
## some); "‹" hides the panel and leaves "›" in its corner to bring it back. No name. The way home is the
## chrome's row alone. [param owner] is the panel's mode.
func pin_title_row(owner: Node, hides := true) -> HBoxContainer:
	var row := Controls.row(6)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var keys := Controls.button("?", "Keyboard shortcuts (F1)", func() -> void: KeysWindow.toggle(owner))
	keys.custom_minimum_size = Vector2(28, 28)
	row.add_child(keys)
	if hides:
		_hide = Controls.button("‹", "Hide panel (F2)", func() -> void: visible = false)
		_hide.custom_minimum_size = Vector2(28, 28)
		row.add_child(_hide)
		_say_side()
	pin_header(row)
	return row


## The corner the panel leaves when hidden ([member _restore]), made the first time it is asked for.
func _corner() -> HBoxContainer:
	if _restore == null:
		_restore = HBoxContainer.new()
		_restore.add_theme_constant_override("separation", 4)
		_open = Controls.button("›", "Show the panel again (F2)", func() -> void: visible = true)
		_open.custom_minimum_size = Vector2(28, 28)
		_restore.add_child(_open)
		_say_side()
		Accessibility.place(_restore, null, false)
		# it fades with the rest of the furniture while a show plays alone ([constant Shell.FADES])
		_restore.add_to_group(Shell.FADES)
	return _restore


## Every card standing on the panel, top to bottom, a pinned one last - not one it has hidden (a Pipeline card with
## nothing to list), which has no chip either.
func cards() -> Array:
	return (body.get_children() + _footer.get_children()).filter(func(c: Node) -> bool: return c is Card and (c as Card).visible)


func _ready() -> void:
	add_to_group(GROUP)
	var corner := _corner()
	corner.offset_left = offset_left
	corner.offset_top = offset_top
	corner.visible = not visible
	add_sibling.call_deferred(corner)
	# The content's height, not just the window's - see the note at the top.
	body.minimum_size_changed.connect(_fit)
	_scroll.get_v_scroll_bar().visibility_changed.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	_fit()
	resized.connect(_claim_room)
	_claim_room()
	# The wheel scrolls the panel, never a slider: every slider made here is drag-only.
	_no_wheel(self)
	get_tree().node_added.connect(func(n: Node) -> void:
		if is_ancestor_of(n):
			_no_wheel(n))


## Every × grayed, with the reason, while [member detach_blocker] says its component cannot come off: called by the owner
## whenever what the blocker answers has changed (a component attached while the panel is up).
func follow_detach() -> void:
	for row: Variant in _detach_buttons:
		_say_detach(row)


## One × ([param row]: `[Button, component, tooltip]`) grayed with the reason, or not.
func _say_detach(row: Array) -> void:
	var x: Button = row[0]
	if not is_instance_valid(x):
		return
	var why := String(detach_blocker.call(String(row[1]))) if detach_blocker.is_valid() else ""
	x.disabled = not why.is_empty()
	x.tooltip_text = why if not why.is_empty() else String(row[2])


## A [Slider] takes the mouse wheel by default, so scrolling a long panel would drag every knob under
## the pointer. The wheel event is left unhandled and carries on up to the scroll view. A [SpinBox]
## only takes the wheel while being typed in, so it is left alone.
static func _no_wheel(n: Node) -> void:
	if n is Slider:
		(n as Slider).scrollable = false
	for c in n.get_children():
		_no_wheel(c)


func _notification(what: int) -> void:
	# A panel built outside the tree and reparented later (every test) gets its viewport here.
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if _restore != null and is_instance_valid(_restore):
			_restore.visible = not visible
		if visible:
			_fit()
		_claim_room()
	elif what == NOTIFICATION_EXIT_TREE:
		_let_go_room()
	elif what == NOTIFICATION_LAYOUT_DIRECTION_CHANGED:
		_say_side()
		_fit()
		_claim_room.call_deferred()


## "‹" and "›" as they point from the side the panel stands on.
func _say_side() -> void:
	var left := is_inside_tree() and is_layout_rtl() or layout_direction == Control.LAYOUT_DIRECTION_RTL
	if _hide != null:
		_hide.text = "›" if left else "‹"
	if _open != null:
		_open.text = "‹" if left else "›"


## The show's room claimed as far as its inner edge while it is shown at the cards' side of the window - the frame
## touching it, no gap between - and let go while it is hidden.
func _claim_room() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		_let_go_room()
		return
	var wide := get_viewport().get_visible_rect().size.x
	var r := Accessibility.turned(get_global_rect(), wide)
	if r.position.x >= wide * 0.5:
		_let_go_room()
		return
	var sh := Shell.of(self)
	if sh == null:
		return
	sh.claim_stage_side(_claim_key(), r.end.x)
	_claimed = weakref(sh)


func _let_go_room() -> void:
	var sh: Shell = _claimed.get_ref() if _claimed != null else null
	if sh != null:
		sh.release_stage_side(_claim_key())
	_claimed = null


func _claim_key() -> StringName:
	return StringName("side_panel_%d" % get_instance_id())


## Take the smaller of what the contents want and what the window has room for. Deferred: it is reached
## from `minimum_size_changed`, which fires during the layout pass computing that minimum.
func _fit() -> void:
	if not is_inside_tree():
		return
	_apply.call_deferred()


## The most the scroll view can be: the window, less the panel's place, its header and its footer.
func room() -> float:
	var left: float = get_viewport().get_visible_rect().size.y - position.y - MARGIN
	if _head_pad.visible:
		left -= _head_pad.get_combined_minimum_size().y + float(_col.get_theme_constant("separation"))
	if _foot_pad.visible:
		left -= _foot_pad.get_combined_minimum_size().y + float(_col.get_theme_constant("separation"))
	return left


func _apply() -> void:
	if not is_inside_tree() or _scroll == null or not is_instance_valid(_scroll):
		return
	# The bar's own width, asked of the bar (a theme decides it).
	var bar := _scroll.get_v_scroll_bar()
	var w: int = int(bar.get_combined_minimum_size().x + GUTTER) if bar != null else int(GUTTER)
	# (the bar stands at the inner edge: the right, or the left where the panel is mirrored)
	var side := "margin_left" if is_layout_rtl() else "margin_right"
	for m: MarginContainer in [_pad, _foot_pad, _head_pad]:
		m.remove_theme_constant_override("margin_right" if is_layout_rtl() else "margin_left")
	_pad.add_theme_constant_override(side, w)
	# The pinned cards line up with the body's: while its bar shows, the scroll view gives the body that much less.
	var beside: int = int(bar.size.x) if bar != null and bar.visible else 0
	_foot_pad.add_theme_constant_override(side, w + beside)
	_head_pad.add_theme_constant_override(side, w)
	var want: float = _pad.get_combined_minimum_size().y
	# `want` when it fits, the room when it does not, never below the floor: a short panel stays short.
	_scroll.custom_minimum_size.y = maxf(minf(want, room()), MIN_HEIGHT)
	# ...and a Refine docked beside the cards stands the window's whole height, the panel with it
	_dock.custom_minimum_size.y = get_viewport().get_visible_rect().size.y - position.y - MARGIN if _dock.visible else 0.0
	# Then shrink the panel itself onto that: a Control outside a container keeps the size it was last given.
	# It stays against its own edge of the window, whichever that is: its offsets are from there.
	var tall := get_combined_minimum_size()
	offset_right = offset_left + tall.x
	offset_bottom = offset_top + tall.y
	_hold_width()


## [param panel] (a Refine, [RefineDock]) docked beside the cards and shown: the panel widens by [param width], stands the
## window's height, and the show is fitted beside it.
func dock(panel: Control, width: int) -> void:
	if panel.get_parent() != _dock:
		if panel.get_parent() != null:
			panel.get_parent().remove_child(panel)
		_dock.add_child(panel)
	for c in _dock.get_children():
		(c as Control).visible = c == panel or c == _dock_x
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	if not _dock.visible:
		_width = custom_minimum_size.x
	_dock.custom_minimum_size.x = width
	_dock.show()
	custom_minimum_size.x = _width + float(width) + float(_row.get_theme_constant("separation"))
	_fit()


## The bar over a docked Refine: its × at the right, styled as a card's, folding away the Refine it stands over ([method
## RefineDock.close], which lets go of its button too).
func _dock_bar() -> Control:
	var bar := HBoxContainer.new()
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(gap)
	var x := Controls.button("×")
	x.flat = true
	x.add_theme_font_size_override("font_size", 14)
	var snug := StyleBoxEmpty.new()
	snug.content_margin_left = 4
	snug.content_margin_right = 4
	for st: Variant in ["normal", "hover", "pressed", "disabled", "focus"]:
		x.add_theme_stylebox_override(st, snug)
	x.tooltip_text = "Close this Refine. The conversation is kept, and opens again as it was."
	x.pressed.connect(func() -> void:
		for c in _dock.get_children():
			if c != _dock_x and (c as Control).visible:
				RefineDock.close(c as Control))
	bar.add_child(x)
	_dock_x = bar
	return bar


## [param panel] folded away: the panel back to its own width once no Refine stands beside its cards.
func undock(panel: Control) -> void:
	panel.hide()
	for c in _dock.get_children():
		if c != _dock_x and (c as Control).visible:
			return
	_dock.hide()
	custom_minimum_size.x = _width
	_fit()


## Whether [param panel] stands docked beside the cards.
func docked(panel: Control) -> bool:
	return panel.get_parent() == _dock and panel.visible and _dock.visible


## THE PANEL IS AS WIDE AS IT WAS MADE, WHATEVER STANDS ON IT: every row is in a [HeldWidth], which asks for no width, and only a
## Refine docked beside the cards ([method dock]) widens it. What asks for more than there is, is made to fit ([method
## HeldWidth.fit]) and named once in the log, so its maker can say how it should.
func _hold_width() -> void:
	for m: MarginContainer in [_head_pad, _pad, _foot_pad]:
		if not m.visible:
			continue
		for c in Held.fit(m.get_child(0) as Control, room_across(m)):
			var key := str(c.get_path())
			if not _warned.has(key):
				_warned[key] = true
				push_warning("ghost: made to fit the %s panel: %s" % [title if not title.is_empty() else "side", describe(c)])


## How wide what stands in [param m] (the head's, the body's or the foot's margins) may be.
func room_across(m: MarginContainer) -> float:
	var frame := get_theme_stylebox("panel").get_minimum_size().x
	return _width - frame - float(m.get_theme_constant("margin_left") + m.get_theme_constant("margin_right"))


## What on the body still asks for more than there is: a row of things none of which can give way. Empty when all of it fits.
static func overwide(panel: SidePanel) -> Array:
	return Held.overwide(panel.body, panel.room_across(panel._pad))


## A control as a log line can name it: its class, and the first words on it or inside it.
static func describe(c: Control) -> String:
	var words := PackedStringArray()
	for n: Variant in [c] + c.find_children("*", "Control", true, false):
		var t := ""
		if n is Label:
			t = (n as Label).text
		elif n is Button:
			t = (n as Button).text
		if not t.strip_edges().is_empty():
			words.append("'%s'" % t.strip_edges().substr(0, 40))
		if words.size() >= 4:
			break
	return "%s %s" % [c.get_class(), " ".join(words)]
