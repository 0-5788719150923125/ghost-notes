extends RefCounted
class_name PageState

## PageState - a page a pen writes on, as the parts round it read it: its page part owns it and shows it ([PagePart]); the part
## that lays the page out (a lesson's desk, a letter, an episode, a book's hand) fills it, and the desk, a letter and the pen's
## gestures frame and pose by it. The actions laid out on it, each written item's typeset record and ink, the hand's seed, the
## look, the pen and the surface in the world, the moment the reading is at - and, worked out once the actions are laid out,
## each action's page and how a camera frames it.
##
## Test: tests/world/letter_check.gd, tests/table/episode_desk_check.gd, tests/format/notebook_check.gd.

## How long the pen takes to be picked up, from lying on the desk to over the first stroke (seconds; [method pick_up]).
const PICK_UP := 2.2

var now := 0.0
var actions: Array = []             # as the part that lays the page out laid them
var records := {}                   # item id -> its typeset record (a part's box in `anchors`)
var strokes := {}                   # item id -> Ink.schedule
var seed := 1                       # the hand's: how the pen sways and drifts, and the pad's own
## The look the page is drawn in ([method DeskLook.of]): its paper, rules, margin and ink, the pen's body and trim, where the
## pens lie.
var look: Dictionary = DeskLook.of(1)
var first_pen := 0                  # the pen picked up first: the page's own, or a letter's first ink
var pen: Node3D = null              # the pen in the world
var pad: Object = null              # what it writes on: a pad ([LegalPad]) or the bound book's leaves ([BookSurface])
## Each action's page and leaf on a book (-1 for none), and how a camera frames it: on what it points at (1 in [member
## action_on_point]), or on [member action_line] (1 in [member action_on_line]: a drawing's middle, a line of writing's baseline).
var action_page := PackedInt32Array()
var leaf := PackedInt32Array()
var action_on_point := PackedByteArray()
var action_on_line := PackedByteArray()
var action_line := PackedVector2Array()
var _by_page := {}                  # a page -> its actions, in order
var _by_kind := {}                  # ...each kind's
var _turning: Array = []            # ...and the actions a page is turned for
var _indexed: Array = []            # the actions all that is of
var _pages_now := NAN               # [method pages] as last worked out: the moment, the plan and what it gave
var _pages_rev := -1
var _pages_got := Vector2i.ZERO


## The page's state in format [param f] (its `page`), null where it has none: taken once by a reader, so a part put in its owner's
## place after ([method Format.use_part]) goes unseen.
static func of(f: Format) -> PageState:
	var p: FormatPart = f.part_by("page") if f != null else null
	return p.get(&"state") if p != null else null


## The actions laid on page [param page], in order - indexed once the page is laid out, as the pages, the pen and the camera ask
## every frame.
func page_actions(page: int) -> Array:
	_index()
	return _by_page.get(page, [])


## The actions of [param kind] (a tap, a point...), in order.
func of_kind(kind: String) -> Array:
	_index()
	return _by_kind.get(kind, [])


## The actions a page is turned for, in order.
func turn_actions() -> Array:
	_index()
	return _turning


## Each page's actions, each kind's, the turns and each action's page, leaf and framing, where the actions were laid out again
## since.
func _index() -> void:
	if is_same(_indexed, actions):
		return
	_by_page = {}
	_turning = []
	_by_kind = {}
	var n := actions.size()
	action_page.resize(n)
	leaf.resize(n)
	action_on_point.resize(n)
	action_on_line.resize(n)
	action_line.resize(n)
	for i in n:
		var a: Dictionary = actions[i]
		var kind := String(a["kind"])
		action_page[i] = int(a["page"])
		action_on_point[i] = 1 if kind == "point" else 0
		action_on_line[i] = 1 if kind != "point" and a.has("at") else 0
		action_line[i] = Vector2.ZERO
		if action_on_line[i]:
			var up := float(a.get("h", 0.0)) * 0.5 if kind == "draw" else 0.0
			action_line[i] = Vector2((a["at"] as Vector2).x + float(a["w"]) * 0.5, (a["at"] as Vector2).y - up)
		(_by_page.get_or_add(int(a["page"]), []) as Array).append(i)
		(_by_kind.get_or_add(kind, []) as Array).append(i)
		leaf[i] = int(a.get("leaf", -1))
		if bool(a.get("turn", false)):
			_turning.append(i)
	_indexed = actions


## The page being written at [member now] by [param plan], and the one turning away (-1 when none is): a page begins as the turn
## before it does. Asked several times a frame (the pages, the camera's arc and framing): the same moment, the same plan.
func pages(plan: PenState) -> Vector2i:
	if now == _pages_now and plan.rev == _pages_rev:
		return _pages_got
	_index()
	var page := 0
	var turning := -1
	for i in actions.size():
		if minf(plan.turn_at[i], plan.start[i]) > now:
			break
		page = action_page[i]
		var ta := plan.turn_at[i]
		turning = page - 1 if ta < INF and now < ta + PenPlan.TURN else -1
	_pages_now = now
	_pages_rev = plan.rev
	_pages_got = Vector2i(page, turning)
	return _pages_got


## When [param plan]'s pen is picked up: `(from, to)`, seconds - [constant PICK_UP] long, over as the nib sets off to its first
## stroke ([method PenWay.reach]). A first action not placed yet is when its pace guesses ([method DeskPace.first_guess]); INF
## while neither is known, and for a page whose pen does nothing: it lies where it is.
func pick_up(plan: PenState) -> Vector2:
	var i := plan.first
	if i < 0 or i >= plan.start.size():
		return Vector2(INF, INF)
	var at := plan.start[i]
	if at == INF:
		at = plan.pace.first_guess()
		if at == INF:
			return Vector2(INF, INF)
	var to := at - plan.way.reach(-1, i)
	return Vector2(to - PICK_UP, to)


## What a point points at, on the page (px): the box of the thing it names - a part's, from its ink record's `anchors`, else the
## whole thing's - or a box of negative size when that is not on the page the point is made over (or was never written).
func target_box(a: Dictionary) -> Rect2:
	var none := Rect2(Vector2.ZERO, Vector2(-1.0, -1.0))
	var of := int(a.get("of", -1))
	if of < 0 or of >= actions.size():
		return none
	var t: Dictionary = actions[of]
	if int(t["page"]) != int(a["page"]) or not t.has("at"):
		return none
	var at: Vector2 = t["at"]
	var part := String(a.get("part", ""))
	var anchors: Dictionary = (records.get(String(t["id"]), {}) as Dictionary).get("anchors", {})
	var b: Array = anchors.get(part, []) if not part.is_empty() and anchors.get(part) is Array else []
	if b.size() == 4:
		var k := float(t["k"]) * LegalPad.PX_PER_PT
		return Rect2(at + Vector2(float(b[0]), float(b[1])) * k,
			Vector2(float(b[2]) - float(b[0]), float(b[3]) - float(b[1])) * k)
	return Rect2(at.x, at.y - float(t["h"]), float(t["w"]), float(t["h"]) + float(t["d"]))


## A point of the page (px) [param lift] meters above it: in the world on a pad; on a book, in its surface's frame in meters,
## which [method BookSurface.to_world] places.
func world(p: Vector2, lift: float) -> Vector3:
	return pad.call(&"world", p, lift)


## From [param a] to [param b] by [param f], turned about the pen's middle where the fingers hold it, and lifted clear of the
## page on the way.
static func blend(a: Transform3D, b: Transform3D, f: float) -> Transform3D:
	if f <= 0.0:
		return a
	if f >= 1.0:
		return b
	var top := DeskKit.PEN_TOP * 0.5
	var basis := Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), f))
	var mid := (a.origin + a.basis.y * top).lerp(b.origin + b.basis.y * top, f) + Vector3.UP * sin(PI * f) * 0.05
	return Transform3D(basis, mid - basis.y * top)
