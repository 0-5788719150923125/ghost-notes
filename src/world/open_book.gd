class_name OpenBook
extends RefCounted

## OpenBook - a bound book as it lies: what the bound book ([BoundBookPart], `the_bound_book`) shares with the parts beside it -
## the spread open and the leaf turning to the next, how far its cover is open, how high its page blocks stand, and the nodes it
## is built of in its world. The bound book writes it; the page drawn, the framing and a book's other parts read it, and a part
## beside it answers in its place.

var spread := 0                          # the spread lying open
var turn_t := -1.0                       # >= 0 while a leaf is turning
var turn_to := 0                         # ...and the spread it turns to
var turning_back := false                # ...a leaf going back: the turn to the spread it leaves, played from its end
var turn_k := 0.0                        # ...and how far over it is, eased: 0 flat, 1 over
var open := 0.0                          # how far the cover is open this frame: 0 shut, 1 open
## The page blocks as last placed: (left top, left thickness, right top, right thickness), for anything that must sit at a sheet's
## height inside one.
var stack_depth := Vector4.ZERO
## How each leaf lies this frame ([BoundSection]): the left page's, the right page's and the turning leaf's roll off the spine,
## and how high each meets it (the book's units; the left leaf's in its half's own frame, [member pivot]).
var roll_l := Vector4.ZERO
var roll_r := Vector4.ZERO
var roll_t := Vector4.ZERO
var spine_l := 0.0
var spine_r := 0.0
var spine_t := 0.0
var curl_t := 0.0                        # ...and how the turning leaf bows
var desk_y := 0.0                        # where the desk's face is under the book (its units)
var stack_least := 0.0                   # the least a page block stands, whatever page the book lies open at ([method stacks])
## Leaves going over to a page far off ([LeafLeap]): given by a part beside the book whose book is opened so (none: the book
## lies at such a page at once).
var leap: LeafLeap = null
var cover_sub := ""                      # the note's `subtitle`, set small under the title
var root3: Node3D                        # the book's world
var node: Node3D                         # the book itself (desk, case, pages): a format that sets it on another desk scales it
var desk_plane: MeshInstance3D           # the plain desk under it
var laid := false                        # it lies on a top of its format's set ([method stand_on]): its own desk is never seen
var cam: Camera3D
var lamp: SpotLight3D
var fill: DirectionalLight3D
var pivot: Node3D                        # hinges the whole left half of the book at the spine
var stack_l: Node3D                      # the make's page blocks, each a block of the book's own size at scale 1 (unseen)
var stack_r: Node3D
var leaf_l: MeshInstance3D
var leaf_r: MeshInstance3D
var leaf_t: MeshInstance3D               # the leaf turning
## What a part beside the bound book (a pop-up book, clipped photos, a hand) answers in its place, set in its [method
## FormatPart.took_parts]; the bound book's own where none does ([BoundBookPart]): its world built, how far its cover is open now
## (0 shut, 1 open), when it lies open, its cover seen first (show time), the picture's brightness given the Director's `bookend`,
## whether a leaf may turn now, the font the cover is lettered in (null: its faces' own), when the cover starts to open (show
## time; none where nothing says), whether the open spread is bare, and what stands on spread `s` lying open (null: nothing said).
var build_world: Callable                # () -> void
var open_now: Callable                   # () -> float
var opened_by: Callable                  # () -> float
var fade_out := func(bookend: float) -> float: return bookend
var turn_ready := func() -> bool: return true
var cover_font := func() -> Font: return null
var opens_at: Callable                   # () -> float
var spread_bare := func() -> bool: return false
var standing := func(_s: int) -> BookKit.Standing: return null


## The pages the leaves show this frame: the open spread's, and while a leaf turns the spread it turns to.
func needed_pages() -> Array:
	var out := [spread * 2, spread * 2 + 1]
	if turn_t >= 0.0:
		out.append_array([turn_to * 2, turn_to * 2 + 1])
	return out


## Where a resting leaf's paper lies [param s] page widths along it from the spine (the right leaf's where [param right], else
## the left's): how far across from the spine and how high (the book's units), as its bend lays it - out of the
## gutter onto its page block; past the leaf's edge, as its edge lies on.
func leaf_point(s: float, right: bool) -> Vector2:
	var p := BoundSection.line(s, roll_r if right else roll_l)
	return Vector2(p.x - LeafLeap.PAST_SPINE, (spine_r if right else spine_l) + p.y)


## The turn under way carried on by [param delta] of its [param secs]: on to its end, where the book lies at the spread it turned
## to - or, a leaf going back ([method turn_back]), from its end to its start.
func turn_on(delta: float, secs: float) -> void:
	turn_t += -delta if turning_back else delta
	if turning_back and turn_t <= 0.0:
		turn_t = -1.0
		turning_back = false
	elif not turning_back and turn_t >= secs:
		turn_t = -1.0
		spread = turn_to


## A leaf begun turning back to spread [param to] over [param secs]: the book lies at it at once, the leaf it turned over
## still up.
func turn_back(to: int, secs: float) -> void:
	spread = to
	turn_to = to + 1
	turn_t = secs
	turning_back = true


## How thick the left and the right page blocks stand (x and y), [param least] each and [param grows] shared between them by
## how far through the book it lies open ([param through], 0 to 1) - or, where [param block] says how thick all its leaves are
## and how far through the whole work it lies (x and y, a part's answer to `book_block`; ZERO: none), as that.
static func stacks(least: float, grows: float, through: float, block: Vector2) -> Vector2:
	var g := maxf(block.x - least * 2.0, 0.0) if block.x > 0.0 else grows
	var k := clampf(block.y if block.x > 0.0 else through, 0.0, 1.0)
	return Vector2(least + g * k, least + g * (1.0 - k))


## The book at its real size on a desk of its format's set: a page [param page] wide (m), its floor on the desk's top at [param
## top], its own plain desk put away and its lamp and fill put out.
func stand_on(top: float, page: float) -> void:
	node.scale = Vector3.ONE * page
	node.position = Vector3(0.0, top - desk_plane.position.y * page, 0.0)
	desk_plane.visible = false
	lamp.visible = false
	fill.visible = false
