extends "res://tests/unit_ok_case.gd"

## The flags on a book's pages ([LeafTabs]), on a book a fifth of a page thick lying open a third of the way through:
##
##   Which and where along the head: one tab a page asked, in the order of their pages whatever order they were asked in, each
##   stuck further from the spine than the one before, never more than [constant LeafTabs.MOST]; a right page's on the left
##   page it lies open with. Control: two tabs asked the other way round are planned the same.
##
##   Either side: a tab whose leaf lies before the pages open is on the left block, as far under its top as the paper between;
##   one after them on the right block; one on the left page open lies on that page, a hair over it; any other at least
##   [constant LeafTabs.INSIDE] under the page open, between the leaves - on the right, the nearest under it too (control: as
##   near under the left page's face it lies on the page). Control: the same tab with the book opened past its page has
##   changed sides.
##
##   Going over: while a heap of leaves goes over ([LeafLeap]) a tab on a leaf in it goes with it, up over the spine half way,
##   and a tab outside it stays where it lay; a tab on the leaf being turned rides that leaf, on its back: under it as it
##   lifts, over it as it lands.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=leaf_tabs_unit`)

const LEAST := 0.012
const TOTAL := 0.2
const FLOOR := -0.043


func _init() -> void:
	print("leaf_tabs_unit")
	_planned()
	_sides()
	_over()
	quit(1 if _fails > 0 else 0)


## A book lying open [param through] of the way, as the bound book says it lies.
func _book(through: float) -> OpenBook:
	var book := OpenBook.new()
	var thick := OpenBook.stacks(LEAST, 0.0, 0.0, Vector2(TOTAL, through))
	var crest := BoundSection.crest_of(thick.x, thick.y)
	book.stack_least = LEAST
	book.stack_depth = Vector4(FLOOR + thick.x, thick.x, FLOOR + thick.y, thick.y)
	book.roll_l = BoundSection.roll_of(thick.x, crest)
	book.roll_r = BoundSection.roll_of(thick.y, crest)
	book.spine_l = FLOOR + thick.x - BoundSection.rise(book.roll_l)
	book.spine_r = FLOOR + thick.y - BoundSection.rise(book.roll_r)
	return book


## How much paper lies before a leaf [param share] of the way through the book.
func _at(share: float) -> float:
	return LEAST + (TOTAL - LEAST * 2.0) * share


func _tab(share: float, along := 0.6) -> LeafTabs.Tab:
	var tab := LeafTabs.Tab.new()
	tab.share = share
	tab.along = along
	tab.at = _at(share)
	return tab


func _planned() -> void:
	var tabs := LeafTabs.plan(PackedFloat32Array([0.7, 0.2, 0.45]), PackedInt32Array([70, 20, 45]), 3)
	var rising := tabs.size() == 3
	for i in range(1, tabs.size()):
		rising = rising and tabs[i].share > tabs[i - 1].share and tabs[i].along > tabs[i - 1].along
	_ok(rising and tabs[0].key == 20 and tabs[2].key == 70 and tabs[0].along >= LeafTabs.ALONG_FROM
		and tabs[2].along <= LeafTabs.ALONG_TO and tabs[0].tone != tabs[1].tone,
		"a tab a page, in the order of their pages, each further from the spine and its own color")
	var other := LeafTabs.plan(PackedFloat32Array([0.2, 0.45, 0.7]), PackedInt32Array([20, 45, 70]), 3)
	var same := other.size() == tabs.size()
	for i in mini(other.size(), tabs.size()):
		same = same and other[i].key == tabs[i].key and is_equal_approx(other[i].along, tabs[i].along) \
			and other[i].tone == tabs[i].tone
	_ok(same, "control: asked the other way round they are planned the same")
	_ok(LeafTabs.stuck_on(7) == 6 and LeafTabs.stuck_on(6) == 6 and LeafTabs.stuck_on(1) == 0 and LeafTabs.stuck_on(0) == 0,
		"the tab of a right page is stuck on the left page it lies open with (control: a left page's on its own)")
	var many := PackedFloat32Array()
	for i in 30:
		many.append(float(i) / 30.0)
	_ok(LeafTabs.plan(many, PackedInt32Array(), 3).size() == LeafTabs.MOST, "never more than %d" % LeafTabs.MOST)


func _sides() -> void:
	var book := _book(0.33)
	var left := book.stack_depth.y
	var before := LeafTabs.lies(_tab(0.1), book)
	var after := LeafTabs.lies(_tab(0.8), book)
	var paper := _at(0.33) - _at(0.1)
	_ok(before.left and before.at.x < -0.5 and absf(before.at.y - (FLOOR + left - paper)) < 1e-4,
		"a tab on an earlier page is in the left block, the paper between under its top (%.4f under)" % paper)
	_ok(not after.left and after.at.x > 0.5 and after.at.y < book.stack_depth.z - LeafTabs.INSIDE + 1e-5
		and after.at.y > FLOOR, "one on a later page is in the right block, under its top")
	var open_l := _tab(0.33)
	open_l.at = left - LeafTabs.PAGE * 0.5
	var open_r := _tab(0.33)
	open_r.at = left + LeafTabs.PAGE * 0.5
	var next := _tab(0.33)
	next.at = left + LeafTabs.PAGE * 2.5
	var on_l := LeafTabs.lies(open_l, book)
	var on_r := LeafTabs.lies(open_r, book)
	var near := LeafTabs.lies(next, book)
	_ok(on_l.left and absf(on_l.at.y - (book.stack_depth.x + LeafTabs.LIFT)) < 1e-4,
		"a tab on the left page lying open lies on that page, a hair over it")
	_ok(not on_r.left and on_r.at.y <= book.stack_depth.z - LeafTabs.INSIDE + 1e-6,
		"...one as near under the right page's face lies under it (%.4f under): a tab is on the back of its leaf"
		% (book.stack_depth.z - on_r.at.y))
	_ok(not near.left and near.at.y <= book.stack_depth.z - LeafTabs.INSIDE + 1e-6,
		"...and one a leaf under it lies between the leaves (%.4f under)" % (book.stack_depth.z - near.at.y))
	var past := LeafTabs.lies(_tab(0.8), _book(0.9))
	_ok(past.left and past.at.x < -0.5, "control: with the book opened past its page the same tab is on the left")


func _over() -> void:
	var book := _book(0.33)
	var was := Vector2(book.stack_depth.y, book.stack_depth.w)
	var onto := OpenBook.stacks(LEAST, 0.0, 0.0, Vector2(TOTAL, 0.7))
	var inside := _tab(0.5)
	var outside := _tab(0.9)
	var rest := LeafTabs.lies(outside, book)
	var start := LeafTabs.lies(inside, book)
	book.leap = LeafLeap.new()
	book.leap.begin(was, onto, 5, 9, false)
	book.leap.t = book.leap.secs * 0.5
	var lie := book.leap.lies(book.leap.over())
	var crest := BoundSection.crest_of(lie.left, lie.right)
	book.stack_depth = Vector4(FLOOR + lie.left, lie.left, FLOOR + lie.right, lie.right)
	book.roll_l = BoundSection.roll_of(lie.left, crest)
	book.roll_r = BoundSection.roll_of(lie.right, crest)
	book.spine_l = FLOOR + lie.left - BoundSection.rise(book.roll_l)
	book.spine_r = FLOOR + lie.right - BoundSection.rise(book.roll_r)
	var up := LeafTabs.lies(inside, book)
	var stays := LeafTabs.lies(outside, book)
	_ok(not start.left and start.at.x > 0.5 and absf(up.at.x) < 0.3 and up.at.y > FLOOR + TOTAL + 0.2,
		"a tab on a leaf in the heap goes over with it: up over the spine half way (%s)" % up.at)
	_ok(not stays.left and stays.at.distance_to(rest.at) < 0.02, "one on a leaf outside it stays where it lay")
	book.leap.drop()
	book.turn_t = 0.5
	book.turn_k = 0.5
	book.roll_t = Vector4.ZERO
	book.spine_t = book.spine_r
	var riding := _tab(0.33)
	riding.on_leaf = true
	var rides := LeafTabs.lies(riding, book)
	_ok(absf(rides.at.x) < 0.02 and rides.at.y > book.spine_r + 0.5 and absf(absf(rides.tilt) - PI * 0.5) < 0.05,
		"a tab on the leaf being turned rides it: upright over the spine half way")
	var off := PackedFloat32Array()
	for i in 2:
		book.turn_k = 0.05 if i == 0 else 0.95
		var leaf := LeafLeap.leaf_at(riding.along, book.roll_t, book.curl_t, PI * book.turn_k, book.spine_t)
		off.append(LeafTabs.lies(riding, book).at.y - leaf.y)
	_ok(off[0] < -LeafTabs.LIFT * 0.5 and off[1] > LeafTabs.LIFT * 0.5,
		"...on its back: under the leaf as it lifts (%.4f), over it as it lands (%.4f)" % [off[0], off[1]])
