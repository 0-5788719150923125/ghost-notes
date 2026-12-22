extends RefCounted
class_name EntryList

## EntryList - the entries of a card's list kept in step with what they show, whatever it is (props, small agents, pictures,
## sounds, routines): each known by its key, so one that comes fades in, one that goes fades out and the rest close over its
## place, and every other stays the very node it was, open, focused and scrolled as it stood. NO LIST IS EMPTIED TO BE FILLED.
##
## Use: one over a list's own box (any container), which holds its entries and nothing else, and handed what it should show each
## time that may have changed:
##
##   var _shown := EntryList.new(_box)
##   _shown.show_rows([EntryList.Row.new("cup", cup_spec, func() -> Control: return EntryCard.of(...))])
##
## A row's `sign` is all its entry is drawn from: while it is the same the entry stands; where it changed, the entry is handed to
## the row's `freshen` to be brought up to it in place, or, with none, made again where it stood. Anything may be a row, a heading
## or a row of buttons. What an entry does finds its thing by its key as it is pressed, never by its place in the list, which
## moves under it.
##
## Told by events: [member source] answers with the rows and [method owe] is connected to every signal that may change them; many
## in a frame are one look, taken as the frame ends, and an entry taken away by its own button is let go of after its press.
##
## Test: tests/ui/entry_list_unit.gd.

## How long an entry takes to come and to go (seconds).
const COMES := 0.18
const GOES := 0.16
const GOING := &"entry_list_going"


## One entry asked for: what it is known by, all it is drawn from, and how it is made - `freshen` (handed the entry) brings the
## one standing up to a new sign in place.
class Row:
	extends RefCounted
	var key: String
	var sign: Variant
	var make: Callable
	var freshen: Callable

	func _init(at: String, from: Variant, how: Callable, again := Callable()) -> void:
		key = at
		sign = from
		make = how
		freshen = again


## Answers with the rows to show, an `Array[Row]` ([method owe]).
var source := Callable()
## Whether entries fade as they come and go; the first a list shows just stand.
var fades := true

var _box: Container
var _cards := {}                 # key -> the entry standing for it
var _signs := {}                 # key -> what it was drawn from
var _owed := false
var _begun := false


func _init(box: Container) -> void:
	_box = box


## The list looked at again as this frame ends, however many times it is asked.
func owe() -> void:
	if _owed:
		return
	_owed = true
	_look.call_deferred()


func _look() -> void:
	_owed = false
	if source.is_valid() and is_instance_valid(_box):
		show_rows(source.call())


## The entry of key [param key], null for none.
func card(key: String) -> Control:
	return _cards.get(key)


## Every entry standing, in order; one on its way out is none, nor the room one coming in opens ([method Comings.open]).
func cards() -> Array[Control]:
	var out: Array[Control] = []
	for c in _box.get_children():
		if c is Control and not c.has_meta(GOING) and not c.has_meta(Comings.ROOM):
			out.append(c)
	return out


## How many entries stand.
func size() -> int:
	return _cards.size()


## The list made to show [param rows], in their order. [param anew] makes every entry again.
func show_rows(rows: Array[Row], anew := false) -> void:
	var order: Array[Control] = []
	var cards := {}
	var signs := {}
	for r in rows:
		var key := r.key
		if cards.has(key):
			# (two things by one name: both are shown)
			var n := 2
			while cards.has("%s#%d" % [key, n]):
				n += 1
			key = "%s#%d" % [key, n]
		var was: Control = _cards.get(key)
		if was != null and (not is_instance_valid(was) or was.get_parent() != _box):
			was = null
		var now := was
		if was == null or anew or not _same(_signs.get(key), r.sign):
			if was != null and not anew and r.freshen.is_valid():
				r.freshen.call(was)
			else:
				now = r.make.call()
		cards[key] = now
		signs[key] = r.sign
		order.append(now)
	_place(order, cards, signs)


## The list made to show the nodes [param order], each known by its place in [param keys]: for a list that makes its own entries a
## few a frame and keeps what each was drawn from itself.
func place(order: Array[Control], keys: PackedStringArray) -> void:
	var cards := {}
	for i in order.size():
		cards[keys[i]] = order[i]
	_place(order, cards, {})


func _place(order: Array[Control], cards: Dictionary, signs: Dictionary) -> void:
	var stays := {}
	for c in order:
		stays[c.get_instance_id()] = true
	# (one made again takes the place of the one before it at once; only what is new comes, and what is gone goes)
	var again := {}
	for key: String in cards:
		if _cards.has(key) and _cards[key] != cards[key]:
			again[(cards[key] as Control).get_instance_id()] = true
			if is_instance_valid(_cards[key]):
				again[(_cards[key] as Control).get_instance_id()] = true
	for c: Control in self.cards():
		if not stays.has(c.get_instance_id()):
			if again.has(c.get_instance_id()):
				_drop(c)
			else:
				_go(c)
	var i := 0
	for c in order:
		# (one on its way out keeps its place until it is gone, as does the room one coming in opens)
		while i < _box.get_child_count() and (_box.get_child(i).has_meta(GOING) or _box.get_child(i).has_meta(Comings.ROOM)):
			i += 1
		if c.get_parent() != _box:
			_box.add_child(c)
			if not again.has(c.get_instance_id()):
				_come(c)
		if c.get_index() != i:
			_box.move_child(c, i)
		i += 1
	_cards = cards
	_signs = signs
	_begun = true


static func _same(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) and a == b


func _moves() -> bool:
	return fades and _begun and _box.is_visible_in_tree()


func _come(c: Control) -> void:
	if _moves():
		Comings.open(c)


## [param c] let go of: faded in a place of its own that closes, where the list is looked at, and freed.
func _go(c: Control) -> void:
	var tall := c.size
	if not _moves() or tall.y < 1.0:
		_drop(c)
		return
	var at := c.get_index()
	_box.remove_child(c)
	var place := Control.new()
	place.set_meta(GOING, true)
	place.clip_contents = true
	place.custom_minimum_size = Vector2(0.0 if _box is VBoxContainer else tall.x, tall.y)
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	place.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_box.add_child(place)
	_box.move_child(place, at)
	place.add_child(c)
	c.position = Vector2.ZERO
	c.size = tall
	var t := place.create_tween().set_parallel()
	t.tween_property(c, "modulate:a", 0.0, GOES)
	t.tween_property(place, "custom_minimum_size:y", 0.0, GOES).set_trans(Tween.TRANS_SINE)
	t.chain().tween_callback(place.queue_free)


func _drop(c: Control) -> void:
	if c.get_parent() != null:
		c.get_parent().remove_child(c)
	c.queue_free()
