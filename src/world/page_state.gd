extends RefCounted
class_name PageState

## PageState - a page a pen writes on, as the parts round it read it: its page part owns it and shows it ([PagePart]); the part
## that lays the page out (a lesson's, a letter's, an episode's, a book's hand) fills it, and the desk, a letter and the pen's
## gestures frame and pose by it. The actions laid out on it, each written item's typeset record and ink, the hand's seed, the
## look, the pen and the surface in the world, the moment the reading is at - and, worked out once the actions are laid out,
## each action's page and how a camera frames it. What the pen's plan ([PenPart]) asks of its page is answered here, as is
## where a book's leaf is as the plan turns it ([method leaf_turn]) and where the pen writes on it ([method writing_at]); and
## what the pen's gestures answer in the page's place.
##
## What it writes on is the owner's to say ([member sheet], [member pad]), as is the set it lies in ([member look]).
##
## Test: tests/world/page_state_unit.gd, tests/legacy/bespoke/letter_check.gd, tests/legacy/bespoke/episode_desk_check.gd,
## tests/format/notebook_check.gd.

## How its pen is taken up from where it lies and put down there, taps and is held up ([StickPoses]).
var stick := StickPoses.new()
## The sheet of a pad, where no surface says what it is ([member pad]).
var sheet: Pad.Page

var now := 0.0
var actions: Array = []             # as the part that lays the page out laid them
var records := {}                   # item id -> its typeset record (a part's box in `anchors`)
var strokes := {}                   # item id -> Ink.schedule
var seed := 1                       # the hand's: how the pen sways and drifts, and the pad's own
## The look the page is drawn in ([method DressedTop.of]): its paper, rules, margin and ink, the pen's body and trim, where the
## pens lie.
var look := {}
var first_pen := 0                  # the pen picked up first: the page's own, or the first of several inks
var pen: Node3D = null              # the pen in the world
var pad: Object = null              # what it writes on: a pad ([Pad]) or an open book's leaves ([OpenLeaves])
## Each action's page and leaf on a book (-1 for none), and how a camera frames it: on what it points at (1 in [member
## action_on_point]), or on [member action_line] (1 in [member action_on_line]: a drawing's middle, a line of writing's baseline).
var action_page := PackedInt32Array()
var leaf := PackedInt32Array()
var action_on_point := PackedByteArray()
var action_on_line := PackedByteArray()
var action_line := PackedVector2Array()
## Each action's kind, where it is written on the page and its width, height and depth there (zero where none), the spoken word
## it comes after, and a tap's spot.
var action_kind := PackedStringArray()
var action_at := PackedVector2Array()
var action_w := PackedFloat64Array()
var action_h := PackedFloat64Array()
var action_d := PackedFloat64Array()
var action_after := PackedInt32Array()
var action_spot := PackedVector2Array()
## What else the script asks of whoever frames the page, laid with the actions: each still's first spoken word and the first word
## of the line written next (a camera holds through it), and the rest the script writes before each spoken word (s).
var stills_from := PackedInt32Array()
var stills_to := PackedInt32Array()
var rests := PackedFloat32Array()
var _by_page := {}                  # a page -> its actions, in order
var _by_kind := {}                  # ...each kind's
var _turning: Array = []            # ...and the actions a page is turned for
var _indexed: Array = []            # the actions all that is of
var _pages_now := NAN               # [method pages] as last worked out: the moment, the plan and what it gave
var _pages_rev := -1
var _pages_got := Vector2i.ZERO
## The leaf's place and where the pen writes, as last asked ([method leaf_turn], [method writing_at]): made again only where they
## changed.
var _leaf_turn: BookKit.LeafTurn = null
var _writing: BookKit.WritingAt = null
## What a part beside the page (the pen's gestures) answers in its place, set in its [method FormatPart.took_parts]; the page's
## own where none does ([PagePart]): where action `a` begins or ends, where the nib is as it does action `i` of plan `plan` begun
## at `start`, the pen's place now, every pen placed, which pen is in hand and how long the pen stays in hand past `end`.
var point_of: Callable = action_point    # (a: Dictionary, first: bool) -> Vector2
var nib_during: Callable = pen_during    # (a: Dictionary, i: int, start: float, plan: PenState) -> PenWay.Nib
var pen_xf: Callable                     # () -> Transform3D
var place_pen: Callable                  # () -> void
var pen_in_hand: Callable                # () -> int
var released_by: Callable                # (end: float) -> float


## A page of [param on] (the sheet of a pad), drawn in [param dressed] until its look is chosen.
func _init(on: Pad.Page, dressed: Dictionary = {}) -> void:
	sheet = on
	look = dressed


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


## Each page's actions, each kind's, the turns and each action's page, leaf, framing, kind, place and size, where the actions were
## laid out again since.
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
	action_kind.resize(n)
	action_at.resize(n)
	action_w.resize(n)
	action_h.resize(n)
	action_d.resize(n)
	action_after.resize(n)
	action_spot.resize(n)
	for i in n:
		var a: Dictionary = actions[i]
		var kind := String(a["kind"])
		action_kind[i] = kind
		action_at[i] = a.get("at", Vector2.ZERO)
		action_w[i] = float(a.get("w", 0.0))
		action_h[i] = float(a.get("h", 0.0))
		action_d[i] = float(a.get("d", 0.0))
		action_after[i] = int(a.get("after", 0))
		action_spot[i] = a.get("spot", Vector2.ZERO)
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


## When [param plan]'s pen is picked up: `(from, to)`, seconds - as long as it takes ([member StickPoses.take_secs]), over as the
## nib sets off to its first stroke ([method PenWay.reach]). A first action not placed yet is when its pen guesses ([member
## PenState.first_guess]); INF while neither is known, and for a page whose pen does nothing: it lies where it is.
func pick_up(plan: PenState) -> Vector2:
	var i := plan.first
	if i < 0 or i >= plan.start.size():
		return Vector2(INF, INF)
	var at := plan.start[i]
	if at == INF:
		at = plan.first_guess.call()
		if at == INF:
			return Vector2(INF, INF)
	var to := at - plan.way.reach(-1, i)
	return Vector2(to - stick.take_secs, to)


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
		var k := float(t["k"]) * Handwriting.PX_PER_PT
		return Rect2(at + Vector2(float(b[0]), float(b[1])) * k,
			Vector2(float(b[2]) - float(b[0]), float(b[3]) - float(b[1])) * k)
	return Rect2(at.x, at.y - float(t["h"]), float(t["w"]), float(t["h"]) + float(t["d"]))


## A point of the page (px) [param lift] meters above it: in the world on a pad; on a book, in its surface's frame in meters,
## which [method OpenLeaves.to_world] places.
func world(p: Vector2, lift: float) -> Vector3:
	return pad.call(&"world", p, lift)


## Whether the pages are a book's leaves ([OpenLeaves]), a spread at a time; else a pad's.
func on_book() -> bool:
	return pad is OpenLeaves


# --- what the pen's plan asks ---------------------------------------------------------------------------------
# When the pen does each thing, and its nib's way between, are its pen part's ([PenPart], [PenWay]); what it asks of the page it
# writes on is answered here. A part beside the page answers for it where it does more ([member point_of], [member nib_during]:
# the pen's gestures').

## Where the pen waits off the page while one turns: its surface's ([method Pad.park], [method Pad.Page.park]).
func park() -> Vector2:
	return pad.call(&"park") if pad != null else sheet.park()


## Where the nib waits with nothing to do: beside the page's head, its surface's.
func head() -> Vector2:
	return pad.call(&"head") if pad != null else sheet.head()


## How long action [param i] takes the pen: its ink's, else what the script gave it.
func length_of(i: int) -> float:
	var a: Dictionary = actions[i]
	return float((strokes.get(String(a["id"]), {}) as Dictionary).get("length", a.get("write", 0.0)))


## When the pen is over the page, the page seen until [param t]: [param lead] (a camera's lead to it), then the pick-up.
func in_hand_by(t: float, lead: float) -> float:
	return t + lead + stick.take_secs


## Where the pen rests after writing at [param p] ([method Pen.rest_near]), kept over the page (its surface's room).
func rest_near(p: Vector2) -> Vector2:
	var r := Pen.rest_near(p, Handwriting.PX_PER_PT)
	var room: Rect2 = pad.call(&"rest_room") if pad != null else sheet.rest_room()
	return Vector2(clampf(r.x, room.position.x, room.end.x), clampf(r.y, room.position.y, room.end.y))


## Where the nib is as it does action [param a] ([param i] of [param plan]), begun at [param start]: the page's own.
func pen_during(a: Dictionary, i: int, start: float, plan: PenState) -> PenWay.Nib:
	match String(a["kind"]):
		"pad", "pad-text", "draw":
			var sched: Dictionary = strokes.get(String(a["id"]), {})
			var nib := Pen.on_strokes(sched.get("strokes", []), plan.ink_time(i, now))
			return PenWay.Nib.new((a["at"] as Vector2) + (nib["at"] as Vector2) * float(a["k"]) * Handwriting.PX_PER_PT,
				float(nib["lift"]))
		"strike":
			var of := int(a.get("of", -1))
			if of >= 0:
				var u := clampf((now - start) / maxf(float(a["write"]), 0.01), 0.0, 1.0)
				var walked := along(struck_path(a), u)
				# (an odd count: the pen is on its way from one row's end to the next row's start)
				return PenWay.Nib.new(walked[walked.size() - 1], Pen.REST_LIFT * 0.5 if walked.size() % 2 == 1 else 0.0)
		"point":
			return PenWay.Nib.new(Pen.pointing(point_path(a), now - start, plan.end[i] - start), Pen.POINT_LIFT)
	return PenWay.Nib.new(head(), Pen.REST_LIFT)


## Where an action's writing begins ([param first]) or ends, on the page: the page's own.
func action_point(a: Dictionary, first: bool) -> Vector2:
	match String(a["kind"]):
		"pad", "pad-text", "draw":
			var lines: Array = (strokes.get(String(a["id"]), {}) as Dictionary).get("strokes", [])
			if not lines.is_empty():
				var pts: PackedVector2Array = (lines[0 if first else lines.size() - 1] as Dictionary)["points"]
				return (a["at"] as Vector2) + pts[0 if first else pts.size() - 1] * float(a["k"]) * Handwriting.PX_PER_PT
			return a.get("at", Vector2(sheet.px.x * 0.5, sheet.px.y * 0.3))
		"strike":
			var of := int(a.get("of", -1))
			if of >= 0:
				var path := struck_path(a)
				return path[0] if first else path[path.size() - 1]
		"point":
			return point_path(a)[0 if first else 2]
	return head()


## The nib's way while point [param a] lasts, on the page (px): [method Pen.point_path] of what it points at - beside the
## end, the pen's body leans away over clean paper, never onto a line below (an aligned block's next line is closer than a
## rule).
func point_path(a: Dictionary) -> Array:
	return Pen.point_path(target_box(a), Handwriting.PX_PER_PT)


## The stroke a cross-out draws through a written action: across its middle, a little rising - the whole of it, or
## from [param from] to [param to] px along it alone (words struck inside a line), running past them a little less.
static func _strike_line(a: Dictionary, from := 0.0, to := -1.0) -> Array:
	var at: Vector2 = a.get("at", Vector2.ZERO)
	var w := float(a.get("w", 100.0))
	var h := float(a.get("h", 30.0))
	if to < 0.0:
		return [at + Vector2(-14.0, -h * 0.32), at + Vector2(w + 14.0, -h * 0.45)]
	return [at + Vector2(from - 5.0, -h * 0.34), at + Vector2(to + 5.0, -h * 0.40)]


## The stroke strike [param s] draws through what it strikes (its `of`): across its words alone where it names
## them (`x0`, `x1`).
func _struck_line(s: Dictionary) -> Array:
	var a: Dictionary = actions[int(s["of"])]
	return _strike_line(a, float(s.get("x0", 0.0)), float(s.get("x1", -1.0)))


## Where a line of type is crossed out, per row of words ([param gap] TeX points apart at least): each row's baseline in the
## record's points and the x it spans, `[[y, x0, x1]]` top down - a sub- or superscript is its row's, never a row.
static func _rows_of(record: Dictionary, gap := 9.0) -> Array:
	var ink: Array = []
	for g: Variant in record.get("glyphs", []):
		ink.append([float((g as Dictionary)["y"]), float(g["x"]), float(g["x"]) + float(g["w"])])
	for r: Variant in record.get("rules", []):
		ink.append([float((r as Dictionary)["y"]), float(r["x"]), float(r["x"]) + float(r["w"])])
	ink.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var rows: Array = []
	var seen := {}                  # a row's rounded baseline -> how many glyphs sit on it
	var last := -INF
	for q: Variant in ink:
		var y := float(q[0])
		if rows.is_empty() or y - last > gap:
			rows.append([y, float(q[1]), float(q[2])])
			seen = {}
		var row: Array = rows.back()
		row[1] = minf(float(row[1]), float(q[1]))
		row[2] = maxf(float(row[2]), float(q[2]))
		var key := roundf(y * 2.0)
		seen[key] = int(seen.get(key, 0)) + 1
		if int(seen[key]) >= int(seen.get(roundf(float(row[0]) * 2.0), 0)):
			row[0] = y
		last = y
	return rows


## The way the pen crosses out what strike [param s] strikes, as a polyline of strokes taken in pairs of points: one stroke
## through a line of words, and through a block of several rows (TeX wrapped it) one stroke across each, left to right, the
## pen lifted between them. The segment from one row's end to the next row's start is that travel, never ink.
func struck_path(s: Dictionary) -> PackedVector2Array:
	var line := _struck_line(s)
	var a: Dictionary = actions[int(s["of"])]
	var rows: Array = _rows_of(records.get(String(a.get("id", "")), {})) if not s.has("x1") else []
	if rows.size() < 2:
		return PackedVector2Array([line[0], line[1]])
	var out := PackedVector2Array()
	var at: Vector2 = a["at"]
	var scale := float(a["k"]) * Handwriting.PX_PER_PT
	var h := float(a.get("h", 30.0))
	for r in rows.size():
		var row: Array = rows[r]
		var y := at.y + float(row[0]) * scale
		var left := Vector2(at.x + float(row[1]) * scale - 14.0, y - h * 0.32)
		var right := Vector2(at.x + float(row[2]) * scale + 14.0, y - h * 0.45)
		out.append(left)
		out.append(right)
	return out


## The first part of polyline [param path], [param u] (0 to 1) of its length.
static func along(path: PackedVector2Array, u: float) -> PackedVector2Array:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	var want := total * clampf(u, 0.0, 1.0)
	var out := PackedVector2Array([path[0]])
	for i in range(1, path.size()):
		var seg := path[i - 1].distance_to(path[i])
		if want >= seg:
			out.append(path[i])
			want -= seg
			continue
		out.append(path[i - 1].lerp(path[i], want / seg if seg > 0.0 else 0.0))
		break
	return out


# --- on a book -----------------------------------------------------------------------------------------------------------
# What the bound book and the parts round it ask of a page written in its leaves: the leaf turned where the plan turns it, how
# long until the next turn, and where the pen writes.

## Where the bound book's leaf is now as [param plan] has it ([BookKit.LeafTurn]): its `spread` lying open, or while the leaf
## turns from `spread` `to` the next, `k` of its way over (0 to 1, [constant BookKit.TURN_TIME] long from the plan's turn) - a
## pure function of the plan and the moment; null on a pad, or with nothing to write (the book's own turn stands).
func leaf_turn(plan: PenState) -> BookKit.LeafTurn:
	if not on_book() or actions.is_empty():
		return null
	var p := pages(plan)
	if p.y < 0:
		return _leaf_turn_of(p.x, -1, -1.0)
	var ta := INF
	for i: int in page_actions(p.x):
		if plan.turn_at[i] < INF:
			ta = plan.turn_at[i]
			break
	var k := (now - ta) / BookKit.TURN_TIME
	if ta == INF or k >= 1.0:
		return _leaf_turn_of(p.x, -1, -1.0)
	return _leaf_turn_of(p.y, p.x, clampf(k, 0.0, 1.0))


## The leaf's place [method leaf_turn] says: the one made last where it says the same, else a new one.
func _leaf_turn_of(spread: int, to: int, k: float) -> BookKit.LeafTurn:
	if _leaf_turn == null or not _leaf_turn.says(spread, to, k):
		_leaf_turn = BookKit.LeafTurn.new(spread, to, k)
	return _leaf_turn


## How long until [param plan]'s next leaf turns (seconds; 0 or less while one turns, INF for none planned, and on a pad): what a
## clipped photo comes down for.
func turn_due(plan: PenState) -> float:
	if not on_book():
		return INF
	for i: int in turn_actions():
		var ta := plan.turn_at[i]
		if ta == INF:
			return INF
		if now < ta + BookKit.TURN_TIME:
			return ta - now
	return INF


## Where [param plan]'s pen writes [param ahead] seconds from now, on the spread lying open ([BookKit.WritingAt]): the leaf and
## how far down it (px) of the line it writes or last wrote, a drawing's middle; null before anything is written there, and on a
## pad. The one made last where it says the same.
func writing_at(ahead: float, plan: PenState) -> BookKit.WritingAt:
	if not on_book():
		return null
	var at := now + ahead
	var page := pages(plan).x
	var on := -1
	var y := 0.0
	for i: int in page_actions(page):
		var a: Dictionary = actions[i]
		var start := plan.start[i]
		if start == INF or start > at:
			break
		if a.has("at") and leaf[i] >= 0:
			var up := float(a.get("h", 0.0)) * 0.5 if String(a["kind"]) == "draw" else 0.0
			on = leaf[i]
			y = (a["at"] as Vector2).y - up
	if on < 0:
		return null
	if _writing == null or _writing.page != on or _writing.y != y:
		_writing = BookKit.WritingAt.new(on, y)
	return _writing


## From [param a] to [param b] by [param f], turned about the pen's middle where the fingers hold it, and lifted clear of the
## page on the way.
static func blend(a: Transform3D, b: Transform3D, f: float) -> Transform3D:
	if f <= 0.0:
		return a
	if f >= 1.0:
		return b
	var top := Pen.TOP * 0.5
	var basis := Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), f))
	var mid := (a.origin + a.basis.y * top).lerp(b.origin + b.basis.y * top, f) + Vector3.UP * sin(PI * f) * 0.05
	return Transform3D(basis, mid - basis.y * top)

# --- the ink ----------------------------------------------------------------------------------------------------------------
# Each canvas's ink ([method plan_ink]), made as the page begins on its actions: its writes in the order they are written
# (`_ink_items`, each a picture's item), what drawing each takes (`_ink_draws`, [method InkPicture.drawn]), the pens' inks it
# names by slot (`_ink_names`) and a book's sketches (`_ink_sketches`); the pictures drawn (`_ink_laid`, [InkPicture.Laid]) and
# being drawn (`_ink_jobs`), and when each was last asked for. The page shows it on a pad ([PagePart]); on a book the page drawn
# asks for each leaf's ([method ink_of], [method written_of], [method sketches_of]).

## The most canvases whose ink is kept drawn: the page being written, the one turning away, the next, and a book's spread.
const INK_KEPT := 6
## A cross-out's width (px).
const STRIKE_W := 3.2

## Whether a render waits for what it draws ([method ShowFeed.render_waits]): the page's, set as it mounts.
var ink_waits := false
var _ink_items := {}                # canvas -> PackedInt32Array
var _ink_draws := {}                # canvas -> Array
var _ink_names := {}                # canvas -> PackedStringArray
var _ink_sketches := {}             # canvas -> PackedInt32Array
var _ink_laid := {}                 # canvas -> InkPicture.Laid
var _ink_jobs := {}                 # canvas -> InkJob
var _ink_asked := {}                # canvas -> the frame it was last asked for
var _ink_frame := 0


## A canvas's ink being drawn on a worker ([method InkPicture.drawn]): the task, and what it hands back.
class InkJob:
	extends RefCounted
	var task := -1
	var scale := 1.0
	var image: Image = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for c: Variant in _ink_jobs:
			Workers.release((_ink_jobs[c] as InkJob).task)


## A frame of the page begun: the ink asked for from here on is asked for in it ([method _let_go_ink]).
func next_ink_frame() -> void:
	_ink_frame += 1


## Canvas [param c]'s ink ([InkPicture.Laid]) drawn at [param scale] (a book's page target's pixels for each of the page's own):
## drawn on a worker the first time it is asked for, null until then - waited for where a render waits for what it draws. On a
## book, [param c] is a leaf (a book's page). The pages the page drawn asks for next are drawn as they are asked; the least
## lately asked are let go past [constant INK_KEPT].
func ink_of(c: int, scale := 1.0) -> InkPicture.Laid:
	return _ink_picture(c, scale)


## The sketches laid on book leaf [param c] by [member now] as [param plan] has them ([method _sketch_of]): what the page drawn
## lays over its ink.
func sketches_of(c: int, plan: PenState) -> Array:
	var out: Array = []
	for i in _ink_sketches.get(c, PackedInt32Array()) as PackedInt32Array:
		if plan.start[i] <= now:
			out.append(_sketch_of(i, plan))
	return out


## How far [param plan]'s pen has got on canvas [param c] at [member now], in its writes (each a picture's item, [InkPicture]):
## the writes finished, and [constant InkPicture.LAST] of the share written of the one it is on. One pen writes a canvas's writes
## in turn.
func written_of(c: int, plan: PenState) -> float:
	var items := _ink_items.get(c, PackedInt32Array()) as PackedInt32Array
	for k in items.size():
		var u: float = plan.written.call(items[k])
		if u < 1.0:
			return float(k) + InkPicture.LAST * maxf(u, 0.0)
	return float(items.size())


## The canvas action [param i] puts ink on: a pad's page, a book's leaf (`leaf`); a cross-out, its page where what it strikes is
## on it; -1 for none (a point, a tap, a cross-out of another page's line).
func _canvas_of(i: int) -> int:
	var a: Dictionary = actions[i]
	var kind := String(a["kind"])
	if not kind in ["pad", "pad-text", "draw", "strike"]:
		return -1
	if kind == "strike":
		var of := int(a.get("of", -1))
		if of < 0 or of >= actions.size() or int((actions[of] as Dictionary)["page"]) != int(a["page"]):
			return -1
	return int(a.get("leaf", -1)) if on_book() else int(a["page"])


## Each canvas's ink planned from [member actions] as the page begins on them: its writes in order, each its picture's
## item - a hand's schedule laid where the action is (`{item, ink, sched, origin, px}`), a cross-out's strokes
## (`{item, ink, path, r}`) - the pens' inks it names by slot, and a book's sketches apart; what was drawn for the actions before
## let go.
func plan_ink() -> void:
	for c: Variant in _ink_jobs:
		Workers.release((_ink_jobs[c] as InkJob).task)
	_ink_jobs = {}
	_ink_laid = {}
	_ink_asked = {}
	var items := {}
	var draws := {}
	var names := {}
	var sketched := {}
	for i in actions.size():
		var c := _canvas_of(i)
		if c < 0:
			continue
		var a: Dictionary = actions[i]
		if a.has("sketch"):
			(sketched.get_or_add(c, []) as Array).append(i)
			continue
		var draw := {}
		if String(a["kind"]) == "strike":
			draw = {"path": struck_path(a), "r": STRIKE_W * 0.5}
		else:
			var sched: Dictionary = strokes.get(String(a["id"]), {})
			if (sched.get("strokes", []) as Array).is_empty():
				continue
			draw = {"sched": sched, "origin": a["at"], "px": float(a["k"]) * Handwriting.PX_PER_PT}
		var named: PackedStringArray = names.get_or_add(c, PackedStringArray([""]))
		var ink := named.find(String(a.get("ink", "")))
		if ink < 0:
			ink = named.size() if named.size() < InkPicture.INKS else 0
			if ink > 0:
				named.append(String(a.get("ink", "")))
				names[c] = named
		var list: Array = items.get_or_add(c, [])
		draw["item"] = list.size()
		draw["ink"] = ink
		list.append(i)
		(draws.get_or_add(c, []) as Array).append(draw)
	_ink_items = {}
	for c: Variant in items:
		_ink_items[c] = PackedInt32Array(items[c])
	_ink_sketches = {}
	for c: Variant in sketched:
		_ink_sketches[c] = PackedInt32Array(sketched[c])
	_ink_draws = draws
	_ink_names = names


## Canvas [param c]'s ink at [param scale] ([method ink_of]): the picture drawn, else its drawing begun on a worker (and waited
## for where a render waits); null until it lands.
func _ink_picture(c: int, scale: float) -> InkPicture.Laid:
	if c < 0 or not _ink_draws.has(c):
		return null
	_ink_asked[c] = _ink_frame
	var laid: InkPicture.Laid = _ink_laid.get(c)
	if laid != null and laid.scale == scale:
		return laid
	var job: InkJob = _ink_jobs.get(c)
	if job == null or job.scale != scale:
		if job != null:
			Workers.release(job.task)
		job = _ink_job(c, scale)
		_ink_jobs[c] = job
	if not ink_waits and not WorkerThreadPool.is_task_completed(job.task):
		return laid
	WorkerThreadPool.wait_for_task_completion(job.task)
	_ink_jobs.erase(c)
	laid = InkPicture.Laid.new()
	laid.texture = ImageTexture.create_from_image(job.image)
	laid.names = _ink_names.get(c, PackedStringArray([""]))
	laid.count = (_ink_items.get(c, PackedInt32Array()) as PackedInt32Array).size()
	laid.scale = scale
	_ink_laid[c] = laid
	_let_go_ink()
	return laid


## Canvas [param c]'s ink drawn at [param scale] on a worker ([method InkPicture.drawn]): a pad's page at its canvas's size, a
## book's leaf at a page's, a right-hand leaf's ink moved off the spread's left half.
func _ink_job(c: int, scale: float) -> InkJob:
	var job := InkJob.new()
	job.scale = scale
	var px: Vector2 = pad.call(&"canvas") if not on_book() else (pad as OpenLeaves).page
	var size := Vector2i((px * scale).round())
	var offset := Vector2(-px.x, 0.0) if on_book() and c % 2 == 1 else Vector2.ZERO
	var draws: Array = _ink_draws[c]
	job.task = WorkerThreadPool.add_task(func() -> void: job.image = InkPicture.drawn(size, draws, offset, scale), false,
		"a page's ink")
	return job


## The canvases drawn but not asked for lately let go, the least lately asked first, past [constant INK_KEPT].
func _let_go_ink() -> void:
	while _ink_laid.size() > INK_KEPT:
		var oldest := -1
		for c: Variant in _ink_laid:
			if oldest < 0 or int(_ink_asked.get(c, -1)) < int(_ink_asked.get(oldest, -1)):
				oldest = int(c)
		_ink_laid.erase(oldest)


## Sketch [param i] of [param plan] at [member now]: a drawing laid on the page under the nib as it sweeps it, row by row - its
## picture's key (`sketch`), its `rect` in the spread's pixels, where the `nib` is, the `rows` it sweeps and whether it is `done`.
func _sketch_of(i: int, plan: PenState) -> Dictionary:
	var a: Dictionary = actions[i]
	return {"sketch": String(a["sketch"]), "rect": a["rect"], "nib": pen_during(a, i, plan.start[i], plan).p,
		"done": float(plan.written.call(i)) >= 1.0, "rows": int(a.get("rows", 1))}
