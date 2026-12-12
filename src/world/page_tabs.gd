class_name PageTabs
extends RefCounted

## PageTabs - the little flags stuck on a book's pages to find them again: each on one leaf of the work, its end out past the
## page's head, seen wherever its leaf lies - in the block left of the pages open or right of them, on one of the two, in a heap
## of leaves going over ([LeafLeap]) or on a leaf being turned. A part beside a bound book ([OpenBook]) makes them once from the
## pages its script opens ([method plan], [method stand]), says each frame where each tab's leaf lies through the book ([member
## Tab.at], [member Tab.on_leaf]) and has them placed ([method place]; [method lies] is where, pure).
##
## A LEAF'S PLACE IS HOW MUCH PAPER LIES BETWEEN IT AND THE FRONT BOARD (the book's units): under the left block's thickness it
## is in the left block, that far under its top; over it, in the right block - so a tab is on the left for an earlier page and on
## the right for a later one, and goes over with its leaf.
##
## A TAB IS STUCK ON THE BACK OF ITS LEAF, the page on the left where the book lies open at it: its leaf is the last of those
## taken up to open there, so the book cut at the tab opens at its page. On the left it lies on its page; in the right block
## and on a leaf not yet over it is under its leaf, only its end showing.
##
## Test: tests/world/page_tabs_unit.gd.

## How wide a tab is, how far it reaches out past the page's head and in over the page (page widths).
const WIDE := 0.07
const OUT := 0.075
const IN := 0.045
## Where along a page's head tabs are stuck, from the spine (page widths): the first to the last, in the order of their pages -
## at most [constant SLOTS] places, taken again by the tabs after them.
const ALONG_FROM := 0.2
const ALONG_TO := 0.88
const SLOTS := 8
## The most tabs a book carries.
const MOST := 12
## How far over its page a tab lies (the book's units), and how far apart two pages of the pages typeset lie through the book.
const LIFT := 0.0012
const PAGE := 0.0003
## How near the top of the left block a tab's leaf is the page lying open (a tab lies on it), and how far under the page open
## any other lies at the least (the book's units): between the leaves, only its end showing.
const TOP := PAGE * 0.75
const INSIDE := 0.0015
## What tabs come in.
const TONES: Array[Color] = [Color(0.98, 0.83, 0.18), Color(0.96, 0.33, 0.55), Color(0.3, 0.72, 0.42),
	Color(0.99, 0.55, 0.16), Color(0.26, 0.6, 0.93), Color(0.62, 0.4, 0.85)]


## One tab: where it is stuck, and where its leaf lies this frame.
class Tab:
	extends RefCounted
	var share := 0.0                     # how far through the work its page is (0 to 1)
	var key := -1                        # what its maker knows its page by
	var along := 0.0                     # how far from the spine it is stuck along the page's head (page widths)
	var tone := Color.WHITE
	var at := 0.0                        # how much paper lies between its leaf and the front board this frame
	var on_leaf := false                 # ...its leaf is the one being turned
	var node: MeshInstance3D = null


## Where a tab lies: under the left half of the book ([member OpenBook.pivot]) or the right, where the middle of its stuck end
## is (across from the spine, up, in the book's units) and how its page tilts there (radians about the spine's line).
class Lie:
	extends RefCounted
	var left := false
	var at := Vector2.ZERO
	var tilt := 0.0


var tabs: Array[Tab] = []


## The tabs of pages [param shares] far through a work (0 to 1 each, in any order), each known to its maker by its
## [param keys], their colors drawn in session [param seed]: at most [constant MOST], the first asked kept; in the order of
## their pages, each stuck further from the spine than the one before. Pure.
static func plan(shares: PackedFloat32Array, keys: PackedInt32Array, seed: int) -> Array[Tab]:
	var out: Array[Tab] = []
	for i in mini(shares.size(), MOST):
		var tab := Tab.new()
		tab.share = shares[i]
		tab.key = keys[i] if i < keys.size() else -1
		out.append(tab)
	out.sort_custom(func(a: Tab, b: Tab) -> bool: return a.share < b.share)
	var slots := mini(out.size(), SLOTS)
	var first := hash([seed, "page tabs"]) % TONES.size()
	for i in out.size():
		out[i].along = lerpf(ALONG_FROM, ALONG_TO, (float(i % SLOTS) + 0.5) / float(maxi(slots, 1)))
		out[i].tone = TONES[(first + i) % TONES.size()]
	return out


## The page the tab of [param page] is stuck on (pages counted from 0, the left of the first two open): the left of the two it
## lies open with.
static func stuck_on(page: int) -> int:
	return page - (page & 1)


## Its tabs made as [param planned], each a node under [param book]'s right half until it is placed; those it had are freed.
func stand(planned: Array[Tab], book: OpenBook) -> void:
	clear()
	tabs = planned
	if book == null or book.node == null:
		return
	var mesh := QuadMesh.new()
	mesh.size = Vector2(WIDE, OUT + IN)
	mesh.orientation = PlaneMesh.FACE_Y
	mesh.center_offset = Vector3(0.0, 0.0, (IN - OUT) * 0.5)
	for tab in tabs:
		var look := StandardMaterial3D.new()
		look.albedo_color = tab.tone
		look.roughness = 0.55
		look.cull_mode = BaseMaterial3D.CULL_DISABLED
		tab.node = MeshInstance3D.new()
		tab.node.name = "Page tab"
		tab.node.mesh = mesh
		tab.node.material_override = look
		tab.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		book.node.add_child(tab.node)


## Its tabs' nodes freed.
func clear() -> void:
	for tab in tabs:
		if tab.node != null and is_instance_valid(tab.node):
			tab.node.queue_free()
	tabs = []


## Every tab laid where its leaf lies in [param book] this frame ([method lies]), the head of whose pages is [param head]
## from its middle (the book's units, toward the far edge).
func place(book: OpenBook, head: float) -> void:
	if book == null or book.node == null or book.pivot == null:
		return
	for tab in tabs:
		if tab.node == null or not is_instance_valid(tab.node):
			continue
		var lie := lies(tab, book)
		var under: Node3D = book.pivot if lie.left else book.node
		if tab.node.get_parent() != under:
			tab.node.get_parent().remove_child(tab.node)
			under.add_child(tab.node)
		tab.node.transform = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), lie.tilt), Vector3(lie.at.x, lie.at.y, -head))


## Where [param tab] lies in [param book] as it lies this frame. Pure.
static func lies(tab: Tab, book: OpenBook) -> Lie:
	var out := Lie.new()
	var s := tab.along
	if tab.on_leaf and book.turn_t >= 0.0:
		_on_leaf(out, s, book.roll_t, book.curl_t, PI * book.turn_k, book.spine_t)
		return out
	var left := book.stack_depth.y
	var right_from := left
	var heap: LeafLeap.Lies = null
	if book.leap != null and book.leap.running():
		heap = book.leap.lies(book.leap.over())
		right_from = left + heap.thick
	var floor := book.stack_depth.x - book.stack_depth.y
	if tab.at > left and tab.at < right_from:
		# in the heap going over: on its under face where that is its page, a hair off it; else between its faces, as deep as
		# its leaf lies
		var deep := 0.5
		var off := 0.0
		if right_from - tab.at <= TOP:
			deep = 1.0
			off = -LIFT
		elif heap.thick > INSIDE * 2.0:
			deep = clampf(tab.at - left, INSIDE, heap.thick - INSIDE) / heap.thick
		var p := LeafLeap.heap_at(heap, s, deep)
		var q := LeafLeap.heap_at(heap, s + 0.01, deep)
		out.tilt = (q - p).angle()
		out.at = p + Vector2(0.0, floor) + Vector2(-sin(out.tilt), cos(out.tilt)) * off
		return out
	out.left = tab.at <= left
	var under := maxf(left - tab.at, 0.0) if out.left else maxf(tab.at - right_from, 0.0)
	var roll := book.roll_l if out.left else book.roll_r
	var thick := book.stack_depth.y if out.left else book.stack_depth.w
	under = minf(under, thick)
	# (the leaves under a page lie as it does, each as much lower as the paper between: on the left page open a hair over it,
	# under a page open between the leaves)
	var top := BookSection.line(s, roll)
	var on_top := out.left and under <= TOP
	var flat := 1.0 if on_top else 1.0 - maxf(under, INSIDE) / maxf(thick, INSIDE)
	var high := (book.spine_l if out.left else book.spine_r) + top.y - floor
	var x := top.x - LeafLeap.PAST_SPINE
	var y := floor + high * flat + (LIFT if on_top else 0.0)
	out.tilt = BookSection.heading(s, roll) * flat
	out.at = Vector2(-x if out.left else x, y)
	if out.left:
		out.tilt = -out.tilt
	return out


## [param out] as a tab on the back of a leaf in the air lies [param s] along it ([method LeafLeap.leaf_at]).
static func _on_leaf(out: Lie, s: float, roll: Vector4, bow: float, angle: float, spine: float) -> void:
	var p := LeafLeap.leaf_at(s, roll, bow, angle, spine)
	var q := LeafLeap.leaf_at(s + 0.01, roll, bow, angle, spine)
	out.tilt = (q - p).angle()
	out.at = p - Vector2(-sin(out.tilt), cos(out.tilt)) * LIFT
