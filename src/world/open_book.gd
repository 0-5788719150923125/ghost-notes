class_name OpenBook
extends RefCounted

## OpenBook - a bound book as it lies: what the bound book ([BoundBookPart], `the_bound_book`) shares with the parts beside it -
## the spread open and the leaf turning to the next, how far its cover is open, how high its page blocks stand, and the nodes it
## is built of in its world. The bound book writes it; the page drawn, the framing and a book's other parts read it, and a part
## beside it answers in its place.

var spread := 0                          # the spread lying open
var turn_t := -1.0                       # >= 0 while a leaf is turning
var turn_to := 0                         # ...and the spread it turns to
var turn_k := 0.0                        # ...and how far over it is, eased: 0 flat, 1 over
var open := 0.0                          # how far the cover is open this frame: 0 shut, 1 open
## The page blocks as last placed: (left top, left thickness, right top, right thickness), for anything that must sit at a sheet's
## height inside one.
var stack_depth := Vector4.ZERO
var cover_sub := ""                      # the note's `subtitle`, set small under the title
var root3: Node3D                        # the book's world
var node: Node3D                         # the book itself (desk, case, pages): a format that sets it on another desk scales it
var desk_plane: MeshInstance3D           # the plain desk under it
var cam: Camera3D
var lamp: SpotLight3D
var fill: DirectionalLight3D
var pivot: Node3D                        # hinges the whole left half of the book at the spine
var stack_l: Node3D                      # the make's page blocks, each a block of the book's own size at scale 1
var stack_r: Node3D
var leaf_l: MeshInstance3D
var leaf_r: MeshInstance3D
var leaf_t: MeshInstance3D               # the leaf turning
## What a part beside the bound book (a pop-up book, clipped photos, a hand) answers in its place, set in its [method
## FormatPart.took_parts]; the bound book's own where none does ([BoundBookPart]): its world built, how far its cover is open now
## (0 shut, 1 open), the picture's brightness given the Director's `bookend`, whether a leaf may turn now, the font the cover is
## lettered in (null: its faces' own), when the cover starts to open (show time; none where nothing says), whether the open
## spread is bare, and what stands on spread `s` lying open (null: nothing said).
var build_world: Callable                # () -> void
var open_now: Callable                   # () -> float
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
